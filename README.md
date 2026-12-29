# BANGLADESH: THE UNTOLD JOURNEY

A zero-budget, solo-developed historical third-person open-world game
covering Bangladesh's history from **1952 to 2024**.

**Engine:** Godot 4.x · **Language:** GDScript · **Targets:** Windows PC + Android

> Realistic first goal: a small, beautiful, fully playable **1952
> Dhaka** vertical slice. Chapters are added on the same architecture
> afterwards. See `documentation/ARCHITECTURE.md`.

## Status — first verified build (Alpha)

Chapters 1952, 1969, 1970, 1971 and 2024 are playable with placeholder (primitive-shape)
graphics and original synthesized music. CI (`.github/workflows/tests.yml`, Godot 4.3) checks that
every script loads, runs the unit tests, has a bot finish all 32
missions across five chapters, and checks the exported pack, and plays the Web build in Chromium (PC and phone).

**Phase 7 — action update (GTA-style loop).** Health, armour and taka;
three-hit melee combos, blocking, armed enemies with chase/fire AI;
missions that are cleared by fighting (`eliminate`) or by holding out
(`survive`); a round radar; knock-outs that respawn you at the chapter
spawn and restart the encounter. Enemies are fictional armed
combatants of each era — civilians are never targets and there is no
gore. See `documentation/PHASE_7_PLAN.md`.

**Phase 8 — streets on wheels.** Cars, rickshaws and jeeps drive on
autopilot and can be taken by pressing **E**; WASD (or the touch stick)
steers, **Space** is the horn, **E** gets out. Rifle-armed enemies drop
their weapon, which you pick up and fire with **Left click / F** — ammo
sits under the taka counter. Enemies stay fictional armed combatants of
each era: civilians are never targets and there is no gore. See
`documentation/PHASE_8_PLAN.md`.

**Phase 9 — heat and wrecks.** Firing from behind the wheel raises a
0–3 star wanted level: a patrol jeep hunts your car, armed pursuers come
after you on foot at two stars, and either can shoot your car until it
smokes and finally wrecks (driver thrown out, nobody can drive it).
Escape by distance or by outlasting the heat, or drive into the **spray
garage** (৳60) to be repainted, repaired and forgotten. Patrol jeeps
strobe red/blue and wail a siren, and the radio crackles a dispatch line
when the heat rises. See `documentation/PHASE_9_PLAN.md` and
`documentation/PHASE_10_PLAN.md` (`documentation/chase_preview.jpg`).

**Phase 18 — three small doors.** The 1971 chapter no longer ends at the
sandbags: a new frequency is taken from the camp radio, tuned in the dark, and
the night ends in a country boat crossing the river behind the camp
(`mission_1971_06`, `mission_1971_07`, `cutscene_1971_river`). Behind the chop
shop the fence now takes **car orders** — order one, take the seized car from
the thana's impound lot, roll it into the yard and the plates come off for
৳260. And 2024 has its own authorities: a traffic sergeant who fines speeding,
a mobile court that impounds a hot car and sends you home, and a
city-corporation loudspeaker you can talk into. See
`documentation/PHASE_18_PLAN.md`.

**Phase 19 — the water, the archive and five stars.** The 1971 boat is now a
vehicle you row yourself: WASD on the water, E to step out on whichever bank is
nearer, and a far bank with a hut and a note (`document_1971_far_bank`) on the
other side. The archive screen lists **every** record the game ships, grouped by
year, with `Saved: n of 25` and locked entries greyed out. 2024 gained a crossing
light (red-light fines), a ৳10 bus between two shelters, and a paper-pass that
lifts the barrier on foot. And the wanted scale runs to five stars: at four the
patrol blocks the road ahead, at five the helicopter's beam calls in a wave. See
`documentation/PHASE_19_PLAN.md`.

**Phase 20 — the far bank.** Across the water there is now a place, not a
landing: a path, two huts, a drying rack, a ferry jetty with a lamp on a pole,
and the **signal fire** — nine stones, five bamboo poles, cold until you light
it (flame, smoke, a light that flickers and can be seen from the camp). Two
missions live out there: `mission_1971_08` lights the beacon and closes on
`cutscene_1971_signal`, `mission_1971_09` takes the ferry manifest and shakes the
patrol boat on the way back. That makes eleven missions in 1971 and 25 archive
records. See `documentation/PHASE_20_PLAN.md`.

**Phase 21 — the river, the garage, the dial and the shutter.** The Phase 20
report's four follow-ups, all in one pass. A **ferry** is tied up at the far-bank
jetty: four cargo slots, a slower hull, and a prompt that tells you how loaded
you are. Work the river with any heat on you and a **patrol launch** comes out
of the reeds — it steers at your hull, eases off at nine metres, and puts holes
in it every 1.8 seconds until you beach or the heat dies. Cars are now **yours**:
the lot's purchase is written into the save as a spec (`{id, kind, color,
max_speed, health, upgrades}`) and rebuilt on the garage apron every time a
chapter loads, with `repair_price()` telling you what a dented one costs. Every
car has a **radio** — **R** steps the dial (each chapter has its own stations),
the name comes up as a toast, and for 40 seconds the dial outranks the heat
score. The pause menu finally has **sound sliders** (Master / Music / Effects)
that survive a restart, and **F2** opens **photo mode**: interface gone, camera
pulled back, left click to write a PNG to `user://photos/`. See
`documentation/PHASE_21_PLAN.md`.

**Phase 22 — the GTA-flavoured pass.** Weather with four skies (fog, light
scale, 900-drop rain that follows the player, lightning with thunder on top of
the filmic tonemap and bloom), a handbrake that actually drifts a car, aim-down-
sights on firearms with tighter cones, harder aimed hits, hit markers and
recoil, police that *search* your last known position instead of teleporting
(pursuing → searching → cold, with SPOTTED / SEARCHING in the HUD), a phone on
Tab with map, radio, gallery and info screens, a DJ between records on every
station, and birds in the sky that land when it storms. See
`documentation/PHASE_22_PLAN.md`.

**Phase 23 — cover, machines, wet roads, five protagonists.** **C** puts your
back to a wall: incoming fire drops to 30 % until you shoot or step out (the HUD
says IN COVER, then EXPOSED). The street has six kinds of machine now — a **bike**
(20 m/s, 55 health), a green **CNG** three-wheeler and a **truck** (420 health,
turns like a barge) parked on three pads in every chapter, each with its own
model and collision. Rain takes grip off the road (`GRIP` 0.74 / 0.62) and turns
the ground from roughness 1.0 to 0.22 with a metallic shine. And the five
playable characters are five ways to play: each arrives with their own weapon
and radio station, and a role line under the HUD name. See
`documentation/PHASE_23_PLAN.md`.

**Phase 24 — walk-in interiors, the heist, traffic rules, pad support.** Two
doors in every chapter now open: the **tea stall** and the **shop-house** put
you inside a real room (floor, walls, ceiling, light, counter and shelves) with
an exit door back to the pavement you came from. 2024 gains its sixth mission,
**The Clock-Tower Yard**: crack the safe in the yard (three seconds of work,
the prompt counting down), and the police come — the job is the getaway.
Traffic finally obeys the junction it has been ignoring since Phase 19: cars
brake to a stop inside 9 m of a red light and pull away on green, and drivers
honk at you up close on a seven-second cooldown. And the newer verbs are now on
a pad (X attack, LB block, B cover, Back phone, RB handbrake) and on the phone
screen (COVER, PHONE buttons). See `documentation/PHASE_24_PLAN.md`.

**Phase 25 — two new guns, a flash, and a car with body language.** The
armoury grows by an **automatic rifle** (15 damage a round, 0.11 s cadence, hold
the button down) and a **shotgun** (eight pellets over a 7° pattern in one
shell, full damage inside six metres and 45 % at the edge of range) — both left
in the 2024 market with rounds, using the same **E** pickup. Every shot now
flashes at the muzzle with its own light, and the recoil is per weapon. Cars
finally talk: tail lamps light up under the brakes and while drifting, the body
leans under power and dips on the brakes, and a sliding rear end lays tyre smoke
that grows and fades. See `documentation/PHASE_25_PLAN.md`.

**Phase 26 — traffic that behaves.** Cars now keep to a lane (`LANE_OFFSET`
1.7 m off the route line) instead of driving down the middle of the road, queue
behind a stopped car at the light (`yield_reason()` says `"queue"`), swing into
the far lane to pass something slower and honk once, and brake for a **zebra
crossing** that really is one: six painted stripes on the rickshaw road, and any
pedestrian standing on the paint stops the traffic (`"pedestrian"`). See
`documentation/PHASE_26_PLAN.md`.

**Not yet verified:** real Windows and Android devices, touch controls
by hand, performance, and an independent check of the historical text.
**Not yet made:** Blender models, chapters after 1971.

## Quick start

1. Install Godot 4.3+ (<https://godotengine.org/>).
2. Open this folder as a project and press **Run**.
3. **New Game** → WASD to walk, mouse to look, **E** to interact,
   **Left click / F** to attack, **Right click / Q** to block,
   **Shift** to sprint, **Space** to jump, **Esc** to pause.

## Controls

| PC | Android |
|---|---|
| WASD — move | Virtual joystick |
| Mouse — camera | Drag right half — camera |
| E — interact | LOOK button |
| Left click / F — attack | HIT button |
| Right click / Q — block | BLOCK toggle |
| Shift — sprint | RUN toggle |
| E — drive / get out | DRIVE button |
| Space — horn (while driving) | JUMP button |
| Space — jump | JUMP button |
| Esc / P — pause | II button |

## Tests

```bash
python3 tests/check_structure.py          # no Godot needed
godot --headless --path . --import        # once, after cloning
godot --headless --path . res://tests/run_tests.tscn
godot --headless --path . res://tests/playthrough.tscn   # resets the local save
```

## Structure

```
project.godot            # engine config, input actions, autoloads
scenes/                  # main menu, game, player, NPC, UI, vehicles
scripts/                 # core autoloads, player, camera, systems, UI
data/                    # chapters, missions, characters, events (JSON)
localization/             # bn.csv, en.csv
assets/                  # free, licence-verified assets only
tests/ · documentation/ · builds/
```

## Publishing plan

PC via GitHub Releases / itch.io (free). Android via direct APK first,
Google Play Store later ($25 one-time registration fee).
