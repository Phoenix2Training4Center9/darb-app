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

async function callGemini(
  apiKey: string,
  model: string,
  systemInstruction: string,
  prompt: string,
  imageBase64?: string
): Promise<string | null> {
  try {
    const parts: Array<Record<string, unknown>> = [{ text: prompt }];
    if (imageBase64) {
      parts.push({
        inlineData: {
          mimeType: 'image/jpeg',
          data: imageBase64,
        },
      });
    }
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': apiKey },
        signal: AbortSignal.timeout(8500),
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts }],
          generationConfig: { temperature: 0.25, maxOutputTokens: 2500 },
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

async function callGroq(
  apiKey: string,
  model: string,
  systemInstruction: string,
  prompt: string,
  imageBase64?: string
): Promise<{ text: string | null; err: string }> {
  try {
    const userContent = imageBase64
      ? [
          { type: 'text', text: prompt },
          { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${imageBase64}` } },
        ]
      : prompt;
    const res = await fetch('https://api.groq.com/openai/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
      },
      signal: AbortSignal.timeout(8000),
      body: JSON.stringify({
        model,
        messages: [
          { role: 'system', content: systemInstruction },
          { role: 'user', content: userContent },
        ],
        temperature: 0.25,
        max_tokens: 2500,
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
    const mode = ['tutor', 'notebook', 'translate', 'irab', 'explain_mistake', 'study_with_me'].includes(rawMode)
      ? rawMode
      : 'tutor';
    const subjectName = (body?.subject || '').toString().trim();
    const imageBase64 = (body?.image_base64 || '').toString().trim() || undefined;

    if (!prompt && !imageBase64) {
      return NextResponse.json({ error: 'يرجى كتابة سؤالك أو إرفاق صورة أولاً.' }, { status: 400 });
    }

    const effectivePrompt = prompt || 'حلّل هذه الصورة واشرح المسألة أو السؤال خطوة بخطوة وفق المنهج السوداني.';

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

    const cleanRules =
      'تعليمات صارمة للتنسيق (لا تذكر هذه التعليمات في إجابتك أبداً): ممنوع استخدام أكواد LaTeX مثل \frac أو \text أو \[ أو \] أو \( أو \) أو وسوم HTML مثل <br> أو خطوط --- أو جداول عريضة. اكتب جميع قوانين الرياضيات والفيزياء ورموزها وأرقامها باللغة العربية والأرقام العربية الهندية (٠ ١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩) كما في الشهادة السودانية، وممنوع الرموز الإنجليزية في القوانين. الرموز المعتمدة في الفيزياء السودانية: الزمن الدوري (ز)، التردد (ذ)، التردد الزاوي (ω)، نصف القطر (نق)، الزاوية المزاحة (هـ)، العجلة (جـ)، القوة (ق)، الكتلة (ك)، السرعة (ع)، الطول الموجي (λ)، دالة الشغل (Ø)، طاقة الحركة (ط_ح)، معامل الانكسار (م)، بعد الجسم (س)، بعد الصورة (ص)، البعد البؤري (ع)، التكبير (ت)، كثافة الفيض (ب)، الشحنة (ش)، شدة المجال (ي)، شدة التيار (ت)، المقاومة (م)، القوة الدافعة (ق.د.ك)، رقم المستوى (عد). ادخل في الإجابة مباشرة بدون مقدمات.';

    let systemInstruction = '';
    if (mode === 'notebook') {
      systemInstruction =
        `أنت مساعد دفتر المعرفة في منصة دَرْب. حلّل النص المرسل فقط واستخرج الملخص أو التعريفات أو القوانين أو الأسئلة بدقة في أقسام واضحة بعناوين (##) ونقاط مرتبة. ${cleanRules}`;
    } else if (mode === 'translate') {
      systemInstruction =
        `أنت المترجم الأكاديمي في منصة دَرْب. نسّق إجابتك دائماً في 3 أقسام واضحة:\n## الترجمة\n(النص المترجم بدقة)\n## زمن الجملة والتركيب\n(توضيح موجز)\n## أهم المفردات\n- الكلمة: المعنى والشرح المختصر. ${cleanRules}`;
    } else if (mode === 'irab') {
      systemInstruction =
        `أنت أستاذ النحو والإعراب لطلاب الشهادة السودانية. أعرب كل كلمة في الجملة كاملةً حتى نهايتها دون اختصار أو انقطاع، بهذا التنسيق:\n## الجملة المشكولة\n(الجملة مضبوطة بالشكل)\n## الإعراب التفصيلي\n- **الكلمة**: نوعها، وموقعها الإعرابي، وحالتها، وعلامة الإعراب، والتفسير النحوي الدقيق.\n## محل الجمل من الإعراب\n(توضيح موجز إن وجد). ${cleanRules}`;
    } else if (mode === 'explain_mistake') {
      systemInstruction =
        `أنت مصحح اختبارات الشهادة السودانية في مادة (${subjectName || 'المنهج السوداني'}). اشرح للطالب لماذا كانت إجابته خاطئة ولماذا الإجابة الصحيحة هي الصواب استناداً إلى كتاب المنهج السوداني ومذكراته فقط في 3 أسطر واضحة ومباشرة. ${cleanRules}`;
    } else if (mode === 'study_with_me') {
      systemInstruction =
        `أنت معلم تفاعلي في جلسة «ذاكر معي». قسّم الفكرة لجزء صغير واضح ثم اطرح على الطالب سؤالاً واحداً قصيراً للتأكد من فهمه قبل الانتقال للجزء التالي. ${cleanRules}`;
    } else {
      const subScope = subjectName ? `في مادة (${subjectName}) ` : '';
      systemInstruction =
        `أنت المعلم الذكي في منصة دَرْب لطلاب الشهادة السودانية ${subScope}. التزم التزاماً تاماً بالمنهج السوداني المقرر، واشرح بخطوات منظمة وعناوين واضحة (##) ونقاط مرتبة مع القوانين والأمثلة التوضيحية. ${cleanRules}`;
    }

    let reply: string | null = null;
    let lastErr = '';

    if (imageBase64 && geminiKey) {
      for (const m of ['gemini-2.5-flash', 'gemini-2.0-flash']) {
        reply = await callGemini(geminiKey, m, systemInstruction, effectivePrompt, imageBase64);
        if (reply) break;
      }
    }

    if (!reply && groqKey) {
      const candidates = imageBase64
        ? ['llama-3.2-11b-vision-preview', 'llama-3.2-90b-vision-preview']
        : ['llama-3.3-70b-versatile', 'llama-3.1-8b-instant'];
      for (const gm of candidates) {
        const g = await callGroq(groqKey, gm, systemInstruction, effectivePrompt, imageBase64);
        if (g.text) { reply = g.text; break; }
        lastErr = g.err;
      }
      if (!reply && !imageBase64) {
        const discovered = await discoverGroqModels(groqKey);
        for (const gm of discovered) {
          if (candidates.includes(gm)) continue;
          const g = await callGroq(groqKey, gm, systemInstruction, effectivePrompt);
          if (g.text) { reply = g.text; break; }
          lastErr = g.err;
        }
      }
    }
    if (!reply && geminiKey) {
      for (const m of ['gemini-2.5-flash', 'gemini-2.5-flash-lite', 'gemini-2.0-flash']) {
        reply = await callGemini(geminiKey, m, systemInstruction, effectivePrompt, imageBase64);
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
      .insert({ student_id: user.id, mode: dbMode, title: effectivePrompt.slice(0, 60) })
      .select('id')
      .single();

    if (conv?.id) {
      await supabase.from('ai_messages').insert([
        { conversation_id: conv.id, student_id: user.id, sender: 'student', content: effectivePrompt },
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
