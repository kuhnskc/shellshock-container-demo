## Attack Scenario Portfolio

### **Scenario 1: Cryptomining Operation** (High Impact, Common)
**MITRE Chain**: T1190 → T1610 → T1496 → T1078 → T1567

name: cryptominer-deployment
difficulty: Easy
duration: 15-30 minutes
falcon_detections: High confidence

attack_flow:
  1. initial-access:
    - T1190: Exploit misconfigured Kubernetes API
    - Deploy pod with no resource limits
  
  2. execution:
    - T1610: Deploy container from malicious registry
    - T1059.004: Execute XMRig miner via bash
  
  3. impact:
    - T1496: Resource hijacking (CPU spike to 100%)
    - Mine Monero to external pool
  
  4. persistence:
    - T1053.003: Create CronJob for miner restart
    - T1543.003: DaemonSet deployment across nodes
  
  5. defense-evasion:
    - T1078.004: Use legitimate service account
    - T1562.001: Disable resource monitoring
  
  6. exfiltration:
    - T1567.002: Mining pool communication

metasploit_modules:
  - exploit/linux/http/kubernetes_api_deploy
  - post/linux/gather/enum_system
  - auxiliary/scanner/http/kubernetes_enum

custom_tools:
  - XMRig binary
  - Pool configuration
  - Resource consumption script

falcon_detections:
  - Suspicious container image from unknown registry
  - Abnormal CPU utilization
  - Cryptocurrency mining behavior
  - Outbound connection to mining pool
  - Unauthorized pod deployment

### **Scenario 2: Supply Chain Attack** (Advanced, Trending)
**MITRE Chain**: T1195 → T1525 → T1078 → T1021 → T1530

name: malicious-image-supply-chain
difficulty: Medium
duration: 20-40 minutes
falcon_detections: Critical

attack_flow:
  1. initial-access:
    - T1195.002: Compromised container image in CI/CD
    - Backdoored base image in private ECR
  
  2. execution:
    - T1204.003: User deploys "trusted" image
    - T1059.004: Backdoor activates on container start
  
  3. persistence:
    - T1525: Implant in container image layers
    - T1543.003: Init container with backdoor
  
  4. credential-access:
    - T1552.007: Extract Kubernetes secrets
    - T1552.001: Steal AWS IAM credentials from metadata
    - T1528: Steal cloud credentials
  
  5. lateral-movement:
    - T1078.004: Use stolen service account tokens
    - T1021.007: Deploy to other namespaces
  
  6. collection:
    - T1530: Access S3 buckets with stolen credentials
    - T1213: Data from information repositories
  
  7. exfiltration:
    - T1537: Transfer data to cloud account
    - T1567.002: Exfil to attacker S3 bucket

implementation:
  - Create backdoored Docker image
  - Inject reverse shell in ENTRYPOINT
  - Add AWS credential harvester
  - Implement beacon to C2
  
metasploit_modules:
  - exploit/multi/handler (for reverse shell)
  - post/linux/gather/enum_containers
  - post/cloud/aws/enum_iam
  
falcon_detections:
  - Suspicious container image behavior
  - Unexpected network connections from container
  - AWS credential access from container
  - Lateral movement via service accounts
  - Data exfiltration to external cloud storage

### **Scenario 3: Ransomware Simulation** (High Impact)
**MITRE Chain**: T1190 → T1611 → T1486 → T1490 → T1657

name: kubernetes-ransomware
difficulty: Hard
duration: 30-45 minutes
falcon_detections: Critical

attack_flow:
  1. initial-access:
    - T1190: Exploit vulnerable ingress controller
    - T1133: Compromised kubectl access
  
  2. privilege-escalation:
    - T1611: Container escape to host
    - T1068: Kernel exploit (DirtyCow simulation)
  
  3. persistence:
    - T1053.003: Malicious CronJob
    - T1098.001: Create backdoor service account
  
  4. discovery:
    - T1083: Enumerate persistent volumes
    - T1613: Container and resource discovery
    - T1046: Scan for database services
  
  5. lateral-movement:
    - T1021.004: SSH to worker nodes
    - Deploy encryption pods to all nodes
  
  6. impact:
    - T1486: Encrypt persistent volume data
    - T1490: Delete volume snapshots
    - T1657: Financial theft (ransom demand)
    - T1499: Endpoint DoS (stop critical pods)
  
  7. command-and-control:
    - T1071.001: Web-based C2 for ransom payment
    - T1573: Encrypted C2 channel

implementation:
  - Container escape exploit
  - File encryption script (test files only!)
  - PV enumeration tool
  - Ransom note generator
  - Snapshot deletion script

metasploit_modules:
  - exploit/linux/local/cve_2016_5195_dirtycow
  - post/linux/gather/mount_cifs_creds
  - auxiliary/scanner/ssh/ssh_enumusers

safety_measures:
  - Only encrypt test data
  - Backup before running
  - Clear rollback procedure
  - Isolated test namespace

falcon_detections:
  - Container escape attempt
  - Kernel exploit behavior
  - Mass file encryption
  - Snapshot deletion
  - Ransom note creation
  - Suspicious lateral movement

### **Scenario 4: Data Exfiltration via DNS Tunneling** (Stealthy)
**MITRE Chain**: T1078 → T1087 → T1552 → T1048 → T1071

name: dns-exfiltration
difficulty: Medium
duration: 20-35 minutes
falcon_detections: Medium-High (tests evasion detection)

attack_flow:
  1. initial-access:
    - T1078.004: Compromised service account token
    - Low-privilege pod deployment
  
  2. discovery:
    - T1087.004: Cloud account discovery
    - T1613: Container enumeration
    - T1082: System information discovery
  
  3. credential-access:
    - T1552.007: Kubernetes secrets enumeration
    - T1552.005: Cloud instance metadata API
    - T1552.001: SSH keys from mounted volumes
  
  4. collection:
    - T1005: Data from local system
    - T1074.001: Local data staging
    - T1560.001: Archive collected data
  
  5. exfiltration:
    - T1048.003: Exfiltration over unencrypted protocol
    - T1071.004: DNS tunneling
    - T1030: Data transfer size limits (chunking)
  
  6. defense-evasion:
    - T1027: Obfuscated data in DNS queries
    - T1070.004: File deletion after exfil

implementation:
  - DNS tunneling tool (dnscat2, iodine)
  - Data encoding/chunking script
  - Authoritative DNS server (attacker-controlled)
  - Slow exfil to avoid detection

metasploit_modules:
  - auxiliary/server/dns/spoofed_dns
  - post/multi/gather/dns_bruteforce
  - Custom DNS tunneling module

tools:
  - dnscat2 client in container
  - iodine for DNS tunnel
  - Base64 encoding for data

falcon_detections:
  - Unusual DNS query patterns
  - High volume DNS requests
  - DNS queries to suspicious domains
  - Data encoding in DNS
  - Beaconing behavior

### **Scenario 5: Kubernetes API Server Attack** (Advanced)
**MITRE Chain**: T1212 → T1550 → T1098 → T1484 → T1070

name: k8s-api-takeover
difficulty: Hard
duration: 25-40 minutes
falcon_detections: Critical

attack_flow:
  1. initial-access:
    - T1212: Exploitation for credential access
    - Steal service account token from pod
  
  2. privilege-escalation:
    - T1550.001: Use stolen token
    - T1078.004: Escalate to cluster-admin
  
  3. persistence:
    - T1098.001: Create malicious service account
    - T1098.003: Add SSH keys to nodes
    - T1136.003: Create cloud account (IAM role)
  
  4. defense-evasion:
    - T1484.001: Modify admission controllers
    - T1562.008: Disable cloud logs
    - T1070.003: Clear kubectl history
  
  5. impact:
    - T1531: Account access removal (delete admin SA)
    - T1485: Data destruction (delete deployments)
    - T1489: Service stop (critical workloads)

implementation:
  - Token theft from pod filesystem
  - kubectl privilege escalation
  - RBAC manipulation
  - Admission webhook bypass
  - Audit log tampering

metasploit_modules:
  - exploit/multi/http/kubernetes_api_rce
  - post/linux/gather/kubernetes_credentials
  - Custom RBAC escalation module

falcon_detections:
  - Unauthorized API access
  - RBAC policy changes
  - Service account creation
  - Admission controller modification
  - Audit log tampering
  - Mass resource deletion

### **Scenario 6: Container Breakout & Host Compromise** (Classic)
**MITRE Chain**: T1610 → T1611 → T1068 → T1053 → T1021

name: container-escape-lateral-movement
difficulty: Medium-Hard
duration: 20-35 minutes
falcon_detections: Critical

attack_flow:
  1. execution:
    - T1610: Deploy privileged container
    - T1059.004: Execute escape payload
  
  2. privilege-escalation:
    - T1611: Escape to host via:
      - Mounted docker.sock
      - Host PID namespace
      - Privileged flag abuse
    - T1068: Exploit host kernel vulnerability
  
  3. persistence:
    - T1053.006: Systemd timer on host
    - T1543.002: Systemd service creation
    - T1037.004: RC scripts modification
  
  4. lateral-movement:
    - T1021.004: SSH to other nodes
    - T1021.002: SMB/Windows admin shares (hybrid)
    - Deploy containers on other nodes
  
  5. collection:
    - T1005: Host filesystem access
    - T1552.001: SSH keys from all users
    - T1003.008: /etc/shadow from host

implementation:
  - Privileged pod manifest
  - Docker socket mount
  - Host namespace access
  - Kernel exploit (CVE simulation)
  - SSH key harvesting

metasploit_modules:
  - exploit/linux/local/docker_daemon_privilege_escalation
  - exploit/linux/local/cve_2022_0847_dirtypipe
  - post/linux/gather/enum_system
  - auxiliary/scanner/ssh/ssh_login

falcon_detections:
  - Privileged container deployment
  - Container escape attempt
  - Host filesystem access from container
  - Kernel exploit behavior
  - Unauthorized SSH access
  - Lateral movement to other nodes

## Complete Scenario Portfolio Recommendation

### **Tier 1: Must-Have Scenarios** (Core Detection Coverage)
1. ✅ **Credential Theft Chain** (Your original - T1003 focused)
2. ✅ **Cryptomining Operation** (Resource abuse, common threat)
3. ✅ **Container Escape & Lateral Movement** (Classic Kubernetes attack)

### **Tier 2: Advanced Scenarios** (Comprehensive Coverage)
4. ✅ **Supply Chain Attack** (Modern, sophisticated)
5. ✅ **Kubernetes API Takeover** (Control plane attack)

### **Tier 3: Specialized Scenarios** (Complete Portfolio)
6. ✅ **DNS Exfiltration** (Evasion techniques)
7. ✅ **Ransomware Simulation** (High impact, business risk)

---

## Implementation Strategy

### **Phase 1: Foundation **
```bash
scenarios/
├── 01-credential-theft/
│   ├── metasploit-rc/
│   ├── k8s-manifests/
│   └── README.md
├── 02-cryptomining/
└── 03-container-escape/
```

### **Phase 2: Advanced **
```bash
scenarios/
├── 04-supply-chain/
└── 05-api-takeover/
```

### **Phase 3: Specialized **
```bash
scenarios/
├── 06-dns-exfiltration/
└── 07-ransomware/
```

---

## Metasploit Automation Framework

```ruby
# scenarios/orchestrator.rb
class KubernetesAttackOrchestrator
  SCENARIOS = {
    credential_theft: {
      modules: [
        'exploit/linux/http/kubernetes_api_deploy',
        'post/linux/gather/hashdump',
        'post/linux/gather/enum_configs'
      ],
      duration: 900, # 15 minutes
      severity: 'high'
    },
    
    cryptomining: {
      modules: [
        'exploit/multi/http/kubernetes_api_rce',
        'payload/linux/x64/meterpreter/reverse_tcp'
      ],
      custom_payloads: ['xmrig_miner.sh'],
      duration: 1800,
      severity: 'critical'
    },
    
    container_escape: {
      modules: [
        'exploit/linux/local/docker_daemon_privilege_escalation',
        'exploit/linux/local/cve_2022_0847_dirtypipe'
      ],
      duration: 1200,
      severity: 'critical'
    }
  }
  
  def run_scenario(name, target_cluster)
    # Orchestration logic
  end
end
```

## Falcon Detection Matrix

| Scenario | Detections Expected | Severity | Alert Volume | Investigation Complexity |
|----------|-------------------|----------|--------------|-------------------------|
| Credential Theft | 8-12 | High | Medium | Low |
| Cryptomining | 10-15 | Critical | High | Low |
| Container Escape | 12-18 | Critical | High | Medium |
| Supply Chain | 15-20 | Critical | Medium | High |
| API Takeover | 10-14 | Critical | Medium | High |
| DNS Exfiltration | 6-10 | Medium-High | Low | High |
| Ransomware | 20-25 | Critical | Very High | Medium |

## Demo Flow Recommendation

### **30-Minute Executive Demo**
1. Cryptomining (5 min) - Easy to understand, high impact
2. Container Escape (10 min) - Shows technical depth
3. Credential Theft (5 min) - Common attack
4. Falcon Response (10 min) - Show detections, correlation, response

### **60-Minute Technical Demo**
1. Credential Theft (15 min) - Full chain
2. Cryptomining (10 min) - Resource impact
3. Container Escape (15 min) - Privilege escalation
4. Supply Chain (10 min) - Modern threat
5. Falcon Deep Dive (10 min) - Detection engine, ML, correlation

### **Half-Day Workshop**
- All 7 scenarios
- Hands-on exercises
- Detection tuning
- Response playbooks
- Custom scenario development
