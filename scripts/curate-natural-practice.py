#!/usr/bin/env python3
"""Human-authored scope corrections; provider records remain unchanged."""
import json,re
from pathlib import Path
base=Path('docs/interview-stress');rows=json.loads((base/'answers.json').read_text());byid={r['id']:r for r in rows};out={}
def edit(id,text,note='Separates confirmed personal work from current code observations and conditional practice.'):
 out[id]=dict(answer=text,edit_note=note)
def replace(id,old,new,note='Removes an unsupported personal claim while preserving the explanation.'):
 text=out.get(id,{}).get('answer',byid[id]['answer'])
 assert old in text,(id,old)
 edit(id,text.replace(old,new),note)
# A personal database recheck is confirmed. Authorship of its exact atomic placement is not.
repls={
'D01-followup':('I added a database availability check in the same atomic booking mutation as the hold insert','I added a database availability check rather than trusting the earlier calendar display. In the current implementation, the check and hold insert share one atomic Convex mutation'),
'D03-main':('I added an explicit availability check within the same atomic database mutation that creates the booking hold','I added an explicit database availability check. The current implementation performs the check and booking-hold insert in one atomic mutation'),
'D03-followup':('I added the business rule that re-checks availability and creates the booking hold within the same mutation','I added an explicit database availability check. The current implementation rechecks availability and creates the booking hold in the same mutation'),
'D20-main':('I added an explicit availability check within the same atomic Convex mutation as the booking insert','I added an explicit database availability check. In the current code, the check and booking insert share one atomic Convex mutation'),
'Q061':('Before publishing customer-facing updates, I check links, forms, and the complete booking journey across relevant screen sizes.','For a new release, I’d check links, forms, and the complete booking journey across relevant screen sizes.'),
'Q110':('I used an atomic mutation to check whether a time slot was still available and create the booking hold together','I added a database availability check. The current implementation checks the slot and creates the booking hold together in an atomic Convex mutation'),
'U019':('I handled that risk by checking availability again during the same atomic database mutation that creates the booking hold, rather than trusting availability shown earlier.','I added a database availability check rather than trusting availability shown earlier. In the current implementation, that check and the booking-hold insert share one atomic Convex mutation.'),
'Q029':('because I didn’t establish a full analytics framework','because the supplied payment total alone does not measure usability, reliability, or conversion'),
'Q061b':('', ''),
'Q142':('That’s the approach I used for RZ Artistry’s booking challenge.','At RZ Artistry, I added a database availability check for that stale-calendar risk. The current implementation checks and writes in one Convex mutation.'),
'Q153':('I chose React with Convex because the product had a fairly interactive front end and shared booking state that needed to stay current across customer and owner views.','React with Convex fits an interactive booking front end with shared state across customer and owner views.'),
'Q175':('I chose Convex because the booking data needed to stay responsive as availability and appointment states changed.','Convex fits the need to keep booking data responsive as availability and appointment states change.'),
'Q120':('I don’t have a verified record of the exact indexes I used, and I didn’t benchmark query times before and after indexing, so I wouldn’t claim a specific performance improvement.','[Add the exact indexes and any measurements you actually made.]\n\nI’d verify the schema and benchmark records before naming an index or claiming a measured speedup.'),
'Q161':('I’ve used them in a smaller web-development context involving campaign pages and basic admin API work.','My application mentions campaign pages and admin APIs, but those bullets should not be treated as proof that I independently implemented Laravel features.'),
'Q164':('I didn’t implement or trace it closely enough','I’d need to verify my exact involvement and the code'),
'Q165':('I didn’t implement or trace that flow closely enough','I’d need to verify my exact involvement and that flow'),
'Q182':('we didn’t verify a conversion-rate increase from those fixes','the supplied facts do not establish a measured conversion-rate increase from those fixes'),
'Q050':('I handled that edge case by checking availability and creating the booking hold in the same Convex mutation.','I added a database availability check for that edge case. In the current implementation, availability is checked and the hold is created in the same Convex mutation.'),
'Q061c':('', '')}
for id,(old,new) in repls.items():
 if old:replace(id,old,new)
replace('Q061','I added a database availability check within the same atomic booking mutation so two nearly simultaneous requests couldn’t both reserve one slot.','I added a database availability check for nearly simultaneous booking attempts. The current implementation checks and inserts the hold in the same atomic Convex mutation.')
# The following premise belongs to the question, not to the candidate's confirmed biography.
edit('Q168',"""In that situation, I’d describe my contribution at the level I could actually explain.

If I had only modified existing or generated code, I’d name the particular changes I made and distinguish them from the framework or generated implementation.
I wouldn’t claim that I designed the routes, controllers, validation, or database models unless I had actually done that work.

For my current experience, the accurate point is that my hands-on PHP and Laravel exposure is very limited.
My stronger practical examples are the React and Convex booking work at RZ Artistry and my API and PostgreSQL data project.

I’d be clear about where I need guidance, then learn the existing codebase through a small change and an early review.""",'Keeps the question’s hypothetical generated-code premise conditional rather than turning it into biography.')
edit('Q133',"""[Add your actual favourite and playtime, if any.]

What connects me to this role is the web engineering around online games.
My Hypixel data project involved collecting and analysing API data, and it made me interested in the services and tools around a game.

For this co-op, I’m interested in contributing to the web experiences around Warframe and Soulframe and learning how the team maintains them.
I’d keep that technical interest separate from any player history I can actually describe.""",'No gaming history was supplied; does not infer that the candidate has or has not played.')
# Full spoken conditional fallbacks. These are not completed past-event answers.
feedback="""[Add the real feedback, your actual response, and the outcome.]

When receiving feedback, I’d first make sure I understood the problem and the outcome the person wanted.
I’d connect it to the user’s workflow, explain any tradeoff in plain language, and agree on a focused change.
Then I’d show the revision and check whether it addressed the concern.

At RZ Artistry, owner feedback informed reusable components, assisted bookings, and backend status updates.
That is the supported connection I can make.
For a specific episode, I need to use the owner’s actual request and the change I personally made, rather than invent a conversation."""
disagreement="""[Add the real disagreement, what each person preferred, your actions, and the outcome.]

For a disagreement, I’d first understand what each option was trying to achieve.
I’d compare the options against the user’s need, the time available, and the risk of maintaining the result.
Where possible, I’d use a small example or test to make the tradeoff concrete.

If we still disagreed, I’d ask for a review or decision from the person responsible and support the agreed direction.
The useful part of a real story would be what I personally said and did, what we decided, and what I would change next time."""
for id in ['D08-main','D08-followup','Q013','Q173']:
 edit(id,feedback,'Exact feedback and incident sequence were not supplied. Conditional full-script practice remains clearly separate from a real past-event answer.')
for id in ['D09-main','D09-followup','Q011','Q184','U002']:
 edit(id,disagreement,'No specific disagreement or mistake was supplied. Removes invented past behavior and unsupported negative biography.')
edit('Q012',"""[Add the actual mistake, its impact, your correction, and the result.]

If I made a mistake, I’d take responsibility and first address its immediate impact.
I’d communicate what I knew, check who or what was affected, and make the smallest safe correction.

Afterward, I’d look at the assumption or process that let it happen.
Depending on the cause, I might add a focused test, improve validation, or ask for an earlier review.

For the real example, I need to name the safeguard I actually adopted and how I knew it helped.
A suggested improvement is useful preparation, but it should not become a claim about something I already did.""")
for id in ['Q014','U003']:
 edit(id,"""[Add the real person, technical tradeoff, conversation, and decision.]

To explain a technical tradeoff, I’d start with what changes for the person using the product.
For a booking system, for example, I’d explain that a time displayed on the calendar may no longer be available when someone submits it.
The server has to check again so the business can make a reliable reservation decision.

Then I’d explain the options and their practical costs without starting with framework names.
I’d check that we agreed on the priority and confirm the next step.
For a past communication example, I’d use the actual discussion and decision, rather than treating this proposed explanation as an event that happened.""")
edit('Q016',"""[Add your actual competing deadlines, priorities, actions, and outcome.]

If I had competing deadlines, I’d first compare the impact and urgency of each task.
I’d identify dependencies, work that blocks someone else, and the smallest useful result I could deliver.

I’d discuss the tradeoffs early rather than quietly assume both deadlines were achievable.
If the full scope did not fit, I’d propose a clear order or smaller scope and confirm it with the people affected.

For a real story, I need to explain which commitments I actually had, what I chose to do first, and how that choice turned out.
That makes the answer about my judgment rather than a generic prioritization checklist.""")
edit('Q018',"""[Add the actual blocker, what you tried, who you asked, and the result.]

When I need help, I’d first narrow the problem enough to ask a useful question.
I’d explain the expected behavior, what happened instead, the evidence I found, and what I had already tried.

Then I’d ask for help with the specific uncertainty rather than hand over the whole task.
After receiving guidance, I’d verify the result and explain what I learned.

For a real example, I need to name the actual person and advice and show how I used it.
The goal is to demonstrate good judgment about when to investigate further and when a focused question would save time.""")
for id in ['Q036','U012']:
 edit(id,"""[Add the actual mobile bug, confirmed cause, fix, and checks you performed.]

I did fix mobile layout and form issues at RZ Artistry.
For a specific example, I’d describe what was wrong on the affected screen, the cause I confirmed, and the change I made.

For an unfamiliar layout problem, I’d reproduce it at the affected viewport and inspect which element or style breaks the layout.
I’d check the relevant container widths, wrapping, spacing, and form controls, then make a focused change.

I’d verify the affected interaction and nearby screen sizes afterward.
Those investigation steps are an approach I would use; I need the real bug details before presenting them as steps I actually performed.""")
for id in ['Q154','Q155']:
 edit(id,"""[Add the actual bug or fix and the checks you personally performed.]

The concrete RZ edge case I can explain is stale booking availability.
Two customers could try to reserve the same time, so I added an explicit database availability check rather than trusting a slot displayed as free about 45 seconds earlier.
The current code checks availability and creates the booking hold in one atomic Convex mutation.

To test that behavior, I’d submit two overlapping booking attempts close together and verify that only one conflicting hold can be created.
I’d also check the error shown to the other customer and the booking records afterward.
Those are proposed checks, not a claim that I already ran that exact test.
For a specific past fix, I’d give the actual verification steps and observed result.""")
edit('Q183',"""[Add a real production outage you personally handled, if applicable.]

The supported RZ reliability example I can discuss is the risk of nearly simultaneous bookings.
I added an explicit database availability check rather than trusting the earlier calendar display.
The current implementation keeps the availability check and booking-hold insertion in one atomic Convex mutation.

That is an edge-case example, and I would not turn it into a claim of a production outage or customer impact.
For an outage investigation, I’d first confirm the impact, gather logs and request details, and communicate what I knew.
Then I’d isolate the cause, make or roll back a focused change, and verify recovery.
Those steps describe my approach, not an undocumented incident.""")
# Mark all remaining fact gaps, including specific indexes/player history.
for r in rows:
 text=out.get(r['id'],{}).get('answer',r['answer'])
 if re.search(r'\[(?:add|insert)\b',text,re.I):
  out.setdefault(r['id'],dict(answer=text,edit_note='Unfilled personal detail is retained openly.'))['memory_note']='This question needs a real personal detail before it can be delivered as a past-experience answer. Fill the bracketed cue truthfully. Any conditional approach below is rehearsal support.'
# One false-positive review claimed the confirmed personal recheck itself was unsupported.
manual=dict(rejected_flags={'D04-main':'The user explicitly confirmed personally adding the database recheck. The answer separately identifies same-mutation placement as current implementation.','Q050':'Current inspected payment code performs checkout-session deduplication in the same Convex internalMutation as payment updates; the reviewer’s missing-atomicity premise is unsupported.','Q152':'Broad RZ implementation, owner feedback, and maintenance tasks are supplied application facts; this flag does not establish invented experience.','H18':'Mobile/form fixes and checking booking interactions before publishing are supplied application facts. No new exact test case is claimed.'},note='Model-assisted flags are review aids, not an accuracy score. These adjudications are human-authored.')
(base/'practice-overrides.json').write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n');(base/'manual-adjudication.json').write_text(json.dumps(manual,indent=2,ensure_ascii=False)+'\n')
print(len(out),'edited or explicitly marked practice scripts')
