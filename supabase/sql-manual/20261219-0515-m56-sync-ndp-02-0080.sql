-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 SYNC-NDP-02: migration 0080 (NDP 0064: cliente de e-mail com contas, chave do master,
-- pastas e regras), numa transação só.
-- Gerado por supabase\validation\build-0080-transaction.mjs a partir dos arquivos abaixo
-- (SHA-256). Não editar à mão: gerar de novo.
-- Ordem: preflight -> 0080 -> verificação. Se qualquer parte falhar, dá erro e NADA fica gravado.
-- Rodar uma vez só. Se rodar de novo, o preflight recusa (0080 já aplicada) e nada muda.
-- Resultado esperado no fim: 1 linha, migration 0080, checagens 12, ok 12, falhas 0.
--
-- SHA-256 d600336f3c4e18e2d7cfd2590430f55954c534f5255171ea65afd900398c8d62  supabase\preflight\0080_m56_sync_ndp_email_cliente_preflight.sql
-- SHA-256 9f21ea18debc09e169a9bb6d0f0d92496035a7d02fdcf5c202039da3f7823460  supabase\migrations\0080_m56_sync_ndp_email_cliente.sql
-- SHA-256 8ad857260d37215dfd5a67e5cb1ebd003c4459c7fd91ac0f03b5d105ad3a19e3  supabase\verification\m56_0080_post_apply.sql

begin;
create temp table sync02_verificacao (migration text, checagem text, ok boolean) on commit preserve rows;

-- ======================================================================================
-- preflight 0080
-- ======================================================================================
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

-- ======================================================================================
-- migration 0080
-- ======================================================================================
-- 0080 · M56 · SYNC-NDP-02 · Cliente de e-mail completo (contas, chave do master, pastas, regras)
-- Origem: NDP 0064_email_cliente.sql (commit a9fafd8, 19/12/2026).
-- Relatório: RELATORIO-M56-SYNC-NDP-02.md §3.
--
-- O que muda em relação à NDP (empresa fixa …0001 e profiles → tenant_id e varejo_profiles):
--   1) Sem o endereço fixo da NDP (contato@nuvemdepapel / "Nuvem de Papel"). A conta "empresa"
--      de cada empresa nasce do que ela já usa: último remetente enviado, último destino
--      recebido ou e-mail do tenant_company; o nome vem de tenant_company.fantasia ou tenants.nome.
--      Empresa sem nada disso ganha a conta na primeira mensagem (gatilho), para nenhuma
--      mensagem ficar sem conta (account_id é NOT NULL).
--   2) Pessoas: na NDP profiles.id = id do Auth. Aqui todo id de pessoa (dono, chave,
--      criado por) é o id do Auth (auth.users), e dono/chave precisam estar em
--      varejo_profiles da MESMA empresa (FK composta (tenant_id, user_id)).
--   3) Empresa igual em tudo: FKs compostas (tenant_id, account_id), e pasta/regra/mensagem
--      só apontam para pasta da MESMA conta (FK (account_id, folder_id)).
--   4) email_account_access ganha tenant_id (o cliente admin da vitrine sempre filtra e grava
--      a empresa: lib/escopo-empresa.ts).
--   5) A policy email_messages_gestao_le (0077: toda a gestão via tudo) vira
--      email_messages_caixa_le (só quem pode ver a conta), como a NDP fez com a dela.
--   6) Funções: security definer, search_path vazio, sem execute para anon (a de RLS fica
--      com authenticated, como na NDP). Regra de domínio sem LIKE (sem curinga % ou _).
-- Tabelas novas: RLS ligada e sem policy (só service_role), como na NDP.
-- Depende de 0072 (varejo_profiles), 0076 (tenant_company) e 0077 (email_messages).
-- Quem roda no TESTE é o Joaquim (SQL Editor). Produção: fora do escopo.


-- A) contas -------------------------------------------------------------------------------
create table public.email_accounts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  kind text not null check (kind in ('empresa', 'gmail', 'outlook')),
  address text not null check (address ~ '^[^\s@]+@[^\s@]+\.[^\s@]+$'),
  display_name text,
  owner_user_id uuid, -- null = conta da empresa
  active boolean not null default true,
  credentials_enc text, -- cifrado no servidor (AES-256-GCM, EMAIL_CRED_KEY); nunca texto puro
  sync_state jsonb not null default '{}'::jsonb,
  last_sync_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint email_accounts_tenant_id_id_key unique (tenant_id, id),
  constraint email_accounts_dono_fkey foreign key (tenant_id, owner_user_id)
    references public.varejo_profiles (tenant_id, user_id) on delete set null (owner_user_id)
);

create unique index uq_email_accounts_endereco on public.email_accounts (tenant_id, lower(address));
-- uma conta "empresa" por empresa (o gatilho cria sem corrida)
create unique index uq_email_accounts_empresa on public.email_accounts (tenant_id) where kind = 'empresa';

comment on table public.email_accounts is
  'Caixas de e-mail da empresa (empresa via Resend, Gmail, Outlook). Só service_role (NDP 0064).';

-- B) chave do master: gestor vê as contas dele e as liberadas aqui ----------------------
create table public.email_account_access (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null,
  user_id uuid not null,
  granted_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (account_id, user_id),
  constraint email_account_access_conta_fkey foreign key (tenant_id, account_id)
    references public.email_accounts (tenant_id, id) on delete cascade,
  constraint email_account_access_pessoa_fkey foreign key (tenant_id, user_id)
    references public.varejo_profiles (tenant_id, user_id) on delete cascade
);

-- C) pastas do usuário (com subpastas) ------------------------------------------------------
create table public.email_folders (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null,
  parent_id uuid,
  name text not null check (length(btrim(name)) between 1 and 60),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint email_folders_tenant_id_id_key unique (tenant_id, id),
  constraint email_folders_account_id_id_key unique (account_id, id),
  constraint email_folders_conta_fkey foreign key (tenant_id, account_id)
    references public.email_accounts (tenant_id, id) on delete cascade,
  constraint email_folders_pai_fkey foreign key (account_id, parent_id)
    references public.email_folders (account_id, id) on delete cascade
);

create unique index uq_email_folders_nome
  on public.email_folders (account_id, coalesce(parent_id, '00000000-0000-0000-0000-000000000000'::uuid), lower(btrim(name)));

-- pasta-mãe na mesma conta e sem ciclo (mover pasta para dentro dela mesma)
create function public.email_folders_conferir()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_atual uuid;
  v_passos integer := 0;
begin
  if new.parent_id is null then
    return new;
  end if;
  if not exists (
    select 1 from public.email_folders f
     where f.id = new.parent_id and f.account_id = new.account_id
  ) then
    raise exception 'A pasta-mãe precisa ser da mesma conta.' using errcode = '23514';
  end if;
  v_atual := new.parent_id;
  while v_atual is not null loop
    if v_atual = new.id then
      raise exception 'Uma pasta não pode ficar dentro dela mesma.' using errcode = '23514';
    end if;
    v_passos := v_passos + 1;
    if v_passos > 20 then
      raise exception 'Pastas demais uma dentro da outra (máximo 20).' using errcode = '23514';
    end if;
    select f.parent_id into v_atual from public.email_folders f where f.id = v_atual;
  end loop;
  return new;
end;
$$;

create trigger trg_email_folders_conferir
  before insert or update of parent_id, account_id on public.email_folders
  for each row execute function public.email_folders_conferir();

-- D) regras de chegada ------------------------------------------------------------------------
create table public.email_rules (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null,
  match_type text not null check (match_type in ('remetente', 'dominio', 'assunto')),
  pattern text not null check (length(btrim(pattern)) between 1 and 200),
  action text not null check (action in ('pasta', 'spam')),
  folder_id uuid,
  active boolean not null default true,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint email_rules_pasta_check check ((action = 'pasta') = (folder_id is not null)),
  constraint email_rules_conta_fkey foreign key (tenant_id, account_id)
    references public.email_accounts (tenant_id, id) on delete cascade,
  constraint email_rules_pasta_fkey foreign key (account_id, folder_id)
    references public.email_folders (account_id, id) on delete cascade
);

create unique index uq_email_rules_padrao
  on public.email_rules (account_id, match_type, lower(btrim(pattern)));

-- E) email_messages ganha conta, pasta, estrela, lixo, Cco e rascunho -----------------------
alter table public.email_messages
  add column account_id uuid,
  add column folder text,
  add column folder_id uuid,
  add column starred boolean not null default false,
  add column trashed_at timestamptz,
  add column folder_before text,
  add column bcc_emails jsonb not null default '[]'::jsonb,
  add column remote_id text;

-- rascunho passa a ser um status válido
alter table public.email_messages drop constraint email_messages_status_check;
alter table public.email_messages add constraint email_messages_status_check
  check (status in ('queued', 'sent', 'delivered', 'opened', 'clicked', 'bounced',
                    'complained', 'received', 'failed', 'canceled', 'draft'));

-- endereço puro de um texto ("Nome <a@b.com>" -> a@b.com); null se não houver
create function public.email_endereco_de(p_texto text)
returns text
language sql
immutable
set search_path = ''
as $$
  select substring(coalesce(p_texto, '') from '[^\s<>@"'',;:()]+@[^\s<>@"'',;:()]+\.[^\s<>@"'',;:()]+');
$$;

-- conta "empresa" da empresa: devolve a que existe ou cria uma.
-- Endereço, nesta ordem: sugestão (remetente/destino da mensagem nova), último remetente
-- enviado, último destino recebido, e-mail do tenant_company e, por fim, um endereço
-- provisório caixa@<empresa>.invalid (domínio reservado, nunca entrega). O envio pela
-- Resend usa RESEND_FROM, não este endereço: ele só identifica a caixa na tela.
create function public.email_conta_empresa(p_tenant uuid, p_sugestao text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_endereco text;
  v_nome text;
begin
  select a.id into v_id from public.email_accounts a
   where a.tenant_id = p_tenant and a.kind = 'empresa';
  if v_id is not null then
    return v_id;
  end if;
  if not exists (select 1 from public.tenants t where t.id = p_tenant) then
    return null;
  end if;

  v_endereco := coalesce(
    public.email_endereco_de(p_sugestao),
    (select public.email_endereco_de(m.from_email) from public.email_messages m
      where m.tenant_id = p_tenant and m.direction = 'outbound'
        and public.email_endereco_de(m.from_email) is not null
      order by m.created_at desc limit 1),
    (select public.email_endereco_de(m.to_emails ->> 0) from public.email_messages m
      where m.tenant_id = p_tenant and m.direction = 'inbound'
        and public.email_endereco_de(m.to_emails ->> 0) is not null
      order by m.created_at desc limit 1),
    (select public.email_endereco_de(c.email) from public.tenant_company c where c.tenant_id = p_tenant),
    (select 'caixa@' || coalesce(nullif(regexp_replace(lower(t.slug), '[^a-z0-9-]+', '-', 'g'), ''), replace(t.id::text, '-', ''))
            || '.invalid'
       from public.tenants t where t.id = p_tenant)
  );
  select coalesce(nullif(btrim(c.fantasia), ''), t.nome) into v_nome
    from public.tenants t
    left join public.tenant_company c on c.tenant_id = t.id
   where t.id = p_tenant;

  insert into public.email_accounts (tenant_id, kind, address, display_name)
  values (p_tenant, 'empresa', v_endereco, v_nome)
  on conflict do nothing;

  select a.id into v_id from public.email_accounts a
   where a.tenant_id = p_tenant and a.kind = 'empresa';
  return v_id;
end;
$$;

-- empresas que já têm mensagem ou cadastro da empresa ganham a conta "empresa" agora
select public.email_conta_empresa(t.id)
  from public.tenants t
 where exists (select 1 from public.email_messages m where m.tenant_id = t.id)
    or exists (select 1 from public.tenant_company c where c.tenant_id = t.id);

-- linhas antigas vão para a conta da empresa (Entrada / Enviados)
update public.email_messages m
   set account_id = a.id
  from public.email_accounts a
 where m.account_id is null
   and a.tenant_id = m.tenant_id
   and a.kind = 'empresa';

update public.email_messages
   set folder = case
     when status = 'draft' then 'drafts'
     when direction = 'outbound' then 'sent'
     else 'inbox'
   end
 where folder is null;

alter table public.email_messages alter column account_id set not null;
alter table public.email_messages alter column folder set not null;

alter table public.email_messages
  add constraint email_messages_conta_fkey foreign key (tenant_id, account_id)
    references public.email_accounts (tenant_id, id) on delete cascade,
  add constraint email_messages_pasta_fkey foreign key (account_id, folder_id)
    references public.email_folders (account_id, id) on delete set null (folder_id),
  add constraint email_messages_folder_check
    check (folder in ('inbox', 'sent', 'drafts', 'archive', 'spam', 'trash', 'custom')),
  add constraint email_messages_folder_custom_check
    check ((folder = 'custom') = (folder_id is not null));

-- gerentes que já usam a caixa continuam vendo a conta da empresa
insert into public.email_account_access (tenant_id, account_id, user_id)
select a.tenant_id, a.id, p.user_id
  from public.email_accounts a
  join public.varejo_profiles p on p.tenant_id = a.tenant_id
 where a.kind = 'empresa'
   and p.role = 'gerente'
   and p.status = 'ativo'
on conflict do nothing;

-- dedupe da chegada agora é por conta (o mesmo e-mail pode chegar em duas caixas)
drop index public.uq_email_messages_dedupe_inbound;
create unique index uq_email_messages_dedupe_inbound
  on public.email_messages (account_id, external_message_id)
  where direction = 'inbound' and external_message_id is not null;

create index idx_email_messages_conta_pasta on public.email_messages (account_id, folder, created_at desc);
create index idx_email_messages_pasta_cliente on public.email_messages (folder_id, created_at desc)
  where folder_id is not null;
create index idx_email_messages_estrela on public.email_messages (account_id, created_at desc)
  where starred;
create index idx_email_messages_lixo on public.email_messages (trashed_at)
  where folder = 'trash';
create index idx_email_messages_remetente on public.email_messages (tenant_id, lower(from_email));
create index idx_email_account_access_pessoa on public.email_account_access (tenant_id, user_id);
create index idx_email_rules_pasta on public.email_rules (account_id, folder_id) where folder_id is not null;

-- ao inserir: conta, pasta e regras de chegada --------------------------------------------
create function public.email_messages_antes_inserir()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_regra record;
  v_remetente text;
  v_dominio text;
begin
  if new.account_id is null then
    new.account_id := public.email_conta_empresa(
      new.tenant_id,
      case when new.direction = 'outbound' then new.from_email else new.to_emails ->> 0 end
    );
  end if;

  if new.folder is null then
    new.folder := case
      when new.status = 'draft' then 'drafts'
      when new.direction = 'outbound' then 'sent'
      else 'inbox'
    end;
  end if;

  if new.direction = 'inbound' and new.folder = 'inbox' and new.account_id is not null then
    v_remetente := lower(btrim(coalesce(new.from_email, '')));
    v_dominio := split_part(v_remetente, '@', 2);
    select r.action, r.folder_id into v_regra
      from public.email_rules r
     where r.account_id = new.account_id
       and r.tenant_id = new.tenant_id
       and r.active
       and (
         (r.match_type = 'remetente' and lower(btrim(r.pattern)) = v_remetente)
         or (r.match_type = 'dominio' and v_dominio <> ''
             and (v_dominio = lower(btrim(r.pattern))
                  or right(v_dominio, length(btrim(r.pattern)) + 1) = '.' || lower(btrim(r.pattern))))
         or (r.match_type = 'assunto'
             and position(lower(btrim(r.pattern)) in lower(coalesce(new.subject, ''))) > 0)
       )
     order by
       case r.match_type when 'remetente' then 0 when 'dominio' then 1 else 2 end,
       case r.action when 'spam' then 0 else 1 end,
       r.created_at
     limit 1;
    if found then
      if v_regra.action = 'spam' then
        new.folder := 'spam';
      else
        new.folder := 'custom';
        new.folder_id := v_regra.folder_id;
      end if;
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_email_messages_antes_inserir
  before insert on public.email_messages
  for each row execute function public.email_messages_antes_inserir();

-- apagar uma pasta devolve as mensagens dela para a Entrada
create function public.email_folders_antes_apagar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.email_messages
     set folder = 'inbox', folder_id = null, updated_at = now()
   where folder_id = old.id;
  return old;
end;
$$;

create trigger trg_email_folders_antes_apagar
  before delete on public.email_folders
  for each row execute function public.email_folders_antes_apagar();

-- F) RLS -----------------------------------------------------------------------------------
-- Quem pode ver uma conta: gestão ativa da mesma empresa e (master, dono ou liberado pela
-- chave do master).
create function public.email_pode_ver_conta(p_account uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.email_accounts a
      join public.varejo_profiles p on p.user_id = (select auth.uid())
                                   and p.tenant_id = a.tenant_id
                                   and p.status = 'ativo'
                                   and p.role in ('master', 'gerente')
     where a.id = p_account
       and (
         p.role = 'master'
         or a.owner_user_id = p.user_id
         or exists (
           select 1 from public.email_account_access x
            where x.account_id = a.id and x.tenant_id = a.tenant_id and x.user_id = p.user_id
         )
       )
  );
$$;

comment on function public.email_pode_ver_conta(uuid) is
  'RLS da caixa (NDP 0064): gestão ativa da empresa da conta e (master, dono ou chave do master).';

revoke all on function public.email_pode_ver_conta(uuid) from public, anon;
grant execute on function public.email_pode_ver_conta(uuid) to authenticated, service_role;
revoke all on function public.email_conta_empresa(uuid, text) from public, anon, authenticated;
grant execute on function public.email_conta_empresa(uuid, text) to service_role;
revoke all on function public.email_endereco_de(text) from public, anon, authenticated;
grant execute on function public.email_endereco_de(text) to service_role;
revoke all on function public.email_folders_conferir() from public, anon, authenticated;
revoke all on function public.email_messages_antes_inserir() from public, anon, authenticated;
revoke all on function public.email_folders_antes_apagar() from public, anon, authenticated;

drop policy email_messages_gestao_le on public.email_messages;
create policy email_messages_caixa_le on public.email_messages
  for select to authenticated
  using (public.email_pode_ver_conta(account_id));

alter table public.email_accounts enable row level security;
alter table public.email_account_access enable row level security;
alter table public.email_folders enable row level security;
alter table public.email_rules enable row level security;

revoke all on public.email_accounts, public.email_account_access, public.email_folders, public.email_rules
  from anon, authenticated;
grant all on public.email_accounts, public.email_account_access, public.email_folders, public.email_rules
  to service_role;

-- ======================================================================================
-- verificação 0080
-- ======================================================================================
insert into sync02_verificacao (migration, checagem, ok)
select '0080', x.checagem, x.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0080 · M56 · SYNC-NDP-02
-- Somente leitura. Cada linha deve sair com ok = true.

select 'tabelas novas existem com RLS ligada e sem policy' as checagem,
       (select count(*) from pg_class c
         where c.oid in (to_regclass('public.email_accounts'), to_regclass('public.email_account_access'),
                         to_regclass('public.email_folders'), to_regclass('public.email_rules'))
           and c.relrowsecurity) = 4
       and not exists (select 1 from pg_policies where schemaname = 'public'
                          and tablename in ('email_accounts', 'email_account_access', 'email_folders', 'email_rules')) as ok

union all
select 'anon e authenticated sem acesso às tabelas novas',
       not exists (
         select 1 from unnest(array['public.email_accounts', 'public.email_account_access',
                                    'public.email_folders', 'public.email_rules']) t(tab)
                  cross join unnest(array['anon', 'authenticated']) r(papel)
          where has_table_privilege(r.papel, t.tab, 'select')
             or has_table_privilege(r.papel, t.tab, 'insert')
             or has_table_privilege(r.papel, t.tab, 'update')
             or has_table_privilege(r.papel, t.tab, 'delete'))

union all
select 'funções novas: security definer e search_path vazio',
       (select count(*) from pg_proc p
         where p.oid in (to_regprocedure('public.email_pode_ver_conta(uuid)'),
                         to_regprocedure('public.email_conta_empresa(uuid, text)'),
                         to_regprocedure('public.email_folders_conferir()'),
                         to_regprocedure('public.email_messages_antes_inserir()'),
                         to_regprocedure('public.email_folders_antes_apagar()'))
           and p.prosecdef and p.proconfig @> array['search_path=""']) = 5

union all
select 'anon não executa nenhuma função nova; authenticated só a da RLS',
       not has_function_privilege('anon', 'public.email_pode_ver_conta(uuid)', 'execute')
       and has_function_privilege('authenticated', 'public.email_pode_ver_conta(uuid)', 'execute')
       and not has_function_privilege('anon', 'public.email_conta_empresa(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.email_conta_empresa(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.email_endereco_de(text)', 'execute')

union all
select 'gatilhos ligados (mensagens e pastas)',
       (select count(*) from pg_trigger
         where tgname in ('trg_email_messages_antes_inserir', 'trg_email_folders_conferir', 'trg_email_folders_antes_apagar')
           and not tgisinternal and tgenabled = 'O') = 3

union all
select 'toda mensagem tem conta e pasta',
       not exists (select 1 from public.email_messages where account_id is null or folder is null)

union all
select 'conta da mensagem é da mesma empresa',
       not exists (select 1 from public.email_messages m
                     join public.email_accounts a on a.id = m.account_id
                    where a.tenant_id <> m.tenant_id)

union all
select 'no máximo uma conta empresa por empresa, e toda empresa com mensagem tem uma',
       not exists (select 1 from public.email_accounts where kind = 'empresa' group by tenant_id having count(*) > 1)
       and not exists (select 1 from public.email_messages m
                        where not exists (select 1 from public.email_accounts a
                                           where a.tenant_id = m.tenant_id and a.kind = 'empresa'))

union all
select 'sem o endereço fixo da Nuvem de Papel',
       not exists (select 1 from public.email_accounts where address ilike '%nuvemdepapel%')

union all
select 'policy da caixa trocada (caixa_le no lugar de gestao_le)',
       exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'email_messages'
                  and policyname = 'email_messages_caixa_le' and cmd = 'SELECT')
       and not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'email_messages'
                          and policyname = 'email_messages_gestao_le')

union all
select 'dedupe da chegada por conta e status draft aceito',
       pg_get_indexdef('public.uq_email_messages_dedupe_inbound'::regclass) like '%(account_id, external_message_id)%'
       and pg_get_constraintdef((select oid from pg_constraint where conname = 'email_messages_status_check'
                                    and conrelid = 'public.email_messages'::regclass)) like '%draft%'

union all
select 'FKs compostas (empresa e conta) nas tabelas novas e na mensagem',
       (select count(*) from pg_constraint
         where conname in ('email_account_access_conta_fkey', 'email_account_access_pessoa_fkey',
                           'email_folders_conta_fkey', 'email_folders_pai_fkey',
                           'email_rules_conta_fkey', 'email_rules_pasta_fkey',
                           'email_messages_conta_fkey', 'email_messages_pasta_fkey',
                           'email_accounts_dono_fkey')
           and contype = 'f' and array_length(conkey, 1) = 2) = 9
) x;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from sync02_verificacao where ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0080 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- histórico do CLI (supabase migration list): registra 0080 como aplicada
do $$
begin
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    insert into supabase_migrations.schema_migrations (version, name)
    values ('0080', 'm56_sync_ndp_email_cliente')
    on conflict (version) do nothing;
  end if;
end;
$$;

commit;

-- Resultado (a única tabela que o SQL Editor mostra)
select migration,
       count(*) as checagens,
       count(*) filter (where ok) as ok,
       count(*) filter (where ok is not true) as falhas
  from sync02_verificacao
 group by migration;
