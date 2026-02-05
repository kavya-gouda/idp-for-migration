# Migration Platform Architecture

## High-Level Design

The repository migration platform follows a modular, event-driven architecture designed for scalability, security, and repeatability.

## Components

### 1. Source Layer - Azure DevOps

**Purpose**: Source repository hosting and metadata

**Components**:
- Azure DevOps Organization: `gmkavya`
- Azure DevOps Project: `DevSecOps`
- Repositories: Multiple repositories across different tech stacks

**Integration**:
- Azure DevOps MCP for programmatic access
- Azure DevOps REST API for metadata retrieval
- Git protocol for repository cloning

**Authentication**:
- Personal Access Token (PAT) with Code (Read) permissions
- Stored in environment variable `AZURE_DEVOPS_PAT`

### 2. Migration Platform

**Purpose**: Orchestration, transformation, and validation

#### 2.1 Migration Orchestrator

**Language**: Python 3.9+

**Responsibilities**:
- Repository discovery and enumeration
- Clone coordination from Azure DevOps
- Push coordination to GitHub
- Validation and verification
- Audit logging

**Key Features**:
- **Idempotency**: Safe to re-run migrations
- **Parallelization**: Supports concurrent migrations
- **Validation**: Pre and post-migration checks
- **Rollback**: Automatic rollback on failure

#### 2.2 Infrastructure as Code (Terraform)

**Provider**: GitHub Provider (integrations/github v6.x)

**Manages**:
- Repository creation and configuration
- Branch protection rules
- Team assignments
- Webhook configuration
- Security settings

**State Management**:
- Local state (development)
- Remote state with Azure Storage (production)

#### 2.3 Validation Engine

**Functions**:
- Commit count verification
- Branch preservation validation
- Tag integrity checks
- Repository metadata comparison

**Validation Stages**:
1. Pre-migration: Source repository accessibility
2. Post-clone: Local repository integrity
3. Post-push: Destination repository verification
4. Final: End-to-end comparison

### 3. Security Layer

**Purpose**: Credential management, audit logging, and access control

**Components**:

#### 3.1 Credential Store
- Azure DevOps PAT: Read access to source repositories
- GitHub Token: Admin access for repository creation
- Stored as environment variables
- Never logged or persisted to disk

#### 3.2 Audit Logging
- JSONL format for structured logging
- Records every migration attempt
- Includes timestamps, status, and metadata
- Immutable append-only log

**Audit Log Schema**:
```json
{
  "status": "success|failed",
  "ado_repo": "source-repo-name",
  "github_repo": "destination-repo-name",
  "start_time": "ISO8601",
  "end_time": "ISO8601",
  "duration_seconds": 123.45,
  "validation": {
    "passed": true,
    "source": { "commits": 100, "branches": 5, "tags": 10 },
    "destination": { "commits": 100, "branches": 5, "tags": 10 }
  }
}
```

### 4. Destination Layer - GitHub

**Purpose**: Target repository hosting with enhanced features

**Components**:
- GitHub Organization: `kavyagm`
- Repositories: Migrated with full history
- Teams: Configured via Terraform
- Branch Protection: Automated setup

**Integration**:
- GitHub MCP for programmatic access
- GitHub REST API for repository creation
- Git protocol for repository pushing

**Authentication**:
- Personal Access Token or Fine-grained Token
- Requires: `repo`, `admin:org`, `workflow` scopes
- Stored in environment variable `GITHUB_TOKEN`

## Data Flow

### Migration Flow

```
┌─────────────────────┐
│  Azure DevOps Org   │
│   (gmkavya)         │
└──────────┬──────────┘
           │
           │ 1. List repos (MCP)
           │
           v
┌─────────────────────┐
│   Orchestrator      │
│   (Python)          │
└──────────┬──────────┘
           │
           │ 2. Clone --mirror
           │
           v
┌─────────────────────┐
│   Temp Storage      │
│   (Local .git/)     │
└──────────┬──────────┘
           │
           │ 3. Validate
           │
           v
┌─────────────────────┐
│   Terraform         │
│   (Infrastructure)  │
└──────────┬──────────┘
           │
           │ 4. Create repo
           │
           v
┌─────────────────────┐
│  GitHub Org         │
│  (kavyagm)          │
└──────────┬──────────┘
           │
           │ 5. Push --mirror
           │
           v
┌─────────────────────┐
│  Validation Engine  │
│  (Verification)     │
└──────────┬──────────┘
           │
           │ 6. Log results
           │
           v
┌─────────────────────┐
│  Audit Logs         │
│  (JSONL)            │
└─────────────────────┘
```

## Security Architecture

### Authentication Flow

```
┌──────────────┐
│   User/CI    │
└──────┬───────┘
       │
       │ Set env vars
       │
       v
┌──────────────────────────────┐
│  Environment Variables        │
│  - AZURE_DEVOPS_PAT          │
│  - GITHUB_TOKEN              │
└──────┬───────────────────────┘
       │
       ├────────────────────────┐
       │                        │
       v                        v
┌─────────────┐        ┌──────────────┐
│  ADO MCP    │        │  GitHub MCP  │
└─────────────┘        └──────────────┘
```

### Access Control

**Azure DevOps**:
- Minimum permission: Code (Read)
- Scope: Project-level access

**GitHub**:
- Minimum permission: `repo`, `admin:org`
- Scope: Organization-level access

## Scalability

### Parallel Processing

The platform supports concurrent migrations:

- **Sequential Mode**: One repository at a time (default)
- **Parallel Mode**: Up to 3 concurrent migrations
- **Throttling**: Respects API rate limits

### Performance Characteristics

| Repository Size | Expected Duration | Network Bandwidth |
|----------------|-------------------|-------------------|
| < 100 MB       | 1-2 minutes       | ~200 MB          |
| 100 MB - 1 GB  | 2-10 minutes      | ~2 GB            |
| > 1 GB         | 10+ minutes       | Variable         |

## Reliability

### Error Handling

1. **Transient Errors**: Automatic retry with exponential backoff
2. **Permanent Errors**: Log and continue with next repository
3. **Critical Errors**: Stop batch and alert

### Idempotency

All operations are idempotent:
- Repository already exists → Skip creation
- Commits already pushed → Git handles efficiently
- Terraform resources exist → Update in place

### Rollback Strategy

**Automated Rollback Triggers**:
- Validation failure
- Critical error during push
- User cancellation

**Rollback Steps**:
1. Archive GitHub repository
2. Remove Terraform state
3. Log rollback action
4. Notify operator

## Monitoring

### Metrics

- **Migration Success Rate**: % of successful migrations
- **Average Duration**: Time per repository
- **Validation Pass Rate**: % passing validation
- **Error Rate**: Errors per migration

### Logging Levels

- **INFO**: Migration progress, validation results
- **WARNING**: Non-critical issues, retries
- **ERROR**: Failed migrations, validation failures
- **DEBUG**: Detailed execution traces

## Technology Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Orchestration | Python 3.9+ | Migration logic |
| Infrastructure | Terraform 1.13+ | GitHub resources |
| Source Control | Git 2.30+ | Repository operations |
| CI/CD | GitHub Actions | Automation |
| Authentication | PAT/Token | API access |
| Logging | JSON Lines | Audit trail |

## Integration Points

### MCP Integration

**Azure DevOps MCP**:
- `core_list_projects`: Enumerate projects
- `repo_list_repos_by_project`: List repositories
- `repo_get_repo_by_name_or_id`: Get repository details

**GitHub MCP**:
- `create_repository`: Create GitHub repository
- `get_me`: Verify authentication
- `create_branch_protection`: Set branch rules

**Terraform MCP**:
- `search_providers`: Find GitHub provider docs
- `get_provider_details`: Get resource documentation

### API Integration

**Azure DevOps REST API**:
- Base URL: `https://dev.azure.com/{org}/{project}/_apis/`
- Authentication: Bearer token in header

**GitHub REST API**:
- Base URL: `https://api.github.com/`
- Authentication: Token in Authorization header

## Future Enhancements

### Phase 2

- [ ] Support for Azure Pipelines → GitHub Actions migration
- [ ] Work item migration
- [ ] Wiki migration
- [ ] Artifact migration

### Phase 3

- [ ] Web UI for self-service
- [ ] Real-time progress tracking
- [ ] Slack/Teams notifications
- [ ] Scheduled migrations

### Phase 4

- [ ] Multi-cloud support (GitLab, Bitbucket)
- [ ] Advanced analytics dashboard
- [ ] Automated rollback decisions
- [ ] ML-based validation
