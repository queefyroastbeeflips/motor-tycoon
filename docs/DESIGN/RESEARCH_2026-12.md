# Research notes (management, 2026-12-15) and what we do with them

Sources: Roblox Creator Hub pages on Onboarding, Retention, Discovery, Discovery FAQ and Recommended strategies (create.roblox.com/docs), the Roblox newsroom post on the 28-day retention change (June 2026), and DevForum and creator write-ups on tycoon progression and monetization.

## What the sources say
1. Onboarding: teach the essentials, get to the fun quickly, leave players wanting more. Use a brief tutorial or tooltips, not a long one. Deliver a joyful moment right after the first core loop, and preview the progress that comes next.
2. Discovery ranks on play-through rate and first-play bounce first. Recommended For You now looks at 28-day retention, so long-term goals matter more than a big first day.
3. Retention day 7 comes from the progression system: clear short and long goals, social features (trading, groups, leaderboards, competition).
4. Progression pacing: tycoons that hand over the best item in 20 minutes lose players. Progression is what makes content last. Do not gate the fun behind payment.
5. Monetization that works on Roblox: optional cosmetics and convenience; players who pay should feel more themselves, not more powerful. Retention first, monetization second.

## What it means for Motor Tycoon (queued as C84 to C89)
- Joyful moment after the first sale (sound, burst, short line), and a preview of the next goal (C84).
- First-play bounce: time from spawn to first action under 20 seconds, no long loading, tips only 2 to 3 (C85).
- 28-day arc: make sure there is always a goal 1 day, 1 week and 4 weeks out (town reputation, logbook, upgrade tiers, weekly board). Check the pace model so the top tier takes weeks, not hours (C86).
- Social hooks: convoy bonus, weekly leaderboard, friend-visible garage; keep trading behind its kill switch until tested (C87).
- Monetization proposal, cosmetic first, never pay to win, no paid randomness: write docs/DESIGN/MONETIZATION.md for the owner (C88).
- Add the research as standing context: lanes read this file before design work (C89 refresh each week).

## Weekly reread 2026-12-15 (C89)
Only web search snippets were read this time; the full Creator Hub Onboarding and Discovery pages were not re-opened, so this is light.
- Nothing contradicts the notes above. Snippets repeat: the first session is where most players are lost, fun should come in the first five minutes, and the Onboarding funnel (steps players complete) is what to watch.
- New idea worth queuing: use the New User First Session funnel in Creator Hub together with our log-only telemetry (C81: sessionStart, firstSale) so both views can be compared after launch. No code change needed.
- Queue: reread the full Onboarding page next week and check whether Creator Hub funnel step names can be matched to our telemetry event names.
