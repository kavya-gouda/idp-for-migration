# Outputs for Repository Migration Platform

output "organization_info" {
  description = "GitHub organization information"
  value = {
    name        = data.github_organization.org.name
    login       = data.github_organization.org.login
    description = data.github_organization.org.description
    plan        = data.github_organization.org.plan
  }
}

output "repositories" {
  description = "Created GitHub repositories"
  value = {
    for key, repo in github_repository.migrated_repos : key => {
      name           = repo.name
      full_name      = repo.full_name
      html_url       = repo.html_url
      ssh_clone_url  = repo.ssh_clone_url
      http_clone_url = repo.http_clone_url
      git_clone_url  = repo.git_clone_url
      visibility     = repo.visibility
      default_branch = repo.default_branch
      topics         = repo.topics
    }
  }
}

output "repository_urls" {
  description = "Quick reference for repository URLs"
  value = {
    for key, repo in github_repository.migrated_repos : key => repo.html_url
  }
}

output "teams" {
  description = "Created GitHub teams"
  value = {
    for key, team in github_team.migration_teams : key => {
      name = team.name
      id   = team.id
      slug = team.slug
    }
  }
}

output "migration_summary" {
  description = "Summary of migration resources"
  value = {
    total_repositories = length(github_repository.migrated_repos)
    total_teams        = length(github_team.migration_teams)
    organization       = var.github_organization
  }
}
