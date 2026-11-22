# release counts from discogs search, one request each (the total comes back with the first page)
#   style x year, all formats and vinyl only   -> how the sound changed and how much of it was pressed
#   style x country x era                      -> where each sound lives
# -> data/raw/style_counts.csv

import pandas as pd

import discogs
from config import COUNTRIES, ERAS, HOUSE_STYLES, REGION_STYLES, YEARS


def main():
    rows = []
    for style in HOUSE_STYLES:
        for year in YEARS:
            for fmt in ("All", "Vinyl"):
                extra = {} if fmt == "All" else {"format": "Vinyl"}
                n = discogs.count(style=style, year=year, **extra)
                rows.append({"kind": "style_year", "style": style, "year": year, "country": None, "era": None,
                             "format": fmt, "releases": n})
        print(f"{style:18} by year done", flush=True)

    for style in REGION_STYLES:
        for country in COUNTRIES:
            for era, years in ERAS.items():
                n = discogs.count(style=style, country=country, year=years)
                rows.append({"kind": "style_country", "style": style, "year": None, "country": country, "era": era,
                             "format": "All", "releases": n})
        print(f"{style:18} by country done", flush=True)

    # totals per country and era, all electronic music, to turn the counts above into shares
    for country in COUNTRIES:
        for era, years in ERAS.items():
            n = discogs.count(genre="Electronic", country=country, year=years)
            rows.append({"kind": "country_total", "style": "Electronic (all)", "year": None, "country": country,
                         "era": era, "format": "All", "releases": n})

    pd.DataFrame(rows).to_csv("data/raw/style_counts.csv", index=False)
    print(f"\n{len(rows):,} counts")


if __name__ == "__main__":
    main()
