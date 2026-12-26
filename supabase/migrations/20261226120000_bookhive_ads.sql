begin;

create table if not exists public.ads (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  title text not null
    check (char_length(title) <= 60 and trim(title) <> ''),
  body text not null
    check (char_length(body) <= 140 and trim(body) <> ''),
  image_path text,
  opens text not null check (opens in ('listing', 'store')),
  listing_id uuid references public.marketplace_listings (id) on delete set null,
  is_paused boolean not null default false,
  is_blocked boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (opens = 'listing' or (listing_id is null and image_path is not null))
);
create index if not exists ads_owner_idx on public.ads (owner_id);
create index if not exists ads_listing_idx on public.ads (listing_id);

create table if not exists public.ad_reports (
  ad_id uuid not null references public.ads (id) on delete cascade,
  reporter_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  reason text not null default '' check (char_length(reason) <= 200),
  created_at timestamptz not null default now(),
  primary key (ad_id, reporter_id)
);
create index if not exists ad_reports_reporter_idx
  on public.ad_reports (reporter_id);

create or replace function public.check_ad()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  reader uuid := auth.uid();
  is_starting boolean := not new.is_paused;
  is_edited boolean := true;
  is_new_listing boolean := true;
begin
  if tg_op = 'UPDATE' then
    new.updated_at := now();
    is_starting := not new.is_paused and (old.is_paused
      or (old.opens = 'listing' and old.listing_id is null));
    is_new_listing := new.listing_id is distinct from old.listing_id;
    is_edited := is_new_listing
      or (new.title, new.body, new.image_path, new.opens)
        is distinct from (old.title, old.body, old.image_path, old.opens);
  end if;
  if current_user <> 'authenticated' or not (is_starting or is_edited) then
    return new;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('ads ' || reader, 0));

  if not exists (
    select 1 from package_orders
    where user_id = reader and package = 'advertising' and status = 'active'
      and now() >= starts_at and now() < ends_at
  ) then
    raise exception 'You need an active Advertising package.';
  end if;

  if new.opens = 'listing' and not exists (
    select 1 from marketplace_listings
    where id = new.listing_id and seller_id = reader
      and (status::text = 'active' or not (is_starting or is_new_listing))
  ) then
    raise exception 'Choose one of your active listings for this ad.';
  end if;

  if new.image_path is not null
    and new.image_path !~ ('^' || reader || '/[A-Za-z0-9._-]+$') then
    raise exception 'Choose one of your own photos for this ad.';
  end if;

  if is_starting and (
    select count(*) from ads
    where owner_id = reader and id <> new.id
      and not is_paused and not is_blocked
      and (opens = 'store' or listing_id is not null)
  ) >= 3 then
    raise exception 'You already have 3 live ads.';
  end if;
  return new;
end;
$$;

create or replace trigger check_ad
  before insert or update on public.ads
  for each row execute function public.check_ad();

create or replace function public.package_until(reader uuid, wanted text[])
returns timestamptz
language sql
stable
security definer
set search_path = public
as $$
  select max(ends_at) from package_orders
  where user_id = reader and package = any (wanted) and status = 'active'
  having bool_or(now() >= starts_at and now() < ends_at);
$$;

create or replace function public.ad_status(ad public.ads)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select case
    when ad.is_blocked then 'blocked'
    when package_until(ad.owner_id, '{advertising}') is null then 'ended'
    when ad.opens = 'listing' and not exists (
      select 1 from marketplace_listings l
      join books b on b.id = l.book_id
      where l.id = ad.listing_id and l.seller_id = ad.owner_id
        and l.status::text = 'active' and b.moderation_status = 'approved'
    ) then 'unavailable'
    when ad.is_paused then 'paused'
    else 'live'
  end;
$$;

create or replace function public.ad_details(ad public.ads)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'id', ad.id,
    'owner_id', ad.owner_id,
    'title', ad.title,
    'body', ad.body,
    'image_path', ad.image_path,
    'opens', ad.opens,
    'listing_id', ad.listing_id,
    'until', package_until(ad.owner_id, '{advertising}'),
    'photo_url', l.photo_url,
    'cover_url', b.cover_url,
    'book_title', b.title,
    'book_author', b.author,
    'cover_start_color', b.cover_start_color,
    'cover_end_color', b.cover_end_color,
    'cover_text_color', b.cover_text_color
  )
  from (select 1) one
  left join marketplace_listings l on l.id = ad.listing_id
  left join books b on b.id = l.book_id;
$$;

create or replace function public.get_ads()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  reader uuid := auth.uid();
begin
  if reader is null
    or package_until(reader, '{basic}') is not null
    or package_until(reader, '{plus}') is not null then
    return null;
  end if;
  return (
    select coalesce(jsonb_agg(ad_details(chosen.ad)
             order by chosen.turn, chosen.draw), '[]')
    from (
      select a as ad, random() as draw,
             row_number() over (partition by a.owner_id order by random()) as turn
      from ads a
      where a.owner_id <> reader
        and ad_status(a) = 'live'
        and not exists (
          select 1 from ad_reports r
          where r.ad_id = a.id and r.reporter_id = reader
        )
      order by turn, draw
      limit 60
    ) chosen
    where chosen.turn <= 3
  );
end;
$$;

create or replace function public.my_ads()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(
    ad_details(a) || jsonb_build_object(
      'status', ad_status(a), 'is_paused', a.is_paused)
    order by a.created_at desc), '[]')
  from ads a
  where a.owner_id = auth.uid();
$$;

create or replace function public.block_ad(ad uuid, blocked boolean default true)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  owner uuid;
  is_full boolean;
begin
  select owner_id into owner from ads where id = ad for update;
  if owner is null then
    raise exception 'No ad with this id.';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('ads ' || owner, 0));
  select count(*) >= 3 into is_full from ads
    where owner_id = owner and id <> ad
      and not is_paused and not is_blocked
      and (opens = 'store' or listing_id is not null);
  update ads
    set is_blocked = blocked,
        is_paused = is_paused or (not blocked and is_full)
    where id = ad;
  return case when blocked then 'The ad is blocked.'
    when is_full then 'The ad is unblocked, but paused: this reader has 3 live ads.'
    else 'The ad is unblocked.' end;
end;
$$;

alter table public.ads enable row level security;
alter table public.ad_reports enable row level security;

do $$
declare
  rule record;
begin
  for rule in
    select * from (values
      ('ads', 'read_own', 'for select to authenticated using (owner_id = (select auth.uid()))'),
      ('ads', 'insert_own', 'for insert to authenticated with check (owner_id = (select auth.uid()))'),
      ('ads', 'update_own', 'for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()))'),
      ('ads', 'delete_own', 'for delete to authenticated using (owner_id = (select auth.uid()))'),
      ('ad_reports', 'read_own', 'for select to authenticated using (reporter_id = (select auth.uid()))'),
      ('ad_reports', 'insert_own', 'for insert to authenticated with check (reporter_id = (select auth.uid()))')
    ) rules (tbl, name, body)
    where not exists (
      select 1 from pg_policies p
      where p.schemaname = 'public' and p.tablename = rules.tbl
        and p.policyname = rules.name
    )
  loop
    execute format('create policy %I on public.%I %s', rule.name, rule.tbl, rule.body);
  end loop;
end;
$$;

revoke all on public.ads, public.ad_reports from anon, authenticated;
grant select, delete on public.ads to authenticated;
grant insert (title, body, image_path, opens, listing_id),
  update (title, body, image_path, opens, listing_id, is_paused)
  on public.ads to authenticated;
grant select, insert (ad_id, reason) on public.ad_reports to authenticated;

revoke execute on function
  public.check_ad(), public.package_until(uuid, text[]),
  public.ad_status(public.ads), public.ad_details(public.ads),
  public.block_ad(uuid, boolean)
  from public, anon, authenticated, service_role;
revoke execute on function public.get_ads(), public.my_ads() from public, anon;
grant execute on function public.get_ads(), public.my_ads() to authenticated;

notify pgrst, 'reload schema';

commit;
