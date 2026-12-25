-- =====================================================================
-- 05_PRECOS.SQL — preços dos produtos
-- Rode DEPOIS do 02_migracao.sql (SQL Editor > New query > Run).
-- Idempotente e não apaga dados. Produtos começam sem preço (NULL);
-- o Marketing preenche em Produtos > Editar.
-- =====================================================================
alter table public.materiais_mpdv
  add column if not exists preco numeric(10,2) check (preco >= 0);

-- Preço no momento do envio: reajustes não alteram pedidos antigos
alter table public.solicitacao_itens_mpdv
  add column if not exists preco_unitario numeric(10,2);

grant update (preco) on public.materiais_mpdv to authenticated;

create or replace function public.mpdv_item_preco() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  select m.preco into new.preco_unitario from public.materiais_mpdv m where m.id = new.material_id;
  return new;
end $$;
revoke all on function public.mpdv_item_preco() from public, anon, authenticated;

drop trigger if exists mpdv_item_preco on public.solicitacao_itens_mpdv;
create trigger mpdv_item_preco before insert on public.solicitacao_itens_mpdv
  for each row execute function public.mpdv_item_preco();

-- Faz a API do Supabase enxergar as colunas novas na hora
notify pgrst, 'reload schema';
