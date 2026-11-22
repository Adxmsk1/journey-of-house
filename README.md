# The Journey of House, 2010-2026

**How has house music changed since 2010, where does each sound live, who is keeping vinyl alive, and how do artists
move between the big labels?**

Seventeen years of house music told through the records: every release on 17 of the scene's biggest labels, every
house record pressed to vinyl since 2010, and release counts by style, country and year, all from the
[Discogs](https://www.discogs.com) database. Built as a Power BI report designed like a white-label test pressing.

![The sleeve](output/powerbi_exports/01_sleeve.png)

**Built with:** Python (requests, pandas, Pillow) - SQL in DuckDB - pytest - Power BI (DAX measures, with the model
and pages saved as TMDL and PBIR) - PowerShell scripts that build and save the Power BI report.

## The labels

Defected, Glitterbox, Toolroom, Crosstown Rebels, Knee Deep In Sound, neXup, Solid Grooves, Hot Creations, CircoLoco,
elrow Music, PIV, Keinemusik, Innervisions, MoBlack, Cuttin' Headz, Dirtybird and Repopulate Mars. A mix of UK house,
the Ibiza parties, Europe and the US, from labels that have been going since the 90s to neXup, which started in 2023.

None of them are ranked against each other. Each has its own profile page in the report.

## What I found

Every number below comes from the queries in [`sql/03_analysis.sql`](sql/03_analysis.sql).

- **The sound keeps moving.** Of house records with a specific style, deep house went from 13% in 2010 to 28% in 2025
  and passed tech house in 2014. Electro house fell from 18% to 7% after the EDM boom, nu-disco grew from under 1% to
  6% and UK garage doubled to 3.6%. Tech house fell from 28% to 18% on Discogs, though that partly reflects Discogs
  itself: much of it is digital-only, and Discogs is built by collectors.
- **Every scene has its own groove.** Since 2020, Romania's records are minimal 3.3 times as often as across the twelve
  countries, and Colombia's 2.6 times. The UK leans on UK garage (2.7x), Brazil on tech house (2.3x), the Netherlands on
  electro house (3.1x), and South Africa on deep house (26% of its house records) and tribal house, which is where Afro
  house sits in Discogs' tags.
- **House vinyl got older, not bigger.** About 6,800 house records a year came out on vinyl in the 2010s; since 2020 it
  has been about 5,500. Reissues and represses went from 2% of house vinyl to 11%, and white labels and bootlegs fell
  from 17% to 6%. The busiest pressers changed too: Rush Hour, Cadenza and Cocoon in 2010-14, Minimalkombinat, Shall
  Not Fade, Crosstown Rebels and Rawax since 2020.
- **Labels release in very different ways.** Keinemusik puts 93% of its records out on vinyl, Crosstown Rebels 76% and
  Hot Creations 74%, while Solid Grooves, Repopulate Mars, elrow Music and neXup are almost entirely digital.
  Glitterbox's vinyl is the most wanted, with 305 Discogs users wanting each record on average.
- **It's a small world.** 100 of the 136 possible pairs of these labels share at least one artist, Defected and
  Toolroom the most (83). Hot Creations is the clearest springboard: 37% of the artists whose first record on these
  labels came out there went on to another of them. Audiojack, Kevin Knapp and Josh Butler have each released on six.
- **A new wave is already moving.** 36 artists made their first record on these labels in 2023 or later and are
  already on two or more, among them OMRI. (Dirtybird, Hot Creations, Crosstown Rebels), Obskür (Defected, Solid
  Grooves, neXup) and Kolter (Solid Grooves, Hot Creations, PIV).
- **Collectors are waiting on some records.** PAWSA's *Stage Two EP* on Solid Grooves has 218 Discogs users wanting it
  against 21 who own it. Noir & Haze's *Around* on Defected has 923 wants, and Romanthony's *The Wanderer* (Dixon edit)
  on Innervisions has 267 wants for 55 copies. Each label's page lists its own.

## The report

| Track | Page | What it shows |
|---|---|---|
| | Sleeve | The cover is a chart: each groove of the record is a year, coloured by that year's mix of house styles |
| A1 | The sound keeps moving | The sub-style mix year by year, with deep house, electro house and nu-disco on label stickers |
| A2 | Every scene has its own groove | The ten strongest regional accents and each country's own, by era |
| A3 | Pressed to wax | House vinyl by year, the share that's reissues and white labels, who presses the most, and how each brand releases |
| B1 | Who moves where | The ten closest label pairs, the springboard labels, and the ones to watch: artists who arrived since 2023 and are already on two or more |
| B2 | The labels | A profile for each of the 17, picked from the crate, including its most wanted records on vinyl |
| B3 | Run-out groove | The findings, how it was made and what to keep in mind |

Screenshots of every page are in [`output/powerbi_exports/`](output/powerbi_exports/).

## Data

All from the Discogs API, pulled once in November 2026 and saved in `data/raw`. The report reads those saved files and
nothing in it is live. No API key is needed (without one Discogs allows 25 requests a minute, so a fresh pull takes
about two hours).

- **Label catalogues** - each label's own release list says which records belong to it, and a search on the label name
  adds the styles, country and how many Discogs users own or want each release, joined on the release id.
- **Every vinyl house record, 2010-2026** - one search per style per year, paged through: over 100,000 releases.
- **Style counts** - one request per style, year and format, and per style, country and era. The total comes back with
  the first page of results, so 800 numbers take 800 requests rather than millions of rows.

Column details and the quirks I had to deal with are in [`data/processed/data_dictionary.md`](data/processed/data_dictionary.md).

## How it's put together

```
Discogs API -> scripts/ingest_*.py -> data/raw/*.csv (every response cached in data/raw/cache)
            -> scripts/build_db.py -> house.duckdb (raw tables + views from sql/01_schema.sql and 02_artists.sql)
            -> scripts/check_data.py (sql/04_checks.sql)
            -> scripts/export_processed.py -> data/processed/*.csv (star schema)
            -> Power BI (powerbi/), artwork drawn by powerbi/design/art.py
```

- **Ingest** - `scripts/discogs.py` is a small client that caches every response, keeps under the rate limit and backs
  off on 429s and server errors, so a re-run costs nothing and a failed run picks up where it stopped.
- **Model** - `sql/01_schema.sql` groups versions of a record under one title, flags vinyl, reissues and white labels,
  and works out each style's share by year and its index by country. `sql/02_artists.sql` builds the artist network.
- **Check** - `sql/04_checks.sql`, below.
- **Analysis** - `sql/03_analysis.sql` holds the queries behind every finding, run with `scripts/run_analysis.py`.
- **Report** - `powerbi/` is a Power BI project (PBIP) saved as text. `scripts/generate_pbip.py` writes the model and
  `powerbi/build_dashboard.ps1` adds the DAX measures and writes the pages.

## Data quality and testing

`sql/04_checks.sql` has twelve checks that run after every build, and the pipeline stops before the export if any fail.
Each is a query that returns the rows breaking a rule, so an empty result is a pass. They cover every label loaded,
no duplicate releases, styles matched for at least 75% of each label's releases, every year of vinyl loaded, style
counts complete, vinyl never more than all releases, country shares adding up to 100%, and artist names that are clean
and unique.

The last one was added after Power BI refused to load the model: it treats `CamelPhat` and `Camelphat` as the same
name, while DuckDB and Python don't, so two spellings of one artist broke the relationship. The fix maps every spelling
to the most common one, and the check makes sure it can't happen again.

`tests/` has pytest tests for the artist splitting (the part most likely to go quietly wrong), the SQL views and the
checks themselves, using a few hand-made rows in an in-memory DuckDB.

## Decisions I made

- **Shares, not counts.** Discogs is built by collectors, and digital-only releases are added slowly or never, so raw
  counts fall in recent years for reasons that have nothing to do with the music. Every comparison over time uses
  shares.
- **Leaving out plain "House".** About half of house records carry only the generic House tag, which swamps any
  change in the rest. The sound chart shows how records with a specific style were split.
- **An index for the scenes.** A sound's share of one country's records divided by its share across all twelve, so a
  small style that's three times as common in Romania stands out as much as a big one.
- **Records, not releases.** A 12" and its download are one record. Versions are grouped on Discogs' master id.
- **Splitting artist credits carefully.** `A & B` is usually a collaboration, but Walker & Royce and Chus & Ceballos
  are acts. A credit is kept whole when it appears on two or more records and neither name ever releases alone.
- **No league table.** The labels are compared on how they release (vinyl or digital) and how they connect, not on who
  is biggest, and each one gets its own page.

## Problems I hit

- **The search is loose.** Asking for "Latin House" returns records tagged House and Latin; "Afro / Cosmic" returns
  nothing at all. I checked what each style search actually matched before relying on it.
- **Stale tables on a rebuild.** DuckDB's `select * from df` reads a Python DataFrame, unless a table of the same name
  already exists, in which case it quietly reads the old table. Registering the frames under their own names fixed it.
- **The report designs itself in code.** Bar colours from a measure, tile slicers and navigation buttons all needed
  their PBIR JSON worked out, then checked by opening the report in Power BI Desktop. A ribbon chart and two
  heatmaps were built and then swapped for simpler charts that read more clearly.

## What I'd change or add next

- **Beatport or Spotify data** for the digital side Discogs misses, which is where tech house really lives.
- **Incremental loads** - only the latest year changes, so ingest should fetch new releases rather than everything.
- **A proper network chart** of the artist moves, which Power BI can't draw natively.
- **More labels**, including the Latin and Afro house labels that Discogs' style tags hide.

## Running it

Python 3.11 or newer.

```
pip install -r requirements.txt
python scripts/run_pipeline.py            # build the database from data/raw, check it, export data/processed
python scripts/run_pipeline.py --ingest   # same, but download everything from Discogs again first (about two hours)
pytest                                    # unit tests
python scripts/run_analysis.py            # print the analysis queries
python powerbi/design/art.py              # redraw the cover and page artwork
```

The Power BI report needs Power BI Desktop on Windows - see [`powerbi/README.md`](powerbi/README.md).

## Other projects

- [F1 budget cap](https://github.com/Adxmsk1/f1-budget-cap) - did the 2021 cost cap make Formula 1 more competitive?
- [Ibiza tourism economics](https://github.com/Adxmsk1/ibiza-tourism-economics) - is Ibiza's hotel boom about more
  visitors or higher prices?
- [Tableau portfolio](https://github.com/Adxmsk1/tableau-portfolio) - chess, marathon running and ski jumping.
