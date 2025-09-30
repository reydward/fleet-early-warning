#!/bin/bash

# Test script for Fleet Early Warning System API
# Usage: ./test-api.sh <API_ENDPOINT_URL>

set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <API_ENDPOINT_URL>"
    echo "Example: $0 https://abcd1234.execute-api.us-east-1.amazonaws.com/dev/fleet-events"
    exit 1
fi

API_ENDPOINT="$1"

echo "🧪 Testing Fleet Early Warning System API"
echo "=========================================="
echo "Endpoint: $API_ENDPOINT"
echo ""

# Test 1: Send a normal position event
echo "📍 Test 1: Sending normal position event..."
RESPONSE1=$(curl -s -w "%{http_code}" -X POST "$API_ENDPOINT" \
    -H "Content-Type: application/json" \
    -d '{
        "type": "Position",
        "vehicle_plate": "ABC-123",
        "coordinates": {
            "latitude": 40.7128,
            "longitude": -74.0060
        },
        "status": "OK"
    }')

HTTP_CODE1=${RESPONSE1: -3}
BODY1=${RESPONSE1%???}

if [ "$HTTP_CODE1" = "200" ]; then
    echo "✅ Normal position event sent successfully (HTTP $HTTP_CODE1)"
    echo "Response: $BODY1"
else
    echo "❌ Failed to send normal position event (HTTP $HTTP_CODE1)"
    echo "Response: $BODY1"
fi

echo ""

# Test 2: Send an emergency event
echo "🚨 Test 2: Sending EMERGENCY event..."
RESPONSE2=$(curl -s -w "%{http_code}" -X POST "$API_ENDPOINT" \
    -H "Content-Type: application/json" \
    -d '{
        "type": "Emergency",
        "vehicle_plate": "XYZ-789",
        "coordinates": {
            "latitude": 34.0522,
            "longitude": -118.2437
        },
        "status": "PANIC_BUTTON_PRESSED"
    }')

HTTP_CODE2=${RESPONSE2: -3}
BODY2=${RESPONSE2%???}

if [ "$HTTP_CODE2" = "200" ]; then
    echo "✅ Emergency event sent successfully (HTTP $HTTP_CODE2)"
    echo "Response: $BODY2"
    echo "🔔 Check your Gmail for emergency notification!"
else
    echo "❌ Failed to send emergency event (HTTP $HTTP_CODE2)"
    echo "Response: $BODY2"
fi

echo ""

# Test 3: Load test - Send multiple events quickly
echo "⚡ Test 3: Load test - Sending 20 events in quick succession..."
SUCCESS_COUNT=0
TOTAL_REQUESTS=20

for i in $(seq 1 $TOTAL_REQUESTS); do
    EVENT_TYPE="Position"
    STATUS="OK"
    
    # Make every 5th event an emergency for testing
    if [ $((i % 5)) -eq 0 ]; then
        EVENT_TYPE="Emergency"
        STATUS="SENSOR_ANOMALY"
    fi
    
    PLATE="TEST-$(printf "%03d" $i)"
    LAT=$(echo "40.7128 + $i * 0.001" | bc -l)
    LON=$(echo "-74.0060 + $i * 0.001" | bc -l)
    
    RESPONSE=$(curl -s -w "%{http_code}" -X POST "$API_ENDPOINT" \
        -H "Content-Type: application/json" \
        -d "{
            \"type\": \"$EVENT_TYPE\",
            \"vehicle_plate\": \"$PLATE\",
            \"coordinates\": {
                \"latitude\": $LAT,
                \"longitude\": $LON
            },
            \"status\": \"$STATUS\"
        }")
    
    HTTP_CODE=${RESPONSE: -3}
    
    if [ "$HTTP_CODE" = "200" ]; then
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
        if [ "$EVENT_TYPE" = "Emergency" ]; then
            echo "  🚨 Emergency event $i sent (Vehicle: $PLATE)"
        else
            echo "  📍 Position event $i sent (Vehicle: $PLATE)"
        fi
    else
        echo "  ❌ Event $i failed (HTTP $HTTP_CODE)"
    fi
    
    # Small delay to avoid overwhelming the API
    sleep 0.1
done

echo ""
echo "📊 Load Test Results:"
echo "Total requests: $TOTAL_REQUESTS"
echo "Successful: $SUCCESS_COUNT"
echo "Failed: $((TOTAL_REQUESTS - SUCCESS_COUNT))"
echo "Success rate: $(echo "scale=2; $SUCCESS_COUNT * 100 / $TOTAL_REQUESTS" | bc -l)%"

echo ""
echo "🎯 Test completed!"
echo "Check CloudWatch Logs for detailed processing information."
echo "Emergency events should trigger email notifications within 15 seconds."