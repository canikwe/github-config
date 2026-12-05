variable "repository" {
  description = "Name of the repo, without the owner."
  type        = string
}

variable "required_checks" {
  description = "CI check names that must pass before a PR into staging or main can merge."
  type        = list(string)
}
