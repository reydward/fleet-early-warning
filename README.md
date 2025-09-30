# Fleet Early Warning System

A serverless AWS-based early warning system for vehicle fleet management that processes real-time events and sends emergency notifications via email.

## 🏗️ Architecture

- **API Gateway**: Receives vehicle events with rate limiting (15 req/sec, 1000 burst)
- **SQS**: Queues events for reliable processing
- **Lambda (Go)**: Processes events and detects emergencies
- **SES**: Sends emergency email notifications
- **CloudWatch**: Monitoring and logging

## 📋 Requirements

- AWS CLI configured with appropriate permissions
- Terraform >= 1.0
- Go >= 1.21
- Bash shell

## 🚀 Quick Start

### 1. Clone and Setup

```bash
git clone <repository-url>
cd fleet-early-warning
```

### 2. Configure Environment

Copy the example configuration file and fill in your values:

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Edit `terraform/terraform.tfvars`:

```hcl
aws_region     = "us-east-1"
project_name   = "fleet-early-warning"
environment    = "dev"

# Gmail address to receive emergency notifications
gmail_email = "your-email@gmail.com"

# Email address to send notifications from (must be verified in SES)
notification_sender_email = "noreply@yourdomain.com"
```

### 3. Deploy

Run the deployment script:

```bash
./deploy.sh
```

The script will:
- Build the Go Lambda function
- Deploy infrastructure with Terraform
- Display the API endpoint URL

### 4. Verify SES Email

**Important**: After deployment, go to the AWS SES Console and verify the sender email address specified in `notification_sender_email`.

### 5. Test the System

```bash
# Test with the API endpoint from deployment output
./test-api.sh https://axyim9d9na.execute-api.us-east-1.amazonaws.com/dev/fleet-events
```

## 📡 API Usage

### Send Vehicle Event

**Endpoint**: `POST https://axyim9d9na.execute-api.us-east-1.amazonaws.com/dev/fleet-events`

**Normal Position Event**:
```json
{
  "type": "Position",
  "vehicle_plate": "ABC-123",
  "coordinates": {
    "latitude": 40.7128,
    "longitude": -74.0060
  },
  "status": "OK"
}
```

**Emergency Event**:
```json
{
  "type": "Emergency",
  "vehicle_plate": "XYZ-789",
  "coordinates": {
    "latitude": 34.0522,
    "longitude": -118.2437
  },
  "status": "PANIC_BUTTON_PRESSED"
}
```

### Response
```json
{
  "message": "Event received successfully"
}
```

## 🔧 Performance Characteristics

- **Throughput**: 1000 requests in 30 seconds (burst capacity)
- **Rate Limit**: 15 requests/second sustained
- **Concurrency**: Maximum 8 Lambda instances
- **Emergency Response**: < 15 seconds notification delivery
- **Reliability**: 100% event processing with DLQ for failures

## 📊 Monitoring

### CloudWatch Dashboard
Access the monitoring dashboard in AWS CloudWatch to view:
- API Gateway metrics (requests, errors)
- Lambda metrics (invocations, duration, errors)
- SQS metrics (messages sent/received, queue depth)

### Log Analysis
Monitor logs in CloudWatch Logs:
- `/aws/lambda/fleet-early-warning-processor-dev`

Key log patterns:
```
[EVENT_RECEIVED] - All incoming events
[EMERGENCY_DETECTED] - Emergency events detected
[EMERGENCY_NOTIFICATION_SENT] - Email notifications sent
[NOTIFICATION_LATENCY] - Response time metrics
```

## 🛠️ Manual Operations

### Build Lambda Only
```bash
cd src/scripts
./build-lambda.sh
```

### Deploy Infrastructure Only
```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### Destroy Infrastructure
```bash
cd terraform
terraform destroy
```

## 💰 Cost Estimation

For typical usage (100K events/month):
- API Gateway: ~$3.50
- Lambda: ~$5.00
- SQS: ~$0.50
- SES: ~$1.00
- CloudWatch: ~$5.00
- **Total: ~$15/month**

## 🔐 Security Features

- IAM roles with least privilege access
- API Gateway request validation
- SQS message encryption at rest
- CloudWatch audit logging
- No hardcoded credentials

## 📁 Project Structure

```
fleet-early-warning/
├── terraform/              # Infrastructure as Code
│   ├── main.tf             # Provider configuration
│   ├── variables.tf        # Input variables
│   ├── outputs.tf          # Output values
│   ├── api_gateway.tf      # API Gateway resources
│   ├── lambda.tf           # Lambda function resources
│   ├── sqs.tf              # SQS queue resources
│   ├── ses.tf              # SES email resources
│   ├── cloudwatch.tf       # Monitoring resources
│   └── terraform.tfvars.example
├── src/
│   ├── lambda/             # Go Lambda source code
│   │   ├── main.go         # Lambda function implementation
│   │   └── go.mod          # Go module definition
│   └── scripts/
│       └── build-lambda.sh # Lambda build script
├── infrastructure/lambda/  # Built Lambda artifacts
├── deploy.sh               # Main deployment script
├── test-api.sh            # API testing script
└── README.md              # This file
```

## 🔍 Troubleshooting

### Common Issues

1. **SES Email Not Verified**
   - Go to AWS SES Console
   - Verify the sender email address
   - Check spam folder for verification email

2. **Lambda Function Fails**
   - Check CloudWatch Logs for error details
   - Verify IAM permissions
   - Ensure environment variables are set correctly

3. **API Gateway 429 Errors**
   - Rate limit exceeded (15 req/sec)
   - Use burst capacity for temporary spikes
   - Implement client-side retry logic

4. **Emergency Emails Not Received**
   - Verify SES email identity
   - Check CloudWatch Logs for sending errors
   - Verify Gmail address in environment variables

### Health Check

Monitor these metrics for system health:
- API Gateway 4XX/5XX error rates
- Lambda error rates and duration
- SQS dead letter queue depth
- Emergency notification latency

## 📞 Support

For issues and questions:
1. Check CloudWatch Logs for error details
2. Review this README for troubleshooting steps
3. Verify AWS service limits and quotas
4. Ensure all prerequisites are installed and configured

## 🏷️ Tags and Environment

All AWS resources are tagged with:
- `Project`: fleet-early-warning
- `Environment`: dev (configurable)

This enables cost tracking and resource management across different environments.
