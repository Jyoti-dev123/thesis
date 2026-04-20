output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "dashboard_arn" {
  description = "ARN of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_arn
}

output "lambda_error_alarm_arn" {
  description = "ARN of the Lambda error-count alarm"
  value       = aws_cloudwatch_metric_alarm.lambda_errors.arn
}

output "lambda_duration_p99_alarm_arn" {
  description = "ARN of the Lambda P99 duration alarm"
  value       = aws_cloudwatch_metric_alarm.lambda_duration_p99.arn
}

output "api_5xx_alarm_arn" {
  description = "ARN of the API Gateway 5XX alarm"
  value       = aws_cloudwatch_metric_alarm.api_5xx.arn
}
