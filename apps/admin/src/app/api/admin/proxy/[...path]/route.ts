import { cookies } from 'next/headers';
import { NextRequest, NextResponse } from 'next/server';
import { csrfTokenMatches, isSameOrigin } from '@/lib/security';

const SESSION_COOKIE = 'safarbag_admin_session';
const CSRF_COOKIE = 'safarbag_admin_csrf';
const ALLOWED_ROOTS = new Set([
  'identity',
  'reports',
  'review-reports',
  'disputes',
  'suspensions',
  'audit',
]);

function apiUrl(path: string, search: string): string {
  const base = (
    process.env.SAFARBAG_API_URL ?? 'http://localhost:3000/api/v1'
  ).replace(/\/+$/, '');
  return `${base}/admin/${path}${search}`;
}

async function proxy(
  request: NextRequest,
  context: { params: Promise<{ path: string[] }> },
) {
  const { path } = await context.params;
  if (
    path.length === 0 ||
    !ALLOWED_ROOTS.has(path[0]) ||
    path.some((part) => !/^[a-zA-Z0-9-]+$/.test(part))
  ) {
    return NextResponse.json({ message: 'Route inconnue.' }, { status: 404 });
  }
  if (!['GET', 'POST', 'DELETE'].includes(request.method)) {
    return NextResponse.json({ message: 'Méthode refusée.' }, { status: 405 });
  }

  const jar = await cookies();
  const token = jar.get(SESSION_COOKIE)?.value;
  if (!token) {
    return NextResponse.json({ message: 'Session absente.' }, { status: 401 });
  }
  if (request.method !== 'GET') {
    if (!isSameOrigin(request)) {
      return NextResponse.json({ message: 'Origine refusée.' }, { status: 403 });
    }
    if (
      !csrfTokenMatches(
        jar.get(CSRF_COOKIE)?.value,
        request.headers.get('x-csrf-token'),
      )
    ) {
      return NextResponse.json(
        { message: 'Jeton de protection CSRF invalide.' },
        { status: 403 },
      );
    }
  }

  const headers = new Headers({
    authorization: `Bearer ${token}`,
    accept: 'application/json',
  });
  const contentType = request.headers.get('content-type');
  if (contentType) headers.set('content-type', contentType);
  const body = request.method === 'GET' ? undefined : await request.text();

  try {
    const response = await fetch(
      apiUrl(path.map(encodeURIComponent).join('/'), request.nextUrl.search),
      {
        method: request.method,
        headers,
        body,
        cache: 'no-store',
        redirect: 'error',
      },
    );
    const responseBody = await response.text();
    const result = new NextResponse(responseBody, {
      status: response.status,
      headers: {
        'Cache-Control': 'no-store',
        'Content-Type':
          response.headers.get('content-type') ?? 'application/json',
      },
    });
    if (response.status === 401) {
      result.cookies.delete(SESSION_COOKIE);
      result.cookies.delete(CSRF_COOKIE);
    }
    return result;
  } catch {
    return NextResponse.json(
      { message: 'Impossible de joindre l’API SafarBag.' },
      { status: 502 },
    );
  }
}

export const GET = proxy;
export const POST = proxy;
export const DELETE = proxy;
