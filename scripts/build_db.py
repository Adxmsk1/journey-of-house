# raw csvs -> house.duckdb, then sql/01_schema.sql on top. re-run whenever the raw data changes

import sys
from pathlib import Path

import duckdb
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from artists import find_acts, split_credit  # noqa: E402
from config import BRANDS, CODES  # noqa: E402

DB_PATH = Path("house.duckdb")
SQL_FILES = [Path("sql/01_schema.sql"), Path("sql/02_artists.sql")]
# column types spelled out, so an empty or partial file still loads with the right types
RAW_TABLES = {
    "label_releases": {"release_id": "BIGINT", "label_id": "BIGINT", "catno": "VARCHAR", "artist": "VARCHAR",
                       "title": "VARCHAR", "year": "INTEGER", "format_text": "VARCHAR", "brand": "VARCHAR",
                       "label_name": "VARCHAR", "master_id": "BIGINT", "country": "VARCHAR", "genres": "VARCHAR",
                       "styles": "VARCHAR", "formats": "VARCHAR", "have": "INTEGER", "want": "INTEGER"},
    "vinyl_releases": {"release_id": "BIGINT", "master_id": "BIGINT", "year": "INTEGER", "title": "VARCHAR",
                       "country": "VARCHAR", "label": "VARCHAR", "labels": "VARCHAR", "catno": "VARCHAR",
                       "genres": "VARCHAR", "styles": "VARCHAR", "formats": "VARCHAR", "have": "INTEGER",
                       "want": "INTEGER"},
    "style_counts": {"kind": "VARCHAR", "style": "VARCHAR", "year": "INTEGER", "country": "VARCHAR",
                     "era": "VARCHAR", "format": "VARCHAR", "releases": "BIGINT"},
}


def main():
    con = duckdb.connect(str(DB_PATH))
    for t, cols in RAW_TABLES.items():
        types = "{" + ", ".join(f"'{c}': '{d}'" for c, d in cols.items()) + "}"
        con.execute(f"create or replace table {t} as select * from read_csv('data/raw/{t}.csv', header = true, columns = {types})")
    brands = pd.DataFrame([{"brand": b, "code": CODES[b], "home": home, "scene": scene, "discogs_label_ids": "|".join(map(str, ids))}
                           for b, (home, scene, ids) in BRANDS.items()])
    # registered under another name: on a rebuild 'select * from brands' would read the old table, not this frame
    con.register("brands_df", brands)
    con.execute("create or replace table brands as select * from brands_df")
    con.unregister("brands_df")
    con.execute(SQL_FILES[0].read_text(encoding="utf-8"))

    # one row per artist per record, so collaborations count for everyone on them
    titles = con.execute("select brand, title_key, year, artist_credit from brand_titles").df()
    acts = find_acts(titles["artist_credit"].dropna().tolist())
    titles["artist"] = [split_credit(c, acts) if isinstance(c, str) else [] for c in titles["artist_credit"]]
    title_artists = (titles.explode("artist").dropna(subset=["artist"])
                     [["brand", "title_key", "year", "artist"]].reset_index(drop=True))
    # the same artist is sometimes typed with different capitals ('The B.B.N' / 'The B.B.n'). power bi treats
    # those as one name, so every spelling is mapped to the artist's most common one
    key = title_artists["artist"].str.lower()
    canonical = title_artists.groupby(key)["artist"].agg(lambda s: s.value_counts().index[0])
    title_artists["artist"] = key.map(canonical)
    con.register("title_artists_df", title_artists)
    con.execute("create or replace table title_artists as select * from title_artists_df")
    con.unregister("title_artists_df")
    print(f"{len(acts):,} multi-name acts kept whole")
    con.execute(SQL_FILES[1].read_text(encoding="utf-8"))

    for t in con.execute("select table_name from information_schema.tables where table_schema = 'main' order by 1").fetchall():
        n = con.execute(f'select count(*) from "{t[0]}"').fetchone()[0]
        print(f"{t[0]}: {n:,} rows")
    con.close()
    print(f"Wrote {DB_PATH}")


if __name__ == "__main__":
    main()
