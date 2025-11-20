# Minimal Azure Permissions for OIDC Demo

## Request These Specific Permissions

Instead of full "Contributor" access, ask your Azure admin for these minimal permissions:

### 1. **Reader Role** (Subscription Level)
```
Role: Reader
Scope: /subscriptions/{subscription-id}
Purpose: Basic read access to demonstrate authentication
```

### 2. **Resource Group Contributor** (Specific Resource Group)
```
Role: Contributor  
Scope: /subscriptions/{subscription-id}/resourceGroups/rg-oidc-demo
Purpose: Deploy demo resources to isolated resource group
```

### 3. **App Service Contributor** (Resource Group Level)
```
Role: Website Contributor
Scope: /subscriptions/{subscription-id}/resourceGroups/rg-oidc-demo
Purpose: Deploy web application only
```

## PowerShell Commands for Admin

Send these commands to your Azure administrator:

```powershell
# 1. Create isolated resource group for demo
az group create --name "rg-oidc-demo" --location "East US"

# 2. Assign minimal permissions (replace with your app registration ID)
$appId = "YOUR_APP_REGISTRATION_ID"
$subscriptionId = "YOUR_SUBSCRIPTION_ID"

# Reader at subscription level
az role assignment create \
  --assignee $appId \
  --role "Reader" \
  --scope "/subscriptions/$subscriptionId"

# Contributor at resource group level only
az role assignment create \
  --assignee $appId \
  --role "Contributor" \
  --scope "/subscriptions/$subscriptionId/resourceGroups/rg-oidc-demo"
```

## What This Allows

✅ **Full OIDC authentication demo**
✅ **Deploy resources to isolated resource group**  
✅ **No access to other subscription resources**
✅ **Easy cleanup after demo**

## Cleanup After Demo

```powershell
# Delete entire resource group (removes all demo resources)
az group delete --name "rg-oidc-demo" --yes --no-wait

# Remove role assignments
az role assignment delete --assignee $appId --scope "/subscriptions/$subscriptionId"
az role assignment delete --assignee $appId --scope "/subscriptions/$subscriptionId/resourceGroups/rg-oidc-demo"
```