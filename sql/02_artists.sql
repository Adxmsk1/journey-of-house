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

create or replace view artist_reach as
select
    artist,
    count(*) as brands,
    sum(titles) as titles,
    min(first_year) as first_year,
    string_agg(brand, ' > ' order by first_year, brand) as route
from artist_brand
group by artist;

create or replace view brand_links as
select
    a.brand as brand_a,
    b.brand as brand_b,
    count(*) as shared_artists
from artist_brand a
join artist_brand b on a.artist = b.artist and a.brand < b.brand
group by a.brand, b.brand;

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
