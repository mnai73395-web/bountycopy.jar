"""Generate the 500 pets (prompt 3, Task 2) -> src/ReplicatedStorage/Shared/Pets.luau

    python tools/generate_pets.py

Deterministic (fixed seed): the same run always writes the same file. 36 pets per world for
worlds 1-13 and 32 for Frozen (world 14) = 500. Rare pets get odds inside their tier range first;
the Common and Uncommon pets absorb the remaining probability so every world sums to 100 %.
Asserts the counts, unique ids and names, name lengths, the banned names and the sums.
"""
import math
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Pets.luau")
SEED = 20261202

WORLDS = ["Savanna", "Ocean", "Taiga", "Desert", "Volcano", "Hell", "Mythical Paradise", "Shadow Realm",
          "Harvest Fields", "Phantom Harbor", "Nuclear Wasteland", "Cursed Carnival", "Starfall Heights", "Frozen"]
TIERS = [("Common", 2, 4), ("Uncommon", 5, 12), ("Rare", 15, 40), ("Epic", 50, 150), ("Legendary", 200, 800),
         ("Mythic", 1000, 5000), ("Secret", 10000, 50000), ("Divine", 100000, 500000), ("Celestial", 1e6, 5e6),
         ("Eternal", 1e7, 5e7), ("Cosmic", 1e8, 5e8), ("Supreme", 1e9, 5e9), ("Sovereign", 1e10, 5e10), ("Astral", 1e11, 1e12)]

ARCHETYPES = ["quadruped", "bird", "dragon", "fish", "blob", "insect", "robot", "reptile", "ghost", "plant", "crab",
              "snake", "bat", "bear", "cat", "dog", "rodent", "turtle", "whale", "jellyfish", "golem", "imp", "hydra",
              "phoenix", "sprite"]
FEATURES = ["horns", "wings", "tail", "spikes", "crown", "glowingEyes", "shell", "mane", "antlers", "halo"]

NOUNS = {
    "quadruped": ["Stag", "Ram", "Yak", "Gazelle", "Boar", "Ox"], "bird": ["Finch", "Owl", "Heron", "Robin", "Hawk", "Parrot"],
    "dragon": ["Drake", "Wyrm", "Dragon", "Wyvern"], "fish": ["Koi", "Guppy", "Pike", "Tetra", "Minnow"],
    "blob": ["Slime", "Blob", "Goo", "Jelly"], "insect": ["Beetle", "Moth", "Mantis", "Cricket", "Hornet"],
    "robot": ["Bot", "Droid", "Mech", "Unit"], "reptile": ["Gecko", "Iguana", "Newt", "Skink"],
    "ghost": ["Wisp", "Specter", "Shade", "Phantom"], "plant": ["Sprout", "Bloom", "Bramble", "Thistle"],
    "crab": ["Crab", "Pincher", "Hermit"], "snake": ["Serpent", "Viper", "Adder", "Cobra"],
    "bat": ["Flitter", "Bat", "Nightwing"], "bear": ["Bear", "Cub", "Grizzly"], "cat": ["Lynx", "Kitten", "Puma", "Ocelot"],
    "dog": ["Pup", "Hound", "Fox", "Jackal"], "rodent": ["Mouse", "Hamster", "Ferret", "Squirrel"],
    "turtle": ["Turtle", "Tortoise", "Terrapin"], "whale": ["Whale", "Orca", "Narwhal"],
    "jellyfish": ["Jellyfish", "Medusa", "Drifter"], "golem": ["Golem", "Colossus", "Titan"],
    "imp": ["Imp", "Gremlin", "Goblin"], "hydra": ["Hydra", "Tripleneck", "Manyhead"], "phoenix": ["Phoenix", "Firebird", "Sunbird"],
    "sprite": ["Sprite", "Pixie", "Fairy"],
}
PREFIX = {
    "Savanna": ["Dusty", "Sunny", "Golden", "Grassy", "Acacia", "Sunset", "Mane", "Dune", "Ochre", "Prairie", "Amber", "Tawny", "Heat", "Safari"],
    "Ocean": ["Coral", "Tide", "Kelp", "Brine", "Reef", "Pearl", "Surf", "Lagoon", "Wave", "Salty", "Abyss", "Shell", "Foam", "Marlin"],
    "Taiga": ["Pine", "Frost", "Snowy", "Spruce", "Moss", "Birch", "Chill", "Fern", "Glacier", "Boreal", "Icicle", "Timber", "Sleet", "Aurora"],
    "Desert": ["Sand", "Cactus", "Mirage", "Sun", "Dune", "Scorch", "Oasis", "Pharaoh", "Sphinx", "Amber", "Canyon", "Dry", "Bronze", "Sirocco"],
    "Volcano": ["Magma", "Lava", "Ash", "Basalt", "Molten", "Obsidian", "Crater", "Pumice", "Blaze", "Sulfur", "Ember", "Caldera", "Smolder", "Fumarole"],
    "Hell": ["Ember", "Cinder", "Ash", "Brimstone", "Infernal", "Hellfire", "Scorched", "Charred", "Pyre", "Torment", "Dread", "Sinister", "Flare", "Hades"],
    "Mythical Paradise": ["Crystal", "Prism", "Opal", "Gleam", "Shimmer", "Radiant", "Lumen", "Starry", "Mystic", "Aether", "Velvet", "Glimmer", "Halcyon", "Iris"],
    "Shadow Realm": ["Shadow", "Gloom", "Umbral", "Murk", "Dusk", "Hollow", "Eerie", "Grim", "Void", "Shroud", "Nocturne", "Wraith", "Ashen", "Vesper"],
    "Harvest Fields": ["Harvest", "Corn", "Wheat", "Pumpkin", "Barley", "Hay", "Maple", "Orchard", "Acorn", "Cider", "Rustic", "Field", "Gourd", "Thresh"],
    "Phantom Harbor": ["Harbor", "Anchor", "Fog", "Dock", "Rigging", "Mast", "Lantern", "Ghostly", "Drift", "Quay", "Barnacle", "Gale", "Ballast", "Wreck"],
    "Nuclear Wasteland": ["Toxic", "Atomic", "Rad", "Fallout", "Isotope", "Neon", "Hazard", "Rusty", "Mutant", "Reactor", "Sludge", "Gamma", "Static", "Ooze"],
    "Cursed Carnival": ["Jester", "Carousel", "Ticket", "Candy", "Ringmaster", "Calliope", "Confetti", "Funhouse", "Twisted", "Lantern", "Midway", "Masked", "Juggler", "Tent"],
    "Starfall Heights": ["Star", "Comet", "Nova", "Nebula", "Lunar", "Meteor", "Cosmic", "Astro", "Orbit", "Stellar", "Zenith", "Quasar", "Galaxy", "Eclipse"],
    "Frozen": ["Frozen", "Glacial", "Polar", "Blizzard", "Rime", "Hailstone", "Crystal", "Snowdrift", "Tundra", "Permafrost", "Floe", "Icy", "Winter", "Frostbite"],
}
# hue (0-1) per world for the palettes
WORLD_HUE = [0.12, 0.55, 0.5, 0.11, 0.04, 0.0, 0.75, 0.68, 0.08, 0.58, 0.3, 0.83, 0.72, 0.53]
# names from the reference video that must not be used
BANNED = {"circus chimera", "nightmare griffin", "gargoyle bat", "winged imp", "vampire bat", "harlequin hyena",
          "silverback gorilla", "black panther", "manticore", "chupacabra", "bunyip", "dimetrodon", "gallimimus"}
WEIGHT = {"quadruped": 40, "bird": 2, "dragon": 120, "fish": 3, "blob": 8, "insect": 1, "robot": 90, "reptile": 6,
          "ghost": 0.5, "plant": 5, "crab": 4, "snake": 7, "bat": 1.5, "bear": 150, "cat": 9, "dog": 15, "rodent": 0.8,
          "turtle": 30, "whale": 400, "jellyfish": 2, "golem": 300, "imp": 12, "hydra": 200, "phoenix": 20, "sprite": 0.3}


def max_tier(w):
    return min(14, 3 + w)


def tier_counts(w):
    n_t = max_tier(w)
    total = 32 if w == 14 else 36
    if n_t == 4 and total == 36:
        return [18, 10, 5, 3]
    if n_t == 14:
        base = [5, 5, 4, 4, 3, 3, 3, 2, 2, 1, 1, 1, 1, 1]
        if total == 32:
            base = [4, 4, 3, 3, 3, 3, 3, 2, 2, 1, 1, 1, 1, 1]
        return base
    # roughly geometric: at least one per tier, the rest by weight 0.62^t (largest remainder)
    counts = [1] * n_t
    rest = total - n_t
    weights = [0.62 ** t for t in range(n_t)]
    s = sum(weights)
    raw = [rest * x / s for x in weights]
    add = [int(r) for r in raw]
    left = rest - sum(add)
    order = sorted(range(n_t), key=lambda i: raw[i] - add[i], reverse=True)
    for i in order[:left]:
        add[i] += 1
    return [c + a for c, a in zip(counts, add)]


def nice(n):
    # two significant digits (12,847 -> 13,000), keeps odds readable
    if n < 100:
        return int(round(n))
    mag = 10 ** (int(math.log10(n)) - 1)
    return int(round(n / mag) * mag)


def hsv(h, s, v):
    i = int(h * 6) % 6
    f = h * 6 - int(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    r, g, b = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i]
    return "%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))


def main():
    rng = random.Random(SEED)
    pets = []
    used_names = set()
    pid = 0
    table_lines = []
    for w in range(1, 15):
        world = WORLDS[w - 1]
        counts = tier_counts(w)
        assert sum(counts) == (32 if w == 14 else 36), (w, counts)
        assert all(c >= 1 for c in counts), (w, counts)
        table_lines.append("%-18s %s" % (world, " ".join("%2d" % c for c in counts)))
        world_pets = []
        for t_idx, cnt in enumerate(counts):
            tier = t_idx + 1
            _, lo, hi = TIERS[t_idx]
            odds_list = []
            for k in range(cnt):
                # spread inside the tier on a log scale
                frac = (k + rng.uniform(0.15, 0.85)) / cnt
                odds_list.append(nice(math.exp(math.log(lo) + frac * (math.log(hi) - math.log(lo)))))
            for o in odds_list:
                world_pets.append({"tier": tier, "baseOdds": o})
        # rare pets keep their odds; commons and uncommons absorb the rest of the probability
        rare_mass = sum(1 / p["baseOdds"] for p in world_pets if p["tier"] >= 3)
        rest = 1 - rare_mass
        assert rest > 0.3, (world, rest)
        soft = [p for p in world_pets if p["tier"] <= 2]
        shares = [(1 / 3 if p["tier"] == 1 else 1 / 8) * rng.uniform(0.8, 1.25) for p in soft]
        s = sum(shares)
        for p, sh in zip(soft, shares):
            p["baseOdds"] = max(2, round(1 / (rest * sh / s)))
        # nudge whole-number odds until the world sums to 100 % within 0.05 %
        for _ in range(500):
            total = sum(1 / p["baseOdds"] for p in world_pets)
            r = 1 - total
            if abs(r) < 0.0005:
                break
            best, best_err = None, abs(r)
            for p in soft:
                for d in (-1, 1):
                    n2 = p["baseOdds"] + d
                    if n2 < 2:
                        continue
                    err = abs(r - (1 / n2 - 1 / p["baseOdds"]))
                    if err < best_err:
                        best, best_err = (p, n2), err
            if not best:
                break
            best[0]["baseOdds"] = best[1]
        total = sum(1 / p["baseOdds"] for p in world_pets)
        assert abs(total - 1) < 0.001, (world, total)
        # names, archetypes, palettes, features
        prefixes = PREFIX[world][:]
        rng.shuffle(prefixes)
        arche_cycle = ARCHETYPES[:]
        rng.shuffle(arche_cycle)
        for i, p in enumerate(world_pets):
            pid += 1
            arche = arche_cycle[i % len(arche_cycle)]
            for attempt in range(200):
                name = rng.choice(PREFIX[world]) + " " + rng.choice(NOUNS[arche])
                if name.lower() not in used_names and name.lower() not in BANNED and 3 <= len(name) <= 22:
                    break
            else:
                raise SystemExit("could not find a unique name for %s %s" % (world, arche))
            used_names.add(name.lower())
            n_feat = min(4, (p["tier"] - 1) // 3 + rng.randint(0, 1))
            feats = rng.sample(FEATURES[:4] + FEATURES[5:9], n_feat)
            if p["tier"] >= 9:
                feats.append("halo")
            elif p["tier"] >= 6 and "crown" not in feats:
                feats.append("crown")
            h = (WORLD_HUE[w - 1] + rng.uniform(-0.08, 0.08)) % 1
            palette = [hsv(h, rng.uniform(0.55, 0.85), rng.uniform(0.75, 1.0)),
                       hsv((h + rng.choice([0.08, 0.5, 0.92])) % 1, rng.uniform(0.6, 0.9), rng.uniform(0.8, 1.0)),
                       hsv((h + 0.5) % 1, 0.3, 1.0)]
            income = round(1.6 * p["baseOdds"] ** 0.85 * 1.45 ** (w - 1))
            pets.append({
                "id": pid, "name": name, "world": w, "tier": p["tier"], "baseOdds": p["baseOdds"], "baseIncome": income,
                "archetype": arche, "palette": palette, "features": feats,
                "weightKg": round(WEIGHT[arche] * rng.uniform(0.6, 1.6) * (1 + (p["tier"] - 1) * 0.15), 1),
            })
    # global asserts
    assert len(pets) == 500, len(pets)
    assert len({p["id"] for p in pets}) == 500
    assert len({p["name"].lower() for p in pets}) == 500
    for w in range(1, 15):
        n = sum(1 for p in pets if p["world"] == w)
        assert n == (32 if w == 14 else 36), (w, n)
    lines = ["-- Pets: GENERATED by tools/generate_pets.py (seed %d). Do not edit by hand; rerun the script." % SEED,
             "-- 500 pets: { id, name, world, tier, baseOdds, baseIncome, archetype, palette, features, weightKg }",
             "-- Tier counts per world (Common .. Astral):"]
    lines += ["--   " + l for l in table_lines]
    lines.append("return {")
    for p in pets:
        feats = ", ".join('"%s"' % f for f in p["features"])
        pal = ", ".join('"%s"' % c for c in p["palette"])
        lines.append('\t{ id = %d, name = "%s", world = %d, tier = %d, baseOdds = %d, baseIncome = %d, archetype = "%s", palette = { %s }, features = { %s }, weightKg = %s },'
                     % (p["id"], p["name"], p["world"], p["tier"], p["baseOdds"], p["baseIncome"], p["archetype"], pal, feats, p["weightKg"]))
    lines.append("}")
    open(OUT, "w", encoding="utf8").write("\n".join(lines) + "\n")
    print("Tier counts per world (Common .. Astral):")
    print("\n".join(table_lines))
    print("wrote", os.path.relpath(OUT, ROOT), len(pets), "pets")


if __name__ == "__main__":
    main()
