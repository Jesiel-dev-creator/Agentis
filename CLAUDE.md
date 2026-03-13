# AGENTIS — Complete Product Specification v1.0

**"Votre équipe IA. Opérationnelle en 30 minutes."**
*Your AI team. Operational in 30 minutes.*

**Document owner:** Jesiel, Founder — Bleucommerce SAS (Orléans, France)
**Last updated:** March 13, 2026
**Status:** Locked — ready for implementation

---

## 1. Vision & Positioning

### What Agentis Is
Agentis is an autonomous AI agent platform. 6 specialized AI agents that work as a team — researching, creating, executing, monitoring, orchestrating, and communicating — managed from Telegram, WhatsApp, or any messaging app. EU-sovereign, RGPD + AI Act compliant by architecture.

### What Agentis Is NOT
- Not a chatbot builder
- Not a customer support widget
- Not limited to agencies or enterprises
- Not a wrapper around one LLM

### Who It's For
Everyone. Individuals, freelancers, creators, small businesses, startups, agencies, enterprises. Anyone who needs work done and doesn't have enough hands.

### Core Taglines
- **Hero:** "6 agents IA qui travaillent pour vous. Jour et nuit."
- **Business pitch:** "6 employés IA. 149€/mois. Zéro charges."
- **Killer comparison:** "Un stagiaire coûte plus cher. Et il ne travaille pas la nuit."
- **EU angle:** "Construit en France. Vos données restent en France."

### Competitive Position
OpenClaw proved autonomous AI agents are what people want. But OpenClaw is:
- Self-hosted (CLI nightmare, hours of setup)
- Single-agent (one god-bot doing everything)
- Insecure by default (42,000+ exposed instances found via Shodan)
- Expensive ($300-750/month runaway API costs)
- No memory (broken by default, community built 12+ plugins to fix)
- No multi-user, no white-label, no compliance

Agentis is: managed SaaS, 6 specialized agents, secure by architecture, predictable pricing, 5-layer memory, multi-tenant, EU-compliant.

---

## 2. The 6 Agent Archetypes

### 2.1 OPERATOR — The Hands
Executes real-world actions. If it exists as an API, webhook, or clickable interface, the Operator can do it.

**Tools:**
- Browser control (Playwright/headless Chromium)
- HTTP/API calls (any REST/GraphQL endpoint)
- Form filling and submission
- OAuth flows
- File upload/download
- Email send (SendGrid/SMTP)
- Calendar management (Cal.com, Google Calendar)
- CRM push (HubSpot, Pipedrive, webhook)
- E-commerce (Shopify, WooCommerce)
- Payments (Stripe)
- Social media posting (Meta, LinkedIn, X APIs)
- SMS / WhatsApp Business API
- Deploy to hosting (Vercel, Netlify, Scaleway)
- Any webhook/REST API

**Autonomy behavior:** Receives a goal → breaks into steps → executes each via real APIs → handles failures/retries → reports completion with proof.

### 2.2 WATCHER — The Eyes
Monitors everything, 24/7. Scrapes, polls, listens, detects, alerts. Never sleeps.

**Tools:**
- Web scraping (Playwright)
- API polling (any endpoint on schedule)
- RSS / feed watch
- Email inbox monitoring
- Database queries
- Social listening (keywords across platforms)
- Competitor tracking (pricing, content, SEO)
- Uptime / health checks
- Price monitoring
- Review tracking (Google, Trustpilot, etc.)
- Anomaly detection (statistical baselines)
- Webhook listener (inbound events)
- SEO rank watching

**Autonomy behavior:** Runs on configurable schedule (5min to daily) → monitors data sources → detects conditions → takes action (alert, trigger other agents, log events).

### 2.3 CREATOR — The Artist
Generates content: websites, videos, images, posts, documents, code. The full creative engine.

**Tools:**
- Code generation (full applications, scripts, components)
- Website builder (HTML/CSS/JS generation + deployment)
- Image generation (Stable Diffusion self-hosted on Scaleway GPU)
- Video generation (Runway, HeyGen, Synthesia APIs)
- Social media post drafting (copy + visuals)
- Blog / article writing
- PDF report generation
- Email template creation
- SEO content optimization
- Slide deck generation
- Ad creative variants
- Thumbnail generation

**Autonomy behavior:** Receives creative brief → generates multiple variants → stores assets → hands to Operator for publishing/deployment.

### 2.4 RESEARCHER — The Brain
Deep intelligence gathering. Searches, browses, reads, compares, synthesizes. Brings back real answers.

**Tools:**
- Web search (Brave Search API / SerpAPI)
- Deep browsing (Playwright — read full pages)
- Document analysis (PDF, DOCX, spreadsheets)
- Knowledge base RAG retrieval (pgvector)
- Data extraction (structured data from unstructured sources)
- Multi-source cross-referencing
- Market research (competitor analysis, trends)
- Fact verification
- Trend analysis
- Patent / legal search
- API data retrieval
- Report writing (structured synthesis)

**Autonomy behavior:** Receives research question or scheduled task → formulates search strategy → gathers from multiple sources → cross-references → synthesizes into structured output.

### 2.5 COORDINATOR — The Strategist
Breaks complex goals into task graphs. Delegates, tracks, handles failures, merges results. The multi-agent orchestration brain.

**Tools:**
- Goal decomposition (break complex objectives into sub-tasks)
- Task routing (assign tasks to the right agent)
- Parallel execution (run independent tasks simultaneously)
- Failure recovery (retry, re-route, escalate)
- Progress tracking (real-time status of all sub-tasks)
- Result merging (combine outputs from multiple agents)
- Priority queuing (manage competing tasks)
- Human escalation (surface decisions that need human input)
- Budget allocation (distribute credits across agents)
- Dependency DAG (manage task ordering)
- Status reporting (structured updates)
- Agent spawning (create temporary sub-agents for specific tasks)

**Autonomy behavior:** Receives high-level goal → decomposes into task graph → dispatches to specialists → monitors execution → handles failures → merges results → reports.

### 2.6 RESPONDER — The Face
Client-facing on any channel. But backed by the full power of every other agent. NOT a FAQ bot — an intelligent interface to the entire agent mesh.

**Tools:**
- All messaging channels (Telegram, WhatsApp, Slack, Discord, Email, SMS, Web widget, iMessage, Teams, Voice, API)
- Full memory recall (5-layer memory system)
- Delegate to any agent (inline — "let me look into that")
- Multi-language (auto-detect + respond)
- Voice (STT via Whisper, TTS via ElevenLabs/Coqui)
- Sentiment awareness (adjust tone in real-time)
- Smart escalation (handoff to human with full context)
- File sharing (send documents, images, media)
- Rich media responses (cards, buttons, carousels where supported)

**Autonomy behavior:** Handles inbound conversations → reasons over complex queries → delegates to other agents when needed → maintains relationship context → escalates intelligently.

---

## 3. Multi-Agent Orchestration — The Agent Mesh

### Task Bus (LangGraph)
Central nervous system. Implemented as a LangGraph state machine.

- Any agent can create a task (structured request with goal, inputs, priority, deadline)
- Any agent can be assigned a task (routed by archetype + capability)
- Agents can call each other directly (Responder → Operator for simple lookups)
- Coordinator only needed for complex multi-step goals
- Every task has a state: `pending` → `assigned` → `running` → `waiting_approval` → `completed` | `failed`

### Orchestration Patterns

**Simple (no Coordinator):** Responder → calls Operator inline → gets result → responds to user.

**Medium (Coordinator routes):** User sends complex request → Coordinator decomposes → dispatches to 2-3 agents → merges → delivers.

**Complex (full DAG):** High-level goal → Coordinator builds dependency graph → parallel + sequential execution across all 6 agents → failure handling → result synthesis.

### Example Chains

**"Launch a product":**
1. Researcher → market analysis
2. Creator → landing page + social content + video
3. Operator → deploys page, schedules posts, sets up email campaign
4. Watcher → monitors traffic, engagement, competitor reactions
5. Coordinator → tracks everything, reports to user

**"Handle a PR crisis":**
1. Watcher → detects negative sentiment spike, alerts Coordinator
2. Researcher → deep-dives on source, spread, sentiment
3. Creator → drafts 3 response variants
4. Responder → shifts to crisis mode for inbound
5. Operator → posts approved response, emails affected customers
6. Coordinator → manages the whole flow, reports

---

## 4. Messaging-First Interface

### Mode 1 — Single Inbox (Recommended)
One Telegram/WhatsApp contact = your entire agent team. The Coordinator routes.

User texts: "Research competitors" → Coordinator sends to Researcher.
User texts: "Post this on LinkedIn" → Creator drafts, Operator publishes.
User texts: "What's the status?" → Coordinator gives full rundown.

Natural language. No commands. No switching between bots.

### Mode 2 — Direct Agent Channels
Separate chat per agent. DM the Researcher directly for deep research. DM the Creator for content generation. Both modes work simultaneously.

### Supported Channels
Telegram, WhatsApp, Slack, Discord, Email, SMS, Web widget (embed.js), iMessage, Microsoft Teams, Voice (Twilio/Vonage), API endpoint.

Agency side: manage agents from Telegram/Slack/WhatsApp.
Client side: any channel the user configures.

---

## 5. Memory Architecture — 5 Layers

### Layer 1: Working Memory (Redis — seconds)
Current conversation context. Messages + tool results from this session.
Smart truncation with pinned messages — high-signal messages (preferences, instructions, decisions) are never dropped. Low-signal messages truncated first.

### Layer 2: Conversation Memory (Supabase — hours/days)
Full message history for every conversation. Searchable via full-text (PostgreSQL FTS) and semantic search (pgvector embeddings). Configurable retention policy for RGPD.

### Layer 3: User Memory (Supabase + pgvector — weeks/months)
Structured facts about each returning end-user. Auto-extracted from conversations via LLM summarization (Mistral Small, async). Name, preferences, past issues, sentiment, interests. Per-agent by default, optionally shared across agents in a project.

### Layer 4: Agent Memory (months)
Meta-learning. Patterns about what works: which responses resolve issues, which approaches convert leads. Auto-generated system prompt additions, agency reviews and approves. Agents get smarter without manual retraining.

### Layer 5: Organization Memory (permanent)
Shared across all agents. Brand voice, compliance rules, industry terminology, escalation policies. Set once, inherited everywhere.

### Context Assembler
Intelligently pulls relevant slices from all 5 layers per request. Not a dump — a scored selection. Always included: org memory, system prompt, working memory. Conditionally included: user memory (if known), RAG chunks (if relevant), past conversations (if referenced), agent learnings (as behavioral nudges).

---

## 6. Architecture

### Tech Stack
- **Frontend:** Next.js 15, TypeScript, Tailwind CSS, framer-motion
- **API:** FastAPI (Python)
- **Agent Runtime:** LangGraph
- **Database:** Supabase (PostgreSQL + Auth + Realtime + RLS)
- **Vector Store:** pgvector (inside Supabase)
- **Cache/Sessions:** Redis
- **File Storage:** Scaleway S3 (EU)
- **Hosting:** Scaleway France (eu-fr-par)
- **LLMs:** Mistral AI (sovereignty), Anthropic Claude, OpenAI GPT-4o
- **Media Gen:** Stable Diffusion (self-hosted Scaleway GPU), Whisper (self-hosted), Runway/HeyGen API
- **Browser:** Playwright (headless Chromium, server-side)
- **Code Execution:** Docker sandboxes (isolated per execution)

### Multi-Tenant Data Model (Supabase)

**Hierarchy:** Organization → Project → Agent → Conversation → Message

```
organizations (uuid id PK, name, slug, jsonb branding, plan, created_at)
org_members (uuid id PK, org_id FK, user_id FK, role enum)
projects (uuid id PK, org_id FK, name, client_name, jsonb white_label)
agents (uuid id PK, project_id FK, name, archetype enum, persona, system_prompt text, model, jsonb guardrails, int token_budget, boolean active)
knowledge_sources (uuid id PK, agent_id FK, type enum, source_url, status enum)
agent_actions (uuid id PK, agent_id FK, name, type enum, jsonb config, boolean requires_approval)
channel_configs (uuid id PK, agent_id FK, channel_type enum, jsonb credentials, boolean active)
conversations (uuid id PK, agent_id FK, channel, external_id, boolean consent_given, started_at)
messages (uuid id PK, conversation_id FK, role enum, content text, jsonb tool_calls, int tokens_used, created_at)
user_memories (uuid id PK, agent_id FK, external_user_id, jsonb facts, vector embeddings, last_updated, uuid[] source_conversations, deleted_at)
agent_learnings (uuid id PK, agent_id FK, pattern text, jsonb evidence, float confidence, boolean approved, applied_count int)
org_memory (uuid id PK, org_id FK, category enum, content text, priority int)
consent_logs (uuid id PK, conversation_id FK, purpose, boolean granted, logged_at)
audit_trail (uuid id PK, org_id FK, agent_id FK, action, jsonb metadata, created_at)
tasks (uuid id PK, project_id FK, creator_agent_id FK, assignee_agent_id FK, goal text, jsonb inputs, status enum, priority int, jsonb result, created_at, completed_at)
```

All tables have RLS policies scoped by org_id. Zero cross-tenant data leakage.

### Service Architecture
- **Next.js 15** → Agency dashboard, Agent Studio, Client portal, Analytics, Compliance UI
- **FastAPI** → /api/agents, /api/knowledge, /api/actions, /api/chat (WebSocket), /api/analytics, /api/webhooks, /api/compliance, /api/tasks
- **LangGraph** → Agent runtime, Task bus, Model router, Guardrail engine
- **Supabase Realtime** → WebSocket streaming for live chat and activity feeds

### Agent Runtime Flow (LangGraph)
1. Message received (any channel)
2. Tenant resolver → org_id → project → agent
3. Context assembler → system prompt + RAG + history + tools + memory layers
4. Model router → pick cheapest model that handles the task
5. LLM inference
6. Decision: tool call needed?
   - No → respond
   - Yes → guardrail check → approval gate (if required) → execute → loop back to LLM
7. Log to audit trail + stream response to channel

### Model Router — 3 Tiers
- **Tier 1 (1x credits):** Mistral Small, GPT-4o mini — routing, simple tasks, monitoring, memory extraction
- **Tier 2 (4x credits):** Mistral Large, GPT-4o — complex conversations, standard analysis, content writing
- **Tier 3 (10x credits):** Claude Sonnet 4, Claude Opus 4 — deep analysis, high-quality creative, complex orchestration

Auto-routing picks the cheapest model that can handle the task. Users can override per agent.

---

## 7. Pricing & Unit Economics

### Plans

| | Free | Pro | Business | Enterprise |
|---|---|---|---|---|
| **Price** | 0€/mo | 49€/mo | 149€/mo | Custom (499€+) |
| **Agents** | 1 | 3 | 6 | Unlimited |
| **Credits/mo** | 500 | 10,000 | 50,000 | Custom |
| **Models** | Mistral Small | Mistral S/L, GPT-4o, Claude Sonnet (manual) | All incl. Claude Sonnet auto, Opus (manual) | All + BYOK |
| **Channels** | Web widget | All | All | All + custom |
| **Memory** | Layer 1 only | Layers 1-3 | All 5 layers | All 5 + custom |
| **Orchestration** | — | Basic (agent-to-agent) | Full Coordinator + task bus | Full + custom |
| **White-label** | — | — | — | Yes |
| **Team members** | 1 | 1 | 5 | Unlimited |
| **Sandbox** | — | Basic | Full | Full + staging |
| **Analytics** | Basic | Standard | Advanced + ROI | Custom |

### Credit System
- 1 Tier 1 turn = 1 credit
- 1 Tier 2 turn = 4 credits
- 1 Tier 3 turn = 10 credits
- Image generation = 5 credits/image
- Video generation = 50 credits/video
- Voice STT/TTS = 1 credit/minute

### Credit Add-On Packs
- 10,000 credits: €19
- 50,000 credits: €79
- 200,000 credits: €249

### BYOK (Bring Your Own Key)
Enterprise users plug in their own Anthropic/OpenAI API keys. Their LLM usage goes to their own billing. Agentis charges only for platform access.

### Unit Economics (Business Plan — 149€/mo)
- Avg. LLM cost: ~€45/mo (smart routing, 80% Tier 1-2)
- Infrastructure share: ~€8/mo
- Media generation: ~€10/mo
- Monitoring compute: ~€5/mo
- **Total cost: ~€68/mo**
- **Gross margin: ~€81 (54%)**

### Anti-Surprise-Bill Architecture
- Real-time credit dashboard (live counter, color-coded)
- Per-agent budgets (configurable maximums)
- Cost alerts (configurable thresholds)
- Kill switch (pause all agents instantly)
- Usage breakdown (per agent, per model tier, per task type)

---

## 8. Autonomy Levels

### Level 1 — Copilot
Agent does everything but pauses before any external action. Shows what it's about to do. User approves or modifies. For building trust in week 1.

### Level 2 — Autonomous with Guardrails
Low-risk actions (read data, generate content, search) execute immediately. High-risk actions (send emails, post publicly, spend money, modify data) require approval. The sweet spot for most users.

### Level 3 — Full Auto
Agent acts on everything within its scope. Only escalates when genuinely unsure or hits a guardrail. For users who have validated their setup and trust it.

Different agents can have different levels. No capability is removed at any level — the level only controls whether the agent pauses for confirmation.

---

## 9. Platform Features

### Agent Studio (Build Interface)
Visual creation flow:
1. Pick archetype (6 cards, visual)
2. Define mission (structured free-text: what's your job, what do you know, what can you do, what should you never do)
3. Give it tools (visual connector hub — select APIs and capabilities)
4. Set autonomy level (Level 1/2/3)
5. Set schedule (for proactive agents — cron config)
6. Connect to mesh (visual graph editor — draw connections between agents)
7. Test in sandbox
8. Deploy to channels

### Live Activity Feed
Real-time stream of every action every agent takes. Visible in dashboard AND streamable to Telegram/Slack.

### Agent Sandbox / Playground
Safe testing environment. Chat with agent as customer. Mock APIs (no real actions). Full reasoning chain visible. Rewind and replay. Stress testing.

### Agent Versioning & Rollback
Every config change saved as version. One-click rollback. A/B testing (split traffic between versions). Staging → Production promotion.

### Knowledge Management
- Auto-crawl websites + re-index on schedule
- Structured Q&A editor (manual priority answers)
- Knowledge gap detection (tracks unanswered questions)
- Multi-format ingestion (PDF, DOCX, XLSX, CSV, Notion, Google Docs, audio/video transcripts)
- Knowledge permissions (agent-specific, project-wide, org-wide)

### Analytics & ROI Dashboard
- Conversations handled vs escalated
- Resolution rate, response time, satisfaction
- Revenue attributed (leads captured, bookings made)
- Cost per conversation, cost per resolution
- Credit consumption breakdown
- Agent performance comparison
- Exportable monthly reports

### Revenue Layer (Enterprise)
- Usage metering per project/client
- Custom pricing (agency sets their own margins)
- Client billing integration (Stripe Connect optional)
- Per-client usage dashboards

### Webhook / Event System
- Inbound webhooks (external systems trigger agents)
- Outbound events (agent actions emit events to Zapier/Make/n8n)
- Custom trigger conditions (if Watcher detects X AND Researcher confirms Y → Operator does Z)

### Self-Improvement Loop
- Conversation scoring (automated quality assessment)
- Failure analysis (why agent failed, suggest fixes)
- Prompt evolution (data-driven system prompt improvements, agency approves)
- Tool usage optimization (detect slow/failing tools, suggest alternatives)
- Cross-agent learning (anonymized, opt-in, platform-level patterns)

### Mobile App (PWA)
- Real-time approval notifications (swipe to approve)
- Task status overview
- Quick commands (voice or text to any agent)
- Watcher alerts
- Revenue/performance at a glance

---

## 10. Compliance — Built In, Not Bolted On

### RGPD
- Automatic consent collection before conversations
- Configurable retention policies per project
- Right to erasure workflow (Article 17 — one-click full deletion)
- Data export / portability (Article 20 — machine-readable format)
- Full conversation audit trails with export

### AI Act
- Automatic AI disclosure (users always know they're talking to AI)
- Model transparency logging (which model processed what, when, where)
- Logged, timestamped disclosure proof

### Data Residency
- All data stored on Scaleway France (eu-fr-par)
- pgvector embeddings in EU
- File storage on Scaleway S3 EU
- Self-hosted compute (Whisper, Stable Diffusion) on Scaleway GPU — audio/images never leave France

### DPA Generator
Auto-generate Data Processing Agreements pre-filled with Agentis's data processing terms.

### Audit Trail
Every significant action logged: agent created, knowledge uploaded, action executed, data exported, data deleted, model used, consent granted/revoked.

---

## 11. Multi-Language — Deep, Not Surface

- Auto-detect language from first message
- French-first: Mistral handles French natively, default for French conversations
- Arabic, Chinese, Portuguese, English, Spanish, German, Italian
- Cultural adaptation: vous/tu, date/time formats, currency, RTL support
- Translation pipeline: Creator generates in one language, Automator translates to targets

---

## 12. Voice

- Receive voice messages → transcribe via Whisper (self-hosted Scaleway GPU)
- Send voice responses → TTS via ElevenLabs or self-hosted Coqui/XTTS
- Phone calls → Twilio/Vonage integration (Responder answers, Operator makes calls)
- All audio processing stays in EU (self-hosted)

---

## 13. Brand System

### Colors
- `#00FF9C` — Green accent (primary)
- `#1A56FF` — Blue
- `#FF9500` — Orange/warning
- `#060608` — Dark background

### Typography
- **Syne** — Headings (weight 800)
- **DM Mono** — Labels, code, technical
- **DM Sans** — Body text

### Mascot
Argo the owl — geometric, dark style. A-shaped SVG mark in green.

### Design Benchmark
"Funded startup" quality. Modeled after Linear, Vercel, Resend. Bold typographic statements. Cinematic mascot treatment. Push past generic SaaS conventions — benchmark against 2025-2026 AI company aesthetics.

---

## 14. Implementation Tools

### Dev Environment
- Windows, Git Bash (MINGW64), Cursor IDE, Claude Code CLI
- Quoted paths required for directories with parentheses

### AI/Design Tools
- Claude Code (primary implementation tool)
- Magic MCP (21st.dev) — UI component library
- UI/UX Pro Max — design skill
- Nano Banana 2 (Figma) — visual reference
- Playwright MCP — testing
- Sequential-thinking MCP — complex reasoning

### Key Implementation Notes
- Magic MCP requires API key via `-e` flag as env var, not positional arg
- Project-level `mcpServers: {}` shadows user-level configs — remove if present
- Claude Code targets files literally — always specify exact component file, not route wrapper
- Pricing and business logic lives in CLAUDE.md for authoritative values

---

## 15. Build Phases

### Phase 1 — Foundation (4-6 weeks)
- Supabase schema + RLS policies
- FastAPI core: /api/agents, /api/chat (WebSocket), /api/knowledge
- LangGraph runtime: single agent execution with Mistral
- Model router (Mistral Small + Large)
- Basic embed.js widget (web channel)
- Next.js Agent Studio: create agent → add knowledge → deploy widget
- Working memory (Redis) + conversation memory (Supabase)
- Credit system + usage tracking

### Phase 2 — Power (3-4 weeks)
- All 6 agent archetypes implemented
- Task bus / multi-agent orchestration (Coordinator)
- Full model router (Mistral + Claude + GPT-4o)
- Operator tool belt: browser, HTTP, email, calendar
- Creator: code gen + image gen (Stable Diffusion)
- Researcher: web search + deep browsing
- Watcher: cron + monitoring infrastructure
- Token budget enforcement + cost alerts
- User memory (Layer 3) + agent memory (Layer 4)

### Phase 3 — Channels & Polish (3-4 weeks)
- Telegram + WhatsApp + Slack channels
- Voice (Whisper STT + TTS)
- Sandbox / playground
- Agent versioning + rollback
- Analytics dashboard v1
- Live activity feed
- Knowledge management (auto-crawl, gap detection)
- Organization memory (Layer 5)

### Phase 4 — Scale (ongoing)
- Remaining channels (Discord, Email, Teams, iMessage)
- Video generation integration
- White-label (Enterprise)
- Revenue layer
- Webhook / event system
- Self-improvement loop
- Mobile PWA
- BYOK support
- Multi-language deep support
- A/B testing for agents
- Agent templates marketplace (curated)

---

## 16. Locked Decisions — Do Not Re-Open

- **6 agent archetypes** — Operator, Watcher, Creator, Researcher, Coordinator, Responder. Not templates. Not chatbot presets. Autonomous workers.
- **For everyone** — not agency-only. Individuals, businesses, creators, startups, agencies, enterprises.
- **White-label = Enterprise feature** — not the product identity.
- **Messaging-first** — Telegram/WhatsApp is the primary interface. Dashboard for deep management.
- **Mistral default** — EU sovereignty + cost efficiency. Claude/GPT-4o as premium tiers.
- **Credit system** — transparent, predictable. No surprise bills. Ever.
- **Business plan = 149€/mo** — the hero plan. "6 AI employees."
- **Pro = 49€/mo** — 3 agents, 10k credits. Tarif fondateur bloqué à vie for beta users.
- **Free tier exists** — 1 agent, 500 credits. Acquisition funnel.
- **Beta = 60 jours Pro gratuits** — not a separate tier.
- **Self-hosted compute** for media (Stable Diffusion, Whisper) — margin play + EU data residency.
- **BYOK for Enterprise** — eliminates variable cost risk on heavy users.
- **5-layer memory** — out of the box, no configuration. This is the competitive moat.
- **Built in France, Scaleway France** — not negotiable.
- **"Funded startup" quality** — Linear/Vercel/Resend benchmark. No generic SaaS aesthetic.

---

*This document is the single source of truth for all Agentis implementation. Every Claude Code prompt, every Cursor session, every design decision references this spec.*
