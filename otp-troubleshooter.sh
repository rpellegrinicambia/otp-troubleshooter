#!/bin/bash

################################################################################
# OTP Troubleshooting Automation Tool
# Purpose: Quickly investigate and resolve SMS OTP delivery issues
# Created: 2026-01-02
# For: CCSJP-45491 and similar OTP delivery incidents
################################################################################

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
AWS_PROFILE="${AWS_PROFILE:-prd}"
AWS_REGION="${AWS_REGION:-us-west-2}"
JIRA_SERVER="https://cambiahealth.atlassian.net"

################################################################################
# Helper Functions
################################################################################

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

validate_phone_number() {
    local phone=$1
    # Check if phone number is in E.164 format (+1XXXXXXXXXX)
    if [[ $phone =~ ^\+1[0-9]{10}$ ]]; then
        return 0
    else
        return 1
    fi
}

format_phone_number() {
    local phone=$1
    # Remove all non-numeric characters
    phone=$(echo "$phone" | tr -cd '0-9')

    # Add +1 prefix if not present
    if [[ ${#phone} -eq 10 ]]; then
        phone="+1${phone}"
    elif [[ ${#phone} -eq 11 ]] && [[ $phone == 1* ]]; then
        phone="+${phone}"
    fi

    echo "$phone"
}

################################################################################
# AWS SNS Functions
################################################################################

check_sns_opt_out() {
    local phone=$1
    print_header "Checking AWS SNS Opt-Out Status"

    print_info "Phone Number: $phone"
    print_info "AWS Profile: $AWS_PROFILE"
    print_info "Region: $AWS_REGION"

    # Check if phone number is opted out
    local opt_out_status
    opt_out_status=$(aws sns check-if-phone-number-is-opted-out \
        --phone-number "$phone" \
        --profile "$AWS_PROFILE" \
        --region "$AWS_REGION" \
        --output json 2>&1 || echo "error")

    if [[ "$opt_out_status" == *"error"* ]] || [[ "$opt_out_status" == *"isOptedOut\": false"* ]]; then
        print_success "Phone number is NOT on the opt-out list"
        return 1
    else
        print_error "Phone number IS on the opt-out list!"
        echo "$opt_out_status" | jq '.'
        return 0
    fi
}

list_all_opted_out() {
    print_header "Listing All Opted-Out Phone Numbers"

    aws sns list-phone-numbers-opted-out \
        --profile "$AWS_PROFILE" \
        --region "$AWS_REGION" \
        --output json | jq -r '.phoneNumbers[]'
}

opt_in_phone_number() {
    local phone=$1
    print_header "Opting-In Phone Number"

    print_warning "This will REMOVE the phone number from the opt-out list."
    read -p "Are you sure you want to opt-in $phone? (yes/no): " confirm

    if [[ "$confirm" == "yes" ]]; then
        aws sns opt-in-phone-number \
            --phone-number "$phone" \
            --profile "$AWS_PROFILE" \
            --region "$AWS_REGION"

        print_success "Phone number $phone has been opted-in (removed from opt-out list)"
        return 0
    else
        print_info "Operation cancelled"
        return 1
    fi
}

check_sns_attributes() {
    print_header "Checking SNS SMS Configuration"

    aws sns get-sms-attributes \
        --profile "$AWS_PROFILE" \
        --region "$AWS_REGION" \
        --output json | jq -r '.attributes | {
            MonthlySpendLimit,
            DeliveryStatusSuccessSamplingRate,
            DefaultSenderID,
            DefaultSMSType,
            UsageReportS3Bucket
        }'
}

################################################################################
# CloudWatch Logs Functions
################################################################################

check_cloudwatch_logs() {
    local phone=$1
    local hours_back=${2:-24}

    print_header "Checking CloudWatch Logs for SMS Delivery"

    # Calculate start time (N hours ago)
    local start_time
    start_time=$(date -u -v-${hours_back}H +%s)000

    print_info "Searching logs from last $hours_back hours"
    print_info "Phone: $phone"

    # Check for SMS logs
    local log_groups=("/aws/sns/us-west-2/DirectPublish" "/aws/sns/sms" "/aws/lambda/otp-service")

    for log_group in "${log_groups[@]}"; do
        print_info "Checking log group: $log_group"

        aws logs filter-log-events \
            --log-group-name "$log_group" \
            --filter-pattern "$phone" \
            --start-time "$start_time" \
            --profile "$AWS_PROFILE" \
            --region "$AWS_REGION" \
            --output json 2>/dev/null | jq -r '.events[] | {
                timestamp: (.timestamp / 1000 | strftime("%Y-%m-%d %H:%M:%S")),
                message: .message
            }' || print_warning "Log group $log_group not found or no logs"
    done
}

################################################################################
# JIRA Integration Functions
################################################################################

get_jira_credentials() {
    # Try to get credentials from keychain
    if command -v security &> /dev/null; then
        JIRA_EMAIL=$(security find-generic-password -s "jira-email" -w 2>/dev/null || echo "")
        JIRA_TOKEN=$(security find-generic-password -s "jira-api-token" -w 2>/dev/null || echo "")
    fi

    # Fallback to environment variables
    JIRA_EMAIL="${JIRA_EMAIL:-$JIRA_EMAIL_ENV}"
    JIRA_TOKEN="${JIRA_TOKEN:-$JIRA_TOKEN_ENV}"

    if [[ -z "$JIRA_EMAIL" ]] || [[ -z "$JIRA_TOKEN" ]]; then
        print_warning "JIRA credentials not found. Cannot update ticket."
        return 1
    fi

    return 0
}

update_jira_ticket() {
    local ticket_key=$1
    local comment=$2

    print_header "Updating JIRA Ticket: $ticket_key"

    if ! get_jira_credentials; then
        return 1
    fi

    local response
    response=$(curl -s -X POST \
        "${JIRA_SERVER}/rest/api/2/issue/${ticket_key}/comment" \
        -u "${JIRA_EMAIL}:${JIRA_TOKEN}" \
        -H "Content-Type: application/json" \
        -d "{\"body\": \"${comment}\"}")

    if [[ $? -eq 0 ]]; then
        print_success "JIRA ticket updated successfully"
    else
        print_error "Failed to update JIRA ticket"
        echo "$response"
    fi
}

################################################################################
# Main Investigation Function
################################################################################

run_full_investigation() {
    local phone=$1
    local ticket_key=$2

    print_header "OTP Troubleshooting - Full Investigation"
    print_info "Phone: $phone"
    print_info "JIRA Ticket: $ticket_key"

    # Validate and format phone number
    phone=$(format_phone_number "$phone")
    if ! validate_phone_number "$phone"; then
        print_error "Invalid phone number format. Expected: +1XXXXXXXXXX"
        exit 1
    fi

    print_success "Phone number validated: $phone"

    # Step 1: Check opt-out status
    local is_opted_out=0
    if check_sns_opt_out "$phone"; then
        is_opted_out=1
    fi

    # Step 2: Check CloudWatch logs
    check_cloudwatch_logs "$phone" 72

    # Step 3: Check SNS configuration
    check_sns_attributes

    # Step 4: Offer remediation if opted out
    if [[ $is_opted_out -eq 1 ]]; then
        echo ""
        print_warning "REMEDIATION REQUIRED: Phone number is on opt-out list"
        echo ""

        if opt_in_phone_number "$phone"; then
            # Update JIRA ticket with resolution
            local jira_comment="h3. OTP Issue Resolved\n\n"
            jira_comment+="*Root Cause*: Phone number was on AWS SNS opt-out list\n\n"
            jira_comment+="*Resolution*: Removed phone number from opt-out list using automated troubleshooting tool\n\n"
            jira_comment+="*Details*:\n"
            jira_comment+="* Phone: ${phone}\n"
            jira_comment+="* Member previously sent STOP keyword to our SMS service\n"
            jira_comment+="* Member can now receive OTP messages\n\n"
            jira_comment+="*Next Steps*:\n"
            jira_comment+="# Ask member to retry registration\n"
            jira_comment+="# Verify OTP is received\n"
            jira_comment+="# Close incident if successful\n\n"
            jira_comment+="Automated by OTP Troubleshooting Tool - $(date)"

            if [[ -n "$ticket_key" ]]; then
                update_jira_ticket "$ticket_key" "$jira_comment"
            fi

            print_success "Remediation complete!"
        fi
    else
        print_info "No opt-out issue found. Check CloudWatch logs above for other issues."

        # Update JIRA with investigation results
        if [[ -n "$ticket_key" ]]; then
            local jira_comment="h3. OTP Investigation Results\n\n"
            jira_comment+="*Finding*: Phone number NOT on opt-out list\n\n"
            jira_comment+="*Next Steps*:\n"
            jira_comment+="# Review CloudWatch logs (see attached report)\n"
            jira_comment+="# Verify phone number accuracy with member\n"
            jira_comment+="# Check carrier-specific blocking\n"
            jira_comment+="# Verify SNS configuration and quotas\n\n"
            jira_comment+="Investigation performed: $(date)"

            update_jira_ticket "$ticket_key" "$jira_comment"
        fi
    fi

    print_header "Investigation Complete"
}

################################################################################
# Usage and Main
################################################################################

show_usage() {
    cat << EOF
OTP Troubleshooting Automation Tool

Usage:
    $0 investigate <phone-number> [jira-ticket]
    $0 check-optout <phone-number>
    $0 opt-in <phone-number>
    $0 list-optouts
    $0 check-logs <phone-number> [hours-back]
    $0 check-config

Commands:
    investigate      Run full investigation (opt-out, logs, config)
    check-optout     Check if phone number is on opt-out list
    opt-in           Remove phone number from opt-out list
    list-optouts     List all opted-out phone numbers
    check-logs       Check CloudWatch logs for SMS delivery attempts
    check-config     Show SNS SMS configuration

Examples:
    $0 investigate +15551234567 CCSJP-45491
    $0 check-optout 5551234567
    $0 opt-in +15551234567
    $0 list-optouts
    $0 check-logs +15551234567 48

Environment Variables:
    AWS_PROFILE      AWS profile to use (default: prd)
    AWS_REGION       AWS region (default: us-west-2)
    JIRA_EMAIL       JIRA email for authentication
    JIRA_TOKEN       JIRA API token

EOF
}

# Main command dispatcher
case "${1:-}" in
    investigate)
        if [[ -z "${2:-}" ]]; then
            print_error "Phone number required"
            show_usage
            exit 1
        fi
        run_full_investigation "$2" "${3:-}"
        ;;

    check-optout)
        if [[ -z "${2:-}" ]]; then
            print_error "Phone number required"
            show_usage
            exit 1
        fi
        phone=$(format_phone_number "$2")
        check_sns_opt_out "$phone"
        ;;

    opt-in)
        if [[ -z "${2:-}" ]]; then
            print_error "Phone number required"
            show_usage
            exit 1
        fi
        phone=$(format_phone_number "$2")
        opt_in_phone_number "$phone"
        ;;

    list-optouts)
        list_all_opted_out
        ;;

    check-logs)
        if [[ -z "${2:-}" ]]; then
            print_error "Phone number required"
            show_usage
            exit 1
        fi
        phone=$(format_phone_number "$2")
        check_cloudwatch_logs "$phone" "${3:-24}"
        ;;

    check-config)
        check_sns_attributes
        ;;

    --help|-h|help)
        show_usage
        ;;

    *)
        print_error "Unknown command: ${1:-}"
        show_usage
        exit 1
        ;;
esac
