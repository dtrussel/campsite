# 10: The living wood tool tiers

Status: done

Blocked by: 09

Each tier of Leo's stick and Nela's sling looks different in the game: the wood grows with every craft.

## Acceptance

- The three tiers and the starting tool are told apart from the game camera, by day and at night.
- The look follows the tier as player and companion, through save and Continue, and is away while the hammer is out.
- Nothing pokes through the faces when idle, running or attacking.
- The user approves.

## Comments

**2026-12-28: built, waiting for the user.**

- `art/characters/tool_tiers.py` bakes `leo_tiers.glb` and `nela_tiers.glb`, at most 2,752 triangles a tier (budget 3,000, in the validator). The heroes were not baked again.
- `ToolLook` hangs them on the right hand; `HeroDefinition.tier_looks` names them. The embers, the flame and the crystals share `tool_glow.gdshader`.
- The `tool_tiers` smoke scenario checks the look after each craft, with the hammer out, and after Continue.
- Not changed: the crafting icons, one stick and one slingshot for all three tiers.

**2026-12-29: approved by the user**, who also asked for matching icons (ticket 11).
