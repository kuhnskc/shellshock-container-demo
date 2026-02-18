# CrowdStrike Multi-Scenario Security Demo Environment

A Kubernetes-based security demonstration platform featuring multiple attack scenarios designed for CrowdStrike Proof-of-Value (POV) testing. This environment simulates sophisticated attack chains including container escape, credential theft and more to demonstrate comprehensive security detection capabilities.

## 🎯 Overview

This demo platform provides a modular, extensible framework for demonstrating various attack scenarios in Kubernetes environments. Each scenario is self-contained and can be run independently, showcasing different attack techniques and MITRE ATT&CK tactics.

## 📁 Project Structure

```
shellshock-container-demo/
├── demo-orchestrator.sh          # Main orchestration script
├── utilities.sh                  # Common functions and helpers
├── scenarios/                    # Attack scenarios
│   ├── 01-credential-theft/      # Scenario 1 (READY)
│   │   ├── README.md             # Scenario documentation
│   │   ├── scenario-config.yaml  # Scenario metadata
│   │   ├── attack-scripts.yaml   # Attack scripts ConfigMap
│   │   └── manifests.yaml        # Kubernetes resources
│   └── 02-container-escape/      # Scenario 2 (READY)
│       ├── README.md             # Scenario documentation
│       ├── scenario-config.yaml  # Scenario metadata
│       ├── attack-scripts.yaml   # Attack scripts ConfigMap
│       └── manifests.yaml        # Kubernetes resources
└── README.md                     # This file
```

## 🚀 Quick Start

### Prerequisites

- Kubernetes cluster with `kubectl` access
- CrowdStrike Falcon sensor deployed on cluster nodes
- Internet access for package installation
- 4GB+ available memory in cluster

### Option 1: Interactive Menu (Recommended)

Run the orchestrator to see all available scenarios:

```bash
./demo-orchestrator.sh
```

This will display an interactive menu where you can select from available scenarios.

### Option 2: Run Specific Scenario

Execute a specific scenario directly:

```bash
./demo-orchestrator.sh --scenario 1
```

### List Available Scenarios

```bash
./demo-orchestrator.sh --list
```

### Scenario 1: Credential Theft Chain (READY)

**MITRE Chain**: T1190 → T1059 → T1003 → T1552 → T1078 → T1611

Demonstrates a complete attack chain:
- Bash reverse shell connection
- System credential harvesting (/etc/shadow, /etc/passwd)
- AWS credential enumeration and abuse
- Backdoor IAM user creation
- Privilege escalation tool downloads (LinPEAS, LSE)
- Container escape via nsenter

See [scenarios/01-credential-theft/README.md](scenarios/01-credential-theft/README.md) for detailed documentation.

### Scenario 2: Container Escape & Lateral Movement (READY)

**MITRE Chain**: T1610 → T1611 → T1068 → T1053 → T1021

Demonstrates advanced container escape techniques:
- Docker socket exploitation
- Host PID namespace escape
- Direct host filesystem access
- Privilege escalation via kernel exploits
- Persistence via systemd and cron
- Credential harvesting and lateral movement

See [scenarios/02-container-escape/README.md](scenarios/02-container-escape/README.md) for detailed documentation.

## 🎮 Usage Examples

### Interactive Mode

```bash
# Start the orchestrator
./demo-orchestrator.sh

# Select a scenario from the menu
# Follow the prompts
```

### Automated Mode

```bash
# Run scenario 1 without prompts
./demo-orchestrator.sh --scenario 1 --auto

# Run and auto-cleanup
./demo-orchestrator.sh --scenario 1 --auto && \
./demo-orchestrator.sh --cleanup --scenario 1
```

### Cleanup

```bash
# Cleanup specific scenario
./demo-orchestrator.sh --cleanup --scenario 1

# Cleanup all demo resources
./demo-orchestrator.sh --cleanup
```

## 🔧 Customizing Scenarios

### Modifying Existing Scenarios

1. Navigate to the scenario directory:
   ```bash
   cd scenarios/01-credential-theft
   ```

2. Edit the attack scripts:
   ```bash
   vim attack-scripts.yaml
   ```

3. Reapply the changes:
   ```bash
   kubectl apply -f attack-scripts.yaml
   kubectl rollout restart deployment/demo-server deployment/demo-client
   ```

### Creating New Scenarios

Basic structure:
```bash
scenarios/XX-scenario-name/
├── README.md                 # Scenario documentation
├── scenario-config.yaml      # Metadata and configuration
├── attack-scripts.yaml       # Attack scripts ConfigMap
└── manifests.yaml            # Kubernetes resources
```

Each scenario should follow the patterns established in the existing scenarios.

## 📊 Monitoring and Validation

### Check Pod Status

```bash
kubectl get pods -l app.kubernetes.io/part-of=crowdstrike-demo
```

### View Logs

```bash
# Server logs
kubectl logs deployment/demo-server -f

# Client logs
kubectl logs deployment/demo-client -f
```

### Falcon Console

1. Log into CrowdStrike Falcon console
2. Navigate to **Activity > Detections**
3. Filter by hostname or time range
4. Expected detections appear within 3-5 minutes

## 🛠️ Troubleshooting

### Pods Not Starting

```bash
kubectl describe pod -l app.kubernetes.io/part-of=crowdstrike-demo
kubectl get events --sort-by='.lastTimestamp'
```

### Metasploit Installation Timeout

Installation can take 3-5 minutes. Check progress:
```bash
kubectl logs deployment/demo-server -f
```

### No Falcon Detections

- Verify Falcon sensor is running on nodes
- Check sensor connectivity to Falcon cloud
- Wait 2-3 minutes for detection processing
- Verify attack executed successfully (check logs)

### Network Connectivity Issues

```bash
# Test DNS resolution
kubectl exec deployment/demo-client -- nslookup demo-server

# Test port connectivity
kubectl exec deployment/demo-client -- nc -zv demo-server 4444
```

## ⚠️ **Important Safety Notes**:

- Only run in isolated test/demo environments
- Never run in production clusters
- Clean up all resources after demos
- Monitor resource consumption
- Review and understand all commands before execution

## 📚 Documentation

- [scenarios/01-credential-theft/README.md](scenarios/01-credential-theft/README.md) - Scenario 1 details
- [scenarios/02-container-escape/README.md](scenarios/02-container-escape/README.md) - Scenario 2 details

## 🤝 Contributing

To add new scenarios:

1. Create scenario directory structure (follow existing patterns)
2. Implement required files (README, config, scripts, manifests)
3. Test thoroughly in isolated environment
4. Update scenario registry in `demo-orchestrator.sh`
5. Document expected detections and MITRE mappings

## ⚠️ Disclaimer

This tool is not officially supported by CrowdStrike and is provided as-is for educational and authorized security testing purposes only. Use at your own risk and only in environments where you have explicit permission to conduct security testing.

## 📝 License

This project is provided as-is for demonstration purposes.
