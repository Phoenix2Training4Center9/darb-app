'use client';

import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

type Track = { id: string; slug: string; name_ar: string; grade_level: number; exam_date: string | null; is_active: boolean };
type Subject = { id: string; track_id: string; name_ar: string; name_en: string; is_published: boolean; sort_order?: number };
type Unit = { id: string; subject_id: string; title_ar: string; is_published: boolean; sort_order?: number };
type Lesson = { id: string; unit_id: string; title_ar: string; content_md?: string | null; summary_md?: string | null; is_published: boolean; is_free: boolean };
type Question = { id: string; subject_id: string; unit_id?: string | null; stem_ar: string; difficulty: string; is_published: boolean };
type Flashcard = { id: string; subject_id: string; front_text: string; back_text: string; unit_title?: string | null; category?: string | null };
type DictTerm = { id: string; subject_id: string; unit_title: string; term: string; meaning: string; example?: string | null };
type Profile = { id: string; full_name: string; role: string; academic_track_id: string | null };

type IngestBundle = {
  lesson?: { title_ar: string; summary_md: string; content_md: string };
  dictionary?: Array<{ term: string; meaning: string; example?: string }>;
  flashcards?: Array<{ front_text: string; back_text: string; category?: string }>;
  questions?: Array<{ stem: string; options: string[]; correct_index: number; difficulty?: string; explanation?: string }>;
};

export default function AdminPage() {
  const [userEmail, setUserEmail] = useState<string | null>(null);
  const [role, setRole] = useState<string | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authError, setAuthError] = useState('');
  const [loading, setLoading] = useState(true);
  const [statusMsg, setStatusMsg] = useState('');
  const [tab, setTab] = useState<'dashboard' | 'ingest' | 'content' | 'questions' | 'flashcards' | 'students' | 'settings'>('dashboard');

  const [tracks, setTracks] = useState<Track[]>([]);
  const [subjects, setSubjects] = useState<Subject[]>([]);
  const [units, setUnits] = useState<Unit[]>([]);
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [questions, setQuestions] = useState<Question[]>([]);
  const [flashcards, setFlashcards] = useState<Flashcard[]>([]);
  const [dictTerms, setDictTerms] = useState<DictTerm[]>([]);
  const [students, setStudents] = useState<Profile[]>([]);
  const [qCount, setQCount] = useState(0);
  const [fcCount, setFcCount] = useState(0);
  const [dictCount, setDictCount] = useState(0);

  const [searchFilter, setSearchFilter] = useState('');
  const [filterSubId, setFilterSubId] = useState('all');

  const [newSubTrack, setNewSubTrack] = useState('');
  const [newSubAr, setNewSubAr] = useState('');
  const [newSubEn, setNewSubEn] = useState('');
  const [newUnitSub, setNewUnitSub] = useState('');
  const [newUnitTitle, setNewUnitTitle] = useState('');
  const [newLessonUnit, setNewLessonUnit] = useState('');
  const [newLessonTitle, setNewLessonTitle] = useState('');
  const [newLessonContent, setNewLessonContent] = useState('');
  const [newLessonSummary, setNewLessonSummary] = useState('');
  const [editingLessonId, setEditingLessonId] = useState<string | null>(null);

  const [qSubject, setQSubject] = useState('');
  const [qUnit, setQUnit] = useState('');
  const [qDiff, setQDiff] = useState<'easy' | 'medium' | 'hard'>('medium');
  const [qStem, setQStem] = useState('');
  const [qOptA, setQOptA] = useState('');
  const [qOptB, setQOptB] = useState('');
  const [qOptC, setQOptC] = useState('');
  const [qOptD, setQOptD] = useState('');
  const [qCorrect, setQCorrect] = useState<'A' | 'B' | 'C' | 'D'>('A');
  const [qExp, setQExp] = useState('');
  const [bulkJson, setBulkJson] = useState('');
  const [importingBulk, setImportingBulk] = useState(false);

  const [fcSubject, setFcSubject] = useState('');
  const [fcUnitTitle, setFcUnitTitle] = useState('');
  const [fcFront, setFcFront] = useState('');
  const [fcBack, setFcBack] = useState('');

  const [dtSubject, setDtSubject] = useState('');
  const [dtUnit, setDtUnit] = useState('');
  const [dtTerm, setDtTerm] = useState('');
  const [dtMeaning, setDtMeaning] = useState('');
  const [dtExample, setDtExample] = useState('');

  // Smart Ingestor
  const [ingSubject, setIngSubject] = useState('');
  const [ingUnit, setIngUnit] = useState('');
  const [ingText, setIngText] = useState('');
  const [ingLoading, setIngLoading] = useState(false);
  const [ingSaving, setIngSaving] = useState(false);
  const [ingBundle, setIngBundle] = useState<IngestBundle | null>(null);
  const [pdfFromPage, setPdfFromPage] = useState(1);
  const [pdfToPage, setPdfToPage] = useState(5);
  const [pdfImages, setPdfImages] = useState<string[]>([]);
  const [bundleImporting, setBundleImporting] = useState(false);

  // Settings
  const [setWhatsapp, setSetWhatsapp] = useState('');
  const [setTelegram, setSetTelegram] = useState('');
  const [setFacebook, setSetFacebook] = useState('');
  const [setWebsite, setSetWebsite] = useState('https://darb-app-five.vercel.app');
  const [setLiveTitle, setSetLiveTitle] = useState('');
  const [setLiveUrl, setSetLiveUrl] = useState('');

  function flash(msg: string) {
    setStatusMsg(msg);
    setTimeout(() => setStatusMsg(''), 4000);
  }

  async function loadAllData() {
    const [tr, sb, un, ls, pr, qs, qsC, fc, fcC, dt, dtC, st] = await Promise.all([
      supabase.from('academic_tracks').select('*').order('grade_level'),
      supabase.from('subjects').select('*').order('sort_order'),
      supabase.from('units').select('*').order('sort_order'),
      supabase.from('lessons').select('id, unit_id, title_ar, content_md, summary_md, is_published, is_free').order('created_at', { ascending: false }),
      supabase.from('profiles').select('id, full_name, role, academic_track_id').order('created_at', { ascending: false }),
      supabase.from('questions').select('id, subject_id, unit_id, stem_ar, difficulty, is_published').order('created_at', { ascending: false }).limit(80),
      supabase.from('questions').select('id', { count: 'exact', head: true }),
      supabase.from('flashcards').select('id, subject_id, front_text, back_text, unit_title, category').order('created_at', { ascending: false }).limit(80),
      supabase.from('flashcards').select('id', { count: 'exact', head: true }),
      supabase.from('dictionary_terms').select('id, subject_id, unit_title, term, meaning, example').order('sort_order').limit(100),
      supabase.from('dictionary_terms').select('id', { count: 'exact', head: true }),
      supabase.from('app_settings').select('key, value'),
    ]);
    if (tr.data) { setTracks(tr.data); if (tr.data.length && !newSubTrack) setNewSubTrack(tr.data[0].id); }
    if (sb.data) {
      setSubjects(sb.data);
      if (sb.data.length) {
        if (!newUnitSub) setNewUnitSub(sb.data[0].id);
        if (!qSubject) setQSubject(sb.data[0].id);
        if (!fcSubject) setFcSubject(sb.data[0].id);
        if (!dtSubject) setDtSubject(sb.data[0].id);
        if (!ingSubject) setIngSubject(sb.data[0].id);
      }
    }
    if (un.data) { setUnits(un.data); if (un.data.length && !newLessonUnit) setNewLessonUnit(un.data[0].id); }
    if (ls.data) setLessons(ls.data);
    if (pr.data) setStudents(pr.data);
    if (qs.data) setQuestions(qs.data);
    if (typeof qsC.count === 'number') setQCount(qsC.count);
    if (fc.data) setFlashcards(fc.data as Flashcard[]);
    if (typeof fcC.count === 'number') setFcCount(fcC.count);
    if (dt.data) setDictTerms(dt.data as DictTerm[]);
    if (typeof dtC.count === 'number') setDictCount(dtC.count);
    if (st.data) {
      st.data.forEach((r: { key: string; value: string }) => {
        if (r.key === 'whatsapp_number') setSetWhatsapp(r.value);
        if (r.key === 'telegram_url') setSetTelegram(r.value);
        if (r.key === 'facebook_url') setSetFacebook(r.value);
        if (r.key === 'website_url' && r.value) setSetWebsite(r.value);
        if (r.key === 'live_class_title') setSetLiveTitle(r.value);
        if (r.key === 'live_class_url') setSetLiveUrl(r.value);
      });
    }
  }

  async function checkSession() {
    setLoading(true);
    const { data: { session } } = await supabase.auth.getSession();
    if (!session) { setUserEmail(null); setRole(null); setLoading(false); return; }
    const { data: prof } = await supabase.from('profiles').select('role').eq('id', session.user.id).single();
    if (prof && ['super_admin', 'content_manager', 'teacher', 'moderator'].includes(prof.role)) {
      setUserEmail(session.user.email || '');
      setRole(prof.role);
      await loadAllData();
    } else {
      setAuthError('هذا الحساب لا يملك صلاحية الإدارة.');
      await supabase.auth.signOut();
    }
    setLoading(false);
  }

  useEffect(() => { checkSession(); }, []);

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setAuthError('');
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) { setAuthError(error.message); return; }
    await checkSession();
  }

  async function handleFileRead(file: File | undefined) {
    if (!file) return;
    setPdfImages([]);
    if (file.name.toLowerCase().endsWith('.pdf')) {
      flash('جاري قراءة صفحات PDF...');
      try {
        const w = window as unknown as Record<string, any>;
        if (!w.pdfjsLib) {
          await new Promise<void>((res, rej) => {
            const sc = document.createElement('script');
            sc.src = 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js';
            sc.onload = () => res();
            sc.onerror = () => rej(new Error('تعذر تحميل قارئ PDF'));
            document.head.appendChild(sc);
          });
          w.pdfjsLib.GlobalWorkerOptions.workerSrc = 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
        }
        const buf = await file.arrayBuffer();
        const pdf = await w.pdfjsLib.getDocument({ data: buf }).promise;
        const start = Math.max(1, Math.min(pdfFromPage, pdf.numPages));
        const end = Math.max(start, Math.min(pdfToPage, pdf.numPages));
        let out = '';
        for (let p = start; p <= end; p++) {
          const page = await pdf.getPage(p);
          const content = await page.getTextContent();
          out += content.items.map((it: any) => it.str).join(' ') + '\n\n';
        }
        if (out.trim().length >= 120) {
          setIngText(out.slice(0, 14000));
          flash(`تم استخراج النص من صفحات ${start}–${end} (${pdf.numPages} صفحة).`);
        } else {
          const capEnd = Math.min(end, start + 4);
          const imgs: string[] = [];
          for (let p = start; p <= capEnd; p++) {
            const page = await pdf.getPage(p);
            const vp = page.getViewport({ scale: 1.4 });
            const canvas = document.createElement('canvas');
            canvas.width = vp.width;
            canvas.height = vp.height;
            const ctx = canvas.getContext('2d');
            if (ctx) {
              await page.render({ canvasContext: ctx, viewport: vp }).promise;
              const dataUrl = canvas.toDataURL('image/jpeg', 0.72);
              imgs.push(dataUrl.split(',')[1]);
            }
          }
          setPdfImages(imgs);
          setIngText(`[PDF مصوّر: تم تجهيز ${imgs.length} صفحات (${start}–${capEnd}) للقراءة البصرية بالذكاء الاصطناعي]`);
          flash(`كتاب مصوّر! تم تجهيز صفحات ${start}–${capEnd} للقراءة البصرية. اضغط تحليل الآن.`);
        }
      } catch (e: unknown) {
        flash(e instanceof Error ? e.message : 'خطأ في قراءة PDF');
      }
      return;
    }
    const text = await file.text();
    setIngText(text.slice(0, 14000));
    flash(`تم تحميل ${Math.min(text.length, 14000)} حرف من الملف.`);
  }

  async function handleBundleUpload(file: File | undefined) {
    if (!file) return;
    setBundleImporting(true);
    try {
      const raw = await file.text();
      const pkg = JSON.parse(raw);
      const subName = (pkg.subjectName || '').toString().trim();
      const sub = subjects.find(s => s.name_ar === subName) || subjects.find(s => s.id === ingSubject);
      if (!sub) throw new Error('لم يتم العثور على المادة المطابقة.');
      const unitsArr = Array.isArray(pkg.units) ? pkg.units : [];
      let lCount = 0, dCount = 0, fCount = 0, qTotal = 0;
      const labels = ['A', 'B', 'C', 'D'];

      for (const uPkg of unitsArr) {
        const uTitle = (uPkg.title_ar || '').toString().trim();
        if (!uTitle) continue;
        let unitRow = units.find(u => u.subject_id === sub.id && u.title_ar === uTitle);
        let unitId = unitRow?.id;
        if (!unitId) {
          const { data: uIns } = await supabase.from('units').insert({
            subject_id: sub.id, title_ar: uTitle, title_en: uPkg.title_en || uTitle,
            sort_order: uPkg.sort_order ?? 1, is_published: true,
          }).select('id').single();
          unitId = uIns?.id;
        }
        if (!unitId) continue;

        if (pkg.replaceLessonsForUnits && Array.isArray(uPkg.lessons) && uPkg.lessons.length > 0) {
          await supabase.from('lessons').delete().eq('unit_id', unitId);
        }
        if (Array.isArray(uPkg.lessons) && uPkg.lessons.length > 0) {
          await supabase.from('lessons').insert(uPkg.lessons.map((l: any) => ({
            unit_id: unitId, title_ar: l.title_ar, title_en: l.title_ar,
            summary_md: l.summary_md || '', content_md: l.content_md || '',
            is_free: true, is_published: true,
          })));
          lCount += uPkg.lessons.length;
        }
        if (Array.isArray(uPkg.dictionary) && uPkg.dictionary.length > 0) {
          await supabase.from('dictionary_terms').insert(uPkg.dictionary.map((d: any, i: number) => ({
            subject_id: sub.id, unit_title: uTitle, term: d.term, meaning: d.meaning,
            example: d.example || '', sort_order: i + 1, is_public: true,
          })));
          dCount += uPkg.dictionary.length;
        }
        if (Array.isArray(uPkg.flashcards) && uPkg.flashcards.length > 0) {
          await supabase.from('flashcards').insert(uPkg.flashcards.map((fc: any) => ({
            subject_id: sub.id, unit_title: uTitle, category: fc.category || 'المفاهيم الأساسية',
            front_text: fc.front_text, back_text: fc.back_text, is_public: true,
          })));
          fCount += uPkg.flashcards.length;
        }
        if (Array.isArray(uPkg.questions) && uPkg.questions.length > 0) {
          for (const qItem of uPkg.questions) {
            const { data: qRow } = await supabase.from('questions').insert({
              subject_id: sub.id, unit_id: unitId, stem_ar: qItem.stem,
              question_type: 'mcq', difficulty: qItem.difficulty || 'medium', is_published: true,
            }).select('id').single();
            if (qRow?.id && Array.isArray(qItem.options)) {
              const { data: insOpts } = await supabase.from('question_options').insert(
                qItem.options.slice(0, 4).map((txt: string, i: number) => ({
                  question_id: qRow.id, label: labels[i], option_text_ar: txt, sort_order: i + 1,
                }))
              ).select('id, label');
              const cOpt = insOpts?.find(o => o.label === labels[qItem.correct_index || 0]);
              if (cOpt) {
                await supabase.from('answer_keys').insert({
                  question_id: qRow.id, correct_option_id: cOpt.id, explanation_ar: qItem.explanation || '',
                });
              }
              qTotal++;
            }
          }
        }
      }
      flash(`تم استيراد الحزمة بنجاح: ${lCount} درس، ${dCount} قاموس، ${fCount} بطاقة، ${qTotal} سؤال!`);
      loadAllData();
    } catch (e: unknown) {
      flash(e instanceof Error ? e.message : 'خطأ في استيراد الحزمة');
    }
    setBundleImporting(false);
  }

  async function runSmartIngest() {
    if (!ingSubject || !ingUnit.trim() || !ingText.trim()) {
      flash('اختر المادة واكتب اسم الوحدة والصق النص أولاً.');
      return;
    }
    setIngLoading(true);
    try {
      const { data: { session } } = await supabase.auth.getSession();
      const subName = subjects.find(s => s.id === ingSubject)?.name_ar || '';
      const res = await fetch('/api/ingest', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${session?.access_token || ''}`,
        },
        body: JSON.stringify({ subjectName: subName, unitTitle: ingUnit.trim(), rawText: pdfImages.length ? '' : ingText, pageImages: pdfImages }),
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'فشل التحليل');
      setIngBundle(data.bundle);
      flash('تم تفريز الدرس والقاموس والبطاقات والأسئلة! راجعها ثم اضغط حفظ.');
    } catch (e: unknown) {
      flash(e instanceof Error ? e.message : 'خطأ في التحليل');
    }
    setIngLoading(false);
  }

  async function saveIngestedBundle() {
    if (!ingBundle || !ingSubject || !ingUnit.trim()) return;
    setIngSaving(true);
    try {
      let unitId = units.find(u => u.subject_id === ingSubject && u.title_ar === ingUnit.trim())?.id;
      if (!unitId) {
        const { data: uData } = await supabase
          .from('units')
          .insert({ subject_id: ingSubject, title_ar: ingUnit.trim(), title_en: ingUnit.trim(), sort_order: units.length + 1, is_published: true })
          .select('id')
          .single();
        unitId = uData?.id;
      }
      if (unitId && ingBundle.lesson?.title_ar) {
        await supabase.from('lessons').insert({
          unit_id: unitId,
          title_ar: ingBundle.lesson.title_ar,
          title_en: ingBundle.lesson.title_ar,
          summary_md: ingBundle.lesson.summary_md || '',
          content_md: ingBundle.lesson.content_md || '',
          is_free: true,
          is_published: true,
        });
      }
      if (ingBundle.dictionary?.length) {
        await supabase.from('dictionary_terms').insert(
          ingBundle.dictionary.map((d, idx) => ({
            subject_id: ingSubject,
            unit_title: ingUnit.trim(),
            term: d.term,
            meaning: d.meaning,
            example: d.example || '',
            sort_order: idx + 1,
            is_public: true,
          }))
        );
      }
      if (ingBundle.flashcards?.length) {
        await supabase.from('flashcards').insert(
          ingBundle.flashcards.map(fc => ({
            subject_id: ingSubject,
            unit_title: ingUnit.trim(),
            category: fc.category || 'المفاهيم الأساسية',
            front_text: fc.front_text,
            back_text: fc.back_text,
            is_public: true,
          }))
        );
      }
      if (ingBundle.questions?.length) {
        const labels = ['A', 'B', 'C', 'D'];
        for (const qItem of ingBundle.questions) {
          const { data: qRow } = await supabase
            .from('questions')
            .insert({
              subject_id: ingSubject,
              unit_id: unitId || null,
              stem_ar: qItem.stem,
              question_type: 'mcq',
              difficulty: qItem.difficulty || 'medium',
              is_published: true,
            })
            .select('id')
            .single();
          if (qRow?.id && Array.isArray(qItem.options)) {
            const { data: insOpts } = await supabase
              .from('question_options')
              .insert(qItem.options.slice(0, 4).map((txt, i) => ({
                question_id: qRow.id, label: labels[i], option_text_ar: txt, sort_order: i + 1,
              })))
              .select('id, label');
            const cOpt = insOpts?.find(o => o.label === labels[qItem.correct_index || 0]);
            if (cOpt) {
              await supabase.from('answer_keys').insert({
                question_id: qRow.id, correct_option_id: cOpt.id, explanation_ar: qItem.explanation || '',
              });
            }
          }
        }
      }
      setIngBundle(null);
      setIngText('');
      flash('تم حفظ الحزمة كاملة (الدرس + القاموس + البطاقات + الأسئلة) في Supabase!');
      loadAllData();
    } catch (e: unknown) {
      flash(e instanceof Error ? e.message : 'خطأ أثناء الحفظ');
    }
    setIngSaving(false);
  }

  async function saveSettings(e: React.FormEvent) {
    e.preventDefault();
    const rows = [
      { key: 'whatsapp_number', value: setWhatsapp.trim() },
      { key: 'telegram_url', value: setTelegram.trim() },
      { key: 'facebook_url', value: setFacebook.trim() },
      { key: 'website_url', value: setWebsite.trim() },
      { key: 'live_class_title', value: setLiveTitle.trim() },
      { key: 'live_class_url', value: setLiveUrl.trim() },
    ];
    const { error } = await supabase.from('app_settings').upsert(rows);
    flash(error ? error.message : 'تم حفظ إعدادات القنوات والواتساب بنجاح!');
  }

  async function addSubject(e: React.FormEvent) {
    e.preventDefault();
    if (!newSubTrack || !newSubAr.trim()) return;
    const { error } = await supabase.from('subjects').insert({
      track_id: newSubTrack, name_ar: newSubAr.trim(), name_en: newSubEn.trim() || newSubAr.trim(), is_published: true,
    });
    if (error) flash(error.message); else { setNewSubAr(''); setNewSubEn(''); flash('تمت إضافة المادة'); loadAllData(); }
  }

  async function addUnit(e: React.FormEvent) {
    e.preventDefault();
    if (!newUnitSub || !newUnitTitle.trim()) return;
    const { error } = await supabase.from('units').insert({
      subject_id: newUnitSub, title_ar: newUnitTitle.trim(), title_en: newUnitTitle.trim(), sort_order: units.length + 1, is_published: true,
    });
    if (error) flash(error.message); else { setNewUnitTitle(''); flash('تمت إضافة الوحدة'); loadAllData(); }
  }

  async function saveLesson(e: React.FormEvent) {
    e.preventDefault();
    if (!newLessonUnit || !newLessonTitle.trim()) return;
    const payload = {
      unit_id: newLessonUnit, title_ar: newLessonTitle.trim(), title_en: newLessonTitle.trim(),
      content_md: newLessonContent, summary_md: newLessonSummary, is_free: true, is_published: true,
    };
    const { error } = editingLessonId
      ? await supabase.from('lessons').update(payload).eq('id', editingLessonId)
      : await supabase.from('lessons').insert(payload);
    if (error) flash(error.message);
    else { setEditingLessonId(null); setNewLessonTitle(''); setNewLessonContent(''); setNewLessonSummary(''); flash('تم حفظ الدرس'); loadAllData(); }
  }

  async function addQuestion(e: React.FormEvent) {
    e.preventDefault();
    if (!qSubject || !qStem.trim()) return;
    const { data: q, error: qErr } = await supabase.from('questions').insert({
      subject_id: qSubject, unit_id: qUnit || null, stem_ar: qStem.trim(), question_type: 'mcq', difficulty: qDiff, is_published: true,
    }).select('id').single();
    if (qErr || !q) { flash(qErr?.message || 'خطأ'); return; }
    const opts = [
      { label: 'A', text: qOptA.trim(), sort: 1 }, { label: 'B', text: qOptB.trim(), sort: 2 },
      { label: 'C', text: qOptC.trim(), sort: 3 }, { label: 'D', text: qOptD.trim(), sort: 4 },
    ].filter(o => o.text);
    const { data: insOpts } = await supabase.from('question_options')
      .insert(opts.map(o => ({ question_id: q.id, label: o.label, option_text_ar: o.text, sort_order: o.sort }))).select('id, label');
    const cOpt = insOpts?.find(o => o.label === qCorrect);
    if (cOpt) await supabase.from('answer_keys').insert({ question_id: q.id, correct_option_id: cOpt.id, explanation_ar: qExp.trim() });
    setQStem(''); setQOptA(''); setQOptB(''); setQOptC(''); setQOptD(''); setQExp('');
    flash('تم حفظ السؤال!'); loadAllData();
  }

  async function importBulkQuestions() {
    if (!qSubject || !bulkJson.trim()) return;
    setImportingBulk(true);
    try {
      const parsed = JSON.parse(bulkJson);
      if (!Array.isArray(parsed)) throw new Error('يجب أن يكون بصيغة مصفوفة JSON [...]');
      let ok = 0;
      const labels = ['A', 'B', 'C', 'D'];
      for (const item of parsed) {
        const stem = (item.stem || item.question || '').toString().trim();
        const optsArr: string[] = Array.isArray(item.options) ? item.options : [];
        if (!stem || optsArr.length < 2) continue;
        const { data: q } = await supabase.from('questions').insert({
          subject_id: qSubject, unit_id: qUnit || null, stem_ar: stem, question_type: 'mcq', difficulty: item.difficulty || qDiff, is_published: true,
        }).select('id').single();
        if (!q) continue;
        const { data: insOpts } = await supabase.from('question_options')
          .insert(optsArr.slice(0, 4).map((t, i) => ({ question_id: q.id, label: labels[i], option_text_ar: t.toString(), sort_order: i + 1 }))).select('id, label');
        const cOpt = insOpts?.find(o => o.label === labels[item.correct_index || 0]);
        if (cOpt) await supabase.from('answer_keys').insert({ question_id: q.id, correct_option_id: cOpt.id, explanation_ar: (item.explanation || '').toString() });
        ok++;
      }
      setBulkJson(''); flash(`تم استيراد ${ok} سؤالاً بنجاح!`); loadAllData();
    } catch (e: unknown) { flash(e instanceof Error ? e.message : 'خطأ JSON'); }
    setImportingBulk(false);
  }

  async function addFlashcard(e: React.FormEvent) {
    e.preventDefault();
    if (!fcSubject || !fcFront.trim() || !fcBack.trim()) return;
    const { error } = await supabase.from('flashcards').insert({
      subject_id: fcSubject, unit_title: fcUnitTitle.trim() || 'عام', category: 'المفاهيم الأساسية',
      front_text: fcFront.trim(), back_text: fcBack.trim(), is_public: true,
    });
    if (error) flash(error.message); else { setFcFront(''); setFcBack(''); flash('تمت إضافة البطاقة'); loadAllData(); }
  }

  async function addDictTerm(e: React.FormEvent) {
    e.preventDefault();
    if (!dtSubject || !dtUnit.trim() || !dtTerm.trim() || !dtMeaning.trim()) return;
    const { error } = await supabase.from('dictionary_terms').insert({
      subject_id: dtSubject, unit_title: dtUnit.trim(), term: dtTerm.trim(), meaning: dtMeaning.trim(), example: dtExample.trim(), is_public: true,
    });
    if (error) flash(error.message); else { setDtTerm(''); setDtMeaning(''); setDtExample(''); flash('تمت إضافة المفردة للقاموس'); loadAllData(); }
  }

  if (loading) return <div dir="rtl" style={{ padding: 40, textAlign: 'center' }}>جاري التحميل...</div>;

  if (!userEmail) {
    return (
      <div dir="rtl" className="container" style={{ maxWidth: 440, marginTop: 60 }}>
        <div className="card">
          <h2 style={{ color: '#1769AA', marginBottom: 6 }}>لوحة إدارة دَرْب | DARB v3</h2>
          <p style={{ color: '#5F778E', fontSize: 13, marginBottom: 16 }}>سجّل الدخول بحساب الإدارة للمتابعة</p>
          {authError && <p style={{ color: '#C62828', fontSize: 13, marginBottom: 10 }}>{authError}</p>}
          <form onSubmit={handleLogin}>
            <input className="input" type="email" placeholder="البريد الإلكتروني" value={email} onChange={e => setEmail(e.target.value)} required />
            <input className="input" type="password" placeholder="كلمة المرور" value={password} onChange={e => setPassword(e.target.value)} required />
            <button className="btn-primary" style={{ width: '100%' }} type="submit">دخول الإدارة</button>
          </form>
        </div>
      </div>
    );
  }

  const subUnits = units.filter(u => u.subject_id === qSubject);
  const filteredQs = questions.filter(q =>
    (filterSubId === 'all' || q.subject_id === filterSubId) &&
    (!searchFilter || q.stem_ar.includes(searchFilter))
  );

  return (
    <div dir="rtl">
      <header className="header">
        <div className="header-row">
          <div>
            <strong style={{ fontSize: 18 }}>دَرْب | DARB — لوحة الإدارة الشاملة v3</strong>
            <div style={{ fontSize: 12, opacity: 0.85 }}>{userEmail} ({role})</div>
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <a href="/home" target="_blank" className="btn-outline" style={{ textDecoration: 'none' }}>الموقع العام</a>
            <button className="btn-outline" onClick={() => supabase.auth.signOut().then(() => checkSession())}>خروج</button>
          </div>
        </div>
      </header>

      <main className="container">
        <div className="tabs">
          {[
            ['dashboard', 'المؤشرات'],
            ['ingest', 'المعالج الذكي للكتب'],
            ['content', 'المواد والدروس'],
            ['questions', 'بنك الأسئلة'],
            ['flashcards', 'البطاقات والقاموس'],
            ['students', 'الطلاب'],
            ['settings', 'القنوات والواتساب'],
          ].map(([k, lbl]) => (
            <button key={k} className={`tab-btn ${tab === k ? 'active' : ''}`} onClick={() => setTab(k as typeof tab)}>{lbl}</button>
          ))}
        </div>

        {tab === 'dashboard' && (
          <div className="grid-4">
            <div className="kpi-card"><span className="kpi-val">{subjects.length}</span><span className="kpi-lbl">المواد الدراسية</span></div>
            <div className="kpi-card"><span className="kpi-val">{lessons.length}</span><span className="kpi-lbl">الدروس المنشورة</span></div>
            <div className="kpi-card"><span className="kpi-val">{qCount}</span><span className="kpi-lbl">أسئلة الامتحانات</span></div>
            <div className="kpi-card"><span className="kpi-val">{fcCount}</span><span className="kpi-lbl">البطاقات الذكية</span></div>
            <div className="kpi-card"><span className="kpi-val">{dictCount}</span><span className="kpi-lbl">مفردات القاموس</span></div>
            <div className="kpi-card"><span className="kpi-val">{students.length}</span><span className="kpi-lbl">المستخدمون</span></div>
          </div>
        )}

        {tab === 'ingest' && (
          <div className="card">
            <h3>المعالج الذكي للكتب والمذكرات (تفريز تلقائي شامل)</h3>
            <p style={{ fontSize: 13, color: '#5F778E', marginBottom: 12 }}>
              ارفع ملف نصي أو الصق محتوى أي وحدة من الكتاب أو المذكرة؛ وسيقوم الذكاء بتوليد الدرس (مع «دردشة أستاذ» باللهجة السودانية وجداول المقارنة والتدريبات)، والقاموس، والبطاقات، وأسئلة الامتحانات معاً.
            </p>
            <div className="ingest-box" style={{ borderColor: '#1B8A5A', background: '#F2FBF6' }}>
              <label style={{ fontSize: 13, fontWeight: 800, color: '#1B8A5A', display: 'block', marginBottom: 6 }}>
                استيراد حزمة مادة كاملة دفعة واحدة (.json) — بدون نسخ ولصق:
              </label>
              <input type="file" accept=".json" disabled={bundleImporting} onChange={e => handleBundleUpload(e.target.files?.[0])} />
              {bundleImporting && <div style={{ fontSize: 12, color: '#1B8A5A', marginTop: 6 }}>جاري حقن الدروس والقاموس والبطاقات والأسئلة وربطها بالأبواب...</div>}
            </div>
            <div className="grid-2">
              <select value={ingSubject} onChange={e => setIngSubject(e.target.value)}>
                {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
              </select>
              <input className="input" placeholder="اسم الوحدة / الباب (مثلاً: الوحدة الأولى: التجويد)" value={ingUnit} onChange={e => setIngUnit(e.target.value)} />
            </div>
            <div className="ingest-box">
              <label style={{ fontSize: 12, fontWeight: 700, display: 'block', marginBottom: 6 }}>رفع ملف PDF أو نصي (.pdf / .txt / .md) — اختر نطاق الصفحات ثم ارفع الملف:</label>
              <div style={{ display: 'flex', gap: 10, marginBottom: 8, alignItems: 'center' }}>
                <span style={{ fontSize: 12 }}>من صفحة:</span>
                <input className="input" style={{ width: 90, marginBottom: 0 }} type="number" min={1} value={pdfFromPage} onChange={e => setPdfFromPage(Number(e.target.value) || 1)} />
                <span style={{ fontSize: 12 }}>إلى صفحة:</span>
                <input className="input" style={{ width: 90, marginBottom: 0 }} type="number" min={1} value={pdfToPage} onChange={e => setPdfToPage(Number(e.target.value) || 10)} />
              </div>
              <input type="file" accept=".pdf,.txt,.md,.csv" onChange={e => handleFileRead(e.target.files?.[0])} />
            </div>
            <textarea rows={7} placeholder="الصق نص الوحدة أو المذكرة هنا (حتى ١٤,٠٠٠ حرف لكل دفعة)..." value={ingText} onChange={e => setIngText(e.target.value)} />
            <button className="btn-primary" disabled={ingLoading} onClick={runSmartIngest}>
              {ingLoading ? 'جاري التحليل والتفريز...' : 'تحليل وتفريز تلقائي بالذكاء'}
            </button>

            {ingBundle && (
              <div style={{ marginTop: 18 }}>
                <div className="preview-sec">
                  <strong>الدرس المستخرج:</strong> {ingBundle.lesson?.title_ar}
                  <div style={{ fontSize: 12, color: '#5F778E', marginTop: 4 }}>{ingBundle.lesson?.summary_md}</div>
                </div>
                <div className="preview-sec">
                  <strong>مفردات القاموس ({ingBundle.dictionary?.length || 0})</strong> • <strong>البطاقات ({ingBundle.flashcards?.length || 0})</strong> • <strong>الأسئلة ({ingBundle.questions?.length || 0})</strong>
                </div>
                <button className="btn-success" disabled={ingSaving} onClick={saveIngestedBundle}>
                  {ingSaving ? 'جاري الحفظ في Supabase...' : 'حفظ الحزمة كاملة في قاعدة البيانات'}
                </button>
              </div>
            )}
          </div>
        )}

        {tab === 'content' && (
          <div className="grid-2">
            <div className="card">
              <h3>إضافة مادة أو وحدة</h3>
              <form onSubmit={addSubject}>
                <select value={newSubTrack} onChange={e => setNewSubTrack(e.target.value)}>
                  {tracks.map(t => <option key={t.id} value={t.id}>{t.name_ar}</option>)}
                </select>
                <input className="input" placeholder="اسم المادة بالعربية" value={newSubAr} onChange={e => setNewSubAr(e.target.value)} />
                <input className="input" placeholder="الاسم بالإنجليزية" value={newSubEn} onChange={e => setNewSubEn(e.target.value)} />
                <button className="btn-primary" type="submit">إضافة مادة</button>
              </form>
              <hr style={{ margin: '14px 0', borderColor: '#D9E7F4' }} />
              <form onSubmit={addUnit}>
                <select value={newUnitSub} onChange={e => setNewUnitSub(e.target.value)}>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الوحدة" value={newUnitTitle} onChange={e => setNewUnitTitle(e.target.value)} />
                <button className="btn-primary" type="submit">إضافة وحدة</button>
              </form>
            </div>
            <div className="card">
              <h3>{editingLessonId ? 'تعديل الدرس' : 'إضافة درس جديد'}</h3>
              <form onSubmit={saveLesson}>
                <select value={newLessonUnit} onChange={e => setNewLessonUnit(e.target.value)}>
                  {units.map(u => <option key={u.id} value={u.id}>{u.title_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الدرس" value={newLessonTitle} onChange={e => setNewLessonTitle(e.target.value)} />
                <div style={{ display: 'flex', gap: 6, marginBottom: 8 }}>
                  <button type="button" className="btn-outline" onClick={() => setNewLessonContent(c => c + '\n\n> **دردشة أستاذ:** ')}>+ دردشة أستاذ</button>
                  <button type="button" className="btn-outline" onClick={() => setNewLessonContent(c => c + '\n\n| وجه المقارنة | الأول | الثاني |\n|---|---|---|\n| المعنى | ... | ... |')}>+ جدول مقارنة</button>
                </div>
                <textarea rows={3} placeholder="الملخص السريع" value={newLessonSummary} onChange={e => setNewLessonSummary(e.target.value)} />
                <textarea rows={5} placeholder="محتوى الدرس (Markdown)" value={newLessonContent} onChange={e => setNewLessonContent(e.target.value)} />
                <button className="btn-primary" type="submit">حفظ الدرس</button>
              </form>
            </div>
          </div>
        )}

        {tab === 'questions' && (
          <div className="grid-2">
            <div className="card">
              <h3>إضافة سؤال / استيراد JSON جماعي</h3>
              <select value={qSubject} onChange={e => setQSubject(e.target.value)}>
                {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
              </select>
              <select value={qUnit} onChange={e => setQUnit(e.target.value)}>
                <option value="">بدون وحدة محددة</option>
                {subUnits.map(u => <option key={u.id} value={u.id}>{u.title_ar}</option>)}
              </select>
              <form onSubmit={addQuestion}>
                <input className="input" placeholder="نص السؤال" value={qStem} onChange={e => setQStem(e.target.value)} />
                <input className="input" placeholder="الخيار أ" value={qOptA} onChange={e => setQOptA(e.target.value)} />
                <input className="input" placeholder="الخيار ب" value={qOptB} onChange={e => setQOptB(e.target.value)} />
                <input className="input" placeholder="الخيار ج" value={qOptC} onChange={e => setQOptC(e.target.value)} />
                <input className="input" placeholder="الخيار د" value={qOptD} onChange={e => setQOptD(e.target.value)} />
                <select value={qCorrect} onChange={e => setQCorrect(e.target.value as 'A'|'B'|'C'|'D')}>
                  <option value="A">الصحيح: أ</option><option value="B">الصحيح: ب</option>
                  <option value="C">الصحيح: ج</option><option value="D">الصحيح: د</option>
                </select>
                <input className="input" placeholder="التعليل" value={qExp} onChange={e => setQExp(e.target.value)} />
                <button className="btn-primary" type="submit">حفظ السؤال</button>
              </form>
              <hr style={{ margin: '14px 0', borderColor: '#D9E7F4' }} />
              <textarea rows={4} placeholder='استيراد JSON: [{"stem":"...","options":["..."],"correct_index":0,"explanation":"..."}]' value={bulkJson} onChange={e => setBulkJson(e.target.value)} />
              <button className="btn-success" disabled={importingBulk} onClick={importBulkQuestions}>
                {importingBulk ? 'جاري الاستيراد...' : 'استيراد JSON الآن'}
              </button>
            </div>
            <div className="card">
              <h3>الأسئلة ({filteredQs.length})</h3>
              <input className="input" placeholder="بحث في الأسئلة..." value={searchFilter} onChange={e => setSearchFilter(e.target.value)} />
              <select value={filterSubId} onChange={e => setFilterSubId(e.target.value)}>
                <option value="all">كل المواد</option>
                {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
              </select>
              {filteredQs.slice(0, 25).map(q => (
                <div key={q.id} className="row-item">
                  <span style={{ fontSize: 13, flex: 1 }}>{q.stem_ar}</span>
                  <button className="btn-danger" onClick={() => supabase.from('questions').delete().eq('id', q.id).then(() => loadAllData())}>حذف</button>
                </div>
              ))}
            </div>
          </div>
        )}

        {tab === 'flashcards' && (
          <div className="grid-2">
            <div className="card">
              <h3>إضافة بطاقة ذكية ({fcCount})</h3>
              <form onSubmit={addFlashcard}>
                <select value={fcSubject} onChange={e => setFcSubject(e.target.value)}>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                </select>
                <input className="input" placeholder="الوحدة / الباب" value={fcUnitTitle} onChange={e => setFcUnitTitle(e.target.value)} />
                <input className="input" placeholder="الوجه الأمامي (السؤال/المفهوم)" value={fcFront} onChange={e => setFcFront(e.target.value)} />
                <textarea rows={3} placeholder="الوجه الخلفي (الإجابة)" value={fcBack} onChange={e => setFcBack(e.target.value)} />
                <button className="btn-primary" type="submit">إضافة بطاقة</button>
              </form>
              <hr style={{ margin: '14px 0', borderColor: '#D9E7F4' }} />
              {flashcards.slice(0, 12).map(fc => (
                <div key={fc.id} className="row-item">
                  <div style={{ flex: 1 }}>
                    <span className="pill-tag">{fc.unit_title || 'عام'}</span>
                    <strong style={{ fontSize: 13 }}>{fc.front_text}</strong>
                  </div>
                  <button className="btn-danger" onClick={() => supabase.from('flashcards').delete().eq('id', fc.id).then(() => loadAllData())}>حذف</button>
                </div>
              ))}
            </div>

            <div className="card">
              <h3>إدارة القاموس ({dictCount} مفردة)</h3>
              <form onSubmit={addDictTerm}>
                <select value={dtSubject} onChange={e => setDtSubject(e.target.value)}>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                </select>
                <input className="input" placeholder="الباب / الوحدة (مثلاً: الوحدة الأولى: التجويد)" value={dtUnit} onChange={e => setDtUnit(e.target.value)} />
                <input className="input" placeholder="الكلمة أو المصطلح" value={dtTerm} onChange={e => setDtTerm(e.target.value)} />
                <textarea rows={2} placeholder="المعنى الدقيق" value={dtMeaning} onChange={e => setDtMeaning(e.target.value)} />
                <input className="input" placeholder="مثال أو شاهد (اختياري)" value={dtExample} onChange={e => setDtExample(e.target.value)} />
                <button className="btn-primary" type="submit">إضافة للقاموس</button>
              </form>
              <hr style={{ margin: '14px 0', borderColor: '#D9E7F4' }} />
              {dictTerms.slice(0, 15).map(dt => (
                <div key={dt.id} className="row-item">
                  <div style={{ flex: 1 }}>
                    <span className="pill-tag">{dt.unit_title}</span>
                    <strong>{dt.term}:</strong> <span style={{ fontSize: 12 }}>{dt.meaning}</span>
                  </div>
                  <button className="btn-danger" onClick={() => supabase.from('dictionary_terms').delete().eq('id', dt.id).then(() => loadAllData())}>حذف</button>
                </div>
              ))}
            </div>
          </div>
        )}

        {tab === 'students' && (
          <div className="card">
            <h3>المستخدمون ({students.length})</h3>
            <table>
              <thead><tr><th>الاسم</th><th>الدور</th></tr></thead>
              <tbody>
                {students.map(s => <tr key={s.id}><td>{s.full_name}</td><td><span className="badge">{s.role}</span></td></tr>)}
              </tbody>
            </table>
          </div>
        )}

        {tab === 'settings' && (
          <div className="card" style={{ maxWidth: 560 }}>
            <h3>إعدادات قنوات المنصة والتواصل (قابلة للتعديل الفوري)</h3>
            <form onSubmit={saveSettings}>
              <label style={{ fontSize: 12, fontWeight: 700 }}>رقم الواتساب (مع رمز الدولة، مثال: 249912345678)</label>
              <input className="input" placeholder="249..." value={setWhatsapp} onChange={e => setSetWhatsapp(e.target.value)} />
              <label style={{ fontSize: 12, fontWeight: 700 }}>رابط قناة التيلجرام</label>
              <input className="input" placeholder="https://t.me/..." value={setTelegram} onChange={e => setSetTelegram(e.target.value)} />
              <label style={{ fontSize: 12, fontWeight: 700 }}>رابط صفحة الفيسبوك</label>
              <input className="input" placeholder="https://facebook.com/..." value={setFacebook} onChange={e => setSetFacebook(e.target.value)} />
              <label style={{ fontSize: 12, fontWeight: 700 }}>رابط الموقع الإلكتروني للمنصة</label>
              <input className="input" placeholder="https://darb-app-five.vercel.app/home" value={setWebsite} onChange={e => setSetWebsite(e.target.value)} />
              <label style={{ fontSize: 12, fontWeight: 700 }}>عنوان الحصة المباشرة القادمة</label>
              <input className="input" placeholder="مثلاً: مراجعة الميراث — الساعة 8 مساءً" value={setLiveTitle} onChange={e => setSetLiveTitle(e.target.value)} />
              <label style={{ fontSize: 12, fontWeight: 700 }}>رابط قاعة البث المباشر</label>
              <input className="input" placeholder="https://meet.google.com/... أو رابط تيلجرام" value={setLiveUrl} onChange={e => setSetLiveUrl(e.target.value)} />
              <button className="btn-primary" type="submit">حفظ الإعدادات</button>
            </form>
          </div>
        )}
      </main>

      {statusMsg && <div className="toast">{statusMsg}</div>}
    </div>
  );
}
