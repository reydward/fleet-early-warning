# SES Email Identity for sending notifications
resource "aws_ses_email_identity" "notification_sender" {
  email = var.notification_sender_email
}

# SES Email Identity for receiving notifications (required in sandbox mode)
resource "aws_ses_email_identity" "notification_recipient" {
  email = var.gmail_email
}

# SES Configuration Set for tracking email delivery
resource "aws_ses_configuration_set" "fleet_notifications" {
  name = "${var.project_name}-notifications-${var.environment}"

  delivery_options {
    tls_policy = "Require"
  }
}

# CloudWatch Event Destination for SES
resource "aws_ses_event_destination" "cloudwatch" {
  name                   = "cloudwatch-event-destination"
  configuration_set_name = aws_ses_configuration_set.fleet_notifications.name
  enabled                = true
  matching_types         = ["send", "delivery", "bounce", "complaint"]

  cloudwatch_destination {
    default_value  = "default"
    dimension_name = "MessageTag"
    value_source   = "messageTag"
  }
}