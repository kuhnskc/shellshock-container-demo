#!/bin/bash
# Common utilities for CrowdStrike Demo Orchestrator

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log() {
    echo -e "${CYAN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] ✓${NC} $1"
}

log_error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ✗${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] ⚠${NC} $1"
}

log_info() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] ℹ${NC} $1"
}

log_phase() {
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${MAGENTA}  $1${NC}"
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""
}

# Progress bar function
show_progress() {
    local duration=$1
    local message=$2
    local elapsed=0
    local bar_length=50
    
    while [ $elapsed -lt $duration ]; do
        local progress=$((elapsed * 100 / duration))
        local filled=$((progress * bar_length / 100))
        local empty=$((bar_length - filled))
        
        printf "\r${CYAN}${message}${NC} ["
        printf "%${filled}s" | tr ' ' '█'
        printf "%${empty}s" | tr ' ' '░'
        printf "] ${progress}%%"
        
        sleep 1
        elapsed=$((elapsed + 1))
    done
    
    printf "\r${CYAN}${message}${NC} ["
    printf "%${bar_length}s" | tr ' ' '█'
    printf "] 100%%\n"
}

# Kubernetes resource management
k8s_apply() {
    local file=$1
    log "Applying Kubernetes manifest: $file"
    if kubectl apply -f "$file" 2>&1 | tee /tmp/k8s_apply.log; then
        log_success "Successfully applied $file"
        return 0
    else
        log_error "Failed to apply $file"
        cat /tmp/k8s_apply.log
        return 1
    fi
}

k8s_delete() {
    local file=$1
    log "Deleting Kubernetes resources from: $file"
    if kubectl delete -f "$file" --ignore-not-found=true 2>&1; then
        log_success "Successfully deleted resources from $file"
        return 0
    else
        log_error "Failed to delete resources from $file"
        return 1
    fi
}

k8s_wait_for_pod() {
    local label=$1
    local timeout=${2:-600}
    log "Waiting for pods with label '$label' to be ready (timeout: ${timeout}s)..."
    if kubectl wait --for=condition=Ready pod -l "$label" --timeout="${timeout}s" 2>&1; then
        log_success "Pods are ready"
        return 0
    else
        log_error "Pods failed to become ready within timeout"
        return 1
    fi
}

k8s_check_pod_exists() {
    local label=$1
    kubectl get pods -l "$label" --no-headers 2>/dev/null | grep -q .
}

k8s_get_pod_status() {
    local label=$1
    kubectl get pods -l "$label" --no-headers 2>/dev/null | awk '{print $3}'
}

k8s_exec() {
    local deployment=$1
    shift
    local command="$@"
    kubectl exec "deployment/$deployment" -- bash -c "$command"
}

k8s_check_command_exists() {
    local deployment=$1
    local command=$2
    kubectl exec "deployment/$deployment" -- which "$command" >/dev/null 2>&1
}

# Scenario validation
validate_scenario_dir() {
    local scenario_dir=$1
    
    if [ ! -d "$scenario_dir" ]; then
        log_error "Scenario directory not found: $scenario_dir"
        return 1
    fi
    
    local required_files=("README.md" "attack-scripts.yaml" "scenario-config.yaml")
    for file in "${required_files[@]}"; do
        if [ ! -f "$scenario_dir/$file" ]; then
            log_error "Required file missing: $scenario_dir/$file"
            return 1
        fi
    done
    
    log_success "Scenario directory validated: $scenario_dir"
    return 0
}

# Parse YAML (simple key-value extraction)
parse_yaml_value() {
    local file=$1
    local key=$2
    grep "^[[:space:]]*${key}:" "$file" | sed 's/.*:[[:space:]]*//' | tr -d '"' | tr -d "'"
}

# Load scenario configuration
load_scenario_config() {
    local config_file=$1
    
    if [ ! -f "$config_file" ]; then
        log_error "Configuration file not found: $config_file"
        return 1
    fi
    
    # Export scenario metadata as environment variables
    export SCENARIO_ID=$(parse_yaml_value "$config_file" "id")
    export SCENARIO_NAME=$(parse_yaml_value "$config_file" "name")
    export SCENARIO_DISPLAY_NAME=$(parse_yaml_value "$config_file" "display_name")
    export SCENARIO_DIFFICULTY=$(parse_yaml_value "$config_file" "difficulty")
    export SCENARIO_DURATION=$(parse_yaml_value "$config_file" "duration")
    
    # Parse deployment names (under deployments: section)
    export DEPLOYMENT_SERVER=$(grep -A 2 "^deployments:" "$config_file" | grep "server:" | sed 's/.*:[[:space:]]*//' | tr -d '"' | tr -d "'")
    export DEPLOYMENT_CLIENT=$(grep -A 2 "^deployments:" "$config_file" | grep "client:" | sed 's/.*:[[:space:]]*//' | tr -d '"' | tr -d "'")
    
    log_info "Loaded scenario: $SCENARIO_DISPLAY_NAME"
    
    return 0
}

# Cleanup functions
cleanup_scenario() {
    local scenario_dir=$1
    log_phase "Cleaning up scenario resources"
    
    # Delete scenario-specific resources
    if [ -f "$scenario_dir/manifests.yaml" ]; then
        k8s_delete "$scenario_dir/manifests.yaml"
    fi
    
    if [ -f "$scenario_dir/attack-scripts.yaml" ]; then
        k8s_delete "$scenario_dir/attack-scripts.yaml"
    fi
    
    log_success "Cleanup completed"
}

cleanup_all() {
    log_phase "Cleaning up all demo resources"
    
    # Delete all resources with demo label
    kubectl delete all,configmap,secret -l app.kubernetes.io/part-of=crowdstrike-demo --ignore-not-found=true
    
    log_success "All resources cleaned up"
}

# Falcon detection helpers
check_falcon_detections() {
    log_info "Check CrowdStrike Falcon console for detections"
    log_info "Expected detections should appear within 1-2 minutes"
}

# Confirmation prompts
confirm_action() {
    local message=$1
    local default=${2:-n}
    
    if [ "$default" = "y" ]; then
        local prompt="[Y/n]"
    else
        local prompt="[y/N]"
    fi
    
    read -p "$(echo -e ${YELLOW}${message}${NC}) ${prompt}: " response
    response=${response:-$default}
    
    case "$response" in
        [yY][eE][sS]|[yY]) 
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Timer functions
start_timer() {
    TIMER_START=$(date +%s)
}

stop_timer() {
    local end=$(date +%s)
    local duration=$((end - TIMER_START))
    local minutes=$((duration / 60))
    local seconds=$((duration % 60))
    log_info "Elapsed time: ${minutes}m ${seconds}s"
}

# Check prerequisites
check_prerequisites() {
    log_phase "Checking prerequisites"
    
    local missing_tools=()
    
    # Check for kubectl
    if ! command -v kubectl &> /dev/null; then
        missing_tools+=("kubectl")
    fi
    
    # Check kubectl connectivity
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        return 1
    fi
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        log_error "Missing required tools: ${missing_tools[*]}"
        return 1
    fi
    
    log_success "All prerequisites met"
    return 0
}

# Display banner
show_banner() {
    echo -e "${RED}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════════════════════════════════════╗
║                                                                                               ║
║     ██████╗██████╗  ██████╗ ██╗    ██╗██████╗ ███████╗████████╗██████╗ ██╗██╗  ██╗███████╗    ║
║    ██╔════╝██╔══██╗██╔═══██╗██║    ██║██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██║██║ ██╔╝██╔════╝    ║
║    ██║     ██████╔╝██║   ██║██║ █╗ ██║██║  ██║███████╗   ██║   ██████╔╝██║█████╔╝ █████╗      ║
║    ██║     ██╔══██╗██║   ██║██║███╗██║██║  ██║╚════██║   ██║   ██╔══██╗██║██╔═██╗ ██╔══╝      ║
║    ╚██████╗██║  ██║╚██████╔╝╚███╔███╔╝██████╔╝███████║   ██║   ██║  ██║██║██║  ██╗███████╗    ║
║     ╚═════╝╚═╝  ╚═╝ ╚═════╝  ╚══╝╚══╝ ╚═════╝ ╚══════╝   ╚═╝   ╚═╝  ╚═╝╚═╝╚═╝  ╚═╝╚══════╝    ║
║                                                                                               ║
║                                    Threat Lab - Kubernetes                                    ║
║                                                                                               ║
╚═══════════════════════════════════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

# Export functions for use in other scripts
export -f log log_success log_error log_warning log_info log_phase
export -f show_progress k8s_apply k8s_delete k8s_wait_for_pod
export -f k8s_check_pod_exists k8s_get_pod_status k8s_exec k8s_check_command_exists
export -f validate_scenario_dir parse_yaml_value load_scenario_config
export -f cleanup_scenario cleanup_all check_falcon_detections
export -f confirm_action start_timer stop_timer check_prerequisites show_banner
