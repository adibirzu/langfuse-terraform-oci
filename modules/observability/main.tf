resource "terraform_data" "runbook" {
  input = {
    log_analytics = var.enable_log_analytics
    alarms        = var.enable_alarms
  }
}
