# Phase 15 Plan — era music, checkposts and a bigger 1971

Three things the build was missing: each era now sounds like itself, the road
into town has a checkpoint on it, and the 1971 chapter grew from five missions
to seven.

## 15a. A theme for 1970

- `tools/generate_music.py` gained a third deterministic track,
  **`election_1970.wav`** (32 s, mixed Khamaj / Kafi phrases, brighter and more
  rhythmic than the camp theme, far fewer birds).
- `Game._chapter_music()` picks the track per chapter: `camp_1971` for 1971,
  `election_1970` for 1970, `dhaka_morning` for 1952 and 1969.
- `AudioManager.current_music_path()` lets the tests (and the pause menu later)
  ask what is playing.

## 15b. The checkpost

`scripts/vehicles/police_checkpost.gd` — a booth, a sign and a striped barrier
arm that lifts and drops.

| Situation | What happens |
|---|---|
| Clean record, roll past | the arm stays up, nothing to see |
| Clean record, stop in the zone | the arm lifts, a toast says so |
| Wanted, slowed or stopped | the constable radios it in: **+1 star** (8 s cooldown) |
| Wanted, blowing through fast | same — the radio gets there first |

The arm is up by default so the autopilot traffic never clips it, and the node
sits on the road into town: `(0, 0, 14.5)` in the Dhaka chapters and
`(0, 0, 16.5)` in the 1971 camp.

## 15c. A bigger 1971

Two new missions, one at each end of the chapter, plus a proper 1971 intro:

| # | Mission | Stages |
|---|---|---|
| 1971_00 | The Crossing (new) | reach the camp road, then check in at the gate |
| 1971_01 | (existing) | talk to Rafiq |
| 1971_02 | (existing) | the ration table |
| 1971_02b | The Wireless Set (new) | read the radio log by the mast |
| 1971_03 … 05 | (existing) | patrol, Ayesha, the last stand and the victory cutscene |

- The camp gate and the radio mast are now real interaction points
  (`camp_gate`, `camp_radio`) with archive-style text, so the new `interact`
  stages show something rather than an empty panel.
- `cutscene_1971_intro` opens the chapter (the camp, the well, the road north).
- Two new documents: the crossing note and the radio log.

The chapter now runs **seven missions**, and CI plays **22** across four
chapters.
