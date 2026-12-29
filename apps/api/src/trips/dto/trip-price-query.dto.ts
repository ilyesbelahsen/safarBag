import { Transform, Type } from 'class-transformer';
import { LuggageType } from '@prisma/client';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsEnum,
  IsInt,
  IsOptional,
  IsUUID,
  Max,
  Min,
  ValidateNested,
} from 'class-validator';
import {
  LuggageSelectionDto,
  parseLuggageSelections,
} from './luggage-selection.dto.js';

export class TripPriceQueryDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  grams?: number;

  @IsOptional()
  @Transform(({ value }) =>
    typeof value === 'string' ? value.split(',').filter(Boolean) : value,
  )
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(3)
  @ArrayUnique()
  @IsEnum(LuggageType, { each: true })
  luggageTypes?: LuggageType[];

  @IsOptional()
  @Transform(({ value }) => parseLuggageSelections(value))
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(3)
  @ValidateNested({ each: true })
  @Type(() => LuggageSelectionDto)
  luggage?: LuggageSelectionDto[];
}

export class TripOptionQuoteDto {
  @IsUUID('4')
  luggageOptionId!: string;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  grams!: number;
}
