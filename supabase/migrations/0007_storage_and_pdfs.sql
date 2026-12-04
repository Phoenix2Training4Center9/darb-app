-- DARB Platform - Migration 0007: PDF Storage Bucket + Official Sudanese Certificate Subjects

-- 1. Create Supabase Storage bucket for PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('darb-materials', 'darb-materials', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Public read darb-materials" ON storage.objects
  FOR SELECT USING (bucket_id = 'darb-materials');

CREATE POLICY "Staff upload darb-materials" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'darb-materials' AND public.is_staff(auth.uid()));

CREATE POLICY "Staff delete darb-materials" ON storage.objects
  FOR DELETE USING (bucket_id = 'darb-materials' AND public.is_staff(auth.uid()));

GRANT SELECT ON public.lesson_resources TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.lesson_resources TO authenticated;

-- 2. Seed Official Sudanese Certificate Subjects (Scientific & Literary) without duplicating existing ones
INSERT INTO public.subjects (track_id, name_ar, name_en, sort_order, is_published)
SELECT t.id, v.name_ar, v.name_en, v.sort_order, true
FROM public.academic_tracks t
JOIN (
  VALUES
    ('grade-12-scientific', 'اللغة العربية', 'Arabic Language', 1),
    ('grade-12-scientific', 'التربية الدينية', 'Religious Education', 2),
    ('grade-12-scientific', 'اللغة الإنجليزية', 'English Language', 3),
    ('grade-12-scientific', 'الرياضيات المتخصصة', 'Specialized Mathematics', 4),
    ('grade-12-scientific', 'الفيزياء', 'Physics', 5),
    ('grade-12-scientific', 'الكيمياء', 'Chemistry', 6),
    ('grade-12-scientific', 'الأحياء', 'Biology', 7),
    ('grade-12-scientific', 'علوم الحاسوب', 'Computer Science', 8),
    ('grade-12-scientific', 'العلوم الهندسية', 'Engineering Sciences', 9),
    ('grade-12-literary', 'اللغة العربية', 'Arabic Language', 1),
    ('grade-12-literary', 'التربية الدينية', 'Religious Education', 2),
    ('grade-12-literary', 'اللغة الإنجليزية', 'English Language', 3),
    ('grade-12-literary', 'الرياضيات الأساسية', 'Basic Mathematics', 4),
    ('grade-12-literary', 'الجغرافيا والدراسات البيئية', 'Geography & Environmental Studies', 5),
    ('grade-12-literary', 'التاريخ', 'History', 6),
    ('grade-12-literary', 'الدراسات الإسلامية', 'Islamic Studies', 7),
    ('grade-12-literary', 'الأدب الإنجليزي', 'English Literature', 8),
    ('grade-12-literary', 'العلوم التجارية', 'Commercial Sciences', 9)
) AS v(slug, name_ar, name_en, sort_order) ON t.slug = v.slug
WHERE NOT EXISTS (
  SELECT 1 FROM public.subjects s WHERE s.track_id = t.id AND s.name_ar = v.name_ar
);
