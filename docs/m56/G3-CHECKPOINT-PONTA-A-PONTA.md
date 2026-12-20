# G3 (catálogo com grade) — checkpoint ponta a ponta

Gravado em 19/12/2026 08:13. Autorização do Joaquim (chat, 19/12): "ok ponta a ponta para eu fazer o levantamento e o escopo, e paro para você aprovar. (já está aprovado no projeto original NDP)".

## Escopo aprovado para execução automática
- Passo 1 (AUTO): levantamento da grade e do catálogo — o que já existe no espelho, o que falta, o que está velho no plano. Arquivo `docs/m56/G3-LEVANTAMENTO.md`.
- Passo 2 (AUTO): escopo, risco e critérios de aceite da G3 em `RELATORIO-M56-G3-CATALOGO-GRADE.md`.
- Parada: passo 3 (JOAQUIM) aprova o escopo.

## Leitura da frase "já está aprovado no projeto original NDP"
- O que a G3 copiar da NDP sem mudança (regra e tela) conta como já aprovado: a NDP é a referência (D14, regra de 18/12).
- O que for diferente da NDP (camada multiempresa, fotos por empresa, plano antigo `erp_*`) fica marcado como decisão no relatório.

## Escopo ampliado (19/12, depois do "aprovado 1A 2A")
- Passos 4 a 6 (AUTO) conforme `RELATORIO-M56-G3-CATALOGO-GRADE.md` §1 e §3, só código local e banco local no Docker.
- Parada: passo 7 (JOAQUIM).

## Fora do escopo
- Código, migration, SQL no banco, cadastro de produto no TESTE, commit, push, deploy, credencial, escrita na NDP.

## Regras de parada
- Algo fora do escopo; resultado diferente do aprovado; teste que falhar 3 vezes.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 0 backup | feito (19/12) | `H:\backup\connectioncyber\20261219-0813-m56-g3-inicio` (bundle `2665e72c…2466`, `SHA256SUMS.txt`) |
| 1 levantamento | feito (19/12) | `docs/m56/G3-LEVANTAMENTO.md`: 8 faltas (F1 a F8), 5 achados (A1 a A5); G3 do STATUS-MESTRE velha (erp_*), vale o plano v0.3 |
| 2 escopo | feito (19/12) | `RELATORIO-M56-G3-CATALOGO-GRADE.md`: E1 a E7, 5 riscos, 7 critérios, 2 escolhas para o Joaquim; sem SQL no TESTE |
| 3 JOAQUIM | feito (19/12) | "aprovado 1A 2A": lista de tamanhos em `branding_tokens` (sem migration); 2 seletores Cor e Tamanho |
| 4 código E1 a E6 | feito (19/12) | tsc limpo; npm test 30/30; lint só avisos de <img> antigos |
| 5 e2e E7 (Docker, 2 empresas) + tsc, lint, build | feito (19/12) | `apps/storefront/e2e/grade-local.mjs` 29/29 PASS (rodada LZ66L), depois de reiniciar o Supabase local: Storage `v1.73.1` -> `v1.77.5` (o antigo dava `42P10` em todo upload; backup antes em `H:\backup\connectioncyber\local-docker-20261219-1301\pg_dumpall.sql`, SHA-256 `4da6cfe3...4c18`). tsc limpo; npm test 30/30; lint 0 erros (4 avisos de `<img>`); build OK (51 páginas). |
| 6 localhost + STATUS-MESTRE + relatório | feito (19/12) | telas conferidas pelo e2e na loja local (3006, banco Docker); relatório G3 §5 a §7; STATUS-MESTRE md e html (bloco M56 regerado do md, diff só com as 4 mudanças); A5 corrigido; SYNC-03 sem "falta commit e push"; arquivos divergentes no `NDP-BASE.md` |
| 7 JOAQUIM | aguardando | telas; "commit local"; "push" |
