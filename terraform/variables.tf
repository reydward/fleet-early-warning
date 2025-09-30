variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "fleet-early-warning"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "gmail_email" {
  description = "Gmail email address to receive emergency notifications"
  type        = string
}

variable "notification_sender_email" {
  description = "Email address to send notifications from (must be verified in SES)"
  type        = string
}