# v0.3 vehicle prototype

Provisional unlocks: tanks after wave 4, APCs after wave 6. Each occupies one HQ/cell slot and is one abstract game unit (no real-world vehicle specs, no crew system). No purchase of individual units. Global optional level II upgrades require HQ II: tanks 55 coins, APCs 40 coins. They increase abstract HP and damage and have a small two-square visual marker in deployment and battle. No change to the infantry/HQ economy or campaign waves; neither vehicle upgrade is required for the tested infantry path. Costs and game values remain provisional.

Both class rows open details; the right CTA requests confirmation, displays old/new game HP and damage, cost, balance and level. The existing transaction updates every deployed copy of the class, preserving formation and save data. Translation is available in Russian and English. Future levels remain unavailable rather than final MAX. APC transport itself is not implemented; art remains original symbolic placeholders.

Old schema-3 saves unlock eligible classes from cleared waves without altering coins, HQ, placements or infantry levels. The atomic save persists paid class levels, placements and wallet.

Run `godot --headless --import`, then `godot --headless -s tests/vehicles.gd` and `godot --headless -s tests/vehicle_growth.gd` in addition to existing suites.
