import { BadRequestException } from '@nestjs/common';
import {
  assertMessageContainsNoContactInfo,
  containsProhibitedContactInfo,
  MESSAGE_CONTACT_INFO_BLOCKED_CODE,
} from './message-contact-filter.js';

describe('message contact information filter', () => {
  it.each([
    '+33 6 12 34 56 78',
    '0.6.1.2.3.4.5.6.7.8',
    '0...6..1...2...3..4...5..6...7..8',
    'zéro six un deux trois quatre cinq six sept huit',
    'zero six one two three four five six seven eight',
    'zero7huit3quatre5six7huit',
    'صفر ستة واحد اثنان ثلاثة أربعة خمسة ستة سبعة ثمانية',
    '٠٦ ١٢ ٣٤ ٥٦ ٧٨',
    'sifr wahed jouj tlata arba3a khmsa stta sb3a tmnya',
    '&#48; &#54; &#49; &#50; &#51; &#52; &#53; &#54; &#55; &#56;',
    'alice@example.com',
    'alice [at] example [dot] com',
    'a l i c e (at) e x a m p l e (dot) c o m',
    'https://example.com/trips',
    'www dot example dot com',
    'h t t p s colon slash slash example dot com',
    'example point fr',
    'example . com',
    'example%2ecom',
  ])('rejects contact detail obfuscation: %s', (content) => {
    expect(containsProhibitedContactInfo(content)).toBe(true);
  });

  it.each([
    'Le départ est le 01/02/2027 à 08:30.',
    'Nous avons six bagages pour trois voyageurs.',
    'À demain. Ma valise est prête.',
    'At home, we will meet later.',
    'Le colis part du point de rendez-vous habituel.',
    'The website is useful at a point in time.',
    'A short delivery code is 123456.',
  ])('allows ordinary message content: %s', (content) => {
    expect(containsProhibitedContactInfo(content)).toBe(false);
  });

  it('returns a coded client error without exposing the submitted content', () => {
    try {
      assertMessageContainsNoContactInfo('alice@example.com');
      throw new Error('Expected contact information to be rejected.');
    } catch (error) {
      expect(error).toBeInstanceOf(BadRequestException);
      expect((error as BadRequestException).getResponse()).toMatchObject({
        code: MESSAGE_CONTACT_INFO_BLOCKED_CODE,
      });
      expect((error as BadRequestException).getResponse()).not.toHaveProperty(
        'content',
      );
    }
  });
});
