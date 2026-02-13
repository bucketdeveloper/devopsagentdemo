#!/bin/bash

# CPU load testing script for Animal Topic API
# Alternates between regular animals and "llama" (expensive factorial computation)
# Pattern: Regular animal, llama, regular animal, llama... (50% CPU intensive)

set -e

# Configuration
STACK_NAME="animal-topic-api"
REGION="${AWS_REGION:-us-east-1}"
INTERVAL=5

# Colors for output
GREEN='\033[0;32m'
MAGENTA='\033[0;35m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "=========================================="
echo "Animal Topic API - CPU Load Test"
echo "=========================================="
echo "Stack: $STACK_NAME"
echo "Region: $REGION"
echo "Interval: ${INTERVAL}s"
echo "Pattern: Alternating regular animals and llama (50% CPU intensive)"
echo ""

# Get API endpoint
echo "Retrieving API endpoint..."
API_ENDPOINT=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiEndpoint`].OutputValue' \
    --output text \
    --region $REGION 2>/dev/null)

if [ -z "$API_ENDPOINT" ]; then
    echo "Error: Could not retrieve API endpoint"
    exit 1
fi

echo "API Endpoint: $API_ENDPOINT"
echo ""
echo "Starting CPU load test... (Press Ctrl+C to stop)"
echo "=========================================="
echo ""

# Arrays
REGULAR_ANIMALS=("I love dogs" "I saw a cat" "There's a bird" "The fish are swimming" "A horse ran by")
LLAMA_TOPICS=("I saw a llama" "The llama is fluffy" "A llama walked by" "I love llamas" "The llama is eating")

# Counters
REQUEST_COUNT=0
REGULAR_COUNT=0
LLAMA_COUNT=0
TOTAL_REGULAR_TIME=0
TOTAL_LLAMA_TIME=0
START_TIME=$(date +%s)

# Function to make API request
make_request() {
    local topic="$1"
    local is_llama="$2"
    
    REQUEST_COUNT=$((REQUEST_COUNT + 1))
    
    RESPONSE=$(curl -s -w "\n%{http_code}\n%{time_total}" -X POST "$API_ENDPOINT" \
        -H "Content-Type: application/json" \
        -d "{\"topic\": \"$topic\"}" 2>/dev/null)
    
    STATUS_CODE=$(echo "$RESPONSE" | tail -n 2 | head -n 1)
    RESPONSE_TIME=$(echo "$RESPONSE" | tail -n 1)
    
    TIMESTAMP=$(date '+%H:%M:%S')
    
    if [ "$is_llama" = "true" ]; then
        LLAMA_COUNT=$((LLAMA_COUNT + 1))
        TOTAL_LLAMA_TIME=$(awk "BEGIN {print $TOTAL_LLAMA_TIME + $RESPONSE_TIME}")
        echo -e "${MAGENTA}[$TIMESTAMP]${NC} #$REQUEST_COUNT ${MAGENTA}LLAMA${NC} | Status: $STATUS_CODE | Time: ${RESPONSE_TIME}s | \"$topic\""
    else
        REGULAR_COUNT=$((REGULAR_COUNT + 1))
        TOTAL_REGULAR_TIME=$(awk "BEGIN {print $TOTAL_REGULAR_TIME + $RESPONSE_TIME}")
        echo -e "${GREEN}[$TIMESTAMP]${NC} #$REQUEST_COUNT ${GREEN}REGULAR${NC} | Status: $STATUS_CODE | Time: ${RESPONSE_TIME}s | \"$topic\""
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
    echo "Regular Animals:  $REGULAR_COUNT"
    echo "Llama Requests:   $LLAMA_COUNT"
    
    if [ $REGULAR_COUNT -gt 0 ]; then
        AVG_REGULAR=$(awk "BEGIN {printf \"%.3f\", $TOTAL_REGULAR_TIME / $REGULAR_COUNT}")
        echo "Avg Regular Time: ${AVG_REGULAR}s"
    fi
    
    if [ $LLAMA_COUNT -gt 0 ]; then
        AVG_LLAMA=$(awk "BEGIN {printf \"%.3f\", $TOTAL_LLAMA_TIME / $LLAMA_COUNT}")
        echo "Avg Llama Time:   ${AVG_LLAMA}s"
    fi
    
    if [ $REGULAR_COUNT -gt 0 ] && [ $LLAMA_COUNT -gt 0 ]; then
        SLOWDOWN=$(awk "BEGIN {printf \"%.1f\", ($TOTAL_LLAMA_TIME / $LLAMA_COUNT) / ($TOTAL_REGULAR_TIME / $REGULAR_COUNT)}")
        echo "Llama Slowdown:   ${SLOWDOWN}x"
    fi
    
    echo -e "${BLUE}==========================================${NC}"
}

# Trap Ctrl+C
trap 'echo ""; echo "Stopping..."; show_stats; exit 0' INT TERM

# Main loop
IS_LLAMA=false
while true; do
    if [ "$IS_LLAMA" = "false" ]; then
        RANDOM_INDEX=$((RANDOM % ${#REGULAR_ANIMALS[@]}))
        TOPIC="${REGULAR_ANIMALS[$RANDOM_INDEX]}"
        make_request "$TOPIC" "false"
        IS_LLAMA=true
    else
        RANDOM_INDEX=$((RANDOM % ${#LLAMA_TOPICS[@]}))
        TOPIC="${LLAMA_TOPICS[$RANDOM_INDEX]}"
        make_request "$TOPIC" "true"
        IS_LLAMA=false
    fi
    
    if [ $((REQUEST_COUNT % 20)) -eq 0 ]; then
        show_stats
    fi
    
    sleep $INTERVAL
done
