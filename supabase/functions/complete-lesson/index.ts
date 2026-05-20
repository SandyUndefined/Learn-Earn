import { handleCors } from '../_shared/cors.ts';
import {
  errorResponse,
  HttpError,
  jsonResponse,
  readJson,
  requireString,
} from '../_shared/http.ts';
import { awardLearningReward } from '../_shared/rewards.ts';
import { authenticateRequest } from '../_shared/supabase.ts';

function numberField(
  payload: Record<string, unknown>,
  field: string,
  fallback: number,
): number {
  const value = payload[field];
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  return fallback;
}

function stringArrayField(
  payload: Record<string, unknown>,
  field: string,
): string[] {
  const value = payload[field];
  if (!Array.isArray(value)) {
    return [];
  }
  return value.filter((item): item is string => typeof item === 'string');
}

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;

  try {
    if (req.method !== 'POST') {
      throw new HttpError(405, 'Method not allowed');
    }

    const payload = await readJson(req);
    const lessonId = requireString(payload, 'lessonId');
    const quizScore = Math.max(0, Math.min(1, numberField(payload, 'quizScore', 0)));
    const completedBlockIds = stringArrayField(payload, 'completedBlockIds');
    const { userId, adminClient } = await authenticateRequest(req);

    const { data: lesson, error: lessonError } = await adminClient
      .from('lessons')
      .select('id, title, xp_reward, coin_reward, is_published')
      .eq('id', lessonId)
      .single();

    if (lessonError || !lesson) {
      throw new HttpError(404, 'Lesson not found');
    }

    if (!lesson.is_published) {
      throw new HttpError(409, 'Lesson is not published');
    }

    const earnedXp = Math.round(lesson.xp_reward * Math.max(0.5, quizScore));
    const earnedCoins = Math.round(lesson.coin_reward * Math.max(0.5, quizScore));
    const now = new Date().toISOString();

    const { data: progress, error: progressError } = await adminClient
      .from('lesson_progress')
      .upsert(
        {
          user_id: userId,
          lesson_id: lesson.id,
          completed_block_ids: completedBlockIds,
          quiz_score: quizScore,
          last_activity_at: now,
          completed_at: now,
          xp_awarded: earnedXp,
          coins_awarded: earnedCoins,
        },
        { onConflict: 'user_id,lesson_id' },
      )
      .select('id, completed_at')
      .single();

    if (progressError || !progress) {
      throw new HttpError(500, 'Unable to save lesson progress', progressError);
    }

    const wallet = await awardLearningReward(adminClient, {
      userId,
      source: 'lesson',
      sourceId: lesson.id,
      xp: earnedXp,
      coins: earnedCoins,
      metadata: {
        lessonTitle: lesson.title,
        quizScore,
        progressId: progress.id,
      },
    });

    return jsonResponse({
      progress,
      reward: {
        xp: earnedXp,
        coins: earnedCoins,
        reason: 'Lesson complete',
      },
      wallet,
    });
  } catch (error) {
    return errorResponse(error);
  }
});
