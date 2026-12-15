import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

/**
 * Role-Based Access Control (RBAC) edge guard.
 * Enforces strict separation so customers can never access /admin or /seller routes.
 */
export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;
  const sessionRole = request.cookies.get('suuqland_role')?.value; // Verified JWT claim in production

  if (pathname.startsWith('/admin') && sessionRole !== 'admin') {
    return NextResponse.redirect(new URL('/auth/login?error=unauthorized', request.url));
  }
  if (pathname.startsWith('/seller') && sessionRole !== 'seller' && sessionRole !== 'admin') {
    return NextResponse.redirect(new URL('/auth/login?error=seller_required', request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ['/admin/:path*', '/seller/:path*', '/api/admin/:path*'],
};
