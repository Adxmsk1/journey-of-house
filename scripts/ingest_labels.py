# every release on each brand's discogs labels -> data/raw/label_releases.csv
# the label's own release list says which records belong to it; a search on the label name adds the styles,
# country and collector counts (have/want), joined on the release id

import pandas as pd

import discogs
from config import BRANDS


def label_info(label_id: int) -> str:
    return discogs.get(f"labels/{label_id}").get("name", "")


def catalogue(label_id: int) -> list[dict]:
    rows = []
    for r in discogs.pages(f"labels/{label_id}/releases", "releases", sort="year", sort_order="asc"):
        if r.get("type", "release") != "release":
            continue
        rows.append({"release_id": r["id"], "label_id": label_id, "catno": r.get("catno"), "artist": r.get("artist"),
                     "title": r.get("title"), "year": r.get("year") or None, "format_text": r.get("format")})
    return rows


def search_details(label_name: str) -> dict:
    details = {}
    for r in discogs.pages("database/search", "results", type="release", label=label_name):
        details[r["id"]] = {
            "master_id": r.get("master_id") or None,
            "country": r.get("country"),
            "genres": "|".join(r.get("genre", [])),
            "styles": "|".join(r.get("style", [])),
            "formats": "|".join(r.get("format", [])),
            "have": r.get("community", {}).get("have"),
            "want": r.get("community", {}).get("want"),
        }
    return details


def main():
    rows = []
    for brand, (home, scene, label_ids) in BRANDS.items():
        for label_id in label_ids:
            name = label_info(label_id)
            cat = catalogue(label_id)
            details = search_details(name)
            for r in cat:
                r.update(brand=brand, label_name=name, **details.get(r["release_id"], {}))
            matched = sum(r["release_id"] in details for r in cat)
            print(f"{brand:20} {name:28} {len(cat):5} releases, {matched / max(len(cat), 1):.0%} with styles", flush=True)
            rows += cat
    df = pd.DataFrame(rows).drop_duplicates(["release_id", "label_id"])
    cols = ["year", "master_id", "have", "want"]
    df[cols] = df[cols].astype("Int64")  # whole numbers, blanks stay blank
    df.to_csv("data/raw/label_releases.csv", index=False)
    print(f"\n{len(df):,} label releases")


if __name__ == "__main__":
    main()
