Create the new file docs/HERMES-MANAGER.md (under 30 lines, plain words) and change nothing else. It describes the "No Tomorrow Manager" Hermes job on the DayZ PC, using only these facts:
- Every 30 minutes it reads https://notomorrow.site/api/public/network. No AI is used while everything is fine.
- It watches the Project Zomboid PVE server only. Errors count after two checks, warnings after about two hours.
- AIs are tried in order: Claude, Codex, local model. One that hits a usage limit is rested for 3 hours. At most 6 AI uses a day.
- A .md file in C:\NoTomorrowManager\jobs is done on a private branch. After a review by a second AI session it is pushed as a draft pull request. GitHub's safe-merge rules decide on merging.
- It cannot change or restart the live servers and it deploys nothing. ServerPC's own scripts handle crashes, backups and Workshop updates.
- Script: %LOCALAPPDATA%\hermes\scripts\ntn\manager.py. Turn off with: hermes cron pause <job id>.
