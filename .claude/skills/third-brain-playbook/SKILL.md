---
name: third-brain-playbook
description: >
  This skill should be used for any Roblox game development work: planning, building,
  reviewing, marketing or fixing a game's design (core loop, PvP, tutorial, economy,
  monetization, retention, map, thumbnails, icons, CTR). It is the Third Brain playbook
  of lessons from top Roblox developers, and every /third-brain command loads it.
metadata:
  version: "0.1.0"
---

# Third Brain: Roblox Hit-Game Playbook

This is a store of design lessons taken from successful Roblox developers. Use it when planning a new game, reviewing one, or working out why players leave or don't buy anything. Apply the lessons to the user's game. Don't just recite them.

Source 1: Tizzy RBLX, "I Made ANOTHER $25,070/mo Roblox Game (13.1k CCU)", Jul 2026. A PvP take on the build-to-survive genre (roll for pets, then defend them) went from about 1K to 13K CCU within two weeks of launch, with an average session of about 42 minutes.

Source 2: Tizzy RBLX, "How I Make High Quality Roblox Thumbnails with AI", Jun 2026. He breaks down why top thumbnails work, how to test them, and how he makes them with AI. His best thumbnail reached about 60M impressions.

## 1. Pick the concept
- Start from a genre that never goes out of style (build-to-survive, collect, tycoon) and add one twist. A PvE genre turned into PvP is a strong twist.
- Look for a market gap. Ask what players want as the successor to a current hit (for example a stealing-and-building game) and build that.
- Reuse what you learned from earlier attempts at the same loop, especially anti-cheat and monetization.

## 2. Core loop: depth over complexity
- You should be able to state the loop in one line, e.g. "Roll for pets, defend your pets."
- Keep mechanics few, simple and easy to read. The depth comes from the strategy players build out of them, not from piling on systems.
- Test it: can a new player understand every mechanic at a glance and still find new strategies after hours of play?

## 3. Why PvP
- With other players in the mix, the meta never gets "solved", so no two sessions are the same. That gives you replayability without making new content.
- Always offer a way out for players who don't want PvP: free private servers and co-op building.

## 4. Tutorial / onboarding (first 30 seconds)
- Deliver the game's promise (e.g. building and stealing) within the first 30 seconds.
- Don't teach several mechanics at once. Early tutorials that did this lost players.
- Teach through actions, not text. Example: making "lock your base" the first step tells players there's PvP without any explanation.
- Expect to go through many tutorial versions. Track the funnel step by step and fix the step where players drop off.

## 5. Economy and pacing
- Watch out for content running out too fast. If players reach end-game content within hours, slow things down. In the source game, removing auto-roll and the roll-speed upgrade fixed this.
- Make rolls tease rare items (show the near-miss and the rare pet flashing past). This roughly doubled purchase conversion.
- Price core items in soft currency, and offer Robux as a shortcut when the player is short on cash.
- Sell luck (luck upgrades for Robux) rather than skips that break the pacing.
- Follow current Roblox rules on odds disclosure for any paid random item.

## 6. Monetization
- Monetization comes down to the timing and placement of the moment a player wants something: offer the purchase exactly when the player feels the need (can't afford the pet, just got robbed, just saw a rare item).
- Retention is harder than monetization. Get the loop sticky first and optimize monetization after. A sticky game that isn't monetized well yet can still earn well.

## 7. Retention drivers
- Collection: an index to fill, and pets players get attached to.
- Ownership: a base the player built and is proud of.
- Sunk cost: the time (and Robux) already put into the base brings players back.
- Social: co-op, friends and private servers.
- Metrics to watch: session length (about 40 minutes or more is excellent), D1, and D7 (around 4% was the target here).

## 8. Map and level design
- Make the map small enough that action happens often. A big map with slow travel (boats) killed the pace and got shrunk.
- Add a central landmark that creates tactics, e.g. an island with climbable vines that opens new ways to steal.
- Plan live events that change the map: biome changes, an admin tower or admin abuse events.

## 9. Iteration and team
- Ship updates almost daily after launch, and act on player feedback (community Discord, comments).
- A small focused team works: one builder or scripter for the foundation, one person for VFX and monetization, one modeller.

## 10. Traffic
- Search and friend referrals are a sign that word of mouth is working. Fuel it with friend invites, co-op and shareable moments.

## 11. Thumbnails and icons (CTR)
**What a good thumbnail shows**
- The core fantasy: what the player gets to feel (power, outsmarting someone, getting rich, surviving).
- Big, readable faces with clear emotion (a smug grin, panic, anger). Emotion is the hook.
- The unique mechanic, teased with short text if needed (e.g. "Steal at Night", "Cure the Survivors"). For a sequel, show what's new compared to the original.
- Context for the title: thumbnail and title together should explain the game instantly.
- A simple background with strong color contrast. One or two characters is the default and three is fine if it stays clean. No clutter.
- Or a single character doing one clear action (a robber holding a money bag).

**Concepts to try** (test genuinely different concepts, not small variations)
- Before and after: noob vs pro, Level 1 vs Level 999. Great for tycoons and progression games.
- First-person view: works for PvP and also for role games (nurse, firefighter).
- A two-character scene: simple background, readable faces, one color that pops.
- One character plus one clear action.
- Noob and bacon-hair characters tend to perform well.

**Research**
- On Creator Exchange (creatorexchange.io), filter all games by visits, search a key verb from your game ("hack", "steal", "grow"), and study the most-visited games.
- Write down the themes and objects that keep showing up (e.g. hacker mask, green code) and reuse that visual language.
- Use the most recognizable real-world symbol for your theme, but check Roblox's rules on brands and IP before using real logos.

**AI workflow** (about 10 to 15 minutes per thumbnail)
1. Pick the concept first (e.g. a before/after split).
2. Make a rough mockup in Canva using in-game screenshots.
3. Generate with an AI image tool. Prompts must be very specific: the scene, colors that contrast (blue sky, green grass, a purple accent that pops), object sizes, and what to avoid.
4. Add big, short text.
5. Check readability on mobile, then iterate: bigger subject and logos, text that doesn't cover the key objects, no muddy brown tones, no clouds, details that are easy to read.
6. If the AI keeps getting a detail wrong, start a new chat and attach reference images.

**Testing**
- Preview every thumbnail and the icon at mobile, desktop and console sizes (e.g. qptr.io), and in search, charts and the icon view. The most common mistake is text that only reads on desktop.
- CTR naturally drops as impressions grow, so refresh the creative. Aim to test two or three new thumbnails a week. Most devs test far too few.

## Commands
Each mode is its own slash command in this plugin:
- **/third-brain-idea**: Generate 3 game concepts for the theme or genre given.
- **/third-brain-review**: Score the game 1 to 10 on each of §1 to §8 and §11, one line of reasoning each.
- **/third-brain-loop**: Stress-test the core loop (§2).
- **/third-brain-tutorial**: Write the first 60 seconds step by step as player actions, not text boxes (§4).
- **/third-brain-economy**: Map the progression curve (§5).
- **/third-brain-monetize**: List every moment a player wants something (can't afford it, just got robbed, just saw a rare item) and pair each with a product, its placement and a price tier (§6).
- **/third-brain-retention**: Check collection, ownership, sunk cost, social features and events (§7).
- **/third-brain-map**: Review map size and travel time, choose the central landmark, plan PvP chokepoints and stealing routes, and propose map events (§8).
- **/third-brain-thumbnail**: Run §11.
- **/third-brain-research**: Plan a Creator Exchange search (§11 Research) for the keyword verb given: which top games to study, what visual themes and mechanics to extract, and what gap to target.
- **/third-brain-launch**: Produce a pre-launch checklist: loop, tutorial, anti-cheat and secure remotes, data saving, monetization hooks, thumbnails ready for A/B tests, free private servers, a Discord, and a schedule for near-daily updates (§9).
- **/third-brain-postmortem**: Read CCU, session length, D1, D7, CTR and conversion against the benchmarks in the playbook (§7, §11).
- **/third-brain-learn**: Get the transcript or content (fetch the link; if YouTube blocks it, search for a transcript site).

## How to use this playbook
1. With no command, pick the closest mode, or run the game through §1 to §8 and §11 as a checklist.
2. Always apply the lessons to the user's actual game (check memory for its details). Never just recite them.
3. Name the weakest area (usually the tutorial, economy pacing or thumbnail) and give concrete fixes.
