-- PREFLIGHT 0080 · M56 · SYNC-NDP-02 · Cliente de e-mail completo (NDP 0064)
-- Somente leitura. Rodar antes de aplicar 0080 (estado: 0072 a 0079 aplicadas).
-- Sem exceção = pronto para aplicar. O SELECT do fim mostra, por empresa, a conta "empresa"
-- que a 0080 vai criar e quantas mensagens antigas vão para ela.

do $$
begin
  if current_setting('server_version_num')::int < 150000 then
    raise exception 'PREFLIGHT 1 FALHOU: "on delete set null (coluna)" pede PostgreSQL 15 ou mais novo (está %)', current_setting('server_version');
  end if;
  if to_regclass('public.email_messages') is null
     or not exists (select 1 from pg_constraint where conname = 'email_messages_status_check'
                       and conrelid = 'public.email_messages'::regclass) then
    raise exception 'PREFLIGHT 2 FALHOU: email_messages da 0077 (com email_messages_status_check) ausente';
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'email_messages'
                    and policyname = 'email_messages_gestao_le') then
    raise exception 'PREFLIGHT 3 FALHOU: policy email_messages_gestao_le da 0077 ausente';
  end if;
  if to_regclass('public.uq_email_messages_dedupe_inbound') is null then
    raise exception 'PREFLIGHT 4 FALHOU: índice uq_email_messages_dedupe_inbound da 0077 ausente';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'varejo_profiles_tenant_user_key'
                    and conrelid = 'public.varejo_profiles'::regclass) then
    raise exception 'PREFLIGHT 5 FALHOU: varejo_profiles (tenant_id, user_id) único da 0072 ausente';
  end if;
  if to_regclass('public.tenant_company') is null then
    raise exception 'PREFLIGHT 6 FALHOU: tenant_company da 0076 ausente';
  end if;
  if to_regclass('public.email_accounts') is not null
     or to_regclass('public.email_account_access') is not null
     or to_regclass('public.email_folders') is not null
     or to_regclass('public.email_rules') is not null
     or exists (select 1 from information_schema.columns where table_schema = 'public'
                   and table_name = 'email_messages' and column_name = 'account_id') then
    raise exception 'PREFLIGHT 7 FALHOU: tabelas ou colunas da 0080 já existem (0080 já aplicada?)';
  end if;
  if exists (select 1 from public.email_messages
              where status not in ('queued', 'sent', 'delivered', 'opened', 'clicked', 'bounced',
                                   'complained', 'received', 'failed', 'canceled')) then
    raise exception 'PREFLIGHT 8 FALHOU: email_messages com status fora da lista da 0077';
  end if;
  raise notice 'PREFLIGHT 0080 OK: pode aplicar';
end;
$$;

-- Para conferir antes (não muda nada): por empresa, mensagens e candidatos de endereço.
select t.nome as empresa,
       (select count(*) from public.email_messages m where m.tenant_id = t.id) as mensagens,
       (select m.from_email from public.email_messages m
         where m.tenant_id = t.id and m.direction = 'outbound' order by m.created_at desc limit 1) as ultimo_remetente,
       (select m.to_emails ->> 0 from public.email_messages m
         where m.tenant_id = t.id and m.direction = 'inbound' order by m.created_at desc limit 1) as ultimo_destino,
       (select c.email from public.tenant_company c where c.tenant_id = t.id) as email_cadastro,
       (select count(*) from public.varejo_profiles p
         where p.tenant_id = t.id and p.role = 'gerente' and p.status = 'ativo') as gerentes_com_chave
  from public.tenants t
 where exists (select 1 from public.email_messages m where m.tenant_id = t.id)
    or exists (select 1 from public.tenant_company c where c.tenant_id = t.id)
 order by t.nome;
