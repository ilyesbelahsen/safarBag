import { IsString, Length } from 'class-validator';

export class SendMessageDto {
  @IsString()
  @Length(1, 2_000)
  content!: string;
}
