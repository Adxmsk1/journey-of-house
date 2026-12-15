# The Journey of House: adds the measures to the model and writes the report pages.
# safe to re-run. afterwards run scripts/powerbi_tools/save_with_data.ps1 so it opens with data
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\scripts\powerbi_tools\pbir.ps1"
. "$PSScriptRoot\..\scripts\powerbi_tools\pbir_house.ps1"
. "$PSScriptRoot\..\scripts\powerbi_tools\tmdl.ps1"

$def = Join-Path $PSScriptRoot 'The Journey of House.SemanticModel\definition'
$rpt = Join-Path $PSScriptRoot 'The Journey of House.Report'
$art = Join-Path $PSScriptRoot 'design\out'

# white-label test pressing: inner-sleeve paper, vinyl black, rubber-stamp blue and red (tokens match design/art.py)
$C.Paper = '#E8E8E2'; $C.White = '#FBFBF9'; $C.Ink = '#1C1C1E'; $C.Muted = '#6E6E6C'; $C.Rule = '#D6D6D0'
$C.Accent = '#2541B2'; $C.Red = '#D7322B'
$Style.Font = 'Segoe UI'; $Style.HeadFont = 'Franklin Gothic Medium'; $Style.CardFont = 'Franklin Gothic Medium'; $Style.Radius = 0
# style colours, in legend order: checked with the dataviz skill's palette validator (adjacent pairs)
$StyleColours = [ordered]@{
    'Tech House' = '#E0402E'; 'Deep House' = '#138A72'; 'Minimal' = '#E3A21A'; 'Progressive House' = '#8E44AD'
    'Nu-Disco' = '#E2669E'; 'Electro House' = '#4FA3E0'; 'UK Garage' = '#2541B2'; 'Other' = '#B9B9B3'; 'House' = '#5E5E62'; 'No style tag' = '#D9D9D4'
}
$Tracks = @(
    @('A1', 'How the sound has changed', 'p1_sound'), @('A2', 'Sounds by country', 'p2_scenes'),
    @('A3', 'House on vinyl', 'p3_vinyl'), @('B1', 'Who moves where', 'p4_moves'),
    @('B2', 'The labels', 'p5_labels'), @('B3', 'Findings and method', 'p6_runout')
)
$src = 'Source: Discogs database (api.discogs.com), every release on the 17 labels plus all vinyl and style counts for house, 2010 to November 2026.'

# ---------------------------------------------------------------- model
$sy = 'fact_style_year'; $sc = 'fact_style_country'; $vy = 'fact_vinyl'; $vl = 'fact_vinyl_labels'
$bt = 'fact_brand_titles'; $ab = 'fact_artist_brand'; $bl = 'fact_brand_links'; $am = 'fact_artist_moves'; $db = 'dim_brand'

Add-ToTable $def $sy @(
    @{ Name = 'Sub-style Share'; Expr = 'CALCULATE(SUM(fact_style_year[share_of_substyles]), fact_style_year[format] = "All")'; Format = '0%' }
    @{ Name = 'Share 2010'; Expr = 'CALCULATE([Sub-style Share], dim_year[year] = 2010)'; Format = '0%' }
    @{ Name = 'Share 2025'; Expr = 'CALCULATE([Sub-style Share], dim_year[year] = 2025)'; Format = '0%' }
)
# the three label stickers on A1: each style's 2025 share, and a line on where it came from
$stickers = @(@('Deep', 'Deep House', 'deep house'), @('Electro', 'Electro House', 'electro house'), @('Disco', 'Nu-Disco', 'nu-disco'))
foreach ($s in $stickers) {
    Add-ToTable $def $sy @(
        @{ Name = "$($s[0]) 2025"; Expr = "CALCULATE([Share 2025], dim_style[style_group] = `"$($s[1])`")"; Format = '0%' }
        @{ Name = "$($s[0]) Line"; Format = $null; Expr = @"
VAR a = CALCULATE([Share 2010], dim_style[style_group] = "$($s[1])")
VAR b = CALCULATE([Share 2025], dim_style[style_group] = "$($s[1])")
RETURN "Of records with a specific style in 2025, " & FORMAT(b, "0%") & " were $($s[2]). In 2010 it was " & FORMAT(a, "0%") & "."
"@ }
    )
}
Add-ToTable $def $sy @(
    @{ Name = 'Sound Story'; Format = $null; Expr = @'
VAR tech10 = CALCULATE([Share 2010], dim_style[style_group] = "Tech House")
VAR tech25 = CALCULATE([Share 2025], dim_style[style_group] = "Tech House")
VAR ukg10 = CALCULATE([Share 2010], dim_style[style_group] = "UK Garage")
VAR ukg25 = CALCULATE([Share 2025], dim_style[style_group] = "UK Garage")
VAR crossed = MINX(FILTER(ALL(dim_year[year]),
    CALCULATE([Sub-style Share], dim_style[style_group] = "Deep House") > CALCULATE([Sub-style Share], dim_style[style_group] = "Tech House")), dim_year[year])
RETURN "Each column is one year's house records that carry a specific style, split by sound. Deep house passed tech house in " & crossed & " and has led since. Tech house went from " & FORMAT(tech10, "0%") & " to " & FORMAT(tech25, "0%") & " on Discogs, even as it filled the clubs: much of it is digital-only, and Discogs is built by collectors. UK garage is small but has climbed from " & FORMAT(ukg10, "0.0%") & " to " & FORMAT(ukg25, "0.0%") & "."
'@ }
)
Add-ToTable $def $sc @(
    @{ Name = 'Style Index'; Expr = 'AVERAGE(fact_style_country[style_index])'; Format = '0.0"x"' }
    @{ Name = 'Style Share Here'; Expr = 'AVERAGE(fact_style_country[share])'; Format = '0%' }
    # diverging: stamp blue where a sound is more common than across the 12 countries, red where it's rarer, paper in between
    @{ Name = 'Index Colour'; Format = $null; Expr = @'
VAR v = [Style Index]
RETURN SWITCH(TRUE(), ISBLANK(v), "#F1F1ED", v >= 3, "#132470", v >= 2, "#2541B2", v >= 1.4, "#6479D1", v >= 1.15, "#B6C0EA",
    v > 0.87, "#EFEFEA", v > 0.6, "#F3CFCB", "#E6A39C")
'@ }
    @{ Name = 'Index Ink'; Expr = 'IF([Style Index] >= 2, "#FFFFFF", "#1C1C1E")'; Format = $null }
    @{ Name = 'Accent Colour'; Expr = 'SELECTEDVALUE(fact_style_country[style_colour], "#B9B9B3")'; Format = $null }
)
Add-ToTable $def 'fact_brand_pairs' @(@{ Name = 'Pair Artists'; Expr = 'SUM(fact_brand_pairs[shared_artists])'; Format = '#,0' })
Add-ToTable $def $vy @(
    @{ Name = 'Reissue Share'; Expr = 'DIVIDE(CALCULATE(COUNTROWS(fact_vinyl), fact_vinyl[is_reissue] = TRUE()), [Vinyl Records])'; Format = '0%' }
    @{ Name = 'White Label Share'; Expr = 'DIVIDE(CALCULATE(COUNTROWS(fact_vinyl), fact_vinyl[is_white_label] = TRUE()), [Vinyl Records])'; Format = '0%' }
    @{ Name = 'Vinyl Story'; Format = $null; Expr = @'
VAR perYear2010s = AVERAGEX(FILTER(ALL(dim_year[year]), dim_year[year] <= 2019), CALCULATE([Vinyl Records]))
VAR perYear2020s = AVERAGEX(FILTER(ALL(dim_year[year]), dim_year[year] >= 2020 && dim_year[year] <= 2025), CALCULATE([Vinyl Records]))
VAR r10 = CALCULATE([Reissue Share], dim_year[year] = 2010)
VAR r25 = CALCULATE([Reissue Share], dim_year[year] = 2025)
VAR w10 = CALCULATE([White Label Share], dim_year[year] = 2010)
VAR w25 = CALCULATE([White Label Share], dim_year[year] = 2025)
VAR topNow = LOOKUPVALUE(fact_vinyl_labels[label], fact_vinyl_labels[era], "2020-26", fact_vinyl_labels[era_rank], 1)
VAR topThen = LOOKUPVALUE(fact_vinyl_labels[label], fact_vinyl_labels[era], "2010-14", fact_vinyl_labels[era_rank], 1)
RETURN "In the 2010s about " & FORMAT(ROUND(perYear2010s, -2), "#,0") & " house records a year came out on vinyl. Since 2020 it has been about " & FORMAT(ROUND(perYear2020s, -2), "#,0") & ", " & FORMAT(1 - DIVIDE(perYear2020s, perYear2010s), "0%") & " fewer, and more of them are old: reissues and represses went from " & FORMAT(r10, "0%") & " to " & FORMAT(r25, "0%") & ", while white labels and bootlegs fell from " & FORMAT(w10, "0%") & " to " & FORMAT(w25, "0%") & ". The busiest presser was " & topThen & " in 2010-14 and is " & topNow & " now."
'@ }
)
Add-ToTable $def $vl @(@{ Name = 'Label Records'; Expr = 'SUM(fact_vinyl_labels[records])'; Format = '#,0' })
Add-ToTable $def $bt @(
    @{ Name = 'Vinyl Share'; Expr = 'DIVIDE(CALCULATE(COUNTROWS(fact_brand_titles), fact_brand_titles[on_vinyl] = TRUE()), [Titles])'; Format = '0%' }
    @{ Name = 'Wants'; Expr = 'SUM(fact_brand_titles[want])'; Format = '#,0' }
    @{ Name = 'Wants per Copy'; Expr = 'DIVIDE(SUM(fact_brand_titles[want]), SUM(fact_brand_titles[have]))'; Format = '0.0"x"' }
    @{ Name = 'Wants per Vinyl Record'; Expr = 'DIVIDE(CALCULATE(SUM(fact_brand_titles[want]), fact_brand_titles[on_vinyl] = TRUE()), CALCULATE(COUNTROWS(fact_brand_titles), fact_brand_titles[on_vinyl] = TRUE()))'; Format = '#,0' }
)
Add-ToTable $def $ab @(@{ Name = 'Artists'; Expr = 'DISTINCTCOUNT(fact_artist_brand[artist])'; Format = '#,0' })
Add-ToTable $def $am @(@{ Name = 'Moves'; Expr = 'COUNTROWS(fact_artist_moves)'; Format = '#,0' })
Add-ToTable $def $db @(
    @{ Name = 'Went On'; Expr = 'SUM(dim_brand[debuts_went_on])'; Format = '#,0' }
    @{ Name = 'Launch Rate'; Expr = 'DIVIDE(SUM(dim_brand[debuts_went_on]), SUM(dim_brand[debut_artists]))'; Format = '0%' }
    @{ Name = 'Brand Story'; Format = $null; Expr = @'
VAR b = SELECTEDVALUE(dim_brand[brand])
VAR home = SELECTEDVALUE(dim_brand[home])
VAR t = [Titles]
VAR vs = [Vinyl Share]
VAR tagged = FILTER(VALUES(fact_brand_titles[main_style]), fact_brand_titles[main_style] <> "Unknown")
VAR topStyle = MAXX(TOPN(1, tagged, CALCULATE(COUNTROWS(fact_brand_titles))), fact_brand_titles[main_style])
VAR topShare = DIVIDE(CALCULATE(COUNTROWS(fact_brand_titles), fact_brand_titles[main_style] = topStyle),
    CALCULATE(COUNTROWS(fact_brand_titles), fact_brand_titles[main_style] <> "Unknown"))
VAR debuts = SUM(dim_brand[debut_artists])
VAR wentOn = SUM(dim_brand[debuts_went_on])
VAR nextBrand = MAXX(TOPN(1, VALUES(fact_artist_moves[to_brand]), [Moves]), fact_artist_moves[to_brand])
RETURN IF(ISBLANK(b), "Pick a label from the crate on the left.",
    b & ", " & home & ". " & FORMAT(t, "#,0") & " records since 2010, " & FORMAT(vs, "0%") & " of them with a vinyl pressing. "
    & "Its most common sound is " & LOWER(topStyle) & " (" & FORMAT(topShare, "0%") & " of records with a style). "
    & FORMAT(wentOn, "#,0") & " of the " & FORMAT(debuts, "#,0") & " artists whose first record on these 17 labels came out here went on to release on another"
    & IF(NOT ISBLANK(nextBrand), ", most often " & nextBrand, "") & ".")
'@ }
)
Add-ToTable $def $bl @(
    @{ Name = 'Shared Artists'; Expr = 'SUM(fact_brand_links[shared_artists])'; Format = '#,0' }
    @{ Name = 'Link Heat'; Format = $null; Expr = @'
VAR v = [Shared Artists]
RETURN SWITCH(TRUE(), ISBLANK(v), "#F1F1ED", v >= 40, "#132470", v >= 25, "#2541B2", v >= 12, "#6479D1", v >= 5, "#A9B5E8", "#DEE3F6")
'@ }
    @{ Name = 'Link Ink'; Expr = 'IF([Shared Artists] >= 12, "#FFFFFF", "#1C1C1E")'; Format = $null }
)

# ---------------------------------------------------------------- pages
$pages = @()

# --- sleeve
$p = 'p0'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'cover.png'))
$v += New-TextBox "${p}_tl_head" @(940, 120, 320, 30) @(Para @(Run 'Tracklist' 12 $C.Muted -Head))
for ($i = 0; $i -lt $Tracks.Count; $i++) {
    $t = $Tracks[$i]
    $y = 156 + $i * 40 + $(if ($i -ge 3) { 14 } else { 0 })
    $v += New-NavButton "${p}_track$i" @(940, $y, 330, 36) ("{0}   {1}" -f $t[0], $t[1]) $t[2] 15
}
$read = 'Each groove is a year: 2010 at the edge, 2026 by the label. The colours show how that year''s house records with a specific style were split between the sounds, starting at 12 o''clock.'
$v += New-TextBox "${p}_read" @(940, 452, 316, 120) @(
    (Para @(Run 'How to read the record' 12 $C.Ink -Head))
    (Para @(Run $read 9 $C.Ink))
)
# legend in two columns of four, with a coloured mark beside ink text
$names = @('Tech House', 'Deep House', 'Minimal', 'Progressive House', 'Nu-Disco', 'Electro House', 'UK Garage', 'Other')
for ($col = 0; $col -lt 2; $col++) {
    $lines = @()
    foreach ($k in $names[($col * 4)..($col * 4 + 3)]) { $lines += Para @((Run "$([char]0x25A0)  " 11 $StyleColours[$k]), (Run $k 9 $C.Ink)) }
    $v += New-TextBox "${p}_legend$col" @((940 + $col * 160), 578, 156, 100) $lines
}
$v += New-TextBox "${p}_credit" @(96, 690, 820, 20) @(Para @(Run 'A data project by Adam Corso. Built from the Discogs database with Python, DuckDB and SQL.' 8 $C.Muted))
$pages += @{ Name = 'p0_sleeve'; DisplayName = 'Sleeve'; Visuals = $v }

# --- A1 the sound
$p = 'p1'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_A1.png'))
$v += Track-Nav $p $Tracks 'p1_sound'
$v += Page-Frame $p 'The mix of house styles has changed a lot since 2010. Tech house led in 2010 and deep house overtook it within a few years, while electro house faded after the EDM boom and disco came back.' $src
$v += New-Visual "${p}_mix" 'hundredPercentStackedColumnChart' @(96, 136, 800, 420) `
    -Query @{
        Category = (Role (Proj (Col 'dim_year' 'year') 'Year'))
        Series   = (Role (Proj (Col 'dim_style' 'style_group') 'Style'))
        Y        = (Role (Proj (Meas $sy 'Sub-style Share') 'Share'))
    } `
    -Sort @{ field = (Col 'dim_year' 'year'); direction = 'Ascending' } `
    -Filters @(FilterIn 'nohouse' 'dim_style' 'style_group' @('Tech House', 'Deep House', 'Minimal', 'Progressive House', 'Nu-Disco', 'Electro House', 'UK Garage', 'Other')) `
    -Objects ((Axis-Objects -Categorical -NoGrid -CatPadding 18) + @{
        dataPoint = (Series-Colours 'dim_style' 'style_group' $StyleColours)
        legend    = (Props @{ show = (L $true); position = (L 'Top'); labelColor = (Solid $C.Ink); fontSize = (L 9D) })
    }) `
    -Container @{ title = (Panel-Title 'How house records with a specific style split between the sounds, each year') }
$v += New-TextMeasure "${p}_story" @(96, 566, 800, 110) $sy 'Sound Story' 9.5
for ($i = 0; $i -lt $stickers.Count; $i++) {
    $s = $stickers[$i]; $y = 132 + $i * 168
    $v += New-Card "${p}_sticker$i" @(938, ($y + 52), 110, 46) $sy "$($s[0]) 2025" ' ' $C.Ink -Transparent -ValueSize 24 -NoLabel
    $v += New-TextBox "${p}_stk_name$i" @(1084, ($y + 22), 172, 24) @(Para @(Run $s[1] 13 $C.Ink -Head))
    $v += New-TextMeasure "${p}_stk_line$i" @(1078, ($y + 48), 178, 90) $sy "$($s[0]) Line" 9
}
$pages += @{ Name = 'p1_sound'; DisplayName = 'A1 How the sound has changed'; Visuals = $v }

# --- A2 the scenes
$p = 'p2'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_A2.png'))
$v += Track-Nav $p $Tracks 'p2_scenes'
$v += Page-Frame $p 'Each country''s house records have their own accent: sounds that turn up far more often there than across the twelve countries as a whole. Pick an era to see how the accents have shifted.' $src
$v += New-TileSlicer "${p}_era" @(96, 136, 300, 30) $sc 'era' @('2020-26') -Single
$v += New-Visual "${p}_top" 'clusteredBarChart' @(96, 176, 540, 500) `
    -Query @{ Category = (Role (Proj (Col $sc 'pair') 'Country and sound')); Y = (Role (Proj (Meas $sc 'Style Index') 'Times as common as overall')) } `
    -Filters @(FilterRange 'top' $sc 'era_rank' 1.0 10.0) `
    -Sort @{ field = (Meas $sc 'Style Index'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -CatMargin 45) + @{
        dataPoint = @(PropsSel @{ fill = (MeasFill $sc 'Accent Colour') } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 9D) })
    }) `
    -Container @{ title = (Panel-Title 'The ten strongest accents (times as common as overall)') }
$v += New-Visual "${p}_each" 'tableEx' @(656, 136, 280, 540) `
    -Query @{ Values = (Role @((Proj (Col $sc 'country') 'Country'), (Proj (Col $sc 'style') 'Strongest sound'), (Proj (Meas $sc 'Style Index') 'vs overall'))) } `
    -Filters @(FilterRange 'first' $sc 'country_rank' 1.0 1.0) `
    -Sort @{ field = (Meas $sc 'Style Index'); direction = 'Descending' } `
    -Objects @{
        values        = (Props @{ fontColor = (Solid $C.Ink); fontSize = (L 10D); backColorPrimary = (Solid $C.White); backColorSecondary = (Solid $C.White) })
        columnHeaders = (Props @{ fontColor = (Solid $C.Muted); fontSize = (L 8D); backColor = (Solid $C.White); fontFamily = (L $Style.HeadFont) })
        grid          = (Props @{ gridHorizontal = (L $true); gridHorizontalColor = (Solid $C.Rule); gridVertical = (L $false); rowPadding = (L 9D) })
        total         = (Props @{ totals = (L $false) })
        columnWidth   = @((PropsSel @{ value = (L 84D) } (MetaSel $sc 'country')), (PropsSel @{ value = (L 112D) } (MetaSel $sc 'style')), (PropsSel @{ value = (L 54D) } (MetaSel $sc 'Style Index')))
    } `
    -Container @{ title = (Panel-Title 'Each country''s strongest accent') }
$v += New-TextBox "${p}_story" @(956, 136, 300, 540) @(
    (Para @(Run 'Reading the accents' 13 $C.Ink -Head))
    (Para @(Run 'Each sound''s share of a country''s house records, divided by its share across all twelve countries. 1.0x means the same as everywhere else; 3.0x means three times as common.' 9 $C.Ink))
    (Para @(Run ' ' 6))
    (Para @(Run 'Minimal is more than three times as common in Romania''s records as across the twelve countries overall (the Bucharest sound of Rhadoo, Raresh and Petre Inspirescu), and Colombia''s records lean the same way.' 9 $C.Ink))
    (Para @(Run ' ' 4))
    (Para @(Run 'UK garage is unusually common in the UK, as are tech house in Brazil, electro and big-room house in the Netherlands and progressive house in Spain.' 9 $C.Ink))
    (Para @(Run ' ' 4))
    (Para @(Run 'South Africa''s deep and tribal tags are where Afro house lives: Discogs has no Afro house style of its own.' 9 $C.Ink))
    (Para @(Run ' ' 4))
    (Para @(Run 'Only sounds with at least 200 releases in a country are ranked.' 8.5 $C.Muted))
) -Panel
$pages += @{ Name = 'p2_scenes'; DisplayName = 'A2 Sounds by country'; Visuals = $v }

# --- A3 vinyl
$p = 'p3'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_A3.png'))
$v += Track-Nav $p $Tracks 'p3_vinyl'
$v += Page-Frame $p 'Every house record pressed to vinyl since 2010. The wider vinyl revival has not brought more new house records. Fewer are pressed than in the 2010s, more of them are reissues and the labels doing most of the pressing have changed.' $src
$v += New-Visual "${p}_peryear" 'clusteredColumnChart' @(96, 136, 560, 250) `
    -Query @{ Category = (Role (Proj (Col 'dim_year' 'year') 'Year')); Y = (Role (Proj (Meas $vy 'Vinyl Records') 'Vinyl records')) } `
    -Sort @{ field = (Col 'dim_year' 'year'); direction = 'Ascending' } `
    -Objects ((Axis-Objects -Categorical) + @{ dataPoint = @(PropsSel @{ fill = (Solid $C.Ink) } (AllPoints)) }) `
    -Container @{ title = (Panel-Title 'House records pressed to vinyl, by year (2026 so far)') }
$v += New-Visual "${p}_reissue" 'lineChart' @(96, 396, 560, 170) `
    -Query @{ Category = (Role (Proj (Col 'dim_year' 'year') 'Year')); Y = (Role @((Proj (Meas $vy 'Reissue Share') 'Reissues and represses'), (Proj (Meas $vy 'White Label Share') 'White labels and unofficial'))) } `
    -Sort @{ field = (Col 'dim_year' 'year'); direction = 'Ascending' } `
    -Objects ((Axis-Objects -Categorical) + @{
        dataPoint = @((PropsSel @{ fill = (Solid $C.Red) } (MetaSel $vy 'Reissue Share')), (PropsSel @{ fill = (Solid $C.Accent) } (MetaSel $vy 'White Label Share')))
        legend    = (Props @{ show = (L $true); position = (L 'Top'); fontSize = (L 9D) })
    }) `
    -Container @{ title = (Panel-Title 'Share of each year''s house vinyl') }
$v += New-TextMeasure "${p}_story" @(96, 574, 560, 104) $vy 'Vinyl Story' 9.5
$v += New-TileSlicer "${p}_era" @(676, 136, 300, 30) $vl 'era' @('2020-26') -Single
$v += New-Visual "${p}_labels" 'clusteredBarChart' @(676, 172, 580, 296) `
    -Query @{ Category = (Role (Proj (Col $vl 'label') 'Label')); Y = (Role (Proj (Meas $vl 'Label Records') 'Vinyl records')) } `
    -Filters @(FilterRange 'top' $vl 'era_rank' 1 10) `
    -Sort @{ field = (Meas $vl 'Label Records'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -CatPadding 12) + @{
        dataPoint = @(PropsSel @{ fill = (Solid $C.Accent) } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 8D) })
    }) `
    -Container @{ title = (Panel-Title 'The 10 labels pressing the most house vinyl') }
$v += New-Visual "${p}_brands" 'clusteredColumnChart' @(676, 478, 580, 200) `
    -Query @{ Category = (Role (Proj (Col $db 'brand') 'Label')); Y = (Role (Proj (Meas $bt 'Vinyl Share') 'Records with a vinyl pressing')) } `
    -Sort @{ field = (Meas $bt 'Vinyl Share'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -Categorical) + @{
        dataPoint = @(PropsSel @{ fill = (Solid $C.Ink) } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 7D) })
    }) `
    -Container @{ title = (Panel-Title 'Share of each label's records since 2010 with a vinyl pressing') }
$pages += @{ Name = 'p3_vinyl'; DisplayName = 'A3 House on vinyl'; Visuals = $v }

# --- B1 moves
$p = 'p4'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_B1.png'))
$v += Track-Nav $p $Tracks 'p4_moves'
$v += Page-Frame $p 'Most of these labels share artists, and a group of newer artists is already releasing across several of them.' $src
$v += New-Visual "${p}_pairs" 'clusteredBarChart' @(96, 136, 560, 540) `
    -Query @{ Category = (Role (Proj (Col 'fact_brand_pairs' 'pair') 'Labels')); Y = (Role (Proj (Meas 'fact_brand_pairs' 'Pair Artists') 'Artists on both')) } `
    -Filters @(FilterRange 'top' 'fact_brand_pairs' 'pair_rank' $null 10) `
    -Sort @{ field = (Meas 'fact_brand_pairs' 'Pair Artists'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -CatMargin 50) + @{
        dataPoint = @(PropsSel @{ fill = (Solid $C.Accent) } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 9D) })
    }) `
    -Container @{ title = (Panel-Title 'The ten label pairs sharing the most artists') }
$v += New-Visual "${p}_spring" 'clusteredBarChart' @(676, 136, 580, 260) `
    -Query @{ Category = (Role (Proj (Col $db 'brand') 'Brand')); Y = (Role (Proj (Meas $db 'Went On') 'Artists')) } `
    -Sort @{ field = (Meas $db 'Went On'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -CatMargin 45) + @{
        dataPoint = @(PropsSel @{ fill = (Solid $C.Accent) } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 8D) })
    }) `
    -Container @{ title = (Panel-Title 'Labels where artists started before moving on') }
$v += New-Visual "${p}_travel" 'tableEx' @(676, 406, 580, 270) `
    -Query @{ Values = (Role @((Proj (Col 'dim_artist' 'artist') 'Artist'), (Proj (Col 'dim_artist' 'brands') 'Labels'), (Proj (Col 'dim_artist' 'route') 'In the order they joined'))) } `
    -Filters @((FilterRange 'two' 'dim_artist' 'brands' 2 $null), (FilterRange 'new' 'dim_artist' 'first_year' 2023 $null)) `
    -Sort @{ field = (Col 'dim_artist' 'brands'); direction = 'Descending' } `
    -Objects @{
        values        = (Props @{ fontColor = (Solid $C.Ink); fontSize = (L 8D); wordWrap = (L $true); backColorPrimary = (Solid $C.White); backColorSecondary = (Solid $C.White) })
        columnHeaders = (Props @{ fontColor = (Solid $C.Muted); fontSize = (L 8D); backColor = (Solid $C.White); fontFamily = (L $Style.HeadFont); wordWrap = (L $true) })
        grid          = (Props @{ gridHorizontal = (L $true); gridHorizontalColor = (Solid $C.Rule); gridVertical = (L $false); rowPadding = (L 3D) })
        columnWidth   = @((PropsSel @{ value = (L 110D) } (MetaSel 'dim_artist' 'artist')), (PropsSel @{ value = (L 46D) } (MetaSel 'dim_artist' 'brands')), (PropsSel @{ value = (L 384D) } (MetaSel 'dim_artist' 'route')))
    } `
    -Container @{ title = (Panel-Title 'Artists whose first record on these labels was in 2023 or later and who are already on two or more') }
$pages += @{ Name = 'p4_moves'; DisplayName = 'B1 Who moves where'; Visuals = $v }

# --- B2 labels
$p = 'p5'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_B2.png'))
$v += Track-Nav $p $Tracks 'p5_labels'
$v += Page-Frame $p 'Pick a label from the crate to see its records, its sound, where its artists went next and the records collectors want most (a high number of wants per copy owned can mean a repress is overdue).' $src
$v += New-TileSlicer "${p}_crate" @(96, 136, 180, 540) $db 'brand' @('Defected') -Single -Vertical
$cards = @(@($bt, 'Titles', 'Records since 2010'), @($bt, 'Vinyl Share', 'With a vinyl pressing'), @($ab, 'Artists', 'Artists on the label'), @($db, 'Launch Rate', 'Debut artists who went on'))
for ($i = 0; $i -lt $cards.Count; $i++) {
    # not $c: powershell names ignore case, so $c would overwrite the $C colour table
    $card = $cards[$i]; $x = 296 + $i * 245
    $v += New-Card "${p}_card$i" @($x, 136, 230, 82) $card[0] $card[1] $card[2] $C.Ink -ValueSize 24 -LabelSize 9
}
$v += New-TextMeasure "${p}_story" @(296, 226, 600, 120) $db 'Brand Story' 10
$v += New-Visual "${p}_years" 'columnChart' @(296, 356, 600, 320) `
    -Query @{
        Category = (Role (Proj (Col 'dim_year' 'year') 'Year'))
        Series   = (Role (Proj (Col $bt 'main_style') 'Sound'))
        Y        = (Role (Proj (Meas $bt 'Titles') 'Records'))
    } `
    -Sort @{ field = (Col 'dim_year' 'year'); direction = 'Ascending' } `
    -Objects ((Axis-Objects -Categorical) + @{
        dataPoint = (Series-Colours $bt 'main_style' $StyleColours)
        legend    = (Props @{ show = (L $true); position = (L 'Top'); fontSize = (L 8D) })
    }) `
    -Container @{ title = (Panel-Title 'Records each year, by sound') }
$v += New-Visual "${p}_next" 'clusteredBarChart' @(916, 226, 340, 220) `
    -Query @{ Category = (Role (Proj (Col $am 'to_brand') 'Next label')); Y = (Role (Proj (Meas $am 'Moves') 'Artists')) } `
    -Sort @{ field = (Meas $am 'Moves'); direction = 'Descending' } `
    -Objects ((Axis-Objects -NoGrid -HideValueAxis -CatMargin 45 -CatPadding 12) + @{
        dataPoint = @(PropsSel @{ fill = (Solid $C.Accent) } (AllPoints))
        labels    = (Props @{ show = (L $true); color = (Solid $C.Ink); fontSize = (L 8D) })
    }) `
    -Container @{ title = (Panel-Title 'Where its artists went next') }
$v += New-Visual "${p}_wanted" 'tableEx' @(916, 456, 340, 220) `
    -Query @{ Values = (Role @((Proj (Col $bt 'artist_credit') 'Artist'), (Proj (Col $bt 'title') 'Record'), (Proj (Meas $bt 'Wants') 'Wants'), (Proj (Meas $bt 'Wants per Copy') 'Per copy'))) } `
    -Filters @((FilterIn 'wax' $bt 'on_vinyl' @($true)), (FilterRange 'some' $bt 'want' 50 $null)) `
    -Sort @{ field = (Meas $bt 'Wants'); direction = 'Descending' } `
    -Objects @{
        values        = (Props @{ fontColor = (Solid $C.Ink); fontSize = (L 8D); wordWrap = (L $false); backColorPrimary = (Solid $C.White); backColorSecondary = (Solid $C.White) })
        columnHeaders = (Props @{ fontColor = (Solid $C.Muted); fontSize = (L 8D); backColor = (Solid $C.White); fontFamily = (L $Style.HeadFont) })
        grid          = (Props @{ gridHorizontal = (L $true); gridHorizontalColor = (Solid $C.Rule); gridVertical = (L $false); rowPadding = (L 3D) })
        total         = (Props @{ totals = (L $false) })
        columnWidth   = @((PropsSel @{ value = (L 100D) } (MetaSel $bt 'artist_credit')), (PropsSel @{ value = (L 108D) } (MetaSel $bt 'title')), (PropsSel @{ value = (L 46D) } (MetaSel $bt 'Wants')), (PropsSel @{ value = (L 52D) } (MetaSel $bt 'Wants per Copy')))
    } `
    -Container @{ title = (Panel-Title 'Most wanted on vinyl') }
$pages += @{ Name = 'p5_labels'; DisplayName = 'B2 The labels'; Visuals = $v }

# --- B3 run-out groove
Add-ToTable $def $sy @(@{ Name = 'Crossing Year'; Format = '0'; Expr = @'
MINX(FILTER(ALL(dim_year[year]),
    CALCULATE([Sub-style Share], dim_style[style_group] = "Deep House") > CALCULATE([Sub-style Share], dim_style[style_group] = "Tech House")), dim_year[year])
'@ })
Add-ToTable $def $sc @(@{ Name = 'Romania Minimal'; Format = '0.0"x"'; Expr = 'CALCULATE([Style Index], fact_style_country[country] = "Romania", fact_style_country[style] = "Minimal", fact_style_country[era] = "2020-26")' })
Add-ToTable $def $vy @(@{ Name = 'Reissue Share 2025'; Format = '0%'; Expr = 'CALCULATE([Reissue Share], dim_year[year] = 2025)' })
Add-ToTable $def $bt @(@{ Name = 'Keinemusik Vinyl'; Format = '0%'; Expr = 'CALCULATE([Vinyl Share], dim_brand[brand] = "Keinemusik")' })
Add-ToTable $def $db @(@{ Name = 'Hot Creations Launch'; Format = '0%'; Expr = 'CALCULATE([Launch Rate], dim_brand[brand] = "Hot Creations")' })

$p = 'p6'; $script:Z = 0
$v = @(New-PageArt $p $rpt (Join-Path $art 'page_B3.png'))
$v += Track-Nav $p $Tracks 'p6_runout'
$v += Page-Frame $p 'The main findings from seventeen years of records, and the limits of the data.' $src
$findings = @(
    @($sy, 'Crossing Year', 'Deep house overtook tech house', 'The year deep house overtook tech house. It still leads, while electro house faded after the EDM boom, nu-disco came back from almost nothing and UK garage is growing.'),
    @($sc, 'Romania Minimal', 'Each country has its own mix of sounds', 'How much more often Romania''s records are minimal than across the twelve countries. Colombia leans the same way, and the UK leans to garage, Brazil to tech house and South Africa to deep and tribal house.'),
    @($vy, 'Reissue Share 2025', 'More house vinyl is now reissued', 'Of house vinyl in 2025 was a reissue or repress, up from 2% in 2010. Fewer new house records are pressed than in the 2010s, and white labels have almost disappeared.'),
    @($bt, 'Keinemusik Vinyl', 'Labels release in very different ways', 'Of Keinemusik''s records came out on vinyl. Crosstown Rebels and Hot Creations press most of theirs too, while Solid Grooves, Repopulate Mars and neXup are almost all digital.'),
    @($db, 'Hot Creations Launch', 'Most of the labels share artists', 'Of the artists who started on Hot Creations went on to another of the 17 labels, the highest rate of any. Most of these labels share artists, and Defected and Toolroom share the most.')
)
for ($i = 0; $i -lt $findings.Count; $i++) {
    $f = $findings[$i]; $y = 136 + $i * 108
    $v += New-Card "${p}_num$i" @(96, $y, 150, 96) $f[0] $f[1] ' ' $C.Accent -Transparent -ValueSize 34 -NoLabel
    $v += New-TextBox "${p}_find$i" @(260, ($y + 8), 500, 96) @((Para @(Run $f[2] 13 $C.Ink -Head)), (Para @(Run $f[3] 9.5 $C.Ink)))
}
$method = @(
    (Para @(Run 'How it was made' 13 $C.Ink -Head))
    (Para @(Run 'The data covers every release on 17 house labels, every vinyl record tagged house, deep house, tech house or minimal from 2010 to 2026, and release counts by style, country and year. It was pulled once from the Discogs API in November 2026, then cleaned, modelled in DuckDB with SQL and checked before it reaches Power BI, so nothing in the report is live.' 9 $C.Ink))
    (Para @(Run ' ' 6))
    (Para @(Run 'What to keep in mind' 13 $C.Ink -Head))
    (Para @(Run 'Discogs is built by collectors, so it is strongest on vinyl and on underground labels and weaker on digital-only releases. Shares are more reliable than raw counts, and the latest years fill in as people add records. Styles are what Discogs users tag, and Discogs has no Afro house style.' 9 $C.Ink))
    (Para @(Run ' ' 6))
    (Para @(Run ' ' 6))
    (Para @(Run 'Worth a look' 13 $C.Ink -Head))
    (Para @(Run 'The newer artists on B1 are those who arrived on these labels since 2023 and are already on two or more. The most wanted records on B2 are each label''s records with the most collector demand, with how many people want each copy that exists.' 9 $C.Ink))
    (Para @(Run ' ' 6))
    (Para @(Run 'Music On, Marco Carola''s party, has no record label on Discogs, so it is not one of the 17.' 9 $C.Muted))
)
$v += New-TextBox "${p}_method" @(796, 136, 460, 540) $method -Panel
$pages += @{ Name = 'p6_runout'; DisplayName = 'B3 Findings and method'; Visuals = $v }

Write-Report $rpt $pages 'p0_sleeve'
"wrote $($pages.Count) pages"
