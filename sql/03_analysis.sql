-- the queries behind the findings, run with scripts/run_analysis.py. each '@name' block is one question

-- @name: sound_shift
-- how the specific house styles split in 2010 against 2025 (plain 'House' left out, see 01_schema.sql)
select style,
       round(100 * max(share_of_substyles) filter (where year = 2010), 1) as pct_2010,
       round(100 * max(share_of_substyles) filter (where year = 2025), 1) as pct_2025
from style_year
where format = 'All' and style <> 'House'
group by style
order by pct_2025 desc;

-- @name: deep_overtakes_tech
-- the first year deep house outweighed tech house
select min(d.year) as first_year
from style_year d
join style_year t on t.year = d.year and t.format = d.format and t.style = 'Tech House'
where d.style = 'Deep House' and d.format = 'All' and d.releases > t.releases;

-- @name: scene_accents
-- each country's most over-represented sound in 2020-26, against the twelve countries overall
select country, style, round(style_index, 2) as times_overall, round(100 * share, 1) as pct_of_country
from style_country
where era = '2020-26' and releases >= 200
qualify row_number() over (partition by country order by style_index desc) = 1
order by times_overall desc;

-- @name: vinyl_by_year
select year,
       count(*) as records,
       round(100 * avg(is_reissue::int), 1) as pct_reissues,
       round(100 * avg(is_white_label::int), 1) as pct_white_label
from vinyl
group by year
order by year;

-- @name: top_vinyl_labels_2020s
select label, records, wants, country
from vinyl_labels
where era = '2020-26' and era_rank <= 12
order by era_rank;

-- @name: brand_release_habits
-- share of each brand's records since 2010 with a vinyl pressing, and how wanted those pressings are
select brand,
       count(*) as records,
       round(100 * avg(on_vinyl::int), 0) as pct_vinyl,
       round(avg(want) filter (where on_vinyl), 0) as wants_per_vinyl_record
from brand_titles
where year between 2010 and 2026
group by brand
order by pct_vinyl desc;

-- @name: launchpads
select brand, debuts, went_on, round(100.0 * went_on / nullif(debuts, 0), 1) as pct_went_on
from brand_launchpad
order by went_on desc;

-- @name: most_travelled
select artist, brands, titles, route
from artist_reach
where brands >= 5
order by brands desc, titles desc;

-- @name: closest_brands
select brand_a, brand_b, shared_artists
from brand_links
order by shared_artists desc
limit 10;

-- @name: ones_to_watch
-- artists whose first record on these labels came out in 2023 or later and who are already on two or more
select artist, brands, titles, first_year, route
from artist_reach
where first_year >= 2023 and brands >= 2
order by brands desc, titles desc;

-- @name: most_wanted_on_wax
-- each label's records with the most Discogs wants, and wants per copy owned. many wants per copy can mean a repress
-- is overdue
select brand, artist_credit, title, year, have, want, round(want * 1.0 / nullif(have, 0), 1) as wants_per_copy
from brand_titles
where on_vinyl and want >= 50 and year between 2010 and 2026
qualify row_number() over (partition by brand order by want desc) <= 3
order by brand, want desc;
