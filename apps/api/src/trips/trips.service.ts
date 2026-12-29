import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  InternalServerErrorException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  BookingStatus,
  LuggagePricingMode,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateTripDto } from './dto/create-trip.dto.js';
import { localDateTimeInTimeZoneToUtc } from './local-date-time.js';
import { MyTripsQueryDto } from './dto/my-trips-query.dto.js';
import { SearchTripsDto } from './dto/search-trips.dto.js';
import { TripOptionQuoteDto } from './dto/trip-price-query.dto.js';
import {
  bookingFeeRateBasisPoints,
  calculateBookingAmounts,
  calculateFixedBookingAmounts,
} from '../config/booking-pricing.js';

const PUBLIC_TRIP_SELECT = {
  id: true,
  originCity: true,
  destinationCity: true,
  originCityId: true,
  destinationCityId: true,
  departureAt: true,
  departureLocalAt: true,
  arrivalLocalAt: true,
  totalGrams: true,
  remainingGrams: true,
  luggageType: true,
  pricePerKgCents: true,
  luggageOptions: {
    select: {
      id: true,
      luggageType: true,
      pricingMode: true,
      maxGrams: true,
      totalGrams: true,
      remainingGrams: true,
      pricePerBagCents: true,
      pricePerKgCents: true,
      isBooked: true,
    },
    orderBy: { luggageType: 'asc' },
  },
  instantBooking: true,
  status: true,
  traveler: {
    select: {
      id: true,
      firstName: true,
      name: true,
      description: true,
      identityStatus: true,
      photoContentType: true,
      deletedAt: true,
    },
  },
} satisfies Prisma.TripSelect;

const ACCEPTED_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
  BookingStatus.PICKED_UP,
  BookingStatus.DELIVERED,
  BookingStatus.TRANSFERRED,
  BookingStatus.CLOSED,
  BookingStatus.DISPUTED,
];

@Injectable()
export class TripsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {}

  async create(travelerId: string, input: CreateTripDto) {
    if (input.originCityId === input.destinationCityId) {
      throw new BadRequestException(
        'Origin and destination cities must be different.',
      );
    }

    return this.prisma.$transaction(async (transaction) => {
      const activeTraveler = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id FROM users
        WHERE id = ${travelerId}::uuid AND deleted_at IS NULL
        FOR SHARE
      `;
      if (activeTraveler.length !== 1) {
        throw new ForbiddenException('The traveler account is unavailable.');
      }

      const traveler = await transaction.user.findUnique({
        where: { id: travelerId },
        select: { identityStatus: true },
      });
      if (
        !traveler ||
        traveler.identityStatus !== UserIdentityStatus.VERIFIED
      ) {
        throw new ForbiddenException(
          'Identity verification is required to publish a trip.',
        );
      }

      const cityIds = new Set([input.originCityId, input.destinationCityId]);
      const cities = await transaction.city.findMany({
        where: { id: { in: [...cityIds] } },
        select: { id: true, name: true, timeZoneId: true },
      });
      const citiesById = new Map(cities.map((city) => [city.id, city]));
      const originCity = citiesById.get(input.originCityId);
      const destinationCity = citiesById.get(input.destinationCityId);
      if (!originCity || !destinationCity) {
        throw new BadRequestException('The selected city does not exist.');
      }

      let departureAt: Date;
      try {
        departureAt = localDateTimeInTimeZoneToUtc(
          input.departureLocalAt,
          originCity.timeZoneId,
        );
      } catch (error) {
        if (!(error instanceof RangeError)) throw error;
        throw new BadRequestException(
          'The departure local time is invalid for the origin city.',
        );
      }
      const departureLocalAt = input.departureLocalAt;
      let arrivalAt: Date;
      try {
        arrivalAt = localDateTimeInTimeZoneToUtc(
          input.arrivalLocalAt,
          destinationCity.timeZoneId,
        );
      } catch (error) {
        if (!(error instanceof RangeError)) throw error;
        throw new BadRequestException(
          'The arrival local time is invalid for the destination city.',
        );
      }
      if (arrivalAt.getTime() <= departureAt.getTime()) {
        throw new BadRequestException(
          'The arrival local time must follow the departure.',
        );
      }
      if (departureAt.getTime() <= Date.now()) {
        throw new BadRequestException('departureAt must be in the future.');
      }

      this.validateLuggageOptions(input.luggageOptions);
      const firstOption = input.luggageOptions[0];
      const legacyCapacity =
        firstOption.pricingMode === LuggagePricingMode.FULL
          ? firstOption.maxGrams!
          : firstOption.totalGrams!;

      return transaction.trip.create({
        data: {
          travelerId,
          originCity: originCity.name,
          destinationCity: destinationCity.name,
          originCityId: originCity.id,
          destinationCityId: destinationCity.id,
          departureAt,
          departureLocalAt,
          arrivalLocalAt: input.arrivalLocalAt,
          flightNumber: input.flightNumber,
          totalGrams: legacyCapacity,
          remainingGrams: legacyCapacity,
          luggageType: firstOption.luggageType,
          pricePerKgCents: firstOption.pricePerKgCents ?? 0,
          luggageOptions: {
            create: input.luggageOptions.map((option) =>
              option.pricingMode === LuggagePricingMode.FULL
                ? {
                    luggageType: option.luggageType,
                    pricingMode: option.pricingMode,
                    maxGrams: option.maxGrams,
                    pricePerBagCents: option.pricePerBagCents,
                  }
                : {
                    luggageType: option.luggageType,
                    pricingMode: option.pricingMode,
                    totalGrams: option.totalGrams,
                    remainingGrams: option.totalGrams,
                    pricePerKgCents: option.pricePerKgCents,
                  },
            ),
          },
          instantBooking: input.instantBooking ?? false,
          status: TripStatus.PUBLISHED,
        },
        include: { luggageOptions: { orderBy: { luggageType: 'asc' } } },
      });
    });
  }

  async search(input: SearchTripsDto) {
    const cityIds = new Set([input.originCityId, input.destinationCityId]);
    const cityCount = await this.prisma.city.count({
      where: { id: { in: [...cityIds] } },
    });
    if (cityCount !== cityIds.size) {
      throw new BadRequestException('The selected city does not exist.');
    }

    const now = new Date();
    const where: Prisma.TripWhereInput = {
      status: TripStatus.PUBLISHED,
      originCityId: input.originCityId,
      destinationCityId: input.destinationCityId,
      luggageOptions: {
        some: {
          OR: input.grams
            ? [
                {
                  pricingMode: LuggagePricingMode.FULL,
                  isBooked: false,
                  maxGrams: { gte: input.grams },
                },
                {
                  pricingMode: LuggagePricingMode.PER_KILO,
                  remainingGrams: { gte: input.grams },
                },
              ]
            : [
                { pricingMode: LuggagePricingMode.FULL, isBooked: false },
                {
                  pricingMode: LuggagePricingMode.PER_KILO,
                  remainingGrams: { gt: 0 },
                },
              ],
        },
      },
      AND: input.date
        ? [
            {
              departureLocalAt: { startsWith: input.date },
              departureAt: { gte: now },
            },
          ]
        : [{ departureAt: { gte: now } }],
    };
    const skip = (input.page - 1) * input.limit;

    const [total, data] = await this.prisma.$transaction([
      this.prisma.trip.count({ where }),
      this.prisma.trip.findMany({
        where,
        select: PUBLIC_TRIP_SELECT,
        orderBy: [{ departureAt: 'asc' }, { id: 'asc' }],
        skip,
        take: input.limit,
      }),
    ]);

    return {
      data: data.map((trip) => this.toPublicTrip(trip, input.grams)),
      pagination: {
        page: input.page,
        limit: input.limit,
        total,
        totalPages: Math.ceil(total / input.limit),
      },
    };
  }

  async getPublicById(id: string, grams?: number) {
    const trip = await this.prisma.trip.findFirst({
      where: { id, status: TripStatus.PUBLISHED },
      select: PUBLIC_TRIP_SELECT,
    });

    if (!trip) {
      throw new NotFoundException('Trip not found.');
    }

    return this.toPublicTrip(trip, grams);
  }

  async quoteOption(id: string, input: TripOptionQuoteDto) {
    const trip = await this.prisma.trip.findFirst({
      where: { id, status: TripStatus.PUBLISHED },
      select: {
        luggageOptions: {
          where: { id: input.luggageOptionId },
          select: {
            id: true,
            pricingMode: true,
            maxGrams: true,
            remainingGrams: true,
            pricePerBagCents: true,
            pricePerKgCents: true,
            isBooked: true,
          },
        },
      },
    });
    const option = trip?.luggageOptions[0];
    if (!option || !this.isOptionAvailableForWeight(option, input.grams)) {
      throw new ConflictException('The luggage option is unavailable.');
    }
    return {
      luggageOptionId: option.id,
      amountCents: this.optionAmountCents(
        option,
        input.grams,
        bookingFeeRateBasisPoints(this.config),
      ),
    };
  }

  async getPublicTraveler(id: string) {
    const traveler = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
      select: {
        id: true,
        firstName: true,
        name: true,
        description: true,
        identityStatus: true,
        photoContentType: true,
      },
    });
    if (!traveler) {
      throw new NotFoundException('Traveler not found.');
    }
    return this.toPublicTraveler(traveler);
  }

  async getPublicTravelerPhoto(
    id: string,
  ): Promise<{ bytes: Uint8Array; contentType: string }> {
    const traveler = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
      select: { profilePhoto: true, photoContentType: true },
    });
    if (!traveler?.profilePhoto || !traveler.photoContentType) {
      throw new NotFoundException('Traveler photo not found.');
    }
    return {
      bytes: traveler.profilePhoto,
      contentType: traveler.photoContentType,
    };
  }

  private toPublicTrip(
    trip: Prisma.TripGetPayload<{ select: typeof PUBLIC_TRIP_SELECT }>,
    grams?: number,
  ) {
    const { traveler, ...publicTrip } = trip;
    const feeRate = bookingFeeRateBasisPoints(this.config);
    const availableOptions = trip.luggageOptions.filter((option) =>
      this.isOptionAvailable(option),
    );
    const startingPrice = this.lowestOptionPrice(
      availableOptions,
      1_000,
      feeRate,
    );
    const compatibleOptions =
      grams === undefined
        ? []
        : availableOptions.filter((option) =>
            this.isOptionAvailableForWeight(option, grams),
          );
    const searchPrice =
      grams === undefined
        ? null
        : this.lowestOptionPrice(compatibleOptions, grams, feeRate);
    return {
      ...publicTrip,
      luggageOptions: availableOptions,
      startingPriceCents: startingPrice?.amountCents ?? null,
      startingPriceOptionId: startingPrice?.optionId ?? null,
      searchPriceCents: searchPrice?.amountCents ?? null,
      searchPriceOptionId: searchPrice?.optionId ?? null,
      bookingFeeRateBasisPoints: feeRate,
      traveler: this.toPublicTraveler(traveler),
    };
  }

  private validateLuggageOptions(
    options: CreateTripDto['luggageOptions'],
  ): void {
    if (!Array.isArray(options) || options.length === 0 || options.length > 3) {
      throw new BadRequestException(
        'At least one luggage option must be provided.',
      );
    }
    if (
      new Set(options.map((option) => option.luggageType)).size !==
      options.length
    ) {
      throw new BadRequestException(
        'Only one option per luggage type can be published.',
      );
    }
    for (const option of options) {
      const validFull =
        option.pricingMode === LuggagePricingMode.FULL &&
        Number.isSafeInteger(option.maxGrams) &&
        option.maxGrams! > 0 &&
        option.maxGrams! <= 2_147_483_647 &&
        Number.isSafeInteger(option.pricePerBagCents) &&
        option.pricePerBagCents! >= 0 &&
        option.totalGrams === undefined &&
        option.pricePerKgCents === undefined;
      const validPerKilo =
        option.pricingMode === LuggagePricingMode.PER_KILO &&
        Number.isSafeInteger(option.totalGrams) &&
        option.totalGrams! > 0 &&
        option.totalGrams! <= 2_147_483_647 &&
        Number.isSafeInteger(option.pricePerKgCents) &&
        option.pricePerKgCents! >= 0 &&
        option.maxGrams === undefined &&
        option.pricePerBagCents === undefined;
      if (!validFull && !validPerKilo) {
        throw new BadRequestException(
          'The luggage option fields do not match its pricing mode.',
        );
      }
    }
  }

  private isOptionAvailable(option: {
    pricingMode: LuggagePricingMode;
    isBooked: boolean;
    remainingGrams: number | null;
  }): boolean {
    return option.pricingMode === LuggagePricingMode.FULL
      ? !option.isBooked
      : (option.remainingGrams ?? 0) > 0;
  }

  private isOptionAvailableForWeight(
    option: {
      pricingMode: LuggagePricingMode;
      maxGrams: number | null;
      remainingGrams: number | null;
      isBooked: boolean;
    },
    grams: number,
  ): boolean {
    return option.pricingMode === LuggagePricingMode.FULL
      ? !option.isBooked && (option.maxGrams ?? 0) >= grams
      : (option.remainingGrams ?? 0) >= grams;
  }

  private optionAmountCents(
    option: {
      pricingMode: LuggagePricingMode;
      pricePerBagCents: number | null;
      pricePerKgCents: number | null;
    },
    grams: number,
    feeRateBasisPoints: number,
  ): number {
    return option.pricingMode === LuggagePricingMode.FULL
      ? calculateFixedBookingAmounts(
          option.pricePerBagCents!,
          feeRateBasisPoints,
        ).totalAmountCents
      : calculateBookingAmounts(
          option.pricePerKgCents!,
          grams,
          feeRateBasisPoints,
        ).totalAmountCents;
  }

  private lowestOptionPrice(
    options: Prisma.TripGetPayload<{
      select: typeof PUBLIC_TRIP_SELECT;
    }>['luggageOptions'],
    grams: number,
    feeRateBasisPoints: number,
  ): { optionId: string; amountCents: number } | null {
    let lowest: { optionId: string; amountCents: number } | null = null;
    for (const option of options) {
      if (!this.isOptionAvailableForWeight(option, grams)) continue;
      const amountCents = this.optionAmountCents(
        option,
        grams,
        feeRateBasisPoints,
      );
      if (lowest === null || amountCents < lowest.amountCents) {
        lowest = { optionId: option.id, amountCents };
      }
    }
    return lowest;
  }

  private toPublicTraveler(traveler: {
    id: string;
    firstName: string | null;
    name: string | null;
    description: string | null;
    identityStatus: UserIdentityStatus;
    photoContentType: string | null;
    deletedAt?: Date | null;
  }) {
    const firstName =
      traveler.firstName?.trim() ||
      traveler.name?.trim().split(/\s+/)[0] ||
      null;
    const active = traveler.deletedAt == null;
    return {
      id: traveler.id,
      firstName: active ? firstName : null,
      description: active ? traveler.description : null,
      identityVerified:
        active && traveler.identityStatus === UserIdentityStatus.VERIFIED,
      profilePhotoAvailable: active && traveler.photoContentType !== null,
      rating: null,
      reviewCount: 0,
    };
  }

  async findMyTrips(travelerId: string, query: MyTripsQueryDto) {
    const now = new Date();
    const eligibleTripStatuses = [
      TripStatus.PUBLISHED,
      TripStatus.PAUSED,
      TripStatus.COMPLETED,
    ];
    const where: Prisma.TripWhereInput = {
      travelerId,
      ...(query.filter === 'CANCELLED'
        ? { status: TripStatus.CANCELLED }
        : {
            status: { in: eligibleTripStatuses },
            departureAt: query.filter === 'PAST' ? { lt: now } : { gte: now },
          }),
    };
    const [data, totalTrips, earnings] = await Promise.all([
      this.prisma.trip.findMany({
        where,
        include: {
          luggageOptions: { orderBy: { luggageType: 'asc' } },
        },
        orderBy: [
          { departureAt: query.filter === 'UPCOMING' ? 'asc' : 'desc' },
          { id: 'asc' },
        ],
      }),
      this.prisma.trip.count({ where: { travelerId } }),
      this.prisma.$queryRaw<Array<{ total: bigint }>>`
        SELECT COALESCE(SUM(COALESCE(
          booking.transport_amount_cents,
          ROUND(
            booking.grams::numeric * trip.price_per_kg_cents::numeric / 1000
          )
        )), 0)::bigint AS total
        FROM bookings AS booking
        INNER JOIN trips AS trip ON trip.id = booking.trip_id
        WHERE trip.traveler_id = ${travelerId}::uuid
          AND trip.departure_at < ${now}
          AND trip.status IN (
            'PUBLISHED'::"TripStatus",
            'PAUSED'::"TripStatus",
            'COMPLETED'::"TripStatus"
          )
          AND booking.status IN (
            'ACCEPTED'::"BookingStatus",
            'PAID'::"BookingStatus",
            'PICKED_UP'::"BookingStatus",
            'DELIVERED'::"BookingStatus",
            'TRANSFERRED'::"BookingStatus",
            'CLOSED'::"BookingStatus",
            'DISPUTED'::"BookingStatus"
          )
      `,
    ]);
    const estimatedEarningsCents = Number(earnings[0]?.total ?? 0n);
    if (!Number.isSafeInteger(estimatedEarningsCents)) {
      throw new InternalServerErrorException(
        'Estimated earnings exceed the supported range.',
      );
    }

    return {
      data,
      summary: { estimatedEarningsCents, totalTrips },
    };
  }

  async cancel(id: string, travelerId: string) {
    return this.prisma.$transaction(
      async (transaction) => {
        const trip = await transaction.trip.findUnique({
          where: { id },
          select: { id: true, travelerId: true },
        });

        if (!trip) {
          throw new NotFoundException('Trip not found.');
        }
        if (trip.travelerId !== travelerId) {
          throw new ForbiddenException(
            'Only the trip owner can cancel this trip.',
          );
        }

        await transaction.$queryRaw<Array<{ id: string }>>`
          SELECT id
          FROM trips
          WHERE id = ${id}::uuid
          FOR UPDATE
        `;

        const current = await transaction.trip.findUnique({
          where: { id },
          select: { status: true },
        });

        if (!current || current.status !== TripStatus.PUBLISHED) {
          throw new ConflictException(
            'Only a published trip can be cancelled.',
          );
        }

        const acceptedBookings = await transaction.booking.count({
          where: {
            tripId: id,
            status: { in: ACCEPTED_BOOKING_STATUSES },
          },
        });

        if (acceptedBookings > 0) {
          throw new ConflictException(
            'A trip with an accepted booking cannot be cancelled.',
          );
        }

        const cancelled = await transaction.trip.updateMany({
          where: { id, travelerId, status: TripStatus.PUBLISHED },
          data: { status: TripStatus.CANCELLED },
        });

        if (cancelled.count !== 1) {
          throw new ConflictException('The trip can no longer be cancelled.');
        }

        await transaction.booking.updateMany({
          where: { tripId: id, status: BookingStatus.REQUESTED },
          data: {
            status: BookingStatus.CANCELLED,
            senderViewedAt: null,
          },
        });

        return transaction.trip.findUniqueOrThrow({ where: { id } });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }
}
