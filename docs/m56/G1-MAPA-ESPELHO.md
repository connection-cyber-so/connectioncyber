# G1 — Mapa de origem do espelho NDP → ConnectionCyber (M56, Mania de Modas)

Gravado em 15/12/2026 12:55, item 1 do `HANDOFF-G1-ESPELHO-MANIA-DE-MODAS.md`.

| Item | Valor |
|---|---|
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging\supabase\migrations` |
| Ramo da origem | `fix/home-setores-carrossel`; último commit nas migrations: `ddd84a1` (10/12/2026) |
| Migrations da origem | 59 arquivos: 0001 a 0061, sem 0030 e 0052; 8.522 linhas; 80 tabelas |
| Destino | `connectioncyber-staging`, ramo `feat/m56-piloto-mania-de-modas`, a partir da `0072_m56_espelho_*` |
| Banco de destino | TESTE `ozvylnaipubrmaadikvk` (não há mudança na produção) |
| Decisões aplicadas | D15 (as tabelas `erp_*` ficam intocadas), D21 (capa + 5 fotos), D22 (`tamanho`), D25 (`varejo_orders`/`varejo_order_items`) |

Legenda da coluna **Destino**:
- **IGUAL**: entra como está.
- **AJUSTE**: entra mudado; a mudança está descrita na linha.
- **FORA**: não entra.

## 1. Tabela por migration

| NDP | Assunto | Destino | O que muda | Vai para |
|---|---|---|---|---|
| 0001 | núcleo, catálogo | AJUSTE | Não cria `tenants` e não insere o seed da empresa `…0001`. Entram o tipo `sales_channel`, `catalog_items`, `item_commercial_data`, `item_fiscal_data`, `item_prices`, `item_stock_public` e `tenant_branding`. A unicidade global de `item_fiscal_data.gtin` cai (ver 3.6). | 0073 catálogo |
| 0002 | publicações | IGUAL | — | 0077 logística/marketing |
| 0003 | CRM: customers, campaigns, orders | AJUSTE | `customers` e `campaigns` entram sem mudança. `orders` passa a ser `varejo_orders`, já no formato final (soma das 0006, 0008, 0012, 0015, 0024, 0036, 0040, 0054, 0059, 0060 e 0061). | 0072 clientes / 0075 pedidos |
| 0004 | auth, papéis (`profiles`) | AJUSTE | A tabela entra como `varejo_profiles`, porque o TESTE já tem uma `public.profiles` com 6 colunas (ver 4.1). Policies, funções e FKs (`club_subscriptions`) passam a usar `varejo_profiles`. O comentário com `…0001` sai. | 0072 clientes/usuários |
| 0005 | audit_log | IGUAL | A policy já compara `p.tenant_id`. | 0072 |
| 0006 | checkout: order_items, addresses, webhook_events | AJUSTE | `order_items` passa a ser `varejo_order_items`. O índice `idx_order_items_order` passa a ser `idx_varejo_order_items_order`. `addresses` vai para a 0072. `webhook_events` vai para a 0075 sem mudar de nome: o portal só tem `loja_webhook_events` (0070), sem colisão. | 0072 e 0075 |
| 0007 | estoque | AJUSTE | Duas policies sem empresa. Funções `register/reserve/settle/release_*_stock` e trigger `trg_orders_transition` reescritos sobre `varejo_orders`. O índice `idx_orders_tenant` passa a ser `idx_varejo_orders_tenant`. | 0073 (tabelas) / 0075 (funções de pedido) |
| 0008 | PDV, caixa, financeiro | AJUSTE | Cinco policies sem empresa. `…0001` em `pdv_open_cash`, `pdv_close_cash` e `financial_settle`; o e-mail `balcao@nuvemdepapel.com.br` sai. Usa a versão final das funções. | 0074 financeiro |
| 0009 | revenda, fornecedor, compras | AJUSTE | Cinco policies sem empresa. `item_prices_public_read` libera o canal varejo para todos (ver 3.4). `pdv_register_sale` e `purchase_receive` desta migration são substituídas; não entram. | 0076 compras/fiscal |
| 0010 | e-mail | IGUAL | O bucket `email-attachments` já usa `on conflict do nothing` e a policy já compara `p.tenant_id`. | 0077 |
| 0011 | NF-e | AJUSTE | A FK `order_id` passa a apontar para `varejo_orders`. | 0076 |
| 0012 | clube | AJUSTE | Os três planos com id fixo `eeeeeeee-…` saem da migration e passam para `varejo_preparar_empresa`, com id gerado. | 0077 / 0078 |
| 0013 | identificadores fiscais | AJUSTE | `tenant_company`, `sefaz_config` (fechada para todos) e `ean_dv_valido` entram. O índice `item_fiscal_data_gtin_key` passa a `(tenant_id, gtin)` (4.2). | 0076 |
| 0014 | NF-e SEFAZ | IGUAL | — | 0076 |
| 0015 | PDV v6 | AJUSTE | `…0001` em `pdv_cash_supply` e `pdv_register_sale`; e-mail da NDP. As sequências `seq_pedido_numero` e `seq_venda_numero` são globais (ver 3.7). | 0074 / 0075 |
| 0016 | vendas v5, entregas | AJUSTE | A FK `entregas.order_id` passa a apontar para `varejo_orders`. | 0077 |
| 0017 | compras v1 | AJUSTE | `…0001` em `purchase_receive` (versão final). As sete policies já comparam a empresa. | 0076 |
| 0018 | RPC de vendas | AJUSTE | `vendas_convert_to_sale` e `vendas_import_loja` sobre `varejo_*`. | 0075 |
| 0019 | numeração de compras | AJUSTE | As funções `compra_proximo_codigo` e `compra_proxima_entrada_direta` passam a usar `varejo_proximo_numero` por empresa. As sequências globais não entram (4.4). | 0076 |
| 0020 | RLS em `tenants` | **FORA** | Mexe na `public.tenants` do portal. | — |
| 0021 | plano de contas, DRE | AJUSTE | Entram as tabelas, `seed_chart_of_accounts`, `seed_cost_centers`, `journal_post` e `v_dre`. O laço `for t in select id from tenants` sai e passa para a 0078. | 0074 / 0078 |
| 0022 | lançamentos automáticos | AJUSTE | Gatilhos `trg_post_order/receipt/settlement_accounting` e funções `post_*_accounting` sobre `varejo_orders`. Despesa e liquidação na 0074, pedido na 0075, compra na 0076 (ver 3.8). | 0074 / 0075 / 0076 |
| 0023 | despesas no diário | AJUSTE | `post_expense_accounting` e `trg_post_expense_accounting`. | 0074 |
| 0024 | vendedores, comissão | AJUSTE | `sellers` entra. Coluna `seller_id` e `v_comissao` sobre `varejo_orders`. | 0072 / 0075 |
| 0025 | título web | AJUSTE | `orders_titulo_web`, `garantir_titulo_web` e `trg_orders_titulo_web` sobre `varejo_orders`. | 0075 |
| 0026 | marketplace | AJUSTE | A FK `marketplace_orders.order_id` passa a apontar para `varejo_orders`. As tabelas usam RLS sem policy (só service_role). `marketplace_channels` é global. | 0077 |
| 0027 | conciliação bancária | AJUSTE | Duas policies sem empresa. O FITID já é único por empresa. | 0074 |
| 0028 | tabelas de frete | IGUAL | RLS sem policy. | 0077 |
| 0029 | cadastro completo de customers | IGUAL | — | 0072 |
| 0031 | produtos completos | AJUSTE | `item_supplier_data` e `dun14_dv_valido` entram. A leitura pública de `item_supplier_data` sai: fica só para a equipe da empresa (4.5). | 0076 |
| 0032 | `foto_url` | IGUAL | — | 0073 |
| 0033 | preço de custo | IGUAL | O backfill `update` não altera nada com o banco vazio. | 0073 |
| 0034 | zeragem de dados | **FORA** | Apaga dados. | — |
| 0035 | régua de cobrança | AJUSTE | Duas policies sem empresa. A carga `from tenants` e o texto "Nuvem de Papel" passam para a 0078, com o nome da empresa. | 0077 / 0078 |
| 0036 | recuperação de carrinho | AJUSTE | Mesma situação da 0035. A FK `cart_recovery_sends.order_id` passa a apontar para `varejo_orders`. | 0077 / 0078 |
| 0037 | reativação, avaliações | AJUSTE | Três policies sem empresa. A carga de `marketing_config` passa para a 0078. A FK `review_requests.order_id` passa a apontar para `varejo_orders`. | 0077 / 0078 |
| 0038 | descrição do catálogo | IGUAL | — | 0073 |
| 0039 | cartas de insight | AJUSTE | Uma policy sem empresa. | 0077 |
| 0040 | venda manual | AJUSTE | Substituída pela 0061. Entra só o que não for função: conferir colunas de `orders`, que vão para `varejo_orders`. | 0075 |
| 0041 | endurecimento SECURITY DEFINER | IGUAL (embutida) | O `revoke` e o `search_path` entram na definição final de cada função. | todas |
| 0042 | mover o pgtap | **FORA** | Nunca mover o schema de uma extensão. | — |
| 0043 | grupo e subgrupo | IGUAL | — | 0073 |
| 0044 | canal web, estoque por local | AJUSTE | Duas policies sem empresa. Os locais `cd`, `deposito` e `loja` passam para a 0078. | 0073 / 0078 |
| 0045 | descrição do produto | IGUAL | — | 0073 |
| 0046 | NCM de referência | IGUAL | Carga global; entra como está. | 0076 |
| 0047 | RLS do NCM | IGUAL | — | 0076 |
| 0048 | fotos, avaliações | AJUSTE | Comentário da D21 em `item_images` (capa + 5, posições 0 a 5). | 0073 |
| 0049 | orçamento sob consulta | AJUSTE | A view `item_stock_cd_public` deixa de usar `…0001` e passa a filtrar o local `cd` de cada empresa. `quote_requests` entra direto na versão da 0050. | 0073 / 0075 |
| 0050 | orçamento lista do cliente | AJUSTE | Versão final de `quote_requests` + `quote_request_items`, sem o `drop table`. `customers.auth_user_id` é único (ver 3.6). | 0072 / 0075 |
| 0051 | grade, variantes | AJUSTE | Entram `grupo_pai` e `cor`, e é acrescentada a coluna `tamanho` (D22). | 0073 |
| 0053 | oferta, destaque | IGUAL | — | 0073 |
| 0054 | cancelar venda | AJUSTE | `sale_cancel` e colunas de cancelamento em `varejo_orders`. | 0075 |
| 0055 | lançamento | IGUAL | — | 0073 |
| 0056 | bucket `produtos` | AJUSTE | Passa a usar `on conflict do nothing`. Ganha policy em `storage.objects`: escrita só em `produtos/<tenant_id>/` pela equipe da empresa. | 0073 |
| 0057 | grupos e setores | AJUSTE | As tabelas entram. A carga de grupos e setores da NDP não entra (4.6). A reclassificação de `catalog_items` da NDP (linhas 91, 126, 145 e 165) **não entra**. | 0073 |
| 0058 | grupos na barra | AJUSTE | A coluna `na_barra` entra. O `update` com os slugs da NDP sai. | 0073 |
| 0059 | corporativo | AJUSTE | Três policies sem empresa. A FK `corporate_alerts.order_id` passa a apontar para `varejo_orders`. `corporate_buyers.auth_user_id` é único (ver 3.6). | 0072 / 0075 |
| 0060 | pedido corporativo | AJUSTE | `…0001` em `corporate_place_order`. `corporate_credit` sobre `varejo_orders`. | 0075 |
| 0061 | documento e cupom | AJUSTE | Versão final de `manual_register_sale`, sem `…0001` e sem o e-mail `balcao@`/`vendamanual-…@nuvemdepapel.com.br`. | 0075 |

Contagem:
- IGUAL: 16, com a 0041 embutida.
- AJUSTE: 40.
- FORA: 3 (0020, 0034 e 0042).
- Total: 59.


## 2. Arquivos novos (0072 em diante) e ordem

A ordem do handoff foi mudada por causa das chaves estrangeiras (FK). As áreas são as mesmas.

| Arquivo | Área | Tabelas principais | Por que nesta posição |
|---|---|---|---|
| `0072_m56_espelho_clientes_usuarios.sql` | clientes e usuários | `varejo_profiles`, `customers`, `campaigns`, `addresses`, `sellers`, `audit_log`, `corporate_accounts`, `corporate_buyers` | As policies de todas as outras tabelas consultam `varejo_profiles`. `varejo_orders` aponta para `customers`, `sellers` e `corporate_accounts`. |
| `0073_m56_espelho_catalogo_estoque.sql` | catálogo e estoque | `catalog_items` (+`tamanho`), `item_*`, `catalog_grupos`, `catalog_setores`, `stock_locations`, `item_stock*`, `stock_movements`, `tenant_branding`, bucket `produtos` | Depende só da 0072. |
| `0074_m56_espelho_financeiro.sql` | financeiro | `caixa_*`, `financial_*`, `account_catalog`, `tenant_accounts`, `cost_centers`, `journal_*`, `expenses`, `bank_*`, `v_dre` | `varejo_orders` aponta para `caixa_sessions`. |
| `0075_m56_espelho_pedidos_checkout.sql` | pedidos `varejo_*` e checkout | `varejo_orders`, `varejo_order_items`, `quote_requests`, `quote_request_items`, `corporate_alerts`, as funções de pedido, PDV e venda, e os gatilhos sobre `varejo_orders` | Precisa de 0072, 0073 e 0074. |
| `0076_m56_espelho_compras_fiscal.sql` | compras e fiscal | `suppliers`, `purchase_*`, `compra_*`, `nfe_*`, `notas_entrada`, `supplier_item_map`, `item_supplier_data`, `tenant_company`, `sefaz_config`, `ncm_referencia` | `nfe_emissoes` aponta para `varejo_orders`. |
| `0077_m56_espelho_logistica_marketing.sql` | logística e marketing | `entregas`, `entrega_eventos`, `freight_tabelas`, `marketplace_*`, `email_*`, `cobranca_*`, `cart_recovery_*`, `marketing_config`, `customer_reactivation`, `review_requests`, `product_reviews`, `club_*`, `insight_cartas`, `publications` | Aponta para `varejo_orders` (entregas) e `varejo_profiles` (clube). *Correção de 15/12: nenhuma tabela da 0077 aponta para `purchase_orders`.* |
| `0078_m56_espelho_preparar_empresa.sql` | função de preparar empresa | `varejo_preparar_empresa(p_tenant uuid)` | Usa tudo o que vem antes. *15/12: também cria o cliente balcão (4.8); os 3 planos do clube entram inativos e com texto neutro.* |

Regras para escrever os arquivos:

1. Cada tabela é criada já no formato final, somando todos os `alter` da NDP, sem histórico de alterações.
2. Cada função entra uma vez só, na versão final, com `security definer`, `set search_path = public, extensions`, `revoke` de `public`/`anon`/`authenticated` e `grant` só para `service_role`. Todas as RPC da NDP já são chamadas pelo cliente `admin` (service_role) em `src/app/**/actions.ts`.
3. Função que hoje usa `…0001` recebe `p_tenant uuid` como primeiro parâmetro. A empresa nunca vem fixa nem é deduzida do usuário.
4. Gatilho só depois das duas tabelas que ele liga.
5. Nenhum `drop table`. Nenhum `alter` em `tenants`, `users`, `erp_*` ou extensão.
6. Cada arquivo de migration vem com os irmãos `supabase/preflight/`, `tests/`, `rollback/` e `verification/`, como manda o CLAUDE.md do projeto.

## 3. Achados que mudam o código

### 3.1 Colisões com o portal
| Nome na NDP | O que existe no portal | Solução |
|---|---|---|
| `tenants` | `public.tenants` (`nome`, `slug`, `vertical`, `dominio`, `ativo`) | Não criar. Todas as FKs `references tenants(id)` da NDP funcionam com a tabela do portal. |
| `orders` | `public.orders` | `varejo_orders` (D25) |
| `order_items` | `public.order_items` | `varejo_order_items` (D25) |
| índice `idx_orders_tenant` | já existe | `idx_varejo_orders_tenant` |
| índice `idx_order_items_order` | já existe | `idx_varejo_order_items_order` |
| índices `orders_pedido_numero_key` e `orders_venda_numero_key` | não existem | Renomear assim mesmo para `varejo_orders_*_key`, para não confundir. |
| bucket `produtos` | não existe (o portal tem `knowledge-base` e `fiscal-deliveries`) | `on conflict do nothing` |
| `profiles` | **existe** no TESTE (`public.profiles`, 6 colunas; consulta de 15/12) | `varejo_profiles`; a `profiles` existente não é tocada |

As demais funções, views, tipos e sequências da NDP não colidem com nada que as migrations do portal criam.

### 3.2 Empresa fixa `00000000-0000-0000-0000-000000000001`
| Onde | Destino |
|---|---|
| Funções `pdv_open_cash`, `pdv_close_cash`, `financial_settle`, `pdv_cash_supply`, `pdv_register_sale`, `purchase_receive`, `manual_register_sale` e `corporate_place_order` | Recebem `p_tenant` como parâmetro. |
| View `item_stock_cd_public` (0049, `grant` para `anon`) | Usa o local `cd` de cada empresa (`stock_locations.tenant_id = catalog_items.tenant_id`). |
| Seed de `tenants` (0001) | Sai. |
| Planos do clube (0012) e locais de estoque (0044) | Passam para a 0078. Grupos e setores (0057) não entram (4.6). |
| Reclassificação dos produtos da NDP (0057) | Sai. |
| Comentário (0004) | Sai. |

### 3.3 Marca da NDP no código
1. `balcao@nuvemdepapel.com.br` (cliente balcão), em `pdv_register_sale` e `manual_register_sale`. O espelho procura o cliente balcão pelo `tenant_id` e por um marcador (ex.: `customers.balcao = true`), sem e-mail fixo.
2. `vendamanual-…@nuvemdepapel.com.br`, em `manual_register_sale`. Tratar da mesma forma.
3. Textos "Nuvem de Papel" nas réguas 0035 e 0036. Passam a usar `tenants.nome`, dentro da 0078.

### 3.4 Policies de equipe sem filtro de empresa (27)
Todas consultam `profiles p where p.id = auth.uid() and p.role in (...)`, mas não comparam `p.tenant_id = <tabela>.tenant_id`. Assim, um gerente de uma empresa lê os dados de outra. No espelho, **todas ganham a comparação**:

| NDP | Tabelas |
|---|---|
| 0007 | `item_stock`, `stock_movements` |
| 0008 | `caixa_sessions`, `caixa_movements`, `financial_titles`, `financial_installments`, `financial_settlements` |
| 0009 | `suppliers`, `purchase_orders`, `purchase_order_items`, `purchase_receipts`, `purchase_receipt_items`; o ramo de equipe de `item_prices_public_read` |
| 0027 | `bank_extratos`, `bank_linhas` |
| 0035 | `cobranca_reguas`, `cobranca_envios` |
| 0036 | `cart_recovery_rules`, `cart_recovery_sends` |
| 0037 | `marketing_config`, `customer_reactivation`, `review_requests` |
| 0039 | `insight_cartas` |
| 0044 | `stock_locations`, `item_stock_by_location` |
| 0059 | `corporate_accounts`, `corporate_buyers`, `corporate_alerts` |

Tabela filha sem `tenant_id` (ex.: `item_stock_by_location`) compara a empresa pelo pai: `catalog_items.tenant_id = p.tenant_id`.

As demais policies de equipe já comparam `p.tenant_id`: 0005, 0010, 0011, 0012, 0013, 0016, 0017 e 0024.

### 3.5 Tabelas sem `tenant_id`
| Tipo | Tabelas | Como o teste trata |
|---|---|---|
| Globais | `account_catalog`, `marketplace_channels`, `ncm_referencia` | Lista fixa de globais permitidas. |
| Filhas do item | `item_commercial_data`, `item_prices`, `item_stock_public`, `item_stock_by_location` | Lista de "derivadas do item", com a empresa conferida pelo `catalog_items`. |

As outras 73 tabelas (72 da NDP + `item_fiscal_data`, que ganha `tenant_id` pela 4.2) têm `tenant_id`. O teste pgTAP falha se aparecer uma tabela fora dessas três listas.

### 3.6 Unicidades que valem para todas as empresas
| Restrição | Problema | Proposta |
|---|---|---|
| `item_fiscal_data_gtin_key` (GTIN, 0013) | Duas lojas que vendem o mesmo EAN colidem | A unicidade passa a ser o GTIN dentro da empresa. Como a tabela é filha do item, ela ganha um `tenant_id` preenchido por gatilho a partir do `catalog_items`, com índice único `(tenant_id, gtin)`. Decisão 4.2. |
| `customers.auth_user_id unique` (0050) | Um login de cliente vale para uma só loja | **Decidido (4.3):** único em `(tenant_id, auth_user_id)` |
| `corporate_buyers.auth_user_id unique` (0059) | Mesma situação, no corporativo | **Decidido (4.3):** único em `(tenant_id, auth_user_id)` |
| `profiles.id` = `auth.users.id` | A pessoa da equipe fica presa a uma empresa | **Decidido (4.3):** `varejo_profiles` com `id` próprio, `user_id` → `auth.users` e unicidade em `(tenant_id, user_id)`. As regras de acesso usam `p.user_id = auth.uid() and p.tenant_id = <tabela>.tenant_id`. |

### 3.7 Sequências globais
`seq_pedido_numero`, `seq_venda_numero` (0015), `seq_numero_compra` e `seq_entrada_direta` (0019) são uma só para todas as empresas. **Decidido (4.4):** as quatro sequências não entram. Entra a tabela `varejo_numeracao (tenant_id, tipo, ultimo)` e a função `varejo_proximo_numero(p_tenant, p_tipo)`, que faz `update ... returning` com trava de linha. Cada loja numera 1, 2, 3, sem buracos de uma empresa para outra.

### 3.8 Funções e gatilhos que tocam `orders`
Reescritos sobre `varejo_orders` e `varejo_order_items`, todos na 0075.

**Ajuste de 15/12/2026, ao escrever a 0074:** a contabilidade foi dividida pela tabela que cada função lê, para que cada migration possa ser testada sozinha:
- **0074:** `post_settlement_accounting`, `post_expense_accounting`, `trg_post_settlement_accounting`, `trg_post_expense_accounting` e `trg_journal_line_leaf` (só usam tabelas da própria 0074);
- **0075:** `post_order_accounting` e `trg_post_order_accounting` (leem `varejo_orders`);
- **0076:** `post_purchase_receipt_accounting` e `trg_post_receipt_accounting` (leem as entradas de compra).

O texto antigo dizia "as de contabilidade ficam na 0074". Mudou porque, na 0074, as de pedido e de compra não teriam como ser testadas.

| Grupo | Itens |
|---|---|
| Estoque | `register_stock_movement`, `reserve_order_stock`, `settle_order_stock`, `release_order_stock`, `enforce_orders_transition` e o gatilho `trg_orders_transition` |
| PDV e caixa | `pdv_open_cash`, `pdv_close_cash`, `pdv_cash_supply`, `pdv_register_sale` |
| Vendas | `vendas_convert_to_sale`, `vendas_import_loja`, `manual_register_sale`, `sale_cancel` |
| Corporativo | `corporate_credit`, `corporate_place_order` |
| Título web | `orders_titulo_web`, `garantir_titulo_web` e o gatilho `trg_orders_titulo_web` |
| Contabilidade | `post_order_accounting`, `post_purchase_receipt_accounting`, `post_settlement_accounting`, `post_expense_accounting`; os gatilhos de restrição `trg_post_*_accounting` e `trg_journal_line_leaf` |

FKs que passam a apontar para `varejo_orders`:
- `varejo_order_items`;
- `nfe_emissoes`;
- `entregas`;
- `marketplace_orders`;
- `cart_recovery_sends`;
- `review_requests`;
- `corporate_alerts`.

### 3.9 Cargas que hoje rodam para todas as empresas
Todas passam para `varejo_preparar_empresa(p_tenant)`, que pode rodar de novo sem duplicar nada (`on conflict do nothing`):

1. `seed_chart_of_accounts` e `seed_cost_centers` (0021).
2. `cobranca_reguas` (0035) e `cart_recovery_rules` (0036), com o nome da empresa.
3. `marketing_config` (0037).
4. `stock_locations` `cd`/`deposito`/`loja` (0044) e `club_plans` (0012).
5. `catalog_grupos` e `catalog_setores`: **não** entram na função (4.6). Grupos e setores são cadastrados pela tela na G4.

## 4. Decisões abertas para o Joaquim

| # | Pergunta | Recomendação | Se não decidir |
|---|---|---|---|
| 4.1 | Já existe `public.profiles` no TESTE (sobra do modelo antigo, citada na 0045 do portal)? | Se existir, a equipe do varejo vai para `varejo_profiles`. Se não existir, fica `profiles`, como no plano v0.3. | **Resolvida em 15/12** pela consulta `20261215-1301-g1-conferir-teste-antes-do-espelho.sql`: `profiles` existe, então usar `varejo_profiles`. Nenhuma outra tabela do espelho existe, e os buckets `produtos` e `email-attachments` também não. |
| 4.2 | GTIN único por empresa? | **DECIDIDA 15/12 (ok individualizar):** `item_fiscal_data` ganha `tenant_id`, preenchido por gatilho a partir do `catalog_items`, e índice único `(tenant_id, gtin)`. | — |
| 4.3 | Um login vale para uma loja só? | **DECIDIDA 15/12:** não. A mesma pessoa pode ser equipe, cliente ou comprador corporativo em várias lojas, com dados separados (ver 3.6). | — |
| 4.4 | Numeração compartilhada entre empresas? | **DECIDIDA 15/12:** não. A numeração é por empresa, em `varejo_numeracao` (ver 3.7). | — |
| 4.5 | Leitura pública do catálogo? | **DECIDIDA 15/12:** continua pública só a parte que aparece na vitrine (`catalog_items` ativo, preço de varejo, fotos, avaliações, grupos, setores, planos do clube e estoque público). **`item_supplier_data` deixa de ser pública** e fica só para a equipe da empresa, porque tem fornecedor, código do produto no fornecedor e fabricante. Se o frete precisar das medidas da embalagem, entra uma view só com essas colunas (G2). O filtro por domínio fica na vitrine, porque a chave `anon` é a mesma para todas as lojas. | — |
| 4.6 | Grupos e setores iniciais da Mania de Modas? | **DECIDIDA 15/12:** nenhum. Serão cadastrados na G4. `varejo_preparar_empresa` não cria grupos. | — |
| 4.7 | Apagar uma empresa apaga os dados dela? | **DECIDIDA 15/12 (Joaquim aprovou a proposta):** toda tabela do espelho tem `tenant_id references tenants(id) on delete restrict`. A NDP usa `on delete cascade` em parte das tabelas e nenhuma FK em outras (customers, campaigns, profiles, audit_log, addresses). Com `restrict`, o banco recusa apagar uma empresa que ainda tem dados. | Trocar para `cascade` é mudar uma palavra por tabela antes do passo 5. |
| 4.8 | Como achar o cliente "consumidor balcão"? | **DECIDIDA 15/12 (Joaquim aprovou a proposta):** coluna `customers.balcao boolean` e índice único parcial (um balcão por empresa). Substitui o e-mail fixo `balcao@nuvemdepapel.com.br` (3.3). | Sem ela, as funções de PDV voltam a depender de e-mail fixo. |
| 4.9 | Endereço do comprador amarrado à loja? | **DECIDIDA 15/12 (Joaquim aprovou; vale na G2):** as 4 policies de `addresses` continuam como na NDP (só `user_id = auth.uid()`). Quem grava é o próprio comprador, então ele poderia gravar um `tenant_id` de outra loja no próprio endereço. Não vaza dado de ninguém. Proposta: a G2 grava endereço só pelo servidor, que define o `tenant_id` pelo domínio. | Fica como na NDP. |

## 5. Próximos itens do handoff
1. Migrations 0072 a 0078, na ordem da seção 2.
2. Testes pgTAP em `supabase\tests\`, no padrão do `0016_erp_foundation.test.sql`: isolamento entre duas empresas para cada tabela da seção 3.4, as listas da seção 3.5 e nenhum `…0001` no código.
3. Rodar do zero num banco local, se houver Docker e Supabase CLI.
4. Arquivo `supabase\sql-manual\AAAAMMDD-HHMM-g1-espelho-ndp.sql`, que o Joaquim roda no TESTE.
5. Arquivo `varejo_preparar_empresa('7f2f05c7-94a0-42dc-bcfc-7b3105c391e3')`, que o Joaquim roda no TESTE.

## Fontes
- `F:\connectioncyber-technology-hub\00 Central de Controle e Governança\00.07 Roadmap Tecnológico\HANDOFF-G1-ESPELHO-MANIA-DE-MODAS.md`
- `F:\connectioncyber-technology-hub\00 Central de Controle e Governança\00.07 Roadmap Tecnológico\PLANO-PILOTO-MANIA-DE-MODAS-v0.3-ESPELHO.md`
- `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging\supabase\migrations\*.sql` (59 arquivos, lidos sem alterar nada)
- `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging\src\app\**\actions.ts` (chamadas RPC pelo cliente `admin`)
- `supabase\migrations\0001` a `0071` deste repositório (para conferir colisões)
