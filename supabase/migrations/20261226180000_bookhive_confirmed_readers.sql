begin;

create schema if not exists private;

create or replace function private.is_confirmed(reader uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.users
    where id = reader and email_confirmed_at is not null);
$$;

revoke all on function private.is_confirmed(uuid) from public, anon;
grant execute on function private.is_confirmed(uuid)
  to authenticated, service_role;

create or replace view public.public_profiles as
select
  p.id, p.username, p.full_name, p.city, p.bio, p.avatar_url,
  p.favorite_genres, p.created_at,
  (select count(*) from public.library_entries e
     where e.user_id = p.id and e.status = 'completed')::integer as books_read,
  (select count(*) from public.marketplace_listings l
     where l.seller_id = p.id and l.status = 'sold')::integer as books_sold,
  coalesce(s.average, 0)::float8 as seller_rating,
  coalesce(s.total, 0)::integer as seller_review_count,
  x.response_rate,
  x.reply_minutes
from public.profiles p
left join lateral (
  select round(avg(rating), 1) as average, count(*) as total
  from public.seller_reviews where seller_id = p.id
) s on true
left join lateral (
  select
    round(100.0 * count(*) filter (where status in ('accepted', 'declined'))
      / nullif(count(*), 0))::integer as response_rate,
    round(extract(epoch from avg(responded_at - created_at)
      filter (where status in ('accepted', 'declined'))) / 60)::integer
      as reply_minutes
  from public.exchange_proposals
  where owner_id = p.id and status <> 'cancelled'
) x on true
where private.is_confirmed(p.id);

revoke all on public.public_profiles from anon, authenticated;
grant select on public.public_profiles to authenticated;

commit;
