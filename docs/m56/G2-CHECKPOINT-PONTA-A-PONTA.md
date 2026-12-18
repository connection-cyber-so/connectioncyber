# Checkpoint — M56 G2 ponta a ponta (vitrine e painel no espelho)

Aprovado pelo Joaquim em 16/12/2026 ("ok ponta a ponta"). Início: 20261216-1405. Ramo: `feat/m56-piloto-mania-de-modas`, base `d02a851`.

## Escopo aprovado (passos AUTO 1 a 4)
1. Levantamento sem escrita: 72 textos da NDP, uso de `orders`, liberação de acesso atual (`storefront_has_permission`, migration 0061), telas que faltam.
2. Acesso da vitrine pelo `varejo_profiles` (`varejo_tem_papel`), `orders` → `varejo_orders`, com testes.
3. Marca, rodapé e CNPJ vindos da empresa (72 textos) e telas da NDP que faltam: corporativo, orçamento, grupos e setores, estoque por local.
4. Build, testes, localhost com 2 empresas, relatório `RELATORIO-M56-G2-...` e STATUS-MESTRE (md e html).

## Paro no passo 5 (JOAQUIM)
- SQL `supabase\sql-manual\20261215-2315-g1-papel-admin-mania-de-modas.sql` no TESTE, login do `admin@maniademoda.com.br` e "commit local".

## Fora do escopo (parar e chamar o Joaquim)
- Qualquer escrita em banco remoto (TESTE ou PRODUÇÃO), push, deploy, credencial.
- Migration nova (se for preciso, paro e mostro antes).
- Grade de tamanho e fotos (G3), checkout/Mercado Pago (G5).

## Regras de parada
- Teste que falhar 3 vezes; resultado diferente do aprovado; algo fora do escopo.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 1 | concluído; Joaquim escolheu o caminho A (recopiar a NDP atual) em 16/12 | docs/m56/G2-LEVANTAMENTO.md |
| 2 | concluído: envoltório `lib/escopo-empresa.ts`, acesso pelo `varejo_profiles`, `profiles`/`orders` → `varejo_*` | `tests/escopo-empresa.test.mjs` 10 de 10; tsc exit 0 |
| 3 | concluído: marca da empresa (`getMarca()`), dados da NDP fora do código; telas novas vieram com o caminho A | grep da marca NDP limpo (fica só `sefaz` verProc); backup `20261216-1419-m56-g2-antes-marca` |
| 4 | concluído: lint, build, localhost 3005/3006, relatório e STATUS-MESTRE | `RELATORIO-M56-G2-VITRINE-ESPELHO.md`; backup `20261216-1432-m56-g2-status` |
| 5 | SQL 2315 e 20261216-1431 rodados no TESTE (criado agora, master, ativo); login das 2 contas no `/crm` da Mania ok; commits `ed581e5`, `5f873bf`, `926bf02` e `4e1065b`; push de 17/12 | prints do Joaquim, 16/12 a 18/12 |

G2 fechada em 18/12/2026 (`GATE_CONCLUIDO`). Backup antes do fechamento: `H:\backup\connectioncyber\20261218-1624-m56-g2-fechamento`.
