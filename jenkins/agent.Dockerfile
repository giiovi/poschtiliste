# syntax=docker/dockerfile:1

# inbound build agent with node.js and the docker cli the jenkinsfile needs, debian trixie provides the glibc of sqlite3
FROM jenkins/inbound-agent:3396.ve02b_5cde31b_2-5-jdk21

USER root

# node.js 24 from the official image, registered as the nodejs tool node-24 in casc.yaml
COPY --from=node:24-trixie-slim /usr/local/bin/node /opt/node-24/bin/node
COPY --from=node:24-trixie-slim /usr/local/lib/node_modules/npm /opt/node-24/lib/node_modules/npm
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /opt/node-24/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /opt/node-24/bin/npx

# docker cli with buildx, the builds use the docker daemon of the host through the mounted socket
COPY --from=docker:29-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker:29-cli /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx

COPY --chmod=755 agent-entrypoint.sh /usr/local/bin/poschtiliste-agent.sh

RUN mkdir -p /var/jenkins_agent && chown jenkins:jenkins /var/jenkins_agent

USER jenkins

ENTRYPOINT ["/usr/local/bin/poschtiliste-agent.sh"]
