-- DARB Platform - Migration 0004: Secure Server-Side Quiz Grading RPC (Idempotent)

CREATE OR REPLACE FUNCTION public.submit_practice_quiz(
  p_subject_id UUID,
  p_client_event_uuid UUID,
  p_answers JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS '
DECLARE
  v_uid UUID := auth.uid();
  v_item JSONB;
  v_qid UUID;
  v_selected UUID;
  v_q RECORD;
  v_is_correct BOOLEAN;
  v_score INT := 0;
  v_total INT := 0;
  v_results JSONB := ''[]''::jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION ''Not authenticated'';
  END IF;

  INSERT INTO public.sync_events (student_id, client_event_uuid, event_type, payload)
  VALUES (v_uid, p_client_event_uuid, ''practice_quiz'', p_answers)
  ON CONFLICT (client_event_uuid) DO NOTHING;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_answers)
  LOOP
    v_qid := (v_item->>''question_id'')::UUID;
    v_selected := NULLIF(v_item->>''selected_option_id'', '''')::UUID;

    FOR v_q IN
      SELECT ak.correct_option_id, q.explanation_ar
      FROM public.questions q
      LEFT JOIN public.answer_keys ak ON ak.question_id = q.id
      WHERE q.id = v_qid AND q.subject_id = p_subject_id AND q.is_published = true
      LIMIT 1
    LOOP
      v_total := v_total + 1;
      v_is_correct := (v_selected IS NOT NULL AND v_q.correct_option_id IS NOT NULL AND v_selected = v_q.correct_option_id);
      IF v_is_correct THEN
        v_score := v_score + 1;
      END IF;
      v_results := v_results || jsonb_build_object(
        ''question_id'', v_qid,
        ''is_correct'', v_is_correct,
        ''correct_option_id'', v_q.correct_option_id,
        ''explanation_ar'', COALESCE(v_q.explanation_ar, '''')
      );
    END LOOP;
  END LOOP;

  RETURN jsonb_build_object(
    ''score'', v_score,
    ''total'', v_total,
    ''results'', v_results
  );
END;
';

GRANT EXECUTE ON FUNCTION public.submit_practice_quiz(UUID, UUID, JSONB) TO authenticated;
