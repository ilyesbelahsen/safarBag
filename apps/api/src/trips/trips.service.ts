import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  InternalServerErrorException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  BookingStatus,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateTripDto } from './dto/create-trip.dto.js';
import {
  localDateTimeInTimeZoneToUtc,
  utcDateTimeInTimeZoneToLocal,
} from './local-date-time.js';
import { MyTripsQueryDto } from './dto/my-trips-query.dto.js';
import { SearchTripsDto } from './dto/search-trips.dto.js';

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
  constructor(private readonly prisma: PrismaService) {}

  async create(travelerId: string, input: CreateTripDto) {
    if (input.originCityId === input.destinationCityId) {
      throw new BadRequestException(
        'Origin and destination cities must be different.',
      );
    }

    const requestedDepartureAt = new Date(input.departureAt);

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

      let departureAt = requestedDepartureAt;
      let departureLocalAt = input.departureLocalAt;
      if (input.departureLocalAt) {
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
      } else {
        departureLocalAt = utcDateTimeInTimeZoneToLocal(
          departureAt,
          originCity.timeZoneId,
        );
      }
      if (input.arrivalLocalAt) {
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
      }
      if (departureAt.getTime() <= Date.now()) {
        throw new BadRequestException('departureAt must be in the future.');
      }

      return transaction.trip.create({
        data: {
          travelerId,
          originCity: originCity.name,
          destinationCity: destinationCity.name,
          originCityId: originCity.id,
          destinationCityId: destinationCity.id,
          departureAt,
          departureLocalAt,
          arrivalLocalAt: input.arrivalLocalAt ?? null,
          flightNumber: input.flightNumber,
          totalGrams: input.totalGrams,
          remainingGrams: input.totalGrams,
          luggageType: input.luggageType,
          pricePerKgCents: input.pricePerKgCents,
          instantBooking: input.instantBooking ?? false,
          status: TripStatus.PUBLISHED,
        },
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
      ...(input.grams ? { remainingGrams: { gte: input.grams } } : {}),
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
      data: data.map((trip) => this.toPublicTrip(trip)),
      pagination: {
        page: input.page,
        limit: input.limit,
        total,
        totalPages: Math.ceil(total / input.limit),
      },
    };
  }

  async getPublicById(id: string) {
    const trip = await this.prisma.trip.findFirst({
      where: { id, status: TripStatus.PUBLISHED },
      select: PUBLIC_TRIP_SELECT,
    });

    if (!trip) {
      throw new NotFoundException('Trip not found.');
    }

    return this.toPublicTrip(trip);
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
  ) {
    const { traveler, ...publicTrip } = trip;
    return {
      ...publicTrip,
      traveler: this.toPublicTraveler(traveler),
    };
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
        orderBy: [
          { departureAt: query.filter === 'UPCOMING' ? 'asc' : 'desc' },
          { id: 'asc' },
        ],
      }),
      this.prisma.trip.count({ where: { travelerId } }),
      this.prisma.$queryRaw<Array<{ total: bigint }>>`
        SELECT COALESCE(
          SUM(ROUND(
            booking.grams::numeric * trip.price_per_kg_cents::numeric / 1000
          )),
          0
        )::bigint AS total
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
