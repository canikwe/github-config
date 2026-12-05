terraform {
  required_version = ">= 1.17"

  # No backend or cloud block: state stays in a local terraform.tfstate.
  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}
