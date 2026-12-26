# Phase 20 — The far bank

Phase 19 built a boat and a bank on the other side of the water. Phase 20 makes
that bank a place: a small chapter of its own, two missions, a beacon you light
by hand, and the paperwork the ferry left behind.

## What is out there

`_build_1971_river()` now lays out a whole small settlement across the water —
the sandbank runs `z ∈ [-49, -39]` and `x ∈ [-28, 28]`:

| Thing | Where | Notes |
| --- | --- | --- |
| worn path | `(-4, 0.51, -41.5)` | from the landing to the fire |
| fisher's hut | `(-2.5, 1.6, -42.5)` | with the note under a stone (`document_1971_far_bank`) |
| ferrymen's lean-to | `(12, 1.5, -45)` | |
| drying rack | `z = -43.8` | three nets on a rope |
| ferry landing | `(8, 0.5, -39.4)` | jetty, mooring posts, a lamp on a pole |
| reeds and stumps | `z = -47.6` | the edge is not a clean rectangle |

The camp's boundary wall runs along `z = -27`, so the bank cannot be walked to
from the camp: the boat is the only way across, which is the point.

## The beacon (`scripts/systems/signal_fire.gd`)

A ring of nine stones and five stacked bamboo poles. Cold until somebody lights
it; then a flame mesh, an `OmniLight3D`, drifting smoke and a flicker that runs
off two sines, so the light never sits still.

It is spawned **after** `_bake_static()` (`_post_build()` →
`_spawn_1971_signal_fire()`), for the same reason as the boat: a node made of
primitives would have its meshes merged into the scenery and freed.

It is also a mission point, so it follows the `InfoPoint` contract:

```
interact -> lit?  no  -> light(), MissionSystem.notify_interact("signal_fire")
                yes -> a cutscene stage for "signal_fire"? -> emit cutscene_requested
                       otherwise nothing
```

`world_builder` connects `cutscene_requested` up to the world, exactly as it
does for `BoatPoint` and `MemorialSpot`.

## The two missions

| Mission | Stages | Pays |
| --- | --- | --- |
| `mission_1971_08` — The Signal Fire | reach `[-14, 0.5, -43]` → interact `signal_fire` → cutscene `cutscene_1971_signal` | ৳200 + `document_1971_signal` |
| `mission_1971_09` — The Ferry Run | interact `ferry_run` → escape 12 s at wanted 2 → reach `[8, 0.5, -44]` | ৳260 + `document_1971_ferry` |

`mission_1971_07.next_mission` now points at `mission_1971_08`, and
`chapter_1971.json` runs **eleven** missions. The chapter's last word is no
longer the crossing; it is a light on the far bank and a manifest full of
`medicine`.

Reach markers on the bank sit at `z ≈ -43` with radius 3, so the bot's approach
from `+Z` `(marker.z + radius - 0.2)` always lands on sand (`z ≤ -39`) instead
of in the water.

## Data

* `data/cutscenes/cutscene_1971_signal.json` — three shots, three subtitle keys.
* `data/documents/document_1971_signal.json`, `document_1971_ferry.json` — the
  archive grows to 25 records, so the gallery counter reads `Saved: n of 25`.

## Tests

* `run_tests.gd`: `_test_signal_fire` (cold, prompt, lights, keeps a prompt,
  cutscene file exists); both missions join the JSON list and
  `_test_chapter_1971_night` now expects eleven missions, the 07 → 08 chain and
  the two new documents.
* `playthrough.gd`: `_check_far_bank` — the beacon is cold, lights when the
  player reaches it, the landing carries the manifest, and the bank actually
  holds the player up.
* `check_structure.py`: `signal_fire.gd`, the cutscene and both documents are
  required files.
