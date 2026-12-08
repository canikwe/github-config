# The production app and its database already exist; Terraform adopts them
# instead of creating new ones.
import {
  to = heroku_app.production
  id = "my-budee-backend"
}

import {
  to = heroku_addon.production_database
  id = "c347fcd6-dedb-4465-bd41-d673d117cb20"
}

import {
  to = heroku_formation.production_web
  id = "my-budee-backend:web"
}

# Staging's web dyno was created by its first deploy (canikwe/mybudee-backend#75).
import {
  to = heroku_formation.staging_web
  id = "my-budee-backend-staging:web"
}
