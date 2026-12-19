# RELATÓRIO M56 · SYNC-NDP-03: Nuvem de Papel → espelho da Mania de Moda

| Campo | Valor |
|---|---|
| Situação | `GATE_CONCLUIDO` no código (19/12/2026): validado no localhost; marco avançado para `f63ad15` / `0064`; falta (Joaquim) "commit local" e "push" |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`), só leitura nesta sync (sem migration). Produção (`qfggetvashdxyuvlhihq`) fora do escopo |
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, `origin/staging` |
| Marco anterior | código `2a7514f` (19/12), migrations até `0064` |
| Alvo | `f63ad15` (19/12, merge do PR #160), migrations até `0064` (nenhuma nova). Na NDP já está em produção (`main` `299dd60`, PR #161) |
| Escopo aprovado | `docs/m56/SYNC-NDP-03-CHECKPOINT-PONTA-A-PONTA.md` (19/12/2026, "SYNC-NDP-03 liberada") |
| Base | `918232b` (SYNC-NDP-02 com commit e push), ramo `feat/m56-piloto-mania-de-modas` |

## 1. Decisões que regem esta sincronização
1. Opção 1 do "esqueci a senha" (Joaquim, 19/12/2026): a tela continua sem dizer se o e-mail é cliente (OWASP/LGPD), avisa que o link chega em até 5 minutos e mostra "Criar minha conta" e "Falar no WhatsApp".
2. As mesmas das syncs anteriores: `NUVEM_DE_PAPEL_TENANT_ID` → `getCurrentTenantId()`; nome e contato da NDP → `getMarca()` / `useMarca()`.
3. WhatsApp: o da empresa do endereço (`marca.whatsappUrl`), nunca o da NDP (`5519993631145`). Sem WhatsApp cadastrado, o botão não aparece (mesma regra do chat flutuante da G2).
4. O `/login/esqueci` da Mania não tinha sido alterado à mão por causa das opções 1/2/3: nada a descartar.

## 2. O que mudou na NDP (1 commit de código + 1 merge, 0 migration, 5 arquivos de `src/`)
Legenda: **IGUAL** entra sem mudança · **AJUSTE** entra adaptado · **FORA** não entra.

| # | Commit | O que faz | Classe | O que muda aqui |
|---|---|---|---|---|
| 1 | `6f9996d` | "Esqueci a senha" com texto claro, botões "Criar minha conta" e "Falar no WhatsApp"; rota nova `/conta/criar` | AJUSTE | Ver §2.1. e2e e `mapa-estrutural.html` FORA |
| 2 | `f63ad15` | Merge do PR #160 | sem conteúdo próprio | nada |

### 2.1 Arquivo por arquivo
| Arquivo (`apps/storefront/src/…`) | Classe | O que entrou |
|---|---|---|
| `components/checkout/CadastroBasicoForm.tsx` | IGUAL | Idêntico à NDP `f63ad15`: prop `origem` (`"compra"` padrão ou `"conta"`); em `"conta"`: título "Criar minha conta", sem selos, sem a coluna do carrinho, botão "Criar minha conta" |
| `app/checkout/cadastro-actions.ts` | AJUSTE | Diff da NDP inteiro (`OrigemCadastro`, `destinoDe()`, audit `cadastro.criado_na_conta`), com `getCurrentTenantId()` no lugar de `NUVEM_DE_PAPEL_TENANT_ID` (já era assim aqui) |
| `app/conta/criar/page.tsx` | AJUSTE | Rota nova igual à da NDP; o título é só "Criar minha conta" e o nome da loja entra pelo template do layout (`getMarca()`): na Mania sai "Criar minha conta — Mania de Moda" |
| `app/login/esqueci/actions.ts` | AJUSTE | Texto novo da NDP, com o nome da loja de `getMarca()` no lugar de "Nuvem de Papel" (sem nome, "na loja"). Virou a função `mensagemPadrao()`; a resposta continua igual com ou sem conta |
| `components/login/SenhaForms.tsx` | AJUSTE | Mesmo bloco da NDP depois do envio. O WhatsApp usa `linkWhatsChat({ nome, whatsapp }, …)` com `useMarca()` (assinatura da M56-G2) e só aparece se a empresa tem WhatsApp |

## 3. Banco
Nenhuma migration nova na NDP (`0064` continua a última). Nada para o Joaquim rodar.

## 4. Validação (19/12/2026, Node 22.23.4)
| Checagem | Resultado |
|---|---|
| `npm run type-check` | ok, 0 erro |
| `npm test` | 14/14 |
| `npm run lint` | 0 erro (só os avisos `<img>` antigos) |
| `npm run build` | ok; `/conta/criar` e `/login/esqueci` na lista de rotas |
| `localhost:3005` (Mania, `STOREFRONT_DEFAULT_TENANT_ID=7f2f05c7…`) `/login/esqueci` | 200; depois do pedido com e-mail sem conta (`sync03.semconta@teste.local`): "Se este e-mail tiver conta na Mania de Moda, o link para criar uma nova senha chega em até 5 minutos…", "Não chegou? …", botões "Criar minha conta" e "Falar no WhatsApp" |
| Link do WhatsApp | `https://wa.me/5511942967031?text=Olá! Vim pelo site da Mania de Moda e quero recuperar o acesso à minha conta.`; mesmo número do botão flutuante da Mania; o da NDP não aparece |
| `/conta/criar` sem login | 200; título "Criar minha conta — Mania de Moda"; formulário de uma coluna, sem carrinho e sem selos; nenhum "Nuvem de Papel" no HTML |
| Botão "Criar minha conta" | leva para `/conta/criar` |
| Registro do servidor | `POST /login/esqueci 200`, `GET /conta/criar 200`, nenhum erro destas rotas (ver achado A1) |

Não feito, de propósito (escrita no banco TESTE): criar uma conta por `/conta/criar` e conferir a volta para `/conta`. Fica para o Joaquim no navegador, se quiser (cria um cliente no TESTE).

## 5. Fora desta sincronização
1. `e2e/senha.cjs` da NDP (B7-B8, F1-F4): a vitrine da M56 não tem e2e, e o script da NDP só roda contra o Supabase da NDP e cria contas. Mesma lacuna das SYNC-01 e 02.
2. `docs/mapa-estrutural.html` v1.31 da NDP.

## 6. Achados
| Id | Nível | Achado | Ação |
|---|---|---|---|
| A1 | baixo, antigo (desde a G2 `ed581e5`) | `public/fundos/fundo-1..3.jpg` não existem na vitrine (são fotos da NDP). Cada 404 delas renderiza o layout sem tenant (o `middleware` pula `.jpg`) e registra "Tenant nao resolvido". A tela não quebra; só o fundo fica escuro | Fora desta sync. Decidir na G3: fotos de fundo da Mania ou tirar o `CamadasFundo` |

## 7. Passos do Joaquim
1. Conferir as telas no navegador: http://localhost:3005/login/esqueci e http://localhost:3005/conta/criar (janela anônima).
2. "commit local" e "push".

Andamento: `docs/m56/SYNC-NDP-03-CHECKPOINT-PONTA-A-PONTA.md`.
