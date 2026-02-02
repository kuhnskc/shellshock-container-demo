# Scenario 03: Container Escape & Lateral Movement

## Overview

This scenario demonstrates advanced container escape techniques and lateral movement within a Kubernetes cluster. It showcases how an attacker can break out of a misconfigured privileged container to gain access to the underlying host system and move laterally across the infrastructure.

## Attack Chain

### Phase 1: Initial Compromise
- Exploit vulnerable application to gain container access
- Establish reverse shell connection to attacker-controlled server
- Perform initial reconnaissance within the container

### Phase 2: Container Escape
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

### Phase 3: Privilege Escalation
- Simulates kernel exploit attempts (DirtyPipe, DirtyCow)
- Escalates privileges within the host system
- Gains root-level access to the node

### Phase 4: Persistence
- Creates systemd services on the host
- Establishes cron jobs for persistence
- Modifies RC scripts for boot-time execution
- Ensures continued access after system reboots

### Phase 5: Credential Harvesting
- Collects SSH keys from all user accounts
- Extracts `/etc/shadow` for password cracking
- Harvests Kubernetes service account tokens
- Steals Docker registry credentials
- Collects cloud provider credentials (AWS, GCP, Azure)

### Phase 6: Lateral Movement
- Enumerates cluster nodes and network topology
- Scans for SSH services on other nodes
- Attempts to pivot to additional systems
- Deploys backdoor containers on other nodes

### Phase 7: Post-Exploitation
- Downloads additional exploitation tools (linpeas, CDK)
- Performs comprehensive system enumeration
- Prepares for data exfiltration
- Maintains operational security

## CrowdStrike Falcon Detections

This scenario triggers multiple Falcon detection categories:

### Container Security Detections
- **Privileged Container Execution**: Detects containers running with elevated privileges
- **Host Namespace Access**: Identifies containers accessing host PID/Network/IPC namespaces
- **Docker Socket Abuse**: Detects unauthorized Docker socket access
- **Host Filesystem Mount**: Identifies suspicious host path mounts

### Runtime Detections
- **Container Escape Attempt**: Detects `nsenter` and similar escape techniques
- **Kernel Exploit Simulation**: Identifies patterns matching known exploits
- **Suspicious Process Execution**: Detects unusual processes in containers

### Persistence Detections
- **Systemd Service Creation**: Identifies new systemd services
- **Cron Job Modification**: Detects changes to cron configurations
- **RC Script Modification**: Identifies boot script tampering

### Credential Access Detections
- **Shadow File Access**: Detects unauthorized access to `/etc/shadow`
- **SSH Key Harvesting**: Identifies mass SSH key collection
- **Cloud Credential Theft**: Detects access to cloud provider credentials
- **Service Account Token Access**: Identifies Kubernetes token theft

### Lateral Movement Detections
- **Network Scanning**: Detects port scanning activities
- **SSH Brute Force**: Identifies SSH connection attempts
- **Malicious Pod Creation**: Detects suspicious pod deployments
- **Cross-Node Activity**: Identifies lateral movement patterns

## Prerequisites

- Kubernetes cluster (minikube, kind, or cloud-based)
- CrowdStrike Falcon sensor deployed on cluster nodes
- kubectl configured with cluster access
- Sufficient cluster resources (4GB RAM, 2 CPU cores minimum)

## Deployment

### Quick Start

```bash
# Deploy the scenario
./demo-orchestrator.sh deploy 03

# Check deployment status
kubectl get pods -l app.kubernetes.io/scenario=container-escape

# View logs
kubectl logs -l app=escape-server -f
kubectl logs -l app=escape-victim -f
```

### Manual Deployment

```bash
# Apply ConfigMaps
kubectl apply -f scenarios/03-container-escape/attack-scripts.yaml

# Deploy infrastructure
kubectl apply -f scenarios/03-container-escape/manifests.yaml

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app=escape-server --timeout=300s
kubectl wait --for=condition=ready pod -l app=escape-victim --timeout=300s
```

## Execution

### Automated Execution

```bash
# Run the complete attack chain
./demo-orchestrator.sh run 03
```

### Manual Execution

```bash
# 1. Access the attack server
kubectl exec -it deployment/escape-server -- /bin/bash

# 2. Start Metasploit with the resource script
cd /home/ubuntu/tradecraft
cp /scripts/startup.rc .
cp /scripts/post_exploit.template post_exploit.rc
msfconsole -r startup.rc

# 3. In another terminal, trigger the victim connection
kubectl exec -it deployment/escape-victim -- /bin/bash
python3 /app/demo-scripts/connect-escape.py
# OR
bash /app/demo-scripts/connect-escape.sh

# 4. Monitor Falcon console for detections
```

## Monitoring

### View Attack Progress

```bash
# Monitor server logs
kubectl logs -f deployment/escape-server

# Monitor victim logs
kubectl logs -f deployment/escape-victim

# Check for escape indicators
kubectl exec deployment/escape-victim -- ps aux | grep nsenter
kubectl exec deployment/escape-victim -- mount | grep host
```

### Falcon Console

1. Navigate to **Falcon Console** → **Activity** → **Detections**
2. Filter by:
   - Severity: Critical/High
   - Tactic: Privilege Escalation, Persistence, Credential Access, Lateral Movement
   - Technique: Container Escape, Host Access, Credential Dumping
3. Review detection timeline and attack chain visualization

## Cleanup

```bash
# Remove the scenario
./demo-orchestrator.sh cleanup 03

# Verify cleanup
kubectl get pods -l app.kubernetes.io/scenario=container-escape
```

## Security Implications

### Misconfigurations Demonstrated

1. **Privileged Containers**: Running containers with `privileged: true`
2. **Host Namespace Sharing**: Using `hostPID`, `hostNetwork`, `hostIPC`
3. **Docker Socket Exposure**: Mounting `/var/run/docker.sock`
4. **Host Filesystem Mounts**: Mounting host paths into containers
5. **Excessive Capabilities**: Granting unnecessary Linux capabilities
6. **Overly Permissive RBAC**: Allowing pod creation and node access

### Best Practices

1. **Never run privileged containers** in production
2. **Avoid host namespace sharing** unless absolutely necessary
3. **Never mount the Docker socket** into containers
4. **Minimize host filesystem mounts** and use read-only when possible
5. **Apply least privilege** for container capabilities
6. **Implement Pod Security Standards** (Restricted profile)
7. **Use admission controllers** to prevent dangerous configurations
8. **Deploy runtime security** (CrowdStrike Falcon Container Security)
9. **Regular security audits** of cluster configurations
10. **Network segmentation** to limit lateral movement

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl describe pod -l app=escape-server
kubectl describe pod -l app=escape-victim

# Check resource availability
kubectl top nodes
kubectl describe nodes
```

### Connection Issues

```bash
# Verify service
kubectl get svc escape-server

# Test connectivity
kubectl exec deployment/escape-victim -- nc -zv escape-server 4444

# Check network policies
kubectl get networkpolicies
```

### Escape Methods Not Working

```bash
# Verify privileged mode
kubectl get pod -l app=escape-victim -o yaml | grep privileged

# Check host mounts
kubectl get pod -l app=escape-victim -o yaml | grep hostPath

# Verify capabilities
kubectl get pod -l app=escape-victim -o yaml | grep -A 10 capabilities
```

## References

- [CrowdStrike Container Security](https://www.crowdstrike.com/products/cloud-security/falcon-cloud-workload-protection/container-security/)
- [Kubernetes Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/)
- [Container Escape Techniques](https://blog.trailofbits.com/2019/07/19/understanding-docker-container-escapes/)
- [MITRE ATT&CK: Container Escape](https://attack.mitre.org/techniques/T1611/)
- [NSA/CISA Kubernetes Hardening Guide](https://media.defense.gov/2022/Aug/29/2003066362/-1/-1/0/CTR_KUBERNETES_HARDENING_GUIDANCE_1.2_20220829.PDF)

## Support

For issues or questions:
- Open an issue in the repository
- Contact your CrowdStrike representative
- Consult the main [README.md](../../README.md) for general troubleshooting
