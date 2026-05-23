import { NextRequest, NextResponse } from "next/server";

const windowMs = 60_000;
const maxRequestsPerWindow = Number(
  process.env.WEB_RATE_LIMIT_PER_MINUTE ?? 180,
);
const requestBuckets = new Map<string, { count: number; resetAt: number }>();

export function proxy(request: NextRequest) {
  const rateLimit = checkRateLimit(request);

  if (!rateLimit.allowed) {
    const response = new NextResponse("Too many requests", { status: 429 });
    applySecurityHeaders(response);
    response.headers.set("Retry-After", rateLimit.retryAfterSeconds.toString());
    return response;
  }

  const response = NextResponse.next();
  applySecurityHeaders(response);
  return response;
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico).*)"],
};

function checkRateLimit(request: NextRequest) {
  const now = Date.now();
  const identifier = clientIdentifier(request);
  const current = requestBuckets.get(identifier);

  if (!current || current.resetAt <= now) {
    requestBuckets.set(identifier, { count: 1, resetAt: now + windowMs });
    return { allowed: true, retryAfterSeconds: 0 };
  }

  current.count += 1;

  if (current.count > maxRequestsPerWindow) {
    return {
      allowed: false,
      retryAfterSeconds: Math.ceil((current.resetAt - now) / 1000),
    };
  }

  return { allowed: true, retryAfterSeconds: 0 };
}

function clientIdentifier(request: NextRequest) {
  return (
    request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ||
    request.headers.get("x-real-ip") ||
    "local"
  );
}

function applySecurityHeaders(response: NextResponse) {
  response.headers.set("X-Frame-Options", "DENY");
  response.headers.set("X-Content-Type-Options", "nosniff");
  response.headers.set("Referrer-Policy", "strict-origin-when-cross-origin");
  response.headers.set("X-Robots-Tag", "noindex, nofollow");
  response.headers.set(
    "Permissions-Policy",
    "camera=(), microphone=(), geolocation=(), payment=()",
  );
  response.headers.set(
    "Content-Security-Policy",
    [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline' 'unsafe-eval'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data: blob:",
      "font-src 'self' data:",
      "connect-src 'self' https://*.supabase.co wss://*.supabase.co",
      "frame-ancestors 'none'",
      "base-uri 'self'",
      "form-action 'self'",
    ].join("; "),
  );
}
