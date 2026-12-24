-- BookHive triggers, functions, public views and row level security.

begin;

-- An older version of these may have other columns or another return type,
-- which "create or replace" refuses to change. All are created again below.
drop view if exists public.public_profiles, public.marketplace_seller_contacts,
  public.seller_packages, public.public_finished_books;
drop function if exists public.refresh_reading_reminders();
drop function if exists public.respond_to_exchange(uuid, boolean);
drop function if exists public.cancel_exchange(uuid);
drop function if exists public.exchange_contact(uuid);
drop function if exists public.activate_package_order(uuid);

-- ---------------------------------------------------------------------------
-- Profiles are created with the account, also when email confirmation is on.
-- ---------------------------------------------------------------------------

create or replace function public.bookhive_create_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  given_name text := trim(coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  given_phone text := nullif(trim(coalesce(new.raw_user_meta_data ->> 'phone', '')), '');
begin
  insert into profiles (id, full_name, username, phone)
  values (new.id, given_name, make_username(given_name), given_phone)
  on conflict (id) do update set
    full_name = coalesce(nullif(profiles.full_name, ''), excluded.full_name),
    username = case
      when profiles.username ~ '^[a-z0-9_.]{3,30}$' then profiles.username
      else excluded.username
    end,
    phone = coalesce(profiles.phone, excluded.phone);
  return new;
end;
$$;
-- Supabase owns auth.users, so the trigger is added once and never dropped.
do $$
begin
  if not exists (
    select 1 from pg_trigger
    where tgrelid = 'auth.users'::regclass and tgname = 'zz_bookhive_create_profile'
  ) then
    create trigger zz_bookhive_create_profile
      after insert on auth.users
      for each row execute function public.bookhive_create_profile();
  end if;
end;
$$;

-- An older sign-up trigger may copy the full name into username. Correct it
-- before it is stored, or a second reader with that name could not sign up.
create or replace function public.valid_new_username()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.username is null or new.username !~ '^[a-z0-9_.]{3,30}$'
     or exists (select 1 from profiles where lower(username) = new.username) then
    new.username := make_username(coalesce(nullif(new.full_name, ''), new.username));
  end if;
  return new;
end;
$$;
drop trigger if exists valid_new_username on public.profiles;
create trigger valid_new_username
  before insert on public.profiles
  for each row execute function public.valid_new_username();

-- ---------------------------------------------------------------------------
-- Library dates
-- ---------------------------------------------------------------------------

create or replace function public.library_entry_dates()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    new.updated_at := now();
    if new.status in ('currently_reading', 'paused', 'abandoned', 'completed') then
      new.started_at := coalesce(new.started_at, now());
    end if;
    new.completed_at := case
      when new.status = 'completed' then coalesce(new.completed_at, now())
    end;
    return new;
  end if;

  if (new.status, new.current_page, new.custom_total_pages)
     is distinct from (old.status, old.current_page, old.custom_total_pages) then
    new.updated_at := now();
  else
    new.updated_at := old.updated_at;
  end if;

  if new.status = 'want_to_read' then
    new.started_at := null;
  elsif old.status = 'completed' and new.status = 'currently_reading' then
    new.started_at := now();
  else
    new.started_at := coalesce(old.started_at, new.started_at, now());
  end if;

  -- Editing a finished book must not move its finish date.
  new.completed_at := case
    when new.status <> 'completed' then null
    when old.status = 'completed' then coalesce(old.completed_at, now())
    else now()
  end;
  return new;
end;
$$;
drop trigger if exists library_entry_dates on public.library_entries;
create trigger library_entry_dates
  before insert or update on public.library_entries
  for each row execute function public.library_entry_dates();

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
drop trigger if exists reading_notes_touch on public.reading_notes;
create trigger reading_notes_touch before update on public.reading_notes
  for each row execute function public.touch_updated_at();
drop trigger if exists listings_touch on public.marketplace_listings;
create trigger listings_touch before update on public.marketplace_listings
  for each row execute function public.touch_updated_at();

-- A rating given on the book page is also the rating shown on the shelf.
create or replace function public.copy_rating_to_library()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update library_entries set personal_rating = new.rating
    where user_id = new.author_id and book_id = new.book_id
      and personal_rating is distinct from new.rating;
  return new;
end;
$$;
drop trigger if exists copy_rating_to_library on public.book_reviews;
create trigger copy_rating_to_library
  after insert or update of rating on public.book_reviews
  for each row execute function public.copy_rating_to_library();

-- ---------------------------------------------------------------------------
-- Alerts. The app writes the sentence in the reader's language from the type
-- and the bold parts; body_prefix is the English text used for push messages.
-- ---------------------------------------------------------------------------

-- The earlier index covered every alert about a post, so a second comment by
-- the same reader would have been rejected.
drop index if exists public.notifications_post_like_once;
create unique index notifications_post_like_once
  on public.notifications (recipient_id, actor_id, target_post_id, type)
  where target_post_id is not null and type = 'postLiked';

create or replace function public.reader_name(reader uuid)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select nullif(full_name, '') from profiles where id = reader), 'A reader');
$$;
revoke execute on function public.reader_name(uuid) from public, anon, authenticated;

create or replace function public.notify_post_author_on_like()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  post_owner uuid;
begin
  select author_id into post_owner from community_posts where id = new.post_id;
  if post_owner is null or post_owner = new.user_id then
    return new;
  end if;
  delete from notifications
    where recipient_id = post_owner and actor_id = new.user_id
      and target_post_id = new.post_id and type = 'postLiked';
  insert into notifications
    (recipient_id, actor_id, type, actor_name, body_prefix, target_post_id)
  values
    (post_owner, new.user_id, 'postLiked', reader_name(new.user_id),
     ' liked your post.', new.post_id);
  return new;
end;
$$;
drop trigger if exists community_post_like_notification on public.community_post_likes;
create trigger community_post_like_notification
  after insert on public.community_post_likes
  for each row execute function public.notify_post_author_on_like();

create or replace function public.notify_on_post_comment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into notifications
    (recipient_id, actor_id, type, actor_name, body_prefix, target_post_id)
  select p.author_id, new.author_id, 'postCommented',
         reader_name(new.author_id), ' commented on your post.', p.id
  from community_posts p
  where p.id = new.post_id and p.author_id <> new.author_id;
  return new;
end;
$$;
drop trigger if exists post_comment_notification on public.community_comments;
create trigger post_comment_notification
  after insert on public.community_comments
  for each row execute function public.notify_on_post_comment();

create or replace function public.notify_on_review_like()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from notifications n using book_reviews r
    where r.id = new.review_id and n.recipient_id = r.author_id
      and n.actor_id = new.user_id and n.target_book_id = r.book_id
      and n.type = 'reviewLiked';
  insert into notifications
    (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
     target_book_id)
  select r.author_id, new.user_id, 'reviewLiked', reader_name(new.user_id),
         ' liked your review of ', b.title, b.id
  from book_reviews r join books b on b.id = r.book_id
  where r.id = new.review_id and r.author_id <> new.user_id;
  return new;
end;
$$;
drop trigger if exists review_like_notification on public.review_likes;
create trigger review_like_notification
  after insert on public.review_likes
  for each row execute function public.notify_on_review_like();

create or replace function public.notify_on_book_comment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if trim(new.comment) = '' then
    return new;
  end if;
  if tg_op = 'UPDATE' and trim(old.comment) <> '' then
    return new;
  end if;
  insert into notifications
    (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
     target_book_id)
  select r.author_id, new.author_id, 'bookCommented',
         reader_name(new.author_id), ' also reviewed ', b.title, b.id
  from book_reviews r join books b on b.id = r.book_id
  where r.book_id = new.book_id and r.author_id <> new.author_id;
  return new;
end;
$$;
drop trigger if exists book_comment_notification on public.book_reviews;
create trigger book_comment_notification
  after insert or update of comment on public.book_reviews
  for each row execute function public.notify_on_book_comment();

create or replace function public.notify_wishlist_on_sale()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.listing_type <> 'sale' or new.status <> 'active' then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.status = 'active' then
    return new;
  end if;
  insert into notifications
    (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
     target_book_id, target_listing_id)
  select e.user_id, new.seller_id, 'wishlistForSale',
         reader_name(new.seller_id), ' is selling a book you want: ',
         b.title, b.id, new.id
  from library_entries e join books b on b.id = e.book_id
  where e.book_id = new.book_id and e.status = 'want_to_read'
    and e.user_id <> new.seller_id
    and not exists (
      select 1 from notifications n
      where n.recipient_id = e.user_id and n.target_listing_id = new.id
        and n.type = 'wishlistForSale'
    );
  return new;
end;
$$;
drop trigger if exists wishlist_sale_notification on public.marketplace_listings;
create trigger wishlist_sale_notification
  after insert or update of status on public.marketplace_listings
  for each row execute function public.notify_wishlist_on_sale();

-- One alert per listing, with the current number of readers who saved it.
create or replace function public.notify_on_listing_saved()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from notifications
    where target_listing_id = new.listing_id and type = 'listingSaved';
  insert into notifications
    (recipient_id, type, body_prefix, primary_bold, secondary_bold,
     target_listing_id)
  select l.seller_id, 'listingSaved', 'A reader saved your listing ', b.title,
         (select count(*)::text from saved_listings s
            where s.listing_id = l.id and s.user_id <> l.seller_id), l.id
  from marketplace_listings l join books b on b.id = l.book_id
  where l.id = new.listing_id and l.seller_id <> new.user_id;
  return new;
end;
$$;
drop trigger if exists listing_saved_notification on public.saved_listings;
create trigger listing_saved_notification
  after insert on public.saved_listings
  for each row execute function public.notify_on_listing_saved();

create or replace function public.notify_on_seller_review()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into notifications (recipient_id, actor_id, type, actor_name, body_prefix)
  values (new.seller_id, new.reviewer_id, 'sellerReviewed',
          reader_name(new.reviewer_id), ' left a review on your shop.');
  return new;
end;
$$;
drop trigger if exists seller_review_notification on public.seller_reviews;
create trigger seller_review_notification
  after insert on public.seller_reviews
  for each row execute function public.notify_on_seller_review();

-- Called by the app when it opens. At most one reminder per book in 3 days.
create or replace function public.refresh_reading_reminders()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  created integer;
begin
  insert into notifications
    (recipient_id, type, body_prefix, primary_bold, secondary_bold, target_book_id)
  select e.user_id, 'readingReminder', 'Time to pick up ', b.title,
         case when d.finish_by between current_date and current_date + 2
              then to_char(d.finish_by, 'YYYY-MM-DD') end,
         b.id
  from library_entries e
  join books b on b.id = e.book_id
  left join book_deadlines d on d.user_id = e.user_id and d.book_id = e.book_id
  where e.user_id = auth.uid() and e.status = 'currently_reading'
    and (e.updated_at < now() - interval '3 days'
         or d.finish_by between current_date and current_date + 2)
    and not exists (
      select 1 from notifications n
      where n.recipient_id = e.user_id and n.type = 'readingReminder'
        and n.target_book_id = e.book_id
        and n.created_at > now() - interval '3 days'
    );
  get diagnostics created = row_count;
  return created;
end;
$$;

-- ---------------------------------------------------------------------------
-- Exchanges
-- ---------------------------------------------------------------------------

create or replace function public.check_exchange_proposal()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  wanted marketplace_listings;
begin
  select * into wanted from marketplace_listings where id = new.listing_id;
  if wanted.id is null or wanted.listing_type <> 'exchange'
     or wanted.status <> 'active' then
    raise exception 'This book is no longer open to exchange.' using errcode = 'P0001';
  end if;
  if wanted.seller_id = new.proposer_id then
    raise exception 'You cannot propose an exchange on your own listing.' using errcode = 'P0001';
  end if;
  if new.offered_book_id is null then
    raise exception 'Choose a book to offer.' using errcode = 'P0001';
  end if;
  -- The unique index leaves out the offers of older versions.
  if exists (
    select 1 from exchange_proposals
    where listing_id = new.listing_id and proposer_id = new.proposer_id
      and status = 'pending'
  ) then
    raise exception 'You already have an offer waiting on this book.'
      using errcode = 'unique_violation';
  end if;
  if new.offered_listing_id is not null and not exists (
    select 1 from marketplace_listings
    where id = new.offered_listing_id and seller_id = new.proposer_id
      and book_id = new.offered_book_id and status = 'active'
  ) then
    raise exception 'The book you offer is not available any more.' using errcode = 'P0001';
  end if;
  new.owner_id := wanted.seller_id;
  -- Only offers of older versions carry a typed title.
  new.offered_book_title := null;
  new.status := 'pending';
  new.responded_at := null;
  new.created_at := now();
  return new;
end;
$$;
drop trigger if exists check_exchange_proposal on public.exchange_proposals;
create trigger check_exchange_proposal
  before insert on public.exchange_proposals
  for each row execute function public.check_exchange_proposal();

create or replace function public.notify_on_exchange()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  wanted_title text;
  offered_title text;
begin
  select b.title into wanted_title
    from marketplace_listings l join books b on b.id = l.book_id
    where l.id = new.listing_id;
  select coalesce(
    (select title from books where id = new.offered_book_id),
    new.offered_book_title) into offered_title;

  if tg_op = 'INSERT' then
    insert into notifications
      (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
       secondary_bold, target_listing_id, target_proposal_id, proposal_note)
    values
      (new.owner_id, new.proposer_id, 'exchangeProposal',
       reader_name(new.proposer_id), ' proposed an exchange for ',
       offered_title, wanted_title, new.listing_id, new.id, nullif(new.message, ''));
  elsif new.status = 'accepted' and old.status = 'pending' then
    insert into notifications
      (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
       secondary_bold, target_listing_id, target_proposal_id, contact_phone)
    values
      (new.proposer_id, new.owner_id, 'exchangeAccepted',
       reader_name(new.owner_id), ' accepted your exchange offer for ',
       wanted_title, offered_title, new.listing_id, new.id,
       (select phone from profiles where id = new.owner_id));
  elsif new.status = 'declined' and old.status = 'pending' then
    insert into notifications
      (recipient_id, actor_id, type, actor_name, body_prefix, primary_bold,
       secondary_bold, target_listing_id, target_proposal_id)
    values
      (new.proposer_id, new.owner_id, 'exchangeDeclined',
       reader_name(new.owner_id), ' declined your exchange offer for ',
       wanted_title, offered_title, new.listing_id, new.id);
  end if;
  return new;
end;
$$;
-- PROVISIONAL: the live project has its own alert trigger, which would send every
-- exchange alert twice. The code of handle_exchange_proposal_notification() and
-- of the sign-up function handle_new_auth_user() has not been read yet
-- (supabase/checks/preflight.sql shows it). Read both before running this on the
-- live project: they may do more than send an alert or create a profile.
-- Both functions are kept; only this trigger is removed.
drop trigger if exists trg_exchange_proposal_notification on public.exchange_proposals;
drop trigger if exists exchange_notification on public.exchange_proposals;
create trigger exchange_notification
  after insert or update of status on public.exchange_proposals
  for each row execute function public.notify_on_exchange();

create or replace function public.respond_to_exchange(proposal uuid, accept boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  offer exchange_proposals;
begin
  select * into offer from exchange_proposals where id = proposal for update;
  if offer.id is null or offer.owner_id is distinct from auth.uid() then
    raise exception 'Exchange proposal not found.' using errcode = 'P0001';
  end if;
  if offer.status <> 'pending' then
    raise exception 'This proposal was already answered.' using errcode = 'P0001';
  end if;

  if not accept then
    update exchange_proposals
      set status = 'declined', responded_at = now() where id = offer.id;
    return;
  end if;

  perform 1 from marketplace_listings
    where id in (offer.listing_id, offer.offered_listing_id)
    order by id for update;
  if exists (
    select 1 from marketplace_listings
    where id in (offer.listing_id, offer.offered_listing_id)
      and status <> 'active'
  ) then
    raise exception 'One of the books is no longer available.' using errcode = 'P0001';
  end if;

  update exchange_proposals
    set status = 'accepted', responded_at = now() where id = offer.id;
  update marketplace_listings set status = 'reserved'
    where id in (offer.listing_id, offer.offered_listing_id);
  -- Neither copy can be promised twice.
  update exchange_proposals set status = 'declined', responded_at = now()
    where status = 'pending' and id <> offer.id
      and (listing_id in (offer.listing_id, offer.offered_listing_id)
           or offered_listing_id in (offer.listing_id, offer.offered_listing_id));
end;
$$;

create or replace function public.cancel_exchange(proposal uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update exchange_proposals set status = 'cancelled', responded_at = now()
    where id = proposal and proposer_id = auth.uid() and status = 'pending';
  if not found then
    raise exception 'This proposal can no longer be withdrawn.' using errcode = 'P0001';
  end if;
  delete from notifications
    where target_proposal_id = proposal and type = 'exchangeProposal';
end;
$$;

-- Phone numbers are shared only between the two readers of an accepted swap.
create or replace function public.exchange_contact(proposal uuid)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select p.phone
  from exchange_proposals e
  join profiles p on p.id =
    case when e.owner_id = auth.uid() then e.proposer_id else e.owner_id end
  where e.id = proposal and e.status = 'accepted'
    and auth.uid() in (e.owner_id, e.proposer_id);
$$;

-- ---------------------------------------------------------------------------
-- Premium and advertising packages
-- ---------------------------------------------------------------------------

create or replace function public.price_package_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  select total_dzd into new.total_dzd from package_prices
    where package = new.package and months = new.months;
  new.status := 'pending';
  new.created_at := now();
  new.starts_at := null;
  new.ends_at := null;
  return new;
end;
$$;
drop trigger if exists price_package_order on public.package_orders;
create trigger price_package_order
  before insert on public.package_orders
  for each row execute function public.price_package_order();

-- Run by the BookHive team once a payment is received:
--   select public.activate_package_order('<order id>');
create or replace function public.activate_package_order(order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  chosen package_orders;
  begins timestamptz;
begin
  select * into chosen from package_orders
    where id = order_id and status = 'pending' for update;
  if chosen.id is null then
    raise exception 'No pending order with this id.';
  end if;
  select greatest(now(), coalesce(max(ends_at), now())) into begins
    from package_orders
    where user_id = chosen.user_id and package = chosen.package and status = 'active';
  update package_orders
    set status = 'active', starts_at = begins,
        ends_at = begins + make_interval(months => chosen.months)
    where id = order_id;
  insert into notifications (recipient_id, type, body_prefix, primary_bold)
  values (chosen.user_id, 'packageActivated', 'Your package is active: ', chosen.package);
end;
$$;
revoke execute on function public.activate_package_order(uuid)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Public views. They run with the owner's rights on purpose, and expose only
-- the columns listed here.
-- ---------------------------------------------------------------------------

create view public.public_profiles as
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
) x on true;

create view public.marketplace_seller_contacts as
select l.id as listing_id, p.phone
from public.marketplace_listings l
join public.profiles p on p.id = l.seller_id
where l.status = 'active' and l.listing_type = 'sale'
  and nullif(trim(p.phone), '') is not null;

create view public.seller_packages as
select user_id,
       bool_or(package = 'plus') as is_boosted,
       bool_or(package = 'advertising') as is_advertiser
from public.package_orders
where status = 'active' and now() between starts_at and ends_at
  and package in ('plus', 'advertising')
group by user_id;

-- Which finished books another reader has on their public profile.
create view public.public_finished_books as
select user_id, book_id, completed_at
from public.library_entries where status = 'completed';

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------

do $$
declare
  app_tables text[] := array[
    'profiles', 'books', 'book_reviews', 'review_likes', 'library_entries',
    'reading_notes', 'marketplace_listings', 'saved_listings',
    'exchange_proposals', 'seller_reviews', 'community_posts',
    'community_comments', 'community_post_likes', 'hidden_posts',
    'community_post_reports', 'notifications', 'user_fcm_tokens',
    'reading_goals', 'book_deadlines', 'package_prices', 'package_orders'
  ];
  app_table text;
  old_policy record;
begin
  for old_policy in
    select tablename, policyname from pg_policies
    where schemaname = 'public' and tablename = any (app_tables)
  loop
    execute format('drop policy %I on public.%I',
      old_policy.policyname, old_policy.tablename);
  end loop;
  foreach app_table in array app_tables loop
    execute format('alter table public.%I enable row level security', app_table);
    execute format('revoke all on public.%I from anon, authenticated', app_table);
  end loop;
end;
$$;

-- Owner-only tables
create policy own_rows on public.library_entries for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy own_rows on public.reading_notes for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy read_shared_notes on public.reading_notes for select to authenticated
  using (is_shared);
create policy own_rows on public.saved_listings for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy own_rows on public.hidden_posts for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy own_rows on public.reading_goals for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy own_rows on public.book_deadlines for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy own_rows on public.user_fcm_tokens for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy read_own on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy update_own on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy read_own on public.community_post_reports for select to authenticated
  using (reporter_id = (select auth.uid()));
create policy insert_own on public.community_post_reports for insert to authenticated
  with check (reporter_id = (select auth.uid()));

create policy read_own on public.notifications for select to authenticated
  using (recipient_id = (select auth.uid()));
create policy update_own on public.notifications for update to authenticated
  using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));
create policy delete_own on public.notifications for delete to authenticated
  using (recipient_id = (select auth.uid()));

create policy read_prices on public.package_prices for select to authenticated
  using (true);
create policy read_own on public.package_orders for select to authenticated
  using (user_id = (select auth.uid()));
create policy insert_own on public.package_orders for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy cancel_pending on public.package_orders for update to authenticated
  using (user_id = (select auth.uid()) and status = 'pending')
  with check (user_id = (select auth.uid()) and status = 'cancelled');

-- Shared content: every signed-in reader reads, only the author writes
create policy read_books on public.books for select to authenticated
  using (moderation_status = 'approved' or submitted_by = (select auth.uid()));
create policy insert_books on public.books for insert to authenticated
  with check (submitted_by = (select auth.uid()));

create policy read_all on public.book_reviews for select to authenticated using (true);
create policy insert_own on public.book_reviews for insert to authenticated
  with check (author_id = (select auth.uid()));
create policy update_own on public.book_reviews for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));
create policy delete_own on public.book_reviews for delete to authenticated
  using (author_id = (select auth.uid()));

create policy read_all on public.review_likes for select to authenticated using (true);
create policy insert_own on public.review_likes for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy delete_own on public.review_likes for delete to authenticated
  using (user_id = (select auth.uid()));

create policy read_all on public.marketplace_listings for select to authenticated using (true);
create policy insert_own on public.marketplace_listings for insert to authenticated
  with check (seller_id = (select auth.uid()));
create policy update_own on public.marketplace_listings for update to authenticated
  using (seller_id = (select auth.uid())) with check (seller_id = (select auth.uid()));
create policy delete_own on public.marketplace_listings for delete to authenticated
  using (seller_id = (select auth.uid()));

create policy read_all on public.seller_reviews for select to authenticated using (true);
create policy insert_own on public.seller_reviews for insert to authenticated
  with check (reviewer_id = (select auth.uid()));
create policy update_own on public.seller_reviews for update to authenticated
  using (reviewer_id = (select auth.uid())) with check (reviewer_id = (select auth.uid()));
create policy delete_own on public.seller_reviews for delete to authenticated
  using (reviewer_id = (select auth.uid()));

-- Answers go through respond_to_exchange() and cancel_exchange()
create policy read_involved on public.exchange_proposals for select to authenticated
  using ((select auth.uid()) in (owner_id, proposer_id));
create policy insert_own on public.exchange_proposals for insert to authenticated
  with check (proposer_id = (select auth.uid()));

create policy read_all on public.community_posts for select to authenticated using (true);
create policy insert_own on public.community_posts for insert to authenticated
  with check (author_id = (select auth.uid()));
create policy update_own on public.community_posts for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));
create policy delete_own on public.community_posts for delete to authenticated
  using (author_id = (select auth.uid()));

create policy read_all on public.community_comments for select to authenticated using (true);
create policy insert_own on public.community_comments for insert to authenticated
  with check (author_id = (select auth.uid()));
create policy delete_own on public.community_comments for delete to authenticated
  using (author_id = (select auth.uid()));

create policy read_all on public.community_post_likes for select to authenticated using (true);
create policy insert_own on public.community_post_likes for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy delete_own on public.community_post_likes for delete to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------

grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.book_reviews, public.library_entries, public.reading_notes,
  public.marketplace_listings, public.saved_listings, public.seller_reviews,
  public.community_posts, public.hidden_posts, public.user_fcm_tokens,
  public.reading_goals, public.book_deadlines
  to authenticated;
grant select, insert, delete on
  public.review_likes, public.community_comments, public.community_post_likes
  to authenticated;
grant select, insert on
  public.books, public.exchange_proposals, public.community_post_reports
  to authenticated;
grant select, update on public.profiles to authenticated;
grant select, delete on public.notifications to authenticated;
grant update (is_read) on public.notifications to authenticated;
grant select on public.package_prices to authenticated;
grant select, insert on public.package_orders to authenticated;
grant update (status) on public.package_orders to authenticated;

revoke all on public.public_profiles, public.marketplace_seller_contacts,
  public.seller_packages, public.public_finished_books from anon, authenticated;
grant select on public.public_profiles, public.marketplace_seller_contacts,
  public.seller_packages, public.public_finished_books to authenticated;

revoke execute on function
  public.refresh_reading_reminders(), public.respond_to_exchange(uuid, boolean),
  public.cancel_exchange(uuid), public.exchange_contact(uuid) from public, anon;
grant execute on function
  public.refresh_reading_reminders(), public.respond_to_exchange(uuid, boolean),
  public.cancel_exchange(uuid), public.exchange_contact(uuid) to authenticated;

commit;
