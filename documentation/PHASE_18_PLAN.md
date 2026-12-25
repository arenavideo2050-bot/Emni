# Phase 18 — Three small doors

Phase 18 fills the last quiet corners of three chapters: the night the 1971
chapter leaves the camp, the back street economy that makes a car worth
stealing, and the paperwork that replaced the rifle in 2024.

Nothing here is a new game. Each entry is a node with a prompt, a few
primitives for a model, and a state that the tests can ask about.

## 18a — 1971: the frequency, the blackout, the boat

The chapter no longer ends at the sandbags. Two missions follow the last
stand:

| Mission | Stages | Pays |
| --- | --- | --- |
| `mission_1971_06` — The New Frequency | interact at `camp_radio`, reach `[-9, 0, -12]` | ৳150 + `document_1971_blackout` |
| `mission_1971_07` — Boat Out | reach `[0, 0, -25]`, escape 14 s at wanted 2, cutscene at `boat_1971` | ৳300 + `document_1971_river` |

`mission_1971_05.next_mission` now points at `mission_1971_06`, so the old
chapter end is a middle. `chapter_1971.json` runs nine missions.

The escape stage deliberately happens in the dark: the blackout drill from
Phase 17 is running by then, the searchlight is scanning, and the boat sits at
`(0, 0.12, -25.6)` past the jetty. A new `cutscene_1971_river` closes the
chapter with three shots and three subtitle lines.

`world_builder.gd` grew `_build_1971_river()`: water strip, mud bank, reeds,
jetty, and a `Boat1971` boat whose `BoatPoint` `InfoPoint` is wired to both
`info_requested` and `cutscene_requested` — the same pattern `_build_memorial`
uses, so the boat both explains itself and can carry the closing cutscene.

## 18b — the car order (`scripts/vehicles/car_theft.gd`)

The chop shop breaks cars; the fence next door orders them. Three steps, no
menu:

| Stage | What happens |
| --- | --- |
| `idle` | E at the fence: an order is placed, the payout is named, a beacon marks the impound car |
| `fetch` | the impound car is spawned at `(21, 0, -6)`, already flagged stolen, and the beacon stands over it |
| `deliver` | roll the car inside `YARD_RADIUS` (8 m) of the yard: the plates come off and `PAYOUT` (৳260) is paid |

Constants: `PAYOUT 260`, `YARD_RADIUS 8.0`, `COOLDOWN 20.0`,
`IMPOUND (21, 0, -6)`, `FENCE (13, 0, 17.5)`. The beacon is a soft additive
pillar, so a player who gets chased off can find the car again. Delivery clears
the pursuit heat — the fence has friends in the thana.

## 18c — the city's paperwork (`scripts/systems/city_police.gd`)

Active only in `chapter_2024`. Three small authorities, all polite:

| Piece | Position | Rule |
| --- | --- | --- |
| traffic sergeant | `(5.5, 0, 3.5)` | over `SPEED_LIMIT` (40 km/h) within `SERGEANT_RADIUS` (9 m): `SPEED_FINE` (৳30) |
| mobile court | `(-7.5, 0, -3)` | a wanted car within `COURT_RADIUS` (7 m): the car is impounded, `COURT_FINE` (৳50) is taken, the heat is cleared and the player is sent to the chapter spawn |
| loudspeaker | `(3.6, 0, 9.2)` | E: an announcement, free, no cooldown longer than 5 s |

Cooldowns are separate (`SPEED_COOLDOWN 12`, `COURT_COOLDOWN 20`,
`MIKE_COOLDOWN 5`) so a fine does not silence the court. No health damage, no
arrest animation — 2024 punishes with money and paperwork, which is worse.

## Wiring

* `scenes/main/game.tscn`: `CarTheft` and `CityPolice` nodes after `DeliveryJob`,
  `load_steps=34`.
* `scripts/main/game.gd`: `car_theft` / `city_police` onready pair, both in
  `_apply_chapter`.
* `localization/{en,bn}.csv`: 28 new keys each (349 total), mission and document
  text included.

## Tests

* `run_tests.gd`: `_test_chapter_1971_night` (nine missions, chain, stage shape),
  `_test_theft_chain` (constants, idle fence, prompt), `_test_city_police`
  (duty by chapter, limits, fine counter, positions).
* `playthrough.gd`: `_check_theft` (order → take the car → deliver → paid) in
  1971, `_check_city_police` (mike is free, speeding is fined, the court
  impounds a hot car and sends you home) in 2024.
* `check_structure.py`: the two new scripts, the river cutscene and the two new
  documents are required files.
