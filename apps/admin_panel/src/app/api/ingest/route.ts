import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';

export async function POST(req: NextRequest) {
  try {
    const authHeader = req.headers.get('authorization') || '';
    if (!authHeader.startsWith('Bearer ')) {
      return NextResponse.json({ error: 'غير مصرح.' }, { status: 401 });
    }
    const supabase = createClient(SUPABASE_URL, SUPABASE_ANON, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return NextResponse.json({ error: 'جلسة غير صالحة.' }, { status: 401 });

    const { data: prof } = await supabase.from('profiles').select('role').eq('id', user.id).single();
    if (!prof || !['super_admin', 'content_manager', 'teacher', 'moderator'].includes(prof.role)) {
      return NextResponse.json({ error: 'صلاحيات الإدارة مطلوبة.' }, { status: 403 });
    }

    const body = await req.json();
    const subjectName = (body?.subjectName || '').toString().trim();
    const unitTitle = (body?.unitTitle || '').toString().trim();
    const rawText = (body?.rawText || '').toString().trim().slice(0, 14000);
    const pageImages: string[] = Array.isArray(body?.pageImages) ? body.pageImages.slice(0, 6) : [];

    if (!subjectName || !unitTitle || (!rawText && pageImages.length === 0)) {
      return NextResponse.json({ error: 'أدخل المادة واسم الوحدة ونص الدرس أو صور صفحات PDF.' }, { status: 400 });
    }

    const sysPrompt = `أنت خبير مناهج الشهادة السودانية في منصة دَرْب. حلل المحتوى المرفق (نصاً أو صوراً ممسوحة) لمادة (${subjectName}) - (${unitTitle}) واستخرج JSON صالحاً فقط بهذا الهيكل:
{
  "lesson": {
    "title_ar": "عنوان الدرس الدقيق",
    "summary_md": "ملخص مركز من 4-6 نقاط",
    "content_md": "شرح مفصل ومستفيض جداً (لا تختصر أبداً) بعناوين ## و ###، مع فقرة (> **دردشة أستاذ: ...** باللهجة السودانية)، وجداول مقارنة | وجه المقارنة | ... |، وأمثلة وعلل، وقسم ## تدريبات الدرس"
  },
  "dictionary": [
    {"term": "المصطلح أو المفردة", "meaning": "المعنى الدقيق حسب المنهج", "example": "مثال"}
  ],
  "flashcards": [
    {"front_text": "سؤال أو مفهوم", "back_text": "الإجابة الدقيقة", "category": "المفاهيم الأساسية"}
  ],
  "questions": [
    {"stem": "نص السؤال الامتحاني", "options": ["أ", "ب", "ج", "د"], "correct_index": 0, "difficulty": "medium", "explanation": "تعليل الإجابة"}
  ]
}
استخرج أكبر قدر من التفصيل (8+ مفردات قاموس، 12+ بطاقة، 10+ أسئلة اختيار من متعدد).`;

    const groqKey = (process.env.GROQ_API_KEY || '').trim();
    const geminiKey = (process.env.GEMINI_API_KEY || '').trim();
    let jsonText: string | null = null;

    if (geminiKey && (pageImages.length > 0 || !groqKey)) {
      const parts: Array<Record<string, unknown>> = [
        { text: rawText || 'اقرأ صفحات الكتاب المصورة المرفقة واستخرج منها الدرس المفصل والقاموس والبطاقات والأسئلة.' },
      ];
      for (const b64 of pageImages) {
        parts.push({ inlineData: { mimeType: 'image/jpeg', data: b64 } });
      }
      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(geminiKey)}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'x-goog-api-key': geminiKey },
          signal: AbortSignal.timeout(14000),
          body: JSON.stringify({
            system_instruction: { parts: [{ text: sysPrompt }] },
            contents: [{ role: 'user', parts }],
            generationConfig: { temperature: 0.2, maxOutputTokens: 4096, responseMimeType: 'application/json' },
          }),
        }
      );
      if (res.ok) {
        const d = await res.json();
        jsonText = d?.candidates?.[0]?.content?.parts?.[0]?.text || null;
      }
    }

    if (!jsonText && groqKey && rawText) {
      const res = await fetch('https://api.groq.com/openai/v1/chat/completions', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${groqKey}` },
        signal: AbortSignal.timeout(9500),
        body: JSON.stringify({
          model: 'llama-3.3-70b-versatile',
          messages: [
            { role: 'system', content: sysPrompt },
            { role: 'user', content: rawText },
          ],
          temperature: 0.2,
          max_tokens: 3800,
          response_format: { type: 'json_object' },
        }),
      });
      if (res.ok) {
        const d = await res.json();
        jsonText = d?.choices?.[0]?.message?.content || null;
      }
    }

    if (!jsonText) {
      return NextResponse.json({ error: 'تعذر تحليل الصفحات. تأكد من GEMINI_API_KEY أو قلّل عدد الصفحات لـ 3-5 صفحات.' }, { status: 503 });
    }

    const cleaned = jsonText.replace(/^```json\s*/i, '').replace(/```$/i, '').trim();
    const parsed = JSON.parse(cleaned);
    return NextResponse.json({ bundle: parsed });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    return NextResponse.json({ error: `خطأ المعالجة: ${msg.slice(0, 140)}` }, { status: 500 });
  }
}
