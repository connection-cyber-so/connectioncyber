# Marco da Nuvem de Papel (NDP) no espelho da M56

A NDP continua em produção e é a referência do espelho (decisão do Joaquim, 18/12/2026). Este arquivo diz até onde ela já foi trazida para cá. O hook de início de sessão (`node scripts/m56-ndp-diff.mjs --hook`, em `.claude/settings.json`) lê as duas linhas `ndp_codigo` e `ndp_migration` e avisa, ao abrir a sessão, quando o `origin/staging` da NDP passou deste ponto.

| Item | Valor |
|---|---|
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging` |
| GitHub da origem | https://github.com/nuvem-de-papel/nuvem-de-papel |

<!-- linhas lidas pelo hook; mudar só ao fechar uma sincronização -->
ndp_codigo: cf17b1f
ndp_migration: 0064

## Histórico
| Data | Sincronização | De → até | Relatório |
|---|---|---|---|
| 15 a 16/12/2026 | G1 e G2 (cópia inicial) | migrations até `0061` (`ddd84a1`); código `bda65d3` | `RELATORIO-M56-G1-ESPELHO-NDP.md`, `RELATORIO-M56-G2-VITRINE-ESPELHO.md` |
| 18 e 19/12/2026 | SYNC-NDP-01 (concluída; `0079` no TESTE, 9/9 ok; M1 vai na SYNC-NDP-02) | `bda65d3` → `0a80f07`; `0062` e `0063` | `RELATORIO-M56-SYNC-NDP-01.md` |
| 19/12/2026 | SYNC-NDP-02 (`0080` no TESTE, 12/12 ok; M1 fechado; commit `918232b` com push em 19/12; variáveis da Vercel adiadas até o projeto `connectioncyber-vitrine`) | `0a80f07` → `2a7514f`; `0064` | `RELATORIO-M56-SYNC-NDP-02.md` |
| 19/12/2026 | SYNC-NDP-03 (sem migration; "esqueci a senha" opção 1 e `/conta/criar`; validada no localhost; commit `49efb0a` com push em 19/12) | `2a7514f` → `f63ad15`; `0064` | `RELATORIO-M56-SYNC-NDP-03.md` |
| 22/12/2026 | SYNC-NDP-04 (sem migration; vazamento V1 da vitrine corrigido antes; `/conta/criar` com vidro, IE no corporativo, feed do Meta adaptado; validada no localhost, 35/35 no e2e) | `f63ad15` → `cf17b1f`; `0064` | `RELATORIO-M56-SYNC-NDP-04.md` |

## Arquivos que divergem da NDP de propósito
Na próxima sincronização, um diff da NDP nestes arquivos não entra direto: tem de ser juntado à mão, mantendo o que é só da M56.

| Arquivo (`apps/storefront/src/`) | Desde | Por quê |
|---|---|---|
| `components/produtos/SeletorGrade.tsx` (só existe aqui) | G3, 19/12/2026 | Seletores Cor e Tamanho (D22) |
| `app/produtos/[sku]/page.tsx` | G3 | Usa o `SeletorGrade` quando a grade tem tamanho; o seletor da NDP fica para grade sem tamanho |
| `lib/products.ts` | G3 | Campo `tamanho`; grade buscada com 2 consultas `.eq` (achado A3); galeria com fotos 1 a 5. Desde a SYNC-NDP-04: filtro `catalog_items.tenant_id` na lista da vitrine (vazamento V1; nunca tirar) |
| `app/api/produtos/feed-meta/route.ts`, `lib/feed-meta.ts` (só existe aqui) | SYNC-NDP-04, 22/12/2026 | Feed do Meta com a marca da empresa, título com cor e tamanho e colunas `color` e `size`; as regras ficam em `lib/feed-meta.ts` |
| `components/produtos/GaleriaProduto.tsx` | G3 | Mostra 6 fotos (capa + 5, D21) |
| `components/produtos/ProductActions.tsx`, `app/checkout/actions.ts` | G3 | Nome "Produto (Azul · M)" no carrinho e no pedido |
| `app/configuracoes/cadastro/actions.ts`, `components/conta/CadastrosTelaUnica.tsx` | G3 | Tamanho, lista de tamanhos da loja e envio de fotos no painel |
| `lib/grade.ts`, `lib/grade-empresa.ts`, `lib/foto-produto.ts` (só existem aqui) | G3 | Regras da grade com tamanho e das fotos |

## Banco que diverge da NDP de propósito
A ConnectionCyber está à frente da NDP nestes pontos. Toda empresa nova nasce com eles. Uma migration nova da NDP que mexa nestas tabelas não entra direto: a nossa versão tem de manter o que está aqui. Decisão do Joaquim, 19/12/2026 (opção 1): seguir à frente e registrar; levar à NDP só numa fase própria dela.

| Tabela / campo | Só aqui desde | Na NDP | Por quê |
|---|---|---|---|
| `catalog_items.tamanho` (texto, 1 a 20 letras, check `catalog_items_tamanho_check`) | `0073` (G1, 15/12/2026) | não existe | D22: grade cor × tamanho. Vazio = sem tamanho; papelaria funciona igual |
| `item_images.position` com check 0 a 5 (`item_images_position_check`) | `0073` | sem limite | D21: capa + 5 fotos |
| `tenant_branding.branding_tokens.grade.tamanhos` (lista no jsonb, sem tabela nova) | G3, 19/12/2026, sem migration | não existe | Lista de tamanhos de cada empresa (padrão P, M, G, GG, XG) |

<!-- linhas lidas por scripts/m56-ndp-diff.mjs: migration nova da NDP que citar estas tabelas gera aviso -->
vigiar_tabela: catalog_items
vigiar_tabela: item_images
vigiar_tabela: tenant_branding

## Como sincronizar (resumo)
1. `node scripts/m56-ndp-diff.mjs` (só leitura): lista commits, migrations e arquivos novos da NDP desde o marco.
2. Gravar `RELATORIO-M56-SYNC-NDP-NN.md`, com cada commit classificado em IGUAL, AJUSTE ou FORA.
3. Código: aplicar o diff de `src/` da NDP em `apps/storefront/src`, com a empresa (`getCurrentTenantId()`) no lugar de `NUVEM_DE_PAPEL_TENANT_ID` e a marca (`getMarca()`) no lugar dos textos da NDP.
4. Banco: cada migration nova da NDP vira uma migration nossa (`00NN_m56_sync_...`) com preflight, teste, rollback e verificação; a empresa fixa `…0001` vira `tenant_id`. Se o script avisar "mexe em tabela vigiada", conferir a seção "Banco que diverge" acima e manter o que é só nosso. O Joaquim roda no TESTE.
5. Só depois de testar: atualizar as linhas `ndp_codigo` e `ndp_migration` acima.
