# the brands, styles and countries the project looks at. discogs label ids checked by hand against each label's page

YEARS = range(2010, 2027)  # 2026 is the year so far

# brand -> (home, scene, discogs label ids). a brand can be several discogs labels (sub-labels, renamed entities)
BRANDS = {
    "Defected":           ("London", "UK house",         [98]),
    "Glitterbox":         ("London", "UK house",         [954868, 1212661]),
    "Toolroom":           ("Kent", "UK house",           [17675, 20239]),
    "Crosstown Rebels":   ("London", "UK house",         [13612]),
    "Knee Deep In Sound": ("Yorkshire", "UK house",      [686467]),
    "neXup":              ("London", "UK new wave",      [3493402]),
    "Solid Grooves":      ("London / Ibiza", "Ibiza",    [1036779, 1633484]),
    "Hot Creations":      ("London / Ibiza", "Ibiza",    [192936]),
    "CircoLoco":          ("Ibiza", "Ibiza",             [2253913, 1802890]),
    "elrow Music":        ("Barcelona", "Ibiza",         [1005257]),
    "PIV":                ("Amsterdam", "Europe",        [905389]),
    "Keinemusik":         ("Berlin", "Europe",           [150816]),
    "Innervisions":       ("Berlin", "Europe",           [50166]),
    "MoBlack":            ("Italy", "Europe",            [1110297]),
    "Cuttin' Headz":      ("New York", "US",             [772712]),
    "Dirtybird":          ("San Francisco", "US",        [34708]),
    "Repopulate Mars":    ("Los Angeles", "US",          [1000889]),
}

# short codes for column headers, like catalogue-number prefixes
CODES = {"Defected": "DFT", "Glitterbox": "GBX", "Toolroom": "TLR", "Crosstown Rebels": "CRR", "Knee Deep In Sound": "KDS",
         "neXup": "NXP", "Solid Grooves": "SGR", "Hot Creations": "HOT", "CircoLoco": "CLC", "elrow Music": "ELR",
         "PIV": "PIV", "Keinemusik": "KMK", "Innervisions": "INV", "MoBlack": "MBK", "Cuttin' Headz": "CTH",
         "Dirtybird": "DRB", "Repopulate Mars": "RPM"}

# discogs styles that make up house for this project. "Latin" and "African" only count alongside a house style
HOUSE_STYLES = ["House", "Deep House", "Tech House", "Minimal", "Progressive House", "Tribal House",
                "Garage House", "Acid House", "Afro / Cosmic", "Nu-Disco", "Electro House", "UK Garage"]

# vinyl is pulled record by record for the core house styles (the rest are tiny on vinyl or not really house)
VINYL_STYLES = ["House", "Deep House", "Tech House", "Minimal"]

# styles counted by country, for where each sound lives
REGION_STYLES = ["House", "Deep House", "Tech House", "Minimal", "Progressive House", "Tribal House",
                 "Nu-Disco", "Electro House", "UK Garage", "Garage House"]
COUNTRIES = ["UK", "Germany", "Netherlands", "Spain", "Italy", "France", "Romania", "US", "Brazil",
             "Mexico", "Colombia", "South Africa"]
ERAS = {"2010-14": "2010-2014", "2015-19": "2015-2019", "2020-26": "2020-2026"}
