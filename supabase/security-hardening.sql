-- MoryaBilling security hardening migration.
-- Run this in Supabase SQL Editor after pos-workflow.sql and multi-tenant-migration.sql.
-- This migration is fail-closed: every POS row is restricted to the signed-in
-- user's restaurant, and unknown/extra permissive policies are removed.

begin;

-- Harden the tenant lookup function. It returns only the current user's
-- restaurant and cannot be used by anonymous clients.
create or replace function public.current_restaurant_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select rm.restaurant_id
  from public.restaurant_members as rm
  where rm.user_id = auth.uid()
  limit 1
$$;

revoke all on function public.current_restaurant_id() from public;
revoke all on function public.current_restaurant_id() from anon;
grant execute on function public.current_restaurant_id() to authenticated;

-- Harden the signup trigger function against search_path manipulation.
create or replace function public.create_restaurant_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_restaurant_id uuid;
  restaurant_name text;
begin
  restaurant_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'restaurant_name'), ''),
    'My Restaurant'
  );
  insert into public.restaurants (name)
  values (restaurant_name)
  returning id into new_restaurant_id;

  insert into public.restaurant_members (restaurant_id, user_id, role)
  values (new_restaurant_id, new.id, 'owner');

  return new;
end
$$;

revoke all on function public.create_restaurant_for_new_user() from public;
revoke all on function public.create_restaurant_for_new_user() from anon;
revoke all on function public.create_restaurant_for_new_user() from authenticated;

-- Remove EVERY existing policy on these tables. PostgreSQL permissive policies
-- are OR-combined, so leaving one broad policy would defeat tenant isolation.
do $$
declare
  p record;
begin
  for p in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in (
        'restaurants',
        'restaurant_members',
        'pos_menu_items',
        'pos_restaurant_tables',
        'pos_restaurant_settings',
        'pos_bills',
        'pos_active_orders'
      )
  loop
    execute format(
      'drop policy %I on %I.%I',
      p.policyname, p.schemaname, p.tablename
    );
  end loop;
end
$$;

alter table public.restaurants enable row level security;
alter table public.restaurants force row level security;
alter table public.restaurant_members enable row level security;
alter table public.restaurant_members force row level security;

alter table public.pos_menu_items enable row level security;
alter table public.pos_menu_items force row level security;
alter table public.pos_restaurant_tables enable row level security;
alter table public.pos_restaurant_tables force row level security;
alter table public.pos_restaurant_settings enable row level security;
alter table public.pos_restaurant_settings force row level security;
alter table public.pos_bills enable row level security;
alter table public.pos_bills force row level security;
alter table public.pos_active_orders enable row level security;
alter table public.pos_active_orders force row level security;

-- Users can see only their own restaurant and their own membership record.
create policy restaurants_member_read
on public.restaurants for select to authenticated
using (id = (select public.current_restaurant_id()));

create policy restaurant_members_self_read
on public.restaurant_members for select to authenticated
using (user_id = (select auth.uid()));

-- Restaurant-scoped access for all POS data. No tenant membership means
-- current_restaurant_id() is NULL, so reads/writes are denied.
create policy pos_menu_tenant_access
on public.pos_menu_items for all to authenticated
using (restaurant_id = (select public.current_restaurant_id()))
with check (restaurant_id = (select public.current_restaurant_id()));

create policy pos_tables_tenant_access
on public.pos_restaurant_tables for all to authenticated
using (restaurant_id = (select public.current_restaurant_id()))
with check (restaurant_id = (select public.current_restaurant_id()));

create policy pos_settings_tenant_access
on public.pos_restaurant_settings for all to authenticated
using (restaurant_id = (select public.current_restaurant_id()))
with check (restaurant_id = (select public.current_restaurant_id()));

create policy pos_bills_tenant_access
on public.pos_bills for all to authenticated
using (restaurant_id = (select public.current_restaurant_id()))
with check (restaurant_id = (select public.current_restaurant_id()));

create policy pos_drafts_tenant_access
on public.pos_active_orders for all to authenticated
using (restaurant_id = (select public.current_restaurant_id()))
with check (restaurant_id = (select public.current_restaurant_id()));

-- Least-privilege table grants. RLS remains the row-level boundary.
revoke all on public.restaurants, public.restaurant_members,
  public.pos_menu_items, public.pos_restaurant_tables,
  public.pos_restaurant_settings, public.pos_bills,
  public.pos_active_orders from anon;

revoke insert, update, delete on public.restaurants,
  public.restaurant_members from authenticated;
grant select on public.restaurants, public.restaurant_members to authenticated;

grant select, insert, update, delete on
  public.pos_menu_items,
  public.pos_restaurant_tables,
  public.pos_restaurant_settings,
  public.pos_bills,
  public.pos_active_orders
to authenticated;

-- Helpful indexes for tenant-filtered queries and membership checks.
create index if not exists restaurant_members_user_id_idx
  on public.restaurant_members (user_id);
create index if not exists pos_menu_items_restaurant_idx
  on public.pos_menu_items (restaurant_id);
create index if not exists pos_bills_restaurant_created_idx
  on public.pos_bills (restaurant_id, created_at desc);
create index if not exists pos_active_orders_restaurant_idx
  on public.pos_active_orders (restaurant_id);

commit;

-- After running, verify policies and RLS in Supabase Dashboard.
-- Never expose the service_role key in browser code or NEXT_PUBLIC_* variables.
