# Advantage Group International - Interview Context

## Role and interview framing

Target role: IT Co-op / Intern focused on data architecture, TDD, CI/CD, observability, infrastructure as code, and AI tooling.

What Advantage is actually hiring for: this is not a feature factory. The role is about reading senior code, asking sharp questions, and turning answers into automated processes, tests, and instrumentation. The through-line is order, repeatability, and observability. Answers should show that Wilson learns quickly, thinks in systems, and leaves things more testable and observable than he found them.

Answer guidance: do not invent metrics. If asked for a number that was not measured, explain the measurement points and what would be collected next. Deep dives should usually run 60-90 seconds; posting-mapped technical checks can be 30-60 seconds unless there is a follow-up. Do not memorize every sentence; remember the opening, concrete example, and lesson or tradeoff.

## 60-second pitch

“I’m Wilson Feng, a Data Science co-op student at Waterloo with a 3.8 GPA. I build full-stack systems end to end - most recently Social Dojo, an AI social-practice platform I founded with a real-time voice pipeline in Next.js, Groq, and ElevenLabs running under 300 ms, and RZ Artistry, a React and Convex booking platform with Stripe payments. On the data side I built a Postgres pipeline that ingested more than 942,000 market rows for price-spread analysis. What drew me to Advantage is the modernization angle: taking manual processes and turning them into tested, observable automation. That is the work I already gravitate toward - instrumenting, testing, and making systems repeatable - and I use AI tooling daily, with a habit of reviewing its output critically rather than accepting it.”

## 1. Social Dojo - real-time voice pipeline

### Question 1.1 - Architecture

**Question:** “Walk me through the Social Dojo voice pipeline. Where does the time go in that sub-300 ms?”

**Answer:** At a high level, the browser captures the user’s audio, that speech is turned into text, the conversation model generates the next turn, and ElevenLabs starts producing speech back to the user. The main thing I optimized was time to first audible response, not waiting for the entire turn to finish. I streamed the parts of the pipeline that could be streamed, and I used short-lived provider tokens so the browser could connect directly instead of proxying every audio chunk through my Next.js server. That removes an extra network hop and keeps the server out of the hot path. I measured the boundaries separately - when the user finished speaking, when the transcript was ready, when the first model output arrived, and when the first audio came back. The external provider and network time was the most variable part, especially the start of TTS. The tradeoff is that streaming makes session state and error handling more complicated. If I were improving it now, I’d focus on turn detection and collect p50 and p95 latency per stage so I could optimize the actual bottleneck instead of one headline number.

**Additional information:** Treat “sub-300 ms” as time to first audible response under normal conditions unless the measurement used a different definition. Do not invent an 80 ms / 90 ms / 100 ms breakdown if it was never logged; use the real measurement boundaries and the tradeoff.

### Question 1.2 - Failure modes

**Question:** “What breaks in a real-time voice product, and how do you know when it broke?”

**Answer:** The tricky failures are the ones where the product technically keeps running but the conversation is already wrong. A dropped or partial audio chunk can still produce a transcript, but now the model is reasoning on bad input. A provider latency spike feels like the app froze even though nothing crashed, and duplicated events can create overlapping audio or duplicate turns. I separate those stages in the logs instead of treating the session as one black box: session ID, stage, duration, provider error, whether the transcript was empty or suspiciously short, and whether the session actually completed. That way, if a user says the AI was slow, I can tell whether the delay was speech recognition, the model, or TTS. I also prefer explicit timeouts and user-visible recovery over letting the UI sit in a vague loading state. The bigger lesson for me was that observability in a voice product is not just exceptions - you have to detect degraded quality and latency too, because those are user-facing failures even when the request returned 200.

**Additional information:** Do not say “we did not have any major failures.” Discuss failure classes, how they were designed for, and how they would be made visible.

### Question 1.3 - Design judgment

**Question:** “Why Next.js 15 + Groq + ElevenLabs? What would you choose differently today?”

**Answer:** I chose Next.js because I could keep the UI, session logic, and lightweight API routes in one TypeScript codebase and move quickly without maintaining a second backend just for the sake of it. I chose Groq because latency mattered more to this product than having the largest possible model, and ElevenLabs because the voice quality and streaming support were strong enough that the AI did not feel obviously robotic. Those were product tradeoffs, not brand loyalty. The part I would change today is actually less about the vendors and more about my own architecture. Early on I added too much product state - persona logic, checkpoints, progression gates - before I had enough user behaviour to justify it. That made the session model harder to reason about and harder to test. If I rebuilt it, I would keep each provider behind a small interface, make the conversation state machine more explicit, and add integration tests at those boundaries before layering on more product logic. The main lesson was that a replaceable boundary matters more than picking the perfect vendor on day one.

**Additional information:** Do not defend every decision. Be able to say what worked, what aged badly, and what would be refactored.

### Question 1.4 - Scale honesty

**Question:** “150+ signups, 100K+ views - what did distribution teach you that engineering did not?”

**Answer:** It taught me that attention and product adoption are completely different metrics. Most of the reach came from short-form content, so I could get a lot of people to see the idea, but that did not mean they understood the product or were willing to sign up. That pushed me to care much more about the first few seconds of the landing page. The interactive waveform is there for that reason - I wanted someone to immediately understand that this is a voice practice product, not just another chatbot. I also started thinking in a funnel instead of celebrating the top-line view count: view, visit, signup, first session, then whether they came back. The grant helped me offset the API and product costs while I experimented, but the more important learning was that engineering metrics like latency cannot tell you why somebody bounced. You need user feedback and product analytics beside the technical telemetry. That is useful for this role too, because a system can be technically correct and still fail the people who have to use it.

**Additional information:** Do not turn 100K views into a fake growth story. The useful point is what the gap between views and signups taught you.

## 2. RZ Artistry - booking logic and Stripe

### Question 2.1 - Role-aware logic

**Question:** “Explain the role-aware booking logic. What could go wrong if roles are checked in the wrong place?”

**Answer:** I think of the booking flow as a set of allowed state changes, not just different buttons on the page. A client can create and manage their own booking, an artist can see and update the bookings that belong to them, and an admin has broader control. The UI hides actions that a user should not have, but that is only convenience. The real authorization check has to happen in the server-side Convex function before the data is changed, using the authenticated user, their role, and the record they are trying to touch. Otherwise someone can bypass the UI and call the mutation directly. Availability needs the same treatment. When a booking is created, I want the server to re-check the slot as part of the write instead of trusting the stale availability the browser saw a second ago, because two clients can click the same time at once. The mental test matrix is role by action by ownership: client, artist, admin against create, modify, cancel on their own and somebody else’s records. The main design rule is that authorization belongs beside the mutation, not in the component that happens to render the button.

**Additional information:** Do not describe only the happy path. The issue is whether forbidden paths are impossible, not merely hidden.

### Question 2.2 - Stripe edge cases

**Question:** “$700+ processed. Walk me through a payment that fails halfway. What does the user see, and what does your data show?”

**Answer:** I treat the booking and the payment as related state machines instead of one big “success” boolean. The booking can be pending, confirmed, failed, cancelled, or refunded, and the payment has its own Stripe status tied to a PaymentIntent. The client returning from checkout is not enough evidence that money actually moved; the server should update the final payment state from Stripe’s webhook. That webhook handler also has to be idempotent, because Stripe can retry events and events can arrive later than expected. If a card is declined after I temporarily held a slot, the user should see a clear payment failure and the hold should eventually be released instead of leaving a ghost booking. If the webhook is delayed, I keep the booking pending rather than pretending it is paid. If a refund happens, both the payment status and the booking state need to reflect it. The reconciliation key is the Stripe intent or event ID stored with the booking, so if something looks wrong I can compare my database state to Stripe’s dashboard. Stripe owns the payment outcome; my application still owns the scheduling state around that payment.

**Additional information:** Never say “Stripe handles all of that.” Stripe tells you what happened to the charge; the application still has to keep booking state consistent.

### Question 2.3 - Convex tradeoffs

**Question:** “Why Convex? Where did it help, and where did it fight you?”

**Answer:** Convex was a good fit because the product needed reactive availability and booking updates, and it let me get that behaviour without hand-building a lot of synchronization code. A query could update the UI when the underlying booking data changed, and the server functions lived close to the data model, which was fast for a small product. The tradeoff is that it is less explicit than a traditional SQL stack. You have to learn its query and index patterns, and when something behaves strangely you do not always have the same visibility you get from opening Postgres and inspecting the exact tables, constraints, and query plan. For this project the speed of development and reactive model were worth it. If I were building a system with heavier analytics, strict relational reporting, or lots of downstream data consumers, I would seriously consider Postgres because the schema boundaries and tooling are more standard. So I would not argue Convex is “better”; it solved the product problem I had, but I understand where the boring, explicit relational option becomes the stronger choice.

**Additional information:** Avoid a vendor pitch. Explain why it fit this product and where a more explicit Postgres design would win.

## 3. Hypixel Bazaar - Postgres story

### Question 3.1 - Schema design

**Question:** “Show me the schema. Why is it shaped that way, and what breaks at 10x the rows?”

**Answer:** The core data is a time series. Each observation is basically an item ID, the time I observed it, and the market values I need for the spread and volatility calculations - things like the buy side, sell side, volume, and derived spread. Item metadata is either separated as a small dimension or at least logically treated separately from the repeating snapshot data. The main queries are “give me this item over this time range” or “compare items over a period”, so the important index is around item ID and timestamp rather than indexing every numeric column just because I can. Ingestion only writes the raw observations; the analysis code reads from that data and does not mutate the history upstream. At roughly 942,000 rows, a simple schema with the right index is still comfortable for Postgres. At ten times that volume, I would first look at the actual query plans, batch the inserts, and then consider time partitioning or rollup tables if the history scans became expensive. I would not partition on day one because it adds operational complexity. The scaling question is really write frequency and query shape, not just the fact that the row count has another zero.

**Additional information:** Explain the access pattern, the index, and what changes only when the workload justifies them. Do not answer only “Postgres handled it.”

### Question 3.2 - Pipeline reliability

**Question:** “The API autofetch ran unattended. What silently failed, and how did you find out?”

**Answer:** The weakness of any unattended fetcher is that “the process is still running” does not mean the data is healthy. The two problems I worry about most are gaps when an API call fails and duplicate snapshots when a retry writes the same logical observation twice. I do not want to pretend the first version had production-grade monitoring, but the way I would harden it is straightforward: make the write idempotent with a unique key or upsert, log the fetch time, duration, status, and number of rows written, and run a sanity check on the timestamp sequence so a missing interval becomes visible. I would also validate the required fields in the API response before inserting, because schema drift can be worse than a clean error - it can quietly put nonsense into the database. Retries should use backoff and be safe to run more than once. The standard I want is: a failed fetch becomes loud, a retry cannot double-count the same snapshot, and a missing period can be found from the data itself instead of waiting for a chart to look weird a week later.

**Additional information:** Do not present 942,000 rows as the reliability story. Explain what happens when one scheduled run is wrong.

## 4. Posting-mapped technical checks

### Question 4.1 - Postgres schema boundaries and unidirectional flow

**Question:** “We use strict schema boundaries and unidirectional data flow in Postgres. What does that mean, and why bother?”

**Answer:** I read that as separating responsibilities in the database and making the direction of movement explicit. Raw or staging data lands in one schema, transformations produce cleaner or curated tables downstream, and consumers read from those downstream tables instead of reaching back and rewriting the raw layer. Each boundary has an owner and a contract. The payoff is that the pipeline is easier to re-run and reason about: if the curated layer is wrong, I can reproduce it from the raw data instead of wondering which downstream job modified the source. It also makes permissions and tests cleaner because I can test the contract at one boundary rather than treating the whole database as one shared bucket. My Hypixel pipeline was a small version of that idea - ingestion wrote historical snapshots and the analysis code only read them. For write-side application logic, I would combine that with transactions and constraints, because unidirectional flow does not prevent a race like two users booking the same slot. The database still needs an atomic rule that makes the impossible state actually impossible.

**Additional information:** Do not repeat “unidirectional” as a buzzword. Give the raw -> curated -> consumer example and explain why downstream does not write upstream.

### Question 4.2 - TDD, pytest, pgTAP, and bats

**Question:** “How do you test? What are pgTAP and bats, and where does each fit?”

**Answer:** I would not claim that every project I have built followed strict red-green-refactor from the first line, but for important logic I try to define the expected behaviour and the failure case before I trust the implementation. In Python, pytest is the tool I am comfortable with. For an ingestion function, for example, I can use a fixture with a known API payload and parametrize cases like a normal response, a missing field, and a duplicate observation, then assert both the output and the failure behaviour. I have not used pgTAP in production. My understanding is that it brings TAP-style assertions into Postgres, so you can test the schema, constraints, views, and SQL functions where they actually live. I also have not shipped bats tests; bats is for testing shell scripts - exit status, output, and side effects - which is useful when deployment or data work is held together by Bash. In this role I would think of pytest for application logic, pgTAP for the database contract, and bats for the shell glue around CI and operations.

**Additional information:** Never bluff pgTAP or bats. The honest mental model plus a good example is stronger than fake production experience.

### Question 4.3 - CI/CD, GitHub Actions, and semantic versioning

**Question:** “We derive semantic versions from commit messages and deploy gracefully. How does that work, and what goes wrong?”

**Answer:** I have used GitHub Actions for CI and Vercel-style automated deployments, but I have not run semantic-release in production. The model makes sense to me: the commit convention becomes an input to the release system. A fix is a patch, a feature is a minor release, and a breaking change is a major release; a tool can derive the next version and changelog from that history instead of somebody editing it manually. The more important part of CI/CD is what it refuses to ship. On a pull request I want formatting or lint checks, tests, and a build to pass before a deploy is possible. For a database-backed application, “graceful” also means the migration and the code are compatible during the rollout. I would use an expand-and-contract pattern: add the new schema in a backward-compatible way, deploy code that can work with it, backfill if needed, and only remove the old path later. Then health-check the release and have a rollback plan. Automatic deployment is not the goal by itself; repeatable, reversible deployment with clear gates is the goal.

**Additional information:** “CI/CD means it deploys automatically” is too shallow. Discuss the checks that block a bad change and how schema changes survive the rollout window.

### Question 4.4 - Observability, Datadog, and Sentry

**Question:** “Metrics, traces, logs - what is the difference, and what would you alert on?”

**Answer:** Metrics are aggregated numbers over time - error rate, p95 latency, rows ingested per run. They tell me whether the system is healthy. Traces follow one request or job across stages, so when the total latency is bad I can see where the time went. Logs are the discrete events and context I use to explain exactly what happened. I have not run Datadog or Sentry in a production team, so I would be clear about that. The closest thing I have done is stage-level latency and event logging in Social Dojo. My mental model for Sentry is exception capture with useful context, breadcrumbs, and release information; Datadog is broader metrics, dashboards, logs, and APM/tracing. I would alert on user impact instead of every exception: sustained error rate, p95 latency outside an SLO, or a silent data condition like a scheduled ingestion job writing zero rows or no new timestamp arriving for too long. I also want structured logs with stable fields like request ID, stage, provider, and duration so debugging is a query, not grep archaeology.

**Additional information:** Do not alert on every error. Alert on sustained user impact and silent failures that would otherwise go unnoticed.

### Question 4.5 - Docker, Compose, and infrastructure as code

**Question:** “We use Docker, Compose, and configuration contracts as our IaC foundation. What problem does that solve for a data team?”

**Answer:** The practical value is reproducibility. Docker packages the application and its dependencies, while the containers still share the host kernel - it is not just a tiny VM. Compose then declares how multiple services run together: images, ports, environment variables, networks, volumes, and dependencies. For a data team that means a developer laptop and CI can use the same database version and service configuration instead of everyone having a slightly different local setup. I have used Docker in my RAG work to keep the front end and FastAPI backend environment consistent while external services like Supabase and Pinecone stay outside the container. A configuration contract is the next part: required environment variables and allowed values are declared and validated at startup, so a missing secret or bad setting fails immediately instead of producing a strange runtime error later. I think of that as infrastructure as code at the application boundary - the environment is reviewable and repeatable rather than a collection of manual setup steps. The common papercut is networking and environment differences between the host and the container, which is exactly why writing the contract down matters.

**Additional information:** Do not define Docker only as “a lightweight VM.” Explain the reproducibility problem it solves and why explicit configuration is part of the contract.

### Question 4.6 - AI tooling fluency

**Question:** “We use AI tools as everyday collaborators. Show me how you work with them without shipping slop.”

**Answer:** I use AI heavily, so I do not try to pretend otherwise. The discipline is in how I constrain and verify it. I usually give it a small task with the relevant code and constraints, ask for a plan or a small diff, then I read every changed line, run the tests, and inspect the actual runtime behaviour. If I cannot explain the diff in a code review, it does not merge. A good recent example was an access-control bug in a RAG project. The code around the role lookup looked reasonable, including AI-assisted changes, but manager accounts kept resolving to access level one. The useful signal was in the logs: the Supabase role query returned an empty data array, so the fallback path silently treated the user as a normal user. The fix was not to keep asking the model for more code; I traced the authentication flow, the database record, the RLS behaviour, and the fallback. That is how I want AI used on a team - fast at generating hypotheses and boilerplate, but the human still owns the system model, the tests, and the decision to merge. I also like turning what I learn into reusable tests, docs, or project instructions so the next prompt starts with better context.

**Additional information:** Do not say AI writes everything and you ship it. Do not undersell how much you use it; the differentiator is verification.

## 5. Behavioral - working with seniors

Keep these conversational. The structure is STAR, but it should sound like a story, not four labelled boxes.

### Question 5.1 - Learning fast

**Question:** “Tell me about a time you had to learn a tool or codebase quickly and still ship something correct.”

**Answer:** Social Dojo is probably my clearest example because I had not built a real-time voice product before, and there are a lot of moving pieces - browser audio, provider APIs, streaming, session state, and latency. I did not try to learn the entire ecosystem first. I built the smallest vertical slice I could: capture one utterance, get text, generate one response, turn it back into speech. I read the provider docs around that path, wrote down the assumptions and questions I still had, and only changed one boundary at a time so I could tell what broke. Once that baseline worked, I added the lower-latency pieces such as streaming and short-lived tokens and started measuring the stages separately. That approach let me get a usable system in front of real users instead of spending weeks designing an architecture I had never exercised. The main thing I learned is that “learning fast” is less about reading faster and more about shrinking the unknown into a sequence of small experiments, then writing down what I learned so I do not have to rediscover it.

**Additional information:** Do not just say you are a fast learner. The method is the answer: smallest vertical slice, docs, questions, experiment, and measurement.

### Question 5.2 - Silent failure

**Question:** “Tell me about a time something failed silently and you caught it. What was the blast radius if you had not?”

**Answer:** In a recent RAG access-control project, I had a bug where manager accounts were not getting manager permissions. Nothing crashed, which made it more confusing. The application had a safe fallback that treated a user with no role record as a normal user, so from the front end it just looked like the manager upload flow was broken. I added logging around the path and saw that the role query was returning an empty data array and the resolved access level was always one. From there I traced the whole chain: signup, the user_roles table, the Supabase query and RLS behaviour, and then the fallback mapping. The issue was that the role was not being persisted or returned the way the application expected. I changed the flow so role creation is validated and the resolved role is observable instead of silently relying on the default. The blast radius was mostly operational rather than a privilege escalation - the safe default prevented extra access - but managers could not use the documents they were supposed to, and the system’s access model was misleading. The lesson was that safe fallbacks still need telemetry, because a fallback that fires constantly can hide a real defect.

**Additional information:** Use a genuinely silent failure. This story works because the app stayed healthy while the business behaviour was wrong.

### Question 5.3 - Asking sharp questions

**Question:** “You’ll be reading senior engineers’ code all term. How do you ask good questions without becoming a bottleneck?”

**Answer:** My first step is to read enough that I can ask a question with a hypothesis instead of handing the problem back to the senior. I will run the code or tests, follow the data path, and write down what I think the code is doing and where that mental model stops making sense. Then the question becomes something like, “I think this normalization step exists because the downstream table assumes one row per company - is that the reason, or am I missing another constraint?” That is much faster to answer than “what does this function do?” I also batch related questions instead of interrupting every five minutes. My rule of thumb is that if I have been genuinely stuck for around 30 to 45 minutes and I have a specific error, what I tried, and my current hypothesis, I ask. After I get the answer, I try to turn it into something reusable - a short note, a test, or a clearer comment - so the next person does not have to ask the same question. To me, being self-directed does not mean struggling silently; it means doing enough work first that the question moves the team forward.

**Additional information:** Do not say “I figure everything out myself.” Seniors want independence, not invisible wasted time.

### Question 5.4 - Written communication

**Question:** “How do you write so a senior can review your work in five minutes?”

**Answer:** I try to make the intent obvious before the reviewer opens the diff. At the top of a PR I want three things: what changed, why it changed, and how I tested it. If there is a risk or migration step, I put that there too. I keep the diff as single-purpose as I can, because a 200-line change that does one thing is easier to reason about than the same change mixed with formatting and unrelated cleanup. My commit messages explain intent rather than just saying “update code”, and that matters even more in a setup where conventional commit messages can feed semantic versioning. For a data change I would include the query or a small before-and-after sample; for a UI or workflow change I would include the smallest screenshot or reproduction steps that prove the behaviour. The goal is that a senior can understand the decision and the risk in the first minute, then spend the remaining time reviewing the implementation instead of reconstructing the problem from the code. Good writing reduces review time because it exposes the system model up front.

**Additional information:** Avoid “I am a strong communicator.” Name the artifact and the habits that make review faster.

### Question 5.5 - Why Advantage

**Question:** “Why this role, and why you, over another strong student?”

**Answer:** What stands out to me is that this is not a generic software internship where the main goal is to close feature tickets. The role is about taking manual or inconsistent technical work and turning it into something tested, observable, and repeatable while learning from senior engineers. That is the part I genuinely like. I have already worked on the same kinds of problems at smaller scale: an unattended Postgres ingestion pipeline, booking and payment state that has to stay consistent, and a real-time AI product where latency and failure visibility matter. I also use AI tools every day, but I am comfortable challenging their output and debugging the actual system instead of treating the model as the source of truth. I do not already have production experience with every tool in the posting - pgTAP, bats, Datadog - and I would not pretend I do. What I can bring is the adjacent mental model, a habit of learning quickly, and the instinct to turn what I learn into tests and automation so the next change is safer. That combination is why I think I would be useful here quickly.

**Additional information:** Keep this specific to modernization, repeatability, testing, observability, senior engineers, and AI fluency. Do not spend the answer praising the company website.

## Gaps to close before the interview

- **pgTAP:** SQL-native tests that run against Postgres itself, including assertions on tables, constraints, views, and SQL functions. Honest answer: “I haven’t used pgTAP in production. I understand it as in-database testing with TAP-style SQL assertions, so I’d start by testing the constraints and one important function, then run that suite against a clean database in CI.”
- **bats:** Bash Automated Testing System. Know `@test` blocks and assertions for exit status, stdout/stderr, and script side effects. Honest answer: “I haven’t shipped bats tests. My mental model is that it unit-tests the shell glue - exit codes, output, and side effects - which is useful here because scripts are part of the deployment and data pipeline.”
- **Datadog / Sentry:** Metrics versus traces versus logs; Sentry for exception context, breadcrumbs, and releases; Datadog for metrics, logs, APM/traces, dashboards, and alerting. Honest answer: “I haven’t run either in a production team. I have done stage-level latency logging, and I understand the model: instrument the user-impacting path, keep the logs structured, and alert on sustained impact rather than every individual exception.”
- **Semantic release:** Conventional Commits drive version bumps and changelogs: `fix` -> patch, `feat` -> minor, and `BREAKING CHANGE` -> major. Honest answer: “I’ve used GitHub Actions and automated deploys, but not semantic-release itself. I understand the commit-message-to-version contract, and I like it because the release decision becomes deterministic and reviewable instead of manual.”

## Night-before checklist

- Re-run Q1.1, Q3.1, Q3.2, and Q4.6 out loud, time them once, and make sure each has a concrete tradeoff.
- Whiteboard the Hypixel schema once: item/time snapshots, main index, ingestion -> analysis, then the 10x answer.
- Skim one pgTAP and one bats example; know the mental model and an honest bridge to tools already used.
- Prepare two questions: what manual process they want codified first, and what usually gets AI-generated code rejected in review.

Final rule: sound like a student who understands what he built, can critique his own decisions, and knows how to learn the missing pieces.
