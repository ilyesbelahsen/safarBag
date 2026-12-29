import { BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { LuggagePricingMode, LuggageType } from '@prisma/client';

export const DEFAULT_BOOKING_FEE_RATE_BASIS_POINTS = 1_500;

const MAX_BOOKING_FEE_RATE_BASIS_POINTS = 10_000;
const MAX_BOOKING_AMOUNT_CENTS = 2_147_483_647;

export type LuggageBundleSelection = {
  luggageType: LuggageType;
  pricingMode: LuggagePricingMode;
  grams?: number;
};

export type LuggageBundleOption = {
  id: string;
  luggageType: LuggageType;
  pricingMode: LuggagePricingMode;
  maxGrams: number | null;
  remainingGrams: number | null;
  pricePerBagCents: number | null;
  pricePerKgCents: number | null;
  isBooked: boolean;
};

export type QuotedLuggageLine = {
  luggageOptionId: string;
  luggageType: LuggageType;
  pricingMode: LuggagePricingMode;
  grams: number | null;
  transportAmountCents: number;
  serviceFeeCents: number;
  totalAmountCents: number;
};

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

export function calculateLuggageBundleAmounts(
  options: LuggageBundleOption[],
  selections: LuggageBundleSelection[],
  feeRateBasisPoints: number,
): {
  transportAmountCents: number;
  serviceFeeCents: number;
  totalAmountCents: number;
  lines: QuotedLuggageLine[];
} | null {
  if (
    selections.length < 1 ||
    selections.length > 3 ||
    new Set(selections.map((selection) => selection.luggageType)).size !==
      selections.length
  ) {
    throw new BadRequestException('The luggage selection is invalid.');
  }

  const quoted = [];
  for (const selection of selections) {
    if (
      (selection.pricingMode === LuggagePricingMode.FULL &&
        selection.grams !== undefined) ||
      (selection.pricingMode === LuggagePricingMode.PER_KILO &&
        (!Number.isSafeInteger(selection.grams) ||
          selection.grams! <= 0 ||
          selection.grams! > 2_147_483_647))
    ) {
      throw new BadRequestException('The luggage selection is invalid.');
    }
    const option = options.find(
      (candidate) =>
        candidate.luggageType === selection.luggageType &&
        candidate.pricingMode === selection.pricingMode,
    );
    if (
      !option ||
      (option.pricingMode === LuggagePricingMode.FULL
        ? option.isBooked
        : (option.remainingGrams ?? 0) < selection.grams!)
    ) {
      return null;
    }
    const transportAmountCents =
      option.pricingMode === LuggagePricingMode.FULL
        ? calculateFixedBookingAmounts(option.pricePerBagCents!, 0)
            .transportAmountCents
        : calculateBookingAmounts(
            option.pricePerKgCents!,
            selection.grams!,
            0,
          ).transportAmountCents;
    quoted.push({
      option,
      grams: selection.grams ?? null,
      transportAmountCents,
    });
  }

  const transportAmountCents = quoted.reduce(
    (total, line) => total + line.transportAmountCents,
    0,
  );
  const amounts = calculateBookingAmounts(
    transportAmountCents,
    1_000,
    feeRateBasisPoints,
  );
  const lineFees = allocateServiceFee(
    quoted.map((line) => line.transportAmountCents),
    amounts.serviceFeeCents,
    feeRateBasisPoints,
  );
  const lines: QuotedLuggageLine[] = quoted.map((line, index) => ({
    luggageOptionId: line.option.id,
    luggageType: line.option.luggageType,
    pricingMode: line.option.pricingMode,
    grams: line.grams,
    transportAmountCents: line.transportAmountCents,
    serviceFeeCents: lineFees[index],
    totalAmountCents: line.transportAmountCents + lineFees[index],
  }));
  return { ...amounts, lines };
}

function allocateServiceFee(
  transportAmounts: number[],
  totalFeeCents: number,
  feeRateBasisPoints: number,
): number[] {
  const fees = transportAmounts.map(
    (amount) =>
      Number((BigInt(amount) * BigInt(feeRateBasisPoints)) / 10_000n),
  );
  let remainingCents = totalFeeCents - fees.reduce((sum, fee) => sum + fee, 0);
  const fractionalLines = transportAmounts
    .map((amount, index) => ({
      index,
      remainder:
        (BigInt(amount) * BigInt(feeRateBasisPoints)) % 10_000n,
    }))
    .sort((a, b) =>
      a.remainder === b.remainder
        ? a.index - b.index
        : a.remainder > b.remainder
          ? -1
          : 1,
    );
  for (const { index } of fractionalLines) {
    if (remainingCents === 0) break;
    fees[index]++;
    remainingCents--;
  }
  if (remainingCents !== 0) {
    throw new BadRequestException('The booking price is invalid.');
  }
  return fees;
}
