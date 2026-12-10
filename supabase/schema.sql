-- XIQ order system — run this complete script in Supabase SQL Editor.
-- Then create an admin user in Supabase Authentication > Users and add their UUID below.
create extension if not exists pgcrypto;

create table if not exists public.xiq_inventory (
  id boolean primary key default true check (id = true),
  available numeric(20,2) not null check (available >= 0),
  updated_at timestamptz not null default now()
);
insert into public.xiq_inventory (id, available)
values (true, 1400000)
on conflict (id) do nothing;

create table if not exists public.xiq_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table if not exists public.xiq_orders (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  amount numeric(20,2) not null check (amount > 0 and amount <= 1400000),
  tx_hash text not null unique check (length(tx_hash) between 20 and 160),
  recipient_wallet text not null check (length(recipient_wallet) between 20 and 120),
  status text not null default 'pending' check (status in ('pending','approved','rejected','fulfilled')),
  admin_note text,
  reviewed_at timestamptz,
  fulfilled_at timestamptz
);

alter table public.xiq_inventory enable row level security;
alter table public.xiq_admins enable row level security;
alter table public.xiq_orders enable row level security;

drop policy if exists "Anyone can read available XIQ" on public.xiq_inventory;
create policy "Anyone can read available XIQ" on public.xiq_inventory for select to anon, authenticated using (true);

drop policy if exists "Admins can read admin list" on public.xiq_admins;
create policy "Admins can read admin list" on public.xiq_admins for select to authenticated using (user_id = auth.uid());

drop policy if exists "Public can submit purchase requests" on public.xiq_orders;
create policy "Public can submit purchase requests" on public.xiq_orders for insert to anon, authenticated
with check (status = 'pending' and admin_note is null and reviewed_at is null and fulfilled_at is null);

drop policy if exists "Admins can view all orders" on public.xiq_orders;
create policy "Admins can view all orders" on public.xiq_orders for select to authenticated
using (exists (select 1 from public.xiq_admins a where a.user_id = auth.uid()));

drop policy if exists "Admins can update orders" on public.xiq_orders;
create policy "Admins can update orders" on public.xiq_orders for update to authenticated
using (exists (select 1 from public.xiq_admins a where a.user_id = auth.uid()))
with check (exists (select 1 from public.xiq_admins a where a.user_id = auth.uid()));

grant select on public.xiq_inventory to anon, authenticated;
grant insert on public.xiq_orders to anon, authenticated;
grant select, update on public.xiq_orders to authenticated;
grant select on public.xiq_admins to authenticated;

create or replace function public.xiq_process_order_status()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    if new.status in ('approved','rejected') and old.status = 'pending' then
      new.reviewed_at := now();
    elsif new.status = 'fulfilled' and old.status = 'approved' then
      new.fulfilled_at := now();
    elsif new.status = 'approved' and old.status = 'rejected' then
      raise exception 'Rejected orders cannot be re-approved';
    elsif new.status = 'fulfilled' and old.status <> 'approved' then
      raise exception 'Only approved orders can be marked fulfilled';
    elsif old.status = 'pending' and new.status = 'approved' then
      update public.xiq_inventory set available = available - new.amount, updated_at = now()
      where id = true and available >= new.amount;
      if not found then raise exception 'Not enough XIQ inventory available'; end if;
    elsif old.status = 'approved' and new.status = 'rejected' then
      update public.xiq_inventory set available = available + old.amount, updated_at = now();
      new.reviewed_at := now();
    elsif old.status not in ('pending','approved') then
      raise exception 'Invalid order status transition';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists xiq_order_status_trigger on public.xiq_orders;
create trigger xiq_order_status_trigger before update of status on public.xiq_orders
for each row execute function public.xiq_process_order_status();

-- ADMIN SETUP:
-- 1) Create your own user in Supabase Authentication > Users.
-- 2) Copy that user's UUID.
-- 3) Run this SQL after replacing the placeholder:
-- insert into public.xiq_admins (user_id) values ('YOUR-USER-UUID');
-- Never put the service_role key in website files.
