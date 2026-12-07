-- ==============================================================================
-- STUDENT TODOS PERSISTENCE & SUPABASE REALTIME PUBLICATION
-- ==============================================================================

-- 1. Tabel Target & Catatan Mandiri Mahasiswa (sebelumnya hanya tersimpan di RAM)
CREATE TABLE IF NOT EXISTS public.student_todos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    subtitle TEXT,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_student_todos_student
    ON public.student_todos(student_id, created_at DESC);

ALTER TABLE public.student_todos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Students manage own todos" ON public.student_todos;
CREATE POLICY "Students manage own todos"
ON public.student_todos FOR ALL TO authenticated
USING (student_id = auth.uid())
WITH CHECK (student_id = auth.uid());

-- 2. Aktifkan Supabase Realtime pada tabel utama aplikasi
DO $$
DECLARE
    tbl TEXT;
    tables_to_publish TEXT[] := ARRAY[
        'notifications',
        'topic_submissions',
        'theses',
        'thesis_progress',
        'consultations',
        'topic_change_requests',
        'registration_requests',
        'profiles',
        'student_todos'
    ];
BEGIN
    FOREACH tbl IN ARRAY tables_to_publish LOOP
        BEGIN
            EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
        EXCEPTION
            WHEN duplicate_object THEN NULL;
            WHEN undefined_table THEN NULL;
            WHEN undefined_object THEN NULL;
        END;
    END LOOP;
END $$;
