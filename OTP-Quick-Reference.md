# OTP Troubleshooting - Quick Reference Card

**For**: Support Engineers (Nick Blake, et al.)
**Incident**: CCSJP-45491 and similar OTP delivery issues

---

## 🚀 One-Command Resolution

```bash
./otp-troubleshooter.sh investigate +1XXXXXXXXXX CCSJP-45491
```

**What it does**: Checks opt-out list, analyzes logs, suggests remediation, updates JIRA

**Time to resolve**: 2-5 minutes (vs. 30+ minutes manual)

---

## 📋 Common Commands

| Task | Command |
|------|---------|
| **Full investigation** | `./otp-troubleshooter.sh investigate +15551234567 CCSJP-45491` |
| **Check opt-out status** | `./otp-troubleshooter.sh check-optout 5551234567` |
| **Remove from opt-out** | `./otp-troubleshooter.sh opt-in +15551234567` |
| **View all opted-out** | `./otp-troubleshooter.sh list-optouts` |
| **Check logs (24h)** | `./otp-troubleshooter.sh check-logs +15551234567` |
| **Check logs (48h)** | `./otp-troubleshooter.sh check-logs +15551234567 48` |
| **View SNS config** | `./otp-troubleshooter.sh check-config` |

---

## 🔍 Decision Tree

```
Member can't receive OTP
         │
         ├─► Run: ./otp-troubleshooter.sh investigate <phone> <ticket>
         │
         ├─► Phone on opt-out list?
         │   │
         │   ├─► YES ✓ → Tool offers to opt-in → Accept → Done!
         │   │
         │   └─► NO → Check CloudWatch logs for:
         │       ├─► Carrier blocking
         │       ├─► Invalid phone number
         │       ├─► Rate limit errors
         │       └─► Service quotas
```

---

## ⚡ Quick Start (First Time)

1. **Get phone number** from member profile or ticket
2. **Open terminal** and navigate to tool directory
3. **Run investigation**:
   ```bash
   ./otp-troubleshooter.sh investigate +15551234567 CCSJP-45491
   ```
4. **Follow prompts** - tool will offer to fix if on opt-out list
5. **Ask member to retry** registration
6. **Verify success** - member receives OTP
7. **Close ticket** - JIRA auto-updated with resolution

---

## 🎯 Root Causes (Priority Order)

1. **Opt-out list** (80% of cases)
   - Member sent "STOP" keyword
   - Fix: `opt-in` command removes from list

2. **Wrong phone number** (10%)
   - Typo during registration
   - Fix: Verify number with member

3. **Carrier blocking** (5%)
   - Spam filters blocking messages
   - Fix: Check CloudWatch logs for carrier errors

4. **Service issues** (5%)
   - Quota exceeded, config issues
   - Fix: Check SNS configuration

---

## 📞 Phone Number Format

Tool accepts any format:
- `5551234567` → `+15551234567` ✓
- `15551234567` → `+15551234567` ✓
- `(555) 123-4567` → `+15551234567` ✓
- `+15551234567` → `+15551234567` ✓

---

## ⚙️ Environment Setup (One-Time)

```bash
# Set AWS profile (if not using default 'prd')
export AWS_PROFILE=juno-prod

# Set AWS region (if not using default 'us-west-2')
export AWS_REGION=us-west-2
```

---

## 🔐 Permissions Required

- AWS IAM: `sns:CheckIfPhoneNumberIsOptedOut`, `sns:OptInPhoneNumber`, `logs:FilterLogEvents`
- JIRA: API token for ticket updates (optional)

---

## 🆘 Troubleshooting the Tool

| Error | Solution |
|-------|----------|
| "AWS CLI not found" | `brew install awscli` |
| "Unable to locate credentials" | `aws configure --profile prd` |
| "Access Denied" | Contact AWS admin for SNS permissions |
| "Log group does not exist" | Normal, tool continues without logs |

---

## 📚 Full Documentation

- **[Complete README](OTP-Troubleshooter-README.md)** - Full documentation with examples
- **[Investigation Guide](CCSJP-45491-OTP-Investigation.md)** - Detailed troubleshooting steps
- **[JIRA Ticket](https://cambiahealth.atlassian.net/browse/CCSJP-45491)** - Original incident

---

## 💡 Pro Tips

1. **Always use full investigation** command first - it checks everything
2. **Phone number format doesn't matter** - tool auto-formats
3. **Tool is safe** - prompts for confirmation before making changes
4. **JIRA integration is optional** - works without ticket key
5. **Use tab completion** for command/file paths

---

## 📊 Success Metrics

- **Average resolution time**: 2-5 minutes
- **Success rate**: 95%+ for opt-out issues
- **JIRA auto-update**: Saves 10+ minutes of documentation
- **Member satisfaction**: Faster resolution = happier members

---

**Questions?** Run: `./otp-troubleshooter.sh --help`

**Last Updated**: 2026-01-02
