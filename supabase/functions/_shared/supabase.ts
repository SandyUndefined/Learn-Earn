import { createClient } from 'jsr:@supabase/supabase-js@2';
import { HttpError } from './http.ts';

export type AuthenticatedRequest = {
  userId: string;
  userClient: ReturnType<typeof createClient>;
  adminClient: ReturnType<typeof createClient>;
};

function requiredEnv(name: string): string {
  const value = Deno.env.get(name);

  if (!value) {
    throw new HttpError(500, `Missing required environment variable: ${name}`);
  }

  return value;
}

export function createAdminClient(): ReturnType<typeof createClient> {
  return createClient(
    requiredEnv('SUPABASE_URL'),
    requiredEnv('SUPABASE_SERVICE_ROLE_KEY'),
    {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    },
  );
}

export async function authenticateRequest(
  req: Request,
): Promise<AuthenticatedRequest> {
  const authorization = req.headers.get('Authorization');

  if (!authorization) {
    throw new HttpError(401, 'Missing Authorization header');
  }

  const userClient = createClient(
    requiredEnv('SUPABASE_URL'),
    requiredEnv('SUPABASE_ANON_KEY'),
    {
      global: {
        headers: { Authorization: authorization },
      },
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    },
  );

  const {
    data: { user },
    error,
  } = await userClient.auth.getUser();

  if (error || !user) {
    throw new HttpError(401, 'Invalid or expired session');
  }

  const adminClient = createAdminClient();
  await enforceRateLimit(req, adminClient, user.id);

  return {
    userId: user.id,
    userClient,
    adminClient,
  };
}

async function enforceRateLimit(
  req: Request,
  adminClient: ReturnType<typeof createClient>,
  userId: string,
): Promise<void> {
  const url = new URL(req.url);
  const action = url.pathname.split('/').filter(Boolean).pop() ??
    'edge_function';
  const limit = parsePositiveInteger(Deno.env.get('RATE_LIMIT_PER_MINUTE'), 60);

  const { data, error } = await adminClient.rpc('check_rate_limit', {
    p_identifier: userId,
    p_action: action,
    p_limit: limit,
    p_window_seconds: 60,
  });

  if (error) {
    console.error('Rate limit check failed', error);
    throw new HttpError(503, 'Rate limit protection is unavailable');
  }

  if (data !== true) {
    throw new HttpError(429, 'Too many requests. Please try again soon.');
  }
}

function parsePositiveInteger(value: string | undefined, fallback: number) {
  const parsed = Number(value);
  return Number.isInteger(parsed) && parsed > 0 ? parsed : fallback;
}
