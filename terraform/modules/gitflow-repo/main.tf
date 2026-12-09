# Everything one gitflow repo needs: a staging branch that is the default,
# and rulesets protecting staging and main.

resource "github_branch" "staging" {
  repository = var.repository
  branch     = "staging"
}

resource "github_branch_default" "this" {
  repository = var.repository
  branch     = github_branch.staging.branch
}

resource "github_repository_ruleset" "protect_staging" {
  repository  = var.repository
  name        = "Protect staging"
  target      = "branch"
  enforcement = "active"

  # The backmerge pushes straight to staging as the App. "always" lets it push
  # without a PR; "pull_request" would still block a direct push.
  bypass_actors {
    actor_id    = var.app_id
    actor_type  = "Integration"
    bypass_mode = "always"
  }

  conditions {
    ref_name {
      include = ["refs/heads/staging"]
      exclude = []
    }
  }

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

    # A PR must be up to date with staging, and pass its checks again after
    # catching up, before it can merge. Otherwise two PRs that each pass alone
    # are only tested together after both are on staging, which deploys.
    required_status_checks {
      strict_required_status_checks_policy = true
      do_not_enforce_on_create             = false

      dynamic "required_check" {
        for_each = var.required_checks
        content {
          context = required_check.value
        }
      }
    }
  }
}

# Releases into main must use a merge commit, so staging can fast-forward to
# main afterwards. Nobody may bypass this ruleset.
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

  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      required_approving_review_count   = 0
      dismiss_stale_reviews_on_push     = false
      require_code_owner_review         = false
      require_last_push_approval        = false
      required_review_thread_resolution = false
      allowed_merge_methods             = ["merge"]
    }

    required_status_checks {
      strict_required_status_checks_policy = false
      do_not_enforce_on_create             = false

      dynamic "required_check" {
        for_each = var.required_checks
        content {
          context = required_check.value
        }
      }
    }
  }
}

# Automatic Copilot reviews on PRs into the default branch (staging) only.
# Request a review by hand on release PRs into main.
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
