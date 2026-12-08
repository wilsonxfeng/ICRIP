#!/usr/bin/env python3
"""Prepare a fresh, resumable full-script run while preserving the original benchmark."""
import json, shutil
from pathlib import Path
base=Path('docs/interview-stress'); archive=base/'baseline-0.6.0'
if not archive.exists():
 archive.mkdir()
 for p in list(base.iterdir()):
  if p==archive:continue
  if p.is_dir():shutil.copytree(p,archive/p.name)
  else:shutil.copy2(p,archive/p.name)
questions=json.loads((archive/'questions.json').read_text())
prep=json.loads((archive/'prep.json').read_text())
for q in questions:q['delivery']='Full script'
card_prompts=[
'Tell us about yourself and why this web co-op fits you.',
'Why do you want to work on the Digital Extremes web team?',
'Tell me about the RZ Artistry project and your role.',
'Tell me about a difficult technical edge case you personally handled at RZ Artistry.',
'What does atomic mean in the current RZ booking implementation, and why does it matter?',
'How does the current RZ Stripe checkout connect payments and appointments? Distinguish current code from your personal contribution.',
'What did the RZ booking challenge teach you, and what would you improve next time?',
'Tell me about a specific time you received owner feedback and what you changed.',
'Tell me about a specific mistake or disagreement you handled. Use only a real supported episode.',
'Your application lists Laravel. How much hands-on PHP and Laravel experience do you actually have?',
'Explain the difference between PHP on the server and JavaScript in the browser.',
'Explain basic PHP syntax verbally: variables, arrays, functions, and returning a value. No code.',
'Walk me through a Laravel web request from arrival to response.',
'How do routes, controllers, and middleware divide responsibilities in Laravel?',
'Explain an Eloquent model and a migration, and how they differ.',
'What is the difference between validation, authentication, and authorization?',
'What are CSRF, XSS, and SQL injection, and how would you reduce each risk?',
'How would you test a web application before releasing a change?',
'How would you divide tests between unit, integration, and end-to-end tests?',
'How do you approach building and maintaining a web application? Use RZ Artistry where relevant.',
'How would you debug a form that intermittently fails in production?',
'How would you approach performance, SEO, and accessibility on a public web page?',
'Explain promises, async/await, and handling errors with fetch.',
'Explain const, object mutation, and strict equality in JavaScript.',
'Explain common HTTP error responses and how a web app should handle them safely.',
'Explain indexes, transactions, and idempotency using concrete web examples.',
'How would you build a responsive layout that is ready for localization?',
'How would you use Git and review to make a safe small change in an existing application?',
'What would you do if you were assigned a technical task you did not yet know how to solve?',
'What questions would you ask the Digital Extremes web team?']
assert len(prep['cards'])==len(card_prompts)==30
for c,prompt in zip(prep['cards'],card_prompts):
 for suffix,text in [('main',prompt),('followup',c['followup'])]:
  questions.append(dict(id=c['id']+'-'+suffix,group='card-'+c['id'],category='Drill cards',kind='practice-card',channel='manual',question=text,delivery='Full script'))
# Same content under the live format, plus unfamiliar, multi-part questions.
for i,prompt in enumerate(card_prompts[:24]):
 questions.append(dict(id=f'H{i+1:02}',group=f'hybrid-{i//6}',category='Live delivery checks',kind='hybrid-check',channel='manual',question=prompt,delivery='Hybrid'))
for i,prompt in enumerate(card_prompts[:6]):
 questions.append(dict(id=f'C{i+1:02}',group='cue-check',category='Live delivery checks',kind='cue-check',channel='manual',question=prompt,delivery='Cues'))
# Each group has one style so style changes never trigger extra background generations.
(base/'questions.json').write_text(json.dumps(questions,indent=2,ensure_ascii=False)+'\n')
for name in ['answers.jsonl','reviews.jsonl']:
 p=base/name
 if p.exists():p.unlink()
print(f'{len(questions)} fresh generations: 220 full-script bank, 60 full-script drill answers/follow-ups, 24 hybrid, 6 cue checks. Original run archived at {archive}.')
