#!/bin/bash

set -e

echo "🚀 Fleet Early Warning System Deployment Script"
echo "================================================"

# Check if required tools are installed
check_requirements() {
    echo "Checking requirements..."
    
    if ! command -v terraform &> /dev/null; then
        echo "❌ Terraform is not installed. Please install Terraform first."
        exit 1
    fi
    
    if ! command -v go &> /dev/null; then
        echo "❌ Go is not installed. Please install Go first."
        exit 1
    fi
    
    if ! command -v aws &> /dev/null; then
        echo "❌ AWS CLI is not installed. Please install AWS CLI first."
        exit 1
    fi
    
    echo "✅ All requirements satisfied"
}

# Build Lambda function
build_lambda() {
    echo "🔨 Building Lambda function..."
    cd src/scripts
    ./build-lambda.sh
    cd ../..
    echo "✅ Lambda function built successfully"
}

# Deploy infrastructure with Terraform
deploy_infrastructure() {
    echo "🏗️  Deploying infrastructure with Terraform..."
    cd terraform
    
    # Check if terraform.tfvars exists
    if [ ! -f "terraform.tfvars" ]; then
        echo "❌ terraform.tfvars not found. Please copy terraform.tfvars.example to terraform.tfvars and fill in your values."
        exit 1
    fi
    
    # Initialize Terraform
    echo "Initializing Terraform..."
    terraform init
    
    # Plan deployment
    echo "Planning deployment..."
    terraform plan
    
    # Ask for confirmation
    read -p "Do you want to proceed with the deployment? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Deployment cancelled."
        exit 1
    fi
    
    # Apply deployment
    echo "Applying deployment..."
    terraform apply -auto-approve
    
    cd ..
    echo "✅ Infrastructure deployed successfully"
}

# Display deployment information
show_deployment_info() {
    echo ""
    echo "🎉 Deployment completed successfully!"
    echo "====================================="
    echo ""
    cd terraform
    echo "📋 Deployment Information:"
    echo ""
    echo "API Gateway Endpoint:"
    terraform output -raw api_gateway_endpoint
    echo ""
    echo ""
    echo "Lambda Function Name:"
    terraform output -raw lambda_function_name
    echo ""
    echo ""
    echo "SQS Queue URL:"
    terraform output -raw sqs_queue_url
    echo ""
    echo ""
    echo "📧 Important: Don't forget to verify your sender email address in AWS SES!"
    echo "Go to AWS SES Console and verify the email address specified in notification_sender_email."
    echo ""
    cd ..
}

# Main deployment flow
main() {
    check_requirements
    build_lambda
    deploy_infrastructure
    show_deployment_info
}

# Run main function
main