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

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;

  try {
    if (req.method !== 'POST') {
      throw new HttpError(405, 'Method not allowed');
    }

    const payload = await readJson(req);
    const dailyQuestId = requireString(payload, 'dailyQuestId');
    const { userId, adminClient } = await authenticateRequest(req);

    const { data: quest, error: questError } = await adminClient
      .from('daily_quests')
      .select('id, title, xp_reward, coin_reward, target_count, is_active')
      .eq('id', dailyQuestId)
      .single();

    if (questError || !quest) {
      throw new HttpError(404, 'Daily quest not found');
    }

    if (!quest.is_active) {
      throw new HttpError(409, 'Daily quest is not active');
    }

    const today = new Date().toISOString().slice(0, 10);
    const now = new Date().toISOString();

    const { data: completion, error: completionError } = await adminClient
      .from('user_daily_quests')
      .upsert(
        {
          user_id: userId,
          daily_quest_id: quest.id,
          quest_on: today,
          progress_count: quest.target_count,
          completed_at: now,
          reward_claimed_at: now,
        },
        { onConflict: 'user_id,daily_quest_id,quest_on' },
      )
      .select('id, reward_claimed_at')
      .single();

    if (completionError || !completion) {
      throw new HttpError(
        500,
        'Unable to save daily quest completion',
        completionError,
      );
    }

    const reward = await awardLearningReward(adminClient, {
      userId,
      source: 'daily_quest',
      sourceId: completion.id,
      xp: quest.xp_reward,
      coins: quest.coin_reward,
      metadata: {
        dailyQuestId: quest.id,
        title: quest.title,
        questOn: today,
      },
    });

    await adminClient.from('notification_events').insert({
      user_id: userId,
      channel: 'in_app',
      title: 'Daily quest complete',
      body: `You earned ${quest.xp_reward} XP and ${quest.coin_reward} coins.`,
      metadata: {
        dailyQuestId: quest.id,
        completionId: completion.id,
      },
    });

    return jsonResponse({
      completion,
      reward: {
        xp: quest.xp_reward,
        coins: quest.coin_reward,
        reason: 'Daily quest complete',
      },
      wallet: reward,
    });
  } catch (error) {
    return errorResponse(error);
  }
});
