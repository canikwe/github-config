locals {
  # Settings every myBudee API app shares. Secrets (RAILS_MASTER_KEY,
  # JWT_SECRET) are set by hand with `heroku config:set`, never here.
  shared_config = {
    RAILS_ENV           = "production"
    RACK_ENV            = "production"
    RAILS_LOG_TO_STDOUT = "enabled"
  }
}

resource "heroku_pipeline" "mybudee_api" {
  name = "mybudee-api"
}

# Staging: deployed by GitHub Actions from the backend's staging branch
# (canikwe/mybudee-backend#75), never by Heroku's own automatic deploys.
# heroku-24, not heroku-26: bootsnap 1.17.0 doesn't compile with heroku-26's
# compiler. Move up once the gem upgrades in Phases 2 and 3 land.
resource "heroku_app" "staging" {
  name   = "my-budee-backend-staging"
  region = "us"
  stack  = "heroku-24"
}

resource "heroku_addon" "staging_database" {
  app_id = heroku_app.staging.id
  plan   = "heroku-postgresql:essential-0"
}

resource "heroku_app_config_association" "staging" {
  app_id = heroku_app.staging.id
  vars = merge(local.shared_config, {
    APP_ENV = "staging"
    # The only site browsers may call the API from (canikwe/mybudee-backend#58).
    CORS_ALLOWED_ORIGINS = "https://staging--my-budee.netlify.app"
  })
}

resource "heroku_app_feature" "staging_dyno_metadata" {
  app_id = heroku_app.staging.id
  name   = "runtime-dyno-metadata"
}

resource "heroku_pipeline_coupling" "staging" {
  app_id   = heroku_app.staging.id
  pipeline = heroku_pipeline.mybudee_api.id
  stage    = "staging"
}

# Production: the existing app, imported (see imports.tf). It runs its old
# code on heroku-18 until canikwe/mybudee-backend#74 moves it to the setup
# staging proves. `stack` is the stack for its next build, which is already
# heroku-22. Its automatic deploys are switched off in the dashboard.
resource "heroku_app" "production" {
  name   = "my-budee-backend"
  region = "us"
  stack  = "heroku-22"

  lifecycle {
    prevent_destroy = true
  }
}

resource "heroku_addon" "production_database" {
  app_id = heroku_app.production.id
  plan   = "heroku-postgresql:essential-0"

  lifecycle {
    prevent_destroy = true
  }
}

resource "heroku_app_config_association" "production" {
  app_id = heroku_app.production.id
  vars = merge(local.shared_config, {
    APP_ENV = "production"
    # Its old code ignores this until canikwe/mybudee-backend#74 deploys the current code.
    CORS_ALLOWED_ORIGINS = "https://my-budee.netlify.app"
  })
}

resource "heroku_app_feature" "production_dyno_metadata" {
  app_id = heroku_app.production.id
  name   = "runtime-dyno-metadata"
}

resource "heroku_pipeline_coupling" "production" {
  app_id   = heroku_app.production.id
  pipeline = heroku_pipeline.mybudee_api.id
  stage    = "production"
}

# One Eco web dyno each. Production keeps its until #74.
resource "heroku_formation" "staging_web" {
  app_id   = heroku_app.staging.id
  type     = "web"
  quantity = 1
  size     = "eco"
}

resource "heroku_formation" "production_web" {
  app_id   = heroku_app.production.id
  type     = "web"
  quantity = 1
  size     = "eco"
}
