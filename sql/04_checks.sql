-- @check: every_brand_loaded
select b.brand
from brands b
anti join (select distinct brand from label_releases) l using (brand);

-- @check: label_release_listed_once
select label_id, release_id, count(*) as n
from label_releases
group by all
having count(*) > 1;

-- @check: brand_styles_mostly_matched
select brand, round(avg(has_details::int), 3) as matched
from brand_releases
group by brand
having avg(has_details::int) < 0.75;

-- @check: brand_years_plausible
select brand, title_key, year
from brand_titles
where year is not null and year not between 1985 and 2026;

-- @check: artist_names_clean
select distinct artist
from title_artists
where regexp_matches(artist, '^(?:&|x|X|Feat\.?|feat\.?|Ft\.?|ft\.?|Vs\.?|vs\.?|Pres\.|[Pp]resents?|/|,)\s')
   or regexp_matches(artist, '\s[&/]$|,$');

-- @check: artist_names_unique_ignoring_case
select lower(artist) as artist, count(distinct artist) as spellings
from title_artists
group by lower(artist)
having count(distinct artist) > 1;

-- @check: vinyl_listed_once
select release_id, count(*) as n
from vinyl
group by release_id
having count(*) > 1;

-- @check: vinyl_every_year_loaded
select y.year, coalesce(v.n, 0) as records
from range(2010, 2027) as y(year)
left join (select year, count(*) as n from vinyl group by year) v using (year)
where coalesce(v.n, 0) < 1000;

-- @check: vinyl_counts_not_negative
select release_id, have, want
from vinyl
where have < 0 or want < 0;

-- @check: style_counts_complete
select 'style_year' as kind, count(*) as rows_loaded
from style_counts where kind = 'style_year'
having count(*) <> 12 * 17 * 2
union all
select 'style_country', count(*)
from style_counts where kind = 'style_country'
having count(*) <> 10 * 12 * 3;

-- @check: vinyl_never_more_than_all
select style, year, all_releases, vinyl_releases
from style_vinyl_rate
where vinyl_releases > all_releases;

-- @check: country_shares_add_up
select country, era, round(sum(share), 6) as total
from style_country
group by country, era
having abs(sum(share) - 1) > 0.000001;
