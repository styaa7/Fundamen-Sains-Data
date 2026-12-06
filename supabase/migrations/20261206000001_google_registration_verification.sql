-- ==============================================================================
-- GOOGLE OAUTH REGISTRATION & ADMIN VERIFICATION (MAHASISWA & DOSEN)
-- ==============================================================================

-- 0. Hapus trigger lama jika ada agar user Google baru tidak langsung ditolak
--    saat auth.users dibuat sebelum mengisi form verifikasi KTM / Kartu Dosen.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- 1. Enum Status Pengajuan Registrasi
DO $$ BEGIN
    CREATE TYPE registration_status AS ENUM ('PENDING', 'APPROVED', 'REJECTED');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- 2. Tabel Pengajuan Registrasi (Google Login Onboarding)
CREATE TABLE IF NOT EXISTS public.registration_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(150) NOT NULL,
    requested_role user_role NOT NULL CHECK (requested_role IN ('mahasiswa', 'dosen')),
    full_name VARCHAR(150) NOT NULL,
    identifier_number VARCHAR(50) NOT NULL, -- NIM untuk Mahasiswa, NIDN/NIP untuk Dosen
    phone_number VARCHAR(20),
    university_name VARCHAR(150),
    faculty VARCHAR(100),
    study_program VARCHAR(100),
    academic_year VARCHAR(10),
    department VARCHAR(100),
    card_image_path TEXT NOT NULL, -- Path file di bucket privat 'verification-cards'
    status registration_status NOT NULL DEFAULT 'PENDING',
    rejection_reason TEXT,
    reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_registration_requests_status
    ON public.registration_requests(status);
CREATE INDEX IF NOT EXISTS idx_registration_requests_identifier
    ON public.registration_requests(lower(identifier_number));
CREATE INDEX IF NOT EXISTS idx_registration_requests_email
    ON public.registration_requests(lower(email));

-- 3. RLS Policies untuk registration_requests
ALTER TABLE public.registration_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users view own registration request" ON public.registration_requests;
CREATE POLICY "Users view own registration request"
ON public.registration_requests FOR SELECT TO authenticated
USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "Users insert own registration request" ON public.registration_requests;
CREATE POLICY "Users insert own registration request"
ON public.registration_requests FOR INSERT TO authenticated
WITH CHECK (
    user_id = auth.uid()
    AND status = 'PENDING'
    AND requested_role IN ('mahasiswa', 'dosen')
);

DROP POLICY IF EXISTS "Users resubmit own registration request" ON public.registration_requests;
CREATE POLICY "Users resubmit own registration request"
ON public.registration_requests FOR UPDATE TO authenticated
USING (
    user_id = auth.uid()
    AND status IN ('PENDING', 'REJECTED')
)
WITH CHECK (
    user_id = auth.uid()
    AND status = 'PENDING'
    AND requested_role IN ('mahasiswa', 'dosen')
);

DROP POLICY IF EXISTS "Admin full manage registration requests" ON public.registration_requests;
CREATE POLICY "Admin full manage registration requests"
ON public.registration_requests FOR ALL TO authenticated
USING (public.is_admin());

-- 4. Private Storage Bucket untuk Foto KTM / Kartu Dosen
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'verification-cards',
    'verification-cards',
    false,
    5242880, -- 5 MB
    ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Users upload own verification card" ON storage.objects;
CREATE POLICY "Users upload own verification card"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'verification-cards'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users update own verification card" ON storage.objects;
CREATE POLICY "Users update own verification card"
ON storage.objects FOR UPDATE TO authenticated
USING (
    bucket_id = 'verification-cards'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users delete own verification card" ON storage.objects;
CREATE POLICY "Users delete own verification card"
ON storage.objects FOR DELETE TO authenticated
USING (
    bucket_id = 'verification-cards'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Owner or Admin view verification card" ON storage.objects;
CREATE POLICY "Owner or Admin view verification card"
ON storage.objects FOR SELECT TO authenticated
USING (
    bucket_id = 'verification-cards'
    AND (
        (storage.foldername(name))[1] = auth.uid()::text
        OR public.is_admin()
    )
);

DROP POLICY IF EXISTS "Admin delete verification card" ON storage.objects;
CREATE POLICY "Admin delete verification card"
ON storage.objects FOR DELETE TO authenticated
USING (
    bucket_id = 'verification-cards'
    AND public.is_admin()
);

-- 5. RPC: Daftar Pengajuan untuk Admin (dilengkapi pengecekan apakah NIM/NIDN/Email sudah terdaftar)
CREATE OR REPLACE FUNCTION public.get_registration_requests_for_admin(
    p_status TEXT DEFAULT NULL
)
RETURNS TABLE (
    id UUID,
    user_id UUID,
    email VARCHAR,
    requested_role user_role,
    full_name VARCHAR,
    identifier_number VARCHAR,
    phone_number VARCHAR,
    university_name VARCHAR,
    faculty VARCHAR,
    study_program VARCHAR,
    academic_year VARCHAR,
    department VARCHAR,
    card_image_path TEXT,
    status registration_status,
    rejection_reason TEXT,
    reviewed_by UUID,
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ,
    identifier_exists_in_profiles BOOLEAN,
    existing_profile_name VARCHAR,
    existing_profile_email VARCHAR,
    existing_profile_role user_role,
    email_exists_in_profiles BOOLEAN,
    duplicate_pending_identifier BOOLEAN
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Hanya Admin yang dapat mengakses daftar verifikasi pendaftar.';
    END IF;

    RETURN QUERY
    SELECT
        r.id,
        r.user_id,
        r.email,
        r.requested_role,
        r.full_name,
        r.identifier_number,
        r.phone_number,
        r.university_name,
        r.faculty,
        r.study_program,
        r.academic_year,
        r.department,
        r.card_image_path,
        r.status,
        r.rejection_reason,
        r.reviewed_by,
        r.reviewed_at,
        r.created_at,
        r.updated_at,
        (prof_id.id IS NOT NULL) AS identifier_exists_in_profiles,
        prof_id.full_name AS existing_profile_name,
        prof_id.email AS existing_profile_email,
        prof_id.role AS existing_profile_role,
        EXISTS (
            SELECT 1 FROM public.profiles pe
            WHERE lower(pe.email) = lower(r.email)
        ) AS email_exists_in_profiles,
        EXISTS (
            SELECT 1 FROM public.registration_requests r2
            WHERE r2.id <> r.id
              AND r2.status = 'PENDING'
              AND lower(r2.identifier_number) = lower(r.identifier_number)
        ) AS duplicate_pending_identifier
    FROM public.registration_requests r
    LEFT JOIN LATERAL (
        SELECT p.id, p.full_name, p.email, p.role
        FROM public.profiles p
        WHERE lower(p.identifier_number) = lower(r.identifier_number)
        LIMIT 1
    ) prof_id ON true
    WHERE (p_status IS NULL OR p_status = 'ALL' OR r.status::text = p_status)
    ORDER BY
        CASE WHEN r.status = 'PENDING' THEN 0 ELSE 1 END,
        r.created_at DESC;
END;
$$;

-- 6. RPC: Setujui Pendaftar -> Otomatis Buat Profiles + Students/Lecturers
CREATE OR REPLACE FUNCTION public.approve_registration_request(
    p_request_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_req public.registration_requests%ROWTYPE;
    v_conflict_name VARCHAR;
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Hanya Admin yang dapat menyetujui pendaftaran.';
    END IF;

    SELECT * INTO v_req
    FROM public.registration_requests
    WHERE id = p_request_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Data pengajuan tidak ditemukan.';
    END IF;

    IF v_req.status = 'APPROVED' THEN
        RAISE EXCEPTION 'Pengajuan ini sudah disetujui sebelumnya.';
    END IF;

    SELECT full_name INTO v_conflict_name
    FROM public.profiles
    WHERE lower(identifier_number) = lower(v_req.identifier_number)
      AND id <> v_req.user_id
    LIMIT 1;

    IF v_conflict_name IS NOT NULL THEN
        RAISE EXCEPTION 'NIM/NIDN % sudah terdaftar atas nama %.', v_req.identifier_number, v_conflict_name;
    END IF;

    SELECT full_name INTO v_conflict_name
    FROM public.profiles
    WHERE lower(email) = lower(v_req.email)
      AND id <> v_req.user_id
    LIMIT 1;

    IF v_conflict_name IS NOT NULL THEN
        RAISE EXCEPTION 'Email % sudah terdaftar atas nama %.', v_req.email, v_conflict_name;
    END IF;

    INSERT INTO public.profiles (
        id,
        role,
        full_name,
        identifier_number,
        email,
        phone_number,
        created_at,
        updated_at
    ) VALUES (
        v_req.user_id,
        v_req.requested_role,
        v_req.full_name,
        v_req.identifier_number,
        v_req.email,
        v_req.phone_number,
        NOW(),
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        role = EXCLUDED.role,
        full_name = EXCLUDED.full_name,
        identifier_number = EXCLUDED.identifier_number,
        email = EXCLUDED.email,
        phone_number = EXCLUDED.phone_number,
        updated_at = NOW();

    IF v_req.requested_role = 'mahasiswa' THEN
        INSERT INTO public.students (
            id,
            faculty,
            study_program,
            academic_year,
            created_at,
            updated_at
        ) VALUES (
            v_req.user_id,
            COALESCE(NULLIF(trim(v_req.faculty), ''), 'Fakultas Ilmu Komputer'),
            COALESCE(NULLIF(trim(v_req.study_program), ''), 'Teknik Informatika'),
            COALESCE(NULLIF(trim(v_req.academic_year), ''), to_char(NOW(), 'YYYY')),
            NOW(),
            NOW()
        )
        ON CONFLICT (id) DO UPDATE SET
            faculty = EXCLUDED.faculty,
            study_program = EXCLUDED.study_program,
            academic_year = EXCLUDED.academic_year,
            updated_at = NOW();
    ELSIF v_req.requested_role = 'dosen' THEN
        INSERT INTO public.lecturers (
            id,
            department,
            created_at,
            updated_at
        ) VALUES (
            v_req.user_id,
            COALESCE(NULLIF(trim(v_req.department), ''), NULLIF(trim(v_req.study_program), ''), 'Teknik Informatika'),
            NOW(),
            NOW()
        )
        ON CONFLICT (id) DO UPDATE SET
            department = EXCLUDED.department,
            updated_at = NOW();
    END IF;

    UPDATE public.registration_requests
    SET
        status = 'APPROVED',
        rejection_reason = NULL,
        reviewed_by = auth.uid(),
        reviewed_at = NOW(),
        updated_at = NOW()
    WHERE id = p_request_id;

    INSERT INTO public.notifications (user_id, title, message, type, reference_id)
    VALUES (
        v_req.user_id,
        'Akun Berhasil Diverifikasi',
        'Pengajuan akun Anda telah disetujui oleh Admin. Selamat datang di SkripsiFlow!',
        'REGISTRATION_APPROVED',
        v_req.id
    );
END;
$$;

-- 7. RPC: Tolak Pendaftar dengan Alasan
CREATE OR REPLACE FUNCTION public.reject_registration_request(
    p_request_id UUID,
    p_reason TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Hanya Admin yang dapat menolak pendaftaran.';
    END IF;

    IF p_reason IS NULL OR length(trim(p_reason)) < 3 THEN
        RAISE EXCEPTION 'Alasan penolakan wajib diisi minimal 3 karakter.';
    END IF;

    UPDATE public.registration_requests
    SET
        status = 'REJECTED',
        rejection_reason = trim(p_reason),
        reviewed_by = auth.uid(),
        reviewed_at = NOW(),
        updated_at = NOW()
    WHERE id = p_request_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Data pengajuan tidak ditemukan.';
    END IF;
END;
$$;

-- 8. RPC: Hapus Akun & Seluruh Data Pengguna secara Permanen oleh Admin
--    Agar jika user login Google lagi, mereka mulai dari awal dan mengisi ulang data.
CREATE OR REPLACE FUNCTION public.delete_user_account_by_admin(
    p_user_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Hanya Admin yang dapat menghapus akun pengguna.';
    END IF;

    IF p_user_id = auth.uid() THEN
        RAISE EXCEPTION 'Tidak dapat menghapus akun Admin yang sedang digunakan.';
    END IF;

    -- Lepaskan relasi mahasiswa & pengajuan topik yang menunjuk dosen ini
    UPDATE public.students
    SET assigned_lecturer_id = NULL, updated_at = NOW()
    WHERE assigned_lecturer_id = p_user_id;

    UPDATE public.topic_submissions
    SET lecturer_id = NULL, updated_at = NOW()
    WHERE lecturer_id = p_user_id;

    -- Hapus data skripsi (ON DELETE RESTRICT pada theses.lecturer_id / topic_submission_id)
    DELETE FROM public.theses
    WHERE student_id = p_user_id OR lecturer_id = p_user_id;

    -- Hapus data operasional & pengajuan registrasi milik user
    DELETE FROM public.topic_change_requests
    WHERE student_id = p_user_id OR lecturer_id = p_user_id;

    DELETE FROM public.topic_submissions
    WHERE student_id = p_user_id;

    DELETE FROM public.consultations
    WHERE student_id = p_user_id OR lecturer_id = p_user_id;

    DELETE FROM public.notifications
    WHERE user_id = p_user_id;

    DELETE FROM public.registration_requests
    WHERE user_id = p_user_id;

    -- Hapus profil (cascade ke students / lecturers) dan akun auth.users
    DELETE FROM public.profiles
    WHERE id = p_user_id;

    DELETE FROM auth.users
    WHERE id = p_user_id;
END;
$$;

