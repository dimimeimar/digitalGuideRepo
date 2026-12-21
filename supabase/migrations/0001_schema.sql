-- Ψηφιακός Ξεναγός: σχήμα βάσης (Supabase / Postgres)
-- Τρέχει μία φορά, στο SQL Editor του project. Δείτε docs/SUPABASE.md.
-- Ακολουθεί το docs/ER.md (v3: προστέθηκαν slug και description στο exhibits).

-- ---------------------------------------------------------------
-- Πίνακες
-- ---------------------------------------------------------------

create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  avatar_url   text,
  role         text not null default 'visitor' check (role in ('visitor', 'admin')),
  language     text not null default 'el',
  created_at   timestamptz not null default now()
);

create table public.zones (
  id              bigint generated always as identity primary key,
  name            text not null,
  floor_plan_path text,
  width_m         real not null,
  depth_m         real not null,
  lat             double precision,
  lng             double precision
);

create table public.anchor_markers (
  id          bigint generated always as identity primary key,
  zone_id     bigint not null references public.zones (id) on delete cascade,
  image_path  text not null,
  width_cm    real not null,
  pos_x       real not null,
  pos_y       real not null,
  heading_deg real not null default 0
);

create table public.exhibits (
  id            bigint generated always as identity primary key,
  slug          text not null unique,   -- σταθερό κλειδί, π.χ. για τις ετικέτες του μοντέλου αναγνώρισης
  zone_id       bigint not null references public.zones (id) on delete cascade,
  kind          text not null check (kind in ('exhibit', 'booth')),
  title         text not null,
  creator       text not null default '',
  period        text not null default '',
  description   text not null default '',
  pos_x         real not null,
  pos_y         real not null,
  visit_minutes int  not null default 5 check (visit_minutes > 0),
  is_published  boolean not null default true,
  created_at    timestamptz not null default now()
);

create table public.tags (
  id   bigint generated always as identity primary key,
  name text not null unique
);

create table public.exhibit_tags (
  id         bigint generated always as identity primary key,
  exhibit_id bigint not null references public.exhibits (id) on delete cascade,
  tag_id     bigint not null references public.tags (id) on delete cascade,
  unique (exhibit_id, tag_id)
);

create table public.exhibit_images (
  id           bigint generated always as identity primary key,
  exhibit_id   bigint not null references public.exhibits (id) on delete cascade,
  storage_path text not null,
  width_cm     real,
  is_primary   boolean not null default false,
  embedding    real[],                  -- προαιρετικό, για το δικό μας μοντέλο
  model_version text
);

create table public.exhibit_contents (
  id         bigint generated always as identity primary key,
  exhibit_id bigint not null references public.exhibits (id) on delete cascade,
  type       text not null check (type in ('text', 'audio', 'video', 'model3d')),
  language   text not null default 'el',
  body       text,
  url        text,
  sort_order int not null default 0
);

create table public.user_interests (
  id      bigint generated always as identity primary key,
  user_id uuid   not null references public.profiles (id) on delete cascade,
  tag_id  bigint not null references public.tags (id) on delete cascade,
  weight  real   not null default 1,
  unique (user_id, tag_id)
);

create table public.scans (
  id         bigint generated always as identity primary key,
  user_id    uuid   not null references public.profiles (id) on delete cascade,
  exhibit_id bigint not null references public.exhibits (id) on delete cascade,
  confidence real   not null default 1 check (confidence between 0 and 1),
  scanned_at timestamptz not null default now()
);
create index scans_user_time_idx on public.scans (user_id, scanned_at desc);

create table public.favorites (
  id         bigint generated always as identity primary key,
  user_id    uuid   not null references public.profiles (id) on delete cascade,
  exhibit_id bigint not null references public.exhibits (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, exhibit_id)
);

create table public.visit_plans (
  id                bigint generated always as identity primary key,
  user_id           uuid not null references public.profiles (id) on delete cascade,
  available_minutes int  not null,
  created_at        timestamptz not null default now()
);

create table public.visit_plan_items (
  id         bigint generated always as identity primary key,
  plan_id    bigint not null references public.visit_plans (id) on delete cascade,
  exhibit_id bigint not null references public.exhibits (id) on delete cascade,
  position   int not null,
  visited_at timestamptz,
  unique (plan_id, position)
);

-- ---------------------------------------------------------------
-- Profile αυτόματα στην εγγραφή
-- ---------------------------------------------------------------

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Για τα policies του admin. Security definer ώστε να μην εξαρτάται από το RLS του profiles.
create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = (select auth.uid()) and role = 'admin'
  );
$$;

-- ---------------------------------------------------------------
-- Δικαιώματα (grants)
-- ---------------------------------------------------------------

grant usage on schema public to anon, authenticated;

-- Ο κατάλογος διαβάζεται και χωρίς σύνδεση: φορτώνεται στην εκκίνηση της εφαρμογής.
grant select on public.zones, public.exhibits, public.tags, public.exhibit_tags,
  public.anchor_markers, public.exhibit_images, public.exhibit_contents
  to anon, authenticated;

-- Οι εγγραφές στον κατάλογο επιτρέπονται μόνο με policy admin (παρακάτω).
grant insert, update, delete on public.zones, public.exhibits, public.tags, public.exhibit_tags,
  public.anchor_markers, public.exhibit_images, public.exhibit_contents
  to authenticated;

grant select on public.profiles to authenticated;
-- Ο χρήστης δεν μπορεί να αλλάξει το role του: δεν έχει δικαίωμα στη στήλη.
grant update (display_name, avatar_url, language) on public.profiles to authenticated;

grant select, insert, delete on public.scans, public.favorites, public.user_interests to authenticated;
grant select, insert, update, delete on public.visit_plans, public.visit_plan_items to authenticated;

-- ---------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------

alter table public.profiles         enable row level security;
alter table public.zones            enable row level security;
alter table public.anchor_markers   enable row level security;
alter table public.exhibits         enable row level security;
alter table public.tags             enable row level security;
alter table public.exhibit_tags     enable row level security;
alter table public.exhibit_images   enable row level security;
alter table public.exhibit_contents enable row level security;
alter table public.user_interests   enable row level security;
alter table public.scans            enable row level security;
alter table public.favorites        enable row level security;
alter table public.visit_plans      enable row level security;
alter table public.visit_plan_items enable row level security;

-- Profiles: ο καθένας βλέπει και αλλάζει το δικό του. Ο admin βλέπει όλα.
create policy "profiles: read own or admin" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()) or public.is_admin());

create policy "profiles: update own" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Κατάλογος: ανάγνωση για όλους, εγγραφή μόνο για admin.
create policy "zones: read" on public.zones
  for select to anon, authenticated using (true);
create policy "zones: admin write" on public.zones
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "anchor_markers: read" on public.anchor_markers
  for select to anon, authenticated using (true);
create policy "anchor_markers: admin write" on public.anchor_markers
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "exhibits: read published" on public.exhibits
  for select to anon, authenticated using (is_published);
create policy "exhibits: admin all" on public.exhibits
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "tags: read" on public.tags
  for select to anon, authenticated using (true);
create policy "tags: admin write" on public.tags
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "exhibit_tags: read" on public.exhibit_tags
  for select to anon, authenticated using (true);
create policy "exhibit_tags: admin write" on public.exhibit_tags
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "exhibit_images: read" on public.exhibit_images
  for select to anon, authenticated using (true);
create policy "exhibit_images: admin write" on public.exhibit_images
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "exhibit_contents: read" on public.exhibit_contents
  for select to anon, authenticated using (true);
create policy "exhibit_contents: admin write" on public.exhibit_contents
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Δεδομένα χρήστη: μόνο τα δικά του.
create policy "user_interests: own" on public.user_interests
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "scans: own" on public.scans
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "favorites: own" on public.favorites
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "visit_plans: own" on public.visit_plans
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "visit_plan_items: own plan" on public.visit_plan_items
  for all to authenticated
  using (exists (
    select 1 from public.visit_plans p
    where p.id = plan_id and p.user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.visit_plans p
    where p.id = plan_id and p.user_id = (select auth.uid())
  ));
