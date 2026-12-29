import { IsEnum, IsString, MaxLength, MinLength } from 'class-validator';
import { MessageReportResolution } from '@prisma/client';

export class AdminReportActionDto {
  @IsEnum(MessageReportResolution)
  resolution!: MessageReportResolution;

  @IsString()
  @MinLength(3)
  @MaxLength(1_000)
  note!: string;
}
