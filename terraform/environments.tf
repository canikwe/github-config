# GitHub deploy environments, the one branch allowed to deploy to each, and
# their settings that aren't secret. Their secrets (such as HEROKU_API_KEY and
# NETLIFY_AUTH_TOKEN) are set by hand with `gh secret set --env`, never here,
# so they stay out of the state.
locals {
  deploy_environments = {
    "mybudee-backend:staging"     = { repository = "mybudee-backend", environment = "staging", branch = "staging" }
    "mybudee-frontend:staging"    = { repository = "mybudee-frontend", environment = "staging", branch = "staging" }
    "mybudee-frontend:production" = { repository = "mybudee-frontend", environment = "production", branch = "main" }
  }

  # Read by each repo's deploy job as `vars.<NAME>`.
  environment_variables = {
    "mybudee-frontend:staging" = {
      REACT_APP_BASE_URL = "https://my-budee-backend-staging-92a001a6bd8d.herokuapp.com/api/v1"
      REACT_APP_ENV      = "staging"
      NETLIFY_SITE_ID    = "de01658b-5eca-4d6a-834d-f6d2ee152f39"
    }
    "mybudee-frontend:production" = {
      REACT_APP_BASE_URL = "https://my-budee-backend-9bd64d1b90b9.herokuapp.com/api/v1"
      REACT_APP_ENV      = "production"
      NETLIFY_SITE_ID    = "de01658b-5eca-4d6a-834d-f6d2ee152f39"
    }
  }

  # One entry per variable, keyed "<repo>:<environment>:<NAME>".
  environment_variable_entries = merge([
    for env_key, variables in local.environment_variables : {
      for name, value in variables : "${env_key}:${name}" => { env_key = env_key, name = name, value = value }
    }
  ]...)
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

resource "github_actions_environment_variable" "deploy" {
  for_each = local.environment_variable_entries

  repository    = local.deploy_environments[each.value.env_key].repository
  environment   = github_repository_environment.deploy[each.value.env_key].environment
  variable_name = each.value.name
  value         = each.value.value
}
