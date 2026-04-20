variable "name_prefix" {
  description = "Name prefix applied to all CloudWatch resources"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "lambda_function_name" {
  description = "Name of the Lambda inference function"
  type        = string
}

variable "api_gateway_id" {
  description = "HTTP API Gateway ID"
  type        = string
}

variable "ecs_cluster_name" {
  description = "ECS cluster name"
  type        = string
}

variable "ecs_service_name" {
  description = "ECS service name"
  type        = string
}

variable "ec2_instance_id" {
  description = "EC2 inference instance ID"
  type        = string
}
