import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { DeliveryCodeEmailService } from './delivery-code-email.service.js';

describe('DeliveryCodeEmailService', () => {
  it('logs and accepts the delivery code in development without SMTP', async () => {
    const warn = vi
      .spyOn(Logger.prototype, 'warn')
      .mockImplementation(() => {});
    const service = new DeliveryCodeEmailService(
      new ConfigService({ NODE_ENV: 'development' }),
    );

    await expect(
      service.sendDeliveryCode('recipient@example.com', '123456'),
    ).resolves.toBeUndefined();
    expect(warn).toHaveBeenCalledWith('Development delivery code: 123456');

    warn.mockRestore();
  });

  it('still requires SMTP outside development', async () => {
    const service = new DeliveryCodeEmailService(
      new ConfigService({ NODE_ENV: 'production' }),
    );

    await expect(
      service.sendDeliveryCode('recipient@example.com', '123456'),
    ).rejects.toThrow(ServiceUnavailableException);
  });
});
