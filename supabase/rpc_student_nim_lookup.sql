-- ============================================================================
-- RPC Aman untuk Pencarian Mahasiswa Berdasarkan NIM (Mode Tanpa Login / anon)
-- Jalankan script ini di Supabase Dashboard -> SQL Editor
-- ============================================================================
-- Tujuan:
-- 1. Mengizinkan mahasiswa mengecek prioritas pendampingan miliknya sendiri
--    hanya dengan memasukkan NIM persisnya, tanpa membuka akses SELECT tabel
--    respondents/assessment/attendance ke role `anon`.
-- 2. Mengembalikan maksimal 1 data mahasiswa yang NIM-nya cocok persis.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.lookup_student_tsukamoto_by_nim(p_nim text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_clean_nim text := lower(trim(coalesce(p_nim, '')));
  v_row record;
  v_prodi_name text := '-';
  v_conc_name text := '-';
  v_min_score numeric;
  v_max_score numeric;
  v_total_active_questions int := 0;
  v_answered_questions int := 0;
  v_self_efficacy_avg numeric := NULL;
  v_dimension_scores jsonb := '{}'::jsonb;
BEGIN
  IF v_clean_nim = '' THEN
    RETURN NULL;
  END IF;

  SELECT *
    INTO v_row
    FROM public.v_respondent_research_data v
   WHERE lower(trim(v.nim)) = v_clean_nim
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  SELECT sp.name
    INTO v_prodi_name
    FROM public.study_programs sp
   WHERE sp.id = v_row.study_program_id;

  SELECT c.name
    INTO v_conc_name
    FROM public.concentrations c
   WHERE c.id = v_row.concentration_id;

  IF v_row.instrument_id IS NOT NULL THEN
    SELECT min(ao.score_value), max(ao.score_value)
      INTO v_min_score, v_max_score
      FROM public.answer_options ao
     WHERE ao.instrument_id = v_row.instrument_id;

    SELECT count(*)
      INTO v_total_active_questions
      FROM public.questions q
     WHERE q.instrument_id = v_row.instrument_id
       AND q.is_active = true;

    IF v_row.assessment_submission_id IS NOT NULL
       AND v_min_score IS NOT NULL
       AND v_max_score IS NOT NULL THEN
      WITH scored_items AS (
        SELECT
          q.id AS question_id,
          nullif(trim(coalesce(q.dimension, '')), '') AS dimension,
          CASE
            WHEN q.is_reverse_scored THEN (v_max_score + v_min_score) - ao.score_value
            ELSE ao.score_value
          END AS effective_score
        FROM public.questions q
        JOIN public.assessment_answers aa
          ON aa.question_id = q.id
         AND aa.submission_id = v_row.assessment_submission_id
        JOIN public.answer_options ao
          ON ao.id = aa.answer_option_id
        WHERE q.instrument_id = v_row.instrument_id
          AND q.is_active = true
      )
      SELECT
        count(*),
        avg(effective_score)
      INTO v_answered_questions, v_self_efficacy_avg
      FROM scored_items;

      SELECT coalesce(
        jsonb_object_agg(dim_avg.dimension, dim_avg.avg_score),
        '{}'::jsonb
      )
      INTO v_dimension_scores
      FROM (
        SELECT
          nullif(trim(coalesce(q.dimension, '')), '') AS dimension,
          avg(
            CASE
              WHEN q.is_reverse_scored THEN (v_max_score + v_min_score) - ao.score_value
              ELSE ao.score_value
            END
          ) AS avg_score
        FROM public.questions q
        JOIN public.assessment_answers aa
          ON aa.question_id = q.id
         AND aa.submission_id = v_row.assessment_submission_id
        JOIN public.answer_options ao
          ON ao.id = aa.answer_option_id
        WHERE q.instrument_id = v_row.instrument_id
          AND q.is_active = true
          AND nullif(trim(coalesce(q.dimension, '')), '') IS NOT NULL
        GROUP BY nullif(trim(coalesce(q.dimension, '')), '')
      ) dim_avg;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'respondent_id', v_row.respondent_id,
    'respondent_code', v_row.respondent_code,
    'full_name', v_row.full_name,
    'nim', v_row.nim,
    'class_type', v_row.class_type,
    'cohort_year', v_row.cohort_year,
    'study_program_id', v_row.study_program_id,
    'study_program_name', coalesce(v_prodi_name, '-'),
    'concentration_id', v_row.concentration_id,
    'concentration_name', coalesce(v_conc_name, '-'),
    'assessment_submission_id', v_row.assessment_submission_id,
    'instrument_id', v_row.instrument_id,
    'gpa', v_row.gpa,
    'assessment_status', v_row.assessment_status,
    'completed_semesters', coalesce(v_row.completed_semesters, 0),
    'attendance_average', v_row.attendance_average,
    'attendance_completion_status', coalesce(v_row.attendance_completion_status, 'NOT_STARTED'),
    'self_efficacy_score', v_self_efficacy_avg,
    'dimension_scores', v_dimension_scores,
    'answered_questions_count', coalesce(v_answered_questions, 0),
    'total_active_questions_count', coalesce(v_total_active_questions, 0)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.lookup_student_tsukamoto_by_nim(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.lookup_student_tsukamoto_by_nim(text) TO anon, authenticated;
