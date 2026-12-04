import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';
const DAILY_FREE_LIMIT = 15;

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

    // Check daily quota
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

    const apiKey = process.env.GEMINI_API_KEY;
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

    const aiRes = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts: [{ text: prompt }] }],
          generationConfig: { temperature: 0.4, maxOutputTokens: 1200 },
        }),
      }
    );

    if (!aiRes.ok) {
      return NextResponse.json({ error: 'تعذر الحصول على رد من مزود الذكاء الاصطناعي حالياً.' }, { status: 502 });
    }

    const aiJson = await aiRes.json();
    const reply =
      aiJson?.candidates?.[0]?.content?.parts?.[0]?.text ||
      'لم أتمكن من صياغة إجابة واضحة، حاول إعادة صياغة سؤالك.';

    // Save conversation & messages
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
