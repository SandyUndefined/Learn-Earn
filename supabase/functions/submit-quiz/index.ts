import { handleCors } from '../_shared/cors.ts';
import {
  errorResponse,
  HttpError,
  jsonResponse,
  readJson,
  requireInteger,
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
    const quizId = requireString(payload, 'quizId');
    const selectedOption = requireInteger(payload, 'selectedOption', {
      min: 0,
      max: 20,
    });
    const { userId, adminClient } = await authenticateRequest(req);

    const { data: quiz, error: quizError } = await adminClient
      .from('quizzes')
      .select('id, lesson_id, xp_reward, coin_reward, is_active')
      .eq('id', quizId)
      .single();

    if (quizError || !quiz) {
      throw new HttpError(404, 'Quiz not found');
    }

    if (!quiz.is_active) {
      throw new HttpError(409, 'Quiz is not active');
    }

    const { data: answer, error: answerError } = await adminClient
      .from('quiz_answers')
      .select('correct_option, explanation')
      .eq('quiz_id', quizId)
      .single();

    if (answerError || !answer) {
      throw new HttpError(500, 'Quiz answer key is not configured');
    }

    const isCorrect = answer.correct_option === selectedOption;
    const xpAwarded = isCorrect ? quiz.xp_reward : 0;
    const coinsAwarded = isCorrect ? quiz.coin_reward : 0;
    const reward = isCorrect
      ? await awardLearningReward(adminClient, {
          userId,
          source: 'quiz',
          sourceId: quiz.id,
          xp: xpAwarded,
          coins: coinsAwarded,
          metadata: {
            lessonId: quiz.lesson_id,
            selectedOption,
          },
        })
      : null;

    const { data: attempt, error: attemptError } = await adminClient
      .from('quiz_attempts')
      .insert({
        user_id: userId,
        quiz_id: quizId,
        selected_option: selectedOption,
        is_correct: isCorrect,
        xp_awarded: reward ? xpAwarded : 0,
        coins_awarded: reward ? coinsAwarded : 0,
      })
      .select('id, created_at')
      .single();

    if (attemptError) {
      throw new HttpError(500, 'Unable to save quiz attempt', attemptError);
    }

    return jsonResponse({
      attempt,
      isCorrect,
      explanation: answer.explanation,
      reward,
    });
  } catch (error) {
    return errorResponse(error);
  }
});
