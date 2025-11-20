# Contributing to OIDC Demo

Thank you for your interest in contributing to the OIDC Demo project! This document provides guidelines for contributing to this project.

## 🤝 How to Contribute

### Reporting Issues
- Use GitHub Issues to report bugs or request features
- Search existing issues before creating new ones
- Provide detailed information about the problem
- Include steps to reproduce for bugs

### Submitting Changes
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test your changes thoroughly
5. Submit a pull request

## 📋 Development Guidelines

### Code Style
- Follow existing code formatting
- Use meaningful variable names
- Add comments for complex logic
- Keep functions small and focused

### Security Considerations
- Never commit secrets or credentials
- Follow security best practices
- Test OIDC configurations carefully
- Document security implications

### Testing
- Add tests for new features
- Ensure all tests pass
- Test both success and failure scenarios
- Verify OIDC authentication works correctly

## 🚀 Getting Started

### Local Development
```bash
# Clone your fork
git clone https://github.com/your-username/oidc-demo.git
cd oidc-demo

# Install dependencies
cd src
npm install

# Run tests
npm test

# Start development server
npm run dev
```

### Testing OIDC Setup
1. Follow the setup instructions in README.md
2. Test with a separate Azure subscription
3. Verify all security configurations
4. Document any changes needed

## 📖 Documentation

### Required Documentation
- Update README.md for new features
- Add inline code comments
- Update troubleshooting guide if needed
- Include security considerations

### Documentation Style
- Use clear, concise language
- Include code examples
- Add diagrams for complex concepts
- Keep instructions step-by-step

## ✅ Pull Request Checklist

Before submitting a pull request:

- [ ] Code follows project style guidelines
- [ ] Tests are added for new functionality
- [ ] All tests pass
- [ ] Documentation is updated
- [ ] Security implications are considered
- [ ] No secrets or credentials are committed
- [ ] Branch is up to date with main

## 🏷️ Commit Message Format

Use conventional commit format:
```
type(scope): description

[optional body]

[optional footer]
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes
- `refactor`: Code refactoring
- `test`: Test changes
- `chore`: Build process or auxiliary tool changes

Examples:
```
feat(auth): add OIDC token validation
fix(deploy): resolve Azure resource creation issue
docs(setup): improve installation instructions
```

## 🔒 Security Guidelines

### Secrets Management
- Never commit secrets to the repository
- Use GitHub repository secrets for sensitive data
- Test with minimal permissions first
- Document required permissions clearly

### OIDC Configuration
- Test federated credentials thoroughly
- Use least privilege principles
- Validate all token claims
- Monitor for security issues

## 📞 Getting Help

### Resources
- GitHub Issues for bug reports
- GitHub Discussions for questions
- Documentation in `/docs` folder
- Security best practices guide

### Contact
- Create an issue for technical questions
- Use discussions for general questions
- Follow security disclosure policy for vulnerabilities

## 📄 License

By contributing to this project, you agree that your contributions will be licensed under the MIT License.

## 🎉 Recognition

Contributors will be recognized in:
- Repository contributors list
- Release notes for significant contributions
- Documentation acknowledgments

Thank you for helping make this project better!