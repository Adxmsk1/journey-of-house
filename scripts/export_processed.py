# star schema out of house.duckdb into data/processed - the csvs power bi loads.
# every query has an order by so re-running gives identical files (and a clean git diff)

from pathlib import Path

import duckdb
import pandas as pd

DB_PATH = Path("house.duckdb")
OUT_DIR = Path("data/processed")

# styles named in the report, in legend order (colours match powerbi/design/art.py and passed the dataviz skill's
# palette checks for adjacent series). plain 'House' is a neutral grey; acid, garage and tribal house fold into Other
STYLES = [("Tech House", "#E0402E"), ("Deep House", "#138A72"), ("Minimal", "#E3A21A"), ("Progressive House", "#8E44AD"),
          ("Nu-Disco", "#E2669E"), ("Electro House", "#4FA3E0"), ("UK Garage", "#2541B2"), ("Other", "#B9B9B3"),
          ("House", "#5E5E62")]
STYLE_CASE = ("case " + " ".join(f"when style = '{s}' then '{s}'" for s, _ in STYLES if s != "Other")
              + " else 'Other' end")

QUERIES = {
    "dim_year": """
        select year, case when year <= 2014 then '2010-14' when year <= 2019 then '2015-19' else '2020-26' end as era,
               year = 2026 as is_partial
        from range(2010, 2027) as y(year) order by year
    """,
    "dim_brand": """
        select b.brand, b.code, b.home, b.scene, coalesce(t.titles, 0) as titles_since_2010,
               coalesce(l.debuts, 0) as debut_artists, coalesce(l.went_on, 0) as debuts_went_on
        from brands b
        left join (select brand, count(*) as titles from brand_titles where year between 2010 and 2026 group by brand) t using (brand)
        left join brand_launchpad l using (brand)
        order by b.brand
    """,
    "fact_style_year": f"""
        select {STYLE_CASE} as style_group, year, format, sum(releases) as releases,
               sum(share_of_year) as share_of_year, sum(share_of_substyles) as share_of_substyles
        from style_year group by all order by style_group, year, format
    """,
    "fact_style_country": f"""
        -- ranks pick out the strongest accents: overall in each era, and each country's own top sound. styles with
        -- under 200 releases in a country-era are left out of the ranks so a handful of records can't top the list
        select style, country, era, releases, share, style_index,
               country || ': ' || style as pair,
               coalesce(c.colour, '#B9B9B3') as style_colour,
               case when releases >= 200 then rank() over (partition by era, releases >= 200 order by style_index desc) end as era_rank,
               case when releases >= 200 then rank() over (partition by era, country, releases >= 200 order by style_index desc) end as country_rank
        from style_country
        left join (values {", ".join(f"('{n}', '{c}')" for n, c in STYLES)}) c(name, colour) on c.name = style
        order by style, country, era
    """,
    "fact_vinyl": """
        select release_id, year, label, country, artist_credit, title, have, want, is_reissue, is_white_label, is_album,
               case when styles like '%Tech House%' then 'Tech House' when styles like '%Deep House%' then 'Deep House'
                    when styles like '%Minimal%' then 'Minimal' else 'House' end as main_style
        from vinyl order by year, release_id
    """,
    "fact_brand_titles": """
        select brand, title_key, year, artist_credit, title, on_vinyl, on_digital, only_reissues, have, want, versions,
               case when styles like '%Tech House%' then 'Tech House' when styles like '%Deep House%' then 'Deep House'
                    when styles like '%Minimal%' then 'Minimal' when styles like '%Disco%' then 'Nu-Disco'
                    when styles like '%House%' then 'House' when styles is null then 'No style tag' else 'Other' end as main_style
        from brand_titles where year between 2010 and 2026 order by brand, year, title_key
    """,
    "fact_vinyl_labels": """
        select label, era, records, wants, country, era_rank from vinyl_labels order by era, era_rank, label
    """,
    "fact_artist_brand": """
        select artist, brand, first_year, last_year, titles from artist_brand order by artist, brand
    """,
    "dim_artist": """
        select artist, brands, titles, first_year, route from artist_reach order by artist
    """,
    "fact_brand_links": """
        -- both directions, so a matrix of brand x brand is filled on both sides of the diagonal
        select l.brand, l.other_brand, b.code as other_code, l.shared_artists
        from (select brand_a as brand, brand_b as other_brand, shared_artists from brand_links
              union all
              select brand_b, brand_a, shared_artists from brand_links) l
        join brands b on b.brand = l.other_brand
        order by l.brand, l.other_brand
    """,
    "fact_brand_pairs": """
        select brand_a || ' & ' || brand_b as pair, brand_a, brand_b, shared_artists,
               rank() over (order by shared_artists desc, brand_a, brand_b) as pair_rank
        from brand_links order by pair_rank
    """,
    "fact_artist_moves": """
        select artist, from_brand, to_brand, from_year, to_year from artist_moves order by artist, from_year, from_brand
    """,
}


def main():
    con = duckdb.connect(str(DB_PATH), read_only=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, sql in QUERIES.items():
        con.execute(sql).df().to_csv(OUT_DIR / f"{name}.csv", index=False)
    pd.DataFrame([{"style_group": s, "colour": c, "sort_order": i} for i, (s, c) in enumerate(STYLES)]) \
        .to_csv(OUT_DIR / "dim_style.csv", index=False)
    con.close()
    for f in sorted(OUT_DIR.glob("*.csv")):
        print(f"{f.name}: {len(pd.read_csv(f)):,} rows")


if __name__ == "__main__":
    main()
