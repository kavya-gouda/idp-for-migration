# Repository Migration Platform

**Internal Developer Platform for migrating repositories from Azure DevOps to GitHub**

Organization: `kavyagm` | Project: `DevSecOps`

[![Architecture](https://img.shields.io/badge/Architecture-View_Diagram-blue)](./migration-architecture.json)
[![Terraform](https://img.shields.io/badge/Terraform-1.13%2B-purple)](./terraform/)
[![Python](https://img.shields.io/badge/Python-3.9%2B-green)](./scripts/)

## Overview

A comprehensive, enterprise-ready solution for migrating repositories from Azure DevOps to GitHub with:

✅ **Full History Preservation** - All commits, branches, and tags
✅ **Language Agnostic** - Supports Java, Python, Node.js, and any Git repository
✅ **Secure & Auditable** - Environment-based auth, comprehensive logging
✅ **Self-Service Ready** - GitHub Actions workflow for teams
✅ **Infrastructure as Code** - Terraform for GitHub configuration
✅ **Idempotent & Repeatable** - Safe to re-run migrations

## Quick Start

### 1. Prerequisites

```bash
# Verify required tools
git --version        # >= 2.30
terraform --version  # >= 1.0
python3 --version    # >= 3.9
gh --version         # >= 2.0
```

### 2. Authentication

```bash
# Set environment variables
export AZURE_DEVOPS_PAT="your-ado-pat-token"
export GITHUB_TOKEN="your-github-token"
export AZURE_DEVOPS_ORG="gmkavya"
export AZURE_DEVOPS_PROJECT="DevSecOps"
export GITHUB_ORGANIZATION="kavyagm"
```

### 3. Migrate a Repository

```bash
# Navigate to scripts directory
cd scripts

# Install dependencies
pip install -r requirements.txt

# Migrate single repository
python migrate_repository.py --repo "account-test-lab" --visibility private

# Or batch migrate
./batch_migrate.sh repositories.json
```

## Project Structure

```
migration-platform/
├── terraform/                 # Infrastructure as Code
│   ├── main.tf               # GitHub resources
│   ├── variables.tf          # Input variables
│   ├── outputs.tf            # Output values
│   └── terraform.tfvars.example
│
├── scripts/                   # Migration automation
│   ├── migrate_repository.py # Main migration script
│   ├── batch_migrate.sh      # Batch processing
│   ├── repositories.json     # Repository configuration
│   └── requirements.txt      # Python dependencies
│
├── workflows/                 # CI/CD automation
│   └── migration-workflow.yaml
│
├── docs/                      # Documentation
│   ├── README.md             # Platform overview
│   ├── ARCHITECTURE.md       # Technical architecture
│   └── MIGRATION-GUIDE.md    # Step-by-step guide
│
└── .gitignore
```

## Documentation

| Document | Description |
|----------|-------------|
| [Architecture](./docs/ARCHITECTURE.md) | Technical architecture and design decisions |
| [Migration Guide](./docs/MIGRATION-GUIDE.md) | Complete step-by-step migration instructions |
| [Platform Overview](./docs/README.md) | Platform features and capabilities |

## Architecture

View the complete architecture diagram: [migration-architecture.json](./migration-architecture.json)

### Components

1. **Migration Orchestrator** (Python)
   - Clones from Azure DevOps with full history
   - Pushes to GitHub preserving all refs
   - Validates migration success
   - Generates audit logs

2. **Infrastructure as Code** (Terraform)
   - Creates GitHub repositories
   - Configures branch protection
   - Sets up teams and permissions
   - Manages webhooks and integrations

3. **Security Layer**
   - Environment-based credential management
   - Audit logging (JSONL format)
   - No secrets in code or logs

4. **Automation** (GitHub Actions)
   - Self-service migration workflow
   - Parallel processing support
   - Automated validation

## Migration Methods

### Method 1: Single Repository (CLI)

```bash
python scripts/migrate_repository.py --repo "my-repo" --visibility private
```

**Best for**: Testing, one-off migrations

### Method 2: Batch Migration (Script)

```bash
./scripts/batch_migrate.sh --parallel repositories.json
```

**Best for**: Multiple repositories, scheduled migrations

### Method 3: GitHub Actions (Self-Service)

1. Go to Actions → "Repository Migration"
2. Click "Run workflow"
3. Enter repository name or leave empty for all
4. Monitor progress in real-time

**Best for**: Team self-service, CI/CD integration

### Method 4: Terraform + Migration

```bash
# 1. Migrate code
python scripts/migrate_repository.py --repo "my-repo"

# 2. Apply infrastructure
cd terraform
terraform init && terraform apply
```

**Best for**: Production deployments, repeatable infrastructure

## Features

### Security

- ✅ Environment variable-based authentication
- ✅ No credentials in code or configuration files
- ✅ Comprehensive audit logging
- ✅ Branch protection rules
- ✅ Secret scanning enabled by default

### Validation

- ✅ Pre-migration repository checks
- ✅ Post-migration validation (commits, branches, tags)
- ✅ Automated verification
- ✅ Detailed error reporting

### Observability

- ✅ Structured logging (INFO, WARNING, ERROR, DEBUG)
- ✅ Migration audit trail (JSONL format)
- ✅ Terraform state tracking
- ✅ GitHub Actions workflow logs

## Configuration

### Repository Configuration

Edit `scripts/repositories.json`:

```json
{
  "repositories": [
    {
      "name": "my-java-app",
      "description": "Java microservice",
      "visibility": "private",
      "tech_stack": "java",
      "topics": ["java", "spring-boot", "microservice"]
    }
  ]
}
```

### Terraform Configuration

Edit `terraform/terraform.tfvars`:

```hcl
github_organization = "kavyagm"

repositories = {
  "java-app" = {
    name        = "java-microservice"
    visibility  = "private"
    topics      = ["java", "spring-boot"]

    branch_protection = {
      required_approving_review_count = 1
      required_checks = ["build", "test"]
    }
  }
}
```

## Validation

After migration, the platform automatically validates:

- ✅ Commit count matches source
- ✅ All branches transferred
- ✅ All tags preserved
- ✅ Repository accessible
- ✅ Branch protection applied

## Rollback

If migration fails or needs rollback:

```bash
# Archive the repository
gh repo archive kavyagm/repo-name

# Or delete it
gh repo delete kavyagm/repo-name --yes

# Re-run migration
python scripts/migrate_repository.py --repo "repo-name"
```

## Monitoring

### Logs

- `migration.log` - Detailed migration logs
- `migration-audit.jsonl` - Audit trail (one JSON per line)
- `logs/` - Individual repository logs
- `reports/` - Historical migration reports

### Viewing Logs

```bash
# Tail migration log
tail -f migration.log

# View audit trail
cat migration-audit.jsonl | jq

# Check specific repository
cat logs/account-test-lab.log
```

## Troubleshooting

### Common Issues

**Authentication Failed**
```bash
# Verify tokens are set
echo $AZURE_DEVOPS_PAT
echo $GITHUB_TOKEN

# Test authentication
gh auth status
```

**Repository Already Exists**
```bash
# Check if exists
gh repo view kavyagm/repo-name

# Delete and retry
gh repo delete kavyagm/repo-name --yes
```

**Validation Failed**
```bash
# Check validation details
cat migration-report.json | jq '.migrations[] | select(.status=="failed")'
```

See [Migration Guide](./docs/MIGRATION-GUIDE.md#troubleshooting) for complete troubleshooting.

## Example Workflow

```bash
# 1. Configure authentication
export AZURE_DEVOPS_PAT="..."
export GITHUB_TOKEN="..."

# 2. Test with one repository
cd scripts
python migrate_repository.py --repo "account-test-lab" --visibility private

# 3. Verify migration
gh repo view kavyagm/account-test-lab

# 4. Apply Terraform configuration
cd ../terraform
terraform init
terraform apply

# 5. Batch migrate remaining repositories
cd ../scripts
./batch_migrate.sh --parallel repositories.json

# 6. Review results
cat migration-report.json | jq
```

## Requirements

### Azure DevOps Access

- Personal Access Token with `Code (Read)` permission
- Project-level access to source repositories

### GitHub Access

- Personal Access Token or Fine-grained Token
- Required scopes: `repo`, `admin:org`, `workflow`
- Organization admin role for repository creation

### Tools

- Git 2.30+
- Terraform 1.13+
- Python 3.9+
- GitHub CLI 2.0+

## MCP Integration

This platform leverages MCP (Model Context Protocol) tools for enhanced integration:

- **Azure DevOps MCP**: Repository listing, metadata retrieval
- **GitHub MCP**: Repository creation, configuration
- **Terraform MCP**: Provider documentation lookup

## Roadmap

### Phase 1 (Current)
- ✅ Repository migration with full history
- ✅ Terraform infrastructure management
- ✅ GitHub Actions automation
- ✅ Audit logging

### Phase 2 (Planned)
- [ ] Azure Pipelines → GitHub Actions migration
- [ ] Work item migration
- [ ] Wiki migration
- [ ] Web UI for self-service

### Phase 3 (Future)
- [ ] Real-time progress tracking
- [ ] Slack/Teams notifications
- [ ] Analytics dashboard
- [ ] Multi-cloud support (GitLab, Bitbucket)

## Support

### Getting Help

1. Check [Migration Guide](./docs/MIGRATION-GUIDE.md)
2. Review logs: `migration.log`, `migration-audit.jsonl`
3. Check Terraform state: `terraform state list`
4. Contact Platform Engineering team

### Reporting Issues

Include:
- Migration logs
- Terraform state (if applicable)
- Error messages
- Repository details

## Contributing

To improve the platform:

1. Test changes with small repositories first
2. Update documentation
3. Add validation checks
4. Improve error handling
5. Add unit tests

## License

Internal use only - Organization: kavyagm

---

**Version**: 1.0.0
**Last Updated**: 2025-02-05
**Maintained By**: Platform Engineering Team
**Organization**: kavyagm
