-- DARB Platform - Migration 0002: Add Secondary Grade Levels (1st, 2nd, 3rd Scientific & Literary)
ALTER TABLE public.academic_tracks
  ADD COLUMN IF NOT EXISTS grade_level INT NOT NULL DEFAULT 12 CHECK (grade_level IN (10, 11, 12));

INSERT INTO public.academic_tracks (slug, name_ar, name_en, grade_level, is_active)
VALUES
  ('grade-10', 'الصف الأول الثانوي', '1st Secondary Grade', 10, true),
  ('grade-11', 'الصف الثاني الثانوي', '2nd Secondary Grade', 11, true),
  ('grade-12-scientific', 'الشهادة السودانية — المساق العلمي', 'Sudanese Certificate — Scientific', 12, true),
  ('grade-12-literary', 'الشهادة السودانية — المساق الأدبي', 'Sudanese Certificate — Literary', 12, true)
ON CONFLICT (slug) DO NOTHING;
