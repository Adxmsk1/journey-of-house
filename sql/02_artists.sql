-- artists across the brands. title_artists (one row per artist per record) is built in python by build_db.py,
-- because splitting credits like 'Walker & Royce, Rybo' needs a list of known acts first

-- artist x brand: when each artist first and last released on each brand, and how often
create or replace view artist_brand as
select
    artist,
    brand,
    min(year) as first_year,
    max(year) as last_year,
    count(distinct title_key) as titles
from title_artists
where year is not null
group by artist, brand;

-- how many brands each artist has released on
create or replace view artist_reach as
select
    artist,
    count(*) as brands,
    sum(titles) as titles,
    min(first_year) as first_year,
    string_agg(brand, ' > ' order by first_year, brand) as route
from artist_brand
group by artist;

-- pairs of brands and the artists they share. each pair once, alphabetically
create or replace view brand_links as
select
    a.brand as brand_a,
    b.brand as brand_b,
    count(*) as shared_artists
from artist_brand a
join artist_brand b on a.artist = b.artist and a.brand < b.brand
group by a.brand, b.brand;

-- where artists went next: for each artist, every move from one brand to the next brand they first appeared on
create or replace view artist_moves as
with ordered as (
    select artist, brand, first_year,
           row_number() over (partition by artist order by first_year, brand) as step
    from artist_brand
)
select
    f.artist,
    f.brand as from_brand,
    t.brand as to_brand,
    f.first_year as from_year,
    t.first_year as to_year
from ordered f
join ordered t on t.artist = f.artist and t.step = f.step + 1;

-- launchpads: artists whose first record on any of the 17 brands came out on this one, and how many of them later
-- turned up on another of the brands
create or replace view brand_launchpad as
with firsts as (
    select artist, brand,
           row_number() over (partition by artist order by first_year, brand) as step,
           count(*) over (partition by artist) as brands
    from artist_brand
)
select
    brand,
    count(*) filter (where step = 1) as debuts,
    count(*) filter (where step = 1 and brands > 1) as went_on
from firsts
group by brand;
