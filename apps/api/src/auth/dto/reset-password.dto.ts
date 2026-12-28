import { Transform } from 'class-transformer';
import { IsEmail, Length, Matches, MaxLength } from 'class-validator';

export class ResetPasswordDto {
  @Transform(({ value }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail()
  @MaxLength(254)
  email!: string;

  @Matches(/^\d{6}$/)
  code!: string;

  @Length(10, 128)
  password!: string;
}
