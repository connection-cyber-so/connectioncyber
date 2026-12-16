-- 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Origem: formato final das tabelas depois das 59 migrations da NDP (0001, 0007, 0013,
--         0032, 0033, 0038, 0043, 0044, 0045, 0048, 0049, 0051, 0053, 0055, 0056, 0057, 0058),
--         extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md. Decisões aplicadas: D21, D22, 4.2, 4.5, 4.6, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * item_fiscal_data ganha tenant_id (gatilho) e GTIN único por empresa (4.2).
--   * Policies de equipe usam varejo_tem_papel (0072): sempre comparam a empresa.
--   * A view item_stock_cd_public deixa de usar a empresa fixa …0001 e devolve tenant_id.
--   * Sem carga de grupos, setores ou locais: isso fica na 0078 (locais) ou na G4.
-- Escrita: só service_role. anon e authenticated só leem o que a policy deixa.
-- Depende de 0072 (varejo_tem_papel).

begin;

-- 1) Tipo e funções de apoio --------------------------------------------------
create type public.sales_channel as enum ('varejo', 'atacado', 'web');

create function public.ean_dv_valido(p_code text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  d text := regexp_replace(coalesce(p_code, ''), '[^0-9]', '', 'g');
  s integer := 0;
  w integer := 3;
  i integer;
begin
  if d !~ '^[0-9]{8}$' and d !~ '^[0-9]{13}$' then
    return false;
  end if;
  i := length(d) - 1;
  while i >= 1 loop
    s := s + substring(d, i, 1)::integer * w;
    w := case when w = 3 then 1 else 3 end;
    i := i - 1;
  end loop;
  return ((10 - (s % 10)) % 10) = substring(d, length(d), 1)::integer;
end;
$$;

comment on function public.ean_dv_valido(text) is
  'Dígito verificador GS1 mod-10 de EAN-8/EAN-13 (NDP 0013). Usada nos CHECK de item_fiscal_data.';

revoke execute on function public.ean_dv_valido(text) from public, anon, authenticated;
grant execute on function public.ean_dv_valido(text) to service_role;

-- 2) Catálogo -----------------------------------------------------------------
create table public.catalog_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  sku text not null,
  name text not null,
  category text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  fabricante text,
  notes text,
  hide_price_table boolean not null default false,
  last_adjusted_at date,
  foto_url text,
  description text,
  group_name text,
  subgroup_name text,
  detalhes_produto text,
  grupo_pai text,
  cor text,
  tamanho text,
  em_oferta boolean not null default false,
  em_destaque boolean not null default false,
  lancamento_ate date,
  constraint catalog_items_tenant_id_sku_key unique (tenant_id, sku),
  -- alvo das FKs compostas: tabela filha com tenant_id só aponta para item da mesma empresa
  constraint catalog_items_tenant_id_id_key unique (tenant_id, id),
  constraint catalog_items_foto_url_check check (
    foto_url is null
    or (foto_url ~ '^https://' and foto_url ~* '\.(jpg|jpeg|png|webp)(\?|$)')
  ),
  constraint catalog_items_tamanho_check check (
    tamanho is null or (char_length(tamanho) between 1 and 20 and tamanho = btrim(tamanho))
  )
);

create index idx_catalog_items_grupo_pai on public.catalog_items (tenant_id, grupo_pai) where grupo_pai is not null;

comment on column public.catalog_items.group_name is 'Classificação interna do produto. Não usado em NF-e/fiscal.';
comment on column public.catalog_items.subgroup_name is 'Subclassificação dentro do grupo. Não usado em NF-e/fiscal.';
comment on column public.catalog_items.detalhes_produto is 'Texto descritivo do produto. Diferente de notes (observações internas) e de description (texto final da vitrine).';
comment on column public.catalog_items.grupo_pai is 'SKU do produto pai da grade. Itens da mesma grade compartilham o mesmo grupo_pai. Null = item sem grade.';
comment on column public.catalog_items.cor is 'Rótulo da variante dentro da grade (ex.: Azul, Modelo 1). Exibido no seletor da página do produto.';
comment on column public.catalog_items.tamanho is 'Tamanho da variante dentro da grade (D22, ex.: P, M, G, 38). Null = sem tamanho.';
comment on column public.catalog_items.em_oferta is 'Item em oferta: aparece no banner de Ofertas da vitrine.';
comment on column public.catalog_items.em_destaque is 'Item em destaque: aparece no banner de Destaques da vitrine.';
comment on column public.catalog_items.lancamento_ate is 'Lançamento: carrossel Lançamentos e selo Novo até esta data (inclusive, fuso America/Sao_Paulo). Null = produto normal.';

create table public.catalog_grupos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  slug text not null check (slug ~ '^[a-z0-9-]{2,40}$'),
  nome text not null check (char_length(nome) between 2 and 60 and nome = btrim(nome)),
  icone text not null check (icone ~ '^[a-z-]{2,30}$'),
  ordem integer not null default 0,
  ativo boolean not null default true,
  na_barra boolean not null default false,
  created_at timestamptz not null default now(),
  constraint catalog_grupos_tenant_id_nome_key unique (tenant_id, nome),
  constraint catalog_grupos_tenant_id_slug_key unique (tenant_id, slug),
  constraint catalog_grupos_tenant_id_id_key unique (tenant_id, id)
);

comment on table public.catalog_grupos is 'Grupo de setores do catálogo (menu da loja e catálogo do painel). Sem carga inicial (decisão 4.6).';
comment on column public.catalog_grupos.na_barra is 'true = o grupo aparece como atalho na 2ª linha da barra da loja (ordem = catalog_grupos.ordem).';

create table public.catalog_setores (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  nome text not null check (char_length(nome) between 2 and 60 and nome = btrim(nome)),
  grupo_id uuid not null,
  ordem integer not null default 0,
  created_at timestamptz not null default now(),
  primary key (tenant_id, nome),
  -- o grupo tem de ser da mesma empresa do setor
  constraint catalog_setores_grupo_mesma_empresa_fkey foreign key (tenant_id, grupo_id)
    references public.catalog_grupos (tenant_id, id) on delete restrict
);

create index idx_catalog_setores_grupo on public.catalog_setores (grupo_id);

comment on table public.catalog_setores is 'Setor (= catalog_items.category) -> grupo. Setor sem linha aqui aparece como "Sem grupo".';

create table public.item_commercial_data (
  item_id uuid primary key references public.catalog_items(id) on delete cascade,
  cost_price numeric(12, 4),
  margin_percent numeric(6, 2),
  min_stock integer not null default 0,
  fob_price numeric(12, 4),
  preco_custo numeric(12, 4) check (preco_custo is null or preco_custo >= 0)
);

comment on table public.item_commercial_data is 'Custo e margem do item. RLS sem policy: só service_role (decisão 4.5).';

-- 3) Dados fiscais: tenant_id por gatilho e GTIN único por empresa (decisão 4.2) ----
create table public.item_fiscal_data (
  item_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  ncm text,
  cst_csosn text,
  icms_rate numeric(7, 4),
  ipi_rate numeric(7, 4),
  weight_kg numeric(10, 3),
  weight_gross_kg numeric(10, 3),
  gtin text,
  gtin_tributavel text,
  cest text,
  origem text not null default '0' check (origem ~ '^[0-7]$'),
  unit text not null default 'UN' check (char_length(unit) between 1 and 6),
  cst_pis text check (cst_pis is null or cst_pis ~ '^[0-9]{2}$'),
  cst_cofins text check (cst_cofins is null or cst_cofins ~ '^[0-9]{2}$'),
  icms_base_pct numeric(7, 4) check (icms_base_pct is null or icms_base_pct between 0 and 100),
  cst_ibscbs text check (cst_ibscbs is null or cst_ibscbs ~ '^[0-9]{3}$'),
  cclass_trib text check (cclass_trib is null or cclass_trib ~ '^[0-9]{6}$'),
  constraint item_fiscal_data_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade,
  constraint item_fiscal_data_gtin_check check (
    gtin is null or ((gtin ~ '^[0-9]{8}$' or gtin ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin))
  ),
  constraint item_fiscal_data_gtin_tributavel_check check (
    gtin_tributavel is null
    or ((gtin_tributavel ~ '^[0-9]{8}$' or gtin_tributavel ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin_tributavel))
  )
);

-- Na NDP o GTIN era único no banco inteiro; aqui é único dentro de cada empresa (4.2).
create unique index item_fiscal_data_tenant_gtin_key
  on public.item_fiscal_data (tenant_id, gtin) where gtin is not null;

comment on table public.item_fiscal_data is
  'Dados fiscais do item (NDP 0001 + 0013 + reforma tributária). tenant_id vem do item pelo gatilho; GTIN único por empresa (decisão 4.2). RLS sem policy: só service_role.';

create function public.item_fiscal_data_define_tenant()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  select ci.tenant_id into new.tenant_id
    from public.catalog_items ci
   where ci.id = new.item_id;
  if new.tenant_id is null then
    raise exception 'ITEM_INEXISTENTE: %', new.item_id;
  end if;
  return new;
end;
$$;

revoke execute on function public.item_fiscal_data_define_tenant() from public, anon, authenticated;

create trigger trg_item_fiscal_data_define_tenant
  before insert or update of item_id, tenant_id on public.item_fiscal_data
  for each row execute function public.item_fiscal_data_define_tenant();

-- 4) Preços e fotos -------------------------------------------------------------
create table public.item_prices (
  item_id uuid not null references public.catalog_items(id) on delete cascade,
  channel public.sales_channel not null default 'varejo',
  price numeric(12, 2) not null,
  min_quantity integer not null default 1,
  valid_from timestamptz not null default '1970-01-01 00:00:00+00',
  valid_until timestamptz,
  primary key (item_id, channel, min_quantity, valid_from),
  constraint item_prices_vigencia check (valid_until is null or valid_until > valid_from)
);

create table public.item_images (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  url text not null,
  position smallint not null default 0,
  created_at timestamptz not null default now(),
  constraint item_images_item_id_position_key unique (item_id, position),
  constraint item_images_position_check check (position between 0 and 5),
  constraint item_images_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

create index idx_item_images_item on public.item_images (item_id);

comment on table public.item_images is
  'Galeria de fotos por produto (D21): capa + 5 fotos. position 0 = capa; 1 a 5 = fotos adicionais.';
comment on column public.item_images.position is '0 = foto principal/capa (sempre exibida). 1 a 5 = fotos adicionais (D21).';

-- 5) Estoque --------------------------------------------------------------------
create table public.stock_locations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  name text not null,
  tipo text not null check (tipo in ('loja', 'deposito', 'cd')),
  priority integer not null default 99,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint stock_locations_tenant_id_code_key unique (tenant_id, code)
);

comment on table public.stock_locations is
  'Locais físicos de estoque (loja/depósito/CD) de cada empresa. Os locais padrão são criados pela 0078 (varejo_preparar_empresa), não aqui.';
comment on column public.stock_locations.priority is 'Ordem de consumo quando a venda não tem origem física (ex.: web): menor número primeiro.';

create table public.item_stock (
  item_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  stock_available integer not null default 0 check (stock_available >= 0),
  stock_on_hand integer not null default 0 check (stock_on_hand >= 0),
  updated_at timestamptz not null default now(),
  constraint item_stock_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

comment on table public.item_stock is 'Saldo agregado do item (ledger de vendas). Só muda por register_stock_movement.';

create table public.item_stock_public (
  item_id uuid primary key references public.catalog_items(id) on delete cascade,
  stock_available integer not null default 0 check (stock_available >= 0)
);

comment on table public.item_stock_public is 'Espelho público do disponível, para a vitrine. Mantido por register_stock_movement.';

create table public.item_stock_by_location (
  item_id uuid not null references public.catalog_items(id) on delete cascade,
  location_id uuid not null references public.stock_locations(id) on delete restrict,
  stock_on_hand integer not null default 0 check (stock_on_hand >= 0),
  updated_at timestamptz not null default now(),
  primary key (item_id, location_id)
);

create index idx_item_stock_by_location_location on public.item_stock_by_location (location_id);

comment on table public.item_stock_by_location is
  'Saldo físico por item x local. Cadastro manual. Não é o ledger de vendas (ver item_stock/stock_movements).';

-- item e local têm de ser da mesma empresa (a NDP não checava; aqui é obrigatório)
create function public.item_stock_by_location_mesma_empresa()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (
    select 1
      from public.catalog_items ci
      join public.stock_locations l on l.tenant_id = ci.tenant_id
     where ci.id = new.item_id
       and l.id = new.location_id
  ) then
    raise exception 'ITEM_E_LOCAL_DE_EMPRESAS_DIFERENTES: item % local %', new.item_id, new.location_id;
  end if;
  return new;
end;
$$;

revoke execute on function public.item_stock_by_location_mesma_empresa() from public, anon, authenticated;

create trigger trg_item_stock_by_location_mesma_empresa
  before insert or update of item_id, location_id on public.item_stock_by_location
  for each row execute function public.item_stock_by_location_mesma_empresa();

create table public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  movement_type text not null
    check (movement_type in ('entrada', 'ajuste', 'devolucao', 'reserva', 'liberacao', 'venda')),
  quantity integer not null check (quantity <> 0),
  reference_type text check (reference_type in ('order', 'manual', 'compra')),
  reference_id uuid,
  notes text,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint stock_movements_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

create index idx_stock_movements_item on public.stock_movements (item_id, created_at desc);
create index idx_stock_movements_ref on public.stock_movements (reference_id, movement_type);
create index idx_stock_movements_tenant on public.stock_movements (tenant_id, created_at desc);

comment on table public.stock_movements is 'Ledger imutável de movimentos de estoque. Só register_stock_movement grava.';

create function public.stock_movements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'STOCK_MOVEMENTS_IMUTAVEL: % nao permitido em stock_movements', tg_op;
end;
$$;

revoke execute on function public.stock_movements_immutable() from public, anon, authenticated;

create trigger trg_stock_movements_immutable
  before update or delete on public.stock_movements
  for each row execute function public.stock_movements_immutable();

-- 6) Funções de estoque e preço (NDP 0007/0009, nomes qualificados) ---------------
create function public.register_stock_movement(
  p_item_id uuid,
  p_type text,
  p_quantity integer,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_notes text default null,
  p_created_by uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_tenant uuid;
  v_delta integer;
  v_phys integer;
  v_avail integer;
  v_onhand integer;
begin
  if p_quantity is null or p_quantity = 0 then
    raise exception 'QUANTIDADE_INVALIDA';
  end if;

  case p_type
    when 'entrada' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := p_quantity;
    when 'devolucao' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := p_quantity;
    when 'ajuste' then
      v_delta := p_quantity; v_phys := p_quantity;
    when 'reserva' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := -p_quantity; v_phys := 0;
    when 'liberacao' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := 0;
    when 'venda' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := -p_quantity; v_phys := -p_quantity;
    else
      raise exception 'TIPO_MOVIMENTO_INVALIDO: %', p_type;
  end case;

  select ci.tenant_id into v_tenant
    from public.catalog_items ci
   where ci.id = p_item_id;
  if v_tenant is null then
    raise exception 'ITEM_INEXISTENTE: %', p_item_id;
  end if;

  if not exists (select 1 from public.item_stock s where s.item_id = p_item_id) then
    -- sem linha = sem controle: reservar/vender/liberar item sem controle é no-op
    if p_type in ('reserva', 'liberacao', 'venda') then
      return jsonb_build_object('controlled', false);
    end if;
    insert into public.item_stock (item_id, tenant_id, stock_available, stock_on_hand)
    values (p_item_id, v_tenant, 0, 0)
    on conflict (item_id) do nothing;
  end if;

  -- trava a linha e guarda o saldo: serializa a corrida pelo último item
  update public.item_stock s
     set stock_available = s.stock_available + v_delta,
         stock_on_hand = s.stock_on_hand + v_phys,
         updated_at = now()
   where s.item_id = p_item_id
     and s.stock_available + v_delta >= 0
     and s.stock_on_hand + v_phys >= 0
  returning s.stock_available, s.stock_on_hand into v_avail, v_onhand;

  if not found then
    if not exists (select 1 from public.item_stock s where s.item_id = p_item_id) then
      return jsonb_build_object('controlled', false);
    end if;
    select s.stock_available into v_avail from public.item_stock s where s.item_id = p_item_id;
    raise exception 'ESTOQUE_INSUFICIENTE: % (%) - disponivel %', p_type, p_item_id, v_avail;
  end if;

  insert into public.stock_movements
    (tenant_id, item_id, movement_type, quantity, reference_type, reference_id, notes, created_by)
  values
    (v_tenant, p_item_id, p_type, v_delta, p_reference_type, p_reference_id, p_notes, p_created_by);

  -- espelho público (vitrine) sempre reflete o agregado
  insert into public.item_stock_public (item_id, stock_available)
  values (p_item_id, v_avail)
  on conflict (item_id) do update set stock_available = excluded.stock_available;

  return jsonb_build_object('controlled', true, 'available', v_avail, 'on_hand', v_onhand);
end;
$$;

revoke execute on function public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)
  from public, anon, authenticated;
grant execute on function public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)
  to service_role;

-- security invoker: quem chama só enxerga os preços que a RLS de item_prices deixa
create function public.resolve_price(p_item_id uuid, p_channel public.sales_channel, p_qty integer)
returns numeric
language sql
stable
set search_path = ''
as $$
  select coalesce(
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = p_channel
        and ip.min_quantity <= p_qty
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity desc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = 'varejo'
        and ip.min_quantity <= p_qty
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity desc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = p_channel
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity asc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = 'varejo'
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity asc limit 1)
  );
$$;

revoke execute on function public.resolve_price(uuid, public.sales_channel, integer) from public;
grant execute on function public.resolve_price(uuid, public.sales_channel, integer)
  to anon, authenticated, service_role;

-- 7) Marca da empresa e view pública do CD ----------------------------------------
create table public.tenant_branding (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  branding_tokens jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

comment on table public.tenant_branding is 'Cores, fontes e logo da vitrine de cada empresa. Leitura pública.';

-- Na NDP a view fixava a empresa …0001. Aqui devolve tenant_id e a vitrine filtra pela sua.
-- Roda com o dono (sem security_invoker) para a vitrine anônima ler o saldo do CD sem
-- abrir item_stock_by_location; só expõe item, empresa e saldo de itens ativos.
create view public.item_stock_cd_public as
  select l.tenant_id, s.item_id, s.stock_on_hand
    from public.item_stock_by_location s
    join public.stock_locations l on l.id = s.location_id
    join public.catalog_items ci on ci.id = s.item_id and ci.tenant_id = l.tenant_id
   where l.tipo = 'cd'
     and l.active
     and ci.active;

comment on view public.item_stock_cd_public is
  'Saldo do CD por item ativo, com tenant_id. Substitui a view da NDP que fixava a empresa 00000000-...-0001.';

-- 8) RLS e policies ----------------------------------------------------------------
-- Vitrine (anon e authenticated): só o que aparece na loja (decisão 4.5).
-- Equipe: só a própria empresa, por varejo_tem_papel (nunca profiles).
alter table public.catalog_items enable row level security;
alter table public.catalog_grupos enable row level security;
alter table public.catalog_setores enable row level security;
alter table public.item_commercial_data enable row level security;
alter table public.item_fiscal_data enable row level security;
alter table public.item_prices enable row level security;
alter table public.item_images enable row level security;
alter table public.stock_locations enable row level security;
alter table public.item_stock enable row level security;
alter table public.item_stock_public enable row level security;
alter table public.item_stock_by_location enable row level security;
alter table public.stock_movements enable row level security;
alter table public.tenant_branding enable row level security;

create policy catalog_items_vitrine_le on public.catalog_items
  for select to anon, authenticated
  using (active);

create policy catalog_items_equipe_le on public.catalog_items
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy catalog_grupos_vitrine_le on public.catalog_grupos
  for select to anon, authenticated
  using (ativo);

create policy catalog_grupos_equipe_le on public.catalog_grupos
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy catalog_setores_vitrine_le on public.catalog_setores
  for select to anon, authenticated
  using (true);

create policy item_images_vitrine_le on public.item_images
  for select to anon, authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_images.item_id and ci.active
  ));

create policy item_images_equipe_le on public.item_images
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

-- preço de varejo de item ativo é público; os outros canais, só a equipe da empresa do item
create policy item_prices_vitrine_le on public.item_prices
  for select to anon, authenticated
  using (
    channel = 'varejo'
    and exists (
      select 1 from public.catalog_items ci
       where ci.id = item_prices.item_id and ci.active
    )
  );

create policy item_prices_equipe_le on public.item_prices
  for select to authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_prices.item_id
       and public.varejo_tem_papel(ci.tenant_id, array['master', 'gerente', 'operador', 'vendedor', 'revenda'])
  ));

create policy item_stock_public_vitrine_le on public.item_stock_public
  for select to anon, authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_stock_public.item_id and ci.active
  ));

create policy stock_locations_equipe_le on public.stock_locations
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy item_stock_equipe_le on public.item_stock
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy item_stock_by_location_equipe_le on public.item_stock_by_location
  for select to authenticated
  using (exists (
    select 1 from public.stock_locations l
     where l.id = item_stock_by_location.location_id
       and public.varejo_tem_papel(l.tenant_id, array['master', 'gerente', 'operador', 'vendedor'])
  ));

create policy stock_movements_equipe_le on public.stock_movements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy tenant_branding_vitrine_le on public.tenant_branding
  for select to anon, authenticated
  using (true);

-- item_commercial_data e item_fiscal_data: RLS sem policy (só service_role).

-- 9) Privilégios -------------------------------------------------------------------
-- O Supabase dá ALL a anon/authenticated em toda tabela nova de public: tira tudo e
-- devolve só a leitura. Escrita: só service_role (servidor).
revoke all on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_commercial_data, public.item_fiscal_data, public.item_prices,
  public.item_images, public.stock_locations, public.item_stock,
  public.item_stock_public, public.item_stock_by_location, public.stock_movements,
  public.tenant_branding, public.item_stock_cd_public
  from anon, authenticated;

grant select on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_prices, public.item_images, public.item_stock_public,
  public.tenant_branding, public.item_stock_cd_public
  to anon, authenticated;

grant select on table
  public.stock_locations, public.item_stock, public.item_stock_by_location,
  public.stock_movements
  to authenticated;

grant all on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_commercial_data, public.item_fiscal_data, public.item_prices,
  public.item_images, public.stock_locations, public.item_stock,
  public.item_stock_public, public.item_stock_by_location, public.stock_movements,
  public.tenant_branding, public.item_stock_cd_public
  to service_role;

-- 10) Bucket de fotos ----------------------------------------------------------------
-- Público para leitura (URL da foto na vitrine). Não sobrescreve um bucket que já exista.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('produtos', 'produtos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Escrita só em produtos/<tenant_id>/..., pela equipe daquela empresa.
-- O case evita converter para uuid uma pasta que não é uuid.
create policy varejo_produtos_equipe_insere on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

create policy varejo_produtos_equipe_altera on storage.objects
  for update to authenticated
  using (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  )
  with check (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

create policy varejo_produtos_equipe_apaga on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

commit;
