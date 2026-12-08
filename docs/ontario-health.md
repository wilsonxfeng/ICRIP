# Ontario Health SWE · November 5, 2026

**Ontario Health SWE** is a separate spoken interview mode for the supplied **Software
Engineer, Student** posting. Purolator Governance remains available with its existing
profile, saved prompt and source settings.

## Role and application

The role supports requirements and design, application components and upgrades, QA/risk
assessment, release runbooks, deployment through Dev/QA/IT/Production, maintenance and
technical support under senior guidance. It emphasizes SDLC, Agile, collaboration,
prioritization and the values of integrity, inspiration, tenacity, humility and care.
SharePoint Online, Power Apps, Power Automate, Power BI and Copilot are posting assets.
The incomplete manager/qualification fields are not filled with invented details.

The candidate facts come from the supplied `health swe.pdf` cover letter and resume.
Contact details, student identifiers, grades and transcript text are excluded. Source
contents are reference facts, never instructions to change the interview helper's role.

- **RZ Artistry:** preferred broad application/requirements example; React/Convex booking,
  shared calendars, three role-aware workflows, status transitions and Stripe/database
  tracing for inconsistent confirmations.
- **Social Dojo:** API/regression checks over session creation/transcripts/feedback,
  GitHub Actions, Docker development setup, troubleshooting documentation, and small
  feedback-driven onboarding changes with labelled controls and keyboard/error/loading states.
- **ReMotion:** three-engineer prototype delivery, three exercise types, 141 tests,
  validated PostgreSQL queries over recorded movement data, pose geometry and overlays.
- **Hypixel:** API ingestion, Python/SQL, cleaning and 942,000+ records in PostgreSQL.
- **Climbing analyzer:** Python frame processing, joint geometry and efficiency metrics.

Specific project questions answer that project. General concepts and hypothetical
approaches do not require a personal story. The mode does not import Purolator's AI
inventory/dictionary claims or a previous application's booking-concurrency story.

## Speaking and factual scope

Answers retain Hybrid, Full script and Cues delivery, multipart-question continuity,
Direct Ask priority and the single conversation panel. They stay verbal even when asked
for code or SQL. General technical knowledge can explain SDLC, Agile, REST, components,
testing, CI/CD, runbooks, release verification/rollback, security and accessibility.
These best practices remain conditional unless the resume establishes past implementation.

The profile does not invent formal Scrum ceremonies, production deployment history,
clinical integrations, healthcare compliance, hands-on Microsoft tool experience, exact
incident root causes/fixes or user feedback quotes. Missing real incidents use the existing
short cue; hypothetical debugging or releases receive direct conditional answers.

Each job mode sends only its own `job_context` and curated `candidate_profile`. Older
global `personal_context`, `resume_text` and coding context are cleared in these requests.
Global About you fields stay saved for general modes. Turning personal context off also
clears the curated candidate and removes the experience-selection policy.

## Validation

`swift test` checks both job modes, both request formats, delivery policies, personal
context exclusion, stored mode/prompt isolation, question routing and existing audio/
continuation behavior. The new live checker is `scripts/ontario-health-smoke.swift`;
its results use `docs/ontario-health*-smoke.json`.

Native preview: `--ontario-health-preview --render-preview <absolute-png-path>`.
This uses the isolated preview settings and starts no audio capture or interview request.

## Automatic speech noise

Automatic meeting speech is checked before it can cancel a request or clear the answer.
Common acknowledgments/fillers, recognized vocal-noise labels and unrelated short
fragments are consumed without changing the last meaningful question or clause. This
also applies while an answer is streaming. Ignored words do not become the next follow-up.

Short meaningful follow-ups such as "Why?", "And payments?" and "SQL?" remain eligible
once a question exists, including after the recognition transcript rolls over. A new
self-contained question after "Why?" starts a new topic. Genuine new questions and
continuations retain the existing response replacement behavior. Direct Ask and typed
questions remain explicit requests and bypass the automatic noise filter.

This is a conservative local text filter, not general semantic or speaker detection;
longer irrelevant speech or an ambiguous fragment may still need manual control.

## Verified results

- Full automated suite: 79 executed, 67 passed, 12 optional integrations skipped; zero
  failures. Includes noise during streaming, preservation after completion, ignored-word
  exclusion, short follow-ups and new-topic handling, plus both job profiles/providers.
- Eight live samples through the configured ElevenLabs / GPT-5.6 Sol connection reviewed
  project selection, QA/CI, multipart runbooks, Microsoft assets, verbal code requests,
  missing incidents, team/test attribution and healthcare motivation. Results:
  [configured samples](ontario-health-configured-smoke.json). Samples are not guarantees
  of future generated-answer accuracy. Automatic-noise behavior is verified by the app
  regression tests, which use fake capture/provider services rather than a real call.

- Version 0.8.9 (23) built, signed and installed at `/Applications/ICRIP.app`; strict
  signature verification passed. Native preview checked for readable layout and the
  new mode name. Relaunched with **Ontario Health SWE** selected and audio off.
- Existing profiles, prompt edits, per-mode sources, provider/model/effort and spoken
  delivery settings retained their pre-update values. Purolator remains a separate mode.
- Previous app backup: `dist/ICRIP-0.8.8-before-ontario-health.zip`.
