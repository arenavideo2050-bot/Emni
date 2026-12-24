# Phase 12 Plan — the city pays you

Phase 11 gave the taka somewhere to go. Phase 12 gives you ways to earn it,
and somewhere to hide when a chase goes wrong. All three sit on the same
kerb as the garage, and all three work without a menu.

## 12a. Fares
`scripts/vehicles/fare_stand.gd` — a tin-roofed stand with a bench.

- Park beside it, come to a stop and a passenger climbs in (no button:
  stopping *is* the interaction, so it also works while driving).
- A gold beam marks the drop-off. Reach it inside 80 s and the fare pays
  **৳120**; if the clock runs out the passenger gets out and you get nothing.
- Drop-off points differ per chapter (1952: the road ends; 1971: the camp edge)
  and are picked at random, so the job is never the same drive twice.

## 12b. Tea
`scripts/systems/tea_stall.gd` — a counter, a kettle and two cups.

- **৳15** and your health is back to full (the cup also has a 5 s cooldown so
  the stall cannot be spammed mid-fight).
- If you are already at full health, or the wallet is short, the stall just
  says so and charges nothing.

## 12c. Safehouse
`scripts/systems/safehouse.gd` — a hut with a charpai outside.

- Resting heals you, **calls the patrol off** and **writes the save**, which
  makes a bad chase recoverable without losing progress.
- 8 s cooldown, so it is a breather, not a win button.
