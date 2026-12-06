import Link from 'next/link';
import { createClient } from '@supabase/supabase-js';

export const dynamic = 'force-dynamic';

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL || 'https://rxpwjmbfpvoggdbbvwvp.supabase.co';
const SUPABASE_ANON = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || 'sb_publishable_zBCa3Te9_f5zv9cgcEGriw_mlpTpFPC';

export default async function HomePage() {
  const supabase = createClient(SUPABASE_URL, SUPABASE_ANON);
  const { data } = await supabase.from('app_settings').select('key, value');
  const map: Record<string, string> = {};
  (data || []).forEach((r: { key: string; value: string }) => { map[r.key] = r.value; });

  const wa = (map.whatsapp_number || '').replace(/[^0-9]/g, '');
  const tg = map.telegram_url || '';
  const fb = map.facebook_url || '';

  return (
    <main dir="rtl" style={{ minHeight: '100vh', background: '#F7FAFD', color: '#17324D', fontFamily: 'system-ui, Tahoma, Arial' }}>
      <header style={{ background: 'linear-gradient(135deg, #123B63, #1769AA)', color: '#fff', padding: '44px 20px 56px', textAlign: 'center' }}>
        <div style={{ maxWidth: 880, margin: '0 auto' }}>
          <span style={{ display: 'inline-block', background: 'rgba(255,255,255,0.16)', padding: '6px 16px', borderRadius: 999, fontSize: 13, fontWeight: 700, marginBottom: 14 }}>
            منصة الشهادة السودانية الذكية
          </span>
          <h1 style={{ fontSize: 38, fontWeight: 900, marginBottom: 10 }}>دَرْب | DARB</h1>
          <p style={{ fontSize: 18, opacity: 0.94, marginBottom: 26 }}>«طريقك نحو فهم أفضل ونتائج أقوى»</p>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, justifyContent: 'center' }}>
            {tg && <a href={tg} target="_blank" rel="noreferrer" style={{ background: '#fff', color: '#123B63', padding: '11px 22px', borderRadius: 12, fontWeight: 800, textDecoration: 'none' }}>قناة تيلجرام</a>}
            {fb && <a href={fb} target="_blank" rel="noreferrer" style={{ background: 'rgba(255,255,255,0.16)', color: '#fff', border: '1px solid rgba(255,255,255,0.4)', padding: '11px 22px', borderRadius: 12, fontWeight: 800, textDecoration: 'none' }}>صفحة فيسبوك</a>}
            {wa && <a href={`https://wa.me/${wa}`} target="_blank" rel="noreferrer" style={{ background: '#1B8A5A', color: '#fff', padding: '11px 22px', borderRadius: 12, fontWeight: 800, textDecoration: 'none' }}>تواصل عبر واتساب</a>}
            <Link href="/" style={{ background: '#0D2C4A', color: '#fff', padding: '11px 22px', borderRadius: 12, fontWeight: 800, textDecoration: 'none' }}>لوحة الإدارة</Link>
          </div>
        </div>
      </header>

      <section style={{ maxWidth: 960, margin: '-28px auto 40px', padding: '0 16px', display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', gap: 16 }}>
        {[
          ['منهج سوداني منسق بالكامل', 'دروس مرتبة بعناوين واضحة، جداول مقارنة، و«دردشة أستاذ» باللهجة السودانية لتقريب المفاهيم.'],
          ['أستاذك الذكي', 'شرح مفصل خطوة بخطوة لأي نقطة في المنهج أو صورة مسألة، مع تصحيح ذكي لتدريبات نهاية الدرس.'],
          ['أكثر من ٢٥٠ بطاقة لكل مادة', 'بطاقات مراجعة ذكية بنظام التكرار المتباعد مع قاموس مفردات مفروز حسب كل وحدة.'],
          ['امتحانات الشهادة السابقة', 'بنوك أسئلة شاملة للأبواب والامتحانات القومية مع التعليل والحلول النموذجية.'],
          ['يعمل بدون إنترنت', 'تصفح دروسك، بطاقاتك، والقاموس في أي وقت حتى عند انقطاع الشبكة.'],
          ['جدول المذاكرة ومنبه الفجر', 'نظم وقتك تلقائياً بالذكاء الاصطناعي مع منبه فجر ذكي وأدوات تركيز يومية.'],
        ].map(([t, d]) => (
          <div key={t} style={{ background: '#fff', border: '1px solid #D9E7F4', borderRadius: 18, padding: 22, boxShadow: '0 6px 20px rgba(18,59,99,0.06)' }}>
            <h3 style={{ color: '#1769AA', fontSize: 17, fontWeight: 800, marginBottom: 8 }}>{t}</h3>
            <p style={{ color: '#4A647D', fontSize: 14, lineHeight: 1.7 }}>{d}</p>
          </div>
        ))}
      </section>

      <footer style={{ textAlign: 'center', padding: '24px 16px', color: '#5F778E', fontSize: 13 }}>
        © {new Date().getFullYear()} منصة دَرْب | DARB — جميع الحقوق محفوظة • <Link href="/privacy" style={{ color: '#1769AA' }}>سياسة الخصوصية</Link>
      </footer>
    </main>
  );
}
