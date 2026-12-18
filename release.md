# Cracked release history

Package: `com.cracked.pro`. Last Play Console update supplied by the owner:
**19 October 2026**. Documentation recorded **22 October 2026**.

## Recorded releases

| Version | Code | Artifact | Uploaded (Console display) | Observed status |
|---|---:|---|---|---|
| 1.4.0 | 8 | App bundle | 18 Dec 2026 | Production, 178 countries, full rollout; sent for review (includes 1.3.0) |
| 1.3.0 | 7 | App bundle | Never uploaded | Superseded by 1.4.0 |
| 1.2.2 | 6 | App bundle | Built 1 Dec 2026 | Upload status not recorded |
| 1.1.2 | 5 | App bundle | Prepared 29 Nov 2026 | Built release AAB; signed with upload key |
| 1.1.1 | 4 | App bundle | Used in Play Console | Superseded |
| 1.0.1 | 2 | App bundle | 19 Oct 2026, 10:38 | Active; track unspecified |
| 1.0.0 | 1 | App bundle | 19 Oct 2026, 08:58 | Not supplied |

Source: owner-provided Play Console excerpt. Upload timezone, release track,
production availability, source commits and per-version changes were not supplied.
“Active” alone does not establish public production availability. The excerpt
also displayed “Enhanced” and “≤ 100”; their column meanings were not supplied,
so these are not interpreted as rollout or install counts.

## 1.4.0 (code 8) — Enemy tiers, harder bosses, leaderboard

- Version name / version code: 1.4.0 / 8. Play Console's bundle list on
  18 Dec 2026 showed codes 1–6 (1.2.2 latest); 1.3.0 / 7 was never uploaded,
  so its changes ship here.
- Track / rollout: Production, 178 countries/regions, 100% (full rollout).
  Uploaded and sent for review 18 Dec 2026; Play Console showed it "in review".
  Two expected warnings: no deobfuscation file, no native debug symbols.
- Source: tag `v1.4.0` on branch `release/1.4.0`.
- Website: GitHub release `v1.4.0` (latest) carries `cracked.apk` / `cracked.aab`;
  the site links `releases/latest/download/…`, so later releases need no site edit.
- Play Games services: project published 18 Dec 2026 (category Action, feature
  graphic added), which makes the Total Score leaderboard and sign-in public.
- Changes:
  - **Enemy tiers.** `Levels.enemy_tier(n)`: 0 on levels 1–19, +1 every 20,
    4 from level 80 and in the finale; endless climbs one per 6 waves. Each
    tier: +15% health, +8% damage, +3% speed.
  - **Enemy restyle.** `shaders/enemy_neon.gdshader` replaces the flat tint
    overlay: type colour fill, rim light in the level theme's trim, scan bands
    from tier 1, counter-spinning trim rings from tier 2.
  - **Bosses scale.** Per tier: +2 volley bolts in a wider fan, 0.3 s shorter
    interval, faster bolts, more dodging. From tier 1 they enrage below half
    health: 30% faster walk, 35% quicker volleys, brighter glow.
  - **Leaderboard on.** Cleared levels submit the summed best scores to the
    "Total Score" board (`CgkIt_aIjdgTEAIQBw`). The board must also be
    published in Play Games services to accept scores.
  - Everything listed under 1.3.0 below.

## 1.3.0 (code 7) — Unified look, grenade effects, new touch controls

- Version name / version code: 1.3.0 / 7 (code 6 skipped over because 1.2.2's
  upload status was not recorded; Play rejects any code that was ever uploaded).
- Status / track / rollout: built for the Production track; not yet uploaded.
- Source commit / tag: built from the uncommitted working tree on top of
  `2fc009a`; commit and tag `v1.3.0` before uploading so the record has a source.
- Build date / artifacts: 17 December 2026.
  `build/cracked-1.3.0.aab` (63,330,552 bytes, SHA-256 `6de1da6f…bdabf8`) for Play;
  `build/cracked-1.3.0.apk` (164,958,915 bytes, SHA-256 `36432ffc…667272`) for the website.
- Upload date / timezone: not uploaded.
- Changes:
  - **One visual style everywhere.** New `scripts/ui/ui_theme.gd` holds one
    palette and restyles Godot's default widgets (buttons, sliders, progress
    bars, scrollbars, panels, popups) to the neon card look. Screens that had
    their own slightly different cyan/gold/panel colours now read them from it.
    Installed once at startup by the `Tuning` autoload.
  - **Settings** sits in the same framed card as Weapons and Skills.
  - **Panel titles** match the menu buttons: WEAPONS, SKILLS, HEROES.
  - **Weapons:** removed the duplicated "touch slot / touch weapon" hint.
  - **Heroes:** dark colour names (Stealth Shadow) are lightened so they read.
  - **Pause screen:** a glowing card like the end-of-run screens, showing the
    level and room (wave in endless, PRACTICE RANGE in practice), with RESUME
    highlighted. The save-error message uses the same card.
  - **Grenade models:** low-poly egg (frag, EMP) or canister (incendiary) with
    a coloured band that blinks faster as the fuse runs out; they tumble in flight.
  - **Blast animation:** coloured flash, shockwave ring out to the damage
    radius, sparks, and camera shake by distance (to 3x the radius).
    Incendiary leaves a flickering fire patch with rising flames. No lights,
    textures or shadows; meshes and materials are shared, so a throw allocates
    nothing new.
  - **Touch controls:** round buttons with a bezel ring, accent colour (FIRE
    red, GRENADE orange, the rest cyan), pressed state, cooldown sweep and
    seven new icons (`assets/ui/touch_*.svg`, 128 px). Grenade shows its charge
    count. New joystick with direction ticks, glowing knob and a sprint ring.
  - **Control layout editor:** compact centred card, DONE highlighted, each
    control labelled while editing.
  - **Build script:** `tools/build_release.sh` now sets
    `GRADLE_OPTS=-Dorg.gradle.daemon=false`. A Gradle daemon left running held
    Godot's output pipe, so the script hung after the AAB and never built the APK
    (likely why 1.2.2 has no APK).
- Save compatibility / migration: no save format change.
- Validation / device: Godot 4.7.2 `check_combat`, `check_expansion`,
  `check_level_cleared`, `check_touch_layout` and `test_menu_integration` pass.
  Every changed screen was checked in rendered desktop captures. AAB: `jarsigner -verify`
  passes, upload key SHA-1 `13:C5:42:87:…:F5:F6`. APK: `apksigner verify` passes with the
  same key; `aapt2` reports `com.cracked.pro`, versionName 1.3.0, versionCode 7.
  Not yet tested on a phone.
- Known issues: `check_visuals` fails (`_gamer` missing on Menu) and
  `smoke_level` times out; both fail identically on 1.2.2 without these changes.
  In the desktop compatibility renderer the per-instance fade on the fire
  patch and the shockwave ring may not show; phones use the mobile renderer.
- Approval / rollout history: none yet.

## 1.2.2 (code 6) — End-of-run screens

**Built 1 December 2026 as `build/cracked-1.2.2.aab`; upload status not recorded.**
Reconstructed from commit `2fc009a`:

- Animated level-cleared and death screens (`RunEndScreen`, `LevelCleared`,
  `RunFailed`): themed backdrop, stat cards and room pips, replacing the plain
  HUD text overlay for the end of a run.
- Intro is skipped by tap or click only.
- New `tests/check_level_cleared` check.

## 1.1.0 (code 3) — Galaxy, Arsenal & Skills

**Prepared 24 October 2026; not yet uploaded.** Bundles the Arsenal & Skills
work below with:

- Galaxy level map: named stars on spiral arms, zoom-out/zoom-in flight between
  levels, no level count shown anywhere (game, site, store).
- Level 100 "The Crown": one 36x64 m open room, 25 boss waves (1 → 2 → 3 bosses).
  "Galaxy Conquered" ending screen and achievement (ID pending in Play Console).
- Level 101 "The Abyss": endless waves, 10% regen; best wave saved and synced.
- Fixed-position touch joystick; icon-first Armory.
- Cloud saves can now hold unlocked > 99; older versions refuse to merge them and
  pause upload instead of overwriting.
- Store: new listing copy, What's new text, nine new 1920x1080 screenshots,
  `store/play-games/ach_100.png`.
- Performance (27 October 2026): level geometry merged per material (draw
  calls ~290-460 down to ~60-100), only nearby rooms drawn, no moon shadows on
  phones, 3D rendered at 70% on phones with a sharpening pass (new 3D
  RESOLUTION setting), enemy models preloaded, shared shot-effect resources.
- Settings > CONTROL LAYOUT: drag every touch button and the stick; saved per
  device as screen fractions.

## Unreleased — Arsenal & Skills

**Implemented in working tree, 23 October 2026; not uploaded.** No new version
name, version code or upload date assigned.
See [design §16](plans.md#16-arsenal--skills--expansion) and
[implementation handoff](docs/expansion-implementation.md).

- Player XP, 405 branching skill nodes, permanent coin-funded ranks and freely selected builds.
- BYTEPATH-inspired icon canvas, pan/zoom, hover explanations, tap inspection and keyboard navigation.
- Progressive campaign node discovery: show skills once level/prerequisites
  are met, even without enough coins; keep the complete tree in Practice Range.
- 39 original skill icons and names (echo/crossing nodes reuse them); level select spells DEAD
  with its 99 buttons; practice builds only apply in Practice Range, with a visible notice.
- Desktop FPS mouse capture, visible cursor confinement in menus/Armory/pause,
  focus-loss release, focus-return restoration and resolution-independent mouse look.
- Preserved original 39 purchase IDs; 366 minor/bridge investments, capped combined effects,
  and active slots expanding from 4 to 8/14/24 at player levels 5/15/25.
- Enemy coins banked on room clears; current-room coins lost on death.
- Three-gun loadouts, six new guns and frag/EMP/incendiary grenades.
- Shield/support robots, save migration and separate expansion scores.
- All planned arsenal systems implemented; device balance and release validation remain pending.

These describe the unreleased working tree, not historical changes to 1.0.0/1.0.1.

Validation: Godot 4.7.2 import, expansion and combat checks, all 99 generated
levels, traversal of 1/10/15/25/45/99, and rendered Armory/touch-layout captures.
Headless checks intentionally skip audio playback. No Android export/upload,
real-phone thermal/touch validation, or live cloud account test was performed.
The expansion leaderboard ID remains empty to protect legacy rankings.

## Current development metadata

Local Android playtest, 23 October 2026: exported the working tree as
`build/android/cracked-debug.apk`, installed it on `Medium_Phone_API_36.1`
(`emulator-5554`), and verified normal foreground launch without game errors.
This was a debug build for manual testing, not a Play upload or release artifact.

Project version and both Android presets now target **1.3.0 / code 7**
(see the 1.3.0 entry). Earlier note, kept for history: they targeted **1.1.1 / code 4**. The
release build script created `build/cracked-1.1.1.aab` and
`build/cracked-1.1.1.apk` on 10 November 2026. These are prepared artifacts,
not an upload; the previous recorded Play Console version remains 1.0.1 / code 2.

## 1.1.2 (code 5) — Mobile Controls, UI Overhaul, Play Games Sync & Intro

**Prepared 29 November 2026; release artifact built.** Comprehensive update addressing
mobile controls, main menu presentation, cloud save synchronization, profile display,
and boot visual polish:

- **Simultaneous multi-touch mobile controls:** Enabled concurrent touch handling across
  virtual buttons (firing, dashing, abilities) so action inputs no longer cancel or block
  each other during intense combat.
- **Main menu overhaul:** Replaced flat layout with 3D rotating Bean Hero pedestal,
  streamlined bottom navigation bar (Home, Sectors, Armory, Practice, Settings), and
  corrected button end-clipping on ultrawide mobile screens.
- **Custom boot splash & animated intro:** Replaced default engine gray screen with
  a custom neon cyber boot splash (`assets/ui/boot_splash.png`, clear color `#050a17`)
  and an animated "CRACKED" logo intro sequence (`scenes/intro/intro.tscn`) with tap/key skip.
- **Google Play cloud save & level sync:** Fixed player level resetting to Lv. 1 after
  reinstallation. Profile level now synchronizes with both earned XP and unlocked campaign
  sectors (`Progress.player_level()`), and null/first-time snapshots merge safely without
  clobbering local progress.
- **Google Play gamer tag resolution:** Profile card displays the player's actual Google
  Play Gamer Tag instead of "Player", resolving across `currentPlayerLoaded` events,
  snapshot owner metadata, and local disk cache fallback.
- **Codebase cleanup:** Purged legacy test logs, benchmark traces, and superseded build
  artifacts while preserving release keystores and release outputs.

Validation: Godot 4.7.2 headless export generated `build/cracked-1.1.2.aab` (~60.3 MB).
Signature verified with `jarsigner -verify` against `build/keystores/upload-keystore.jks`
(alias `upload`, SHA1 `13:C5:42:87:21:35:0A:1B:20:C6:06:2C:34:C5:48:5A:B5:77:F5:F6`).
Debug APK tested on physical device (`135654053B001206`) confirming multi-touch,
intro animation, and profile synchronization.

Signing key reference:

| Key | SHA-1 | Purpose |
|---|---|---|
| Upload keystore (`upload-keystore.jks`, alias `upload`) | `13:C5:42:87:21:35:0A:1B:20:C6:06:2C:34:C5:48:5A:B5:77:F5:F6` | Signs AAB uploaded to Play Console; used by `build_release.sh` |
| Play App Signing key — current (Google-managed, quantum-ready) | `1A:17:99:9C:B4:A6:B1:CF:C6:D2:5F:CD:38:51:92:C5:62:D8:96:74` | Google re-signs AAB with this before distributing to users via Play Store |
| Play App Signing key — previous (retired Nov 2026) | `EA:8B:5B:D5:5C:FE:96:0F:90:E4:97:6C:38:8F:23:3D:2A:DD:FE:B9` | No longer used for new installs |

Both SHA-1s have corresponding Android OAuth clients in Google Cloud project `cracked-512108`
so Play Games sign-in works for both Play Store downloads and direct sideloaded APKs.

## 1.1.1 (code 4) — Packaging fix

**Prepared 10 November 2026; not uploaded.** Fixes the Android APK preset's
stale 1.1.0 default filename. The release script writes versioned AAB/APK
artifacts without replacing the existing unversioned build outputs.

Validation: Godot 4.7.2 loaded the project; Android export completed for both
artifacts. APK signature verified with `apksigner`; its manifest reports
`com.cracked.pro`, version name 1.1.1, and code 4. AAB signature verified with
`jarsigner`. No install/device check or Play upload was performed.

## Release procedure

1. Record the actual shipped subset, fixes, validation and remaining issues.
2. Check the highest uploaded Play version code before assigning a strictly
   higher code; this record does not reserve code 3.
3. Choose a version name: patch for fixes, minor for additive features, major
   for deliberately breaking releases. Design milestones are not version names.
4. Align project version, both export presets, artifact names and notes.
5. Record source commit/tag, build date, artifacts, signing verification and
   device results. Keep keystore credentials out of documentation.
6. Record upload time/timezone when known, track, rollout and observed status.
7. Update review/rollout history separately from build and upload events.

### Entry template

- Version name / version code:
- Status / track / rollout:
- Source commit / tag:
- Build date / artifacts:
- Upload date / timezone:
- Changes:
- Save compatibility / migration:
- Validation / device:
- Known issues:
- Approval / rollout history:

Updating this file does not publish or upload anything.
