# v0.3 vehicle prototype

Provisional unlocks: tanks after wave 4, APCs after wave 6. Each occupies one HQ/cell slot and is one abstract unit in the game simulation (no real-world vehicle specs, no crew system). No extra purchase of individual units. The old infantry economy is untouched. Both unlock at level I only until progression is tuned. Their icons and battle tokens distinguish the classes but are original symbolic placeholders, not production animations. APC transport is not implemented.

Old schema-3 saves unlock eligible classes from cleared waves without changing coins, HQ, existing placements or infantry levels. New placement and unlock state use the existing atomic persistence.

Run `godot --headless --import` then `godot --headless -s tests/vehicles.gd` in addition to the existing suites. The test exercises fresh and old saves, actual touch interactions, movement and one mixed-class battle.
