import { IsString, Length } from 'class-validator';

export class RemovePushDeviceDto {
  @IsString()
  @Length(1, 4096)
  token!: string;
}
