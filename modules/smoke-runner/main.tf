resource "terraform_data" "runner" {
  input = "${var.project_name}-smoke-runner"
}
