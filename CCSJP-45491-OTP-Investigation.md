# OTP Delivery Issue Investigation - CCSJP-45491

**Status**: Assigned to Nick Blake
**Created**: 2025-12-22
**Incident**: INC000010728037 - Registration - Other Incident
**Urgency**: 3-Medium

## Problem Summary

Member is unable to receive SMS OTP (One-Time Password) text messages during registration on Regence.com.

## Key Details

- **Platform**: Digital Web (Regence.com)
- **Feature**: Registration
- **Issue**: Member not receiving OTP text message
- **Impact**: Single member (not widespread)
- **Steps Taken**: Member attempted to resend code - still not receiving
- **Date/Time**: December 17, 2025 ~10:00 AM

## Investigation Steps Required

### 1. Check AWS SNS Opt-Out List (Primary Suspect)

**Location**: Juno AWS Prod Account → SNS → SMS Messages → Opt-out List

**Purpose**: Verify if the member's phone number is on the opt-out list due to previously sending a STOP keyword to our production phone number.

**Action Items**:
- [ ] Log into Juno AWS Prod account
- [ ] Navigate to SNS service
- [ ] Go to SMS messaging → Opt-out list
- [ ] Search for member's phone number
- [ ] If found, document when opt-out occurred and remove if appropriate

### 2. Verify Phone Number Accuracy

**Question from Support**: "Can you check to make sure what phone number member registered with is correct?"

**Action Items**:
- [ ] Query member profile in registration database
- [ ] Verify phone number format (E.164 format: +1XXXXXXXXXX)
- [ ] Check for typos or formatting issues
- [ ] Confirm phone number matches what member expects

### 3. Check DNC (Do Not Contact) List

As mentioned by Dhiraj Katekar in the ticket comments.

**Action Items**:
- [ ] Check internal DNC list for member's phone number
- [ ] Verify if member has opted out of communications
- [ ] Check regulatory compliance lists (TCPA compliance)

### 4. Review SNS SMS Delivery Logs

**Action Items**:
- [ ] Check CloudWatch logs for SMS delivery attempts to this phone number
- [ ] Look for delivery failures, error codes, or rejections
- [ ] Check for carrier-specific issues (carrier blocking)
- [ ] Review message delivery status codes

### 5. Validate SMS Configuration

**Action Items**:
- [ ] Verify SNS topic configuration for OTP messages
- [ ] Check SMS sending quotas and limits (daily/monthly limits)
- [ ] Confirm origination phone number is active
- [ ] Review IAM permissions for SNS publishing

## Common Causes of OTP Non-Delivery

1. **Opt-Out Status** (Most Likely)
   - Member previously sent STOP keyword
   - Number is on AWS SNS opt-out list
   - Solution: Remove from opt-out list if appropriate

2. **Phone Number Issues**
   - Incorrect format or typo during registration
   - International number without proper country code
   - Landline instead of mobile number

3. **Carrier Blocking**
   - Carrier spam filters blocking short codes
   - Number flagged by carrier for abuse
   - Carrier-specific SMS filtering rules

4. **Account/Configuration Issues**
   - SNS service quota exceeded
   - AWS account in sandbox mode
   - Origination number not verified
   - Missing IAM permissions

5. **Member-Side Issues**
   - Phone turned off or out of service
   - Full message inbox
   - SMS blocking enabled on device
   - Network connectivity issues

## Technical Resources

### AWS SNS Opt-Out List Management

```bash
# List all opted-out phone numbers
aws sns list-phone-numbers-opted-out --region us-west-2

# Check if specific number is opted out
aws sns check-if-phone-number-is-opted-out \
  --phone-number "+1XXXXXXXXXX" \
  --region us-west-2

# Opt-in a phone number (remove from opt-out list)
aws sns opt-in-phone-number \
  --phone-number "+1XXXXXXXXXX" \
  --region us-west-2
```

### Check SMS Delivery Logs (CloudWatch)

```bash
# Query CloudWatch Logs for SMS delivery attempts
aws logs filter-log-events \
  --log-group-name /aws/sns/sms \
  --filter-pattern "+1XXXXXXXXXX" \
  --start-time $(date -u -d '2025-12-17 10:00:00' +%s)000 \
  --region us-west-2
```

### SNS SMS Attributes

```bash
# Get SMS attributes and quotas
aws sns get-sms-attributes --region us-west-2

# Check monthly spend limit
aws sns get-sms-attributes \
  --attributes MonthlySpendLimit \
  --region us-west-2
```

## Recommended Immediate Actions

1. **Nick Blake** should check AWS SNS opt-out list first (highest probability)
2. Verify phone number in member profile matches expected number
3. Review CloudWatch logs for delivery attempts and error codes
4. If on opt-out list and member wants to receive OTP, remove from list
5. Ask member to try registration again after remediation

## Escalation Path

If issue persists after checking opt-out list and phone number:
1. Check AWS account configuration and quotas
2. Contact carrier for delivery issues
3. Review security team for potential blocking rules
4. Consider alternative delivery methods (email OTP, voice call)

## Related Documentation

- AWS SNS SMS Documentation: https://docs.aws.amazon.com/sns/latest/dg/sms_publish-to-phone.html
- SMS Opt-Out Management: https://docs.aws.amazon.com/sns/latest/dg/sms_manage.html
- TCPA Compliance: https://www.fcc.gov/telephone-consumer-protection-act-tcpa

## Follow-Up Questions

1. What is the member's phone number? (for verification)
2. Has the member received OTP texts from us before?
3. Is this a new registration or re-registration?
4. What carrier is the phone number on? (AT&T, Verizon, T-Mobile, etc.)
5. Has the member checked their blocked/spam messages?

---

**Next Steps**: Awaiting investigation by Nick Blake on AWS SNS opt-out list and phone number verification.
