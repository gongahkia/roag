# Ecological terrain generation

New landscapes made through the browser use generation version 9. Existing
saves load and expand using their recorded generation version. The saved
lots remain authoritative.

The generator samples shared elevation, exposure, moisture and warmth fields.
Low ground near a channel stays damper. Higher sites are cooler, steep ground
exposes rock, and a simple prevailing-wind rule dries sheltered slopes.
Woodlands, floodplains and tundra choose terrain at different thresholds.
Meandering rivers follow a continuous seeded channel through north and south
expansions. Seaward parcels extend existing ocean mouths. Other joins inherit
features from their neighbours where the nearby ground can support them.

Chalk pools, glades, fjord berths and the other authored surface landmarks
retain their route shapes and get local variations in ground cover. The three
inhabited frontier presets and Caverns use their authored starter geometry.
Later regional sites are assigned by sampled relief, exposure and moisture.
The opening trading neighbours and coastal hub keep their established roles.

Preparation stores the small field lattices and the planned town starts. New
parcels sample the same lattices with or without preparation. In the seed-202
River Country check, prepared field buffers used 42,484 bytes in the new
generator and 1,372,800 bytes in the earlier generator.

## Verification

The terrain tests cover all 20 presets across seven seeds, relief and moisture
differences, previously generated worlds, coastal and river connections,
the first paid Survival expansion, and exact reconstruction of a mixed
120×110 Creative map through ten unlocks. The 27 legacy replay checkpoints
matched byte for byte. Both browser modes created and reloaded new worlds.
