import { IsIn, IsOptional } from 'class-validator';

export const MY_TRIP_FILTERS = ['UPCOMING', 'PAST', 'CANCELLED'] as const;
export type MyTripFilter = (typeof MY_TRIP_FILTERS)[number];

export class MyTripsQueryDto {
  @IsOptional()
  @IsIn(MY_TRIP_FILTERS)
  filter: MyTripFilter = 'UPCOMING';
}
