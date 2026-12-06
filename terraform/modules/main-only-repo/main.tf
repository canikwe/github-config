# A repo with only a main branch: no staging, no deploy, no required CI.
# Every change reaches main through a PR.

resource "github_repository_ruleset" "protect_main" {
  repository  = var.repository
  name        = "Protect main"
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/heads/main"]
      exclude = []
    }
  }

  # No required_status_checks: these repos have no CI, and the API may reject
  # the rule with an empty list of checks. Nobody may bypass this ruleset.
  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      required_approving_review_count   = 0
      dismiss_stale_reviews_on_push     = false
      require_code_owner_review         = false
      require_last_push_approval        = false
      required_review_thread_resolution = false
      allowed_merge_methods             = ["merge", "squash", "rebase"]
    }
  }
}

# Automatic Copilot reviews on PRs into the default branch (main).
resource "github_repository_ruleset" "copilot_code_review" {
  repository  = var.repository
  name        = "Copilot code review"
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    copilot_code_review {
      review_draft_pull_requests = false
      review_on_push             = true
    }
  }
}
