import { Transform } from 'class-transformer';
import { IsString, Length, Matches } from 'class-validator';

export class ConfirmDeliveryDto {
  @IsString()
  @Matches(/^\d{6}$/)
  code!: string;
}

export class OpenBookingDisputeDto {
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 1000)
  reason!: string;
}

export class RefuseBookingAtInspectionDto {
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 1000)
  reason!: string;
}
