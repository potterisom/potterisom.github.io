-- letsgo: run once in the Supabase SQL editor (safe to run again).
-- Trips are private by link: the browser can only reach a trip through the
-- functions below, which need the trip's exact id. Nobody can list trips.

create table if not exists letsgo_trips (
  id text primary key,
  data jsonb not null,
  created_at timestamptz not null default now(),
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

-- No direct table access from the browser at all.
alter table letsgo_trips   enable row level security;
alter table letsgo_answers enable row level security;
alter table letsgo_prices  enable row level security;
revoke all on letsgo_trips, letsgo_answers, letsgo_prices from anon, authenticated;

create or replace function letsgo_get(p_trip text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare t jsonb;
begin
  select data into t from letsgo_trips where id = p_trip;
  if t is null then return null; end if;
  return jsonb_build_object(
    'trip', t,
    'answers', coalesce((select jsonb_object_agg(person, data) from letsgo_answers where trip_id = p_trip), '{}'::jsonb),
    'prices',  coalesce((select jsonb_object_agg(k, data)      from letsgo_prices  where trip_id = p_trip), '{}'::jsonb));
end $$;

create or replace function letsgo_create(p_trip text, p_data jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_trip !~ '^[a-z0-9-]{12,80}$' then raise exception 'bad trip id'; end if;
  if pg_column_size(p_data) > 20000 then raise exception 'trip too large'; end if;
  insert into letsgo_trips(id, data) values (p_trip, p_data);
end $$;

create or replace function letsgo_save_trip(p_trip text, p_data jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if pg_column_size(p_data) > 20000 then raise exception 'trip too large'; end if;
  update letsgo_trips set data = p_data, updated_at = now() where id = p_trip;
  if not found then raise exception 'trip not found'; end if;
end $$;

create or replace function letsgo_save_answer(p_trip text, p_person text, p_data jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from letsgo_trips where id = p_trip) then raise exception 'trip not found'; end if;
  if length(p_person) > 60 or pg_column_size(p_data) > 8000 then raise exception 'answer too large'; end if;
  if (select count(*) from letsgo_answers where trip_id = p_trip) >= 40
     and not exists (select 1 from letsgo_answers where trip_id = p_trip and person = p_person)
  then raise exception 'too many people on this trip'; end if;
  insert into letsgo_answers(trip_id, person, data) values (p_trip, p_person, p_data)
  on conflict (trip_id, person) do update set data = excluded.data, updated_at = now();
end $$;

create or replace function letsgo_delete_answer(p_trip text, p_person text) returns void
language sql security definer set search_path = public as $$
  delete from letsgo_answers where trip_id = p_trip and person = p_person;
$$;

-- p_data null removes the price.
create or replace function letsgo_save_price(p_trip text, p_k text, p_data jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from letsgo_trips where id = p_trip) then raise exception 'trip not found'; end if;
  if p_data is null then
    delete from letsgo_prices where trip_id = p_trip and k = p_k;
  else
    if length(p_k) > 80 or pg_column_size(p_data) > 2000 then raise exception 'price too large'; end if;
    insert into letsgo_prices(trip_id, k, data) values (p_trip, p_k, p_data)
    on conflict (trip_id, k) do update set data = excluded.data, updated_at = now();
  end if;
end $$;

revoke execute on function letsgo_get(text), letsgo_create(text, jsonb), letsgo_save_trip(text, jsonb),
  letsgo_save_answer(text, text, jsonb), letsgo_delete_answer(text, text), letsgo_save_price(text, text, jsonb) from public;
grant execute on function letsgo_get(text), letsgo_create(text, jsonb), letsgo_save_trip(text, jsonb),
  letsgo_save_answer(text, text, jsonb), letsgo_delete_answer(text, text), letsgo_save_price(text, text, jsonb) to anon, authenticated;
