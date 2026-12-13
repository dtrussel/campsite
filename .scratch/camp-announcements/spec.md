# Camp announcements

Status: ready-for-agent

From the `/improve-codebase-architecture` review of 2026-12-10 (candidate 2, "Camp announcements decide what is worth showing; the HUD only draws it") and its grilling (Q6–Q9, Q14–Q18). Built after `.scratch/hero-work-sites/spec.md`.

## Problem Statement

The HUD is the largest script in the game, at about a thousand lines, and it is one of the files that changes most. It draws the screen, and it also decides what the player is told and when:

- **First sightings.** It remembers which mob kinds it has introduced in a banner, but only in memory, so after a Continue every kind is introduced again.
- **Story cards.** It decides when the first Glow Shard's story card shows, by reading the run's stats, and it queues a card behind one that is still talking.
- **Pacing.** It holds the "Level up!" banner back during a restore, hides banners under an open perk pick, and delays an imp's introduction so the "Night" banner reads first.
- **Thieves and bosses.** It wires itself to each thief's steal and escape and to each boss's phases.
- **Ability readiness.** It works out for itself whether eating, a bandage or a torch is usable, with its own copy of the meal's berry cost, so the slot can disagree with what the action really allows.

Other modules reach the HUD by looking it up in a group and calling methods by name. The perk system does this to raise the perk pick and its toasts, and the bark director to ask whether a story card is open. The smoke tests read seven of the HUD's private fields, call one of its private handlers, and rely on three methods that exist only for them. A rule about what is worth announcing can only be tested by standing up the whole HUD.

## Solution

A new **Announcements** module decides what is announced and when. It turns what happens in the run into **Announcements** (banners, story cards, toasts and the boss bar), applies the rules for first sightings, queueing and pacing, and hands each one to a display. The HUD becomes that display: it lays out and animates what it is handed, and reports back when the player dismisses a story card. Mob kinds already met are part of the run state, so a Continue doesn't introduce them again. The perk pick goes through the same module as a separate request that answers with the chosen perk. Ability readiness becomes a question the player's hero answers, the same rule its actions use.

For the player, nothing on screen changes, except that after a Continue mobs met earlier in the run are no longer introduced again, and an ability slot is lit exactly when the action works.

## User Stories

1. As a player, I want the day, sunset, night and dawn banners to keep showing at the same moments, so that the run's rhythm is unchanged.
2. As a player, I want a mob kind introduced with its description the first time it appears in a run, so that I learn what it does.
3. As a player, I want a mob kind I already met this run not to be introduced again after a Continue, so that the banners stay meaningful.
4. As a player, I want a fresh run to introduce every mob kind again, so that a new run starts like a new run.
5. As a player, I want an imp's introduction to wait until the "Night" banner has been read, so that the two don't trample each other.
6. As a player, I want a building-breaker's, a thief's and a boss's arrival announced in their own colours, so that I know what's coming.
7. As a player, I want a thief's theft and escape announced with what it took, so that I know what I lost.
8. As a player, I want the boss bar to appear when the boss rises and leave when it is calmed, so that I can track the fight.
9. As a player, I want the boss's phase changes announced, so that I know when it changes behaviour.
10. As a player, I want the first Glow Shard of a run to open its story card, so that I learn what shards are for.
11. As a player, I want a dawn's story beat to open as a story card, so that Mum's notes and the kids' talk still reach me.
12. As a player, I want a new story card to wait while one is still talking, so that I never miss a line.
13. As a player, I want queued story cards to be dropped when the run ends, so that nothing pops up over the end screen.
14. As a player, I want the "Level up!" banner when my hero levels up, but not while a saved run is being restored, so that a Continue starts quietly.
15. As a player, I want banners not to show under an open perk pick, so that the cards stay readable.
16. As a player, I want the Moon Lantern's glow stages, crafting my first torch, a companion going down, a day chest appearing and the end of a run announced as today, so that I'm told the same things.
17. As a player, I want a toast when a badge is earned, a journal page is found or a hero takes a perk, so that progress is acknowledged.
18. As a player, I want the perk pick to work as today, including picking on its own after the auto-pick time, so that levelling up is unchanged.
19. As a player, I want the eat slot to light only when my hero can really eat (a snack, or enough berries for a meal), so that the slot never lies.
20. As a player, I want the bandage slot to light only when my hero can bandage the companion right now, so that pressing it does something.
21. As a player, I want the torch slot to light only when a torch can be placed, so that the slot matches the key.
22. As a player, I want barks not to talk over an open story card, so that the voices don't overlap.
23. As a developer, I want every rule about what is announced and when in one module, so that I change announcement behaviour in one place.
24. As a developer, I want the HUD to only draw what it is handed, so that I can restyle it without touching game rules.
25. As a developer, I want game modules to announce through one module instead of looking the HUD up, so that nothing depends on the HUD being in the scene.
26. As a developer, I want a test recorder to stand in for the HUD, so that I can test announcement rules without the HUD.
27. As a developer, I want the perk pick answerable by the recorder at once, so that tests don't drive the real picker.
28. As a developer, I want the mob kinds met to be saved and restored with the run, so that the "first sighting" rule is correct across a Continue.
29. As a developer, I want ability readiness answered by the player's hero, so that the HUD and the actions can never disagree.
30. As a developer, I want the HUD's test-only methods gone, so that the HUD's interface is what the game needs.
31. As a developer, I want the HUD to find both heroes through the Party and read the companion's task through a typed method, so that it stops reaching into nodes by name.
32. As a developer, I want the architecture doc and glossary to describe Announcements, so that the next reader knows where the rules live.

## Implementation Decisions

- **Announcements is an autoload.** It listens to the run's events, the same signals the HUD listens to today (time of day, mob spawns, lantern stages, level-ups, crafting, a companion going down, badges, day chests and journal pages, the dawn beat, resources for the first shard, the run ending), and to each spawned thief and boss. It applies the rules and hands the result to the display. Modules that announce directly (the perk system's "took a perk" toast) call it instead of the HUD.
- **What an announcement is.** One of four kinds:
  - a banner (text, colour, optional subtitle);
  - a story card (a beat and a hint);
  - a toast (text, icon, colour);
  - the boss bar (show for a boss, or hide).

  The perk pick is not an announcement: it is a separate request that answers with the picked perk (or the auto-pick).
- **The display seam.** The HUD registers itself with Announcements as the display when it enters the camp and unregisters when it leaves. The display's interface is: show a banner, show a story card (and report back when the player dismisses it), show a toast, show or hide the boss bar for a boss, and run a perk pick that answers with the chosen perk. Two adapters satisfy it: the HUD and a test recorder, which records what it was handed and answers a perk pick at once with the first card. With no display registered, announcements are dropped, except that the queue of story cards is kept.
- **Rules that move into Announcements:**
  - First sightings: the mob kinds met this run, and the description subtitle on the first one.
  - The banner for each mob type (boss rises, building-breaker, thief, theft, escape, a plain first sighting) and the boss's phase changes and calming.
  - The imp's introduction held about 2.5 s so the "Night" banner reads first, and dropped if the run has ended by then.
  - The first Glow Shard's story card, decided from the run's events, not by the HUD reading the stats.
  - Story-card queueing (a card still talking is never cut short) and dropping the queue when the run ends.
  - Holding the "Level up!" banner back during a restore.
  - Not showing banners while a perk pick is open.
  - The banner text and colour for every event in the problem statement's list (day, sunset, night, dawn, lantern stages, torch, companion down, day chest), and the toasts (badge earned, journal page, perk taken).
- **Met mobs are run state.** Announcements is a **Saving system**: it saves, loads and resets the mob kinds met this run, in the Run session's declared order, so a Continue keeps them and a new run resets them. The save gains one key; old saves without it load as "none met".
- **The perk pick.** The perk system asks Announcements for a pick with the cards and the auto-pick time, and gets the chosen perk back. It stops looking up the HUD. The HUD's picker, and its auto-pick, behave as today.
- **"Is a story card open?"** Announcements answers it. The bark director asks Announcements instead of the HUD.
- **Ability readiness is a question for the player's hero.** The player's hero answers whether it can eat now (a snack, or enough berries for a meal), bandage now (a bandage and the companion in reach and hurt), and place a torch now. Its own actions use the same answers, so the HUD slot and the action can't disagree. The HUD's slots ask these questions and keep their counts. The attack, gather, craft and build slots are unchanged.
- **What the HUD keeps.** Layout and animation of every widget; the sunset vignette pulse (visual feedback, not an announcement); portraits, health, the companion's task, the resource tray, the lantern dial, build mode's hints. It finds both heroes through the Party and reads the companion's task through a typed accessor on the companion role, not by reading a property by name.
- **What goes.** The HUD's `hud` group lookup by other modules; its first-sighting memory; its story queue; its test-only methods (boss bar visible, banner hidden, banner subtitle).
- **Glossary.** **Announcement** is in the glossary under "On screen" (added in the grilling). The module is named after it.
- **Docs.** The architecture doc gains Announcements in the autoload table and its own section (the display seam, the rules it owns, its run state); the HUD section shrinks to drawing. The Run session's list of saving systems includes Announcements.

## Testing Decisions

- **What a good test is here:** it raises a real game event in a real camp and asserts on what the display was handed, in order, through the test recorder. It never reads the HUD's private fields or calls its private handlers. A rule is tested once, at Announcements, not again at the HUD.
- **Smoke tests move to the recorder.** The story, barks, boss, perks, dawn notes, journal and badge scenarios replace their HUD private-field reads and test-only methods with assertions on the recorder: the banner texts and subtitles, the story cards and their queueing, the toasts, the boss bar's show and hide, and the perk pick answered at once.
- **New checks:**
  - a mob kind is introduced once in a run, again in a new run, and not again after a Continue;
  - the imp's introduction comes after the "Night" banner;
  - a story card waits for one still talking, and the queue is dropped when the run ends;
  - no "Level up!" banner while restoring;
  - no banner while a perk pick is open.
- **One HUD rendering check stays:** handed a banner, a story card and a toast, the real HUD shows them, so the display adapter itself is covered.
- **Unit tests** for the player's hero's readiness answers (eat with a snack, with two berries, with one; bandage in and out of reach; torch), and that each action refuses exactly when its answer is no.
- **Save round trip:** the met mob kinds survive a save and load, and an old save without them loads as none met. The existing blueprint save and run lifecycle scenarios are the prior art.
- **Prior art:** the smoke scenarios already watch signals and wait on conditions (`_wait_until`); `profile_memory_store.gd` is an in-memory adapter of the same shape as the recorder.

## Out of Scope

- **Changing what is announced.** Same texts, colours, timings and pacing, apart from the first-sighting fix after a Continue.
- **Moving the perk-pick UI out of the HUD,** or changing its look or auto-pick.
- **The end screen's own story and the story book,** which are their own screens. The bark director still checks the story book itself.
- **Barks and speech bubbles:** the bark director keeps its own pacing; it only asks Announcements whether a story card is open.
- **The HUD's look and layout.**
- **Hero work sites:** the sibling spec, which lands first.
- **The run-end module** (the review's candidate 3) and the HUD's reads of run stats for display, if any remain.

## Further Notes

- **Restore order.** Announcements must be restored before any event that could announce fires during a Continue. Its place in the Run session's order should sit with the other world-facing systems; the restore guard already holds the "Level up!" banner back.
- **Old saves.** A save from before this change has no met mobs; it loads as none met, so the first sighting of each kind after that Continue is introduced once more. That is acceptable.
- **Built after hero work sites** so the readiness questions land on the cleaned-up player's hero.

## Tickets

In `issues/`. Start after the hero work sites spec (the user's order, Q10); only 06 truly depends on it.

1. `01-announcements-seam-time-of-day.md`: the seam and the time-of-day banners (tracer bullet).
2. `02-mob-arrivals-and-boss-bar.md`: first sightings as run state, mob banners, the boss bar. Blocked by 01.
3. `03-story-cards.md`: story cards, their queue, barks asking Announcements. Blocked by 01.
4. `04-banners-toasts-perk-pick.md`: the other banners and toasts, the restore hold, the perk pick. Blocked by 01.
5. `05-hud-renderer-only.md`: HUD cleanup, tests off private fields, docs. Blocked by 02, 03, 04.
6. `06-hero-ability-readiness.md`: the player's hero answers readiness. Blocked by hero work sites 03.

02, 03 and 04 can run in parallel; they each add to Announcements, so expect small merge conflicts.

## Comments

- **2026-12-10, grilling:** the user agreed: banners, story cards, toasts and the boss bar are announcements, while the perk pick stays a request and the vignette stays in the HUD (Q6); Announcements is an autoload with the HUD as its display and a test recorder as the second adapter (Q7); met mobs are run state (Q8); the player's hero answers ability readiness (Q9); Announcements owns queueing, yielding and the restore hold (Q14); tests assert on the recorder, the test-only methods go, and one HUD rendering check stays (Q15); the HUD reads heroes through the Party and the companion's task through a typed accessor (Q16); **Announcement** in the glossary (Q17); the perk pick routed through Announcements as a separate request (Q18). Delivery as two specs, hero work sites first (Q10).
- **2026-12-11, to-tickets:** the user approved six tickets: the seam first, mobs, story cards and the rest in parallel, then the HUD cleanup; readiness after hero work sites 03.
- **2026-12-12, review fixes** (review of the whole spec on the integration branch): a banner raised while a perk pick is open is now held, only the latest, and handed when the pick is answered (dropped if the run has ended, or if the pick is closed with `close_perk_pick()`), as the old HUD let it show once the picker closed; a mob kind counts as met only once its introduction reaches a display, so one dropped with no display or replaced during a pick is introduced again (the imp's held introduction re-checks this when its delay ends); `register_display()` opens the next story card kept while no display was registered; `close_perk_pick()` answers `on_picked` once and ignores the display's own answer, so a pick opened by that answer is no longer closed with it; the `node_added` hooks check `is_connected` first, so a node that re-enters the tree no longer logs a duplicate-connection error. Standards: shorter header docstrings in `announcements.gd`, the recorder and `hud.gd` (the display interface lives in the architecture doc); `PlayerController` is a `class_name` and the HUD calls `can_eat()`, `can_bandage()` and `can_place_torch()` statically; `test_player_readiness.gd` is now `test_player_controller.gd`; a `_has_display()` helper, `_moon_color()` throughout, `StoryCard.find_open()` shared by the smoke base and the screenshot sim, the HUD's `close_perk_pick()` using `PerkPicker.find()`; the story queue holds a typed `QueuedStory`; the recorder moved to `game/tests/automated/announcement_recorder.gd`, without a `class_name` (preloaded as `AnnouncementRecorder` by `smoke_scenario.gd`), since nothing shipped uses it and `tests/*` is excluded from the export. Smoke checks added in `announcements.gd`, `announcement_story_cards.gd` and `announcements_progress.gd`. Follow-ups, not done: split `announcements.gd` into helper scripts (progress, story cards, mobs); make `FIRST_SIGHTING_DELAY` an export.
