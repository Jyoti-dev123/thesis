terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  # Optional: remote state in S3 (uncomment after first apply)
  # backend "s3" {
  #   bucket = "your-terraform-state-bucket"
  #   key    = "aaas/terraform.tfstate"
  #   region = "us-east-1"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# ---------------------------------------------------------------
# Data sources
# ---------------------------------------------------------------
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  name_prefix = "${var.project_name}-${var.environment}"
}

# ---------------------------------------------------------------
# Module: KMS + Secrets Manager
# ---------------------------------------------------------------
module "security" {
  source       = "./modules/security"
  name_prefix  = local.name_prefix
  account_id   = local.account_id
  region       = local.region
}

# ---------------------------------------------------------------
# Module: S3 buckets
# ---------------------------------------------------------------
module "s3" {
  source       = "./modules/s3"
  name_prefix  = local.name_prefix
  kms_key_arn  = module.security.kms_key_arn
}

# ---------------------------------------------------------------
# Module: DynamoDB
# ---------------------------------------------------------------
module "dynamodb" {
  source      = "./modules/dynamodb"
  name_prefix = local.name_prefix
  kms_key_arn = module.security.kms_key_arn
}

# ---------------------------------------------------------------
# Module: ECR repositories
# ---------------------------------------------------------------
module "ecr" {
  source      = "./modules/ecr"
  name_prefix = local.name_prefix
}

# ---------------------------------------------------------------
# Module: IAM roles
# ---------------------------------------------------------------
module "iam" {
  source             = "./modules/iam"
  name_prefix        = local.name_prefix
  account_id         = local.account_id
  region             = local.region
  model_bucket_arn   = module.s3.model_bucket_arn
  image_bucket_arn   = module.s3.image_bucket_arn
  dynamodb_table_arn = module.dynamodb.table_arn
  kms_key_arn        = module.security.kms_key_arn
  secret_arn         = module.security.secret_arn
}

# ---------------------------------------------------------------
# Module: Lambda (serverless inference)
# ---------------------------------------------------------------
module "lambda" {
  source             = "./modules/lambda"
  name_prefix        = local.name_prefix
  region             = local.region
  lambda_role_arn    = module.iam.lambda_role_arn
  ecr_image_uri      = module.ecr.lambda_image_uri
  model_bucket       = module.s3.model_bucket_name
  model_key          = var.model_s3_key
  model_table        = module.dynamodb.table_name
  kms_key_arn        = module.security.kms_key_arn
}

# ---------------------------------------------------------------
# Module: API Gateway → Lambda
# ---------------------------------------------------------------
module "api_gateway" {
  source             = "./modules/api_gateway"
  name_prefix        = local.name_prefix
  lambda_invoke_arn  = module.lambda.lambda_invoke_arn
  lambda_arn         = module.lambda.lambda_arn
  environment        = var.environment
}

# ---------------------------------------------------------------
# Module: ECS/Fargate (container inference) — optional
# ---------------------------------------------------------------
module "ecs" {
  source            = "./modules/ecs"
  name_prefix       = local.name_prefix
  region            = local.region
  account_id        = local.account_id
  ecs_task_role_arn = module.iam.ecs_task_role_arn
  ecs_exec_role_arn = module.iam.ecs_exec_role_arn
  ecr_image_uri     = module.ecr.ecs_image_uri
  model_bucket      = module.s3.model_bucket_name
  model_key         = var.model_s3_key
  model_table       = module.dynamodb.table_name
  vpc_id            = var.vpc_id
  subnet_ids        = var.subnet_ids
}

# ---------------------------------------------------------------
# Module: EC2 (IaaS Docker) — third compute tier
#
# Cloud Design Pattern — Pluggable Compute Backend:
#   Lambda   → event-driven serverless (no infrastructure)
#   ECS      → managed containers     (no instance management)
#   EC2      → IaaS with Docker       (full OS control)
# All three run the same container image from ECR and expose the
# same /predict + /models API contract.
# ---------------------------------------------------------------
module "ec2" {
  source             = "./modules/ec2"
  name_prefix        = local.name_prefix
  region             = local.region
  account_id         = local.account_id
  ecr_image_uri      = module.ecr.ecs_image_uri   # reuse the ECS image
  model_bucket       = module.s3.model_bucket_name
  model_bucket_arn   = module.s3.model_bucket_arn
  image_bucket_arn   = module.s3.image_bucket_arn
  model_key          = var.model_s3_key
  model_table        = module.dynamodb.table_name
  dynamodb_table_arn = module.dynamodb.table_arn
  kms_key_arn        = module.security.kms_key_arn
  instance_type      = var.ec2_instance_type
  vpc_id             = var.vpc_id
  subnet_id          = var.ec2_subnet_id
  key_pair_name      = var.ec2_key_pair_name
}

# ---------------------------------------------------------------
# Module: CloudWatch Dashboard + Alarms
# Unified observability across Lambda, ECS, EC2, and API Gateway
# ---------------------------------------------------------------
module "cloudwatch" {
  source               = "./modules/cloudwatch"
  name_prefix          = local.name_prefix
  region               = local.region
  lambda_function_name = module.lambda.lambda_name
  api_gateway_id       = module.api_gateway.api_id
  ecs_cluster_name     = module.ecs.cluster_name
  ecs_service_name     = module.ecs.service_name
  ec2_instance_id      = module.ec2.instance_id
}
