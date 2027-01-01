import { validateEnvironment } from './environment.js';

describe('validateEnvironment', () => {
  const developmentConfig = {
    NODE_ENV: 'development',
    JWT_ACCESS_SECRET: 'a'.repeat(43),
    AUTH_HASH_SECRET: 'b'.repeat(43),
  };

  it('requires an explicit supported runtime environment', () => {
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        NODE_ENV: undefined,
      }),
    ).toThrow('NODE_ENV must be development, test, or production.');
  });

  it('rejects placeholder or reused authentication secrets', () => {
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        JWT_ACCESS_SECRET:
          'replace-with-a-random-secret-of-at-least-32-characters',
      }),
    ).toThrow('JWT_ACCESS_SECRET must be set to a random secret');

    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        AUTH_HASH_SECRET: developmentConfig.JWT_ACCESS_SECRET,
      }),
    ).toThrow('JWT_ACCESS_SECRET and AUTH_HASH_SECRET must be different.');
  });

  it('requires SMTP configuration in production', () => {
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        NODE_ENV: 'production',
        FIREBASE_SERVICE_ACCOUNT_JSON: JSON.stringify({
          project_id: 'safarbag-test',
          client_email: 'firebase-admin@safarbag-test.iam.gserviceaccount.com',
          private_key: 'test',
        }),
      }),
    ).toThrow('SMTP_HOST is required in production.');
  });

  it('requires a valid Firebase service account in production', () => {
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        NODE_ENV: 'production',
      }),
    ).toThrow('FIREBASE_SERVICE_ACCOUNT_JSON is required in production.');

    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        FIREBASE_SERVICE_ACCOUNT_JSON: '{"project_id":"safarbag-test"}',
      }),
    ).toThrow(
      'FIREBASE_SERVICE_ACCOUNT_JSON must be a Firebase service account.',
    );
  });

  it('requires the exact trusted HTTPS proxy IP in production', () => {
    const productionConfig = {
      ...developmentConfig,
      NODE_ENV: 'production',
      SMTP_HOST: 'smtp.example.com',
      SMTP_USER: 'safarbag',
      SMTP_PASSWORD: 'smtp-password',
      SMTP_FROM: 'SafarBag <noreply@example.com>',
      SMTP_PORT: '587',
      SMTP_SECURE: 'false',
      FIREBASE_SERVICE_ACCOUNT_JSON: JSON.stringify({
        project_id: 'safarbag-test',
        client_email: 'firebase-admin@safarbag-test.iam.gserviceaccount.com',
        private_key: 'test',
      }),
    };
    expect(() => validateEnvironment(productionConfig)).toThrow(
      'TRUSTED_PROXY_IP must be the exact IP address of the HTTPS proxy in production.',
    );
    expect(() =>
      validateEnvironment({
        ...productionConfig,
        TRUSTED_PROXY_IP: '172.30.0.0/24',
      }),
    ).toThrow(
      'TRUSTED_PROXY_IP must be the exact IP address of the HTTPS proxy in production.',
    );
    expect(
      validateEnvironment({
        ...productionConfig,
        TRUSTED_PROXY_IP: '172.30.0.2',
      }).TRUSTED_PROXY_IP,
    ).toBe('172.30.0.2');
  });

  it('validates the configurable booking fee rate', () => {
    expect(
      validateEnvironment({
        ...developmentConfig,
        BOOKING_FEE_RATE_BASIS_POINTS: '1500',
      }).BOOKING_FEE_RATE_BASIS_POINTS,
    ).toBe('1500');
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        BOOKING_FEE_RATE_BASIS_POINTS: '10001',
      }),
    ).toThrow(
      'BOOKING_FEE_RATE_BASIS_POINTS must be an integer between 0 and 10000.',
    );
  });

  it('rejects Stripe live keys and incomplete or invalid test configuration', () => {
    const stripeConfig = {
      STRIPE_SECRET_KEY: 'sk_test_example',
      STRIPE_PUBLISHABLE_KEY: 'pk_test_example',
      STRIPE_WEBHOOK_SECRET: 'whsec_example',
      STRIPE_PLATFORM_COUNTRY: 'FR',
      STRIPE_CONNECT_ACCOUNT_COUNTRIES: 'FR,MA',
    };

    expect(
      validateEnvironment({ ...developmentConfig, ...stripeConfig }),
    ).toMatchObject(stripeConfig);
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        ...stripeConfig,
        STRIPE_SECRET_KEY: 'sk_live_example',
      }),
    ).toThrow('test-mode key');
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        STRIPE_SECRET_KEY: 'sk_test_example',
      }),
    ).toThrow('STRIPE_PUBLISHABLE_KEY is required');
    expect(() =>
      validateEnvironment({
        ...developmentConfig,
        ...stripeConfig,
        STRIPE_CONNECT_ACCOUNT_COUNTRIES: 'FR,FR',
      }),
    ).toThrow('STRIPE_CONNECT_ACCOUNT_COUNTRIES must be');
  });
});
