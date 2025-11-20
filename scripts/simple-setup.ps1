# Simple OIDC Setup Script
param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubRepo
)

Write-Host "🔧 Setting up OIDC for GitHub Actions -> Azure" -ForegroundColor Cyan

# Check if logged in
try {
    $account = az account show --query name -o tsv 2>$null
    Write-Host "✅ Logged in as: $account" -ForegroundColor Green
}
catch {
    Write-Host "❌ Please run 'az login' first" -ForegroundColor Red
    exit 1
}

# Get Azure details
$subscriptionId = az account show --query id -o tsv
$tenantId = az account show --query tenantId -o tsv

Write-Host "📋 Using subscription: $subscriptionId" -ForegroundColor Blue

# Create app registration
$timestamp = [DateTimeOffset]::Now.ToUnixTimeSeconds()
$appName = "oidc-demo-$timestamp"

Write-Host "🏗️ Creating app registration: $appName" -ForegroundColor Yellow

$appId = az ad app create --display-name $appName --sign-in-audience AzureADMyOrg --query appId -o tsv

if (-not $appId) {
    Write-Host "❌ Failed to create app registration" -ForegroundColor Red
    exit 1
}

Write-Host "✅ App registration created: $appId" -ForegroundColor Green

# Create service principal
Write-Host "🔧 Creating service principal..." -ForegroundColor Yellow
az ad sp create --id $appId | Out-Null

# Create federated credentials
Write-Host "🔐 Creating federated credentials..." -ForegroundColor Yellow

# Main branch
$mainCred = @{
    name = "main-branch"
    issuer = "https://token.actions.githubusercontent.com"
    subject = "repo:$($GitHubRepo):ref:refs/heads/main"
    description = "GitHub Actions main branch"
    audiences = @("api://AzureADTokenExchange")
} | ConvertTo-Json -Compress

az ad app federated-credential create --id $appId --parameters $mainCred | Out-Null

# Pull requests
$prCred = @{
    name = "pull-requests"
    issuer = "https://token.actions.githubusercontent.com"
    subject = "repo:$($GitHubRepo):pull_request"
    description = "GitHub Actions pull requests"
    audiences = @("api://AzureADTokenExchange")
} | ConvertTo-Json -Compress

az ad app federated-credential create --id $appId --parameters $prCred | Out-Null

# Assign permissions
Write-Host "🔑 Assigning Azure permissions..." -ForegroundColor Yellow
az role assignment create --assignee $appId --role Contributor --scope "/subscriptions/$subscriptionId" | Out-Null

Write-Host ""
Write-Host "🎉 Setup complete!" -ForegroundColor Green
Write-Host ""
Write-Host "📝 Add these secrets to your GitHub repository:" -ForegroundColor Cyan
Write-Host "   https://github.com/$GitHubRepo/settings/secrets/actions" -ForegroundColor Blue
Write-Host ""
Write-Host "AZURE_CLIENT_ID: $appId" -ForegroundColor White
Write-Host "AZURE_TENANT_ID: $tenantId" -ForegroundColor White  
Write-Host "AZURE_SUBSCRIPTION_ID: $subscriptionId" -ForegroundColor White
Write-Host ""
Write-Host "🚀 Next steps:" -ForegroundColor Yellow
Write-Host "   1. Add the secrets above to your GitHub repository"
Write-Host "   2. Push code to main branch to trigger deployment"
Write-Host "   3. Watch your app deploy to Azure! 🎊"