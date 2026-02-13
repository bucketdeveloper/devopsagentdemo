#!/bin/bash

# Quick load testing script for Animal Topic API
# Sends requests every 5 seconds (faster for testing/demo)
# Pattern: 9 animal requests, 1 toaster request (10% error rate)

set -e

# Configuration
STACK_NAME="animal-topic-api"
REGION="${AWS_REGION:-us-east-1}"
INTERVAL=5  # 5 seconds for quick testing

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "=========================================="
echo "Animal Topic API - Quick Load Test"
echo "=========================================="
echo "Stack: $STACK_NAME"
echo "Region: $REGION"
echo "Interval: ${INTERVAL}s (quick mode)"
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
echo "Starting quick load test... (Press Ctrl+C to stop)"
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
)

# Counters
REQUEST_COUNT=0
SUCCESS_COUNT=0
ERROR_COUNT=0
START_TIME=$(date +%s)

# Function to make API request
make_request() {
    local topic="$1"
    local expected_status="$2"
    
    REQUEST_COUNT=$((REQUEST_COUNT + 1))
    
    # Make the request and capture response and status code
    RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$API_ENDPOINT" \
        -H "Content-Type: application/json" \
        -d "{\"topic\": \"$topic\"}" 2>/dev/null)
    
    # Extract status code (last line) and body (everything else)
    STATUS_CODE=$(echo "$RESPONSE" | tail -n 1)
    BODY=$(echo "$RESPONSE" | sed '$d')
    
    # Get timestamp
    TIMESTAMP=$(date '+%H:%M:%S')
    
    # Check if status matches expected
    if [ "$STATUS_CODE" = "$expected_status" ]; then
        if [ "$STATUS_CODE" = "200" ]; then
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            echo -e "${GREEN}[$TIMESTAMP]${NC} #$REQUEST_COUNT ${GREEN}✓ 200${NC} | \"$topic\" → $BODY"
        else
            ERROR_COUNT=$((ERROR_COUNT + 1))
            echo -e "${YELLOW}[$TIMESTAMP]${NC} #$REQUEST_COUNT ${YELLOW}⚠ 500${NC} | \"$topic\" → $BODY"
        fi
    else
        echo -e "${RED}[$TIMESTAMP]${NC} #$REQUEST_COUNT ${RED}✗ $STATUS_CODE${NC} (expected $expected_status) | \"$topic\" → $BODY"
    fi
}

# Function to display statistics
show_stats() {
    local current_time=$(date +%s)
    local elapsed=$((current_time - START_TIME))
    local minutes=$((elapsed / 60))
    local seconds=$((elapsed % 60))
    
    echo ""
    echo -e "${BLUE}=========================================="
    echo "Statistics"
    echo "==========================================${NC}"
    echo "Runtime:          ${minutes}m ${seconds}s"
    echo "Total Requests:   $REQUEST_COUNT"
    echo "Successful (200): $SUCCESS_COUNT"
    echo "Errors (500):     $ERROR_COUNT"
    if [ $REQUEST_COUNT -gt 0 ]; then
        ERROR_RATE=$(awk "BEGIN {printf \"%.1f\", ($ERROR_COUNT/$REQUEST_COUNT)*100}")
        SUCCESS_RATE=$(awk "BEGIN {printf \"%.1f\", ($SUCCESS_COUNT/$REQUEST_COUNT)*100}")
        echo "Success Rate:     ${SUCCESS_RATE}%"
        echo "Error Rate:       ${ERROR_RATE}%"
    fi
    echo -e "${BLUE}==========================================${NC}"
}

# Trap Ctrl+C to show stats before exiting
trap 'echo ""; echo "Stopping load test..."; show_stats; exit 0' INT TERM

# Main loop
CYCLE=0
while true; do
    CYCLE=$((CYCLE + 1))
    
    echo -e "${BLUE}--- Cycle $CYCLE: Starting 9 animal requests ---${NC}"
    
    # Send 9 animal requests
    for i in {1..9}; do
        # Pick a random animal from the array
        RANDOM_INDEX=$((RANDOM % ${#ANIMALS[@]}))
        ANIMAL_TOPIC="${ANIMALS[$RANDOM_INDEX]}"
        
        make_request "$ANIMAL_TOPIC" "200"
        sleep $INTERVAL
    done
    
    echo -e "${BLUE}--- Cycle $CYCLE: Sending error request (toaster) ---${NC}"
    
    # Send 1 toaster request (should generate 500 error)
    make_request "toaster" "500"
    
    # Show stats after each cycle
    show_stats
    
    # Wait before starting next cycle
    sleep $INTERVAL
done
