# ---------------------------------------------------------------
# CloudWatch Dashboard — AaaS MRI Inference
#
# Covers all three compute tiers:
#   Lambda  (serverless)
#   ECS     (Fargate container)
#   EC2     (IaaS Docker)
# plus the shared API Gateway front-end.
# ---------------------------------------------------------------
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name_prefix}-aaas-dashboard"

  dashboard_body = jsonencode({
    widgets = [

      # ── Row 1: Lambda Invocations & Errors ───────────────────
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "Lambda — Invocations, Errors & Throttles"
          view    = "timeSeries"
          stacked = false
          region  = var.region
          period  = 60
          stat    = "Sum"
          metrics = [
            ["AWS/Lambda", "Invocations", "FunctionName", var.lambda_function_name, { label = "Invocations", color = "#4facfe" }],
            ["AWS/Lambda", "Errors",      "FunctionName", var.lambda_function_name, { label = "Errors",      color = "#f5576c" }],
            ["AWS/Lambda", "Throttles",   "FunctionName", var.lambda_function_name, { label = "Throttles",   color = "#ffa500" }]
          ]
        }
      },

      # ── Row 1: Lambda Duration Percentiles ───────────────────
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "Lambda — Duration Percentiles (ms)"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/Lambda", "Duration", "FunctionName", var.lambda_function_name, { stat = "p50",     label = "P50",     color = "#43e97b" }],
            ["AWS/Lambda", "Duration", "FunctionName", var.lambda_function_name, { stat = "p90",     label = "P90",     color = "#fa7072" }],
            ["AWS/Lambda", "Duration", "FunctionName", var.lambda_function_name, { stat = "p99",     label = "P99",     color = "#f5576c" }],
            ["AWS/Lambda", "Duration", "FunctionName", var.lambda_function_name, { stat = "Average", label = "Average", color = "#4facfe" }]
          ]
        }
      },

      # ── Row 2: Lambda Cold-Start (Init Duration) ─────────────
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "Lambda — Init Duration / Cold Starts (ms)"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/Lambda", "InitDuration", "FunctionName", var.lambda_function_name, { stat = "Maximum", label = "Max Init Duration", color = "#f5576c" }],
            ["AWS/Lambda", "InitDuration", "FunctionName", var.lambda_function_name, { stat = "Average", label = "Avg Init Duration", color = "#4facfe" }]
          ]
        }
      },

      # ── Row 2: Lambda Concurrent Executions ─────────────────
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "Lambda — Concurrent Executions"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/Lambda", "ConcurrentExecutions", "FunctionName", var.lambda_function_name, { stat = "Maximum", label = "Max Concurrent", color = "#4facfe" }]
          ]
        }
      },

      # ── Row 3: API Gateway Request Count & Error Rates ───────
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6
        properties = {
          title  = "API Gateway — Request Count & Error Rates"
          view   = "timeSeries"
          stacked = false
          region = var.region
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/ApiGateway", "Count",    "ApiId", var.api_gateway_id, { label = "Total Requests", color = "#4facfe" }],
            ["AWS/ApiGateway", "4XXError", "ApiId", var.api_gateway_id, { label = "4XX Errors",     color = "#ffc107" }],
            ["AWS/ApiGateway", "5XXError", "ApiId", var.api_gateway_id, { label = "5XX Errors",     color = "#f5576c" }]
          ]
        }
      },

      # ── Row 3: API Gateway Latency ───────────────────────────
      {
        type   = "metric"
        x      = 12
        y      = 12
        width  = 12
        height = 6
        properties = {
          title  = "API Gateway — Latency (ms)"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/ApiGateway", "IntegrationLatency", "ApiId", var.api_gateway_id, { stat = "p50",     label = "Integration P50" }],
            ["AWS/ApiGateway", "IntegrationLatency", "ApiId", var.api_gateway_id, { stat = "p99",     label = "Integration P99", color = "#f5576c" }],
            ["AWS/ApiGateway", "Latency",            "ApiId", var.api_gateway_id, { stat = "Average", label = "Total Avg",        color = "#4facfe" }]
          ]
        }
      },

      # ── Row 4: ECS CPU & Memory Utilisation ──────────────────
      {
        type   = "metric"
        x      = 0
        y      = 18
        width  = 12
        height = 6
        properties = {
          title  = "ECS Fargate — CPU & Memory Utilisation (%)"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/ECS", "CPUUtilization",    "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "CPU %",    color = "#4facfe" }],
            ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "Memory %", color = "#fa7072" }]
          ]
          yAxis = { left = { min = 0, max = 100 } }
        }
      },

      # ── Row 4: EC2 CPU Utilisation ───────────────────────────
      {
        type   = "metric"
        x      = 12
        y      = 18
        width  = 12
        height = 6
        properties = {
          title  = "EC2 t3.medium — CPU Utilisation (%)"
          view   = "timeSeries"
          region = var.region
          period = 60
          metrics = [
            ["AWS/EC2", "CPUUtilization", "InstanceId", var.ec2_instance_id, { stat = "Average", label = "CPU %", color = "#4facfe" }]
          ]
          yAxis = { left = { min = 0, max = 100 } }
        }
      }
    ]
  })
}

# ---------------------------------------------------------------
# Alarm: Lambda error count > 5 within any 5-minute window
# ---------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.name_prefix}-lambda-error-count"
  alarm_description   = "Lambda error count >= 5 over a 5-minute window"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = var.lambda_function_name }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  tags = {
    Name = "${var.name_prefix}-lambda-error-alarm"
  }
}

# ---------------------------------------------------------------
# Alarm: Lambda P99 duration > 90 000 ms (75% of 120 s timeout)
# ---------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "lambda_duration_p99" {
  alarm_name          = "${var.name_prefix}-lambda-p99-duration"
  alarm_description   = "Lambda P99 duration >= 90 000 ms over a 5-minute window"
  namespace           = "AWS/Lambda"
  metric_name         = "Duration"
  dimensions          = { FunctionName = var.lambda_function_name }
  extended_statistic  = "p99"
  period              = 300
  evaluation_periods  = 1
  threshold           = 90000
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  tags = {
    Name = "${var.name_prefix}-lambda-duration-alarm"
  }
}

# ---------------------------------------------------------------
# Alarm: API Gateway 5XX errors > 5 within any 5-minute window
# ---------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "api_5xx" {
  alarm_name          = "${var.name_prefix}-api-5xx-errors"
  alarm_description   = "API Gateway 5XX error count >= 5 over a 5-minute window"
  namespace           = "AWS/ApiGateway"
  metric_name         = "5XXError"
  dimensions          = { ApiId = var.api_gateway_id }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  tags = {
    Name = "${var.name_prefix}-api-5xx-alarm"
  }
}
