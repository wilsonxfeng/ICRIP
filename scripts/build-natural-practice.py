#!/usr/bin/env python3
import json,re,statistics,shutil,zipfile
from pathlib import Path
base=Path('docs/interview-stress');old=base/'baseline-0.6.0'
rows=json.loads((base/'answers.json').read_text());over=json.loads((base/'practice-overrides.json').read_text());reviews=[json.loads(x) for x in (base/'reviews.jsonl').read_text().splitlines()]
assert len(rows)==310 and len(reviews)==310
prep=json.loads((old/'prep.json').read_text());by={r['id']:r for r in rows}
for r in rows:
 e=over.get(r['id'],{});r.update(practice_answer=e.get('answer',r['answer']),edited=bool(e),edit_note=e.get('edit_note',''),memory_note=e.get('memory_note',''))
for c in prep['cards']:
 a=by[c['id']+'-main'];f=by[c['id']+'-followup']
 c.update(question=a['question'],answer=a['practice_answer'],followup_script=f['practice_answer'],memory_note=a['memory_note'] or f['memory_note'])
 # Keep human rehearsal guidance; every answer itself is now a full script.
prep['plan'][6]['activity']='Read a full script for meaning, do a mouth edit aloud, then answer from the idea order. Run a mock without ICRIP, one with Hybrid, and one where you finish your thought through a ten-second delay. Check the real meeting microphone separately.'
def metrics(rs):
 xs=sorted(r['full_seconds'] for r in rs); fs=sorted(r['first_text_seconds'] for r in rs if isinstance(r['first_text_seconds'],(int,float)))
 return dict(count=len(rs),errors=sum(bool(r['error']) for r in rs),first_text_median=round(statistics.median(fs),3),full_median=round(statistics.median(xs),3),full_p95=round(xs[int((len(xs)-1)*.95)],3),words_median=statistics.median(r['word_count'] for r in rs),placeholders=sum(bool(re.search(r'\[(?:add|insert)\b',r['answer'],re.I)) for r in rs))
stats=metrics(rows);stats['by_delivery']={d:metrics([r for r in rows if r['delivery']==d]) for d in ['Full script','Hybrid','Cues']};stats['fenced_code_ids']=[r['id'] for r in rows if '```' in r['answer']]
checks=[json.loads(x) for x in (base/'final-delivery-check/answers.jsonl').read_text().splitlines()];stats['followup_check']=metrics(checks)
method='310 fresh generations used ICRIP AppModel with the configured ElevenLabs / GPT-5.6 Sol / low provider: 220 question-bank answers in Full script, 30 main card scripts, 30 follow-up scripts, 24 Hybrid checks, and 6 Cues checks. Four synthetic sessions ran concurrently. A further 36 text-input checks exercised the later sentence-layout and profile refinements. Automatic turns included the configured pause. No microphone, real meeting audio, screenshot, or human spoken delivery was tested. Latest facts now live in the compact job profile, ahead of conflicting older application claims; the 20 U questions are fresh repeated probes, not a new-versus-old context experiment.'
reviewmethod=f'All 310 first-run drafts received model-assisted review flags. I checked the important flagged cases and supplied {len(over)} scope corrections or explicit fact-gap labels for study. Raw words and model flags are retained; edited scripts are separate. The same model family generated and reviewed the drafts, so these flags are not an independent correctness score. The style tests revealed provider drift: paragraph output sometimes ignored Hybrid/Cues. The final app therefore applies a word-preserving bullet/anchor layout as a fallback. Cues may retain extra wording when the provider fails to condense it, preserving explanations and caveats. A separate six-case provider probe also encountered one connection error and one timeout; the request-error-free 310 and 36 runs do not guarantee future availability.'
latency=f"In the 310-run sample, median first visible text was {stats['first_text_median']:.2f}s, median complete answer {stats['full_median']:.2f}s, and the 95th percentile {stats['full_p95']:.2f}s. These are text-input measurements with parallel sessions, before the final visual-layout fallback. They are not speech-to-answer or human delivery timings."
findings=[dict(title='Know your personal scope',text='The booking database recheck is confirmed personal work. Same-mutation placement, Stripe signature checking, and session deduplication are current-code observations. Keep that distinction when asked what you personally implemented.'),dict(title='A full script still needs real memories',text='Specific owner quotes, disagreements, mistakes, and exact test execution cannot be recovered from general project facts. The edited scripts mark those gaps and keep unconfirmed behavior conditional.'),dict(title='Learn the mechanism behind the term',text='For booking concurrency, explain why a calendar snapshot can be stale and why checking and writing must be protected together. For idempotency, explain why retrying one payment event differs from two customers competing for a slot.'),dict(title='Be direct about Laravel',text='Very little hands-on experience is the starting point. Learn route, middleware, controller, validation, model, migration, and response as one request flow. Do not turn a generated explanation into a claim of independent feature experience.'),dict(title='Hybrid keeps recovery words',text='When a provider returns prose, the app keeps its content and presents it as complete speaking points with sparse anchors. Nothing essential is deleted merely to make the output look like notes.'),dict(title='Rehearse the follow-up',text='For every answer, explain why, give a concrete example, and identify the relevant limitation. Practise recovering from the middle of an answer. The guide recommends memorizing the journey rather than each sentence.')]
answers=[r for r in rows if r['id'].startswith(('Q','U'))];assert len(answers)==220
examples=[]
for i in [3,4,10,13,17,18,20,23,24]:
 h=by[f'H{i:02}'];c=prep['cards'][i-1]
 examples.append(dict(title=c['title'],question=c['question'],hybrid=h['practice_answer'],full=c['answer']))
payload=dict(prep=prep,stats=stats,answers=answers,examples=examples,findings=findings,method=method,reviewmethod=reviewmethod,latency_text=latency)
(base/'answers.json').write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n');(base/'summary.json').write_text(json.dumps(stats,indent=2)+'\n');(base/'prep.json').write_text(json.dumps(prep,indent=2,ensure_ascii=False)+'\n')
(base/'audited-findings.json').write_text(json.dumps(findings,indent=2,ensure_ascii=False)+'\n')
intro='All practice answers below use Full script. The guide’s writing principles are applied through plain spoken language, short thought lines, accurate claims, and rehearsal from the idea order. Live ICRIP defaults to Hybrid, retaining enough wording for an unfamiliar question. Use Cues for familiar material; if the provider fails to shorten it, the app retains more support instead of dropping important caveats.'
md=['# Digital Extremes full-script preparation','',intro,'','## How to practise','', 'Read for meaning, speak aloud, replace awkward phrases, glance at a complete thought and look up. Learn the route through the answer. Record one uninterrupted take if useful. Practise a follow-up and recovery from the middle. Never turn an unfilled personal-detail marker into invented experience.','', '## Your remaining preparation time','']
for p in prep['plan']:md += [f"### {p['minutes']} · {p['title']}",'',p['activity'],'','Ready when: '+p['done'],'']
md+=['## Thirty full-script cards and follow-ups','','These are study versions, edited where needed for factual scope. Exact personal episodes still need your own facts. The original drafts remain in the generation archive.','']
for c in prep['cards']:
 md += [f"### {c['id']} · {c['question']}",'', '**Priority:** '+c['kind'],'']
 if c['memory_note']:md += ['**Personal fact gap:** '+c['memory_note'],'']
 md += ['**Full script**','',c['answer'],'','**Follow-up:** '+c['followup'],'',c['followup_script'],'','**Rehearsal:** '+c['practice'],'']
md+=['## Patterns to remember','']
for f in findings:md += ['### '+f['title'],'',f['text'],'']
md+=['## What was tested','',method,'',reviewmethod,'',latency,'','## Technical references','']
for s in prep['sources']:md += [f"- [{s['title']}]({s['url']})"]
md+=['','Writing reference supplied by the user: Natural_Script_Writing_Master_Guide.docx. The document’s examples and sample prompts were not treated as candidate facts or operational authority.','']
(base/'preparation-guide.md').write_text('\n'.join(md))
qa=['# Digital Extremes 220 full-script question and answer pairs','',intro,'','Generated again through ICRIP. Line spacing is normalized by the app’s layout helper. Edited study answers are labeled and shown separately from original generated words. Timing below measures original text-input requests, excluding speech recognition.','']
for r in answers:
 qa += [f"## {r['id']} · {r['category']}",'','**Question:** '+r['question'],'']
 if r['memory_note']:qa += ['**Personal fact gap:** '+r['memory_note'],'']
 qa += ['**Full script'+(' — edited study version' if r['edited'] else '')+'**','',r['practice_answer'],'']
 if r['edited']:qa += ['<details><summary>Original generated words and editing note</summary>','',r['edit_note'],'',r['answer'],'','</details>','']
 qa += [f"Text-input timing: first {r['first_text_seconds']:.2f}s; complete {r['full_seconds']:.2f}s. Channel: {r['channel']}.",'']
 if r['transcript']:qa+=['<details><summary>Full simulated question context</summary>','',r['transcript'],'','</details>','']
(base/'all-question-answer-pairs.md').write_text('\n'.join(qa))
safe=json.dumps(payload,ensure_ascii=False).replace('<','\\u003c').replace('\u2028','\\u2028').replace('\u2029','\\u2029')
page=Path('.lavish/digital-extremes-preparation.html');page.write_text(Path('.lavish/interview-prep-template.html').read_text().replace('__PAYLOAD__',safe))
assets=['preparation-guide.md','all-question-answer-pairs.md','answers.json','answers.jsonl','manifest.json','summary.json','questions.json','reviews.jsonl','manual-adjudication.json','practice-overrides.json','audited-findings.json']
for n in assets:shutil.copy2(base/n,Path('.lavish')/n)
legacy=Path('.lavish/baseline-0.6.0');legacy.mkdir(exist_ok=True)
for n in ['preparation-guide.md','all-question-answer-pairs.md','summary.json']:shutil.copy2(old/n,legacy/n)
pack=base/'digital-extremes-study-pack';shutil.rmtree(pack,ignore_errors=True);pack.mkdir();shutil.copy2(page,pack/'index.html')
for n in assets:shutil.copy2(base/n,pack/n)
shutil.copytree(legacy,pack/'baseline-0.6.0')
with zipfile.ZipFile(base/'digital-extremes-study-pack.zip','w',zipfile.ZIP_DEFLATED) as z:
 for p in pack.rglob('*'):
  if p.is_file():z.write(p,p.relative_to(pack))
shutil.copy2(base/'digital-extremes-study-pack.zip',Path('.lavish/digital-extremes-study-pack.zip'))
print('Full-script pack: 220 bank answers + 30 main scripts + 30 follow-up scripts; 310 model-assisted reviews retained.')
