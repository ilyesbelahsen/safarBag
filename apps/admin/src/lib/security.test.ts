import { describe, expect, it } from 'vitest';
import { csrfTokenMatches, isSameOrigin } from './security';

describe('admin request protections', () => {
  it('compares the CSRF cookie and header without accepting missing or different tokens', () => {
    expect(csrfTokenMatches('same-token', 'same-token')).toBe(true);
    expect(csrfTokenMatches('cookie-token', 'header-token')).toBe(false);
    expect(csrfTokenMatches(undefined, 'header-token')).toBe(false);
    expect(csrfTokenMatches('cookie-token', null)).toBe(false);
  });

  it('only accepts mutation requests carrying the request origin', () => {
    expect(
      isSameOrigin(
        new Request('https://admin.example.test/api/action', {
          headers: { origin: 'https://admin.example.test' },
        }),
      ),
    ).toBe(true);
    expect(
      isSameOrigin(
        new Request('https://admin.example.test/api/action', {
          headers: { origin: 'https://attacker.example.test' },
        }),
      ),
    ).toBe(false);
    expect(isSameOrigin(new Request('https://admin.example.test/api/action'))).toBe(
      false,
    );
  });
});
