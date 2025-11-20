const express = require('express');
const helmet = require('helmet');
const morgan = require('morgan');
const cors = require('cors');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Security middleware
app.use(helmet());

// CORS middleware
app.use(cors());

// Logging middleware
app.use(morgan('combined'));

// Body parsing middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Serve static files
app.use(express.static(path.join(__dirname, 'public')));

// Routes
app.get('/', (req, res) => {
  res.send(`
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>OIDC Demo - Successfully Deployed!</title>
        <style>
            body {
                font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                max-width: 800px;
                margin: 0 auto;
                padding: 20px;
                background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                min-height: 100vh;
                color: white;
            }
            .container {
                background: rgba(255, 255, 255, 0.1);
                backdrop-filter: blur(10px);
                border-radius: 15px;
                padding: 40px;
                box-shadow: 0 8px 32px 0 rgba(31, 38, 135, 0.37);
                border: 1px solid rgba(255, 255, 255, 0.18);
            }
            .success-badge {
                display: inline-block;
                background: #10b981;
                color: white;
                padding: 8px 16px;
                border-radius: 20px;
                font-size: 14px;
                font-weight: bold;
                margin-bottom: 20px;
            }
            .feature {
                background: rgba(255, 255, 255, 0.1);
                margin: 10px 0;
                padding: 15px;
                border-radius: 8px;
                border-left: 4px solid #10b981;
            }
            .timestamp {
                color: #a0a0a0;
                font-size: 14px;
                margin-top: 20px;
            }
            .github-link {
                display: inline-block;
                background: #24292e;
                color: white;
                padding: 10px 20px;
                text-decoration: none;
                border-radius: 6px;
                margin-top: 20px;
            }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="success-badge">✅ DEPLOYMENT SUCCESSFUL</div>
            <h1>🚀 OIDC Demo Application</h1>
            <p>Congratulations! Your application has been successfully deployed to Azure using OpenID Connect authentication.</p>
            
            <h2>🔒 What just happened?</h2>
            <div class="feature">
                <strong>Secure Authentication:</strong> GitHub Actions authenticated with Azure using OIDC tokens - no secrets stored!
            </div>
            <div class="feature">
                <strong>Infrastructure as Code:</strong> Terraform automatically provisioned your Azure resources
            </div>
            <div class="feature">
                <strong>Automated Deployment:</strong> Your application was built and deployed automatically
            </div>
            <div class="feature">
                <strong>Zero Trust Security:</strong> Short-lived tokens with least-privilege access
            </div>
            
            <h2>📊 Deployment Info</h2>
            <ul>
                <li><strong>Environment:</strong> ${process.env.ENVIRONMENT || 'Production'}</li>
                <li><strong>Node.js Version:</strong> ${process.version}</li>
                <li><strong>Deployed At:</strong> ${new Date().toISOString()}</li>
                <li><strong>Platform:</strong> Azure App Service</li>
            </ul>
            
            <div class="timestamp">
                🕐 Last updated: ${new Date().toLocaleString()}
            </div>
            
            <a href="/api/health" class="github-link">Check Health Endpoint</a>
        </div>
    </body>
    </html>
  `);
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    environment: process.env.ENVIRONMENT || 'production',
    version: process.env.npm_package_version || '1.0.0',
    node_version: process.version,
    deployment_method: 'OIDC GitHub Actions'
  });
});

// API health endpoint (for load balancers)
app.get('/api/health', (req, res) => {
  res.status(200).json({
    status: 'OK',
    message: 'OIDC Demo application is running successfully!',
    details: {
      deployment_time: new Date().toISOString(),
      authentication_method: 'OIDC (OpenID Connect)',
      platform: 'Azure App Service',
      ci_cd: 'GitHub Actions'
    }
  });
});

// API info endpoint
app.get('/api/info', (req, res) => {
  res.json({
    application: 'OIDC Demo',
    description: 'Demonstrating secure GitHub Actions to Azure deployment using OpenID Connect',
    features: [
      'OIDC Authentication',
      'Zero Secrets Deployment',
      'Infrastructure as Code',
      'Automated CI/CD',
      'Security Best Practices'
    ],
    technologies: {
      runtime: 'Node.js',
      framework: 'Express.js',
      cloud: 'Microsoft Azure',
      iac: 'Terraform',
      cicd: 'GitHub Actions'
    },
    timestamp: new Date().toISOString()
  });
});

// Error handling middleware
app.use((req, res) => {
  res.status(404).json({
    error: 'Route not found',
    message: 'The requested endpoint does not exist',
    available_endpoints: [
      'GET /',
      'GET /health',
      'GET /api/health',
      'GET /api/info'
    ]
  });
});

app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({
    error: 'Internal server error',
    message: 'Something went wrong on our end'
  });
});

// Start server only when this file is run directly
if (require.main === module) {
  app.listen(PORT, () => {
    console.log(`🚀 OIDC Demo app listening on port ${PORT}`);
    console.log(`📱 Visit: http://localhost:${PORT}`);
    console.log(`🔍 Health check: http://localhost:${PORT}/health`);
    console.log(`⚡ Environment: ${process.env.NODE_ENV || 'development'}`);
  });
}

module.exports = app;