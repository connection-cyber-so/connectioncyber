# Checkpoint — Opção 1: registrar o que diverge da NDP no banco

Aprovado pelo Joaquim em 19/12/2026 ("1. Opção 1 ok"), depois do commit `0e7e89f` (G3).

## Escopo aprovado (AUTO, só TESTE, sem banco remoto)
1. `docs/m56/NDP-BASE.md`: nova seção "Banco que diverge da NDP de propósito" (coluna `catalog_items.tamanho`, check `item_images.position` 0 a 5, lista `tenant_branding.branding_tokens.grade.tamanhos`).
2. `scripts/m56-ndp-diff.mjs`: avisar quando uma migration nova da NDP mexer numa tabela vigiada, ou quando um commit novo da NDP mexer num arquivo que diverge de propósito.
3. Testes do script (`node --test scripts/m56-ndp-diff.test.mjs`) e uma rodada real, só leitura, contra o `origin/staging` da NDP.

Fora do escopo: commit, push, SQL em banco, qualquer escrita na pasta da NDP.

## Backup
`H:\backup\connectioncyber\20261219-2354-m56-opcao1-divergencia\` (NDP-BASE.md, m56-ndp-diff.mjs, m56-ndp-diff.test.mjs, com `SHA256.txt`).

## Passos
| Passo | Situação | Evidência |
|---|---|---|
| 1. Seção no NDP-BASE.md | FEITO | Seção "Banco que diverge da NDP de propósito" com 3 itens e 3 linhas `vigiar_tabela:`; passo 4 do resumo de sincronização cita o aviso |
| 2. Avisos no script | FEITO | `lerVigiados`, `migrationsQueTocam`, `arquivosQueTocam`; seção "Avisos" no relatório; "ATENÇÃO" no aviso do hook; `NDP_BASE` para teste |
| 3. Testes e rodada real | FEITO | `node --test scripts/m56-ndp-diff.test.mjs`: 7/7. Marco atual (`f63ad15`/`0064`): 0 avisos, hook calado. Marco antigo simulado (`bda65d3`/`0061`, cópia no scratchpad): 2 migrations (`0062`, `0063` citam `catalog_items`) e 5 arquivos (`cadastro/actions.ts`, `produtos/[sku]/page.tsx`, `CadastrosTelaUnica.tsx`, `ProductActions.tsx`, `products.ts`); `0064` sem aviso, como esperado |

Situação: concluído em 20/12/2026 00:00. Sem commit: falta o Joaquim dizer "commit local" (junto, ou depois, do "push" da G3).
