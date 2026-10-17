# Khmer Wildlands: Under the Protectorate

**Game Design Document (GDD)**

**Document version:** 1.0   **Project status:** Initial Concept

## Project Summary

| Field | Details |
|---|---|
| Project Name | Khmer Wildlands |
| Subtitle | Under the Protectorate |
| Genre | Survival, Farming Simulation, Crafting, and Historical Adventure |
| Historical Setting | Cambodia during the French Protectorate period (1863–1953) |
| Target Platform | Android |
| Game Engine | Godot |
| Programming Language | GDScript |
| Art Style | 2D Pixel Art |
| Game Mode | Single-player, offline-first |
| Development Approach | AI-assisted development |
| Initial Budget | Under $100 USD |

---

Abstract

Khmer Wildlands: Under the Protectorate is a 2D survival farming simulation game set in Cambodia during the French Protectorate period (1863–1953). The game combines farming, resource gathering, crafting, exploration, trading, and historical storytelling to create an interactive experience inspired by traditional Khmer rural life. Players assume the role of a young Khmer villager striving to sustain their family and restore their village amid the economic and social pressures of the colonial era. By cultivating rice and vegetables, gathering natural resources, constructing shelters, trading goods, and exploring surrounding environments, players gradually improve their livelihoods and uncover stories reflecting Cambodian culture and history.

The game aims to balance accessible survival mechanics with meaningful cultural representation and historically informed storytelling. It will be developed as an offline, single- player 2D pixel-art game using the Godot engine. AI-assisted programming and asset creation will help reduce production costs and support development within an initial budget of less than $100 USD.

The initial release will focus on a small village, essential farming and crafting systems, basic survival mechanics, and a short narrative experience. Future development will depend on playtesting, historical research, player feedback, and the feasibility of expanding the game’s content.

Keywords: Cambodia, Khmer culture, French Protectorate, survival game, farming simulation, crafting, pixel art, historical adventure.

## 1. Project Overview

### 1.1 Game Concept

Khmer Wildlands: Under the Protectorate is a 2D survival farming game set in a fictional Cambodian village during the French Protectorate period.

Players manage a family farm while navigating the challenges of rural life. They gather resources, cultivate crops, craft tools, construct buildings, trade at local markets, and explore nearby wilderness areas.

The game combines the progression of a farming simulator with the resource management and exploration of a survival game. Its historical setting provides context for the characters, environment, economy, and narrative.

### 1.2 Vision

To create an engaging and affordable indie game that introduces players to Cambodian rural life, Khmer cultural identity, and the historical experiences of ordinary people through interactive storytelling.

### 1.3 Objectives

- Develop a playable 2D game within a budget of less than $100.
- Create a connected farming and survival gameplay loop.
- Represent Khmer culture and historical environments thoughtfully.
- Use AI tools to accelerate programming and asset production.
- Validate the gameplay concept with real players before expanding development.
- Establish a foundation for future content updates.

### 1.4 Design Pillars

Cultural authenticity: Incorporate researched Cambodian architecture, food, clothing, agricultural practices, and village life.

Meaningful survival: Make resource management, food production, energy, and preparation important to progression. Satisfying farming: Allow players to grow crops, manage harvests, and improve their household’s stability. Historical storytelling: Explore the effects of colonial-era economic and administrative pressures on everyday life.

Accessible gameplay: Provide simple controls, clear objectives, and understandable systems for mobile players.

Sustainable development: Prioritize reusable systems, manageable content, and free or low- cost production tools.

## 2. Target Audience

### 2.1 Primary Audience

- Players who enjoy farming, crafting, and survival games.
- Fans of 2D pixel-art indie games.
- Mobile gamers who prefer offline single-player experiences.
- Players interested in Cambodian culture and Southeast Asian history.

### 2.2 Secondary Audience

- Cambodian players interested in culturally relevant games.
- Students and educators interested in historical experiences.
- Players who enjoy exploration, village development, and narrative-driven gameplay.

### 2.3 Audience Validation

The intended audience is a hypothesis rather than a proven market. Initial testing should evaluate whether players understand the concept, enjoy the core gameplay loop, and want to continue playing.

## 3. Historical Setting and Narrative

### 3.1 Historical Context

The game is inspired by Cambodia during the French Protectorate period, which began in 1863 and ended in 1953.

The world draws inspiration from rural livelihoods, rice cultivation, traditional housing, village markets, river transport, local customs, and changing administrative and economic conditions. The game will use a fictional village to provide creative freedom while maintaining a researched historical foundation.

### 3.2 Story Premise

The player is a young Khmer villager returning to their family home after a period of disruption.

The family farm has deteriorated, available resources are limited, and the household must secure enough food to survive. The surrounding village is also experiencing economic and social pressures associated with the colonial administration.

Through farming, trading, crafting, exploration, and relationships with other villagers, the player works to restore the family property and support the wider community. As the story progresses, players encounter different perspectives on village life, local traditions, economic hardship, and changing authority.

### 3.3 Narrative Themes

- Family and responsibility.
- Cultural identity and traditions.
- Cooperation and community resilience.
- Land, agriculture, and livelihood.
- Economic pressure and social change.
- Personal choices within historical circumstances.

### 3.4 Historical Representation Principles

- Represent Khmer characters as individuals with agency, motivations, and diverse
- perspectives.
- Avoid presenting colonial rule as a simplistic or uniformly beneficial experience.
- Research historical practices, institutions, clothing, architecture, and objects.
- Clearly distinguish documented historical facts from fictional events.
- Avoid depicting fictional characters or events as real historical figures or incidents.
- Handle sensitive historical topics with care and appropriate research.

## 4. Core Gameplay

### 4.1 Core Gameplay Loop

The central gameplay loop is:

Gather → Farm → Craft → Trade → Survive → Improve → Explore

- Gather   → Farm → Craft → Trade → Survive → Improve → Explore

- ↺ Exploration unlocks new resources, and the loop starts again

*Figure 1. The core gameplay loop.*

## 1. Gather wood, stone, plant fiber, seeds, and wild food.

## 2. Plant and harvest crops to maintain a reliable food supply.

## 3. Craft tools and build useful structures.

## 4. Trade surplus goods for money and supplies.

## 5. Manage hunger, energy, and health.

## 6. Improve the family home and expand the farm.

## 7. Explore new areas to discover resources, characters, and story events.

Each activity should support another. Farming provides food and trade goods, while exploration supplies materials for better tools and buildings.

### 4.2 Daily Gameplay Cycle

A typical in-game day may involve:

- Morning: Check crops, water plants, and prepare food.
- Midday: Gather materials, trade at the market, or explore.
- Afternoon: Craft items, repair structures, and complete objectives.
- Evening: Prepare for the next day and return home.
- Night: Sleep to recover energy and advance the in-game clock.

This cycle should remain flexible. Players should be free to prioritize farming, gathering, or exploration according to their needs.

## 5. Farming System

### 5.1 Farming Mechanics

Players can prepare soil, plant seeds, water crops, and harvest produce.

Each crop has:
- A seed requirement.
- A growth duration.
- Water or care requirements where appropriate.
- A harvest result.
- A potential food or trading value.

Crop growth will use in-game time rather than real-world waiting periods.

### 5.2 Initial Crops

The first version will include three crops:

Crop                               Primary Purpose

Rice                               Main food resource and trading commodity

Corn                               Alternative food and trading resource

Leafy vegetables                   Quick-growing food source

*Figure 2. Concept growth stages, from seed to harvest. Top to bottom: rice, corn, leafy vegetables.*

These crops are initial design choices and should be checked against the intended historical setting and agricultural context.

### 5.3 Farming Progression

Players begin with a small plot and basic tools. As they progress, they can expand cultivated land, improve tools, and manage more crops.

Farming should provide a dependable way to produce food, while exploration and crafting improve farming efficiency.

## 6. Survival System

### 6.1 Survival Attributes

The initial game will include three attributes.

Attribute                                                     Function

Hunger                                                        Decreases over time and can be restored by
- eating.

Energy                                                        Decreases during work and exploration;
- restored by resting.

Health                                                        Reduced by hazards and restored through
- suitable recovery items.

### 6.2 Survival Rules

- Hunger should create a reason to produce and collect food.
- Energy should encourage players to plan daily activities.
- Health should provide consequences for environmental hazards.
- Resting should restore energy and advance the in-game day.
- Food should have clear and understandable effects.

### 6.3 Difficulty

The game should be challenging but not excessively punishing.

The initial version will not require complex illnesses, temperature simulation, advanced injury systems, or permanent character death.

## 7. Resource Gathering

### 7.1 Resource Categories

Initial gatherable resources include:

- Wood.
- Stone.
- Plant fiber.
- Wild fruit.
- Food crops.

### 7.2 Gathering Mechanics

Players interact with resource nodes to collect materials. Different tools may improve gathering efficiency. Some resources may require specific tools or access to new areas.

Resource nodes should have clear visual feedback and predictable interaction rules.

### 7.3 Resource Balance

The economy should encourage exploration without forcing repetitive grinding.

Essential resources must remain accessible. Rare resources should unlock meaningful improvements rather than becoming mandatory barriers to basic progression.

## 8. Crafting System

### 8.1 Crafting Mechanics

Players combine resources to create tools, equipment, and useful structures. The initial system will use a simple recipe interface that displays the required materials and available quantities.

### 8.2 Initial Recipes

Item                   Example Materials                               Purpose

Basic axe              Wood and stone                                  Gather wood more efficiently

Basic hoe              Wood and stone                                  Prepare farmland

Campfire               Wood and stone                                  Prepare simple food

Storage box            Wood                                            Store resources

Small shelter          Wood and plant fiber                            Establish a resting place

These are provisional gameplay recipes, not claims about historically accurate manufacturing methods.

### 8.3 Crafting Progression

Players begin with basic equipment and gradually unlock more useful recipes through exploration, objectives, and access to materials.

The first version should include only a small number of recipes to keep implementation and balancing manageable.

## 9. Building and Home Improvement

### 9.1 Building System

Players can construct and improve structures on designated tiles or building areas.

Initial structures include:

- Small shelter.
- Farming plots.
- Storage box.
- Campfire.
- Basic crafting station.

### 9.2 Home Improvement

Buildings provide functional benefits, such as additional storage, improved crafting access, or more farming space.

The player’s home should visibly improve over time, providing a clear sense of progression.

### 9.3 Visual Direction

Building designs should be informed by historical research into Khmer rural architecture during the selected period.

The game should avoid combining unrelated architectural styles or modern construction elements without an intentional explanation.

## 10. Trading and Village Economy

### 10.1 Market System

Players can exchange surplus crops, gathered resources, and crafted goods at a local market. Trading provides a way to obtain materials that are difficult to gather directly and creates an additional use for farming.

### 10.2 Currency

The game will use an in-game currency to simplify the initial economy.

If historically specific currency or prices are introduced, their use should be researched for the selected time and location.

### 10.3 Economic Progression

Players can use earnings to acquire seeds, supplies, tools, and selected building materials.

The trading system should remain understandable and should not become the only practical route to obtaining essential resources.

### 10.4 Historical Context

Market prices, taxation, and administrative pressures may appear as narrative or gameplay elements in later versions. Such systems must be informed by reliable historical research rather than invented historical claims.

## 11. World and Exploration

### 11.1 World Structure

The first version will use a small, handcrafted world divided into three areas.

- Village                             Jungle                                       Ancient Ruins

*Figure 3. Concept world map: the village and rice paddies (left), the jungle across the river (middle), and the*

- ancient ruins (right).

Village: The player’s home, farm, market, and community characters.

Jungle: Gathering locations, natural resources, wildlife, and exploration challenges. Ancient Ruins: A later-game area containing rare materials and narrative discoveries.

The ruins will be fictional or historically inspired unless a specific real location has been researched.

### 11.2 Exploration Mechanics

Players discover new areas by completing objectives, obtaining suitable tools, or finding routes through the environment. Exploration should provide useful rewards, including resources, recipes, characters, and story information.

### 11.3 Environmental Design

The world may include:

- Rice fields.
- Wooden houses and rural paths.
- Rivers and ponds.
- Tropical vegetation.
- Market stalls.
- Forest clearings.
- Historically inspired buildings and artifacts.

All major visual references should be reviewed for consistency with the intended period.

## 12. Characters and Storytelling

### 12.1 Initial Characters

- Player (front)             Player (side)                       Family Elder        Farmer

*Figure 4. Concept sprites. Placeholder designs to be checked against researched clothing of the period.*

The Player: A young villager responsible for restoring the family farm. Family Elder: Provides household context, traditional knowledge, and personal stories.

Farmer: Introduces crop cultivation and farming practices.

Market Trader: Teaches the player how to exchange goods and acquire supplies. Local Official: Represents selected administrative pressures associated with the colonial-era setting.

These characters are fictional unless explicitly identified and researched otherwise.

### 12.2 Dialogue

Dialogue should be concise and relevant to gameplay.

Characters may provide:
- Farming instructions.
- Crafting information.
- Trading opportunities.
- Personal stories.
- Historical context.
- Objectives and progression hints.

Dialogue should reflect the characters’ backgrounds without relying on stereotypes.

### 12.3 Quest Design

The initial version will use a short sequence of objectives rather than an extensive quest system.

Example objectives:

## 1. Repair the family shelter.

## 2. Plant and harvest the first crop.

## 3. Gather materials for a basic tool.

## 4. Trade produce at the village market.

## 5. Explore a nearby area.

## 6. Complete a story objective that helps the village.

## 13. Art and Audio Direction

### 13.1 Visual Style

The game will use 2D pixel art with a top-down perspective.

The visual direction should prioritize:

- Readable character silhouettes.
- Consistent sprite dimensions.
- A limited, coherent color palette.
- Simple but expressive animations.
- Clear distinctions between interactable objects and scenery.
- Reusable environment tiles.

### 13.2 Initial Art Assets

The initial asset list includes:

- Player character and basic animations.
- Ground and water tiles.
- Vegetation and trees.
- Houses and shelters.
- Farming plots and crop growth stages.
- Resource nodes.
- Tools and inventory icons.
- Market stalls.
- User interface elements.

AI-generated artwork may accelerate production, but assets must be checked for consistency and usability.

### 13.3 Audio

The first version requires:

- Walking sounds.
- Gathering and tool-use sounds.
- Planting and harvesting sounds.
- Crafting sounds.
- Ambient village and jungle sounds.
- A small amount of background music.

All third-party assets must have appropriate licenses for the intended commercial use.

## 14. User Interface and Controls

### 14.1 Mobile Controls

The game should support:
- A virtual joystick or directional controls.
- An interaction button.
- Inventory access.
- Farming and crafting actions.
- Survival status indicators.
- Pause and save options.

### 14.2 Interface Principles

- Make text readable on small screens.
- Use consistent icons and labels.
- Minimize unnecessary menus.
- Provide clear feedback when actions succeed or fail.
- Keep farming and resource collection simple.
- Avoid requiring precise gestures for routine actions.

### 14.3 Accessibility and Usability

Important status indicators should use both icons and text where possible. Controls should be tested on multiple screen sizes, and the game should remain understandable without extensive instructions.

## 15. Technical Architecture

### 15.1 Technology Stack

Component                                                            Technology

Game engine                                                          Godot

Programming language                                                 GDScript

Rendering                                                            2D

Initial platform                                                     Android

Game mode                                                            Offline single-player

Persistence                                                          Local save files

Version control                                                      Git

### 15.2 Proposed Systems

PlayerController: Handles movement, animation, and player interaction. InventorySystem: Manages collected resources, item quantities, and equipment.

FarmingSystem: Handles soil states, planting, watering, crop growth, and harvesting.

SurvivalSystem: Tracks hunger, energy, health, and recovery. CraftingSystem: Validates recipes and creates items.

BuildingSystem: Handles structure placement, construction costs, and upgrades.

TradingSystem: Manages market transactions, prices, and currency. WorldManager: Manages areas, resource nodes, and world progression.

SaveManager: Stores and restores player and world state.

UIManager: Manages inventory screens, status indicators, menus, and dialogue.

### 15.3 Data-Driven Design

Where practical, item definitions, crop properties, crafting recipes, and building costs should be stored as reusable data resources. This approach makes it easier to balance the game and add content without rewriting the main gameplay systems.

### 15.4 Save System

The game should save:
- Player location and survival attributes.
- Inventory and equipment.
- Crop states and growth progress.
- Built structures.
- Currency and progression.
- Unlocked areas and completed objectives.

Save data should be validated and tested to reduce the risk of corrupted or lost progress.

### 15.5 Performance Goals

The game should run smoothly on the intended Android test devices. To support performance:

- Use appropriately sized pixel-art assets.
- Avoid unnecessary real-time calculations.
- Reuse common environment assets.
- Keep background systems simple.
- Profile performance before adding large amounts of content.

## 16. Minimum Viable Product (MVP)

### 16.1 MVP Goal

The MVP will validate whether players enjoy the combined farming and survival gameplay loop.

### 16.2 Required Features

- One playable character.
- One small village map.
- Basic movement and interaction.
- Five initial resources.
- Three crops.
- Inventory management.
- Resource gathering.
- Farming and harvesting.
- Basic crafting.
- Hunger, energy, and health.
- One shelter and simple building placement.
- One trading interaction.
- Local save and load.
- One short story objective.
- Basic Android controls.

### 16.3 Out of Scope

The first version will not include:
- Multiplayer.
- A large open world.
- Complex combat.
- Advanced NPC artificial intelligence.
- Procedural world generation.
- Extensive voice acting.
- Large quest chains.
- Complex political simulation.
- Multiple historical campaigns.
- Online accounts or cloud saves.

These features may be considered after the MVP has been tested.

## 17. Development Roadmap

The schedule below is an estimate for a solo developer using AI assistance. Actual completion time will depend on development experience, debugging, and the quality of generated code and assets.

Phase 1: Prototype Goal: Validate movement and basic interaction. Tasks:

- Create the Godot project.
- Implement player movement.
- Build a small test map.
- Add resource collection.
- Test mobile controls.

Phase 2: Core Gameplay Goal: Establish the farming-survival loop.

Tasks:

- Implement inventory management.
- Add crop planting and harvesting.
- Implement survival attributes.
- Add basic crafting.
- Add shelter and storage.

Phase 3: Progression Goal: Connect the gameplay systems. Tasks:

- Add the village market.
- Implement trading.
- Add a short story objective.
- Connect the village and jungle.
- Implement local save and load.

Phase 4: Art and Polish Goal: Prepare a playable demo.

Tasks:
- Replace placeholders with consistent pixel art.
- Add essential sound effects.
- Improve the user interface.
- Test on Android devices.
- Fix bugs and improve usability.

Phase 5: Player Validation Goal: Determine whether the concept merits further investment.

Tasks:

- Recruit an initial group of testers.
- Observe how they learn the controls.

- Collect feedback about farming, survival, and progression.
- Identify confusing or repetitive mechanics.
- Prioritize fixes before adding content.

## 18. Budget Plan

Initial budget ceiling: $100 USD

Expense                                                                                        Estimated Budget

Godot and development tools                                                                                 $0

AI coding tools                                                                                          $0–$20

Art and sound assets                                                                                     $0–$10

Testing and initial promotion                                                                            $0–$20

Reserve                                                                                                 $20–$40

Estimated Total                                                                                        $20–$90

This plan assumes that the developer performs the work personally and uses free tools wherever possible. The budget excludes the value of development time and may not cover all publishing expenses. Confirm current subscription prices and publishing requirements before making purchases.

### 18.1 Budget Rules

- Use free tools until a paid tool solves a specific problem.
- Generate placeholder assets before producing final artwork.
- Build one gameplay system at a time.
- Test early rather than spending money on promotion immediately.
- Keep a reserve for unexpected expenses.

## 19. Monetization Strategy

Monetization should be introduced after the core gameplay is stable and player interest has been validated.

### 19.1 Rewarded Advertisements

Players may voluntarily watch advertisements to receive modest in-game rewards, such as additional supplies. Advertisements should not interrupt important gameplay moments.

### 19.2 Cosmetic Purchases

Potential optional purchases include:
- Character outfits.
- House decorations.
- Additional visual themes.
- Decorative farming items.

Cosmetic purchases should not be required to complete the game.

### 19.3 Premium Version

A future version may offer a one-time purchase to remove advertisements or unlock additional content.

### 19.4 Monetization Validation

Revenue is not guaranteed. Actual results depend on player numbers, retention, advertising rates, platform fees, and player behavior.

The initial priority is to establish an enjoyable game and measure whether players return.

## 20. Quality Assurance and Acceptance Criteria

The MVP is ready for external testing when:

- The player can move and interact reliably.
- Resources can be collected and stored.
- Crops can be planted, grown, and harvested.
- Crafting consumes the correct resources.
- Survival attributes update correctly.
- The player can construct at least one structure.
- Trading updates inventory and currency correctly.
- Progress can be saved and restored.
- Core gameplay works without an internet connection.
- The game runs on the intended Android test devices.
- No critical bug prevents completion of the initial objective.

Historical details and commercial asset licenses must also be reviewed before public release.

## 21. Risks and Mitigation

Risk                                                          Mitigation

Scope expansion                                               Limit the first release to one map and a small
- set of systems.

AI-generated code errors                                      Implement and test one system at a time.

Inconsistent artwork                                          Define a visual guide, palette, and sprite
- dimensions early.

Historical inaccuracies                                       Research reliable historical sources and
- distinguish fiction from fact.

Weak player retention                                         Test the core gameplay loop before expanding
- content.

Budget overruns                                               Prefer free tools and approve paid services
- selectively.

Save corruption                                               Validate save data and test interrupted saves.

Repetitive gameplay                                           Ensure farming, crafting, and exploration
- provide complementary rewards.

Uncertain monetization                                        Validate player demand before investing in
- advertising or paid content.

## 22. Success Metrics

Initial success should be measured through development quality and player feedback rather than revenue alone.

Development Metrics
- The MVP is completed within the available budget.
- All required gameplay systems work together.
- No critical progression or save/load bugs remain.
- The game is playable on the intended devices.

Player Metrics
- Players understand the controls.
- Players can complete the initial gameplay loop.
- Players find farming, gathering, and crafting understandable.
- Players express interest in exploring further.
- Testing identifies clear opportunities to improve retention and enjoyment.

After the first round of testing, use the results to decide which systems deserve further investment.

## 23. Future Expansion

Potential future features include:

- Additional crops and recipes.
- Livestock and animal care.
- Fishing and river travel.
- More village characters and relationships.
- Additional historical locations.
- More detailed seasonal systems.
- Expanded crafting and home customization.
- New story chapters.
- Additional exploration and survival challenges.

Future features should be prioritized according to player feedback, historical research, and available resources.

## 24. Final Design Direction

Khmer Wildlands: Under the Protectorate aims to combine accessible survival farming with a culturally grounded historical setting.

Its central gameplay loop is:

Gather resources → Grow food → Craft tools → Survive → Improve the village → Uncover its story.

The first release should prioritize:

- A small, polished, playable world.
- Clear and satisfying farming-survival mechanics.
- Thoughtful representation of Khmer culture.
- Historically informed storytelling.
- Simple mobile controls.
- Low-cost, maintainable technical systems.

AI-assisted development should accelerate production without replacing testing, historical research, or design decisions.

- The primary milestone is to build a small playable demo that proves the core
- concept before investing in a larger world, additional characters, or complex
- historical systems.
