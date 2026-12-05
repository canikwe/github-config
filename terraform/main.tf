# Authenticates with the GITHUB_TOKEN environment variable.
provider "github" {
  owner = "canikwe"
}

data "github_repository" "mybudee_frontend" {
  full_name = "canikwe/mybudee-frontend"
}
