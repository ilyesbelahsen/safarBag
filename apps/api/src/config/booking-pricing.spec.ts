import { BadRequestException } from '@nestjs/common';
import {
  calculateBookingAmounts,
  calculateFixedBookingAmounts,
  calculateLuggageBundleAmounts,
} from './booking-pricing.js';
import { LuggagePricingMode, LuggageType } from '@prisma/client';

describe('calculateBookingAmounts', () => {
  it('calculates transport, configurable fee, and total in cents', () => {
    expect(calculateBookingAmounts(1_000, 3_000, 1_500)).toEqual({
      transportAmountCents: 3_000,
      serviceFeeCents: 450,
      totalAmountCents: 3_450,
    });
    expect(calculateBookingAmounts(1_000, 3_000, 2_000)).toEqual({
      transportAmountCents: 3_000,
      serviceFeeCents: 600,
      totalAmountCents: 3_600,
    });
  });

  it('rounds half cents up for transport and the service fee', () => {
    expect(calculateBookingAmounts(1, 500, 5_000)).toEqual({
      transportAmountCents: 1,
      serviceFeeCents: 1,
      totalAmountCents: 2,
    });
  });

  it('calculates a fixed full-bag price and rounds its service fee in cents', () => {
    expect(calculateFixedBookingAmounts(7_000, 1_500)).toEqual({
      transportAmountCents: 7_000,
      serviceFeeCents: 1_050,
      totalAmountCents: 8_050,
    });
    expect(calculateFixedBookingAmounts(2, 2_500)).toEqual({
      transportAmountCents: 2,
      serviceFeeCents: 1,
      totalAmountCents: 3,
    });
  });

  it('rejects totals that do not fit the persisted integer amount columns', () => {
    expect(() =>
      calculateBookingAmounts(2_147_483_647, 2_147_483_647, 1_500),
    ).toThrow(BadRequestException);
  });

  it('quotes all selected baggage lines and allocates rounded fees consistently', () => {
    const quote = calculateLuggageBundleAmounts(
      [
        {
          id: 'hold-kilo',
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
          maxGrams: null,
          remainingGrams: 5_000,
          pricePerBagCents: null,
          pricePerKgCents: 1,
          isBooked: false,
        },
        {
          id: 'cabin-full',
          luggageType: LuggageType.CABIN,
          pricingMode: LuggagePricingMode.FULL,
          maxGrams: 5_000,
          remainingGrams: null,
          pricePerBagCents: 1,
          pricePerKgCents: null,
          isBooked: false,
        },
      ],
      [
        {
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
          grams: 500,
        },
        {
          luggageType: LuggageType.CABIN,
          pricingMode: LuggagePricingMode.FULL,
        },
      ],
      5_000,
    );

    expect(quote).toMatchObject({
      transportAmountCents: 2,
      serviceFeeCents: 1,
      totalAmountCents: 3,
      lines: [
        {
          luggageOptionId: 'hold-kilo',
          transportAmountCents: 1,
          serviceFeeCents: 1,
          totalAmountCents: 2,
        },
        {
          luggageOptionId: 'cabin-full',
          transportAmountCents: 1,
          serviceFeeCents: 0,
          totalAmountCents: 1,
        },
      ],
    });
    expect(
      quote?.lines.reduce((sum, line) => sum + line.totalAmountCents, 0),
    ).toBe(quote?.totalAmountCents);
  });

  it('requires every requested type and enough per-kilo capacity', () => {
    const options = [
      {
        id: 'hold-kilo',
        luggageType: LuggageType.HOLD,
        pricingMode: LuggagePricingMode.PER_KILO,
        maxGrams: null,
        remainingGrams: 4_000,
        pricePerBagCents: null,
        pricePerKgCents: 1_000,
        isBooked: false,
      },
    ];
    expect(
      calculateLuggageBundleAmounts(
        options,
        [
          {
            luggageType: LuggageType.HOLD,
            pricingMode: LuggagePricingMode.PER_KILO,
            grams: 3_000,
          },
          {
            luggageType: LuggageType.CABIN,
            pricingMode: LuggagePricingMode.FULL,
          },
        ],
        1_500,
      ),
    ).toBeNull();
    expect(
      calculateLuggageBundleAmounts(
        options,
        [
          {
            luggageType: LuggageType.HOLD,
            pricingMode: LuggagePricingMode.PER_KILO,
            grams: 5_000,
          },
        ],
        1_500,
      ),
    ).toBeNull();
  });
});
