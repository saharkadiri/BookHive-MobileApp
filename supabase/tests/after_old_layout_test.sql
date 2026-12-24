-- Checks a database that had old_layout.sql before the migrations.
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
  (select count(*) from exchange_proposals where id::text like 'd0000000%') = 4
  and (select count(*) from book_reviews where book_id::text like 'b0000000%') = 2
  and (select count(*) from library_entries where user_id::text like 'a0000000%') = 4
  and (select count(*) from marketplace_listings where id::text like 'c0000000%') = 2,
  'every old row is still there');
select pg_temp.check_that(
  (select array_agg(offered_book_title order by id) = array[' Dune ', 'Emma', 'Circe', 'Dune']
      and array_agg(note order by id) = array['Swap?', null, '', 'Please']
      and array_agg(status order by id) = array['pending', 'pending', 'declined', 'accepted']
      and bool_and(updated_at = '2026-01-01')
   from exchange_proposals where id::text like 'd0000000%'),
  'old offer columns, statuses and dates are unchanged');
select pg_temp.check_that(
  (select array_agg(message order by id) = array['Swap?', '', '', 'Please']
   from exchange_proposals where id::text like 'd0000000%'),
  'note is copied into message');
select pg_temp.check_that(
  (select offered_book_id = 'b0000000-0000-0000-0000-000000000002'
   from exchange_proposals where id::text like '%1' and id::text like 'd0000000%'),
  'a title that matches one book of the proposer is linked');
select pg_temp.check_that(
  (select bool_and(offered_book_id is null)
   from exchange_proposals where id::text like 'd0000000%' and id::text not like '%1'),
  'two matches, a wish-list book and somebody else''s book stay empty');
select pg_temp.check_that(
  (select bool_and(owner_id = 'a0000000-0000-0000-0000-000000000001')
   from exchange_proposals where id::text like 'd0000000%'),
  'a missing owner is the seller of the listing');
select pg_temp.check_that(
  (select bool_and(offered_condition is null)
   from exchange_proposals where id::text like 'd0000000%'),
  'old offers do not claim a condition');
select pg_temp.check_that(
  (select count(*) from notifications where type like 'exchange%') = 0,
  'filling in old offers sends no alert');
select pg_temp.check_that(
  (select count(distinct lower(username)) = 3
      and bool_and(username ~ '^[a-z0-9_.]{3,30}$')
   from profiles where id::text like 'a0000000%'),
  'old readers have different, valid usernames');

-- The old broad rules are gone
select pg_temp.act_as('00000000-0000-0000-0000-0000000000ff');
select pg_temp.check_that(
  (select count(*) from exchange_proposals) = 0,
  'a stranger no longer reads other readers'' offers');

-- The proposer still has old offers waiting on this listing
select pg_temp.act_as('a0000000-0000-0000-0000-000000000002');
select pg_temp.check_that(
  pg_temp.error_code($q$insert into exchange_proposals
    (listing_id, proposer_id, offered_book_id) values
    ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002',
     'b0000000-0000-0000-0000-000000000002')$q$) = '23505',
  'an old waiting offer also blocks a second one');
select cancel_exchange('d0000000-0000-0000-0000-000000000001');
select cancel_exchange('d0000000-0000-0000-0000-000000000002');
select pg_temp.check_that(
  pg_temp.error_code($q$insert into exchange_proposals (listing_id, proposer_id) values
    ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002')$q$) = 'P0001',
  'a new offer needs a book');
insert into exchange_proposals (listing_id, proposer_id, offered_book_id) values
  ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002',
   'b0000000-0000-0000-0000-000000000002');
select pg_temp.check_that(
  (select count(*) = 1 from exchange_proposals where status = 'pending'),
  'a new offer works although the old layout required a typed title');
select pg_temp.check_that(
  pg_temp.error_code($q$insert into book_reviews (book_id, author_id, rating) values
    ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 0)$q$) = '23514',
  'a new review needs 1 to 5 stars, although an old one has none');

select pg_temp.check_that(
  pg_temp.error_code($q$insert into books (title, author, submitted_by, pages) values
    ('New', 'Writer', 'a0000000-0000-0000-0000-000000000002', null)$q$) = 'no error',
  'a book without a page count can be added');

-- An old offer without a book can still be answered
reset role;
update exchange_proposals set status = 'pending'
  where id = 'd0000000-0000-0000-0000-000000000002';
select pg_temp.act_as('a0000000-0000-0000-0000-000000000001');
select respond_to_exchange('d0000000-0000-0000-0000-000000000002', true);
select pg_temp.act_as('a0000000-0000-0000-0000-000000000002');
select pg_temp.check_that(
  (select secondary_bold = 'Emma' from notifications where type = 'exchangeAccepted'),
  'accepting it names the typed title in the alert');

rollback;
