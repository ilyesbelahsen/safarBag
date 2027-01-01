import { IsString, Matches } from 'class-validator';

export class CreateConnectPayoutAccountDto {
  @IsString()
  @Matches(/^[A-Z]{2}$/)
  country!: string;
}
