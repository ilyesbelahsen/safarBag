import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  ValidateNested,
} from 'class-validator';
import {
  LuggageSelectionDto,
  parseLuggageSelections,
} from './luggage-selection.dto.js';

export class QuoteLuggageDto {
  @Transform(({ value }) => parseLuggageSelections(value))
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(3)
  @ValidateNested({ each: true })
  @Type(() => LuggageSelectionDto)
  lines!: LuggageSelectionDto[];
}
