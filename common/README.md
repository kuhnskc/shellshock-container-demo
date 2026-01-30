# Common Infrastructure Components

This directory contains shared infrastructure components used across all attack scenarios in the CrowdStrike demo environment.

## Files

### `utilities.sh`
Shared bash functions and utilities for scenario orchestration:
- **Logging functions**: Colored output for different log levels (info, success, error, warning)
- **Kubernetes helpers**: Resource management, pod status checking, command execution
- **Scenario validation**: Directory structure and configuration validation
- **Cleanup functions**: Resource cleanup and rollback capabilities
- **Progress tracking**: Timer functions and progress bars
- **Prerequisites checking**: Validate required tools and cluster connectivity

Usage:
```bash
source common/utilities.sh
log "Starting scenario..."
k8s_apply "manifests.yaml"
```

### `base-server.yaml`
Shared Metasploit attack server deployment template:
- Ubuntu 22.04 base image
- Metasploit Framework installation
- Ruby environment setup
- Common penetration testing tools (nmap, netcat, etc.)
- ConfigMap volume mount for attack scripts
- Service exposure on ports 4444 (Metasploit) and 8080 (HTTP)

Resource allocation:
- Requests: 2Gi memory, 1 CPU
- Limits: 4Gi memory, 2 CPU

### `base-client.yaml`
Shared victim container deployment template:
- Ubuntu 22.04 base image
- AWS CLI pre-installed
- Python 3 environment
- Basic networking and debugging tools
- Service account with limited RBAC permissions
- ConfigMap volume mount for demo scripts

Resource allocation:
- Requests: 512Mi memory, 0.25 CPU
- Limits: 1Gi memory, 0.5 CPU

## Usage in Scenarios

Scenarios can reference these base templates and customize them as needed:

```yaml
# In scenario manifests.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
- ../../common/base-server.yaml
- ../../common/base-client.yaml

# Add scenario-specific customizations
patchesStrategicMerge:
- custom-patches.yaml
```

Or copy and modify directly for scenario-specific requirements.

## Customization

### Server Customization
To add scenario-specific tools to the attack server:
1. Copy `base-server.yaml` to your scenario directory
2. Add installation commands in the container args section
3. Update resource limits if needed

### Client Customization
To modify the victim container:
1. Copy `base-client.yaml` to your scenario directory
2. Add required packages or configurations
3. Adjust RBAC permissions if needed for the scenario

## Labels

All resources use consistent labels for management:
- `app.kubernetes.io/part-of: crowdstrike-demo` - Identifies demo resources
- `app.kubernetes.io/component: attack-server` or `victim` - Component type
- `app.kubernetes.io/name: demo-server` or `demo-client` - Resource name

These labels enable easy cleanup:
```bash
kubectl delete all,configmap,secret -l app.kubernetes.io/part-of=crowdstrike-demo
```

## Best Practices

1. **Always use utilities.sh functions** for consistent logging and error handling
2. **Validate scenarios** before execution using `validate_scenario_dir`
3. **Clean up resources** after each scenario using `cleanup_scenario`
4. **Check prerequisites** before starting with `check_prerequisites`
5. **Use proper resource limits** to prevent cluster resource exhaustion
6. **Label all resources** consistently for easy management

## Troubleshooting

### Server pod not starting
- Check resource availability in cluster
- Verify Metasploit installation logs: `kubectl logs deployment/demo-server`
- Increase timeout if installation is slow

### Client pod not ready
- Check AWS CLI installation: `kubectl exec deployment/demo-client -- aws --version`
- Verify ConfigMap is mounted: `kubectl exec deployment/demo-client -- ls /scripts`

### Network connectivity issues
- Verify service DNS resolution: `kubectl exec deployment/demo-client -- nslookup demo-server`
- Check service endpoints: `kubectl get endpoints demo-server`

## Security Considerations

⚠️ **Important**: These components are designed for isolated test environments only.

- The attack server has significant capabilities and should never be deployed in production
- The victim container has intentionally limited RBAC permissions
- All resources should be deployed in a dedicated namespace
- Clean up all resources after testing
- Monitor resource consumption during demos

## Contributing

When adding new common components:
1. Document the component in this README
2. Follow existing naming conventions
3. Use consistent labels
4. Add appropriate resource limits
5. Include usage examples
6. Test with multiple scenarios
