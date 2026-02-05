# Repository Migration Platform

Internal developer platform for migrating repositories from Azure DevOps to GitHub with full history preservation.

## Overview

This platform provides a complete, automated solution for migrating repositories from Azure DevOps to GitHub while preserving:

- ✅ Full commit history
- ✅ All branches
- ✅ All tags
- ✅ Language-agnostic support (Java, Python, Node.js, etc.)

## Architecture

The platform consists of three main components:

### 1. **Migration Orchestrator** (Python)
- Handles the actual repository cloning and pushing
- Uses MCP tools for Azure DevOps and GitHub integration
- Provides validation and audit logging
- Idempotent and repeatable migrations

### 2. **Infrastructure as Code** (Terraform)
- Manages GitHub repository creation and configuration
- Sets up branch protection rules
- Configures teams and access controls
- Enables security features

### 3. **Automation Workflows** (GitHub Actions)
- Self-service workflow for internal teams
- Parallel migration support
- Automated validation
- Integration with Terraform

## Quick Start

### Prerequisites

1. **Environment Variables**
   ```bash
   export AZURE_DEVOPS_PAT="your-ado-pat-token"
   export GITHUB_TOKEN="your-github-token"
   export AZURE_DEVOPS_ORG="gmkavya"
   export AZURE_DEVOPS_PROJECT="DevSecOps"
   export GITHUB_ORGANIZATION="kavyagm"
   ```

2. **Required Tools**
   - Git >= 2.30
   - Terraform >= 1.0
   - Python >= 3.9
   - GitHub CLI (gh)

3. **Install Python Dependencies**
   ```bash
   pip install -r scripts/requirements.txt
   ```

### Single Repository Migration

Migrate a single repository:

```bash
cd scripts
python migrate_repository.py --repo "account-test-lab" --visibility private
```

### Batch Migration

Migrate multiple repositories:

```bash
cd scripts
./batch_migrate.sh repositories.json
```

For parallel execution (max 3 concurrent):

```bash
./batch_migrate.sh --parallel repositories.json
```

### Using Terraform

1. **Initialize Terraform**
   ```bash
   cd terraform
   terraform init
   ```

2. **Configure Variables**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your settings
   ```

3. **Plan and Apply**
   ```bash
   terraform plan
   terraform apply
   ```

## Configuration

### Repository Configuration

Edit `scripts/repositories.json` to define repositories to migrate:

```json
{
  "repositories": [
    {
      "name": "my-java-app",
      "ado_name": "my-java-app",
      "github_name": "java-microservice",
      "description": "Java microservice",
      "visibility": "private",
      "tech_stack": "java",
      "topics": ["java", "spring-boot"]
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
    description = "Java microservice migrated from Azure DevOps"
    visibility  = "private"
    topics      = ["java", "spring-boot"]

    branch_protection = {
      required_approving_review_count = 1
      required_checks = ["build", "test"]
    }
  }
}
```

## Migration Process

### Step-by-Step Workflow

1. **Pre-Migration Validation**
   - Verify source repository exists in Azure DevOps
   - Check authentication credentials
   - Validate repository access

2. **Clone from Azure DevOps**
   - Mirror clone to preserve all refs
   - Includes all branches, tags, and commit history

3. **Create GitHub Repository**
   - Uses Terraform or GitHub API
   - Configures repository settings
   - Sets up branch protection

4. **Push to GitHub**
   - Push with `--mirror` flag
   - Preserves all branches and tags
   - Maintains commit history and metadata

5. **Post-Migration Validation**
   - Compare commit counts
   - Verify all branches transferred
   - Validate tags
   - Generate audit report

6. **Apply Infrastructure**
   - Run Terraform to configure repository
   - Set up teams and permissions
   - Enable security features

## Features

### Security

- **Credential Management**: Uses environment variables for sensitive data
- **Audit Logging**: All migrations logged to `migration-audit.jsonl`
- **Branch Protection**: Automatically configured via Terraform
- **Secret Scanning**: Enabled for all repositories

### Validation

- **Pre-migration checks**: Verify source repository
- **Post-migration validation**: Compare commit/branch/tag counts
- **Idempotency**: Safe to re-run migrations

### Rollback Strategy

If a migration fails or needs rollback:

1. **Archive the GitHub repository**
   ```bash
   gh repo archive kavyagm/repo-name
   ```

2. **Delete if necessary**
   ```bash
   gh repo delete kavyagm/repo-name --yes
   ```

3. **Re-run migration**
   ```bash
   python migrate_repository.py --repo "repo-name"
   ```

## Self-Service for Teams

Internal teams can trigger migrations using GitHub Actions:

1. Navigate to Actions tab
2. Select "Repository Migration" workflow
3. Click "Run workflow"
4. Enter repository name or leave empty for all
5. Choose visibility (private/public)
6. Enable validation

## Monitoring and Audit

### Migration Logs

- Individual migration logs: `logs/{repo-name}.log`
- Audit trail: `migration-audit.jsonl`
- Terraform state: `terraform/terraform.tfstate`

### Reports

After migration, reports are generated:

- `migration-report.json`: Detailed migration results
- `reports/`: Historical reports directory

View reports:

```bash
cat migration-report.json | jq
```

## Troubleshooting

### Common Issues

**Issue**: Authentication failed for Azure DevOps
```
Solution: Verify AZURE_DEVOPS_PAT has Code (Read) permissions
```

**Issue**: GitHub repository already exists
```
Solution: Delete or rename existing repository, then re-run
```

**Issue**: Branch/tag count mismatch
```
Solution: Check for protected branches or hooks blocking push
```

### Debug Mode

Enable verbose logging:

```bash
export LOG_LEVEL=DEBUG
python migrate_repository.py --repo "repo-name"
```

## Best Practices

1. **Test with small repositories first**
2. **Run migrations during low-traffic periods**
3. **Notify teams before migrating their repositories**
4. **Keep audit logs for compliance**
5. **Use parallel migrations for large batches**
6. **Validate thoroughly before announcing completion**

## Support

For issues or questions:

- Check `migration.log` for error details
- Review audit trail in `migration-audit.jsonl`
- Consult Terraform state for infrastructure issues

## Contributing

To improve the migration platform:

1. Test changes with small repositories
2. Update documentation
3. Add validation checks
4. Improve error handling

## License

Internal use only - Organization: kavyagm
