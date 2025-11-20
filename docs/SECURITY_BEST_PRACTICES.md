# OIDC Security Best Practices

## Overview

This document outlines security best practices when implementing OpenID Connect (OIDC) authentication between GitHub Actions and Azure.

## Core Security Principles

### 1. Zero Trust Authentication
- **Never store long-lived secrets** in GitHub repositories
- **Use short-lived tokens** that automatically expire
- **Implement least privilege access** for all operations
- **Validate all token claims** before granting access

### 2. Token Security

#### Token Lifecycle Management
```yaml
# Good: Proper token permissions
permissions:
  id-token: write   # Only what's needed for OIDC
  contents: read    # Only what's needed for checkout

# Bad: Overly permissive
permissions: write-all
```

#### Token Validation
```bash
# Validate token claims in your scripts
if [ "$GITHUB_REPOSITORY" != "expected-org/expected-repo" ]; then
  echo "❌ Unauthorized repository"
  exit 1
fi

if [ "$GITHUB_REF" != "refs/heads/main" ]; then
  echo "❌ Deployment only allowed from main branch"
  exit 1
fi
```

### 3. Azure AD Configuration

#### App Registration Security
```bash
# Create app with minimal audience
az ad app create \
  --display-name "oidc-demo" \
  --sign-in-audience "AzureADMyOrg"  # Not AzureADMultipleOrgs

# Avoid broad permissions
az role assignment create \
  --assignee $APP_ID \
  --role "Contributor" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG_NAME"  # Not subscription level
```

#### Federated Credential Restrictions
```json
{
  "name": "strict-main-branch",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:your-org/your-repo:ref:refs/heads/main",
  "description": "Only main branch deployments",
  "audiences": ["api://AzureADTokenExchange"]
}
```

## Access Control Best Practices

### 1. Role-Based Access Control (RBAC)

#### Principle of Least Privilege
```bash
# Good: Specific roles for specific resources
az role assignment create \
  --assignee $APP_ID \
  --role "Web Plan Contributor" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG_NAME"

az role assignment create \
  --assignee $APP_ID \
  --role "Storage Blob Data Contributor" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG_NAME/providers/Microsoft.Storage/storageAccounts/$STORAGE_NAME"

# Bad: Overly broad permissions
az role assignment create \
  --assignee $APP_ID \
  --role "Owner" \
  --scope "/subscriptions/$SUB_ID"  # Too broad!
```

#### Custom Role Definition
```json
{
  "Name": "OIDC Demo Deployer",
  "Description": "Custom role for GitHub Actions OIDC deployment",
  "Actions": [
    "Microsoft.Web/serverfarms/*",
    "Microsoft.Web/sites/*",
    "Microsoft.Storage/storageAccounts/read",
    "Microsoft.Storage/storageAccounts/listkeys/action"
  ],
  "NotActions": [],
  "DataActions": [
    "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/*"
  ],
  "AssignableScopes": [
    "/subscriptions/{subscription-id}/resourceGroups/{resource-group}"
  ]
}
```

### 2. Environment-Based Access

#### Separate Service Principals per Environment
```bash
# Development environment
az ad app create --display-name "oidc-demo-dev"

# Production environment  
az ad app create --display-name "oidc-demo-prod"
```

#### Environment-Specific Federated Credentials
```json
{
  "name": "production-deployment",
  "subject": "repo:your-org/your-repo:environment:production",
  "issuer": "https://token.actions.githubusercontent.com",
  "audiences": ["api://AzureADTokenExchange"]
}
```

## Monitoring and Auditing

### 1. Azure AD Monitoring

#### Sign-in Logs Monitoring
```bash
# Query OIDC sign-ins
az monitor activity-log list \
  --resource-group $RG_NAME \
  --caller $APP_ID \
  --start-time "2024-01-01T00:00:00Z"
```

#### Conditional Access Policies
```json
{
  "displayName": "Block OIDC from unauthorized locations",
  "state": "enabled",
  "conditions": {
    "applications": {
      "includeApplications": ["your-app-id"]
    },
    "locations": {
      "excludeLocations": ["trusted-github-actions-ips"]
    }
  },
  "grantControls": {
    "operator": "OR",
    "builtInControls": ["block"]
  }
}
```

### 2. GitHub Actions Monitoring

#### Workflow Security Scanning
```yaml
name: Security Scan
on: [push, pull_request]

jobs:
  security:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4
    
    - name: Run Trivy vulnerability scanner
      uses: aquasecurity/trivy-action@master
      with:
        scan-type: 'fs'
        scan-ref: '.'
        format: 'sarif'
        output: 'trivy-results.sarif'
    
    - name: Upload Trivy scan results
      uses: github/codeql-action/upload-sarif@v2
      with:
        sarif_file: 'trivy-results.sarif'
```

#### Secret Scanning
```yaml
- name: Check for secrets
  run: |
    # Scan for potential secrets in code
    if grep -r "password\|secret\|key" --include="*.js" --include="*.ts" src/; then
      echo "❌ Potential secrets found in code"
      exit 1
    fi
```

## Network Security

### 1. IP Restrictions

#### Azure App Service IP Restrictions
```bash
# Restrict access to specific IP ranges
az webapp config access-restriction add \
  --resource-group $RG_NAME \
  --name $APP_NAME \
  --rule-name "GitHub Actions" \
  --action Allow \
  --ip-address "140.82.112.0/20" \
  --priority 100
```

#### Private Endpoints
```bash
# Create private endpoint for storage account
az network private-endpoint create \
  --resource-group $RG_NAME \
  --name "storage-private-endpoint" \
  --subnet $SUBNET_ID \
  --private-connection-resource-id $STORAGE_ID \
  --group-id "blob" \
  --connection-name "storage-connection"
```

### 2. Network Isolation

#### Virtual Network Integration
```hcl
resource "azurerm_app_service_virtual_network_swift_connection" "main" {
  app_service_id = azurerm_linux_web_app.main.id
  subnet_id      = azurerm_subnet.app_service.id
}
```

## Data Protection

### 1. Encryption

#### Encryption at Rest
```hcl
resource "azurerm_storage_account" "main" {
  name                     = "storage${random_id.suffix.hex}"
  resource_group_name      = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  account_tier            = "Standard"
  account_replication_type = "LRS"

  # Enable encryption
  enable_https_traffic_only = true
  min_tls_version          = "TLS1_2"
  
  # Customer-managed keys (optional)
  customer_managed_key {
    key_vault_key_id = azurerm_key_vault_key.storage.id
  }
}
```

#### Encryption in Transit
```yaml
- name: Deploy with HTTPS only
  run: |
    az webapp config set \
      --resource-group ${{ env.RESOURCE_GROUP }} \
      --name ${{ env.APP_NAME }} \
      --https-only true \
      --min-tls-version "1.2"
```

### 2. Key Management

#### Azure Key Vault Integration
```hcl
resource "azurerm_key_vault" "main" {
  name                = "kv-${var.app_name}-${random_id.suffix.hex}"
  location           = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tenant_id          = data.azurerm_client_config.current.tenant_id
  sku_name           = "standard"

  # Enable RBAC
  enable_rbac_authorization = true
  
  # Network restrictions
  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
    
    ip_rules = [
      "github-actions-ip-range"
    ]
  }
}
```

## Incident Response

### 1. Security Monitoring

#### Automated Alerting
```bash
# Create alert rule for failed authentications
az monitor metrics alert create \
  --name "OIDC Auth Failures" \
  --resource-group $RG_NAME \
  --scopes $APP_ID \
  --condition "count 'Sign-ins' > 5" \
  --window-size "5m" \
  --evaluation-frequency "1m"
```

#### Log Analysis
```kusto
// Query for OIDC authentication patterns
SigninLogs
| where TimeGenerated > ago(1d)
| where AppId == "your-app-id"
| where AuthenticationMethod == "Federated"
| summarize count() by UserPrincipalName, IPAddress, bin(TimeGenerated, 1h)
| order by TimeGenerated desc
```

### 2. Emergency Procedures

#### Credential Rotation
```bash
# Disable compromised federated credential
az ad app federated-credential delete \
  --id $APP_ID \
  --federated-credential-id $CRED_ID

# Create new credential with updated subject
az ad app federated-credential create \
  --id $APP_ID \
  --parameters @new-credential.json
```

#### Access Revocation
```bash
# Remove role assignments
az role assignment delete \
  --assignee $APP_ID \
  --role "Contributor" \
  --scope $RESOURCE_SCOPE

# Disable app registration (emergency only)
az ad app update \
  --id $APP_ID \
  --available-to-other-tenants false
```

## Compliance Considerations

### 1. Regulatory Requirements

#### SOC 2 Compliance
- Implement comprehensive logging
- Regular access reviews
- Automated compliance monitoring
- Incident response procedures

#### GDPR Compliance
- Data minimization in logs
- Right to erasure procedures
- Privacy impact assessments
- Cross-border data transfer controls

### 2. Industry Standards

#### NIST Cybersecurity Framework
- **Identify**: Asset inventory and risk assessment
- **Protect**: Access controls and data security
- **Detect**: Monitoring and alerting
- **Respond**: Incident response procedures
- **Recover**: Business continuity planning

## Regular Security Reviews

### 1. Quarterly Reviews
- Review federated credentials
- Audit role assignments
- Update security documentation
- Test incident response procedures

### 2. Annual Assessments
- Comprehensive security audit
- Penetration testing
- Compliance certification
- Security training updates

## Security Checklist

- [ ] App registration uses minimal audience scope
- [ ] Federated credentials have specific subject claims
- [ ] Role assignments follow least privilege principle
- [ ] Network access is restricted appropriately
- [ ] Encryption is enabled for data at rest and in transit
- [ ] Monitoring and alerting are configured
- [ ] Incident response procedures are documented
- [ ] Regular security reviews are scheduled
- [ ] Compliance requirements are met
- [ ] Security training is up to date