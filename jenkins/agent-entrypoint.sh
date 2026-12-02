#!/bin/sh
# waits for the agent secret that the controller writes on start, then connects to the controller over websocket
set -eu

secret_file=/var/jenkins_agent/secret

attempt=0
until [ -s "$secret_file" ]; do
  attempt=$((attempt + 1))
  if [ "$attempt" -gt 120 ]; then
    echo "$secret_file was not written by the controller within 4 minutes" >&2
    exit 1
  fi
  sleep 2
done

# agent.jar reads the secret from the file, so it does not appear in the environment of the builds
export JENKINS_SECRET="@$secret_file"
export JENKINS_AGENT_NAME=docker-agent
export JENKINS_WEB_SOCKET=true
export JENKINS_AGENT_WORKDIR=/home/jenkins/agent

exec /usr/local/bin/jenkins-agent "$@"
