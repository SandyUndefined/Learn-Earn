import { HttpError } from './http.ts';

type SupabaseClient = {
  rpc: (fn: string, args: Record<string, unknown>) => Promise<{
    data: unknown;
    error: { message: string; details?: string } | null;
  }>;
};

export async function awardLearningReward(
  adminClient: SupabaseClient,
  input: {
    userId: string;
    source: 'lesson' | 'quiz' | 'game' | 'daily_quest' | 'streak' | 'admin';
    sourceId: string;
    xp: number;
    coins: number;
    metadata?: Record<string, unknown>;
  },
): Promise<unknown> {
  const { data, error } = await adminClient.rpc('award_learning_reward', {
    p_user_id: input.userId,
    p_source: input.source,
    p_source_id: input.sourceId,
    p_xp: input.xp,
    p_coins: input.coins,
    p_metadata: input.metadata ?? {},
  });

  if (error) {
    throw new HttpError(500, 'Unable to award reward', error);
  }

  return data;
}
