-- ROLLBACK 0071 · M55-G3 · Financeiro da Connection Cyber
-- Recusa rodar se já houver título pago (dado financeiro real).

begin;

do $$
begin
  if to_regclass('public.cc_fin_titulos') is not null
     and exists (select 1 from public.cc_fin_titulos where status = 'pago') then
    raise exception 'ROLLBACK 0071 RECUSADO: há títulos pagos. Exportar antes.';
  end if;
end;
$$;

drop table if exists public.cc_fin_eventos;
drop table if exists public.cc_fin_titulos;
drop table if exists public.cc_fin_contrato_valores;
drop table if exists public.cc_fin_contratos;

drop function if exists public.loja_painel_pagamentos(date);
drop function if exists public.loja_painel_assinaturas();
drop function if exists public.cc_fin_alterar_status(uuid, text, text);
drop function if exists public.cc_fin_baixar_titulo(uuid, date, int, text);
drop function if exists public.cc_fin_gerar_titulos(date);
drop function if exists public.cc_fin_exigir_admin();
drop function if exists public.cc_eh_admin();
drop function if exists public.cc_vencimento(date, int);
drop function if exists public.cc_proximo_dia_util(date);
drop function if exists public.cc_eh_dia_util(date);
drop function if exists public.cc_pascoa(int);

commit;
