import { corsHeaders } from './cors.ts';

export class HttpError extends Error {
  constructor(
    public readonly status: number,
    message: string,
    public readonly details?: unknown,
  ) {
    super(message);
  }
}

export function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
    },
  });
}

export function errorResponse(error: unknown): Response {
  if (error instanceof HttpError) {
    return jsonResponse(
      { error: error.message, details: error.details ?? null },
      error.status,
    );
  }

  console.error(error);
  return jsonResponse({ error: 'Unexpected server error' }, 500);
}

export async function readJson(req: Request): Promise<Record<string, unknown>> {
  const contentLength = Number(req.headers.get('Content-Length') ?? 0);
  const maxBodyBytes = 32 * 1024;

  if (contentLength > maxBodyBytes) {
    throw new HttpError(413, 'Request body is too large');
  }

  try {
    const text = await req.text();

    if (new TextEncoder().encode(text).length > maxBodyBytes) {
      throw new HttpError(413, 'Request body is too large');
    }

    const payload = JSON.parse(text);

    if (!payload || typeof payload !== 'object' || Array.isArray(payload)) {
      throw new HttpError(400, 'Request body must be a JSON object');
    }

    return payload as Record<string, unknown>;
  } catch (error) {
    if (error instanceof HttpError) {
      throw error;
    }

    throw new HttpError(400, 'Invalid JSON body');
  }
}

export function requireString(
  payload: Record<string, unknown>,
  field: string,
): string {
  const value = payload[field];

  if (typeof value !== 'string' || value.trim().length === 0) {
    throw new HttpError(400, `Missing required string field: ${field}`);
  }

  return value.trim();
}

export function optionalString(
  payload: Record<string, unknown>,
  field: string,
): string | null {
  const value = payload[field];

  if (value == null) {
    return null;
  }

  if (typeof value !== 'string' || value.trim().length === 0) {
    throw new HttpError(400, `Invalid string field: ${field}`);
  }

  return value.trim();
}

export function requireInteger(
  payload: Record<string, unknown>,
  field: string,
  options: { min?: number; max?: number } = {},
): number {
  const value = payload[field];

  if (!Number.isInteger(value)) {
    throw new HttpError(400, `Missing required integer field: ${field}`);
  }

  const numberValue = value as number;

  if (options.min != null && numberValue < options.min) {
    throw new HttpError(400, `${field} must be at least ${options.min}`);
  }

  if (options.max != null && numberValue > options.max) {
    throw new HttpError(400, `${field} must be at most ${options.max}`);
  }

  return numberValue;
}

export function optionalObject(
  payload: Record<string, unknown>,
  field: string,
): Record<string, unknown> {
  const value = payload[field];

  if (value == null) {
    return {};
  }

  if (typeof value !== 'object' || Array.isArray(value)) {
    throw new HttpError(400, `Invalid object field: ${field}`);
  }

  return value as Record<string, unknown>;
}
