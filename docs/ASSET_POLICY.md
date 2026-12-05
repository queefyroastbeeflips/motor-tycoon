# Asset and addon policy (planner, 2026-12-02)

Owner question: is it OK to use free, not-copyright-free addons, models, sounds and plugins?
Short answer: yes for a few narrow kinds of thing, no for the rest. All three lanes follow this.

## Where we stand today

Audited the repo on 2026-12-02: **zero third-party assets and zero Toolbox scripts**. No
`InsertService`, no `LoadAsset`, no `require(<number>)`, no `HttpService`, no pasted asset ids
(`Config/Audio.luau` only has a comment). Everything in the game is built from parts we made or
code we wrote. Keep it that way unless an item below says otherwise.

## What Roblox says (researched)

- Creator Store (Toolbox) assets are free to use in your own experience, including a monetized one.
  Roblox staff on the DevForum have confirmed free models and meshes can be used commercially.
  But the person who uploaded one may not own it. If it turns out to be stolen or copyrighted,
  **we** are the ones responsible for using it, not the uploader.
- Roblox's own rule: you may not use IP from another game, film, book, video, music or artwork
  without permission. Free-to-take does not mean safe to ship.
- Roblox says outright that it does not catch every malicious script in free models. Backdoors that
  `require()` a hidden asset id, or show a fake "model corruption error" telling you to paste code,
  are a known, current problem. Its own advice: sandbox or read every script, test right after
  inserting, and treat popularity as no guarantee.
- Roblox-made assets are fine to use on Roblox. They are not licensed for use outside it.
- Open-source tools (Rojo is MPL 2.0, Rokit MIT, Wally is the package manager, Roblox's own
  libraries are MIT or Apache 2) are a different thing: they are code with a real license file.

Sources: create.roblox.com/docs/production/creator-store,
create.roblox.com/docs/scripting/security/third-party-vulnerabilities,
devforum.roblox.com/t/reminder-about-ip/116517,
devforum.roblox.com/t/malicious-scripts-inside-cafe-models/3887121,
github.com/rojo-rbx/rojo. (DevForum posts are community answers, not legal advice. I am not a lawyer.)

## The rules

**Never (any lane, any reason):**
1. No Toolbox model, plugin or free script that contains Script, LocalScript or ModuleScript.
   Our server code is the only code that runs. A backdoor in our game means stolen saves and
   Robux, and it would end the project.
2. No `require(<asset id>)`, `InsertService:LoadAsset`, or `HttpService` calls to outside sites.
3. No Studio plugins from the Toolbox on the machine that runs this project (they run with full
   access to the place). Rojo, installed through Rokit, is the exception.
4. No audio, textures, logos, car designs or names copied from a real brand, game, movie or song
   (real car makes and models, Hot Wheels style liveries, trademarked slogans, famous songs).
5. No asset whose uploader or license we cannot see.

**Allowed, with a note in the table below:**
- Roblox-made assets (default sky, built-in sounds, Roblox-authored meshes and sounds).
- Assets the owner made or bought a clear license for himself.
- Audio from sources with a written license that allows commercial use in games
  (CC0 or royalty-free with proof saved): freesound.org filtered to CC0, Kenney.nl (CC0),
  OpenGameArt filtered to CC0. Save the page URL and license line in the table.
- Pure geometry (Mesh or Part only, no scripts), made by us or CC0, after the checks below.
- Open-source Luau libraries through Wally or vendored, only if the license is MIT, Apache 2 or
  similar, the license file is copied into `third_party/<name>/LICENSE`, and the planner has OK'd it.

**Checks before anything goes in:**
1. Write a row in the register below before the asset is in a commit.
2. For a model: insert it into a throwaway place, not the project. Run a search for Script,
   LocalScript, ModuleScript, `require`, `getfenv`, `loadstring`, `HttpService`, `MarketplaceService`.
   Any hit means reject it, do not "clean" it.
3. Reupload meshes and textures under the owner's account, so the game never depends on someone
   else's asset that they can delete or swap later.
4. Run the game once in Studio right after adding it and watch the Output window for strange prints.

## Honest take on whether we need any of it

Not for launch. The map is already built from our own parts (2,963 parts, 60 fps on desktop), and
the look is a deliberate low-poly style. Free models would add risk and a mismatched look, and
the saving is small. The one place outside help is worth it is **sound**: the game is silent, and
sound matters a lot for feel (engine, tow hook, cash register, sale). Plan: use CC0 audio from
the sources above, owner reviews the list, then the builder wires the ids into `Config/Audio.luau`.

## Owner update (2026-12-02 21:39): vetted outside assets are OK

Parker said outside models and addons are fine if I can make sure they are safe. So the rule is
"vetted, registered, and script-free", not "never". Vetting means: license read and saved, creator
and upload page recorded, contents searched for scripts and `require`, tested in a throwaway place.
I will not vet a script by reading it and calling it safe. If a model needs a script to work, we
rebuild that part ourselves. Hidden backdoors are designed to survive a quick read, so geometry,
meshes, textures and audio are the only categories that can pass.

Audio caveat: Roblox runs copyright detection on every upload, and CC0 files sometimes get flagged
anyway (DevForum reports). Flagged uploads can count against the upload limit. So upload a few at a
time and keep a fallback: the game must work with any sound missing.

**Inspiration is always fine (owner, 21:39).** Look at any public model, game or addon for ideas
(layout, how a scrapyard reads, what makes a tow hook feel good) and then build our own version
from scratch. Do not trace, copy shapes part for part, or reuse its scripts. Same rule for brands:
borrow the idea, never the name or look.

## Asset register

| Asset | Where it lives | Source URL | License | Who added | Date |
|---|---|---|---|---|---|
| Kenney City/Car/Nature/Survival kits, Quaternius Cars 2018 | off-repo zips, licenses in third_party/ | see third_party/PROVENANCE.md | CC0 | planner (downloaded) | 2026-12-02 |
| Kenney Interface Sounds (100 ogg) | Creator Hub audio, owner account, Restricted | https://kenney.nl/assets/interface-sounds | CC0 | owner (uploaded) | 2026-12-02 |
| Kenney Impact Sounds (130 ogg) | Creator Hub audio, owner account, Restricted | https://kenney.nl/assets/impact-sounds | CC0 | owner (uploaded) | 2026-12-02 |
| BuiltByBit props and scenery: prop_pack_1, guardrail_pack, fence_pack, lamp_pack, spotlight, campfire, tree_packs (3 files), nature_assets, stylized_nature_pack, free_low_poly_assets, cartoon_asset_pack | vendor/builtbybit/<name>/ (git-ignored, not in the game) | not supplied yet, owner to add to each SOURCE.txt | unknown, no license text inside the files; reference only until confirmed | map lane (scanned, no scripts of concern) | 2026-12-05 |
| BuiltByBit scripts: realistic_flashlight, lantern_system, setting_gui, nexusdrive_hud_free (UI only, "free system, no resale" readme), vote_kick (readme says "purchasing", confirm it was bought or free) | vendor/builtbybit/<name>/ (git-ignored) | not supplied yet | readme text only, see README_extracted in each folder | map lane (scanned, no remote loads or hidden web calls) | 2026-12-05 |
| BuiltByBit LXSTRZG: scanner_tool (single-purchaser license: use and modify in own games, no redistribution), boat_system (readme: no Open Use) | vendor/builtbybit/<name>/ (git-ignored) | not supplied yet | commercial, see README_extracted | map lane (scanned) | 2026-12-05 |

## Owner decisions needed (low priority, not a gate)

- OK to pull CC0 sounds for the audio pass? Default yes, I would collect candidates into
  `docs/CONTENT/AUDIO_CANDIDATES.md` with license lines for you to approve before anything is uploaded.
- Roblox requires audio to be uploaded to your account (Creator Hub, Audio). That is a quick
  upload step on your side later, and I will give you the exact file list.
| Tow truck body meshes (TT_Body, TT_Deck, TT_Trim, TT_Glass) | own work, tools/make_tow_truck_mesh.py | uploaded by owner account via Studio, private | docs/CONTENT/VEHICLE_MESHES.md |

## Owner update (2026-12-05): downloaded resources and their scripts

Parker asked for BuiltByBit downloads to be used as help, including changing and using their scripts. This replaces
"never reuse outside scripts" for those downloads only, under the checks in [VENDOR.md](VENDOR.md): license allows it,
files read in full, risky calls removed, originals never run in our places.
