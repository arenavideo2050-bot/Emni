# Phase 10 — sirens, dispatch and the spray garage

Phase 9 gave the chase a wanted level. Phase 10 makes the chase *readable*
and gives the player a GTA-style way out that is not just driving away:
the patrol screams, the radio crackles, and a garage will paint the heat
off you.

Still zero new assets: the siren, the radio static and the spray hiss are
synthesized in `audio_manager.gd`, and the garage is boxes like the rest
of the city.

## 1. Sirens and beacons

`scripts/vehicles/pursuit_vehicle.gd`

- Every patrol jeep has a **red/blue light bar** on the roof; the two
  lamps swap visibility every 0.28 s, so a chase strobes in the mirror.
- Inside **55 m** the jeep plays a synthesized **siren** every 1.5 s
  (`AudioManager.play_siren()` — a 1.4 s rising/falling wail).
- The first time a patrol comes into earshot it also plays **radio
  static** (`play_radio()`), and `Game` fires the dispatch line
  `hud_radio_dispatch` plus a static burst whenever the wanted level
  rises: *"Control: all units — shots fired, city centre."*

## 2. The spray garage

`scripts/vehicles/spray_garage.gd`, placed by `Game` per chapter
(`(-9.5, 0, 16.5)` in 1952, `(-10.5, 0, 8.0)` in 1971 — off the same
road as the parked car, but far enough that parking does not trigger it).

- Drive a car into the bay (**4.6 m**) and the service is **automatic** —
  the owner does not want a conversation.
- Effect for **৳60**: the car is **repainted** (random loud colour),
  **repaired to full health** (even a blackened wreck becomes drivable
  again) and the **wanted level is cleared**, so the patrol is called off.
- If you cannot pay, the HUD says so once (5 s of quiet afterwards) and
  nothing is charged; a successful spray starts a 6 s cooldown so the bay
  cannot be farmed on the same frame.
- On foot the garage explains `hud_spray_need_car` instead of servicing.
- `CombatSystem.spend_money()` is new: money can never go negative, and
  the HUD taka counter updates through the existing signal.

## 3. Files

| Piece | Path |
|---|---|
| Light bar, siren, radio | `scripts/vehicles/pursuit_vehicle.gd` |
| Siren / static / spray sounds | `scripts/core/audio_manager.gd` |
| Garage | `scripts/vehicles/spray_garage.gd`, node `Garage` in `scenes/main/game.tscn` |
| Repaint + repair | `scripts/vehicles/vehicle.gd` (`repaint()`) |
| Fee | `scripts/combat/combat_system.gd` (`spend_money()`) |
| Dispatch line | `scripts/main/game.gd` (`_on_wanted_changed`) |

## 4. Tests

- `tests/run_tests.gd` → `_test_garage()`: the script loads,
  `spend_money()` pays, refuses an empty wallet and never goes negative;
  a wrecked car becomes a healthy non-wreck after `repaint()`.
- `tests/playthrough.gd` → `_check_drive_by()` now also drives the car into
  the garage: the patrol is called off (`wanted_level == 0`) and the fee
  is taken — then all ten missions still finish.
- Localization: 6 new keys in both `bn.csv` and `en.csv` (**163** keys,
  identical sets), including the garage sign and the radio dispatch.

## 5. Historical integrity

The garage is a period-plausible workshop, not a real business; the
dispatch line is fiction; pursuers are still the fictional armed groups
from Phase 7, civilians are never targets, and there is no gore. No real
historical event, date or document is touched.
