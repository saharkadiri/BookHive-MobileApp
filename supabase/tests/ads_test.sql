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
create function pg_temp.error_of(statement text) returns text
language plpgsql as $$
begin
  execute statement;
  return 'no error';
exception when others then
  return sqlerrm;
end $$;
create function pg_temp.reader(n integer) returns uuid language sql immutable as
  $$ select ('90000000-0000-0000-0000-00000000000' || n)::uuid $$;
create function pg_temp.titles() returns text[] language sql as $$
  select array_agg(ad ->> 'title' order by ad ->> 'title')
  from jsonb_array_elements(public.get_ads()) ad
$$;
create function pg_temp.status_of(wanted text) returns text language sql as $$
  select ad ->> 'status' from jsonb_array_elements(public.my_ads()) ad
  where ad ->> 'title' = wanted
$$;

insert into auth.users (id, email, raw_user_meta_data)
  select pg_temp.reader(n), 'ads' || n || '@test.dz',
         jsonb_build_object('full_name', name)
  from (values (1, 'Free Reader'), (2, 'Basic Reader'), (3, 'Plus Reader'),
    (4, 'First Advertiser'), (5, 'Plus Advertiser'), (6, 'Ended Advertiser')
  ) people (n, name);
insert into package_orders (user_id, package, months, total_dzd, status)
  select pg_temp.reader(n), package, 1, 0, 'pending'
  from (values (2, 'basic'), (3, 'plus'), (4, 'advertising'), (5, 'plus'),
    (5, 'advertising'), (6, 'advertising')) orders (n, package);
select activate_package_order(id) from package_orders
  where user_id::text like '90000000%';

insert into books (id, title, author, submitted_by, moderation_status)
  select ('91000000-0000-0000-0000-00000000000' || n)::uuid, 'Ad book ' || n,
         'Writer', pg_temp.reader(4), 'approved' from generate_series(1, 5) n;
insert into marketplace_listings
  (id, book_id, seller_id, description, condition, book_format, language,
   listing_type, price_da)
  select ('92000000-0000-0000-0000-00000000000' || n)::uuid,
         ('91000000-0000-0000-0000-00000000000' || n)::uuid,
         pg_temp.reader(case when n = 5 then 5 else 4 end),
         '', 'Good', 'Paperback', 'English', 'sale', 500
  from generate_series(1, 5) n;

select pg_temp.act_as(pg_temp.reader(1));
select pg_temp.check_that(
  pg_temp.error_of($q$insert into ads (title, body, opens, image_path)
    values ('No', 'No', 'store', auth.uid() || '/a.jpg')$q$)
    = 'You need an active Advertising package.',
  'a free reader cannot create an ad');
select pg_temp.check_that(get_ads() = '[]', 'no ads at all is an empty list');

select pg_temp.act_as(pg_temp.reader(3));
select pg_temp.check_that(
  pg_temp.error_of($q$insert into ads (title, body, opens, image_path)
    values ('No', 'No', 'store', auth.uid() || '/a.jpg')$q$)
    = 'You need an active Advertising package.',
  'Premium Plus alone cannot create an ad');

select pg_temp.act_as(pg_temp.reader(4));
insert into ads (title, body, opens, listing_id) values
  ('One', 'Read me', 'listing', '92000000-0000-0000-0000-000000000001'),
  ('Two', 'Read me', 'listing', '92000000-0000-0000-0000-000000000002');
insert into ads (title, body, opens, image_path) values
  ('Shop', 'Visit me', 'store', auth.uid() || '/1.jpg');
select pg_temp.check_that(
  pg_temp.error_of($q$insert into ads (title, body, opens, listing_id)
    values ('Four', 'x', 'listing', '92000000-0000-0000-0000-000000000003')$q$)
    = 'You already have 3 live ads.',
  'a fourth live ad is refused');
update ads set is_paused = true where title = 'Two';
insert into ads (title, body, opens, listing_id) values
  ('Three', 'Read me', 'listing', '92000000-0000-0000-0000-000000000003');
select pg_temp.check_that(
  pg_temp.error_of($q$update ads set is_paused = false where title = 'Two'$q$)
    = 'You already have 3 live ads.',
  'resuming a fourth ad is refused');
select pg_temp.check_that(
  pg_temp.status_of('One') = 'live' and pg_temp.status_of('Two') = 'paused',
  'the owner sees live and paused');
update ads set is_paused = true where title = 'Three';
select pg_temp.check_that(
  pg_temp.error_of($q$insert into ads (title, body, opens, listing_id)
    values ('x', 'x', 'listing', '92000000-0000-0000-0000-000000000005')$q$)
    = 'Choose one of your active listings for this ad.'
  and pg_temp.error_of($q$update ads set
    listing_id = '92000000-0000-0000-0000-000000000005' where title = 'One'$q$)
    = 'Choose one of your active listings for this ad.',
  'an ad cannot open the listing of someone else');
select pg_temp.check_that(
  pg_temp.error_of(format($q$update ads set image_path = '%s/a.jpg'
    where title = 'One'$q$, pg_temp.reader(5)))
    = 'Choose one of your own photos for this ad.'
  and pg_temp.error_of($q$update ads set image_path = 'https://x.dz/a.jpg'
    where title = 'One'$q$) = 'Choose one of your own photos for this ad.',
  'a photo from another folder or website is refused');
select pg_temp.check_that(
  pg_temp.error_of($q$update ads set title = repeat('a', 61) where title = 'One'$q$)
    like '%check constraint%'
  and pg_temp.error_of($q$update ads set body = repeat('a', 141) where title = 'One'$q$)
    like '%check constraint%',
  'long titles and texts are refused');
select pg_temp.check_that(
  pg_temp.error_of('update ads set is_blocked = false') like 'permission denied%'
  and pg_temp.error_of('update ads set owner_id = owner_id') like 'permission denied%'
  and pg_temp.error_of('select block_ad(id, false) from ads') like 'permission denied%'
  and pg_temp.error_of(format($q$insert into ads (owner_id, title, body, opens, image_path)
    values ('%s', 'x', 'x', 'store', 'x')$q$, pg_temp.reader(5)))
    like 'permission denied%',
  'the block and the owner of an ad cannot be changed by a reader');
select pg_temp.check_that(get_ads() = '[]', 'an advertiser never gets their own ads');

select pg_temp.act_as(pg_temp.reader(5));
insert into ads (title, body, opens, listing_id) values
  ('Other', 'Read me', 'listing', '92000000-0000-0000-0000-000000000005');
select pg_temp.check_that(get_ads() is null,
  'Plus with Advertising creates ads and gets none');
select pg_temp.check_that(
  (select count(*) from ads) = 1 and jsonb_array_length(my_ads()) = 1,
  'only the own ads can be read');
update ads set title = 'Stolen' where title = 'One';
delete from ads where title = 'One';

select pg_temp.act_as(pg_temp.reader(6));
insert into ads (title, body, opens, image_path) values
  ('Late', 'Visit me', 'store', auth.uid() || '/1.jpg');

select pg_temp.act_as(pg_temp.reader(1));
select pg_temp.check_that(
  pg_temp.titles() = '{Late,One,Other,Shop}',
  'a free reader gets the live ads of every advertiser');
select pg_temp.check_that(
  (select count(distinct ad ->> 'owner_id') = 3 from (
    select ad from jsonb_array_elements(get_ads()) with ordinality x (ad, n)
    order by n limit 3) firsts),
  'every advertiser has a turn before anyone has a second');
select pg_temp.check_that(
  (select count(distinct get_ads() -> 0 ->> 'owner_id') from generate_series(1, 60)) = 3,
  'the first ad changes between advertisers');
select pg_temp.act_as(pg_temp.reader(2));
select pg_temp.check_that(get_ads() is null, 'Premium Basic gets no ads');
select pg_temp.act_as(pg_temp.reader(3));
select pg_temp.check_that(get_ads() is null, 'Premium Plus gets no ads');
select set_config('request.jwt.claims', '{}', true), set_config('role', 'anon', true);
select pg_temp.check_that(
  pg_temp.error_of('select get_ads()') like 'permission denied%'
  and pg_temp.error_of('select * from ads') like 'permission denied%',
  'a signed-out visitor gets nothing');

reset role;
update package_orders set starts_at = now() - interval '2 months',
  ends_at = now() where user_id in (pg_temp.reader(2), pg_temp.reader(6));
select pg_temp.act_as(pg_temp.reader(2));
select pg_temp.check_that(
  pg_temp.titles() = '{One,Other,Shop}',
  'ads return for the reader and stop for the advertiser at the end date');
select pg_temp.act_as(pg_temp.reader(6));
select pg_temp.check_that(
  pg_temp.status_of('Late') = 'ended'
  and pg_temp.error_of($q$update ads set title = 'New'$q$)
    = 'You need an active Advertising package.',
  'an ended package keeps the ad but stops editing');
update ads set is_paused = true;
select pg_temp.check_that(
  pg_temp.error_of('update ads set is_paused = false')
    = 'You need an active Advertising package.',
  'an ended package cannot resume an ad');
reset role;
update ads set is_paused = false where title = 'Late';
insert into package_orders (user_id, package, months, total_dzd, status)
  values (pg_temp.reader(6), 'advertising', 1, 0, 'pending');
select activate_package_order(id) from package_orders
  where user_id = pg_temp.reader(6) and status = 'pending';
select pg_temp.act_as(pg_temp.reader(6));
select pg_temp.check_that(pg_temp.status_of('Late') = 'live',
  'the ad returns when the package is renewed');

reset role;
update marketplace_listings set status = 'sold'
  where id::text like '92%1';
select pg_temp.act_as(pg_temp.reader(1));
select pg_temp.check_that(pg_temp.titles() = '{Late,Other,Shop}',
  'the ad of a sold book stops');
select pg_temp.act_as(pg_temp.reader(4));
select pg_temp.check_that(
  pg_temp.status_of('One') = 'unavailable', 'the owner sees why it stopped');
reset role;
update marketplace_listings set status = 'reserved' where id::text like '92%5';
select pg_temp.act_as(pg_temp.reader(1));
select pg_temp.check_that(pg_temp.titles() = '{Late,Shop}',
  'the ad of a reserved book stops');
reset role;
update marketplace_listings set status = 'active' where id::text like '92%5';
delete from marketplace_listings where id::text like '92%1';
select pg_temp.check_that(
  (select listing_id is null from ads where title = 'One'),
  'the ad of a deleted listing stays saved');

select pg_temp.act_as(pg_temp.reader(4));
update ads set is_paused = false where title in ('Two', 'Three');
select pg_temp.check_that(
  pg_temp.error_of($q$update ads set
    listing_id = '92000000-0000-0000-0000-000000000004' where title = 'One'$q$)
    = 'You already have 3 live ads.',
  'choosing a new book for a stopped ad respects the limit');

select pg_temp.act_as(pg_temp.reader(1));
insert into ad_reports (ad_id, reason)
  select (ad ->> 'id')::uuid, 'Spam' from jsonb_array_elements(get_ads()) ad
  where ad ->> 'title' = 'Shop';
select pg_temp.check_that(not 'Shop' = any (pg_temp.titles()),
  'a reported ad is hidden for the reader who reported it');
select pg_temp.act_as(pg_temp.reader(2));
select pg_temp.check_that('Shop' = any (pg_temp.titles()),
  'and still shown to others');
select pg_temp.check_that((select count(*) from ad_reports) = 0,
  'reports are private');

reset role;
select block_ad(id) from ads where title = 'Shop';
select pg_temp.act_as(pg_temp.reader(2));
select pg_temp.check_that(not 'Shop' = any (pg_temp.titles()),
  'a blocked ad is not served');
select pg_temp.act_as(pg_temp.reader(4));
update ads set is_paused = true where title = 'Shop';
update ads set is_paused = false where title = 'Shop';
select pg_temp.check_that(pg_temp.status_of('Shop') = 'blocked',
  'pausing and resuming does not unblock');
insert into ads (title, body, opens, listing_id) values
  ('Five', 'Read me', 'listing', '92000000-0000-0000-0000-000000000004');
reset role;
select block_ad(id, false) from ads where title = 'Shop';
select pg_temp.check_that(
  (select is_paused and not is_blocked from ads where title = 'Shop'),
  'unblocking never makes a fourth live ad');

select pg_temp.act_as(pg_temp.reader(4));
delete from ads where title = 'Shop';
select pg_temp.check_that(pg_temp.status_of('Shop') is null, 'an ad can be deleted');
select pg_temp.check_that(
  pg_temp.error_of('select activate_package_order(id) from package_orders')
    like 'permission denied%',
  'nobody can activate their own package');

rollback;
