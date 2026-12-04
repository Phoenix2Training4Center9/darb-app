-- DARB Platform - Migration 0003: Promote Owner to Super Admin & Enable Staff Write Policies

-- 1. Ensure owner account has a super_admin profile
INSERT INTO public.profiles (id, full_name, role)
SELECT id, 'بشار محمد علي', 'super_admin'::public.user_role
FROM auth.users
WHERE email = 'bm37x18@gmail.com'
ON CONFLICT (id) DO UPDATE SET role = 'super_admin'::public.user_role;

-- 2. Grant staff (super_admin, content_manager, teacher) write permissions via RLS
CREATE POLICY "Staff manage tracks" ON public.academic_tracks
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage subjects" ON public.subjects
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage units" ON public.units
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage lessons" ON public.lessons
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage lesson_resources" ON public.lesson_resources
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage questions" ON public.questions
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage question_options" ON public.question_options
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage exams" ON public.exams
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));

CREATE POLICY "Staff manage exam_questions" ON public.exam_questions
  FOR ALL USING (public.is_staff(auth.uid())) WITH CHECK (public.is_staff(auth.uid()));
