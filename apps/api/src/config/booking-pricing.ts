import { BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

export const DEFAULT_BOOKING_FEE_RATE_BASIS_POINTS = 1_500;

const MAX_BOOKING_FEE_RATE_BASIS_POINTS = 10_000;
const MAX_BOOKING_AMOUNT_CENTS = 2_147_483_647;

function validateFeeRate(feeRateBasisPoints: number): void {
  if (
    !Number.isInteger(feeRateBasisPoints) ||
    feeRateBasisPoints < 0 ||
    feeRateBasisPoints > MAX_BOOKING_FEE_RATE_BASIS_POINTS
  ) {
    throw new BadRequestException('The booking price is invalid.');
  }
}

function amountsFromTransportCents(
  transportAmountCents: number,
  feeRateBasisPoints: number,
): {
  transportAmountCents: number;
  serviceFeeCents: number;
  totalAmountCents: number;
} {
  validateFeeRate(feeRateBasisPoints);
  if (!Number.isSafeInteger(transportAmountCents) || transportAmountCents < 0) {
    throw new BadRequestException('The booking price is invalid.');
  }

  const transport = BigInt(transportAmountCents);
  const fee = (transport * BigInt(feeRateBasisPoints) + 5_000n) / 10_000n;
  const total = transport + fee;
  if (total > BigInt(MAX_BOOKING_AMOUNT_CENTS)) {
    throw new BadRequestException(
      'The booking total exceeds the supported amount.',
    );
  }

  return {
    transportAmountCents,
    serviceFeeCents: Number(fee),
    totalAmountCents: Number(total),
  };
}

export function bookingFeeRateBasisPoints(config: ConfigService): number {
  return Number(
    config.get('BOOKING_FEE_RATE_BASIS_POINTS') ??
      DEFAULT_BOOKING_FEE_RATE_BASIS_POINTS,
  );
}

export function calculateBookingAmounts(
  pricePerKgCents: number,
  grams: number,
  feeRateBasisPoints: number,
): {
  transportAmountCents: number;
  serviceFeeCents: number;
  totalAmountCents: number;
} {
  if (
    !Number.isSafeInteger(pricePerKgCents) ||
    pricePerKgCents < 0 ||
    !Number.isSafeInteger(grams) ||
    grams < 1
  ) {
    throw new BadRequestException('The booking price is invalid.');
  }

  const transport = (BigInt(pricePerKgCents) * BigInt(grams) + 500n) / 1_000n;
  if (transport > BigInt(Number.MAX_SAFE_INTEGER)) {
    throw new BadRequestException('The booking price is invalid.');
  }
  return amountsFromTransportCents(Number(transport), feeRateBasisPoints);
}

export function calculateFixedBookingAmounts(
  pricePerBagCents: number,
  feeRateBasisPoints: number,
) {
  return amountsFromTransportCents(pricePerBagCents, feeRateBasisPoints);
}
