# sql/01_schema.sql, 02_artists.sql and 04_checks.sql against a few hand-made rows in an in-memory duckdb

from pathlib import Path

import duckdb
import pytest

import check_data


@pytest.fixture
def con():
    con = duckdb.connect()
    # one record on two labels' worth of versions: a 12" and a download sharing master 500
    con.execute("""
        create table label_releases as select * from (values
            (1, 98, 'DFTD001', 'Walker & Royce', 'Rub It', 2018, '12"', 'Defected', 'Defected', 500, 'UK', 'Electronic', 'House|Tech House', 'Vinyl|12"', 40, 25),
            (2, 98, 'DFTD001D', 'Walker & Royce', 'Rub It', 2018, 'File, MP3', 'Defected', 'Defected', 500, 'UK', 'Electronic', 'House', 'File|MP3', 2, 0),
            (3, 98, 'DFTD002D', 'Rybo', 'Halo', 2024, 'File, WAV', 'Defected', 'Defected', null, 'UK', 'Electronic', 'Tech House', 'File|WAV', 1, 1),
            (4, 192936, 'HOTC001', 'Rybo', 'Dusk', 2025, '12", EP', 'Hot Creations', 'Hot Creations', null, 'UK', 'Electronic', 'Tech House', 'Vinyl|12"|EP', 10, 30)
        ) t(release_id, label_id, catno, artist, title, year, format_text, brand, label_name, master_id, country, genres, styles, formats, have, want)
    """)
    con.execute("""
        create table vinyl_releases as select * from (values
            (10, null, 2024, 'Rybo - Dusk', 'UK', 'Hot Creations', 'Hot Creations', 'HOTC001', 'Electronic', 'Tech House', 'Vinyl|12"', 10, 30),
            (11, null, 2024, 'Unknown - Edit', 'UK', 'Not On Label', 'Not On Label', 'none', 'Electronic', 'House', 'Vinyl|12"|White Label|Unofficial Release', 5, 50)
        ) t(release_id, master_id, year, title, country, label, labels, catno, genres, styles, formats, have, want)
    """)
    con.execute("""
        create table style_counts as select * from (values
            ('style_country', 'Minimal', null, 'Romania', '2020-26', 'All', 60),
            ('style_country', 'House',   null, 'Romania', '2020-26', 'All', 40),
            ('style_country', 'Minimal', null, 'UK',      '2020-26', 'All', 10),
            ('style_country', 'House',   null, 'UK',      '2020-26', 'All', 90)
        ) t(kind, style, year, country, era, format, releases)
    """)
    con.execute("create table brands as select 'Defected' as brand union all select 'Hot Creations'")
    con.execute(Path("sql/01_schema.sql").read_text(encoding="utf-8"))
    con.execute("""
        create table title_artists as select * from (values
            ('Defected', 500, 2018, 'Walker & Royce'), ('Defected', -3, 2024, 'Rybo'), ('Hot Creations', -4, 2025, 'Rybo')
        ) t(brand, title_key, year, artist)
    """)
    con.execute(Path("sql/02_artists.sql").read_text(encoding="utf-8"))
    yield con
    con.close()


def test_clean_name_and_vinyl_text(con):
    assert con.execute("select clean_name('Josh Butler (3)'), clean_name('Shapeshifters*')").fetchone() == ("Josh Butler", "Shapeshifters")
    got = con.execute("select is_vinyl_text('2x12\", Album'), is_vinyl_text('LP, Comp'), is_vinyl_text('File, MP3')").fetchone()
    assert got == (True, True, False)


def test_versions_of_one_record_count_as_one_title(con):
    rows = con.execute("select title_key, on_vinyl, on_digital, versions from brand_titles where brand = 'Defected' order by title_key desc").fetchall()
    assert rows[0] == (500, True, True, 2)   # the 12" and the download are one title
    assert rows[1][1:] == (False, True, 1)


def test_white_labels_are_flagged(con):
    flags = dict(con.execute("select release_id, is_white_label from vinyl").fetchall())
    assert flags == {10: False, 11: True}


def test_style_index_compares_against_all_countries(con):
    # minimal is 70 of 200 releases overall (35%); in romania it's 60% -> index 60/35
    idx = con.execute("select style_index from style_country where style = 'Minimal' and country = 'Romania'").fetchone()[0]
    assert idx == pytest.approx(0.60 / 0.35)


def test_artist_moves_follow_first_appearances(con):
    assert con.execute("select from_brand, to_brand from artist_moves").fetchall() == [("Defected", "Hot Creations")]
    assert con.execute("select shared_artists from brand_links").fetchone()[0] == 1


def test_checks_file_parses():
    checks = check_data.load_checks()
    assert len(checks) >= 10
    assert "vinyl_listed_once" in checks


def test_duplicate_check_catches_a_duplicate(con):
    con.execute("insert into vinyl_releases select * from vinyl_releases where release_id = 10")
    assert len(con.execute(check_data.load_checks()["vinyl_listed_once"]).fetchall()) == 1
