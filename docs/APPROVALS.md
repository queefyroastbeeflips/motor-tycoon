# Approvals: what an AI may click, what it must not, and what to do when blocked

Goal: no run stalls on a pop-up. Every kind of prompt has a fixed answer below.

## Studio pop-ups (lane holds the Studio lock, uses computer use)
- "Allow plugin Rojo to access localhost:<port>?" -> Allow, only for localhost and only for the Rojo plugin. Port 34880 is already allowed.
- Rojo toast "Would you like to connect?" -> Connect. Rojo patch confirmation for project MotorTycoon -> Accept.
- "Save changes?" on closing a window or the TEST place -> Don't Save unless HANDOFF says the changes are wanted. Never Save to Roblox.
- Any other plugin or script permission (HTTP, file, DataStore, MarketplaceService, publish, upload, other domains) -> Deny / Cancel, and write one OWNER_TODO line naming the prompt text.
- Never click File > Publish, Save to Roblox, Publish As, Manage Audience, or anything that buys, uploads or shares. Never sign in.

## Hermes lanes
They run with auto-approve already (--yolo). No prompt should appear. If one does, the run stops and the watchdog reports it.

## Antigravity (Gemini)
Unapproved actions are blocked in unattended runs. Gemini does not retry them: it skips the step, writes the prompt text in docs/tickets/gemini/LATEST.md under BLOCKED, and moves to the next ticket. The Manager turns repeats into an OWNER_TODO line.

## Claude desktop app permission prompts (screen control, app access, file access)
No AI may approve these, change their settings or work around them. They are the owner's. Screen-control approval expires after 2 hours of no use.
When a run needs one and it is not granted: do not retry in a loop. Skip the step that needs it, finish everything that does not, and add one line to docs/OWNER_TODO.md:
"Approval needed: <what> for <which task>". Lanes keep working through the rest of the backlog; the Manager will not schedule that task again until the line is cleared.

## Rule of thumb
Fixed answer in this file -> use it. Not in this file -> deny or skip, log the exact prompt text, keep working. Never guess "Allow".
