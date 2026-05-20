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

  return {
    userId: user.id,
    userClient,
    adminClient: createAdminClient(),
  };
}
