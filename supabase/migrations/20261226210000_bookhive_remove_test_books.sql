begin;

create temporary table chosen on commit drop as
select b.id from public.books b
join (values
  ('5293a0ad-593a-4c44-8cf6-cc3c48ce9dfe'::uuid, 'celine''s diary'),
  ('5882d7a9-b9f4-49dc-a31d-52bd8720be76', 'hhĥhhhhhhhhhhhhhjjjjjkklllllkjjuytrdsdxcvlmljgfd'),
  ('82348a87-bc89-4cc0-97ae-11e6843672ce', 'honey'),
  ('0bd19286-8f1d-4615-8462-2095fd154729', 'kiara'),
  ('0bc1fcd5-abea-436e-85f9-3e1609450748', 'la chute'),
  ('ab8a5230-6d1d-4036-b3db-313120043307', 'Les Misérables'),
  ('8a210936-7537-4115-a64f-da51b03d379d', 'MARIPOSA'),
  ('9e39ad2d-21f4-4556-a610-8461bb36a8f2', 'swan'),
  ('3f90d4bf-9bd2-4922-88b1-a4d7dfdb8163', 'كاش كتاب')
) as found (id, title) on b.id = found.id and b.title = found.title
where b.pages is null or b.pages <= 0;

delete from public.marketplace_listings where book_id in (select id from chosen);
delete from public.books where id in (select id from chosen);

commit;

select id, title, author from public.books
where pages is null or pages <= 0
order by title;
