# splitting discogs artist credits into artists.
# 'A & B', 'A x B', 'A Feat. B' and 'A, B' are collaborations, but plenty of acts have '&' in the name
# (Walker & Royce, Chus & Ceballos). an 'A & B' credit is taken to be one act when it turns up on two or more
# records and neither A nor B ever releases on their own. acts are matched inside longer credits before anything
# else is split, so 'Walker & Royce, Rybo' gives Walker & Royce and Rybo

import re
from collections import Counter

JOIN = r"(?:&|x|X|Feat\.?|feat\.?|Featuring|featuring|Ft\.?|ft\.?|Vs\.?|vs\.?|Pres\.|[Pp]resents?|/)"
SPLIT = re.compile(r"\s+" + JOIN + r"\s+|\s*,\s*")
LEADING_JOIN = re.compile(r"^" + JOIN + r"\s+")
SKIP = {"Various", "Unknown Artist", "No Artist", "Not On Label"}


def clean(name: str) -> str | None:
    # discogs adds ' (2)' to tell same-named artists apart and '*' when an artist is credited under another name
    name = re.sub(r"\s*\(\d+\)", "", name or "").replace("*", "").strip(" ,")
    name = LEADING_JOIN.sub("", name).strip()
    return name or None


def find_acts(credits: list[str], min_records: int = 2) -> set[str]:
    counts = Counter(c for c in (clean(x) for x in credits if x) if c)
    solo = {c.lower() for c in counts if not SPLIT.search(c)}
    acts = set()
    for credit, n in counts.items():
        if n < min_records or not re.search(r"\s(?:&|/)\s", credit) or SPLIT.sub("|", credit).count("|") != 1:
            continue
        if re.search(r"\s(?:x|X|Feat|feat|Featuring|Ft|ft|Vs|vs)\.?\s|,", credit):
            continue
        parts = [clean(p) for p in SPLIT.split(credit)]
        if not any(p and p.lower() in solo for p in parts):
            acts.add(credit)
    return acts


def split_credit(credit: str, acts: set[str]) -> list[str]:
    credit = clean(credit)
    if not credit or credit in SKIP:
        return []
    if credit in acts:
        return [credit]
    found, rest = [], credit
    for act in sorted((a for a in acts if a in credit), key=len, reverse=True):
        pattern = r"(?<![\w])" + re.escape(act) + r"(?![\w])"
        if re.search(pattern, rest):
            found.append(act)
            rest = re.sub(pattern, ", ", rest)
    parts = [clean(p) for p in SPLIT.split(rest)]
    out = found + [p for p in parts if p and p not in SKIP]
    return list(dict.fromkeys(out))  # keep order, drop repeats
