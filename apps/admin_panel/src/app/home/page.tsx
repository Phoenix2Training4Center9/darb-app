import Link from 'next/link';
import { createClient } from '@supabase/supabase-js';

export const dynamic = 'force-dynamic';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';

export default async function PublicPlatformPage() {
  const supabase = createClient(SUPABASE_URL, SUPABASE_ANON);
  const [settingsRes, subjectsRes, lessonsCountRes, cardsCountRes, qCountRes] = await Promise.all([
    supabase.from('app_settings').select('key, value'),
    supabase.from('subjects').select('id, name_ar, academic_tracks(name_ar)').eq('is_published', true).order('sort_order'),
    supabase.from('lessons').select('id', { count: 'exact', head: true }).eq('is_published', true),
    supabase.from('flashcards').select('id', { count: 'exact', head: true }).eq('is_public', true),
    supabase.from('questions').select('id', { count: 'exact', head: true }).eq('is_published', true),
  ]);

  const map: Record<string, string> = {};
  (settingsRes.data || []).forEach((r: { key: string; value: string }) => { map[r.key] = r.value; });

  const wa = (map.whatsapp_number || '').replace(/[^0-9]/g, '');
  const tg = map.telegram_url || '';
  const fb = map.facebook_url || '';
  const liveUrl = map.live_class_url || tg || '#live';
  const liveTitle = map.live_class_title || 'البث المباشر والمراجعات التفاعلية للشهادة السودانية';
  const subjects = (subjectsRes.data || []) as Array<{ id: string; name_ar: string; academic_tracks?: { name_ar?: string } | null }>;

  return (
    <div dir="rtl" style={{ minHeight: '100vh', background: '#F4F8FC', color: '#17324D', fontFamily: 'system-ui, Tahoma, Arial, sans-serif' }}>
      {/* Navbar */}
      <nav style={{ background: '#fff', borderBottom: '1px solid #D9E7F4', position: 'sticky', top: 0, zIndex: 40 }}>
        <div style={{ maxWidth: 1120, margin: '0 auto', padding: '12px 20px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <div style={{ width: 38, height: 38, borderRadius: 12, background: 'linear-gradient(135deg, #123B63, #1769AA)', color: '#fff', display: 'grid', placeItems: 'center', fontWeight: 900, fontSize: 18 }}>د</div>
            <div>
              <div style={{ fontWeight: 900, fontSize: 18, color: '#123B63' }}>دَرْب | DARB</div>
              <div style={{ fontSize: 11, color: '#5F778E' }}>منصة الشهادة السودانية الرقمية</div>
            </div>
          </div>
          <div style={{ display: 'flex', gap: 10, alignItems: 'center', flexWrap: 'wrap' }}>
            <a href="#subjects" style={{ color: '#17324D', fontWeight: 700, fontSize: 14, textDecoration: 'none', padding: '6px 10px' }}>المواد الدراسية</a>
            <a href="#live" style={{ color: '#17324D', fontWeight: 700, fontSize: 14, textDecoration: 'none', padding: '6px 10px' }}>الحصص المباشرة</a>
            <a href="#features" style={{ color: '#17324D', fontWeight: 700, fontSize: 14, textDecoration: 'none', padding: '6px 10px' }}>المميزات</a>
            {wa && (
              <a href={`https://wa.me/${wa}`} target="_blank" rel="noreferrer" style={{ background: '#1B8A5A', color: '#fff', padding: '8px 16px', borderRadius: 10, fontWeight: 800, fontSize: 13, textDecoration: 'none' }}>
                تواصل واتساب
              </a>
            )}
          </div>
        </div>
      </nav>

      {/* Hero */}
      <header style={{ background: 'linear-gradient(135deg, #0D2C4A 0%, #1769AA 65%, #2383CE 100%)', color: '#fff', padding: '64px 20px 84px', textAlign: 'center' }}>
        <div style={{ maxWidth: 880, margin: '0 auto' }}>
          <span style={{ display: 'inline-block', background: 'rgba(255,255,255,0.16)', border: '1px solid rgba(255,255,255,0.28)', padding: '6px 18px', borderRadius: 999, fontSize: 13, fontWeight: 700, marginBottom: 18 }}>
            المساق العلمي • المساق الأدبي • حصص مباشرة وبنوك امتحانات
          </span>
          <h1 style={{ fontSize: 'clamp(30px, 5vw, 48px)', fontWeight: 900, lineHeight: 1.25, marginBottom: 14 }}>
            طريقك الأذكى للتفوق في الشهادة السودانية
          </h1>
          <p style={{ fontSize: 17, opacity: 0.93, maxWidth: 680, margin: '0 auto 28px', lineHeight: 1.7 }}>
            دروس منسّقة باللهجة السودانية المبسّطة، أستاذ ذكي يشرح كل مسألة خطوة بخطوة، قاموس ومئات البطاقات لكل مادة، وحصص مباشرة تفاعلية.
          </p>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, justifyContent: 'center' }}>
            <a href="#live" style={{ background: '#fff', color: '#123B63', padding: '13px 26px', borderRadius: 14, fontWeight: 900, textDecoration: 'none', boxShadow: '0 8px 20px rgba(0,0,0,0.15)' }}>
              قاعة الحصص المباشرة
            </a>
            {tg && (
              <a href={tg} target="_blank" rel="noreferrer" style={{ background: 'rgba(255,255,255,0.16)', color: '#fff', border: '1px solid rgba(255,255,255,0.45)', padding: '13px 24px', borderRadius: 14, fontWeight: 800, textDecoration: 'none' }}>
                انضم لقناة تيلجرام
              </a>
            )}
            {fb && (
              <a href={fb} target="_blank" rel="noreferrer" style={{ background: 'rgba(255,255,255,0.16)', color: '#fff', border: '1px solid rgba(255,255,255,0.45)', padding: '13px 24px', borderRadius: 14, fontWeight: 800, textDecoration: 'none' }}>
                صفحة فيسبوك
              </a>
            )}
          </div>
        </div>
      </header>

      {/* Live Stats Strip */}
      <section style={{ maxWidth: 1040, margin: '-42px auto 40px', padding: '0 16px', display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: 14 }}>
        {[
          [String(subjects.length || 11), 'مادة دراسية معتمدة'],
          [String(lessonsCountRes.count || 0) + '+', 'درس منسق ومشروح'],
          [String(cardsCountRes.count || 260) + '+', 'بطاقة مراجعة ذكية'],
          [String(qCountRes.count || 190) + '+', 'سؤال امتحاني محلول'],
        ].map(([num, lbl]) => (
          <div key={lbl} style={{ background: '#fff', borderRadius: 18, padding: '20px 16px', textAlign: 'center', border: '1px solid #D9E7F4', boxShadow: '0 8px 24px rgba(18,59,99,0.07)' }}>
            <div style={{ fontSize: 30, fontWeight: 900, color: '#1769AA' }}>{num}</div>
            <div style={{ fontSize: 13, fontWeight: 700, color: '#5F778E', marginTop: 4 }}>{lbl}</div>
          </div>
        ))}
      </section>

      {/* Live Classes Portal */}
      <section id="live" style={{ maxWidth: 1040, margin: '0 auto 48px', padding: '0 16px' }}>
        <div style={{ background: 'linear-gradient(135deg, #123B63, #1769AA)', color: '#fff', borderRadius: 24, padding: '28px 24px', display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: 18 }}>
          <div style={{ flex: '1 1 320px' }}>
            <span style={{ background: '#E53935', color: '#fff', padding: '4px 12px', borderRadius: 999, fontSize: 12, fontWeight: 800 }}>● قاعة الحصص المباشرة</span>
            <h2 style={{ fontSize: 24, fontWeight: 900, margin: '10px 0 8px' }}>{liveTitle}</h2>
            <p style={{ opacity: 0.9, fontSize: 14, lineHeight: 1.7 }}>
              تابع الحصص التفاعلية المباشرة ومراجعات ليالي الامتحان مع أساتذة الشهادة السودانية، واطرح أسئلتك مباشرة أثناء الشرح.
            </p>
          </div>
          <a href={liveUrl} target="_blank" rel="noreferrer" style={{ background: '#fff', color: '#123B63', padding: '14px 26px', borderRadius: 14, fontWeight: 900, textDecoration: 'none' }}>
            دخول قاعة الحصص ←
          </a>
        </div>
      </section>

      {/* Subjects Explorer */}
      <section id="subjects" style={{ maxWidth: 1040, margin: '0 auto 52px', padding: '0 16px' }}>
        <h2 style={{ fontSize: 24, fontWeight: 900, color: '#123B63', marginBottom: 6 }}>المناهج والمواد المتاحة</h2>
        <p style={{ color: '#5F778E', fontSize: 14, marginBottom: 20 }}>محتوى مطابق تماماً لكتاب المنهج السوداني ومذكرات الشهادة</p>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: 14 }}>
          {subjects.map((s) => (
            <div key={s.id} style={{ background: '#fff', border: '1px solid #D9E7F4', borderRadius: 18, padding: 18 }}>
              <span style={{ display: 'inline-block', background: '#EAF3FB', color: '#1769AA', padding: '3px 10px', borderRadius: 999, fontSize: 11, fontWeight: 800, marginBottom: 10 }}>
                {s.academic_tracks?.name_ar || 'الشهادة السودانية'}
              </span>
              <div style={{ fontSize: 16, fontWeight: 900, color: '#17324D' }}>{s.name_ar}</div>
              <div style={{ fontSize: 12, color: '#5F778E', marginTop: 4 }}>دروس • قاموس • بطاقات • اختبارات</div>
            </div>
          ))}
        </div>
      </section>

      {/* Features */}
      <section id="features" style={{ maxWidth: 1040, margin: '0 auto 60px', padding: '0 16px' }}>
        <h2 style={{ fontSize: 24, fontWeight: 900, color: '#123B63', marginBottom: 18 }}>لماذا يختار الطلاب منصة دَرْب؟</h2>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', gap: 16 }}>
          {[
            ['شرح تفاعلي و«دردشة أستاذ»', 'توضيح المفاهيم الصعبة باللهجة السودانية مع جداول مقارنة منظمة وتدريب شامل في نهاية كل درس.'],
            ['أستاذك الذكي ٢٤ ساعة', 'صوّر أي مسألة أو اسأل عن أي قاعدة ليأتيك الحل المفصل فوراً وفق رموز وقوانين المنهج السوداني.'],
            ['مذاكرة أوفلاين بالكامل', 'احفظ الدروس والقاموس والبطاقات على جهازك وواصل المراجعة حتى عند انقطاع الإنترنت.'],
            ['أدوات التركيز ومنبه الفجر', 'جدول مذاكرة بالذكاء الاصطناعي، حاسبة النسبة، قارئ القرآن، ومنبه فجر ذكي بدون موسيقى.'],
          ].map(([t, d]) => (
            <div key={t} style={{ background: '#fff', border: '1px solid #D9E7F4', borderRadius: 18, padding: 20 }}>
              <h3 style={{ color: '#1769AA', fontSize: 16, fontWeight: 800, marginBottom: 8 }}>{t}</h3>
              <p style={{ color: '#4A647D', fontSize: 13.5, lineHeight: 1.7 }}>{d}</p>
            </div>
          ))}
        </div>
      </section>

      <footer style={{ background: '#123B63', color: '#fff', textAlign: 'center', padding: '26px 16px', fontSize: 13 }}>
        © {new Date().getFullYear()} منصة دَرْب | DARB — جميع الحقوق محفوظة • <Link href="/privacy" style={{ color: '#90CAF9' }}>سياسة الخصوصية</Link>
      </footer>
    </div>
  );
}
