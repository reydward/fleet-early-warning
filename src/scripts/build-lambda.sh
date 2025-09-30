#!/bin/bash

set -e

echo "Building Go Lambda function..."

# Create infrastructure/lambda directory if it doesn't exist
mkdir -p ../../infrastructure/lambda

# Change to the lambda source directory
cd ../lambda

# Download dependencies
echo "Downloading Go dependencies..."
go mod tidy

# Build the Go binary for Linux (Lambda runtime)
echo "Building Go binary for Linux..."
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -o bootstrap .

# Create deployment package
echo "Creating deployment package..."
zip ../../infrastructure/lambda/fleet-processor.zip bootstrap

# Clean up
rm bootstrap

echo "Lambda function built successfully: infrastructure/lambda/fleet-processor.zip"