import http from 'node:http';

const PORT = Number(process.env.PORT || 8787);
const MODEL = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
const API_KEY = process.env.GEMINI_API_KEY || '';
const ALLOWED_ORIGIN = process.env.ALLOWED_ORIGIN || '*';
const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX = 20;

const rateBuckets = new Map();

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

function isRateLimited(ip) {
  const now = Date.now();
  const entry = rateBuckets.get(ip);
  if (!entry || now - entry.windowStart > RATE_LIMIT_WINDOW_MS) {
    rateBuckets.set(ip, { windowStart: now, count: 1 });
    return false;
  }
  entry.count += 1;
  return entry.count > RATE_LIMIT_MAX;
}

function writeJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': ALLOWED_ORIGIN,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  });
  res.end(JSON.stringify(data));
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > 64 * 1024) {
        reject(new Error('Payload too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'));
      } catch (e) {
        reject(e);
      }
    });
    req.on('error', reject);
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

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': ALLOWED_ORIGIN,
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    });
    res.end();
    return;
  }

  const path = (req.url || '/').split('?')[0];
  if (req.method === 'GET' && path === '/health') {
    writeJson(res, 200, { ok: true, service: 'theta-mindflow-proxy', model: MODEL });
    return;
  }

  if (req.method !== 'POST' || (path !== '/chat' && path !== '/')) {
    writeJson(res, 404, { error: 'Not found' });
    return;
  }

  if (!API_KEY) {
    writeJson(res, 500, { error: 'Missing GEMINI_API_KEY environment variable.' });
    return;
  }

  const ip = req.socket.remoteAddress || 'unknown';
  if (isRateLimited(ip)) {
    writeJson(res, 429, { error: 'Too many requests, please slow down.' });
    return;
  }

  let body;
  try {
    body = await readJsonBody(req);
  } catch {
    writeJson(res, 400, { error: 'Invalid JSON body.' });
    return;
  }

  const contents = buildContents(body);
  if (!contents) {
    writeJson(res, 400, { error: 'Prompt is required.' });
    return;
  }

  try {
    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(MODEL)}:generateContent`;
    const upstream = await fetch(endpoint, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': API_KEY,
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

    if (!upstream.ok) {
      const errText = await upstream.text();
      writeJson(res, 502, {
        error: 'Gemini upstream error',
        status: upstream.status,
        detail: errText.slice(0, 300),
      });
      return;
    }

    const payload = await upstream.json();
    const rawText = payload?.candidates?.[0]?.content?.parts?.[0]?.text || '';
    try {
      const parsed = JSON.parse(rawText);
      writeJson(res, 200, {
        reply: typeof parsed.reply === 'string' ? parsed.reply : rawText,
        suggestedPlan: parsed.suggestedPlan || null,
        modelUsed: MODEL,
      });
    } catch {
      writeJson(res, 200, { reply: rawText, suggestedPlan: null, modelUsed: MODEL });
    }
  } catch (err) {
    writeJson(res, 500, { error: String(err) });
  }
});

server.listen(PORT, () => {
  console.log(`Theta MindFlow proxy listening on http://localhost:${PORT}/chat (model: ${MODEL})`);
});
