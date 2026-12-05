-- شغل الملف ده مرة واحدة في محرر الاستعلامات على سوبابيس.
-- كل صف مرتبط بحساب المستخدم، والسياسات تمنع أي حد يشوف بيانات غيره.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  email text not null,
  phone text not null unique,
  user_type text not null check (user_type in ('carOwner', 'mechanic'))
);

create table if not exists public.cars (
  id bigint primary key,
  owner_id uuid references auth.users (id) on delete cascade,
  owner_phone text not null,
  brand text not null,
  year integer not null,
  plate text not null,
  km integer not null,
  image_data text
);

create table if not exists public.workshops (
  phone text primary key,
  owner_id uuid references auth.users (id) on delete cascade,
  workshop_name text not null,
  specialty text not null,
  address text not null
);

create table if not exists public.requests (
  id bigint primary key,
  owner_id uuid references auth.users (id) on delete cascade,
  mechanic_id uuid references auth.users (id) on delete set null,
  owner_phone text not null,
  car_id bigint not null,
  mechanic_phone text not null,
  service_type text not null,
  notes text,
  status text not null check (status in ('pending', 'accepted', 'inProgress', 'rejected', 'completed')),
  created_at date not null
);

create table if not exists public.maintenance_records (
  id bigint primary key,
  car_id bigint not null,
  request_id bigint not null unique,
  title text not null,
  date date not null
);

-- ترقية آمنة لو الجداول كانت موجودة من نسخة أقدم.
alter table public.cars add column if not exists owner_id uuid references auth.users (id) on delete cascade;
alter table public.requests add column if not exists owner_id uuid references auth.users (id) on delete cascade;
alter table public.requests add column if not exists mechanic_id uuid references auth.users (id) on delete set null;
alter table public.workshops add column if not exists owner_id uuid references auth.users (id) on delete cascade;

update public.cars c set owner_id = p.id from public.profiles p where c.owner_id is null and p.phone = c.owner_phone;
update public.requests r set owner_id = p.id from public.profiles p where r.owner_id is null and p.phone = r.owner_phone;
update public.requests r set mechanic_id = p.id from public.profiles p where r.mechanic_id is null and p.phone = r.mechanic_phone;
update public.workshops w set owner_id = p.id from public.profiles p where w.owner_id is null and p.phone = w.phone;

create index if not exists cars_owner_phone_idx on public.cars (owner_phone);
create index if not exists cars_owner_id_idx on public.cars (owner_id);
create index if not exists requests_owner_phone_idx on public.requests (owner_phone);
create index if not exists requests_mechanic_phone_idx on public.requests (mechanic_phone);
create index if not exists requests_owner_id_idx on public.requests (owner_id);
create index if not exists requests_mechanic_id_idx on public.requests (mechanic_id);
create index if not exists maintenance_car_id_idx on public.maintenance_records (car_id);
create index if not exists workshops_owner_id_idx on public.workshops (owner_id);

-- الملكية بتتضبط من الجلسة، ومش بتتغير بتعديل العميل.
create or replace function public.set_car_owner()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' then
    new.owner_id := old.owner_id;
    new.owner_phone := old.owner_phone;
  else
    new.owner_id := auth.uid();
    select phone into new.owner_phone from public.profiles where id = auth.uid();
  end if;
  return new;
end;
$$;

drop trigger if exists cars_set_owner on public.cars;
create trigger cars_set_owner before insert or update on public.cars
for each row execute function public.set_car_owner();

create or replace function public.set_request_owner()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' then
    new.owner_id := old.owner_id;
    new.owner_phone := old.owner_phone;
    new.car_id := old.car_id;
    new.created_at := old.created_at;
  else
    new.owner_id := auth.uid();
    select phone into new.owner_phone from public.profiles where id = auth.uid();
  end if;
  select id into new.mechanic_id from public.profiles where phone = new.mechanic_phone;
  return new;
end;
$$;

drop trigger if exists requests_set_owner on public.requests;
create trigger requests_set_owner before insert or update on public.requests
for each row execute function public.set_request_owner();

create or replace function public.set_workshop_owner()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' then
    new.owner_id := old.owner_id;
    new.phone := old.phone;
  else
    new.owner_id := auth.uid();
    select phone into new.phone from public.profiles where id = auth.uid();
  end if;
  return new;
end;
$$;

drop trigger if exists workshops_set_owner on public.workshops;
create trigger workshops_set_owner before insert or update on public.workshops
for each row execute function public.set_workshop_owner();

alter table public.profiles enable row level security;
alter table public.cars enable row level security;
alter table public.workshops enable row level security;
alter table public.requests enable row level security;
alter table public.maintenance_records enable row level security;

drop policy if exists "authenticated_all" on public.profiles;
drop policy if exists "authenticated_all" on public.cars;
drop policy if exists "authenticated_all" on public.workshops;
drop policy if exists "authenticated_all" on public.requests;
drop policy if exists "authenticated_all" on public.maintenance_records;

drop policy if exists "profiles_select_self_or_related" on public.profiles;
drop policy if exists "profiles_insert_self" on public.profiles;
drop policy if exists "profiles_update_self" on public.profiles;
drop policy if exists "cars_select_owner_or_assigned" on public.cars;
drop policy if exists "cars_insert_owner" on public.cars;
drop policy if exists "cars_update_owner" on public.cars;
drop policy if exists "cars_delete_owner" on public.cars;
drop policy if exists "workshops_select_authenticated" on public.workshops;
drop policy if exists "workshops_insert_own" on public.workshops;
drop policy if exists "workshops_update_own" on public.workshops;
drop policy if exists "workshops_delete_own" on public.workshops;
drop policy if exists "requests_select_participant" on public.requests;
drop policy if exists "requests_insert_owner" on public.requests;
drop policy if exists "requests_update_participant" on public.requests;
drop policy if exists "requests_delete_owner" on public.requests;
drop policy if exists "records_select_owner_or_mechanic" on public.maintenance_records;
drop policy if exists "records_insert_mechanic" on public.maintenance_records;
drop policy if exists "records_update_mechanic" on public.maintenance_records;

-- البروفايل: صاحبه، أو طرف في طلب مشترك.
create policy "profiles_select_self_or_related" on public.profiles
  for select to authenticated
  using (
    id = auth.uid()
    or exists (
      select 1 from public.requests r
      where (r.owner_id = profiles.id and r.mechanic_id = auth.uid())
         or (r.mechanic_id = profiles.id and r.owner_id = auth.uid())
    )
  );
create policy "profiles_insert_self" on public.profiles
  for insert to authenticated with check (id = auth.uid());
create policy "profiles_update_self" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- العربيات: صاحبها، أو الميكانيكي المسند له طلب عليها.
create policy "cars_select_owner_or_assigned" on public.cars
  for select to authenticated
  using (
    owner_id = auth.uid()
    or exists (
      select 1 from public.requests r
      where r.car_id = cars.id and r.mechanic_id = auth.uid()
    )
  );
create policy "cars_insert_owner" on public.cars
  for insert to authenticated with check (owner_id = auth.uid());
create policy "cars_update_owner" on public.cars
  for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "cars_delete_owner" on public.cars
  for delete to authenticated using (owner_id = auth.uid());

-- الورش: الكل يقرأ، وصاحبها بس يكتب.
create policy "workshops_select_authenticated" on public.workshops
  for select to authenticated using (true);
create policy "workshops_insert_own" on public.workshops
  for insert to authenticated with check (owner_id = auth.uid());
create policy "workshops_update_own" on public.workshops
  for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "workshops_delete_own" on public.workshops
  for delete to authenticated using (owner_id = auth.uid());

-- الطلبات: الطرفين بس.
create policy "requests_select_participant" on public.requests
  for select to authenticated
  using (owner_id = auth.uid() or mechanic_id = auth.uid());
create policy "requests_insert_owner" on public.requests
  for insert to authenticated with check (owner_id = auth.uid());
create policy "requests_update_participant" on public.requests
  for update to authenticated
  using (owner_id = auth.uid() or mechanic_id = auth.uid())
  with check (owner_id = auth.uid() or mechanic_id = auth.uid());
create policy "requests_delete_owner" on public.requests
  for delete to authenticated using (owner_id = auth.uid());

-- سجل الصيانة: صاحب العربية أو الميكانيكي المسند له الطلب.
create policy "records_select_owner_or_mechanic" on public.maintenance_records
  for select to authenticated
  using (
    exists (
      select 1 from public.cars c
      where c.id = maintenance_records.car_id and c.owner_id = auth.uid()
    )
    or exists (
      select 1 from public.requests r
      where r.id = maintenance_records.request_id and r.mechanic_id = auth.uid()
    )
  );
create policy "records_insert_mechanic" on public.maintenance_records
  for insert to authenticated
  with check (
    exists (
      select 1 from public.requests r
      where r.id = maintenance_records.request_id and r.mechanic_id = auth.uid()
    )
  );
create policy "records_update_mechanic" on public.maintenance_records
  for update to authenticated
  using (
    exists (
      select 1 from public.requests r
      where r.id = maintenance_records.request_id and r.mechanic_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.requests r
      where r.id = maintenance_records.request_id and r.mechanic_id = auth.uid()
    )
  );

-- حد لعدد محاولات التسجيل من نفس العنوان، عشان مفيش حسابات وهمية بالجملة.
create table if not exists public.signup_attempts (
  id bigint generated always as identity primary key,
  ip text not null,
  created_at timestamptz not null default now()
);

create index if not exists signup_attempts_ip_created_idx
  on public.signup_attempts (ip, created_at desc);

alter table public.signup_attempts enable row level security;
revoke all on table public.signup_attempts from anon, authenticated;

create or replace function public.consume_signup_attempt(p_ip text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  ip_count int;
  total_count int;
begin
  delete from public.signup_attempts where created_at < now() - interval '1 day';

  select count(*) into ip_count from public.signup_attempts
    where ip = p_ip and created_at > now() - interval '1 hour';
  if ip_count >= 10 then
    return 'ip';
  end if;

  select count(*) into total_count from public.signup_attempts
    where created_at > now() - interval '1 hour';
  if total_count >= 100 then
    return 'global';
  end if;

  insert into public.signup_attempts (ip) values (p_ip);
  return 'ok';
end;
$$;

revoke all on function public.consume_signup_attempt(text) from public, anon, authenticated;
grant execute on function public.consume_signup_attempt(text) to service_role;

-- دوال التريجر مش محتاجة تتاح عبر الـAPI لأي مستخدم.
revoke execute on function public.set_car_owner() from public, anon, authenticated;
revoke execute on function public.set_request_owner() from public, anon, authenticated;
revoke execute on function public.set_workshop_owner() from public, anon, authenticated;
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
