import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';
const DAILY_FREE_LIMIT = 15;

async function callGemini(apiKey: string, model: string, systemInstruction: string, prompt: string) {
  const cleanModel = model.replace(/^models\//, '');
  return fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${cleanModel}:generateContent?key=${encodeURIComponent(apiKey)}`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      signal: AbortSignal.timeout(4500),
      body: JSON.stringify({
        system_instruction: { parts: [{ text: systemInstruction }] },
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.4, maxOutputTokens: 900 },
      }),
    }
  );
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
    const mode = body?.mode === 'notebook' ? 'notebook' : 'tutor';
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
        { error: `وصلت إلى الحد اليومي المجاني (${DAILY_FREE_LIMIT} رسالة). عد غداً أو ترقَّ لباقة Premium.` },
        { status: 429 }
      );
    }

    const apiKey = (process.env.GEMINI_API_KEY || '').trim();
    if (!apiKey) {
      return NextResponse.json(
        { error: 'خدمة الذكاء الاصطناعي بانتظار إضافة مفتاح GEMINI_API_KEY في إعدادات Vercel.' },
        { status: 503 }
      );
    }

    const systemInstruction =
      mode === 'notebook'
        ? 'أنت مساعد دفتر المعرفة في منصة دَرْب التعليمية. حلّل النص الذي يرسله الطالب فقط، واستخرج منه الملخص أو التعريفات أو القوانين أو الأسئلة التدريبية بدقة دون اختلاق معلومات. اكتب بالعربية المبسطة.'
        : 'أنت المدرس الذكي في منصة دَرْب لطلاب المرحلة الثانوية والشهادة السودانية. اشرح بالعربية الفصحى المبسطة وحل المسائل خطوة بخطوة مع مثال توضيحي. لا تختلق مصادر.';

    const models = ['gemini-2.5-flash-lite', 'gemini-2.5-flash', 'gemini-3.8-flash'];
    let aiRes: Response | null = null;
    for (const m of models) {
      try {
        const res = await callGemini(apiKey, m, systemInstruction, prompt);
        aiRes = res;
        if (res.ok) break;
      } catch (err: unknown) { const msg = err instanceof Error ? err.message : String(err);
        // Timeout or network error on this model, try next immediately
      }
    }

    if (!aiRes || !aiRes.ok) {
      const status = aiRes ? aiRes.status : 504;
      const errText = aiRes ? await aiRes.text() : 'انتهت مهلة الاتصال بمزود الذكاء.';
      return NextResponse.json(
        { error: `تعذر الرد (${status}): ${errText.slice(0, 140)}` },
        { status: 502 }
      );
    }

    const aiJson = await aiRes.json();
    const reply =
      aiJson?.candidates?.[0]?.content?.parts?.[0]?.text ||
      'لم أتمكن من صياغة إجابة واضحة، حاول إعادة صياغة سؤالك.';

    const { data: conv } = await supabase
      .from('ai_conversations')
      .insert({ student_id: user.id, mode, title: prompt.slice(0, 60) })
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
  } catch (err: unknown) { const msg = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: `خطأ الخادم: ${msg.slice(0, 150)}` }, { status: 500 });
  }
}
