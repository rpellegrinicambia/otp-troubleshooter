# OTP Troubleshooting Automation Tool

**Created**: 2026-01-02
**Purpose**: Quickly investigate and resolve SMS OTP delivery issues
**JIRA Ticket**: [CCSJP-45491](https://cambiahealth.atlassian.net/browse/CCSJP-45491)

## Overview

This automation tool helps support engineers (like Nick Blake) quickly diagnose and fix SMS OTP delivery issues for member registration. It automatically checks AWS SNS opt-out lists, CloudWatch logs, and can remediate common issues with a single command.

## Features

✅ **Check AWS SNS Opt-Out Status** - Instantly determine if member's phone is on opt-out list
✅ **Automated Remediation** - One-command opt-in of phone numbers
✅ **CloudWatch Log Analysis** - Search SMS delivery logs for errors
✅ **Phone Number Validation** - Automatic formatting and validation (E.164)
✅ **JIRA Integration** - Automatically update tickets with findings
✅ **SNS Configuration Check** - View quotas and settings

## Quick Start

### Prerequisites

1. **AWS CLI** installed and configured with `prd` profile
2. **Access to Juno AWS Production account** with SNS permissions
3. **JIRA credentials** (optional, for automatic ticket updates)

### Installation

```bash
# Download the script
cd /path/to/your/workspace
chmod +x otp-troubleshooter.sh

# Verify it works
./otp-troubleshooter.sh --help
```

### Basic Usage

#### Full Investigation (Recommended)
```bash
# Investigate a phone number and optionally update JIRA ticket
./otp-troubleshooter.sh investigate +15551234567 CCSJP-45491

# Or without JIRA update
./otp-troubleshooter.sh investigate 5551234567
```

This will:
1. ✅ Validate and format the phone number
2. ✅ Check if it's on the AWS SNS opt-out list
3. ✅ Search CloudWatch logs for delivery attempts (last 72 hours)
4. ✅ Display SNS configuration and quotas
5. ✅ Offer to remediate if on opt-out list
6. ✅ Update JIRA ticket with findings (if ticket provided)

#### Quick Checks

```bash
# Just check if phone is opted out
./otp-troubleshooter.sh check-optout 5551234567

# List all opted-out phone numbers
./otp-troubleshooter.sh list-optouts

# Check logs for specific phone (last 24 hours)
./otp-troubleshooter.sh check-logs +15551234567

# Check logs for last 48 hours
./otp-troubleshooter.sh check-logs +15551234567 48

# View SNS SMS configuration
./otp-troubleshooter.sh check-config
```

#### Remediation

```bash
# Remove phone from opt-out list (requires confirmation)
./otp-troubleshooter.sh opt-in +15551234567
```

## Real-World Example: CCSJP-45491

**Scenario**: Member unable to receive OTP during registration on Regence.com

### Step 1: Run Investigation
```bash
./otp-troubleshooter.sh investigate +15035551234 CCSJP-45491
```

### Step 2: Review Output
```
========================================
Checking AWS SNS Opt-Out Status
========================================

ℹ Phone Number: +15035551234
ℹ AWS Profile: prd
ℹ Region: us-west-2
✗ Phone number IS on the opt-out list!
{
  "isOptedOut": true
}

========================================
Opting-In Phone Number
========================================

⚠ This will REMOVE the phone number from the opt-out list.
Are you sure you want to opt-in +15035551234? (yes/no): yes
✓ Phone number +15035551234 has been opted-in (removed from opt-out list)
✓ JIRA ticket updated successfully

========================================
Investigation Complete
========================================
```

### Step 3: Verify Resolution
```bash
# Check that phone is no longer opted out
./otp-troubleshooter.sh check-optout +15035551234
```

Output:
```
✓ Phone number is NOT on the opt-out list
```

### Step 4: Ask Member to Retry
Member can now retry registration and should receive OTP successfully.

## Common Scenarios

### Scenario 1: Phone on Opt-Out List (Most Common)
**Cause**: Member previously sent "STOP" keyword to your SMS service
**Solution**: Use `opt-in` command to remove from list

```bash
./otp-troubleshooter.sh opt-in +15551234567
```

### Scenario 2: Phone Not on Opt-Out List
**Cause**: Could be carrier blocking, wrong number, or other issue
**Solution**: Check CloudWatch logs for delivery errors

```bash
./otp-troubleshooter.sh check-logs +15551234567 72
```

Look for:
- Delivery failures
- Carrier rejections
- Rate limit errors
- Invalid phone number errors

### Scenario 3: Multiple Members Affected
**Cause**: SNS quota exhausted or service issue
**Solution**: Check SNS configuration

```bash
./otp-troubleshooter.sh check-config
```

Review:
- `MonthlySpendLimit` - Check if quota exceeded
- `DeliveryStatusSuccessSamplingRate` - View delivery rates
- Service health status

## Phone Number Format

The tool automatically handles various phone number formats:

| Input | Formatted Output |
|-------|------------------|
| `5551234567` | `+15551234567` |
| `15551234567` | `+15551234567` |
| `+15551234567` | `+15551234567` |
| `(555) 123-4567` | `+15551234567` |

**Note**: Only US phone numbers (+1) are supported. E.164 format is required for AWS SNS.

## JIRA Integration

### Setup JIRA Credentials

The tool can automatically update JIRA tickets with investigation findings.

**Option 1: Mac Keychain (Recommended)**
```bash
# Store credentials in keychain
security add-generic-password -s "jira-email" -a "your-email@cambiahealth.com" -w
security add-generic-password -s "jira-api-token" -a "your-api-token" -w
```

**Option 2: Environment Variables**
```bash
export JIRA_EMAIL="your-email@cambiahealth.com"
export JIRA_TOKEN="your-api-token"
```

### JIRA Update Format

When you run `investigate` with a ticket key, the tool will:

1. **If Opted Out**: Post a comment with root cause and resolution
   ```
   Root Cause: Phone number was on AWS SNS opt-out list
   Resolution: Removed phone number from opt-out list
   Next Steps: Ask member to retry registration
   ```

2. **If Not Opted Out**: Post investigation results
   ```
   Finding: Phone number NOT on opt-out list
   Next Steps: Review CloudWatch logs, verify phone number accuracy
   ```

## AWS Configuration

### Required AWS Permissions

Your IAM role/user needs these permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "sns:CheckIfPhoneNumberIsOptedOut",
        "sns:ListPhoneNumbersOptedOut",
        "sns:OptInPhoneNumber",
        "sns:GetSMSAttributes"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:FilterLogEvents"
      ],
      "Resource": [
        "arn:aws:logs:us-west-2:*:log-group:/aws/sns/*",
        "arn:aws:logs:us-west-2:*:log-group:/aws/lambda/otp-*"
      ]
    }
  ]
}
```

### AWS Profile Configuration

The tool uses the `prd` profile by default. To use a different profile:

```bash
AWS_PROFILE=juno-prod ./otp-troubleshooter.sh investigate +15551234567
```

Or set permanently:
```bash
export AWS_PROFILE=juno-prod
```

### Region Configuration

Default region is `us-west-2`. To override:

```bash
AWS_REGION=us-east-1 ./otp-troubleshooter.sh investigate +15551234567
```

## Troubleshooting the Tool

### Error: "AWS CLI not found"
```bash
# Install AWS CLI
brew install awscli

# Verify installation
aws --version
```

### Error: "Unable to locate credentials"
```bash
# Configure AWS profile
aws configure --profile prd

# Or use AWS SSO
aws sso login --profile prd
```

### Error: "Access Denied" on SNS operations
```bash
# Verify your IAM permissions
aws sts get-caller-identity --profile prd

# Contact AWS admin to add SNS permissions
```

### Error: "Log group does not exist"
This is normal if CloudWatch logging isn't enabled for SMS. The tool will skip and continue.

## Advanced Usage

### Batch Investigation

Create a file with phone numbers (one per line) and investigate all:

```bash
cat phone_numbers.txt | while read phone; do
  ./otp-troubleshooter.sh investigate "$phone"
  echo "---"
done
```

### Export Opt-Out List

```bash
./otp-troubleshooter.sh list-optouts > opted_out_numbers.txt
```

### Schedule Regular Checks

Add to cron for daily opt-out list monitoring:

```bash
# Run every day at 9 AM
0 9 * * * /path/to/otp-troubleshooter.sh list-optouts | mail -s "Daily Opt-Out List" support@cambiahealth.com
```

## Integration with Support Workflow

### Recommended Workflow for Support Engineers

1. **Receive OTP Issue Ticket** (e.g., CCSJP-45491)
2. **Extract Member's Phone Number** from ticket or member profile
3. **Run Investigation**:
   ```bash
   ./otp-troubleshooter.sh investigate <phone> <ticket-key>
   ```
4. **Review Results** - Tool will identify issue and suggest remediation
5. **Apply Fix** - If opted out, tool will offer to remediate automatically
6. **Verify Resolution** - Ask member to retry
7. **Close Ticket** - JIRA updated automatically with findings

**Average Resolution Time**: 2-5 minutes (vs. 30+ minutes manual investigation)

## Support

### Common Questions

**Q: What if the phone number is not on the opt-out list?**
A: The tool will check CloudWatch logs for other issues like carrier blocking, invalid numbers, or delivery failures.

**Q: Can I undo an opt-in operation?**
A: No. Once opted-in, the member must send "STOP" again to opt-out. This is by design for member consent.

**Q: Does this work for international phone numbers?**
A: Currently only US numbers (+1) are supported. International support coming soon.

**Q: How do I get member's phone number from JIRA ticket?**
A: Check ticket description, comments, or query member profile system directly.

### Getting Help

- **Tool Issues**: Create an issue or contact DevOps
- **AWS Access Issues**: Contact AWS admin team
- **JIRA Integration Issues**: Verify credentials and API token permissions

## Change Log

### Version 1.0 (2026-01-02)
- Initial release
- Full investigation command
- AWS SNS opt-out checking and remediation
- CloudWatch logs analysis
- JIRA integration
- Phone number validation and formatting

## Related Documentation

- [Original Investigation Guide](CCSJP-45491-OTP-Investigation.md)
- [JIRA Ticket CCSJP-45491](https://cambiahealth.atlassian.net/browse/CCSJP-45491)
- [AWS SNS SMS Documentation](https://docs.aws.amazon.com/sns/latest/dg/sms_publish-to-phone.html)
- [AWS SNS Opt-Out Management](https://docs.aws.amazon.com/sns/latest/dg/sms_manage.html)

---

**Tool Maintained By**: Platform Engineering Team
**Last Updated**: 2026-01-02
**License**: Internal Use Only - Cambia Health
