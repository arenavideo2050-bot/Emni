# Phase 17 Plan — war days, the yard, and more of today

Three deepening passes: 1971 gets the feel of a city under a blackout, the
garage becomes an economy instead of a service, and 2024 gets the small
rides and jobs that make a modern city a modern city.

## 17a. 1971: blackouts, a foot patrol, a night searchlight

- `scripts/systems/blackout_drill.gd` (camp only): the siren sounds after
  ~24 s and then every 55–85 s, and the sky drops to 12% for 22 s. Tents and
  the safehouse are cover (`shelter` group); **six seconds in the open beyond
  the sandbags (18 m from camp) gets you one star**. Nothing here can fail a
  mission, and heat never stacks past the first star from a drill.
- `scripts/npc/patrol_squad.gd`: three soldiers march a 24 m square around
  the camp. They are not fighters — being seen costs one star, twenty
  seconds of cooldown, and nothing else.
- `patrol_helicopter.gd` now reads the clock: after dark the beam is ~85%
  brighter, wider and denser.
- The dimming goes through `TimeOfDay.set_dimmed()`, so the clock and the
  drill never fight over the sun.

## 17b. The garage economy

- Street traffic you take over is now **stolen** (`vehicle.stolen`). A
  respray at the garage makes it clean again.
- `scripts/vehicles/chop_shop.gd`: the yard behind the garage pays for hot
  cars — ৳140 for a car, ৳90 rickshaw, ৳160 van, ৳180 bus, ৳220 jeep, ৳120
  for anything else. Selling also calls the patrol off: the car no longer
  exists.
- Upgrades: with a car in the bay, **E** at the garage fits one tier for
  ৳120 — tires (grip + steering), engine (top speed), armour (+40 health and
  a repair), two tiers each, in that order.

## 17c. 2024: metro, rickshaw, parcels

- `scripts/systems/metro_station.gd`: a real station on the viaduct —
  concourse, stairs, roof, ticket window, railings. ৳20 and the train puts
  you down on the far platform.
- `scripts/systems/rickshaw_ride.gd`: ৳30 and Karim's rickshaw drops you by
  the market at the far end of the map.
- `scripts/systems/delivery_job.gd`: the courier desk under the billboard —
  take a parcel, reach the orange beam inside 90 s, collect ৳90. The 2024
  answer to the camp chore board.

All of it is wired in `game.tscn` (`ChopShop`, `PatrolSquad`,
`BlackoutDrill`, `MetroStation`, `RickshawRide`, `DeliveryJob`), covered by
new unit tests and by the playthrough (which now sells a car, fits an
upgrade, runs a blackout, gets spotted, rides the metro and the rickshaw and
delivers a parcel), and localised in both languages (321 keys each).
