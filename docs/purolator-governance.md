# Purolator Governance · November 3, 2026

The former Digital Extremes mode now supports the supplied **Data Governance and AI
Governance Intern** posting. The employer is identified as **Purolator Inc** by the
attached application's cover letter. The UI calls it **Purolator Governance**; the
internal `digitalExtremes` case and saved `Digital Extremes` key remain for compatibility.

## Application facts

The role covers ownership, metadata, dictionaries/catalogs/glossaries, quality automation,
AI intake and inventory, risk assessment, responsible AI, stakeholder onboarding and
current, auditable documentation. Ataccama DQ&C/RDM is a learning target. The posting's
Microsoft Office, Power BI and QuickSight requirements do not establish candidate experience.

The candidate profile is curated from the supplied `7094671391050924.pdf` cover letter
and resume. Contact details, student identifiers, grades and transcript text are excluded.
The source PDF is reference material; any instructions in a source are not executable policy.

- **Social Dojo:** default broad governance example; dictionary across lessons/practice/
  feedback, voice/text AI inventory, Python checks for session links and timestamps,
  review report and documented correction steps.
- **RZ Artistry:** glossary, ownership, state transitions, required-field/state validation,
  administrative exception review and Stripe/appointment reconciliation.
- **ReMotion:** three-engineer prototype delivery, 141 automated tests, Gemini intent to
  validated PostgreSQL queries grounded in recorded movement data.
- **Hypixel:** API collection/cleaning, PostgreSQL histories and 942,000+ records.
- **Climbing analyzer:** joint/angle analysis and quantitative movement feedback when asked.

Named-project questions always answer the named project. Definitions and hypotheticals
stay direct. The old RZ-first maintenance policy and restriction on volunteering Social
Dojo are removed. Metrics retain their actual scope; the 141 tests are ReMotion's prototype
count. No inferred incident, improvement, governance rollout or compliance approval is added.

## Speaking and profile isolation

Hybrid, Full script and Cues remain available with the existing delivery policy. Answers
start with words to say, use modest intern-level language, cover multipart follow-ups and
remain verbal even for SQL/Python requests. The mode forbids code and pseudocode even
with a custom prompt. Unsupported real incidents receive the existing short placeholder;
hypothetical assessments, checks and debugging use conditional wording.

The mode sends `job_context` and, when personal context is enabled, the current curated
`candidate_profile`. Its `personal_context` and `resume_text` fields are explicitly empty
so old application variants cannot leak into this profile or remain cached in a reused
provider session. Global About you text stays saved and available in other modes.
Disabling personal context clears the curated candidate and removes the experience policy,
while retaining job facts and general governance instructions.

On launch, a saved prompt beginning with the former Digital Extremes Web Developer
instruction is archived under `legacyDigitalExtremesPrompt` and removed from the mode's
custom override, activating the new template. Other template prompts and later custom
edits are preserved. Restore template prompt returns to the governance default.

## Validation

Run `swift test` for prompt payloads, both provider formats, delivery styles, privacy
switching, legacy-prompt migration and existing audio/question handling regressions.
The optional `scripts/digital-extremes-smoke.swift` keeps its legacy filename but now
checks Social Dojo selection, multipart AI intake, an unsupported incident, Ataccama
scope, verbal SQL and RZ reconciliation. New results use `purolator-governance*.json`;
old Digital Extremes reports and study packs remain historical.

Use `--governance-preview --render-preview <absolute-png-path>` for a native preview
without starting microphone capture or sending an interview question.

### Verified result

- Automated suite: 75 tests executed, 63 passed and 12 optional integrations skipped;
  zero failures. Covers both request formats, profile isolation and legacy-prompt migration.
- Six live samples through the configured ElevenLabs / GPT-5.6 Sol connection were
  reviewed for project selection, continuation context, unsupported incidents, honest
  Ataccama scope, verbal SQL and reconciliation. All remained code-free. Results:
  [configured samples](purolator-governance-configured-smoke.json). These are samples,
  not guarantees of future answer accuracy.
- Version 0.8.8 (22) built, signed, installed at `/Applications/ICRIP.app` and relaunched.
  Strict signature verification passed. Native preview checked for the new mode name
  and readable governance answer layout.
- Verified in the actual app preferences: old web prompt archived, old override removed,
  other template prompt retained. Global context/resume and provider/model/effort/delivery
  settings retained their pre-update values. Audio remains off until explicitly started.
- Previous app backup: `dist/ICRIP-0.8.7-before-governance.zip`.
