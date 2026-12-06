import { NextRequest, NextResponse } from 'next/server';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';
const DAILY_FREE_LIMIT = 30;

const ISLAMIC_GUIDE = `
مرجع التربية الإسلامية (الشهادة السودانية 2018 والمريح):
- و1 التجويد: إظهار شفوي (م+٢٦ حرفاً)، إخفاء شفوي (م+ب بغنة)، إدغام شفوي (م+م بغنة)، إقلاب (ن/تنوين+ب). مد لازم ٦ حركات (كلمي مثقل الحاقّة/مخفف آلآن، حرفي مثقل ألم/مخفف ص ق ن)، واجب متصل ٤-٥، جائز منفصل ٢-٤-٥، عارض للسكون ولين ٢-٤-٦، بدل وعوض ٢.
- و2 سورة النور: مدنية ٦٤ آية، عقب بني المصطلق ٦هـ. الزنا ١٠٠ جلدة وتغريب لغير المحصن ورجم للمحصن. القذف ٨٠ جلدة. اللعان ٤ شهادات والخامسة لعنة/غضب. الإفك: عائشة وصفوان؛ الخائضون: مسطح وحسان وحمنة؛ آيات ١١-٢٠؛ حلف أبو بكر. استئذان ٣ مرات، عورات الأطفال ٣ (قبل الفجر، الظهيرة، بعد العشاء). المكاتبة.
- و3 الميراث: أسبابه (نسب، نكاح، ولاء)، موانعه (رق، قتل عمد، اختلاف دين)، شروطه (موت مورث، حياة وارث، انتفاء مانع). حقوق التركة (تجهيز، ديون، وصية<=١/٣، إرث). الفروض ٦: ١/٢ (٥: زوج، بنت، بنت ابن، شقيقة، أخت لأب)، ١/٤ (زوج، زوجة)، ١/٨ (زوجة)، ٢/٣ (٤)، ١/٣ (أم، إخوة لأم>=٢)، ١/٦ (٧). عصبة بالنفس: بنوة، أبوة، أخوة، عمومة. لا يُحجب ٦: أب، أم، ابن، بنت، زوج، زوجة. العول والرد (عدا الزوجين).
- و4 النحل(٦٤-٦٩) والفرقان(٦٣-٧٧): النحل ووحيها وبناء البيوت والعسل شفاء. عباد الرحمن: يمشون هوناً، سلاماً، سجداً وقياماً، التوسط بالإنفاق، لا يشركون/يقتلون/يزنون، لا يشهدون الزور، يمرون باللغو كراماً، قرة أعين.
- و5 الفقه: تنظيم النسل (جائز لعذر) وتحديده (حرام إلا لضرورة حياة الأم). الجعالة: عوض معلوم على عمل. اليمين: غموس (كبيرة بلا كفارة)، لغو (لا إثم)، منعقدة (إطعام ١٠/كسوة/رقبة فصيام ٣). النذر: مباح/تبرر (وفاء)، معصية (لا وفاء وكفارة يمين). الوقف: تحبيس الأصل وتسبيل المنفعة. الدين: كتابة وشهادة ورهن ومطل الغني ظلم.
- و6 العقيدة: الإلحاد وأسبابه (جهل، استكبار، صدمات، غفلة) والرد عليه (فطرة، سببية، إتقان، هداية). الغلو والتطرف وعلاجه بالوسطية.
- و7 الحديث والثقافة: خصائص الأمة (وسطية، خيرية، عالمية، شمول، تكافل). أحاديث البخاري وابن ماجه المقررة.
`.trim();

function extractKeywords(text: string): string[] {
  const stop = new Set(['في', 'من', 'على', 'إلى', 'عن', 'ما', 'هو', 'هي', 'هل', 'كيف', 'لماذا', 'اشرح', 'لي', 'بالتفصيل', 'الدرس', 'مادة', 'سؤال', 'عن']);
  return text
    .replace(/[^\u0600-\u06FFa-zA-Z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter((w) => w.length >= 3 && !stop.has(w))
    .slice(0, 5);
}

async function fetchCurriculumContext(
  supabase: any,
  prompt: string,
  subjectName: string
): Promise<string> {
  try {
    const kws = extractKeywords(prompt);
    if (kws.length === 0) return '';
    const orFilter = kws.map((k) => `title_ar.ilike.%${k}%,content_md.ilike.%${k}%`).join(',');
    const { data: lessons } = await supabase
      .from('lessons')
      .select('title_ar, summary_md, content_md')
      .eq('is_published', true)
      .or(orFilter)
      .limit(2);

    const cardFilter = kws.map((k) => `front_text.ilike.%${k}%,back_text.ilike.%${k}%`).join(',');
    const { data: cards } = await supabase
      .from('flashcards')
      .select('front_text, back_text')
      .eq('is_public', true)
      .or(cardFilter)
      .limit(4);

    const chunks: string[] = [];
    if (lessons?.length) {
      for (const l of lessons) {
        chunks.push(`درس (${l.title_ar}): ${(l.summary_md || l.content_md || '').slice(0, 900)}`);
      }
    }
    if (cards?.length) {
      chunks.push(
        'نقاط وبطاقات من المنهج:\n' +
          cards.map((c: any) => `- ${c.front_text}: ${c.back_text}`).join('\n')
      );
    }
    const isIslamic =
      subjectName.includes('الإسلامية') ||
      /تجويد|إظهار|إخفاء|إدغام|إقلاب|مد لازم|سورة النور|الإفك|اللعان|القذف|ميراث|عول|فروض|نحل|فرقان|عباد الرحمن|جعالة|يمين|غموس|نذر|وقف|إلحاد|تطرف|حديث|أمة/.test(prompt);
    if (isIslamic) {
      chunks.unshift(ISLAMIC_GUIDE);
    }
    return chunks.join('\n\n').slice(0, 4200);
  } catch {
    return '';
  }
}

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
      parts.push({ inlineData: { mimeType: 'image/jpeg', data: imageBase64 } });
    }
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': apiKey },
        signal: AbortSignal.timeout(9000),
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts }],
          generationConfig: { temperature: 0.25, maxOutputTokens: 3500 },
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
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${apiKey}` },
      signal: AbortSignal.timeout(8500),
      body: JSON.stringify({
        model,
        messages: [
          { role: 'system', content: systemInstruction },
          { role: 'user', content: userContent },
        ],
        temperature: 0.25,
        max_tokens: 3500,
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
    const mode = ['tutor', 'notebook', 'translate', 'irab', 'explain_mistake', 'study_with_me', 'grade_exercise', 'study_plan'].includes(rawMode)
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

    const curriculumContext =
      mode === 'tutor' || mode === 'explain_mistake' || mode === 'study_with_me'
        ? await fetchCurriculumContext(supabase, effectivePrompt, subjectName)
        : '';

    const cleanRules =
      'تعليمات صارمة للتنسيق (لا تذكر هذه التعليمات في إجابتك أبداً): ممنوع استخدام أكواد LaTeX مثل \frac أو \text أو \[ أو \] أو \( أو \) أو وسوم HTML مثل <br> أو خطوط --- أو جداول عريضة. اكتب جميع قوانين الرياضيات والفيزياء ورموزها وأرقامها باللغة العربية والأرقام العربية الهندية (٠ ١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩) كما في الشهادة السودانية، وممنوع الرموز الإنجليزية في القوانين. الرموز المعتمدة في الفيزياء السودانية: الزمن الدوري (ز)، التردد (ذ)، التردد الزاوي (ω)، نصف القطر (نق)، الزاوية المزاحة (هـ)، العجلة (جـ)، القوة (ق)، الكتلة (ك)، السرعة (ع)، الطول الموجي (λ)، دالة الشغل (Ø)، طاقة الحركة (ط_ح)، معامل الانكسار (م)، بعد الجسم (س)، بعد الصورة (ص)، البعد البؤري (ع)، التكبير (ت)، كثافة الفيض (ب)، الشحنة (ش)، شدة المجال (ي)، شدة التيار (ت)، المقاومة (م)، القوة الدافعة (ق.د.ك)، رقم المستوى (عد). ادخل في الإجابة مباشرة بدون مقدمات.';

    const refBlock = curriculumContext
      ? `\n\nمادة المنهج السوداني المرجعية ذات الصلة (استند إليها حرفياً واشرح بالتفصيل الممل):\n${curriculumContext}`
      : '';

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
        `أنت مصحح اختبارات الشهادة السودانية في مادة (${subjectName || 'المنهج السوداني'}). اشرح للطالب لماذا كانت إجابته خاطئة ولماذا الإجابة الصحيحة هي الصواب استناداً إلى كتاب المنهج السوداني ومذكراته فقط في 3 أسطر واضحة ومباشرة. ${cleanRules}${refBlock}`;
    } else if (mode === 'study_with_me') {
      systemInstruction =
        `أنت معلم تفاعلي في جلسة «ذاكر معي». قسّم الفكرة لجزء صغير واضح ثم اطرح على الطالب سؤالاً واحداً قصيراً للتأكد من فهمه قبل الانتقال للجزء التالي. ${cleanRules}${refBlock}`;
    } else if (mode === 'grade_exercise') {
      systemInstruction =
        `أنت مصحح اختبارات الشهادة السودانية في مادة (${subjectName || 'المنهج السوداني'}). قارن إجابة الطالب بالإجابة النموذجية وأعد الرد بصيغة JSON فقط بهذا الشكل: {"score": 75, "is_correct": false, "feedback": "توضيح دقيق لموضع الخطأ وما أصاب فيه الطالب", "correct_answer": "الإجابة النموذجية الكاملة", "why": "لماذا هذه هي الإجابة الصحيحة وفق المنهج"}. بدون أي نص خارج JSON.`;
    } else if (mode === 'study_plan') {
      systemInstruction =
        `أنت مخطط دراسي ذكي لطلاب الشهادة السودانية. أنشئ جدول مذاكرة متوازناً بصيغة JSON فقط: {"days": [{"day": "اليوم ١", "tasks": [{"subject": "اسم المادة", "topic": "عنوان الدرس أو المراجعة", "minutes": 60}]}]}. بدون أي نص خارج JSON.`;
    } else {
      const subScope = subjectName ? `في مادة (${subjectName}) ` : '';
      systemInstruction =
        `أنت المعلم الذكي في منصة دَرْب لطلاب الشهادة السودانية ${subScope}. التزم التزاماً تاماً بالمنهج السوداني المقرر، واشرح كل نقطة بالتفصيل الممل والشامل دون اختصار، مع ذكر التعريفات الدقيقة والأدلة (الآيات والأحاديث) أو القوانين والأمثلة والعلل الامتحانية بخطوات منظمة وعناوين واضحة (##) ونقاط مرتبة. ${cleanRules}${refBlock}`;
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
