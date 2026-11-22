# every vinyl release tagged with a core house style, 2010-2026 -> data/raw/vinyl_releases.csv
# one search per style per year, paged. a record tagged with two styles comes back twice, so it's de-duplicated

import pandas as pd

import discogs
from config import VINYL_STYLES, YEARS


def main():
    rows = []
    for year in YEARS:
        for style in VINYL_STYLES:
            n = 0
            for r in discogs.pages("database/search", "results", type="release", format="Vinyl",
                                   style=style, year=year):
                labels = r.get("label", [])
                rows.append({
                    "release_id": r["id"], "master_id": r.get("master_id") or None, "year": year,
                    "title": r.get("title"), "country": r.get("country"),
                    "label": labels[0] if labels else None, "labels": "|".join(labels),
                    "catno": r.get("catno"), "genres": "|".join(r.get("genre", [])),
                    "styles": "|".join(r.get("style", [])), "formats": "|".join(r.get("format", [])),
                    "have": r.get("community", {}).get("have"), "want": r.get("community", {}).get("want"),
                })
                n += 1
            print(f"{year} {style:12} {n:6,}", flush=True)
    df = pd.DataFrame(rows).drop_duplicates("release_id")
    cols = ["master_id", "have", "want"]
    df[cols] = df[cols].astype("Int64")  # whole numbers, blanks stay blank
    df.to_csv("data/raw/vinyl_releases.csv", index=False)
    print(f"\n{len(df):,} vinyl releases")


if __name__ == "__main__":
    main()
