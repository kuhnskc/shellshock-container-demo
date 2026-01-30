# Multi-Scenario Architecture Design

## Overview

This document outlines the architecture for enhancing the shellshock-container-demo project to support multiple attack scenarios as defined in SCENARIOS.md. The design maintains backward compatibility while providing a flexible, modular framework for demonstrating various Kubernetes security attack patterns.

## Current State

The project currently implements a single scenario focused on credential theft/shellshock with:
- Metasploit-based attack framework
- Kubernetes deployment (demo-server + demo-client pods)
- Automated orchestration via `demo-auto.sh`
- ConfigMap with attack scripts (`demo-scripts.yaml`)
- Single attack flow: reverse shell → credential theft → AWS abuse → container escape

## Design Goals

1. **Modularity**: Each scenario should be self-contained and independently executable
2. **Backward Compatibility**: Existing `demo-auto.sh` workflow must continue to work
3. **Extensibility**: Easy to add new scenarios without modifying core infrastructure
4. **Flexibility**: Support for running single scenarios, multiple scenarios, or custom sequences
5. **Documentation**: Clear documentation per scenario with MITRE ATT&CK mapping
6. **Maintainability**: Clean separation of concerns between scenarios and infrastructure

## Proposed Architecture

### Directory Structure

```
shellshock-container-demo/
├── scenarios/
│   ├── 01-credential-theft/          # Existing scenario (refactored)
│   │   ├── README.md                 # Scenario-specific documentation
│   │   ├── attack-scripts.yaml       # ConfigMap with attack scripts
│   │   ├── manifests.yaml            # Scenario-specific K8s resources
│   │   └── scenario-config.yaml      # Metadata and configuration
│   │
│   ├── 02-cryptomining/
│   │   ├── README.md
│   │   ├── attack-scripts.yaml
│   │   ├── manifests.yaml
│   │   └── scenario-config.yaml
│   │
│   ├── 03-container-escape/
│   │   ├── README.md
│   │   ├── attack-scripts.yaml
│   │   ├── manifests.yaml
│   │   └── scenario-config.yaml
│   │
│   ├── 04-supply-chain/
│   │   ├── README.md
│   │   ├── attack-scripts.yaml
│   │   ├── manifests.yaml
│   │   ├── Dockerfile.backdoored     # Malicious image
│   │   └── scenario-config.yaml
│   │
│   ├── 05-api-takeover/
│   │   ├── README.md
│   │   ├── attack-scripts.yaml
│   │   ├── manifests.yaml
│   │   └── scenario-config.yaml
│   │
│   ├── 06-dns-exfiltration/
│   │   ├── README.md
│   │   ├── attack-scripts.yaml
│   │   ├── manifests.yaml
│   │   └── scenario-config.yaml
│   │
│   └── 07-ransomware/
│       ├── README.md
│       ├── attack-scripts.yaml
│       ├── manifests.yaml
│       └── scenario-config.yaml
│
├── common/
│   ├── base-server.yaml              # Shared Metasploit server template
│   ├── base-client.yaml              # Shared victim container template
│   ├── utilities.sh                  # Shared bash functions
│   └── README.md                     # Common infrastructure docs
│
├── demo-orchestrator.sh              # New main orchestration script
├── demo-auto.sh                      # Legacy script (backward compatible)
├── demo-scripts.yaml                 # Legacy ConfigMap (backward compatible)
├── demo-server.yaml                  # Legacy server manifest
├── demo-client.yaml                  # Legacy client manifest
├── README.md                         # Main project documentation
├── SCENARIOS.md                      # Scenario portfolio documentation
└── ARCHITECTURE.md                   # This file
```

### Scenario Configuration Format

Each scenario includes a `scenario-config.yaml` file with standardized metadata:

```yaml
metadata:
  id: "02"
  name: "cryptomining"
  display_name: "Cryptomining Operation"
  difficulty: "easy"
  duration: "15-30 minutes"
  mitre_chain: "T1190 → T1610 → T1496 → T1078 → T1567"
  description: "Demonstrates cryptocurrency mining deployment via Kubernetes API exploitation"

requirements:
  kubernetes:
    - api_access
    - resource_limits_disabled
  network:
    - internet_access
    - outbound_mining_pool
  tools:
    - metasploit
    - xmrig

falcon_detections:
  expected_count: "10-15"
  severity: "critical"
  key_detections:
    - "Suspicious container image from unknown registry"
    - "Abnormal CPU utilization"
    - "Cryptocurrency mining behavior"
    - "Outbound connection to mining pool"
    - "Unauthorized pod deployment"

execution:
  phases:
    - name: "Initial Access"
      description: "Exploit misconfigured Kubernetes API"
      duration: 60
      mitre_techniques: ["T1190"]
      
    - name: "Execution"
      description: "Deploy mining container and execute XMRig"
      duration: 300
      mitre_techniques: ["T1610", "T1059.004"]
      
    - name: "Impact"
      description: "Resource hijacking and mining operations"
      duration: 600
      mitre_techniques: ["T1496"]
      
    - name: "Persistence"
      description: "Create CronJob for miner restart"
      duration: 120
      mitre_techniques: ["T1053.003", "T1543.003"]

cleanup:
  automatic: true
  resources:
    - "deployment/crypto-miner"
    - "cronjob/miner-restart"
    - "configmap/miner-config"
```

### Orchestration Script Design

#### New `demo-orchestrator.sh`

Main features:
- Interactive scenario selection menu
- Automated scenario execution
- Progress tracking and logging
- Falcon detection validation
- Cleanup and rollback capabilities
- Support for scenario sequences

```bash
#!/bin/bash
# CrowdStrike Multi-Scenario Demo Orchestrator

# Main menu
show_menu() {
    echo "================================"
    echo "CrowdStrike Attack Scenario Demo"
    echo "================================"
    echo "1. Credential Theft Chain (15 min) [ORIGINAL]"
    echo "2. Cryptomining Operation (20 min)"
    echo "3. Container Escape & Lateral Movement (25 min)"
    echo "4. Supply Chain Attack (30 min)"
    echo "5. Kubernetes API Takeover (30 min)"
    echo "6. DNS Exfiltration (25 min)"
    echo "7. Ransomware Simulation (35 min)"
    echo "8. Run All Scenarios (3+ hours)"
    echo "9. Custom Scenario Sequence"
    echo "0. Exit"
    echo "================================"
}

# Execute scenario
run_scenario() {
    local scenario_id=$1
    local scenario_dir="scenarios/$(printf "%02d" $scenario_id)-*"
    
    log "Loading scenario configuration..."
    # Load scenario-config.yaml
    # Deploy scenario-specific resources
    # Execute attack phases
    # Monitor Falcon detections
    # Cleanup
}
```

#### Legacy `demo-auto.sh` (Backward Compatible)

Wrapper that maintains existing behavior:

```bash
#!/bin/bash
# Legacy wrapper for backward compatibility
# Executes original credential theft scenario

echo "Running legacy demo (Credential Theft scenario)..."
./demo-orchestrator.sh --scenario 1 --auto
```

### Scenario Implementation Pattern

Each scenario follows a consistent implementation pattern:

#### 1. README.md
- Scenario overview and objectives
- MITRE ATT&CK technique mapping
- Prerequisites and requirements
- Expected Falcon detections
- Step-by-step execution guide
- Troubleshooting tips

#### 2. attack-scripts.yaml
- ConfigMap with scenario-specific scripts
- Metasploit resource files
- Post-exploitation commands
- Custom payloads and tools

#### 3. manifests.yaml
- Scenario-specific Kubernetes resources
- Custom pod configurations
- Service accounts and RBAC
- Network policies (if needed)

#### 4. scenario-config.yaml
- Metadata and configuration
- Execution parameters
- Detection expectations
- Cleanup instructions

### Common Infrastructure

#### base-server.yaml
Shared Metasploit server template with:
- Ubuntu-based container
- Metasploit Framework installation
- Common tools (nmap, netcat, etc.)
- Configurable via environment variables

#### base-client.yaml
Shared victim container template with:
- Vulnerable application base
- AWS CLI and cloud tools
- Monitoring and logging
- Configurable attack surface

#### utilities.sh
Shared bash functions:
- Logging and output formatting
- Kubernetes resource management
- Scenario validation
- Falcon detection checking
- Cleanup utilities

## Implementation Phases

### Phase 1: Foundation (Week 1)
**Priority: Critical**

Tasks:
1. Create directory structure
2. Refactor existing credential-theft scenario into modular format
3. Create common infrastructure components (base-server.yaml, base-client.yaml, utilities.sh)
4. Build demo-orchestrator.sh with scenario selection
5. Implement backward compatibility wrapper
6. Update main README.md

Deliverables:
- Working modular structure
- Scenario 01 (credential-theft) refactored
- Orchestrator with menu system
- Backward compatible demo-auto.sh

### Phase 2: Core Scenarios (Week 2)
**Priority: High**

Tasks:
1. Implement Scenario 02: Cryptomining Operation
   - XMRig deployment scripts
   - Resource consumption monitoring
   - Mining pool communication
   
2. Implement Scenario 03: Container Escape & Lateral Movement
   - Privileged container deployment
   - Docker socket exploitation
   - Host filesystem access
   - SSH lateral movement

Deliverables:
- Two additional working scenarios
- Comprehensive documentation per scenario
- Falcon detection validation

### Phase 3: Advanced Scenarios (Week 3-4)
**Priority: Medium**

Tasks:
1. Implement Scenario 04: Supply Chain Attack
   - Backdoored container image
   - CI/CD simulation
   - Credential harvesting
   
2. Implement Scenario 05: Kubernetes API Takeover
   - Token theft
   - RBAC escalation
   - Admission controller bypass

Deliverables:
- Two advanced scenarios
- Custom container images
- Complex attack chains

### Phase 4: Specialized Scenarios (Week 5-6)
**Priority: Low**

Tasks:
1. Implement Scenario 06: DNS Exfiltration
   - DNS tunneling tools (dnscat2, iodine)
   - Data encoding and chunking
   - Authoritative DNS server setup
   
2. Implement Scenario 07: Ransomware Simulation
   - Container escape
   - File encryption (test data only)
   - Ransom note generation
   - Safety measures and rollback

Deliverables:
- Two specialized scenarios
- Advanced evasion techniques
- Comprehensive safety measures

## Scenario Portfolio

### Tier 1: Must-Have Scenarios (Core Detection Coverage)
1. ✅ **Credential Theft Chain** (Original - T1003 focused)
2. 🔄 **Cryptomining Operation** (Resource abuse, common threat)
3. 🔄 **Container Escape & Lateral Movement** (Classic Kubernetes attack)

### Tier 2: Advanced Scenarios (Comprehensive Coverage)
4. 📋 **Supply Chain Attack** (Modern, sophisticated)
5. 📋 **Kubernetes API Takeover** (Control plane attack)

### Tier 3: Specialized Scenarios (Complete Portfolio)
6. 📋 **DNS Exfiltration** (Evasion techniques)
7. 📋 **Ransomware Simulation** (High impact, business risk)

Legend:
- ✅ Implemented
- 🔄 In Progress
- 📋 Planned

## Usage Examples

### Run Single Scenario (Interactive)
```bash
./demo-orchestrator.sh
# Select scenario from menu
```

### Run Single Scenario (Automated)
```bash
./demo-orchestrator.sh --scenario 2 --auto
```

### Run Multiple Scenarios
```bash
./demo-orchestrator.sh --scenarios 1,2,3 --auto
```

### Run All Scenarios
```bash
./demo-orchestrator.sh --all --auto
```

### Legacy Mode (Backward Compatible)
```bash
./demo-auto.sh
# Runs original credential theft scenario
```

### Custom Sequence
```bash
./demo-orchestrator.sh --sequence "2,3,1" --delay 300
# Runs cryptomining, then container escape, then credential theft
# with 5-minute delay between scenarios
```

## Falcon Detection Matrix

| Scenario | Expected Detections | Severity | Alert Volume | Investigation Complexity |
|----------|-------------------|----------|--------------|-------------------------|
| Credential Theft | 8-12 | High | Medium | Low |
| Cryptomining | 10-15 | Critical | High | Low |
| Container Escape | 12-18 | Critical | High | Medium |
| Supply Chain | 15-20 | Critical | Medium | High |
| API Takeover | 10-14 | Critical | Medium | High |
| DNS Exfiltration | 6-10 | Medium-High | Low | High |
| Ransomware | 20-25 | Critical | Very High | Medium |

## Demo Flow Recommendations

### 30-Minute Executive Demo
1. **Cryptomining** (5 min) - Easy to understand, high impact
2. **Container Escape** (10 min) - Shows technical depth
3. **Credential Theft** (5 min) - Common attack
4. **Falcon Response** (10 min) - Show detections, correlation, response

### 60-Minute Technical Demo
1. **Credential Theft** (15 min) - Full chain
2. **Cryptomining** (10 min) - Resource impact
3. **Container Escape** (15 min) - Privilege escalation
4. **Supply Chain** (10 min) - Modern threat
5. **Falcon Deep Dive** (10 min) - Detection engine, ML, correlation

### Half-Day Workshop
- All 7 scenarios
- Hands-on exercises
- Detection tuning
- Response playbooks
- Custom scenario development

## Benefits of This Architecture

### For Users
- ✅ **Flexibility**: Choose scenarios based on customer needs
- ✅ **Comprehensive**: Cover full spectrum of Kubernetes threats
- ✅ **Educational**: Clear MITRE ATT&CK mapping per scenario
- ✅ **Realistic**: Production-like attack patterns
- ✅ **Safe**: Isolated, controlled environment

### For Developers
- ✅ **Modular**: Easy to add/modify scenarios
- ✅ **Maintainable**: Clear separation of concerns
- ✅ **Testable**: Independent scenario validation
- ✅ **Documented**: Comprehensive per-scenario docs
- ✅ **Extensible**: Plugin-like architecture

### For CrowdStrike POV
- ✅ **Versatile**: Multiple demo options for different audiences
- ✅ **Impressive**: Showcase comprehensive detection capabilities
- ✅ **Customizable**: Tailor demos to customer environment
- ✅ **Professional**: Production-quality tooling
- ✅ **Scalable**: Easy to expand scenario portfolio

## Technical Considerations

### Kubernetes Requirements
- Cluster with kubectl access
- Namespace isolation support
- Resource quota management
- Network policy support (optional)
- Persistent volume support (for some scenarios)

### Security Considerations
- Run in isolated test clusters only
- Implement proper cleanup procedures
- Use test data for sensitive operations
- Document safety measures per scenario
- Provide rollback capabilities

### Performance Considerations
- Scenario execution time estimates
- Resource consumption monitoring
- Concurrent scenario limitations
- Cleanup between scenarios
- Log management and rotation

## Future Enhancements

### Short Term
- Web-based dashboard for scenario selection
- Real-time Falcon detection correlation
- Automated report generation
- Video recording of demo execution

### Medium Term
- Multi-cloud support (AWS, Azure, GCP)
- Custom scenario builder
- Integration with CI/CD pipelines
- Terraform/Helm deployment options

### Long Term
- AI-powered attack variation
- Automated detection validation
- Customer environment simulation
- Red team exercise framework

## Conclusion

This architecture provides a robust, flexible foundation for demonstrating multiple Kubernetes security attack scenarios. The modular design ensures maintainability and extensibility while the backward compatibility preserves existing workflows. The phased implementation approach allows for iterative development and validation of each scenario.

The result is a professional, comprehensive security demonstration platform that showcases CrowdStrike Falcon's detection capabilities across the full spectrum of Kubernetes threats.
