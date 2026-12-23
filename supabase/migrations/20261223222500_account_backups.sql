-- Um backup por conta. O conteúdo é o mesmo arquivo .json do backup do app, sem os retratos.
create table public.backups (
  user_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  content text not null check (octet_length(content) <= 1048576),
  updated_at timestamptz not null default now()
);

alter table public.backups enable row level security;

-- Sem conta não há acesso. Com conta, só à própria linha.
revoke all on public.backups from anon, authenticated;
grant select on public.backups to authenticated;
grant insert (user_id, content), update (user_id, content) on public.backups to authenticated;

create policy "ler o próprio backup" on public.backups
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "criar o próprio backup" on public.backups
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "trocar o próprio backup" on public.backups
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- A data é sempre a do servidor: o relógio do celular pode estar errado.
create function public.touch_backup() returns trigger
  language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;
revoke all on function public.touch_backup() from public, anon, authenticated;

create trigger backups_touch before insert or update on public.backups
  for each row execute function public.touch_backup();

-- A Google Play exige excluir a conta pelo app. Apaga só quem chama; o backup vai junto (cascade).
create function public.delete_my_account() returns void
  language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'sem conta' using errcode = '42501';
  end if;
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
