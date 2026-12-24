-- Shows the present layout of a BookHive database before the migrations run.
-- Read-only: it changes nothing. It returns names, rules and counts, and no
-- reader's name, email, phone number or text.
--
-- Function code is included. Where a function calls the web or mentions a key,
-- all its quoted text and comments are hidden, because a secret may be there.
-- Trigger arguments are always hidden: a webhook keeps its secret in them.
-- Look through the function code yourself before you share the result.
--
-- Paste it in the Supabase SQL editor, run it, and export the result.

with app_tables as (
  select c.oid, c.relname::text as name, c.relrowsecurity
  from pg_class c
  where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
),
report as (
  select 1 as part, 'table' as kind, name as object,
         'row level security ' || case when relrowsecurity then 'on' else 'OFF' end as detail
    from app_tables
  union all
  select 2, 'column', t.name || '.' || a.attname,
         format_type(a.atttypid, a.atttypmod)
         || case when a.attnotnull then ' not null' else '' end
         || coalesce(' default ' || pg_get_expr(d.adbin, d.adrelid), '')
    from app_tables t
    join pg_attribute a on a.attrelid = t.oid and a.attnum > 0 and not a.attisdropped
    left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
  union all
  select 3, 'enum', t.typname, string_agg(e.enumlabel, ', ' order by e.enumsortorder)
    from pg_type t join pg_enum e on e.enumtypid = t.oid
    where t.typnamespace = 'public'::regnamespace group by t.typname
  union all
  select 4, 'constraint', t.name || ': ' || c.conname, pg_get_constraintdef(c.oid)
    from app_tables t join pg_constraint c on c.conrelid = t.oid
  union all
  select 5, 'index', tablename || ': ' || indexname, indexdef
    from pg_indexes where schemaname = 'public'
  union all
  select 6, 'trigger', g.tgrelid::regclass || ': ' || g.tgname,
         case when g.tgnargs = 0 then pg_get_triggerdef(g.oid)
              else regexp_replace(pg_get_triggerdef(g.oid),
                'EXECUTE FUNCTION ([^(]+)\(.*$', 'EXECUTE FUNCTION \1(arguments hidden)')
         end
    from pg_trigger g join pg_class c on c.oid = g.tgrelid
    where not g.tgisinternal
      and (c.relnamespace = 'public'::regnamespace or g.tgrelid = 'auth.users'::regclass)
  union all
  select 7, 'function', p.oid::regprocedure::text,
         'returns ' || pg_get_function_result(p.oid)
         || case when p.prosecdef then ', security definer' else '' end
    from pg_proc p where p.pronamespace = 'public'::regnamespace
      and not exists (select 1 from pg_depend x where x.objid = p.oid and x.deptype = 'e')
  union all
  select 7, 'function code', f.name,
         -- Any function: email addresses and long keys.
         regexp_replace(regexp_replace(
           case when f.code ~* '(http|net\.|vault|secret|token|bearer|authoriz|password|api.?key|service.?role)'
             then regexp_replace(f.code,
               $hide$--[^\n]*|/\*([^*]|\*+[^*/])*\*+/|\$(\w*)\$.*?\$\2\$|\m[eE]'(\\.|[^'\\]|'')*'|'([^']|'')*'$hide$,
               '(hidden)', 'g')
             else f.code end,
           '[^\s''"@]+@[^\s''"@]+\.[[:alpha:]]+', '(email hidden)', 'g'),
           '\m(?=[\w.-]*[0-9])[\w.-]{32,}', '(key hidden)', 'g')
    from (
      select p.oid::regprocedure::text as name,
             coalesce(nullif(p.prosrc, ''), pg_get_function_sqlbody(p.oid)) as code
      from pg_proc p join pg_language l on l.oid = p.prolang
      where p.pronamespace = 'public'::regnamespace
        and l.lanname not in ('c', 'internal')
        and not exists (select 1 from pg_depend x where x.objid = p.oid and x.deptype = 'e')
    ) f
  union all
  select 8, 'view', viewname, definition from pg_views where schemaname = 'public'
  union all
  select 9, 'access rule', schemaname || '.' || tablename || ': ' || policyname,
         cmd || ' to ' || array_to_string(roles, ', ')
         || coalesce(' using ' || qual, '') || coalesce(' check ' || with_check, '')
    from pg_policies where schemaname in ('public', 'storage')
  union all
  select 10, 'bucket', id, 'public ' || coalesce(public::text, 'unknown') from storage.buckets
  -- Counts. query_to_xml leaves out a table or column that does not exist.
  union all
  select 11, 'rows', name,
         (xpath('//n/text()', query_to_xml(
           format('select count(*) as n from public.%I', name), false, false, '')))[1]::text
    from app_tables
  union all
  select 12, 'values', v.tbl || '.' || v.col,
         array_to_string(xpath('//v/text()', query_to_xml(
           format('select coalesce(%1$I::text, ''(empty)'') || '' = '' || count(*) as v from public.%2$I group by %1$I order by 1',
             v.col, v.tbl), false, false, '')), '; ')
    from (values ('exchange_proposals', 'status'), ('library_entries', 'status'),
      ('marketplace_listings', 'status'), ('marketplace_listings', 'listing_type'),
      ('notifications', 'type'), ('books', 'moderation_status'),
      ('book_reviews', 'rating')) v (tbl, col)
    join app_tables t on t.name = v.tbl
    join pg_attribute a on a.attrelid = t.oid and a.attname = v.col
  union all
  select 13, 'covers', 'books.' || a.attname,
         (xpath('//v/text()', query_to_xml(format(
           'select count(*) || '' of '' || (select count(*) from public.books)
              || '' books have one; '' || count(*) filter (where %1$I ~* ''^https?://'')
              || '' are web addresses'' as v
            from public.books where btrim(%1$I) <> ''''',
           a.attname), false, false, '')))[1]::text
    from app_tables t
    join pg_attribute a on a.attrelid = t.oid
      and a.attname in ('cover_url', 'cover_image_url')
    where t.name = 'books'
  union all
  select 14, 'duplicate keys (must be 0)', k.tbl || ' (' || k.cols || ')' || k.only_rows,
         (xpath('//n/text()', query_to_xml(
           format('select count(*) as n from (select 1 from public.%I%s group by %s having count(*) > 1) d',
             k.tbl, k.only_rows, k.cols), false, false, '')))[1]::text
    from (values ('book_reviews', 'book_id, author_id', ''),
      ('library_entries', 'user_id, book_id', ''),
      ('community_post_likes', 'post_id, user_id', ''),
      ('user_fcm_tokens', 'user_id, token', ''),
      ('marketplace_listings', 'seller_id, book_id, listing_type',
       ' where status = ''active''')) k (tbl, cols, only_rows)
    join app_tables t on t.name = k.tbl
)
select kind, object, detail from report order by part, object;
