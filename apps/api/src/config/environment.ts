import { isIP } from 'node:net';

export function validateEnvironment(
  config: Record<string, unknown>,
): Record<string, unknown> {
  const environment = config.NODE_ENV;
  if (
    typeof environment !== 'string' ||
    !['development', 'test', 'production'].includes(environment)
  ) {
    throw new Error('NODE_ENV must be development, test, or production.');
  }

  for (const key of ['JWT_ACCESS_SECRET', 'AUTH_HASH_SECRET']) {
    const value = config[key];
    if (
      typeof value !== 'string' ||
      Buffer.byteLength(value, 'utf8') < 32 ||
      value.startsWith('replace-')
    ) {
      throw new Error(
        `${key} must be set to a random secret of at least 32 characters.`,
      );
    }
  }

  if (config.JWT_ACCESS_SECRET === config.AUTH_HASH_SECRET) {
    throw new Error(
      'JWT_ACCESS_SECRET and AUTH_HASH_SECRET must be different.',
    );
  }

  const firebaseServiceAccount = config.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (
    config.NODE_ENV === 'production' &&
    (typeof firebaseServiceAccount !== 'string' ||
      firebaseServiceAccount.trim() === '')
  ) {
    throw new Error(
      'FIREBASE_SERVICE_ACCOUNT_JSON is required in production.',
    );
  }
  if (typeof firebaseServiceAccount === 'string' && firebaseServiceAccount) {
    let account: unknown;
    try {
      account = JSON.parse(firebaseServiceAccount);
    } catch {
      throw new Error(
        'FIREBASE_SERVICE_ACCOUNT_JSON must contain valid JSON.',
      );
    }
    if (
      typeof account !== 'object' ||
      account === null ||
      !('project_id' in account) ||
      typeof account.project_id !== 'string' ||
      account.project_id.trim() === '' ||
      !('client_email' in account) ||
      typeof account.client_email !== 'string' ||
      account.client_email.trim() === '' ||
      !('private_key' in account) ||
      typeof account.private_key !== 'string' ||
      account.private_key.trim() === ''
    ) {
      throw new Error(
        'FIREBASE_SERVICE_ACCOUNT_JSON must be a Firebase service account.',
      );
    }
  }

  const bookingFeeRateBasisPoints = Number(
    config.BOOKING_FEE_RATE_BASIS_POINTS ?? 1_500,
  );
  if (
    !Number.isInteger(bookingFeeRateBasisPoints) ||
    bookingFeeRateBasisPoints < 0 ||
    bookingFeeRateBasisPoints > 10_000
  ) {
    throw new Error(
      'BOOKING_FEE_RATE_BASIS_POINTS must be an integer between 0 and 10000.',
    );
  }

  const caseRetentionDays = Number(config.PROFILE_CASE_RETENTION_DAYS ?? 365);
  if (
    !Number.isInteger(caseRetentionDays) ||
    caseRetentionDays < 1 ||
    caseRetentionDays > 3_650
  ) {
    throw new Error(
      'PROFILE_CASE_RETENTION_DAYS must be an integer between 1 and 3650.',
    );
  }

  if (config.NODE_ENV === 'production') {
    for (const key of [
      'SMTP_HOST',
      'SMTP_USER',
      'SMTP_PASSWORD',
      'SMTP_FROM',
    ]) {
      if (typeof config[key] !== 'string' || config[key].trim() === '') {
        throw new Error(`${key} is required in production.`);
      }
    }

    const smtpPort = Number(config.SMTP_PORT);
    if (!Number.isInteger(smtpPort) || smtpPort < 1 || smtpPort > 65_535) {
      throw new Error('SMTP_PORT must be an integer between 1 and 65535.');
    }

    if (!['true', 'false'].includes(String(config.SMTP_SECURE))) {
      throw new Error(
        'SMTP_SECURE must be either true or false in production.',
      );
    }

    if (
      typeof config.TRUSTED_PROXY_IP !== 'string' ||
      isIP(config.TRUSTED_PROXY_IP) === 0
    ) {
      throw new Error(
        'TRUSTED_PROXY_IP must be the exact IP address of the HTTPS proxy in production.',
      );
    }
  }

  return config;
}
