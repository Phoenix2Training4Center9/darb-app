'use client';

import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

type Track = { id: string; slug: string; name_ar: string; grade_level: number; exam_date: string | null; is_active: boolean };
type Subject = { id: string; track_id: string; name_ar: string; name_en: string; is_published: boolean };
type Unit = { id: string; subject_id: string; title_ar: string; is_published: boolean };
type Lesson = { id: string; unit_id: string; title_ar: string; is_published: boolean; is_free: boolean };
type Profile = { id: string; full_name: string; role: string; academic_track_id: string | null };

export default function AdminPage() {
  const [userEmail, setUserEmail] = useState<string | null>(null);
  const [role, setRole] = useState<string | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authError, setAuthError] = useState('');
  const [loading, setLoading] = useState(true);
  const [statusMsg, setStatusMsg] = useState('');
  const [tab, setTab] = useState<'dashboard' | 'tracks' | 'content' | 'questions' | 'students'>('dashboard');

  const [tracks, setTracks] = useState<Track[]>([]);
  const [subjects, setSubjects] = useState<Subject[]>([]);
  const [units, setUnits] = useState<Unit[]>([]);
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [students, setStudents] = useState<Profile[]>([]);
  const [qCount, setQCount] = useState(0);

  // Forms
  const [newSubTrack, setNewSubTrack] = useState('');
  const [newSubAr, setNewSubAr] = useState('');
  const [newSubEn, setNewSubEn] = useState('');

  const [newUnitSub, setNewUnitSub] = useState('');
  const [newUnitTitle, setNewUnitTitle] = useState('');

  const [newLessonUnit, setNewLessonUnit] = useState('');
  const [newLessonTitle, setNewLessonTitle] = useState('');
  const [newLessonContent, setNewLessonContent] = useState('');
  const [newLessonSummary, setNewLessonSummary] = useState('');

  // PDF upload state
  const [pdfLessonId, setPdfLessonId] = useState('');
  const [pdfTitle, setPdfTitle] = useState('');
  const [pdfFile, setPdfFile] = useState<File | null>(null);
  const [uploadingPdf, setUploadingPdf] = useState(false);

  const [qSubject, setQSubject] = useState('');
  const [qStem, setQStem] = useState('');
  const [qOptA, setQOptA] = useState('');
  const [qOptB, setQOptB] = useState('');
  const [qOptC, setQOptC] = useState('');
  const [qOptD, setQOptD] = useState('');
  const [qCorrect, setQCorrect] = useState<'A' | 'B' | 'C' | 'D'>('A');
  const [qExp, setQExp] = useState('');

  async function loadAllData() {
    const [tr, sb, un, ls, pr, qs] = await Promise.all([
      supabase.from('academic_tracks').select('*').order('grade_level'),
      supabase.from('subjects').select('*').order('sort_order'),
      supabase.from('units').select('*').order('sort_order'),
      supabase.from('lessons').select('id, unit_id, title_ar, is_published, is_free').order('created_at', { ascending: false }),
      supabase.from('profiles').select('id, full_name, role, academic_track_id').order('created_at', { ascending: false }),
      supabase.from('questions').select('id', { count: 'exact', head: true }),
    ]);
    if (tr.data) {
      setTracks(tr.data);
      if (tr.data.length && !newSubTrack) setNewSubTrack(tr.data[0].id);
    }
    if (sb.data) {
      setSubjects(sb.data);
      if (sb.data.length && !newUnitSub) setNewUnitSub(sb.data[0].id);
      if (sb.data.length && !qSubject) setQSubject(sb.data[0].id);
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
    if (typeof qs.count === 'number') setQCount(qs.count);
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
    setTimeout(() => setStatusMsg(''), 3500);
  }

  function trackName(trackId: string) {
    return tracks.find(t => t.id === trackId)?.name_ar || '';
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
    flash('تمت إضافة المادة ونشرها في التطبيق!');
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

  async function addLesson(e: React.FormEvent) {
    e.preventDefault();
    if (!newLessonUnit || !newLessonTitle.trim()) return;
    const { error } = await supabase.from('lessons').insert({
      unit_id: newLessonUnit,
      title_ar: newLessonTitle.trim(),
      title_en: newLessonTitle.trim(),
      content_md: newLessonContent.trim(),
      summary_md: newLessonSummary.trim(),
      is_free: true,
      is_published: true,
    });
    if (error) { flash('خطأ: ' + error.message); return; }
    setNewLessonTitle('');
    setNewLessonContent('');
    setNewLessonSummary('');
    flash('تم نشر الدرس في التطبيق!');
    loadAllData();
  }

  async function uploadPdfResource(e: React.FormEvent) {
    e.preventDefault();
    if (!pdfLessonId || !pdfFile) { flash('اختر الدرس وملف PDF أولاً'); return; }
    setUploadingPdf(true);
    try {
      const safeName = `${Date.now()}.pdf`;
      const path = `lessons/${pdfLessonId}/${safeName}`;
      const { error: upErr } = await supabase.storage
        .from('darb-materials')
        .upload(path, pdfFile, { contentType: 'application/pdf', upsert: false });
      if (upErr) { flash('خطأ في الرفع: ' + upErr.message); setUploadingPdf(false); return; }

      const { data: pub } = supabase.storage.from('darb-materials').getPublicUrl(path);
      const { error: dbErr } = await supabase.from('lesson_resources').insert({
        lesson_id: pdfLessonId,
        resource_type: 'pdf',
        title_ar: pdfTitle.trim() || pdfFile.name,
        storage_path: path,
        external_url: pub.publicUrl,
        file_size_bytes: pdfFile.size,
        is_downloadable: true,
      });
      if (dbErr) { flash('خطأ في الحفظ: ' + dbErr.message); setUploadingPdf(false); return; }

      setPdfTitle('');
      setPdfFile(null);
      flash('تم رفع ملف PDF وربطه بالدرس بنجاح!');
    } finally {
      setUploadingPdf(false);
    }
  }

  async function addQuestion(e: React.FormEvent) {
    e.preventDefault();
    if (!qSubject || !qStem.trim() || !qOptA.trim() || !qOptB.trim()) return;
    const { data: qData, error: qErr } = await supabase
      .from('questions')
      .insert({
        subject_id: qSubject,
        question_type: 'mcq',
        difficulty: 'medium',
        stem_ar: qStem.trim(),
        explanation_ar: qExp.trim(),
        is_verified_by_teacher: true,
        is_published: true,
      })
      .select('id')
      .single();
    if (qErr || !qData) { flash('خطأ: ' + (qErr?.message || 'فشل الحفظ')); return; }

    const opts = [
      { label: 'A', text: qOptA.trim(), order: 1 },
      { label: 'B', text: qOptB.trim(), order: 2 },
      ...(qOptC.trim() ? [{ label: 'C', text: qOptC.trim(), order: 3 }] : []),
      ...(qOptD.trim() ? [{ label: 'D', text: qOptD.trim(), order: 4 }] : []),
    ];
    const { data: insertedOpts, error: optErr } = await supabase
      .from('question_options')
      .insert(opts.map(o => ({ question_id: qData.id, label: o.label, option_text_ar: o.text, sort_order: o.order })))
      .select('id, label');
    if (optErr || !insertedOpts) { flash('خطأ في الخيارات: ' + (optErr?.message || '')); return; }

    const correctOpt = insertedOpts.find(o => o.label === qCorrect) || insertedOpts[0];
    await supabase.from('answer_keys').insert({ question_id: qData.id, correct_option_id: correctOpt.id });

    setQStem(''); setQOptA(''); setQOptB(''); setQOptC(''); setQOptD(''); setQExp('');
    flash('تمت إضافة السؤال ومفتاح الإجابة الآمن!');
    loadAllData();
  }

  if (loading) return <div className="container"><p>جاري التحميل...</p></div>;

  if (!userEmail) {
    return (
      <div className="container" style={{ maxWidth: 420, marginTop: 60 }}>
        <div className="card">
          <h1 style={{ fontSize: 22, color: 'var(--deep)', marginBottom: 4 }}>DARB Admin Panel</h1>
          <p style={{ fontSize: 13, color: '#56708A', marginBottom: 16 }}>سجّل الدخول بحساب المشرف العام لإدارة منصة دَرْب</p>
          <form onSubmit={handleLogin}>
            <input className="input" type="email" placeholder="البريد الإلكتروني" value={email} onChange={e => setEmail(e.target.value)} required />
            <input className="input" type="password" placeholder="كلمة المرور" value={password} onChange={e => setPassword(e.target.value)} required />
            {authError && <p style={{ color: 'crimson', fontSize: 12, marginBottom: 10 }}>{authError}</p>}
            <button type="submit" className="btn-primary" style={{ width: '100%' }}>دخول لوحة الإدارة</button>
          </form>
        </div>
      </div>
    );
  }

  return (
    <div>
      <header className="header">
        <div className="header-row">
          <div>
            <strong style={{ fontSize: 18, color: 'var(--deep)' }}>دَرْب | DARB Admin</strong>
            <span className="badge" style={{ marginRight: 8 }}>{role}</span>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <span style={{ fontSize: 12 }}>{userEmail}</span>
            <button className="btn-outline" onClick={async () => { await supabase.auth.signOut(); checkSession(); }}>خروج</button>
          </div>
        </div>
      </header>

      <main className="container">
        {statusMsg && <div className="card" style={{ background: '#ECFDF5', color: '#065F46', fontWeight: 700 }}>{statusMsg}</div>}

        <div className="tabs">
          <button className={`tab-btn ${tab === 'dashboard' ? 'active' : ''}`} onClick={() => setTab('dashboard')}>لوحة القيادة</button>
          <button className={`tab-btn ${tab === 'tracks' ? 'active' : ''}`} onClick={() => setTab('tracks')}>الصفوف وموعد الامتحان</button>
          <button className={`tab-btn ${tab === 'content' ? 'active' : ''}`} onClick={() => setTab('content')}>المواد والوحدات والدروس وPDF</button>
          <button className={`tab-btn ${tab === 'questions' ? 'active' : ''}`} onClick={() => setTab('questions')}>بنك الأسئلة</button>
          <button className={`tab-btn ${tab === 'students' ? 'active' : ''}`} onClick={() => setTab('students')}>الطلاب</button>
        </div>

        {tab === 'dashboard' && (
          <div className="grid-4">
            <div className="card"><div>المستخدمون</div><strong style={{ fontSize: 26, color: 'var(--primary)' }}>{students.length}</strong></div>
            <div className="card"><div>الصفوف والمساقات</div><strong style={{ fontSize: 26, color: 'var(--primary)' }}>{tracks.length}</strong></div>
            <div className="card"><div>المواد</div><strong style={{ fontSize: 26, color: 'var(--primary)' }}>{subjects.length}</strong></div>
            <div className="card"><div>الدروس / الأسئلة</div><strong style={{ fontSize: 26, color: 'var(--primary)' }}>{lessons.length} / {qCount}</strong></div>
          </div>
        )}

        {tab === 'tracks' && (
          <div className="card">
            <h2 style={{ fontSize: 16, marginBottom: 12, color: 'var(--deep)' }}>إدارة الصفوف الدراسية وموعد الامتحان</h2>
            {tracks.map(t => (
              <div key={t.id} className="row-item">
                <div>
                  <strong>{t.name_ar}</strong> <span className="badge">الصف {t.grade_level}</span>
                </div>
                <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                  <input
                    type="date"
                    defaultValue={t.exam_date || ''}
                    onChange={e => updateExamDate(t.id, e.target.value)}
                    style={{ padding: '6px 10px', borderRadius: 8, border: '1px solid var(--border)' }}
                  />
                </div>
              </div>
            ))}
          </div>
        )}

        {tab === 'content' && (
          <div className="grid-2">
            <div className="card">
              <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>1. إضافة مادة جديدة</h2>
              <form onSubmit={addSubject}>
                <select value={newSubTrack} onChange={e => setNewSubTrack(e.target.value)}>
                  {tracks.map(t => <option key={t.id} value={t.id}>{t.name_ar}</option>)}
                </select>
                <input className="input" placeholder="اسم المادة بالعربية" value={newSubAr} onChange={e => setNewSubAr(e.target.value)} required />
                <input className="input" placeholder="اسم المادة بالإنجليزية" value={newSubEn} onChange={e => setNewSubEn(e.target.value)} />
                <button type="submit" className="btn-primary">حفظ ونشر المادة</button>
              </form>
            </div>

            <div className="card">
              <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>2. إضافة وحدة دراسية</h2>
              <form onSubmit={addUnit}>
                <select value={newUnitSub} onChange={e => setNewUnitSub(e.target.value)}>
                  {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar} ({trackName(s.track_id)})</option>)}
                </select>
                <input className="input" placeholder="عنوان الوحدة (مثلاً: الوحدة الأولى)" value={newUnitTitle} onChange={e => setNewUnitTitle(e.target.value)} required />
                <button type="submit" className="btn-primary">إضافة الوحدة</button>
              </form>
            </div>

            <div className="card">
              <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>3. إضافة درس جديد</h2>
              <form onSubmit={addLesson}>
                <select value={newLessonUnit} onChange={e => setNewLessonUnit(e.target.value)}>
                  {units.map(u => <option key={u.id} value={u.id}>{u.title_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الدرس" value={newLessonTitle} onChange={e => setNewLessonTitle(e.target.value)} required />
                <textarea rows={3} placeholder="شرح الدرس..." value={newLessonContent} onChange={e => setNewLessonContent(e.target.value)} />
                <textarea rows={2} placeholder="ملخص الدرس السريع..." value={newLessonSummary} onChange={e => setNewLessonSummary(e.target.value)} />
                <button type="submit" className="btn-primary">نشر الدرس في التطبيق</button>
              </form>
            </div>

            <div className="card">
              <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>4. رفع ملف PDF / مذكرة لدرس</h2>
              <form onSubmit={uploadPdfResource}>
                <select value={pdfLessonId} onChange={e => setPdfLessonId(e.target.value)}>
                  {lessons.map(l => <option key={l.id} value={l.id}>{l.title_ar}</option>)}
                </select>
                <input className="input" placeholder="عنوان الملف (مثلاً: مذكرة الباب الأول)" value={pdfTitle} onChange={e => setPdfTitle(e.target.value)} />
                <input className="input" type="file" accept="application/pdf" onChange={e => setPdfFile(e.target.files?.[0] || null)} required />
                <button type="submit" className="btn-primary" disabled={uploadingPdf}>
                  {uploadingPdf ? 'جاري الرفع...' : 'رفع ملف PDF للدرس'}
                </button>
              </form>
            </div>
          </div>
        )}

        {tab === 'questions' && (
          <div className="card">
            <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>إضافة سؤال اختيار من متعدد (مع حماية مفتاح الإجابة)</h2>
            <form onSubmit={addQuestion}>
              <select value={qSubject} onChange={e => setQSubject(e.target.value)}>
                {subjects.map(s => <option key={s.id} value={s.id}>{s.name_ar} ({trackName(s.track_id)})</option>)}
              </select>
              <textarea rows={2} placeholder="نص السؤال..." value={qStem} onChange={e => setQStem(e.target.value)} required />
              <div className="grid-2">
                <input className="input" placeholder="الخيار أ (A)" value={qOptA} onChange={e => setQOptA(e.target.value)} required />
                <input className="input" placeholder="الخيار ب (B)" value={qOptB} onChange={e => setQOptB(e.target.value)} required />
                <input className="input" placeholder="الخيار ج (C)" value={qOptC} onChange={e => setQOptC(e.target.value)} />
                <input className="input" placeholder="الخيار د (D)" value={qOptD} onChange={e => setQOptD(e.target.value)} />
              </div>
              <select value={qCorrect} onChange={e => setQCorrect(e.target.value as 'A' | 'B' | 'C' | 'D')}>
                <option value="A">الإجابة الصحيحة: الخيار أ (A)</option>
                <option value="B">الإجابة الصحيحة: الخيار ب (B)</option>
                <option value="C">الإجابة الصحيحة: الخيار ج (C)</option>
                <option value="D">الإجابة الصحيحة: الخيار د (D)</option>
              </select>
              <textarea rows={2} placeholder="تفسير الإجابة..." value={qExp} onChange={e => setQExp(e.target.value)} />
              <button type="submit" className="btn-primary">حفظ السؤال ومفتاح الإجابة</button>
            </form>
          </div>
        )}

        {tab === 'students' && (
          <div className="card">
            <h2 style={{ fontSize: 16, marginBottom: 10, color: 'var(--deep)' }}>قائمة المستخدمين ({students.length})</h2>
            {students.map(st => (
              <div key={st.id} className="row-item">
                <strong>{st.full_name}</strong>
                <span className="badge">{st.role}</span>
              </div>
            ))}
          </div>
        )}
      </main>
    </div>
  );
}
