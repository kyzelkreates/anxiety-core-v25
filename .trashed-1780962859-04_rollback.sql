-- ================================================================
-- AnxietyCore — Full Rollback
-- WARNING: DESTRUCTIVE. Drops everything created by master_setup.sql.
-- ================================================================

-- Triggers
DROP TRIGGER IF EXISTS on_auth_user_created  ON auth.users;
DROP TRIGGER IF EXISTS trg_init_user_stats   ON profiles;

DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'profiles','organizations','subscriptions','user_stats',
    'recovery_goals','wellness_journeys','ai_memory','ai_messages',
    'platform_config','notification_prefs','org_members',
    'white_label_configs','beta_access','personalization_signals',
    'user_progress','site_settings','health_checks'
  ] LOOP
    BEGIN
      EXECUTE format('DROP TRIGGER IF EXISTS trg_updated_at_%1$s ON %1$s;', t);
    EXCEPTION WHEN undefined_table THEN NULL;
    END;
  END LOOP;
END;
$$;

-- Functions
DROP FUNCTION IF EXISTS handle_new_user()                          CASCADE;
DROP FUNCTION IF EXISTS init_user_stats()                          CASCADE;
DROP FUNCTION IF EXISTS set_updated_at()                           CASCADE;
DROP FUNCTION IF EXISTS is_admin()                                  CASCADE;
DROP FUNCTION IF EXISTS is_clinician()                              CASCADE;
DROP FUNCTION IF EXISTS increment_reaction(UUID, TEXT)             CASCADE;
DROP FUNCTION IF EXISTS update_org_seat_count(UUID)                CASCADE;
DROP FUNCTION IF EXISTS increment_user_stat(UUID, TEXT, INTEGER)   CASCADE;
DROP FUNCTION IF EXISTS get_or_create_referral_code(UUID)          CASCADE;
DROP FUNCTION IF EXISTS build_daily_snapshot(DATE)                 CASCADE;
DROP FUNCTION IF EXISTS rebuild_ai_persona(UUID)                   CASCADE;

-- Tables (FK-safe drop order)
DROP TABLE IF EXISTS localization_keys        CASCADE;
DROP TABLE IF EXISTS ab_assignments           CASCADE;
DROP TABLE IF EXISTS ab_experiments           CASCADE;
DROP TABLE IF EXISTS notification_prefs       CASCADE;
DROP TABLE IF EXISTS push_subscriptions       CASCADE;
DROP TABLE IF EXISTS consent_records          CASCADE;
DROP TABLE IF EXISTS clinician_notes          CASCADE;
DROP TABLE IF EXISTS clinician_profiles       CASCADE;
DROP TABLE IF EXISTS api_keys                 CASCADE;
DROP TABLE IF EXISTS integration_providers    CASCADE;
DROP TABLE IF EXISTS white_label_configs      CASCADE;
DROP TABLE IF EXISTS org_analytics_cache      CASCADE;
DROP TABLE IF EXISTS program_assignments      CASCADE;
DROP TABLE IF EXISTS wellness_programs        CASCADE;
DROP TABLE IF EXISTS org_invites              CASCADE;
DROP TABLE IF EXISTS org_members              CASCADE;
DROP TABLE IF EXISTS automation_rules         CASCADE;
DROP TABLE IF EXISTS engagement_events        CASCADE;
DROP TABLE IF EXISTS analytics_cache          CASCADE;
DROP TABLE IF EXISTS daily_snapshots          CASCADE;
DROP TABLE IF EXISTS error_telemetry          CASCADE;
DROP TABLE IF EXISTS health_checks            CASCADE;
DROP TABLE IF EXISTS feature_flags            CASCADE;
DROP TABLE IF EXISTS platform_config          CASCADE;
DROP TABLE IF EXISTS site_settings            CASCADE;
DROP TABLE IF EXISTS admin_logs               CASCADE;
DROP TABLE IF EXISTS beta_access              CASCADE;
DROP TABLE IF EXISTS referrals                CASCADE;
DROP TABLE IF EXISTS encouragement_prompts    CASCADE;
DROP TABLE IF EXISTS reviews                  CASCADE;
DROP TABLE IF EXISTS community_posts          CASCADE;
DROP TABLE IF EXISTS personalization_signals  CASCADE;
DROP TABLE IF EXISTS journey_checkpoints      CASCADE;
DROP TABLE IF EXISTS wellness_journeys        CASCADE;
DROP TABLE IF EXISTS recovery_goals           CASCADE;
DROP TABLE IF EXISTS mood_logs                CASCADE;
DROP TABLE IF EXISTS intervention_log         CASCADE;
DROP TABLE IF EXISTS ai_observability         CASCADE;
DROP TABLE IF EXISTS ai_personas              CASCADE;
DROP TABLE IF EXISTS ai_provider_configs      CASCADE;
DROP TABLE IF EXISTS ai_memory                CASCADE;
DROP TABLE IF EXISTS ai_messages              CASCADE;
DROP TABLE IF EXISTS ai_conversations         CASCADE;
DROP TABLE IF EXISTS billing_plans            CASCADE;
DROP TABLE IF EXISTS subscriptions            CASCADE;
DROP TABLE IF EXISTS user_milestones          CASCADE;
DROP TABLE IF EXISTS session_devices          CASCADE;
DROP TABLE IF EXISTS user_sessions            CASCADE;
DROP TABLE IF EXISTS user_stats               CASCADE;
DROP TABLE IF EXISTS user_progress            CASCADE;
DROP TABLE IF EXISTS onboarding_profiles      CASCADE;
DROP TABLE IF EXISTS organizations            CASCADE;
DROP TABLE IF EXISTS profiles                 CASCADE;

-- Enum types
DROP TYPE IF EXISTS user_role          CASCADE;
DROP TYPE IF EXISTS user_tier          CASCADE;
DROP TYPE IF EXISTS subscription_status CASCADE;
DROP TYPE IF EXISTS org_type           CASCADE;
DROP TYPE IF EXISTS consent_level      CASCADE;
DROP TYPE IF EXISTS lifecycle_stage    CASCADE;
DROP TYPE IF EXISTS journey_type       CASCADE;

-- Storage
DROP POLICY IF EXISTS avatars_upload_own    ON storage.objects;
DROP POLICY IF EXISTS avatars_read_all      ON storage.objects;
DROP POLICY IF EXISTS clinician_docs_own    ON storage.objects;
DROP POLICY IF EXISTS org_assets_org_admin  ON storage.objects;
DROP POLICY IF EXISTS exports_admin_only    ON storage.objects;
DELETE FROM storage.buckets WHERE id IN ('avatars','clinician-docs','org-assets','exports');
