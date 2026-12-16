// Escopo da empresa (M56-G2): um único ponto que prende toda consulta do
// servidor à empresa resolvida pelo endereço (middleware → x-cc-tenant-id).
//
// Por que existe: a vitrine é a cópia da NDP, escrita para uma empresa só.
// O cliente admin (service_role) ignora RLS, então um select sem filtro de
// empresa leria os dados de todas as lojas. Em vez de confiar em ~470 chamadas
// lembrarem do filtro, o envoltório abaixo o aplica sempre:
//   - select / update / delete  → .eq("tenant_id", empresa)
//   - insert / upsert           → grava tenant_id = empresa em cada linha
//   - rpc das funções do espelho que recebem p_tenant → p_tenant = empresa
//   - nomes antigos (profiles, orders, order_items) → erro: no espelho são
//     varejo_profiles, varejo_orders e varejo_order_items (D25 e decisão 4.1).
// O valor vindo do código nunca vence: a empresa é sempre a do endereço.
//
// Arquivo sem imports de propósito: roda em `node --test` sem Next.

/** Tabelas e visões usadas pela vitrine que não têm coluna tenant_id (filhas de item ou globais). */
export const TABELAS_SEM_EMPRESA: ReadonlySet<string> = new Set([
  "item_commercial_data",
  "item_prices",
  "item_stock_public",
  "item_stock_by_location",
  "account_catalog",
  "ncm_referencia",
  "marketplace_channels",
]);

/**
 * Tabelas cuja coluna da empresa não se chama tenant_id. A vitrine só lê
 * dela (nome da loja): gravar por aqui é recusado.
 */
export const COLUNA_DA_EMPRESA: Readonly<Record<string, string>> = { tenants: "id" };

/** Nomes da NDP que mudaram no espelho. Usar o antigo é erro de programação. */
export const NOMES_ANTIGOS: Readonly<Record<string, string>> = {
  profiles: "varejo_profiles",
  orders: "varejo_orders",
  order_items: "varejo_order_items",
};

/** Funções do espelho (0072 a 0078) cujo primeiro parâmetro é p_tenant. */
export const RPCS_COM_EMPRESA: ReadonlySet<string> = new Set([
  "varejo_tem_papel",
  "varejo_proximo_numero",
  "seed_chart_of_accounts",
  "seed_cost_centers",
  "journal_post",
  "financial_settle",
  "reserve_order_stock",
  "settle_order_stock",
  "release_order_stock",
  "garantir_titulo_web",
  "pdv_open_cash",
  "pdv_cash_supply",
  "pdv_close_cash",
  "pdv_register_sale",
  "sale_cancel",
  "manual_register_sale",
  "vendas_convert_to_sale",
  "vendas_import_loja",
  "corporate_credit",
  "corporate_place_order",
  "compra_proximo_codigo",
  "compra_proxima_entrada_direta",
  "purchase_receive",
  "marketplace_enqueue",
  "marketplace_claim",
  "marketplace_finish",
  "marketplace_reprocess",
  "varejo_preparar_empresa",
]);

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

type Linha = Record<string, unknown>;

function comEmpresa(linhas: unknown, tenantId: string): unknown {
  if (Array.isArray(linhas)) return linhas.map((l) => ({ ...(l as Linha), tenant_id: tenantId }));
  return { ...(linhas as Linha), tenant_id: tenantId };
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Qualquer = any;

function escopoDaTabela(builder: Qualquer, tenantId: string, coluna = "tenant_id"): Qualquer {
  const somenteLeitura = coluna !== "tenant_id";
  return new Proxy(builder, {
    get(alvo, prop, receptor) {
      const original = Reflect.get(alvo, prop, receptor);
      if (typeof original !== "function") return original;
      switch (prop) {
        case "select":
          return (...args: unknown[]) => original.apply(alvo, args).eq(coluna, tenantId);
        case "delete":
        case "update":
        case "insert":
        case "upsert":
          if (somenteLeitura) {
            return () => {
              throw new Error(`Escopo da empresa: a vitrine nao grava nesta tabela (${String(prop)}).`);
            };
          }
          break;
      }
      switch (prop) {
        case "delete":
          return (...args: unknown[]) => original.apply(alvo, args).eq("tenant_id", tenantId);
        case "update":
          return (valores: unknown, ...resto: unknown[]) =>
            original.apply(alvo, [comEmpresa(valores, tenantId), ...resto]).eq("tenant_id", tenantId);
        case "insert":
        case "upsert":
          return (linhas: unknown, ...resto: unknown[]) =>
            original.apply(alvo, [comEmpresa(linhas, tenantId), ...resto]);
        default:
          return original.bind(alvo);
      }
    },
  });
}

/**
 * Devolve o mesmo cliente Supabase, preso à empresa `tenantId`.
 * `auth`, `storage`, `channel` e o resto passam sem mudança.
 */
export function comEscopoDaEmpresa<C extends object>(cliente: C, tenantId: string): C {
  if (!UUID.test(tenantId)) {
    throw new Error("Escopo da empresa: tenant invalido.");
  }
  return new Proxy(cliente, {
    get(alvo, prop, receptor) {
      const original = Reflect.get(alvo, prop, receptor);
      if (prop === "from" && typeof original === "function") {
        return (tabela: string) => {
          if (Object.prototype.hasOwnProperty.call(NOMES_ANTIGOS, tabela)) {
            throw new Error(`Tabela "${tabela}" nao existe no espelho: use "${NOMES_ANTIGOS[tabela]}".`);
          }
          const builder = original.call(alvo, tabela);
          if (TABELAS_SEM_EMPRESA.has(tabela)) return builder;
          return escopoDaTabela(builder, tenantId, COLUNA_DA_EMPRESA[tabela] ?? "tenant_id");
        };
      }
      if (prop === "rpc" && typeof original === "function") {
        return (funcao: string, args?: Linha, opcoes?: unknown) => {
          const novosArgs = RPCS_COM_EMPRESA.has(funcao) ? { ...(args ?? {}), p_tenant: tenantId } : args;
          return original.call(alvo, funcao, novosArgs, opcoes);
        };
      }
      return typeof original === "function" ? original.bind(alvo) : original;
    },
  });
}
