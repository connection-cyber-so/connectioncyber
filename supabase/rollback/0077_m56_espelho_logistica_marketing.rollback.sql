-- ROLLBACK 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Só para banco local descartável ou TESTE antes da G4.
-- Recusa rodar se qualquer tabela por empresa da 0077 tiver linha
-- (marketplace_channels é carga global fixa e não conta).
-- Exige que a 0078 já tenha sido desfeita.
-- O bucket email-attachments não é apagado (ver o fim do arquivo).
-- Depois do rollback, venda com entrega volta a dar ENTREGA_INDISPONIVEL (0075, SQL dinâmico).

begin;

do $$
declare
  t text;
  v_qtd bigint;
begin
  foreach t in array array[
    'entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
    'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
    'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
    'product_reviews', 'insight_cartas', 'publications', 'marketplace_accounts',
    'marketplace_listings', 'marketplace_jobs', 'marketplace_orders', 'marketplace_webhooks'
  ] loop
    if to_regclass('public.' || t) is not null then
      execute format('select count(*) from public.%I', t) into v_qtd;
      if v_qtd > 0 then
        raise exception 'ROLLBACK 0077 RECUSADO: public.% tem % linha(s). Exportar antes.', t, v_qtd;
      end if;
    end if;
  end loop;
end;
$$;

drop function if exists public.marketplace_reprocess(uuid, uuid);
drop function if exists public.marketplace_finish(uuid, uuid, boolean, text);
drop function if exists public.marketplace_claim(uuid, integer);
drop function if exists public.marketplace_enqueue(uuid, uuid, uuid, uuid, text, jsonb, text, integer);

drop table if exists public.marketplace_webhooks;
drop table if exists public.marketplace_orders;
drop table if exists public.marketplace_jobs;
drop table if exists public.marketplace_listings;
drop table if exists public.marketplace_accounts;
drop table if exists public.marketplace_channels;
drop table if exists public.publications;
drop table if exists public.insight_cartas;
drop table if exists public.product_reviews;
drop table if exists public.review_requests;
drop table if exists public.customer_reactivation;
drop table if exists public.marketing_config;
drop table if exists public.cart_recovery_sends;
drop table if exists public.cart_recovery_rules;
drop table if exists public.cobranca_envios;
drop table if exists public.cobranca_reguas;
drop table if exists public.club_subscriptions;
drop table if exists public.club_plans;
drop table if exists public.email_messages;
drop table if exists public.freight_tabelas;
drop table if exists public.entrega_eventos;
drop table if exists public.entregas;

alter table public.varejo_profiles drop constraint if exists varejo_profiles_tenant_id_id_key;

-- O bucket email-attachments fica: o Supabase barra delete direto em storage.buckets
-- (storage.protect_delete) e o desvio não é usado aqui. Ele é privado, sem policy, e a 0077
-- reaplicada não o duplica (on conflict do nothing). Apagar, se preciso, pelo painel ou API.
do $$
begin
  raise notice 'ROLLBACK 0077: bucket email-attachments mantido (% arquivo(s))',
    (select count(*) from storage.objects where bucket_id = 'email-attachments');
end;
$$;

commit;
