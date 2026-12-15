# The Journey of House, 2010-2026

This project looks at how house music has changed since 2010: which styles have grown or faded, which sounds are
strongest in which countries, who is still pressing vinyl and how artists move between the big labels. It uses every
release on 17 of the biggest house labels, every house record pressed to vinyl since 2010, and release counts by
style, country and year, all from the [Discogs](https://www.discogs.com) database. The output is a Power BI report
designed to look like a white-label test pressing.

![The sleeve](output/powerbi_exports/01_sleeve.png)

The project uses Python (requests, pandas, Pillow), SQL in DuckDB, pytest and Power BI (DAX measures, with the model
and pages saved as TMDL and PBIR), plus PowerShell scripts that build and save the Power BI report.

## The labels

Defected, Glitterbox, Toolroom, Crosstown Rebels, Knee Deep In Sound, neXup, Solid Grooves, Hot Creations, CircoLoco,
elrow Music, PIV, Keinemusik, Innervisions, MoBlack, Cuttin' Headz, Dirtybird and Repopulate Mars. They cover UK house,
the Ibiza parties, Europe and the US, and range from labels that have been going since the 90s to neXup, which started
in 2023.

The labels aren't ranked against each other, and each one has its own profile page in the report.

## What I found

Every number below comes from the queries in [`sql/03_analysis.sql`](sql/03_analysis.sql).

- The mix of styles keeps changing. Among house records with a specific style, deep house went from 13% in 2010 to 28%
  in 2025, overtaking tech house in 2014. Electro house fell from 18% to 7% after the EDM boom, nu-disco grew from under
  1% to 6% and UK garage doubled to 3.6%. Tech house fell from 28% to 18% on Discogs, although that partly reflects
  Discogs itself, because much tech house is digital-only and Discogs is built by collectors.
- Each country has its own mix. Since 2020, Romania's records have been tagged minimal 3.3 times as often as records
  across the twelve countries, and Colombia's 2.6 times as often. UK garage is 2.7 times as common in the UK, tech house
  2.3 times as common in Brazil and electro house 3.1 times as common in the Netherlands, and in South Africa 26% of
  house records are deep house, with tribal house (where Discogs puts Afro house) also common.
- House vinyl has fallen slightly and more of it is old. About 6,800 house records a year came out on vinyl in the
  2010s, and about 5,500 a year since 2020. Reissues and represses went from 2% of house vinyl to 11%, and white labels
  and bootlegs fell from 17% to 6%. The labels pressing the most have changed too, from Rush Hour, Cadenza and Cocoon in
  2010-14 to Minimalkombinat, Shall Not Fade, Crosstown Rebels and Rawax since 2020.
- The labels release in very different ways. Keinemusik puts 93% of its records out on vinyl, Crosstown Rebels 76% and
  Hot Creations 74%, while Solid Grooves, Repopulate Mars, elrow Music and neXup are almost entirely digital.
  Glitterbox's vinyl is the most wanted, with an average of 305 Discogs users wanting each record.
- Most of the labels share artists. 100 of the 136 possible pairs of labels have at least one artist in common, and
  Defected and Toolroom share the most (83). Hot Creations is where most careers move on from, since 37% of the artists
  whose first record on these labels came out there went on to another of them. Audiojack, Kevin Knapp and Josh Butler
  have each released on six.
- 36 artists made their first record on these labels in 2023 or later and are already on two or more, including OMRI.
  (Dirtybird, Hot Creations and Crosstown Rebels), Obskür (Defected, Solid Grooves and neXup) and Kolter (Solid Grooves,
  Hot Creations and PIV).
- Some records have far more collectors wanting them than owning them. PAWSA's *Stage Two EP* on Solid Grooves has
  218 Discogs users wanting it against 21 who own it, Noir & Haze's *Around* on Defected has 923 wants, and
  Romanthony's *The Wanderer* (Dixon edit) on Innervisions has 267 wants for 55 copies. Each label's page lists its own.

## The report

| Track | Page | What it shows |
|---|---|---|
| | Sleeve | The cover is a chart in which each groove of the record is a year, coloured by that year's mix of house styles |
| A1 | How the sound has changed | The mix of sub-styles year by year, with deep house, electro house and nu-disco picked out on label stickers |
| A2 | Sounds by country | The ten sounds most over-represented in a country, and each country's own mix, by era |
| A3 | House on vinyl | House vinyl by year, the share that is reissues and white labels, who presses the most and how each label releases |
| B1 | Who moves where | The ten label pairs sharing the most artists, the labels artists most often move on from, and newer artists who arrived since 2023 and are already on two or more labels |
| B2 | The labels | A profile for each of the 17, picked from the crate, including its most wanted records on vinyl |
| B3 | Findings and method | The findings, how the data was put together and its limits |

Screenshots of every page are in [`output/powerbi_exports/`](output/powerbi_exports/).

## Data

All the data comes from the Discogs API. It was pulled once in November 2026 and saved in `data/raw`, and the report
reads those saved files, so nothing in it is live. No API key is needed, although without one Discogs allows 25
requests a minute, so a fresh pull takes about two hours.

- For the label catalogues, each label's own release list says which records belong to it, and a search on the label
  name adds the styles, country and how many Discogs users own or want each release, joined on the release id.
- For every vinyl house record from 2010 to 2026, there is one search per style per year, paged through, which gives
  over 100,000 releases.
- For the style counts, there is one request per style, year and format, and per style, country and era. The total
  comes back with the first page of results, so 800 numbers need only 800 requests instead of millions of rows.

Column details and the quirks I had to deal with are in [`data/processed/data_dictionary.md`](data/processed/data_dictionary.md).

## How it's put together

```
Discogs API -> scripts/ingest_*.py -> data/raw/*.csv (every response cached in data/raw/cache)
            -> scripts/build_db.py -> house.duckdb (raw tables + views from sql/01_schema.sql and 02_artists.sql)
            -> scripts/check_data.py (sql/04_checks.sql)
            -> scripts/export_processed.py -> data/processed/*.csv (star schema)
            -> Power BI (powerbi/), artwork drawn by powerbi/design/art.py
```

- `scripts/discogs.py` is a small client that caches every response, stays under the rate limit and backs off on 429s
  and server errors, so a re-run costs nothing and a failed run picks up where it stopped.
- `sql/01_schema.sql` groups versions of a record under one title, flags vinyl, reissues and white labels, and works
  out each style's share by year and its index by country. `sql/02_artists.sql` builds the artist network.
- `sql/04_checks.sql` holds the data checks described below.
- `sql/03_analysis.sql` holds the queries behind every finding, which `scripts/run_analysis.py` runs.
- `powerbi/` is a Power BI project (PBIP) saved as text. `scripts/generate_pbip.py` writes the model and
  `powerbi/build_dashboard.ps1` adds the DAX measures and writes the pages.

## Data quality and testing

`sql/04_checks.sql` has twelve checks that run after every build, and the pipeline stops before the export if any of
them fail. Each one is a query that returns any rows breaking a rule, so an empty result means it has passed. They
check that every label is loaded, that there are no duplicate releases, that styles are matched for at least 75% of
each label's releases, that every year of vinyl is loaded, that the style counts are complete, that vinyl is never more
than all releases, that country shares add up to 100% and that artist names are clean and unique.

I added the last one after Power BI refused to load the model. Power BI treats `CamelPhat` and `Camelphat` as the same
name while DuckDB and Python don't, so two spellings of one artist broke the relationship. The fix maps every spelling
to the most common one, and the check stops it happening again.

`tests/` has pytest tests for the artist splitting (the part most likely to go wrong without anyone noticing), the SQL
views and the checks themselves, using a few hand-made rows in an in-memory DuckDB.

## Decisions I made

- I compare shares over time instead of counts. Discogs is built by collectors, and digital-only releases are added
  slowly or never, so raw counts fall in recent years for reasons that have nothing to do with the music.
- I left out plain "House". About half of house records carry only the generic House tag, which would swamp any change
  in the rest, so the style chart shows how the records with a specific style were split.
- The country comparison uses an index, which is a sound's share of one country's records divided by its share across
  all twelve countries. That way a small style that is three times as common in Romania stands out as much as a big one.
- I count records rather than releases, so a 12" and its download are one record. Versions are grouped on Discogs'
  master id.
- Artist credits are split carefully. `A & B` is usually a collaboration, but Walker & Royce and Chus & Ceballos are
  acts, so a credit is kept whole when it appears on two or more records and neither name ever releases alone.
- There's no league table. The labels are compared on how they release (vinyl or digital) and how they connect to each
  other, and each one gets its own page.

## Problems I hit

- The Discogs search is loose. Asking for "Latin House" returns records tagged House and Latin, and "Afro / Cosmic"
  returns nothing at all, so I checked what each style search actually matched before relying on it.
- Tables went stale on a rebuild. DuckDB's `select * from df` reads a Python DataFrame unless a table with the same name
  already exists, in which case it reads the old table without any warning. Registering the frames under their own
  names fixed it.
- Building the report in code took some trial and error. Bar colours from a measure, tile slicers and navigation buttons
  all needed their PBIR JSON worked out and then checked by opening the report in Power BI Desktop, and I built a ribbon
  chart and two heatmaps before replacing them with simpler charts that were easier to read.

## What I'd change or add next

- Add Beatport or Spotify data for the digital releases that Discogs misses, which is where most tech house is.
- Make the loads incremental, since only the latest year changes and the ingest should fetch new releases only.
- Add a proper network chart of the artist moves, which Power BI can't draw natively.
- Add more labels, including the Latin and Afro house labels that Discogs' style tags hide.

## Running it

You need Python 3.11 or newer.

```
pip install -r requirements.txt
python scripts/run_pipeline.py            # build the database from data/raw, check it, export data/processed
python scripts/run_pipeline.py --ingest   # same, but download everything from Discogs again first (about two hours)
pytest                                    # unit tests
python scripts/run_analysis.py            # print the analysis queries
python powerbi/design/art.py              # redraw the cover and page artwork
```

The Power BI report needs Power BI Desktop on Windows (see [`powerbi/README.md`](powerbi/README.md)).

## Other projects

- [LGPS sector review](https://github.com/Adxmsk1/lgps-benchmark): nine years of Local Government Pension Scheme data
  modelled in dbt, with a written report
- [F1 budget cap](https://github.com/Adxmsk1/f1-budget-cap): whether the 2021 cost cap made Formula 1 more competitive
- [Ibiza tourism economics](https://github.com/Adxmsk1/ibiza-tourism-economics): how much of Ibiza's hotel income growth
  comes from more guests and how much from higher prices
- [Tableau portfolio](https://github.com/Adxmsk1/tableau-portfolio): dashboards on chess, marathon running and ski
  jumping
