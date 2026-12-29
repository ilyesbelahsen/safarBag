import { IsEnum, IsString, MaxLength, MinLength } from 'class-validator';
import { BookingDisputeOutcome } from '@prisma/client';

export class AdminDisputeActionDto {
  @IsEnum(BookingDisputeOutcome)
  outcome!: BookingDisputeOutcome;

  @IsString()
  @MinLength(3)
  @MaxLength(1_000)
  note!: string;
}
