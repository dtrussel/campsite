# 11: An icon for each tool tier

Status: done

Blocked by: 10

The crafting table showed one stick and one slingshot for all three tiers. Each of the six gets its own icon, made from the finished tool.

## Comments

**2026-12-29: done, asked for by the user.** `render_icons.gd` (`_tool_tier`) renders the hero's own tool with its tier look: `sturdy_stick`, `ember_stick`, `blaze_stick`, `sturdy_sling`, `double_sling`, `glow_sling`. The recipes and the heroes' tiers name them, and the validator checks that they agree. Hero select shows tier 1's. The plain `stick` and `slingshot` icons stay for the attack slot, the moves, the perks and a badge.

**2026-12-29, follow-up the user asked for:** owned tools leave the crafting list (`CraftingManager.is_offered`), because with every tier listed the panel ran off the bottom of the screen; the six recipe descriptions now match the living wood look.
