import { BadRequestException } from '@nestjs/common';
import { calculateBookingAmounts } from './booking-pricing.js';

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

  it('rejects totals that do not fit the persisted integer amount columns', () => {
    expect(() =>
      calculateBookingAmounts(2_147_483_647, 2_147_483_647, 1_500),
    ).toThrow(BadRequestException);
  });
});
