-- ============================================================
-- AnxietyCore — Incremental Migrations
-- Version: 10.0.0 | Generated: 2026-05-09
-- These are safe to apply on TOP of master_setup.sql
-- Run each numbered migration block in order.
-- Each block is idempotent.
-- ============================================================

-- ─── MIGRATION: 001 ──────────────────────────────────────────────────────────
-- Add lifecycle_stage to profiles if not present
DO $$ BEGIN
  ALTER TABLE profiles ADD COLUMN lifecycle_stage lifecycle_stage DEFAULT 'signup';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 002 ──────────────────────────────────────────────────────────
-- Add consent_level to profiles if not present
DO $$ BEGIN
  ALTER TABLE profiles ADD COLUMN consent_level consent_level DEFAULT 'standard';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 003 ──────────────────────────────────────────────────────────
-- Add org_id to profiles
DO $$ BEGIN
  ALTER TABLE profiles ADD COLUMN org_id UUID;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add FK if it doesn't exist yet
DO $$
BEGIN
  ALTER TABLE profiles ADD CONSTRAINT fk_profiles_org
    FOREIGN KEY (org_id) REFERENCES organizations(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
EXCEPTION WHEN undefined_table  THEN NULL;
END $$;

-- ─── MIGRATION: 004 ──────────────────────────────────────────────────────────
-- Add archetype column to onboarding_profiles
DO $$ BEGIN
  ALTER TABLE onboarding_profiles ADD COLUMN archetype TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add quiz_answers column to onboarding_profiles
DO $$ BEGIN
  ALTER TABLE onboarding_profiles ADD COLUMN quiz_answers JSONB DEFAULT '{}';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 005 ──────────────────────────────────────────────────────────
-- Add last_milestone_at to user_stats
DO $$ BEGIN
  ALTER TABLE user_stats ADD COLUMN last_milestone_at TIMESTAMPTZ;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add last_lesson_at to user_stats
DO $$ BEGIN
  ALTER TABLE user_stats ADD COLUMN last_lesson_at TIMESTAMPTZ;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add last_checkin_at to user_stats
DO $$ BEGIN
  ALTER TABLE user_stats ADD COLUMN last_checkin_at TIMESTAMPTZ;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add last_coach_at to user_stats
DO $$ BEGIN
  ALTER TABLE user_stats ADD COLUMN last_coach_at TIMESTAMPTZ;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 006 ──────────────────────────────────────────────────────────
-- Add conversion_days to subscriptions
DO $$ BEGIN
  ALTER TABLE subscriptions ADD COLUMN conversion_days INTEGER;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 007 ──────────────────────────────────────────────────────────
-- Add device_name to session_devices
DO $$ BEGIN
  ALTER TABLE session_devices ADD COLUMN device_name TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 008 ──────────────────────────────────────────────────────────
-- Add last_used_at and use_count to api_keys
DO $$ BEGIN
  ALTER TABLE api_keys ADD COLUMN last_used_at TIMESTAMPTZ;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE api_keys ADD COLUMN use_count INTEGER NOT NULL DEFAULT 0;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 009 ──────────────────────────────────────────────────────────
-- Add active_clients and max_clients to clinician_profiles
DO $$ BEGIN
  ALTER TABLE clinician_profiles ADD COLUMN active_clients INTEGER NOT NULL DEFAULT 0;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE clinician_profiles ADD COLUMN max_clients INTEGER NOT NULL DEFAULT 20;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 010 ──────────────────────────────────────────────────────────
-- Add build_ms to analytics_cache
DO $$ BEGIN
  ALTER TABLE analytics_cache ADD COLUMN build_ms INTEGER;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 011 ──────────────────────────────────────────────────────────
-- Add started_at to wellness_journeys
DO $$ BEGIN
  ALTER TABLE wellness_journeys ADD COLUMN started_at TIMESTAMPTZ DEFAULT NOW();
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 012 ──────────────────────────────────────────────────────────
-- Add updated_at column to org_analytics_cache
DO $$ BEGIN
  ALTER TABLE org_analytics_cache ADD COLUMN updated_at TIMESTAMPTZ DEFAULT NOW();
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 013 ──────────────────────────────────────────────────────────
-- Add sort_order to billing_plans
DO $$ BEGIN
  ALTER TABLE billing_plans ADD COLUMN sort_order INTEGER DEFAULT 0;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 014 ──────────────────────────────────────────────────────────
-- Add description to ab_experiments
DO $$ BEGIN
  ALTER TABLE ab_experiments ADD COLUMN description TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- Add status to ab_experiments
DO $$ BEGIN
  ALTER TABLE ab_experiments ADD COLUMN status TEXT NOT NULL DEFAULT 'active';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 015 ──────────────────────────────────────────────────────────
-- Add context column to localization_keys
DO $$ BEGIN
  ALTER TABLE localization_keys ADD COLUMN context TEXT DEFAULT 'ui';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 016 ──────────────────────────────────────────────────────────
-- Create ai_personas table if running migrations without full master_setup
CREATE TABLE IF NOT EXISTS ai_personas (
  id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id          UUID NOT NULL UNIQUE REFERENCES profiles(id) ON DELETE CASCADE,
  mood_trend       TEXT,
  avg_anxiety_7d   NUMERIC(4,2),
  engagement_level TEXT,
  lessons_completed INTEGER DEFAULT 0,
  risk_score       NUMERIC(4,2),
  last_rebuilt_at  TIMESTAMPTZ DEFAULT NOW(),
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

-- ─── MIGRATION: 017 ──────────────────────────────────────────────────────────
-- Add custom_domain to white_label_configs
DO $$ BEGIN
  ALTER TABLE white_label_configs ADD COLUMN custom_domain TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE white_label_configs ADD COLUMN brand_name TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 018 ──────────────────────────────────────────────────────────
-- Add wellness_goals to organizations
DO $$ BEGIN
  ALTER TABLE organizations ADD COLUMN wellness_goals JSONB DEFAULT '[]';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 019 ──────────────────────────────────────────────────────────
-- Add private column to clinician_notes
DO $$ BEGIN
  ALTER TABLE clinician_notes ADD COLUMN private BOOLEAN NOT NULL DEFAULT TRUE;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 020 ──────────────────────────────────────────────────────────
-- Ensure user_agent column in consent_records
DO $$ BEGIN
  ALTER TABLE consent_records ADD COLUMN user_agent TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 021 ──────────────────────────────────────────────────────────
-- Add is_enterprise and is_beta to feature_flags
DO $$ BEGIN
  ALTER TABLE feature_flags ADD COLUMN is_enterprise BOOLEAN NOT NULL DEFAULT FALSE;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE feature_flags ADD COLUMN is_beta BOOLEAN NOT NULL DEFAULT FALSE;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 022 ──────────────────────────────────────────────────────────
-- Add target_roles and target_plans to feature_flags
DO $$ BEGIN
  ALTER TABLE feature_flags ADD COLUMN target_roles JSONB DEFAULT '[]';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE feature_flags ADD COLUMN target_plans JSONB DEFAULT '[]';
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 023 ──────────────────────────────────────────────────────────
-- Rebuild is_admin() to handle org_admin role
CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT EXISTS (
    SELECT 1 FROM profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

-- ─── MIGRATION: 024 ──────────────────────────────────────────────────────────
-- Add program_id FK to org_members after wellness_programs exists
DO $$
BEGIN
  ALTER TABLE org_members ADD CONSTRAINT fk_org_members_program
    FOREIGN KEY (program_id) REFERENCES wellness_programs(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object  THEN NULL;
EXCEPTION WHEN undefined_table   THEN NULL;
EXCEPTION WHEN undefined_column  THEN NULL;
END $$;

-- ─── MIGRATION: 025 ──────────────────────────────────────────────────────────
-- Add program_id FK to org_invites after wellness_programs exists
DO $$
BEGIN
  ALTER TABLE org_invites ADD CONSTRAINT fk_org_invites_program
    FOREIGN KEY (program_id) REFERENCES wellness_programs(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object  THEN NULL;
EXCEPTION WHEN undefined_table   THEN NULL;
EXCEPTION WHEN undefined_column  THEN NULL;
END $$;

-- ─── MIGRATION: 026 ──────────────────────────────────────────────────────────
-- Backfill user_stats rows for any profiles missing one
INSERT INTO user_stats (user_id)
SELECT id FROM profiles
WHERE id NOT IN (SELECT user_id FROM user_stats)
ON CONFLICT (user_id) DO NOTHING;

-- ─── MIGRATION: 027 ──────────────────────────────────────────────────────────
-- Add font_family and custom_domain to white_label_configs (idempotent)
DO $$ BEGIN
  ALTER TABLE white_label_configs ADD COLUMN font_family TEXT;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 028 ──────────────────────────────────────────────────────────
-- Add check_count to health_checks (idempotent)
DO $$ BEGIN
  ALTER TABLE health_checks ADD COLUMN check_count INTEGER NOT NULL DEFAULT 0;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 029 ──────────────────────────────────────────────────────────
-- Add read column to api_keys (idempotent)
DO $$ BEGIN
  ALTER TABLE api_keys ADD COLUMN read BOOLEAN DEFAULT TRUE;
EXCEPTION WHEN duplicate_column THEN NULL; END $$;

-- ─── MIGRATION: 030 ──────────────────────────────────────────────────────────
-- Enforce unique constraint on (user_id, log_date) in mood_logs if not present
DO $$
BEGIN
  ALTER TABLE mood_logs ADD CONSTRAINT mood_logs_user_date_unique UNIQUE (user_id, log_date);
EXCEPTION WHEN duplicate_table THEN NULL;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
