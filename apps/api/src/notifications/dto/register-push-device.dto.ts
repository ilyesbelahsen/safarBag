import { IsIn, IsString, Length } from 'class-validator';

export class RegisterPushDeviceDto {
  @IsString()
  @Length(1, 4096)
  token!: string;

  @IsIn(['ios', 'android'])
  platform!: 'ios' | 'android';

  @IsIn(['fr', 'ar', 'en'])
  locale!: 'fr' | 'ar' | 'en';
}
