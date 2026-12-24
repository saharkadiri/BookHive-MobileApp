-- Checks a database that had live_layout.sql before the migrations.
-- Changes nothing: everything is rolled back.

begin;

create function pg_temp.check_that(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FAILED: %', what; end if;
  raise notice 'ok - %', what;
end $$;
create function pg_temp.act_as(reader uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', reader, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function pg_temp.error_code(statement text) returns text
language plpgsql as $$
begin
  execute statement;
  return 'no error';
exception when others then
  return sqlstate;
end $$;

select pg_temp.check_that(
  (select count(*) from profiles where id::text like 'a1000000%') = 2
  and (select count(*) from books where id::text like 'b1000000%') = 3
  and (select count(*) from marketplace_listings where id::text like 'c1000000%') = 2
  and (select count(*) from community_posts where id::text like 'e1000000%') = 1
  and (select count(*) from community_comments where post_id::text like 'e1000000%') = 1
  and (select count(*) from community_post_likes where post_id::text like 'e1000000%') = 1
  and (select count(*) from book_reviews where book_id::text like 'b1000000%') = 1
  and (select count(*) from reading_notes where book_id::text like 'b1000000%') = 1
  and (select count(*) from notifications where type = 'postLiked') = 1
  and (select count(*) from user_fcm_tokens where token = 'live-token') = 1
  and (select reread_count from library_entries where book_id::text like 'b1000000%') = 2,
  'every old row is still there');

-- Both the old and the new trigger set the date of a shelf entry. The new one
-- has to decide: only progress counts as reading, a rating does not.
alter table library_entries disable trigger user;
update library_entries set updated_at = '2026-01-01' where book_id::text like 'b1000000%';
alter table library_entries enable trigger user;
update library_entries set personal_rating = 5 where book_id::text like 'b1000000%';
select pg_temp.check_that(
  (select updated_at = '2026-01-01' from library_entries where book_id::text like 'b1000000%'),
  'a rating does not move the last reading date');

-- Sign-up: the old trigger creates the profile, the new one completes it
insert into auth.users (id, email, raw_user_meta_data) values
  ('a1000000-0000-0000-0000-000000000003', 'live.amel2@test.dz',
   '{"full_name":"Amel Live","phone":"0550000003"}'),
  ('a1000000-0000-0000-0000-000000000004', 'live.noname@test.dz', '{}');
select pg_temp.check_that(
  (select username = 'amellive1' and full_name = 'Amel Live' and phone = '0550000003'
   from profiles where id::text like 'a1000000%3')
  and (select username ~ '^reader[0-9]*$' and full_name = 'Reader'
   from profiles where id::text like 'a1000000%4'),
  'both sign-up triggers together give one complete profile');

-- Fix 1: one alert per offer
select pg_temp.act_as('a1000000-0000-0000-0000-000000000002');
select pg_temp.check_that(
  pg_temp.error_code($q$insert into exchange_proposals (listing_id, proposer_id, offered_book_title) values
    ('c1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002', 'Dune')$q$) = 'P0001',
  'a new offer without a book is refused, also with a typed title');
insert into exchange_proposals (id, listing_id, proposer_id, offered_book_id) values
  ('d1000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000001',
   'a1000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000002');
select pg_temp.act_as('a1000000-0000-0000-0000-000000000001');
select respond_to_exchange('d1000000-0000-0000-0000-000000000001', true);
reset role;
select pg_temp.check_that(
  (select array_agg(type || ' ' || actor_name order by type)
     = array['exchangeAccepted Amel Live', 'exchangeProposal Samir Live']
   from notifications where type like 'exchange%'),
  'an offer and its answer send one alert each');
select pg_temp.check_that(
  (select concat(actor_name, body_prefix, primary_bold, middle_text, secondary_bold)
       = 'Samir Live offered Dune for Nedjma' and contact_phone is null
   from notifications where type = 'exchangeProposal')
  and (select contact_phone = '0550000009' from notifications where type = 'exchangeAccepted'),
  'the offer names both books, and phones are shared only once it is accepted');
select pg_temp.check_that(
  to_regprocedure('public.handle_exchange_proposal_notification()') is not null
  and exists (select 1 from pg_trigger where tgname = 'on_auth_user_created'),
  'the old functions and the old sign-up trigger are kept');

-- Fix 3
select pg_temp.check_that(
  (select cover_url = 'https://example.com/nedjma.jpg' and cover_image_url = cover_url
   from books where id::text like 'b1000000%1')
  and (select bool_and(cover_url is null) from books where id::text like 'b1000000%' and title <> 'Nedjma')
  and (select bool_and(updated_at = '2026-01-01') from books where id::text like 'b1000000%'),
  'covers are copied, empty ones are not, and dates stay the same');

-- New books appear at once; books that were waiting keep waiting
insert into books (id, title, author) values
  ('b1000000-0000-0000-0000-000000000009', 'New book', 'New author');
select pg_temp.check_that(
  (select array_agg(moderation_status order by id)
     = array['approved', 'approved', 'pending', 'approved']
   from books where id::text like 'b1000000%'),
  'a new book is approved, and a pending one stays pending');

-- Fix 4
select pg_temp.check_that(
  (select bool_and(attnotnull) from pg_attribute
   where (attrelid::regclass::text, attname) in (
     ('profiles', 'username'), ('profiles', 'bio'), ('profiles', 'updated_at'),
     ('books', 'updated_at'), ('book_reviews', 'updated_at'),
     ('library_entries', 'reread_count'), ('exchange_proposals', 'note'),
     ('exchange_proposals', 'updated_at'), ('community_posts', 'updated_at'),
     ('community_comments', 'updated_at')))
  and (select not bool_or(attnotnull) from pg_attribute
   where (attrelid::regclass::text, attname) in (
     ('exchange_proposals', 'offered_book_title'),
     ('notifications', 'actor_name'), ('notifications', 'body_prefix'))),
  'only the three columns the app leaves empty are no longer required');

-- Fix 5
select pg_temp.check_that(
  not exists (select 1 from pg_policies where schemaname = 'storage'
    and policyname in ('bookhive_public_media_read', 'bookhive_user_media_insert',
      'bookhive_user_media_update', 'bookhive_user_media_delete')),
  'the old file rules are gone');

-- Fix 6
select pg_temp.check_that(
  (select array_agg(indexname::text) = array['profiles_username_ci_unique']
   from pg_indexes where tablename = 'profiles' and indexdef like '%lower(username)%'),
  'the existing username rule is reused');
select pg_temp.check_that(
  (select array_agg(username order by id) = array['amellive', 'samirlive']
   from profiles where id in (
     'a1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002')),
  'old readers have valid usernames');

rollback;
