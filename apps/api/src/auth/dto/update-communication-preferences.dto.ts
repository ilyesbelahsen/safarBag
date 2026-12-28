import { IsBoolean } from 'class-validator';

export class UpdateCommunicationPreferencesDto {
  @IsBoolean()
  emailProductUpdates!: boolean;

  @IsBoolean()
  emailPromotions!: boolean;
}
