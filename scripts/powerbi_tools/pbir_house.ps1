# extra pbir helpers for this report, on top of pbir.ps1: page artwork, tracklist navigation buttons,
# tile slicers, a heatmap matrix and series colours by value

# full-bleed artwork as the bottom layer of a page
function New-PageArt($Prefix, $ReportDir, $Png) {
    $item = Split-Path $Png -Leaf
    Add-ReportImage $ReportDir $Png $item
    New-Image "${Prefix}_art" @(0, 0, 1280, 720) $item 'Fill'
}

# a button that jumps to another page - used for the tracklist on the sleeve and the 'back to the sleeve' link
function New-NavButton {
    param($Name, [int[]]$Pos, $Text, $TargetPage, $FontSize = 14, $Color = $C.Ink, $FontFamily = $Style.HeadFont, $HoverColor = $C.Accent, $Align = 'left')
    $default = @{ id = 'default' }
    $hover = @{ id = 'hover' }
    # show flags go in their own entry with no state selector; looks go on the default/hover states
    $v = New-Visual -Name $Name -Type 'actionButton' -Pos $Pos -NoBackground -NoPadding `
        -Objects @{
            icon    = @(@{ properties = @{ show = (L $false) } })
            text    = @(
                @{ properties = @{ show = (L $true) } }
                (PropsSel @{ text = (L $Text); fontColor = (Solid $Color); fontSize = (L ([double]$FontSize)); fontFamily = (L $FontFamily); horizontalAlignment = (L $Align); leftMargin = (L 0D) } $default)
                (PropsSel @{ fontColor = (Solid $HoverColor) } $hover)
            )
            fill    = @(@{ properties = @{ show = (L $false) } })
            outline = @(@{ properties = @{ show = (L $false) } })
        }
    $v.visual.visualContainerObjects.visualLink = Props @{ show = (L $true); type = (L 'PageNavigation'); navigationSection = (L $TargetPage) }
    $v
}

# slicer drawn as a row (or grid) of tiles instead of a dropdown
function New-TileSlicer {
    param($Name, [int[]]$Pos, $Table, $Column, $Selected, [switch]$Single, [switch]$Vertical, $FontSize = 10)
    $objects = @{
        data      = (Props @{ mode = (L 'Basic') })
        general   = (Props @{ orientation = (L $(if ($Vertical) { 0D } else { 1D })) })
        header    = (Props @{ show = (L $false) })
        items     = (Props @{ fontColor = (Solid $C.Ink); textSize = (L ([double]$FontSize)); fontFamily = (L $Style.HeadFont); background = (Solid $C.White); outlineColor = (Solid $C.Ink); outlineStyle = (L 0D) })
        selection = (Props @{ strictSingleSelect = (L ([bool]$Single)); selectAllCheckboxEnabled = (L $false) })
    }
    if ($Selected) {
        $f = FilterIn 'sel' $Table $Column $Selected
        $objects.general = (Props @{ orientation = (L $(if ($Vertical) { 0D } else { 1D })); filter = @{ filter = $f.filter } })
    }
    New-Visual -Name $Name -Type 'slicer' -Pos $Pos -NoBackground -Query @{ Values = (Role (Proj (Col $Table $Column))) } -Objects $objects `
        -Container @{ padding = (Props @{ top = (L 0D); bottom = (L 0D); left = (L 0D); right = (L 0D) }) }
}

# matrix with each cell's background coloured by a measure that returns a hex code
function New-HeatMatrix {
    param($Name, [int[]]$Pos, $RowTable, $RowCol, $ColTable, $ColCol, $ValTable, $ValMeasure, $ColourMeasure, $FontColourMeasure, $Title, $RowPadding = 4)
    $values = @{ fontSize = (L 9D); fontColor = (Solid $C.Ink); backColorPrimary = (Solid $C.White); backColorSecondary = (Solid $C.White) }
    $cell = @{ backColor = (MeasFill $ValTable $ColourMeasure) }
    if ($FontColourMeasure) { $cell.fontColor = (MeasFill $ValTable $FontColourMeasure) }
    New-Visual -Name $Name -Type 'pivotTable' -Pos $Pos `
        -Query @{
            Rows    = (Role (Proj (Col $RowTable $RowCol) ' '))
            Columns = (Role (Proj (Col $ColTable $ColCol) ' '))
            Values  = (Role (Proj (Meas $ValTable $ValMeasure) ' '))
        } `
        -Objects @{
            values        = @(@{ properties = $values }, (PropsSel $cell @{ data = @(@{ dataViewWildcard = @{ matchingOption = 1 } }); metadata = "$ValTable.$ValMeasure" }))
            columnHeaders = (Props @{ fontColor = (Solid $C.Muted); fontSize = (L 8D); backColor = (Solid $C.White); wordWrap = (L $true); alignment = (L 'Center') })
            rowHeaders    = (Props @{ fontColor = (Solid $C.Ink); fontSize = (L 9D); backColor = (Solid $C.White) })
            grid          = (Props @{ gridVertical = (L $true); gridVerticalColor = (Solid $C.White); gridVerticalWeight = (L 2D); gridHorizontal = (L $true); gridHorizontalColor = (Solid $C.White); gridHorizontalWeight = (L 2D); outlineColor = (Solid $C.White); rowPadding = (L ([double]$RowPadding)) })
            subTotals     = (Props @{ rowSubtotals = (L $false); columnSubtotals = (L $false) })
        } `
        -Container @{ title = (Title $Title) }
}

# series colours keyed on a column's values, e.g. style -> colour
function Series-Colours($Table, $Column, [System.Collections.IDictionary]$Map) {
    @($Map.Keys | ForEach-Object { PropsSel @{ fill = (Solid $Map[$_]) } (ValueSel $Table $Column $_) })
}

# panel title in the heading font
function Panel-Title($text) {
    Props @{ show = (L $true); text = (L $text); fontColor = (Solid $C.Ink); fontSize = (L 12D); bold = (L $false); fontFamily = (L $Style.HeadFont) }
}

# the six track codes along the top of every page, current one in stamp blue
function Track-Nav($Prefix, [object[]]$Tracks, $Current) {
    $out = @()
    for ($i = 0; $i -lt $Tracks.Count; $i++) {
        $t = $Tracks[$i]
        $colour = if ($t[2] -eq $Current) { $C.Accent } else { $C.Muted }
        $out += New-NavButton "${Prefix}_nav$i" @((1000 + $i * 43), 26, 40, 30) $t[0] $t[2] 15 $colour -Align 'center'
    }
    $out
}

# standfirst under the title, source line and the way back to the sleeve along the bottom
function Page-Frame($Prefix, $Standfirst, $Source) {
    @(
        (New-TextBox "${Prefix}_stand" @(96, 86, 880, 44) @(Para @(Run $Standfirst 11 $C.Ink)))
        (New-TextBox "${Prefix}_source" @(96, 688, 900, 22) @(Para @(Run $Source 8 $C.Muted)))
        (New-NavButton "${Prefix}_home" @(1100, 684, 156, 26) 'Back to the sleeve' 'p0_sleeve' 11 $C.Ink -Align 'right')
    )
}
