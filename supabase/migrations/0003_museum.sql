-- Μουσείο πολλών ορόφων: κάθε όροφος είναι μία ζώνη (zone) με το ίδιο σύστημα συντεταγμένων.
-- Τρέχει μία φορά, μετά τα 0001 και 0002. Μετά τρέχεις: seed_museum.sql, seed_museum_obstacles.sql.

alter table public.zones
  add column level       int  not null default 0,
  add column elevation_m real not null default 0,
  add column origin_x    real not null default 0,   -- θέση της γωνίας (0,0) στο σύστημα του μοντέλου Blender
  add column origin_y    real not null default 0;

create unique index zones_level_key on public.zones (level);

alter table public.exhibits
  add column title_en     text not null default '',
  add column room         text not null default '',
  add column exhibit_type text not null default '',
  add column approach_x   real,   -- σημείο όπου στέκεται ο επισκέπτης (αν λείπει, χρησιμοποιείται το pos)
  add column approach_y   real;

-- Παροχές: είσοδος, WC, καφέ, ασανσέρ κ.λπ.
create table public.facilities (
  id      bigint generated always as identity primary key,
  slug    text not null unique,
  zone_id bigint not null references public.zones (id) on delete cascade,
  kind    text not null,
  name    text not null,
  name_en text not null default '',
  pos_x   real not null,
  pos_y   real not null
);

-- Κάθετες συνδέσεις μεταξύ ζωνών: σκάλες, κυλιόμενες, ασανσέρ.
-- Η κυλιόμενη είναι μονής κατεύθυνσης (bidirectional = false).
create table public.connectors (
  id            bigint generated always as identity primary key,
  name          text not null,
  kind          text not null check (kind in ('stairs', 'escalator', 'elevator')),
  from_zone_id  bigint not null references public.zones (id) on delete cascade,
  from_x        real not null,
  from_y        real not null,
  to_zone_id    bigint not null references public.zones (id) on delete cascade,
  to_x          real not null,
  to_y          real not null,
  extra_m       real not null default 0 check (extra_m >= 0),  -- ισοδύναμο μέτρων για χρόνο ανόδου/αναμονής
  bidirectional boolean not null default true,
  accessible    boolean not null default false
);

grant select on public.facilities, public.connectors to anon, authenticated;
grant insert, update, delete on public.facilities, public.connectors to authenticated;

alter table public.facilities enable row level security;
alter table public.connectors enable row level security;

create policy "facilities: read" on public.facilities
  for select to anon, authenticated using (true);
create policy "facilities: admin write" on public.facilities
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "connectors: read" on public.connectors
  for select to anon, authenticated using (true);
create policy "connectors: admin write" on public.connectors
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Στα εμπόδια: label = 'void' (δεν υπάρχει δάπεδο) ή 'solid' (τοίχος, έπιπλο).
