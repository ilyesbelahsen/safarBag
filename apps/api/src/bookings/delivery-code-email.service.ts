import {
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import nodemailer, { type Transporter } from 'nodemailer';

@Injectable()
export class DeliveryCodeEmailService {
  private readonly logger = new Logger(DeliveryCodeEmailService.name);
  private readonly transporter: Transporter | null;
  private readonly from: string | undefined;
  private readonly logOnly: boolean;

  constructor(config: ConfigService) {
    this.logOnly = config.get<string>('NODE_ENV') === 'development';
    const host = config.get<string>('SMTP_HOST')?.trim();
    const user = config.get<string>('SMTP_USER')?.trim();
    const password = config.get<string>('SMTP_PASSWORD');
    const port = Number(config.get<string>('SMTP_PORT'));
    this.from = config.get<string>('SMTP_FROM')?.trim();

    this.transporter =
      host && user && password && Number.isInteger(port) && port > 0
        ? nodemailer.createTransport({
            host,
            port,
            secure: config.get<string>('SMTP_SECURE') === 'true',
            requireTLS: config.get<string>('SMTP_SECURE') !== 'true',
            auth: { user, pass: password },
          })
        : null;
  }

  async sendDeliveryCode(recipientEmail: string, code: string): Promise<void> {
    if (this.logOnly) {
      this.logger.warn(`Development delivery code: ${code}`);
      return;
    }

    if (!this.transporter || !this.from) {
      throw new ServiceUnavailableException(
        'Delivery-code e-mail is not configured.',
      );
    }

    try {
      await this.transporter.sendMail({
        from: this.from,
        to: recipientEmail,
        subject: 'Votre code de livraison SafarBag',
        text: `Votre code de livraison SafarBag est ${code}. Il expire dans 30 jours. Communiquez-le au voyageur uniquement après avoir vérifié le colis.`,
      });
    } catch {
      this.logger.error('Failed to deliver a SafarBag delivery code.');
      throw new ServiceUnavailableException(
        'Unable to deliver the delivery code. Please try again later.',
      );
    }
  }
}
