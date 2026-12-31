# BLOODMOON: Game Bible, version 0.1

> Transcribed from `BLOODMOON_Game_Bible.pdf` (cover, contents page and footers left out). What Milestone 1 settled or proposed on top of this is in [DECISIONS.md](DECISIONS.md).

*An open-world supernatural action RPG. 2006. A backroad county. Something is hunting the hunters.*

*You were trained to kill monsters. Now you are becoming one.*

A modern American monster-hunting story with road-trip atmosphere, investigative cases, a living open world, and three playable werewolf forms.

> Document status: This is a foundational concept bible. Details that have not yet been chosen are identified as proposals or open decisions rather than treated as confirmed canon.

## 01. High concept & design pillars

- **Genre:** Open-world supernatural action RPG with investigation, horror, exploration and character progression.
- **Perspective:** Third-person is the recommended starting point; final camera style remains to be confirmed.
- **Setting:** Fictional American county, 2006.
- **Platform / engine:** PC prototype in Godot 4, developed iteratively with Claude Code.

### Logline

> A veteran monster hunter is infected by the werewolf he was tracking. Hunted by the organization that once employed him, he travels through a rural American county searching for a cure, uncovering supernatural cases and learning to control three increasingly dangerous forms before the infection takes away his humanity.

### Player fantasy

The player should feel like a road-weary paranormal investigator by day and a terrifying supernatural predator when the situation turns violent. The central hook is not simply being a werewolf: it is having to investigate, travel and make human connections while carrying a monster inside you.

### Core design pillars

- **Hunt the unknown:** Gather evidence, research folklore, identify a creature's weaknesses and choose how to confront it.
- **Three forms, three playstyles:** Human, hybrid and full werewolf forms change traversal, combat, investigation and social consequences.
- **2006 road-trip authenticity:** Backroads, diners, motels, flip phones, local radio, CRT televisions, early internet and practical research.
- **A world with secrets:** Towns, wilderness, witnesses, monster activity and hunter patrols make exploration feel unpredictable.
- **Power with a price:** Werewolf abilities are powerful, but transformation, exposure and loss of control have consequences.

## 02. Creative direction & 2006 setting

The intended tone is a modern supernatural road-horror series: eerie American towns, isolated highways, abandoned buildings, strange disappearances, folklore, dark humor where appropriate, and bursts of intense creature action. The inspiration is the atmosphere and case-based storytelling of Supernatural, not a direct use of its characters, scripts, logos, or protected storylines.

### Period details

| Area | 2006 treatment |
| --- | --- |
| Communication | Flip phones, calls, SMS, voicemail, landlines and payphones. No modern social-media ecosystem. |
| Research | Library archives, newspapers, printed case files, forums, search engines and a laptop. |
| Evidence | Digital cameras, camcorders, disposable cameras, audio recorders and physical clues. |
| Vehicles | Period-appropriate sedans, pickups, SUVs and muscle cars; no contemporary driver-assistance tech. |
| Entertainment | Local radio, CDs, burned discs, CRT televisions, DVDs and early flat-screen TVs. |
| Public knowledge | The supernatural is hidden. Witness accounts are dismissed, covered up or treated as hoaxes. |

### Visual language

Grounded contemporary America rather than medieval fantasy: wet asphalt, sodium streetlights, fluorescent diners, motel vacancy signs, pine forests, county roads, industrial yards, cheap apartments and fluorescent-lit police stations. Horror comes from familiar places becoming unsafe.

## 03. World & regions

Working location: Ashford County, a fictional region in the Pacific Northwest. This is a provisional setting choice, not a locked decision. It supports evergreen forests, logging roads, small towns, mountains, rain and isolated settlements.

### World structure

The target is one interconnected open-world region with several distinct sub-regions. The world should feel broad and explorable, but production should begin with a compact vertical slice rather than a huge map. Interior locations can initially be streamed or loaded separately where needed.

| Region | Identity & gameplay purpose |
| --- | --- |
| Ashford town | Main service hub: motel, diner, sheriff's office, local businesses, residents and rumors. |
| Blackwood Forest | Dense woodland, cabins, trails, caves, wildlife and werewolf tracking missions. |
| Hollow Creek | Rural settlement and farms; disappearances, local legends and isolated properties. |
| Old Mill District | Abandoned industrial buildings, warehouses, tunnels and dangerous creature lairs. |
| North Ridge | Mountain roads, lookout points, remote cabins and harsh weather. |
| County highways | Connective tissue for driving, roadside encounters, radio broadcasts and discoveries. |

### World navigation

The player travels by vehicle and on foot. The car acts as a mobile base for storing equipment, reviewing case notes, changing supplies and listening to radio broadcasts. Fast travel, if included, should not erase the value of road travel and roadside discoveries.

## 04. Protagonist & core story

### The protagonist

The main character is an experienced monster hunter. Their exact name, age, appearance, voice and personal history remain open. They have practical knowledge of supernatural creatures, field investigation, weapons and survival. They are not a chosen-one superhero at the start: they are skilled, resourceful and suddenly out of their depth.

### Inciting incident

> While tracking a dangerous werewolf, the hunter is attacked and scratched. The creature escapes. The protagonist begins experiencing heightened senses, abnormal healing, violent instincts and involuntary changes. The hunter's former organization declares the infection irreversible and decides the protagonist is now a threat that must be eliminated. The protagonist escapes and searches for a cure.

### Main narrative questions

- Who was the werewolf that infected the protagonist, and why did it attack?
- Is there truly a cure, or has the hunting organization concealed the truth?
- What is the origin of the infection and how does it relate to other werewolf packs?
- Can the protagonist protect people without exposing what they are becoming?
- What does retaining humanity mean when the monster's abilities may be necessary to survive?

### Story structure

A central main quest advances the cure mystery. Optional cases and regional storylines provide freedom between major beats. The game should not force a constant countdown: infection progression is better tied to story milestones, player choices and significant events than a real-time timer.

## 05. Transformation gameplay

Transformation is the signature mechanic. Each form must be useful and enjoyable, with distinct movement, combat, investigation and social affordances. The player should be able to switch forms during free-roam and combat, subject to a resource or contextual cost that is tuned during prototyping.

| Form | Primary role | Strengths | Limitations |
| --- | --- | --- | --- |
| Human | Investigation & tactics | Weapons, tools, dialogue, driving, stealth, technology and precise interactions. | Lowest physical strength and mobility; vulnerable in direct monster combat. |
| Hybrid | Flexible combat | Claws, enhanced strength, speed, senses, regeneration and some equipment use. | May alarm people; restricted social interactions and equipment handling. |
| Full werewolf | Predator & traversal | Powerful melee, pounce, sprint, scent tracking, intimidation and breaking certain obstacles. | Cannot drive or use human tools; most civilians react with fear; limited interaction. |

### Form-specific exploration

- **Human:** inspect evidence, use keys and devices, talk to witnesses, operate vehicles, set traps and access ordinary spaces.
- **Hybrid:** detect nearby threats, cross difficult terrain, reach ledges, break weakened barriers and fight efficiently.
- **Full werewolf:** follow scent trails, track targets over distance, leap gaps, move rapidly through wilderness and overpower certain enemies.

### Transformation UX

A quick-select or radial selector is recommended. Transformations should have readable animations, audio cues and clear feedback. The exact controller mapping should be decided after the first playable prototype. Avoid locking a specific button layout into early architecture.

## 06. Infection, humanity & progression

The infection is both a narrative condition and a progression system. It should create tension without making ordinary play frustrating.

| Stage | Narrative / gameplay expression |
| --- | --- |
| Early infection | Heightened smell and hearing, unusual healing, dreams, flashes of aggression and first controlled changes. |
| Awakening | Stronger forms and new abilities; instincts become harder to suppress; witnesses and allies may notice changes. |
| Near-consumption | Powerful abilities but greater risk of losing control in specific story or gameplay situations. |

### Systems to prototype

- **Instinct resource:** fuels selected transformations or supernatural abilities. It can recover through time, feeding mechanics, combat or other design choices; the exact recovery model is undecided.
- **Control:** a separate measure from infection severity. Stress, injury or certain abilities may challenge control.
- **Suppressants:** temporary treatment items that reduce symptoms or delay consequences, but do not solve the underlying infection.
- **Humanity / reputation:** choices and public exposure affect trust, relationships and how settlements respond.

> Important distinction: infection progression, transformation energy and moment-to-moment control should be separate variables if they serve different gameplay purposes. Do not combine every consequence into one meter.

## 07. Monster hunting & case structure

The case loop is inspired by episodic supernatural investigation. A case begins with a rumor, report, disappearance or strange event. The player gathers evidence, forms a hypothesis, researches the creature, prepares equipment and chooses an approach.

### Core case loop

| Step | Player activity |
| --- | --- |
| 1. Discover | Hear a rumor on the radio, meet a witness, find a notice or encounter an unexplained event. |
| 2. Investigate | Visit locations, photograph clues, inspect tracks, interview people and search records. |
| 3. Identify | Compare evidence with folklore and determine what creature may be involved. |
| 4. Prepare | Choose weapons, traps, protective items and supplies appropriate to the target. |
| 5. Hunt | Track, confront, capture, drive away or kill the creature, depending on the case. |
| 6. Resolve | Report findings, hide evidence, help survivors or make choices that affect the region. |

### Example case: The Hollow Creek Murders

A rural town reports a series of disappearances. The sheriff suspects a human killer. The player examines a scene, interviews residents, discovers unusual claw marks and follows a blood trail into the woods. Research reveals a possible werewolf connection. The player can use human tools and traps, hybrid senses or full-wolf scent tracking to locate the creature. The final encounter may change depending on evidence and preparation.

### Creature roster — initial targets

Werewolves, vampires, ghosts, shapeshifters, witches and demons are proposed creature categories. Each must have distinctive evidence, behavior, weaknesses and encounter rules. The first playable build should include only one enemy type plus one simple human hostile archetype; expand the roster after the investigation and combat systems work.

## 08. Open-world systems

| System | Design intent |
| --- | --- |
| Day / night | Changes visibility, NPC activity, creature behavior and the risk of traveling. |
| Weather | Rain, fog and storms shape atmosphere and can affect tracking or visibility. |
| NPC routines | Residents follow basic schedules and react to danger, rumors and witnessed transformations. |
| Witness exposure | People may report, record or spread accounts of supernatural events; exposure can trigger consequences. |
| Dynamic encounters | Roadside incidents, strange sounds, abandoned vehicles, hunter patrols and creature activity. |
| Safe locations | Motels, hideouts and selected friendly locations provide rest, resupply and story interactions. |
| Reputation | Settlements, hunters and supernatural groups may respond differently based on player actions. |

### Open-world activities

- Optional monster contracts and investigation cases.
- Discoverable lairs, abandoned properties, caves and hidden facilities.
- Collectible folklore, newspaper clippings, field notes and creature records.
- Vehicle exploration, roadside discoveries and radio broadcasts.
- Crafting, equipment upgrades and safehouse improvements.
- Relationships with recurring witnesses, locals, hunters and supernatural characters.

## 09. Combat, equipment & crafting

Combat should support three approaches: tactical human hunting, adaptable hybrid fighting and high-risk full-wolf aggression. The player should prepare for a hunt rather than rely on one universal weapon.

### Human equipment

Proposed equipment includes firearms, melee weapons, flashlights, cameras, traps, protective items, first-aid supplies and research tools. Specific weapon balance and inventory limits remain to be designed. Equipment should fit the 2006 setting.

### Werewolf abilities

| Ability family | Examples |
| --- | --- |
| Mobility | Sprint, dodge, pounce, leap and climb selected surfaces. |
| Senses | Scent trails, hearing cues, threat detection and supernatural traces. |
| Offense | Light claw combo, heavy strike, grab, pounce and area attack. |
| Defense | Regeneration, resistance and temporary defensive stance. |
| Control | Ability upgrades that improve precision, duration or stability of forms. |

### Progression

Use three linked skill branches: Hunter (human tools, firearms, stealth and investigation), Hybrid (claws, agility, transformation efficiency and mixed combat), and Beast (strength, senses, mobility and control). Progression should reward completing cases and exploring rather than requiring repetitive grinding.

### Crafting

Crafting can turn collected materials and research into ammunition, traps, medical supplies, suppressants and equipment upgrades. Recipes should be discovered through field notes, vendors, NPCs or case rewards.

## 10. Narrative, factions & choices

The protagonist's former monster-hunting organization is a major antagonist force, but its name, leadership, methods and true motives are not yet finalized. It should have a credible reason to fear an infected hunter while also hiding information that complicates its public mission.

### Proposed factions

| Faction | Possible role |
| --- | --- |
| The Order (working name) | The protagonist's former organization; monitors supernatural activity and hunts threats. |
| Local law enforcement | Investigates disappearances and disturbances without understanding their supernatural cause. |
| Werewolf packs | Different groups with conflicting views on humans, infected people and the protagonist. |
| Independent hunters | Potential allies, rivals or morally ambiguous contractors. |
| Other supernatural groups | Vampires, witches, spirits and other creatures with their own motives. |

### Choices and endings

Choices should affect relationships, regional outcomes, who learns the protagonist's secret and how the cure mystery resolves. Proposed ending directions include curing the infection, learning to control it while remaining partly transformed, embracing the werewolf identity or taking leadership of a supernatural faction. These are possibilities, not locked endings.

## 11. Audio-visual direction

### Visual target

Grounded, cinematic, atmospheric and readable. Prioritize strong lighting, silhouettes, environmental storytelling and convincing transformation animation over excessive visual complexity. The game should feel like a 2006 supernatural TV episode expanded into an explorable county.

### Audio target

- **Road ambience:** tires on wet asphalt, wind, insects, distant traffic and radio static.
- **Investigation:** restrained drones, subtle stingers, room tone and sound cues for evidence.
- **Werewolf senses:** layered directional audio, heartbeat, breathing and distinct scent-tracking feedback.
- **Transformation:** physical, painful and weighty audio rather than a clean magical sound.
- **Music:** original or properly licensed rock, hard rock, alternative and atmospheric score. Do not assume commercial songs can be distributed without licenses.

2006 radio can be a signature feature: local news, weather, traffic, odd call-ins, regional advertisements and music help the county feel alive and period-authentic.

## 12. Godot 4 / Claude Code production plan

### Development principle

> Build a small, complete playable slice first. Do not ask Claude Code to generate the entire open world in one pass. Work in vertical slices, keep systems modular, test after each milestone and maintain a written architecture document so generated code stays consistent.

### Recommended technical direction

| Area | Starting approach |
| --- | --- |
| Engine | Godot 4.x, 3D project; use a compatible stable release and avoid upgrading mid-sprint. |
| Player | CharacterBody3D with a state-driven movement controller and third-person camera. |
| Forms | One player controller with form-specific state/configuration, animation sets, abilities and interaction rules. |
| Combat | Separate health, damage, hit detection, attack data and enemy behavior components. |
| AI | Finite-state or behavior-tree-like architecture for patrol, investigate, chase, attack, retreat and search. |
| World | Modular terrain and environment chunks; stream or load areas only after a small region is stable. |
| Quests | Data-driven case definitions, objectives, clues, conditions and outcomes. |
| UI | Separate HUD, inventory, case journal, map, transformation selector and settings. |
| Save system | Versioned save data for player state, inventory, quests, world flags and settings. |

### Suggested project structure

```
res://
  scenes/
    player/
    enemies/
    world/
    locations/
    vehicles/
    ui/
    interactables/
  scripts/
    player/
    forms/
    combat/
    ai/
    quests/
    inventory/
    world/
    save/
  data/
    creatures/
    items/
    cases/
    dialogue/
    abilities/
  assets/
    characters/
    environments/
    audio/
    animations/
  docs/
    GAME_BIBLE.md
    TECHNICAL_ARCHITECTURE.md
    TASKS.md
    DECISIONS.md
```

### Claude Code workflow

- Give Claude one bounded task at a time, with acceptance criteria and the exact files it may change.
- Ask it to inspect the existing project before editing; do not let it overwrite working systems without explaining the change.
- Require a short implementation summary, changed-file list and manual test steps after each task.
- Keep scenes, scripts and data separate. Prefer reusable components and resources over giant player scripts.
- Run the project and test every milestone before requesting the next feature.
- Maintain TASKS.md and DECISIONS.md so architecture and unresolved design choices remain visible.

### Vertical-slice roadmap

| Milestone | Deliverable / success test |
| --- | --- |
| 1. Movement prototype | One test map; third-person movement, camera, sprint, jump, dodge and interaction. |
| 2. Three-form prototype | Switch forms; each has distinct movement, animations placeholder, attacks and sensory ability. |
| 3. Combat prototype | One werewolf enemy, one human hostile, health, damage, hit reactions and defeat states. |
| 4. Investigation case | One short case with evidence, journal, research clue and a final encounter. |
| 5. Small open-world slice | One village, one forest area, connecting road, vehicle, day/night and a few NPC routines. |
| 6. Progression and persistence | Inventory, upgrades, infection variables, quest flags and reliable save/load. |
| 7. Content expansion | Add further regions, creatures, cases, side activities, story chapters and polish. |

## 13. Scope, risks & open decisions

### Scope reality check

A seamless open-world 3D RPG with vehicles, multiple biomes, complex NPC routines, investigation systems, branching quests and three fully animated player forms is a large project. For a solo or small-team workflow, the realistic route is to prove the core loop in a compact region and expand only when the fundamentals are reliable. Use placeholder assets early; do not block gameplay development on final art.

### Key production risks

- **Transformation complexity:** three forms multiply animation, collision, movement, combat and interaction work. Build one form at a time, then unify them.
- **Open-world performance:** large environments and AI can overwhelm a project. Profile early and use modular regions, visibility and streaming strategies.
- **Scope creep:** a large monster roster and many side activities can delay the core game. Limit the first slice to one case and a small set of systems.
- **AI-generated code drift:** Claude Code may create duplicate systems or inconsistent patterns. Keep architecture notes, review diffs and test continuously.
- **Content burden:** cases need writing, clues, locations, dialogue and outcomes. Build reusable case templates and data-driven quest tools.

### Open decisions to finalize

| Decision | Current status |
| --- | --- |
| Final title | BLOODMOON is a working title. |
| Exact county / geography | Ashford County and Pacific Northwest are proposals. |
| Camera perspective | Third-person recommended; not confirmed. |
| Art style | Grounded modern supernatural horror; exact realism level not confirmed. |
| Universe connection | Original universe vs licensed/official Supernatural universe not decided. Original is recommended for an independent project. |
| Protagonist identity | Name, age, appearance, voice and personal history undecided. |
| Hunter organization | The Order is a working name; structure and motives undecided. |
| Werewolf rules | Natural-born packs, infected humans, silver, moon phases and cure mechanics need final rules. |
| Transformation controls | Radial or quick-select concept; exact input mapping undecided. |
| Ending structure | Multiple possible outcomes proposed; final canon undecided. |

### North star

> Every major system should reinforce the same fantasy: you are a monster hunter trying to save yourself, driving through a familiar 2006 America where every strange case could reveal something about the infection—and every time you unleash the beast, you risk becoming the thing you once hunted.
