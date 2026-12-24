-- An older BookHive layout with sample rows, to test the migrations on.
-- For an EMPTY local database only. Never run it on a real project.
--
-- Table and column names come from the earlier app versions, from the removed
-- supabase/like_notifications.sql, and from which columns the live API
-- reported. Types, checks, keys, triggers and access rules are ASSUMED:
-- supabase/checks/preflight.sql shows the real ones.

create type public.listing_status as enum ('active', 'withdrawn', 'sold');
create type public.exchange_status as enum ('pending', 'accepted', 'declined');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  username text not null,
  phone text,
  bio text,
  city text not null default '',
  avatar_url text,
  created_at timestamptz not null default now()
);
create table public.books (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  author text not null,
  description text not null,
  genre text not null,
  language text not null,
  tags text[] not null default '{}',
  published_year integer,
  pages integer not null default 0,
  submitted_by uuid references public.profiles (id),
  moderation_status text not null default 'pending',
  cover_start_color integer,
  cover_end_color integer,
  cover_text_color integer,
  created_at timestamptz not null default now()
);
create table public.book_reviews (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  rating integer not null,
  comment text not null,
  created_at timestamptz not null default now(),
  unique (book_id, author_id)
);
create table public.library_entries (
  user_id uuid not null references public.profiles (id) on delete cascade,
  book_id uuid not null references public.books (id) on delete cascade,
  status text not null check (status in ('want_to_read', 'currently_reading', 'completed', 'abandoned')),
  current_page integer not null default 0,
  custom_total_pages integer,
  personal_rating integer,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id)
);
create table public.reading_notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  book_id uuid not null,
  page_number integer,
  text text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  foreign key (book_id, user_id)
    references public.library_entries (book_id, user_id) on delete cascade
);
create table public.marketplace_listings (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books (id) on delete cascade,
  seller_id uuid not null references public.profiles (id) on delete cascade,
  description text not null,
  condition text not null,
  book_format text not null,
  language text not null,
  listing_type text not null,
  price_da integer,
  exchange_note text,
  status public.listing_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.exchange_proposals (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.marketplace_listings (id) on delete cascade,
  proposer_id uuid not null references public.profiles (id) on delete cascade,
  owner_id uuid references public.profiles (id) on delete cascade,
  offered_book_title text not null,
  note text,
  status public.exchange_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.community_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  text text not null,
  tagged_book_id uuid references public.books (id),
  is_spoiler boolean not null default false,
  photo_url text,
  created_at timestamptz not null default now()
);
create table public.community_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  text text not null,
  created_at timestamptz not null default now()
);
-- No key at all.
create table public.community_post_likes (
  post_id uuid not null references public.community_posts (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  actor_id uuid not null references public.profiles (id) on delete cascade,
  type text not null,
  actor_name text not null,
  body_prefix text not null,
  primary_bold text, middle_text text, secondary_bold text, body_suffix text,
  category_tag text, action_label text, contact_phone text,
  target_book_id uuid references public.books (id) on delete cascade,
  target_listing_id uuid references public.marketplace_listings (id) on delete cascade,
  target_post_id uuid references public.community_posts (id) on delete cascade,
  proposal_note text,
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  constraint notifications_type_check check (type in (
    'exchangeAccepted', 'exchangeProposal', 'listingSaved', 'reviewLiked', 'postLiked'))
);
create unique index notifications_post_like_once
  on public.notifications (recipient_id, actor_id, target_post_id, type)
  where target_post_id is not null;
create table public.user_fcm_tokens (
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null,
  platform text not null,
  updated_at timestamptz not null,
  unique (user_id, token)
);

create view public.public_profiles as
  select id, username, full_name, city, avatar_url from public.profiles;
create view public.marketplace_seller_contacts as
  select l.id as listing_id, p.phone from public.marketplace_listings l
  join public.profiles p on p.id = l.seller_id where l.status = 'active';

-- Copies the full name into username, like the earlier app did.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, full_name, username)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''),
          coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
create function public.old_touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end; $$;
create trigger old_touch before update on public.exchange_proposals
  for each row execute function public.old_touch();

-- Access rules: some broad, some missing.
alter table public.marketplace_listings enable row level security;
create policy "anyone sees active listings" on public.marketplace_listings
  for select using (status = 'active');
create policy "read everything" on public.exchange_proposals for select using (true);
alter table public.exchange_proposals enable row level security;

-- Sample rows
insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'old.amel@test.dz', '{"full_name":"Amel Old"}'),
  ('a0000000-0000-0000-0000-000000000002', 'old.samir@test.dz', '{"full_name":"Samir Old"}'),
  ('a0000000-0000-0000-0000-000000000003', 'old.samir2@test.dz', '{"full_name":"Samir Old"}');
insert into public.books (id, title, author, description, genre, language, moderation_status) values
  ('b0000000-0000-0000-0000-000000000001', 'Nedjma', 'Kateb Yacine', '', 'Classics', 'French', 'approved'),
  ('b0000000-0000-0000-0000-000000000002', 'Dune', 'Frank Herbert', '', 'Fantasy', 'English', 'approved'),
  ('b0000000-0000-0000-0000-000000000003', 'Emma', 'Jane Austen', '', 'Romance', 'English', 'approved'),
  ('b0000000-0000-0000-0000-000000000004', 'Emma', 'Another Author', '', 'Romance', 'English', 'approved'),
  ('b0000000-0000-0000-0000-000000000005', 'Circe', 'Madeline Miller', '', 'Fantasy', 'English', 'approved');
insert into public.library_entries (user_id, book_id, status, completed_at) values
  ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', 'completed', now()),
  ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000003', 'completed', now()),
  ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000004', 'currently_reading', null),
  ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000005', 'want_to_read', null);
insert into public.reading_notes (user_id, book_id, text) values
  ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', 'Old note');
insert into public.book_reviews (book_id, author_id, rating, comment) values
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000002', 5, 'Old review'),
  -- Breaks the new 1 to 5 check.
  ('b0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000002', 0, 'Zero stars');
insert into public.marketplace_listings
  (id, book_id, seller_id, description, condition, book_format, language, listing_type, status) values
  ('c0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000001', '', 'Good', 'Paperback', 'French', 'exchange', 'active'),
  ('c0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000005',
   'a0000000-0000-0000-0000-000000000001', '', 'Fair', 'Paperback', 'English', 'sale', 'withdrawn');
insert into public.exchange_proposals
  (id, listing_id, proposer_id, owner_id, offered_book_title, note, status, updated_at) values
  -- One match, although the title has spaces around it. Two offers are waiting.
  ('d0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', ' Dune ', 'Swap?', 'pending', '2026-01-01'),
  -- Two books on the shelf have this title.
  ('d0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'Emma', null, 'pending', '2026-01-01'),
  -- Only on the wish list. The owner is missing too.
  ('d0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000002', null, 'Circe', '', 'declined', '2026-01-01'),
  -- Not a book of this reader.
  ('d0000000-0000-0000-0000-000000000004', 'c0000000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'Dune', 'Please', 'accepted', '2026-01-01');
insert into public.community_posts (id, author_id, text) values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Old post');
insert into public.community_comments (post_id, author_id, text) values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 'Old comment');
insert into public.community_post_likes values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002');
insert into public.notifications (recipient_id, actor_id, type, actor_name, body_prefix) values
  ('a0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 'postLiked', 'Samir Old', ' liked your post.');
insert into public.user_fcm_tokens values
  ('a0000000-0000-0000-0000-000000000001', 'old-token', 'android', now());
