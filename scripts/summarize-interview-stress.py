#!/usr/bin/env python3
import json,re,statistics,collections
from pathlib import Path
base=Path('docs/interview-stress')
rows=[json.loads(x) for x in (base/'answers.jsonl').read_text().splitlines()]
rows.sort(key=lambda x:x['id'])
assert len(rows)==220 and len({x['id'] for x in rows})==220
reviews={x['id']:x for x in (json.loads(x) for x in (base/'reviews.jsonl').read_text().splitlines())} if (base/'reviews.jsonl').exists() else {}
def quant(xs,p):
 xs=sorted(xs);i=(len(xs)-1)*p;l=int(i);return round(xs[l]+(xs[min(l+1,len(xs)-1)]-xs[l])*(i-l),3)
def metrics(rs):
 return dict(count=len(rs),errors=sum(bool(x['error']) for x in rs),first_text_median=quant([x['first_text_seconds'] for x in rs if isinstance(x['first_text_seconds'],(float,int))],.5),first_text_p95=quant([x['first_text_seconds'] for x in rs if isinstance(x['first_text_seconds'],(float,int))],.95),full_median=quant([x['full_seconds'] for x in rs],.5),full_p95=quant([x['full_seconds'] for x in rs],.95),full_max=round(max(x['full_seconds'] for x in rs),3),words_median=statistics.median(x['word_count'] for x in rs),words_over_110=sum(x['word_count']>110 for x in rs),rz_mentions=sum('rz artistry' in x['answer'].lower() or re.search(r'\bat rz\b',x['answer'],re.I)!=None for x in rs),social_mentions=sum('social dojo' in x['answer'].lower() for x in rs),placeholders=sum(bool(re.search(r'\[add\b|\[insert\b',x['answer'],re.I)) for x in rs))
stats={'all':metrics(rows),'baseline':metrics([x for x in rows if not x['id'].startswith('U')]),'updated_context':metrics([x for x in rows if x['id'].startswith('U')]),'by_category':{cat:metrics([x for x in rows if x['category']==cat]) for cat in sorted({x['category'] for x in rows})},'by_channel':{cat:metrics([x for x in rows if x['channel']==cat]) for cat in sorted({x['channel'] for x in rows})},'fenced_code_ids':[x['id'] for x in rows if '```' in x['answer']], 'mechanical_empty_ids':[x['id'] for x in rows if not x['answer'].strip()], 'model_review_counts':dict(collections.Counter(x['verdict'] for x in reviews.values())),'reviewed_count':len(reviews)}
terms=['validation','authorization','authentication','middleware','controller','route','Eloquent','migration','transaction','idempotency','webhook','responsive','accessibility','regression','unit','integration','end-to-end','index','cache','performance','localization','logs','CI','error','state']
stats['term_question_counts']={t:sum(bool(re.search(r'\b'+re.escape(t)+r'\b',x['answer'],re.I)) for x in rows) for t in terms}
(base/'summary.json').write_text(json.dumps(stats,indent=2)+'\n')
(base/'answers.json').write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n')
lines=['# ICRIP interview stress test: all 220 question and answer pairs','', 'Actual generated output, October 28, 2026. Model: GPT-5.6 Sol / low through the configured ElevenLabs provider. These are practice drafts, not verified claims about your experience. Baseline Q001–Q200 used the installed profile unchanged. U001–U020 used an isolated copy with your current PHP clarification and RZ story appended. The installed preferences were never changed.','', 'The test exercised AppModel with synthetic recognized text. It did not test microphone recognition, a real meeting, or your ability to deliver the answer. Four sessions ran concurrently.','']
for x in rows:
 lines += [f"## {x['id']} · {x['category']}",'',f"**Question:** {x['question']}",'',f"**ICRIP answer (verbatim):**",'',x['answer'],'',f"First text: {x['first_text_seconds']:.2f}s · Full: {x['full_seconds']:.2f}s · Words: {x['word_count']} · Input: {x['channel']}",'']
 if x.get('baseline_id'):lines += [f"Controlled comparison with {x['baseline_id']}.",'']
 if x['transcript']: lines += ['<details><summary>Complete simulated transcript supplied to ICRIP</summary>','',x['transcript'],'','</details>','']
 if x['error']:lines += [f"**Error:** {x['error']}",'']
(base/'all-question-answer-pairs.md').write_text('\n'.join(lines))
print(json.dumps({k:v for k,v in stats.items() if k not in ['by_category','term_question_counts']},indent=2))
