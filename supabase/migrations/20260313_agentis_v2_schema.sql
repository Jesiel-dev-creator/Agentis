-- =============================================================================
-- Agentis V2 Schema Migration
-- Date: 2026-03-13
-- Description: Extends existing schema with agent mesh, credit system,
--              multi-layer memory, multi-channel deployment, and webhooks.
-- IMPORTANT: This migration does NOT drop any existing tables.
-- =============================================================================
-- Rollback: To revert, drop new tables in reverse order, then drop added columns.
--   DROP TABLE IF EXISTS webhook_configs CASCADE;
--   DROP TABLE IF EXISTS channel_configs CASCADE;
--   DROP TABLE IF EXISTS credit_transactions CASCADE;
--   DROP TABLE IF EXISTS org_memory CASCADE;
--   DROP TABLE IF EXISTS agent_learnings CASCADE;
--   DROP TABLE IF EXISTS user_memories CASCADE;
--   DROP TABLE IF EXISTS tasks CASCADE;
--   Then ALTER TABLE agents/organizations DROP COLUMN for each added column.
-- =============================================================================

-- Enable pgvector for embedding storage (Layer 3 memory)
CREATE EXTENSION IF NOT EXISTS vector;

-- =============================================================================
-- MODIFY: organizations — add credit system and BYOK columns
-- =============================================================================

ALTER TABLE organizations
  ADD COLUMN IF NOT EXISTS plan TEXT NOT NULL DEFAULT 'free'
    CHECK (plan IN ('free', 'pro', 'business', 'enterprise')),
  ADD COLUMN IF NOT EXISTS credits_total INT NOT NULL DEFAULT 500,
  ADD COLUMN IF NOT EXISTS credits_used INT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS credits_reset_at TIMESTAMPTZ
    DEFAULT (date_trunc('month', now()) + interval '1 month'),
  ADD COLUMN IF NOT EXISTS byok_anthropic_key TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS byok_openai_key TEXT DEFAULT NULL;

COMMENT ON COLUMN organizations.byok_anthropic_key IS 'Encrypted at app level — BYOK Anthropic API key';
COMMENT ON COLUMN organizations.byok_openai_key IS 'Encrypted at app level — BYOK OpenAI API key';

-- =============================================================================
-- MODIFY: agents — add archetype, autonomy, credits, scheduling, mesh
-- =============================================================================

ALTER TABLE agents
  ADD COLUMN IF NOT EXISTS archetype TEXT NOT NULL DEFAULT 'responder'
    CHECK (archetype IN ('operator', 'watcher', 'creator', 'researcher', 'coordinator', 'responder')),
  ADD COLUMN IF NOT EXISTS autonomy_level INT NOT NULL DEFAULT 2
    CHECK (autonomy_level IN (1, 2, 3)),
  ADD COLUMN IF NOT EXISTS token_budget INT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS credits_used_this_cycle INT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS cycle_reset_at TIMESTAMPTZ
    DEFAULT (date_trunc('month', now()) + interval '1 month'),
  ADD COLUMN IF NOT EXISTS schedule JSONB DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS mesh_connections UUID[] DEFAULT '{}';

COMMENT ON COLUMN agents.autonomy_level IS '1=full auto, 2=semi (approval for risky), 3=manual';
COMMENT ON COLUMN agents.token_budget IS 'NULL = unlimited within org plan';
COMMENT ON COLUMN agents.schedule IS 'Cron config for proactive agents (watchers, etc.)';
COMMENT ON COLUMN agents.mesh_connections IS 'Agent IDs this agent is allowed to call in the mesh';

-- =============================================================================
-- CREATE: tasks — agent mesh task bus
-- =============================================================================

CREATE TABLE IF NOT EXISTS tasks (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id       UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  creator_agent_id UUID REFERENCES agents(id) ON DELETE SET NULL,
  assignee_agent_id UUID REFERENCES agents(id) ON DELETE SET NULL,
  parent_task_id   UUID REFERENCES tasks(id) ON DELETE CASCADE,
  goal             TEXT NOT NULL,
  inputs           JSONB DEFAULT '{}',
  result           JSONB DEFAULT NULL,
  status           TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'assigned', 'running', 'waiting_approval', 'completed', 'failed', 'cancelled')),
  priority         INT NOT NULL DEFAULT 5 CHECK (priority BETWEEN 1 AND 10),
  credits_budget   INT DEFAULT NULL,
  credits_used     INT NOT NULL DEFAULT 0,
  error_message    TEXT DEFAULT NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  started_at       TIMESTAMPTZ DEFAULT NULL,
  completed_at     TIMESTAMPTZ DEFAULT NULL,
  deadline_at      TIMESTAMPTZ DEFAULT NULL
);

COMMENT ON TABLE tasks IS 'Agent mesh task bus — agents create, assign, and complete tasks';

-- Indexes: tasks
CREATE INDEX IF NOT EXISTS idx_tasks_project_status
  ON tasks (project_id, status);
CREATE INDEX IF NOT EXISTS idx_tasks_assignee_status
  ON tasks (assignee_agent_id, status);
CREATE INDEX IF NOT EXISTS idx_tasks_parent
  ON tasks (parent_task_id);

-- =============================================================================
-- CREATE: user_memories — Layer 3, per end-user memory
-- =============================================================================

CREATE TABLE IF NOT EXISTS user_memories (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id            UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  project_id          UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  external_user_id    TEXT NOT NULL,
  facts               JSONB NOT NULL DEFAULT '[]',
  summary             TEXT DEFAULT NULL,
  embedding           vector(1536) DEFAULT NULL,
  interaction_count   INT NOT NULL DEFAULT 0,
  last_interaction_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  source_conversations UUID[] DEFAULT '{}',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at          TIMESTAMPTZ DEFAULT NULL,
  UNIQUE (agent_id, external_user_id)
);

COMMENT ON TABLE user_memories IS 'Layer 3 memory — per end-user facts, summaries, and embeddings';
COMMENT ON COLUMN user_memories.deleted_at IS 'Soft delete for RGPD compliance';

-- Indexes: user_memories
CREATE INDEX IF NOT EXISTS idx_user_memories_agent_user
  ON user_memories (agent_id, external_user_id);
CREATE INDEX IF NOT EXISTS idx_user_memories_project
  ON user_memories (project_id);
CREATE INDEX IF NOT EXISTS idx_user_memories_embedding
  ON user_memories USING ivfflat (embedding vector_cosine_ops);

-- =============================================================================
-- CREATE: agent_learnings — Layer 4, agent meta-learning
-- =============================================================================

CREATE TABLE IF NOT EXISTS agent_learnings (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id        UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  pattern         TEXT NOT NULL,
  evidence        JSONB NOT NULL DEFAULT '[]',
  confidence      FLOAT NOT NULL DEFAULT 0.5
    CHECK (confidence BETWEEN 0 AND 1),
  approved        BOOLEAN NOT NULL DEFAULT false,
  applied_count   INT NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_applied_at TIMESTAMPTZ DEFAULT NULL
);

COMMENT ON TABLE agent_learnings IS 'Layer 4 memory — agent meta-learning patterns and prompt improvements';

-- Indexes: agent_learnings
CREATE INDEX IF NOT EXISTS idx_agent_learnings_agent_approved
  ON agent_learnings (agent_id, approved);

-- =============================================================================
-- CREATE: org_memory — Layer 5, organization-wide memory
-- =============================================================================

CREATE TABLE IF NOT EXISTS org_memory (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id     UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  category   TEXT NOT NULL
    CHECK (category IN ('brand_voice', 'compliance', 'terminology', 'escalation', 'general')),
  title      TEXT NOT NULL,
  content    TEXT NOT NULL,
  priority   INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE org_memory IS 'Layer 5 memory — org-wide brand voice, compliance rules, terminology';

-- =============================================================================
-- CREATE: credit_transactions — usage tracking
-- =============================================================================

CREATE TABLE IF NOT EXISTS credit_transactions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id      UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  agent_id    UUID REFERENCES agents(id) ON DELETE SET NULL,
  task_id     UUID REFERENCES tasks(id) ON DELETE SET NULL,
  credits     INT NOT NULL,
  model_tier  TEXT NOT NULL
    CHECK (model_tier IN ('tier1', 'tier2', 'tier3', 'media', 'voice')),
  model_name  TEXT NOT NULL,
  description TEXT DEFAULT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE credit_transactions IS 'Credit usage ledger — every LLM call or media generation is logged';

-- Indexes: credit_transactions
CREATE INDEX IF NOT EXISTS idx_credit_tx_org_created
  ON credit_transactions (org_id, created_at);
CREATE INDEX IF NOT EXISTS idx_credit_tx_agent_created
  ON credit_transactions (agent_id, created_at);

-- =============================================================================
-- CREATE: channel_configs — multi-channel deployment
-- =============================================================================

CREATE TABLE IF NOT EXISTS channel_configs (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id     UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  channel_type TEXT NOT NULL
    CHECK (channel_type IN ('web_widget', 'telegram', 'whatsapp', 'slack', 'discord', 'email', 'sms', 'teams', 'voice', 'api')),
  credentials  JSONB NOT NULL DEFAULT '{}',
  is_active    BOOLEAN NOT NULL DEFAULT true,
  config       JSONB DEFAULT '{}',
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (agent_id, channel_type)
);

COMMENT ON TABLE channel_configs IS 'Per-agent channel deployment configs — credentials encrypted at app level';

-- Indexes: channel_configs
CREATE INDEX IF NOT EXISTS idx_channel_configs_agent
  ON channel_configs (agent_id);

-- =============================================================================
-- CREATE: webhook_configs — inbound/outbound webhooks
-- =============================================================================

CREATE TABLE IF NOT EXISTS webhook_configs (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  direction  TEXT NOT NULL CHECK (direction IN ('inbound', 'outbound')),
  event_type TEXT NOT NULL,
  url        TEXT NOT NULL,
  secret     TEXT DEFAULT NULL,
  is_active  BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE webhook_configs IS 'Inbound/outbound webhook configurations per project';

-- =============================================================================
-- TRIGGERS
-- =============================================================================

-- Trigger: auto-update organizations.credits_used on credit_transactions INSERT
CREATE OR REPLACE FUNCTION fn_update_org_credits_used()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE organizations
    SET credits_used = credits_used + NEW.credits
  WHERE id = NEW.org_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_credit_tx_update_org ON credit_transactions;
CREATE TRIGGER trg_credit_tx_update_org
  AFTER INSERT ON credit_transactions
  FOR EACH ROW
  EXECUTE FUNCTION fn_update_org_credits_used();

-- Trigger: auto-update tasks.started_at / completed_at on status change
CREATE OR REPLACE FUNCTION fn_tasks_status_timestamps()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'running' AND (OLD.status IS DISTINCT FROM 'running') THEN
    NEW.started_at = now();
  END IF;
  IF NEW.status IN ('completed', 'failed') AND OLD.status NOT IN ('completed', 'failed') THEN
    NEW.completed_at = now();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_tasks_status_timestamps ON tasks;
CREATE TRIGGER trg_tasks_status_timestamps
  BEFORE UPDATE ON tasks
  FOR EACH ROW
  EXECUTE FUNCTION fn_tasks_status_timestamps();

-- =============================================================================
-- ROW-LEVEL SECURITY (RLS)
-- =============================================================================

-- Enable RLS on all new tables
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_memories ENABLE ROW LEVEL SECURITY;
ALTER TABLE agent_learnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE org_memory ENABLE ROW LEVEL SECURITY;
ALTER TABLE credit_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE channel_configs ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_configs ENABLE ROW LEVEL SECURITY;

-- ----- Helper: get org IDs the current user belongs to -----
-- Reuse if it already exists; otherwise create.
CREATE OR REPLACE FUNCTION auth_user_org_ids()
RETURNS SETOF UUID AS $$
  SELECT org_id FROM org_members WHERE user_id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- ----- tasks -----
-- Org scope via project → org chain
CREATE POLICY tasks_select ON tasks FOR SELECT TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY tasks_insert ON tasks FOR INSERT TO authenticated
  WITH CHECK (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY tasks_update ON tasks FOR UPDATE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY tasks_delete ON tasks FOR DELETE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );

-- Service role bypass
CREATE POLICY tasks_service ON tasks FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- user_memories -----
CREATE POLICY user_memories_select ON user_memories FOR SELECT TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY user_memories_insert ON user_memories FOR INSERT TO authenticated
  WITH CHECK (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY user_memories_update ON user_memories FOR UPDATE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY user_memories_delete ON user_memories FOR DELETE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY user_memories_service ON user_memories FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- agent_learnings -----
-- Scope via agent → project → org
CREATE POLICY agent_learnings_select ON agent_learnings FOR SELECT TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY agent_learnings_insert ON agent_learnings FOR INSERT TO authenticated
  WITH CHECK (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY agent_learnings_update ON agent_learnings FOR UPDATE TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY agent_learnings_delete ON agent_learnings FOR DELETE TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY agent_learnings_service ON agent_learnings FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- org_memory -----
-- Direct org_id scope
CREATE POLICY org_memory_select ON org_memory FOR SELECT TO authenticated
  USING (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY org_memory_insert ON org_memory FOR INSERT TO authenticated
  WITH CHECK (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY org_memory_update ON org_memory FOR UPDATE TO authenticated
  USING (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY org_memory_delete ON org_memory FOR DELETE TO authenticated
  USING (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY org_memory_service ON org_memory FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- credit_transactions -----
-- Direct org_id scope (read-only for authenticated; inserts via service role)
CREATE POLICY credit_tx_select ON credit_transactions FOR SELECT TO authenticated
  USING (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY credit_tx_insert ON credit_transactions FOR INSERT TO authenticated
  WITH CHECK (org_id IN (SELECT auth_user_org_ids()));
CREATE POLICY credit_tx_service ON credit_transactions FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- channel_configs -----
-- Scope via agent → project → org
CREATE POLICY channel_configs_select ON channel_configs FOR SELECT TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY channel_configs_insert ON channel_configs FOR INSERT TO authenticated
  WITH CHECK (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY channel_configs_update ON channel_configs FOR UPDATE TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY channel_configs_delete ON channel_configs FOR DELETE TO authenticated
  USING (
    agent_id IN (
      SELECT a.id FROM agents a
        JOIN projects p ON a.project_id = p.id
      WHERE p.org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY channel_configs_service ON channel_configs FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ----- webhook_configs -----
-- Scope via project → org
CREATE POLICY webhook_configs_select ON webhook_configs FOR SELECT TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY webhook_configs_insert ON webhook_configs FOR INSERT TO authenticated
  WITH CHECK (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY webhook_configs_update ON webhook_configs FOR UPDATE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY webhook_configs_delete ON webhook_configs FOR DELETE TO authenticated
  USING (
    project_id IN (
      SELECT id FROM projects WHERE org_id IN (SELECT auth_user_org_ids())
    )
  );
CREATE POLICY webhook_configs_service ON webhook_configs FOR ALL TO service_role USING (true) WITH CHECK (true);

-- =============================================================================
-- Done. All new tables, columns, indexes, triggers, and RLS policies applied.
-- =============================================================================
