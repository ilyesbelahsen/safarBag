import {
  localDateTimeInTimeZoneToUtc,
  utcDateTimeInTimeZoneToLocal,
} from './local-date-time.js';

describe('localDateTimeInTimeZoneToUtc', () => {
  it('converts local wall-clock times using the city time zone', () => {
    expect(
      localDateTimeInTimeZoneToUtc(
        '2030-01-02T12:30',
        'Europe/Paris',
      ).toISOString(),
    ).toBe('2030-01-02T11:30:00.000Z');
    expect(
      localDateTimeInTimeZoneToUtc(
        '2030-07-01T12:00',
        'America/New_York',
      ).toISOString(),
    ).toBe('2030-07-01T16:00:00.000Z');
    expect(
      utcDateTimeInTimeZoneToLocal(
        new Date('2030-01-02T11:30:00.000Z'),
        'Europe/Paris',
      ),
    ).toBe('2030-01-02T12:30');
  });

  it('rejects invalid dates and local times skipped by daylight-saving changes', () => {
    expect(() =>
      localDateTimeInTimeZoneToUtc('2030-02-30T12:00', 'Europe/Paris'),
    ).toThrow(RangeError);
    expect(() =>
      localDateTimeInTimeZoneToUtc('2026-03-29T02:30', 'Europe/Paris'),
    ).toThrow(RangeError);
  });

  it('resolves repeated daylight-saving times consistently', () => {
    expect(
      localDateTimeInTimeZoneToUtc(
        '2026-10-25T02:30',
        'Europe/Paris',
      ).toISOString(),
    ).toBe('2026-10-25T01:30:00.000Z');
  });
});
