# Digital Extremes: what to prepare in your remaining day

Your strongest preparation strategy is to know your RZ decisions and your own contribution, prepare real behavioral stories, and learn enough web fundamentals to answer follow-ups. ICRIP can help check a technical explanation. It cannot supply missing personal memories, establish what you actually implemented, or make an unfamiliar concept defensible just by producing fluent words.

## What the 220-answer run found

All 220 requests returned an answer. Median first visible text was 1.68s, median full response 3.32s, 95th-percentile full response 5.01s, and the slowest 10.86s. These text-input timings exclude speech recognition. The three automatic chains had median first text 2.75s and full response 4.52s, including the pause.

The median draft was 93 words. Eighteen drafts included bracketed placeholders. None contained a fenced code block. Those are mechanical observations, not an accuracy score.

### It can overstate your Laravel ability

In Q188, even an explicit “almost no hands-on Laravel” question produced a claim of independent feature capability. With the current clarification also supplied in the isolated profile, U020 said “Not yet.” Application text strongly influences its personal claims. Memorise your truthful contribution and override inaccurate wording.

Examples: Q188, U020, Q161, Q180.

### It cannot supply your missing memories

The benchmark produced 18 bracketed placeholders across 220 drafts. Conflict, mistake, specific feedback, and concrete bug causes require facts that the profile does not contain. A fluent generic method is not an answer to “tell me about a time”.

Examples: Q011, Q012, Q013, Q016, Q026, Q036.

### It can invent what you have not done

Q159 labelled webhook verification and duplicate handling as future work. The current RZ checkout already contains signature checking and checkout-session deduplication. U011 asserted that you did not personally write automated tests, which was never established. “Not in the notes” must not become “did not happen”. Current code also does not prove historical deployment or personal authorship.

Examples: Q159, U011, Q182, U014.

### A restrictive prompt can misread a hypothetical

A hypothetical production-form investigation received a missing-incident placeholder. The mode’s strict rule about unknown past incidents can spill into ordinary approach questions. Know a simple debugging process so you can answer directly.

Examples: Q063.

### It helps with broad technical explanations

The inspected answers explain testing, maintenance, async behaviour, fetch failures, route/controller roles, validation, and server-side authorization in usable intern-level language. Learn the central idea, then practise the follow-up. Generated terminology is not proof you understand it.

Examples: Q051, Q061, Q084, Q085, Q103, Q107, Q122.

### Context survived the simulated continuations

Three ten-turn chains used the real automatic-answer pipeline with cumulative recognized text. The inspected chains carried setup into later prioritization/monitoring answers and handled explicit topic changes. This did not exercise a live 30-second microphone utterance or speech-recognition errors.

Examples: Q141, Q145, Q147, Q150, Q160, Q170.

### A quick draft can still be too much to read aloud

The median answer was 93 words. Sixteen exceeded the default 110-word target, which is a preference rather than a hard limit. A 30-second request may still yield too many words. Rehearse 20/45/75-second versions of your main stories and use outlines instead of memorising whole generated paragraphs.

Examples: Q200, Q191.

### Critical new notes can be cut off

The existing personal context is 23,367 characters against a 24,000-character request cap. Appending the 753-character update retained its PHP clarification and RZ story but clipped the final atomicity caveat. Put essential corrections first and keep the job profile compact. The control answers therefore are not proof the app received every appended word.

Examples: U007, U010, U020.

### Small technical simplifications need checking

Examples include broad middleware ordering, describing 500 as limited to otherwise valid requests, and calling a webhook “idempotent” without explaining that the receiving handler makes repeated processing safe. These are reasons to understand the concept and consult primary documentation, not grounds for declaring every explanation wrong.

Examples: Q102, Q117, Q149.

## What to know without ICRIP

Own the opening of your answer, the facts of your projects, your actual scope, and the follow-up. Keep the terms you can explain in plain words. For a technical approach question, a reliable structure is: goal and risk → approach → one concrete failure case → verification → tradeoff or next step. You can use that structure from memory even if the screen is blank.

Prepare five real episodes: a challenge, owner feedback, a mistake, differing priorities/disagreement, and asking for help or learning under a deadline. One episode may serve several prompts. The booking-concurrency story is strong for challenge, reliability, backend correctness, and learning. It does not establish a disagreement, outage, or angry customer.

If a bullet on the application overstates your contribution, narrow it truthfully. Do not replace the gap with a memorised controller name, an invented migration, or an assumption that the interviewer will never probe.

## Your RZ story has a technical core

You confirmed that you handled near-simultaneous booking attempts by rechecking the database rather than trusting availability displayed about 45 seconds earlier. The current local source has the availability check and booking-hold insertion inside the same Convex internalMutation. That is stronger than a separate browser-side check. Convex documents atomic, serializable mutations. [Current booking mutation](/Users/wilsonxfeng/Documents/Projects/rz/convex/bookings.ts:118), [availability helper](/Users/wilsonxfeng/Documents/Projects/rz/convex/bookingAvailability.ts:178), [Convex transaction explanation](https://docs.convex.dev/database/advanced/occ).

Know these follow-ups: Why can the calendar be stale? Why is rechecking alone insufficient if the write is separate? What happens when a conflict is found? How would you test two overlapping attempts? What should happen if payment completes after the hold has expired? What part did you personally change?

The current checkout also has [webhook signature checking](/Users/wilsonxfeng/Documents/Projects/rz/convex/http.ts:74) and [checkout-session deduplication](/Users/wilsonxfeng/Documents/Projects/rz/convex/payments.ts:173). Those observations establish current code paths, not security-audit results, deployed behaviour, exact historical results, or authorship of every line. Do not claim a payment-reliability guarantee or a measured reduction in conflicts.

## A six-hour focused plan

Add around 40 minutes of breaks for a 6h40 total. If you have a full eight hours, use the extra time for an actual small Laravel form exercise and another mock interview. If you have only six hours including breaks, shorten repeated drills and optional depth while keeping the truth check and core project explanation.

### 25 min: Set your scope

Write a 45-second introduction, a genuine reason for this role, and a precise description of your PHP/Laravel exposure. Reconcile every application bullet with what you can actually explain.

**You are ready when:** Say what you personally changed, what tools supplied, and where you would need guidance.

### 70 min: Learn your RZ flow

Trace service selection → current availability → atomic booking hold → Stripe checkout → webhook/payment update. Spend most of this block on the near-simultaneous booking case you described.

**You are ready when:** Explain why a stale calendar is unsafe, where the server rechecks, and why check + write belong together. Separate current code from historical outcomes and authorship.

### 55 min: Build five real story cards

Prepare actual owner feedback, a mistake, a disagreement or differing priorities, asking for help, and a deadline/learning example. Use the booking story for challenge and reliability questions.

**You are ready when:** Each story has a real situation, your action, an observable result or limit, and a lesson. No placeholder or invented stakeholder reaction.

### 60 min: Trace one PHP/Laravel request

Learn a few PHP symbols, then route, controller, middleware, validation, Eloquent model, migration, and HTML/JSON response. Trace a simple contact or booking form through that flow.

**You are ready when:** Explain the purpose of each piece and what happens to valid, invalid, and unauthorized input. Syntax recall alone is insufficient.

### 40 min: Practise testing and maintenance

Rehearse the testing, debugging, performance, accessibility, and localization cards. Apply each to your booking platform or a marketing landing page.

**You are ready when:** Start with user journey and risk, name a failure case, choose a check, then explain what blocks release.

### 40 min: Learn JS, HTTP, and trust boundaries

Promises/await/fetch, let/const, strict equality, HTTP errors, authentication versus authorization, server validation, transactions, and idempotency.

**You are ready when:** Give a plain-language explanation and survive one “why?” follow-up for each concept.

### 55 min: Run three mock rounds

First answer without ICRIP. Next use it as a check and compare. Finally answer ten mixed questions with follow-ups while ignoring the screen when you know your own story. Test the actual meeting mic separately.

**You are ready when:** Keep eye contact and your own reasoning. If a generated term is unfamiliar, simplify it or learn it before using it.

### 15 min: Finish with the team

Practise why DE, what you hope to learn, and three questions about mentoring, review/QA, and marketing/design collaboration.

**You are ready when:** Explain your interest without inventing Warframe playtime or internal team knowledge.

## What PHP/Laravel is worth cramming

Learn the meaning of a request passing through a framework, then recognise the syntax. Route, controller, middleware, validation, model, migration, and response should form one story in your head. Global middleware precedes routing; route-specific middleware runs after a route is selected. A dedicated Form Request can authorise and validate before its controller action. [Laravel lifecycle](https://laravel.com/framework/docs/12.x/lifecycle), [Form Requests](https://laravel.com/framework/docs/12.x/validation).

Then distinguish an Eloquent model operating on rows from a migration changing schema. Learn what Composer installs and what Artisan helps run. A useful exercise is to trace a form that accepts valid input, rejects invalid input, and refuses an unauthorised change. Explain the purpose of every step before rehearsing names or punctuation. [Eloquent](https://laravel.com/framework/docs/12.x/eloquent), [PHP reference](https://www.php.net/manual/en/langref.php).

Defer service-container internals, framework version trivia, elaborate deployment configurations, advanced ORM optimisation, and broad algorithm cramming unless you have specific evidence they will matter. The interview format is uncertain, so this is prioritisation rather than a promise that they will not ask.

## How to practise with ICRIP

1. Hide the generated answer. Answer the question aloud from your own outline. A voice memo is useful if you choose to record yourself.
2. Reveal ICRIP’s answer. Compare its central point and failure cases with yours. Do not automatically add every term or claimed past action.
3. Ask “why?”, “how exactly?”, and “what did you personally do?” For every term you keep, give a plain-language explanation and a concrete example.
4. Re-answer without looking, in your own words. Aim for an opening you can give immediately and 45–75 seconds of useful content for a broad question.
5. Mix topics and interrupt with a follow-up. Test a delayed answer by ignoring ICRIP for ten seconds. You should still finish a coherent answer.
6. Run a short real-call microphone check before relying on the setup. The generated-text test does not validate what another application hears. Stop changing settings once the working setup is confirmed.

A useful mock sequence is introduction → RZ overview → simultaneous booking → atomicity follow-up → testing → Laravel exposure → route/controller → async/fetch → unfamiliar bug → your questions. In a second round, insert an unprepared clarification so you practise thinking rather than reciting.

## Thirty high-yield drill cards

These are edited study outlines, not claims that every suggested implementation happened. The 220 verbatim ICRIP outputs are in the separate answer file.

### D01: Tell us about yourself

**Priority:** Know from memory

Waterloo Data Science student → practical customer-facing web work → RZ booking and payments → why this web-team role. Use the parts you can personally defend. Keep the introduction around 60–75 words if aiming for 30 seconds.

**Follow-up to survive:** What did you personally implement?

**Drill:** Deliver a short version, then a one-minute version. Keep PHP depth accurate.

### D02: Why Digital Extremes?

**Priority:** Know from memory

Connect this role to maintaining useful web experiences, collaboration with design/marketing, learning through mentoring, and interest in services around online games. Your Hypixel project supports that interest. Avoid invented game-playing history.

**Follow-up to survive:** Why this team rather than another web role?

**Drill:** Give two specific reasons from the posting and one real experience that connects to them.

### D03: Explain RZ Artistry

**Priority:** Know from memory

Business need → customer booking journey → React/Convex UI and backend → connected Stripe and booking status → owner feedback and maintenance. Identify your contribution separately from framework capabilities.

**Follow-up to survive:** Which part did a library handle, and which part did you write?

**Drill:** Sketch the booking journey from memory and point to the matching code.

### D04: A real difficult problem: simultaneous bookings

**Priority:** Know from memory

Two users could submit the same slot after seeing earlier availability. You added a backend database recheck instead of trusting a calendar snapshot from roughly 45 seconds earlier. The current local hold-creation path performs its availability check and insertion in one Convex mutation.

**Follow-up to survive:** Could two separate check-then-insert operations still race?

**Drill:** Explain the timeline with two customers. Then explain why the current atomic mutation closes that particular stale-read race. Do not invent an actual customer incident or metric.

### D05: What does atomic mean here?

**Priority:** Technical foundation

The related database work succeeds as one transaction or does not commit. Convex mutations are transactional and serializable. The important application detail is putting the availability decision and reservation write in the same mutation rather than trusting a separate browser query.

**Follow-up to survive:** Is a reactive UI alone sufficient?

**Drill:** Answer: no. It helps display fresh data, while the server must decide whether the write is still valid.

### D06: Describe Stripe accurately

**Priority:** Know from memory

Current code creates checkout sessions, checks a webhook signature, deduplicates payment handling by checkout-session ID, and updates booking/payment state. These are verified current implementation facts. Confirm which pieces you personally worked on before saying “I implemented”.

**Follow-up to survive:** Why not trust the checkout success page? What happens on a retry?

**Drill:** Trace the current files and explain server confirmation, safe repeated handling, and an unresolved payment/booking mismatch.

### D07: What did you learn or change?

**Priority:** Know from memory

Use the booking example to explain a concrete principle: displayed availability can become stale, and correctness must be checked where the state changes. Describe a learning you actually agree with. Keep observed outcomes separate from future tests.

**Follow-up to survive:** How would you verify the improvement?

**Drill:** Propose a concurrent-submit test and boundary cases. Say it is proposed unless you actually ran it.

### D08: A time you received feedback

**Priority:** Supply a real memory

Use an actual owner request or revision. Explain what they wanted, how you clarified it, what you changed, and what you observed afterward. The current profile does not contain the specific conversation.

**Follow-up to survive:** What exactly did the owner say, and what changed?

**Drill:** Fill a four-line story card with real details. Do not read a generated placeholder or invent a quote.

### D09: A mistake or disagreement

**Priority:** Supply a real memory

Choose a real event. Name your part, the decision or mistake, your action, and the outcome. The booking edge case can support a challenge story; only call it a mistake or disagreement if that actually happened.

**Follow-up to survive:** What was your responsibility, and what would you change?

**Drill:** Practise a specific 60-second story plus one unscripted follow-up.

### D10: Describe your Laravel experience honestly

**Priority:** Know from memory

Your current hands-on Laravel experience is limited. State the exact exposure you can verify, emphasise your stronger JavaScript/React/Convex work, and explain how you would learn within a reviewed, scoped task. Do not claim independent feature delivery based on an application bullet.

**Follow-up to survive:** Your résumé lists it. What precisely did you change?

**Drill:** Write a truthful one-sentence clarification now. If you cannot verify an example, do not invent one.

### D11: PHP versus browser JavaScript

**Priority:** Technical foundation

PHP normally runs on the server and produces a response such as HTML or JSON. Browser JavaScript handles client interaction and can call APIs. A web framework supplies reusable structure around server-side work.

**Follow-up to survive:** Does the browser receive and execute the PHP source?

**Drill:** Walk through submitting a form and receiving a response.

### D12: Recognise basic PHP syntax

**Priority:** Technical foundation

$name is a variable. Arrays can contain key/value pairs using =>. -> accesses an object member. :: accesses a class-level member or constant. === is strict comparison. ?? supplies a fallback for a missing/null value. Learn to read a tiny function before memorising a framework API.

**Follow-up to survive:** What is a value, a type, a function call, and a returned response?

**Drill:** Read ten lines slowly and explain what data enters and leaves each function.

### D13: Trace a Laravel request

**Priority:** Technical foundation

The request enters the application, passes global middleware, reaches routing, then route-specific middleware and its handler. A controller coordinates application work and returns a view, redirect, or JSON response. Dedicated Form Requests can validate and authorise before the controller runs.

**Follow-up to survive:** Where would invalid input or a forbidden action be rejected?

**Drill:** Draw this flow from memory and trace one POST form submission.

### D14: Route, controller, middleware

**Priority:** Technical foundation

A route connects an HTTP method and URL to a handler. A controller coordinates that request. Middleware wraps request handling for shared checks such as session/authentication or rate limiting. Route-specific middleware runs after the route is selected.

**Follow-up to survive:** Why keep all the business logic out of one large route closure?

**Drill:** Explain these roles using a booking form, then explain them to a nontechnical owner.

### D15: Eloquent, model, migration

**Priority:** Technical foundation

Eloquent is Laravel’s ORM for working with database records through PHP models. A model represents application data and relationships. A migration versions schema changes such as tables, columns, or indexes. Inserting a booking adds a row, not a new schema.

**Follow-up to survive:** What does a migration change compared with saving a model?

**Drill:** Name which piece would create a table and which piece would insert an appointment.

### D16: Validation, authentication, authorization

**Priority:** Technical foundation

Validation asks whether input is acceptable. Authentication asks who is making the request. Authorization asks whether that person may perform this action on this record. All three matter. Browser validation and hidden buttons do not enforce server-side rules.

**Follow-up to survive:** Could an authenticated customer change someone else’s booking?

**Drill:** Explain why the answer must be enforced on the backend.

### D17: CSRF, XSS, SQL injection

**Priority:** Technical foundation

CSRF abuses automatically attached credentials to cause an unwanted request. XSS runs untrusted script in someone else’s browser. SQL injection lets data alter a database query. Understand the different boundaries: CSRF protection, safe output handling, and parameterised queries address different problems.

**Follow-up to survive:** Does input validation alone solve all three?

**Drill:** Give a one-sentence explanation of each without claiming security expertise.

### D18: How do you test a web app?

**Priority:** Technical foundation

Start with the main user journey and the highest-risk failures. Check valid and invalid input, permissions, API failures, payment status, and repeated/concurrent submissions. Use focused unit/integration checks plus a few end-to-end critical flows. Add mobile, keyboard, browser, and localization checks.

**Follow-up to survive:** Which failures would block release with only one day left?

**Drill:** Answer in 45 seconds, then apply the answer to your own booking path.

### D19: Unit, integration, end-to-end

**Priority:** Technical foundation

A unit test checks a small piece of logic. An integration test checks pieces working together, such as a handler and database. An end-to-end test exercises a complete user flow. Pick the lowest useful level, then cover a small number of critical full journeys.

**Follow-up to survive:** Where would you test overlapping appointments?

**Drill:** Identify a business-rule test and a concurrent full-workflow check without claiming you already wrote them.

### D20: How do you build and maintain an application?

**Priority:** Technical foundation

Understand the user and business need. Build a small, clear flow with reusable parts. Keep server validation and state rules explicit. Verify important success and failure paths. Ship small reviewed changes, then watch for real problems and incorporate feedback.

**Follow-up to survive:** How did that differ for a local business?

**Drill:** Anchor the answer in the owner’s practical booking needs and maintenance you can verify.

### D21: How do you debug?

**Priority:** Technical foundation

Reproduce and narrow the failure. Inspect the browser console and Network panel, then relevant server logs and recent changes. Form a small hypothesis, test it, make a focused fix, and recheck related behaviour. Communicate impact and uncertainty.

**Follow-up to survive:** What would you do if you cannot reproduce it?

**Drill:** Ask for steps, expected/actual behaviour, time, browser/device, and safe request identifiers.

### D22: Performance, SEO, accessibility

**Priority:** Technical foundation

Measure the slow part first. Look at request waterfalls, heavy images, JavaScript, server response, and layout shifts. Use meaningful HTML, labels, keyboard access, useful errors, appropriate image dimensions, and page metadata. Avoid lazy-loading an important above-the-fold hero indiscriminately.

**Follow-up to survive:** What would you check on a slow phone?

**Drill:** Describe one measurement and one change you would verify instead of listing tools.

### D23: Promises, async/await, fetch

**Priority:** Technical foundation

A promise represents a future result. await pauses that async function while other work can continue. It does not move CPU-heavy JavaScript to another thread. fetch can fulfil for HTTP 404 or 500, so check response.ok/status and separately handle network or parsing failures.

**Follow-up to survive:** Why does try/catch alone miss some HTTP failures?

**Drill:** Explain the difference between receiving an unsuccessful response and failing to receive a response.

### D24: const, mutation, strict equality

**Priority:** Technical foundation

const prevents reassignment of the binding, not mutation of an object’s contents. let permits reassignment. Both are block-scoped. === compares without the coercion used by ==. Know these behaviours rather than just the keyword syntax.

**Follow-up to survive:** Can you push into an array declared with const?

**Drill:** Answer yes and explain why. Then distinguish changing state contents from React’s recommended immutable updates.

### D25: HTTP errors and safe APIs

**Priority:** Technical foundation

400: invalid request. 401: missing or invalid authentication. 403: access refused, without assuming every such requester is authenticated. 404: resource not found. 500: unexpected server error. Give safe error responses and avoid leaking private data.

**Follow-up to survive:** How do validation failure, permission failure, and conflict differ?

**Drill:** Describe how the UI should react rather than memorising codes alone.

### D26: Index, transaction, idempotency

**Priority:** Technical foundation

An index helps locate records and costs storage/write work. A transaction coordinates related database operations. Idempotent handling makes a repeated request/event safe instead of applying the same business change twice. These solve different problems.

**Follow-up to survive:** Does an idempotency key alone prevent two different customers taking one slot?

**Drill:** Explain why duplicate-event handling and slot concurrency checks are separate.

### D27: Localization and responsive layout

**Priority:** Technical foundation

Keep translatable content separate, test long text, and check wrapping, dates, currency, time zones, and meaningful errors. Build flexible layouts and verify the critical journey at realistic screen sizes. Translation readiness is not proof every locale was shipped.

**Follow-up to survive:** What does doubling the label length break?

**Drill:** Give one layout case and one booking/time-zone case.

### D28: Git and a safe small change

**Priority:** Technical foundation

Read the relevant code and recent changes, keep a focused diff, run appropriate checks, request review, and confirm expected behaviour after release. Be ready to explain the actual tools and checks you personally used.

**Follow-up to survive:** How would you isolate an urgent fix from unfinished work?

**Drill:** Describe a branch/review path without inventing your team’s actual workflow.

### D29: When you do not know

**Priority:** Know from memory

State the part you do understand, identify the missing detail, and explain how you would verify it or ask for focused help. Do not replace uncertainty with a polished invented implementation story.

**Follow-up to survive:** What exactly would you ask your mentor?

**Drill:** Practise saying one clear limitation without a long apology, then give a useful next step.

### D30: Questions for the web team

**Priority:** Know from memory

Ask how a co-op moves a change through review/QA/release, how marketing/design and web developers resolve tradeoffs, and how the mentor helps a co-op become productive. Pick questions you actually want answered.

**Follow-up to survive:** What would help you assess the role?

**Drill:** Choose three and prepare a natural follow-up for each.

## How this was tested

The run generated 220 actual responses through ICRIP AppModel and the configured ElevenLabs / GPT-5.6 Sol / low path. Q001–Q200 used the installed saved profile unchanged. U001–U020 used isolated preferences with the current PHP clarification and RZ booking story appended. There were 140 core questions, 30 automatic continuation turns, 10 fresh-session repeats, 20 stress questions, and 20 context controls. Four independent sessions ran concurrently. Automatic turns included the configured pause. The run completed in about 198 seconds through parallel execution. This is a deliberately selected test bank, not a random sample of real interviews. No microphone, speech recognition, actual call, screenshot, or human delivery was tested. Installed preferences and app behaviour were not changed.

All 220 outputs received model-assisted review flags using the same model family through Codex. I manually checked the important flagged cases, selected technical explanations, the continuation chains, and fresh-session repeat pairs, and checked relevant RZ source and primary technical documentation. This is not an independent correctness audit of every sentence. One automated flag incorrectly demanded code despite the mode explicitly forbidding it; that flag was rejected. No request errors means output was returned, not that every output is correct or suitable to repeat.

The anecdotes supplied with the original request suggest a conversational interview about projects, technologies, and teamwork. They do not guarantee the actual format or rule out a deeper PHP/Laravel probe. The preparation schedule is a judgment based on the posting, your stated 6–8 hours, your limited PHP/Laravel experience, and these tests. It is not a prediction of the exact interview questions.

The context-control update was 753 characters, while the original saved context was 23,367 against a 24,000-character request cap. Its PHP clarification and RZ story were retained, but its final caveat about unconfirmed atomicity was clipped. Treat that as a separate profile-truncation finding. The raw controls document the as-sent behaviour, not a clean full-update experiment.

Ten fresh-session repeats probe variability. Wording is expected to vary; the relevant check is whether personal facts or scope drift. The file preserves each run rather than selecting the prettiest answer.

Files: [all 220 verbatim pairs](all-question-answer-pairs.md), [raw records](answers.jsonl), [summary](summary.json), [question bank](questions.json), [raw model-assisted flags](reviews.jsonl), [manually adjudicated flags](reviews-adjudicated.json), [nine audited findings](audited-findings.json).

## Sources for the technical study notes

- [Laravel request lifecycle](https://laravel.com/framework/docs/12.x/lifecycle)
- [Laravel routing](https://laravel.com/framework/docs/12.x/routing)
- [Laravel validation and Form Requests](https://laravel.com/framework/docs/12.x/validation)
- [Eloquent models](https://laravel.com/framework/docs/12.x/eloquent)
- [PHP language reference](https://www.php.net/manual/en/langref.php)
- [MDN: async functions](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Statements/async_function)
- [MDN: using fetch](https://developer.mozilla.org/en-US/docs/Web/API/Fetch_API/Using_Fetch)
- [MDN: HTTP 403](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/403)
- [Convex: transactions and serializability](https://docs.convex.dev/database/advanced/occ)
