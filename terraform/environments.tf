# GitHub deploy environments, and the one branch allowed to deploy to each.
# Their secrets (such as HEROKU_API_KEY) are set by hand with
# `gh secret set --env`, never here, so they stay out of the state.
locals {
  deploy_environments = {
    "mybudee-backend:staging" = { repository = "mybudee-backend", environment = "staging", branch = "staging" }
  }
}

resource "github_repository_environment" "deploy" {
  for_each = local.deploy_environments

  repository  = each.value.repository
  environment = each.value.environment

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "deploy" {
  for_each = local.deploy_environments

  repository     = each.value.repository
  environment    = github_repository_environment.deploy[each.key].environment
  branch_pattern = each.value.branch
}
