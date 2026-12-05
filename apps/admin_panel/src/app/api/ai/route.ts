import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';
const DAILY_FREE_LIMIT = 30;

async function discoverGroqModels(apiKey: string): Promise<string[]> {
  try {
    const res = await fetch('https://api.groq.com/openai/v1/models', {
      headers: { Authorization: `Bearer ${apiKey}` },
      signal: AbortSignal.timeout(2500),
    });
    if (!res.ok) return [];
    const data = await res.json();
    const ids: string[] = (data?.data || [])
      .map((m: { id?: string }) => m.id || '')
      .filter((id: string) => id && !id.includes('whisper') && !id.includes('guard') && !id.includes('tts'));
    return ids.slice(0, 4);
  } catch {
    return [];
  }
}

async function callGemini(apiKey: string, model: string, systemInstruction: string, prompt: string): Promise<string | null> {
  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': apiKey },
        signal: AbortSignal.timeout(4500),
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts: [{ text: prompt }] }],
          generationConfig: { temperature: 0.35, maxOutputTokens: 1000 },
        }),
      }
    );
    if (!res.ok) return null;
    const data = await res.json();
    return data?.candidates?.[0]?.content?.parts?.[0]?.text || null;
  } catch {
    return null;
  }
}

async function callGroq(apiKey: string, model: string, systemInstruction: string, prompt: string): Promise<{ text: string | null; err: string }> {
  try {
    const res = await fetch('https://api.groq.com/openai/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
      },
      signal: AbortSignal.timeout(5500),
      body: JSON.stringify({
        model,
        messages: [
          { role: 'system', content: systemInstruction },
          { role: 'user', content: prompt },
        ],
        temperature: 0.35,
        max_tokens: 1000,
      }),
    });
    if (!res.ok) {
      const txt = await res.text();
      return { text: null, err: `${res.status}: ${txt.slice(0, 120)}` };
    }
    const data = await res.json();
    return { text: data?.choices?.[0]?.message?.content || null, err: '' };
  } catch (e: unknown) {
    return { text: null, err: e instanceof Error ? e.message : String(e) };
  }
}

export async function POST(req: NextRequest) {
  try {
    const authHeader = req.headers.get('authorization') || '';
    if (!authHeader.startsWith('Bearer ')) {
      return NextResponse.json({ error: 'يرجى تسجيل الدخول أولاً.' }, { status: 401 });
    }

    const supabase = createClient(SUPABASE_URL, SUPABASE_ANON, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: userErr } = await supabase.auth.getUser();
    if (userErr || !user) {
      return NextResponse.json({ error: 'جلسة غير صالحة، أعد تسجيل الدخول.' }, { status: 401 });
    }

    const body = await req.json();
    const prompt = (body?.prompt || '').toString().trim();
    const rawMode = (body?.mode || 'tutor').toString();
    const mode = ['tutor', 'notebook', 'translate', 'irab'].includes(rawMode) ? rawMode : 'tutor';
    const subjectName = (body?.subject || '').toString().trim();

    if (!prompt) {
      return NextResponse.json({ error: 'يرجى كتابة سؤالك أو النص أولاً.' }, { status: 400 });
    }

    const startOfDay = new Date();
    startOfDay.setUTCHours(0, 0, 0, 0);
    const { count } = await supabase
      .from('ai_messages')
      .select('id', { count: 'exact', head: true })
      .eq('student_id', user.id)
      .eq('sender', 'student')
      .gte('created_at', startOfDay.toISOString());

    const used = count ?? 0;
    if (used >= DAILY_FREE_LIMIT) {
      return NextResponse.json(
        { error: `وصلت إلى الحد اليومي (${DAILY_FREE_LIMIT} سؤالاً يومياً). عد غداً للمتابعة.` },
        { status: 429 }
      );
    }

    const groqKey = (process.env.GROQ_API_KEY || '').trim();
    const geminiKey = (process.env.GEMINI_API_KEY || '').trim();
    if (!groqKey && !geminiKey) {
      return NextResponse.json(
        { error: 'يرجى إضافة مفتاح GROQ_API_KEY أو GEMINI_API_KEY في إعدادات Vercel.' },
        { status: 503 }
      );
    }

    let systemInstruction = '';
    if (mode === 'notebook') {
      systemInstruction =
        'أنت مساعد دفتر المعرفة في منصة دَرْب التعليمية. حلّل النص الذي يرسله الطالب فقط، واستخرج منه الملخص أو التعريفات أو القوانين أو الأسئلة التدريبية بدقة دون اختلاق معلومات. اكتب بالعربية الفصحى المبسطة.';
    } else if (mode === 'translate') {
      systemInstruction =
        'أنت المترجم الأكاديمي في منصة دَرْب لطلاب الشهادة السودانية. ترجم النص بدقة واحترافية (من الإنجليزية إلى العربية أو العكس حسب لغة النص)، ثم أضف تحت الترجمة: 1) زمن الجملة أو نوع التركيب، 2) شرح أهم 3 مفردات صعبة في النص.';
    } else if (mode === 'irab') {
      systemInstruction =
        'أنت أستاذ النحو والإعراب في منصة دَرْب لطلاب الشهادة السودانية. أعرب الجملة التي يدخلها الطالب إعراباً تفصيلياً دقيقاً كلمةً بكلمة (نوع الكلمة، موقعها الإعرابي، حالتها، علامة الإعراب، والتفسير النحوي)، مع بيان محل الجمل من الإعراب إن وجدت، بأسلوب منظم وواضح.';
    } else {
      const subScope = subjectName ? `في مادة (${subjectName}) ` : '';
      systemInstruction =
        `أنت المعلم الذكي في منصة دَرْب لطلاب الشهادة السودانية ${subScope}. التزم التزاماً تاماً بالمنهج السوداني المقرر، واشرح بالعربية الفصحى المبسطة بخطوات منظمة مع الأدلة أو القوانين والأمثلة التوضيحية. إذا كان السؤال خارج المنهج نبه الطالب بلطف. لا تختلق مصادر.`;
    }

    let reply: string | null = null;
    let lastErr = '';
    if (groqKey) {
      const candidates = ['llama-3.3-70b-versatile', 'llama-3.1-8b-instant'];
      for (const gm of candidates) {
        const g = await callGroq(groqKey, gm, systemInstruction, prompt);
        if (g.text) { reply = g.text; break; }
        lastErr = g.err;
      }
      if (!reply) {
        const discovered = await discoverGroqModels(groqKey);
        for (const gm of discovered) {
          if (candidates.includes(gm)) continue;
          const g = await callGroq(groqKey, gm, systemInstruction, prompt);
          if (g.text) { reply = g.text; break; }
          lastErr = g.err;
        }
      }
    }
    if (!reply && geminiKey) {
      for (const m of ['gemini-2.5-flash', 'gemini-2.5-flash-lite', 'gemini-2.0-flash']) {
        reply = await callGemini(geminiKey, m, systemInstruction, prompt);
        if (reply) break;
      }
    }

    if (!reply) {
      return NextResponse.json(
        { error: `تعذر الرد (${lastErr || 'تأكد من صحة مفاتيح الذكاء الاصطناعي في Vercel'})` },
        { status: 503 }
      );
    }

    const dbMode = mode === 'notebook' ? 'notebook' : 'tutor';
    const { data: conv } = await supabase
      .from('ai_conversations')
      .insert({ student_id: user.id, mode: dbMode, title: prompt.slice(0, 60) })
      .select('id')
      .single();

    if (conv?.id) {
      await supabase.from('ai_messages').insert([
        { conversation_id: conv.id, student_id: user.id, sender: 'student', content: prompt },
        { conversation_id: conv.id, student_id: user.id, sender: 'assistant', content: reply },
      ]);
    }

    return NextResponse.json({
      reply,
      remaining_today: Math.max(0, DAILY_FREE_LIMIT - (used + 1)),
    });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: `خطأ الخادم: ${msg.slice(0, 150)}` }, { status: 500 });
  }
}
