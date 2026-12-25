import {
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import nodemailer, { type Transporter } from 'nodemailer';

@Injectable()
export class OtpEmailService {
  private readonly logger = new Logger(OtpEmailService.name);
  private readonly transporter: Transporter | null;

  constructor(private readonly config: ConfigService) {
    if (this.config.get<string>('NODE_ENV') === 'production') {
      const secure = this.config.getOrThrow<string>('SMTP_SECURE') === 'true';
      this.transporter = nodemailer.createTransport({
        host: this.config.getOrThrow<string>('SMTP_HOST'),
        port: Number(this.config.getOrThrow<string>('SMTP_PORT')),
        secure,
        requireTLS: !secure,
        auth: {
          user: this.config.getOrThrow<string>('SMTP_USER'),
          pass: this.config.getOrThrow<string>('SMTP_PASSWORD'),
        },
      });
    } else {
      this.transporter = null;
    }
  }

  async sendLoginCode(email: string, code: string): Promise<void> {
    const environment = this.config.get<string>('NODE_ENV');
    if (environment === 'development' || environment === 'test') {
      this.logger.log(`Development-only login code for ${email}: ${code}`);
      return;
    }

    if (!this.transporter) {
      throw new ServiceUnavailableException(
        'E-mail delivery is not configured for this environment.',
      );
    }

    try {
      await this.transporter.sendMail({
        from: this.config.getOrThrow<string>('SMTP_FROM'),
        to: email,
        subject: 'Votre code de connexion SafarBag',
        text: `Votre code de connexion SafarBag est ${code}. Il expire dans 10 minutes.`,
      });
    } catch {
      this.logger.error('Failed to deliver a SafarBag login code.');
      throw new ServiceUnavailableException(
        'Unable to deliver the login code. Please try again later.',
      );
    }
  }
}
