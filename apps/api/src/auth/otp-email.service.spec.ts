import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import nodemailer from 'nodemailer';
import { OtpEmailService } from './otp-email.service.js';

describe('OtpEmailService', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('prints the one-time code only outside production', async () => {
    const log = vi.spyOn(Logger.prototype, 'log').mockImplementation(() => {});
    const service = new OtpEmailService(
      new ConfigService({ NODE_ENV: 'development' }),
    );

    await service.sendLoginCode('person@example.com', '012345');

    expect(log).toHaveBeenCalledWith(
      'Development-only login code for person@example.com: 012345',
    );
  });

  it('sends the code over SMTP without logging it in production', async () => {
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

    await service.sendLoginCode('person@example.com', '012345');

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
      subject: 'Votre code de connexion SafarBag',
      text: 'Votre code de connexion SafarBag est 012345. Il expire dans 10 minutes.',
    });
    expect(log).not.toHaveBeenCalled();
  });
});
