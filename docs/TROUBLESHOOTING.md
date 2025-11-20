# Troubleshooting OIDC Authentication Issues

## Common Issues and Solutions

### 1. OIDC Token Request Failures

#### Issue: "Error: Could not get ID token"
```
Error: Could not get ID token for OIDC
```

**Causes:**
- Missing `id-token: write` permission
- Workflow not running from configured branch/environment
- Repository OIDC settings disabled

**Solutions:**
```yaml
# ✅ Correct permissions configuration
permissions:
  id-token: write
  contents: read

# ✅ Verify workflow trigger
on:
  push:
    branches: [main]  # Must match federated credential
```

**Verification:**
```bash
# Check repository OIDC settings
curl -H "Authorization: token $GITHUB_TOKEN" \
  "https://api.github.com/repos/OWNER/REPO/actions/oidc/customization/sub"
```

#### Issue: "Token validation failed"
```
Error: AADSTS70021: No matching federated identity record found for presented assertion
```

**Causes:**
- Subject claim doesn't match federated credential
- Incorrect audience in token
- Expired or malformed token

**Solutions:**
```bash
# ✅ Check federated credential subject
az ad app federated-credential list --id $APP_ID --query "[].subject"

# ✅ Verify token claims (decode JWT)
echo $ACTIONS_ID_TOKEN_REQUEST_TOKEN | cut -d. -f2 | base64 -d | jq
```

**Subject Claim Patterns:**
```
# Branch deployment
repo:owner/repository:ref:refs/heads/main

# Pull request
repo:owner/repository:pull_request

# Environment deployment
repo:owner/repository:environment:production

# Tag deployment
repo:owner/repository:ref:refs/tags/v1.0.0
```

### 2. Azure Authentication Failures

#### Issue: "Authentication failed"
```
Error: AADSTS7000215: Invalid client secret is provided
```

**Causes:**
- Using client secret instead of OIDC
- Incorrect Azure login action configuration

**Solutions:**
```yaml
# ✅ Correct OIDC authentication
- name: Azure Login using OIDC
  uses: azure/login@v1
  with:
    client-id: ${{ secrets.AZURE_CLIENT_ID }}
    tenant-id: ${{ secrets.AZURE_TENANT_ID }}
    subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
    # ❌ Don't use client-secret with OIDC

# ❌ Wrong: Using password-based auth
- uses: azure/login@v1
  with:
    creds: ${{ secrets.AZURE_CREDENTIALS }}
```

#### Issue: "Insufficient privileges"
```
Error: The client does not have authorization to perform action 'Microsoft.Resources/deployments/write'
```

**Causes:**
- Missing role assignments
- Role assignment not propagated
- Incorrect scope for permissions

**Solutions:**
```bash
# ✅ Check current role assignments
az role assignment list --assignee $APP_ID --output table

# ✅ Add required role
az role assignment create \
  --assignee $APP_ID \
  --role "Contributor" \
  --scope "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RG_NAME"

# ✅ Wait for propagation
sleep 60
```

### 3. Terraform/Infrastructure Issues

#### Issue: "Backend configuration required"
```
Error: Backend configuration changed
```

**Solutions:**
```hcl
# ✅ Configure remote backend
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "tfstatestorage"
    container_name      = "tfstate"
    key                = "oidc-demo.terraform.tfstate"
  }
}
```

```yaml
# ✅ Initialize with backend config
- name: Terraform Init
  run: |
    cd terraform
    terraform init \
      -backend-config="resource_group_name=${{ env.TF_STATE_RG }}" \
      -backend-config="storage_account_name=${{ env.TF_STATE_SA }}"
```

#### Issue: "Resource already exists"
```
Error: A resource with the ID already exists
```

**Solutions:**
```bash
# ✅ Import existing resource
terraform import azurerm_resource_group.main /subscriptions/$SUB_ID/resourceGroups/$RG_NAME

# ✅ Use data source instead
data "azurerm_resource_group" "existing" {
  name = var.existing_rg_name
}
```

### 4. Application Deployment Issues

#### Issue: "App Service deployment failed"
```
Error: Failed to deploy web package to App Service
```

**Solutions:**
```yaml
# ✅ Verify app service exists and is accessible
- name: Check App Service
  run: |
    az webapp show \
      --resource-group ${{ env.RESOURCE_GROUP }} \
      --name ${{ env.APP_NAME }}

# ✅ Use correct deployment method
- name: Deploy to Azure Web App
  uses: azure/webapps-deploy@v2
  with:
    app-name: ${{ env.AZURE_WEBAPP_NAME }}
    package: ${{ env.AZURE_WEBAPP_PACKAGE_PATH }}
    startup-command: 'npm start'  # For Node.js apps
```

#### Issue: "Application not responding"
```
Error: Health check failed with status code 503
```

**Solutions:**
```yaml
# ✅ Add proper health check endpoint
- name: Application Health Check
  run: |
    # Wait for deployment
    sleep 30
    
    # Retry logic for health check
    for i in {1..5}; do
      response=$(curl -s -o /dev/null -w "%{http_code}" https://${{ env.APP_NAME }}.azurewebsites.net/health)
      if [ $response -eq 200 ]; then
        echo "✅ Health check passed"
        exit 0
      fi
      echo "❌ Attempt $i failed with status $response"
      sleep 10
    done
    exit 1
```

### 5. Security and Permissions Issues

#### Issue: "Access denied to Key Vault"
```
Error: The user, group or application does not have secrets get permission
```

**Solutions:**
```bash
# ✅ Grant Key Vault access
az keyvault set-policy \
  --name $KV_NAME \
  --spn $APP_ID \
  --secret-permissions get list

# ✅ Or use RBAC (recommended)
az role assignment create \
  --assignee $APP_ID \
  --role "Key Vault Secrets User" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG_NAME/providers/Microsoft.KeyVault/vaults/$KV_NAME"
```

#### Issue: "Network access denied"
```
Error: This request is not authorized to perform this operation using this permission
```

**Solutions:**
```bash
# ✅ Check IP restrictions
az webapp config access-restriction list \
  --resource-group $RG_NAME \
  --name $APP_NAME

# ✅ Add GitHub Actions IP ranges
az webapp config access-restriction add \
  --resource-group $RG_NAME \
  --name $APP_NAME \
  --rule-name "GitHub Actions" \
  --action Allow \
  --ip-address "140.82.112.0/20"
```

## Debugging Commands

### 1. Token Investigation
```bash
# Decode OIDC token (in GitHub Actions)
echo "$ACTIONS_ID_TOKEN_REQUEST_TOKEN" | cut -d. -f2 | base64 -d | jq

# Check token claims
curl -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  "https://token.actions.githubusercontent.com/.well-known/openid_configuration"
```

### 2. Azure AD Investigation
```bash
# List all federated credentials
az ad app federated-credential list --id $APP_ID

# Check app registration details
az ad app show --id $APP_ID --query "web,spa,publicClient"

# Verify service principal
az ad sp show --id $APP_ID
```

### 3. Azure Resource Investigation
```bash
# Check resource group permissions
az role assignment list --scope "/subscriptions/$SUB_ID/resourceGroups/$RG_NAME"

# Verify resource existence
az resource list --resource-group $RG_NAME --output table

# Check activity logs
az monitor activity-log list \
  --resource-group $RG_NAME \
  --start-time "2024-01-01T00:00:00Z" \
  --query "[?level=='Error']"
```

### 4. Network Connectivity
```bash
# Test connectivity to Azure endpoints
curl -I https://management.azure.com/

# Check DNS resolution
nslookup login.microsoftonline.com

# Test App Service availability
curl -I https://$APP_NAME.azurewebsites.net
```

## Diagnostic Workflow

### Step 1: Verify Basic Setup
```yaml
- name: Verify OIDC Setup
  run: |
    echo "Repository: $GITHUB_REPOSITORY"
    echo "Ref: $GITHUB_REF"
    echo "Actor: $GITHUB_ACTOR"
    echo "Workflow: $GITHUB_WORKFLOW"
    echo "Run ID: $GITHUB_RUN_ID"
```

### Step 2: Test Azure Authentication
```yaml
- name: Test Azure Authentication
  run: |
    # List subscriptions (minimal permission test)
    az account list --query "[].{Name:name, Id:id}" --output table
    
    # Test resource group access
    az group show --name ${{ env.RESOURCE_GROUP }}
```

### Step 3: Validate Permissions
```yaml
- name: Validate Permissions
  run: |
    # Check what resources we can access
    az resource list --resource-group ${{ env.RESOURCE_GROUP }} --output table
    
    # Test specific operations
    az webapp list --resource-group ${{ env.RESOURCE_GROUP }}
```

### Step 4: Test Deployment
```yaml
- name: Test Deployment Readiness
  run: |
    # Verify build artifacts
    ls -la ${{ env.AZURE_WEBAPP_PACKAGE_PATH }}
    
    # Check app service status
    az webapp show --resource-group ${{ env.RESOURCE_GROUP }} --name ${{ env.APP_NAME }} --query "state"
```

## Prevention Strategies

### 1. Configuration Validation
```yaml
- name: Validate Configuration
  run: |
    # Check required secrets
    if [ -z "${{ secrets.AZURE_CLIENT_ID }}" ]; then
      echo "❌ AZURE_CLIENT_ID secret is missing"
      exit 1
    fi
    
    # Validate environment variables
    if [ -z "${{ env.RESOURCE_GROUP }}" ]; then
      echo "❌ RESOURCE_GROUP environment variable is missing"
      exit 1
    fi
```

### 2. Pre-deployment Checks
```yaml
- name: Pre-deployment Validation
  run: |
    # Check if target resource group exists
    if ! az group show --name ${{ env.RESOURCE_GROUP }} > /dev/null 2>&1; then
      echo "❌ Resource group does not exist"
      exit 1
    fi
    
    # Validate Terraform configuration
    cd terraform
    terraform validate
    terraform plan -detailed-exitcode
```

### 3. Monitoring Setup
```yaml
- name: Setup Monitoring
  run: |
    # Create alert for deployment failures
    az monitor metrics alert create \
      --name "Deployment Failure Alert" \
      --resource-group ${{ env.RESOURCE_GROUP }} \
      --condition "count 'HTTP 5xx' > 0" \
      --description "Alert when deployment fails"
```

## Recovery Procedures

### 1. Emergency Access
```bash
# Use Azure CLI with different credentials
az login --service-principal \
  -u $EMERGENCY_CLIENT_ID \
  -p $EMERGENCY_CLIENT_SECRET \
  --tenant $TENANT_ID

# Or use personal account
az login --use-device-code
```

### 2. Rollback Procedures
```yaml
- name: Rollback Deployment
  if: failure()
  run: |
    # Redeploy previous version
    az webapp deployment source config \
      --resource-group ${{ env.RESOURCE_GROUP }} \
      --name ${{ env.APP_NAME }} \
      --repo-url $GITHUB_SERVER_URL/$GITHUB_REPOSITORY \
      --branch $PREVIOUS_WORKING_BRANCH
```

### 3. Manual Intervention
```bash
# Connect to App Service for debugging
az webapp ssh --resource-group $RG_NAME --name $APP_NAME

# Check application logs
az webapp log tail --resource-group $RG_NAME --name $APP_NAME

# Scale down problematic resources
az appservice plan update \
  --resource-group $RG_NAME \
  --name $PLAN_NAME \
  --sku FREE
```