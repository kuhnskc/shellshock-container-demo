# Scenario 01: Credential Theft Chain

## Overview

This scenario demonstrates a complete attack chain from initial access through credential theft, AWS abuse, and container escape. It simulates a realistic attack pattern that triggers multiple CrowdStrike Falcon detections across different stages of the MITRE ATT&CK framework.

**Difficulty**: Medium  
**Duration**: 15-20 minutes  
**MITRE Chain**: T1190 → T1059 → T1003 → T1552 → T1078 → T1611

## Attack Flow

### Phase 1: Initial Access (T1190, T1059.004)
- Establish bash reverse shell connection using TCP redirect
- Authentic attack signature for realistic detection
- Connection from victim container to Metasploit server

### Phase 2: Credential Access (T1003.008, T1552.001, T1552.005)
- Read `/etc/shadow` and `/etc/passwd` files
- Enumerate AWS IAM credentials from metadata service
- Harvest cloud credentials for privilege escalation

### Phase 3: Privilege Escalation (T1078.004, T1098.001)
- Create backdoor IAM user with AdministratorAccess policy
- Generate multiple access keys for persistence
- Establish long-term access to AWS environment

### Phase 4: Discovery & Collection (T1087.004, T1526, T1083)
- Enumerate S3 buckets and RDS instances
- Download privilege escalation tools (LinPEAS, LSE)
- Attempt data exfiltration from S3 buckets
- Execute enumeration scripts

### Phase 5: Container Escape (T1611)
- Use `nsenter` to escape container to host
- Execute commands on underlying Kubernetes node
- Demonstrate container breakout capabilities

## Expected Falcon Detections

### High-Confidence Detections (8-12 total)
1. **Bash Reverse Shell Connection**
   - Severity: High
   - Technique: T1059.004
   - Description: Suspicious bash TCP redirect connection

2. **Credential File Access**
   - Severity: High
   - Technique: T1003.008
   - Description: Unauthorized access to /etc/shadow and /etc/passwd

3. **AWS Metadata Service Access**
   - Severity: Medium
   - Technique: T1552.005
   - Description: Suspicious queries to AWS instance metadata

4. **IAM User Creation**
   - Severity: Critical
   - Technique: T1098.001
   - Description: Creation of backdoor-user with admin privileges

5. **Multiple Access Key Generation**
   - Severity: High
   - Technique: T1098.001
   - Description: Rapid creation of multiple IAM access keys

6. **Malware Download**
   - Severity: High
   - Technique: T1105
   - Description: Download of LinPEAS and LSE enumeration tools

7. **Privilege Escalation Tool Execution**
   - Severity: High
   - Technique: T1068
   - Description: Execution of privilege escalation scripts

8. **Container Escape Attempt**
   - Severity: Critical
   - Technique: T1611
   - Description: Use of nsenter to escape container

9. **Suspicious Network Connections**
   - Severity: Medium
   - Technique: T1071
   - Description: Outbound connections to GitHub, AWS APIs

10. **File System Modifications**
    - Severity: Medium
    - Technique: T1222
    - Description: chmod 777 on /etc/passwd, cron modifications

## Prerequisites

- Kubernetes cluster with kubectl access
- CrowdStrike Falcon sensor deployed on nodes
- Internet access for package installation and tool downloads
- AWS credentials available (optional, for full demo)

## Quick Start

### Option 1: Using the Orchestrator (Recommended)
```bash
./demo-orchestrator.sh --scenario 1
```

### Option 2: Manual Execution
```bash
# Deploy the scenario
kubectl apply -f scenarios/01-credential-theft/attack-scripts.yaml
kubectl apply -f scenarios/01-credential-theft/manifests.yaml

# Wait for pods to be ready
kubectl wait --for=condition=Ready pod -l app.kubernetes.io/part-of=crowdstrike-demo --timeout=600s

# Wait for Metasploit installation (3-4 minutes)
while ! kubectl exec deployment/demo-server -- which msfconsole >/dev/null 2>&1; do
    echo "Waiting for Metasploit installation..."
    sleep 30
done

# Prepare and start attack
kubectl exec deployment/demo-server -- cp /scripts/post_exploit.template /home/ubuntu/tradecraft/post_exploit.rc

kubectl exec deployment/demo-server -- bash -c 'msfconsole -q -r /home/ubuntu/tradecraft/startup.rc -r - <<EOF &
sleep 120
exit -y
EOF
wait' &

# Wait for listener to establish
sleep 30

# Trigger reverse shell
kubectl exec deployment/demo-client -- /app/demo-scripts/connect-demo.sh &

# Wait for attack completion
sleep 90

# Check Falcon console for detections
```

### Option 3: Legacy Script (Backward Compatible)
```bash
./demo-auto.sh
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
kubectl apply -f scenarios/01-credential-theft/attack-scripts.yaml
kubectl rollout restart deployment/demo-server deployment/demo-client
```

## Monitoring and Validation

### Check Pod Status
```bash
kubectl get pods -l app.kubernetes.io/part-of=crowdstrike-demo
```

### View Server Logs
```bash
kubectl logs deployment/demo-server -f
```

### View Client Logs
```bash
kubectl logs deployment/demo-client -f
```

### Verify Metasploit Installation
```bash
kubectl exec deployment/demo-server -- msfconsole --version
```

### Check Falcon Detections
1. Log into CrowdStrike Falcon console
2. Navigate to Detections or Activity > Detections
3. Filter by hostname or time range
4. Expected detections should appear within 1-2 minutes

## Cleanup

### Automatic Cleanup (Recommended)
```bash
./demo-orchestrator.sh --cleanup --scenario 1
```

### Manual Cleanup
```bash
kubectl delete -f scenarios/01-credential-theft/manifests.yaml
kubectl delete -f scenarios/01-credential-theft/attack-scripts.yaml
```

### Complete Cleanup (All Demo Resources)
```bash
kubectl delete all,configmap,secret -l app.kubernetes.io/part-of=crowdstrike-demo
```

### AWS Cleanup (If Applicable)
```bash
# Delete the backdoor user created during demo
aws iam delete-access-key --user-name backdoor-user --access-key-id <KEY_ID>
aws iam detach-user-policy --user-name backdoor-user --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
aws iam delete-user --user-name backdoor-user
```

## Troubleshooting

### Pods Not Starting
**Issue**: Pods stuck in Pending or ContainerCreating state  
**Solution**: Check cluster resources and events
```bash
kubectl describe pod -l app.kubernetes.io/part-of=crowdstrike-demo
kubectl get events --sort-by='.lastTimestamp'
```

### Metasploit Installation Timeout
**Issue**: Metasploit taking too long to install  
**Solution**: Installation can take 3-5 minutes. Check logs:
```bash
kubectl logs deployment/demo-server -f
```

### Reverse Shell Not Connecting
**Issue**: Client cannot connect to server  
**Solution**: Verify service DNS and network connectivity
```bash
kubectl exec deployment/demo-client -- nslookup demo-server
kubectl exec deployment/demo-client -- nc -zv demo-server 4444
```

### No Falcon Detections
**Issue**: Expected detections not appearing in Falcon console  
**Solution**: 
- Verify Falcon sensor is running on nodes
- Check sensor connectivity to Falcon cloud
- Wait 2-3 minutes for detections to process
- Verify attack actually executed (check logs)

### AWS Commands Failing
**Issue**: AWS CLI commands return errors  
**Solution**: 
- This is expected if no AWS credentials are available
- Falcon will still detect the attempts
- For full demo, ensure pod has AWS IAM role attached

## MITRE ATT&CK Mapping

| Technique | ID | Tactic | Description |
|-----------|-----|--------|-------------|
| Exploit Public-Facing Application | T1190 | Initial Access | Simulated via container deployment |
| Command and Scripting Interpreter | T1059.004 | Execution | Bash reverse shell |
| OS Credential Dumping | T1003.008 | Credential Access | /etc/shadow, /etc/passwd |
| Unsecured Credentials | T1552.001 | Credential Access | SSH keys, config files |
| Cloud Instance Metadata API | T1552.005 | Credential Access | AWS metadata service |
| Valid Accounts | T1078.004 | Privilege Escalation | Cloud account abuse |
| Account Manipulation | T1098.001 | Persistence | Create backdoor IAM user |
| Cloud Account | T1087.004 | Discovery | AWS account enumeration |
| Cloud Infrastructure Discovery | T1580 | Discovery | S3, RDS enumeration |
| Escape to Host | T1611 | Privilege Escalation | Container escape via nsenter |

## Demo Tips

### For Executive Audiences (5-10 minutes)
- Focus on high-level attack flow
- Emphasize business impact (credential theft, AWS abuse)
- Show Falcon detection timeline
- Highlight automated response capabilities

### For Technical Audiences (15-20 minutes)
- Walk through each attack phase
- Explain MITRE ATT&CK techniques
- Show detailed Falcon detections
- Demonstrate investigation workflow
- Discuss detection logic and ML models

### For Hands-On Workshops
- Let participants modify attack scripts
- Have them create custom detection rules
- Practice incident response procedures
- Explore Falcon investigation features

## Safety Notes

⚠️ **Important Safety Considerations**:
- Only run in isolated test/demo environments
- Never run in production clusters
- Clean up all resources after demo
- Monitor resource consumption
- Delete any AWS resources created
- Review and understand all commands before execution

## Related Scenarios

- **Scenario 02**: Cryptomining Operation - Resource abuse attacks
- **Scenario 03**: Container Escape & Lateral Movement - Advanced breakout techniques
- **Scenario 04**: Supply Chain Attack - Backdoored container images

## References

- [MITRE ATT&CK for Containers](https://attack.mitre.org/matrices/enterprise/containers/)
- [CrowdStrike Falcon Documentation](https://falcon.crowdstrike.com/documentation/)
- [Kubernetes Security Best Practices](https://kubernetes.io/docs/concepts/security/)
- [AWS IAM Security Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
