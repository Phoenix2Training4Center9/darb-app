-- DARB Platform - Migration 0008: Clean 3 Sections (Core, Scientific, Literary)

INSERT INTO public.academic_tracks (slug, name_ar, name_en, grade_level, is_active)
VALUES ('grade-12-core', 'المواد الأساسية', 'Core Subjects', 12, true)
ON CONFLICT (slug) DO UPDATE SET name_ar = 'المواد الأساسية', is_active = true;

-- Move any existing 'التربية الإسلامية' to grade-12-core so user content is preserved
UPDATE public.subjects
SET track_id = (SELECT id FROM public.academic_tracks WHERE slug = 'grade-12-core' LIMIT 1),
    sort_order = 1
WHERE name_ar = 'التربية الإسلامية';

-- Remove duplicate/unwanted subjects from grade-12 tracks that don't have units yet
DELETE FROM public.subjects s
WHERE s.track_id IN (
  SELECT id FROM public.academic_tracks WHERE slug IN ('grade-12-scientific', 'grade-12-literary')
)
AND s.name_ar IN ('التربية الدينية', 'اللغة العربية', 'اللغة الإنجليزية', 'العلوم التجارية', 'التربية الإسلامية')
AND NOT EXISTS (SELECT 1 FROM public.units u WHERE u.subject_id = s.id);

-- Rename to exact user titles
UPDATE public.subjects SET name_ar = 'علوم الفيزياء' WHERE name_ar = 'الفيزياء';
UPDATE public.subjects SET name_ar = 'علوم الكيمياء' WHERE name_ar = 'الكيمياء';
UPDATE public.subjects SET name_ar = 'الجغرافيا' WHERE name_ar = 'الجغرافيا والدراسات البيئية';

-- Ensure all 14 exact subjects exist in their proper section
INSERT INTO public.subjects (track_id, name_ar, name_en, sort_order, is_published)
SELECT t.id, v.name_ar, v.name_en, v.sort_order, true
FROM public.academic_tracks t
JOIN (
  VALUES
    ('grade-12-core', 'التربية الإسلامية', 'Islamic Education', 1),
    ('grade-12-core', 'اللغة الإنجليزية', 'English Language', 2),
    ('grade-12-core', 'اللغة العربية', 'Arabic Language', 3),
    ('grade-12-scientific', 'الرياضيات المتخصصة', 'Specialized Mathematics', 1),
    ('grade-12-scientific', 'علوم الفيزياء', 'Physics', 2),
    ('grade-12-scientific', 'علوم الكيمياء', 'Chemistry', 3),
    ('grade-12-scientific', 'الأحياء', 'Biology', 4),
    ('grade-12-scientific', 'علوم الحاسوب', 'Computer Science', 5),
    ('grade-12-scientific', 'العلوم الهندسية', 'Engineering Sciences', 6),
    ('grade-12-literary', 'الرياضيات الأساسية', 'Basic Mathematics', 1),
    ('grade-12-literary', 'التاريخ', 'History', 2),
    ('grade-12-literary', 'الجغرافيا', 'Geography', 3),
    ('grade-12-literary', 'الدراسات الإسلامية', 'Islamic Studies', 4),
    ('grade-12-literary', 'الأدب الإنجليزي', 'English Literature', 5)
) AS v(slug, name_ar, name_en, sort_order) ON t.slug = v.slug
WHERE NOT EXISTS (
  SELECT 1 FROM public.subjects s WHERE s.track_id = t.id AND s.name_ar = v.name_ar
);
