output "default_branch" {
  description = "mybudee-frontend's default branch. Proves Terraform can read from GitHub."
  value       = data.github_repository.mybudee_frontend.default_branch
}
