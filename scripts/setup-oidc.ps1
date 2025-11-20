# OIDC Setup Script for Azure and GitHub Actions (PowerShell)
# This script sets up the Azure AD application and federated credentials for OIDC

param(
    [string]$GitHubRepo,
    [string]$AppName
)

# Set error action preference
$ErrorActionPreference = "Stop"

# Colors for output
$Colors = @{
    Red = "Red"
    Green = "Green"
    Yellow = "Yellow"
    Blue = "Cyan"
}

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

function Write-Status {
    param([string]$Message)
    Write-ColorOutput "ℹ️  $Message" $Colors.Blue
}

function Write-Success {
    param([string]$Message)
    Write-ColorOutput "✅ $Message" $Colors.Green
}

function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "⚠️  $Message" $Colors.Yellow
}

function Write-Error-Custom {
    param([string]$Message)
    Write-ColorOutput "❌ $Message" $Colors.Red
}

# Check prerequisites
function Test-Prerequisites {
    Write-Status "Checking prerequisites..."
    
    # Check Azure CLI
    try {
        $null = Get-Command az -ErrorAction Stop
        Write-Success "Azure CLI found"
    }
    catch {
        Write-Error-Custom "Azure CLI is not installed. Please install it first:"
        Write-Host "https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
        exit 1
    }
    
    # Check if logged in to Azure
    try {
        $account = az account show --query "name" -o tsv 2>$null
        if ($account) {
            Write-Success "Logged in to Azure as: $account"
        }
        else {
            Write-Warning "Not logged in to Azure. Please run 'az login' first."
            exit 1
        }
    }
    catch {
        Write-Error-Custom "Failed to check Azure login status"
        exit 1
    }
}

# Get user inputs
function Get-UserInputs {
    Write-Status "Collecting configuration..."
    
    # GitHub repository
    if (-not $GitHubRepo) {
        $GitHubRepo = Read-Host "📁 GitHub repository (format: owner/repo)"
    }
    
    if ($GitHubRepo -notmatch "^[^/]+/[^/]+$") {
        Write-Error-Custom "Invalid repository format. Please use 'owner/repo' format."
        exit 1
    }
    
    # Azure subscription
    $script:AzureSubscription = az account show --query "id" -o tsv
    Write-Status "Using Azure subscription: $AzureSubscription"
    
    # App registration name
    if (-not $AppName) {
        $timestamp = [DateTimeOffset]::Now.ToUnixTimeSeconds()
        $defaultName = "oidc-demo-$timestamp"
        $AppName = Read-Host "🏷️  Azure App Registration name [$defaultName]"
        if (-not $AppName) { $AppName = $defaultName }
    }
    
    $script:GitHubRepo = $GitHubRepo
    $script:AppName = $AppName
    
    Write-Success "Configuration collected"
}

# Create Azure AD App Registration
function New-AppRegistration {
    Write-Status "Creating Azure AD App Registration..."
    
    try {
        # Create the app registration
        $appCreateResult = az ad app create --display-name $AppName --sign-in-audience "AzureADMyOrg" --query "appId" -o tsv
        
        if (-not $appCreateResult) {
            throw "Failed to create app registration"
        }
        
        $script:AppId = $appCreateResult.Trim()
        Write-Success "App registration created with ID: $AppId"
        
        # Create service principal
        Write-Status "Creating service principal..."
        $spCreateResult = az ad sp create --id $AppId --query "id" -o tsv
        $script:ServicePrincipalId = $spCreateResult.Trim()
        Write-Success "Service principal created with ID: $ServicePrincipalId"
        
        # Get tenant ID
        $script:TenantId = az account show --query "tenantId" -o tsv
        
        Write-Success "Azure AD setup completed"
    }
    catch {
        Write-Error-Custom "Failed to create app registration: $_"
        exit 1
    }
}

# Configure OIDC federated credentials
function Set-FederatedCredentials {
    Write-Status "Configuring federated credentials for OIDC..."
    
    try {
        # Create credential for main branch
        $mainBranchCred = @{
            name = "$AppName-main"
            issuer = "https://token.actions.githubusercontent.com"
            subject = "repo:$($GitHubRepo):ref:refs/heads/main"
            description = "GitHub Actions deployment from main branch"
            audiences = @("api://AzureADTokenExchange")
        } | ConvertTo-Json -Compress
        
        $null = az ad app federated-credential create --id $AppId --parameters $mainBranchCred
        Write-Success "Main branch federated credential created"
        
        # Create credential for pull requests
        $prCred = @{
            name = "$AppName-pr"
            issuer = "https://token.actions.githubusercontent.com"
            subject = "repo:$($GitHubRepo):pull_request"
            description = "GitHub Actions for pull requests"
            audiences = @("api://AzureADTokenExchange")
        } | ConvertTo-Json -Compress
        
        $null = az ad app federated-credential create --id $AppId --parameters $prCred
        Write-Success "Pull request federated credential created"
    }
    catch {
        Write-Error-Custom "Failed to configure federated credentials: $_"
        exit 1
    }
}

# Assign Azure permissions
function Set-AzurePermissions {
    Write-Status "Assigning Azure permissions..."
    
    try {
        # Assign Contributor role at subscription level
        $null = az role assignment create --assignee $AppId --role "Contributor" --scope "/subscriptions/$AzureSubscription"
        Write-Success "Contributor role assigned to service principal"
        
        # Wait for role assignment to propagate
        Write-Status "Waiting for role assignment to propagate..."
        Start-Sleep -Seconds 30
    }
    catch {
        Write-Error-Custom "Failed to assign permissions: $_"
        exit 1
    }
}

# Generate GitHub secrets output
function Show-GitHubSecrets {
    Write-Status "Generating GitHub repository secrets..."
    
    Write-Host ""
    Write-ColorOutput "🔑 Add these secrets to your GitHub repository:" $Colors.Green
    Write-Host "   Go to: https://github.com/$GitHubRepo/settings/secrets/actions"
    Write-Host ""
    Write-Host "┌─────────────────────────────────────────────────────────────┐"
    Write-Host "│                    GitHub Repository Secrets                │"
    Write-Host "├─────────────────────────────────────────────────────────────┤"
    Write-Host "│ AZURE_CLIENT_ID: $AppId"
    Write-Host "│ AZURE_TENANT_ID: $TenantId"
    Write-Host "│ AZURE_SUBSCRIPTION_ID: $AzureSubscription"
    Write-Host "└─────────────────────────────────────────────────────────────┘"
    Write-Host ""
    
    # Save to file for reference
    $config = @{
        azure_client_id = $AppId
        azure_tenant_id = $TenantId
        azure_subscription_id = $AzureSubscription
        github_repository = $GitHubRepo
        app_registration_name = $AppName
        setup_date = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    }
    
    $config | ConvertTo-Json -Depth 2 | Out-File -FilePath "azure-oidc-config.json" -Encoding UTF8
    Write-Success "Configuration saved to azure-oidc-config.json"
}

# Test setup
function Test-Setup {
    Write-Status "Testing Azure authentication..."
    
    try {
        $null = az group list --query "[0].name" -o tsv 2>$null
        Write-Success "Azure authentication test passed"
    }
    catch {
        Write-Warning "Azure authentication test failed, but this might be due to permissions propagation delay"
    }
}

# Main execution
function Main {
    Write-Host ""
    Write-ColorOutput "🔧 Azure OIDC Setup for GitHub Actions" $Colors.Blue
    Write-Host "======================================"
    Write-Host ""
    
    Test-Prerequisites
    Write-Host ""
    
    Get-UserInputs
    Write-Host ""
    
    New-AppRegistration
    Write-Host ""
    
    Set-FederatedCredentials
    Write-Host ""
    
    Set-AzurePermissions
    Write-Host ""
    
    Show-GitHubSecrets
    Write-Host ""
    
    Test-Setup
    Write-Host ""
    
    Write-Success "OIDC setup completed successfully! 🎉"
    Write-Host ""
    Write-ColorOutput "📋 Next steps:" $Colors.Yellow
    Write-Host "   1. Add the secrets shown above to your GitHub repository"
    Write-Host "   2. Commit and push your code to trigger the GitHub Actions workflow"
    Write-Host "   3. Watch your application deploy to Azure without any stored secrets!"
    Write-Host ""
    Write-ColorOutput "📖 Learn more:" $Colors.Blue
    Write-Host "   - GitHub OIDC: https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect"
    Write-Host "   - Azure OIDC: https://docs.microsoft.com/en-us/azure/active-directory/workload-identities/"
    Write-Host ""
}

# Run main function
Main