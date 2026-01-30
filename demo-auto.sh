#!/bin/bash
# Backward Compatibility Wrapper for demo-orchestrator.sh
# This script maintains the original demo-auto.sh interface while using the new orchestrator

set -euo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Source utilities for logging
source common/utilities.sh

# Show deprecation notice
show_deprecation_notice() {
    echo ""
    log_warning "═══════════════════════════════════════════════════════════"
    log_warning "DEPRECATION NOTICE"
    log_warning "═══════════════════════════════════════════════════════════"
    log_warning "This script (demo-auto.sh) is maintained for backward compatibility."
    log_warning "Please use the new orchestrator for enhanced functionality:"
    log_warning ""
    log_info "  ./demo-orchestrator.sh              # Interactive menu"
    log_info "  ./demo-orchestrator.sh --scenario 1 # Run specific scenario"
    log_info "  ./demo-orchestrator.sh --list       # List all scenarios"
    log_warning ""
    log_warning "This wrapper will run Scenario 01 (Credential Theft Chain)"
    log_warning "═══════════════════════════════════════════════════════════"
    echo ""
    
    sleep 3
}

# Main execution
main() {
    show_deprecation_notice
    
    log_info "Executing Scenario 01: Credential Theft Chain"
    log_info "This is the original shellshock demo scenario"
    echo ""
    
    # Run scenario 1 using the orchestrator
    exec "$SCRIPT_DIR/demo-orchestrator.sh" --scenario 1 "$@"
}

# Run main
main "$@"
