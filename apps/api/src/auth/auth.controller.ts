import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Post,
  Req,
} from '@nestjs/common';
import type { Request } from 'express';
import { AuthService } from './auth.service.js';
import { RefreshTokenDto } from './dto/refresh-token.dto.js';
import { RequestEmailCodeDto } from './dto/request-email-code.dto.js';
import { VerifyEmailCodeDto } from './dto/verify-email-code.dto.js';
import { PasswordLoginDto } from './dto/password-login.dto.js';
import { RegisterDto } from './dto/register.dto.js';
import { ResetPasswordDto } from './dto/reset-password.dto.js';

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('register/email-code/request')
  @HttpCode(HttpStatus.OK)
  requestRegistrationCode(
    @Body() body: RequestEmailCodeDto,
    @Req() request: Request,
  ) {
    return this.auth.requestRegistrationCode(
      body.email,
      this.clientIp(request),
    );
  }

  @Post('register/email-code/verify')
  @HttpCode(HttpStatus.OK)
  verifyRegistrationCode(@Body() body: VerifyEmailCodeDto) {
    return this.auth.verifyRegistrationCode(body.email, body.code);
  }

  @Post('register')
  register(@Body() body: RegisterDto) {
    return this.auth.register(body);
  }

  @Post('password/login')
  @HttpCode(HttpStatus.OK)
  loginWithPassword(@Body() body: PasswordLoginDto, @Req() request: Request) {
    return this.auth.loginWithPassword(
      body.email,
      body.password,
      this.clientIp(request),
    );
  }

  @Post('password/reset/request')
  @HttpCode(HttpStatus.OK)
  requestPasswordReset(
    @Body() body: RequestEmailCodeDto,
    @Req() request: Request,
  ) {
    return this.auth.requestPasswordReset(body.email, this.clientIp(request));
  }

  @Post('password/reset')
  @HttpCode(HttpStatus.OK)
  resetPassword(@Body() body: ResetPasswordDto) {
    return this.auth.resetPassword(body);
  }

  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  refresh(@Body() body: RefreshTokenDto) {
    return this.auth.refresh(body.refreshToken);
  }

  private clientIp(request: Request): string {
    return request.ip || request.socket.remoteAddress || 'unknown';
  }
}
