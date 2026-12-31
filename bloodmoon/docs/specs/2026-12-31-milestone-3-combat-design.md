# Milestone 3: Combat prototype, and a better transformation (asked for 2026-12-31)

## Intent
Something fights back. The bible's success test (section 12): one werewolf enemy, one human hostile, health, damage, hit reactions and defeat states. The owner also asked for a cooler transformation, in the same build.

## Goals
- **Health** for the hunter and for enemies. Beasts take less from each blow and heal by themselves; the human heals slowly, and only when left alone.
- **Hit reactions:** a push, a flash, and a stagger when a blow (or several quick ones) is more than the body can stand up to. The slide goes through blows.
- **The watchman:** a man with an axe and a hard hat walking the south side of the Blackwood yard at night. He sees, hears, calls out, comes to look, chases, swings, loses you and goes back. Facing a beast he is frightened: slower to come near, and runs when badly hurt. Beaten, he goes down.
- **The other werewolf:** prowls the mill. Fast, circles, claws in twos, leaps from a distance, and can be staggered by a heavy blow. Beaten, it goes down but keeps breathing, and looking at it closely says who it may be.
- **Being beaten:** the hunter falls, the screen goes black, and the map starts again from where they came in.
- **A transformation you can watch:** the body breaks in jerks. Hands, arms and back outgrow the clothes, skin darkens, the clothes tear away and fur grows out while the camera closes in. Then a burst that throws back anything close. In a fight it is quicker. Turning human again is the reverse, short and quiet.
- **HUD:** health, a red edge when hurt, and the name and health of whoever is being fought.

## Non-goals
Guns, armour, first aid, inventory, several enemies working together, damage by body part, gore, saving, sound.

## Anti-goals
- Enemies that know where the hunter is without seeing or hearing them.
- Being knocked about with no chance to answer: after a stagger there is a moment in which another cannot happen.
- A change so long that nobody wants to change twice.

## Approaches
1. **Separate parts: health, blows, senses and behaviour, with an enemy built from the same form data as the player (chosen).** What section 12 of the bible asks for. A new creature is a data file and a scene.
2. **Enemies as players with a computer at the controls.** Least new code, but the player's controller carries camera, forms and interaction that enemies must not have.
3. **A behaviour-tree plugin.** More than two enemies need, and the project has no plugins.

## Left to the builder
All tuning, the layout, the words. Who the werewolf is stays a hint, listed in `DECISIONS.md` as a proposal.
