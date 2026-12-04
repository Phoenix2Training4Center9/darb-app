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
      body: JSON.stringify({
        system_instruction: { parts: [{ text: systemInstruction }] },
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.4, maxOutputTokens: 1200 },
      }),
    }
  );
}

async function discoverModels(apiKey: string): Promise<string[]> {
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models?key=${encodeURIComponent(apiKey)}`,
    { headers: { 'x-goog-api-key': apiKey } }
  );
  if (!res.ok) return [];
  const data = await res.json();
  const models = (data?.models || []) as Array<{ name?: string; supportedGenerationMethods?: string[] }>;
  return models
    .filter(
      (m) =>
        m.name &&
        (m.name.includes('flash') || m.name.includes('pro')) &&
        !m.name.includes('tts') &&
        !m.name.includes('image') &&
        Array.isArray(m.supportedGenerationMethods) &&
        m.supportedGenerationMethods.includes('generateContent')
    )
    .map((m) => m.name!);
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
        ? 'أنت مساعد دفتر المعرفة في منصة دَرْب التعليمية. حلّل النص أو الملاحظات التي يرسلها الطالب فقط، واستخرج منها الملخص أو التعريفات أو القوانين أو الأسئلة التدريبية بدقة دون اختلاق معلومات غير موجودة في النص. اكتب بلغة عربية فصحى مبسطة وواضحة.'
        : 'أنت المدرس الذكي في منصة دَرْب التعليمية لطلاب المرحلة الثانوية والشهادة السودانية. اشرح المفاهيم بلغة عربية فصحى مبسطة، وحل المسائل العلمية والرياضية خطوة بخطوة، وقدم مثالاً توضيحياً عند الحاجة. إذا لم تكن متأكداً من معلومة أو منهج محدد فاذكر ذلك بوضوح ولا تختلق مصادر.';

    let aiRes = await callGemini(apiKey, 'gemini-3.8-flash', systemInstruction, prompt);
    if (!aiRes.ok) {
      const candidates = await discoverModels(apiKey);
      for (const m of candidates.slice(0, 5)) {
        if (m.includes('gemini-3.8-flash')) continue;
        aiRes = await callGemini(apiKey, m, systemInstruction, prompt);
        if (aiRes.ok) break;
      }
    }

    if (!aiRes.ok) {
      const errText = await aiRes.text();
      return NextResponse.json(
        { error: `خطأ من مزود الذكاء (${aiRes.status}): ${errText.slice(0, 180)}` },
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
  } catch {
    return NextResponse.json({ error: 'حدث خطأ غير متوقع في الخادم.' }, { status: 500 });
  }
}
