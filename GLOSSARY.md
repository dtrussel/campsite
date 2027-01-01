# Glossary

The words this project uses for its own concepts. Use them in code, tickets and docs. Story and world terms (the Moon Lantern, the Moon-Eater, mobs, places) are defined in `docs/design/story.md` and `docs/design/game-design-spec.md`.

## Heroes

- **Hero:** Leo or Nela. A hero takes hits, heals, attacks, gathers and levels up the same way whichever role it plays. The shared Hero module holds that behaviour. *Avoid:* "player" when you mean either hero.
- **Role:** how a hero is being played, either **the player's hero** (driven by input and pointer commands) or **the companion** (driven by its task AI). Each role adds only what differs: the player's hero takes the player's commands, and the companion does its task.
- **Party:** the two heroes of a run, and who plays which role. Ask the party for "the player's hero", "the companion" or "the other hero" instead of looking heroes up by group name.
- **Down:** a hero at 0 HP, waiting for a rescue. Being down does not by itself end the run; it ends when the player's hero is down and no rescue can come (both heroes down, the rescue already used that night, or the time ran out). Dawn gets a downed hero up. *Avoid:* "knocked out" in new code.
- **Rescue:** one hero getting the other back up by staying beside them, free, once per night for each hero. *Not* a bandage, which is a crafted item that revives the companion at once.
- **Signature tool:** a hero's crafted tool (Leo's stick, Nela's sling).
- **Hero gear:** the oversized camping gear that gives a hero their silhouette and makes them a champion of the camp (Leo's pack, bedroll and stick; Nela's lantern, pack and bunny). It is about how a hero looks. *Not* the signature tool, which is crafted and changes how a hero fights, though the same object can be both (Leo's stick).
- **Signature move:** a hero's one strong, aimed move on a cooldown (Leo's Big Whirl, Nela's Star Shot). The player always chooses when to use it; the companion uses its own by itself. *Not* the signature tool, which is crafted.
- **Tool tier:** one step of a hero's signature tool, crafted at the Crafting Table in order (tier 1: the Sturdy Stick or the Slingshot; up to tier 3). *Avoid:* "upgrade level".
- **Perk:** a card picked at level-up that changes a hero's stats or hits.
- **Contact frame:** the moment in an attack where the blow connects (the stick strikes, the sling lets go). A hero's hit lands then, after a short wind-up, not when the attack starts. *Avoid:* "hit frame", which is easily confused with the hit reaction.
- **Hit-stop:** a brief freeze of the attacker on its contact frame and of the target as the hit lands (the same moment for a swing; a pebble lands later). The rest of the game keeps running, and so do the frozen kids' spring chains.

## Runs

- **Run:** one play from hero select to a win or a loss. A run ends at the end screen. It is made of days and **nights**, and each night ends at **dawn**, when the game autosaves.
- **Wave:** all the mobs of one night. It arrives as pushes.
- **Push:** one group of mobs within a wave, coming from one or more sides (how many is the campsite's) after a warning, with a breather before the next. *Avoid:* "wave" for a single group.
- **Omen:** the twist a night will have (such as Swarm Night), made known that morning so the day can be spent preparing. Night 1 and the Moon-Eater's night have none.
- **Run state:** everything that belongs to one run and is gone when it ends. That includes resources, levels, perks, the time of day, the campfire, buildings, blueprints, torches and the heroes. It lives in the run save.
- **Saving system:** any module that holds run state. It saves, loads and resets its own state.
- **Run session:** the one module that starts, continues and resets a run. It walks the saving systems in a declared order and says when a restore has finished.
- **Run config:** what a run starts from, fixed until the run ends: the party, the campsite, the chapter (or an endless run, or neither), the nights to win, the seeds, and test settings such as the perk auto-pick time. The run config also answers the run's rules: which night the Moon-Eater comes, which dawn wins, how far an endless run is past the story. *Avoid:* inferring the chapter from the run length.
- **Endless run:** a run with no win and no Moon-Eater, on the one campsite there is (once there are more, the player chooses); it ends only in a loss, and how far it got can set a record.
- **Continue:** resuming a run from its save.
- **Warm-up:** getting everything a run can show ready while the loading screen is up, so nothing has to load in the middle of a night.
- **Run outcome:** how a run ended, as the profile hears it: the run config, whether it was won, the night it ended on and the run's stats.

- **Campsite:** the map a run is played on: its camp, lanes, groves and resources. Every run is on one campsite from start to end. There are two: Hollow Wood, where the chapters are played, and the Lakeshore, with a lake along its north side, three lanes and no Moon Lantern. A run of 3 nights at the Lakeshore belongs to no chapter. *Not* a named place on it, like Pine Grove, nor the camp, which is what the heroes build there. *Avoid:* "map" or "place" for it.
- **Campsite definition:** the data that makes one campsite: its groves, lanes, paths, water, resources and chest spots, and what its forest wall is made of. What only that campsite has, such as Hollow Wood's tent and well, is its own dressing. *Avoid:* "layout" or "map plan" in new code.

## On screen

- **Announcement:** a message shown to the player about the run: a banner, a story card, a toast, the boss bar or a push's warning. The Announcements module decides when and whether one shows (first sightings, queueing story cards, holding back during a restore or under a perk pick) and hands it to the display; the HUD is that display and only draws it. *Not* the perk pick, which is a request that answers with a perk, nor feedback such as the sunset vignette.

- **Graphics quality:** the one device setting (Low, Medium or High) that decides how much of the look is drawn, so weaker machines keep a steady frame rate. It never changes the rules of a run. *Avoid:* "graphics settings" for separate switches.
- **Dressing:** what stands in the world only for its looks, such as grass, flowers and clutter. New dressing never blocks a hero, a mob or a building spot, and gives nothing when gathered. It *makes way*: under a building, a blueprint or a torch it is hidden while that stands. *Not* a resource (a berry bush, a rock), which heroes gather, nor a building.

## Across runs

- **Profile:** what a player keeps across runs, such as the story beats seen, chapters won, records, badges, journal pages and unlocks. It is never deleted when a run ends. *Not* device settings (audio, look, auto-attack), which live apart.
- **Badge (Camp Badge):** a Scout-style milestone kept in the profile, such as First Night or Builder. Earned once, for good.
- **Journal page:** a page of Mum's journal, kept in the profile once found. Mum's dawn notes are pages; the rest come from a **day chest** (at most one a run, at the map edge) or a badge. Read in the scrapbook's Journal tab.
- **Scrapbook:** the screen the title's Journal button opens, with a Badges tab and a Journal tab.
- **Unlock:** something the profile opens for good, such as Chapter 2 (by winning Chapter 1), Endless (by winning Chapter 2), a cosmetic tint or a starting perk (by a badge), a building (the Scarecrow, the Berry Planter, the Camp Bell) or, later, a campsite. Unlocks are sideways or small, never a big head start.
- **Record:** a best value kept in the profile, like the furthest night an endless run reached (once there are more campsites, on each).

## Building

- **Blueprint:** a placed building that isn't finished yet. Heroes build it up, and refunds give back what was paid for it.
- **Work site:** a blueprint being built, a building being upgraded, or a damaged building being repaired. A hero *works* a site the same way in either role; the role only chooses which site and walks the hero into reach.
- **Shard:** the rare drop that feeds the Moon Lantern, Glow Lanterns, the Big Lantern upgrade and tool tiers 2 and 3.
- **Camp rank:** how far the camp has grown in this run. Improving the campfire raises it, each rank opens buildings and upgrades, and every run starts again at rank 1. *Avoid:* "camp level" (heroes have levels) and "stage" (the Moon Lantern's).
- **Upgrade:** a better version of a standing building, worked up in place by a hero. It belongs to the run. *Not* an **unlock**, which the profile keeps for good.
