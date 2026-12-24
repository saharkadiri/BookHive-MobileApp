-- BookHive schema.
--
-- Works on an empty project and on one that already has some of the tables in
-- an older layout. `create table if not exists` skips a table that exists, so
-- every table starts empty here and gets each column, key, link, check and
-- index on its own line: what is missing is added, what exists is kept.
--
-- * No row is deleted, and columns this version does not use are kept.
-- * Row level security is switched on right after each table is created. The
--   access rules follow in the next migration; until then nobody can read a
--   new table through the API.
-- * Old rows that break a new check or link stay as they are. The rule then
--   applies to new rows only, and a warning names it.
-- * Duplicate rows where a key is needed stop the migration.
-- * Everything runs in one transaction: a failure leaves the database as it was.

begin;

-- ---------------------------------------------------------------------------
-- Helpers. They live in pg_temp and disappear with the connection.
-- ---------------------------------------------------------------------------

create or replace function pg_temp.has_column(tbl text, col text)
returns boolean language sql as $$
  select exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = tbl and column_name = col);
$$;

-- Column numbers in a fixed order, to compare keys whatever their order.
create or replace function pg_temp.column_numbers(tbl regclass, cols text[])
returns smallint[] language sql as $$
  select array_agg(attnum order by attnum) from pg_attribute
  where attrelid = tbl and attname = any (cols) and not attisdropped;
$$;

-- A unique key, unless the same columns already have one.
create or replace function pg_temp.ensure_key(tbl text, variadic cols text[])
returns void language plpgsql as $$
declare
  target regclass := format('public.%I', tbl)::regclass;
  col_list text := (select string_agg(quote_ident(c), ', ') from unnest(cols) c);
  has_duplicates boolean;
begin
  if exists (
    select 1 from pg_index i
    where i.indrelid = target and i.indisunique and i.indisvalid
      and i.indpred is null and i.indexprs is null
      and (select array_agg(k order by k)
             from unnest(i.indkey::smallint[]) with ordinality u (k, n)
             where n <= i.indnkeyatts)
          = pg_temp.column_numbers(target, cols)
  ) then
    return;
  end if;
  execute format('select exists (select 1 from %s group by %s having count(*) > 1)',
    target, col_list) into has_duplicates;
  if has_duplicates then
    raise exception 'public.% has several rows with the same (%). Nothing was changed. Resolve them, then run the migration again.',
      tbl, col_list;
  end if;
  if exists (select 1 from pg_constraint where conrelid = target and contype = 'p') then
    execute format('alter table %s add unique (%s)', target, col_list);
  else
    execute format('alter table %s add primary key (%s)', target, col_list);
  end if;
end;
$$;

-- Adds a constraint for new rows, then tries to confirm it for the old ones.
create or replace function pg_temp.add_and_validate(
  tbl text, constraint_name text, definition text)
returns void language plpgsql as $$
begin
  execute format('alter table public.%I add constraint %I %s not valid',
    tbl, constraint_name, definition);
  begin
    execute format('alter table public.%I validate constraint %I',
      tbl, constraint_name);
  exception when check_violation or foreign_key_violation then
    raise warning 'public.%: some old rows break "%". They are kept, and the rule applies to new rows only.',
      tbl, constraint_name;
  end;
end;
$$;

-- A link to another table, unless these columns already have that link. A
-- second one would make the API refuse to join the two tables.
create or replace function pg_temp.ensure_link(
  tbl text, cols text[], target text, target_cols text[], on_delete text)
returns void language plpgsql as $$
begin
  if exists (
    select 1 from pg_constraint c
    where c.conrelid = format('public.%I', tbl)::regclass
      and c.contype = 'f' and c.confrelid = target::regclass
      and (select array_agg(k order by k) from unnest(c.conkey) k)
          = pg_temp.column_numbers(c.conrelid, cols)
  ) then
    return;
  end if;
  perform pg_temp.add_and_validate(
    tbl, tbl || '_' || array_to_string(cols, '_') || '_link',
    format('foreign key (%s) references %s (%s) on delete %s',
      array_to_string(cols, ', '), target, array_to_string(target_cols, ', '),
      on_delete));
end;
$$;

create or replace function pg_temp.ensure_check(
  tbl text, constraint_name text, expression text)
returns void language plpgsql as $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = format('public.%I', tbl)::regclass
      and conname = constraint_name
  ) then
    perform pg_temp.add_and_validate(
      tbl, constraint_name, format('check (%s)', expression));
  end if;
end;
$$;

-- The allowed values of a column. Older checks on that column are replaced, so
-- the values this version adds fit.
create or replace function pg_temp.allow_values(
  tbl text, col text, variadic allowed text[])
returns void language plpgsql as $$
declare
  old_check record;
begin
  for old_check in
    select conname from pg_constraint
    where conrelid = format('public.%I', tbl)::regclass and contype = 'c'
      and conkey = pg_temp.column_numbers(conrelid, array[col])
  loop
    execute format('alter table public.%I drop constraint %I', tbl, old_check.conname);
  end loop;
  perform pg_temp.add_and_validate(tbl, tbl || '_' || col || '_check',
    format('check (%I in (%s))', col,
      (select string_agg(quote_literal(v), ', ') from unnest(allowed) v)));
end;
$$;

-- Columns the app leaves empty, but that an older layout may require. Every
-- other required column stays required.
create or replace function pg_temp.allow_empty(tbl text, variadic cols text[])
returns void language plpgsql as $$
declare
  col text;
begin
  for col in
    select attname from pg_attribute
    where attrelid = format('public.%I', tbl)::regclass
      and attname = any (cols) and attnotnull
  loop
    execute format('alter table public.%I alter column %I drop not null', tbl, col);
    raise notice 'public.%.% may now be empty.', tbl, col;
  end loop;
end;
$$;

-- Removes unique rules on exactly these columns.
create or replace function pg_temp.drop_unique(
  tbl text, cols text[], also_partial boolean)
returns void language plpgsql as $$
declare
  old_key record;
begin
  for old_key in
    select i.indexrelid::regclass as index_name, c.conname
    from pg_index i
    left join pg_constraint c on c.conindid = i.indexrelid and c.contype = 'u'
    where i.indrelid = format('public.%I', tbl)::regclass
      and i.indisunique and not i.indisprimary and i.indexprs is null
      and (also_partial or i.indpred is null)
      and (select array_agg(k order by k) from unnest(i.indkey::smallint[]) k)
          = pg_temp.column_numbers(i.indrelid, cols)
  loop
    if old_key.conname is null then
      execute format('drop index %s', old_key.index_name);
    else
      execute format('alter table public.%I drop constraint %I', tbl, old_key.conname);
    end if;
  end loop;
end;
$$;

-- Triggers of an older layout must not send alerts or change dates while old
-- rows are filled in. Returns the triggers to switch on again.
create or replace function pg_temp.pause_triggers(tbl text)
returns text[] language plpgsql as $$
declare
  paused text[];
  trigger_name text;
begin
  select coalesce(array_agg(tgname::text), '{}') into paused from pg_trigger
    where tgrelid = format('public.%I', tbl)::regclass
      and not tgisinternal and tgenabled = 'O';
  foreach trigger_name in array paused loop
    execute format('alter table public.%I disable trigger %I', tbl, trigger_name);
  end loop;
  return paused;
end;
$$;

create or replace function pg_temp.resume_triggers(tbl text, paused text[])
returns void language plpgsql as $$
declare
  trigger_name text;
begin
  foreach trigger_name in array paused loop
    execute format('alter table public.%I enable trigger %I', tbl, trigger_name);
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- Enum columns of an older layout become text, so new values fit. PostgreSQL
-- refuses that while a view or access rule uses the column. Only for such a
-- table, its rules and the app's views are removed here; the next migration
-- creates them again. Until it has run, that table cannot be read by the app.
-- ---------------------------------------------------------------------------

do $$
declare
  enum_column record;
  old_policy record;
  old_check record;
begin
  for enum_column in
    select c.relname as tbl, a.attname as col, a.attrelid, a.attnum,
           split_part(pg_get_expr(d.adbin, d.adrelid), '::', 1) as old_default
    from pg_attribute a
    join pg_class c on c.oid = a.attrelid and c.relkind = 'r'
    join pg_type t on t.oid = a.atttypid and t.typtype = 'e'
    left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
    where c.relnamespace = 'public'::regnamespace and not a.attisdropped
      and c.relname in (
        'profiles', 'books', 'book_reviews', 'library_entries', 'reading_notes',
        'marketplace_listings', 'exchange_proposals', 'seller_reviews',
        'community_posts', 'community_comments', 'community_post_reports',
        'notifications', 'user_fcm_tokens', 'package_prices', 'package_orders')
  loop
    drop view if exists public.public_profiles, public.marketplace_seller_contacts,
      public.seller_packages, public.public_finished_books;
    for old_policy in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = enum_column.tbl
    loop
      execute format('drop policy %I on public.%I',
        old_policy.policyname, enum_column.tbl);
    end loop;
    execute format('alter table public.%I enable row level security', enum_column.tbl);
    for old_check in
      select conname from pg_constraint
      where conrelid = enum_column.attrelid and contype = 'c'
        and enum_column.attnum = any (conkey)
    loop
      execute format('alter table public.%I drop constraint %I',
        enum_column.tbl, old_check.conname);
      raise notice 'public.%: replaced the old check "%".',
        enum_column.tbl, old_check.conname;
    end loop;
    execute format(
      'alter table public.%1$I alter column %2$I drop default, '
      'alter column %2$I type text using %2$I::text',
      enum_column.tbl, enum_column.col);
    if enum_column.old_default is not null then
      execute format('alter table public.%I alter column %I set default %s',
        enum_column.tbl, enum_column.col, enum_column.old_default);
    end if;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- profiles
create table if not exists public.profiles ();
alter table public.profiles enable row level security;
alter table public.profiles
  add column if not exists id uuid not null,
  add column if not exists full_name text not null default '',
  add column if not exists username text,
  add column if not exists phone text,
  add column if not exists bio text default '',
  add column if not exists city text default '',
  add column if not exists avatar_url text,
  add column if not exists favorite_genres text[] not null default '{}',
  add column if not exists created_at timestamptz not null default now();
alter table public.profiles
  alter column full_name set default '',
  alter column bio set default '',
  alter column city set default '',
  alter column favorite_genres set default '{}',
  alter column created_at set default now();
select pg_temp.allow_empty('profiles', 'phone', 'avatar_url');
select pg_temp.ensure_key('profiles', 'id');
select pg_temp.ensure_link('profiles', '{id}',
  'auth.users', '{id}', 'cascade');

-- books
create table if not exists public.books ();
alter table public.books enable row level security;
alter table public.books
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists title text not null,
  add column if not exists author text not null,
  add column if not exists description text not null default '',
  add column if not exists genre text not null default '',
  add column if not exists language text not null default '',
  add column if not exists tags text[] not null default '{}',
  add column if not exists published_year integer,
  add column if not exists pages integer,
  add column if not exists isbn text,
  add column if not exists cover_url text,
  add column if not exists submitted_by uuid,
  add column if not exists moderation_status text not null default 'approved',
  add column if not exists cover_start_color integer,
  add column if not exists cover_end_color integer,
  add column if not exists cover_text_color integer,
  add column if not exists created_at timestamptz not null default now();
alter table public.books
  alter column id set default gen_random_uuid(),
  alter column description set default '',
  alter column genre set default '',
  alter column language set default '',
  alter column tags set default '{}',
  alter column moderation_status set default 'approved',
  alter column created_at set default now();
select pg_temp.allow_empty('books', 'published_year', 'pages', 'isbn',
  'cover_url', 'submitted_by', 'cover_start_color', 'cover_end_color',
  'cover_text_color');
select pg_temp.ensure_key('books', 'id');
select pg_temp.ensure_link('books', '{submitted_by}',
  'public.profiles', '{id}', 'set null');
-- Earlier versions kept the cover in cover_image_url. It is copied only where
-- cover_url is empty, and the old column is kept.
do $$
declare
  paused text[];
begin
  if pg_temp.has_column('books', 'cover_image_url') then
    paused := pg_temp.pause_triggers('books');
    update public.books set cover_url = cover_image_url
      where nullif(btrim(cover_url), '') is null
        and nullif(btrim(cover_image_url), '') is not null;
    perform pg_temp.resume_triggers('books', paused);
  end if;
end;
$$;

-- book_reviews
-- Rating a book must not need (or overwrite) a written comment.
create table if not exists public.book_reviews ();
alter table public.book_reviews enable row level security;
alter table public.book_reviews
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists book_id uuid not null,
  add column if not exists author_id uuid not null,
  add column if not exists rating integer not null,
  add column if not exists comment text not null default '',
  add column if not exists created_at timestamptz not null default now();
alter table public.book_reviews
  alter column id set default gen_random_uuid(),
  alter column comment set default '',
  alter column created_at set default now();
select pg_temp.ensure_key('book_reviews', 'id');
select pg_temp.ensure_key('book_reviews', 'book_id', 'author_id');
select pg_temp.ensure_link('book_reviews', '{book_id}',
  'public.books', '{id}', 'cascade');
select pg_temp.ensure_link('book_reviews', '{author_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_check('book_reviews', 'book_reviews_rating_check',
  'rating between 1 and 5');
create index if not exists book_reviews_author_idx
  on public.book_reviews (author_id);

-- review_likes
create table if not exists public.review_likes ();
alter table public.review_likes enable row level security;
alter table public.review_likes
  add column if not exists review_id uuid not null,
  add column if not exists user_id uuid not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.review_likes
  alter column created_at set default now();
select pg_temp.ensure_key('review_likes', 'review_id', 'user_id');
select pg_temp.ensure_link('review_likes', '{review_id}',
  'public.book_reviews', '{id}', 'cascade');
select pg_temp.ensure_link('review_likes', '{user_id}',
  'public.profiles', '{id}', 'cascade');

-- library_entries
create table if not exists public.library_entries ();
alter table public.library_entries enable row level security;
alter table public.library_entries
  add column if not exists user_id uuid not null,
  add column if not exists book_id uuid not null,
  add column if not exists status text not null default 'want_to_read',
  add column if not exists current_page integer not null default 0,
  add column if not exists custom_total_pages integer,
  add column if not exists personal_rating integer,
  add column if not exists started_at timestamptz,
  add column if not exists completed_at timestamptz,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();
alter table public.library_entries
  alter column status set default 'want_to_read',
  alter column current_page set default 0,
  alter column created_at set default now(),
  alter column updated_at set default now();
select pg_temp.allow_empty('library_entries', 'custom_total_pages',
  'personal_rating', 'started_at', 'completed_at');
select pg_temp.ensure_key('library_entries', 'user_id', 'book_id');
select pg_temp.ensure_link('library_entries', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('library_entries', '{book_id}',
  'public.books', '{id}', 'cascade');
select pg_temp.allow_values('library_entries', 'status', 'want_to_read',
  'currently_reading', 'paused', 'abandoned', 'completed');
create index if not exists library_entries_book_idx
  on public.library_entries (book_id);

-- reading_notes
create table if not exists public.reading_notes ();
alter table public.reading_notes enable row level security;
alter table public.reading_notes
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists user_id uuid not null,
  add column if not exists book_id uuid not null,
  add column if not exists page_number integer,
  add column if not exists text text not null,
  add column if not exists is_shared boolean not null default false,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();
alter table public.reading_notes
  alter column id set default gen_random_uuid(),
  alter column is_shared set default false,
  alter column created_at set default now(),
  alter column updated_at set default now();
select pg_temp.allow_empty('reading_notes', 'page_number');
select pg_temp.ensure_key('reading_notes', 'id');
select pg_temp.ensure_link('reading_notes', '{user_id,book_id}',
  'public.library_entries', '{user_id,book_id}', 'cascade');
create index if not exists reading_notes_entry_idx
  on public.reading_notes (user_id, book_id);

-- marketplace_listings
create table if not exists public.marketplace_listings ();
alter table public.marketplace_listings enable row level security;
alter table public.marketplace_listings
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists book_id uuid not null,
  add column if not exists seller_id uuid not null,
  add column if not exists description text not null default '',
  add column if not exists condition text not null default 'Good',
  add column if not exists book_format text not null default '',
  add column if not exists language text not null default '',
  add column if not exists listing_type text not null default 'sale',
  add column if not exists price_da integer,
  add column if not exists exchange_note text,
  add column if not exists photo_url text,
  add column if not exists status text not null default 'active',
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();
alter table public.marketplace_listings
  alter column id set default gen_random_uuid(),
  alter column description set default '',
  alter column condition set default 'Good',
  alter column book_format set default '',
  alter column language set default '',
  alter column listing_type set default 'sale',
  alter column status set default 'active',
  alter column created_at set default now(),
  alter column updated_at set default now();
select pg_temp.allow_empty('marketplace_listings', 'price_da',
  'exchange_note', 'photo_url');
select pg_temp.ensure_key('marketplace_listings', 'id');
select pg_temp.ensure_link('marketplace_listings', '{book_id}',
  'public.books', '{id}', 'cascade');
select pg_temp.ensure_link('marketplace_listings', '{seller_id}',
  'public.profiles', '{id}', 'cascade');
-- 'withdrawn' is what earlier app versions stored for a reserved book.
select pg_temp.allow_values('marketplace_listings', 'listing_type', 'sale',
  'exchange');
select pg_temp.allow_values('marketplace_listings', 'status', 'active',
  'reserved', 'withdrawn', 'sold');
-- A reader may offer a book both for sale and for exchange, with one active
-- listing of each. An older rule allowed one active listing per book.
select pg_temp.drop_unique('marketplace_listings', '{seller_id,book_id}', true);
do $$
begin
  if exists (
    select 1 from public.marketplace_listings where status = 'active'
    group by seller_id, book_id, listing_type having count(*) > 1
  ) then
    raise exception 'A reader has several active listings of the same type for one book. Nothing was changed. Resolve them, then run the migration again.';
  end if;
end;
$$;
create unique index if not exists listings_one_active_per_type
  on public.marketplace_listings (seller_id, book_id, listing_type)
  where status = 'active';
create index if not exists listings_book_idx
  on public.marketplace_listings (book_id);
create index if not exists listings_seller_idx
  on public.marketplace_listings (seller_id);

-- saved_listings
create table if not exists public.saved_listings ();
alter table public.saved_listings enable row level security;
alter table public.saved_listings
  add column if not exists user_id uuid not null,
  add column if not exists listing_id uuid not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.saved_listings
  alter column created_at set default now();
select pg_temp.ensure_key('saved_listings', 'user_id', 'listing_id');
select pg_temp.ensure_link('saved_listings', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('saved_listings', '{listing_id}',
  'public.marketplace_listings', '{id}', 'cascade');

-- exchange_proposals
-- Earlier versions kept the offered book as typed text (offered_book_title)
-- and the message in "note". Both columns and every row are kept.
create table if not exists public.exchange_proposals ();
alter table public.exchange_proposals enable row level security;
-- Old rows are filled in only once, by the run that adds the new columns.
select
  set_config('bookhive.copy_note', (
    pg_temp.has_column('exchange_proposals', 'note')
    and not pg_temp.has_column('exchange_proposals', 'message'))::text, true),
  set_config('bookhive.match_books', (
    pg_temp.has_column('exchange_proposals', 'offered_book_title')
    and not pg_temp.has_column('exchange_proposals', 'offered_book_id'))::text, true);
alter table public.exchange_proposals
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists listing_id uuid not null,
  add column if not exists owner_id uuid,
  add column if not exists proposer_id uuid not null,
  -- Empty on old offers whose title matched no single book. New offers always
  -- need it; check_exchange_proposal() in the next migration refuses them.
  add column if not exists offered_book_id uuid,
  add column if not exists offered_book_title text,
  add column if not exists offered_listing_id uuid,
  -- Without a default at first, so old offers do not claim a condition.
  add column if not exists offered_condition text,
  add column if not exists offered_format text,
  add column if not exists message text not null default '',
  add column if not exists handover text not null default '',
  add column if not exists status text not null default 'pending',
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists responded_at timestamptz;
alter table public.exchange_proposals
  alter column id set default gen_random_uuid(),
  alter column offered_condition set default 'Good',
  alter column offered_format set default '',
  alter column message set default '',
  alter column handover set default '',
  alter column status set default 'pending',
  alter column created_at set default now();
select pg_temp.allow_empty('exchange_proposals', 'offered_book_id',
  'offered_book_title', 'offered_listing_id', 'offered_condition',
  'offered_format', 'responded_at');

do $$
declare
  paused text[] := pg_temp.pause_triggers('exchange_proposals');
begin
  if current_setting('bookhive.copy_note')::boolean then
    execute 'update public.exchange_proposals set message = note
             where nullif(btrim(note), '''') is not null';
  end if;

  if current_setting('bookhive.match_books')::boolean then
    -- The proposer's books are those on their shelves or in their shop. A book
    -- they only want to read is not theirs to offer.
    update public.exchange_proposals e set offered_book_id = found.book_id
    from (
      select p.id, (array_agg(b.id))[1] as book_id
      from public.exchange_proposals p
      join public.books b on btrim(b.title) = btrim(p.offered_book_title)
      where exists (
          select 1 from public.library_entries l
          where l.user_id = p.proposer_id and l.book_id = b.id
            and l.status <> 'want_to_read')
        or exists (
          select 1 from public.marketplace_listings m
          where m.seller_id = p.proposer_id and m.book_id = b.id)
      group by p.id
      having count(*) = 1
    ) found
    where e.id = found.id;
  end if;

  update public.exchange_proposals e set owner_id = l.seller_id
    from public.marketplace_listings l
    where e.owner_id is null and l.id = e.listing_id;

  perform pg_temp.resume_triggers('exchange_proposals', paused);
end;
$$;

select pg_temp.ensure_key('exchange_proposals', 'id');
select pg_temp.ensure_link('exchange_proposals', '{listing_id}',
  'public.marketplace_listings', '{id}', 'cascade');
select pg_temp.ensure_link('exchange_proposals', '{owner_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('exchange_proposals', '{proposer_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('exchange_proposals', '{offered_book_id}',
  'public.books', '{id}', 'cascade');
select pg_temp.ensure_link('exchange_proposals', '{offered_listing_id}',
  'public.marketplace_listings', '{id}', 'set null');
select pg_temp.allow_values('exchange_proposals', 'status', 'pending',
  'accepted', 'declined', 'cancelled');
select pg_temp.ensure_check('exchange_proposals', 'exchange_not_with_yourself',
  'owner_id <> proposer_id');

-- A reader may offer again after a refusal, so a key that allows one offer per
-- listing for ever has to go.
select pg_temp.drop_unique('exchange_proposals', '{listing_id,proposer_id}', false);
-- One waiting offer per listing. Old offers are left out, because an older
-- layout may hold several; check_exchange_proposal() also counts those.
create unique index if not exists exchange_one_pending_per_listing
  on public.exchange_proposals (listing_id, proposer_id)
  where status = 'pending' and offered_book_title is null;
create index if not exists proposals_owner_idx
  on public.exchange_proposals (owner_id);
create index if not exists proposals_proposer_idx
  on public.exchange_proposals (proposer_id);

-- seller_reviews
create table if not exists public.seller_reviews ();
alter table public.seller_reviews enable row level security;
alter table public.seller_reviews
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists seller_id uuid not null,
  add column if not exists reviewer_id uuid not null,
  add column if not exists rating integer not null,
  add column if not exists comment text not null default '',
  add column if not exists created_at timestamptz not null default now();
alter table public.seller_reviews
  alter column id set default gen_random_uuid(),
  alter column comment set default '',
  alter column created_at set default now();
select pg_temp.ensure_key('seller_reviews', 'id');
select pg_temp.ensure_key('seller_reviews', 'seller_id', 'reviewer_id');
select pg_temp.ensure_link('seller_reviews', '{seller_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('seller_reviews', '{reviewer_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_check('seller_reviews', 'seller_reviews_rating_check',
  'rating between 1 and 5');
select pg_temp.ensure_check('seller_reviews', 'seller_reviews_not_self',
  'seller_id <> reviewer_id');

-- community_posts
create table if not exists public.community_posts ();
alter table public.community_posts enable row level security;
alter table public.community_posts
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists author_id uuid not null,
  add column if not exists text text not null,
  add column if not exists tagged_book_id uuid,
  add column if not exists is_spoiler boolean not null default false,
  add column if not exists photo_url text,
  add column if not exists created_at timestamptz not null default now();
alter table public.community_posts
  alter column id set default gen_random_uuid(),
  alter column is_spoiler set default false,
  alter column created_at set default now();
select pg_temp.allow_empty('community_posts', 'tagged_book_id', 'photo_url');
select pg_temp.ensure_key('community_posts', 'id');
select pg_temp.ensure_link('community_posts', '{author_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('community_posts', '{tagged_book_id}',
  'public.books', '{id}', 'set null');
create index if not exists posts_created_idx
  on public.community_posts (created_at desc);

-- community_comments
create table if not exists public.community_comments ();
alter table public.community_comments enable row level security;
alter table public.community_comments
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists post_id uuid not null,
  add column if not exists author_id uuid not null,
  add column if not exists text text not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.community_comments
  alter column id set default gen_random_uuid(),
  alter column created_at set default now();
select pg_temp.ensure_key('community_comments', 'id');
select pg_temp.ensure_link('community_comments', '{post_id}',
  'public.community_posts', '{id}', 'cascade');
select pg_temp.ensure_link('community_comments', '{author_id}',
  'public.profiles', '{id}', 'cascade');
create index if not exists comments_post_idx
  on public.community_comments (post_id);

-- community_post_likes
create table if not exists public.community_post_likes ();
alter table public.community_post_likes enable row level security;
alter table public.community_post_likes
  add column if not exists post_id uuid not null,
  add column if not exists user_id uuid not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.community_post_likes
  alter column created_at set default now();
select pg_temp.ensure_key('community_post_likes', 'post_id', 'user_id');
select pg_temp.ensure_link('community_post_likes', '{post_id}',
  'public.community_posts', '{id}', 'cascade');
select pg_temp.ensure_link('community_post_likes', '{user_id}',
  'public.profiles', '{id}', 'cascade');

-- hidden_posts
create table if not exists public.hidden_posts ();
alter table public.hidden_posts enable row level security;
alter table public.hidden_posts
  add column if not exists user_id uuid not null,
  add column if not exists post_id uuid not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.hidden_posts
  alter column created_at set default now();
select pg_temp.ensure_key('hidden_posts', 'user_id', 'post_id');
select pg_temp.ensure_link('hidden_posts', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('hidden_posts', '{post_id}',
  'public.community_posts', '{id}', 'cascade');

-- community_post_reports
create table if not exists public.community_post_reports ();
alter table public.community_post_reports enable row level security;
alter table public.community_post_reports
  add column if not exists post_id uuid not null,
  add column if not exists reporter_id uuid not null,
  add column if not exists reason text not null,
  add column if not exists created_at timestamptz not null default now();
alter table public.community_post_reports
  alter column created_at set default now();
select pg_temp.ensure_key('community_post_reports', 'post_id', 'reporter_id');
select pg_temp.ensure_link('community_post_reports', '{post_id}',
  'public.community_posts', '{id}', 'cascade');
select pg_temp.ensure_link('community_post_reports', '{reporter_id}',
  'public.profiles', '{id}', 'cascade');

-- notifications
-- Some alerts, such as reading reminders, have no actor.
create table if not exists public.notifications ();
alter table public.notifications enable row level security;
alter table public.notifications
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists recipient_id uuid not null,
  add column if not exists actor_id uuid,
  add column if not exists type text not null,
  add column if not exists actor_name text,
  add column if not exists body_prefix text,
  add column if not exists primary_bold text,
  add column if not exists middle_text text,
  add column if not exists secondary_bold text,
  add column if not exists body_suffix text,
  add column if not exists category_tag text,
  add column if not exists action_label text,
  add column if not exists contact_phone text,
  add column if not exists target_book_id uuid,
  add column if not exists target_listing_id uuid,
  add column if not exists target_post_id uuid,
  add column if not exists target_proposal_id uuid,
  add column if not exists proposal_note text,
  add column if not exists is_read boolean not null default false,
  add column if not exists created_at timestamptz not null default now();
alter table public.notifications
  alter column id set default gen_random_uuid(),
  alter column is_read set default false,
  alter column created_at set default now();
select pg_temp.allow_empty('notifications', 'actor_id', 'actor_name',
  'body_prefix', 'primary_bold', 'middle_text', 'secondary_bold',
  'body_suffix', 'category_tag', 'action_label', 'contact_phone',
  'target_book_id', 'target_listing_id', 'target_post_id',
  'target_proposal_id', 'proposal_note');
select pg_temp.ensure_key('notifications', 'id');
select pg_temp.ensure_link('notifications', '{recipient_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('notifications', '{actor_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('notifications', '{target_book_id}',
  'public.books', '{id}', 'cascade');
select pg_temp.ensure_link('notifications', '{target_listing_id}',
  'public.marketplace_listings', '{id}', 'cascade');
select pg_temp.ensure_link('notifications', '{target_post_id}',
  'public.community_posts', '{id}', 'cascade');
select pg_temp.ensure_link('notifications', '{target_proposal_id}',
  'public.exchange_proposals', '{id}', 'cascade');
select pg_temp.allow_values('notifications', 'type', 'exchangeAccepted',
  'exchangeProposal', 'exchangeDeclined', 'listingSaved', 'reviewLiked',
  'postLiked', 'postCommented', 'bookCommented', 'wishlistForSale',
  'readingReminder', 'sellerReviewed', 'packageActivated');
create index if not exists notifications_recipient_idx
  on public.notifications (recipient_id, created_at desc);

-- user_fcm_tokens
create table if not exists public.user_fcm_tokens ();
alter table public.user_fcm_tokens enable row level security;
alter table public.user_fcm_tokens
  add column if not exists user_id uuid not null,
  add column if not exists token text not null,
  add column if not exists platform text not null default 'android',
  add column if not exists updated_at timestamptz not null default now();
alter table public.user_fcm_tokens
  alter column platform set default 'android',
  alter column updated_at set default now();
select pg_temp.ensure_key('user_fcm_tokens', 'user_id', 'token');
select pg_temp.ensure_link('user_fcm_tokens', '{user_id}',
  'public.profiles', '{id}', 'cascade');

-- reading_goals
create table if not exists public.reading_goals ();
alter table public.reading_goals enable row level security;
alter table public.reading_goals
  add column if not exists user_id uuid not null,
  add column if not exists yearly_target integer not null default 0,
  add column if not exists monthly_target integer not null default 0,
  add column if not exists updated_at timestamptz not null default now();
alter table public.reading_goals
  alter column yearly_target set default 0,
  alter column monthly_target set default 0,
  alter column updated_at set default now();
select pg_temp.ensure_key('reading_goals', 'user_id');
select pg_temp.ensure_link('reading_goals', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_check('reading_goals', 'reading_goals_yearly_target_check',
  'yearly_target >= 0');
select pg_temp.ensure_check('reading_goals', 'reading_goals_monthly_target_check',
  'monthly_target >= 0');

-- book_deadlines
create table if not exists public.book_deadlines ();
alter table public.book_deadlines enable row level security;
alter table public.book_deadlines
  add column if not exists user_id uuid not null,
  add column if not exists book_id uuid not null,
  add column if not exists finish_by date not null;
select pg_temp.ensure_key('book_deadlines', 'user_id', 'book_id');
select pg_temp.ensure_link('book_deadlines', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('book_deadlines', '{book_id}',
  'public.books', '{id}', 'cascade');

-- package_prices
-- Prices live here so the app cannot send its own.
create table if not exists public.package_prices ();
alter table public.package_prices enable row level security;
alter table public.package_prices
  add column if not exists package text not null,
  add column if not exists months integer not null,
  add column if not exists total_dzd integer not null;
select pg_temp.ensure_key('package_prices', 'package', 'months');
select pg_temp.allow_values('package_prices', 'package', 'basic', 'plus',
  'advertising');
select pg_temp.ensure_check('package_prices', 'package_prices_months_check',
  'months in (1, 3, 12)');
select pg_temp.ensure_check('package_prices', 'package_prices_total_dzd_check',
  'total_dzd > 0');
insert into public.package_prices (package, months, total_dzd) values
  ('basic', 1, 300), ('basic', 3, 810), ('basic', 12, 2880),
  ('plus', 1, 500), ('plus', 3, 1350), ('plus', 12, 4800),
  ('advertising', 1, 1000), ('advertising', 3, 2700), ('advertising', 12, 9600)
on conflict (package, months) do nothing;

-- package_orders
create table if not exists public.package_orders ();
alter table public.package_orders enable row level security;
alter table public.package_orders
  add column if not exists id uuid not null default gen_random_uuid(),
  add column if not exists user_id uuid not null,
  add column if not exists package text not null,
  add column if not exists months integer not null,
  add column if not exists total_dzd integer not null default 0,
  add column if not exists status text not null default 'pending',
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists starts_at timestamptz,
  add column if not exists ends_at timestamptz;
alter table public.package_orders
  alter column id set default gen_random_uuid(),
  alter column total_dzd set default 0,
  alter column status set default 'pending',
  alter column created_at set default now();
select pg_temp.allow_empty('package_orders', 'starts_at', 'ends_at');
select pg_temp.ensure_key('package_orders', 'id');
select pg_temp.ensure_link('package_orders', '{user_id}',
  'public.profiles', '{id}', 'cascade');
select pg_temp.ensure_link('package_orders', '{package,months}',
  'public.package_prices', '{package,months}', 'no action');
select pg_temp.allow_values('package_orders', 'status', 'pending', 'active',
  'cancelled');
create unique index if not exists package_orders_one_pending
  on public.package_orders (user_id, package) where status = 'pending';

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
-- "Lina" and "lina" are the same username. A unique rule that already ignores
-- capital letters is enough; one that does not is kept, and this one is added.
do $$
begin
  if not exists (
    select 1 from pg_index
    where indrelid = 'public.profiles'::regclass
      and indisunique and indisvalid and indpred is null and indnkeyatts = 1
      and pg_get_indexdef(indexrelid, 1, true) ~ '^(lower|upper)\(username(::text)?\)$'
  ) then
    -- Without a name, so an older index cannot already have it.
    create unique index on public.profiles (lower(username));
  end if;
end;
$$;

commit;
