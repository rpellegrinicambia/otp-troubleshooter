# Contributing to OTP Troubleshooter

First off, thank you for considering contributing to OTP Troubleshooter! It's people like you that make this tool better for everyone.

## Code of Conduct

This project and everyone participating in it is governed by our commitment to fostering an open and welcoming environment. Please be respectful and constructive in your communications.

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check the existing issues to avoid duplicates. When you create a bug report, include as many details as possible:

**Bug Report Template:**
```markdown
**Description**
A clear description of the bug.

**To Reproduce**
Steps to reproduce the behavior:
1. Run command '...'
2. Enter input '...'
3. See error

**Expected Behavior**
What you expected to happen.

**Actual Behavior**
What actually happened.

**Environment**
- OS: [e.g., macOS 13.0]
- AWS CLI version: [e.g., 2.10.0]
- Bash version: [e.g., 5.1]

**Logs**
Relevant log output or error messages.
```

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion:

**Enhancement Template:**
```markdown
**Is your feature request related to a problem?**
A clear description of the problem.

**Describe the solution you'd like**
A clear description of what you want to happen.

**Describe alternatives you've considered**
Alternative solutions or features you've considered.

**Additional context**
Any other context or screenshots about the feature.
```

### Pull Requests

1. **Fork** the repository
2. **Create** a feature branch from `main`
   ```bash
   git checkout -b feature/my-amazing-feature
   ```
3. **Make** your changes
4. **Test** thoroughly
   ```bash
   ./test-otp-troubleshooter.sh
   ```
5. **Commit** with clear messages
   ```bash
   git commit -m "feat: add support for international numbers"
   ```
6. **Push** to your fork
   ```bash
   git push origin feature/my-amazing-feature
   ```
7. **Open** a Pull Request

### Commit Message Guidelines

Follow the [Conventional Commits](https://www.conventionalcommits.org/) specification:

- `feat:` - New feature
- `fix:` - Bug fix
- `docs:` - Documentation changes
- `style:` - Code style changes (formatting, etc.)
- `refactor:` - Code refactoring
- `test:` - Adding or updating tests
- `chore:` - Maintenance tasks

**Examples:**
```
feat: add support for EU phone numbers
fix: resolve AWS credential expiration issue
docs: update installation instructions for Linux
test: add unit tests for phone number validation
```

## Development Setup

### Prerequisites

- Bash 4.0+
- AWS CLI v2.0+
- jq
- macOS or Linux environment

### Local Development

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/otp-troubleshooter.git
cd otp-troubleshooter

# Create feature branch
git checkout -b feature/my-feature

# Make changes to scripts
nano otp-troubleshooter.sh

# Test changes
./test-otp-troubleshooter.sh

# Run specific commands to test
./otp-troubleshooter.sh --help
./otp-troubleshooter.sh check-config
```

### Testing

Before submitting a PR, ensure:

1. **Test suite passes**
   ```bash
   ./test-otp-troubleshooter.sh
   ```

2. **Script is executable**
   ```bash
   chmod +x otp-troubleshooter.sh
   ```

3. **Help works**
   ```bash
   ./otp-troubleshooter.sh --help
   ```

4. **No syntax errors**
   ```bash
   bash -n otp-troubleshooter.sh
   ```

5. **ShellCheck passes** (if available)
   ```bash
   shellcheck otp-troubleshooter.sh
   ```

## Style Guide

### Shell Script Style

- Use 4 spaces for indentation
- Add comments for complex logic
- Use meaningful variable names
- Include function documentation
- Handle errors gracefully

**Example:**
```bash
################################################################################
# Function: validate_phone_number
# Description: Validates phone number format (E.164)
# Parameters: $1 - Phone number to validate
# Returns: 0 if valid, 1 if invalid
################################################################################
validate_phone_number() {
    local phone=$1

    # Check E.164 format: +1XXXXXXXXXX
    if [[ $phone =~ ^\+1[0-9]{10}$ ]]; then
        return 0
    else
        return 1
    fi
}
```

### Documentation Style

- Use clear, concise language
- Include code examples
- Add screenshots where helpful
- Follow Markdown best practices
- Keep line length reasonable (~80-100 chars for readability)

## Areas for Contribution

### High Priority

- [ ] Support for international phone numbers (non-US)
- [ ] Batch processing of multiple phone numbers
- [ ] Enhanced error handling and recovery
- [ ] Unit test framework
- [ ] Docker container support

### Medium Priority

- [ ] Slack notification integration
- [ ] Datadog/monitoring integration
- [ ] Dashboard for opt-out list trends
- [ ] Automated testing framework
- [ ] Performance optimization

### Low Priority

- [ ] GUI/web interface
- [ ] Multi-cloud support (Azure, GCP)
- [ ] Historical analytics
- [ ] Machine learning predictions

## Questions?

Feel free to open an issue with the `question` label if you have any questions about contributing.

## Recognition

Contributors will be recognized in:
- README.md acknowledgments section
- Release notes
- GitHub contributors page

Thank you for contributing! 🎉
