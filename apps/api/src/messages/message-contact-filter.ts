import { BadRequestException } from '@nestjs/common';

export const MESSAGE_CONTACT_INFO_BLOCKED_CODE = 'MESSAGE_CONTACT_INFO_BLOCKED';

const PHONE_MIN_DIGITS = 7;
const PHONE_MIN_DIGITS_WITH_CONTEXT = 6;

const DIGIT_WORDS = new Map<string, string>([
  ['zero', '0'],
  ['oh', '0'],
  ['un', '1'],
  ['une', '1'],
  ['one', '1'],
  ['deux', '2'],
  ['two', '2'],
  ['trois', '3'],
  ['three', '3'],
  ['quatre', '4'],
  ['four', '4'],
  ['cinq', '5'],
  ['five', '5'],
  ['six', '6'],
  ['sept', '7'],
  ['seven', '7'],
  ['huit', '8'],
  ['eight', '8'],
  ['neuf', '9'],
  ['nine', '9'],
  ['sifr', '0'],
  ['wahed', '1'],
  ['wahid', '1'],
  ['jouj', '2'],
  ['jooj', '2'],
  ['tnin', '2'],
  ['tlata', '3'],
  ['tleta', '3'],
  ['arba3a', '4'],
  ['arb3a', '4'],
  ['khmsa', '5'],
  ['khamsa', '5'],
  ['stta', '6'],
  ['sitta', '6'],
  ['sb3a', '7'],
  ['tmnya', '8'],
  ['tmenya', '8'],
  ['ts3a', '9'],
  ['tes3a', '9'],
  ['صفر', '0'],
  ['واحد', '1'],
  ['واحدة', '1'],
  ['اثنان', '2'],
  ['اثنين', '2'],
  ['اثنا', '2'],
  ['اثنتان', '2'],
  ['اثنتين', '2'],
  ['ثلاثة', '3'],
  ['ثلاثه', '3'],
  ['ثلاث', '3'],
  ['اربعة', '4'],
  ['اربعه', '4'],
  ['اربع', '4'],
  ['خمسة', '5'],
  ['خمسه', '5'],
  ['خمس', '5'],
  ['ستة', '6'],
  ['سته', '6'],
  ['ست', '6'],
  ['سبعة', '7'],
  ['سبعه', '7'],
  ['سبع', '7'],
  ['ثمانية', '8'],
  ['ثمانيه', '8'],
  ['ثمان', '8'],
  ['تسعة', '9'],
  ['تسعه', '9'],
  ['تسع', '9'],
]);

const DIGIT_WORDS_LONGEST_FIRST = [...DIGIT_WORDS.keys()].sort(
  (left, right) => right.length - left.length,
);
const PHONE_SEPARATOR_WORDS = new Set([
  'dot',
  'point',
  'punto',
  'virgule',
  'comma',
  'tiret',
  'dash',
  'minus',
  'نقطة',
  'فاصلة',
]);

const PHONE_CONTEXT_PATTERN =
  /(?:\b(?:tel|telephone|phone|mobile|cell|whatsapp|numero|number)\b|(?:رقم|هاتف|تلفون|موبايل))/u;

const PHONE_DATE_PATTERN =
  /(?<!\d)(?:\d{4}[./-]\d{1,2}[./-]\d{1,2}|\d{1,2}[./-]\d{1,2}[./-]\d{2,4})(?!\d)/gu;

const SEPARATED_PHONE_PATTERN = /\d(?:[\s\p{P}\p{S}]*\d){3,14}/gu;

const WORD_PATTERN = /[\p{L}\p{N}]+/gu;
const SINGLE_LETTER_PATTERN = /^\p{L}$/u;

const AT_ALIAS_PATTERN =
  /(?<![\p{L}\p{N}])(?:at\s*sign|a\s+t|arobase|arobas|arobaze|at|عند|ات)(?![\p{L}\p{N}])/gu;

const DOT_ALIAS_PATTERN =
  /(?<![\p{L}\p{N}])(?:dot|period|punto|نقطة)(?![\p{L}\p{N}])/gu;

const POINT_ALIAS_PATTERN = /(?<![\p{L}\p{N}])point(?![\p{L}\p{N}])/gu;

const COLON_ALIAS_PATTERN =
  /(?<![\p{L}\p{N}])(?:colon|two\s+points|deux\s+points|نقطتان)(?![\p{L}\p{N}])/gu;

const SLASH_ALIAS_PATTERN =
  /(?<![\p{L}\p{N}])(?:slash(?:es)?|barre\s+oblique|سلاش)(?![\p{L}\p{N}])/gu;

const EMAIL_PATTERN =
  /[\p{L}\p{N}_%+-]+(?:\.[\p{L}\p{N}_%+-]+)*@(?:[\p{L}\p{N}](?:[\p{L}\p{N}-]*[\p{L}\p{N}])?\.)+[\p{L}]{2,63}/u;

const UNSPACED_DOMAIN_PATTERN =
  /(?<![\p{L}\p{N}_@-])(?:[\p{L}\p{N}-]+\.)+[\p{L}]{2,63}(?![\p{L}\p{N}-])/u;

const SPACED_DOMAIN_PATTERN =
  /(?<![\p{L}\p{N}_@-])[\p{L}\p{N}-]+(?:\s+\.\s+[\p{L}\p{N}-]+)*\s+\.\s+([\p{L}]{2,63})(?![\p{L}\p{N}-])/gu;

function makeDomainSet(source: string): Set<string> {
  return new Set(source.split(/\s+/u));
}

const COMMON_TOP_LEVEL_DOMAINS = makeDomainSet(
  `ac ad ae af ag ai al am ao aq ar as at au aw ax az ba bb bd be bf bg bh bi bj bm bn bo br bs bt bw by bz ca cc cd cf cg ch ci ck cl cm cn co cr cu cv cw cx cy cz de dj dk dm do dz ec ee eg es et eu fi fj fk fm fo fr ga gb gd ge gf gg gh gi gl gm gn gp gq gr gt gu gw gy hk hn hr ht hu id ie il im in io iq ir is it je jm jo jp ke kg kh ki km kn kp kr kw ky kz la lb lc li lk lr ls lt lu lv ly ma mc md me mg mh mk ml mm mn mo mp mq mr ms mt mu mv mw mx my mz na nc ne nf ng ni nl no np nr nu nz om pa pe pf pg ph pk pl pm pn pr ps pt pw py qa re ro rs ru rw sa sb sc sd se sg sh si sk sl sm sn so sr ss st sv sx sy sz tc td tf tg th tj tk tl tm tn to tr tt tv tw tz ua ug uk us uy uz va vc ve vg vi vn vu wf ws ye yt za zm zw
  com net org edu gov mil int biz info name pro aero asia cat coop jobs mobi museum tel travel xxx post online site website store shop app dev tech cloud blog link social email xyz top vip live one world digital agency company center services today space club photography expert global group systems network design studio support finance consulting technology life news video art fun work click africa`,
);

const POINT_WORD_STOP_WORDS = new Set([
  'a',
  'an',
  'and',
  'any',
  'at',
  'be',
  'bon',
  'by',
  'ce',
  'cet',
  'cette',
  'de',
  'des',
  'du',
  'en',
  'first',
  'focal',
  'for',
  'from',
  'in',
  'la',
  'le',
  'les',
  'main',
  'meilleur',
  'mon',
  'of',
  'on',
  'one',
  'our',
  'premier',
  'some',
  'son',
  'the',
  'this',
  'that',
  'ton',
  'un',
  'une',
  'your',
  'على',
  'عند',
  'في',
  'من',
  'هذه',
  'هذا',
]);

export function containsProhibitedContactInfo(content: string): boolean {
  const normalized = normalizeContactText(content);
  if (containsPhoneNumber(normalized)) return true;

  const collapsedLetters = collapseSpacedLetters(normalized);
  const pointAliasIsPlausible = containsPointDomainShape(collapsedLetters);
  const atNormalized = replaceAliases(collapsedLetters, pointAliasIsPlausible);
  if (
    EMAIL_PATTERN.test(removeSpacesAroundSeparators(atNormalized, /[@.]/gu))
  ) {
    return true;
  }

  return containsUrl(normalized, collapsedLetters);
}

export function assertMessageContainsNoContactInfo(content: string): void {
  if (!containsProhibitedContactInfo(content)) return;

  throw new BadRequestException({
    code: MESSAGE_CONTACT_INFO_BLOCKED_CODE,
    message:
      'Phone numbers, email addresses, and URLs are not allowed in messages.',
  });
}

function normalizeContactText(content: string): string {
  const decoded = content
    .replace(/(?:%[a-f\d]{2})+/giu, (encoded) => {
      try {
        return decodeURIComponent(encoded);
      } catch {
        return encoded;
      }
    })
    .replace(/&#(?:x([a-f\d]+)|(\d+));?/giu, (entity, hex, decimal) => {
      const codePoint = Number.parseInt(hex ?? decimal ?? '', hex ? 16 : 10);
      return codePoint > 0 && codePoint <= 0x10ffff
        ? String.fromCodePoint(codePoint)
        : ' ';
    })
    .replace(/&commat;/giu, '@')
    .replace(/&period;?|&dot;?/giu, '.')
    .replace(/&colon;/giu, ':')
    .replace(/&sol;/giu, '/');

  return decoded
    .normalize('NFKD')
    .replace(/\p{M}/gu, '')
    .replace(/[\p{Cf}\u0640]/gu, '')
    .replace(/[\u0660-\u0669]/gu, (digit) =>
      String.fromCharCode(digit.charCodeAt(0) - 0x0660 + 0x30),
    )
    .replace(/[\u06f0-\u06f9]/gu, (digit) =>
      String.fromCharCode(digit.charCodeAt(0) - 0x06f0 + 0x30),
    )
    .toLowerCase()
    .replace(/\s+/gu, ' ')
    .trim();
}

function containsPhoneNumber(value: string): boolean {
  const phoneContext = PHONE_CONTEXT_PATTERN.test(value);
  const minDigits = phoneContext
    ? PHONE_MIN_DIGITS_WITH_CONTEXT
    : PHONE_MIN_DIGITS;
  const withoutDates = value.replace(PHONE_DATE_PATTERN, ' ');

  for (const candidate of withoutDates.matchAll(SEPARATED_PHONE_PATTERN)) {
    if (candidate[0].replace(/\D/gu, '').length >= minDigits) return true;
  }

  if (containsDigitWordSequence(withoutDates, minDigits)) return true;
  return containsSpacedDigitWords(withoutDates, minDigits);
}

function containsDigitWordSequence(value: string, minDigits: number): boolean {
  let digits = '';
  const flush = () => {
    const found = digits.length >= minDigits;
    digits = '';
    return found;
  };

  for (const token of value.match(WORD_PATTERN) ?? []) {
    const wholeWordDigit = DIGIT_WORDS.get(token);
    if (wholeWordDigit !== undefined) {
      digits += wholeWordDigit;
      continue;
    }

    for (const piece of token.match(/[\p{L}]+|[\p{N}]+/gu) ?? []) {
      if (/^\d+$/u.test(piece)) {
        digits += piece;
      } else {
        const digit = DIGIT_WORDS.get(piece);
        if (digit !== undefined) {
          digits += digit;
        } else if (digits && PHONE_SEPARATOR_WORDS.has(piece)) {
          continue;
        } else if (flush()) {
          return true;
        }
      }
    }
  }

  return flush();
}

function containsSpacedDigitWords(value: string, minDigits: number): boolean {
  let letters = '';
  const canEndWithPhone = () => {
    const result = letters.length > 0 && countDigitWords(letters) >= minDigits;
    letters = '';
    return result;
  };

  for (const token of value.match(WORD_PATTERN) ?? []) {
    if (SINGLE_LETTER_PATTERN.test(token)) {
      letters += token;
    } else if (canEndWithPhone()) {
      return true;
    }
  }

  return canEndWithPhone();
}

function countDigitWords(value: string): number {
  const bestCounts = Array.from({ length: value.length + 1 }, () => -1);
  bestCounts[value.length] = 0;

  for (let index = value.length - 1; index >= 0; index--) {
    for (const word of DIGIT_WORDS_LONGEST_FIRST) {
      const nextIndex = index + word.length;
      if (
        nextIndex <= value.length &&
        value.startsWith(word, index) &&
        bestCounts[nextIndex] >= 0
      ) {
        bestCounts[index] = Math.max(
          bestCounts[index],
          1 + bestCounts[nextIndex],
        );
      }
    }
  }

  return bestCounts[0];
}

function containsUrl(normalized: string, collapsedLetters: string): boolean {
  const pointAliasIsPlausible = containsPointDomainShape(collapsedLetters);
  const urlText = replaceAliases(collapsedLetters, pointAliasIsPlausible)
    .replace(COLON_ALIAS_PATTERN, ':')
    .replace(SLASH_ALIAS_PATTERN, '/');
  const compactScheme = removeSpacesAroundSeparators(urlText, /[:/]/gu);

  if (/(?:https?|ftp):\/\//u.test(compactScheme)) return true;
  if (UNSPACED_DOMAIN_PATTERN.test(urlText)) return true;
  if (UNSPACED_DOMAIN_PATTERN.test(normalized)) return true;

  for (const candidate of urlText.matchAll(SPACED_DOMAIN_PATTERN)) {
    if (COMMON_TOP_LEVEL_DOMAINS.has(candidate[1])) return true;
  }

  return false;
}

function containsPointDomainShape(value: string): boolean {
  const words = value.match(WORD_PATTERN) ?? [];
  for (let index = 1; index < words.length - 1; index++) {
    if (
      words[index] === 'point' &&
      COMMON_TOP_LEVEL_DOMAINS.has(words[index + 1]) &&
      !POINT_WORD_STOP_WORDS.has(words[index - 1])
    ) {
      return true;
    }
  }
  return false;
}

function replaceAliases(value: string, replacePoint: boolean): string {
  const withAt = value.replace(AT_ALIAS_PATTERN, '@');
  const withDotAliases = withAt.replace(DOT_ALIAS_PATTERN, '.');
  const withPointAliases = replacePoint
    ? withDotAliases.replace(POINT_ALIAS_PATTERN, '.')
    : withDotAliases;
  return withPointAliases
    .replace(/\[\s*([@.])\s*\]/gu, '$1')
    .replace(/\(\s*([@.])\s*\)/gu, '$1')
    .replace(/\{\s*([@.])\s*\}/gu, '$1')
    .replace(/<\s*([@.])\s*>/gu, '$1');
}

function collapseSpacedLetters(value: string): string {
  return value.replace(
    /(?<![\p{L}\p{N}])(?:\p{L}\s+){1,}\p{L}(?![\p{L}\p{N}])/gu,
    (letters) => letters.replace(/\s+/gu, ''),
  );
}

function removeSpacesAroundSeparators(
  value: string,
  separators: RegExp,
): string {
  return value.replace(
    new RegExp(`\\s*(${separators.source})\\s*`, 'gu'),
    '$1',
  );
}
