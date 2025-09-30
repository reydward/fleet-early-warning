package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"time"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"
	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/aws/session"
	"github.com/aws/aws-sdk-go/service/ses"
)

type FleetEvent struct {
	Type         string      `json:"type"`
	VehiclePlate string      `json:"vehicle_plate"`
	Coordinates  Coordinates `json:"coordinates"`
	Status       string      `json:"status"`
}

type Coordinates struct {
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}

type EmergencyNotifier struct {
	sesClient    *ses.SES
	gmailEmail   string
	senderEmail  string
	awsRegion    string
}

func NewEmergencyNotifier() (*EmergencyNotifier, error) {
	awsRegion := os.Getenv("AWS_REGION_VAR")
	if awsRegion == "" {
		awsRegion = "us-east-1"
	}

	sess, err := session.NewSession(&aws.Config{
		Region: aws.String(awsRegion),
	})
	if err != nil {
		return nil, fmt.Errorf("failed to create AWS session: %v", err)
	}

	return &EmergencyNotifier{
		sesClient:   ses.New(sess),
		gmailEmail:  os.Getenv("GMAIL_EMAIL"),
		senderEmail: os.Getenv("SENDER_EMAIL"),
		awsRegion:   awsRegion,
	}, nil
}

func (en *EmergencyNotifier) sendEmergencyEmail(event FleetEvent) error {
	if en.gmailEmail == "" || en.senderEmail == "" {
		return fmt.Errorf("gmail_email or sender_email not configured")
	}

	subject := fmt.Sprintf("🚨 EMERGENCY ALERT - Vehicle %s", event.VehiclePlate)
	
	body := fmt.Sprintf(`
EMERGENCY ALERT NOTIFICATION

Vehicle Plate: %s
Status: %s
Location: %.6f, %.6f
Timestamp: %s

This is an automated emergency notification from the Fleet Early Warning System.
Please respond immediately to this emergency situation.

---
Fleet Early Warning System
AWS Region: %s
`, 
		event.VehiclePlate,
		event.Status,
		event.Coordinates.Latitude,
		event.Coordinates.Longitude,
		time.Now().UTC().Format("2006-01-02 15:04:05 UTC"),
		en.awsRegion,
	)

	input := &ses.SendEmailInput{
		Destination: &ses.Destination{
			ToAddresses: []*string{
				aws.String(en.gmailEmail),
			},
		},
		Message: &ses.Message{
			Body: &ses.Body{
				Text: &ses.Content{
					Charset: aws.String("UTF-8"),
					Data:    aws.String(body),
				},
			},
			Subject: &ses.Content{
				Charset: aws.String("UTF-8"),
				Data:    aws.String(subject),
			},
		},
		Source: aws.String(en.senderEmail),
		Tags: []*ses.MessageTag{
			{
				Name:  aws.String("EventType"),
				Value: aws.String("Emergency"),
			},
			{
				Name:  aws.String("VehiclePlate"),
				Value: aws.String(event.VehiclePlate),
			},
		},
	}

	result, err := en.sesClient.SendEmail(input)
	if err != nil {
		return fmt.Errorf("failed to send email: %v", err)
	}

	log.Printf("Emergency email sent successfully. MessageId: %s, VehiclePlate: %s", 
		*result.MessageId, event.VehiclePlate)
	
	return nil
}

func logEventReceived(event FleetEvent) {
	timestamp := time.Now().UTC().Format("2006-01-02 15:04:05.000 UTC")
	log.Printf("[EVENT_RECEIVED] %s - Type: %s, Vehicle: %s, Location: %.6f,%.6f, Status: %s",
		timestamp, event.Type, event.VehiclePlate, 
		event.Coordinates.Latitude, event.Coordinates.Longitude, event.Status)
}

func logEmergencyDetected(event FleetEvent) {
	timestamp := time.Now().UTC().Format("2006-01-02 15:04:05.000 UTC")
	log.Printf("[EMERGENCY_DETECTED] %s - Vehicle: %s, Location: %.6f,%.6f, Status: %s",
		timestamp, event.VehiclePlate, 
		event.Coordinates.Latitude, event.Coordinates.Longitude, event.Status)
}

func logEmergencyNotificationSent(event FleetEvent) {
	timestamp := time.Now().UTC().Format("2006-01-02 15:04:05.000 UTC")
	log.Printf("[EMERGENCY_NOTIFICATION_SENT] %s - Vehicle: %s, Email sent to: %s",
		timestamp, event.VehiclePlate, os.Getenv("GMAIL_EMAIL"))
}

func handleSQSEvent(ctx context.Context, sqsEvent events.SQSEvent) error {
	notifier, err := NewEmergencyNotifier()
	if err != nil {
		log.Printf("Failed to initialize emergency notifier: %v", err)
		return err
	}

	log.Printf("Processing %d messages from SQS", len(sqsEvent.Records))

	for _, record := range sqsEvent.Records {
		var fleetEvent FleetEvent
		
		if err := json.Unmarshal([]byte(record.Body), &fleetEvent); err != nil {
			log.Printf("Failed to unmarshal SQS message: %v", err)
			continue
		}

		// Log all events received
		logEventReceived(fleetEvent)

		// Check for emergency events
		if fleetEvent.Type == "Emergency" {
			logEmergencyDetected(fleetEvent)
			
			// Send emergency notification
			startTime := time.Now()
			if err := notifier.sendEmergencyEmail(fleetEvent); err != nil {
				log.Printf("Failed to send emergency notification for vehicle %s: %v", 
					fleetEvent.VehiclePlate, err)
				// Continue processing other messages even if one fails
				continue
			}
			
			logEmergencyNotificationSent(fleetEvent)
			
			// Log notification latency
			latency := time.Since(startTime)
			log.Printf("[NOTIFICATION_LATENCY] Vehicle: %s, Latency: %v", 
				fleetEvent.VehiclePlate, latency)
		}
	}

	return nil
}

func main() {
	lambda.Start(handleSQSEvent)
}