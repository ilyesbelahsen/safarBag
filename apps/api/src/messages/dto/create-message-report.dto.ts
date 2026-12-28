import { MessageReportReason } from '@prisma/client';
import { Type } from 'class-transformer';
import {
  IsEnum,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
} from 'class-validator';

export class CreateMessageReportDto {
  @IsEnum(MessageReportReason)
  reason!: MessageReportReason;

  @IsOptional()
  @IsUUID()
  messageId?: string;

  @IsOptional()
  @Type(() => String)
  @IsString()
  @MaxLength(500)
  comment?: string;
}
