# SQS Queue for vehicle events
resource "aws_sqs_queue" "fleet_events_queue" {
  name                       = "${var.project_name}-events-${var.environment}"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 1209600 # 14 days
  receive_wait_time_seconds  = 20      # Long polling

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.fleet_events_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# Dead Letter Queue for failed messages
resource "aws_sqs_queue" "fleet_events_dlq" {
  name                      = "${var.project_name}-events-dlq-${var.environment}"
  message_retention_seconds = 1209600 # 14 days

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# SQS Queue Policy to allow API Gateway to send messages
resource "aws_sqs_queue_policy" "fleet_events_queue_policy" {
  queue_url = aws_sqs_queue.fleet_events_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "apigateway.amazonaws.com"
        }
        Action = [
          "sqs:SendMessage"
        ]
        Resource = aws_sqs_queue.fleet_events_queue.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = "${aws_api_gateway_rest_api.fleet_api.execution_arn}/*/*"
          }
        }
      }
    ]
  })
}