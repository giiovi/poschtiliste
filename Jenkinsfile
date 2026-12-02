// continuous integration pipeline, every build starts from an empty workspace

// runs a command in a new container of the test image, then copies its junit reports into the workspace and removes it
def runInTestContainer(String name, String command) {
  try {
    sh "docker run --name \"\$CI_TAG-${name}\" --env JEST_JUNIT_OUTPUT_DIR=/app/reports/junit \"poschtiliste-test:\$CI_TAG\" sh -c '${command}'"
  } finally {
    sh "mkdir -p reports/junit && docker cp \"\$CI_TAG-${name}:/app/reports/junit/.\" reports/junit/ || true"
    sh "docker rm --force \"\$CI_TAG-${name}\" || true"
  }
}

pipeline {
  agent any

  tools {
    // nodejs plugin installation, see "Continuous integration (Jenkins)" in the readme
    nodejs 'node-24'
  }

  options {
    skipDefaultCheckout()
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '20'))
    timeout(time: 30, unit: 'MINUTES')
  }

  triggers {
    // nightly build of the integration branches, pushes and pull requests start builds through the multibranch scan
    cron(env.BRANCH_NAME == 'develop' || env.BRANCH_NAME == 'main' ? 'H 2 * * *' : '')
  }

  environment {
    CI = 'true'
    // git hooks are only needed on developer machines
    HUSKY = '0'
  }

  stages {
    stage('Checkout') {
      steps {
        deleteDir()
        checkout scm
        script {
          // unique image and container names per job and build, docker allows only some characters
          env.CI_TAG = env.BUILD_TAG.replaceAll('[^A-Za-z0-9_.-]', '-').toLowerCase()
          // release version from a v1.2.3 git tag, otherwise from the root package.json
          env.APP_VERSION = env.TAG_NAME ? env.TAG_NAME.replaceFirst('^v', '') : sh(script: 'node -p "require(\'./package.json\').version"', returnStdout: true).trim()
          // a global REGISTRY_IMAGE environment variable in jenkins overrides the default repository
          env.REGISTRY_IMAGE = env.REGISTRY_IMAGE ?: 'ghcr.io/giiovi/poschtiliste'
        }
      }
    }

    stage('Install') {
      steps {
        sh 'node --version && npm --version && docker --version'
        sh 'npm ci'
      }
    }

    stage('Lint') {
      steps {
        sh 'npm run check'
      }
    }

    stage('Docker build') {
      steps {
        sh 'docker build --target test --tag "poschtiliste-test:$CI_TAG" .'
        sh 'docker build --label "org.opencontainers.image.version=$APP_VERSION" --tag "poschtiliste:$CI_TAG" .'
      }
    }

    stage('Unit tests') {
      steps {
        script {
          runInTestContainer('backend-unit', 'JEST_JUNIT_OUTPUT_NAME=backend-unit.xml npm --prefix backend run test:unit -- --ci --reporters=default --reporters=jest-junit')
          runInTestContainer('frontend-unit', 'npm --prefix frontend run test -- --reporter=default --reporter=junit --outputFile.junit=/app/reports/junit/frontend-unit.xml')
        }
      }
    }

    stage('Integration tests') {
      steps {
        script {
          runInTestContainer('integration', 'JEST_JUNIT_OUTPUT_NAME=backend-integration.xml npm --prefix backend run test:integration -- --ci --reporters=default --reporters=jest-junit')
        }
      }
    }

    stage('Smoke test') {
      steps {
        sh '''
          docker run --detach --name "$CI_TAG-smoke" --env SESSION_SECRET=jenkins-smoke-test "poschtiliste:$CI_TAG"
          for attempt in $(seq 1 30); do
            if [ "$(docker inspect --format '{{.State.Running}}' "$CI_TAG-smoke")" != "true" ]; then
              echo "container stopped before the health check succeeded"
              docker logs "$CI_TAG-smoke"
              exit 1
            fi
            if docker exec "$CI_TAG-smoke" node -e "fetch('http://127.0.0.1:3000/api/health').then(async (response) => { console.log(response.status, await response.text()); process.exit(response.ok ? 0 : 1); }).catch(() => process.exit(1))"; then
              exit 0
            fi
            sleep 2
          done
          echo "health check did not succeed within 60 seconds"
          docker logs "$CI_TAG-smoke"
          exit 1
        '''
      }
      post {
        always {
          sh 'docker rm --force "$CI_TAG-smoke" || true'
        }
      }
    }

    stage('Publish image') {
      // release builds only, see "Container registry" in the readme
      when {
        anyOf {
          branch 'main'
          buildingTag()
        }
      }
      steps {
        withCredentials([usernamePassword(credentialsId: 'container-registry', usernameVariable: 'REGISTRY_USERNAME', passwordVariable: 'REGISTRY_PASSWORD')]) {
          sh '''
            # temporary docker configuration, the registry login is not kept on the jenkins host
            DOCKER_CONFIG="$(mktemp -d)"
            export DOCKER_CONFIG
            trap 'rm -rf "$DOCKER_CONFIG"' EXIT
            printf '%s' "$REGISTRY_PASSWORD" | docker login "${REGISTRY_IMAGE%%/*}" --username "$REGISTRY_USERNAME" --password-stdin
            # published versions are immutable, rebuilds of a released version (for example the nightly build) publish nothing
            if docker buildx imagetools inspect "$REGISTRY_IMAGE:$APP_VERSION" > /dev/null 2>&1; then
              echo "$REGISTRY_IMAGE:$APP_VERSION is already published, a new release needs a new version in package.json"
              exit 0
            fi
            for tag in "$APP_VERSION" latest; do
              docker tag "poschtiliste:$CI_TAG" "$REGISTRY_IMAGE:$tag"
              docker push "$REGISTRY_IMAGE:$tag"
            done
          '''
        }
      }
    }

    stage('Deploy') {
      // releases from main only, after all tests passed and the image was published, see "Automated deployment" in the readme
      when {
        branch 'main'
      }
      steps {
        withCredentials([file(credentialsId: 'poschtiliste-production-env', variable: 'DEPLOY_ENV_FILE')]) {
          sh 'WEBAPP_IMAGE="$REGISTRY_IMAGE:$APP_VERSION" sh scripts/deploy.sh'
        }
      }
    }
  }

  post {
    always {
      junit allowEmptyResults: true, testResults: 'reports/junit/*.xml'
      sh 'docker image rm "poschtiliste:$CI_TAG" "poschtiliste-test:$CI_TAG" || true'
    }
  }
}
