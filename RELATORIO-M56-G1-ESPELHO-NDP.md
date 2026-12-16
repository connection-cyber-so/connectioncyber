# RELATORIO M56-G1: espelho da Nuvem de Papel no banco (Mania de Modas)

Data: 15/12/2026
Ramo: `feat/m56-piloto-mania-de-modas` (base `e694098`)
Ambiente: TESTE, banco `ozvylnaipubrmaadikvk`. A produção (`qfggetvashdxyuvlhihq`) não foi tocada.
Handoff: `F:\connectioncyber-technology-hub\00 Central de Controle e Governança\00.07 Roadmap Tecnológico\HANDOFF-G1-ESPELHO-MANIA-DE-MODAS.md`
Estado: **GATE_CONCLUIDO** (4 de 4 critérios).

## 1. Escopo

O G1 trouxe para o banco do portal a estrutura de varejo da Nuvem de Papel (NDP), em tabelas próprias com `tenant_id` e RLS por empresa.

Decisões usadas (plano v0.3, 15/12/2026):
- D15: as tabelas `erp_*` não são tocadas.
- D21: capa e mais 5 fotos, só como comentário de tabela.
- D22: coluna `tamanho`.
- D25: `varejo_orders` e `varejo_order_items`.

Ficaram de fora:
- o código dos apps (G2);
- a produção;
- a NDP original, que só foi lida;
- os dados fictícios (G4) e os reais (G8).

## 2. Entregas

| Item | Arquivo | SHA-256 |
|---|---|---|
| Mapa de origem | `docs/m56/G1-MAPA-ESPELHO.md` | `d2efe681…cac62c` |
| 0072 clientes e usuários | `supabase/migrations/0072_m56_espelho_clientes_usuarios.sql` | `94159348…8f2670` |
| 0073 catálogo e estoque | `supabase/migrations/0073_m56_espelho_catalogo_estoque.sql` | `edc4f76c…8b37f6` |
| 0074 financeiro | `supabase/migrations/0074_m56_espelho_financeiro.sql` | `7f96f060…320e4d` |
| 0075 pedidos e checkout | `supabase/migrations/0075_m56_espelho_pedidos_checkout.sql` | `dcf2063b…3f7ca4` |
| 0076 compras e fiscal | `supabase/migrations/0076_m56_espelho_compras_fiscal.sql` | `2c608a59…349175` |
| 0077 logística e marketing | `supabase/migrations/0077_m56_espelho_logistica_marketing.sql` | `819e6ec2…a50e0e` |
| 0078 preparar empresa | `supabase/migrations/0078_m56_espelho_preparar_empresa.sql` | `b82fff51…a56cf9` |
| Teste pgTAP | `supabase/tests/0078_m56_espelho_ndp.test.sql` | `1337c92a…f9bf22` |
| Arquivo único do TESTE | `supabase/sql-manual/20261215-2157-g1-espelho-ndp.sql` | `e1737696…726627` |
| Preparar a Mania | `supabase/sql-manual/20261215-2206-g1-preparar-mania-de-modas.sql` | `12d896e6…910e32` |
| Papel do admin (espelho) | `supabase/sql-manual/20261215-2315-g1-papel-admin-mania-de-modas.sql` | `ca6e5e60…02d4bd` |
| Conferir acesso das contas | `supabase/sql-manual/20261215-2325-g1-conferir-acesso-usuarios-mania.sql` | `c26b976b…e4389d` |

Os SHA-256 completos das migrations estão na seção 6.

Cada migration tem o seu preflight (`supabase/preflight/`), rollback (`supabase/rollback/`) e verificação (`supabase/verification/m56_00NN_post_apply.sql`).

## 3. Critérios do gate

| Critério | Resultado | Evidência |
|---|---|---|
| 1. Mapa completo | OK | `docs/m56/G1-MAPA-ESPELHO.md` |
| 2. pgTAP aprovado no banco local | OK | 21 de 21, depois de recriar o banco local do zero (0001 a 0078, 338 tabelas em `public`) |
| 3. SQL rodado no TESTE | OK | O Joaquim rodou em 15/12/2026: 7 de 7 migrations com 0 falhas (15, 27, 29, 23, 35, 41 e 9 checagens) |
| 4. Vitrine sem "tabela não encontrada" | OK | Conferida em `localhost:3005` em 15/12/2026. 7 páginas públicas responderam 200 sem erro de tabela; 5 páginas internas mandam para `/login` |

## 4. Testes feitos no banco local

1. Backup antes do reset: `H:\backup\connectioncyber\20261215-2137-g1-db-local-antes-do-reset\`.
2. Banco recriado de 0001 a 0078; pgTAP 21 de 21.
3. Rollbacks de 0078 a 0072 levaram o banco ao estado 0071 (258 tabelas), duas vezes seguidas.
4. O arquivo único aplicado sobre o estado 0071 deu 179 checagens e 0 falhas.
5. O arquivo único rodado uma 2ª vez parou no preflight, como deve ser. O schema não mudou (mesmo hash antes e depois).
6. `varejo_preparar_empresa`:
   - na 1ª execução criou 60 contas, 4 centros de custo, 3 planos, 3 locais de estoque, 5 réguas de cobrança, 3 regras de carrinho, 1 cliente balcão e 1 marketing;
   - na 2ª execução não criou nada.

## 5. Resultado no TESTE (rodado pelo Joaquim)

- Mania de Modas, `7f2f05c7-94a0-42dc-bcfc-7b3105c391e3`, slug `maniademodas`. O preparo criou 60 / 1 / 3 / 4 / 1 / 3 / 5 / 3, como no teste local.
- Usuário de teste `admin@maniademoda.com.br` criado pelo Joaquim no painel em 15/12/2026 23:14 (`9f8d4fe1-f2f7-4218-acf7-adce62aff38f`).

## 6. Correções durante o gate

O rollback 0072 falhou 3 vezes; a regra das 3 falhas foi aplicada e o Joaquim aprovou a correção.
- 1ª falha: a policy de `corporate_accounts` dependia de `corporate_buyers`. A policy passou a sair antes.
- 2ª falha: as policies de `varejo_profiles` usavam `varejo_tem_papel`. A tabela passou a sair antes da função.
- 3ª falha: na 2ª execução, a tabela já não existia. A remoção da policy passou a ficar dentro de um bloco `do` com `to_regclass`.

O rollback 0072 corrigido tem o SHA-256 `e46c5b6f1c27dd78fd1d5301cd9a5a9b72f6c84aaa158eac9ade470f26527568`.

SHA-256 completos das migrations:
- 0072 `941593488ddc9b89760fada79308f039213458e247ba4c007df1ec0b128f2670`
- 0073 `edc4f76c68ac75f59ae2d4d991970fbd639bbfae407edf7c74aade63688b37f6`
- 0074 `7f96f060028fae6356c6c1583262b670f91adfe409afa6e6689d3abbb8320e4d`
- 0075 `dcf2063ba23923027b3d13d52ea96852225f7a2535aaa8bcca748ce2993f7ca4`
- 0076 `2c608a59d315704648117daa9f06343bb567d5d2a9f0815524d670a190349175`
- 0077 `819e6ec235d9ca4c9400d9c625b501d03743f6f64405e37af1f72e83d6a50e0e`
- 0078 `b82fff51c738cb85e0dfd9a07d4abe092bc17764108018f3816a5c74daa56cf9`

## 7. Achados abertos (para as próximas fases)

1. **O acesso da vitrine de hoje não usa o espelho.** `apps/storefront/src/middleware.ts` libera os módulos pela função `storefront_has_permission` (0061), que confere `erp_tenant_memberships` e `erp_roles`, e não `varejo_profiles`. A troca entra na G2.
2. **Marca da NDP na vitrine.** O rodapé mostra o CNPJ, o e-mail, o telefone e os endereços da Nuvem de Papel. A troca entra na G2.
3. **Slug do TESTE.** `maniademodas` (com S) contra a D19 (`maniademoda`). Decidir antes da G7.
4. **Finalização do pedido** (`orders` → `varejo_orders`) fica na G2, como o handoff prevê.

## 8. Limpeza

- Container `ndp-ref-g1` (Postgres de referência da NDP, criado pelo agente) parado e removido em 15/12/2026, sem volume anônimo.
- A pasta de migrations da NDP, que estava montada só para leitura, continua com 59 arquivos.
- Nenhum outro container ou processo foi tocado.
