import { LuggageType } from '@prisma/client';
import { Transform, Type } from 'class-transformer';
import {
  IsDateString,
  IsBoolean,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Length,
  Matches,
  Max,
  Min,
} from 'class-validator';

export class CreateTripDto {
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  originCityId!: number;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  destinationCityId!: number;

  @IsDateString({ strict: true, strictSeparator: true })
  @Matches(
    /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/,
  )
  departureAt!: string;

  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)
  departureLocalAt?: string;

  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)
  arrivalLocalAt?: string;

  @Transform(({ value }) =>
    typeof value === 'string'
      ? value.trim().replace(/[\s-]/g, '').toUpperCase()
      : value,
  )
  @IsString()
  @Length(3, 8)
  @Matches(/^[A-Z0-9]{2,3}\d{1,4}[A-Z]?$/)
  flightNumber!: string;

  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  totalGrams!: number;

  @IsEnum(LuggageType)
  luggageType!: LuggageType;

  @IsInt()
  @Min(0)
  @Max(2_147_483_647)
  pricePerKgCents!: number;

  @IsOptional()
  @IsBoolean()
  instantBooking = false;
}
