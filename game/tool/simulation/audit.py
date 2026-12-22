"""Audit archived Classic games with only Python's standard library.

This second implementation never chooses a move. Its input is the compressed
record of the gestures made by the Dart controllers. Fail on the first error.
"""

from collections import Counter
import gzip
import json
from pathlib import Path
import sys

POWERS = [p for p in range(2, 15) for _ in range(2)] + list(range(2, 11)) * 2
MASK = 2**32 - 1


def require(ok, message):
    if not ok:
        raise ValueError(message)


def shuffle(seed):
    """Reconstruct the deal, including rejection sampling."""
    order = list(range(44))
    for count in range(44, 1, -1):
        while True:
            seed = (seed + 0x6D2B79F5) & MASK
            x = ((seed ^ (seed >> 15)) * (seed | 1)) & MASK
            x ^= (x + ((x ^ (x >> 7)) * (x | 61))) & MASK
            x ^= x >> 14
            if x < (2**32 // count) * count:
                break
        j = x % count
        order[count - 1], order[j] = order[j], order[count - 1]
    return order


def menu(cards, left, weapon, limit, can_flee):
    result = {0} if can_flee else set()
    for i, card in enumerate(cards):
        if card is None:
            continue
        result.add(i + 1)
        if card < 26:
            if weapon and POWERS[card] < limit:
                result.add(i + 5)
            if left >= 2:
                for j, other in enumerate(cards):
                    if other is not None and 26 <= other < 35:
                        result.add(9 + j * 4 + i)
    return result


def exits(cards, health, weapon, limit):
    """Enumerate all surviving results using single plays and no future draw."""
    results = set()

    def visit(hand, hp, w, cap, healed):
        if hp <= 0:
            return
        if len(hand) == 1:
            card = hand[0]
            carry = (0 if card < 26 else 1 if card < 35 else 2, POWERS[card])
            results.add((carry, hp, w if cap > 2 else 0, cap if w and cap > 2 else 0))
            return
        for i, card in enumerate(hand):
            rest = hand[:i] + hand[i + 1:]
            p = POWERS[card]
            if card < 26:
                visit(rest, hp - p, w, cap, healed)
                if w and p < cap:
                    visit(rest, hp - max(0, p - w), w, p, healed)
            elif card < 35:
                visit(rest, hp, p, 15, healed)
            else:
                visit(rest, hp if healed else min(20, hp + p), w, cap, True)

    visit(cards, health, weapon, limit, False)
    return sum(not any(a != b and a[0] == b[0] and
                       all(x >= y for x, y in zip(a[1:], b[1:]))
                       for a in results) for b in results)


def replay(order, game, fields, audit):
    hp, weapon, limit, bonus = 20, 0, 15, 0
    cards, deck = order[:4], order[4:]
    left, healed, fled, terminal = 3, False, False, False
    seen = Counter()
    probes = {p["turn"]: p for p in game.get("probes", [])}
    visits = iter(game["visits"])
    pattern = ""
    for turn, code in enumerate(game["moves"], 1):
        require(not terminal and turn <= 58, "extra move")
        opening = left == min(3, len(cards))
        legal = menu(cards, left, weapon, limit, opening and not fled and len(cards) == 4)
        require(code in legal, f"turn {turn} illegal gesture {code}")
        if opening:
            visit = next(visits)
            require(visit[0] == hp, "visit HP")
            armed = weapon and min(cards) < 26
            lock = 0 if not armed else 1 if any(5 <= c < 9 for c in legal) else 3 if limit == 2 else 2
            require(visit[2] == lock, "weapon status")
            seen["armedVisits"] += int(bool(armed))
            seen["locked"] += lock >= 2
            seen["spent"] += lock == 3
            if probes:
                p = probes[turn]
                require(p["chosen"] == code, "wrong probe")
                branches = {r[0]: r[1:] for r in p["choices"]}
                require(set(branches) == legal and len(branches) == len(p["choices"]), "choice set")
                audit["sampledVisits"] += 1
                audit["legalChoices"] += len(legal)
                if len(cards) == 4:
                    require(exits(cards, hp, weapon, limit) == visit[1], "surviving exits")
                    audit["fullRoomsEnumerated"] += 1
        if code == 0:
            require(visit[3] == "F", "flee record")
            pool = deck + cards
            cards, deck = pool[:4], pool[4:]
            fled = True
            seen["fled"] += 1
            continue
        target = (code - 1) % 4
        card = cards[target]
        cards[target] = None
        value = POWERS[card]
        left -= 1
        if code >= 9:
            source = (code - 9) // 4
            weapon, limit = POWERS[cards[source]], 15
            cards[source] = None
            left -= 1
            seen["combos"] += 1
            pattern += "E"
        if card < 26:
            block = min(weapon, value) if code >= 5 else 0
            if block:
                limit = value
            pattern += "A" if block else "B"
            seen["attacks" if block else "bare"] += 1
            hp -= value - block
            seen["damage"] += value - block
            seen["prevented"] += block
        elif card < 35:
            weapon, limit = value, 15
            pattern += "E"
        else:
            amount = 0 if healed else min(20 - hp, value)
            hp += amount
            seen["healed"] += amount
            seen["wasted"] += value - amount
            if not healed and not deck and left == 0 and hp == 20:
                bonus = value
            healed = True
            pattern += "H"
        remaining = [c for c in cards if c is not None]
        terminal = hp <= 0 or (not deck and not remaining)
        if terminal or left == 0:
            require(visit[3] == pattern, "action sequence")
            pattern = ""
            if hp > 0:
                seen["cleared"] += 1
            if not terminal:
                pool = remaining + deck
                cards, deck = pool[:4], pool[4:]
                left, healed, fled = min(3, len(cards)), False, False
    require(terminal and next(visits, None) is None, "missing terminal or extra room")
    outcome = "defeat" if hp <= 0 else "bonusVictory" if bonus else "victory"
    require(outcome == game["outcome"], "outcome")
    score = hp + bonus - sum(POWERS[c] for c in remaining + deck if c < 26)
    seen.update(score=score, hp=hp, cards=44 - len(remaining + deck), gestures=turn)
    values = dict(zip(fields, game["values"]))
    for key in ("hp", "score", "cleared", "gestures", "cards", "damage", "prevented",
                "healed", "wasted", "attacks", "bare", "combos", "fled",
                "armedVisits", "locked", "spent"):
        require(values[key] == seen[key], key)
    audit["gestures"] += turn
    audit["runs"] += 1
    return outcome


def main(path):
    require(not (path / "INCOMPLETE").exists(), "incomplete")
    config = json.loads((path / "manifest.json").read_text())
    require(config["variant"] == "classic-v1", "Classic only")
    require([c["power"] for c in config["slots"]] == POWERS, "power slots")
    seeds = config["seeds"]
    require(seeds and len(set(seeds)) == len(seeds), "missing or repeated seeds")
    sample = set(config["probeSeeds"])
    audit = Counter(deals=len(seeds))
    counts = {k: Counter() for k in config["styles"]}
    with gzip.open(path / "deals.jsonl.gz", "rt") as stream:
        for seed in seeds:
            row = json.loads(next(stream))
            order = shuffle(seed)
            require(row["seed"] == seed and row["order"] == order, f"deal {seed}")
            require(set(row["games"]) == set(counts), "styles")
            for style, game in row["games"].items():
                try:
                    require(bool(game.get("probes")) == (seed in sample and style == "planner"),
                            "sample membership")
                    result = replay(order, game, config["metrics"], audit)
                except Exception as exc:
                    raise ValueError(f"deal {seed}, {style}, {exc}") from exc
                counts[style][result] += 1
        require(next(stream, None) is None, "extra deal")
    summary = json.loads((path / "summary.json").read_text())
    for style, results in counts.items():
        require(results == Counter(summary["styles"][style]["outcomes"]), style)
    require(audit["legalChoices"] == summary["probes"]["choices"], "choice totals")
    print(json.dumps({**audit, "outcomes": counts}, indent=2))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
