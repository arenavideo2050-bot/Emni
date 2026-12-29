# Phase 26 — traffic that behaves: lanes, queues, overtaking and the zebra

The street has had cars since Phase 8 and a signal since Phase 19, but they
still drove down the middle of the road on rails. Phase 26 gives the traffic
its own code of conduct — and gives the player a zebra crossing that actually
stops a car.

## 26a — lane discipline (`vehicle.gd`)

* The route line is now the *middle* of the road, not the car. Every autopilot
  car steers for `waypoint + _lane_left(forward) * lane_offset()`, where
  `LANE_OFFSET 1.7 m` is the width of one lane and `lane_offset()` reports the
  side the car is on (0 for anything the player is driving).
* Two cars on the same road now pass each other instead of driving through
  each other's faces.

## 26b — signal queues (`_queued_behind`)

* Before moving, a car looks `QUEUE_GAP 6.5 m` up its own lane
  (`_car_ahead(forward, gap, side)`). If the car in front is stopped
  (`< 1 m/s`) or is more than `QUEUE_SLOW 2 m/s` slower, the follower brakes
  (`brake * 1.6`) and waits — a real queue at the light, not a pile-up.
* `yield_reason()` says why a car is standing still: `""`, `"player"`,
  `"signal"`, `"pedestrian"` or `"queue"`.

## 26c — overtaking (`_update_overtake`)

* If something meaningfully slower (`OVERTAKE_FASTER_BY 1 m/s`) is within
  `OVERTAKE_LOOKAHEAD 9 m` and the far lane is clear, the car swings out for
  `OVERTAKE_SECONDS 3.2` (`_lane_side -1`, so `lane_offset()` goes negative),
  honks once, passes, and swings back. `OVERTAKE_COOLDOWN 4 s` keeps the street
  from turning into a rally stage.
* A car in a pass is not allowed to queue: the queue check is skipped while
  `is_overtaking()`.

## 26d — zebra crossings (`scripts/world/pedestrian_crossing.gd`)

* A new `PedestrianCrossing` (group `pedestrian_crossing`): `STRIPE_COUNT 6`
  painted stripes running with the traffic, a pole and a blue sign at either
  end, and one question — `is_occupied()` — true when anyone in the `player`,
  `pedestrian` or `npc` groups is within `RADIUS 4.2 m` of the paint.
* `WorldBuilder._spawn_pedestrian_crossing()` puts one on the rickshaw road at
  `(4, 0.02, 3.4)` in every chapter.
* Cars coming up to a crossing (`CROSSING_RANGE 7 m`) brake for it
  (`brake * 1.4`) and give the reason `"pedestrian"`. The traffic finally
  yields to the person on foot — which, in Dhaka, is the whole point of paint.

## Order of right of way

Every autopilot frame now asks, in this order: is the player in my nose
(`"player"`)? is the light red (`"signal"`)? is somebody on the zebra
(`"pedestrian"`)? am I in a pass, or is there a queue (`"queue"`)? and only then
does it steer.

## Tests

* Unit: `_test_traffic_lanes` (lane offset for an autopilot car, none for a
  parked one, `yield_reason()` empty, not overtaking), `_test_crossing`
  (stripes and radius, an empty crossing is clear, a pedestrian in the group is
  seen, walking away clears it).
* Playthrough: `_check_traffic_lanes` — lane offset on a real car, a stopped
  car ahead gives `"queue"`, a slow car ahead starts a pass with a negative
  lane offset, standing on the zebra gives `"pedestrian"`, and the street is put
  back exactly as it was found afterwards.
* `tests/check_structure.py` gates the constants, the accessors and the zebra.

## Verified (CI)

Green on `f4c0d06` (`test` + `web`):

| what | result |
|---|---|
| scripts loaded | **99 files, 0 failures** |
| unit checks | **907 passed** (2 new Phase 26 suites) |
| playthrough | **0 failures**, all **32 missions** |
| pack check | **0 missing** |
| locale keys | **464** per locale (en + bn) |
| archive records | **26** |
| web smoke | PC + phone in Chromium, 0 console errors |

Three fixes on the way, all in the tests rather than the street: a queued police
car was blocking the green-light check (every other vehicle is now parked out of
the way first), the watched car had to be put back in its own lane before its
offset was measured, and the zebra was moved off the junction and now only stops
traffic that is actually facing it.
