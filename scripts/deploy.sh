#!/bin/sh
# replaces the webapp container of the docker compose environment with a production image and checks it.
# the database container and its volume are kept, the image applies pending knex migrations before the server starts.
# see "Automated deployment" in the readme
set -eu

project_directory="$(cd "$(dirname "$0")/.." && pwd)"
env_file="${DEPLOY_ENV_FILE:-$project_directory/.env}"
compose_cli_image="docker:29-cli"

if [ ! -f "$env_file" ]; then
  echo "environment file $env_file not found" >&2
  exit 1
fi

compose() {
  if docker compose version >/dev/null 2>&1; then
    docker compose --project-directory "$project_directory" --file "$project_directory/docker-compose.yml" --env-file "$env_file" "$@"
  else
    # the docker cli has no compose plugin, for example in the jenkins container.
    # compose then runs in a container of the official docker cli image that gets both files through stdin
    tar -c -f - -C "$project_directory" docker-compose.yml -C "$(dirname "$env_file")" "$(basename "$env_file")" |
      docker run --rm --interactive \
        --volume /var/run/docker.sock:/var/run/docker.sock --tmpfs /deploy \
        --env WEBAPP_IMAGE --env COMPOSE_PROJECT_NAME \
        "$compose_cli_image" sh -c 'tar -x -f - -C /deploy && env_file="$1" && shift && exec docker compose --project-directory /deploy --file /deploy/docker-compose.yml --env-file "/deploy/$env_file" "$@"' \
        sh "$(basename "$env_file")" "$@"
  fi
}

echo "deploying ${WEBAPP_IMAGE:-the image from the environment file or poschtiliste:latest}"

# pulls a missing image, recreates the webapp container only when its image or configuration changed
# and waits until the health checks of both containers succeed
if ! compose up --detach --no-build --wait --wait-timeout 180 webapp; then
  echo "deployment failed, the webapp container did not start or did not become healthy" >&2
  compose logs --tail 100 webapp >&2 || true
  exit 1
fi

# smoke test from a separate container over the compose network, like a client of the webapp service
container="$(compose ps --quiet webapp)"
image="$(docker inspect --format '{{.Config.Image}}' "$container")"
network="$(docker inspect --format '{{range $name, $settings := .NetworkSettings.Networks}}{{$name}} {{end}}' "$container" | cut -d ' ' -f 1)"
if ! docker run --rm --network "$network" "$image" node -e "fetch('http://webapp:3000/api/health').then(async (response) => { console.log(response.status, await response.text()); process.exit(response.ok ? 0 : 1); }).catch((error) => { console.error(error.message); process.exit(1); })"; then
  echo "smoke test failed, http://webapp:3000/api/health is not reachable" >&2
  compose logs --tail 100 webapp >&2 || true
  exit 1
fi

echo "deployed $image"
