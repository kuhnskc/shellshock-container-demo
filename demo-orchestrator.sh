#!/usr/bin/env bash
# CrowdStrike Multi-Scenario Demo Orchestrator
# Main orchestration script for running multiple attack scenarios

set -euo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Source utilities
source common/utilities.sh

# Configuration
SCENARIOS_DIR="scenarios"
AUTO_MODE=false
SCENARIO_ID=""
CLEANUP_ONLY=false
LIST_SCENARIOS=false

# Scenario metadata
declare -A SCENARIOS=(
    ["1"]="01-credential-theft|Credential Theft Chain|15-20 min|Medium|ORIGINAL"
    ["2"]="02-cryptomining|Cryptomining Operation|20-30 min|Easy|PLANNED"
    ["3"]="03-container-escape|Container Escape & Lateral Movement|25-35 min|Medium-Hard|READY"
    ["4"]="04-supply-chain|Supply Chain Attack|30-40 min|Medium|PLANNED"
    ["5"]="05-api-takeover|Kubernetes API Takeover|25-40 min|Hard|PLANNED"
    ["6"]="06-dns-exfiltration|DNS Exfiltration|20-35 min|Medium|PLANNED"
    ["7"]="07-ransomware|Ransomware Simulation|30-45 min|Hard|PLANNED"
)

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --scenario|-s)
                SCENARIO_ID="$2"
                shift 2
                ;;
            --auto|-a)
                AUTO_MODE=true
                shift
                ;;
            --cleanup|-c)
                CLEANUP_ONLY=true
                shift
                ;;
            --list|-l)
                LIST_SCENARIOS=true
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

# Show help
show_help() {
    cat << EOF
CrowdStrike Multi-Scenario Demo Orchestrator

Usage: $0 [OPTIONS]

Options:
    --scenario, -s <id>    Run specific scenario by ID (1-7)
    --auto, -a             Run in automatic mode (no prompts)
    --cleanup, -c          Cleanup resources only
    --list, -l             List all available scenarios
    --help, -h             Show this help message

Examples:
    $0                     # Interactive mode with menu
    $0 --scenario 1        # Run scenario 1 interactively
    $0 --scenario 1 --auto # Run scenario 1 automatically
    $0 --cleanup           # Cleanup all resources
    $0 --list              # List available scenarios

EOF
}

# List scenarios
list_scenarios() {
    log_phase "Available Scenarios"
    
    for id in $(echo "${!SCENARIOS[@]}" | tr ' ' '\n' | sort -n); do
        IFS='|' read -r dir name duration difficulty status <<< "${SCENARIOS[$id]}"
        
        local status_icon
        case $status in
            ORIGINAL) status_icon="✅" ;;
            PLANNED) status_icon="📋" ;;
            *) status_icon="🔄" ;;
        esac
        
        echo -e "${CYAN}$id.${NC} ${GREEN}$name${NC}"
        echo "   Duration: $duration | Difficulty: $difficulty | Status: $status_icon $status"
        echo ""
    done
}

# Show interactive menu
show_menu() {
    show_banner
    
    echo -e "${MAGENTA}Available Attack Scenarios:${NC}"
    echo ""
    
    for id in $(echo "${!SCENARIOS[@]}" | tr ' ' '\n' | sort -n); do
        IFS='|' read -r dir name duration difficulty status <<< "${SCENARIOS[$id]}"
        
        local status_badge=""
        case $status in
            ORIGINAL|READY) status_badge="${GREEN}[Ready]${NC}" ;;
            PLANNED) status_badge="${YELLOW}[Planned]${NC}" ;;
            *) status_badge="${BLUE}[In Progress]${NC}" ;;
        esac
        
        printf "${CYAN}%s.${NC} %-45s ${status_badge}\n" "$id" "$name"
    done
    
    echo ""
    echo -e "${CYAN}0.${NC} Exit"
    echo ""
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════${NC}"
    echo ""
}

# Get scenario directory
get_scenario_dir() {
    local id=$1
    IFS='|' read -r dir name duration difficulty status <<< "${SCENARIOS[$id]}"
    echo "$SCENARIOS_DIR/$dir"
}

# Validate scenario
validate_scenario() {
    local id=$1
    
    if [[ ! ${SCENARIOS[$id]+_} ]]; then
        log_error "Invalid scenario ID: $id"
        return 1
    fi
    
    local scenario_dir=$(get_scenario_dir "$id")
    
    if [[ ! -d "$scenario_dir" ]]; then
        log_error "Scenario directory not found: $scenario_dir"
        IFS='|' read -r dir name duration difficulty status <<< "${SCENARIOS[$id]}"
        if [[ "$status" == "PLANNED" ]]; then
            log_warning "This scenario is planned but not yet implemented"
        fi
        return 1
    fi
    
    validate_scenario_dir "$scenario_dir"
}

# Run scenario
run_scenario() {
    local id=$1
    local scenario_dir=$(get_scenario_dir "$id")
    
    IFS='|' read -r dir name duration difficulty status <<< "${SCENARIOS[$id]}"
    
    log_phase "Starting Scenario $id: $name"
    
    # Load scenario configuration
    load_scenario_config "$scenario_dir/scenario-config.yaml"
    
    # Start timer
    start_timer
    
    # Phase 1: Deploy ConfigMap and resources
    log_phase "Phase 1: Deploying Infrastructure"
    
    # Clean up any existing deployments to avoid selector immutability issues
    log "Cleaning up existing deployments..."
    kubectl delete deployment -l app.kubernetes.io/part-of=crowdstrike-demo --ignore-not-found=true 2>/dev/null || true
    
    k8s_apply "$scenario_dir/attack-scripts.yaml" || return 1
    k8s_apply "$scenario_dir/manifests.yaml" || return 1
    
    # Phase 2: Wait for pods to be ready
    log_phase "Phase 2: Waiting for Pods"
    k8s_wait_for_pod "app.kubernetes.io/part-of=crowdstrike-demo" 600 || return 1
    
    # Phase 3: Wait for Metasploit installation
    log_phase "Phase 3: Installing Attack Framework"
    log "This may take 3-5 minutes..."
    
    local max_wait=600
    local elapsed=0
    while ! k8s_check_command_exists "$DEPLOYMENT_SERVER" "msfconsole"; do
        if [ $elapsed -ge $max_wait ]; then
            log_error "Metasploit installation timeout"
            return 1
        fi
        log "Still installing... (${elapsed}s / ${max_wait}s)"
        sleep 30
        elapsed=$((elapsed + 30))
    done
    log_success "Metasploit Framework installed"
    
    # Phase 4: Prepare and execute attack
    log_phase "Phase 4: Executing Attack Scenario"
    
    log "Preparing post-exploitation script..."
    k8s_exec "$DEPLOYMENT_SERVER" "cp /scripts/post_exploit.template /home/ubuntu/tradecraft/post_exploit.rc"
    
    log "Starting Metasploit listener..."
    kubectl exec "deployment/$DEPLOYMENT_SERVER" -- bash -c 'msfconsole -q -r /home/ubuntu/tradecraft/startup.rc -r - <<EOF &
sleep 120
exit -y
EOF
wait' >/dev/null 2>&1 &
    
    log "Waiting for listener to establish..."
    sleep 30
    
    log "Triggering reverse shell connection..."
    kubectl exec "deployment/$DEPLOYMENT_CLIENT" -- /app/demo-scripts/connect-demo.sh >/dev/null 2>&1 &
    
    log_success "Attack initiated - post-exploitation running automatically"
    
    # Phase 5: Monitor attack progress
    log_phase "Phase 5: Attack in Progress"
    show_progress 90 "Running attack chain"
    
    log_success "Attack scenario completed"
    
    # Stop timer
    stop_timer
    
    # Phase 6: Falcon detection check
    log_phase "Phase 6: Falcon Detection Validation"
    check_falcon_detections
    
    log_success "Scenario $id completed successfully!"
    
    # Cleanup prompt
    if [[ "$AUTO_MODE" == false ]]; then
        echo ""
        if confirm_action "Would you like to clean up resources now?" "n"; then
            cleanup_scenario "$scenario_dir"
        else
            log_info "Resources left running. Clean up later with: $0 --cleanup --scenario $id"
        fi
    fi
}

# Cleanup scenario
cleanup_scenario_by_id() {
    local id=$1
    local scenario_dir=$(get_scenario_dir "$id")
    
    if [[ ! -d "$scenario_dir" ]]; then
        log_error "Scenario directory not found: $scenario_dir"
        return 1
    fi
    
    cleanup_scenario "$scenario_dir"
}

# Main function
main() {
    parse_args "$@"
    
    # Handle list scenarios
    if [[ "$LIST_SCENARIOS" == true ]]; then
        list_scenarios
        exit 0
    fi
    
    # Check prerequisites
    check_prerequisites || exit 1
    
    # Handle cleanup only
    if [[ "$CLEANUP_ONLY" == true ]]; then
        if [[ -n "$SCENARIO_ID" ]]; then
            cleanup_scenario_by_id "$SCENARIO_ID"
        else
            cleanup_all
        fi
        exit 0
    fi
    
    # Handle specific scenario
    if [[ -n "$SCENARIO_ID" ]]; then
        if validate_scenario "$SCENARIO_ID"; then
            run_scenario "$SCENARIO_ID"
        else
            exit 1
        fi
        exit 0
    fi
    
    # Interactive mode
    while true; do
        show_menu
        read -p "Select scenario (0-7): " choice
        
        case $choice in
            0)
                log "Exiting..."
                exit 0
                ;;
            [1-7])
                if validate_scenario "$choice"; then
                    run_scenario "$choice"
                    
                    echo ""
                    if ! confirm_action "Run another scenario?" "n"; then
                        break
                    fi
                fi
                ;;
            *)
                log_error "Invalid choice: $choice"
                sleep 2
                ;;
        esac
    done
    
    log "Demo orchestrator finished"
}

# Run main function
main "$@"
