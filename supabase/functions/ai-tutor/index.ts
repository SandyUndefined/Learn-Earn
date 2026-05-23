import { handleCors } from '../_shared/cors.ts';
import {
  errorResponse,
  HttpError,
  jsonResponse,
  optionalString,
  readJson,
  requireString,
} from '../_shared/http.ts';
import { authenticateRequest } from '../_shared/supabase.ts';

type TutorIntent =
  | 'ask_question'
  | 'explain_concept'
  | 'generate_quiz'
  | 'coaching';

const blockedPatterns = [
  /crypto|bitcoin|nft/i,
  /gambl(e|ing)|betting|casino/i,
  /loan shark|payday loan/i,
  /stock tip|guaranteed return|double your money/i,
  /password|upi pin|otp/i,
  /adult|dating|violence|self harm|suicide/i,
];

const fallbackReplies: Record<TutorIntent, string> = {
  ask_question:
    'Great question. Money Mentor can explain this in simple English + Hinglish: first understand the goal, then compare needs, wants, saving, and safety. Thoda socho: is this useful now, or can it wait?',
  explain_concept:
    'Here is a simple explanation: a need is something important, a want is something nice-to-have. Smart money choice means pehle need, phir saving, then want if budget allows.',
  generate_quiz:
    'Mini quiz: Mira has Rs. 100. She needs a notebook for Rs. 60 and wants stickers for Rs. 50. What should she buy first? A) Notebook B) Stickers C) Spend all. Correct answer: A.',
  coaching:
    'You are building a strong money habit. Aaj ka goal simple rakho: one lesson, one smart choice, and one small saving. Small steps compound, bilkul streak ki tarah.',
};

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;

  try {
    if (req.method !== 'POST') {
      throw new HttpError(405, 'Method not allowed');
    }

    const payload = await readJson(req);
    const message = requireString(payload, 'message').slice(0, 1000);
    const sessionId = optionalString(payload, 'sessionId');
    const intent = parseIntent(optionalString(payload, 'intent'));
    const { userId, adminClient } = await authenticateRequest(req);
    const safetyFlags = safetyFlagsFor(message);

    const session = sessionId
      ? await findSession(adminClient, sessionId, userId)
      : await createSession(adminClient, userId, message);

    await adminClient.from('ai_tutor_messages').insert({
      session_id: session.id,
      user_id: userId,
      role: 'user',
      intent,
      content: message,
      safety_flags: safetyFlags,
    });

    const reply = safetyFlags.length > 0
      ? safeRefusal()
      : await generateTutorReply({
          message,
          intent,
          recentMessages: await recentMessages(adminClient, session.id, userId),
        });

    const { data: assistantMessage, error: assistantError } = await adminClient
      .from('ai_tutor_messages')
      .insert({
        session_id: session.id,
        user_id: userId,
        role: 'assistant',
        intent,
        content: reply,
        safety_flags: safetyFlags,
        metadata: {
          model: Deno.env.get('GEMINI_MODEL') ?? 'gemini-2.5-flash',
          language: 'en_hinglish',
        },
      })
      .select('id, content, created_at')
      .single();

    if (assistantError || !assistantMessage) {
      throw new HttpError(500, 'Unable to save AI tutor reply', assistantError);
    }

    return jsonResponse({
      sessionId: session.id,
      message: assistantMessage,
      safetyFlags,
    });
  } catch (error) {
    return errorResponse(error);
  }
});

function parseIntent(value: string | null): TutorIntent {
  if (
    value === 'ask_question' ||
    value === 'explain_concept' ||
    value === 'generate_quiz' ||
    value === 'coaching'
  ) {
    return value;
  }

  return 'ask_question';
}

function safetyFlagsFor(message: string): string[] {
  const flags: string[] = [];
  for (const pattern of blockedPatterns) {
    if (pattern.test(message)) {
      flags.push('restricted_topic');
      break;
    }
  }

  if (message.length > 1000) {
    flags.push('too_long');
  }

  return flags;
}

function safeRefusal(): string {
  return 'I can help with kid-safe money learning, but not with private PINs, risky investing tips, gambling, loans, or adult topics. Let us try a safe finance question like saving, budgeting, needs vs wants, or scam awareness.';
}

async function findSession(
  adminClient: any,
  sessionId: string,
  userId: string,
): Promise<{ id: string }> {
  const { data, error } = await adminClient
    .from('ai_tutor_sessions')
    .select('id')
    .eq('id', sessionId)
    .eq('user_id', userId)
    .single();

  if (error || !data) {
    throw new HttpError(404, 'AI tutor session not found');
  }

  return data;
}

async function createSession(
  adminClient: any,
  userId: string,
  message: string,
): Promise<{ id: string }> {
  const { data, error } = await adminClient
    .from('ai_tutor_sessions')
    .insert({
      user_id: userId,
      title: titleFor(message),
      language: 'en_hinglish',
    })
    .select('id')
    .single();

  if (error || !data) {
    throw new HttpError(500, 'Unable to create AI tutor session', error);
  }

  return data;
}

async function recentMessages(
  adminClient: any,
  sessionId: string,
  userId: string,
): Promise<Array<{ role: string; content: string }>> {
  const { data } = await adminClient
    .from('ai_tutor_messages')
    .select('role, content')
    .eq('session_id', sessionId)
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .limit(6);

  return Array.isArray(data) ? data.reverse() : [];
}

async function generateTutorReply(input: {
  message: string;
  intent: TutorIntent;
  recentMessages: Array<{ role: string; content: string }>;
}): Promise<string> {
  const apiKey = Deno.env.get('GEMINI_API_KEY');
  if (!apiKey) {
    return fallbackReplies[input.intent];
  }

  const model = Deno.env.get('GEMINI_MODEL') ?? 'gemini-2.5-flash';
  const response = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      body: JSON.stringify({
        systemInstruction: {
          parts: [{ text: systemPrompt(input.intent) }],
        },
        contents: [
          ...input.recentMessages.map((item) => ({
            role: item.role === 'assistant' ? 'model' : 'user',
            parts: [{ text: item.content }],
          })),
          {
            role: 'user',
            parts: [{ text: input.message }],
          },
        ],
        generationConfig: {
          temperature: input.intent === 'generate_quiz' ? 0.55 : 0.35,
          maxOutputTokens: 420,
        },
        safetySettings: [
          { category: 'HARM_CATEGORY_HARASSMENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
          { category: 'HARM_CATEGORY_HATE_SPEECH', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
          { category: 'HARM_CATEGORY_SEXUALLY_EXPLICIT', threshold: 'BLOCK_LOW_AND_ABOVE' },
          { category: 'HARM_CATEGORY_DANGEROUS_CONTENT', threshold: 'BLOCK_LOW_AND_ABOVE' },
        ],
      }),
    },
  );

  if (!response.ok) {
    console.error(await response.text());
    return fallbackReplies[input.intent];
  }

  const json = await response.json();
  const text = json?.candidates?.[0]?.content?.parts
    ?.map((part: { text?: string }) => part.text ?? '')
    .join('')
    .trim();

  return text || fallbackReplies[input.intent];
}

function systemPrompt(intent: TutorIntent): string {
  return `
You are Money Mentor, a child-safe finance tutor for Indian children aged 9-13.
Use English + light Hinglish naturally. Keep answers short, warm, and practical.
Allowed topics: saving, budgeting, needs vs wants, digital payment safety, scams, basic investing concepts, quizzes, motivation.
Do not give personalized investment advice, stock tips, crypto advice, loan advice, gambling content, requests for passwords, OTPs, UPI PINs, or adult topics.
Never ask for personal data. Tell the child to ask a parent for real money decisions.
Intent: ${intent}.
For quizzes, output 1-3 multiple-choice questions with answers and brief explanations.
`;
}

function titleFor(message: string): string {
  const words = message.trim().split(/\s+/).slice(0, 6).join(' ');
  return words.length > 0 ? words : 'Money Mentor chat';
}
