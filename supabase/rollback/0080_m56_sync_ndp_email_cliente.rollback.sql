-- ROLLBACK 0080 · M56 · SYNC-NDP-02 · Cliente de e-mail completo
-- Só para laboratório descartável ou TESTE sem uso real da caixa nova. Depois de usada,
-- prefira forward-fix (apps/portal/README.md): este rollback APAGA contas Gmail/Outlook
-- conectadas, pastas, regras e chaves, e perde estrela, lixo, Cco e pasta das mensagens.
-- Recusa (sem mudar nada) se houver rascunho, mensagem em conta que não é a "empresa"
-- ou a mesma mensagem recebida em duas contas da mesma empresa: decidir com o Joaquim antes.

begin;

do $$
begin
  if exists (select 1 from public.email_messages where status = 'draft') then
    raise exception 'ROLLBACK 0080 RECUSADO: há rascunhos (status draft), que a 0077 não aceita';
  end if;
  if exists (select 1 from public.email_messages m join public.email_accounts a on a.id = m.account_id
              where a.kind <> 'empresa') then
    raise exception 'ROLLBACK 0080 RECUSADO: há mensagens de contas Gmail/Outlook';
  end if;
  if exists (select 1 from public.email_messages
              where direction = 'inbound' and external_message_id is not null
              group by tenant_id, external_message_id having count(*) > 1) then
    raise exception 'ROLLBACK 0080 RECUSADO: mesma mensagem recebida duas vezes na empresa (o índice da 0077 não volta)';
  end if;
end;
$$;

drop policy if exists email_messages_caixa_le on public.email_messages;
create policy email_messages_gestao_le on public.email_messages
  for select to authenticated
  using (public.varejo_tem_papel(email_messages.tenant_id, array['master', 'gerente']));

drop trigger if exists trg_email_messages_antes_inserir on public.email_messages;
drop trigger if exists trg_email_folders_antes_apagar on public.email_folders;
drop trigger if exists trg_email_folders_conferir on public.email_folders;

drop index if exists public.idx_email_messages_conta_pasta;
drop index if exists public.idx_email_messages_pasta_cliente;
drop index if exists public.idx_email_messages_estrela;
drop index if exists public.idx_email_messages_lixo;
drop index if exists public.idx_email_messages_remetente;
drop index if exists public.uq_email_messages_dedupe_inbound;
create unique index uq_email_messages_dedupe_inbound on public.email_messages (tenant_id, external_message_id)
  where direction = 'inbound' and external_message_id is not null;

alter table public.email_messages
  drop constraint if exists email_messages_conta_fkey,
  drop constraint if exists email_messages_pasta_fkey,
  drop constraint if exists email_messages_folder_check,
  drop constraint if exists email_messages_folder_custom_check,
  drop column if exists account_id,
  drop column if exists folder,
  drop column if exists folder_id,
  drop column if exists starred,
  drop column if exists trashed_at,
  drop column if exists folder_before,
  drop column if exists bcc_emails,
  drop column if exists remote_id;

alter table public.email_messages drop constraint email_messages_status_check;
alter table public.email_messages add constraint email_messages_status_check
  check (status in ('queued', 'sent', 'delivered', 'opened', 'clicked', 'bounced',
                    'complained', 'received', 'failed', 'canceled'));

drop table if exists public.email_rules;
drop table if exists public.email_account_access;
drop table if exists public.email_folders;
drop table if exists public.email_accounts;

drop function if exists public.email_pode_ver_conta(uuid);
drop function if exists public.email_messages_antes_inserir();
drop function if exists public.email_folders_antes_apagar();
drop function if exists public.email_folders_conferir();
drop function if exists public.email_conta_empresa(uuid, text);
drop function if exists public.email_endereco_de(text);

do $$
begin
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    delete from supabase_migrations.schema_migrations where version = '0080';
  end if;
end;
$$;

commit;
