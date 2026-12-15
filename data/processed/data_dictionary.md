# Data dictionary for The Journey of House

Everything comes from the [Discogs](https://www.discogs.com) database through its public API, pulled once in
November 2026 and saved here. Nothing in the report connects to Discogs: re-running `scripts/run_pipeline.py` rebuilds
these files from `data/raw`, and only `--ingest` downloads again.

A **release** is one version of a record (the 12", the download, a repress). A **record** (or title) is the music
itself: Discogs groups versions under a master release, so records are counted on the master, or on the release when
there isn't one.

## dim_year.csv
| Column | Type | Notes |
|---|---|---|
| year | int | 2010-2026 |
| era | text | 2010-14, 2015-19, 2020-26 |
| is_partial | bool | true for 2026, which only runs to November |

## dim_style.csv
The styles named in the report, with their colour and legend order. Plain `House` is a neutral grey; acid house,
garage house and tribal house are folded into `Other`.

## dim_brand.csv
| Column | Type | Notes |
|---|---|---|
| brand | text | one of the 17. A brand can be more than one Discogs label (Glitterbox and Glitterbox Recordings, Toolroom Records and Toolroom Trax, Solid Grooves Records and Solid Grooves Raw, CircoLoco Records and Circoloco @ DC10) |
| home, scene | text | where the label is based, and the scene it's grouped with |
| titles_since_2010 | int | records released 2010-2026 |
| debut_artists | int | artists whose first record on any of the 17 brands came out on this one |
| debuts_went_on | int | of those, how many later released on another of the 17 |

## dim_artist.csv
One row per artist across the 17 brands: how many brands they've released on, how many records, the year of their
first, and their route from brand to brand in the order they first appeared.

## fact_style_year.csv
Discogs search counts, one per style, year and format (`All` or `Vinyl`).

| Column | Type | Notes |
|---|---|---|
| style_group | text | the style, or Other |
| releases | int | releases tagged with the style that year. A release tagged with two styles counts in both |
| share_of_year | float | share of all the house styles' tags that year |
| share_of_substyles | float | the same, leaving out plain `House` (about half of all house releases carry only that tag). Blank for House |

## fact_style_country.csv
Releases by style, country of release and era, for 10 styles and 12 countries.

| Column | Type | Notes |
|---|---|---|
| share | float | the style's slice of that country's house releases in that era |
| style_index | float | that slice divided by the style's slice across all 12 countries. 2.0 = twice as common there |

## fact_vinyl.csv
Every vinyl release from 2010-2026 tagged house, deep house, tech house or minimal, one row each.

| Column | Type | Notes |
|---|---|---|
| label | text | the first label on the release. `Not On Label` is how Discogs records white labels and bootlegs |
| country | text | country of release |
| have, want | int | Discogs users who own it, and who have it on their wantlist |
| is_reissue | bool | the format says reissue, repress or remastered |
| is_white_label | bool | Not On Label, or the format says white label |
| main_style | text | tech house, deep house or minimal if tagged, otherwise house |

## fact_vinyl_labels.csv
House vinyl records per label and era, with the label's rank in that era (Not On Label left out).

## fact_brand_titles.csv
One row per record per brand since 2010.

| Column | Type | Notes |
|---|---|---|
| on_vinyl, on_digital | bool | whether any version was a vinyl pressing / a download |
| only_reissues | bool | every version is a reissue |
| have, want | int | summed across the record's versions |
| main_style | text | Tech House, Deep House, Minimal, Nu-Disco, House, Other, or Unknown when the search didn't return styles |

## fact_artist_brand.csv, fact_brand_links.csv, fact_artist_moves.csv
Artists split out of each record's credit (see below), then: which brands each artist released on and when; how many
artists each pair of brands shares (both directions, so the matrix fills on both sides); and each artist's moves from
one brand to the next brand they first appeared on.

## Gaps and quirks
- Discogs is built by collectors, so it is strongest on vinyl and underground labels and weaker on digital-only
  releases, and raw counts fall in recent years as digital records go uncatalogued. The report uses shares wherever it
  can.
- Styles are tags added by users. There's no Afro house style on Discogs (that sound is tagged deep or tribal house),
  and the search can't match `Afro / Cosmic`, so it's dropped.
- Each brand's catalogue comes from the label's own release list, and the styles come from a second search joined on
  release id. 78-100% of releases matched, depending on the label (checked in `sql/04_checks.sql`).
- Artist credits written as `A & B`, `A x B`, `A Feat. B` or `A, B` are split into separate artists. An `A & B` credit that
  appears on two or more records, where neither A nor B ever releases alone, is kept as one act (Walker & Royce, Chus &
  Ceballos). A few repeat collaborations between artists who never release solo here end up merged the same way.
  Different capitalisations of one name (`CamelPhat` / `Camelphat`) are merged to the most common spelling.
- Music On (Marco Carola's party) has no record label on Discogs, so it isn't one of the 17.
- The 2026 data only runs to November.
