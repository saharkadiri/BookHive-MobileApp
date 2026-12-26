begin;

create function pg_temp.check_that(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok is not true then raise exception 'FAILED: %', what; end if;
  raise notice 'ok - %', what;
end $$;
create function pg_temp.reader(n integer) returns uuid language sql immutable as
  $$ select ('93000000-0000-0000-0000-00000000000' || n)::uuid $$;

insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at)
  select pg_temp.reader(n), 'confirm' || n || '@test.dz',
         jsonb_build_object('full_name', name), confirmed
  from (values (1, 'Confirmed Reader', now()), (2, 'Waiting Reader', null))
    people (n, name, confirmed);

select pg_temp.check_that(
  (select count(*) from profiles where id::text like '93000000%') = 2,
  'an unconfirmed account still has its own profile');

set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', pg_temp.reader(1), 'role', 'authenticated')::text,
  true);
select pg_temp.check_that(
  (select count(*) from public_profiles where id = pg_temp.reader(1)) = 1,
  'a confirmed reader is visible');
select pg_temp.check_that(
  (select count(*) from public_profiles where id = pg_temp.reader(2)) = 0,
  'an unconfirmed reader has no public profile');
select pg_temp.check_that(
  (select count(*) from public_profiles where full_name ilike '%waiting%') = 0,
  'an unconfirmed reader is not found by a search');
select pg_temp.check_that(
  not has_schema_privilege('authenticated', 'private', 'usage')
  and not has_schema_privilege('anon', 'private', 'usage'),
  'readers cannot call the private check themselves');
select pg_temp.check_that(
  not has_table_privilege('anon', 'public_profiles', 'select')
  and not has_table_privilege('authenticated', 'public_profiles', 'update'),
  'logged-out visitors see nobody, and nobody can write to the view');

reset role;
update auth.users set email_confirmed_at = now() where id = pg_temp.reader(2);
set local role authenticated;
select pg_temp.check_that(
  (select full_name from public_profiles where id = pg_temp.reader(2))
    = 'Waiting Reader',
  'the reader appears as soon as the email is confirmed');

rollback;
