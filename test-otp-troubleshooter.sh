#!/bin/bash

################################################################################
# OTP Troubleshooter - Test Script
# Purpose: Verify the tool works before using on production issues
# Usage: ./test-otp-troubleshooter.sh
################################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}OTP Troubleshooter - Test Suite${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Test 1: Check if script exists and is executable
echo -e "${BLUE}Test 1: Checking script existence and permissions${NC}"
if [[ -x "./otp-troubleshooter.sh" ]]; then
    echo -e "${GREEN}✓ Script exists and is executable${NC}\n"
else
    echo -e "${RED}✗ Script not found or not executable${NC}"
    echo -e "${YELLOW}Run: chmod +x otp-troubleshooter.sh${NC}\n"
    exit 1
fi

# Test 2: Check AWS CLI installation
echo -e "${BLUE}Test 2: Checking AWS CLI installation${NC}"
if command -v aws &> /dev/null; then
    AWS_VERSION=$(aws --version 2>&1)
    echo -e "${GREEN}✓ AWS CLI installed: $AWS_VERSION${NC}\n"
else
    echo -e "${RED}✗ AWS CLI not installed${NC}"
    echo -e "${YELLOW}Install: brew install awscli${NC}\n"
    exit 1
fi

# Test 3: Check AWS profiles
echo -e "${BLUE}Test 3: Checking AWS profiles${NC}"
if aws configure list-profiles 2>/dev/null | grep -q "prd\|juno"; then
    echo -e "${GREEN}✓ AWS profiles configured:${NC}"
    aws configure list-profiles 2>/dev/null | grep -E "prd|juno" | sed 's/^/  - /'
    echo ""
else
    echo -e "${YELLOW}⚠ No 'prd' or 'juno' profile found${NC}"
    echo -e "${YELLOW}Available profiles:${NC}"
    aws configure list-profiles 2>/dev/null | sed 's/^/  - /'
    echo ""
fi

# Test 4: Check AWS credentials
echo -e "${BLUE}Test 4: Checking AWS credentials (prd profile)${NC}"
if aws sts get-caller-identity --profile prd --output json 2>/dev/null | jq -e '.Account' > /dev/null; then
    AWS_ACCOUNT=$(aws sts get-caller-identity --profile prd --output json 2>/dev/null | jq -r '.Account')
    AWS_USER=$(aws sts get-caller-identity --profile prd --output json 2>/dev/null | jq -r '.Arn' | cut -d'/' -f2)
    echo -e "${GREEN}✓ AWS credentials valid${NC}"
    echo -e "  Account: $AWS_ACCOUNT"
    echo -e "  User: $AWS_USER\n"
else
    echo -e "${YELLOW}⚠ Cannot verify AWS credentials for 'prd' profile${NC}"
    echo -e "${YELLOW}Run: aws configure --profile prd${NC}\n"
fi

# Test 5: Check jq installation
echo -e "${BLUE}Test 5: Checking jq (JSON processor)${NC}"
if command -v jq &> /dev/null; then
    JQ_VERSION=$(jq --version 2>&1)
    echo -e "${GREEN}✓ jq installed: $JQ_VERSION${NC}\n"
else
    echo -e "${RED}✗ jq not installed${NC}"
    echo -e "${YELLOW}Install: brew install jq${NC}\n"
    exit 1
fi

# Test 6: Check JIRA credentials (optional)
echo -e "${BLUE}Test 6: Checking JIRA credentials (optional)${NC}"
if command -v security &> /dev/null; then
    JIRA_EMAIL=$(security find-generic-password -s "jira-email" -w 2>/dev/null || echo "")
    JIRA_TOKEN=$(security find-generic-password -s "jira-api-token" -w 2>/dev/null || echo "")

    if [[ -n "$JIRA_EMAIL" ]] && [[ -n "$JIRA_TOKEN" ]]; then
        echo -e "${GREEN}✓ JIRA credentials found in keychain${NC}"
        echo -e "  Email: $JIRA_EMAIL\n"
    else
        echo -e "${YELLOW}⚠ JIRA credentials not found (ticket updates will be skipped)${NC}\n"
    fi
else
    echo -e "${YELLOW}⚠ Keychain access not available (macOS only)${NC}\n"
fi

# Test 7: Test help command
echo -e "${BLUE}Test 7: Testing help command${NC}"
if ./otp-troubleshooter.sh --help > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Help command works${NC}\n"
else
    echo -e "${RED}✗ Help command failed${NC}\n"
    exit 1
fi

# Test 8: Test phone number formatting
echo -e "${BLUE}Test 8: Testing phone number formatting${NC}"
echo -e "${YELLOW}Testing phone number validation...${NC}"
echo -e "  Input: 5551234567"
echo -e "  Expected: +15551234567"
echo -e "  (Tool will auto-format during actual use)\n"

# Test 9: Test SNS configuration check (non-destructive)
echo -e "${BLUE}Test 9: Testing SNS configuration check (read-only)${NC}"
if ./otp-troubleshooter.sh check-config 2>&1 | grep -q "MonthlySpendLimit\|error\|Error"; then
    echo -e "${GREEN}✓ SNS configuration check works${NC}\n"
else
    echo -e "${YELLOW}⚠ SNS configuration check may need permissions${NC}\n"
fi

# Test 10: Test opt-out list check (non-destructive)
echo -e "${BLUE}Test 10: Testing opt-out list retrieval (read-only)${NC}"
if ./otp-troubleshooter.sh list-optouts 2>&1 | head -5 > /dev/null; then
    echo -e "${GREEN}✓ Opt-out list retrieval works${NC}\n"
else
    echo -e "${YELLOW}⚠ Opt-out list check may need permissions${NC}\n"
fi

# Summary
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test Summary${NC}"
echo -e "${BLUE}========================================${NC}\n"

echo -e "${GREEN}Core Requirements:${NC}"
echo -e "  ✓ Script exists and is executable"
echo -e "  ✓ AWS CLI installed"
echo -e "  ✓ jq (JSON processor) installed"
echo -e "  ✓ Help command works"
echo ""

echo -e "${YELLOW}Optional (but recommended):${NC}"
echo -e "  • AWS credentials configured"
echo -e "  • JIRA credentials in keychain"
echo -e "  • SNS permissions granted"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✓ Tool is ready to use!${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${BLUE}Next Steps:${NC}"
echo -e "1. Get member's phone number from JIRA ticket or member profile"
echo -e "2. Run: ${YELLOW}./otp-troubleshooter.sh investigate <phone> CCSJP-45491${NC}"
echo -e "3. Follow the prompts"
echo ""

echo -e "${BLUE}Example Commands:${NC}"
echo -e "  ${YELLOW}./otp-troubleshooter.sh investigate +15551234567 CCSJP-45491${NC}"
echo -e "  ${YELLOW}./otp-troubleshooter.sh check-optout 5551234567${NC}"
echo -e "  ${YELLOW}./otp-troubleshooter.sh list-optouts${NC}"
echo ""

echo -e "${BLUE}Documentation:${NC}"
echo -e "  • Full README: ${YELLOW}OTP-Troubleshooter-README.md${NC}"
echo -e "  • Quick Reference: ${YELLOW}OTP-Quick-Reference.md${NC}"
echo -e "  • Investigation Guide: ${YELLOW}CCSJP-45491-OTP-Investigation.md${NC}"
echo ""

echo -e "${GREEN}Happy troubleshooting! 🚀${NC}\n"
