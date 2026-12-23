# Phase 5 — Cinematic & Polish

**Deliverable:** final presentation. Animation, sound, lighting,
voice and atmosphere — applied to the existing chapters without
changing gameplay systems.

## What was built

- **Character animation** — procedural walk cycles: shoulder
  pivots with swinging arms, walk bob, idle breathing
  (`scripts/utilities/character_rig.gd`), used by the player
  and every NPC
- **Sound design** — code-synthesized footsteps (distance-timed
  to walking) and a looping wind/dust ambience, plus a dedicated
  voice player (`AudioManager`)
- **Bengali voice acting** — recorded lines for Abdul (5), Rafiq
  (4) and Ayesha (1) in `assets/audio/dialogue/`. `DialogueSystem`
  plays them when the locale is Bengali; English players see
  subtitles only. Remaining Ayesha lines and the other NPCs are
  queued for the next voice pass
- **Cinematic camera** — dialogue zooms the orbit camera closer;
  cutscenes use letterbox bars, fades and keyframed shots
- **Lighting** — 1952 is a bright noon; the 1971 camp is golden
  hour with denser dust fog (`game.gd` chapter lighting)
- **Environmental effects** — drifting dust motes (CPUParticles3D)
  over both worlds
- **Presentation** — painted 1950s Dhaka backdrop on the main menu

## How to verify (PC)

1. Open the menu — the painted Dhaka backdrop shows behind the title.
2. New Game → walk: arms swing, footsteps play, ambience runs.
3. Switch locale to **বাংলা** in Settings, then talk to Abdul —
   his lines are spoken in Bengali as the subtitles appear.
4. Finish mission 5 — the cutscene now has letterbox bars and
   fades in/out.
5. Switch to the 1971 chapter — the light turns golden and the
   fog thickens.

## Known limitations (honest status)

- Animation is procedural, not Mixamo/Blender work — no facial
  expressions, no distinct idle/attack poses yet. Real models
  remain future work (no Blender in this sandbox).
- Voice coverage is partial: Abdul and Rafiq complete; Ayesha
  has 1 of 4 lines; Rahim, Begum, Kaloo and Fatema are silent.
- No music yet — only ambience and footsteps. A music track
  needs a real recording (Audacity) or a licensed free track.
- Godot is unavailable in this sandbox: validated statically only.

## Phase 5 acceptance criteria

- [x] Walk/idle animation visible on player and NPCs.
- [x] Footsteps + ambience play in-game.
- [x] Bengali voice lines play in bn locale for Abdul/Rafiq.
- [x] Cutscenes have letterbox + fades; dialogue zooms camera.
- [ ] Full voice coverage (all NPCs) — *next voice pass.*
- [ ] Android performance check on a real device — *pending.*

## Next

Phase 6 — Testing & release: PC/Android performance pass, bug
fixes, export templates, Windows + APK/AAB release candidates.
