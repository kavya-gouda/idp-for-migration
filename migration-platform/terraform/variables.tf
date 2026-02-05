# Variables for Repository Migration Platform

variable "github_organization" {
  description = "GitHub organization name where repositories will be created"
  type        = string
  default     = "kavyagm"
}

variable "repositories" {
  description = "Map of repositories to create in GitHub"
  type = map(object({
    name                   = string
    description            = string
    visibility             = string
    has_issues             = optional(bool, true)
    has_discussions        = optional(bool, false)
    has_projects           = optional(bool, true)
    has_wiki               = optional(bool, true)
    allow_merge_commit     = optional(bool, true)
    allow_squash_merge     = optional(bool, true)
    allow_rebase_merge     = optional(bool, true)
    allow_auto_merge       = optional(bool, false)
    delete_branch_on_merge = optional(bool, true)
    require_signoff        = optional(bool, false)
    default_branch         = optional(string, "main")
    topics                 = optional(list(string), [])
    webhook_url            = optional(string, null)
    webhook_secret         = optional(string, null)
    webhook_events         = optional(list(string), ["push", "pull_request"])

    branch_protection = optional(object({
      dismiss_stale_reviews           = optional(bool, true)
      require_code_owner_reviews      = optional(bool, false)
      required_approving_review_count = optional(number, 2)
      strict_status_checks            = optional(bool, true)
      required_checks                 = optional(list(string), [])
      enforce_admins                  = optional(bool, false)
      require_signed_commits          = optional(bool, false)
      require_conversation_resolution = optional(bool, true)
    }), {})
  }))
  default = {}
}

variable "teams" {
  description = "Map of GitHub teams to create and their repository access"
  type = map(object({
    name         = string
    description  = string
    privacy      = optional(string, "closed")
    repositories = optional(list(string), [])
    permission   = optional(string, "push")
  }))
  default = {}
}

variable "enable_security_features" {
  description = "Enable advanced security features (requires GitHub Advanced Security)"
  type        = bool
  default     = false
}

# Security validation - enforce private repositories
variable "enforce_private_repos" {
  description = "Enforce that all repositories must be private for security compliance"
  type        = bool
  default     = true

  validation {
    condition     = var.enforce_private_repos == true
    error_message = "Security policy requires all repositories to be private. Set enforce_private_repos = true."
  }
}
