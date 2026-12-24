-- BookHive schema.
--
-- Safe on a new project and on the existing BookHive project: tables and
-- columns are only added when missing, and no row is deleted. Everything runs
-- in one transaction, so a failure leaves the database as it was.
--
-- Existing row level security policies on the BookHive tables are replaced in
-- the next migration, because PostgreSQL combines permissive policies with OR
-- and one broad old policy would defeat the owner checks.

begin;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  username text,
  phone text,
  bio text not null default '',
  city text not null default '',
  avatar_url text,
  created_at timestamptz not null default now()
);
alter table public.profiles
  add column if not exists phone text,
  add column if not exists bio text default '',
  add column if not exists city text default '',
  add column if not exists avatar_url text,
  add column if not exists favorite_genres text[] not null default '{}',
  add column if not exists created_at timestamptz not null default now();

create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  author text not null,
  description text not null default '',
  genre text not null default '',
  language text not null default '',
  tags text[] not null default '{}',
  published_year integer,
  pages integer,
  submitted_by uuid references public.profiles (id) on delete set null,
  moderation_status text not null default 'approved',
  cover_start_color integer,
  cover_end_color integer,
  cover_text_color integer,
  created_at timestamptz not null default now()
);
alter table public.books
  add column if not exists isbn text,
  add column if not exists cover_url text,
  add column if not exists created_at timestamptz not null default now();

create table if not exists public.book_reviews (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now(),
  constraint book_reviews_book_author_key unique (book_id, author_id)
);
-- Rating a book must not need (or overwrite) a written comment.
alter table public.book_reviews alter column comment set default '';

create table if not exists public.review_likes (
  review_id uuid not null references public.book_reviews (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (review_id, user_id)
);

create table if not exists public.library_entries (
  user_id uuid not null references public.profiles (id) on delete cascade,
  book_id uuid not null references public.books (id) on delete cascade,
  status text not null default 'want_to_read',
  current_page integer not null default 0,
  custom_total_pages integer,
  personal_rating integer,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id)
);
alter table public.library_entries
  add column if not exists started_at timestamptz,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();
create unique index if not exists library_entries_user_book_unique
  on public.library_entries (user_id, book_id);

create table if not exists public.reading_notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  book_id uuid not null,
  page_number integer,
  text text not null,
  created_at timestamptz not null default now(),
  constraint reading_notes_library_entry_fkey
    foreign key (user_id, book_id)
    references public.library_entries (user_id, book_id) on delete cascade
);
alter table public.reading_notes
  add column if not exists is_shared boolean not null default false,
  add column if not exists updated_at timestamptz not null default now();

create table if not exists public.marketplace_listings (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books (id) on delete cascade,
  seller_id uuid not null references public.profiles (id) on delete cascade,
  description text not null default '',
  condition text not null default 'Good',
  book_format text not null default '',
  language text not null default '',
  listing_type text not null default 'sale'
    check (listing_type in ('sale', 'exchange')),
  price_da integer,
  exchange_note text,
  status text not null default 'active',
  created_at timestamptz not null default now()
);
alter table public.marketplace_listings
  add column if not exists photo_url text,
  add column if not exists updated_at timestamptz not null default now();

create table if not exists public.saved_listings (
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid not null
    references public.marketplace_listings (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create table if not exists public.exchange_proposals (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null
    references public.marketplace_listings (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  proposer_id uuid not null references public.profiles (id) on delete cascade,
  offered_book_id uuid not null references public.books (id) on delete cascade,
  offered_listing_id uuid
    references public.marketplace_listings (id) on delete set null,
  offered_condition text not null default 'Good',
  offered_format text not null default '',
  message text not null default '',
  handover text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint exchange_not_with_yourself check (owner_id <> proposer_id)
);
create unique index if not exists exchange_one_pending_per_listing
  on public.exchange_proposals (listing_id, proposer_id)
  where status = 'pending';

create table if not exists public.seller_reviews (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles (id) on delete cascade,
  reviewer_id uuid not null references public.profiles (id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now(),
  constraint seller_reviews_once unique (seller_id, reviewer_id),
  constraint seller_reviews_not_self check (seller_id <> reviewer_id)
);

create table if not exists public.community_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  text text not null,
  tagged_book_id uuid references public.books (id) on delete set null,
  is_spoiler boolean not null default false,
  photo_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.community_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  text text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.community_post_likes (
  post_id uuid not null references public.community_posts (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.hidden_posts (
  user_id uuid not null references public.profiles (id) on delete cascade,
  post_id uuid not null references public.community_posts (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

create table if not exists public.community_post_reports (
  post_id uuid not null references public.community_posts (id) on delete cascade,
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null,
  created_at timestamptz not null default now(),
  primary key (post_id, reporter_id)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete cascade,
  type text not null,
  actor_name text,
  body_prefix text,
  primary_bold text,
  middle_text text,
  secondary_bold text,
  body_suffix text,
  category_tag text,
  action_label text,
  contact_phone text,
  target_book_id uuid references public.books (id) on delete cascade,
  target_listing_id uuid
    references public.marketplace_listings (id) on delete cascade,
  target_post_id uuid references public.community_posts (id) on delete cascade,
  proposal_note text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.notifications
  add column if not exists target_post_id uuid
    references public.community_posts (id) on delete cascade,
  add column if not exists target_proposal_id uuid
    references public.exchange_proposals (id) on delete cascade;
-- Some alerts, such as reading reminders, have no actor.
alter table public.notifications
  alter column actor_id drop not null,
  alter column actor_name drop not null,
  alter column body_prefix drop not null;

create table if not exists public.user_fcm_tokens (
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null,
  platform text not null default 'android',
  updated_at timestamptz not null default now(),
  primary key (user_id, token)
);

create table if not exists public.reading_goals (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  yearly_target integer not null default 0 check (yearly_target >= 0),
  monthly_target integer not null default 0 check (monthly_target >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.book_deadlines (
  user_id uuid not null references public.profiles (id) on delete cascade,
  book_id uuid not null references public.books (id) on delete cascade,
  finish_by date not null,
  primary key (user_id, book_id)
);

-- Prices live here so the app cannot send its own.
create table if not exists public.package_prices (
  package text not null check (package in ('basic', 'plus', 'advertising')),
  months integer not null check (months in (1, 3, 12)),
  total_dzd integer not null check (total_dzd > 0),
  primary key (package, months)
);
insert into public.package_prices (package, months, total_dzd) values
  ('basic', 1, 300), ('basic', 3, 810), ('basic', 12, 2880),
  ('plus', 1, 500), ('plus', 3, 1350), ('plus', 12, 4800),
  ('advertising', 1, 1000), ('advertising', 3, 2700), ('advertising', 12, 9600)
on conflict (package, months) do nothing;

create table if not exists public.package_orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  package text not null,
  months integer not null,
  total_dzd integer not null default 0,
  status text not null default 'pending'
    check (status in ('pending', 'active', 'cancelled')),
  created_at timestamptz not null default now(),
  starts_at timestamptz,
  ends_at timestamptz,
  foreign key (package, months)
    references public.package_prices (package, months)
);
create unique index if not exists package_orders_one_pending
  on public.package_orders (user_id, package) where status = 'pending';

-- ---------------------------------------------------------------------------
-- Allowed values. Old checks on these columns are replaced so new values fit.
-- ---------------------------------------------------------------------------

do $$
declare
  target record;
  old_check record;
  old_default text;
begin
  for target in
    select * from (values
      ('library_entries', 'status'),
      ('marketplace_listings', 'status'),
      ('notifications', 'type')
    ) as t (table_name, column_name)
  loop
    -- A column that was made with an enum type becomes text.
    if exists (
      select 1 from pg_attribute a join pg_type t on t.oid = a.atttypid
      where a.attrelid = format('public.%I', target.table_name)::regclass
        and a.attname = target.column_name and t.typtype = 'e'
    ) then
      select split_part(column_default, '::', 1) into old_default
        from information_schema.columns
        where table_schema = 'public' and table_name = target.table_name
          and column_name = target.column_name;
      execute format(
        'alter table public.%1$I alter column %2$I drop default, '
        'alter column %2$I type text using %2$I::text',
        target.table_name, target.column_name);
      if old_default is not null then
        execute format('alter table public.%I alter column %I set default %s',
          target.table_name, target.column_name, old_default);
      end if;
    end if;

    for old_check in
      select c.conname
      from pg_constraint c
      join pg_attribute a
        on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
      where c.conrelid = format('public.%I', target.table_name)::regclass
        and c.contype = 'c'
        and a.attname = target.column_name
        and array_length(c.conkey, 1) = 1
    loop
      execute format('alter table public.%I drop constraint %I',
        target.table_name, old_check.conname);
    end loop;
  end loop;
end;
$$;

alter table public.library_entries add constraint library_entries_status_check
  check (status in
    ('want_to_read', 'currently_reading', 'paused', 'abandoned', 'completed'));
-- 'withdrawn' is what earlier app versions stored for a reserved book.
alter table public.marketplace_listings
  add constraint marketplace_listings_status_check
  check (status in ('active', 'reserved', 'withdrawn', 'sold'));
alter table public.notifications add constraint notifications_type_check
  check (type in (
    'exchangeAccepted', 'exchangeProposal', 'exchangeDeclined', 'listingSaved',
    'reviewLiked', 'postLiked', 'postCommented', 'bookCommented',
    'wishlistForSale', 'readingReminder', 'sellerReviewed', 'packageActivated'
  ));

-- ---------------------------------------------------------------------------
-- Usernames. Earlier versions copied the full name into username, so two
-- readers with the same name shared one. Give those readers a real handle.
-- ---------------------------------------------------------------------------

create or replace function public.make_username(source text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  base text;
  candidate text;
  attempt integer := 0;
begin
  base := lower(regexp_replace(coalesce(source, ''), '[^a-zA-Z0-9]+', '', 'g'));
  if length(base) < 3 then
    base := 'reader' || base;
  end if;
  base := left(base, 20);
  candidate := base;
  while exists (
    select 1 from profiles where lower(username) = candidate
  ) loop
    attempt := attempt + 1;
    candidate := case
      when attempt <= 50 then base || attempt::text
      else base || substr(md5(random()::text), 1, 6)
    end;
  end loop;
  return candidate;
end;
$$;
revoke execute on function public.make_username(text) from public, anon, authenticated;

do $$
declare
  reader record;
begin
  for reader in
    select id, full_name
    from public.profiles p
    where username is null
      or username !~ '^[a-z0-9_.]{3,30}$'
      or exists (
        select 1 from public.profiles other
        where lower(other.username) = lower(p.username) and other.id < p.id
      )
    order by created_at, id
  loop
    update public.profiles
      set username = public.make_username(reader.full_name)
      where id = reader.id;
  end loop;
end;
$$;
create unique index if not exists profiles_username_unique
  on public.profiles (lower(username));

-- ---------------------------------------------------------------------------
-- Indexes for the queries the app runs
-- ---------------------------------------------------------------------------

create index if not exists book_reviews_author_idx on public.book_reviews (author_id);
create index if not exists listings_book_idx on public.marketplace_listings (book_id);
create index if not exists listings_seller_idx on public.marketplace_listings (seller_id);
create index if not exists library_entries_book_idx on public.library_entries (book_id);
create index if not exists reading_notes_entry_idx on public.reading_notes (user_id, book_id);
create index if not exists comments_post_idx on public.community_comments (post_id);
create index if not exists posts_created_idx on public.community_posts (created_at desc);
create index if not exists notifications_recipient_idx
  on public.notifications (recipient_id, created_at desc);
create index if not exists proposals_owner_idx on public.exchange_proposals (owner_id);
create index if not exists proposals_proposer_idx on public.exchange_proposals (proposer_id);

commit;
