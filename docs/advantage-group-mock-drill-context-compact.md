# Advantage Group International interview context

Wilson Feng is a Waterloo Data Science co-op student with a 3.8 GPA. He builds full-stack systems and is interested in data architecture, TDD, CI/CD, observability, infrastructure as code, and practical AI tooling. Advantage is hiring for someone who can read senior code, ask sharp questions, and turn manual or inconsistent work into tested, observable, repeatable automation. Wilson should show that he learns fast, thinks in systems, and leaves things more testable and observable. Never invent a metric; if something was not measured, explain what would be measured next.

## Pitch

I’m Wilson Feng, a Data Science co-op student at Waterloo with a 3.8 GPA. I build full-stack systems end to end - most recently Social Dojo, an AI social-practice platform I founded with a real-time voice pipeline in Next.js, Groq, and ElevenLabs running under 300 ms, and RZ Artistry, a React and Convex booking platform with Stripe payments. On the data side I built a Postgres pipeline that ingested more than 942,000 market rows for price-spread analysis. What drew me to Advantage is the modernization angle: taking manual processes and turning them into tested, observable automation. I use AI tooling daily, but review its output critically instead of accepting it blindly.

## Question and answer pairs

### 1.1 Social Dojo architecture
Q: “Walk me through the Social Dojo voice pipeline. Where does the time go in that sub-300 ms?”
A: The browser captures audio, speech becomes text, the conversation model generates the next turn, and ElevenLabs streams speech back. I optimized time to first audible response by streaming each possible stage and using short-lived provider tokens so the browser connected directly instead of proxying every audio chunk through Next.js. I measured speaking-end, transcript-ready, first-model-output, and first-audio boundaries; provider and network time, especially TTS startup, varied most. The tradeoff is more complex session state and error handling. Next I would measure p50 and p95 latency per stage and improve turn detection.
Additional: Treat sub-300 ms as time to first audible response under normal conditions; never invent an unlogged latency breakdown.

### 1.2 Social Dojo failure modes
Q: “What breaks in a real-time voice product, and how do you know when it broke?”
A: Partial audio can produce a transcript that makes the model reason on bad input, latency spikes feel like freezes, and duplicate events can create overlapping turns. I log session ID, stage, duration, provider error, transcript quality, and completion status instead of treating the session as one black box. Timeouts and user-visible recovery are better than an indefinite loading state. Voice observability must detect degraded quality and latency, not only exceptions.
Additional: Discuss failure classes and how to expose them; do not claim there were no major failures.

### 1.3 Social Dojo design judgment
Q: “Why Next.js 15 + Groq + ElevenLabs? What would you choose differently today?”
A: Next.js kept the UI, session logic, and lightweight API routes in one TypeScript codebase. Groq fit because latency mattered more than the largest model, and ElevenLabs fit because its voice quality and streaming made the product feel less robotic. The bigger change I would make is architectural: I added persona logic, checkpoints, and progression gates before enough user evidence justified them. I would use small provider interfaces, an explicit conversation state machine, and integration tests before adding more product logic.
Additional: Explain tradeoffs, including what aged badly; do not defend every decision or give a vendor pitch.

### 1.4 Social Dojo distribution
Q: “150+ signups, 100K+ views - what did distribution teach you that engineering did not?”
A: Attention and adoption are different metrics. Short-form content produced reach but did not guarantee understanding or signup, so I focused on the first seconds of the landing page and used the interactive waveform to make the voice-practice product obvious. I started tracking a funnel from view to visit, signup, first session, and return. Latency cannot explain why someone bounced; product analytics and user feedback must sit beside technical telemetry.
Additional: Do not turn 100K views into a fake growth story; explain the gap between views and signups.

### 2.1 RZ Artistry role-aware booking
Q: “Explain the role-aware booking logic. What could go wrong if roles are checked in the wrong place?”
A: The booking flow is a set of allowed state changes: clients manage their bookings, artists manage bookings belonging to them, and admins have broader control. UI checks are only convenience; the server-side Convex function must verify the authenticated user, role, and record before mutation. The server must also re-check availability during the write because two clients can choose the same slot. I test role by action by ownership across create, modify, and cancel.
Additional: Authorization belongs beside the mutation, not only in the component that hides a button.

### 2.2 RZ Artistry Stripe failure
Q: “$700+ processed. Walk me through a payment that fails halfway. What does the user see, and what does your data show?”
A: Booking and payment are separate state machines. Booking can be pending, confirmed, failed, cancelled, or refunded, while Stripe has its own PaymentIntent status. The server should use an idempotent Stripe webhook as the payment source of truth, release a held slot after a decline, keep a booking pending if the webhook is delayed, and store the Stripe intent or event ID for reconciliation. Stripe owns the charge outcome; the application owns scheduling state.
Additional: Never say Stripe handles everything; the application must keep booking state consistent.

### 2.3 RZ Artistry Convex tradeoffs
Q: “Why Convex? Where did it help, and where did it fight you?”
A: Convex fit reactive availability and booking updates without hand-built synchronization code, and its server functions stayed close to the data model. The tradeoff is less explicit visibility than a traditional SQL stack. For heavier analytics, strict relational reporting, or many downstream consumers, I would consider Postgres because its schema boundaries and tooling are more standard. Convex solved this product’s problem, but it is not universally better.
Additional: Explain where Postgres would win instead of giving a vendor pitch.

### 3.1 Hypixel Bazaar schema
Q: “Show me the schema. Why is it shaped that way, and what breaks at 10x the rows?”
A: The core data is a time series of item ID, observation time, buy side, sell side, volume, and derived spread or volatility values. The main access pattern is one item over a time range or item comparisons, so the important index is item ID plus timestamp. Ingestion writes raw observations and analysis reads them without mutating history. At 942,000 rows, the simple indexed schema is comfortable; at 10x, I would inspect query plans, batch inserts, and consider partitioning or rollups only if scans became expensive.
Additional: Scaling depends on write frequency and query shape, not just row count.

### 3.2 Hypixel Bazaar pipeline reliability
Q: “The API autofetch ran unattended. What silently failed, and how did you find out?”
A: A running process does not prove healthy data. The main risks are gaps after failed API calls and duplicate snapshots after retries. I would use a unique key or upsert, log fetch time, duration, status, and rows written, validate required fields, check timestamp continuity, and use safe backoff retries. A failed fetch should be loud, retries should not double-count, and missing periods should be detectable from the data.
Additional: Do not present 942,000 rows as the reliability story; explain what happens when a scheduled run is wrong.

### 4.1 Postgres schema boundaries
Q: “We use strict schema boundaries and unidirectional data flow in Postgres. What does that mean, and why bother?”
A: Raw or staging data lands in one schema, transformations create curated tables downstream, and consumers read downstream without rewriting raw data. Each boundary has an owner and contract, making reruns, permissions, and tests easier. Hypixel was a small version: ingestion wrote historical snapshots and analysis only read them. Application writes still need transactions and constraints to prevent races such as two users booking one slot.
Additional: Give the raw -> curated -> consumer example instead of repeating “unidirectional” as a buzzword.

### 4.2 Testing, pytest, pgTAP, and bats
Q: “How do you test? What are pgTAP and bats, and where does each fit?”
A: For important logic I define expected behaviour and failure cases before trusting the implementation. I am comfortable with pytest, using fixtures and parameterized cases for normal payloads, missing fields, and duplicates. I have not used pgTAP in production; my understanding is that it provides TAP-style assertions for Postgres schemas, constraints, views, and SQL functions. I have not shipped bats tests; bats tests Bash exit status, output, and side effects. I would use pytest for application logic, pgTAP for the database contract, and bats for CI and operations shell glue.
Additional: Never bluff experience with pgTAP or bats.

### 4.3 CI/CD and semantic versioning
Q: “We derive semantic versions from commit messages and deploy gracefully. How does that work, and what goes wrong?”
A: I have used GitHub Actions and Vercel-style deployment but not semantic-release in production. Conventional commits can derive versions and changelogs: fix is patch, feat is minor, and breaking change is major. CI should block deploys until linting, tests, and builds pass. Graceful database rollout means expand and contract: add compatible schema, deploy compatible code, backfill if needed, remove the old path later, health-check, and keep rollback possible.
Additional: CI/CD is not merely automatic deployment; discuss gates and migration compatibility.

### 4.4 Observability
Q: “Metrics, traces, logs - what is the difference, and what would you alert on?”
A: Metrics are aggregated values such as error rate, p95 latency, and rows ingested. Traces follow one request or job across stages. Logs record events and context. I have not run Datadog or Sentry in a production team, but I have done stage-level latency and event logging in Social Dojo. I would alert on sustained user impact, p95 outside an SLO, or silent data failures such as zero rows or no new timestamp, using structured fields like request ID, stage, provider, and duration.
Additional: Alert on sustained impact and silent failures, not every individual error.

### 4.5 Docker, Compose, and IaC
Q: “We use Docker, Compose, and configuration contracts as our IaC foundation. What problem does that solve for a data team?”
A: Docker packages the application and dependencies while sharing the host kernel; Compose declares images, ports, variables, networks, volumes, and dependencies. Together they make local development and CI use the same database and service configuration. I used Docker in RAG work to keep a frontend and FastAPI backend consistent while Supabase and Pinecone stayed external. Required variables and allowed values should be validated at startup so bad configuration fails immediately.
Additional: Explain reproducibility and explicit configuration; do not define Docker only as a lightweight VM.

### 4.6 AI tooling fluency
Q: “We use AI tools as everyday collaborators. Show me how you work with them without shipping slop.”
A: I give AI a small task with relevant code and constraints, ask for a plan or small diff, read every changed line, run tests, and inspect runtime behaviour. If I cannot explain a diff in review, it does not merge. In a RAG access-control bug, manager accounts resolved to access level one because a role query returned an empty data array and a fallback silently treated them as normal users. I traced auth, the database record, RLS, and fallback instead of asking for more code. AI generates hypotheses and boilerplate; the human owns the system model, tests, and merge decision.
Additional: Do not say AI writes everything and gets shipped; verification is the differentiator.

### 5.1 Behavioral - learning fast
Q: “Tell me about a time you had to learn a tool or codebase quickly and still ship something correct.”
A: Social Dojo was my clearest example because I had not built a real-time voice product before. I built the smallest vertical slice - one utterance to text, one model response, and speech back - while reading the relevant provider docs and recording assumptions. After that worked, I added streaming and short-lived tokens and measured stages separately. The lesson was that learning fast means shrinking unknowns into small experiments and writing down what was learned.
Additional: Use the method, not the generic claim that you are a fast learner.

### 5.2 Behavioral - silent failure
Q: “Tell me about a time something failed silently and you caught it. What was the blast radius if you had not?”
A: In a RAG access-control project, manager accounts were not receiving manager permissions and nothing crashed. A safe fallback treated missing roles as normal users, so the manager upload flow simply looked broken. Logging showed an empty role-query result and access level one; I traced signup, the user_roles table, Supabase, RLS, and fallback mapping, then validated role creation and made the resolved role observable. The blast radius was operational rather than privilege escalation, but managers could not use their documents. The lesson was that safe fallbacks still need telemetry.
Additional: This works because the system looked healthy while business behaviour was wrong.

### 5.3 Behavioral - asking sharp questions
Q: “You’ll be reading senior engineers’ code all term. How do you ask good questions without becoming a bottleneck?”
A: I first run the code or tests, follow the data path, and write down my current model and where it stops making sense. Then I ask a hypothesis-driven question such as whether a normalization step exists because a downstream table assumes one row per company. I batch related questions, and after 30-45 minutes stuck I bring the specific error, what I tried, and my hypothesis. I turn the answer into a note, test, or comment so it helps the next person.
Additional: Independence means doing enough work to move the question forward, not struggling silently.

### 5.4 Behavioral - written communication
Q: “How do you write so a senior can review your work in five minutes?”
A: At the top of a PR I state what changed, why it changed, how I tested it, and any risk or migration step. I keep diffs single-purpose and use commit messages that explain intent. Data changes get a query or before-and-after sample; UI changes get a small screenshot or reproduction. The goal is for the senior to understand the decision and risk quickly instead of reconstructing the problem from code.
Additional: Name concrete artifacts and habits, not “I am a strong communicator.”

### 5.5 Behavioral - why Advantage
Q: “Why this role, and why you, over another strong student?”
A: The role is about turning manual or inconsistent technical work into tested, observable, repeatable systems while learning from senior engineers. I have worked on similar problems at smaller scale: an unattended Postgres ingestion pipeline, booking and payment state consistency, and a real-time AI product where latency and failure visibility mattered. I use AI every day but challenge its output and debug the real system. I lack production experience with every listed tool, but I bring the adjacent mental model, fast learning, and an instinct to turn lessons into tests and automation.
Additional: Keep the answer specific to modernization, repeatability, testing, observability, senior engineers, and AI fluency.

## Honest tool gaps

pgTAP: SQL-native Postgres tests for tables, constraints, views, and functions; no production experience yet. Bats: Bash tests for exit codes, output, and side effects; no shipped bats tests yet. Datadog and Sentry: no production-team experience; understand structured logs, metrics, traces, exception context, and user-impact alerts. Semantic-release: understand Conventional Commit versioning but have not run semantic-release in production.

## Interview preparation

Rehearse Q1.1, Q3.1, Q3.2, and Q4.6 with a concrete tradeoff. Whiteboard the Hypixel item/time schema, index, ingestion-to-analysis flow, and 10x plan. Review one pgTAP and one bats example. Ask Advantage what manual process they want codified first and what usually gets AI-generated code rejected in review.
