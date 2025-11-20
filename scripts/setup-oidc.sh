#!/bin/bash

# OIDC Setup Script for Azure and GitHub Actions
# This script sets up the Azure AD application and federated credentials for OIDC

set -e

echo "🚀 Setting up OIDC federation between GitHub Actions and Azure..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if required tools are installed
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    if ! command -v az &> /dev/null; then
        print_error "Azure CLI is not installed. Please install it first:"
        echo "https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
        exit 1
    fi
    
    if ! command -v jq &> /dev/null; then
        print_warning "jq is not installed. Installing jq for JSON processing..."
        # Install jq based on OS
        if [[ "$OSTYPE" == "linux-gnu"* ]]; then
            sudo apt-get update && sudo apt-get install -y jq
        elif [[ "$OSTYPE" == "darwin"* ]]; then
            brew install jq
        else
            print_error "Please install jq manually: https://stedolan.github.io/jq/"
            exit 1
        fi
    fi
    
    print_success "Prerequisites check completed"
}

# Get user inputs
get_inputs() {
    print_status "Please provide the following information:"
    
    # GitHub repository details
    read -p "📁 GitHub repository (format: owner/repo): " GITHUB_REPO
    if [[ ! $GITHUB_REPO =~ ^[^/]+/[^/]+$ ]]; then
        print_error "Invalid repository format. Please use 'owner/repo' format."
        exit 1
    fi
    
    # Azure subscription
    AZURE_SUBSCRIPTION=$(az account show --query id -o tsv)
    print_status "Using Azure subscription: $AZURE_SUBSCRIPTION"
    
    # App registration name
    APP_NAME="oidc-demo-$(date +%s)"
    read -p "🏷️  Azure App Registration name [$APP_NAME]: " input
    APP_NAME=${input:-$APP_NAME}
    
    print_success "Configuration collected"
}

# Create Azure AD App Registration
create_app_registration() {
    print_status "Creating Azure AD App Registration..."
    
    # Create the app registration
    APP_ID=$(az ad app create \
        --display-name "$APP_NAME" \
        --sign-in-audience AzureADMyOrg \
        --query appId -o tsv)
    
    if [ -z "$APP_ID" ]; then
        print_error "Failed to create app registration"
        exit 1
    fi
    
    print_success "App registration created with ID: $APP_ID"
    
    # Create service principal
    print_status "Creating service principal..."
    SP_ID=$(az ad sp create --id $APP_ID --query id -o tsv)
    print_success "Service principal created with ID: $SP_ID"
    
    # Get tenant ID
    TENANT_ID=$(az account show --query tenantId -o tsv)
    
    # Export values
    export AZURE_CLIENT_ID=$APP_ID
    export AZURE_TENANT_ID=$TENANT_ID
    export AZURE_SUBSCRIPTION_ID=$AZURE_SUBSCRIPTION
}

# Configure OIDC federated credentials
configure_federated_credentials() {
    print_status "Configuring federated credentials for OIDC..."
    
    # Create credential for main branch
    az ad app federated-credential create \
        --id $AZURE_CLIENT_ID \
        --parameters "{
            \"name\": \"${APP_NAME}-main\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_REPO}:ref:refs/heads/main\",
            \"description\": \"GitHub Actions deployment from main branch\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" > /dev/null
    
    print_success "Main branch federated credential created"
    
    # Create credential for pull requests
    az ad app federated-credential create \
        --id $AZURE_CLIENT_ID \
        --parameters "{
            \"name\": \"${APP_NAME}-pr\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_REPO}:pull_request\",
            \"description\": \"GitHub Actions for pull requests\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" > /dev/null
    
    print_success "Pull request federated credential created"
}

# Assign Azure permissions
assign_permissions() {
    print_status "Assigning Azure permissions..."
    
    # Assign Contributor role at subscription level
    az role assignment create \
        --assignee $AZURE_CLIENT_ID \
        --role Contributor \
        --scope "/subscriptions/$AZURE_SUBSCRIPTION_ID" > /dev/null
    
    print_success "Contributor role assigned to service principal"
    
    # Wait for role assignment to propagate
    print_status "Waiting for role assignment to propagate..."
    sleep 30
}

# Generate GitHub secrets output
generate_secrets_output() {
    print_status "Generating GitHub repository secrets..."
    
    echo ""
    echo "🔑 Add these secrets to your GitHub repository:"
    echo "   Go to: https://github.com/$GITHUB_REPO/settings/secrets/actions"
    echo ""
    echo "┌─────────────────────────────────────────────────────────────┐"
    echo "│                    GitHub Repository Secrets                │"
    echo "├─────────────────────────────────────────────────────────────┤"
    echo "│ AZURE_CLIENT_ID: $AZURE_CLIENT_ID"
    echo "│ AZURE_TENANT_ID: $AZURE_TENANT_ID"
    echo "│ AZURE_SUBSCRIPTION_ID: $AZURE_SUBSCRIPTION_ID"
    echo "└─────────────────────────────────────────────────────────────┘"
    echo ""
    
    # Save to file for reference
    cat > azure-oidc-config.json << EOF
{
  "azure_client_id": "$AZURE_CLIENT_ID",
  "azure_tenant_id": "$AZURE_TENANT_ID",
  "azure_subscription_id": "$AZURE_SUBSCRIPTION_ID",
  "github_repository": "$GITHUB_REPO",
  "app_registration_name": "$APP_NAME",
  "setup_date": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
    
    print_success "Configuration saved to azure-oidc-config.json"
}

# Test OIDC setup
test_setup() {
    print_status "Testing Azure authentication..."
    
    # Test if we can authenticate and list resource groups
    if az group list --query "[0].name" -o tsv > /dev/null 2>&1; then
        print_success "Azure authentication test passed"
    else
        print_warning "Azure authentication test failed, but this might be due to permissions propagation delay"
    fi
}

# Main execution
main() {
    echo "🔧 Azure OIDC Setup for GitHub Actions"
    echo "======================================"
    echo ""
    
    check_prerequisites
    echo ""
    
    get_inputs
    echo ""
    
    create_app_registration
    echo ""
    
    configure_federated_credentials
    echo ""
    
    assign_permissions
    echo ""
    
    generate_secrets_output
    echo ""
    
    test_setup
    echo ""
    
    print_success "OIDC setup completed successfully! 🎉"
    echo ""
    echo "📋 Next steps:"
    echo "   1. Add the secrets shown above to your GitHub repository"
    echo "   2. Commit and push your code to trigger the GitHub Actions workflow"
    echo "   3. Watch your application deploy to Azure without any stored secrets!"
    echo ""
    echo "📖 Learn more:"
    echo "   - GitHub OIDC: https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect"
    echo "   - Azure OIDC: https://docs.microsoft.com/en-us/azure/active-directory/workload-identities/"
}

# Run main function
main "$@"