-- letsgo: run once in the Supabase SQL editor.
-- Anyone with the link can read and edit a trip (like When2meet). No passwords.

create table if not exists letsgo_trips (
  id text primary key,
  data jsonb not null,
  updated_at timestamptz not null default now()
);
create table if not exists letsgo_answers (
  trip_id text not null references letsgo_trips(id) on delete cascade,
  person text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (trip_id, person)
);
create table if not exists letsgo_prices (
  trip_id text not null references letsgo_trips(id) on delete cascade,
  k text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (trip_id, k)
);

alter table letsgo_trips   enable row level security;
alter table letsgo_answers enable row level security;
alter table letsgo_prices  enable row level security;

-- Trips: read, create, update (no deleting from the browser).
create policy "letsgo trips read"   on letsgo_trips for select to anon using (true);
create policy "letsgo trips create" on letsgo_trips for insert to anon with check (true);
create policy "letsgo trips update" on letsgo_trips for update to anon using (true) with check (true);

-- Answers and prices: read, add, change, remove.
create policy "letsgo answers read"   on letsgo_answers for select to anon using (true);
create policy "letsgo answers add"    on letsgo_answers for insert to anon with check (true);
create policy "letsgo answers change" on letsgo_answers for update to anon using (true) with check (true);
create policy "letsgo answers remove" on letsgo_answers for delete to anon using (true);

create policy "letsgo prices read"   on letsgo_prices for select to anon using (true);
create policy "letsgo prices add"    on letsgo_prices for insert to anon with check (true);
create policy "letsgo prices change" on letsgo_prices for update to anon using (true) with check (true);
create policy "letsgo prices remove" on letsgo_prices for delete to anon using (true);

grant select, insert, update on letsgo_trips to anon;
grant select, insert, update, delete on letsgo_answers, letsgo_prices to anon;
