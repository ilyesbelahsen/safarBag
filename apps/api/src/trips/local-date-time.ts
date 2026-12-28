const LOCAL_DATE_TIME_PATTERN =
  /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/;

function partsInTimeZone(date: Date, timeZoneId: string) {
  const formatter = new Intl.DateTimeFormat('en-US', {
    timeZone: timeZoneId,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  });
  return Object.fromEntries(
    formatter
      .formatToParts(date)
      .filter((part) => part.type !== 'literal')
      .map((part) => [part.type, Number(part.value)]),
  );
}

export function utcDateTimeInTimeZoneToLocal(
  value: Date,
  timeZoneId: string,
): string {
  const parts = partsInTimeZone(value, timeZoneId);
  return [
    `${String(parts.year).padStart(4, '0')}-${String(parts.month).padStart(2, '0')}-${String(parts.day).padStart(2, '0')}`,
    `${String(parts.hour).padStart(2, '0')}:${String(parts.minute).padStart(2, '0')}`,
  ].join('T');
}

export function localDateTimeInTimeZoneToUtc(
  value: string,
  timeZoneId: string,
): Date {
  const match = LOCAL_DATE_TIME_PATTERN.exec(value);
  if (!match) {
    throw new RangeError('The local date and time is invalid.');
  }

  const [, yearText, monthText, dayText, hourText, minuteText] = match;
  const year = Number(yearText);
  const month = Number(monthText);
  const day = Number(dayText);
  const hour = Number(hourText);
  const minute = Number(minuteText);
  const targetUtc = new Date(0);
  targetUtc.setUTCFullYear(year, month - 1, day);
  targetUtc.setUTCHours(hour, minute, 0, 0);

  if (
    year < 1 ||
    month < 1 ||
    month > 12 ||
    day < 1 ||
    hour > 23 ||
    minute > 59 ||
    targetUtc.getUTCFullYear() !== year ||
    targetUtc.getUTCMonth() !== month - 1 ||
    targetUtc.getUTCDate() !== day
  ) {
    throw new RangeError('The local date and time is invalid.');
  }

  const targetMilliseconds = targetUtc.getTime();
  let candidateMilliseconds = targetMilliseconds;

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const parts = partsInTimeZone(
      new Date(candidateMilliseconds),
      timeZoneId,
    );
    const representedUtc = new Date(0);
    representedUtc.setUTCFullYear(
      parts.year,
      parts.month - 1,
      parts.day,
    );
    representedUtc.setUTCHours(parts.hour, parts.minute, 0, 0);
    const difference = targetMilliseconds - representedUtc.getTime();

    if (difference === 0) {
      return new Date(candidateMilliseconds);
    }
    candidateMilliseconds += difference;
  }

  throw new RangeError(
    'The local date and time does not exist in the city time zone.',
  );
}
