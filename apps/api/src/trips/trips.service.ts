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
  LuggageType,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  getPublicReviewSummaries,
  type PublicReviewSummary,
} from '../reviews/review-statistics.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { CreateTripDto } from './dto/create-trip.dto.js';
import { localDateTimeInTimeZoneToUtc } from './local-date-time.js';
import { MyTripsQueryDto } from './dto/my-trips-query.dto.js';
import { SearchTripsDto } from './dto/search-trips.dto.js';
import { TripOptionQuoteDto } from './dto/trip-price-query.dto.js';
import { LuggageSelectionDto } from './dto/luggage-selection.dto.js';
import { QuoteLuggageDto } from './dto/quote-luggage.dto.js';
import {
  bookingFeeRateBasisPoints,
  calculateLuggageBundleAmounts,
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

const ACTIVE_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.REQUESTED,
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
  BookingStatus.PICKED_UP,
  BookingStatus.DELIVERED,
  BookingStatus.TRANSFERRED,
  BookingStatus.CLOSED,
  BookingStatus.DISPUTED,
];

const CARRIED_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.PICKED_UP,
  BookingStatus.DELIVERED,
  BookingStatus.TRANSFERRED,
  BookingStatus.CLOSED,
  BookingStatus.DISPUTED,
];

const CANCELLABLE_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.REQUESTED,
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
];

const UNFINISHED_TRIP_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.REQUESTED,
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
  BookingStatus.PICKED_UP,
  BookingStatus.DISPUTED,
];

const EMPTY_REVIEW_SUMMARY: PublicReviewSummary = {
  rating: null,
  reviewCount: 0,
};

@Injectable()
export class TripsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly pushNotifications: PushNotificationsService,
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
        WHERE id = ${travelerId}::uuid
          AND deleted_at IS NULL AND suspended_at IS NULL
        FOR SHARE
      `;
      if (activeTraveler.length !== 1) {
        throw new ForbiddenException('The traveler account is unavailable.');
      }

      const traveler = await transaction.user.findUnique({
        where: { id: travelerId },
        select: { identityStatus: true, suspendedAt: true },
      });
      if (
        !traveler ||
        traveler.suspendedAt ||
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
    const criteriaCount = [
      input.grams !== undefined,
      input.luggageTypes !== undefined,
      input.luggage !== undefined,
    ].filter(Boolean).length;
    if (criteriaCount !== 1) {
      throw new BadRequestException('Provide one luggage search criterion.');
    }
    if (input.luggage) this.validateLuggageSelections(input.luggage);
    const cityIds = new Set([input.originCityId, input.destinationCityId]);
    const cityCount = await this.prisma.city.count({
      where: { id: { in: [...cityIds] } },
    });
    if (cityCount !== cityIds.size) {
      throw new BadRequestException('The selected city does not exist.');
    }

    const now = new Date();
    const filters: Prisma.TripWhereInput[] = input.luggage
      ? input.luggage.map((line) => ({
          luggageOptions: {
            some: this.luggageAvailabilityWhere(line),
          },
        }))
      : [];
    const where: Prisma.TripWhereInput = {
      status: TripStatus.PUBLISHED,
      traveler: { is: { deletedAt: null, suspendedAt: null } },
      originCityId: input.originCityId,
      destinationCityId: input.destinationCityId,
      ...(input.luggage
        ? {}
        : {
            luggageOptions: {
              some:
                input.grams !== undefined
                  ? {
                      OR: [
                        {
                          pricingMode: LuggagePricingMode.FULL,
                          isBooked: false,
                          maxGrams: { gte: input.grams },
                        },
                        {
                          pricingMode: LuggagePricingMode.PER_KILO,
                          remainingGrams: { gte: input.grams },
                        },
                      ],
                    }
                  : {
                      pricingMode: LuggagePricingMode.FULL,
                      luggageType: { in: input.luggageTypes },
                      isBooked: false,
                    },
            },
          }),
      AND: [
        { departureAt: { gte: now } },
        ...(input.date
          ? [{ departureLocalAt: { startsWith: input.date } }]
          : []),
        ...filters,
      ],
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
    const reviewSummaries = await getPublicReviewSummaries(
      this.prisma,
      data.map((trip) => trip.traveler.id),
    );

    return {
      data: data.map((trip) =>
        this.toPublicTrip(
          trip,
          input.grams,
          input.luggageTypes,
          input.luggage,
          reviewSummaries,
        ),
      ),
      pagination: {
        page: input.page,
        limit: input.limit,
        total,
        totalPages: Math.ceil(total / input.limit),
      },
    };
  }

  async getPublicById(
    id: string,
    grams?: number,
    luggageTypes?: LuggageType[],
    luggage?: LuggageSelectionDto[],
  ) {
    const criteriaCount = [
      grams !== undefined,
      luggageTypes !== undefined,
      luggage !== undefined,
    ].filter(Boolean).length;
    if (criteriaCount > 1) {
      throw new BadRequestException(
        'A trip detail query cannot combine luggage criteria.',
      );
    }
    if (luggage) this.validateLuggageSelections(luggage);
    const trip = await this.prisma.trip.findFirst({
      where: {
        id,
        status: TripStatus.PUBLISHED,
        traveler: { is: { deletedAt: null, suspendedAt: null } },
      },
      select: PUBLIC_TRIP_SELECT,
    });

    if (!trip) {
      throw new NotFoundException('Trip not found.');
    }

    const reviewSummaries = await getPublicReviewSummaries(this.prisma, [
      trip.traveler.id,
    ]);
    return this.toPublicTrip(
      trip,
      grams,
      luggageTypes,
      luggage,
      reviewSummaries,
    );
  }

  async quoteLuggageBundle(id: string, input: QuoteLuggageDto) {
    this.validateLuggageSelections(input.lines);
    const trip = await this.prisma.trip.findFirst({
      where: {
        id,
        status: TripStatus.PUBLISHED,
        traveler: { is: { deletedAt: null, suspendedAt: null } },
      },
      select: {
        luggageOptions: { select: PUBLIC_TRIP_SELECT.luggageOptions.select },
      },
    });
    if (!trip) throw new NotFoundException('Trip not found.');
    const quote = calculateLuggageBundleAmounts(
      trip.luggageOptions,
      input.lines,
      bookingFeeRateBasisPoints(this.config),
    );
    if (!quote) {
      throw new ConflictException('The selected luggage is unavailable.');
    }
    return quote;
  }

  async quoteOption(id: string, input: TripOptionQuoteDto) {
    const trip = await this.prisma.trip.findFirst({
      where: {
        id,
        status: TripStatus.PUBLISHED,
        traveler: { is: { deletedAt: null, suspendedAt: null } },
      },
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

  async findMyTrip(id: string, travelerId: string) {
    const trip = await this.prisma.trip.findFirst({
      where: { id, travelerId },
      include: { luggageOptions: { orderBy: { luggageType: 'asc' } } },
    });
    if (!trip) {
      throw new NotFoundException('Trip not found.');
    }
    return trip;
  }

  async update(id: string, travelerId: string, input: CreateTripDto) {
    if (input.originCityId === input.destinationCityId) {
      throw new BadRequestException(
        'Origin and destination cities must be different.',
      );
    }
    this.validateLuggageOptions(input.luggageOptions);

    return this.prisma.$transaction(
      async (transaction) => {
        const initial = await transaction.trip.findUnique({
          where: { id },
          select: { travelerId: true },
        });
        if (!initial) {
          throw new NotFoundException('Trip not found.');
        }
        if (initial.travelerId !== travelerId) {
          throw new ForbiddenException(
            'Only the trip owner can update this trip.',
          );
        }

        await transaction.$queryRaw<Array<{ id: string }>>`
          SELECT id FROM trips WHERE id = ${id}::uuid FOR UPDATE
        `;
        const current = await transaction.trip.findUnique({
          where: { id },
          include: { luggageOptions: true },
        });
        if (
          !current ||
          (current.status !== TripStatus.PUBLISHED &&
            current.status !== TripStatus.PAUSED)
        ) {
          throw new ConflictException('This trip can no longer be updated.');
        }

        const activeBookings = await transaction.booking.findMany({
          where: {
            tripId: id,
            status: { in: ACTIVE_BOOKING_STATUSES },
          },
          select: {
            luggageOptionId: true,
            grams: true,
            luggageLines: {
              select: { luggageOptionId: true, grams: true },
            },
          },
        });
        const routeChanged =
          input.originCityId !== current.originCityId ||
          input.destinationCityId !== current.destinationCityId ||
          input.departureLocalAt !== current.departureLocalAt ||
          input.arrivalLocalAt !== current.arrivalLocalAt ||
          input.flightNumber !== current.flightNumber;
        if (activeBookings.length > 0 && routeChanged) {
          throw new ConflictException(
            'Route details cannot change while bookings are active.',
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

        let departureAt = current.departureAt;
        if (routeChanged) {
          try {
            departureAt = localDateTimeInTimeZoneToUtc(
              input.departureLocalAt,
              originCity.timeZoneId,
            );
            const arrivalAt = localDateTimeInTimeZoneToUtc(
              input.arrivalLocalAt,
              destinationCity.timeZoneId,
            );
            if (arrivalAt.getTime() <= departureAt.getTime()) {
              throw new BadRequestException(
                'The arrival local time must follow the departure.',
              );
            }
          } catch (error) {
            if (error instanceof BadRequestException) throw error;
            if (!(error instanceof RangeError)) throw error;
            throw new BadRequestException(
              'The trip local time is invalid for its city.',
            );
          }
          if (departureAt.getTime() <= Date.now()) {
            throw new BadRequestException('departureAt must be in the future.');
          }
        }

        const activeBookingsByOption = new Map<string, number[]>();
        for (const booking of activeBookings) {
          const lines = booking.luggageLines.length
            ? booking.luggageLines
            : [booking];
          for (const line of lines) {
            if (!line.luggageOptionId) continue;
            const grams =
              activeBookingsByOption.get(line.luggageOptionId) ?? [];
            grams.push(line.grams ?? 0);
            activeBookingsByOption.set(line.luggageOptionId, grams);
          }
        }
        const requestedByType = new Map(
          input.luggageOptions.map((option) => [option.luggageType, option]),
        );
        for (const option of current.luggageOptions) {
          const requested = requestedByType.get(option.luggageType);
          const engagedGrams = activeBookingsByOption.get(option.id) ?? [];
          if (!requested && engagedGrams.length > 0) {
            throw new ConflictException(
              'A luggage option with active bookings cannot be removed.',
            );
          }
          if (!requested) {
            await transaction.booking.updateMany({
              where: { luggageOptionId: option.id },
              data: { luggageOptionId: null },
            });
            await transaction.tripLuggageOption.delete({
              where: { id: option.id },
            });
            continue;
          }

          if (
            engagedGrams.length > 0 &&
            requested.pricingMode !== option.pricingMode
          ) {
            throw new ConflictException(
              'The pricing mode of a luggage option with active bookings cannot change.',
            );
          }
          if (
            engagedGrams.length > 0 &&
            requested.pricingMode === LuggagePricingMode.PER_KILO &&
            requested.totalGrams! <
              engagedGrams.reduce((total, grams) => total + grams, 0)
          ) {
            throw new ConflictException(
              'Available capacity cannot be lower than active bookings.',
            );
          }
          if (
            engagedGrams.length > 0 &&
            requested.pricingMode === LuggagePricingMode.FULL &&
            requested.maxGrams! < Math.max(...engagedGrams)
          ) {
            throw new ConflictException(
              'The maximum weight cannot be lower than an active booking.',
            );
          }

          const increasedGrams =
            requested.pricingMode === LuggagePricingMode.PER_KILO
              ? requested.totalGrams! - (option.totalGrams ?? 0)
              : 0;
          await transaction.tripLuggageOption.update({
            where: { id: option.id },
            data:
              requested.pricingMode === LuggagePricingMode.FULL
                ? {
                    pricingMode: requested.pricingMode,
                    maxGrams: requested.maxGrams,
                    totalGrams: null,
                    remainingGrams: null,
                    pricePerBagCents: requested.pricePerBagCents,
                    pricePerKgCents: null,
                    isBooked: engagedGrams.length > 0,
                  }
                : {
                    pricingMode: requested.pricingMode,
                    maxGrams: null,
                    totalGrams: requested.totalGrams,
                    remainingGrams:
                      engagedGrams.length > 0
                        ? (option.remainingGrams ?? 0) + increasedGrams
                        : requested.totalGrams,
                    pricePerBagCents: null,
                    pricePerKgCents: requested.pricePerKgCents,
                    isBooked: false,
                  },
          });
          requestedByType.delete(option.luggageType);
        }

        for (const option of requestedByType.values()) {
          await transaction.tripLuggageOption.create({
            data:
              option.pricingMode === LuggagePricingMode.FULL
                ? {
                    tripId: id,
                    luggageType: option.luggageType,
                    pricingMode: option.pricingMode,
                    maxGrams: option.maxGrams,
                    pricePerBagCents: option.pricePerBagCents,
                  }
                : {
                    tripId: id,
                    luggageType: option.luggageType,
                    pricingMode: option.pricingMode,
                    totalGrams: option.totalGrams,
                    remainingGrams: option.totalGrams,
                    pricePerKgCents: option.pricePerKgCents,
                  },
          });
        }

        const firstOption = input.luggageOptions[0];
        const legacyCapacity =
          firstOption.pricingMode === LuggagePricingMode.FULL
            ? firstOption.maxGrams!
            : firstOption.totalGrams!;
        const legacyRemaining =
          firstOption.pricingMode === LuggagePricingMode.FULL
            ? legacyCapacity
            : ((
                await transaction.tripLuggageOption.findUniqueOrThrow({
                  where: {
                    tripId_luggageType: {
                      tripId: id,
                      luggageType: firstOption.luggageType,
                    },
                  },
                  select: { remainingGrams: true },
                })
              ).remainingGrams ?? legacyCapacity);

        return transaction.trip.update({
          where: { id },
          data: {
            originCity: originCity.name,
            destinationCity: destinationCity.name,
            originCityId: originCity.id,
            destinationCityId: destinationCity.id,
            departureAt,
            departureLocalAt: input.departureLocalAt,
            arrivalLocalAt: input.arrivalLocalAt,
            flightNumber: input.flightNumber,
            instantBooking: input.instantBooking ?? false,
            totalGrams: legacyCapacity,
            remainingGrams: legacyRemaining,
            luggageType: firstOption.luggageType,
            pricePerKgCents: firstOption.pricePerKgCents ?? 0,
          },
          include: { luggageOptions: { orderBy: { luggageType: 'asc' } } },
        });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }

  async getPublicTraveler(id: string) {
    const now = new Date();
    const traveler = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
      select: {
        id: true,
        firstName: true,
        name: true,
        birthDate: true,
        description: true,
        identityStatus: true,
        photoContentType: true,
        emailVerifiedAt: true,
        phoneVerifiedAt: true,
        createdAt: true,
      },
    });
    if (!traveler) {
      throw new NotFoundException('Traveler not found.');
    }
    const [summaries, completedTripCount] = await Promise.all([
      getPublicReviewSummaries(this.prisma, [traveler.id]),
      this.prisma.trip.count({
        where: {
          travelerId: traveler.id,
          status: {
            in: [TripStatus.PUBLISHED, TripStatus.PAUSED, TripStatus.COMPLETED],
          },
          departureAt: { lt: now },
          bookings: {
            none: { status: { in: UNFINISHED_TRIP_BOOKING_STATUSES } },
          },
        },
      }),
    ]);
    return {
      ...this.toPublicTraveler(
        traveler,
        summaries.get(traveler.id) ?? EMPTY_REVIEW_SUMMARY,
      ),
      age: traveler.birthDate ? this.getAge(traveler.birthDate) : null,
      emailVerified: traveler.emailVerifiedAt !== null,
      phoneVerified: traveler.phoneVerifiedAt !== null,
      createdAt: traveler.createdAt,
      completedTripCount,
    };
  }

  private getAge(birthDate: Date, now = new Date()): number {
    const todayYear = now.getUTCFullYear();
    const hasHadBirthdayThisYear =
      now.getUTCMonth() > birthDate.getUTCMonth() ||
      (now.getUTCMonth() === birthDate.getUTCMonth() &&
        now.getUTCDate() >= birthDate.getUTCDate());
    return (
      todayYear - birthDate.getUTCFullYear() - (hasHadBirthdayThisYear ? 0 : 1)
    );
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
    luggageTypes?: LuggageType[],
    luggage?: LuggageSelectionDto[],
    reviewSummaries: Map<string, PublicReviewSummary> = new Map(),
  ) {
    const { traveler, ...publicTrip } = trip;
    const feeRate = bookingFeeRateBasisPoints(this.config);
    const availableOptions = trip.luggageOptions.filter(
      (option) =>
        this.isOptionAvailable(option) &&
        (luggage !== undefined
          ? luggage.some(
              (selection) =>
                selection.luggageType === option.luggageType &&
                selection.pricingMode === option.pricingMode &&
                (selection.pricingMode === LuggagePricingMode.FULL ||
                  option.remainingGrams! >= selection.grams!),
            )
          : luggageTypes === undefined ||
            (option.pricingMode === LuggagePricingMode.FULL &&
              luggageTypes.includes(option.luggageType))),
    );
    const luggageQuote =
      luggage === undefined
        ? null
        : calculateLuggageBundleAmounts(availableOptions, luggage, feeRate);
    const startingPrice = luggageQuote
      ? {
          amountCents: luggageQuote.totalAmountCents,
          optionId: luggageQuote.lines[0]?.luggageOptionId,
        }
      : this.lowestOptionPrice(availableOptions, grams ?? 1_000, feeRate);
    const compatibleOptions =
      grams === undefined || luggage !== undefined
        ? availableOptions
        : availableOptions.filter((option) =>
            this.isOptionAvailableForWeight(option, grams),
          );
    const searchPrice =
      luggage !== undefined
        ? luggageQuote && {
            amountCents: luggageQuote.totalAmountCents,
            optionId: luggageQuote.lines[0]?.luggageOptionId,
          }
        : grams === undefined && luggageTypes === undefined
          ? null
          : this.lowestOptionPrice(compatibleOptions, grams ?? 1_000, feeRate);
    return {
      ...publicTrip,
      luggageOptions: availableOptions,
      startingPriceCents: startingPrice?.amountCents ?? null,
      startingPriceOptionId: startingPrice?.optionId ?? null,
      searchPriceCents: searchPrice?.amountCents ?? null,
      searchPriceOptionId: searchPrice?.optionId ?? null,
      bookingFeeRateBasisPoints: feeRate,
      ...(luggageQuote ? { searchLuggageLines: luggageQuote.lines } : {}),
      traveler: this.toPublicTraveler(
        traveler,
        reviewSummaries.get(traveler.id) ?? EMPTY_REVIEW_SUMMARY,
      ),
    };
  }

  private validateLuggageSelections(selections: LuggageSelectionDto[]): void {
    if (
      !Array.isArray(selections) ||
      selections.length < 1 ||
      selections.length > 3 ||
      new Set(selections.map((line) => line.luggageType)).size !==
        selections.length ||
      selections.some(
        (line) =>
          (line.pricingMode === LuggagePricingMode.FULL &&
            line.grams !== undefined) ||
          (line.pricingMode === LuggagePricingMode.PER_KILO &&
            (!Number.isSafeInteger(line.grams) ||
              line.grams! <= 0 ||
              line.grams! > 2_147_483_647)),
      )
    ) {
      throw new BadRequestException('The luggage selection is invalid.');
    }
  }

  private luggageAvailabilityWhere(
    selection: LuggageSelectionDto,
  ): Prisma.TripLuggageOptionWhereInput {
    return selection.pricingMode === LuggagePricingMode.FULL
      ? {
          luggageType: selection.luggageType,
          pricingMode: LuggagePricingMode.FULL,
          isBooked: false,
        }
      : {
          luggageType: selection.luggageType,
          pricingMode: LuggagePricingMode.PER_KILO,
          remainingGrams: { gte: selection.grams },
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

  private toPublicTraveler(
    traveler: {
      id: string;
      firstName: string | null;
      name: string | null;
      description: string | null;
      identityStatus: UserIdentityStatus;
      photoContentType: string | null;
      deletedAt?: Date | null;
    },
    reviewSummary: PublicReviewSummary = EMPTY_REVIEW_SUMMARY,
  ) {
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
      rating: reviewSummary.rating,
      reviewCount: reviewSummary.reviewCount,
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
            ...(query.filter === 'UPCOMING'
              ? {
                  OR: [
                    { departureAt: { gte: now } },
                    {
                      bookings: {
                        some: {
                          status: {
                            in: UNFINISHED_TRIP_BOOKING_STATUSES,
                          },
                        },
                      },
                    },
                  ],
                }
              : {
                  departureAt: { lt: now },
                  bookings: {
                    none: {
                      status: { in: UNFINISHED_TRIP_BOOKING_STATUSES },
                    },
                  },
                }),
          }),
    };
    const [data, totalTrips, realizedEarnings] = await Promise.all([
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
      this.prisma.trip.count({
        where: {
          travelerId,
          status: { in: eligibleTripStatuses },
        },
      }),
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
          AND booking.status = 'DELIVERED'::"BookingStatus"
          AND NOT EXISTS (
            SELECT 1
            FROM bookings AS unfinished_booking
            WHERE unfinished_booking.trip_id = trip.id
              AND unfinished_booking.status IN (
                'REQUESTED'::"BookingStatus",
                'ACCEPTED'::"BookingStatus",
                'PAID'::"BookingStatus",
                'PICKED_UP'::"BookingStatus",
                'DISPUTED'::"BookingStatus"
              )
          )
      `,
    ]);
    const realizedEarningsCents = Number(realizedEarnings[0]?.total ?? 0n);
    if (!Number.isSafeInteger(realizedEarningsCents)) {
      throw new InternalServerErrorException(
        'Realized earnings exceed the supported range.',
      );
    }

    return {
      data,
      summary: { realizedEarningsCents, totalTrips },
    };
  }

  async cancel(id: string, travelerId: string) {
    return this.prisma.$transaction(
      async (transaction) => {
        const initialTrip = await transaction.trip.findUnique({
          where: { id },
          select: { id: true, travelerId: true },
        });

        if (!initialTrip) {
          throw new NotFoundException('Trip not found.');
        }
        if (initialTrip.travelerId !== travelerId) {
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
          include: { luggageOptions: true },
        });
        if (!current || current.status !== TripStatus.PUBLISHED) {
          throw new ConflictException(
            'Only a published trip can be cancelled.',
          );
        }

        const carriedBookings = await transaction.booking.count({
          where: {
            tripId: id,
            status: { in: CARRIED_BOOKING_STATUSES },
          },
        });

        if (carriedBookings > 0) {
          throw new ConflictException(
            'A trip cannot be cancelled after a parcel has been picked up.',
          );
        }

        const bookings = await transaction.booking.findMany({
          where: {
            tripId: id,
            status: { in: CANCELLABLE_BOOKING_STATUSES },
          },
          select: {
            id: true,
            senderId: true,
            conversationId: true,
            luggageOptionId: true,
            grams: true,
            luggageLines: {
              select: { luggageOptionId: true, grams: true },
            },
          },
        });
        const cancelled = await transaction.booking.updateMany({
          where: {
            tripId: id,
            status: { in: CANCELLABLE_BOOKING_STATUSES },
          },
          data: {
            status: BookingStatus.CANCELLED,
            senderViewedAt: null,
          },
        });

        if (bookings.length !== cancelled.count) {
          throw new ConflictException(
            'A booking changed while the trip was being cancelled.',
          );
        }
        for (const booking of bookings) {
          await this.pushNotifications.enqueue(transaction, {
            recipientId: booking.senderId,
            type: 'BOOKING_CANCELLED',
            bookingId: booking.id,
            tripId: id,
            conversationId: booking.conversationId,
          });
        }

        const gramsByOption = new Map<string, number>();
        for (const booking of bookings) {
          const lines = booking.luggageLines.length
            ? booking.luggageLines
            : [booking];
          for (const line of lines) {
            if (!line.luggageOptionId) continue;
            gramsByOption.set(
              line.luggageOptionId,
              (gramsByOption.get(line.luggageOptionId) ?? 0) +
                (line.grams ?? 0),
            );
          }
        }
        for (const option of current.luggageOptions) {
          if (option.pricingMode === LuggagePricingMode.FULL) {
            await transaction.tripLuggageOption.update({
              where: { id: option.id },
              data: { isBooked: false },
            });
          } else {
            const restoredGrams = gramsByOption.get(option.id) ?? 0;
            if (restoredGrams > 0) {
              await transaction.tripLuggageOption.update({
                where: { id: option.id },
                data: {
                  remainingGrams: Math.min(
                    option.totalGrams ?? Number.MAX_SAFE_INTEGER,
                    (option.remainingGrams ?? 0) + restoredGrams,
                  ),
                },
              });
            }
          }
        }

        const restoredTripGrams = bookings.reduce(
          (sum, booking) =>
            sum +
            (booking.luggageLines.length
              ? booking.luggageLines.reduce(
                  (lineTotal, line) => lineTotal + (line.grams ?? 0),
                  0,
                )
              : booking.grams),
          0,
        );
        const affectedPeople = new Set(
          bookings.map((booking) => booking.senderId),
        ).size;
        const conversationMessages = [
          ...new Set(bookings.map((booking) => booking.conversationId)),
        ].map((conversationId) => ({
          conversationId,
          authorId: travelerId,
          content:
            'Le voyageur a annulé ce trajet. Votre demande ou réservation a été annulée.',
        }));
        if (conversationMessages.length > 0) {
          await transaction.message.createMany({
            data: conversationMessages,
          });
          for (const conversationId of new Set(
            bookings.map((booking) => booking.conversationId),
          )) {
            const booking = bookings.find(
              (candidate) => candidate.conversationId === conversationId,
            );
            if (booking) {
              await this.pushNotifications.enqueue(transaction, {
                recipientId: booking.senderId,
                type: 'MESSAGE_RECEIVED',
                tripId: id,
                conversationId,
              });
            }
          }
        }

        const updatedTrip = await transaction.trip.update({
          where: { id },
          data: {
            status: TripStatus.CANCELLED,
            remainingGrams: Math.min(
              current.totalGrams,
              current.remainingGrams + restoredTripGrams,
            ),
          },
          include: { luggageOptions: { orderBy: { luggageType: 'asc' } } },
        });

        return { trip: updatedTrip, affectedPeople };
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }
}
