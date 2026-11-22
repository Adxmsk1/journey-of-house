-- views on top of the raw discogs tables.
-- a "release" is one version of a record (the 12", the download, a repress). a "title" is the record itself:
-- every version shares a discogs master id, so titles are counted on the master (or the release when there's none)

create or replace macro clean_name(a) as
    -- discogs adds ' (2)' to tell same-named artists/labels apart, and '*' for an artist credited under another name
    nullif(trim(regexp_replace(regexp_replace(a, '\s*\(\d+\)', '', 'g'), '\*', '', 'g')), '');

create or replace macro is_vinyl_text(f) as
    f ilike '%vinyl%' or regexp_matches(coalesce(f, ''), '\d+"') or regexp_matches(coalesce(f, ''), '(^|[ ,x])LP($|[ ,])');

-- ---------- the brands' catalogues ----------

create or replace view brand_releases as
select
    brand,
    release_id,
    any_value(nullif(master_id, 0)) as master_id,
    any_value(nullif(year, 0)) as year,
    any_value(artist) as artist_credit,
    any_value(title) as title,
    any_value(catno) as catno,
    any_value(country) as country,
    any_value(styles) as styles,
    bool_or(is_vinyl_text(format_text) or coalesce(formats, '') ilike '%vinyl%') as is_vinyl,
    bool_or(format_text ilike '%file%' or coalesce(formats, '') ilike '%file%') as is_digital,
    bool_or(coalesce(formats, '') ilike '%reissue%' or coalesce(formats, '') ilike '%repress%'
            or format_text ilike '%reissue%' or format_text ilike '%repress%') as is_reissue,
    max(have) as have,
    max(want) as want,
    any_value(styles) is not null as has_details
from label_releases
group by brand, release_id;

-- one row per record per brand: did it come out on vinyl, digitally, both
create or replace view brand_titles as
select
    brand,
    coalesce(master_id, -release_id) as title_key,
    min(year) as year,
    any_value(artist_credit) as artist_credit,
    any_value(title) as title,
    bool_or(is_vinyl) as on_vinyl,
    bool_or(is_digital) as on_digital,
    bool_and(is_reissue) as only_reissues,
    string_agg(distinct styles, '|') as styles,
    sum(coalesce(have, 0)) as have,
    sum(coalesce(want, 0)) as want,
    count(*) as versions
from brand_releases
group by brand, coalesce(master_id, -release_id);

-- ---------- every vinyl record in the core house styles ----------

create or replace view vinyl as
select
    release_id,
    nullif(master_id, 0) as master_id,
    year,
    title,
    clean_name(split_part(title, ' - ', 1)) as artist_credit,
    country,
    clean_name(label) as label,
    styles,
    formats,
    coalesce(have, 0) as have,
    coalesce(want, 0) as want,
    coalesce(formats ilike '%reissue%' or formats ilike '%repress%' or formats ilike '%remastered%', false) as is_reissue,
    coalesce(clean_name(label) = 'Not On Label' or formats ilike '%white label%', false) as is_white_label,
    coalesce(formats ilike '%LP%' or formats ilike '%album%', false) as is_album
from vinyl_releases
where year between 2010 and 2026;

-- who presses the most house vinyl, era by era. 'Not On Label' (white labels, bootlegs, unofficial edits) is kept out
-- of the label ranking and counted separately on the vinyl page
create or replace view vinyl_labels as
with v as (
    select label, case when year <= 2014 then '2010-14' when year <= 2019 then '2015-19' else '2020-26' end as era,
           country, want
    from vinyl
    where label is not null and label <> 'Not On Label'
)
select
    label, era,
    count(*) as records,
    sum(want) as wants,
    mode(country) as country,
    rank() over (partition by era order by count(*) desc, label) as era_rank
from v
group by label, era;

-- ---------- style counts ----------

-- share of each style among all the house styles' tags that year (a record tagged twice counts in both).
-- about half of house records carry only the plain 'House' tag, so share_of_substyles leaves it out and shows how the
-- specific sounds were split. 'Afro / Cosmic' is dropped: discogs search can't match the slash, and it has no afro
-- house style at all (that sound is tagged deep or tribal house)
create or replace view style_year as
with c as (
    select style, year, format, releases from style_counts where kind = 'style_year' and style <> 'Afro / Cosmic'
)
select
    style, year, format, releases,
    releases / sum(releases) over (partition by year, format) as share_of_year,
    case when style <> 'House'
         then releases / sum(case when style <> 'House' then releases end) over (partition by year, format) end
        as share_of_substyles
from c;

-- how much of each style was pressed to vinyl, year by year
create or replace view style_vinyl_rate as
select a.style, a.year, a.releases as all_releases, v.releases as vinyl_releases,
       v.releases / nullif(a.releases, 0) as vinyl_rate
from style_year a
join style_year v on v.style = a.style and v.year = a.year and v.format = 'Vinyl'
where a.format = 'All';

-- where each sound lives. share = the style's slice of that country's house; index = that slice vs the slice
-- across all twelve countries (2.0 = twice as common there as across the twelve)
create or replace view style_country as
with c as (
    select style, country, era, releases from style_counts where kind = 'style_country'
), shares as (
    select *, releases / nullif(sum(releases) over (partition by country, era), 0) as share
    from c
), overall as (
    select style, era, sum(releases) / sum(sum(releases)) over (partition by era) as overall_share
    from c group by style, era
)
select s.style, s.country, s.era, s.releases, s.share, o.overall_share,
       s.share / nullif(o.overall_share, 0) as style_index
from shares s
join overall o using (style, era);
