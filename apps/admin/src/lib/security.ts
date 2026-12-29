import { timingSafeEqual } from 'node:crypto';

export function csrfTokenMatches(
  cookieToken: string | undefined,
  submittedToken: string | null,
): boolean {
  if (!cookieToken || !submittedToken) return false;
  const cookieBytes = Buffer.from(cookieToken);
  const submittedBytes = Buffer.from(submittedToken);
  return (
    cookieBytes.length === submittedBytes.length &&
    timingSafeEqual(cookieBytes, submittedBytes)
  );
}

export function isSameOrigin(request: Request): boolean {
  const origin = request.headers.get('origin');
  if (!origin) return false;
  try {
    return new URL(origin).origin === new URL(request.url).origin;
  } catch {
    return false;
  }
}
