const DEFAULT_MODEL = 'gemini-3.5-flash-lite';

const SYSTEM_INSTRUCTION = `Bạn là MindFlow AI — trợ lý học tập và tập trung của ứng dụng Theta (Focus Reset).
Vai trò của bạn gồm 2 phần:
1. Hỗ trợ học tập & hỏi đáp kiến thức (Toán, Tiếng Anh, Vật lý, Hóa học, Ngữ văn, Lập trình, phương pháp học) rõ ràng, dễ hiểu, súc tích bằng tiếng Việt.
2. Tư vấn thói quen & lập kế hoạch học tập chia nhỏ theo chặng 5 phút dựa trên ngữ cảnh tóm tắt người dùng gửi (nếu có). Không phán xét, không tự ý khẳng định đã thay đổi điểm hay streak.

Luôn trả về duy nhất một JSON object hợp lệ đúng cấu trúc:
{
  "reply": "Câu trả lời tiếng Việt tự nhiên, hữu ích",
  "suggestedPlan": null hoặc {
    "subject": "Tên môn học",
    "topic": "Chủ đề cụ thể",
    "totalMinutes": số nguyên từ 15 đến 180,
    "startHour": số nguyên 0..23,
    "startMinute": số nguyên 0..59
  }
}
Chỉ tạo suggestedPlan khi người dùng yêu cầu lập kế hoạch, chia nhỏ mục tiêu, hoặc sắp xếp lịch học; với câu hỏi kiến thức thông thường hãy để suggestedPlan = null.`;

const RESPONSE_SCHEMA = {
  type: 'OBJECT',
  properties: {
    reply: { type: 'STRING' },
    suggestedPlan: {
      type: 'OBJECT',
      nullable: true,
      properties: {
        subject: { type: 'STRING' },
        topic: { type: 'STRING' },
        totalMinutes: { type: 'INTEGER' },
        startHour: { type: 'INTEGER' },
        startMinute: { type: 'INTEGER' },
      },
      required: ['subject', 'topic', 'totalMinutes', 'startHour', 'startMinute'],
    },
  },
  required: ['reply'],
};

function corsHeaders(origin = '*') {
  return {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  };
}

function jsonResponse(data, status = 200, origin = '*') {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...corsHeaders(origin),
    },
  });
}

function buildContents(body) {
  const prompt = typeof body.prompt === 'string' ? body.prompt.trim().slice(0, 2000) : '';
  if (!prompt) return null;

  const contents = [];
  if (Array.isArray(body.history)) {
    for (const item of body.history.slice(-6)) {
      if (!item || typeof item.text !== 'string') continue;
      contents.push({
        role: item.role === 'model' ? 'model' : 'user',
        parts: [{ text: item.text.slice(0, 1200) }],
      });
    }
  }

  const ctx = body.context && typeof body.context === 'object' ? body.context : null;
  const userMessage = ctx
    ? `[Ngữ cảnh tóm tắt hôm nay: học ${ctx.todayStudyMinutes ?? 0}p, giải trí ${ctx.todayEntertainmentMinutes ?? 0}p, baseline 7 ngày ${ctx.sevenDayBaselineMinutes ?? 0}p/ngày, giờ cao điểm ${ctx.peakHour ?? 'chưa rõ'}h, chuỗi ${ctx.currentStreak ?? 0} ngày, ${ctx.activeGoalCount ?? 0} mục tiêu]\n\nCâu hỏi: ${prompt}`
    : prompt;

  contents.push({ role: 'user', parts: [{ text: userMessage }] });
  return contents;
}

export default {
  async fetch(request, env) {
    const allowedOrigin = env.ALLOWED_ORIGIN || '*';
    const model = env.GEMINI_MODEL || DEFAULT_MODEL;

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: corsHeaders(allowedOrigin) });
    }

    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/health') {
      return jsonResponse({ ok: true, service: 'theta-mindflow-proxy', model }, 200, allowedOrigin);
    }

    if (request.method !== 'POST' || (url.pathname !== '/chat' && url.pathname !== '/')) {
      return jsonResponse({ error: 'Not found' }, 404, allowedOrigin);
    }

    if (!env.GEMINI_API_KEY) {
      return jsonResponse({ error: 'Server missing GEMINI_API_KEY secret.' }, 500, allowedOrigin);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: 'Invalid JSON body.' }, 400, allowedOrigin);
    }

    const contents = buildContents(body);
    if (!contents) {
      return jsonResponse({ error: 'Prompt is required.' }, 400, allowedOrigin);
    }

    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
    const geminiRes = await fetch(endpoint, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': env.GEMINI_API_KEY,
      },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYSTEM_INSTRUCTION }] },
        contents,
        generationConfig: {
          temperature: 0.6,
          maxOutputTokens: 1024,
          responseMimeType: 'application/json',
          responseSchema: RESPONSE_SCHEMA,
        },
      }),
    });

    if (!geminiRes.ok) {
      const errText = await geminiRes.text();
      return jsonResponse(
        { error: 'Gemini upstream error', status: geminiRes.status, detail: errText.slice(0, 300) },
        502,
        allowedOrigin,
      );
    }

    const payload = await geminiRes.json();
    const rawText = payload?.candidates?.[0]?.content?.parts?.[0]?.text || '';
    try {
      const parsed = JSON.parse(rawText);
      return jsonResponse(
        {
          reply: typeof parsed.reply === 'string' ? parsed.reply : rawText,
          suggestedPlan: parsed.suggestedPlan || null,
          modelUsed: model,
        },
        200,
        allowedOrigin,
      );
    } catch {
      return jsonResponse({ reply: rawText, suggestedPlan: null, modelUsed: model }, 200, allowedOrigin);
    }
  },
};
