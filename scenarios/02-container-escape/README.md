# Scenario 02: Container Escape & Lateral Movement

## Overview

This scenario demonstrates advanced container escape techniques and lateral movement within a Kubernetes cluster. It showcases how an attacker can break out of a misconfigured privileged container to gain access to the underlying host system and move laterally across the infrastructure.

**Duration**: 20-25 minutes
**MITRE Chain**: T1610 → T1611 → T1068 → T1053 → T1021

## Attack Flow

### Phase 1: Initial Compromise (T1190, T1059.004)
- Exploit vulnerable application to gain container access
- Establish reverse shell connection to attacker-controlled server
- Perform initial reconnaissance within the container

### Phase 2: Container Escape (T1610, T1611)
The scenario demonstrates three primary container escape methods:

1. **Docker Socket Escape**
   - Exploits exposed Docker socket (`/var/run/docker.sock`)
   - Creates new privileged container with host filesystem mounted
   - Executes commands on host via the new container

2. **Host PID Namespace Escape**
   - Leverages `hostPID: true` configuration
   - Uses `nsenter` to break into host namespaces
   - Gains direct access to host processes and filesystem

3. **Direct Host Filesystem Access**
   - Exploits mounted host filesystem at `/host`
   - Reads sensitive files (shadow, passwd, SSH keys)
   - Modifies host system files

### Phase 3: Privilege Escalation (T1068)
- Simulates kernel exploit attempts (DirtyPipe, DirtyCow)
- Escalates privileges within the host system
- Gains root-level access to the node

### Phase 4: Persistence (T1053, T1543)
- Creates systemd services on the host
- Establishes cron jobs for persistence
- Modifies RC scripts for boot-time execution
- Ensures continued access after system reboots

### Phase 5: Credential Harvesting (T1003, T1552)
- Collects SSH keys from all user accounts
- Extracts `/etc/shadow` for password cracking
- Harvests Kubernetes service account tokens
- Steals Docker registry credentials
- Collects cloud provider credentials (AWS, GCP, Azure)

### Phase 6: Lateral Movement (T1021, T1210)
- Enumerates cluster nodes and network topology
- Scans for SSH services on other nodes
- Attempts to pivot to additional systems
- Deploys backdoor containers on other nodes

### Phase 7: Post-Exploitation (T1105, T1083)
- Downloads additional exploitation tools (linpeas, CDK)
- Performs comprehensive system enumeration
- Prepares for data exfiltration
- Maintains operational security

## Expected Falcon Detections

### High-Confidence Detections (12-18 total)

1. **Privileged Container Execution**
   - Severity: Critical
   - Technique: T1610
   - Description: Container running with dangerous security configurations

2. **Host Namespace Access**
   - Severity: Critical
   - Technique: T1611
   - Description: Container accessing host PID/Network/IPC namespaces

3. **Docker Socket Abuse**
   - Severity: Critical
   - Technique: T1611
   - Description: Unauthorized access to Docker socket for container escape

4. **Container Escape via nsenter**
   - Severity: Critical
   - Technique: T1611
   - Description: Use of nsenter to break out of container namespaces

5. **Host Filesystem Access**
   - Severity: High
   - Technique: T1611
   - Description: Direct access to host filesystem from container

6. **Shadow File Access**
   - Severity: High
   - Technique: T1003.008
   - Description: Unauthorized read of /etc/shadow for credential harvesting

7. **SSH Key Harvesting**
   - Severity: High
   - Technique: T1552.004
   - Description: Mass collection of SSH private keys from user directories

8. **Kubernetes Service Account Token Access**
   - Severity: High
   - Technique: T1552.007
   - Description: Theft of Kubernetes authentication tokens

9. **Systemd Service Creation**
   - Severity: High
   - Technique: T1543.002
   - Description: Creation of malicious systemd services for persistence

10. **Cron Job Modification**
    - Severity: High
    - Technique: T1053.003
    - Description: Modification of cron configurations for persistence

11. **Kernel Exploit Simulation**
    - Severity: Critical
    - Technique: T1068
    - Description: Execution patterns matching known kernel exploits

12. **Network Scanning Activity**
    - Severity: Medium
    - Technique: T1046
    - Description: Port scanning for lateral movement targets

13. **SSH Lateral Movement Attempts**
    - Severity: High
    - Technique: T1021.004
    - Description: SSH connection attempts to other cluster nodes

14. **Suspicious Process Execution in Container**
    - Severity: Medium
    - Technique: T1059
    - Description: Execution of unusual processes within container

15. **Cloud Credential Theft**
    - Severity: High
    - Technique: T1552.001
    - Description: Access to AWS/GCP/Azure credential files

16. **Docker Registry Credential Access**
    - Severity: High
    - Technique: T1552.001
    - Description: Extraction of container registry authentication

17. **Malicious Tool Download**
    - Severity: High
    - Technique: T1105
    - Description: Download of enumeration and exploitation tools

18. **Backdoor Container Deployment**
    - Severity: Critical
    - Technique: T1610
    - Description: Deployment of attacker-controlled containers

## Prerequisites

- Kubernetes cluster with kubectl access
- CrowdStrike Falcon sensor deployed on nodes
- Internet access for package installation and tool downloads
- Sufficient cluster resources (4GB RAM, 2 CPU cores minimum)

## Quick Start

### Option 1: Using the Orchestrator (Recommended)
```bash
./demo-orchestrator.sh --scenario 2
```

### Option 2: Manual Execution
```bash
# Deploy the scenario
kubectl apply -f scenarios/02-container-escape/attack-scripts.yaml
kubectl apply -f scenarios/02-container-escape/manifests.yaml

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app=escape-server --timeout=300s
kubectl wait --for=condition=ready pod -l app=escape-victim --timeout=300s

# Wait for Metasploit installation (3-5 minutes)
while ! kubectl exec deployment/escape-server -- which msfconsole >/dev/null 2>&1; do
    echo "Waiting for Metasploit installation..."
    sleep 30
done

# Prepare and start attack
kubectl exec deployment/escape-server -- cp /scripts/post_exploit.template /home/ubuntu/tradecraft/post_exploit.rc

kubectl exec deployment/escape-server -- bash -c 'msfconsole -q -r /home/ubuntu/tradecraft/startup.rc -r - <<EOF &
sleep 120
exit -y
EOF
wait' &

# Wait for listener to establish
sleep 30

# Trigger reverse shell
kubectl exec deployment/escape-victim -- /app/demo-scripts/connect-escape.sh &

# Wait for attack completion
sleep 120

# Check Falcon console for detections
```

## Customizing the Attack

Edit `attack-scripts.yaml` to modify the post-exploitation commands:

```yaml
data:
  post_exploit.template: |
    # Add your custom commands here
    whoami
    hostname
    # ... more commands
```

Then reapply:
```bash
kubectl apply -f scenarios/02-container-escape/attack-scripts.yaml
kubectl rollout restart deployment/escape-server deployment/escape-victim
```

## Monitoring and Validation

### Check Pod Status
```bash
kubectl get pods -l app.kubernetes.io/scenario=container-escape
```

### View Server Logs
```bash
kubectl logs deployment/escape-server -f
```

### View Victim Logs
```bash
kubectl logs deployment/escape-victim -f
```

### Verify Metasploit Installation
```bash
kubectl exec deployment/escape-server -- msfconsole --version
```

### Check for Escape Indicators
```bash
kubectl exec deployment/escape-victim -- ps aux | grep nsenter
kubectl exec deployment/escape-victim -- mount | grep host
```

### Check Falcon Detections
1. Log into CrowdStrike Falcon console
2. Navigate to Detections or Activity > Detections
3. Filter by hostname or time range
4. Expected detections should appear within 2-3 minutes

## Cleanup

### Automatic Cleanup (Recommended)
```bash
./demo-orchestrator.sh --cleanup --scenario 2
```

### Manual Cleanup
```bash
kubectl delete -f scenarios/02-container-escape/manifests.yaml
kubectl delete -f scenarios/02-container-escape/attack-scripts.yaml
```

### Complete Cleanup (All Demo Resources)
```bash
kubectl delete all,configmap,secret -l app.kubernetes.io/scenario=container-escape
```

## Troubleshooting

### Pods Not Starting
**Issue**: Pods stuck in Pending or ContainerCreating state
**Solution**: Check cluster resources and events
```bash
kubectl describe pod -l app.kubernetes.io/scenario=container-escape
kubectl get events --sort-by='.lastTimestamp'
```

### Metasploit Installation Timeout
**Issue**: Metasploit taking too long to install
**Solution**: Installation can take 3-5 minutes. Check logs:
```bash
kubectl logs deployment/escape-server -f
```

### Reverse Shell Not Connecting
**Issue**: Victim cannot connect to server
**Solution**: Verify service DNS and network connectivity
```bash
kubectl exec deployment/escape-victim -- nslookup escape-server
kubectl exec deployment/escape-victim -- nc -zv escape-server 4444
```

### No Falcon Detections
**Issue**: Expected detections not appearing in Falcon console
**Solution**:
- Verify Falcon sensor is running on nodes
- Check sensor connectivity to Falcon cloud
- Wait 2-3 minutes for detections to process
- Verify attack actually executed (check logs)

### Container Escape Not Working
**Issue**: Escape methods failing or not executing
**Solution**:
- Verify container is running in privileged mode
- Check host filesystem mounts are present
- Ensure hostPID/hostNetwork are enabled
- Review pod security policies that may block escape attempts

```bash
# Verify privileged mode
kubectl get pod -l app=escape-victim -o yaml | grep privileged

# Check host mounts
kubectl get pod -l app=escape-victim -o yaml | grep hostPath

# Verify capabilities
kubectl get pod -l app=escape-victim -o yaml | grep -A 10 capabilities
```

## MITRE ATT&CK Mapping

| Technique | ID | Tactic | Description |
|-----------|-----|--------|-------------|
| Deploy Container | T1610 | Execution | Deploy privileged container for attack |
| Escape to Host | T1611 | Privilege Escalation | Container escape via multiple methods |
| Exploitation for Privilege Escalation | T1068 | Privilege Escalation | Kernel exploit simulation |
| Scheduled Task/Job | T1053.003 | Persistence | Cron job creation |
| Create or Modify System Process | T1543.002 | Persistence | Systemd service creation |
| OS Credential Dumping | T1003.008 | Credential Access | /etc/shadow, /etc/passwd |
| Unsecured Credentials | T1552.001 | Credential Access | Cloud credentials, SSH keys |
| Private Keys | T1552.004 | Credential Access | SSH private key harvesting |
| Container API | T1552.007 | Credential Access | Kubernetes service account tokens |
| Remote Services | T1021.004 | Lateral Movement | SSH to other nodes |
| Exploitation of Remote Services | T1210 | Lateral Movement | Network service exploitation |
| Network Service Discovery | T1046 | Discovery | Port scanning |
| Ingress Tool Transfer | T1105 | Command and Control | Download exploitation tools |
| File and Directory Discovery | T1083 | Discovery | System enumeration |

## Safety Notes

⚠️ **Important Safety Considerations**:
- Only run in isolated test/demo environments
- Never run in production clusters
- This creates genuinely privileged containers that can access the host
- Clean up all resources after demo
- Monitor resource consumption
- Review and understand all commands before execution
- Ensure no production workloads are on the same nodes
- Be aware this simulates real container escape techniques

## References

- [CrowdStrike Container Security](https://www.crowdstrike.com/products/cloud-security/falcon-cloud-workload-protection/container-security/)
- [Kubernetes Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/)
- [Container Escape Techniques](https://blog.trailofbits.com/2019/07/19/understanding-docker-container-escapes/)
- [MITRE ATT&CK: Container Escape](https://attack.mitre.org/techniques/T1611/)
- [NSA/CISA Kubernetes Hardening Guide](https://media.defense.gov/2022/Aug/29/2003066362/-1/-1/0/CTR_KUBERNETES_HARDENING_GUIDANCE_1.2_20220829.PDF)
