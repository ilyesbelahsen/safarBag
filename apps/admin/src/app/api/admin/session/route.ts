import { randomBytes } from 'node:crypto';
import { cookies } from 'next/headers';
import { NextRequest, NextResponse } from 'next/server';
import { csrfTokenMatches, isSameOrigin } from '@/lib/security';

const SESSION_COOKIE = 'safarbag_admin_session';
const CSRF_COOKIE = 'safarbag_admin_csrf';
const SESSION_SECONDS = 30 * 60;

function apiUrl(path: string): string {
  const base = (
    process.env.SAFARBAG_API_URL ?? 'http://localhost:3000/api/v1'
  ).replace(/\/+$/, '');
  return `${base}/${path}`;
}

function cookieOptions(httpOnly: boolean) {
  return {
    httpOnly,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'strict' as const,
    path: '/',
    maxAge: SESSION_SECONDS,
  };
}

async function readApiError(response: Response): Promise<string> {
  try {
    const body: unknown = await response.json();
    if (
      typeof body === 'object' &&
      body !== null &&
      'message' in body &&
      typeof body.message === 'string'
    ) {
      return body.message;
    }
  } catch {
    return 'La requête auprès de l’API a échoué.';
  }
  return 'La requête auprès de l’API a échoué.';
}

export async function GET() {
  const jar = await cookies();
  const token = jar.get(SESSION_COOKIE)?.value;
  if (!token) {
    return NextResponse.json({ message: 'Session absente.' }, { status: 401 });
  }
  try {
    const response = await fetch(apiUrl('admin/auth/me'), {
      headers: { authorization: `Bearer ${token}` },
      cache: 'no-store',
    });
    if (!response.ok) {
      const status =
        response.status === 401 || response.status === 403
          ? response.status
          : 502;
      const result = NextResponse.json(
        { message: await readApiError(response) },
        { status },
      );
      if (status === 401 || status === 403) {
        result.cookies.delete(SESSION_COOKIE);
        result.cookies.delete(CSRF_COOKIE);
      }
      return result;
    }
    return NextResponse.json(await response.json(), {
      headers: { 'Cache-Control': 'no-store' },
    });
  } catch {
    return NextResponse.json(
      { message: 'Impossible de joindre l’API SafarBag.' },
      { status: 502 },
    );
  }
}

export async function POST(request: NextRequest) {
  if (!isSameOrigin(request)) {
    return NextResponse.json({ message: 'Origine refusée.' }, { status: 403 });
  }
  let credentials: unknown;
  try {
    credentials = await request.json();
  } catch {
    return NextResponse.json({ message: 'Requête invalide.' }, { status: 400 });
  }
  if (
    typeof credentials !== 'object' ||
    credentials === null ||
    !('email' in credentials) ||
    !('password' in credentials) ||
    typeof credentials.email !== 'string' ||
    typeof credentials.password !== 'string'
  ) {
    return NextResponse.json({ message: 'Identifiants invalides.' }, { status: 400 });
  }

  try {
    const response = await fetch(apiUrl('admin/auth/login'), {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        email: credentials.email,
        password: credentials.password,
      }),
      cache: 'no-store',
    });
    if (!response.ok) {
      return NextResponse.json(
        { message: await readApiError(response) },
        { status: response.status },
      );
    }
    const result: unknown = await response.json();
    if (
      typeof result !== 'object' ||
      result === null ||
      !('token' in result) ||
      typeof result.token !== 'string' ||
      !('user' in result)
    ) {
      return NextResponse.json(
        { message: 'Réponse d’authentification invalide.' },
        { status: 502 },
      );
    }
    const csrfToken = randomBytes(32).toString('base64url');
    const responseBody = NextResponse.json(
      { user: result.user, csrfToken },
      { headers: { 'Cache-Control': 'no-store' } },
    );
    responseBody.cookies.set(SESSION_COOKIE, result.token, cookieOptions(true));
    responseBody.cookies.set(CSRF_COOKIE, csrfToken, cookieOptions(false));
    return responseBody;
  } catch {
    return NextResponse.json(
      { message: 'Impossible de joindre l’API SafarBag.' },
      { status: 502 },
    );
  }
}

export async function DELETE(request: NextRequest) {
  if (!isSameOrigin(request)) {
    return NextResponse.json({ message: 'Origine refusée.' }, { status: 403 });
  }
  const jar = await cookies();
  const csrfCookie = jar.get(CSRF_COOKIE)?.value;
  if (
    !csrfTokenMatches(csrfCookie, request.headers.get('x-csrf-token'))
  ) {
    return NextResponse.json(
      { message: 'Jeton de protection CSRF invalide.' },
      { status: 403 },
    );
  }

  const token = jar.get(SESSION_COOKIE)?.value;
  if (token) {
    try {
      const response = await fetch(apiUrl('admin/auth/logout'), {
        method: 'POST',
        headers: { authorization: `Bearer ${token}` },
        cache: 'no-store',
      });
      if (!response.ok && response.status !== 401) {
        return NextResponse.json(
          { message: await readApiError(response) },
          { status: response.status },
        );
      }
    } catch {
      return NextResponse.json(
        { message: 'Impossible de joindre l’API SafarBag.' },
        { status: 502 },
      );
    }
  }
  const response = NextResponse.json({ loggedOut: true });
  response.cookies.delete(SESSION_COOKIE);
  response.cookies.delete(CSRF_COOKIE);
  return response;
}
