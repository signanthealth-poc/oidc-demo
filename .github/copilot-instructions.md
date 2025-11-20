# OIDC Demo Project Instructions

This project demonstrates OpenID Connect (OIDC) authentication between GitHub Actions and Azure.

## Project Overview
- **Type**: OIDC Authentication Demo
- **Technologies**: GitHub Actions, Azure, Node.js, Terraform
- **Purpose**: Showcase secure authentication without storing long-lived secrets

## Quick Start
1. **Local Development**:
   - Run `npm start` in the `/src` directory to start the demo app
   - Visit http://localhost:3000 to see the application
   - Run `npm test` to execute the test suite

2. **Azure Setup**:
   - Run `./scripts/setup-oidc.ps1` (Windows) or `./scripts/setup-oidc.sh` (Linux/Mac)
   - Add the generated secrets to your GitHub repository settings
   - Push to main branch to trigger deployment

## Development Guidelines
- Use OIDC for secure authentication to Azure
- Follow infrastructure as code practices
- Implement proper error handling
- Include comprehensive documentation
- Use environment-specific configurations

## Security Best Practices
- Never commit secrets or credentials
- Use OIDC federation for authentication
- Implement least privilege access
- Use managed identities where possible

## Project Structure
- `/.github/workflows/` - GitHub Actions workflows
- `/terraform/` - Infrastructure as Code
- `/src/` - Sample Node.js application
- `/scripts/` - Setup and utility scripts
- `/docs/` - Detailed documentation