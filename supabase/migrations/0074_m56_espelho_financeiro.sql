-- 0074 · M56-G1 · Espelho NDP: financeiro (caixa, títulos, plano de contas, diário, DRE, conciliação)
-- Origem: formato final das tabelas e funções depois das migrations da NDP (0008, 0015, 0021,
--         0022, 0023, 0027), extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md. Decisões aplicadas: 4.4, 4.6, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * FKs internas compostas (tenant_id, x): o pai precisa ser da mesma empresa.
--   * As 7 policies da NDP sem empresa (0008: 5; 0027: 2) passam a comparar a empresa,
--     com varejo_tem_papel (0072). Nenhuma policy usa profiles.
--   * financial_settle recebe p_tenant (sem a empresa fixa …0001).
--   * account_catalog é GLOBAL (plano padrão, 60 contas) e entra aqui, como na NDP 0021.
--     tenant_accounts e cost_centers NÃO são carregados: seed_* só existe como função;
--     quem chama é a 0078 (varejo_preparar_empresa).
--   * v_dre passa a security_invoker: cada um vê só a própria empresa (RLS do diário).
--   * Funções de contabilidade de pedido e de compra (post_order_accounting,
--     post_purchase_receipt_accounting) e as de caixa do PDV ficam na 0075/0076, junto
--     das tabelas que leem, para poderem ser testadas.
-- Escrita: só service_role. anon não lê nada; authenticated só o que a policy deixa.
-- Depende de 0072 (varejo_tem_papel).

begin;

-- 1) Plano de contas padrão (global) ---------------------------------------------
create table public.account_catalog (
  code text primary key,
  name text not null,
  classe smallint not null check (classe between 1 and 6),
  tipo text not null check (tipo in ('ativo', 'passivo', 'patrimonio', 'receita', 'custo', 'despesa')),
  natureza text not null check (natureza in ('debito', 'credito')),
  parent_code text,
  nivel smallint not null default 1 check (nivel between 1 and 3),
  ordem integer not null,
  aceita_lancamento boolean not null default false,
  dre_grupo text check (dre_grupo is null or dre_grupo in (
    'receita_bruta', 'deducoes_receita', 'custo_vendidos', 'despesa_operacional',
    'outras_receitas', 'despesa_financeira', 'ir_csf')),
  ativo boolean not null default true,
  constraint chk_catalog_leaf_grupo check (classe <= 3 or aceita_lancamento = false or dre_grupo is not null),
  constraint account_catalog_parent_code_fkey foreign key (parent_code)
    references public.account_catalog(code) deferrable initially deferred
);

comment on table public.account_catalog is
  'Plano de contas padrão da plataforma (NBC TG 1000, classes 1-6). Global: entra uma vez, cada empresa habilita em tenant_accounts.';

insert into public.account_catalog
  (code, name, classe, tipo, natureza, parent_code, nivel, ordem, aceita_lancamento, dre_grupo, ativo)
values
  ('1', 'Ativo', 1, 'ativo', 'debito', null, 1, 10, false, null, true),
  ('1.1', 'Ativo Circulante', 1, 'ativo', 'debito', '1', 2, 20, false, null, true),
  ('1.1.1', 'Caixa e equivalentes de caixa', 1, 'ativo', 'debito', '1.1', 3, 30, true, null, true),
  ('1.1.2', 'Contas a receber de clientes', 1, 'ativo', 'debito', '1.1', 3, 40, true, null, true),
  ('1.1.3', 'Mercadorias em estoque', 1, 'ativo', 'debito', '1.1', 3, 50, true, null, true),
  ('1.1.4', 'Tributos a recuperar', 1, 'ativo', 'debito', '1.1', 3, 60, true, null, true),
  ('1.1.5', 'Aplicacoes de liquidez', 1, 'ativo', 'debito', '1.1', 3, 70, true, null, true),
  ('1.2', 'Ativo Nao Circulante', 1, 'ativo', 'debito', '1', 2, 80, false, null, true),
  ('1.2.1', 'Imovel, maquinas e equipamentos', 1, 'ativo', 'debito', '1.2', 3, 90, true, null, true),
  ('1.2.2', 'Depreciacao acumulada', 1, 'ativo', 'credito', '1.2', 3, 100, true, null, true),
  ('1.2.3', 'Permanencias e aplicacoes', 1, 'ativo', 'debito', '1.2', 3, 110, true, null, true),
  ('2', 'Passivo', 2, 'passivo', 'credito', null, 1, 200, false, null, true),
  ('2.1', 'Passivo Circulante', 2, 'passivo', 'credito', '2', 2, 210, false, null, true),
  ('2.1.1', 'Fornecedores', 2, 'passivo', 'credito', '2.1', 3, 220, true, null, true),
  ('2.1.2', 'Obrigacoes trabalhistas', 2, 'passivo', 'credito', '2.1', 3, 230, true, null, true),
  ('2.1.3', 'Tributos a pagar', 2, 'passivo', 'credito', '2.1', 3, 240, true, null, true),
  ('2.1.4', 'Emprestimos e financiamentos', 2, 'passivo', 'credito', '2.1', 3, 250, true, null, true),
  ('2.1.5', 'Dividendos a pagar', 2, 'passivo', 'credito', '2.1', 3, 260, true, null, true),
  ('2.2', 'Passivo Nao Circulante', 2, 'passivo', 'credito', '2', 2, 270, false, null, true),
  ('2.2.1', 'Emprestimos longo prazo', 2, 'passivo', 'credito', '2.2', 3, 280, true, null, true),
  ('3', 'Patrimonio Liquido', 3, 'patrimonio', 'credito', null, 1, 300, false, null, true),
  ('3.1', 'Capital Social', 3, 'patrimonio', 'credito', '3', 2, 310, false, null, true),
  ('3.1.1', 'Capital integralizado', 3, 'patrimonio', 'credito', '3.1', 3, 320, true, null, true),
  ('3.2', 'Resultados acumulados', 3, 'patrimonio', 'credito', '3', 2, 330, false, null, true),
  ('3.2.1', 'Lucros ou prejuizos acumulados', 3, 'patrimonio', 'credito', '3.2', 3, 340, true, null, true),
  ('4', 'Receitas', 4, 'receita', 'credito', null, 1, 400, false, null, true),
  ('4.1', 'Receita Bruta', 4, 'receita', 'credito', '4', 2, 410, false, 'receita_bruta', true),
  ('4.1.1', 'Vendas de mercadorias', 4, 'receita', 'credito', '4.1', 3, 420, true, 'receita_bruta', true),
  ('4.1.2', 'Prestacao de servicos', 4, 'receita', 'credito', '4.1', 3, 430, true, 'receita_bruta', true),
  ('4.2', 'Deducoes da Receita Bruta', 4, 'receita', 'debito', '4', 2, 440, false, 'deducoes_receita', true),
  ('4.2.1', 'Tributos sobre vendas', 4, 'receita', 'debito', '4.2', 3, 450, true, 'deducoes_receita', true),
  ('4.2.2', 'Devolucoes de vendas', 4, 'receita', 'debito', '4.2', 3, 460, true, 'deducoes_receita', true),
  ('4.2.3', 'Descontos concedidos', 4, 'receita', 'debito', '4.2', 3, 470, true, 'deducoes_receita', true),
  ('4.3', 'Outras Receitas', 4, 'receita', 'credito', '4', 2, 480, false, 'outras_receitas', true),
  ('4.3.1', 'Receitas financeiras', 4, 'receita', 'credito', '4.3', 3, 490, true, 'outras_receitas', true),
  ('4.3.2', 'Venda de ativos', 4, 'receita', 'credito', '4.3', 3, 500, true, 'outras_receitas', true),
  ('5', 'Custo dos Produtos Vendidos', 5, 'custo', 'debito', null, 1, 600, false, null, true),
  ('5.1', 'Custo de aquisicao', 5, 'custo', 'debito', '5', 2, 610, false, 'custo_vendidos', true),
  ('5.1.1', 'Custo das mercadorias vendidas (CMV)', 5, 'custo', 'debito', '5.1', 3, 620, true, 'custo_vendidos', true),
  ('5.1.2', 'Frete sobre compras', 5, 'custo', 'debito', '5.1', 3, 630, true, 'custo_vendidos', true),
  ('5.1.3', 'Custo de servicos prestados', 5, 'custo', 'debito', '5.1', 3, 640, true, 'custo_vendidos', true),
  ('6', 'Despesas', 6, 'despesa', 'debito', null, 1, 700, false, null, true),
  ('6.1', 'Despesas Administrativas', 6, 'despesa', 'debito', '6', 2, 710, false, 'despesa_operacional', true),
  ('6.1.1', 'Pessoal e encargos', 6, 'despesa', 'debito', '6.1', 3, 720, true, 'despesa_operacional', true),
  ('6.1.2', 'Aluguel e condominio', 6, 'despesa', 'debito', '6.1', 3, 730, true, 'despesa_operacional', true),
  ('6.1.3', 'Energia, agua e telefone', 6, 'despesa', 'debito', '6.1', 3, 740, true, 'despesa_operacional', true),
  ('6.1.4', 'Softwares e sistemas', 6, 'despesa', 'debito', '6.1', 3, 750, true, 'despesa_operacional', true),
  ('6.1.5', 'Depreciacao e amortizacao', 6, 'despesa', 'debito', '6.1', 3, 760, true, 'despesa_operacional', true),
  ('6.2', 'Despesas Comerciais', 6, 'despesa', 'debito', '6', 2, 770, false, 'despesa_operacional', true),
  ('6.2.1', 'Comissoes de vendedores', 6, 'despesa', 'debito', '6.2', 3, 780, true, 'despesa_operacional', true),
  ('6.2.2', 'Marketing e propaganda', 6, 'despesa', 'debito', '6.2', 3, 790, true, 'despesa_operacional', true),
  ('6.2.3', 'Frete de vendas', 6, 'despesa', 'debito', '6.2', 3, 800, true, 'despesa_operacional', true),
  ('6.3', 'Despesas Financeiras', 6, 'despesa', 'debito', '6', 2, 810, false, 'despesa_financeira', true),
  ('6.3.1', 'Juros e multas', 6, 'despesa', 'debito', '6.3', 3, 820, true, 'despesa_financeira', true),
  ('6.3.2', 'Taxas de cartao e maquininha', 6, 'despesa', 'debito', '6.3', 3, 830, true, 'despesa_financeira', true),
  ('6.4', 'Outras Despesas', 6, 'despesa', 'debito', '6', 2, 840, false, 'despesa_operacional', true),
  ('6.4.1', 'Tributos e multas', 6, 'despesa', 'debito', '6.4', 3, 850, true, 'despesa_operacional', true),
  ('6.4.2', 'Despesas diversas', 6, 'despesa', 'debito', '6.4', 3, 860, true, 'despesa_operacional', true),
  ('6.5', 'Despesas Tributarias', 6, 'despesa', 'debito', '6', 2, 870, false, 'ir_csf', true),
  ('6.5.1', 'IRPJ, CSLL e contribuicoes', 6, 'despesa', 'debito', '6.5', 3, 880, true, 'ir_csf', true);

-- A FK pai é adiada: confere agora, senão o alter table da seção 9 recusa (eventos pendentes).
set constraints public.account_catalog_parent_code_fkey immediate;

-- 2) Plano habilitado e centros de custo, por empresa --------------------------
create table public.tenant_accounts (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null references public.account_catalog(code) on delete restrict,
  name_override text,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (tenant_id, code)
);

comment on table public.tenant_accounts is
  'Plano de contas habilitado por empresa. Trocar `ativo` é o equivalente a uma feature flag de conta: não exige migration.';

create index idx_tenant_accounts_tenant on public.tenant_accounts (tenant_id, ativo);

create table public.cost_centers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  name text not null,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  constraint cost_centers_tenant_id_code_key unique (tenant_id, code),
  constraint cost_centers_tenant_id_id_key unique (tenant_id, id)
);

-- 3) Caixa ------------------------------------------------------------------------
create table public.caixa_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  operator_id uuid,
  status text not null default 'aberto' check (status in ('aberto', 'fechado')),
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  opening_amount numeric(12,2) not null default 0 check (opening_amount >= 0),
  expected_amount numeric(12,2),
  counted_amount numeric(12,2),
  difference_amount numeric(12,2),
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  constraint caixa_sessions_check check (
    (status = 'fechado' and closed_at is not null and counted_amount is not null)
    or status <> 'fechado'),
  constraint caixa_sessions_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint caixa_sessions_tenant_id_id_key unique (tenant_id, id)
);

-- Um caixa aberto por empresa de cada vez.
create unique index caixa_sessions_one_open on public.caixa_sessions (tenant_id) where status = 'aberto';

create table public.caixa_movements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  session_id uuid not null,
  movement_type text not null check (movement_type in ('abertura', 'venda', 'suprimento', 'sangria', 'estorno')),
  direction text not null check (direction in ('in', 'out')),
  amount numeric(12,2) not null check (amount > 0),
  order_id uuid,
  reason text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint caixa_movements_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint caixa_movements_sessao_mesma_empresa_fkey foreign key (tenant_id, session_id)
    references public.caixa_sessions(tenant_id, id) on delete restrict
);

comment on column public.caixa_movements.order_id is 'Pedido da venda. A FK para varejo_orders entra na 0075.';

create index idx_caixa_movements_session on public.caixa_movements (session_id);

-- 4) Títulos, parcelas e liquidações -------------------------------------------------
create table public.financial_titles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  direction text not null default 'receivable' check (direction in ('receivable', 'payable')),
  status text not null default 'aberto' check (status in ('aberto', 'parcial', 'liquidado', 'cancelado')),
  principal_amount numeric(12,2) not null check (principal_amount > 0),
  issue_date date not null default current_date,
  due_date date not null,
  source_type text not null check (source_type in ('pdv', 'web', 'purchase_receipt', 'manual', 'corporativo')),
  source_id uuid,
  customer_id uuid,
  notes text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint financial_titles_tenant_id_code_key unique (tenant_id, code),
  constraint financial_titles_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint financial_titles_tenant_id_id_key unique (tenant_id, id)
);

create index idx_financial_titles_status on public.financial_titles (status, due_date);

create table public.financial_installments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  title_id uuid not null,
  number integer not null check (number > 0),
  status text not null default 'aberto' check (status in ('aberto', 'parcial', 'liquidado', 'vencido', 'cancelado')),
  due_date date not null,
  principal_amount numeric(12,2) not null check (principal_amount > 0),
  paid_amount numeric(12,2) not null default 0,
  settled_at timestamptz,
  created_at timestamptz not null default now(),
  constraint financial_installments_check check (paid_amount >= 0 and paid_amount <= principal_amount),
  constraint financial_installments_tenant_id_title_id_number_key unique (tenant_id, title_id, number),
  constraint financial_installments_tenant_id_id_key unique (tenant_id, id),
  constraint financial_installments_titulo_mesma_empresa_fkey foreign key (tenant_id, title_id)
    references public.financial_titles(tenant_id, id) on delete restrict
);

create index idx_financial_installments_due on public.financial_installments (status, due_date);

create table public.financial_settlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  installment_id uuid not null,
  type text not null default 'liquidacao' check (type in ('liquidacao', 'estorno')),
  amount numeric(12,2) not null check (amount > 0),
  method text not null check (method in ('pix', 'cartao', 'debito', 'dinheiro', 'boleto', 'transferencia')),
  notes text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint financial_settlements_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint financial_settlements_parcela_mesma_empresa_fkey foreign key (tenant_id, installment_id)
    references public.financial_installments(tenant_id, id) on delete restrict
);

create index idx_financial_settlements_inst on public.financial_settlements (installment_id);

-- 5) Diário e despesas ----------------------------------------------------------------
create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  competencia date not null,
  entry_date date not null default current_date,
  source_type text not null check (source_type in ('venda', 'recebimento', 'compra', 'pagamento', 'despesa', 'manual', 'ajuste')),
  source_id uuid,
  document text,
  description text not null check (char_length(description) >= 3),
  cost_center_id uuid,
  status text not null default 'aberto' check (status in ('aberto', 'estornado')),
  reverses_entry_id uuid,
  created_by uuid,
  created_at timestamptz not null default now(),
  idempotency_key text not null,
  constraint journal_entries_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint journal_entries_tenant_id_id_key unique (tenant_id, id),
  constraint journal_entries_centro_mesma_empresa_fkey foreign key (tenant_id, cost_center_id)
    references public.cost_centers(tenant_id, id) on delete set null (cost_center_id),
  constraint journal_entries_estorno_mesma_empresa_fkey foreign key (tenant_id, reverses_entry_id)
    references public.journal_entries(tenant_id, id) on delete set null (reverses_entry_id)
);

create index idx_journal_entries_mes on public.journal_entries (tenant_id, competencia);

create table public.journal_entry_lines (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null references public.account_catalog(code) on delete restrict,
  debit numeric(14,2) not null default 0 check (debit >= 0),
  credit numeric(14,2) not null default 0 check (credit >= 0),
  constraint journal_entry_lines_check check (not (debit > 0 and credit > 0)),
  constraint journal_entry_lines_check1 check (debit > 0 or credit > 0),
  constraint journal_entry_lines_lancamento_mesma_empresa_fkey foreign key (tenant_id, entry_id)
    references public.journal_entries(tenant_id, id) on delete cascade
);

create index idx_journal_lines_conta on public.journal_entry_lines (code, tenant_id);
create index idx_journal_lines_entry on public.journal_entry_lines (entry_id);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  competencia date not null,
  description text not null check (char_length(description) >= 3),
  account_code text not null references public.account_catalog(code) on delete restrict,
  cost_center_id uuid,
  amount numeric(12,2) not null check (amount > 0),
  recurring boolean not null default false,
  paid_at date,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint expenses_centro_mesma_empresa_fkey foreign key (tenant_id, cost_center_id)
    references public.cost_centers(tenant_id, id) on delete set null (cost_center_id)
);

create index idx_expenses_mes on public.expenses (tenant_id, competencia);

-- 6) Conciliação bancária -----------------------------------------------------------
create table public.bank_extratos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  fonte text not null default 'csv' check (fonte in ('ofx', 'csv')),
  arquivo_nome text,
  competencia date not null,
  linhas_total integer not null default 0 check (linhas_total >= 0),
  linhas_novas integer not null default 0 check (linhas_novas >= 0),
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint bank_extratos_check check (linhas_novas <= linhas_total),
  constraint bank_extratos_tenant_id_id_key unique (tenant_id, id)
);

create table public.bank_linhas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  extrato_id uuid not null,
  seq integer not null check (seq > 0),
  data date not null,
  descricao text not null,
  valor numeric(12,2) not null,
  fitid text,
  status text not null default 'pendente' check (status in ('pendente', 'conciliada', 'ignorada')),
  ref_tipo text check (ref_tipo in ('liquidacao', 'despesa')),
  ref_id uuid,
  conciliada_em timestamptz,
  conciliada_by uuid,
  created_at timestamptz not null default now(),
  constraint bank_linhas_check check ((status = 'conciliada') = (ref_tipo is not null and ref_id is not null)),
  constraint bank_linhas_tenant_id_extrato_id_seq_key unique (tenant_id, extrato_id, seq),
  constraint bank_linhas_extrato_mesma_empresa_fkey foreign key (tenant_id, extrato_id)
    references public.bank_extratos(tenant_id, id) on delete cascade
);

create index idx_bank_linhas_mes on public.bank_linhas (tenant_id, data);
create index idx_bank_linhas_status on public.bank_linhas (tenant_id, status, data);
create unique index uq_bank_linhas_fitid on public.bank_linhas (tenant_id, fitid) where fitid is not null;

-- 7) Funções e gatilhos -------------------------------------------------------------
-- 7.1 Travas de imutabilidade e de partida dobrada (iguais às da NDP).
create function public.caixa_movements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'CAIXA_MOVEMENTS_IMUTAVEL: % nao permitido em caixa_movements', tg_op;
end $$;

create function public.financial_settlements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'FINANCIAL_SETTLEMENTS_IMUTAVEL: % nao permitido', tg_op;
end $$;

create function public.journal_entries_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' then
    raise exception 'DIARIO_CABECALHO_IMUTAVEL: delete nao permitido (crie um estorno)';
  end if;
  return new;
end $$;

create function public.journal_lines_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'DIARIO_LINHA_IMUTAVEL: % nao permitido (crie um estorno)', tg_op;
end $$;

create function public.journal_check_balance()
returns trigger
language plpgsql
set search_path = ''
as $$
declare v_entry uuid; v_d numeric; v_c numeric;
begin
  if tg_op = 'DELETE' then
    v_entry := old.entry_id;
  else
    v_entry := new.entry_id;
  end if;
  select coalesce(sum(debit), 0), coalesce(sum(credit), 0)
    into v_d, v_c
    from public.journal_entry_lines
   where entry_id = v_entry;
  if v_d <> v_c then
    raise exception 'DIARIO_DESVIO: lancamento % com debito % <> credito %', v_entry, v_d, v_c;
  end if;
  return null;
end $$;

create function public.journal_line_leaf_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare v boolean;
begin
  select aceita_lancamento into v
    from public.account_catalog
   where code = new.code;
  if v is distinct from true then
    raise exception 'DIARIO_CONTA_NAO_FOLHA: % nao aceita lancamento direto', new.code;
  end if;
  return new;
end $$;

create trigger trg_caixa_movements_immutable before update or delete on public.caixa_movements
  for each row execute function public.caixa_movements_immutable();
create trigger trg_financial_settlements_immutable before update or delete on public.financial_settlements
  for each row execute function public.financial_settlements_immutable();
create trigger trg_journal_entries_immutable before delete on public.journal_entries
  for each row execute function public.journal_entries_immutable();
create trigger trg_journal_lines_immutable before update or delete on public.journal_entry_lines
  for each row execute function public.journal_lines_immutable();
create trigger trg_journal_line_leaf before insert on public.journal_entry_lines
  for each row execute function public.journal_line_leaf_check();
create constraint trigger trg_journal_balance after insert or delete on public.journal_entry_lines
  deferrable initially deferred
  for each row execute function public.journal_check_balance();

-- 7.2 Cargas por empresa: só a função. Quem chama é a 0078 (varejo_preparar_empresa).
create function public.seed_chart_of_accounts(p_tenant uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare v integer;
begin
  if p_tenant is null then
    raise exception 'SEED_PLANO_TENANT_NULO';
  end if;
  insert into public.tenant_accounts (tenant_id, code)
  select p_tenant, c.code
    from public.account_catalog c
  on conflict (tenant_id, code) do nothing;
  get diagnostics v = row_count;
  return v;
end $$;

create function public.seed_cost_centers(p_tenant uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare v integer;
begin
  if p_tenant is null then
    raise exception 'SEED_CENTROS_TENANT_NULO';
  end if;
  insert into public.cost_centers (tenant_id, code, name)
  values (p_tenant, 'ADM', 'Administrativo'),
         (p_tenant, 'COM', 'Comercial'),
         (p_tenant, 'LOG', 'Logistica'),
         (p_tenant, 'FIN', 'Financeiro')
  on conflict (tenant_id, code) do nothing;
  get diagnostics v = row_count;
  return v;
end $$;

-- 7.3 Lançamento no diário (partida dobrada, idempotente).
create function public.journal_post(
  p_tenant uuid, p_competencia date, p_source_type text, p_source_id uuid,
  p_description text, p_document text, p_cost_center uuid, p_lines jsonb, p_idem text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare v_entry uuid; v_d numeric := 0; v_c numeric := 0; l jsonb; v_ok boolean;
begin
  if p_tenant is null then raise exception 'DIARIO_TENANT_NULO'; end if;
  if p_lines is null or jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) < 2 then
    raise exception 'DIARIO_LANCAMENTO_INVALIDO: precisa de pelo menos 2 linhas';
  end if;
  if p_idem is null then raise exception 'DIARIO_IDEMPOTENCIA_NULA'; end if;

  -- idempotência: repetir não duplica o lançamento
  select id into v_entry
    from public.journal_entries
   where tenant_id = p_tenant and idempotency_key = p_idem;
  if v_entry is not null then return v_entry; end if;

  -- garante o plano habilitado da empresa
  perform public.seed_chart_of_accounts(p_tenant);

  for l in select * from jsonb_array_elements(p_lines) loop
    if coalesce(l->>'code', '') = '' then
      raise exception 'DIARIO_LINHA_SEM_CONTA';
    end if;
    if coalesce((l->>'debit')::numeric, 0) < 0
       or coalesce((l->>'credit')::numeric, 0) < 0 then
      raise exception 'DIARIO_VALOR_NEGATIVO';
    end if;
    v_d := v_d + coalesce((l->>'debit')::numeric, 0);
    v_c := v_c + coalesce((l->>'credit')::numeric, 0);
  end loop;

  if v_d <> v_c then
    raise exception 'DIARIO_DESVIO: debito % <> credito %', v_d, v_c;
  end if;
  if v_d = 0 then
    raise exception 'DIARIO_LANCAMENTO_ZERADO';
  end if;

  -- toda conta usada precisa estar habilitada nesta empresa
  select bool_and(exists (
    select 1 from public.tenant_accounts ta
     where ta.tenant_id = p_tenant and ta.code = (x->>'code') and ta.ativo
  )) into v_ok
  from jsonb_array_elements(p_lines) x;
  if v_ok is distinct from true then
    raise exception 'DIARIO_CONTA_NAO_HABILITADA';
  end if;

  insert into public.journal_entries
    (tenant_id, competencia, entry_date, source_type, source_id,
     description, document, cost_center_id, idempotency_key, created_by)
  values
    (p_tenant, p_competencia, current_date, p_source_type, p_source_id,
     p_description, p_document, p_cost_center, p_idem, auth.uid())
  returning id into v_entry;

  insert into public.journal_entry_lines (entry_id, tenant_id, code, debit, credit)
  select v_entry, p_tenant,
         x->>'code',
         coalesce((x->>'debit')::numeric, 0),
         coalesce((x->>'credit')::numeric, 0)
    from jsonb_array_elements(p_lines) x;

  return v_entry;
end $$;

-- 7.4 Liquidação de parcela. Mudança da NDP: recebe p_tenant (era a empresa fixa …0001).
create function public.financial_settle(
  p_tenant uuid, p_installment_id uuid, p_amount numeric, p_method text,
  p_idempotency_key text, p_notes text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := coalesce(nullif(trim(p_idempotency_key), ''), '');
  v_settle uuid;
  v_inst record;
  v_paid numeric(12,2);
  v_status text;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'VALOR_INVALIDO';
  end if;
  if p_method is null or p_method not in ('pix', 'cartao', 'debito', 'dinheiro', 'boleto', 'transferencia') then
    raise exception 'METODO_INVALIDO: %', p_method;
  end if;

  select id into v_settle from public.financial_settlements
   where tenant_id = p_tenant and idempotency_key = v_key;
  if v_settle is not null then
    return jsonb_build_object('settlement_id', v_settle, 'duplicate', true);
  end if;

  select * into v_inst
    from public.financial_installments
   where id = p_installment_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PARCELA_INEXISTENTE';
  end if;
  if v_inst.status in ('liquidado', 'cancelado') then
    raise exception 'PARCELA_ENCERRADA: %', v_inst.status;
  end if;
  if v_inst.paid_amount + p_amount > v_inst.principal_amount then
    raise exception 'SOBRELIQUIDACAO: parcela %, recebido %, pedido %',
      v_inst.principal_amount, v_inst.paid_amount, p_amount;
  end if;

  insert into public.financial_settlements
    (tenant_id, installment_id, type, amount, method, notes, idempotency_key)
  values
    (p_tenant, p_installment_id, 'liquidacao', p_amount, p_method,
     nullif(trim(coalesce(p_notes, '')), ''), v_key)
  returning id into v_settle;

  v_paid := v_inst.paid_amount + p_amount;
  v_status := case when v_paid >= v_inst.principal_amount then 'liquidado' else 'parcial' end;

  update public.financial_installments
     set paid_amount = v_paid,
         status = v_status,
         settled_at = case when v_status = 'liquidado' then now() else settled_at end
   where id = p_installment_id and tenant_id = p_tenant;

  update public.financial_titles t
     set status = case
       when not exists (
         select 1 from public.financial_installments i
          where i.title_id = t.id and i.status <> 'liquidado'
       ) then 'liquidado'
       when exists (
         select 1 from public.financial_installments i
          where i.title_id = t.id and i.paid_amount > 0
       ) then 'parcial'
       else 'aberto'
     end
   where id = v_inst.title_id and tenant_id = p_tenant;

  return jsonb_build_object(
    'settlement_id', v_settle,
    'installment_status', v_status,
    'duplicate', false
  );
end $$;

-- 7.5 Lançamentos automáticos de despesa e de liquidação (NDP 0022/0023).
create function public.post_expense_accounting(p_expense uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r       record;
  v_lines jsonb;
begin
  -- relê a linha atual: o gatilho é adiado e amount/paid_at podem ter mudado.
  select id, tenant_id, competencia, description, account_code,
         cost_center_id, amount, paid_at
    into r
    from public.expenses
   where id = p_expense;

  if not found then return; end if;
  if r.amount is null or r.amount <= 0 then return; end if;

  if not exists (select 1 from public.account_catalog
                  where code = r.account_code and aceita_lancamento) then
    raise exception 'DESPESA_CONTA_NAO_FOLHA: % nao e conta folha do plano', r.account_code;
  end if;

  perform public.seed_chart_of_accounts(r.tenant_id);

  if exists (select 1 from public.journal_entries
              where tenant_id = r.tenant_id
                and idempotency_key = 'despesa:' || r.id) then
    return;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('code', r.account_code, 'debit', r.amount, 'credit', 0),
    jsonb_build_object('code', case when r.paid_at is null then '2.1.1' else '1.1.1' end,
                       'debit', 0, 'credit', r.amount)
  );

  perform public.journal_post(
    p_tenant       => r.tenant_id,
    p_competencia  => r.competencia,
    p_source_type  => 'despesa',
    p_source_id    => r.id,
    p_description  => 'Despesa: ' || r.description,
    p_document     => null,
    p_cost_center  => r.cost_center_id,
    p_lines        => v_lines,
    p_idem         => 'despesa:' || r.id
  );
end $$;

create function public.post_settlement_accounting(p_settlement uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  s        record;
  v_dir    text;
  v_origem text;
  v_lines  jsonb;
begin
  select id, tenant_id, type, amount, installment_id, created_at::date as liquidado
    into s
    from public.financial_settlements
   where id = p_settlement;

  if not found then return; end if;
  if s.amount is null or s.amount <= 0 then return; end if;

  select t.direction
    into v_dir
    from public.financial_installments i
    join public.financial_titles t on t.id = i.title_id and t.tenant_id = i.tenant_id
   where i.id = s.installment_id and i.tenant_id = s.tenant_id;

  if v_dir is null then return; end if;

  perform public.seed_chart_of_accounts(s.tenant_id);

  if s.type = 'estorno' then
    v_origem := 'ajuste';
  elsif v_dir = 'receivable' then
    v_origem := 'recebimento';
  else
    v_origem := 'pagamento';
  end if;

  if exists (select 1 from public.journal_entries
              where tenant_id = s.tenant_id
                and idempotency_key = 'titulo-' || coalesce(s.type, 'liquidacao') || ':' || s.id) then
    return;
  end if;

  if v_dir = 'receivable' then
    if coalesce(s.type, 'liquidacao') = 'estorno' then
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.2', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.1', 'debit', 0,        'credit', s.amount));
    else
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.2', 'debit', 0,        'credit', s.amount));
    end if;
  else
    if coalesce(s.type, 'liquidacao') = 'estorno' then
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '2.1.1', 'debit', 0,        'credit', s.amount));
    else
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '2.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.1', 'debit', 0,        'credit', s.amount));
    end if;
  end if;

  perform public.journal_post(
    p_tenant       => s.tenant_id,
    p_competencia  => s.liquidado,
    p_source_type  => v_origem,
    p_source_id    => s.id,
    p_description  => 'Liquidacao da parcela do titulo',
    p_document     => null,
    p_cost_center  => null,
    p_lines        => v_lines,
    p_idem         => 'titulo-' || coalesce(s.type, 'liquidacao') || ':' || s.id
  );
end $$;

create function public.trg_post_expense()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_expense_accounting(case when tg_op = 'DELETE' then old.id else new.id end);
  return null;
end $$;

create function public.trg_post_settlement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_settlement_accounting(new.id);
  return null;
end $$;

create constraint trigger trg_post_expense_accounting after insert or update on public.expenses
  deferrable initially deferred
  for each row execute function public.trg_post_expense();
create constraint trigger trg_post_settlement_accounting after insert on public.financial_settlements
  deferrable initially deferred
  for each row execute function public.trg_post_settlement();

-- 8) DRE ------------------------------------------------------------------------------
-- security_invoker: quem consulta só soma o diário que a RLS deixa ver (a própria empresa).
create view public.v_dre with (security_invoker = true) as
select e.tenant_id,
       date_trunc('month', e.competencia::timestamptz)::date as mes,
       a.classe,
       a.tipo,
       a.dre_grupo,
       a.code,
       a.name,
       sum(l.debit) as total_debito,
       sum(l.credit) as total_credito,
       case when a.classe = 4 then sum(l.credit) - sum(l.debit)
            else sum(l.debit) - sum(l.credit) end as valor
  from public.journal_entry_lines l
  join public.journal_entries e on e.id = l.entry_id and e.tenant_id = l.tenant_id and e.status <> 'estornado'
  join public.account_catalog a on a.code = l.code
 where a.classe in (4, 5, 6)
 group by e.tenant_id, date_trunc('month', e.competencia::timestamptz)::date,
          a.classe, a.tipo, a.dre_grupo, a.code, a.name;

comment on view public.v_dre is
  'DRE por competência (mês), agrupada por seção (receita_bruta, deducoes_receita, custo_vendidos, despesa_operacional, outras_receitas, despesa_financeira, ir_csf). security_invoker: respeita a RLS do diário.';

-- 9) RLS e policies ---------------------------------------------------------------
-- Equipe: só a própria empresa, por varejo_tem_papel (nunca profiles).
-- Gestão (master, gerente): títulos, diário, despesas, plano, centros, conciliação.
-- Operacional (master, gerente, operador, vendedor): sessões e movimentos de caixa.
alter table public.account_catalog enable row level security;
alter table public.tenant_accounts enable row level security;
alter table public.cost_centers enable row level security;
alter table public.caixa_sessions enable row level security;
alter table public.caixa_movements enable row level security;
alter table public.financial_titles enable row level security;
alter table public.financial_installments enable row level security;
alter table public.financial_settlements enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_entry_lines enable row level security;
alter table public.expenses enable row level security;
alter table public.bank_extratos enable row level security;
alter table public.bank_linhas enable row level security;

create policy account_catalog_equipe_le on public.account_catalog
  for select to authenticated
  using (true);

create policy tenant_accounts_gestao_le on public.tenant_accounts
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy cost_centers_gestao_le on public.cost_centers
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy caixa_sessions_operacional_le on public.caixa_sessions
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy caixa_movements_operacional_le on public.caixa_movements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy financial_titles_gestao_le on public.financial_titles
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy financial_installments_gestao_le on public.financial_installments
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy financial_settlements_gestao_le on public.financial_settlements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy journal_entries_gestao_le on public.journal_entries
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy journal_entry_lines_gestao_le on public.journal_entry_lines
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy expenses_gestao_le on public.expenses
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy bank_extratos_gestao_le on public.bank_extratos
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy bank_linhas_gestao_le on public.bank_linhas
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

-- 10) Privilégios --------------------------------------------------------------------
-- O Supabase dá ALL a anon/authenticated em toda tabela nova de public: tira tudo e
-- devolve só a leitura a authenticated. anon não lê nada do financeiro.
revoke all on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  from anon, authenticated;

grant select on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  to authenticated;

grant all on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  to service_role;

-- Funções: ninguém além do servidor (service_role) chama. Os gatilhos continuam disparando.
revoke execute on function
  public.caixa_movements_immutable(), public.financial_settlements_immutable(),
  public.journal_entries_immutable(), public.journal_lines_immutable(),
  public.journal_check_balance(), public.journal_line_leaf_check(),
  public.seed_chart_of_accounts(uuid), public.seed_cost_centers(uuid),
  public.journal_post(uuid, date, text, uuid, text, text, uuid, jsonb, text),
  public.financial_settle(uuid, uuid, numeric, text, text, text),
  public.post_expense_accounting(uuid), public.post_settlement_accounting(uuid),
  public.trg_post_expense(), public.trg_post_settlement()
  from public, anon, authenticated;

grant execute on function
  public.seed_chart_of_accounts(uuid), public.seed_cost_centers(uuid),
  public.journal_post(uuid, date, text, uuid, text, text, uuid, jsonb, text),
  public.financial_settle(uuid, uuid, numeric, text, text, text),
  public.post_expense_accounting(uuid), public.post_settlement_accounting(uuid)
  to service_role;

commit;
