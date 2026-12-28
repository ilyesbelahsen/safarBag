import { Transform } from 'class-transformer';
import {
  IsDateString,
  IsEmail,
  IsEnum,
  IsString,
  Length,
  Matches,
  MaxLength,
} from 'class-validator';
import { UserSalutation } from '@prisma/client';

export class RegisterDto {
  @Transform(({ value }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail()
  @MaxLength(254)
  email!: string;

  @Matches(/^[A-Za-z0-9_-]{43}$/)
  verificationToken!: string;

  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 80)
  firstName!: string;

  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 80)
  lastName!: string;

  @IsDateString({ strict: true })
  birthDate!: string;

  @IsEnum(UserSalutation)
  salutation!: UserSalutation;

  @Length(10, 128)
  password!: string;

  @Matches(/^\+[1-9]\d{7,14}$/)
  phone!: string;
}
