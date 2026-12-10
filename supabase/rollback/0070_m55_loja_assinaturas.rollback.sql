-- ROLLBACK 0070 · M55 · Loja ConnectionCyber (assinaturas)
-- ATENÇÃO: apaga assinaturas, pagamentos, direitos, webhooks e auditoria da loja.
-- Só para laboratório ou antes da 1ª venda. Com venda registrada, preferir forward-fix:
-- pagamento fica guardado pelo prazo fiscal (5 anos).
-- Não toca em public.users, roles, user_roles nem handle_new_user.

begin;

do $$
begin
  if to_regclass('public.loja_payments') is not null
     and exists (select 1 from public.loja_payments where status = 'approved') then
    raise exception 'ROLLBACK 0070 RECUSADO: há pagamento aprovado na loja (guarda fiscal)';
  end if;
end
$$;

drop table if exists public.loja_audit_logs;
drop table if exists public.loja_webhook_events;
drop table if exists public.loja_entitlements;
drop table if exists public.loja_payments;
drop table if exists public.loja_subscriptions;

drop function if exists public.loja_revogar_acesso(uuid, text, uuid);
drop function if exists public.loja_conceder_acesso(uuid, text, text, uuid, timestamptz, text, uuid);
drop function if exists public.loja_registrar_pagamento(text, text, text, int, timestamptz);
drop function if exists public.loja_sincronizar_assinatura(text, text, timestamptz);
drop function if exists public.loja_tem_acesso(text);
drop function if exists public.loja_eh_admin();
drop function if exists public.loja_usuario_eh_admin(uuid);
drop function if exists public.loja_definir_updated_at();

commit;
