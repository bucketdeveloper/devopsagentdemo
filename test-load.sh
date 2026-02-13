#!/bin/bash

# Load testing script for Animal Topic API
# Sends requests every 30 seconds with 90% animal topics and 10% "toaster" (error case)

set -e

# Configuration
STACK_NAME="animal-topic-api"
REGION="${AWS_REGION:-us-east-1}"
INTERVAL=30

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "=========================================="
echo "Animal Topic API - Load Testing Script"
echo "=========================================="
echo "Stack: $STACK_NAME"
echo "Region: $REGION"
echo "Interval: ${INTERVAL}s"
echo "Pattern: 9 animal requests, 1 toaster request (10% error rate)"
echo ""

# Get API endpoint from CloudFormation
echo "Retrieving API endpoint..."
API_ENDPOINT=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiEndpoint`].OutputValue' \
    --output text \
    --region $REGION 2>/dev/null)

if [ -z "$API_ENDPOINT" ]; then
    echo "Error: Could not retrieve API endpoint from CloudFormation stack '$STACK_NAME'"
    echo "Make sure the stack is deployed and you have the correct AWS credentials."
    exit 1
fi

echo "API Endpoint: $API_ENDPOINT"
echo ""
echo "Starting load test... (Press Ctrl+C to stop)"
echo "=========================================="
echo ""

# Array of animal topics for variety
ANIMALS=(
    "I love dogs"
    "I saw a cat today"
    "There's a bird in the tree"
    "The fish are swimming"
    "A horse ran by"
    "I heard a cow mooing"
    "The elephant is huge"
    "A lion roared"
    "The monkey is funny"
    "I petted a rabbit"
    "The tiger is sleeping"
    "A bear walked past"
    "The penguin is cute"
    "I saw a dolphin"
    "The owl hooted"
    "A snake slithered by"
    "The turtle is slow"
    "A frog jumped"
    "The butterfly is beautiful"
    "I heard a wolf howl"
)

# Counters
REQUEST_COUNT=0
SUCCESS_COUNT=0
ERROR_COUNT=0

# Function to make API request
make_request() {
    local topic="$1"
    local expected_status="$2"
    
    REQUEST_COUNT=$((REQUEST_COUNT + 1))
    
    # Make the request and capture response and status code
    RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$API_ENDPOINT" \
        -H "Content-Type: application/json" \
        -d "{\"topic\": \"$topic\"}")
    
    # Extract status code (last line) and body (everything else)
    STATUS_CODE=$(echo "$RESPONSE" | tail -n 1)
    BODY=$(echo "$RESPONSE" | sed '$d')
    
    # Get timestamp
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Check if status matches expected
    if [ "$STATUS_CODE" = "$expected_status" ]; then
        if [ "$STATUS_CODE" = "200" ]; then
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            echo -e "${GREEN}[$TIMESTAMP]${NC} Request #$REQUEST_COUNT: ${GREEN}✓${NC} Status $STATUS_CODE | Topic: \"$topic\" | Response: $BODY"
        else
            ERROR_COUNT=$((ERROR_COUNT + 1))
            echo -e "${YELLOW}[$TIMESTAMP]${NC} Request #$REQUEST_COUNT: ${YELLOW}✓${NC} Status $STATUS_CODE | Topic: \"$topic\" | Response: $BODY"
        fi
    else
        echo -e "${RED}[$TIMESTAMP]${NC} Request #$REQUEST_COUNT: ${RED}✗${NC} Status $STATUS_CODE (expected $expected_status) | Topic: \"$topic\" | Response: $BODY"
    fi
}

# Function to display statistics
show_stats() {
    echo ""
    echo "=========================================="
    echo "Statistics"
    echo "=========================================="
    echo "Total Requests:   $REQUEST_COUNT"
    echo "Successful (200): $SUCCESS_COUNT"
    echo "Errors (500):     $ERROR_COUNT"
    if [ $REQUEST_COUNT -gt 0 ]; then
        ERROR_RATE=$(awk "BEGIN {printf \"%.1f\", ($ERROR_COUNT/$REQUEST_COUNT)*100}")
        echo "Error Rate:       ${ERROR_RATE}%"
    fi
    echo "=========================================="
}

# Trap Ctrl+C to show stats before exiting
trap 'echo ""; echo "Stopping load test..."; show_stats; exit 0' INT TERM

# Main loop
CYCLE=0
while true; do
    CYCLE=$((CYCLE + 1))
    
    # Send 9 animal requests
    for i in {1..9}; do
        # Pick a random animal from the array
        RANDOM_INDEX=$((RANDOM % ${#ANIMALS[@]}))
        ANIMAL_TOPIC="${ANIMALS[$RANDOM_INDEX]}"
        
        make_request "$ANIMAL_TOPIC" "200"
        
        # Wait 30 seconds before next request
        sleep $INTERVAL
    done
    
    # Send 1 toaster request (should generate 500 error)
    make_request "toaster" "500"
    
    # Show stats every 10 cycles (100 requests)
    if [ $((CYCLE % 10)) -eq 0 ]; then
        show_stats
    fi
    
    # Wait 30 seconds before starting next cycle
    sleep $INTERVAL
done
