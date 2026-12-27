# Fun nights

Status: done

Agreed with the user on 2026-12-26 in a `/grill-with-docs` session on "make the game more fun to play". The terms (signature move, wave, push, omen, rescue, down) are in `GLOSSARY.md`. Tickets 01&ndash;08 are in `issues/`; start with 01.

## Problem Statement

Nights are the payoff of the game, but the player has little to do in them. Auto-fight picks the targets, the heroes have no active combat ability, and mobs arrive one at a time from random sides, so there is never a group to deal with or a side to defend. Every run's night N has the same mix of mobs.

Preparing barely matters either. Ticket 01 measured it: over 20 seeds of Chapter 1, a hero who chases mobs with the companion on Guard wins every run, prepared or not, as Leo or as Nela. Preparing only shows in the HP left at the last dawn.

*Corrected 2026-12-26 after ticket 01:* this section first said that mobs arrive every 5.5 s and that waves from about night 6 are cut off by dawn. That was wrong. The world scene overrides the spawner's interval with 2.5 s, so every planned mob arrives, and the slower spawning meant by playtest 1 (044) never took effect. Nights 1&ndash;6 are over in about 17 to 71 s of the 120 s.

## Solution

- Each hero gets a strong **signature move** on Space: Leo's Big Whirl, Nela's Star Shot.
- A wave arrives as two or three **pushes**, each from one or two sides, with a warning first and a breather after.
- Most nights have an **omen**, a twist made known that morning, so the day has a goal.
- A hero who goes down can be **rescued** by their sibling once a night, so harder nights stay fair.
- Chapter 1 is tuned so that preparing matters: a modestly prepared player usually wins, an unprepared one usually loses on night 3.

## User Stories

1. As a player, I want one big move I choose when to use, so that winning a night feels like my doing.
2. As a player, I want mobs to come in groups, so that my big move has something worth hitting.
3. As Leo, I want to spin and knock back everything around me, so that I can break out when surrounded.
4. As Nela, I want to burst a big pebble where I aim, so that I can hurt and slow a group before it reaches the fire.
5. As a player, I want to see when my move is ready, so that I can plan around it.
6. As a young kid, I want auto-fight to keep working, so that I can focus on moving and on the big move.
7. As a player, I want my sibling to use their own move, so that they feel like a partner.
8. As a player, I want a warning of which side a push comes from, so that I can get there in time.
9. As a player, I want a breather between pushes, so that I can repair, eat and move.
10. As a builder, I want mobs to come from known sides, so that where I put fences and traps matters.
11. As a player, I want the night to end early when I beat the last push, so that I am not left waiting.
12. As a player, I want to know in the morning what tonight brings, so that my day has a goal.
13. As a forgetful kid, I want the omen's icon to stay beside the clock, so that I can check it later.
14. As a new player, I want a calm first night and an easy first omen, so that I can learn.
15. As a returning player, I want omens in a different order each run, so that runs differ.
16. As a player who continues a run, I want the same omen I was told about, so that my preparation is not wasted.
17. As a player, I want my sibling to help me up when I go down, so that one mistake does not end the run.
18. As a player, I want to help my sibling up without a bandage, so that I can look after them too.
19. As a player who is down, I want to see that help is coming and how long is left, so that I know what is happening.
20. As a player, I want preparing to make the difference, so that gathering and building feel worth it.
21. As an endless player, I want pushes, omens and rescues too, and my record kept.
22. As a player with an old save, I want it to load.

## Implementation Decisions

Numbers marked *start* are first values for ticket 08 to tune. They live in data or exported fields, not in logic. The final values are under ticket 08's Comments and in `docs/design/game-design-spec.md`; where they differ from a *start* value below, those count.

**Signature moves**

- The move is data on the hero definition, so a new hero brings their own. The shared Hero module performs it the same way in either role; the role only decides when and where.
- *Start:* 8 s cooldown, 1.5&times; the hero's attack damage. Big Whirl reaches 2.6 m. Star Shot bursts over 2.2 m and halves mob speed for 2.5 s.
- Big Whirl centres on Leo. Star Shot goes to the mouse's ground point, pulled in to Nela's reach when further away.
- Space uses the move and no longer attacks the nearest mob. Clicking a mob and auto-fight still attack. Space still turns storybook pages.
- The move costs nothing, interrupts gathering and work, can miss (the cooldown still runs), and cannot be used while down. Its cooldown is not saved.
- Hits go through the shared hit math, so tool-tier on-hit effects (the burn) apply. Effects that multiply a normal attack (Big Swing, Ricochet, Double Sling, Glow Sling's pierce) do not trigger.
- Mobs' own knockback scale applies: Bramble Beasts barely move, the Moon-Eater not at all. Both take the damage. The Moon-Eater is not slowed.
- The companion uses its move by itself when two or more mobs are inside the area it would hit.
- No new models or clips: existing attack animation, turning the model for the spin, and existing effects.

**Pushes**

- The mob spawner plans a wave as a list of pushes, each with its mobs and its one or two sides. Planning is separate from spawning so that it can be tested without waiting.
- *Start:* night 1 has two pushes, later nights three. Warning 5 s before each push. Mobs within a push arrive about 1 s apart. A breather of about 12 s follows once a push is beaten; the next push comes anyway if the last one drags on.
- The spawner's settings live in one place: the world scene must not quietly override the script's values.
- Every push must have started by 85 s into the 120 s night. The existing cap on mobs on the field also applies: mobs wait at the edge until there is room.
- Thieves come in early pushes and Bramble Beasts in later ones, as now. Endless growth is unchanged.
- The warning marks the side in the world and at the screen edge, with a sound. Announcements decides when it shows; the HUD only draws it.
- The Moon-Eater's night keeps its present script.

**Omens**

| Omen | *Start* effect | Tip |
|---|---|---|
| Swarm Night | 60% more imps, each with 60% HP | Build traps and lanterns |
| Thieves' Night | 3 more gremlins | Guard the stash |
| Stomping Night | 2 more Bramble Beasts, fewer imps | Build fences far from camp and fight there |
| Dark Night | Torches and Glow Lanterns reach 60% as far, light and mob effects both | Build more of them |

- The Moon Lantern is not dimmed on Dark Night: it is the story's safe light.
- Swarm Night's extra imps must not raise the expected number of Glow Shards.
- An omen is data; the spawner and the lights ask for tonight's omen rather than each knowing the list.
- The run config answers which omen a night has, from its own omen seed. Unlike the other seeds this one **is saved**, so the answer is the same after Continue. A save without one gets a fresh seed.
- Night 1 and the Moon-Eater's night have none. Otherwise omens are drawn without repeats until all four are used, then drawn again, never the same one two omen nights running. In Chapter 1, night 2 is always Swarm Night or Thieves' Night.
- It is announced each morning after Mum's note as a banner with its tip. An icon stays beside the clock until dawn, Continue included.

**Rescue**

- When the player's hero goes down, the companion drops its task and comes. After 3 s beside them the hero is up with 40% HP and a short spell of invulnerability.
- The run ends if both heroes are down, if this hero was already rescued tonight, or if 20 s pass without a rescue starting. The countdown stops while a rescue is under way.
- The player rescues a downed companion the same way, by standing beside them or right-clicking them. A companion already rescued tonight stays down until dawn or a bandage.
- Each hero has one rescue a night, given back at dawn. Bandages work as now and do not use it up.
- Mobs ignore a downed hero. Hits do not interrupt a rescue, but the rescuer going down does.
- If dawn comes while the player's hero is down, they get up as the companion does. A dawn that wins the run still wins, and the autosave never holds a downed hero.
- Rescues work on the Moon-Eater's night and in Endless.

**Difficulty**

- "Modestly prepared" means, by night 3: 4 fences, 1 Snap Trap, 2 torches and tool tier 1.
- Targets in the sim, over at least 20 seeds of Chapter 1, played by a hero who fights: prepared wins at least 70%, unprepared at most 30%. Neither loses on night 1.
- Ticket 01's baseline is 100% for both, so nights must get a good deal harder, not only be rearranged. Pushes come first; if they and the omens are not enough, ticket 08 raises the mobs' numbers.
- There is no difficulty menu. Day length stays 200 s, and N still calls the night early.

## Testing Decisions

- Test what a player would see, not how it is done. Use the existing seams:
  - **Unit tests** for the rules with no scene: the run config's omens (none on night 1 or the boss night, no repeats, same after save and load) and the wave plan (counts, sides, timing). Prior art: the run config and run rules tests.
  - **Smoke scenarios**, one new script per feature, for moves, pushes, rescues and omens in a running camp. Prior art: the tool tiers, boss and heroes scenarios. Wait on conditions, not durations.
  - **The validator** for omen and signature move data.
  - **The balance sim** for tuning. It stays a tuning aid, not pass/fail.
- Existing scenarios that expect a downed hero to end the run, or Space to attack, change with the ticket that changes the behaviour.
- Fun is judged by people: `.scratch/hand-play-backlog/issues/11-fun-nights-before-and-after.md`.

## Out of Scope

- New perks, badges, mobs, models, clips and voice recordings.
- Day events and changes to day length.
- A difficulty menu.
- Changes to the Moon-Eater's fight, beyond rescues and signature moves working in it.

## Further Notes

Perks for the signature moves are the natural follow-up once the moves feel good, then day events. The roadmap listed "night omens" and "last stand and revive" as ideas not chosen in 2026-10; this feature takes both up.
