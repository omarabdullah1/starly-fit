-- Migration: Coach QR Onboarding + Demo Accounts (ptd, fm, am, cpt, mem / 123456)
-- Run in Supabase SQL Editor on project ikbjafwnfbbeutjkqiuv

-- 1. Ensure `requests.type` allows 'coach_onboarding' if a CHECK constraint exists.
DO $do$
DECLARE
  c_name text;
BEGIN
  SELECT conname INTO c_name
  FROM pg_constraint
  WHERE conrelid = 'public.requests'::regclass
    AND contype = 'c'
    AND pg_get_constraintdef(oid) ILIKE '%type%';
  IF c_name IS NOT NULL THEN
    EXECUTE format('ALTER TABLE public.requests DROP CONSTRAINT %I', c_name);
    ALTER TABLE public.requests
      ADD CONSTRAINT requests_type_check CHECK (
        type IN (
          'off_day_booking',
          'leave',
          'transfer',
          'coach_join',
          'subscription_renewal',
          'discount_unlock',
          'client_transfer',
          'schedule_change',
          'coach_onboarding'
        )
      );
  END IF;
END
$do$;

-- 2. SECURITY DEFINER helpers to avoid infinite recursion (42P17) inside public.users RLS.
CREATE OR REPLACE FUNCTION public.gymics_actor_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
  SELECT role FROM public.users WHERE id::text = auth.uid()::text LIMIT 1;
$fn$;

CREATE OR REPLACE FUNCTION public.gymics_actor_branch_id()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $fn$
  SELECT branch_id::text FROM public.users WHERE id::text = auth.uid()::text LIMIT 1;
$fn$;

-- 3. RLS policies so Fitness Managers (same branch) and Directors can read & activate
--    inactive coach accounts created via QR onboarding.
DROP POLICY IF EXISTS "Managers and directors can read branch users" ON public.users;
CREATE POLICY "Managers and directors can read branch users"
ON public.users
FOR SELECT
TO authenticated
USING (
  public.gymics_actor_role() = 'fitness_director'
  OR (
    public.gymics_actor_role() IN ('fitness_manager', 'assistant')
    AND public.gymics_actor_branch_id() = public.users.branch_id::text
  )
);

DROP POLICY IF EXISTS "Managers and directors can approve coach onboarding" ON public.users;
CREATE POLICY "Managers and directors can approve coach onboarding"
ON public.users
FOR UPDATE
TO authenticated
USING (
  public.gymics_actor_role() = 'fitness_director'
  OR (
    public.gymics_actor_role() = 'fitness_manager'
    AND public.gymics_actor_branch_id() = public.users.branch_id::text
  )
)
WITH CHECK (
  public.gymics_actor_role() = 'fitness_director'
  OR (
    public.gymics_actor_role() = 'fitness_manager'
    AND public.gymics_actor_branch_id() = public.users.branch_id::text
  )
);

-- 4. Update existing demo accounts to short demo usernames (ptd, fm, am, cpt) + password 123456
--    and member demo password 123456, syncing auth.users + auth.identities + public.users.
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

DO $do$
DECLARE
  v_ptd_id text;
  v_fm_id  text;
  v_am_id  text;
  v_cpt_id text;
  v_mem_id text;
  v_pw text := extensions.crypt('123456', extensions.gen_salt('bf'));
BEGIN
  SELECT id::text INTO v_ptd_id FROM public.users WHERE role = 'fitness_director' ORDER BY created_at ASC LIMIT 1;
  SELECT id::text INTO v_fm_id  FROM public.users WHERE role = 'fitness_manager'  ORDER BY created_at ASC LIMIT 1;
  SELECT id::text INTO v_am_id  FROM public.users WHERE role = 'assistant'        ORDER BY created_at ASC LIMIT 1;
  SELECT id::text INTO v_cpt_id FROM public.users WHERE role = 'trainer'          ORDER BY created_at ASC LIMIT 1;
  SELECT id::text INTO v_mem_id FROM public.users WHERE role = 'client'           ORDER BY created_at ASC LIMIT 1;

  IF v_ptd_id IS NOT NULL THEN
    UPDATE auth.users SET email = 'ptd@gymics.demo', encrypted_password = v_pw, email_confirmed_at = COALESCE(email_confirmed_at, now()) WHERE id::text = v_ptd_id;
    UPDATE auth.identities SET identity_data = jsonb_set(identity_data, '{email}', '"ptd@gymics.demo"'::jsonb, true) WHERE user_id::text = v_ptd_id AND provider = 'email';
    UPDATE public.users SET email = 'ptd@gymics.demo', active = true WHERE id::text = v_ptd_id;
  END IF;

  IF v_fm_id IS NOT NULL THEN
    UPDATE auth.users SET email = 'fm@gymics.demo', encrypted_password = v_pw, email_confirmed_at = COALESCE(email_confirmed_at, now()) WHERE id::text = v_fm_id;
    UPDATE auth.identities SET identity_data = jsonb_set(identity_data, '{email}', '"fm@gymics.demo"'::jsonb, true) WHERE user_id::text = v_fm_id AND provider = 'email';
    UPDATE public.users SET email = 'fm@gymics.demo', active = true WHERE id::text = v_fm_id;
  END IF;

  IF v_am_id IS NOT NULL THEN
    UPDATE auth.users SET email = 'am@gymics.demo', encrypted_password = v_pw, email_confirmed_at = COALESCE(email_confirmed_at, now()) WHERE id::text = v_am_id;
    UPDATE auth.identities SET identity_data = jsonb_set(identity_data, '{email}', '"am@gymics.demo"'::jsonb, true) WHERE user_id::text = v_am_id AND provider = 'email';
    UPDATE public.users SET email = 'am@gymics.demo', active = true WHERE id::text = v_am_id;
  END IF;

  IF v_cpt_id IS NOT NULL THEN
    UPDATE auth.users SET email = 'cpt@gymics.demo', encrypted_password = v_pw, email_confirmed_at = COALESCE(email_confirmed_at, now()) WHERE id::text = v_cpt_id;
    UPDATE auth.identities SET identity_data = jsonb_set(identity_data, '{email}', '"cpt@gymics.demo"'::jsonb, true) WHERE user_id::text = v_cpt_id AND provider = 'email';
    UPDATE public.users SET email = 'cpt@gymics.demo', active = true WHERE id::text = v_cpt_id;
  END IF;

  IF v_mem_id IS NOT NULL THEN
    UPDATE auth.users SET email = 'm01000000001@members.gymanagy.app', encrypted_password = v_pw, email_confirmed_at = COALESCE(email_confirmed_at, now()) WHERE id::text = v_mem_id;
    UPDATE auth.identities SET identity_data = jsonb_set(identity_data, '{email}', '"m01000000001@members.gymanagy.app"'::jsonb, true) WHERE user_id::text = v_mem_id AND provider = 'email';
    UPDATE public.users SET phone = '01000000001', active = true WHERE id::text = v_mem_id;
    UPDATE public.clients SET phone = '01000000001' WHERE auth_uid::text = v_mem_id OR id::text = v_mem_id;
  END IF;
END
$do$;
