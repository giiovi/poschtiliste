// runs after the configuration as code on every start: writes the secret of the inbound agent docker-agent
// to the volume shared with the agent container, the secret stays the same as long as jenkins_home is kept
import jenkins.model.Jenkins

def computer = Jenkins.get().getComputer('docker-agent')
def secretFile = new File('/var/jenkins_agent/secret')
secretFile.text = computer.jnlpMac
secretFile.setReadable(false, false)
secretFile.setReadable(true, true)
