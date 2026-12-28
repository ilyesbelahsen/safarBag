import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EmailOtpPurpose } from '@prisma/client';
import nodemailer from 'nodemailer';
import { OtpEmailService } from './otp-email.service.js';

describe('OtpEmailService', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('prints the one-time code only in development', async () => {
    const log = vi.spyOn(Logger.prototype, 'log').mockImplementation(() => {});
    const service = new OtpEmailService(
      new ConfigService({ NODE_ENV: 'development' }),
    );

    await service.sendVerificationCode(
      'person@example.com',
      '012345',
      EmailOtpPurpose.REGISTRATION,
    );

    expect(log).toHaveBeenCalledWith(
      'Development-only registration code for person@example.com: 012345',
    );
  });

  it('does not log one-time codes in test environments', async () => {
    const log = vi.spyOn(Logger.prototype, 'log').mockImplementation(() => {});
    const service = new OtpEmailService(
      new ConfigService({ NODE_ENV: 'test' }),
    );

    await expect(
      service.sendVerificationCode(
        'person@example.com',
        '012345',
        EmailOtpPurpose.PASSWORD_RESET,
      ),
    ).rejects.toThrow('E-mail delivery is not configured');
    expect(log).not.toHaveBeenCalled();
  });

  it('sends the purpose-specific code over SMTP without logging it', async () => {
    const log = vi.spyOn(Logger.prototype, 'log').mockImplementation(() => {});
    const transport = nodemailer.createTransport({
      streamTransport: true,
      buffer: true,
    });
    const sendMail = vi.spyOn(transport, 'sendMail');
    const createTransport = vi
      .spyOn(nodemailer, 'createTransport')
      .mockReturnValue(transport);
    const service = new OtpEmailService(
      new ConfigService({
        NODE_ENV: 'production',
        SMTP_HOST: 'smtp.example.com',
        SMTP_PORT: '587',
        SMTP_SECURE: 'false',
        SMTP_USER: 'smtp-user',
        SMTP_PASSWORD: 'smtp-password',
        SMTP_FROM: 'no-reply@example.com',
      }),
    );

    await service.sendVerificationCode(
      'person@example.com',
      '012345',
      EmailOtpPurpose.PASSWORD_RESET,
    );

    expect(createTransport).toHaveBeenCalledWith({
      host: 'smtp.example.com',
      port: 587,
      secure: false,
      requireTLS: true,
      auth: { user: 'smtp-user', pass: 'smtp-password' },
    });
    expect(sendMail).toHaveBeenCalledWith({
      from: 'no-reply@example.com',
      to: 'person@example.com',
      subject: 'Réinitialisez votre mot de passe SafarBag',
      text: 'Votre code de réinitialisation SafarBag est 012345. Il expire dans 10 minutes. Si vous n’avez pas demandé ce code, ignorez ce message.',
    });
    expect(log).not.toHaveBeenCalled();
  });
});
