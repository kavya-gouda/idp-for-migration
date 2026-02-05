# Repository Migration Guide

Complete step-by-step guide for migrating repositories from Azure DevOps to GitHub.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Authentication Setup](#authentication-setup)
3. [Migration Methods](#migration-methods)
4. [Post-Migration Tasks](#post-migration-tasks)
5. [Troubleshooting](#troubleshooting)
6. [FAQ](#faq)

## Prerequisites

### Required Tools

Install the following tools before starting:

```bash
# Git
git --version  # Should be >= 2.30

# Terraform
terraform version  # Should be >= 1.0

# Python
python3 --version  # Should be >= 3.9

# GitHub CLI
gh --version  # Should be >= 2.0

# Azure CLI (optional, for ADO)
az --version  # Should be >= 2.50
```

### Access Requirements

**Azure DevOps**:
- Personal Access Token (PAT) with `Code (Read)` permission
- Access to the source project and repositories

**GitHub**:
- Personal Access Token or Fine-grained Token
- Required scopes: `repo`, `admin:org`, `workflow`
- Organization owner or admin role

## Authentication Setup

### Step 1: Create Azure DevOps PAT

1. Go to [Azure DevOps User Settings](https://dev.azure.com/gmkavya/_usersSettings/tokens)
2. Click "New Token"
3. Configure:
   - Name: `Repository Migration`
   - Organization: `gmkavya`
   - Expiration: 30 days (or as needed)
   - Scopes: `Code (Read)`
4. Copy the token immediately

### Step 2: Create GitHub Token

**Option A: Classic Token** (Recommended for initial testing)

1. Go to [GitHub Settings → Tokens](https://github.com/settings/tokens)
2. Click "Generate new token (classic)"
3. Configure:
   - Note: `Repository Migration`
   - Expiration: 30 days
   - Scopes: `repo`, `admin:org`, `workflow`, `delete_repo`
4. Copy the token

**Option B: Fine-grained Token** (For production)

1. Go to [GitHub Settings → Fine-grained tokens](https://github.com/settings/tokens?type=beta)
2. Click "Generate new token"
3. Configure:
   - Token name: `Repository Migration`
   - Resource owner: `kavyagm`
   - Repository access: All repositories
   - Permissions:
     - Repository: Contents (Read and write), Administration (Read and write)
     - Organization: Administration (Read and write)

### Step 3: Set Environment Variables

Create a `.env` file (DO NOT commit this):

```bash
# Azure DevOps
export AZURE_DEVOPS_ORG="gmkavya"
export AZURE_DEVOPS_PROJECT="DevSecOps"
export AZURE_DEVOPS_PAT="your-ado-pat-here"

# GitHub
export GITHUB_ORGANIZATION="kavyagm"
export GITHUB_TOKEN="your-github-token-here"
```

Load the environment:

```bash
source .env
```

Verify credentials:

```bash
# Test Azure DevOps
curl -u ":$AZURE_DEVOPS_PAT" \
  "https://dev.azure.com/$AZURE_DEVOPS_ORG/_apis/projects?api-version=7.0"

# Test GitHub
gh auth status
```

## Migration Methods

### Method 1: Single Repository Migration (Interactive)

Best for: Testing, small-scale migrations, one-off transfers

```bash
cd scripts

# Migrate a single repository
python migrate_repository.py \
  --repo "account-test-lab" \
  --visibility private

# Check the log
tail -f migration.log
```

### Method 2: Batch Migration (Scripted)

Best for: Multiple repositories, scheduled migrations

```bash
cd scripts

# Edit repositories.json first
vim repositories.json

# Run batch migration (sequential)
./batch_migrate.sh repositories.json

# Or run in parallel (max 3 concurrent)
./batch_migrate.sh --parallel repositories.json
```

### Method 3: GitHub Actions (Self-Service)

Best for: Team self-service, CI/CD integration

1. **Setup Secrets**

   Go to GitHub repository settings → Secrets and add:
   - `AZURE_DEVOPS_PAT`: Your Azure DevOps token
   - `GH_MIGRATION_TOKEN`: Your GitHub token

2. **Trigger Workflow**

   - Navigate to Actions tab
   - Select "Repository Migration"
   - Click "Run workflow"
   - Fill in:
     - Repository name (or leave empty for all)
     - Visibility (private/public)
     - Enable validation

3. **Monitor Progress**

   - Watch workflow logs in real-time
   - Download artifacts for detailed logs
   - Review migration report

### Method 4: Terraform + Migration Script (Infrastructure as Code)

Best for: Production deployments, repeatable infrastructure

```bash
# 1. Run migration script to clone and push repositories
cd scripts
python migrate_repository.py --repo "account-test-lab"

# 2. Configure Terraform
cd ../terraform
cp terraform.tfvars.example terraform.tfvars
vim terraform.tfvars

# 3. Apply Terraform to configure repositories
terraform init
terraform plan
terraform apply
```

## Post-Migration Tasks

### 1. Verify Migration

Check that everything transferred correctly:

```bash
# Clone the migrated repository
git clone https://github.com/kavyagm/account-test-lab.git
cd account-test-lab

# Verify commit history
git log --oneline | wc -l

# List all branches
git branch -r

# List all tags
git tag
```

### 2. Configure Repository Settings

**Via GitHub Web UI**:
1. Settings → General:
   - Update description
   - Set topics/tags
   - Configure features (Issues, Wiki, Projects)

2. Settings → Branches:
   - Verify branch protection rules
   - Update required status checks

3. Settings → Collaborators:
   - Add teams
   - Set permissions

**Via Terraform** (Recommended):

Edit `terraform/terraform.tfvars` and run:

```bash
terraform apply
```

### 3. Set Up CI/CD

**GitHub Actions**:

```bash
# Create workflow directory
mkdir -p .github/workflows

# Add CI workflow
cat > .github/workflows/ci.yml << 'EOF'
name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run tests
        run: |
          # Add your build/test commands
          echo "Running tests..."
EOF

git add .github/workflows/ci.yml
git commit -m "Add CI workflow"
git push
```

### 4. Notify Team

Send notification to the team:

```text
Subject: Repository Migrated to GitHub

Hi Team,

The repository [repo-name] has been successfully migrated from Azure DevOps to GitHub.

New repository: https://github.com/kavyagm/[repo-name]

Please:
1. Update your local remote URLs:
   git remote set-url origin https://github.com/kavyagm/[repo-name].git

2. Clone fresh if needed:
   git clone https://github.com/kavyagm/[repo-name].git

3. Update any CI/CD pipelines or scripts referencing the old repository

The old Azure DevOps repository will remain in read-only mode for 30 days.

Questions? Contact the Platform Team.
```

### 5. Update Documentation

Update any documentation that references the old repository:

- Internal wikis
- README files
- Architecture diagrams
- Runbooks
- Onboarding guides

## Troubleshooting

### Issue: Authentication Failed

**Symptom**: `fatal: Authentication failed`

**Solutions**:

1. **Verify token is set**:
   ```bash
   echo $AZURE_DEVOPS_PAT
   echo $GITHUB_TOKEN
   ```

2. **Check token permissions**:
   - Azure DevOps: Code (Read)
   - GitHub: `repo`, `admin:org`

3. **Test authentication**:
   ```bash
   gh auth status
   az account show  # For Azure DevOps
   ```

### Issue: Repository Already Exists

**Symptom**: `Repository already exists`

**Solutions**:

1. **Check if repository exists**:
   ```bash
   gh repo view kavyagm/[repo-name]
   ```

2. **Delete existing repository** (if safe):
   ```bash
   gh repo delete kavyagm/[repo-name] --yes
   ```

3. **Or use a different name**:
   ```bash
   python migrate_repository.py \
     --repo "account-test-lab" \
     --github-name "account-test-lab-v2"
   ```

### Issue: Branch/Tag Count Mismatch

**Symptom**: Validation fails with count mismatch

**Solutions**:

1. **Check protected branches** in source:
   ```bash
   # May need special permissions
   ```

2. **Verify all refs were pushed**:
   ```bash
   cd [local-clone]
   git show-ref
   ```

3. **Manual verification**:
   ```bash
   # Compare source and destination
   gh api repos/kavyagm/[repo]/branches | jq '.[].name'
   ```

### Issue: Large Repository Timeout

**Symptom**: Clone or push times out

**Solutions**:

1. **Increase Git timeout**:
   ```bash
   git config --global http.postBuffer 524288000
   git config --global http.lowSpeedLimit 0
   git config --global http.lowSpeedTime 999999
   ```

2. **Use shallow clone first** (loses history):
   ```bash
   git clone --depth 1 [url]
   git fetch --unshallow
   ```

3. **Split the migration**:
   - Migrate main branch first
   - Then migrate other branches separately

### Issue: Terraform Apply Fails

**Symptom**: Terraform errors on apply

**Solutions**:

1. **Check Terraform state**:
   ```bash
   terraform state list
   terraform state show [resource]
   ```

2. **Import existing resources**:
   ```bash
   terraform import github_repository.migrated_repos["key"] kavyagm/repo-name
   ```

3. **Validate configuration**:
   ```bash
   terraform validate
   terraform fmt
   ```

## FAQ

### Q: Will commit history be preserved?

**A**: Yes, 100%. We use `git clone --mirror` which preserves all commits, branches, tags, and metadata.

### Q: How long does migration take?

**A**: Depends on repository size:
- Small (< 100 MB): 1-2 minutes
- Medium (100 MB - 1 GB): 2-10 minutes
- Large (> 1 GB): 10+ minutes

### Q: Can I migrate while developers are still committing?

**A**: Not recommended. Migration captures a snapshot at clone time. New commits after cloning won't be included. Coordinate with the team to freeze commits during migration.

### Q: What happens to Azure DevOps repository after migration?

**A**: The source repository remains untouched. You can:
- Keep it as read-only backup
- Archive it after verification
- Delete it after retention period

### Q: Can I migrate work items and pull requests?

**A**: Not with this version. This platform migrates:
- ✅ Code and history
- ✅ Branches and tags
- ❌ Work items
- ❌ Pull requests
- ❌ Pipelines

Future phases will add these features.

### Q: How do I rollback a migration?

**A**:

```bash
# 1. Archive the GitHub repository
gh repo archive kavyagm/[repo-name]

# 2. Or delete it
gh repo delete kavyagm/[repo-name] --yes

# 3. Clean up Terraform
cd terraform
terraform destroy -target=github_repository.migrated_repos["key"]
```

### Q: Can I migrate to a different organization?

**A**: Yes, change the `GITHUB_ORGANIZATION` environment variable:

```bash
export GITHUB_ORGANIZATION="different-org"
```

Ensure you have admin access to the target organization.

### Q: Is this safe to run multiple times?

**A**: Yes, the migration is idempotent:
- Existing repositories are skipped
- `git push --mirror` is safe to re-run
- Terraform updates in place

### Q: How do I migrate LFS files?

**A**: Git LFS is supported automatically if configured:

```bash
# Install Git LFS
git lfs install

# Migration handles LFS automatically
python migrate_repository.py --repo "repo-with-lfs"
```

### Q: Can I customize branch protection rules?

**A**: Yes, edit `terraform/terraform.tfvars`:

```hcl
repositories = {
  "my-repo" = {
    # ...
    branch_protection = {
      required_approving_review_count = 2
      require_code_owner_reviews = true
      required_checks = ["build", "test", "security-scan"]
    }
  }
}
```

## Next Steps

After successful migration:

1. ✅ Verify repository contents
2. ✅ Configure branch protection
3. ✅ Set up CI/CD workflows
4. ✅ Notify team members
5. ✅ Update documentation
6. ✅ Monitor for issues

For issues or questions, contact the Platform Team or check the [troubleshooting section](#troubleshooting).

---

**Platform Version**: 1.0.0
**Last Updated**: 2025-02-05
**Maintained By**: Platform Engineering Team
