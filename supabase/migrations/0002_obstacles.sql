-- Εμπόδια της κάτοψης για την πλοήγηση (ορθογώνια: βιτρίνες, τοίχοι, τραπέζια booth).
-- Τρέχει μία φορά, μετά το 0001_schema.sql. Μετά ξανατρέχεις το seed.sql για τα δεδομένα.

create table public.obstacles (
  id      bigint generated always as identity primary key,
  zone_id bigint not null references public.zones (id) on delete cascade,
  label   text not null default '',
  x       real not null,
  y       real not null,
  w       real not null check (w > 0),
  h       real not null check (h > 0)
);

grant select on public.obstacles to anon, authenticated;
grant insert, update, delete on public.obstacles to authenticated;

alter table public.obstacles enable row level security;

create policy "obstacles: read" on public.obstacles
  for select to anon, authenticated using (true);
create policy "obstacles: admin write" on public.obstacles
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
