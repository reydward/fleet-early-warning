# API Gateway REST API
resource "aws_api_gateway_rest_api" "fleet_api" {
  name        = "${var.project_name}-api-${var.environment}"
  description = "Fleet Early Warning System API"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# API Gateway Resource
resource "aws_api_gateway_resource" "fleet_events" {
  rest_api_id = aws_api_gateway_rest_api.fleet_api.id
  parent_id   = aws_api_gateway_rest_api.fleet_api.root_resource_id
  path_part   = "fleet-events"
}

# API Gateway Method
resource "aws_api_gateway_method" "fleet_events_post" {
  rest_api_id   = aws_api_gateway_rest_api.fleet_api.id
  resource_id   = aws_api_gateway_resource.fleet_events.id
  http_method   = "POST"
  authorization = "NONE"

  request_models = {
    "application/json" = aws_api_gateway_model.fleet_event_model.name
  }
}

# API Gateway Model for request validation
resource "aws_api_gateway_model" "fleet_event_model" {
  rest_api_id  = aws_api_gateway_rest_api.fleet_api.id
  name         = "FleetEventModel"
  content_type = "application/json"

  schema = jsonencode({
    "$schema" = "http://json-schema.org/draft-04/schema#"
    title     = "Fleet Event Schema"
    type      = "object"
    properties = {
      type = {
        type = "string"
        enum = ["Position", "Emergency"]
      }
      vehicle_plate = {
        type = "string"
      }
      coordinates = {
        type = "object"
        properties = {
          latitude = {
            type = "number"
          }
          longitude = {
            type = "number"
          }
        }
        required = ["latitude", "longitude"]
      }
      status = {
        type = "string"
      }
    }
    required = ["type", "vehicle_plate", "coordinates", "status"]
  })
}

# IAM Role for API Gateway to access SQS
resource "aws_iam_role" "api_gateway_sqs_role" {
  name = "${var.project_name}-apigateway-sqs-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "apigateway.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# IAM Policy for API Gateway to send messages to SQS
resource "aws_iam_role_policy" "api_gateway_sqs_policy" {
  name = "${var.project_name}-apigateway-sqs-policy-${var.environment}"
  role = aws_iam_role.api_gateway_sqs_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:SendMessage"
        ]
        Resource = aws_sqs_queue.fleet_events_queue.arn
      }
    ]
  })
}

# API Gateway Integration with SQS
resource "aws_api_gateway_integration" "fleet_events_integration" {
  rest_api_id = aws_api_gateway_rest_api.fleet_api.id
  resource_id = aws_api_gateway_resource.fleet_events.id
  http_method = aws_api_gateway_method.fleet_events_post.http_method

  integration_http_method = "POST"
  type                   = "AWS"
  uri                    = "arn:aws:apigateway:${data.aws_region.current.name}:sqs:path/${data.aws_caller_identity.current.account_id}/${aws_sqs_queue.fleet_events_queue.name}"
  credentials            = aws_iam_role.api_gateway_sqs_role.arn

  request_parameters = {
    "integration.request.header.Content-Type" = "'application/x-www-form-urlencoded'"
  }

  request_templates = {
    "application/json" = "Action=SendMessage&MessageBody=$util.urlEncode($input.body)"
  }
}

# API Gateway Method Response
resource "aws_api_gateway_method_response" "fleet_events_response_200" {
  rest_api_id = aws_api_gateway_rest_api.fleet_api.id
  resource_id = aws_api_gateway_resource.fleet_events.id
  http_method = aws_api_gateway_method.fleet_events_post.http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }
}

# API Gateway Integration Response
resource "aws_api_gateway_integration_response" "fleet_events_integration_response" {
  rest_api_id = aws_api_gateway_rest_api.fleet_api.id
  resource_id = aws_api_gateway_resource.fleet_events.id
  http_method = aws_api_gateway_method.fleet_events_post.http_method
  status_code = aws_api_gateway_method_response.fleet_events_response_200.status_code

  response_templates = {
    "application/json" = jsonencode({
      message = "Event received successfully"
    })
  }

  depends_on = [aws_api_gateway_integration.fleet_events_integration]
}

# API Gateway Deployment
resource "aws_api_gateway_deployment" "fleet_api_deployment" {
  rest_api_id = aws_api_gateway_rest_api.fleet_api.id
  stage_name  = var.environment

  depends_on = [
    aws_api_gateway_method.fleet_events_post,
    aws_api_gateway_integration.fleet_events_integration,
    aws_api_gateway_integration_response.fleet_events_integration_response
  ]

  lifecycle {
    create_before_destroy = true
  }
}

# API Gateway Usage Plan for throttling
resource "aws_api_gateway_usage_plan" "fleet_api_usage_plan" {
  name = "${var.project_name}-usage-plan-${var.environment}"

  api_stages {
    api_id = aws_api_gateway_rest_api.fleet_api.id
    stage  = var.environment
  }

  throttle_settings {
    rate_limit  = 15    # 15 requests per second
    burst_limit = 1000  # 1000 requests burst capacity
  }

  depends_on = [aws_api_gateway_deployment.fleet_api_deployment]

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}