-- DARB Platform - Migration 0005: Flashcards (Spaced Repetition) & Study Tasks

CREATE TABLE IF NOT EXISTS public.flashcards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE SET NULL,
  front_text TEXT NOT NULL,
  back_text TEXT NOT NULL,
  is_public BOOLEAN NOT NULL DEFAULT false,
  next_review_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ease_factor NUMERIC(4,2) NOT NULL DEFAULT 2.50,
  interval_days INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.study_tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  scheduled_date DATE NOT NULL DEFAULT CURRENT_DATE,
  duration_minutes INT NOT NULL DEFAULT 30,
  is_completed BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.flashcards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.study_tasks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Read own or public flashcards" ON public.flashcards
  FOR SELECT USING (auth.uid() = owner_id OR is_public = true OR public.is_staff(auth.uid()));

CREATE POLICY "Manage own flashcards" ON public.flashcards
  FOR ALL USING (auth.uid() = owner_id OR public.is_staff(auth.uid()))
  WITH CHECK (auth.uid() = owner_id OR public.is_staff(auth.uid()));

CREATE POLICY "Students manage own study_tasks" ON public.study_tasks
  FOR ALL USING (auth.uid() = student_id)
  WITH CHECK (auth.uid() = student_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.flashcards, public.study_tasks TO authenticated;
