-- ROLLBACK 0078 · M56-G1 · Espelho NDP: preparar empresa
-- Só para banco local descartável ou TESTE antes da G4.
-- Tira só a função. As linhas que ela já criou (plano de contas, centros, locais, clube,
-- régua, carrinho, marketing, balcão) são dados das tabelas da 0072 a 0077 e ficam:
-- o aviso abaixo mostra quantas empresas foram preparadas.
-- Rodar ANTES do rollback da 0077.

begin;

do $$
declare v_qtd bigint;
begin
  select count(distinct tenant_id) into v_qtd from public.marketing_config;
  if v_qtd > 0 then
    raise notice 'ROLLBACK 0078: % empresa(s) já preparada(s); as linhas ficam nas tabelas da 0072 a 0077', v_qtd;
  end if;
end;
$$;

drop function if exists public.varejo_preparar_empresa(uuid);

commit;
