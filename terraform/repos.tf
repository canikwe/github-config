module "mybudee_frontend" {
  source = "./modules/gitflow-repo"

  repository      = "mybudee-frontend"
  required_checks = ["Type-check, test and build", "Cypress end-to-end"]
}

# Protect staging was imported at the root in #5. Move it into the module
# instead of deleting and re-creating it, so it keeps ID 27964734.
moved {
  from = github_repository_ruleset.mybudee_frontend_protect_staging
  to   = module.mybudee_frontend.github_repository_ruleset.protect_staging
}

# These already exist on GitHub. Import them instead of creating duplicates.
import {
  to = module.mybudee_frontend.github_branch.staging
  id = "mybudee-frontend:staging"
}

import {
  to = module.mybudee_frontend.github_repository_ruleset.copilot_code_review
  id = "mybudee-frontend:27947408"
}
