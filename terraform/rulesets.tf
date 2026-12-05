# "Protect staging" on mybudee-frontend was created by hand. The import block
# brings it under Terraform without changing it. Import ID: <repo>:<ruleset id>.
import {
  to = github_repository_ruleset.mybudee_frontend_protect_staging
  id = "mybudee-frontend:27964734"
}

resource "github_repository_ruleset" "mybudee_frontend_protect_staging" {
  repository  = "mybudee-frontend"
  name        = "Protect staging"
  target      = "branch"
  enforcement = "active"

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

    required_status_checks {
      strict_required_status_checks_policy = false
      do_not_enforce_on_create             = false

      required_check {
        context = "Type-check, test and build"
      }
      required_check {
        context = "Cypress end-to-end"
      }
    }
  }
}
