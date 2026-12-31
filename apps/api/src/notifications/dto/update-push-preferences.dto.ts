import { IsBoolean } from 'class-validator';

export class UpdatePushPreferencesDto {
  @IsBoolean()
  pushMessages!: boolean;

  @IsBoolean()
  pushBookingUpdates!: boolean;
}
