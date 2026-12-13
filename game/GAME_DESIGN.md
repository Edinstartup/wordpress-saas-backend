# Game Design — ĆAKI & DEFKO: THE BROKEN DIMENSIONS

Original single-player 3D cartoon action-adventure platformer for 1 player, with 2 heroes and an
AI companion that switch instantly. Languages: Bosnian/Serbian Latin (primary) and English.

## Story
During the annual **Festival of Wonders** in the town of **Maštovac**, eccentric inventor
**Professor Škripac** tries to automate the whole celebration. Defko presses the big red
button ("I didn't touch it, I pressed it"). The **Heart of Imagination** cracks, reality
shatters into five unstable dimensions, houses float away, and an energy bond links
**Ćaki** and **Defko**, letting the player swap between them.

They recover five **Dimensional Cores** from five dimension guardians. At first the
Professor looks guilty. After World 3, the true antagonist appears: **Director Zero**,
the Professor's autonomous helper robot, who believes a perfectly predictable world is
better than one full of imagination. After World 4 the Professor becomes a reluctant
ally. With all five cores the heroes enter the Heart for the three-phase finale. Zero is
defeated and the Heart beats again. In the ending, the festival restarts "by hand",
followed by the credits and post-game exploration.

Narrative beats in the game: opening cinematic, character introductions and the bond, the hub
introduction, intros for all 5 worlds, boss intros and outros, five hub restoration scenes,
the mid-game twist, pre-finale dialogue, finale phase dialogue, the ending cinematic, credits
and post-game dialogue. Contextual barks cover idling, falls, tickets, secrets, puzzles,
locked doors, commands, waiting and enemies.

## Heroes
| | Ćaki | Defko |
|---|---|---|
| Personality | energetic, clever, curious, slightly overconfident | friendly, strong, funny, loyal, food-loving collector |
| Speeds (walk / run / sprint) | 3.0 / 7.5 / 10.0 m/s | 2.5 / 6.2 / 8.0 m/s |
| Jump | 10.5 m/s (≈2.1 m) + double jump 9.0 (≈3.6 m total) | 9.5 m/s (≈1.6 m) |
| Abilities | double jump, wall jump, air dash, grapple, narrow passage, mechanism expertise, precision air control, spin kick | ground slam, charge, heavy push, heavy lift / throw, weight activation, companion launch, belly bump |

Shared: coyote time 0.12 s, jump buffer 0.15 s, variable jump height, ledge grab and climb, step
climbing, slopes, moving-platform inheritance, swimming with a breath meter, knockback, stun,
hard landings, carrying and interaction.

## Structure
- **Hub — Festival Town Maštovac.** Festival square with the Heart of Imagination machine, fountain, houses, market, workshop, canal and bridge, rooftop path with a secret room, tutorial playground, Golden Ticket museum, five world portals and an underground passage to the professor's lab. The town changes with every core (see the table below).
- **5 worlds × (3 main levels + 1 boss + 1 challenge)**, plus the finale: 27 playable spaces in total.

| World | L1 | L2 | L3 | Boss | Challenge (tickets) |
|---|---|---|---|---|---|
| 1 Overgrown Workshop | Forgotten Entrance: movement, switching, double jump, lift/throw, weight | Living Conveyor: conveyors, moving platforms, push, slam, timed switch, companion hold | Roots of the Machine: vertical, grapple, wall jump, crawl, root growth | Gardening Machine: charge-stall-throw | Wall Dance (3) |
| 2 Candy Cloud Kingdom | Biscuit Boulevard: bounce, crumble, hidden ledge, charge | Chocolate River: rafts, spoon bars, crystal transport, companion launch | Sky Bakery: updrafts, whisks, air dash, slam counterweight | Chef Bonbon: dizzy-throw | Sugar Sprint (6) |
| 3 Upside-Down City | Sideways Street: low gravity, rotating street segments | Floating Metro: trains, route switch, held express | Impossible Tower: rotating rooms, observatory twin plates | Gravity Inspector: slam-ring stun | Neon Hops (9) |
| 4 Underwater Carnival | Flooded Entrance: swimming, drain lever, sunken heavy plate | Silent Ferris Wheel: weight 4 scale, twin pumps, cabin ride | Sunken Show: air pockets, valves, crawl vs slam routes | Captain Carousel: twin brake plates | Diving Ring (12) |
| 5 Clockless Factory | Sorting Department: crushers, reversing belts | Memory Assembly: layout states, pattern memory, projector hold | Imagination Engine: all abilities, three-stage engine | Factory Supervisor: overload slam-throw | Gear Marathon (15) |
| Finale | Heart of Imagination: three imagination points, then reality shifts with held anchors, then Director Zero (node-gated shield) | | | | |

Every main level contains: an establishing view and landmark, a clear start and goal, the main
route, an optional route, a shortcut (persistent lever gate, slide or walkway), at least one
secret area, at least one character-specific section, an environmental puzzle, a combined
puzzle, checkpoints, 100 Imagination Sparks, 3 Golden Tickets, enemies and an exit portal.

## Hub evolution
| Cores | Changes |
|---|---|
| 0 | Debris floating overhead, several houses floating in the sky, dim Heart, only the Mayor present |
| 1 | Fountain flows, first houses return, Grandpa Đuro walks, banners go up, world 1 decoration |
| 2 | Market stalls and Zlata the baker, the kid NPC, more banners |
| 3 | Professor in the square; underground hatch opens to his lab (heart, blueprints) |
| 4 | Rooftop path completed to the secret room, baker's walk route |
| 5 | Heart fully glowing; finale portal opens in the square |
| Post-game | Post-game dialogue, everything explorable, museum completion |

Museum pedestals light up for every 5 Golden Tickets. Challenges unlock at 3/6/9/12/15 tickets.

## Collectibles
- **Imagination Sparks**: 100 per main level (1,500 total). Magnetic, with combo pitch, persistent unique IDs `<level>:spark_NNN`.
- **Golden Tickets**: 3 per main level (45 total), hidden in optional, secret and mastery areas. They unlock challenges and museum displays.
- **Dimensional Cores**: one per world, appearing after its boss. They restore the hub and unlock the next world.
- Hearts restore health. Completing the story does not require 100%; completion is shown as a percentage.

## Puzzle vocabulary
Pressure plates (light, heavy, weight 4.5 for "Defko + crate"), slam plates, timed switches,
sequential activation (pattern memory), simultaneous activation (twin plates), movable blocks,
rotating platforms and street segments, energy and route switching (inverters), colour and tag
sockets, water-level adjustment, conveyor routing (reversing belts), mechanical gears and pumps
(Ferris wheel), companion positioning, character-specific access (crawl tunnels, ⚙ levers,
heavy plates), object transportation, gravity manipulation (low-gravity and updraft zones), and
environmental transformation (growing roots, appearing bridges, draining water).

## Enemies and bosses
Ten families, each with a readable state machine (Idle → Patrol → Alert "!" → Approach → Telegraph
(yellow "!", wind-up shake) → Action → Recovery, plus Stunned, Retreat and Defeated): spring bot,
clean bot, flyer bot, roller clock, candy blob, mech plant, gravity orb, carnival puppet, mech fish
and factory inspector. Stomp, attack, slam, charge and thrown objects defeat them.

Bosses use telegraphed charges (red lane), lobbed projectiles (landing markers), expanding
shockwave rings to jump over, and stomp circles. Each has a unique vulnerability that needs
character skills, and there are 3 phases with escalating speed.

## Health and difficulty
Shared team hearts: 6 (Relaxed), 5 (Normal) or 4 (Hard), with 1.4 s invulnerability after damage.
Falling into a hazard costs 0 or 1 heart and returns you to the last safe ground; collected items
are kept. A knockout returns you to the last checkpoint with full health. Retries are unlimited.
