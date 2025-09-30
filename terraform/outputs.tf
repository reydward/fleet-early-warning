output "api_gateway_url" {
  description = "URL of the API Gateway endpoint"
  value       = aws_api_gateway_deployment.fleet_api_deployment.invoke_url
}

output "api_gateway_endpoint" {
  description = "Full API Gateway endpoint URL"
  value       = "${aws_api_gateway_deployment.fleet_api_deployment.invoke_url}fleet-events"
}

output "sqs_queue_url" {
  description = "URL of the SQS queue"
  value       = aws_sqs_queue.fleet_events_queue.url
}

output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.fleet_processor.function_name
}

output "ses_identity_arn" {
  description = "ARN of the SES identity"
  value       = aws_ses_email_identity.notification_sender.arn
}