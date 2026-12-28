import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Cron } from '@nestjs/schedule';
import { PrismaService } from '../prisma/prisma.service.js';

@Injectable()
export class ProfileRetentionService {
  private readonly logger = new Logger(ProfileRetentionService.name);
  private readonly retentionDays: number;

  constructor(
    private readonly prisma: PrismaService,
    config: ConfigService,
  ) {
    this.retentionDays = Number(
      config.get<string>('PROFILE_CASE_RETENTION_DAYS', '365'),
    );
  }

  @Cron('0 3 * * *')
  async purgeResolvedCases(): Promise<{ disputes: number; reports: number }> {
    const cutoff = new Date(
      Date.now() - this.retentionDays * 24 * 60 * 60 * 1_000,
    );
    const [disputes, reports] = await this.prisma.$transaction([
      this.prisma.bookingDispute.deleteMany({
        where: { closedAt: { not: null, lt: cutoff } },
      }),
      this.prisma.messageReport.deleteMany({
        where: { handledAt: { not: null, lt: cutoff } },
      }),
    ]);
    this.logger.log(
      `Purged ${disputes.count} resolved disputes and ${reports.count} handled reports.`,
    );
    return { disputes: disputes.count, reports: reports.count };
  }
}
