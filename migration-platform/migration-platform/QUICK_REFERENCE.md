# Quick Reference Card

## Repository Migration Platform - kavyagm/DevSecOps

---

## 🚀 Quick Start (5 Minutes)

```bash
# 1. Set credentials
export AZURE_DEVOPS_PAT="your-ado-token"
export GITHUB_TOKEN="your-github-token"

# 2. Navigate and install
cd migration-platform/scripts
pip install -r requirements.txt

# 3. Migrate
python migrate_repository.py --repo "account-test-lab" --visibility private
```

---

## 📋 Essential Commands

### Single Repository Migration
```bash
python migrate_repository.py --repo "REPO_NAME" --visibility private
```

### Batch Migration (Sequential)
```bash
./batch_migrate.sh repositories.json
```

### Batch Migration (Parallel)
```bash
./batch_migrate.sh --parallel repositories.json
```

### Terraform Operations
```bash
cd terraform
terraform init
terraform validate
terraform plan
terraform apply
```

### View Logs
```bash
tail -f migration.log                    # Live migration log
cat migration-audit.jsonl | jq           # Audit trail
cat migration-report.json | jq           # Migration report
```

---

## 🔐 Authentication Setup

### Azure DevOps PAT
1. Go to [https://dev.azure.com/gmkavya/_usersSettings/tokens](https://dev.azure.com/gmkavya/_usersSettings/tokens)
2. New Token → Scope: `Code (Read)` → Copy token
3. `export AZURE_DEVOPS_PAT="token"`

### GitHub Token
1. Go to [https://github.com/settings/tokens](https://github.com/settings/tokens)
2. Generate new token → Scopes: `repo`, `admin:org`, `workflow` → Copy token
3. `export GITHUB_TOKEN="token"`

### Verify Authentication
```bash
gh auth status                           # GitHub
echo $AZURE_DEVOPS_PAT | wc -c          # ADO (should output length)
```

---

## 📁 File Locations

| File | Purpose |
|------|---------|
| `scripts/migrate_repository.py` | Main migration script |
| `scripts/batch_migrate.sh` | Batch migration |
| `scripts/repositories.json` | Repository configuration |
| `terraform/main.tf` | Infrastructure code |
| `terraform/terraform.tfvars.example` | Configuration template |
| `docs/MIGRATION-GUIDE.md` | Complete guide |
| `IMPLEMENTATION_SUMMARY.md` | Delivery summary |

---

## 🎯 Migration Methods

| Method | Use Case | Command |
|--------|----------|---------|
| **CLI** | Single repo, testing | `python migrate_repository.py --repo "name"` |
| **Batch** | Multiple repos | `./batch_migrate.sh repositories.json` |
| **GitHub Actions** | Self-service | Actions → "Repository Migration" |
| **Terraform** | Production, IaC | `terraform apply` |

---

## ✅ Validation Checklist

After migration, verify:

- [ ] Repository accessible on GitHub
- [ ] Commit count matches source
- [ ] All branches present
- [ ] All tags present
- [ ] Branch protection enabled
- [ ] Team access configured

Quick validation:
```bash
# Clone migrated repo
git clone https://github.com/kavyagm/REPO_NAME.git
cd REPO_NAME

# Check history
git log --oneline | wc -l       # Commit count
git branch -r                   # Remote branches
git tag                         # Tags
```

---

## 🔍 Troubleshooting

### Authentication Failed
```bash
# Check tokens are set
echo $AZURE_DEVOPS_PAT
echo $GITHUB_TOKEN

# Test GitHub auth
gh auth status
```

### Repository Already Exists
```bash
# View existing repo
gh repo view kavyagm/REPO_NAME

# Delete and retry (if safe)
gh repo delete kavyagm/REPO_NAME --yes
```

### Large Repository Timeout
```bash
# Increase Git buffer
git config --global http.postBuffer 524288000
```

### Validation Failed
```bash
# Check detailed results
cat migration-report.json | jq '.migrations[] | select(.status=="failed")'
```

---

## 📊 Check Status

### Migration Progress
```bash
# Live log
tail -f migration.log

# Summary
cat migration-report.json | jq '.migration_summary'
```

### Audit Trail
```bash
# All migrations
cat migration-audit.jsonl | jq

# Successful only
cat migration-audit.jsonl | jq 'select(.status=="success")'

# Failed only
cat migration-audit.jsonl | jq 'select(.status=="failed")'
```

### Terraform State
```bash
cd terraform
terraform state list
terraform show
```

---

## 🔄 Rollback

If migration needs rollback:

```bash
# 1. Archive GitHub repo
gh repo archive kavyagm/REPO_NAME

# 2. Or delete
gh repo delete kavyagm/REPO_NAME --yes

# 3. Clean Terraform
cd terraform
terraform destroy -target=github_repository.migrated_repos["key"]

# 4. Re-run migration
cd ../scripts
python migrate_repository.py --repo "REPO_NAME"
```

---

## 🎨 Configuration Examples

### Add Repository to repositories.json
```json
{
  "repositories": [
    {
      "name": "my-new-repo",
      "description": "My repository",
      "visibility": "private",
      "tech_stack": "java",
      "topics": ["java", "spring-boot"]
    }
  ]
}
```

### Configure Terraform
```hcl
# terraform/terraform.tfvars
repositories = {
  "my-repo" = {
    name        = "my-repository"
    visibility  = "private"
    topics      = ["java", "spring-boot"]

    branch_protection = {
      required_approving_review_count = 1
      required_checks = ["build", "test"]
    }
  }
}
```

---

## 📞 Support

### Documentation
- [README.md](README.md) - Platform overview
- [ARCHITECTURE.md](docs/ARCHITECTURE.md) - Technical details
- [MIGRATION-GUIDE.md](docs/MIGRATION-GUIDE.md) - Step-by-step guide
- [IMPLEMENTATION_SUMMARY.md](IMPLEMENTATION_SUMMARY.md) - Delivery summary

### Logs Location
- `migration.log` - Detailed execution log
- `migration-audit.jsonl` - Audit trail
- `logs/` - Per-repository logs
- `reports/` - Historical reports

### Get Help
1. Check logs for errors
2. Review documentation
3. Test with small repository first
4. Contact Platform Engineering team

---

## 🌟 Best Practices

1. **Always test with small repositories first**
2. **Backup important repositories before migration**
3. **Coordinate with teams before migrating**
4. **Run validation after every migration**
5. **Keep audit logs for compliance**
6. **Use Terraform for production**
7. **Enable branch protection immediately**
8. **Document custom workflows**

---

## 📈 Migration Workflow

```
1. Configure → 2. Authenticate → 3. Migrate → 4. Validate → 5. Apply Infrastructure
     ↓              ↓                ↓            ↓              ↓
  repos.json    Set env vars     Run script    Check logs     terraform apply
```

---

## 🎓 Key Concepts

**Mirror Clone**: Preserves all Git refs (branches, tags, history)
**Idempotent**: Safe to run multiple times
**Validation**: Automatic verification of migration success
**Audit Trail**: Complete log of all migrations
**IaC**: Infrastructure defined in code (Terraform)

---

## ⚡ Performance Tips

- Use `--parallel` for batch migrations
- Run during off-peak hours
- Monitor network bandwidth
- Use SSD for temporary storage
- Increase Git buffer for large repos

---

## 🔢 Expected Duration

| Repository Size | Duration |
|----------------|----------|
| < 100 MB | 1-2 minutes |
| 100 MB - 1 GB | 2-10 minutes |
| > 1 GB | 10+ minutes |

---

**Version**: 1.0.0
**Organization**: kavyagm
**Last Updated**: 2025-02-05
