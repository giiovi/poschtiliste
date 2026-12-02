# syntax=docker/dockerfile:1

# jenkins controller with the plugins and the configuration as code, the builds run on the agent from agent.Dockerfile
FROM jenkins/jenkins:2.580.2-lts-jdk21

USER root

COPY --chmod=755 entrypoint.sh /usr/local/bin/poschtiliste-jenkins.sh

# shared with the agent container, receives the secret of the inbound agent
RUN mkdir -p /var/jenkins_agent && chown jenkins:jenkins /var/jenkins_agent

USER jenkins

ENV JAVA_OPTS=-Djenkins.install.runSetupWizard=false \
    CASC_JENKINS_CONFIG=/usr/share/jenkins/casc/casc.yaml

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

COPY casc.yaml /usr/share/jenkins/casc/casc.yaml
COPY agent-secret.groovy /usr/share/jenkins/ref/init.groovy.d/agent-secret.groovy.override

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/poschtiliste-jenkins.sh"]
