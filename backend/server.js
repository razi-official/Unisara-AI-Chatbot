require('dotenv').config();

const cors = require('cors');
const express = require('express');
const rateLimit = require('express-rate-limit');
const OpenAI = require('openai');

const app = express();
const port = Number(process.env.PORT || 3000);
const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });
const dailyUsage = new Map();

const maxRequestsPerMinute = Number(process.env.MAX_REQUESTS_PER_MINUTE || 20);
const maxMessagesPerDay = Number(process.env.MAX_MESSAGES_PER_DAY || 100);
const allowedOrigins = (process.env.ALLOWED_ORIGINS || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(express.json({ limit: '64kb' }));
app.use(
  cors({
    origin(origin, callback) {
      if (!origin || allowedOrigins.length === 0 || allowedOrigins.includes(origin)) {
        callback(null, true);
        return;
      }

      callback(new Error('Origin is not allowed.'));
    },
  }),
);
app.use(
  rateLimit({
    windowMs: 60 * 1000,
    limit: maxRequestsPerMinute,
    standardHeaders: true,
    legacyHeaders: false,
  }),
);

app.get('/healthz', (_req, res) => {
  res.json({ ok: true });
});

app.post('/chat', async (req, res) => {
  if (!process.env.OPENAI_API_KEY) {
    res.status(500).json({ error: 'Server is missing OPENAI_API_KEY.' });
    return;
  }

  try {
    const identity = identifyRequester(req);
    if (!consumeDailyQuota(identity)) {
      res.status(429).json({ error: 'Daily message quota reached.' });
      return;
    }

    const messages = normalizeMessages(req.body.messages);
    if (messages.length === 0) {
      res.status(400).json({ error: 'At least one message is required.' });
      return;
    }

    const moderationText = messages.map((message) => message.content).join('\n');
    const moderation = await openai.moderations.create({
      model: process.env.MODERATION_MODEL || 'omni-moderation-latest',
      input: moderationText,
    });

    if (moderation.results.some((result) => result.flagged)) {
      res.status(400).json({ error: 'Message failed safety checks.' });
      return;
    }

    const completion = await openai.chat.completions.create({
      model: process.env.CHAT_MODEL || 'gpt-4o-mini',
      temperature: 0.7,
      messages: [
        {
          role: 'system',
          content: 'You are UniSara, a concise and helpful university assistant.',
        },
        ...messages,
      ],
    });

    res.json({
      reply: completion.choices[0]?.message?.content?.trim() || 'No response.',
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Chat service failed.' });
  }
});

function identifyRequester(req) {
  const token = req.headers.authorization?.replace(/^Bearer\s+/i, '');
  if (token) {
    return `token:${token.slice(-32)}`;
  }

  return `ip:${req.ip}`;
}

function consumeDailyQuota(identity) {
  const day = new Date().toISOString().slice(0, 10);
  const key = `${day}:${identity}`;
  const used = dailyUsage.get(key) || 0;
  if (used >= maxMessagesPerDay) {
    return false;
  }

  dailyUsage.set(key, used + 1);
  return true;
}

function normalizeMessages(rawMessages) {
  if (!Array.isArray(rawMessages)) {
    return [];
  }

  return rawMessages
    .slice(-12)
    .map((message) => ({
      role: message.role === 'assistant' ? 'assistant' : 'user',
      content: String(message.content || '').trim().slice(0, 4000),
    }))
    .filter((message) => message.content.length > 0);
}

app.listen(port, () => {
  console.log(`UniSara API listening on port ${port}`);
});
