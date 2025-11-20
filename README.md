# OIDC GitHub Actions to Azure Demo

This project demonstrates how to use OpenID Connect (OIDC) to securely authenticate GitHub Actions workflows with Azure without storing long-lived secrets.

## 🎯 What This Demo Shows

- **Secure Authentication**: No secrets stored in GitHub - uses OIDC federation
- **Infrastructure as Code**: Terraform to set up Azure resources
- **CI/CD Pipeline**: GitHub Actions workflow that deploys to Azure
- **Sample Application**: Simple Node.js web app deployed to Azure App Service

## 🏗️ Architecture

```
GitHub Actions → OIDC Token → Azure AD → Azure Resources
```

1. GitHub Actions requests an OIDC token
2. Azure AD validates the token based on trust relationship
3. Azure grants temporary access to deploy resources
4. No secrets needed in GitHub repository

## 🚀 Quick Start

### Prerequisites

- Azure subscription
- GitHub repository
- Azure CLI installed locally (for initial setup)

### Setup Steps

1. **Clone and Setup**
   ```bash
   git clone <your-repo>
   cd oidc-demo
   npm install
   ```

2. **Configure Azure OIDC**
   ```bash
   # Login to Azure
   az login

   # Run the setup script
   ./scripts/setup-oidc.sh
   ```

3. **Configure GitHub Secrets**
   - Add the output values from setup script to GitHub repository secrets
   - See [Configuration](#configuration) section below

4. **Deploy**
   - Push to main branch or manually trigger the workflow
   - Watch the magic happen! 🎉

## 📁 Project Structure

- `/.github/workflows/` - GitHub Actions workflows
- `/terraform/` - Infrastructure as Code
- `/src/` - Sample Node.js application
- `/scripts/` - Setup and utility scripts
- `/docs/` - Detailed documentation

## ⚙️ Configuration

Required GitHub repository secrets:
- `AZURE_CLIENT_ID` - Application (client) ID
- `AZURE_TENANT_ID` - Directory (tenant) ID  
- `AZURE_SUBSCRIPTION_ID` - Azure subscription ID

## 🔒 Security Benefits

- ✅ No long-lived secrets in GitHub
- ✅ Short-lived tokens (1 hour max)
- ✅ Automatic token rotation
- ✅ Audit trail in Azure AD
- ✅ Least privilege access

## 📚 Learn More

- [Azure OIDC Documentation](https://docs.microsoft.com/en-us/azure/active-directory/workload-identities/)
- [GitHub OIDC Documentation](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect)

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

MIT License - see LICENSE file for details