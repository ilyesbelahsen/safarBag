import { ReviewReportResolution } from '@prisma/client';
import { IsEnum, IsString, MaxLength, MinLength } from 'class-validator';

export class AdminReviewReportActionDto {
  @IsEnum(ReviewReportResolution)
  resolution!: ReviewReportResolution;

  @IsString()
  @MinLength(3)
  @MaxLength(1_000)
  note!: string;
}
