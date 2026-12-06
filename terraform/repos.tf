# Every repo Terraform manages. To onboard a repo, add one entry here.
locals {
  # canikwe-gitflow GitHub App. Not a secret: it identifies the App.
  gitflow_app_id = 6016685

  # staging → main repos, with the CI checks that must pass before a PR into
  # staging or main can merge.
  gitflow_repos = {
    "mybudee-frontend" = ["Type-check, test and build", "Cypress end-to-end"]
    "mybudee-backend"  = ["RSpec"]
  }

  # Repos with only a main branch: no staging, no deploy, no CI. To protect
  # one, add its name here.
  main_only_repos = toset([
    "claude-skills",
  ])
}

module "gitflow_repo" {
  source   = "./modules/gitflow-repo"
  for_each = local.gitflow_repos

  repository      = each.key
  required_checks = each.value
  app_id          = local.gitflow_app_id
}

module "main_only_repo" {
  source   = "./modules/main-only-repo"
  for_each = local.main_only_repos

  repository = each.key
}

# The frontend was set up in #6 as module.mybudee_frontend. Move it to its
# for_each address instead of destroying and re-creating its resources.
moved {
  from = module.mybudee_frontend
  to   = module.gitflow_repo["mybudee-frontend"]
}

# These already exist on mybudee-backend. Import them instead of creating
# duplicates.
import {
  to = module.gitflow_repo["mybudee-backend"].github_branch.staging
  id = "mybudee-backend:staging"
}

import {
  to = module.gitflow_repo["mybudee-backend"].github_repository_ruleset.protect_staging
  id = "mybudee-backend:27964736"
}

import {
  to = module.gitflow_repo["mybudee-backend"].github_repository_ruleset.copilot_code_review
  id = "mybudee-backend:27947407"
}
