-- ═══════════════════════════════════════════════════════════════════════════
-- AnxietyCore — Supabase Schema (Phase 1A — Complete)
-- Run in: Supabase Dashboard → SQL Editor → New query → Run
-- SAFE TO RE-RUN — all statements use IF NOT EXISTS / OR REPLACE / DO NOTHING
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 1. PROFILES
-- Core user identity. role='admin' unlocks the admin dashboard.
-- onboarding_completed=true redirects to dashboard instead of onboarding.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists profiles (
  id                   uuid primary key references auth.users(id) on delete cascade,
  email                text,
  display_name         text,
  full_name            text,
  role                 text        not null default 'user',   -- 'user' | 'admin'
  tier                 text        default null,              -- 'Core' | 'Executive' | 'Elite'
  banned               boolean     not null default false,
  onboarding_completed boolean     not null default false,
  trial_started_at     timestamptz default null,
  trial_ends_at        timestamptz default null,
  created_at           timestamptz default now(),
  updated_at           timestamptz default now()
);

alter table profiles enable row level security;

drop policy if exists "profiles: user can read own"   on profiles;
drop policy if exists "profiles: user can insert own" on profiles;
drop policy if exists "profiles: user can update own" on profiles;
drop policy if exists "profiles: admin can read all"  on profiles;

create policy "profiles: user can read own"
  on profiles for select using ( auth.uid() = id );

create policy "profiles: user can insert own"
  on profiles for insert with check ( auth.uid() = id );

create policy "profiles: user can update own"
  on profiles for update using ( auth.uid() = id );

create policy "profiles: admin can read all"
  on profiles for select using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 2. ONBOARDING_PROFILES
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists onboarding_profiles (
  id                       uuid    primary key default gen_random_uuid(),
  user_id                  uuid    not null references auth.users(id) on delete cascade,
  anxiety_type             text,
  severity_score           numeric(4,1) default 5,
  primary_triggers         text[]  default '{}',
  physical_symptoms        text[]  default '{}',
  tier                     text,
  recovery_potential_score integer default 0,
  onboarding_complete      boolean not null default false,
  completed_at             timestamptz,
  raw_answers              jsonb   default '{}',
  created_at               timestamptz default now(),
  updated_at               timestamptz default now(),
  unique (user_id)
);

alter table onboarding_profiles enable row level security;

drop policy if exists "onboarding: user can read own"   on onboarding_profiles;
drop policy if exists "onboarding: user can insert own" on onboarding_profiles;
drop policy if exists "onboarding: user can update own" on onboarding_profiles;
drop policy if exists "onboarding: admin can read all"  on onboarding_profiles;

create policy "onboarding: user can read own"
  on onboarding_profiles for select using ( auth.uid() = user_id );

create policy "onboarding: user can insert own"
  on onboarding_profiles for insert with check ( auth.uid() = user_id );

create policy "onboarding: user can update own"
  on onboarding_profiles for update using ( auth.uid() = user_id );

create policy "onboarding: admin can read all"
  on onboarding_profiles for select using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

create index if not exists onboarding_profiles_user_id_idx on onboarding_profiles (user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 3. SUBSCRIPTIONS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists subscriptions (
  id             uuid    primary key default gen_random_uuid(),
  user_id        uuid    not null references auth.users(id) on delete cascade,
  plan           text    not null,                    -- 'Core' | 'Executive' | 'Elite'
  status         text    not null default 'active',   -- 'active' | 'trial' | 'expired' | 'cancelled'
  payment_ref    text,
  payment_method text    default 'paypal',
  amount         numeric(10,2),
  currency       text    default 'GBP',
  purchased_at   timestamptz default now(),
  expires_at     timestamptz default null,
  created_at     timestamptz default now(),
  unique (user_id, plan)
);

alter table subscriptions enable row level security;

drop policy if exists "subscriptions: user can read own"   on subscriptions;
drop policy if exists "subscriptions: user can insert own" on subscriptions;
drop policy if exists "subscriptions: admin can read all"  on subscriptions;

create policy "subscriptions: user can read own"
  on subscriptions for select using ( auth.uid() = user_id );

create policy "subscriptions: user can insert own"
  on subscriptions for insert with check ( auth.uid() = user_id );

create policy "subscriptions: admin can read all"
  on subscriptions for select using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

create index if not exists subscriptions_user_id_idx on subscriptions (user_id);
create index if not exists subscriptions_status_idx  on subscriptions (status);


-- ─────────────────────────────────────────────────────────────────────────
-- 4. BETA_ACCESS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists beta_access (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  granted_at timestamptz default now(),
  granted_by uuid references auth.users(id),
  notes      text,
  unique (user_id)
);

alter table beta_access enable row level security;

drop policy if exists "beta_access: user can read own" on beta_access;
drop policy if exists "beta_access: admin can manage"  on beta_access;

create policy "beta_access: user can read own"
  on beta_access for select using ( auth.uid() = user_id );

create policy "beta_access: admin can manage"
  on beta_access for all using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 5. SITE_SETTINGS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists site_settings (
  key        text primary key,
  value      jsonb,
  updated_at timestamptz default now(),
  updated_by uuid references auth.users(id)
);

alter table site_settings enable row level security;

drop policy if exists "site_settings: anyone can read" on site_settings;
drop policy if exists "site_settings: admin can write" on site_settings;

create policy "site_settings: anyone can read"
  on site_settings for select using ( true );

create policy "site_settings: admin can write"
  on site_settings for all using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

insert into site_settings (key, value) values
  ('beta_mode',            'false'),
  ('maintenance',          'false'),
  ('trial_days',           '7'),
  ('daily_lesson_limit',   '2'),
  ('ai_access_tier',       '"Core"')
on conflict (key) do nothing;


-- ─────────────────────────────────────────────────────────────────────────
-- 6. USER_STATS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists user_stats (
  user_id           uuid    primary key references auth.users(id) on delete cascade,
  lessons_completed integer not null default 0,
  current_streak    integer not null default 0,
  longest_streak    integer not null default 0,
  total_sessions    integer not null default 0,
  last_active       timestamptz default now(),
  updated_at        timestamptz default now()
);

alter table user_stats enable row level security;

drop policy if exists "user_stats: user can read own"   on user_stats;
drop policy if exists "user_stats: user can insert own" on user_stats;
drop policy if exists "user_stats: user can update own" on user_stats;
drop policy if exists "user_stats: admin can read all"  on user_stats;

create policy "user_stats: user can read own"
  on user_stats for select using ( auth.uid() = user_id );

create policy "user_stats: user can insert own"
  on user_stats for insert with check ( auth.uid() = user_id );

create policy "user_stats: user can update own"
  on user_stats for update using ( auth.uid() = user_id );

create policy "user_stats: admin can read all"
  on user_stats for select using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 7. USER_PROGRESS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists user_progress (
  id               uuid    primary key default gen_random_uuid(),
  user_id          uuid    not null references auth.users(id) on delete cascade,
  course_id        text    not null,
  lesson_id        text    not null,
  progress_percent integer not null default 0,
  completed        boolean not null default false,
  tasks_state      jsonb   default '{}',   -- { "0": true, "1": false, ... }
  updated_at       timestamptz default now(),
  unique (user_id, course_id, lesson_id)
);

alter table user_progress enable row level security;

drop policy if exists "user_progress: user can read own"   on user_progress;
drop policy if exists "user_progress: user can insert own" on user_progress;
drop policy if exists "user_progress: user can update own" on user_progress;

create policy "user_progress: user can read own"
  on user_progress for select using ( auth.uid() = user_id );

create policy "user_progress: user can insert own"
  on user_progress for insert with check ( auth.uid() = user_id );

create policy "user_progress: user can update own"
  on user_progress for update using ( auth.uid() = user_id );

create index if not exists user_progress_user_id_idx on user_progress (user_id);
create index if not exists user_progress_course_idx  on user_progress (user_id, course_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 8. USER_SESSIONS
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists user_sessions (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  started_at  timestamptz default now(),
  last_active timestamptz default now(),
  ended_at    timestamptz null
);

alter table user_sessions enable row level security;

drop policy if exists "user_sessions: user can read own"   on user_sessions;
drop policy if exists "user_sessions: user can insert own" on user_sessions;
drop policy if exists "user_sessions: user can update own" on user_sessions;

create policy "user_sessions: user can read own"
  on user_sessions for select using ( auth.uid() = user_id );

create policy "user_sessions: user can insert own"
  on user_sessions for insert with check ( auth.uid() = user_id );

create policy "user_sessions: user can update own"
  on user_sessions for update using ( auth.uid() = user_id );

create index if not exists user_sessions_user_id_idx on user_sessions (user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 9. REVIEWS
-- User testimonials / product reviews.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists reviews (
  id           uuid    primary key default gen_random_uuid(),
  user_id      uuid    references auth.users(id) on delete set null,
  display_name text,
  rating       integer not null default 5 check (rating between 1 and 5),
  body         text    not null,
  verified     boolean not null default false,
  approved     boolean not null default false,
  created_at   timestamptz default now()
);

alter table reviews enable row level security;

drop policy if exists "reviews: user can read approved"  on reviews;
drop policy if exists "reviews: user can insert own"     on reviews;
drop policy if exists "reviews: admin can manage"        on reviews;

create policy "reviews: user can read approved"
  on reviews for select using ( approved = true );

create policy "reviews: user can insert own"
  on reviews for insert with check ( auth.uid() = user_id );

create policy "reviews: admin can manage"
  on reviews for all using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 10. REFERRALS
-- Track referral codes and conversions.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists referrals (
  id           uuid    primary key default gen_random_uuid(),
  referrer_id  uuid    not null references auth.users(id) on delete cascade,
  referred_id  uuid    references auth.users(id) on delete set null,
  code         text    not null unique,
  converted    boolean not null default false,
  converted_at timestamptz,
  reward_given boolean not null default false,
  created_at   timestamptz default now()
);

alter table referrals enable row level security;

drop policy if exists "referrals: user can read own"   on referrals;
drop policy if exists "referrals: user can insert own" on referrals;
drop policy if exists "referrals: admin can manage"    on referrals;

create policy "referrals: user can read own"
  on referrals for select using ( auth.uid() = referrer_id );

create policy "referrals: user can insert own"
  on referrals for insert with check ( auth.uid() = referrer_id );

create policy "referrals: admin can manage"
  on referrals for all using (
    exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

create index if not exists referrals_referrer_id_idx on referrals (referrer_id);
create index if not exists referrals_code_idx        on referrals (code);


-- ─────────────────────────────────────────────────────────────────────────
-- 11. LESSON_STATE
-- Persists task-level progress and completion per lesson per user.
-- Replaces AppStorage lessonState in Phase 2.
-- Created here as foundation — queried in Phase 1A via user_progress.
-- ─────────────────────────────────────────────────────────────────────────
-- (lesson state is stored in user_progress.tasks_state jsonb column above)


-- ─────────────────────────────────────────────────────────────────────────
-- 12. AUTO-ASSIGN ADMIN ROLE TO FIRST REGISTERED USER
-- ─────────────────────────────────────────────────────────────────────────
create or replace function assign_first_user_as_admin()
returns trigger language plpgsql security definer as $$
declare
  user_count integer;
begin
  select count(*) into user_count from profiles;
  if user_count = 0 then
    new.role := 'admin';
  end if;
  return new;
end;
$$;

drop trigger if exists on_profile_created_assign_admin on profiles;
create trigger on_profile_created_assign_admin
  before insert on profiles
  for each row execute function assign_first_user_as_admin();


-- ─────────────────────────────────────────────────────────────────────────
-- 13. AUTO-INIT user_stats ROW ON PROFILE CREATE
-- ─────────────────────────────────────────────────────────────────────────
create or replace function init_user_stats()
returns trigger language plpgsql security definer as $$
begin
  insert into user_stats (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_profile_created_init_stats on profiles;
create trigger on_profile_created_init_stats
  after insert on profiles
  for each row execute function init_user_stats();


-- ─────────────────────────────────────────────────────────────────────────
-- 14. ALTER profiles — add missing columns if upgrading from Phase 1
-- Safe to re-run (DO NOTHING if column already exists)
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='onboarding_completed'
  ) then
    alter table profiles add column onboarding_completed boolean not null default false;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='trial_started_at'
  ) then
    alter table profiles add column trial_started_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='trial_ends_at'
  ) then
    alter table profiles add column trial_ends_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_progress' and column_name='tasks_state'
  ) then
    alter table user_progress add column tasks_state jsonb default '{}';
  end if;
end;
$$;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 1A Done. Tables: profiles, onboarding_profiles, subscriptions, beta_access,
--   site_settings, user_stats, user_progress, user_sessions, reviews, referrals
-- Triggers: first-user admin, user_stats auto-init
-- Settings seeded: beta_mode, maintenance, trial_days, daily_lesson_limit, ai_access_tier
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 2 ADDITIONS — safe to run against existing Phase 1A database
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 15. ADMIN_LOGS
-- Audit trail for every admin action.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists admin_logs (
  id             uuid    primary key default gen_random_uuid(),
  admin_id       uuid    references auth.users(id) on delete set null,
  admin_email    text,
  action         text    not null,   -- 'grant_premium' | 'revoke_premium' | 'ban_user' | 'grant_beta' | 'revoke_beta' | 'reset_onboarding' | 'feature_review' | 'set_beta_mode' | 'set_tester_limit' | ...
  target_user_id uuid    references auth.users(id) on delete set null,
  target_email   text,
  details        jsonb   default '{}',
  created_at     timestamptz default now()
);

alter table admin_logs enable row level security;

drop policy if exists "admin_logs: admin can read"   on admin_logs;
drop policy if exists "admin_logs: admin can insert" on admin_logs;

create policy "admin_logs: admin can read"
  on admin_logs for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create policy "admin_logs: admin can insert"
  on admin_logs for insert with check (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists admin_logs_admin_id_idx        on admin_logs (admin_id);
create index if not exists admin_logs_target_user_id_idx  on admin_logs (target_user_id);
create index if not exists admin_logs_created_at_idx      on admin_logs (created_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 16. ALTER reviews — add featured column if upgrading
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='reviews' and column_name='featured'
  ) then
    alter table reviews add column featured boolean not null default false;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 17. SEED Phase 2 site_settings (safe — DO NOTHING on conflict)
-- ─────────────────────────────────────────────────────────────────────────
insert into site_settings (key, value) values
  ('hide_paywall',        'false'),
  ('hide_pricing',        'false'),
  ('tester_limit',        '500'),
  ('registrations_open',  'true'),
  ('global_override',     'false')
on conflict (key) do nothing;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 2 Done.
-- New table: admin_logs
-- New columns: reviews.featured
-- New settings: hide_paywall, hide_pricing, tester_limit, registrations_open, global_override
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 3 — REFERRAL ENGINE + AI MEMORY + ENGAGEMENT INTELLIGENCE
-- Safe to run against existing Phase 1A + Phase 2 database
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 18. AI_CONVERSATIONS
-- A conversation = one session / thread with the AI coach.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists ai_conversations (
  id           uuid    primary key default gen_random_uuid(),
  user_id      uuid    not null references auth.users(id) on delete cascade,
  started_at   timestamptz default now(),
  ended_at     timestamptz,
  title        text,                          -- auto-generated summary
  archetype    text,                          -- detected archetype for this session
  message_count integer not null default 0,
  archived     boolean not null default false
);

alter table ai_conversations enable row level security;

drop policy if exists "ai_conv: user can manage own" on ai_conversations;
create policy "ai_conv: user can manage own"
  on ai_conversations for all using ( auth.uid() = user_id );

drop policy if exists "ai_conv: admin can read all" on ai_conversations;
create policy "ai_conv: admin can read all"
  on ai_conversations for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists ai_conversations_user_id_idx on ai_conversations (user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 19. AI_MESSAGES
-- Individual messages within a conversation.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists ai_messages (
  id              uuid    primary key default gen_random_uuid(),
  conversation_id uuid    not null references ai_conversations(id) on delete cascade,
  user_id         uuid    not null references auth.users(id) on delete cascade,
  role            text    not null,   -- 'user' | 'assistant'
  content         text    not null,
  archetype       text,
  created_at      timestamptz default now()
);

alter table ai_messages enable row level security;

drop policy if exists "ai_msg: user can manage own" on ai_messages;
create policy "ai_msg: user can manage own"
  on ai_messages for all using ( auth.uid() = user_id );

drop policy if exists "ai_msg: admin can read all" on ai_messages;
create policy "ai_msg: admin can read all"
  on ai_messages for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists ai_messages_conversation_id_idx on ai_messages (conversation_id);
create index if not exists ai_messages_user_id_idx          on ai_messages (user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 20. AI_MEMORY
-- Persistent emotional memory entries per user.
-- importance: 1 (low) – 10 (critical). Only top entries surfaced to AI prompt.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists ai_memory (
  id          uuid    primary key default gen_random_uuid(),
  user_id     uuid    not null references auth.users(id) on delete cascade,
  category    text    not null,  -- 'trigger' | 'coping' | 'milestone' | 'pattern' | 'goal' | 'fear' | 'note'
  content     text    not null,
  importance  integer not null default 5 check (importance between 1 and 10),
  source      text,              -- 'coach_message' | 'checkin' | 'onboarding' | 'admin'
  created_at  timestamptz default now(),
  updated_at  timestamptz default now()
);

alter table ai_memory enable row level security;

drop policy if exists "ai_mem: user can manage own" on ai_memory;
create policy "ai_mem: user can manage own"
  on ai_memory for all using ( auth.uid() = user_id );

create index if not exists ai_memory_user_id_idx    on ai_memory (user_id);
create index if not exists ai_memory_importance_idx on ai_memory (user_id, importance desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 21. MOOD_LOGS
-- Persistent check-in / mood entries (replaces AppStorage checkinHistory).
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists mood_logs (
  id            uuid    primary key default gen_random_uuid(),
  user_id       uuid    not null references auth.users(id) on delete cascade,
  logged_at     timestamptz default now(),
  log_date      date    not null,   -- YYYY-MM-DD (for dedup per day)
  anxiety_score numeric(4,1),
  mood          text,
  sleep_quality text,
  notes         text,
  created_at    timestamptz default now(),
  unique (user_id, log_date)
);

alter table mood_logs enable row level security;

drop policy if exists "mood_logs: user can manage own" on mood_logs;
create policy "mood_logs: user can manage own"
  on mood_logs for all using ( auth.uid() = user_id );

drop policy if exists "mood_logs: admin can read all" on mood_logs;
create policy "mood_logs: admin can read all"
  on mood_logs for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists mood_logs_user_id_idx  on mood_logs (user_id);
create index if not exists mood_logs_date_idx     on mood_logs (user_id, log_date desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 22. ALTER profiles — add referral_code + active_days for Phase 3
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='referral_code'
  ) then
    alter table profiles add column referral_code text unique default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='referred_by'
  ) then
    alter table profiles add column referred_by text default null;  -- stores referral code that referred this user
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 23. ALTER referrals — add qualification + reward columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='rewarded_at'
  ) then
    alter table referrals add column rewarded_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='reward_days'
  ) then
    alter table referrals add column reward_days integer default 7;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='abuse_flag'
  ) then
    alter table referrals add column abuse_flag boolean not null default false;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='abuse_reason'
  ) then
    alter table referrals add column abuse_reason text default null;
  end if;

  -- qual_ columns: snapshot of qualification progress at reward time
  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='qual_onboarding'
  ) then
    alter table referrals add column qual_onboarding boolean not null default false;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='qual_active_days'
  ) then
    alter table referrals add column qual_active_days integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='qual_lessons'
  ) then
    alter table referrals add column qual_lessons integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='qual_mood_logs'
  ) then
    alter table referrals add column qual_mood_logs integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='referrals' and column_name='qual_ai_messages'
  ) then
    alter table referrals add column qual_ai_messages integer not null default 0;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 24. ALTER beta_access — add reward tracking columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='beta_access' and column_name='beta_expires_at'
  ) then
    alter table beta_access add column beta_expires_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='beta_access' and column_name='referral_count'
  ) then
    alter table beta_access add column referral_count integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='beta_access' and column_name='bonus_days_total'
  ) then
    alter table beta_access add column bonus_days_total integer not null default 0;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 25. ALTER user_stats — add active_days + ai_message_count tracking
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='active_days'
  ) then
    alter table user_stats add column active_days integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='ai_message_count'
  ) then
    alter table user_stats add column ai_message_count integer not null default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='mood_log_count'
  ) then
    alter table user_stats add column mood_log_count integer not null default 0;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 26. GENERATE_REFERRAL_CODE function
-- Auto-generates a unique 8-char code when a profile is created.
-- ─────────────────────────────────────────────────────────────────────────
create or replace function generate_referral_code_for_user()
returns trigger language plpgsql security definer as $$
declare
  code text;
  attempts int := 0;
begin
  loop
    code := upper(substring(md5(new.id::text || random()::text) from 1 for 8));
    begin
      update profiles set referral_code = code where id = new.id;
      exit;
    exception when unique_violation then
      attempts := attempts + 1;
      if attempts > 10 then exit; end if;
    end;
  end loop;
  return new;
end;
$$;

drop trigger if exists on_profile_created_gen_refcode on profiles;
create trigger on_profile_created_gen_refcode
  after insert on profiles
  for each row execute function generate_referral_code_for_user();


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 3 Done.
-- New tables: ai_conversations, ai_messages, ai_memory, mood_logs
-- New columns: profiles.referral_code, profiles.referred_by,
--   referrals.rewarded_at, referrals.reward_days, referrals.abuse_flag,
--   referrals.qual_*, beta_access.beta_expires_at, beta_access.referral_count,
--   beta_access.bonus_days_total, user_stats.active_days,
--   user_stats.ai_message_count, user_stats.mood_log_count
-- Trigger: auto-generate referral_code on profile create
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 4 — ADAPTIVE AI ENGINE + PERSONALIZATION SYSTEM
-- Safe to run against existing Phase 1A / 2 / 3 database.
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 27. AI_PERSONAS
-- Cached personalization snapshot rebuilt after each meaningful interaction.
-- Prevents re-fetching 5 tables on every message.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists ai_personas (
  user_id              uuid primary key references auth.users(id) on delete cascade,
  anxiety_type         text,
  severity_score       numeric(4,1),
  primary_trigger      text,
  coping_style         text,
  goal                 text,
  archetype            text,
  tone_preference      text    default 'warm',    -- 'warm' | 'direct' | 'gentle'
  engagement_level     text    default 'medium',  -- 'low' | 'medium' | 'high'
  risk_score           integer default 0,         -- 0-100 disengagement risk
  mood_trend           text    default 'stable',  -- 'improving' | 'stable' | 'declining'
  avg_anxiety_7d       numeric(4,1),
  lessons_completed    integer default 0,
  ai_message_count     integer default 0,
  top_memory_ids       uuid[]  default '{}',
  recommended_lessons  text[]  default '{}',
  insight_text         text,
  last_rebuilt_at      timestamptz default now(),
  created_at           timestamptz default now()
);

alter table ai_personas enable row level security;

drop policy if exists "ai_personas: user can read own"   on ai_personas;
drop policy if exists "ai_personas: user can update own" on ai_personas;
create policy "ai_personas: user can read own"
  on ai_personas for select using (auth.uid() = user_id);
create policy "ai_personas: user can update own"
  on ai_personas for all using (auth.uid() = user_id);

drop policy if exists "ai_personas: admin read all" on ai_personas;
create policy "ai_personas: admin read all"
  on ai_personas for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists ai_personas_risk_idx        on ai_personas (risk_score desc);
create index if not exists ai_personas_mood_trend_idx  on ai_personas (mood_trend);


-- ─────────────────────────────────────────────────────────────────────────
-- 28. ENGAGEMENT_EVENTS
-- Lightweight engagement telemetry (one row per event).
-- Never stores message content — only metadata.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists engagement_events (
  id         uuid    primary key default gen_random_uuid(),
  user_id    uuid    not null references auth.users(id) on delete cascade,
  event_type text    not null,  -- 'coach_open' | 'lesson_complete' | 'checkin' | 'session_start' | 'recommendation_click'
  screen     text,
  meta       jsonb   default '{}',
  created_at timestamptz default now()
);

alter table engagement_events enable row level security;

drop policy if exists "eng_events: user can insert" on engagement_events;
create policy "eng_events: user can insert"
  on engagement_events for insert with check (auth.uid() = user_id);

drop policy if exists "eng_events: admin read all" on engagement_events;
create policy "eng_events: admin read all"
  on engagement_events for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists eng_events_user_id_idx  on engagement_events (user_id);
create index if not exists eng_events_created_idx  on engagement_events (created_at desc);
create index if not exists eng_events_type_idx     on engagement_events (event_type);


-- ─────────────────────────────────────────────────────────────────────────
-- 29. ALTER user_stats — add Phase 4 engagement columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='last_lesson_at'
  ) then
    alter table user_stats add column last_lesson_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='last_coach_at'
  ) then
    alter table user_stats add column last_coach_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='last_checkin_at'
  ) then
    alter table user_stats add column last_checkin_at timestamptz default null;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 30. ALTER ai_memory — add memory_age_weight + theme_cluster columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='ai_memory' and column_name='theme_cluster'
  ) then
    alter table ai_memory add column theme_cluster text default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='ai_memory' and column_name='recency_boosted'
  ) then
    alter table ai_memory add column recency_boosted boolean default false;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='ai_memory' and column_name='recall_count'
  ) then
    alter table ai_memory add column recall_count integer default 0;
  end if;
end;
$$;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 4 Done.
-- New tables: ai_personas, engagement_events
-- New columns: user_stats.last_lesson_at, user_stats.last_coach_at,
--   user_stats.last_checkin_at, ai_memory.theme_cluster,
--   ai_memory.recency_boosted, ai_memory.recall_count
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 5 — ADVANCED ANALYTICS + INVESTOR METRICS + GROWTH INTELLIGENCE
-- Non-destructive. Safe to run on existing Phase 1A–4 database.
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 31. ANALYTICS_CACHE
-- Server-side aggregated snapshot rebuilt daily (or on-demand).
-- Prevents admin tab from issuing 12 separate queries every load.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists analytics_cache (
  id            text      primary key,              -- 'daily' | 'investor' | 'cohort' | 'lifecycle'
  data          jsonb     not null default '{}',
  built_at      timestamptz default now(),
  build_ms      integer   default 0                 -- build time in ms for perf tracking
);

-- Only admins can read/write the cache
alter table analytics_cache enable row level security;

drop policy if exists "analytics_cache: admin only" on analytics_cache;
create policy "analytics_cache: admin only"
  on analytics_cache for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 32. DAILY_SNAPSHOTS
-- One row per calendar day, capturing platform-wide counters.
-- Used for MAU/DAU/WAU trends, retention curves, cohort analysis.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists daily_snapshots (
  snapshot_date       date      primary key,
  total_signups       integer   default 0,
  new_signups_today   integer   default 0,
  active_users        integer   default 0,          -- users with any activity that day
  onboarding_complete integer   default 0,
  beta_users          integer   default 0,
  paid_users          integer   default 0,
  ai_sessions         integer   default 0,
  mood_logs           integer   default 0,
  lessons_completed   integer   default 0,
  referral_conversions integer  default 0,
  revenue_gbp         numeric(10,2) default 0,
  created_at          timestamptz default now()
);

alter table daily_snapshots enable row level security;

drop policy if exists "daily_snapshots: admin only" on daily_snapshots;
create policy "daily_snapshots: admin only"
  on daily_snapshots for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists daily_snapshots_date_idx on daily_snapshots (snapshot_date desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 33. ALTER profiles — add lifecycle_stage + first_active columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='lifecycle_stage'
  ) then
    alter table profiles add column lifecycle_stage text default 'signup'
      check (lifecycle_stage in ('signup','onboarding','activated','engaged','retained','premium','churn_risk'));
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='first_active_at'
  ) then
    alter table profiles add column first_active_at timestamptz default null;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='signup_cohort'
  ) then
    -- YYYY-MM cohort key e.g. '2026-05'
    alter table profiles add column signup_cohort text default null;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 34. ALTER subscriptions — add cohort column
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='subscriptions' and column_name='conversion_days'
  ) then
    -- Days from signup to paid conversion
    alter table subscriptions add column conversion_days integer default null;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 35. ALTER ai_personas — add lifecycle_score + churn_risk columns (Phase 5)
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='ai_personas' and column_name='lifecycle_stage'
  ) then
    alter table ai_personas add column lifecycle_stage text default 'signup';
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='ai_personas' and column_name='churn_probability'
  ) then
    alter table ai_personas add column churn_probability numeric(5,4) default 0;
  end if;
end;
$$;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 5 Done.
-- New tables: analytics_cache, daily_snapshots
-- New columns: profiles.lifecycle_stage, profiles.first_active_at,
--   profiles.signup_cohort, subscriptions.conversion_days,
--   ai_personas.lifecycle_stage, ai_personas.churn_probability
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 6 — PRODUCTION HARDENING + OPERATIONAL HEALTH
-- Non-destructive. Safe to run on existing Phase 1A–5 database.
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 36. ERROR_TELEMETRY
-- Frontend-reported errors (auth failures, route errors, AI failures).
-- Lightweight: only stores first 3 occurrences of each error signature.
-- Admin-read-only.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists error_telemetry (
  id           uuid        primary key default gen_random_uuid(),
  error_type   text        not null,   -- 'auth' | 'route' | 'ai' | 'db' | 'premium' | 'js'
  message      text        not null,
  user_id      uuid        references auth.users(id) on delete set null,
  screen       text,
  meta         jsonb       default '{}',
  created_at   timestamptz default now()
);

alter table error_telemetry enable row level security;

drop policy if exists "error_telemetry: user can insert" on error_telemetry;
create policy "error_telemetry: user can insert"
  on error_telemetry for insert with check (true);  -- anon insert for js errors

drop policy if exists "error_telemetry: admin read all" on error_telemetry;
create policy "error_telemetry: admin read all"
  on error_telemetry for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists err_telemetry_type_idx on error_telemetry (error_type);
create index if not exists err_telemetry_created_idx on error_telemetry (created_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 37. HEALTH_CHECKS
-- Operational heartbeats and system status markers.
-- Admin-only.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists health_checks (
  check_key    text        primary key,   -- 'auth_ok' | 'ai_ok' | 'db_ok' | 'premium_ok'
  status       text        not null default 'ok',  -- 'ok' | 'warn' | 'error'
  last_ok_at   timestamptz default now(),
  last_error   text        default null,
  check_count  integer     default 0,
  updated_at   timestamptz default now()
);

alter table health_checks enable row level security;

drop policy if exists "health_checks: admin only" on health_checks;
create policy "health_checks: admin only"
  on health_checks for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 38. PERFORMANCE INDEXES — Phase 6 supplements
-- ─────────────────────────────────────────────────────────────────────────

-- Faster mood_logs time-range queries (used by Phase 4/5 analytics)
create index if not exists mood_logs_logged_at_idx
  on mood_logs (logged_at desc);

create index if not exists mood_logs_user_date_idx
  on mood_logs (user_id, log_date desc);

-- Faster AI conversation analytics
create index if not exists ai_convs_user_started_idx
  on ai_conversations (user_id, started_at desc);

-- Faster user_progress analytics
create index if not exists user_progress_user_completed_idx
  on user_progress (user_id, completed, updated_at desc);

-- Faster subscriptions analytics
create index if not exists subs_status_purchased_idx
  on subscriptions (status, purchased_at desc);

-- Faster profiles lifecycle queries (Phase 5)
create index if not exists profiles_lifecycle_idx
  on profiles (lifecycle_stage);

create index if not exists profiles_created_at_idx
  on profiles (created_at desc);

-- Faster engagement events time queries
create index if not exists eng_events_created_type_idx
  on engagement_events (created_at desc, event_type);

-- Faster error telemetry queries
create index if not exists err_telemetry_type_created_idx
  on error_telemetry (error_type, created_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 39. ALTER analytics_cache — add error_count column
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='analytics_cache' and column_name='error_count'
  ) then
    alter table analytics_cache add column error_count integer default 0;
  end if;
end;
$$;


-- ─────────────────────────────────────────────────────────────────────────
-- 40. SEED DEFAULT HEALTH CHECKS
-- ─────────────────────────────────────────────────────────────────────────
insert into health_checks (check_key, status) values
  ('auth_system',    'ok'),
  ('ai_system',      'ok'),
  ('premium_system', 'ok'),
  ('analytics',      'ok'),
  ('referrals',      'ok'),
  ('db_writes',      'ok')
on conflict (check_key) do nothing;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 6 Done.
-- New tables: error_telemetry, health_checks
-- New indexes: 9 performance indexes
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 7 — PWA + RETENTION ENGINE + COMMUNITY ECOSYSTEM
-- Non-destructive. Safe to run on existing Phase 1–6 database.
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 41. COMMUNITY_POSTS
-- Anonymous or pseudonymous recovery wins / motivation shares.
-- Wellness-safe: no followers, no vanity metrics, no toxicity.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists community_posts (
  id           uuid    primary key default gen_random_uuid(),
  user_id      uuid    references auth.users(id) on delete set null,
  display_name text    not null default 'Anonymous',
  post_type    text    not null default 'win',   -- 'win' | 'milestone' | 'story' | 'encouragement'
  body         text    not null,
  reactions    integer not null default 0,       -- aggregate heart/support count (no user-level tracking)
  approved     boolean not null default false,
  featured     boolean not null default false,
  hidden       boolean not null default false,
  created_at   timestamptz default now()
);

alter table community_posts enable row level security;

drop policy if exists "community_posts: public read approved" on community_posts;
create policy "community_posts: public read approved"
  on community_posts for select using (approved = true and hidden = false);

drop policy if exists "community_posts: auth can insert" on community_posts;
create policy "community_posts: auth can insert"
  on community_posts for insert with check (auth.uid() is not null);

drop policy if exists "community_posts: admin all" on community_posts;
create policy "community_posts: admin all"
  on community_posts for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists community_posts_approved_idx
  on community_posts (approved, featured, created_at desc)
  where hidden = false;


-- ─────────────────────────────────────────────────────────────────────────
-- 42. USER_MILESTONES
-- Tracks unlocked milestones per user (lesson, streak, AI, mood, referral).
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists user_milestones (
  id             uuid    primary key default gen_random_uuid(),
  user_id        uuid    not null references auth.users(id) on delete cascade,
  milestone_key  text    not null,   -- e.g. 'streak_7' | 'lessons_5' | 'ai_10' | 'mood_30' | 'ref_1'
  milestone_type text    not null,   -- 'streak' | 'lesson' | 'ai' | 'mood' | 'referral' | 'recovery'
  label          text    not null,   -- human-readable label
  icon           text    default '🏆',
  unlocked_at    timestamptz default now(),
  celebrated     boolean not null default false,  -- has user seen the celebration?
  unique (user_id, milestone_key)
);

alter table user_milestones enable row level security;

drop policy if exists "user_milestones: own" on user_milestones;
create policy "user_milestones: own"
  on user_milestones for all using (auth.uid() = user_id);

drop policy if exists "user_milestones: admin" on user_milestones;
create policy "user_milestones: admin"
  on user_milestones for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists user_milestones_user_idx
  on user_milestones (user_id, unlocked_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 43. NOTIFICATION_PREFS
-- User-controlled notification preferences.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists notification_prefs (
  user_id          uuid    primary key references auth.users(id) on delete cascade,
  checkin_reminders   boolean not null default true,
  lesson_reminders    boolean not null default true,
  streak_reminders    boolean not null default true,
  ai_encouragement    boolean not null default true,
  milestone_alerts    boolean not null default true,
  community_activity  boolean not null default false,
  quiet_hours_start   text    default '22:00',   -- HH:MM local
  quiet_hours_end     text    default '08:00',
  frequency           text    default 'moderate',  -- 'minimal' | 'moderate' | 'full'
  updated_at          timestamptz default now()
);

alter table notification_prefs enable row level security;

drop policy if exists "notification_prefs: own" on notification_prefs;
create policy "notification_prefs: own"
  on notification_prefs for all using (auth.uid() = user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 44. RECOVERY_GOALS
-- User-set recovery goals for accountability system.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists recovery_goals (
  id            uuid    primary key default gen_random_uuid(),
  user_id       uuid    not null references auth.users(id) on delete cascade,
  goal_type     text    not null,   -- 'streak' | 'lesson' | 'mood' | 'ai' | 'custom'
  title         text    not null,
  target_value  integer default null,
  current_value integer default 0,
  completed     boolean not null default false,
  completed_at  timestamptz,
  target_date   date    default null,
  created_at    timestamptz default now(),
  updated_at    timestamptz default now()
);

alter table recovery_goals enable row level security;

drop policy if exists "recovery_goals: own" on recovery_goals;
create policy "recovery_goals: own"
  on recovery_goals for all using (auth.uid() = user_id);

create index if not exists recovery_goals_user_idx
  on recovery_goals (user_id, completed, created_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 45. PUSH_SUBSCRIPTIONS
-- Web Push API subscription objects per user/device.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists push_subscriptions (
  id            uuid    primary key default gen_random_uuid(),
  user_id       uuid    not null references auth.users(id) on delete cascade,
  endpoint      text    not null,
  p256dh        text    not null,   -- subscription.keys.p256dh
  auth_key      text    not null,   -- subscription.keys.auth
  user_agent    text,
  created_at    timestamptz default now(),
  unique (user_id, endpoint)
);

alter table push_subscriptions enable row level security;

drop policy if exists "push_subscriptions: own" on push_subscriptions;
create policy "push_subscriptions: own"
  on push_subscriptions for all using (auth.uid() = user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 46. ALTER user_stats — add milestone tracking columns
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='milestones_unlocked'
  ) then
    alter table user_stats add column milestones_unlocked integer default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='community_posts'
  ) then
    alter table user_stats add column community_posts integer default 0;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_name='user_stats' and column_name='last_milestone_at'
  ) then
    alter table user_stats add column last_milestone_at timestamptz default null;
  end if;
end;
$$;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 7 Done.
-- New tables: community_posts, user_milestones, notification_prefs,
--   recovery_goals, push_subscriptions
-- New columns: user_stats.milestones_unlocked, .community_posts, .last_milestone_at
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 8 — ENTERPRISE EXPANSION + CLINICIAN PORTAL + B2B PLATFORM
-- Non-destructive. Safe to run on existing Phase 1–7 database.
-- ═══════════════════════════════════════════════════════════════════════════


-- ─────────────────────────────────────────────────────────────────────────
-- 47. ALTER profiles — extend role enum + add org fields
-- Adds: organization_admin | clinician | coach | moderator roles
--       org_id link, consent_level, enterprise tier
-- ─────────────────────────────────────────────────────────────────────────
do $$
begin
  -- org_id: which organization this user belongs to
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='org_id'
  ) then
    alter table profiles add column org_id uuid default null;
  end if;

  -- consent_level: what data the user consents to share
  -- 'private' | 'org_aggregate' | 'clinician_view' | 'full'
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='consent_level'
  ) then
    alter table profiles add column consent_level text not null default 'private';
  end if;

  -- enterprise_tier: 'starter' | 'growth' | 'enterprise'
  if not exists (
    select 1 from information_schema.columns
    where table_name='profiles' and column_name='enterprise_tier'
  ) then
    alter table profiles add column enterprise_tier text default null;
  end if;
end;
$$;

create index if not exists profiles_org_id_idx on profiles (org_id) where org_id is not null;
create index if not exists profiles_role_idx on profiles (role);


-- ─────────────────────────────────────────────────────────────────────────
-- 48. ORGANIZATIONS
-- Multi-tenant organization accounts.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists organizations (
  id                uuid    primary key default gen_random_uuid(),
  name              text    not null,
  slug              text    not null unique,     -- URL-safe identifier
  type              text    not null default 'business',  -- 'business' | 'nhs' | 'education' | 'charity'
  size              text    default null,        -- '1-10' | '11-50' | '51-200' | '201-500' | '500+'
  wellness_goals    text[]  default '{}',        -- ['stress_reduction','burnout_prevention',...]
  owner_id          uuid    references auth.users(id) on delete set null,
  plan              text    not null default 'starter',  -- 'starter' | 'growth' | 'enterprise'
  seat_limit        integer not null default 10,
  seats_used        integer not null default 0,
  active            boolean not null default true,
  billing_email     text,
  logo_url          text    default null,
  primary_color     text    default '#D4AF37',
  created_at        timestamptz default now(),
  updated_at        timestamptz default now()
);

alter table organizations enable row level security;

drop policy if exists "organizations: members can read own" on organizations;
create policy "organizations: members can read own"
  on organizations for select using (
    id in (select org_id from profiles where id = auth.uid() and org_id is not null)
    or owner_id = auth.uid()
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

drop policy if exists "organizations: admin all" on organizations;
create policy "organizations: admin all"
  on organizations for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

drop policy if exists "organizations: owner can update" on organizations;
create policy "organizations: owner can update"
  on organizations for update using (owner_id = auth.uid());


-- ─────────────────────────────────────────────────────────────────────────
-- 49. ORG_MEMBERS
-- Users belonging to organizations with roles.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists org_members (
  id          uuid    primary key default gen_random_uuid(),
  org_id      uuid    not null references organizations(id) on delete cascade,
  user_id     uuid    not null references auth.users(id) on delete cascade,
  org_role    text    not null default 'member',  -- 'member' | 'manager' | 'org_admin' | 'clinician' | 'coach'
  program_id  uuid    default null,               -- assigned wellness program
  joined_at   timestamptz default now(),
  active      boolean not null default true,
  unique (org_id, user_id)
);

alter table org_members enable row level security;

drop policy if exists "org_members: own org read" on org_members;
create policy "org_members: own org read"
  on org_members for select using (
    user_id = auth.uid()
    or org_id in (
      select org_id from org_members where user_id = auth.uid() and org_role in ('org_admin','manager','clinician','coach')
    )
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

drop policy if exists "org_members: org_admin can manage" on org_members;
create policy "org_members: org_admin can manage"
  on org_members for all using (
    org_id in (select org_id from org_members where user_id = auth.uid() and org_role = 'org_admin')
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists org_members_org_idx  on org_members (org_id, active);
create index if not exists org_members_user_idx on org_members (user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 50. CLINICIAN_PROFILES
-- Extended profile for clinician / coach accounts.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists clinician_profiles (
  user_id           uuid    primary key references auth.users(id) on delete cascade,
  org_id            uuid    references organizations(id) on delete set null,
  professional_type text    not null default 'coach',  -- 'coach' | 'therapist' | 'counsellor' | 'consultant'
  credentials       text    default null,
  bio               text    default null,
  approved          boolean not null default false,
  approved_by       uuid    references auth.users(id) on delete set null,
  approved_at       timestamptz default null,
  max_clients       integer default 50,
  active_clients    integer default 0,
  created_at        timestamptz default now()
);

alter table clinician_profiles enable row level security;

drop policy if exists "clinician_profiles: own" on clinician_profiles;
create policy "clinician_profiles: own"
  on clinician_profiles for all using (user_id = auth.uid());

drop policy if exists "clinician_profiles: admin all" on clinician_profiles;
create policy "clinician_profiles: admin all"
  on clinician_profiles for all using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );


-- ─────────────────────────────────────────────────────────────────────────
-- 51. WELLNESS_PROGRAMS
-- Reusable wellness pathway templates for orgs / clinicians.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists wellness_programs (
  id              uuid    primary key default gen_random_uuid(),
  org_id          uuid    references organizations(id) on delete cascade,
  created_by      uuid    references auth.users(id) on delete set null,
  name            text    not null,
  description     text    default null,
  program_type    text    not null default 'stress',  -- 'stress' | 'anxiety' | 'burnout' | 'sleep' | 'general'
  duration_weeks  integer default 4,
  lesson_ids      text[]  default '{}',
  checkin_freq    text    default 'daily',   -- 'daily' | 'weekly'
  active          boolean not null default true,
  created_at      timestamptz default now()
);

alter table wellness_programs enable row level security;

drop policy if exists "wellness_programs: org read" on wellness_programs;
create policy "wellness_programs: org read"
  on wellness_programs for select using (
    org_id in (select org_id from profiles where id = auth.uid() and org_id is not null)
    or created_by = auth.uid()
    or org_id is null  -- platform-wide templates
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

drop policy if exists "wellness_programs: clinician create" on wellness_programs;
create policy "wellness_programs: clinician create"
  on wellness_programs for insert with check (
    created_by = auth.uid()
    and exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role in ('admin','clinician','coach','organization_admin')
    )
  );

create index if not exists wellness_programs_org_idx on wellness_programs (org_id, active);


-- ─────────────────────────────────────────────────────────────────────────
-- 52. PROGRAM_ASSIGNMENTS
-- Tracks which user is on which wellness program.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists program_assignments (
  id             uuid    primary key default gen_random_uuid(),
  user_id        uuid    not null references auth.users(id) on delete cascade,
  program_id     uuid    not null references wellness_programs(id) on delete cascade,
  org_id         uuid    references organizations(id) on delete set null,
  assigned_by    uuid    references auth.users(id) on delete set null,
  status         text    not null default 'active',  -- 'active' | 'completed' | 'paused' | 'dropped'
  started_at     timestamptz default now(),
  completed_at   timestamptz default null,
  progress_pct   integer default 0,
  last_activity  timestamptz default null,
  created_at     timestamptz default now(),
  unique (user_id, program_id)
);

alter table program_assignments enable row level security;

drop policy if exists "program_assignments: own" on program_assignments;
create policy "program_assignments: own"
  on program_assignments for select using (
    user_id = auth.uid()
    or assigned_by = auth.uid()
    or org_id in (
      select org_id from org_members where user_id = auth.uid() and org_role in ('org_admin','clinician','coach','manager')
    )
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists prog_assign_user_idx   on program_assignments (user_id, status);
create index if not exists prog_assign_org_idx    on program_assignments (org_id, status);
create index if not exists prog_assign_prog_idx   on program_assignments (program_id, status);


-- ─────────────────────────────────────────────────────────────────────────
-- 53. ORG_INVITES
-- Email invitation workflow for organizations.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists org_invites (
  id            uuid    primary key default gen_random_uuid(),
  org_id        uuid    not null references organizations(id) on delete cascade,
  invited_email text    not null,
  invited_role  text    not null default 'member',
  program_id    uuid    references wellness_programs(id) on delete set null,
  invite_code   text    not null unique default encode(gen_random_bytes(12), 'hex'),
  invited_by    uuid    references auth.users(id) on delete set null,
  status        text    not null default 'pending',  -- 'pending' | 'accepted' | 'expired' | 'cancelled'
  accepted_by   uuid    references auth.users(id) on delete set null,
  expires_at    timestamptz default (now() + interval '7 days'),
  created_at    timestamptz default now()
);

alter table org_invites enable row level security;

drop policy if exists "org_invites: org_admin can manage" on org_invites;
create policy "org_invites: org_admin can manage"
  on org_invites for all using (
    org_id in (
      select org_id from org_members where user_id = auth.uid() and org_role in ('org_admin','manager')
    )
    or invited_by = auth.uid()
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

drop policy if exists "org_invites: anyone can read own" on org_invites;
create policy "org_invites: anyone can read own"
  on org_invites for select using (
    invited_email = (select email from profiles where id = auth.uid())
    or invited_by = auth.uid()
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists org_invites_code_idx  on org_invites (invite_code) where status = 'pending';
create index if not exists org_invites_email_idx on org_invites (invited_email, status);
create index if not exists org_invites_org_idx   on org_invites (org_id, status);


-- ─────────────────────────────────────────────────────────────────────────
-- 54. CONSENT_RECORDS
-- User consent audit trail for GDPR / enterprise compliance.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists consent_records (
  id             uuid    primary key default gen_random_uuid(),
  user_id        uuid    not null references auth.users(id) on delete cascade,
  consent_type   text    not null,  -- 'org_aggregate' | 'clinician_view' | 'wellness_sharing' | 'data_export'
  granted        boolean not null,
  org_id         uuid    references organizations(id) on delete set null,
  clinician_id   uuid    references auth.users(id) on delete set null,
  ip_address     text    default null,
  user_agent     text    default null,
  created_at     timestamptz default now()
);

alter table consent_records enable row level security;

drop policy if exists "consent_records: own" on consent_records;
create policy "consent_records: own"
  on consent_records for all using (user_id = auth.uid());

drop policy if exists "consent_records: admin read" on consent_records;
create policy "consent_records: admin read"
  on consent_records for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists consent_records_user_idx on consent_records (user_id, consent_type);
create index if not exists consent_records_org_idx  on consent_records (org_id, created_at desc) where org_id is not null;


-- ─────────────────────────────────────────────────────────────────────────
-- 55. CLINICIAN_NOTES
-- Private notes by clinicians about assigned users.
-- Clinician-only visibility.
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists clinician_notes (
  id             uuid    primary key default gen_random_uuid(),
  clinician_id   uuid    not null references auth.users(id) on delete cascade,
  user_id        uuid    not null references auth.users(id) on delete cascade,
  org_id         uuid    references organizations(id) on delete set null,
  note_type      text    not null default 'observation',  -- 'observation' | 'goal' | 'intervention' | 'progress'
  content        text    not null,
  private        boolean not null default true,           -- never visible to user by default
  created_at     timestamptz default now(),
  updated_at     timestamptz default now()
);

alter table clinician_notes enable row level security;

drop policy if exists "clinician_notes: clinician only" on clinician_notes;
create policy "clinician_notes: clinician only"
  on clinician_notes for all using (clinician_id = auth.uid());

drop policy if exists "clinician_notes: admin read" on clinician_notes;
create policy "clinician_notes: admin read"
  on clinician_notes for select using (
    exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists clinician_notes_clin_idx on clinician_notes (clinician_id, user_id);


-- ─────────────────────────────────────────────────────────────────────────
-- 56. ENCOURAGEMENT_PROMPTS
-- Clinician-sent personalised encouragement to users.
-- User-visible (approved message types only).
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists encouragement_prompts (
  id             uuid    primary key default gen_random_uuid(),
  from_id        uuid    not null references auth.users(id) on delete cascade,  -- clinician
  to_id          uuid    not null references auth.users(id) on delete cascade,  -- user
  org_id         uuid    references organizations(id) on delete set null,
  message        text    not null,
  prompt_type    text    not null default 'encouragement',  -- 'encouragement' | 'check_in' | 'pathway_note' | 'milestone'
  read           boolean not null default false,
  created_at     timestamptz default now()
);

alter table encouragement_prompts enable row level security;

drop policy if exists "encouragement_prompts: recipient read" on encouragement_prompts;
create policy "encouragement_prompts: recipient read"
  on encouragement_prompts for select using (to_id = auth.uid() or from_id = auth.uid());

drop policy if exists "encouragement_prompts: clinician insert" on encouragement_prompts;
create policy "encouragement_prompts: clinician insert"
  on encouragement_prompts for insert with check (
    from_id = auth.uid()
    and exists (
      select 1 from profiles p
      where p.id = auth.uid() and p.role in ('admin','clinician','coach')
    )
  );

create index if not exists enc_prompts_to_idx   on encouragement_prompts (to_id, read, created_at desc);
create index if not exists enc_prompts_from_idx on encouragement_prompts (from_id, created_at desc);


-- ─────────────────────────────────────────────────────────────────────────
-- 57. ORG_ANALYTICS_CACHE
-- Per-organization analytics cache (mirrors analytics_cache for multi-tenant).
-- ─────────────────────────────────────────────────────────────────────────
create table if not exists org_analytics_cache (
  org_id      uuid    not null references organizations(id) on delete cascade,
  cache_key   text    not null,   -- 'wellness_overview' | 'participation' | 'burnout'
  data        jsonb   not null default '{}',
  built_at    timestamptz default now(),
  unique (org_id, cache_key)
);

alter table org_analytics_cache enable row level security;

drop policy if exists "org_analytics_cache: org_admin read" on org_analytics_cache;
create policy "org_analytics_cache: org_admin read"
  on org_analytics_cache for select using (
    org_id in (
      select org_id from org_members where user_id = auth.uid() and org_role in ('org_admin','manager','clinician','coach')
    )
    or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
  );

create index if not exists org_analytics_cache_org_idx on org_analytics_cache (org_id, cache_key);


-- ─────────────────────────────────────────────────────────────────────────
-- 58. PLATFORM-WIDE WELLNESS PROGRAMS (seeds)
-- Default programs available to all organizations.
-- ─────────────────────────────────────────────────────────────────────────
insert into wellness_programs (org_id, created_by, name, description, program_type, duration_weeks, checkin_freq)
values
  (null, null, 'Anxiety Foundation Programme',      '8-week foundational anxiety regulation using CBT principles.', 'anxiety',  8, 'daily'),
  (null, null, 'Burnout Recovery Programme',         '6-week burnout identification and recovery pathway.',          'burnout',  6, 'daily'),
  (null, null, 'Workplace Stress Reduction',         '4-week evidence-based workplace stress management programme.', 'stress',   4, 'daily'),
  (null, null, 'Executive Resilience Programme',     '6-week high-performance stress regulation for executives.',    'general',  6, 'weekly'),
  (null, null, 'Sleep & Anxiety Restoration',        '4-week sleep-anxiety co-regulation system.',                  'sleep',    4, 'daily')
on conflict do nothing;


-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 8 Done.
-- New tables: organizations, org_members, clinician_profiles, wellness_programs,
--   program_assignments, org_invites, consent_records, clinician_notes,
--   encouragement_prompts, org_analytics_cache
-- New profile columns: org_id, consent_level, enterprise_tier
-- New indexes: 18 enterprise indexes
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 9 — AI ORCHESTRATION + AUTOMATION (recovered)
-- ═══════════════════════════════════════════════════════════════════════════

create table if not exists wellness_journeys (
  id              uuid    primary key default gen_random_uuid(),
  user_id         uuid    not null references auth.users(id) on delete cascade,
  journey_type    text    not null,
  status          text    not null default 'active',
  week            integer not null default 1,
  day_in_week     integer not null default 1,
  mood_at_start   numeric(4,1),
  mood_current    numeric(4,1),
  consistency_pct integer default 0,
  last_activity   timestamptz default now(),
  completed_at    timestamptz default null,
  created_at      timestamptz default now()
);
alter table wellness_journeys enable row level security;
drop policy if exists "wellness_journeys: own" on wellness_journeys;
create policy "wellness_journeys: own" on wellness_journeys for all using (auth.uid() = user_id);
create index if not exists wj_user_idx on wellness_journeys (user_id, status);

create table if not exists journey_checkpoints (
  id              uuid    primary key default gen_random_uuid(),
  journey_id      uuid    not null references wellness_journeys(id) on delete cascade,
  user_id         uuid    not null references auth.users(id) on delete cascade,
  checkpoint_key  text    not null,
  completed       boolean not null default false,
  response_data   jsonb   default '{}',
  completed_at    timestamptz default null,
  created_at      timestamptz default now(),
  unique (journey_id, checkpoint_key)
);
alter table journey_checkpoints enable row level security;
drop policy if exists "journey_checkpoints: own" on journey_checkpoints;
create policy "journey_checkpoints: own" on journey_checkpoints for all using (auth.uid() = user_id);
create index if not exists jc_journey_idx on journey_checkpoints (journey_id, completed);

create table if not exists automation_rules (
  id              uuid    primary key default gen_random_uuid(),
  name            text    not null,
  rule_type       text    not null,
  trigger_event   text    not null,
  condition_json  jsonb   default '{}',
  action_type     text    not null,
  action_payload  jsonb   default '{}',
  active          boolean not null default true,
  priority        integer default 5,
  cooldown_hours  integer default 24,
  created_by      uuid    references auth.users(id) on delete set null,
  fired_count     integer default 0,
  last_fired_at   timestamptz default null,
  created_at      timestamptz default now()
);
alter table automation_rules enable row level security;
drop policy if exists "automation_rules: admin" on automation_rules;
create policy "automation_rules: admin" on automation_rules for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists ar_type_active_idx on automation_rules (rule_type, active, priority);

create table if not exists intervention_log (
  id             uuid    primary key default gen_random_uuid(),
  user_id        uuid    not null references auth.users(id) on delete cascade,
  rule_id        uuid    references automation_rules(id) on delete set null,
  trigger_event  text    not null,
  action_taken   text    not null,
  payload        jsonb   default '{}',
  responded      boolean default null,
  responded_at   timestamptz default null,
  created_at     timestamptz default now()
);
alter table intervention_log enable row level security;
drop policy if exists "intervention_log: own" on intervention_log;
create policy "intervention_log: own" on intervention_log for select using (auth.uid() = user_id);
drop policy if exists "intervention_log: admin" on intervention_log;
create policy "intervention_log: admin" on intervention_log for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists il_user_idx on intervention_log (user_id, created_at desc);
create index if not exists il_rule_idx on intervention_log (rule_id, created_at desc);

create table if not exists personalization_signals (
  id           uuid    primary key default gen_random_uuid(),
  user_id      uuid    not null references auth.users(id) on delete cascade,
  signal_type  text    not null,
  signal_key   text    not null,
  value        numeric(8,3) default 1,
  last_seen    timestamptz default now(),
  count        integer default 1,
  unique (user_id, signal_type, signal_key)
);
alter table personalization_signals enable row level security;
drop policy if exists "personalization_signals: own" on personalization_signals;
create policy "personalization_signals: own" on personalization_signals for all using (auth.uid() = user_id);
create index if not exists ps_user_type_idx on personalization_signals (user_id, signal_type, value desc);

create table if not exists ai_observability (
  id                uuid    primary key default gen_random_uuid(),
  user_id           uuid    not null references auth.users(id) on delete cascade,
  session_id        text    default null,
  message_count     integer default 0,
  avg_response_ms   integer default 0,
  persona_rebuilt   boolean default false,
  memory_used       integer default 0,
  topic_tags        text[]  default '{}',
  engagement_score  integer default 0,
  created_at        timestamptz default now()
);
alter table ai_observability enable row level security;
drop policy if exists "ai_observability: admin" on ai_observability;
create policy "ai_observability: admin" on ai_observability for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
drop policy if exists "ai_observability: own insert" on ai_observability;
create policy "ai_observability: own insert" on ai_observability for insert with check (auth.uid() = user_id);
create index if not exists ao_user_date_idx on ai_observability (user_id, created_at desc);

create table if not exists integration_providers (
  id              uuid    primary key default gen_random_uuid(),
  provider_key    text    not null unique,
  display_name    text    not null,
  category        text    not null,
  description     text    default null,
  icon            text    default '🔗',
  status          text    not null default 'coming_soon',
  active          boolean not null default true,
  created_at      timestamptz default now()
);
alter table integration_providers enable row level security;
drop policy if exists "integration_providers: public read" on integration_providers;
create policy "integration_providers: public read" on integration_providers for select using (active = true);
drop policy if exists "integration_providers: admin" on integration_providers;
create policy "integration_providers: admin" on integration_providers for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

insert into integration_providers (provider_key, display_name, category, description, icon, status)
values
  ('apple_health',    'Apple Health',     'wearable',    'Sync HRV, sleep, and heart rate.',                    '🍎', 'coming_soon'),
  ('google_fit',      'Google Fit',       'wearable',    'Import activity and wellness data.',                  '🏃', 'coming_soon'),
  ('oura_ring',       'Oura Ring',        'wearable',    'HRV, sleep quality, and readiness scores.',           '💍', 'coming_soon'),
  ('garmin',          'Garmin Connect',   'wearable',    'Stress, body battery, and sleep from Garmin.',        '⌚', 'coming_soon'),
  ('google_calendar', 'Google Calendar',  'calendar',    'Schedule wellness check-ins and reminders.',          '📅', 'coming_soon'),
  ('notion',          'Notion',           'journaling',  'Sync reflections to Notion.',                        '📝', 'coming_soon'),
  ('calm',            'Calm',             'meditation',  'Cross-reference meditation with mood patterns.',      '🧘', 'coming_soon'),
  ('headspace',       'Headspace',        'meditation',  'Align mindfulness with AnxietyCore coaching.',       '🌿', 'coming_soon'),
  ('whoop',           'WHOOP',            'wearable',    'Recovery scores and strain data.',                    '🔴', 'coming_soon')
on conflict (provider_key) do nothing;

insert into automation_rules (name, rule_type, trigger_event, action_type, condition_json, action_payload, priority, cooldown_hours)
values
  ('Mood Decline Intervention',  'intervention', 'mood_decline',       'send_prompt', '{"threshold":7}',          '{"message":"Your recent check-ins suggest elevated stress. A breathing exercise may help right now."}', 1, 48),
  ('3-Day Inactivity Re-engage', 'engagement',   'inactivity_3d',      'send_prompt', '{"days_inactive":3}',      '{"message":"Your recovery momentum was building. One small step today keeps the process alive."}',   2, 72),
  ('Streak Loss Recovery',       'streak',       'streak_lost',        'send_prompt', '{"streak_was_gte":3}',     '{"message":"Streaks pause — they do not restart. Your nervous system remembers every session."}',     3, 24),
  ('Burnout Risk Flag',          'intervention', 'burnout_risk',       'flag_risk',   '{"risk_score_gte":70}',    '{"notify_admin":true}',                                                                              1, 168),
  ('AI Coach Inactive 2 Days',   'engagement',   'ai_inactive_2d',     'send_prompt', '{"days_no_ai":2}',         '{"message":"Something has been on your mind. Your AI coach is ready when you are."}',               4, 48),
  ('Onboarding Completion Nudge','onboarding',   'onboarding_stalled', 'send_prompt', '{"stalled_hours":24}',     '{"message":"Your personalised recovery plan is ready — takes 3 minutes to complete."}',             2, 48),
  ('Lesson Abandonment Nudge',   'engagement',   'lesson_abandoned',   'assign_lesson','{"abandoned_mins":5}',    '{"suggest_shorter":true}',                                                                          5, 24)
on conflict do nothing;

do $$
begin
  if not exists (select 1 from information_schema.columns where table_name='ai_memory' and column_name='recall_count') then
    alter table ai_memory add column recall_count integer default 0;
  end if;
  if not exists (select 1 from information_schema.columns where table_name='ai_memory' and column_name='recency_boosted') then
    alter table ai_memory add column recency_boosted boolean default false;
  end if;
  if not exists (select 1 from information_schema.columns where table_name='ai_memory' and column_name='theme_cluster') then
    alter table ai_memory add column theme_cluster text default null;
  end if;
end;
$$;

-- ═══════════════════════════════════════════════════════════════════════════
-- PHASE 10 — GLOBAL SCALE + NATIVE APP FOUNDATIONS + AI INFRASTRUCTURE
-- ═══════════════════════════════════════════════════════════════════════════

-- ── 68. FEATURE_FLAGS ────────────────────────────────────────────────────
create table if not exists feature_flags (
  id              uuid    primary key default gen_random_uuid(),
  flag_key        text    not null unique,
  display_name    text    not null,
  description     text    default null,
  enabled         boolean not null default false,
  rollout_pct     integer not null default 0,        -- 0-100 % of users see this
  target_roles    text[]  default '{}',              -- empty = all roles
  target_plans    text[]  default '{}',              -- empty = all plans
  is_enterprise   boolean not null default false,
  is_beta         boolean not null default false,
  environment     text    not null default 'production', -- 'production'|'staging'|'all'
  created_by      uuid    references auth.users(id) on delete set null,
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);
alter table feature_flags enable row level security;
drop policy if exists "feature_flags: public read active" on feature_flags;
create policy "feature_flags: public read active" on feature_flags for select using (enabled = true);
drop policy if exists "feature_flags: admin all" on feature_flags;
create policy "feature_flags: admin all" on feature_flags for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists ff_key_idx on feature_flags (flag_key, enabled);

insert into feature_flags (flag_key, display_name, description, enabled, rollout_pct, is_beta)
values
  ('wellness_journeys',     'Wellness Journeys',      'Multi-week adaptive recovery journeys.',       true,  100, false),
  ('content_discovery',     'Content Discovery',      'AI-powered search and topic discovery.',       true,  100, false),
  ('recovery_timeline',     'Recovery Timeline',      'Emotional arc and milestone timeline.',        true,  100, false),
  ('ai_orchestration',      'AI Orchestration',       'Context-enriched AI coaching layer.',          true,  100, false),
  ('smart_interventions',   'Smart Interventions',    'Automated re-engagement cards.',               true,  100, false),
  ('enterprise_portal',     'Enterprise Portal',      'Org management and clinician tools.',          true,  100, true),
  ('white_label',           'White Label',            'Custom org branding and themes.',              false,   0, true),
  ('native_app_bridge',     'Native App Bridge',      'Mobile-native data bridge layer.',             false,   0, true),
  ('ai_multi_provider',     'Multi-Model AI',         'Fallback AI provider routing.',                false,   0, true),
  ('ab_testing',            'A/B Experiments',        'Onboarding and conversion experiments.',       false,   0, true),
  ('public_api',            'Public API',             'Partner and integration API access.',          false,   0, true),
  ('localization',          'Localization',           'Multi-language support.',                      false,   0, true)
on conflict (flag_key) do nothing;

-- ── 69. AB_EXPERIMENTS ───────────────────────────────────────────────────
create table if not exists ab_experiments (
  id              uuid    primary key default gen_random_uuid(),
  experiment_key  text    not null unique,
  name            text    not null,
  description     text    default null,
  status          text    not null default 'draft', -- 'draft'|'running'|'paused'|'concluded'
  variants        jsonb   not null default '[{"key":"control","weight":50},{"key":"treatment","weight":50}]',
  target_screen   text    default null,
  metric_primary  text    default null,  -- 'conversion'|'retention'|'engagement'
  start_date      timestamptz default null,
  end_date        timestamptz default null,
  winner_variant  text    default null,
  created_by      uuid    references auth.users(id) on delete set null,
  created_at      timestamptz default now()
);
alter table ab_experiments enable row level security;
drop policy if exists "ab_experiments: admin" on ab_experiments;
create policy "ab_experiments: admin" on ab_experiments for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

-- ── 70. AB_ASSIGNMENTS ───────────────────────────────────────────────────
create table if not exists ab_assignments (
  id              uuid    primary key default gen_random_uuid(),
  experiment_id   uuid    not null references ab_experiments(id) on delete cascade,
  user_id         uuid    not null references auth.users(id) on delete cascade,
  variant_key     text    not null,
  converted       boolean default false,
  converted_at    timestamptz default null,
  created_at      timestamptz default now(),
  unique (experiment_id, user_id)
);
alter table ab_assignments enable row level security;
drop policy if exists "ab_assignments: own" on ab_assignments;
create policy "ab_assignments: own" on ab_assignments for select using (auth.uid() = user_id);
drop policy if exists "ab_assignments: admin" on ab_assignments;
create policy "ab_assignments: admin" on ab_assignments for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists ab_assign_exp_idx on ab_assignments (experiment_id, variant_key);

-- ── 71. LOCALIZATION_KEYS ────────────────────────────────────────────────
create table if not exists localization_keys (
  id          uuid    primary key default gen_random_uuid(),
  key         text    not null,
  locale      text    not null default 'en-GB',
  value       text    not null,
  context     text    default null,  -- 'ui'|'coach'|'email'|'notification'
  updated_at  timestamptz default now(),
  unique (key, locale)
);
alter table localization_keys enable row level security;
drop policy if exists "localization_keys: public read" on localization_keys;
create policy "localization_keys: public read" on localization_keys for select using (true);
drop policy if exists "localization_keys: admin" on localization_keys;
create policy "localization_keys: admin" on localization_keys for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists lk_key_locale_idx on localization_keys (key, locale);

-- Seed base English keys (foundation for future translations)
insert into localization_keys (key, locale, value, context) values
  ('app.tagline',             'en-GB', 'Rewire your anxiety response.',                        'ui'),
  ('onboarding.welcome',      'en-GB', 'Welcome to AnxietyCore',                               'ui'),
  ('dashboard.greeting',      'en-GB', 'Good to have you back',                                'ui'),
  ('coach.thinking',          'en-GB', 'Building your personalised recovery model...',         'ui'),
  ('checkin.prompt',          'en-GB', 'How are you feeling right now?',                       'ui'),
  ('streak.lost',             'en-GB', 'Streaks pause — they do not restart.',                 'coach'),
  ('milestone.unlocked',      'en-GB', 'You''ve reached a new milestone.',                     'ui'),
  ('intervention.mood_high',  'en-GB', 'Your recent check-ins suggest elevated stress.',       'coach'),
  ('intervention.inactive',   'en-GB', 'Your recovery momentum was building.',                 'coach')
on conflict (key, locale) do nothing;

-- ── 72. API_KEYS ─────────────────────────────────────────────────────────
create table if not exists api_keys (
  id              uuid    primary key default gen_random_uuid(),
  org_id          uuid    references organizations(id) on delete cascade,
  user_id         uuid    references auth.users(id) on delete cascade,
  key_prefix      text    not null,                   -- e.g. 'ac_live_'
  key_hash        text    not null unique,             -- SHA-256 of full key
  display_name    text    not null,
  scopes          text[]  default '{"read:wellness"}', -- permission scopes
  last_used_at    timestamptz default null,
  use_count       integer default 0,
  active          boolean not null default true,
  expires_at      timestamptz default null,
  created_at      timestamptz default now()
);
alter table api_keys enable row level security;
drop policy if exists "api_keys: own" on api_keys;
create policy "api_keys: own" on api_keys for all using (
  user_id = auth.uid()
  or (org_id is not null and org_id in (select org_id from org_members where user_id = auth.uid() and org_role = 'org_admin'))
  or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists ak_org_idx on api_keys (org_id, active) where org_id is not null;
create index if not exists ak_hash_idx on api_keys (key_hash) where active = true;

-- ── 73. WHITE_LABEL_CONFIGS ──────────────────────────────────────────────
create table if not exists white_label_configs (
  org_id          uuid    primary key references organizations(id) on delete cascade,
  brand_name      text    not null default 'WellnessCore',
  primary_color   text    not null default '#D4AF37',
  secondary_color text    default '#9d5cff',
  logo_url        text    default null,
  favicon_url     text    default null,
  custom_domain   text    default null,
  email_from_name text    default null,
  hide_powered_by boolean not null default false,
  custom_css      text    default null,    -- max 10KB of custom CSS
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);
alter table white_label_configs enable row level security;
drop policy if exists "white_label_configs: org_admin" on white_label_configs;
create policy "white_label_configs: org_admin" on white_label_configs for all using (
  org_id in (select org_id from org_members where user_id = auth.uid() and org_role = 'org_admin')
  or exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

-- ── 74. AI_PROVIDER_CONFIGS ──────────────────────────────────────────────
create table if not exists ai_provider_configs (
  id              uuid    primary key default gen_random_uuid(),
  provider_key    text    not null unique,  -- 'openai'|'anthropic'|'cohere'|'local'
  display_name    text    not null,
  model_id        text    not null,
  use_case        text    not null default 'coaching', -- 'coaching'|'summarization'|'classification'
  is_primary      boolean not null default false,
  is_fallback     boolean not null default false,
  max_tokens      integer default 1000,
  temperature     numeric(3,2) default 0.72,
  cost_per_1k     numeric(8,5) default 0.002,  -- USD per 1K tokens
  active          boolean not null default true,
  created_at      timestamptz default now()
);
alter table ai_provider_configs enable row level security;
drop policy if exists "ai_provider_configs: admin" on ai_provider_configs;
create policy "ai_provider_configs: admin" on ai_provider_configs for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

insert into ai_provider_configs (provider_key, display_name, model_id, use_case, is_primary, is_fallback, max_tokens, temperature, cost_per_1k)
values
  ('openai_gpt4o',      'OpenAI GPT-4o',        'gpt-4o',              'coaching',        true,  false, 1500, 0.72, 0.005),
  ('openai_gpt4o_mini', 'OpenAI GPT-4o Mini',   'gpt-4o-mini',         'coaching',        false, true,  1000, 0.72, 0.001),
  ('openai_summarize',  'OpenAI Summarization',  'gpt-4o-mini',         'summarization',   false, false,  500, 0.30, 0.001),
  ('anthropic_sonnet',  'Claude Sonnet',         'claude-3-5-sonnet',   'coaching',        false, false, 1500, 0.72, 0.003),
  ('cohere_classify',   'Cohere Classify',       'command-r',           'classification',  false, false,  300, 0.50, 0.001)
on conflict (provider_key) do nothing;

-- ── 75. BILLING_PLANS ────────────────────────────────────────────────────
create table if not exists billing_plans (
  id              uuid    primary key default gen_random_uuid(),
  plan_key        text    not null unique,
  display_name    text    not null,
  plan_type       text    not null default 'individual', -- 'individual'|'org'|'clinician'
  price_gbp       numeric(10,2) not null,
  billing_cycle   text    not null default 'one_time',  -- 'one_time'|'monthly'|'annual'
  seat_limit      integer default 1,
  feature_flags   text[]  default '{}',
  active          boolean not null default true,
  created_at      timestamptz default now()
);
alter table billing_plans enable row level security;
drop policy if exists "billing_plans: public read" on billing_plans;
create policy "billing_plans: public read" on billing_plans for select using (active = true);
drop policy if exists "billing_plans: admin" on billing_plans;
create policy "billing_plans: admin" on billing_plans for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

insert into billing_plans (plan_key, display_name, plan_type, price_gbp, billing_cycle, seat_limit, feature_flags)
values
  ('core_one_time',       'Core',             'individual',  297.97, 'one_time',  1, '{"wellness_journeys","content_discovery","recovery_timeline"}'),
  ('executive_one_time',  'Executive',        'individual',  497.97, 'one_time',  1, '{"wellness_journeys","content_discovery","recovery_timeline","ai_orchestration"}'),
  ('elite_one_time',      'Elite',            'individual',  997.97, 'one_time',  1, '{"wellness_journeys","content_discovery","recovery_timeline","ai_orchestration","enterprise_portal"}'),
  ('org_starter',         'Org Starter',      'org',          99.00, 'monthly',  10, '{"enterprise_portal"}'),
  ('org_growth',          'Org Growth',       'org',         299.00, 'monthly',  50, '{"enterprise_portal","white_label"}'),
  ('org_enterprise',      'Org Enterprise',   'org',         999.00, 'monthly', 500, '{"enterprise_portal","white_label","public_api"}'),
  ('clinician_monthly',   'Clinician Plan',   'clinician',    49.00, 'monthly',   1, '{"enterprise_portal"}')
on conflict (plan_key) do nothing;

-- ── 76. SESSION_DEVICES ──────────────────────────────────────────────────
create table if not exists session_devices (
  id              uuid    primary key default gen_random_uuid(),
  user_id         uuid    not null references auth.users(id) on delete cascade,
  session_token   text    not null,
  device_type     text    default 'web',   -- 'web'|'ios'|'android'|'pwa'
  device_name     text    default null,
  user_agent      text    default null,
  ip_address      text    default null,
  last_seen       timestamptz default now(),
  is_suspicious   boolean not null default false,
  created_at      timestamptz default now()
);
alter table session_devices enable row level security;
drop policy if exists "session_devices: own" on session_devices;
create policy "session_devices: own" on session_devices for select using (auth.uid() = user_id);
drop policy if exists "session_devices: admin" on session_devices;
create policy "session_devices: admin" on session_devices for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);
create index if not exists sd_user_idx on session_devices (user_id, last_seen desc);

-- ── 77. PLATFORM_CONFIG ──────────────────────────────────────────────────
-- Extends site_settings with typed platform configuration
create table if not exists platform_config (
  config_key      text    primary key,
  config_value    jsonb   not null default '{}',
  config_type     text    not null default 'general', -- 'general'|'ai'|'billing'|'security'|'localization'
  description     text    default null,
  is_public       boolean not null default false,  -- can be read by authenticated users
  updated_by      uuid    references auth.users(id) on delete set null,
  updated_at      timestamptz default now()
);
alter table platform_config enable row level security;
drop policy if exists "platform_config: public read" on platform_config;
create policy "platform_config: public read" on platform_config for select using (is_public = true);
drop policy if exists "platform_config: admin" on platform_config;
create policy "platform_config: admin" on platform_config for all using (
  exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'admin')
);

insert into platform_config (config_key, config_value, config_type, description, is_public)
values
  ('ai.primary_provider',      '"openai_gpt4o"',       'ai',         'Primary AI model for coaching',          false),
  ('ai.fallback_provider',     '"openai_gpt4o_mini"',  'ai',         'Fallback AI model',                      false),
  ('ai.max_memory_items',      '12',                   'ai',         'Max memory items per context',           false),
  ('ai.context_ttl_mins',      '30',                   'ai',         'Persona cache TTL in minutes',           false),
  ('platform.default_locale',  '"en-GB"',              'localization','Default platform locale',               true),
  ('platform.supported_locales','["en-GB","en-US"]',   'localization','Supported locale list',                 true),
  ('platform.maintenance_mode', 'false',               'general',    'Maintenance mode flag',                  true),
  ('platform.max_users',        '0',                   'general',    'User cap (0 = unlimited)',                false),
  ('billing.trial_days',        '7',                   'billing',    'Free trial duration in days',            false),
  ('billing.currency',          '"GBP"',               'billing',    'Default currency',                       true),
  ('security.max_sessions',     '5',                   'security',   'Max concurrent sessions per user',       false),
  ('security.suspicious_threshold','3',                'security',   'Failed login attempts before flagging',  false)
on conflict (config_key) do nothing;

-- ═══════════════════════════════════════════════════════════════════════════
-- Phase 9 + 10 Done.
-- Phase 9: wellness_journeys, journey_checkpoints, automation_rules,
--   intervention_log, personalization_signals, ai_observability,
--   integration_providers + seeds
-- Phase 10: feature_flags, ab_experiments, ab_assignments, localization_keys,
--   api_keys, white_label_configs, ai_provider_configs, billing_plans,
--   session_devices, platform_config + seeds
-- ALTER: ai_memory + 3 columns
-- ═══════════════════════════════════════════════════════════════════════════
