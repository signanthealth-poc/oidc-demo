const request = require('supertest');
const app = require('./app');

describe('OIDC Demo App', () => {
  test('GET / should return success page', async () => {
    const response = await request(app).get('/');
    expect(response.status).toBe(200);
    expect(response.text).toContain('OIDC Demo Application');
    expect(response.text).toContain('DEPLOYMENT SUCCESSFUL');
  });

  test('GET /health should return health status', async () => {
    const response = await request(app).get('/health');
    expect(response.status).toBe(200);
    expect(response.body).toHaveProperty('status', 'healthy');
    expect(response.body).toHaveProperty('timestamp');
    expect(response.body).toHaveProperty('uptime');
  });

  test('GET /api/health should return API health', async () => {
    const response = await request(app).get('/api/health');
    expect(response.status).toBe(200);
    expect(response.body).toHaveProperty('status', 'OK');
    expect(response.body).toHaveProperty('message');
    expect(response.body.details).toHaveProperty('authentication_method', 'OIDC (OpenID Connect)');
  });

  test('GET /api/info should return application info', async () => {
    const response = await request(app).get('/api/info');
    expect(response.status).toBe(200);
    expect(response.body).toHaveProperty('application', 'OIDC Demo');
    expect(response.body).toHaveProperty('features');
    expect(response.body.features).toContain('OIDC Authentication');
    expect(response.body.technologies).toHaveProperty('cloud', 'Microsoft Azure');
  });

  test('GET /nonexistent should return 404', async () => {
    const response = await request(app).get('/nonexistent');
    expect(response.status).toBe(404);
    expect(response.body).toHaveProperty('error', 'Route not found');
    expect(response.body).toHaveProperty('available_endpoints');
  });
});