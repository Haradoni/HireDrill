create table public.practice_results (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null check (id ~ '^[0-9a-f]{32}$'),
  result jsonb check (result is null or (jsonb_typeof(result) = 'object' and octet_length(result::text) <= 131072)),
  primary key (user_id, id)
);

alter table public.practice_results enable row level security;
revoke all on public.practice_results from public, anon, authenticated;
grant select, insert on public.practice_results to authenticated;
grant update (result) on public.practice_results to authenticated;

create policy "Read own practice results" on public.practice_results
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "Insert own practice results" on public.practice_results
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Remove own practice results" on public.practice_results
  for update to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and result is null);
