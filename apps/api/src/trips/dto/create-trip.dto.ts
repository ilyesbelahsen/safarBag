import { LuggagePricingMode, LuggageType } from '@prisma/client';
import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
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
  ValidateNested,
} from 'class-validator';

export class CreateTripLuggageOptionDto {
  @IsEnum(LuggageType)
  luggageType!: LuggageType;

  @IsEnum(LuggagePricingMode)
  pricingMode!: LuggagePricingMode;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  maxGrams?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  totalGrams?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(2_147_483_647)
  pricePerBagCents?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(2_147_483_647)
  pricePerKgCents?: number;
}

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

  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)
  departureLocalAt!: string;

  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)
  arrivalLocalAt!: string;

  @Transform(({ value }) =>
    typeof value === 'string'
      ? value.trim().replace(/[\s-]/g, '').toUpperCase()
      : value,
  )
  @IsString()
  @Length(3, 8)
  @Matches(/^[A-Z0-9]{2,3}\d{1,4}[A-Z]?$/)
  flightNumber!: string;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(3)
  @ArrayUnique((option: CreateTripLuggageOptionDto) => option.luggageType)
  @ValidateNested({ each: true })
  @Type(() => CreateTripLuggageOptionDto)
  luggageOptions!: CreateTripLuggageOptionDto[];

  @IsOptional()
  @IsBoolean()
  instantBooking = false;
}
