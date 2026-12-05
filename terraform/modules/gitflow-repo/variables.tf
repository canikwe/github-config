variable "repository" {
  description = "Name of the repo, without the owner."
  type        = string
}

variable "app_id" {
  description = "App ID of the canikwe-gitflow GitHub App, which may push to staging without a PR."
  type        = number
}

variable "required_checks" {
  description = "CI check names that must pass before a PR into staging or main can merge."
  type        = list(string)
}
