# 01: Three rough Leos

Status: done

Type: prototype

Build three rough Leos with different proportions and gear sizes, seen close up and at play size. The user picks one, or a mix.

## Comments

**2026-12-27: built, waiting for the user's pick.** Pictures: `../images/leo_in_game.webp` (beside today's Leo), `leo_close_up.webp`, `leo_moving.webp` (run and attack, for A, B and C). Script: `art/prototypes/leo_league.py` (throwaway; textures deepened by `grade_textures.py`). They were captured in scratch copies of the game; `game/` is unchanged.

| | A: all-rounder | B: scout | C: little tank |
|---|---|---|---|
| Heads tall | 3.5 | 4.2 | 3.0 |
| Pack | medium, bedroll on top | small, bedroll slung slantwise | huge, bedroll at head height |
| Stick | staff with a root fist | long forked staff | studded club |

What we learned:

- **The rig and clips carry over.** Only the strides need scaling, with the leg from hip to ankle (`hero_clips` refuses strides the legs can't reach). The hero data's reference speeds must then follow.
- **He strikes with the stick's lower end** (`Leo_Attack`), so a heavy head on top never hits. The finished Leo needs the heavy end where it strikes: a new grip, or a new swing.
- **The game's light washes out a bright palette.** Paint deeper and with more contrast than looks right in Blender, and judge colour only in the game.
- **Planar lofts with bevelled edges** (`planar`, `shard`) give the crisp look, and modelling in the final, stretched space keeps limb thickness apart from limb length.
- **Known rough edges:** 60k triangles (the budget is 40k), hands, grey specks from the bake, a jagged cap opening, no face atlas (so no blinking) and simple spring weights.

**2026-12-28: the user picked A**, with the flipped grip and the direction kept. See the spec.
