terraform {
  required_version = ">= 1.5.0"

  backend "s3" {
    bucket         = "sec-scanner-tfstate-iqqyfreeproj"
    key            = "prod_terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "sec-scanner-tflocks"
    encrypt        = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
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
