-- ============================================================
-- AnxietyCore — Development Seed Data
-- Version: 10.0.0 | Generated: 2026-05-09
-- SAFE FOR DEV/STAGING ONLY. Do not run in production.
-- Requires master_setup.sql to have been run first.
-- Creates deterministic UUIDs so re-runs are idempotent.
-- ============================================================

-- ─── SEED ADMIN USER ─────────────────────────────────────────────────────────
-- Note: auth.users row must exist first (created via Supabase Auth signup).
-- After running seed: manually promote to admin via:
--   UPDATE profiles SET role = 'admin' WHERE email = 'admin@anxietycore.dev';
-- OR run the INSERT below if auth UUID is known:

-- Example admin profile (replace '00000000-0000-0000-0000-000000000001' with real auth.uid)
INSERT INTO profiles (id, email, display_name, full_name, role, onboarding_completed, lifecycle_stage)
VALUES
  ('00000000-0000-0000-0000-000000000001', 'admin@anxietycore.dev',  'Admin',       'Platform Admin',  'admin',  TRUE, 'paid'),
  ('00000000-0000-0000-0000-000000000002', 'test1@example.com',      'Alex',        'Alex Morgan',     'user',   TRUE, 'active'),
  ('00000000-0000-0000-0000-000000000003', 'test2@example.com',      'Sam',         'Sam Williams',    'user',   FALSE,'trial'),
  ('00000000-0000-0000-0000-000000000004', 'clinician@example.com',  'Dr. Clarke',  'Dr. Sarah Clarke','clinician',TRUE,'paid'),
  ('00000000-0000-0000-0000-000000000005', 'orgowner@example.com',   'OrgOwner',    'Mark Hughes',     'organization_admin',TRUE,'paid')
ON CONFLICT (id) DO NOTHING;

-- ─── USER STATS ──────────────────────────────────────────────────────────────
INSERT INTO user_stats (user_id, lessons_completed, ai_message_count, mood_log_count, current_streak, longest_streak, active_days)
VALUES
  ('00000000-0000-0000-0000-000000000001', 0,   0,  0,  0,  0,  1),
  ('00000000-0000-0000-0000-000000000002', 12,  47, 18, 5,  14, 24),
  ('00000000-0000-0000-0000-000000000003', 2,   8,  3,  1,  3,  4),
  ('00000000-0000-0000-0000-000000000004', 0,   0,  0,  0,  0,  5),
  ('00000000-0000-0000-0000-000000000005', 3,   12, 6,  2,  7,  10)
ON CONFLICT (user_id) DO NOTHING;

-- ─── ONBOARDING PROFILES ─────────────────────────────────────────────────────
INSERT INTO onboarding_profiles (user_id, anxiety_type, severity_score, tier, recovery_potential_score, onboarding_complete, completed_at, archetype)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'Generalised Anxiety', 7.2, 'Executive', 78.5, TRUE,  NOW() - INTERVAL '30 days', 'HYPERAROUSAL_LOOP'),
  ('00000000-0000-0000-0000-000000000003', 'Social Anxiety',      5.4, 'Core',      62.0, FALSE, NULL, 'ANTICIPATORY_LOOP'),
  ('00000000-0000-0000-0000-000000000005', 'Burnout Anxiety',     6.8, 'Elite',     71.0, TRUE,  NOW() - INTERVAL '15 days', 'TIRED_BUT_WIRED')
ON CONFLICT (user_id) DO NOTHING;

-- ─── SUBSCRIPTIONS ───────────────────────────────────────────────────────────
INSERT INTO subscriptions (user_id, plan, status, amount, currency, payment_method, payment_ref, purchased_at)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'Executive', 'active', 497.97, 'GBP', 'paypal',         'PAYPAL-TEST-001', NOW() - INTERVAL '28 days'),
  ('00000000-0000-0000-0000-000000000003', 'Core',      'trial',  NULL,   'GBP', 'bank_transfer',  NULL,              NOW() - INTERVAL '2 days'),
  ('00000000-0000-0000-0000-000000000005', 'Elite',     'active', 997.97, 'GBP', 'bank_transfer',  'BANK-TEST-001',   NOW() - INTERVAL '14 days')
ON CONFLICT DO NOTHING;

-- ─── MOOD LOGS ───────────────────────────────────────────────────────────────
INSERT INTO mood_logs (user_id, anxiety_score, mood, sleep_quality, log_date)
VALUES
  ('00000000-0000-0000-0000-000000000002', 7, 'anxious',  3, CURRENT_DATE - 6),
  ('00000000-0000-0000-0000-000000000002', 6, 'stressed', 3, CURRENT_DATE - 5),
  ('00000000-0000-0000-0000-000000000002', 5, 'okay',     4, CURRENT_DATE - 4),
  ('00000000-0000-0000-0000-000000000002', 5, 'okay',     4, CURRENT_DATE - 3),
  ('00000000-0000-0000-0000-000000000002', 4, 'calm',     4, CURRENT_DATE - 2),
  ('00000000-0000-0000-0000-000000000002', 3, 'calm',     5, CURRENT_DATE - 1),
  ('00000000-0000-0000-0000-000000000002', 3, 'good',     5, CURRENT_DATE),
  ('00000000-0000-0000-0000-000000000003', 8, 'anxious',  2, CURRENT_DATE - 2),
  ('00000000-0000-0000-0000-000000000003', 7, 'stressed', 3, CURRENT_DATE - 1),
  ('00000000-0000-0000-0000-000000000003', 6, 'okay',     3, CURRENT_DATE)
ON CONFLICT (user_id, log_date) DO NOTHING;

-- ─── USER PROGRESS (LESSONS) ─────────────────────────────────────────────────
INSERT INTO user_progress (user_id, lesson_id, course_id, progress_percent, completed, tasks_state)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'lesson_1_1', 'core',      100, TRUE,  '{"task1":true,"task2":true,"task3":true}'),
  ('00000000-0000-0000-0000-000000000002', 'lesson_1_2', 'core',      100, TRUE,  '{"task1":true,"task2":true}'),
  ('00000000-0000-0000-0000-000000000002', 'lesson_1_3', 'core',       60, FALSE, '{"task1":true,"task2":false}'),
  ('00000000-0000-0000-0000-000000000002', 'lesson_2_1', 'cbt_skills', 100, TRUE, '{"task1":true}'),
  ('00000000-0000-0000-0000-000000000003', 'lesson_1_1', 'core',       40, FALSE, '{"task1":true,"task2":false}')
ON CONFLICT (user_id, lesson_id) DO NOTHING;

-- ─── AI CONVERSATIONS ────────────────────────────────────────────────────────
INSERT INTO ai_conversations (id, user_id, title, archetype, message_count, started_at)
VALUES
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000002',
   'First coaching session', 'HYPERAROUSAL_LOOP', 6, NOW() - INTERVAL '5 days'),
  ('00000000-0000-0000-0000-000000000102', '00000000-0000-0000-0000-000000000002',
   'Sleep & wind-down routine', 'HYPERAROUSAL_LOOP', 4, NOW() - INTERVAL '2 days')
ON CONFLICT (id) DO NOTHING;

-- ─── AI MESSAGES ─────────────────────────────────────────────────────────────
INSERT INTO ai_messages (conversation_id, user_id, role, content)
VALUES
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000002', 'user',      'I can''t stop my mind racing at night.'),
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000002', 'assistant', 'That sounds exhausting, Alex. What you''re experiencing is called hyperarousal — let''s work on a targeted wind-down protocol.'),
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000002', 'user',      'What should I do first?'),
  ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000002', 'assistant', 'Start with the 4-7-8 breathing exercise in Lesson 1.3. Do it 3 times before bed tonight.')
ON CONFLICT DO NOTHING;

-- ─── AI MEMORY ───────────────────────────────────────────────────────────────
INSERT INTO ai_memory (user_id, category, content, importance, source, theme_cluster)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'trigger',     'Racing thoughts at night, especially after work', 8, 'onboarding', 'sleep'),
  ('00000000-0000-0000-0000-000000000002', 'preference',  'Prefers morning check-ins over evening ones',     6, 'user',       'routine'),
  ('00000000-0000-0000-0000-000000000002', 'insight',     'Responds well to breathing exercises',            7, 'ai',         'coping'),
  ('00000000-0000-0000-0000-000000000002', 'goal',        'Wants to sleep through the night without waking', 9, 'onboarding', 'sleep')
ON CONFLICT DO NOTHING;

-- ─── AI PERSONA ──────────────────────────────────────────────────────────────
INSERT INTO ai_personas (user_id, mood_trend, avg_anxiety_7d, engagement_level, lessons_completed, risk_score)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'improving', 4.7, 'high',   12, 2.8),
  ('00000000-0000-0000-0000-000000000003', 'stable',    7.0, 'low',    2,  7.2)
ON CONFLICT (user_id) DO NOTHING;

-- ─── RECOVERY GOALS ──────────────────────────────────────────────────────────
INSERT INTO recovery_goals (user_id, goal_type, title, target_value, current_value, target_date)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'daily_lesson', 'Complete 1 lesson per day',   30, 12, CURRENT_DATE + 18),
  ('00000000-0000-0000-0000-000000000002', 'mood_check',   '7-day mood logging streak',    7,  7, CURRENT_DATE),
  ('00000000-0000-0000-0000-000000000002', 'streak',       'Reach a 14-day active streak', 14, 5, CURRENT_DATE + 9)
ON CONFLICT DO NOTHING;

-- ─── WELLNESS JOURNEY ────────────────────────────────────────────────────────
INSERT INTO wellness_journeys (user_id, journey_type, status, week, day_in_week, mood_at_start, mood_current, consistency_pct)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'cbt_core', 'active', 4, 3, 7, 4, 71.4)
ON CONFLICT DO NOTHING;

-- ─── USER MILESTONES ─────────────────────────────────────────────────────────
INSERT INTO user_milestones (user_id, milestone_key, milestone_type, label, icon, celebrated)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'first_lesson',    'achievement', 'First Lesson Complete', '🎓', TRUE),
  ('00000000-0000-0000-0000-000000000002', 'streak_7',        'streak',      '7-Day Streak',         '🔥', TRUE),
  ('00000000-0000-0000-0000-000000000002', 'first_mood_log',  'behaviour',   'First Mood Check-in',  '📊', TRUE),
  ('00000000-0000-0000-0000-000000000002', 'ai_conversation', 'engagement',  'First AI Coaching Session', '🤖', TRUE)
ON CONFLICT (user_id, milestone_key) DO NOTHING;

-- ─── COMMUNITY POSTS ─────────────────────────────────────────────────────────
INSERT INTO community_posts (user_id, display_name, post_type, body, reactions, approved, featured)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'Alex M.', 'win',
   'Just hit my 7-day streak! The breathing exercises are genuinely working for me.',
   '{"heart":12,"fire":8,"clap":15}', TRUE, TRUE),
  ('00000000-0000-0000-0000-000000000003', 'Sam W.', 'question',
   'Has anyone found the 4-7-8 breathing hard to start? How long before it clicks?',
   '{"heart":3,"fire":0,"clap":2}', TRUE, FALSE)
ON CONFLICT DO NOTHING;

-- ─── REVIEWS ─────────────────────────────────────────────────────────────────
INSERT INTO reviews (user_id, display_name, rating, body, verified, approved, featured)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'Alex M.', 5,
   'This programme genuinely changed how I handle anxiety. The AI coach remembers context between sessions which is remarkable.',
   TRUE, TRUE, TRUE),
  (NULL, 'Marcus T.',                     5,
   'I was sceptical but the CBT framework is solid. Three weeks in and my anxiety scores have dropped from 8 to 4.',
   FALSE, TRUE, TRUE),
  (NULL, 'Priya K.',                      4,
   'The lessons are very well structured. Would love more mindfulness content but overall exceptional.',
   FALSE, TRUE, FALSE)
ON CONFLICT DO NOTHING;

-- ─── REFERRALS ───────────────────────────────────────────────────────────────
INSERT INTO referrals (referrer_id, referred_id, code, converted, converted_at, reward_given)
VALUES
  ('00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003',
   'ALEX8X4F', TRUE, NOW() - INTERVAL '2 days', FALSE)
ON CONFLICT (referrer_id, referred_id) DO NOTHING;

-- ─── BETA ACCESS ─────────────────────────────────────────────────────────────
INSERT INTO beta_access (user_id, granted_at, beta_expires_at, referral_count, bonus_days_total, converted)
VALUES
  ('00000000-0000-0000-0000-000000000002', NOW() - INTERVAL '30 days', NOW() + INTERVAL '7 days', 1, 7, FALSE)
ON CONFLICT (user_id) DO NOTHING;

-- ─── ORGANISATION ────────────────────────────────────────────────────────────
INSERT INTO organizations (id, name, slug, type, size, owner_id, plan, seat_limit, seats_used)
VALUES
  ('00000000-0000-0000-0000-000000000201', 'Apex Wellness Co.', 'apex-wellness', 'corporate', '11-50',
   '00000000-0000-0000-0000-000000000005', 'org_pro', 25, 2)
ON CONFLICT (id) DO NOTHING;

-- Link org owner to org
UPDATE profiles SET org_id = '00000000-0000-0000-0000-000000000201', role = 'organization_admin'
WHERE id = '00000000-0000-0000-0000-000000000005';

-- ─── ORG MEMBERS ─────────────────────────────────────────────────────────────
INSERT INTO org_members (org_id, user_id, org_role, active)
VALUES
  ('00000000-0000-0000-0000-000000000201', '00000000-0000-0000-0000-000000000005', 'owner',     TRUE),
  ('00000000-0000-0000-0000-000000000201', '00000000-0000-0000-0000-000000000004', 'clinician', TRUE)
ON CONFLICT (org_id, user_id) DO NOTHING;

-- ─── CLINICIAN PROFILE ───────────────────────────────────────────────────────
INSERT INTO clinician_profiles (user_id, org_id, professional_type, credentials, approved, active_clients, max_clients)
VALUES
  ('00000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000201',
   'psychologist', 'DClinPsy, BPS Chartered', TRUE, 3, 20)
ON CONFLICT (user_id) DO NOTHING;

-- ─── WELLNESS PROGRAM ────────────────────────────────────────────────────────
INSERT INTO wellness_programs (id, org_id, name, description, program_type, duration_weeks, created_by)
VALUES
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-000000000201',
   'Apex Stress Resilience Programme', 'Corporate 8-week anxiety & stress resilience programme',
   'anxiety', 8, '00000000-0000-0000-0000-000000000005')
ON CONFLICT (id) DO NOTHING;

-- ─── NOTIFICATION PREFS ──────────────────────────────────────────────────────
INSERT INTO notification_prefs (user_id, checkin_reminders, lesson_reminders, streak_reminders)
VALUES
  ('00000000-0000-0000-0000-000000000002', TRUE, TRUE, TRUE),
  ('00000000-0000-0000-0000-000000000003', TRUE, FALSE, TRUE)
ON CONFLICT (user_id) DO NOTHING;

-- ─── ENGAGEMENT EVENTS ───────────────────────────────────────────────────────
INSERT INTO engagement_events (user_id, event_type, screen)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'page_view', 'dashboard'),
  ('00000000-0000-0000-0000-000000000002', 'lesson_start', 'lessons'),
  ('00000000-0000-0000-0000-000000000002', 'ai_session_start', 'coach'),
  ('00000000-0000-0000-0000-000000000003', 'page_view', 'onboarding')
ON CONFLICT DO NOTHING;

-- ─── ADMIN LOGS ──────────────────────────────────────────────────────────────
INSERT INTO admin_logs (admin_id, admin_email, action, target_user_id, details)
VALUES
  ('00000000-0000-0000-0000-000000000001', 'admin@anxietycore.dev', 'grant_premium',
   '00000000-0000-0000-0000-000000000002', '{"plan":"Executive","note":"Seed data"}'::JSONB)
ON CONFLICT DO NOTHING;

-- ─── PERSONALIZATION SIGNALS ─────────────────────────────────────────────────
INSERT INTO personalization_signals (user_id, signal_type, signal_key, value, count)
VALUES
  ('00000000-0000-0000-0000-000000000002', 'behaviour',  'preferred_time', 'morning',    3),
  ('00000000-0000-0000-0000-000000000002', 'content',    'top_module',     'cbt_skills', 7),
  ('00000000-0000-0000-0000-000000000002', 'preference', 'coach_tone',     'warm',       5)
ON CONFLICT (user_id, signal_key, signal_type) DO NOTHING;

-- ─── DAILY SNAPSHOT ──────────────────────────────────────────────────────────
INSERT INTO daily_snapshots (snapshot_date, total_signups, new_signups_today, onboarding_complete, paid_users, ai_sessions, mood_logs, lessons_completed, referral_conversions, revenue_gbp)
VALUES
  (CURRENT_DATE, 5, 1, 3, 2, 2, 10, 5, 1, 1495.94)
ON CONFLICT (snapshot_date) DO UPDATE SET
  total_signups        = EXCLUDED.total_signups,
  new_signups_today    = EXCLUDED.new_signups_today;

-- ─── AB EXPERIMENT ───────────────────────────────────────────────────────────
INSERT INTO ab_experiments (id, key, experiment_key, description, variants, status)
VALUES
  ('00000000-0000-0000-0000-000000000401',
   'onboarding_flow_v2', 'onboarding_flow_v2',
   'Test streamlined 3-step vs current 5-step onboarding',
   '[{"key":"control","weight":50},{"key":"variant_a","weight":50}]',
   'active')
ON CONFLICT (key) DO NOTHING;

-- ─── ERROR TELEMETRY (sample) ────────────────────────────────────────────────
INSERT INTO error_telemetry (user_id, error_type, message, screen)
VALUES
  ('00000000-0000-0000-0000-000000000003', 'js_error', 'showScreen: target not found', 'lessons')
ON CONFLICT DO NOTHING;

-- ─── REBUILD PERSONA FOR TEST USERS ─────────────────────────────────────────
SELECT rebuild_ai_persona('00000000-0000-0000-0000-000000000002');
SELECT rebuild_ai_persona('00000000-0000-0000-0000-000000000003');

-- ─── BUILD TODAY'S SNAPSHOT ──────────────────────────────────────────────────
SELECT build_daily_snapshot(CURRENT_DATE);

-- ============================================================
-- SEED COMPLETE
-- 5 users, 1 org, 1 program, sample lessons, mood logs,
-- AI sessions, referrals, community posts, and reviews seeded.
-- ============================================================
