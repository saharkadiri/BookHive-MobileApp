-- Run this in Supabase SQL Editor to add post-like notifications and secure
-- each user's library and notification rows.

-- Remove existing policies on these app-owned tables before installing the
-- owner-only rules below. PostgreSQL combines permissive policies with OR, so
-- leaving a broad old policy in place would defeat the owner checks.
do $$
declare
  existing_policy record;
begin
  for existing_policy in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = any (array[
        'library_entries', 'reading_notes', 'community_post_likes', 'notifications'
      ])
  loop
    execute format(
      'drop policy %I on %I.%I',
      existing_policy.policyname,
      existing_policy.schemaname,
      existing_policy.tablename
    );
  end loop;
end;
$$;

-- Library data belongs to the authenticated owner. The policies are recreated
-- with stable names so this script can be rerun safely.
alter table public.library_entries enable row level security;
create policy library_entries_select_own on public.library_entries
  for select to authenticated using (user_id = (select auth.uid()));
create policy library_entries_insert_own on public.library_entries
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy library_entries_update_own on public.library_entries
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy library_entries_delete_own on public.library_entries
  for delete to authenticated using (user_id = (select auth.uid()));
create unique index if not exists library_entries_user_book_unique
  on public.library_entries (user_id, book_id);

alter table public.reading_notes enable row level security;
create policy reading_notes_select_own on public.reading_notes
  for select to authenticated using (user_id = (select auth.uid()));
create policy reading_notes_insert_own on public.reading_notes
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy reading_notes_update_own on public.reading_notes
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy reading_notes_delete_own on public.reading_notes
  for delete to authenticated using (user_id = (select auth.uid()));

-- The app reads likes to count them, but writes are restricted to the current
-- user's own like row. isLiked is computed against the current auth user.
alter table public.community_post_likes enable row level security;
create policy community_post_likes_read on public.community_post_likes
  for select to authenticated using (true);
create policy community_post_likes_insert_own on public.community_post_likes
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy community_post_likes_delete_own on public.community_post_likes
  for delete to authenticated using (user_id = (select auth.uid()));

-- Notifications are visible and mutable only by their recipient.
alter table public.notifications
  add column if not exists target_post_id uuid
  references public.community_posts(id) on delete cascade;
alter table public.notifications enable row level security;
do $$
declare
  type_constraint record;
begin
  for type_constraint in
    select conname
    from pg_constraint
    where conrelid = 'public.notifications'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%type%'
  loop
    execute format(
      'alter table public.notifications drop constraint %I',
      type_constraint.conname
    );
  end loop;
end;
$$;
alter table public.notifications add constraint notifications_type_check
  check (type = any (array[
    'exchangeAccepted', 'exchangeProposal', 'listingSaved', 'reviewLiked', 'postLiked'
  ]::text[]));

create policy notifications_select_recipient on public.notifications
  for select to authenticated using (recipient_id = (select auth.uid()));
create policy notifications_update_recipient on public.notifications
  for update to authenticated
  using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));
grant select, update on public.notifications to authenticated;

create unique index if not exists notifications_post_like_once
  on public.notifications (recipient_id, actor_id, target_post_id, type)
  where target_post_id is not null;

create or replace function public.notify_post_author_on_like()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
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

drop trigger if exists community_post_like_notification on public.community_post_likes;
create trigger community_post_like_notification
  after insert on public.community_post_likes
  for each row execute function public.notify_post_author_on_like();
