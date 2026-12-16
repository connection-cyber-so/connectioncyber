# G2 — Levantamento da vitrine (`apps/storefront`) contra o espelho NDP

Gravado em 16/12/2026, passo 1 da G2 (ponta a ponta), sem escrita em código nem em banco.
Base: commit `d02a851`. Origem NDP comparada: `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging` (commit `bda65d3`, migrations até 0061).

## 1. Números

| Item | Valor |
|---|---|
| Arquivos em `apps/storefront/src` | 149 |
| Chamadas `.from(...)` | cerca de 470, em 70 arquivos |
| Tabelas usadas | 64 (61 existem no espelho) |
| Nomes que mudaram no espelho | `profiles` → `varejo_profiles` (57 usos), `orders` → `varejo_orders` (32), `order_items` → `varejo_order_items` (5), mais 9 relações embutidas (`orders!inner(...)` etc.) |
| RPCs do espelho que pedem `p_tenant` | 28; a vitrine chama 17 delas sem esse parâmetro |
| Empresa NDP fixa (`…0001`) | 8 usos em 5 arquivos |
| Textos da Nuvem de Papel | 73 (CNPJ `49.163.008/0001-68` em `Footer.tsx` e `ConsoleVendas.tsx`) |
| Tabelas do espelho sem `tenant_id` | `item_commercial_data`, `item_prices`, `item_stock_public`, `item_stock_by_location`, `account_catalog`, `ncm_referencia`, `marketplace_channels` (filho de item ou global) |

## 2. Achados

1. **Mistura de empresas (crítico).** Muitas consultas usam o cliente `admin` (service_role, ignora RLS) sem filtro de empresa. Exemplos: `financeiro/page.tsx` (8 consultas, 0 filtros), `pdv/page.tsx`, `email/actions.ts`, `portal/fornecedor/*`, `lib/marketplace/fila.ts`, `lib/products.ts` (catálogo público).
2. **Gravação falha.** As tabelas do espelho têm `tenant_id not null` sem valor padrão; os inserts da cópia não mandam `tenant_id`.
3. **`varejo_profiles` mudou de chave** (decisão 4.3): `id` próprio e `user_id` → `auth.users`, único por `(tenant_id, user_id)`. Os 57 usos com `.eq("id", user.id)` precisam virar `.eq("user_id", ...)` com a empresa.
4. **Acesso hoje pelo ERP** (`storefront_has_permission`, 0061), mas as policies do espelho usam `varejo_tem_papel` (varejo_profiles). Quem só tem papel no ERP passa no middleware e vê telas vazias. **A conta `maniademodacc@gmail.com` também vai precisar de linha em `varejo_profiles`.**
5. **A cópia está velha.** A vitrine é a NDP de 06/11/2026. A NDP atual tem **69 arquivos a mais** (corporativo, orçamento, setores, `conta/*`, `produtos/[sku]`, busca, acessibilidade/VLibras etc.) e **74 arquivos diferentes**. 74 são iguais. As dependências do `package.json` são as mesmas.
6. **Camada própria da ConnectionCyber na cópia é pequena:** `lib/tenant-host.ts` (único arquivo só da vitrine), `lib/tenant.ts`, `middleware.ts`, a troca de `TENANT` fixo por `getCurrentTenantId()` (commit `4eef6b3`, 43 arquivos), o `<head>` do branding (`2f1ab0d`) e o acesso pelo ERP (`2b2df4e`, que a G2 desfaz).

## 3. Solução comum aos dois caminhos

`src/lib/escopo-empresa.ts`: um envoltório único nos clientes Supabase do servidor (`createClient` e `createAdminClient`) que, com a empresa resolvida pelo endereço:
- põe `.eq("tenant_id", empresa)` em todo select, update e delete (menos nas 7 tabelas sem `tenant_id`);
- grava `tenant_id` em todo insert e upsert (sobrescreve o que vier do código);
- manda `p_tenant` nas 28 RPCs que pedem.

Com teste automático (`node --test`). Não precisa de migration.

## 4. Decisão pedida ao Joaquim (parada do ponta a ponta)

- **Caminho A, recopiar a NDP atual:** trazer o `src` da NDP de hoje (formato oficial, alinhado com o espelho até a 0061) e reaplicar a camada da seção 2.6 mais o envoltório. As telas que faltam vêm junto.
- **Caminho B, remendar a cópia velha:** manter os 149 arquivos, corrigir e portar as telas que faltam uma a uma.
