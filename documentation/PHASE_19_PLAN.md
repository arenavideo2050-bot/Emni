# Phase 19 — Four doors opened

Phase 18 added three small doors. Phase 19 walks through the four that were
left: the boat becomes a vehicle, the archive becomes a checklist, the city
grows a crossing light and a bus, and the wanted scale finally reaches five.

## 19a — the boat rows (`scripts/vehicles/boat.gd`)

`RowBoat` extends `DriveableVehicle` and replaces its wheel physics with water
physics: no gravity, no floor, throttle straight through the inherited
`_drive_by_player()`, so WASD / the touch stick, E to board and E to leave all
work exactly like a car.

| Constant | Value | Meaning |
| --- | --- | --- |
| `DRAG` | 1.6 | how fast a drifting hull loses way |
| `FLOAT_Y` | 0.16 | the waterline |
| `BOB_HEIGHT` / `BOB_PERIOD` | 0.05 / 1.7 s | the slow swell |
| `RIVER_MIN` / `RIVER_MAX` | `(-30, -39.4)` / `(30, -23.6)` | the hull cannot leave the strip |
| `NEAR_BANK_DROP` / `FAR_BANK_DROP` | `(0, 0.6, -22.2)` / `(0, 0.7, -40.6)` | step out on land, never in the water |
| `MID_RIVER_Z` | -31.5 | past this the far bank is closer |

The boat is spawned **after** `_bake_static()` (`_post_build()` →
`_spawn_1971_boat()`), because the bake merges and frees every raw
`MeshInstance3D` it can reach, and a boat made of primitives would be turned
into scenery.

Across the water there is now a far bank: sand, a fisher's hut, a drying rack
and a note under a stone (`document_1971_far_bank`, collected by the new
`InfoPoint.document_id` field). The archive grows to 23 records.

## 19b — the archive is a checklist

`HistoricalArchive` gained:

* `DOCUMENT_IDS` — every record the game ships, written out (an exported build
  does not promise a directory listing); a test checks it against
  `data/documents/`;
* `chapter_of_document()` — the year in the id picks the chapter;
* `get_gallery()` — one entry per record, in chapter order, with a `collected`
  flag that never leaks a locked record's text;
* `get_gallery_progress()` — `{collected, total}`.

The archive screen now prints `Saved: n of 23`, headings per year, and a
disabled `— not found yet —` button for each missing record.

## 19c — the city's small machines

| Piece | Script | Rule |
| --- | --- | --- |
| crossing light | `traffic_signal.gd` | green 9 s → amber 2 s → red 9 s; `is_at_stop_line()` inside 5.5 m |
| red-light fine | `city_police.gd` | over the line on red above 11 km/h: ৳20, 10 s cooldown |
| bus | `bus_stop.gd` | ৳10, two shelters, `RIDE_TIME` 2.5 s, drops you at the other end |
| paper-pass | `police_checkpost.gd` | E on foot with heat ≤ 1 lifts the arm for `PAPER_GRACE` 12 s |

The two bus shelters are the same script with `stop_index` 0 and 1.

## 19d — five stars

`PursuitDirector` now runs to `MAX_WANTED 5`.

* **4 stars** — `_spawn_roadblock()` puts a patrol jeep sideways across the
  road `ROADBLOCK_AHEAD` (26 m) in front of the player, with two armed guards,
  at most once per `ROADBLOCK_COOLDOWN` (22 s). Toast + dispatch line.
* **5 stars** — `_update_spotlight()` watches the helicopter's beam: hold it on
  the player for `SPOTLIGHT_HOLD` (3 s) and it calls a wave of `SPOTLIGHT_WAVE`
  (2) more armed pursuers, then waits `SPOTLIGHT_COOLDOWN` (20 s).
* The HUD prints up to five stars and runs red at four and above. `MAX_FOOT`
  went from 2 to 3 so five stars can actually put people on the street.

Clearing the heat still clears everything, roadblocks and helicopter included.

## Tests

* `run_tests.gd`: `_test_boat`, `_test_archive_gallery`, `_test_traffic_signal`,
  `_test_bus_stop`, `_test_heat_scale`, `_test_checkpost_papers`, plus the
  far-bank record in the document list.
* `playthrough.gd`: `_check_boat` (boards, rows, stays in the water, lands on
  the far bank), `_check_heat_five` (four stars → roadblock, five → helicopter,
  clear → both gone), `_check_city_extras` (red-light fine, bus fare and
  drop-off, paper-pass).
* `check_structure.py`: `boat.gd`, `traffic_signal.gd`, `bus_stop.gd` and
  `document_1971_far_bank.json` are required files.
