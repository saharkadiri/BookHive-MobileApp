-- The layout of the live BookHive project, rebuilt from the result of
-- supabase/checks/preflight.sql, with made-up sample rows.
-- For an EMPTY local database only. Never run it on a real project.
--
-- Tables, keys, checks, indexes, triggers, functions and access rules are the
-- real ones. The live project has no book covers and no exchange offers yet.

create table public.profiles (
  id uuid not null,
  avatar_url text,
  bio text not null default ''::text,
  city text,
  created_at timestamp with time zone not null default now(),
  full_name text not null,
  phone text,
  updated_at timestamp with time zone not null default now(),
  username text not null
);
create table public.books (
  id uuid not null default gen_random_uuid(),
  author text not null,
  cover_end_color integer,
  cover_image_url text,
  cover_start_color integer,
  cover_text_color integer,
  created_at timestamp with time zone not null default now(),
  description text not null default ''::text,
  genre text not null,
  language text not null,
  moderation_status text not null default 'pending'::text,
  pages integer,
  published_year integer,
  submitted_by uuid,
  tags text[] not null default '{}'::text[],
  title text not null,
  updated_at timestamp with time zone not null default now()
);
create table public.book_reviews (
  id uuid not null default gen_random_uuid(),
  author_id uuid not null,
  book_id uuid not null,
  comment text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  rating smallint not null,
  updated_at timestamp with time zone not null default now()
);
create table public.library_entries (
  id uuid not null default gen_random_uuid(),
  book_id uuid not null,
  completed_at timestamp with time zone,
  created_at timestamp with time zone not null default now(),
  current_page integer not null default 0,
  custom_total_pages integer,
  personal_rating smallint,
  reread_count integer not null default 0,
  started_at timestamp with time zone,
  status text not null,
  updated_at timestamp with time zone not null default now(),
  user_id uuid not null
);
create table public.reading_notes (
  id uuid not null default gen_random_uuid(),
  book_id uuid not null,
  created_at timestamp with time zone not null default now(),
  page_number integer,
  text text not null,
  updated_at timestamp with time zone not null default now(),
  user_id uuid not null
);
create table public.marketplace_listings (
  id uuid not null default gen_random_uuid(),
  book_format text,
  book_id uuid not null,
  condition text not null,
  created_at timestamp with time zone not null default now(),
  description text not null,
  exchange_note text,
  language text,
  listing_type text not null,
  price_da integer,
  seller_id uuid not null,
  status text not null default 'active'::text,
  updated_at timestamp with time zone not null default now()
);
create table public.exchange_proposals (
  id uuid not null default gen_random_uuid(),
  created_at timestamp with time zone not null default now(),
  listing_id uuid not null,
  note text not null default ''::text,
  offered_book_title text not null,
  owner_id uuid not null,
  proposer_id uuid not null,
  status text not null default 'pending'::text,
  updated_at timestamp with time zone not null default now()
);
create table public.community_posts (
  id uuid not null default gen_random_uuid(),
  author_id uuid not null,
  created_at timestamp with time zone not null default now(),
  is_spoiler boolean not null default false,
  photo_url text,
  tagged_book_id uuid,
  text text not null,
  updated_at timestamp with time zone not null default now()
);
create table public.community_comments (
  id uuid not null default gen_random_uuid(),
  author_id uuid not null,
  created_at timestamp with time zone not null default now(),
  post_id uuid not null,
  text text not null,
  updated_at timestamp with time zone not null default now()
);
create table public.community_post_likes (
  created_at timestamp with time zone not null default now(),
  post_id uuid not null,
  user_id uuid not null
);
create table public.notifications (
  id uuid not null default gen_random_uuid(),
  action_label text,
  actor_id uuid,
  actor_name text not null,
  body_prefix text not null,
  body_suffix text,
  category_tag text,
  contact_phone text,
  created_at timestamp with time zone not null default now(),
  is_read boolean not null default false,
  middle_text text,
  primary_bold text,
  proposal_id uuid,
  proposal_note text,
  recipient_id uuid not null,
  secondary_bold text,
  target_book_id uuid,
  target_listing_id uuid,
  target_post_id uuid,
  type text not null
);
create table public.user_fcm_tokens (
  id uuid not null default gen_random_uuid(),
  platform text not null default 'android'::text,
  token text not null,
  updated_at timestamp with time zone not null default now(),
  user_id uuid not null
);
create table public.device_tokens (
  id uuid not null default gen_random_uuid(),
  created_at timestamp with time zone not null default now(),
  last_seen_at timestamp with time zone not null default now(),
  platform text not null,
  token text not null,
  updated_at timestamp with time zone not null default now(),
  user_id uuid not null
);
alter table public.profiles add constraint profiles_pkey
  PRIMARY KEY (id);
alter table public.books add constraint books_pkey
  PRIMARY KEY (id);
alter table public.book_reviews add constraint book_reviews_book_id_author_id_key
  UNIQUE (book_id, author_id);
alter table public.book_reviews add constraint book_reviews_pkey
  PRIMARY KEY (id);
alter table public.library_entries add constraint library_entries_pkey
  PRIMARY KEY (id);
alter table public.library_entries add constraint library_entries_user_id_book_id_key
  UNIQUE (user_id, book_id);
alter table public.reading_notes add constraint reading_notes_pkey
  PRIMARY KEY (id);
alter table public.marketplace_listings add constraint marketplace_listings_pkey
  PRIMARY KEY (id);
alter table public.exchange_proposals add constraint exchange_proposals_pkey
  PRIMARY KEY (id);
alter table public.community_posts add constraint community_posts_pkey
  PRIMARY KEY (id);
alter table public.community_comments add constraint community_comments_pkey
  PRIMARY KEY (id);
alter table public.community_post_likes add constraint community_post_likes_pkey
  PRIMARY KEY (post_id, user_id);
alter table public.notifications add constraint notifications_pkey
  PRIMARY KEY (id);
alter table public.user_fcm_tokens add constraint user_fcm_tokens_pkey
  PRIMARY KEY (id);
alter table public.user_fcm_tokens add constraint user_fcm_tokens_user_id_token_key
  UNIQUE (user_id, token);
alter table public.device_tokens add constraint device_tokens_pkey
  PRIMARY KEY (id);
alter table public.device_tokens add constraint device_tokens_token_key
  UNIQUE (token);
alter table public.books add constraint books_moderation_status_check
  CHECK ((moderation_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));
alter table public.books add constraint books_pages_check
  CHECK (((pages IS NULL) OR (pages > 0)));
alter table public.book_reviews add constraint book_reviews_rating_check
  CHECK (((rating >= 1) AND (rating <= 5)));
alter table public.library_entries add constraint library_entries_current_page_check
  CHECK ((current_page >= 0));
alter table public.library_entries add constraint library_entries_custom_total_pages_check
  CHECK (((custom_total_pages IS NULL) OR (custom_total_pages > 0)));
alter table public.library_entries add constraint library_entries_personal_rating_check
  CHECK (((personal_rating IS NULL) OR ((personal_rating >= 1) AND (personal_rating <= 5))));
alter table public.library_entries add constraint library_entries_reread_count_check
  CHECK ((reread_count >= 0));
alter table public.library_entries add constraint library_entries_status_check
  CHECK ((status = ANY (ARRAY['want_to_read'::text, 'currently_reading'::text, 'completed'::text, 'abandoned'::text])));
alter table public.reading_notes add constraint reading_notes_page_number_check
  CHECK (((page_number IS NULL) OR (page_number >= 0)));
alter table public.marketplace_listings add constraint marketplace_listings_listing_type_check
  CHECK ((listing_type = ANY (ARRAY['sale'::text, 'exchange'::text])));
alter table public.marketplace_listings add constraint marketplace_listings_price_da_check
  CHECK (((price_da IS NULL) OR (price_da >= 0)));
alter table public.marketplace_listings add constraint marketplace_listings_status_check
  CHECK ((status = ANY (ARRAY['active'::text, 'sold'::text, 'withdrawn'::text])));
alter table public.exchange_proposals add constraint exchange_proposals_status_check
  CHECK ((status = ANY (ARRAY['pending'::text, 'accepted'::text, 'declined'::text])));
alter table public.notifications add constraint notifications_type_check
  CHECK ((type = ANY (ARRAY['exchangeAccepted'::text, 'exchangeProposal'::text, 'listingSaved'::text, 'reviewLiked'::text, 'postLiked'::text])));
alter table public.device_tokens add constraint device_tokens_platform_check
  CHECK ((platform = ANY (ARRAY['android'::text, 'ios'::text, 'web'::text])));
alter table public.profiles add constraint profiles_id_fkey
  FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.books add constraint books_submitted_by_fkey
  FOREIGN KEY (submitted_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
alter table public.book_reviews add constraint book_reviews_author_id_fkey
  FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.book_reviews add constraint book_reviews_book_id_fkey
  FOREIGN KEY (book_id) REFERENCES public.books(id) ON DELETE CASCADE;
alter table public.library_entries add constraint library_entries_book_id_fkey
  FOREIGN KEY (book_id) REFERENCES public.books(id) ON DELETE CASCADE;
alter table public.library_entries add constraint library_entries_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.reading_notes add constraint reading_notes_library_entry_fkey
  FOREIGN KEY (user_id, book_id) REFERENCES public.library_entries(user_id, book_id) ON DELETE CASCADE NOT VALID;
alter table public.marketplace_listings add constraint marketplace_listings_book_id_fkey
  FOREIGN KEY (book_id) REFERENCES public.books(id);
alter table public.marketplace_listings add constraint marketplace_listings_seller_id_fkey
  FOREIGN KEY (seller_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.exchange_proposals add constraint exchange_proposals_listing_id_fkey
  FOREIGN KEY (listing_id) REFERENCES public.marketplace_listings(id) ON DELETE CASCADE;
alter table public.exchange_proposals add constraint exchange_proposals_owner_id_fkey
  FOREIGN KEY (owner_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.exchange_proposals add constraint exchange_proposals_proposer_id_fkey
  FOREIGN KEY (proposer_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.community_posts add constraint community_posts_author_id_fkey
  FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.community_posts add constraint community_posts_tagged_book_id_fkey
  FOREIGN KEY (tagged_book_id) REFERENCES public.books(id) ON DELETE SET NULL;
alter table public.community_comments add constraint community_comments_author_id_fkey
  FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.community_comments add constraint community_comments_post_id_fkey
  FOREIGN KEY (post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;
alter table public.community_post_likes add constraint community_post_likes_post_id_fkey
  FOREIGN KEY (post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;
alter table public.community_post_likes add constraint community_post_likes_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.notifications add constraint notifications_actor_id_fkey
  FOREIGN KEY (actor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
alter table public.notifications add constraint notifications_proposal_id_fkey
  FOREIGN KEY (proposal_id) REFERENCES public.exchange_proposals(id) ON DELETE CASCADE;
alter table public.notifications add constraint notifications_recipient_id_fkey
  FOREIGN KEY (recipient_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.notifications add constraint notifications_target_book_id_fkey
  FOREIGN KEY (target_book_id) REFERENCES public.books(id) ON DELETE SET NULL;
alter table public.notifications add constraint notifications_target_listing_id_fkey
  FOREIGN KEY (target_listing_id) REFERENCES public.marketplace_listings(id) ON DELETE SET NULL;
alter table public.notifications add constraint notifications_target_post_id_fkey
  FOREIGN KEY (target_post_id) REFERENCES public.community_posts(id) ON DELETE CASCADE;
alter table public.user_fcm_tokens add constraint user_fcm_tokens_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table public.device_tokens add constraint device_tokens_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

CREATE INDEX book_reviews_book_created_idx
  ON public.book_reviews USING btree (book_id, created_at DESC);
CREATE INDEX books_approved_title_idx
  ON public.books USING btree (title) WHERE (moderation_status = 'approved'::text);
CREATE INDEX books_status_title_idx
  ON public.books USING btree (moderation_status, lower(title));
CREATE INDEX community_comments_post_created_idx
  ON public.community_comments USING btree (post_id, created_at);
CREATE INDEX community_post_likes_user_idx
  ON public.community_post_likes USING btree (user_id);
CREATE INDEX community_posts_created_idx
  ON public.community_posts USING btree (created_at DESC);
CREATE INDEX device_tokens_user_idx
  ON public.device_tokens USING btree (user_id);
CREATE UNIQUE INDEX library_entries_user_book_uidx
  ON public.library_entries USING btree (user_id, book_id);
CREATE UNIQUE INDEX library_entries_user_book_unique
  ON public.library_entries USING btree (user_id, book_id);
CREATE INDEX library_entries_user_idx
  ON public.library_entries USING btree (user_id);
CREATE INDEX marketplace_listings_active_created_idx
  ON public.marketplace_listings USING btree (created_at DESC) WHERE (status = 'active'::text);
CREATE UNIQUE INDEX marketplace_listings_active_seller_book_uidx
  ON public.marketplace_listings USING btree (seller_id, book_id) WHERE (status = 'active'::text);
CREATE INDEX marketplace_listings_seller_created_idx
  ON public.marketplace_listings USING btree (seller_id, created_at DESC);
CREATE INDEX marketplace_listings_seller_idx
  ON public.marketplace_listings USING btree (seller_id);
CREATE INDEX marketplace_listings_status_created_idx
  ON public.marketplace_listings USING btree (status, created_at DESC);
CREATE UNIQUE INDEX notifications_post_like_once
  ON public.notifications USING btree (recipient_id, actor_id, target_post_id, type) WHERE (target_post_id IS NOT NULL);
CREATE UNIQUE INDEX profiles_username_ci_unique
  ON public.profiles USING btree (lower(username));
CREATE INDEX reading_notes_owner_book_idx
  ON public.reading_notes USING btree (user_id, book_id);

-- The real code. The preflight result does not show a search_path setting, so
-- "public" is an assumption. The code names every table with its schema.
create function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
create function public.handle_new_auth_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, full_name)
  values (
    new.id,
    'reader_' || replace(new.id::text, '-', ''),
    coalesce(
      nullif(new.raw_user_meta_data ->> 'full_name', ''),
      'Reader'
    )
  );

  return new;
end;
$$;
create function public.notify_post_author_on_like() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  post_owner uuid;
  liker_name text;
begin
  select p.author_id, coalesce(profile.full_name, 'A reader')
    into post_owner, liker_name
    from public.community_posts p
    left join public.profiles profile on profile.id = new.user_id
    where p.id = new.post_id;

  if post_owner is null or post_owner = new.user_id then
    return new;
  end if;

  insert into public.notifications (
    recipient_id, actor_id, type, actor_name, body_prefix, target_post_id, is_read
  ) values (
    post_owner, new.user_id, 'postLiked', liker_name,
    ' liked your post.', new.post_id, false
  )
  on conflict (recipient_id, actor_id, target_post_id, type)
    where target_post_id is not null
  do update set
    actor_name = excluded.actor_name,
    body_prefix = excluded.body_prefix,
    is_read = false,
    created_at = now();

  return new;
end;
$$;
create function public.handle_exchange_proposal_notification() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_actor_name text;
  v_actor_phone text;
  v_book_id uuid;
  v_book_title text;
begin
  select l.book_id, b.title
    into v_book_id, v_book_title
  from public.marketplace_listings l
  join public.books b on b.id = l.book_id
  where l.id = new.listing_id;

  if tg_op = 'INSERT' then
    select coalesce(nullif(full_name, ''), username, 'A reader'), phone
      into v_actor_name, v_actor_phone
    from public.profiles
    where id = new.proposer_id;

    insert into public.notifications (
      recipient_id, actor_id, type, actor_name, body_prefix,
      primary_bold, middle_text, secondary_bold,
      category_tag, action_label, contact_phone,
      target_book_id, target_listing_id, proposal_id, proposal_note
    ) values (
      new.owner_id, new.proposer_id, 'exchangeProposal', v_actor_name,
      ' offered ', new.offered_book_title, ' for ', v_book_title,
      'PROPOSAL', 'Review swap proposal', v_actor_phone,
      v_book_id, new.listing_id, new.id, nullif(new.note, '')
    );
  elsif tg_op = 'UPDATE' and old.status <> 'accepted' and new.status = 'accepted' then
    select coalesce(nullif(full_name, ''), username, 'A reader'), phone
      into v_actor_name, v_actor_phone
    from public.profiles
    where id = new.owner_id;

    insert into public.notifications (
      recipient_id, actor_id, type, actor_name, body_prefix,
      primary_bold, middle_text, secondary_bold,
      category_tag, action_label, contact_phone,
      target_book_id, target_listing_id, proposal_id, proposal_note
    ) values (
      new.proposer_id, new.owner_id, 'exchangeAccepted', v_actor_name,
      ' accepted your swap: ', new.offered_book_title, ' for ', v_book_title,
      'CONTACT',
      case when v_actor_phone is not null and v_actor_phone <> '' then 'Tap to copy phone' else null end,
      v_actor_phone,
      v_book_id, new.listing_id, new.id, null
    );
  end if;

  return new;
end;
$$;

CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();
CREATE TRIGGER book_reviews_set_updated_at BEFORE UPDATE ON public.book_reviews
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER books_set_updated_at BEFORE UPDATE ON public.books
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER community_comments_set_updated_at BEFORE UPDATE ON public.community_comments
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER community_post_like_notification AFTER INSERT ON public.community_post_likes
  FOR EACH ROW EXECUTE FUNCTION public.notify_post_author_on_like();
CREATE TRIGGER community_posts_set_updated_at BEFORE UPDATE ON public.community_posts
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER device_tokens_set_updated_at BEFORE UPDATE ON public.device_tokens
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_exchange_proposal_notification AFTER INSERT OR UPDATE OF status ON public.exchange_proposals
  FOR EACH ROW EXECUTE FUNCTION public.handle_exchange_proposal_notification();
CREATE TRIGGER library_entries_set_updated_at BEFORE UPDATE ON public.library_entries
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER marketplace_listings_set_updated_at BEFORE UPDATE ON public.marketplace_listings
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER profiles_set_updated_at BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER reading_notes_set_updated_at BEFORE UPDATE ON public.reading_notes
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

create view public.marketplace_seller_contacts as
SELECT l.id AS listing_id,
    l.seller_id,
    p.phone
   FROM (public.marketplace_listings l
     JOIN public.profiles p ON ((p.id = l.seller_id)))
  WHERE ((l.status = 'active'::text) AND (p.phone IS NOT NULL) AND (btrim(p.phone) <> ''::text));
create view public.public_profiles as
SELECT id,
    username,
    full_name,
    city,
    avatar_url
   FROM public.profiles;

alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.book_reviews enable row level security;
alter table public.library_entries enable row level security;
alter table public.reading_notes enable row level security;
alter table public.marketplace_listings enable row level security;
alter table public.exchange_proposals enable row level security;
alter table public.community_posts enable row level security;
alter table public.community_comments enable row level security;
alter table public.community_post_likes enable row level security;
alter table public.notifications enable row level security;
alter table public.user_fcm_tokens enable row level security;
alter table public.device_tokens enable row level security;

create policy "book_reviews_delete_own" on public.book_reviews for delete to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)));
create policy "book_reviews_insert_own" on public.book_reviews for insert to authenticated
  with check ((author_id = ( SELECT auth.uid() AS uid)));
create policy "book_reviews_select_authenticated" on public.book_reviews for select to authenticated
  using (true);
create policy "book_reviews_update_own" on public.book_reviews for update to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)))
  with check ((author_id = ( SELECT auth.uid() AS uid)));
create policy "books_delete_own" on public.books for delete to authenticated
  using ((submitted_by = ( SELECT auth.uid() AS uid)));
create policy "books_insert_own" on public.books for insert to authenticated
  with check ((submitted_by = ( SELECT auth.uid() AS uid)));
create policy "books_select_approved_or_own" on public.books for select to authenticated
  using (((moderation_status = 'approved'::text) OR (submitted_by = ( SELECT auth.uid() AS uid))));
create policy "books_update_own" on public.books for update to authenticated
  using ((submitted_by = ( SELECT auth.uid() AS uid)))
  with check ((submitted_by = ( SELECT auth.uid() AS uid)));
create policy "community_comments_delete_own" on public.community_comments for delete to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)));
create policy "community_comments_insert_own" on public.community_comments for insert to authenticated
  with check (((author_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.community_posts post
  WHERE (post.id = community_comments.post_id)))));
create policy "community_comments_select_authenticated" on public.community_comments for select to authenticated
  using (true);
create policy "community_comments_update_own" on public.community_comments for update to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)))
  with check ((author_id = ( SELECT auth.uid() AS uid)));
create policy "community_post_likes_delete_own" on public.community_post_likes for delete to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "community_post_likes_insert_own" on public.community_post_likes for insert to authenticated
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "community_post_likes_read" on public.community_post_likes for select to authenticated
  using (true);
create policy "community_posts_delete_own" on public.community_posts for delete to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)));
create policy "community_posts_insert_own" on public.community_posts for insert to authenticated
  with check ((author_id = ( SELECT auth.uid() AS uid)));
create policy "community_posts_select_authenticated" on public.community_posts for select to authenticated
  using (true);
create policy "community_posts_update_own" on public.community_posts for update to authenticated
  using ((author_id = ( SELECT auth.uid() AS uid)))
  with check ((author_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_delete_own" on public.device_tokens for delete to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_insert_own" on public.device_tokens for insert to authenticated
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_select_own" on public.device_tokens for select to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "device_tokens_update_own" on public.device_tokens for update to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)))
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "Owners can respond to exchange proposals" on public.exchange_proposals for update to public
  using ((auth.uid() = owner_id))
  with check ((auth.uid() = owner_id));
create policy "Participants can view exchange proposals" on public.exchange_proposals for select to public
  using (((auth.uid() = proposer_id) OR (auth.uid() = owner_id)));
create policy "Users can create exchange proposals" on public.exchange_proposals for insert to public
  with check (((auth.uid() = proposer_id) AND (proposer_id <> owner_id)));
create policy "library_entries_delete_own" on public.library_entries for delete to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "library_entries_insert_own" on public.library_entries for insert to authenticated
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "library_entries_select_own" on public.library_entries for select to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "library_entries_update_own" on public.library_entries for update to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)))
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "marketplace_listings_delete_own" on public.marketplace_listings for delete to authenticated
  using ((seller_id = ( SELECT auth.uid() AS uid)));
create policy "marketplace_listings_insert_own" on public.marketplace_listings for insert to authenticated
  with check ((seller_id = ( SELECT auth.uid() AS uid)));
create policy "marketplace_listings_select_active_or_own" on public.marketplace_listings for select to authenticated
  using (((status = 'active'::text) OR (seller_id = ( SELECT auth.uid() AS uid))));
create policy "marketplace_listings_update_own" on public.marketplace_listings for update to authenticated
  using ((seller_id = ( SELECT auth.uid() AS uid)))
  with check ((seller_id = ( SELECT auth.uid() AS uid)));
create policy "notifications_select_recipient" on public.notifications for select to authenticated
  using ((recipient_id = ( SELECT auth.uid() AS uid)));
create policy "notifications_update_recipient" on public.notifications for update to authenticated
  using ((recipient_id = ( SELECT auth.uid() AS uid)))
  with check ((recipient_id = ( SELECT auth.uid() AS uid)));
create policy "profiles_insert_own" on public.profiles for insert to authenticated
  with check ((id = ( SELECT auth.uid() AS uid)));
create policy "profiles_select_own" on public.profiles for select to authenticated
  using ((id = ( SELECT auth.uid() AS uid)));
create policy "profiles_update_own" on public.profiles for update to authenticated
  using ((id = ( SELECT auth.uid() AS uid)))
  with check ((id = ( SELECT auth.uid() AS uid)));
create policy "reading_notes_delete_own" on public.reading_notes for delete to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "reading_notes_insert_own" on public.reading_notes for insert to authenticated
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "reading_notes_select_own" on public.reading_notes for select to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)));
create policy "reading_notes_update_own" on public.reading_notes for update to authenticated
  using ((user_id = ( SELECT auth.uid() AS uid)))
  with check ((user_id = ( SELECT auth.uid() AS uid)));
create policy "Users manage own FCM tokens" on public.user_fcm_tokens for all to public
  using ((auth.uid() = user_id))
  with check ((auth.uid() = user_id));
create policy "bookhive_public_media_read" on storage.objects for select to public
  using ((bucket_id = ANY (ARRAY['profile-avatars'::text, 'community-post-media'::text])));
create policy "bookhive_user_media_delete" on storage.objects for delete to authenticated
  using (((bucket_id = ANY (ARRAY['profile-avatars'::text, 'community-post-media'::text])) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));
create policy "bookhive_user_media_insert" on storage.objects for insert to authenticated
  with check (((bucket_id = ANY (ARRAY['profile-avatars'::text, 'community-post-media'::text])) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));
create policy "bookhive_user_media_update" on storage.objects for update to authenticated
  using (((bucket_id = ANY (ARRAY['profile-avatars'::text, 'community-post-media'::text])) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)))
  with check (((bucket_id = ANY (ARRAY['profile-avatars'::text, 'community-post-media'::text])) AND ((storage.foldername(name))[1] = (( SELECT auth.uid() AS uid))::text)));

insert into storage.buckets (id, name, public) values
  ('profile-avatars', 'profile-avatars', true),
  ('community-post-media', 'community-post-media', true);

-- Sample rows
insert into auth.users (id, email, raw_user_meta_data) values
  ('a1000000-0000-0000-0000-000000000001', 'live.amel@test.dz', '{"full_name":"Amel Live"}'),
  ('a1000000-0000-0000-0000-000000000002', 'live.samir@test.dz', '{"full_name":"Samir Live"}');
update public.profiles set phone = '0550000009';
insert into public.books
  (id, title, author, genre, language, moderation_status, submitted_by, cover_image_url, updated_at) values
  ('b1000000-0000-0000-0000-000000000001', 'Nedjma', 'Kateb Yacine', 'Classics', 'French', 'approved',
   null, 'https://example.com/nedjma.jpg', '2026-01-01'),
  ('b1000000-0000-0000-0000-000000000002', 'Dune', 'Frank Herbert', 'Fantasy', 'English', 'approved',
   null, null, '2026-01-01'),
  ('b1000000-0000-0000-0000-000000000003', 'Circe', 'Madeline Miller', 'Fantasy', 'English', 'pending',
   'a1000000-0000-0000-0000-000000000002', '', '2026-01-01');
insert into public.library_entries (user_id, book_id, status, reread_count) values
  ('a1000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000002', 'completed', 2);
insert into public.reading_notes (user_id, book_id, text) values
  ('a1000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000002', 'Old note');
insert into public.book_reviews (book_id, author_id, rating) values
  ('b1000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000002', 4);
insert into public.marketplace_listings
  (id, book_id, seller_id, description, condition, listing_type, price_da) values
  ('c1000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000001',
   'a1000000-0000-0000-0000-000000000001', '', 'Good', 'exchange', null),
  ('c1000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000002',
   'a1000000-0000-0000-0000-000000000001', '', 'Good', 'sale', 900);
insert into public.community_posts (id, author_id, text) values
  ('e1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'Old post');
insert into public.community_comments (post_id, author_id, text) values
  ('e1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002', 'Old comment');
insert into public.community_post_likes (post_id, user_id) values
  ('e1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002');
insert into public.user_fcm_tokens (user_id, token) values
  ('a1000000-0000-0000-0000-000000000001', 'live-token');
insert into storage.objects (bucket_id, name) values
  ('profile-avatars', 'a1000000-0000-0000-0000-000000000001/avatar.png');
