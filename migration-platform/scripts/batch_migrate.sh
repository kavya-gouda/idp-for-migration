#!/bin/bash
# Batch Migration Script
# Migrates multiple repositories from Azure DevOps to GitHub

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/../logs"
REPORT_DIR="${SCRIPT_DIR}/../reports"

# Create directories
mkdir -p "${LOG_DIR}" "${REPORT_DIR}"

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check environment variables
    if [ -z "$AZURE_DEVOPS_PAT" ]; then
        log_error "AZURE_DEVOPS_PAT environment variable is not set"
        exit 1
    fi

    if [ -z "$GITHUB_TOKEN" ]; then
        log_error "GITHUB_TOKEN environment variable is not set"
        exit 1
    fi

    # Check required tools
    local tools=("git" "gh" "python3" "terraform")
    for tool in "${tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "$tool is not installed or not in PATH"
            exit 1
        fi
    done

    log_info "Prerequisites check passed"
}

# Read repositories from config file
read_repositories() {
    local config_file="${1:-${SCRIPT_DIR}/repositories.json}"

    if [ ! -f "$config_file" ]; then
        log_error "Configuration file not found: $config_file"
        exit 1
    fi

    # Extract repository names from JSON
    python3 -c "
import json
import sys
with open('$config_file', 'r') as f:
    config = json.load(f)
    for repo in config.get('repositories', []):
        print(repo['name'])
"
}

# Migrate single repository
migrate_repository() {
    local repo_name="$1"
    local visibility="${2:-private}"

    log_info "Starting migration for: $repo_name"

    # Run migration script
    if python3 "${SCRIPT_DIR}/migrate_repository.py" \
        --repo "$repo_name" \
        --visibility "$visibility" \
        > "${LOG_DIR}/${repo_name}.log" 2>&1; then

        log_info "Successfully migrated: $repo_name"
        return 0
    else
        log_error "Failed to migrate: $repo_name"
        return 1
    fi
}

# Main migration process
main() {
    local config_file="${1:-${SCRIPT_DIR}/repositories.json}"
    local parallel="${2:-false}"

    log_info "Starting batch migration from configuration: $config_file"

    check_prerequisites

    # Read repositories
    local repositories
    repositories=$(read_repositories "$config_file")

    if [ -z "$repositories" ]; then
        log_warn "No repositories found in configuration"
        exit 0
    fi

    # Count repositories
    local total
    total=$(echo "$repositories" | wc -l)
    log_info "Found $total repositories to migrate"

    # Migrate repositories
    local success=0
    local failed=0

    if [ "$parallel" = "true" ]; then
        log_info "Running migrations in parallel (max 3 concurrent)"

        echo "$repositories" | xargs -P 3 -I {} bash -c "
            if migrate_repository '{}'; then
                echo 'SUCCESS: {}'
            else
                echo 'FAILED: {}'
            fi
        "
    else
        while IFS= read -r repo; do
            if migrate_repository "$repo"; then
                ((success++))
            else
                ((failed++))
            fi
        done <<< "$repositories"
    fi

    # Generate summary report
    log_info "Migration batch completed"
    log_info "Total: $total | Success: $success | Failed: $failed"

    # Copy audit report to reports directory
    if [ -f "migration-report.json" ]; then
        cp migration-report.json "${REPORT_DIR}/migration-report-$(date '+%Y%m%d-%H%M%S').json"
    fi

    # Exit with error if any migrations failed
    if [ $failed -gt 0 ]; then
        exit 1
    fi
}

# Script usage
usage() {
    cat << EOF
Usage: $0 [OPTIONS] [CONFIG_FILE]

Batch migrate repositories from Azure DevOps to GitHub.

OPTIONS:
    -p, --parallel      Run migrations in parallel (max 3 concurrent)
    -h, --help          Show this help message

ARGUMENTS:
    CONFIG_FILE         Path to repositories configuration JSON file
                        (default: ./repositories.json)

EXAMPLES:
    # Migrate all repositories sequentially
    $0 repositories.json

    # Migrate in parallel
    $0 --parallel repositories.json

ENVIRONMENT VARIABLES:
    AZURE_DEVOPS_PAT    Azure DevOps Personal Access Token (required)
    GITHUB_TOKEN        GitHub Personal Access Token (required)
    AZURE_DEVOPS_ORG    Azure DevOps organization (default: gmkavya)
    AZURE_DEVOPS_PROJECT Azure DevOps project (default: DevSecOps)
    GITHUB_ORGANIZATION GitHub organization (default: kavyagm)

EOF
}

# Parse command line arguments
PARALLEL="false"

while [[ $# -gt 0 ]]; do
    case $1 in
        -p|--parallel)
            PARALLEL="true"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            CONFIG_FILE="$1"
            shift
            ;;
    esac
done

main "${CONFIG_FILE:-${SCRIPT_DIR}/repositories.json}" "$PARALLEL"
