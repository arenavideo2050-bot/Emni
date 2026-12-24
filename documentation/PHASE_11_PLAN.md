# Phase 11 Plan — Searchlights, forced chases and a car lot

Three small additions that make the heat feel closer and give the taka a purpose.

## 11a. The 1971 searchlight helicopter

- `scripts/vehicles/patrol_helicopter.gd` + `scenes/vehicles/patrol_helicopter.tscn`:
  a green fuselage, tail boom and a spinning rotor, hovering 13 m up and 9 m
  behind the player, with a lagging `SpotLight3D` beam and an additive light
  cone so the sweep reads on a dark street.
- `PursuitDirector` spawns it at two stars **and above, in chapter 1971 only**,
  recalls it when the heat drops, and while the beam is on you the escape timer
  never starts — the spotlight pins you in place until it loses the catch.
- Rotor thump (`AudioManager.play_rotor()`) every 0.45 s inside 70 m.
- Hint line: `hud_helicopter_hint`.

## 11b. Escape stages (a chase you have to lose)

- New mission stage type `escape`: `duration` + `wanted`. Activating it raises
  the stars to the scripted level, shows a countdown, ends early if the chase
  is already lost, and recalls the patrol before the next stage starts.
- `mission_03` (1952) and `mission_1971_03` (1971) now end with a 12 s escape,
  so both story lines finish with the law on your tail.
- Unit tests validate the stage, structure checks enforce the duration and a
  1–3 star range, and the bot plays the stage for real.

## 11c. The car lot

- `scripts/vehicles/car_dealer.gd` + a `CarDealer` node beside the garage: a
  gravel lot with an **AUTO / গাড়ি** sign.
- Walk up on foot and pay **200 taka** for a racer — 16 m/s and 160 hp, faster
  and tougher than street traffic (13 m/s, 120 hp). Buy again for another.
- It refuses politely while you are still behind the wheel, and when the wallet
  is short it just tells you so — no fee, no cooldown.
