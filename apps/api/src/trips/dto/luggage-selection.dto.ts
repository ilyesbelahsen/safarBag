import { LuggagePricingMode, LuggageType } from '@prisma/client';
import { plainToInstance, Type } from 'class-transformer';
import { IsEnum, IsInt, Max, Min, ValidateIf } from 'class-validator';

export class LuggageSelectionDto {
  @IsEnum(LuggageType)
  luggageType!: LuggageType;

  @IsEnum(LuggagePricingMode)
  pricingMode!: LuggagePricingMode;

  @ValidateIf((selection) => selection.pricingMode === LuggagePricingMode.PER_KILO)
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2_147_483_647)
  grams?: number;
}

export function parseLuggageSelections(value: unknown): unknown {
  let parsed = value;
  if (typeof value === 'string') {
    try {
      parsed = JSON.parse(value) as unknown;
    } catch {
      return value;
    }
  }
  if (!Array.isArray(parsed)) return parsed;
  try {
    return plainToInstance(LuggageSelectionDto, parsed);
  } catch {
    return parsed;
  }
}
