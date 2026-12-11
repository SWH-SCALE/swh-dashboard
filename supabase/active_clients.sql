-- Active Clients tab: shared client records, change log and file storage.
-- Safe to run more than once.

create table if not exists public.active_clients (
  id          text primary key,
  name        text not null,
  status      text not null default 'active' check (status in ('active', 'paused', 'complete')),
  start_date  date,
  end_date    date,
  data        jsonb not null default '{}'::jsonb,
  updated_at  timestamptz not null default now()
);

create table if not exists public.active_client_changes (
  id          uuid primary key default gen_random_uuid(),
  client_id   text not null,
  changed_at  timestamptz not null default now(),
  changes     jsonb not null
);

alter table public.active_clients        enable row level security;
alter table public.active_client_changes enable row level security;

grant select, insert, update on public.active_clients        to anon, authenticated;
grant select, insert         on public.active_client_changes to anon, authenticated;

drop policy if exists "Dashboard reads active clients" on public.active_clients;
create policy "Dashboard reads active clients" on public.active_clients
  for select to anon, authenticated using (true);
drop policy if exists "Dashboard adds active clients" on public.active_clients;
create policy "Dashboard adds active clients" on public.active_clients
  for insert to anon, authenticated with check (true);
drop policy if exists "Dashboard edits active clients" on public.active_clients;
create policy "Dashboard edits active clients" on public.active_clients
  for update to anon, authenticated using (true) with check (true);

-- The change log can be added to and read, never edited or deleted.
drop policy if exists "Dashboard reads client changes" on public.active_client_changes;
create policy "Dashboard reads client changes" on public.active_client_changes
  for select to anon, authenticated using (true);
drop policy if exists "Dashboard logs client changes" on public.active_client_changes;
create policy "Dashboard logs client changes" on public.active_client_changes
  for insert to anon, authenticated with check (true);

-- Private bucket for uploaded contracts and documents. Files open through
-- short-lived signed links; uploads cannot overwrite or delete a file.
insert into storage.buckets (id, name, public)
values ('active-client-files', 'active-client-files', false)
on conflict (id) do nothing;

drop policy if exists "Dashboard uploads client files" on storage.objects;
create policy "Dashboard uploads client files" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'active-client-files');
drop policy if exists "Dashboard opens client files" on storage.objects;
create policy "Dashboard opens client files" on storage.objects
  for select to anon, authenticated using (bucket_id = 'active-client-files');

notify pgrst, 'reload schema';
