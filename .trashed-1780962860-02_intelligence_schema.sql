-- ============================================================
-- AnxietyCore Intelligence Engine — Supabase Schema
-- Run in Supabase SQL Editor AFTER master_setup.sql
-- All tables use RLS. All FKs reference profiles(id).
-- ============================================================

-- ── user_memory ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_memory (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  memory_type     TEXT NOT NULL,         -- 'trigger','coping','preference','pattern','progress'
  memory_key      TEXT NOT NULL,
  memory_value    TEXT NOT NULL,
  emotional_weight NUMERIC(4,2) DEFAULT 5 CHECK (emotional_weight BETWEEN 0 AND 10),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (user_id, memory_type, memory_key)
);
CREATE INDEX IF NOT EXISTS idx_user_memory_user ON user_memory(user_id);
CREATE INDEX IF NOT EXISTS idx_user_memory_type ON user_memory(memory_type);

-- ── behavior_patterns ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS behavior_patterns (
  id                        UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id                   UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  detected_pattern          TEXT NOT NULL,
  frequency_score           INTEGER NOT NULL DEFAULT 1,
  severity_score            NUMERIC(4,2) DEFAULT 5,
  intervention_success_rate NUMERIC(4,2) DEFAULT 0,
  last_detected_at          TIMESTAMPTZ DEFAULT NOW(),
  created_at                TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (user_id, detected_pattern)
);
CREATE INDEX IF NOT EXISTS idx_behavior_patterns_user    ON behavior_patterns(user_id);
CREATE INDEX IF NOT EXISTS idx_behavior_patterns_pattern ON behavior_patterns(detected_pattern);

-- ── emotional_states ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS emotional_states (
  id                UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id           UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  anxiety_score     NUMERIC(4,2) NOT NULL DEFAULT 5 CHECK (anxiety_score BETWEEN 0 AND 10),
  stress_score      NUMERIC(4,2) DEFAULT 5 CHECK (stress_score BETWEEN 0 AND 10),
  confidence_score  NUMERIC(4,2) DEFAULT 5 CHECK (confidence_score BETWEEN 0 AND 10),
  emotional_label   TEXT,
  detected_triggers JSONB DEFAULT '[]',
  risk_level        TEXT DEFAULT 'low',
  created_at        TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_emotional_states_user ON emotional_states(user_id);
CREATE INDEX IF NOT EXISTS idx_emotional_states_ts   ON emotional_states(created_at DESC);

-- ── coaching_sessions ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS coaching_sessions (
  id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id             UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  session_type        TEXT NOT NULL DEFAULT 'chat',
  emotional_context   JSONB DEFAULT '{}',
  ai_response         TEXT,
  intervention_used   TEXT,
  persona_used        TEXT,
  effectiveness_score INTEGER CHECK (effectiveness_score BETWEEN 1 AND 5),
  severity_at_start   NUMERIC(4,2),
  created_at          TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_coaching_sessions_user ON coaching_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_coaching_sessions_ts   ON coaching_sessions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_coaching_sessions_int  ON coaching_sessions(intervention_used);

-- ── coping_effectiveness ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS coping_effectiveness (
  id                 UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id            UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  coping_method      TEXT NOT NULL,
  effectiveness_rating NUMERIC(4,2) DEFAULT 0,
  usage_count        INTEGER NOT NULL DEFAULT 1,
  last_used_at       TIMESTAMPTZ DEFAULT NOW(),
  created_at         TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (user_id, coping_method)
);
CREATE INDEX IF NOT EXISTS idx_coping_user   ON coping_effectiveness(user_id);
CREATE INDEX IF NOT EXISTS idx_coping_method ON coping_effectiveness(coping_method);

-- ── semantic_trigger_map ──────────────────────────────────────
-- Populated with seed data below. Admin-editable.
CREATE TABLE IF NOT EXISTS semantic_trigger_map (
  id                       UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  keyword                  TEXT NOT NULL UNIQUE,
  category                 TEXT NOT NULL,
  severity_weight          NUMERIC(4,2) NOT NULL DEFAULT 5,
  emotional_weight         NUMERIC(4,2) NOT NULL DEFAULT 5,
  recommended_intervention TEXT,
  created_at               TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_stm_keyword  ON semantic_trigger_map(keyword);
CREATE INDEX IF NOT EXISTS idx_stm_category ON semantic_trigger_map(category);

-- ── adaptive_learning ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS adaptive_learning (
  user_id                 UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
  preferred_response_style TEXT DEFAULT 'balanced',
  preferred_coaching_tone  TEXT DEFAULT 'supportive',
  preferred_persona        TEXT DEFAULT 'cbt_coach',
  engagement_score         NUMERIC(5,2) DEFAULT 0,
  progress_score           NUMERIC(5,2) DEFAULT 0,
  retention_score          NUMERIC(5,2) DEFAULT 0,
  total_sessions           INTEGER NOT NULL DEFAULT 0,
  avg_effectiveness        NUMERIC(4,2) DEFAULT 0,
  updated_at               TIMESTAMPTZ DEFAULT NOW()
);

-- ── ai_decision_logs ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS ai_decision_logs (
  id                   UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id              UUID REFERENCES profiles(id) ON DELETE SET NULL,
  detected_emotion     TEXT,
  severity_level       NUMERIC(4,2),
  risk_level           TEXT,
  selected_strategy    TEXT,
  selected_intervention TEXT,
  persona_used         TEXT,
  confidence_score     NUMERIC(4,2),
  created_at           TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_ai_decision_user ON ai_decision_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_decision_ts   ON ai_decision_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_ai_decision_risk ON ai_decision_logs(risk_level);

-- ============================================================
-- RLS
-- ============================================================
ALTER TABLE user_memory         ENABLE ROW LEVEL SECURITY;
ALTER TABLE behavior_patterns   ENABLE ROW LEVEL SECURITY;
ALTER TABLE emotional_states    ENABLE ROW LEVEL SECURITY;
ALTER TABLE coaching_sessions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE coping_effectiveness ENABLE ROW LEVEL SECURITY;
ALTER TABLE semantic_trigger_map ENABLE ROW LEVEL SECURITY;
ALTER TABLE adaptive_learning   ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_decision_logs    ENABLE ROW LEVEL SECURITY;

-- User-scoped tables
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'user_memory','behavior_patterns','emotional_states',
    'coaching_sessions','coping_effectiveness','adaptive_learning',
    'ai_decision_logs'
  ] LOOP
    EXECUTE format('
      CREATE POLICY %1$I_own   ON %1$I FOR ALL USING (auth.uid() = user_id);
      CREATE POLICY %1$I_admin ON %1$I FOR ALL USING (
        EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = ''admin'')
      );
    ', t);
  END LOOP;
END;
$$;

-- semantic_trigger_map: public read, admin write
CREATE POLICY stm_public_read ON semantic_trigger_map FOR SELECT TO authenticated USING (TRUE);
CREATE POLICY stm_admin_write ON semantic_trigger_map FOR ALL
  USING (EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin'));

-- ============================================================
-- TRIGGERS
-- ============================================================
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'user_memory','adaptive_learning'
  ] LOOP
    EXECUTE format('
      DROP TRIGGER IF EXISTS trg_updated_at_%1$s ON %1$s;
      CREATE TRIGGER trg_updated_at_%1$s
        BEFORE UPDATE ON %1$s
        FOR EACH ROW EXECUTE FUNCTION set_updated_at();
    ', t);
  END LOOP;
END;
$$;

-- ============================================================
-- SEED: semantic_trigger_map (core keywords)
-- ============================================================
INSERT INTO semantic_trigger_map (keyword, category, severity_weight, emotional_weight, recommended_intervention)
VALUES
  ('panic',          'panic',       9, 9, 'grounding_54321'),
  ('anxious',        'anxiety',     6, 7, 'cbt_worry_schedule'),
  ('overwhelmed',    'overwhelm',   7, 7, 'priority_triage'),
  ('hopeless',       'hopeless',    8, 9, 'cbt_thought_reframe'),
  ('exhausted',      'burnout',     6, 7, 'recovery_protocol'),
  ('numb',           'dissociation',7, 8, 'grounding_54321'),
  ('spiraling',      'cognitive',   7, 7, 'thought_defusion'),
  ('overthinking',   'cognitive',   6, 6, 'thought_defusion'),
  ('trapped',        'hopeless',    8, 8, 'acceptance_act'),
  ('burnout',        'burnout',     7, 7, 'recovery_protocol'),
  ('cant sleep',     'sleep',       5, 6, 'sleep_hygiene'),
  ('insomnia',       'sleep',       6, 6, 'sleep_hygiene'),
  ('stressed',       'stress',      5, 5, 'stress_inoculation'),
  ('scared',         'anxiety',     6, 7, 'grounding_54321'),
  ('racing thoughts','cognitive',   7, 7, 'thought_defusion'),
  ('unsafe',         'crisis',     10,10, 'crisis_protocol'),
  ('give up',        'hopeless',    7, 8, 'motivational_boost'),
  ('wired',          'burnout',     5, 5, 'evening_deactivation'),
  ('better',         'progress',    1, 2, 'progress_reinforce'),
  ('improving',      'progress',    1, 2, 'progress_reinforce')
ON CONFLICT (keyword) DO NOTHING;

-- ============================================================
NOTIFY pgrst, 'reload schema';
-- ============================================================
