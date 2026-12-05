'use client';

import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

type Track = { id: string; slug: string; name_ar: string; grade_level: number; exam_date: string | null; is_active: boolean };
type Subject = { id: string; track_id: string; name_ar: string; name_en: string; is_published: boolean; sort_order?: number };
type Unit = { id: string; subject_id: string; title_ar: string; is_published: boolean; sort_order?: number };
type Lesson = { id: string; unit_id: string; title_ar: string; content_md?: string | null; summary_md?: string | null; is_published: boolean; is_free: boolean };
type Question = { id: string; subject_id: string; unit_id?: string | null; stem_ar: string; difficulty: string; is_published: boolean };
type Flashcard = { id: string; subject_id: string; front_ar: string; back_ar: string; is_published?: boolean };
type Profile = { id: string; full_name: string; role: string; academic_track_id: string | null };

export default function AdminPage() {
  const [userEmail, setUserEmail] = useState<string | null>(null);
  const [role, setRole] = useState<string | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authError, setAuthError] = useState('');
  const [loading, setLoading] = useState(true);
  const [statusMsg, setStatusMsg] = useState('');
  const [tab, setTab] = useState<'dashboard' | 'content' | 'questions' | 'flashcards' | 'students'>('dashboard');

  const [tracks, setTracks] = useState<Track[]>([]);
  const [subjects, setSubjects] = useState<Subject[]>([]);
  const [units, setUnits] = useState<Unit[]>([]);
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [questions, setQuestions] = useState<Question[]>([]);
  const [flashcards, setFlashcards] = useState<Flashcard[]>([]);
  const [students, setStudents] = useState<Profile[]>([]);
  const [qCount, setQCount] = useState(0);

  // Filters
  const [searchFilter, setSearchFilter] = useState('');
  const [filterSubId, setFilterSubId] = useState('all');

  // Content Forms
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

  // PDF upload
  const [pdfLessonId, setPdfLessonId] = useState('');
  const [pdfTitle, setPdfTitle] = useState('');
  const [pdfFile, setPdfFile] = useState<File | null>(null);
  const [uploadingPdf, setUploadingPdf] = useState(false);

  // Question Forms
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

  // Flashcard Forms
  const [fcSubject, setFcSubject] = useState('');
  const [fcFront, setFcFront] = useState('');
  const [fcBack, setFcBack] = useState('');

  async function loadAllData() {
    const [tr, sb, un, ls, pr, qs, qsCount, fc] = await Promise.all([
      supabase.from('academic_tracks').select('*').order('grade_level'),
      supabase.from('subjects').select('*').order('sort_order'),
      supabase.from('units').select('*').order('sort_order'),
      supabase.from('lessons').select('id, unit_id, title_ar, content_md, summary_md, is_published, is_free').order('created_at', { ascending: false }),
      supabase.from('profiles').select('id, full_name, role, academic_track_id').order('created_at', { ascending: false }),
      supabase.from('questions').select('id, subject_id, unit_id, stem_ar, difficulty, is_published').order('created_at', { ascending: false }).limit(80),
      supabase.from('questions').select('id', { count: 'exact', head: true }),
      supabase.from('flashcards').select('id, subject_id, front_ar, back_ar').order('created_at', { ascending: false }).limit(80),
    ]);
    if (tr.data) {
      setTracks(tr.data);
      if (tr.data.length && !newSubTrack) setNewSubTrack(tr.data[0].id);
    }
    if (sb.data) {
      setSubjects(sb.data);
      if (sb.data.length && !newUnitSub) setNewUnitSub(sb.data[0].id);
      if (sb.data.length && !qSubject) setQSubject(sb.data[0].id);
      if (sb.data.length && !fcSubject) setFcSubject(sb.data[0].id);
    }
    if (un.data) {
      setUnits(un.data);
      if (un.data.length && !newLessonUnit) setNewLessonUnit(un.data[0].id);
    }
    if (ls.data) {
      setLessons(ls.data);
      if (ls.data.length && !pdfLessonId) setPdfLessonId(ls.data[0].id);
    }
    if (pr.data) setStudents(pr.data);
    if (qs.data) setQuestions(qs.data);
    if (typeof qsCount.count === 'number') setQCount(qsCount.count);
    if (fc.data) setFlashcards(fc.data);
  }

  async function checkSession() {
    setLoading(true);
    const { data: { session } } = await supabase.auth.getSession();
    if (!session) {
      setUserEmail(null);
      setRole(null);
      setLoading(false);
      return;
    }
    const { data: prof } = await supabase.from('profiles').select('role').eq('id', session.user.id).single();
    const staffRoles = ['super_admin', 'content_manager', 'teacher', 'moderator'];
    if (!prof || !staffRoles.includes(prof.role)) {
      await supabase.auth.signOut();
      setAuthError('عذراً، هذا الحساب لا يملك صلاحيات الإدارة.');
      setUserEmail(null);
      setRole(null);
      setLoading(false);
      return;
    }
    setUserEmail(session.user.email ?? 'Admin');
    setRole(prof.role);
    await loadAllData();
    setLoading(false);
  }

  useEffect(() => {
    checkSession();
  }, []);

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setAuthError('');
    const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password: password.trim() });
    if (error) {
      setAuthError(error.message);
      return;
    }
    await checkSession();
  }

  function flash(msg: string) {
    setStatusMsg(msg);
    setTimeout(() => setStatusMsg(''), 3800);
  }

  function trackName(trackId: string) {
    return tracks.find(t => t.id === trackId)?.name_ar || '';
  }

  function subjectName(subId: string) {
    return subjects.find(s => s.id === subId)?.name_ar || '';
  }

  async function updateExamDate(trackId: string, examDate: string) {
    const { error } = await supabase.from('academic_tracks').update({ exam_date: examDate || null }).eq('id', trackId);
    if (error) { flash('خطأ: ' + error.message); return; }
    flash('تم تحديث موعد الامتحان');
    loadAllData();
  }

  async function addSubject(e: React.FormEvent) {
    e.preventDefault();
    if (!newSubTrack || !newSubAr.trim()) return;
    const { error } = await supabase.from('subjects').insert({
      track_id: newSubTrack,
      name_ar: newSubAr.trim(),
      name_en: newSubEn.trim() || newSubAr.trim(),
      is_published: true,
    });
    if (error) { flash('خطأ: ' + error.message); return; }
    setNewSubAr('');
    setNewSubEn('');
    flash('تمت إضافة المادة ونشرها!');
    loadAllData();
  }

  async function toggleSubjectPublish(s: Subject) {
    await supabase.from('subjects').update({ is_published: !s.is_published }).eq('id', s.id);
    flash(s.is_published ? 'تم إخفاء المادة' : 'تم نشر المادة');
    loadAllData();
  }

  async function addUnit(e: React.FormEvent) {
    e.preventDefault();
    if (!newUnitSub || !newUnitTitle.trim()) return;
    const { error } = await supabase.from('units').insert({
      subject_id: newUnitSub,
      title_ar: newUnitTitle.trim(),
      title_en: newUnitTitle.trim(),
      is_published: true,
    });
    if (error) { flash('خطأ: ' + error.message); return; }
    setNewUnitTitle('');
    flash('تمت إضافة الوحدة بنجاح!');
    loadAllData();
  }

  async function deleteUnit(id: string) {
    if (!confirm('حذف الوحدة وكل دروسها؟')) return;
    await supabase.from('units').delete().eq('id', id);
    flash('تم حذف الوحدة');
    loadAllData();
  }

  async function saveLesson(e: React.FormEvent) {
    e.preventDefault();
    if (!newLessonUnit || !newLessonTitle.trim()) return;
    if (editingLessonId) {
      const { error } = await supabase.from('lessons').update({
        unit_id: newLessonUnit,
        title_ar: newLessonTitle.trim(),
        title_en: newLessonTitle.trim(),
        content_md: newLessonContent,
        summary_md: newLessonSummary,
      }).eq('id', editingLessonId);
      if (error) { flash('خطأ: ' + error.message); return; }
      setEditingLessonId(null);
      flash('تم تحديث الدرس بنجاح!');
    } else {
      const { error } = await supabase.from('lessons').insert({
        unit_id: newLessonUnit,
        title_ar: newLessonTitle.trim(),
        title_en: newLessonTitle.trim(),
        content_md: newLessonContent,
        summary_md: newLessonSummary,
        is_free: true,
        is_published: true,
      });
      if (error) { flash('خطأ: ' + error.message); return; }
      flash('تمت إضافة الدرس ونشره!');
    }
    setNewLessonTitle('');
    setNewLessonContent('');
    setNewLessonSummary('');
    loadAllData();
  }

  function startEditLesson(l: Lesson) {
    setEditingLessonId(l.id);
    setNewLessonUnit(l.unit_id);
    setNewLessonTitle(l.title_ar);
    setNewLessonContent(l.content_md || '');
    setNewLessonSummary(l.summary_md || '');
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  async function deleteLesson(id: string) {
    if (!confirm('هل تريد حذف هذا الدرس؟')) return;
    await supabase.from('lessons').delete().eq('id', id);
    flash('تم حذف الدرس');
    loadAllData();
  }

  async function uploadLessonPdf(e: React.FormEvent) {
    e.preventDefault();
    if (!pdfLessonId || !pdfFile) return;
    setUploadingPdf(true);
    const safeName = `${Date.now()}_${pdfFile.name.replace(/[^a-zA-Z0-9._-]/g, '_')}`;
    const { error: upErr } = await supabase.storage.from('darb-materials').upload(`pdfs/${safeName}`, pdfFile, {
      contentType: 'application/pdf',
      upsert: false,
    });
    if (upErr) {
      setUploadingPdf(false);
      flash('خطأ الرفع: ' + upErr.message);
      return;
    }
    const { data: pub } = supabase.storage.from('darb-materials').getPublicUrl(`pdfs/${safeName}`);
    await supabase.from('lesson_resources').insert({
      lesson_id: pdfLessonId,
      title_ar: pdfTitle.trim() || pdfFile.name,
      file_url: pub.publicUrl,
      resource_type: 'pdf',
    });
    setUploadingPdf(false);
    setPdfTitle('');
    setPdfFile(null);
    flash('تم رفع PDF وربطه بالدرس!');
  }

  async function addQuestion(e: React.FormEvent) {
    e.preventDefault();
    if (!qSubject || !qStem.trim()) return;
    const { data: q, error: qErr } = await supabase
      .from('questions')
      .insert({
        subject_id: qSubject,
        unit_id: qUnit || null,
        stem_ar: qStem.trim(),
        difficulty: qDiff,
        is_published: true,
      })
      .select('id')
      .single();

    if (qErr || !q) { flash('خطأ: ' + (qErr?.message || '')); return; }

    const opts = [
      { label: 'A', text: qOptA.trim(), sort: 1 },
      { label: 'B', text: qOptB.trim(), sort: 2 },
      { label: 'C', text: qOptC.trim(), sort: 3 },
      { label: 'D', text: qOptD.trim(), sort: 4 },
    ].filter(o => o.text.length > 0);

    const { data: insertedOpts } = await supabase
      .from('question_options')
      .insert(opts.map(o => ({ question_id: q.id, label: o.label, option_text_ar: o.text, sort_order: o.sort })))
      .select('id, label');

    const correctOpt = insertedOpts?.find(o => o.label === qCorrect);
    if (correctOpt) {
      await supabase.from('answer_keys').insert({
        question_id: q.id,
        correct_option_id: correctOpt.id,
        explanation_ar: qExp.trim(),
      });
    }

    setQStem(''); setQOptA(''); setQOptB(''); setQOptC(''); setQOptD(''); setQExp('');
    flash('تم حفظ السؤال ومفتاح الإجابة!');
    loadAllData();
  }

  async function importBulkQuestions() {
    if (!qSubject || !bulkJson.trim()) return;
    setImportingBulk(true);
    try {
      const parsed = JSON.parse(bulkJson);
      if (!Array.isArray(parsed)) throw new Error('يجب أن يكون بصيغة مصفوفة JSON [...]');
      let ok = 0;
      for (const item of parsed) {
        const stem = (item.stem || item.question || '').toString().trim();
        const optsArr: string[] = Array.isArray(item.options) ? item.options : [];
        const corrIdx = typeof item.correct_index === 'number' ? item.correct_index : 0;
        if (!stem || optsArr.length < 2) continue;

        const { data: q } = await supabase
          .from('questions')
          .insert({
            subject_id: qSubject,
            unit_id: qUnit || null,
            stem_ar: stem,
            difficulty: item.difficulty || qDiff,
            is_published: true,
          })
          .select('id')
          .single();
        if (!q) continue;

        const labels = ['A', 'B', 'C', 'D'];
        const { data: insOpts } = await supabase
          .from('question_options')
          .insert(optsArr.slice(0, 4).map((txt, idx) => ({
            question_id: q.id,
            label: labels[idx],
            option_text_ar: txt.toString(),
            sort_order: idx + 1,
          })))
          .select('id, label');

        const cOpt = insOpts?.find(o => o.label === labels[corrIdx]);
        if (cOpt) {
          await supabase.from('answer_keys').insert({
            question_id: q.id,
            correct_option_id: cOpt.id,
            explanation_ar: (item.explanation || '').toString(),
          });
        }
        ok++;
      }
      setBulkJson('');
      flash(`تم استيراد ${ok} سؤالاً بنجاح!`);
      loadAllData();
    } catch (err: unknown) {
      flash('خطأ في الصيغة: ' + (err instanceof Error ? err.message : String(err)));
    } finally {
      setImportingBulk(false);
    }
  }

  async function deleteQuestion(id: string) {
    await supabase.from('questions').delete().eq('id', id);
    flash('تم حذف السؤال');
    loadAllData();
  }

  async function addFlashcard(e: React.FormEvent) {
    e.preventDefault();
    if (!fcSubject || !fcFront.trim() || !fcBack.trim()) return;
    const { error } = await supabase.from('flashcards').insert({
      subject_id: fcSubject,
      front_ar: fcFront.trim(),
      back_ar: fcBack.trim(),
    });
    if (error) { flash('خطأ: ' + error.message); return; }
    setFcFront(''); setFcBack('');
    flash('تمت إضافة البطاقة التعليمية!');
    loadAllData();
  }

  async function deleteFlashcard(id: string) {
    await supabase.from('flashcards').delete().eq('id', id);
    flash('تم حذف البطاقة');
    loadAllData();
  }

  async function updateStudentRole(id: string, newRole: string) {
    const { error } = await supabase.from('profiles').update({ role: newRole }).eq('id', id);
    if (error) { flash('خطأ: ' + error.message); return; }
    flash('تم تحديث صلاحية المستخدم');
    loadAllData();
  }

  if (loading) {
    return <div className="container" style={{ paddingTop: 80, textAlign: 'center' }}>جاري تحميل لوحة إدارة دَرْب...</div>;
  }

  if (!userEmail) {
    return (
      <div className="container" style={{ maxWidth: 440, paddingTop: 80 }}>
        <div className="card">
          <h2 style={{ color: 'var(--deep)', marginBottom: 6 }}>دَرْب | DARB — لوحة الإدارة</h2>
          <p style={{ fontSize: 13, color: 'var(--muted)', marginBottom: 16 }}>
            طريقك نحو فهم أفضل ونتائج أقوى
          </p>
          <form onSubmit={handleLogin}>
            <input className="input" type="email" placeholder="البريد الإلكتروني للإدارة" value={email} onChange={e => setEmail(e.target.value)} required />
            <input className="input" type="password" placeholder="كلمة المرور" value={password} onChange={e => setPassword(e.target.value)} required />
            {authError && <p style={{ color: 'var(--danger)', fontSize: 12, marginBottom: 10 }}>{authError}</p>}
            <button className="btn-primary" style={{ width: '100%' }} type="submit">دخول الإدارة</button>
          </form>
        </div>
      </div>
    );
  }

  const filteredQuestions = questions.filter(q =>
    (filterSubId === 'all' || q.subject_id === filterSubId) &&
    (!searchFilter.trim() || q.stem_ar.includes(searchFilter.trim()))
  );

  const filteredLessons = lessons.filter(l =>
    !searchFilter.trim() || l.title_ar.includes(searchFilter.trim())
  );

  return (
    <div>
      <header className="header">
        <div className="header-row">
          <div>
            <strong style={{ fontSize: 18 }}>دَرْب | DARB — لوحة الإدارة الشاملة</strong>
            <span style={{ fontSize: 11, opacity: 0.85, marginRight: 10 }}>{userEmail} ({role})</span>
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <button className="btn-outline" onClick={loadAllData}>تحديث البيانات</button>
            <button className="btn-danger" onClick={() => supabase.auth.signOut().then(checkSession)}>خروج</button>
          </div>
        </div>
      </header>

      <main className="container">
        {statusMsg && <div className="toast">{statusMsg}</div>}

        <div className="tabs">
          <button className={`tab-btn ${tab === 'dashboard' ? 'active' : ''}`} onClick={() => setTab('dashboard')}>لوحة الإحصائيات</button>
          <button className={`tab-btn ${tab === 'content' ? 'active' : ''}`} onClick={() => setTab('content')}>المواد والدروس</button>
          <button className={`tab-btn ${tab === 'questions' ? 'active' : ''}`} onClick={() => setTab('questions')}>بنك الأسئلة والاستيراد</button>
          <button className={`tab-btn ${tab === 'flashcards' ? 'active' : ''}`} onClick={() => setTab('flashcards')}>البطاقات التعليمية</button>
          <button className={`tab-btn ${tab === 'students' ? 'active' : ''}`} onClick={() => setTab('students')}>الطلاب والمساقات</button>
        </div>

        {tab === 'dashboard' && (
          <>
            <div className="grid-4">
              <div className="kpi-card"><span className="kpi-val">{subjects.length}</span><span className="kpi-lbl">المواد الدراسية</span></div>
              <div className="kpi-card"><span className="kpi-val">{units.length}</span><span className="kpi-lbl">الوحدات التعليمية</span></div>
              <div className="kpi-card"><span className="kpi-val">{lessons.length}</span><span className="kpi-lbl">الدروس المنشورة</span></div>
              <div className="kpi-card"><span className="kpi-val">{qCount}</span><span className="kpi-lbl">أسئلة الامتحانات</span></div>
              <div className="kpi-card"><span className="kpi-val">{flashcards.length}</span><span className="kpi-lbl">البطاقات التعليمية</span></div>
              <div className="kpi-card"><span className="kpi-val">{students.length}</span><span className="kpi-lbl">حسابات المستخدمين</span></div>
            </div>

            <div className="card">
              <h3>تغطية المنهج حسب المادة (لمتابعة سباق الـ 3 أيام)</h3>
              <div style={{ overflowX: 'auto' }}>
                <table>
                  <thead>
                    <tr>
                      <th>المادة</th>
                      <th>المساق</th>
                      <th>الوحدات</th>
                      <th>الحالة</th>
                      <th>إجراء</th>
                    </tr>
                  </thead>
                  <tbody>
                    {subjects.map(s => {
                      const uCount = units.filter(u => u.subject_id === s.id).length;
                      return (
                        <tr key={s.id}>
                          <td><strong>{s.name_ar}</strong></td>
                          <td>{trackName(s.track_id)}</td>
                          <td>{uCount} وحدة</td>
                          <td><span className={`badge ${s.is_published ? 'badge-green' : 'badge-warn'}`}>{s.is_published ? 'منشورة' : 'مخفية'}</span></td>
                          <td>
                            <button className="btn-outline" onClick={() => toggleSubjectPublish(s)}>
                              {s.is_published ? 'إخفاء' : 'نشر'}
                            </button>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          </>
        )}

        {tab === 'content' && (
          <>
            <div className="grid-2">
              <div className="card">
                <h3>1. إضافة مادة جديدة</h3>
                <form onSubmit={addSubject}>
                  <select value={newSubTrack} onChange={e => setNewSubTrack(e.target.value)}>
                    {tracks.map(t => <option key={t.id} value={t.id}>{t.name_ar}</option>)}
                  </select>
                  <input className="input" placeholder="اسم المادة بالعربية" value={newSubAr} onChange={e => setNewSubAr(e.target.value)} required />
                  <input className="input" placeholder="الاسم بالإنجليزية (اختياري)" value={newSubEn} onChange={e => setNewSubEn(e.target.value)} />
                  <button className="btn-primary" type="submit">إضافة المادة</button>
                </form>
              </div>

              <div className="card">
                <h3>2. إضافة وحدة تعليمية</h3>
                <form onSubmit={addUnit}>
                  <select value={newUnitSub} onChange={e => setNewUnitSub(e.target.value)}>
                    {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                  </select>
                  <input className="input" placeholder="عنوان الوحدة" value={newUnitTitle} onChange={e => setNewUnitTitle(e.target.value)} required />
                  <button className="btn-primary" type="submit">إضافة الوحدة</button>
                </form>
              </div>
            </div>

            <div className="card">
              <h3>{editingLessonId ? 'تعديل درس حالي' : '3. إضافة درس جديد'}</h3>
              <form onSubmit={saveLesson}>
                <select value={newLessonUnit} onChange={e => setNewLessonUnit(e.target.value)}>
                  {units.map(u => <option key={u.id} value={u.id}>{subjectName(u.subject_id)} — {u.title_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الدرس" value={newLessonTitle} onChange={e => setNewLessonTitle(e.target.value)} required />
                <textarea rows={6} placeholder="نص الدرس التفصيلي (يدعم العناوين ## والنقاط - والقوانين العربية)" value={newLessonContent} onChange={e => setNewLessonContent(e.target.value)} />
                <textarea rows={2} placeholder="الخلاصة وأهم النقاط" value={newLessonSummary} onChange={e => setNewLessonSummary(e.target.value)} />
                <div style={{ display: 'flex', gap: 8 }}>
                  <button className="btn-primary" type="submit">{editingLessonId ? 'حفظ التعديلات' : 'حفظ ونشر الدرس'}</button>
                  {editingLessonId && (
                    <button type="button" className="btn-outline" onClick={() => { setEditingLessonId(null); setNewLessonTitle(''); setNewLessonContent(''); setNewLessonSummary(''); }}>
                      إلغاء التعديل
                    </button>
                  )}
                </div>
              </form>
            </div>

            <div className="card">
              <h3>4. إرفاق ملف PDF بدرس</h3>
              <form onSubmit={uploadLessonPdf}>
                <select value={pdfLessonId} onChange={e => setPdfLessonId(e.target.value)}>
                  {lessons.map(l => <option key={l.id} value={l.id}>{l.title_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الملزمة أو الورقة" value={pdfTitle} onChange={e => setPdfTitle(e.target.value)} />
                <input className="input" type="file" accept="application/pdf" onChange={e => setPdfFile(e.target.files?.[0] || null)} required />
                <button className="btn-primary" type="submit" disabled={uploadingPdf}>{uploadingPdf ? 'جاري الرفع...' : 'رفع وربط PDF'}</button>
              </form>
            </div>

            <div className="card">
              <h3>قائمة الدروس ({filteredLessons.length})</h3>
              <input className="input" placeholder="ابحث في الدروس..." value={searchFilter} onChange={e => setSearchFilter(e.target.value)} />
              {filteredLessons.slice(0, 40).map(l => (
                <div key={l.id} className="row-item">
                  <span><strong>{l.title_ar}</strong></span>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <button className="btn-outline" onClick={() => startEditLesson(l)}>تعديل</button>
                    <button className="btn-danger" onClick={() => deleteLesson(l.id)}>حذف</button>
                  </div>
                </div>
              ))}
            </div>
          </>
        )}

        {tab === 'questions' && (
          <>
            <div className="grid-2">
              <div className="card">
                <h3>إضافة سؤال اختيار من متعدد</h3>
                <form onSubmit={addQuestion}>
                  <select value={qSubject} onChange={e => setQSubject(e.target.value)}>
                    {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                  </select>
                  <div style={{ display: 'flex', gap: 8 }}>
                    <select value={qUnit} onChange={e => setQUnit(e.target.value)}>
                      <option value="">عام (كل المادة)</option>
                      {units.filter(u => u.subject_id === qSubject).map(u => <option key={u.id} value={u.id}>{u.title_ar}</option>)}
                    </select>
                    <select value={qDiff} onChange={e => setQDiff(e.target.value as 'easy' | 'medium' | 'hard')}>
                      <option value="easy">سهل</option>
                      <option value="medium">متوسط</option>
                      <option value="hard">صعب (شهادة)</option>
                    </select>
                  </div>
                  <textarea rows={2} placeholder="نص السؤال" value={qStem} onChange={e => setQStem(e.target.value)} required />
                  <input className="input" placeholder="الخيار A" value={qOptA} onChange={e => setQOptA(e.target.value)} required />
                  <input className="input" placeholder="الخيار B" value={qOptB} onChange={e => setQOptB(e.target.value)} required />
                  <input className="input" placeholder="الخيار C" value={qOptC} onChange={e => setQOptC(e.target.value)} />
                  <input className="input" placeholder="الخيار D" value={qOptD} onChange={e => setQOptD(e.target.value)} />
                  <select value={qCorrect} onChange={e => setQCorrect(e.target.value as 'A' | 'B' | 'C' | 'D')}>
                    <option value="A">الإجابة الصحيحة: A</option>
                    <option value="B">الإجابة الصحيحة: B</option>
                    <option value="C">الإجابة الصحيحة: C</option>
                    <option value="D">الإجابة الصحيحة: D</option>
                  </select>
                  <input className="input" placeholder="الشرح أو الدليل (يظهر للطالب بعد التسليم)" value={qExp} onChange={e => setQExp(e.target.value)} />
                  <button className="btn-primary" type="submit">حفظ السؤال</button>
                </form>
              </div>

              <div className="card">
                <h3>مستورد الأسئلة الجماعي (دفعة واحدة)</h3>
                <p style={{ fontSize: 12, color: 'var(--muted)', marginBottom: 8 }}>
                  الصق مصفوفة JSON تحتوي على الأسئلة المختارة للمادة المحددة يساراً، وسيتم رفعها وحفظ مفاتيح إجاباتها دفعة واحدة:
                </p>
                <pre style={{ fontSize: 11, background: 'var(--bg)', padding: 8, borderRadius: 8, marginBottom: 8, direction: 'ltr', textAlign: 'left' }}>
                  {`[{"stem":"السؤال","options":["أ","ب","ج","د"],"correct_index":0,"explanation":"التعليل"}]`}
                </pre>
                <textarea rows={9} placeholder="الصق كود JSON هنا..." value={bulkJson} onChange={e => setBulkJson(e.target.value)} style={{ direction: 'ltr', textAlign: 'left' }} />
                <button className="btn-primary" onClick={importBulkQuestions} disabled={importingBulk}>
                  {importingBulk ? 'جاري الاستيراد...' : 'استيراد الأسئلة الآن'}
                </button>
              </div>
            </div>

            <div className="card">
              <h3>الأسئلة المسجلة ({filteredQuestions.length} من أصل {qCount})</h3>
              <div className="grid-2">
                <select value={filterSubId} onChange={e => setFilterSubId(e.target.value)}>
                  <option value="all">كل المواد</option>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                </select>
                <input className="input" placeholder="ابحث في نص السؤال..." value={searchFilter} onChange={e => setSearchFilter(e.target.value)} />
              </div>
              {filteredQuestions.map(q => (
                <div key={q.id} className="row-item">
                  <div style={{ flex: 1 }}>
                    <strong>{q.stem_ar}</strong>
                    <div style={{ fontSize: 11, color: 'var(--muted)' }}>{subjectName(q.subject_id)} • {q.difficulty}</div>
                  </div>
                  <button className="btn-danger" onClick={() => deleteQuestion(q.id)}>حذف</button>
                </div>
              ))}
            </div>
          </>
        )}

        {tab === 'flashcards' && (
          <div className="grid-2">
            <div className="card">
              <h3>إضافة بطاقة تعليمية جديدة</h3>
              <form onSubmit={addFlashcard}>
                <select value={fcSubject} onChange={e => setFcSubject(e.target.value)}>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar}</option>)}
                </select>
                <textarea rows={2} placeholder="الوجه الأمامي (السؤال أو المصطلح)" value={fcFront} onChange={e => setFcFront(e.target.value)} required />
                <textarea rows={3} placeholder="الوجه الخلفي (الإجابة أو التعريف)" value={fcBack} onChange={e => setFcBack(e.target.value)} required />
                <button className="btn-primary" type="submit">إضافة البطاقة</button>
              </form>
            </div>
            <div className="card">
              <h3>البطاقات الحالية ({flashcards.length})</h3>
              {flashcards.map(fc => (
                <div key={fc.id} className="row-item">
                  <div style={{ flex: 1 }}>
                    <strong>{fc.front_ar}</strong>
                    <div style={{ fontSize: 12, color: 'var(--muted)' }}>{subjectName(fc.subject_id)} — {fc.back_ar}</div>
                  </div>
                  <button className="btn-danger" onClick={() => deleteFlashcard(fc.id)}>حذف</button>
                </div>
              ))}
            </div>
          </div>
        )}

        {tab === 'students' && (
          <div className="grid-2">
            <div className="card">
              <h3>الطلاب والمشرفون ({students.length})</h3>
              {students.map(st => (
                <div key={st.id} className="row-item">
                  <div>
                    <strong>{st.full_name}</strong>
                    <div style={{ fontSize: 11, color: 'var(--muted)' }}>{st.academic_track_id ? trackName(st.academic_track_id) : 'الشهادة السودانية'}</div>
                  </div>
                  <select style={{ width: 'auto', marginBottom: 0 }} value={st.role} onChange={e => updateStudentRole(st.id, e.target.value)}>
                    <option value="student">طالب</option>
                    <option value="teacher">أستاذ</option>
                    <option value="content_manager">مدير محتوى</option>
                    <option value="super_admin">مدير عام</option>
                  </select>
                </div>
              ))}
            </div>

            <div className="card">
              <h3>مواعيد امتحانات المساقات</h3>
              {tracks.map(tr => (
                <div key={tr.id} className="row-item">
                  <strong>{tr.name_ar}</strong>
                  <input
                    type="date"
                    className="input"
                    style={{ width: 'auto', marginBottom: 0 }}
                    defaultValue={tr.exam_date || '2027-04-24'}
                    onBlur={e => updateExamDate(tr.id, e.target.value)}
                  />
                </div>
              ))}
            </div>
          </div>
        )}
      </main>
    </div>
  );
}
