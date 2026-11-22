# Power BI - The Journey of House

`The Journey of House.pbip` is a Power BI project saved as text (TMDL for the model, PBIR JSON for the pages). It opens
in Power BI Desktop with the data already loaded.

## The design

The report is laid out like a white-label test pressing: inner-sleeve paper, vinyl black, rubber-stamp blue and red,
and a spine down the left of every page with its side and track (A1-A3, B1-B3). The cover is the one bold piece: a
record pulled half out of its sleeve, drawn from the data, where every groove is a year and the colours are that year's
mix of house styles.

- **Type** - [Big Shoulders](https://github.com/xotypeco/big_shoulders), the open-source typeface made for the City of
  Chicago, where house started, for the cover and page titles (drawn into the artwork, licence in `design/fonts`).
  Franklin Gothic Medium for headings in the report and Segoe UI for text, so it renders on any Windows machine.
- **Colour** - one colour per sound, checked for colour-blind separation and contrast with a palette validator. Text
  is always ink; the colour sits on the mark beside it.
- **Artwork** - `design/art.py` draws the cover, the page backgrounds and the label stickers behind the A1 stats with
  Pillow, from the same data as the report.

## Rebuilding

```
python ..\scripts\generate_pbip.py "C:\path\to\journey-of-house\data\processed"
python design\art.py
powershell -ExecutionPolicy Bypass -File build_dashboard.ps1
powershell -ExecutionPolicy Bypass -File ..\scripts\powerbi_tools\save_with_data.ps1 -PowerBiDir . -Name "The Journey of House"
```

`generate_pbip.py` writes the model from `data/processed` (the csv paths are absolute, so pass the folder Power BI will
read from), `build_dashboard.ps1` adds the measures and writes the pages, and `save_with_data.ps1` refreshes and saves
in Power BI Desktop so the data is cached in the project.

## Model

| Table | Grain |
|---|---|
| `dim_year` | year, 2010-2026, with its era |
| `dim_style` | style, with its colour and legend order |
| `dim_brand` | one of the 17 labels, with its home, code and launchpad counts |
| `dim_artist` | artist, with the labels they've been on in order |
| `fact_style_year` | style x year x format - releases and shares |
| `fact_style_country` | style x country x era - share and index |
| `fact_vinyl` | one vinyl release |
| `fact_vinyl_labels` | label x era - vinyl records and rank |
| `fact_brand_titles` | one record on one label |
| `fact_artist_brand` | artist x label |
| `fact_brand_links` | label x label - artists shared |
| `fact_artist_moves` | one move from a label to the next |
