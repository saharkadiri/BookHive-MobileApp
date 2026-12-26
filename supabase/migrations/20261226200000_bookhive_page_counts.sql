-- Page counts from Open Library, one edition per book. Only empty ones are filled.
begin;

update public.books b
set pages = found.pages
from (values
  ('a41aa485-08c7-4b9a-9577-ecc3fafe5b1f'::uuid, 'Candide', 'English', 144), -- Penguin Classics 2006, OL7355370M
  ('a41aa485-08c7-4b9a-9577-ecc3fafe5b1f', 'Candide', 'French', 154), -- Pocket 2004, OL32708165M
  ('c546ab9c-5e9f-45c2-bef5-288ac33340d5', 'captive 1', 'French', 544), -- Hachette HLAB 2022, OL43891564M
  ('6f0f684b-80d3-425c-9aa0-f351e1d1cb9c', 'Crime and Punishment', null, 560), -- Penguin 2015, OL31039694M
  ('ab8a5230-6d1d-4036-b3db-313120043307', 'Les Misérables', 'English', 1232), -- Penguin Classics 2012, OL27629937M
  ('736eec20-902c-4442-9561-e30030df5441', 'Memory in the Flesh', null, 262), -- AUC Press 2003, OL21170599M
  ('25dfa02c-1fd5-446b-ac40-e6a42b0221af', 'Men in the Sun', null, 90), -- Three Continents 1983, OL17907522M
  ('aa598c78-bf0a-440b-8967-aeedf8dc84dd', 'Nedjma', 'French', 244), -- Points 1996, OL8834645M
  ('aa598c78-bf0a-440b-8967-aeedf8dc84dd', 'Nedjma', 'English', 344), -- University Press of Virginia 1991, OL1869729M
  ('1153cf01-d55a-4aee-a2c7-6337bb0ce31f', 'Season of Migration to the North', null, 169), -- Penguin 2003, OL3354321M
  ('c72440c5-be99-4000-ab06-5f6fcdd28b61', 'Siddhartha', null, 152), -- Bantam 1981, OL7820212M
  ('81c201ee-d299-4112-9e0f-2334dce32c10', 'The Big House (La Grande Maison)', 'French', 178), -- Seuil 1996, OL9837268M
  ('5a6b64a8-cf74-4f19-a0f7-5b0cf5fb1b8d', 'The Poor Man''s Son (Le Fils du pauvre)', 'French', 145), -- Seuil 1995, OL18269989M
  ('9b90a578-fef1-4ec9-ad46-f2689ffda9f6', 'The Swallows of Kabul', null, 195), -- Anchor 2005, OL20346737M
  ('b4c14379-6149-4e52-9e06-329653d805aa', 'The Wretched of the Earth', null, 256), -- Penguin 2001, OL7359165M
  ('9ab656dc-6f60-4a41-9927-5cb4cba8cc59', 'The Yacoubian Building', null, 272) -- Harper Perennial 2006, OL9238091M
) as found (id, title, language, pages)
where b.id = found.id
  and b.title = found.title
  and (found.language is null or b.language = found.language)
  and (b.pages is null or b.pages <= 0);

commit;

select id, title, author, language from public.books
where pages is null or pages <= 0
order by title;
