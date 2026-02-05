# Repository Migration Platform - Main Configuration
# This Terraform configuration creates GitHub repositories for migrated Azure DevOps repos

terraform {
  required_version = ">= 1.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }

  # Optional: Configure backend for state management
  # backend "azurerm" {
  #   resource_group_name  = "terraform-state-rg"
  #   storage_account_name = "tfstatemigration"
  #   container_name       = "tfstate"
  #   key                  = "migration-platform.tfstate"
  # }
}

# GitHub Provider Configuration
provider "github" {
  owner = var.github_organization
  # token is read from GITHUB_TOKEN environment variable
}

# Data source to get organization information
data "github_organization" "org" {
  name = var.github_organization
}

# Create GitHub repositories from configuration
# checkov:skip=CKV_GIT_1: Visibility is enforced to "private" via coalesce() and lifecycle precondition
resource "github_repository" "migrated_repos" {
  for_each = var.repositories

  name        = each.value.name
  description = each.value.description
  # CKV_GIT_1: Ensure repository is always private - coalesce defaults to private
  visibility = coalesce(each.value.visibility, "private")

  # Repository features
  has_issues      = lookup(each.value, "has_issues", true)
  has_discussions = lookup(each.value, "has_discussions", false)
  has_projects    = lookup(each.value, "has_projects", true)
  has_wiki        = lookup(each.value, "has_wiki", true)

  # Merge settings
  allow_merge_commit     = lookup(each.value, "allow_merge_commit", true)
  allow_squash_merge     = lookup(each.value, "allow_squash_merge", true)
  allow_rebase_merge     = lookup(each.value, "allow_rebase_merge", true)
  allow_auto_merge       = lookup(each.value, "allow_auto_merge", false)
  delete_branch_on_merge = lookup(each.value, "delete_branch_on_merge", true)

  # Security settings - Enhanced for compliance
  vulnerability_alerts        = true
  web_commit_signoff_required = lookup(each.value, "require_signoff", false)

  # Topics for categorization
  topics = concat(
    lookup(each.value, "topics", []),
    ["migrated-from-ado", "ado-migration"]
  )

  # Archive instead of delete on destroy
  archive_on_destroy = true

  lifecycle {
    prevent_destroy = false
    # Runtime validation to ensure visibility is private
    precondition {
      condition     = coalesce(each.value.visibility, "private") == "private"
      error_message = "Security policy violation: Repository ${each.value.name} must be private. Current visibility: ${each.value.visibility}."
    }
  }
}

# Configure branch protection for main/master branches
# checkov:skip=CKV_GIT_5: Required approving review count enforced to minimum 2 via max() function
resource "github_branch_protection" "main_branch" {
  for_each = var.repositories

  repository_id = github_repository.migrated_repos[each.key].node_id
  pattern       = lookup(each.value, "default_branch", "main")

  # Require pull request reviews - CKV_GIT_5: Enforced minimum 2 approvals
  required_pull_request_reviews {
    dismiss_stale_reviews      = lookup(each.value.branch_protection, "dismiss_stale_reviews", true)
    require_code_owner_reviews = lookup(each.value.branch_protection, "require_code_owner_reviews", false)
    # Enforce minimum 2 approvals - max() ensures minimum of 2
    required_approving_review_count = max(lookup(each.value.branch_protection, "required_approving_review_count", 2), 2)
  }

  # Require status checks
  required_status_checks {
    strict   = lookup(each.value.branch_protection, "strict_status_checks", true)
    contexts = lookup(each.value.branch_protection, "required_checks", [])
  }

  # Additional protections
  enforce_admins                  = lookup(each.value.branch_protection, "enforce_admins", false)
  require_signed_commits          = lookup(each.value.branch_protection, "require_signed_commits", false)
  require_conversation_resolution = lookup(each.value.branch_protection, "require_conversation_resolution", true)

  depends_on = [github_repository.migrated_repos]
}

# Create teams and assign repository access
resource "github_team" "migration_teams" {
  for_each = var.teams

  name        = each.value.name
  description = each.value.description
  privacy     = lookup(each.value, "privacy", "closed")
}

# Assign team access to repositories
resource "github_team_repository" "team_repo_access" {
  for_each = local.team_repo_assignments

  team_id    = github_team.migration_teams[each.value.team_key].id
  repository = github_repository.migrated_repos[each.value.repo_key].name
  permission = each.value.permission
}

# Configure repository webhooks for CI/CD integration
resource "github_repository_webhook" "cicd_webhooks" {
  for_each = {
    for repo_key, repo in var.repositories : repo_key => repo
    if lookup(repo, "webhook_url", null) != null
  }

  repository = github_repository.migrated_repos[each.key].name

  configuration {
    url          = each.value.webhook_url
    content_type = "json"
    insecure_ssl = false
    secret       = lookup(each.value, "webhook_secret", null)
  }

  events = lookup(each.value, "webhook_events", ["push", "pull_request"])
}

# Local values for complex transformations
locals {
  # Flatten team-repository assignments
  team_repo_assignments = merge([
    for team_key, team in var.teams : {
      for repo_key in lookup(team, "repositories", []) : "${team_key}-${repo_key}" => {
        team_key   = team_key
        repo_key   = repo_key
        permission = lookup(team, "permission", "push")
      }
    }
  ]...)
}
