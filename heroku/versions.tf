terraform {
  required_version = ">= 1.17"

  # No backend or cloud block: state stays in a local terraform.tfstate, kept
  # apart from ../terraform's. It holds every config var and the database
  # URLs, so it's secret: never commit it, and run this from one machine
  # until the state moves to HCP Terraform.
  required_providers {
    heroku = {
      source  = "heroku/heroku"
      version = "~> 5.4"
    }
  }
}

# Credentials come from HEROKU_API_KEY or the Heroku CLI login (~/.netrc).
provider "heroku" {}
