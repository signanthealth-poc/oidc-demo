# Detailed OIDC Implementation Guide

## Overview

This document provides a comprehensive guide to implementing OpenID Connect (OIDC) authentication between GitHub Actions and Azure, eliminating the need for long-lived secrets.

## Architecture Diagram

```
┌─────────────────┐    1. Request OIDC Token    ┌──────────────────┐
│  GitHub Actions │ ─────────────────────────── │ GitHub OIDC      │
│                 │                              │ Token Endpoint   │
└─────────────────┘                              └──────────────────┘
         │                                                 │
         │ 2. OIDC Token                                  │
         │ (JWT with claims)                              │
         ▼                                                 │
┌─────────────────┐    3. Present Token         ┌──────────────────┐
│  Azure AD       │ ◄─────────────────────────── │ GitHub Actions   │
│  (Token         │                              │ Workflow         │
│   Validation)   │                              │                  │
└─────────────────┘                              └──────────────────┘
         │                                                 │
         │ 4. Azure Access Token                          │
         │                                                 │
         ▼                                                 ▼
┌─────────────────┐    5. Deploy Resources      ┌──────────────────┐
│  Azure          │ ◄─────────────────────────── │ Deployment       │
│  Resources      │                              │ Process          │
└─────────────────┘                              └──────────────────┘
```

## Key Components

### 1. OIDC Token Structure

The OIDC token contains important claims that Azure AD uses for authentication:

```json
{
  "iss": "https://token.actions.githubusercontent.com",
  "sub": "repo:owner/repository:ref:refs/heads/main",
  "aud": "api://AzureADTokenExchange",
  "repository": "owner/repository",
  "repository_owner": "owner",
  "ref": "refs/heads/main",
  "sha": "commit-sha",
  "workflow": "workflow-name",
  "job_workflow_ref": "owner/repository/.github/workflows/deploy.yml@refs/heads/main"
}
```

### 2. Trust Relationships

Azure AD establishes trust with GitHub through federated credentials:

- **Subject Filter**: Defines which GitHub contexts can authenticate
- **Issuer**: GitHub's OIDC provider (`https://token.actions.githubusercontent.com`)
- **Audience**: Azure AD token exchange endpoint

## Implementation Steps

### Step 1: Azure AD App Registration

Create an Azure AD application that will represent your GitHub Actions workflow:

```bash
# Create app registration
az ad app create \
  --display-name "oidc-demo-app" \
  --sign-in-audience AzureADMyOrg

# Create service principal
az ad sp create --id <app-id>
```

### Step 2: Configure Federated Credentials

Set up trust relationships for different GitHub contexts:

#### Main Branch Deployment
```json
{
  "name": "main-branch-deployment",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:owner/repository:ref:refs/heads/main",
  "audiences": ["api://AzureADTokenExchange"]
}
```

#### Pull Request Validation
```json
{
  "name": "pull-request-validation",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:owner/repository:pull_request",
  "audiences": ["api://AzureADTokenExchange"]
}
```

#### Environment-Specific Deployment
```json
{
  "name": "production-deployment",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:owner/repository:environment:production",
  "audiences": ["api://AzureADTokenExchange"]
}
```

### Step 3: Azure Role Assignments

Assign appropriate permissions to the service principal:

```bash
# Contributor role for resource management
az role assignment create \
  --assignee <app-id> \
  --role Contributor \
  --scope /subscriptions/<subscription-id>

# More specific role for App Service deployment
az role assignment create \
  --assignee <app-id> \
  --role "Web Plan Contributor" \
  --scope /subscriptions/<subscription-id>/resourceGroups/<resource-group>
```

### Step 4: GitHub Actions Workflow Configuration

Configure your workflow to use OIDC authentication:

```yaml
permissions:
  id-token: write   # Required for OIDC token request
  contents: read    # Required to checkout repository

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4
    
    - name: Azure Login using OIDC
      uses: azure/login@v1
      with:
        client-id: ${{ secrets.AZURE_CLIENT_ID }}
        tenant-id: ${{ secrets.AZURE_TENANT_ID }}
        subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
```

## Security Considerations

### Token Lifecycle
- **Duration**: OIDC tokens are short-lived (typically 1 hour)
- **Scope**: Limited to the specific workflow and repository
- **Automatic Rotation**: New tokens are issued for each workflow run

### Access Control
- **Least Privilege**: Assign minimal required permissions
- **Conditional Access**: Use Azure AD conditional access policies
- **Resource Scoping**: Limit permissions to specific resource groups

### Monitoring and Auditing
- **Sign-in Logs**: Monitor Azure AD sign-in logs for OIDC authentications
- **Activity Logs**: Track resource modifications through Azure Activity Log
- **GitHub Audit**: Review GitHub Actions workflow logs

## Advanced Configurations

### Multi-Environment Setup

Configure different federated credentials for different environments:

```yaml
# Development environment
subject: "repo:owner/repository:environment:development"

# Staging environment  
subject: "repo:owner/repository:environment:staging"

# Production environment
subject: "repo:owner/repository:environment:production"
```

### Branch Protection

Restrict deployments to specific branches:

```yaml
# Only main branch
subject: "repo:owner/repository:ref:refs/heads/main"

# Multiple protected branches
subject: "repo:owner/repository:ref:refs/heads/main"
subject: "repo:owner/repository:ref:refs/heads/release/*"
```

### Custom Claims Validation

Add additional validation in your workflow:

```yaml
- name: Validate Deployment Context
  run: |
    if [ "${{ github.ref }}" != "refs/heads/main" ]; then
      echo "Deployment only allowed from main branch"
      exit 1
    fi
    
    if [ "${{ github.actor }}" != "expected-user" ]; then
      echo "Deployment only allowed by authorized users"
      exit 1
    fi
```

## Troubleshooting

### Common Issues

1. **Token Validation Errors**
   - Verify subject claim matches federated credential
   - Check audience claim is correct
   - Ensure issuer is GitHub's OIDC provider

2. **Permission Denied**
   - Verify role assignments are correct
   - Check resource group and subscription permissions
   - Wait for role assignment propagation (up to 30 minutes)

3. **Token Request Failures**
   - Ensure `id-token: write` permission is set
   - Verify workflow is running from correct branch/environment
   - Check repository settings allow OIDC

### Debugging Commands

```bash
# Check app registration details
az ad app show --id <app-id>

# List federated credentials
az ad app federated-credential list --id <app-id>

# Check role assignments
az role assignment list --assignee <app-id>

# Test authentication (from local machine)
az login --service-principal -u <app-id> -t <tenant-id> --federated-token <token>
```

## Best Practices

### Security
- Use environment-specific service principals
- Implement resource-level RBAC
- Enable Azure AD audit logging
- Regular review of federated credentials

### Operational
- Use descriptive names for app registrations
- Document federated credential purposes
- Implement proper error handling in workflows
- Monitor deployment success/failure rates

### Maintenance
- Regular cleanup of unused app registrations
- Review and update role assignments
- Keep federated credentials up to date
- Monitor token usage patterns

## Cost Optimization

### Azure AD
- Use built-in roles when possible
- Avoid unnecessary custom roles
- Regular cleanup of unused identities

### Azure Resources
- Use appropriate SKUs for demo/development
- Implement resource lifecycle management
- Monitor and optimize resource usage

## Compliance and Governance

### Audit Requirements
- Enable Azure AD sign-in logs
- Configure log retention policies
- Implement compliance monitoring

### Policy Enforcement
- Use Azure Policy for resource governance
- Implement naming conventions
- Configure resource tags for tracking