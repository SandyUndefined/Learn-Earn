import { handleCors } from '../_shared/cors.ts';
import {
  errorResponse,
  HttpError,
  jsonResponse,
  optionalObject,
  optionalString,
  readJson,
  requireInteger,
  requireString,
} from '../_shared/http.ts';
import { awardLearningReward } from '../_shared/rewards.ts';
import { authenticateRequest } from '../_shared/supabase.ts';

function calculateRewards(score: number, durationSeconds: number) {
  const scoreXp = Math.floor(score / 100);
  const focusBonus = durationSeconds >= 60 ? 5 : 0;
  const xp = Math.min(60, 10 + scoreXp + focusBonus);
  const coins = Math.min(25, 2 + Math.floor(score / 500));

  return { xp, coins };
}

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;

  try {
    if (req.method !== 'POST') {
      throw new HttpError(405, 'Method not allowed');
    }

    const payload = await readJson(req);
    const gameType = requireString(payload, 'gameType');
    const score = requireInteger(payload, 'score', { min: 0, max: 100000 });
    const durationSeconds = requireInteger(payload, 'durationSeconds', {
      min: 0,
      max: 7200,
    });
    const sessionId = optionalString(payload, 'sessionId');
    const metadata = optionalObject(payload, 'metadata');
    const { userId, adminClient } = await authenticateRequest(req);
    const rewards = calculateRewards(score, durationSeconds);

    const insertPayload: Record<string, unknown> = {
      user_id: userId,
      game_type: gameType,
      status: 'completed',
      score,
      duration_seconds: durationSeconds,
      xp_awarded: rewards.xp,
      coins_awarded: rewards.coins,
      completed_at: new Date().toISOString(),
      metadata,
    };

    if (sessionId) {
      insertPayload.id = sessionId;
    }

    const { data: session, error: sessionError } = await adminClient
      .from('game_sessions')
      .insert(insertPayload)
      .select('id, game_type, score, xp_awarded, coins_awarded, completed_at')
      .single();

    if (sessionError || !session) {
      throw new HttpError(500, 'Unable to save game session', sessionError);
    }

    const reward = await awardLearningReward(adminClient, {
      userId,
      source: 'game',
      sourceId: session.id,
      xp: rewards.xp,
      coins: rewards.coins,
      metadata: {
        gameType,
        score,
        durationSeconds,
      },
    });

    return jsonResponse({ session, reward });
  } catch (error) {
    return errorResponse(error);
  }
});
