variable "aws_region" {
    type    = string
    default = "us-east-1"
    description = "aws region for deployment"
}

variable "environment" {
    type        = string
    default     = "prod"
    description = "Deployment environment name"
}

variable "project_name" {
    type        = string
    default     = "sec-scanner"
    description = "Name prefix for all infrastucture resources"
}

# Trigger initial CI/CD pipeline verification
# trigger
