-- Checks the BookHive rules on a database that has the migrations.
-- Everything is rolled back. Run against a local or staging database:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/bookhive_test.sql

begin;

create function pg_temp.act_as(reader uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', reader, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function pg_temp.check_that(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FAILED: %', what; end if;
  raise notice 'ok - %', what;
end $$;
create function pg_temp.is_refused(statement text) returns boolean
language plpgsql as $$
begin
  execute statement;
  return false;
exception when others then
  return true;
end $$;
create function pg_temp.changed_rows(statement text) returns integer
language plpgsql as $$
declare n integer;
begin
  execute statement;
  get diagnostics n = row_count;
  return n;
end $$;
create function pg_temp.error_code(statement text) returns text
language plpgsql as $$
begin
  execute statement;
  return 'no error';
exception when others then
  return sqlstate;
end $$;

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'lina@test.dz',
   '{"full_name":"Lina Noui","phone":"0550000001"}'),
  ('00000000-0000-0000-0000-00000000000b', 'nina@test.dz',
   '{"full_name":"Nina Patel","phone":"0550000002"}'),
  ('00000000-0000-0000-0000-00000000000c', 'lina2@test.dz',
   '{"full_name":"Lina Noui"}');

select pg_temp.check_that(
  (select username from profiles where id::text like '%0a') = 'linanoui'
  and (select username from profiles where id::text like '%0c') = 'linanoui1',
  'two readers with the same name get different usernames');
select pg_temp.check_that(
  (select phone from profiles where id::text like '%0a') = '0550000001',
  'the phone number given at sign-up is kept');

update profiles set username = 'lina' where id::text like '%0a';
select pg_temp.check_that(
  pg_temp.error_code($q$update profiles set username = 'Lina' where id::text like '%0c'$q$) = '23505'
  and pg_temp.error_code($q$update profiles set username = 'lina' where id::text like '%0c'$q$) = '23505',
  'Lina and lina cannot both exist');
update profiles set username = 'Lina' where id::text like '%0a';
select pg_temp.check_that(
  pg_temp.error_code($q$update profiles set username = 'lina' where id::text like '%0c'$q$) = '23505',
  'lina cannot join when Lina exists');
update profiles set username = 'linanoui' where id::text like '%0a';

-- Lina adds books and reads
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
insert into books (id, title, author, submitted_by, pages) values
  ('10000000-0000-0000-0000-000000000001', 'Yellowface', 'R. F. Kuang',
   '00000000-0000-0000-0000-00000000000a', 336),
  ('10000000-0000-0000-0000-000000000002', 'The Bee Sting', 'Paul Murray',
   '00000000-0000-0000-0000-00000000000a', 656);
select pg_temp.check_that(
  (select count(*) from profiles) = 1, 'a reader sees only their own private profile');
select pg_temp.check_that(
  (select count(*) from public_profiles) = 3, 'every public profile is visible');
select pg_temp.check_that(
  pg_temp.is_refused($q$insert into books (title, author, submitted_by)
    values ('X', 'Y', '00000000-0000-0000-0000-00000000000b')$q$),
  'a book cannot be submitted in another reader''s name');

insert into library_entries (user_id, book_id, status, current_page) values
  ('00000000-0000-0000-0000-00000000000a',
   '10000000-0000-0000-0000-000000000001', 'currently_reading', 1);
insert into reading_notes (user_id, book_id, text, page_number) values
  ('00000000-0000-0000-0000-00000000000a',
   '10000000-0000-0000-0000-000000000001', 'private thought', 3);
insert into reading_notes (user_id, book_id, text, page_number, is_shared) values
  ('00000000-0000-0000-0000-00000000000a',
   '10000000-0000-0000-0000-000000000001', 'shared quote', 4, true);
insert into book_reviews (book_id, author_id, rating, comment) values
  ('10000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-00000000000a', 5, 'Sharp.');
insert into book_reviews (book_id, author_id, rating) values
  ('10000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-00000000000a', 3)
  on conflict (book_id, author_id) do update set rating = excluded.rating;
select pg_temp.check_that(
  (select rating = 3 and comment = 'Sharp.' from book_reviews),
  'changing the stars keeps the written comment');
select pg_temp.check_that(
  (select personal_rating = 3 and started_at is not null from library_entries),
  'the rating reaches the shelf and the start date is set');

update library_entries set status = 'completed', current_page = 336;
reset role;
alter table library_entries disable trigger user;
update library_entries set completed_at = '2026-01-15';
alter table library_entries enable trigger user;
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
update library_entries set current_page = 330, completed_at = now();
select pg_temp.check_that(
  (select completed_at::date = '2026-01-15' from library_entries),
  'editing a finished book keeps its finish date');
insert into library_entries (user_id, book_id, status) values
  ('00000000-0000-0000-0000-00000000000a',
   '10000000-0000-0000-0000-000000000002', 'want_to_read');

-- Nina
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select pg_temp.check_that(
  (select count(*) from library_entries) = 0, 'shelves are private');
select pg_temp.check_that(
  (select array_agg(text) from reading_notes) = array['shared quote'],
  'only shared notes are visible to others');
select pg_temp.check_that(
  (select books_read from public_profiles where id::text like '%0a') = 1,
  'the public profile counts finished books');
select pg_temp.check_that(
  pg_temp.changed_rows($q$update book_reviews set rating = 1$q$) = 0,
  'nobody can edit another reader''s review');

insert into marketplace_listings (id, book_id, seller_id, listing_type, price_da) values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002',
   '00000000-0000-0000-0000-00000000000b', 'sale', 1800);
insert into marketplace_listings (id, book_id, seller_id, listing_type, exchange_note) values
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002',
   '00000000-0000-0000-0000-00000000000b', 'exchange', 'Looking for fantasy');
select pg_temp.check_that(
  pg_temp.error_code($q$insert into marketplace_listings (book_id, seller_id, listing_type)
    values ('10000000-0000-0000-0000-000000000002',
            '00000000-0000-0000-0000-00000000000b', 'sale')$q$) = '23505'
  and pg_temp.error_code($q$insert into marketplace_listings (book_id, seller_id, listing_type)
    values ('10000000-0000-0000-0000-000000000002',
            '00000000-0000-0000-0000-00000000000b', 'exchange')$q$) = '23505',
  'a book is listed both ways, but not twice the same way');
insert into marketplace_listings (id, book_id, seller_id, listing_type, status) values
  ('20000000-0000-0000-0000-000000000009', '10000000-0000-0000-0000-000000000002',
   '00000000-0000-0000-0000-00000000000b', 'sale', 'sold');
select pg_temp.check_that(
  pg_temp.error_code($q$update marketplace_listings set status = 'active'
    where id::text like '20000000%9'$q$) = '23505',
  'a sold listing cannot become active next to another one');
delete from marketplace_listings where id::text like '20000000%9';
insert into book_reviews (book_id, author_id, rating, comment) values
  ('10000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-00000000000b', 4, 'Clever.');
insert into review_likes (review_id, user_id)
  select id, '00000000-0000-0000-0000-00000000000b' from book_reviews
  where author_id::text like '%0a';

-- Lina gets the alerts
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select pg_temp.check_that(
  (select array_agg(type order by type) from notifications)
    = array['bookCommented', 'reviewLiked', 'wishlistForSale'],
  'wish-list, review-like and book-comment alerts arrive');
select pg_temp.check_that(
  (select phone from marketplace_seller_contacts
     where listing_id::text like '%1') = '0550000002'
  and (select count(*) from marketplace_seller_contacts) = 1,
  'the phone is shown for the sale and hidden for the exchange');
select pg_temp.check_that(
  pg_temp.is_refused($q$insert into notifications (recipient_id, type)
    values ('00000000-0000-0000-0000-00000000000b', 'postLiked')$q$),
  'alerts cannot be forged');

-- Exchange
insert into marketplace_listings (id, book_id, seller_id, listing_type) values
  ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-00000000000a', 'exchange');
insert into exchange_proposals
  (id, listing_id, proposer_id, offered_book_id, offered_listing_id, message, status) values
  ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002',
   '00000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-000000000001',
   '20000000-0000-0000-0000-000000000003', 'Swap?', 'accepted');
select pg_temp.check_that(
  (select status = 'pending' and owner_id::text like '%0b' from exchange_proposals),
  'a proposal always starts pending and goes to the listing owner');
select pg_temp.check_that(
  pg_temp.is_refused($q$insert into exchange_proposals
    (listing_id, proposer_id, offered_book_id) values
    ('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000a',
     '10000000-0000-0000-0000-000000000001')$q$),
  'the same reader cannot propose twice while one is pending');
select pg_temp.check_that(
  pg_temp.is_refused($q$insert into exchange_proposals
    (listing_id, proposer_id, offered_book_id) values
    ('20000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-00000000000a',
     '10000000-0000-0000-0000-000000000001')$q$),
  'nobody can propose on their own listing');
select pg_temp.check_that(
  pg_temp.is_refused($q$select respond_to_exchange(
    '30000000-0000-0000-0000-000000000001', true)$q$),
  'the proposer cannot accept their own offer');
select pg_temp.check_that(
  exchange_contact('30000000-0000-0000-0000-000000000001') is null,
  'no phone number before the swap is accepted');

select pg_temp.act_as('00000000-0000-0000-0000-00000000000c');
insert into exchange_proposals (listing_id, proposer_id, offered_book_id) values
  ('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000c',
   '10000000-0000-0000-0000-000000000001');
select pg_temp.check_that(
  (select count(*) from exchange_proposals) = 1,
  'readers see only the proposals they are part of');

select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select respond_to_exchange('30000000-0000-0000-0000-000000000001', true);
select pg_temp.check_that(
  (select count(*) from marketplace_listings where status = 'reserved') = 2,
  'accepting reserves both books');
select pg_temp.check_that(
  (select count(*) from exchange_proposals where status = 'declined') = 1,
  'other offers on the book are declined');
select pg_temp.check_that(
  exchange_contact('30000000-0000-0000-0000-000000000001') = '0550000001',
  'the owner now sees the proposer''s phone');
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select pg_temp.check_that(
  (select contact_phone from notifications where type = 'exchangeAccepted') = '0550000002',
  'the proposer is told, with the owner''s phone');

-- Community
insert into community_posts (id, author_id, text) values
  ('40000000-0000-0000-0000-000000000001',
   '00000000-0000-0000-0000-00000000000a', 'Hello hive');
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
insert into community_comments (post_id, author_id, text) values
  ('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b', 'one'),
  ('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b', 'two');
insert into community_post_likes (post_id, user_id) values
  ('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b');
insert into community_post_reports (post_id, reporter_id, reason) values
  ('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b', 'spam');
select pg_temp.check_that(
  pg_temp.changed_rows($q$delete from community_posts$q$) = 0,
  'nobody can delete another reader''s post');
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select pg_temp.check_that(
  (select count(*) from notifications where type = 'postCommented') = 2
  and (select count(*) from notifications where type = 'postLiked') = 1,
  'comments and likes on a post alert its author');
select pg_temp.check_that(
  (select count(*) from community_post_reports) = 0,
  'the author cannot see who reported the post');

-- Packages
insert into package_orders (user_id, package, months, total_dzd, status) values
  ('00000000-0000-0000-0000-00000000000a', 'plus', 3, 1, 'active');
select pg_temp.check_that(
  (select status = 'pending' and total_dzd = 1350 from package_orders),
  'the price and status of an order come from the server');
select pg_temp.check_that(
  pg_temp.is_refused($q$update package_orders set status = 'active'$q$)
  and pg_temp.is_refused($q$update package_orders set total_dzd = 1$q$),
  'a reader cannot activate or reprice an order');
select pg_temp.check_that(
  pg_temp.is_refused($q$select activate_package_order(id) from package_orders$q$),
  'only the team can activate an order');
reset role;
select activate_package_order(id) from package_orders;
select pg_temp.check_that(
  (select is_boosted and not is_advertiser from seller_packages),
  'an activated Plus package boosts the seller');

-- Reminders and shop reviews
alter table library_entries disable trigger user;
update library_entries set status = 'currently_reading', updated_at = now() - interval '5 days'
  where book_id::text like '%1';
alter table library_entries enable trigger user;
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select pg_temp.check_that(
  refresh_reading_reminders() = 1 and refresh_reading_reminders() = 0,
  'one reading reminder, not repeated');
insert into seller_reviews (seller_id, reviewer_id, rating, comment) values
  ('00000000-0000-0000-0000-00000000000b',
   '00000000-0000-0000-0000-00000000000a', 5, 'Fast.');
select pg_temp.check_that(
  (select seller_rating = 5 and seller_review_count = 1 and response_rate = 100
     from public_profiles where id::text like '%0b'),
  'shop rating and response rate are calculated');
select pg_temp.check_that(
  pg_temp.is_refused($q$insert into seller_reviews (seller_id, reviewer_id, rating)
    values ('00000000-0000-0000-0000-00000000000a',
            '00000000-0000-0000-0000-00000000000a', 5)$q$),
  'nobody can review their own shop');

-- Files. One broad rule left over from an older layout must not open the
-- folders of other readers.
reset role;
create policy left_over_rule on storage.objects for all to public
  using (true) with check (true);
-- Supabase refuses direct deletes without this. It lasts until the rollback.
select set_config('storage.allow_delete_query', 'true', true);
create function pg_temp.check_folders(who text) returns void
language plpgsql as $$
declare
  bucket text;
begin
  foreach bucket in array array['profile-avatars', 'community-post-media', 'listing-photos'] loop
    perform pg_temp.check_that(
      pg_temp.is_refused(format('insert into storage.objects (bucket_id, name) values
        (%L, ''00000000-0000-0000-0000-00000000000a/new.png'')', bucket))
      and pg_temp.is_refused(format('insert into storage.objects (bucket_id, name) values
        (%L, ''loose.png'')', bucket))
      and pg_temp.changed_rows(format('update storage.objects set name = name
        where bucket_id = %L and name like ''%%0a/%%''', bucket)) = 0
      and pg_temp.changed_rows(format('delete from storage.objects
        where bucket_id = %L and name like ''%%0a/%%''', bucket)) = 0,
      who || ' cannot upload, replace or delete another reader''s files: ' || bucket);
  end loop;
end $$;
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
insert into storage.objects (bucket_id, name)
  select id, '00000000-0000-0000-0000-00000000000a/mine.png' from storage.buckets
  where id in ('profile-avatars', 'community-post-media', 'listing-photos');
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select pg_temp.check_folders('Nina');
insert into storage.objects (bucket_id, name) values
  ('profile-avatars', '00000000-0000-0000-0000-00000000000b/mine.png');
select pg_temp.check_that(
  pg_temp.is_refused($q$update storage.objects
    set name = '00000000-0000-0000-0000-00000000000a/moved.png'
    where name = '00000000-0000-0000-0000-00000000000b/mine.png'$q$),
  'a file cannot be moved into another reader''s folder');
select set_config('role', 'anon', true);
select set_config('request.jwt.claims', '{}', true);
select pg_temp.check_folders('a signed-out visitor');
reset role;
drop policy left_over_rule on storage.objects;
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select pg_temp.check_that(
  pg_temp.changed_rows($q$update storage.objects set name = name where name like '%0a/mine.png'$q$) = 3
  and pg_temp.changed_rows($q$delete from storage.objects where name like '%0a/mine.png'$q$) = 3,
  'a reader replaces and deletes their own files');
select set_config('role', 'anon', true);
select set_config('request.jwt.claims', '{}', true);
select pg_temp.check_that(
  (select count(*) from storage.objects) = 0,
  'signed-out visitors cannot list files');

-- Signed out
select set_config('role', 'anon', true);
select set_config('request.jwt.claims', '{}', true);
select pg_temp.check_that(
  pg_temp.is_refused($q$select * from public_profiles$q$)
  and pg_temp.is_refused($q$select * from marketplace_seller_contacts$q$)
  and pg_temp.is_refused($q$select * from library_entries$q$),
  'signed-out visitors cannot read reader data');

rollback;
