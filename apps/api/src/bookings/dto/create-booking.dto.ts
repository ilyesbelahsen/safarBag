import {
  LuggagePricingMode,
  LuggageType,
  ParcelCategory,
} from '@prisma/client';
import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsEmail,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  Max,
  Min,
  ValidateIf,
  ValidateNested,
} from 'class-validator';

export class DeclaredParcelItemDto {
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 500)
  description!: string;

  @IsEnum(ParcelCategory)
  category!: ParcelCategory;

  @IsInt()
  @Min(0)
  @Max(30_000)
  declaredValueCents!: number;
}

export class BookingRecipientDto {
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 120)
  name!: string;

  @Transform(({ value }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail()
  @Length(1, 254)
  email!: string;

  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @Matches(/^\+[1-9]\d{7,14}$/)
  phone?: string;
}

export class CreateBookingLuggageLineDto {
  @IsUUID('4')
  luggageOptionId!: string;

  @IsEnum(LuggageType)
  luggageType!: LuggageType;

  @IsEnum(LuggagePricingMode)
  pricingMode!: LuggagePricingMode;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  grams?: number;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(20)
  @ValidateNested({ each: true })
  @Type(() => DeclaredParcelItemDto)
  items!: DeclaredParcelItemDto[];
}

export class CreateBookingDto {
  @IsUUID('4')
  @IsOptional()
  tripId!: string;

  @IsOptional()
  @IsUUID('4')
  @ValidateIf((booking) => booking.luggageLines === undefined)
  luggageOptionId!: string;

  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 2_000)
  message?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  @ValidateIf((booking) => booking.luggageLines === undefined)
  grams!: number;

  @IsOptional()
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(20)
  @ValidateNested({ each: true })
  @Type(() => DeclaredParcelItemDto)
  @ValidateIf((booking) => booking.luggageLines === undefined)
  items!: DeclaredParcelItemDto[];

  @IsOptional()
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(3)
  @ValidateNested({ each: true })
  @Type(() => CreateBookingLuggageLineDto)
  luggageLines?: CreateBookingLuggageLineDto[];

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(2_147_483_647)
  expectedTotalAmountCents?: number;

  @ValidateNested()
  @Type(() => BookingRecipientDto)
  recipient!: BookingRecipientDto;
}
