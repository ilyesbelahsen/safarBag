import { ParcelCategory } from '@prisma/client';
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

export class CreateBookingDto {
  @IsUUID('4')
  tripId!: string;

  @IsUUID('4')
  luggageOptionId!: string;

  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 2_000)
  message?: string;

  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  grams!: number;

  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(20)
  @ValidateNested({ each: true })
  @Type(() => DeclaredParcelItemDto)
  items!: DeclaredParcelItemDto[];

  @ValidateNested()
  @Type(() => BookingRecipientDto)
  recipient!: BookingRecipientDto;
}
