import { Transform } from 'class-transformer';
import { IsEmail, Length, MaxLength } from 'class-validator';

export class PasswordLoginDto {
  @Transform(({ value }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail()
  @MaxLength(254)
  email!: string;

  @Length(1, 128)
  password!: string;
}
