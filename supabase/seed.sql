-- Δοκιμαστικά δεδομένα: ίδια με τα assets/data/*.json.
-- Τρέχει μετά το migrations/0001_schema.sql. Είναι ασφαλές να ξανατρέξει (δεν διπλογράφει).

insert into public.zones (name, width_m, depth_m)
select 'Κεντρική αίθουσα', 30, 20
where not exists (select 1 from public.zones);

insert into public.tags (name) values
  ('Ζωγραφική'), ('Αναγέννηση'), ('Μοντέρνα τέχνη'), ('Γλυπτική'),
  ('Αρχαιότητα'), ('Τεχνολογία'), ('Ρομποτική'), ('Περιβάλλον')
on conflict (name) do nothing;

insert into public.exhibits
  (slug, zone_id, kind, title, creator, period, description, pos_x, pos_y, visit_minutes)
select v.slug, (select id from public.zones order by id limit 1), v.kind, v.title, v.creator,
       v.period, v.description, v.pos_x, v.pos_y, v.visit_minutes
from (values
  ('exhibit_01', 'exhibit', 'Μόνα Λίζα', 'Λεονάρντο ντα Βίντσι', '1503-1519',
   'Πορτρέτο των αρχών του 16ου αιώνα, γνωστό για το χαμόγελο και την απαλή διαβάθμιση των τόνων (sfumato).',
   4.0, 3.0, 10),
  ('exhibit_02', 'exhibit', 'Έναστρη νύχτα', 'Βίνσεντ βαν Γκογκ', '1889',
   'Νυχτερινό τοπίο με έντονες, στροβιλιστές πινελιές στον ουρανό.',
   12.0, 3.0, 8),
  ('exhibit_03', 'exhibit', 'Δισκοβόλος', 'Μύρων', '5ος αιώνας π.Χ.',
   'Άγαλμα αθλητή τη στιγμή πριν από τη ρίψη. Σώζεται μέσα από ρωμαϊκά αντίγραφα.',
   22.0, 4.0, 7),
  ('exhibit_04', 'exhibit', 'Η γέννηση της Αφροδίτης', 'Σάντρο Μποτιτσέλι', 'περ. 1485',
   'Μυθολογική σκηνή της ιταλικής Αναγέννησης.',
   5.0, 9.0, 9),
  ('booth_01', 'booth', 'Περίπτερο A1: Ρομποτική', 'Εργαστήριο Ρομποτικής', '',
   'Επίδειξη ρομποτικών βραχιόνων και αυτόνομων οχημάτων.',
   16.0, 12.0, 12),
  ('booth_02', 'booth', 'Περίπτερο B2: Ανανεώσιμη ενέργεια', 'Τμήμα Περιβάλλοντος', '',
   'Μοντέλα φωτοβολταϊκών και ανεμογεννητριών, με μετρήσεις παραγωγής σε πραγματικό χρόνο.',
   25.0, 14.0, 10)
) as v(slug, kind, title, creator, period, description, pos_x, pos_y, visit_minutes)
on conflict (slug) do nothing;

insert into public.exhibit_tags (exhibit_id, tag_id)
select e.id, t.id
from (values
  ('exhibit_01', 'Ζωγραφική'), ('exhibit_01', 'Αναγέννηση'),
  ('exhibit_02', 'Ζωγραφική'), ('exhibit_02', 'Μοντέρνα τέχνη'),
  ('exhibit_03', 'Γλυπτική'),  ('exhibit_03', 'Αρχαιότητα'),
  ('exhibit_04', 'Ζωγραφική'), ('exhibit_04', 'Αναγέννηση'),
  ('booth_01',   'Τεχνολογία'), ('booth_01',   'Ρομποτική'),
  ('booth_02',   'Τεχνολογία'), ('booth_02',   'Περιβάλλον')
) as m(slug, tag)
join public.exhibits e on e.slug = m.slug
join public.tags t on t.name = m.tag
on conflict (exhibit_id, tag_id) do nothing;

-- Εμπόδια (απαιτείται το migrations/0002_obstacles.sql).
insert into public.obstacles (zone_id, label, x, y, w, h)
select (select id from public.zones order by id limit 1), v.label, v.x, v.y, v.w, v.h
from (values
  ('Βιτρίνα',       8.5,  6.0, 1.0, 8.0),
  ('Διαχωριστικό', 18.0,  1.0, 1.0, 7.0),
  ('Τοίχος booth', 19.0, 10.0, 1.0, 8.0)
) as v(label, x, y, w, h)
where not exists (select 1 from public.obstacles);
