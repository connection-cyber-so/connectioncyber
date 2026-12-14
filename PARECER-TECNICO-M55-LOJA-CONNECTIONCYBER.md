# Parecer Técnico M55-G0 - Loja ConnectionCyber em connectioncyber.com.br/loja

**Data:** 10/12/2026
**Módulo:** M55 - Loja de assinaturas (antigo portal-vendas) dentro da plataforma
**Ambiente:** staging (`ozvylnaipubrmaadikvk`, religado em 10/12/2026)
**Status:** aprovado pelo Joaquim em 10/12/2026 (plano de 5 passos); G0 a G4 feitos, 0070 e 0071 no staging

## 1. Contexto e objetivo

A loja (vitrine, planos Essencial/Negócio/Completo, assinatura mensal ou anual pelo
Mercado Pago Preapproval, área "Minhas compras" e painel admin) nasceu num repositório
próprio (`connection-cyber-so/portal-vendas`) com Supabase próprio
(`vkjkwtskqaeuqsarnvsb`). O Joaquim decidiu trazê-la para esta plataforma para ter:

- um endereço só: `connectioncyber.com.br/loja` (links para cliente no formato `/loja/...`);
- um login só (`auth.users` + `public.users` da plataforma);
- um painel só (`apps/platform`) para a loja e o financeiro (contas a pagar e a receber,
  10 contratos antigos de R$ 110 com vencimento no dia 21 ou próximo dia útil);
- sem custo novo de Supabase (o projeto da loja é pausado; o staging da plataforma volta).

Lançamento adiado de 14/12 para cerca de 21/12/2026, já na versão integrada.

## 2. Decisão

1. **`apps/loja`** é a loja copiada sem mudar o visual: Next 16.4.6, React 19.3, porta
   3031, `basePath: "/loja"`. Caminhos que o Next não prefixa sozinho (`<a href>`,
   `next/image src`, `form action`, redirect com URL absoluta) usam `comBase()` de
   `src/lib/base.ts`. `urlDoSite()` já devolve o endereço com `/loja`.
2. **Tabelas com prefixo `loja_`** (migration 0070), porque `public.payments` já existe
   (0001): `loja_subscriptions`, `loja_payments`, `loja_entitlements`,
   `loja_webhook_events`, `loja_audit_logs`. Separadas do M25 (`saas_*`), que cria
   empresa; a loja só libera acesso a produto.
3. **Perfil e papel da plataforma**: o dono é `public.users` (criado pelo
   `handle_new_user` da 0045). Admin da loja = papel `admin` em `user_roles`
   (`loja_usuario_eh_admin`). `suporte` não concede acesso. Metadado do cadastro nunca
   vira admin.
4. **Acesso só nasce do webhook** do Mercado Pago, idempotente em `loja_webhook_events`.
   Pagamento aprovado estende `paid_until` (mensal +1 mês, anual +1 ano); estorno ou
   chargeback revoga; cancelada mantém o acesso até o fim do período pago. Acesso manual
   só por admin, com motivo, e fica em `loja_audit_logs`.
5. **Guarda fiscal**: `loja_payments.owner_user_id` é `on delete restrict`; conta com
   pagamento não é apagada. O rollback recusa rodar se houver pagamento aprovado.

## 3. Segurança

- RLS nas 5 tabelas. Cliente lê só o que é dele (subscriptions, payments, entitlements).
  Webhooks e auditoria sem policy: só `service_role`.
- Grants explícitos; `anon` sem nada. Funções `security definer` com `search_path = ''`;
  `authenticated` executa só `loja_eh_admin` e `loja_tem_acesso`.
- Segredos (token do Mercado Pago, Resend, service role) só no `.env.local` e na Vercel.

## 4. Evidência (10/12/2026, local)

- `apps/loja`: `npm test` 27/27 (unidade) + 18/18 (banco em PGlite com a 0045 real e a
  0070); `type-check`, `lint` e `build` limpos (21 rotas sob `/loja`); `npm audit` sem
  vulnerabilidade; varredura de segredos OK.
- Teste HTTP local (`next start`): `/loja`, `/loja/entrar`, `/loja/termos`,
  `/loja/demo/casa-de-bolos` 200; rotas protegidas 307 para `/loja/entrar`; nenhum link
  interno sem `/loja`.
- SQL: preflight 0070, migration 0070, `supabase/tests/0070_m55_loja_assinaturas.test.sql`
  e rollback rodados em PGlite; teste sem resíduo; rollback remove as 5 tabelas.
- CI: job `loja` em `.github/workflows/quality.yml` (test, type-check, lint, build) e
  `loja` no audit de dependências.

## 5. Riscos

1. **Webhook único por aplicação no Mercado Pago**: a aplicação aceita uma URL. Em
   produção, se o site já usa o webhook (M25), a loja precisa ser roteada a partir dele
   ou usar outra aplicação. Decidir antes do G5.
2. **Multi-zones**: `apps/site` precisa de rewrite `/loja` → deploy da loja. Cookies de
   sessão do Supabase passam a ser do mesmo domínio que o site.
3. Clientes já cadastrados no Supabase da loja não migram sozinhos (staging: só teste).
4. `portal-vendas-staging` (`vkjkwtskqaeuqsarnvsb`) pausado em 10/12/2026; retomável até 14/01/2028.

## 6. Gates

| Gate | Escopo | Estado |
|---|---|---|
| G0 | Este parecer | feito |
| G1 | `apps/loja` + CI | feito (commit local `ec43354`) |
| G2 | 0070 aplicada no staging (preflight, teste, verificação) | feito 10/12/2026: preflight OK, teste OK, pós-aplicação 7/7 |
| G3 | Painel `apps/platform`: loja + contas a pagar/receber + contratos | feito 10/12/2026: 0071 no staging (preflight OK, verificação 7/7), 16 contratos carregados, telas `/contas`, `/contas/contratos` e `/loja-admin` testadas pelo Joaquim (gerar 16 títulos, baixa e estorno) |
| G4 | `apps/site`: botão Loja + rewrite `/loja` | feito 11/12/2026: teste 40/40, type-check e lint limpos, `/loja` aberta pelo Joaquim no local (site 3000 + loja 3031) |
| G5 | Vercel, webhook MP, teste ponta a ponta | feito 11/12/2026 no Preview: cartão, webhook, pagamento, aviso de venda, acesso e cancelamento (seção 9); correção do 404 no commit `8ba6e17` |
| G6 | Lançamento em produção (~21/12) | a fazer: precisa de aprovação escrita (lista na seção 9) |

Produção (`qfggetvashdxyuvlhihq`) intocada. Nada em produção sem aprovação escrita.

## 7. G3 - financeiro da Connection Cyber (0071)

- Tabelas `cc_fin_contratos`, `cc_fin_contrato_valores` (reajuste por mês de vigência),
  `cc_fin_titulos` e `cc_fin_eventos` (trilha). Só o papel `admin` lê e grava; baixa,
  estorno, cancelamento e geração só pelas funções `cc_fin_*` (security definer,
  `search_path` vazio). UPDATE direto em título é negado.
- Vencimento: dia do contrato, limitado ao fim do mês, empurrado para o próximo dia útil
  (fim de semana, feriados nacionais fixos, Carnaval, Sexta-feira Santa, Corpus Christi).
- Leitura da loja para o painel: `loja_painel_assinaturas()` e `loja_painel_pagamentos()`.
- Rotas novas no painel (o `/financeiro` é o demo do ERP e os testes m18 proíbem Supabase
  nele): `/contas`, `/contas/contratos`, `/loja-admin`. Menu lateral virou módulos que
  abrem e fecham.
- Dados reais dos clientes (CSV e seed) ficam fora do git, em `connectioncyber-docs`.
- Depois do lançamento: campo "cliente desde" e histórico de receita de 3 anos.

## 8. G4 - botão Loja e rewrite `/loja` no `apps/site`

- `next.config.js`: `/loja` e `/loja/*` são repassados para `LOJA_URL` (a loja tem
  `basePath /loja`). Sem `LOJA_URL`, nenhum rewrite (a rota dá 404, não quebra o site).
- A CSP do site não vale para `/loja`: a loja manda os próprios cabeçalhos (a CSP do site
  bloquearia o Mercado Pago). `/lojas`, `/lojinha` etc. continuam com a CSP do site.
- Menu e rodapé: item "Loja" (pt-BR), "Store" (en-US), "Tienda" (es-419), com `<a>` comum
  (`ehOutraZona`), porque o `<Link>` do Next tentaria abrir como página do próprio site.
- No local, `LOJA_URL=http://localhost:3031` e os dois apps precisam estar rodando; com a
  loja desligada, `/loja` responde 500 (visto em 11/12/2026, não é defeito do código).
- Build local não rodou (o `next dev` estava usando a `.next`); o build fica para o CI
  e o Preview da Vercel. No G5, configurar `LOJA_URL` na Vercel do site.

## 9. G5 - loja no Preview da Vercel e compra de teste (11/12/2026)

- Vercel: o projeto `portal-vendas` (time `connectioncyberso`) passou a ler o repo
  `connectioncyber`, pasta `apps/loja`, Node 22. Preview do ramo `feat/m55-loja`:
  `portal-vendas-git-feat-m55-loja-connectioncyberso.vercel.app/loja`. Variáveis só no
  Preview desse ramo (Supabase staging `ozvylnaipubrmaadikvk`, Mercado Pago de teste,
  Resend). Produção do projeto intocada (ainda aponta para o Supabase antigo pausado).
- Proteção do Preview ligada; acesso de teste pelo segredo "Protection Bypass for
  Automation" (fora do git). O webhook do Mercado Pago (aplicação de teste
  `TestApp-719815e9`) foi trocado para a URL do Preview com esse segredo. Volta: a URL
  antiga `https://portal-vendas-ruby.vercel.app/api/webhooks/mercadopago`.
  Decisão do Joaquim (11/12/2026): o webhook fica no Preview até o G6.
- Compra de teste (comprador de teste, plano Essencial mensal, R$ 120, cartão):
  1. assinatura `authorized` pelo webhook;
  2. pagamento aprovado gravado, `paid_until` 12/01/2027;
  3. aviso de venda recebido em `contatos@connectioncyber.com.br` às 21:15;
  4. acesso liberado pelo admin em `/loja/admin` (5 produtos, auditoria `acesso.concedido`);
  5. cancelamento pelo cliente em Minhas compras: `cancelled` no Mercado Pago e no banco,
     acesso mantido até 12/01/2027, webhook do cancelamento processado sem erro.
- Defeito achado e corrigido (`8ba6e17`): o aviso `subscription_authorized_payment` chegou
  antes de a cobrança existir na API do Mercado Pago (404 no mesmo segundo). O webhook
  tratava 404 como definitivo e o pagamento aprovado se perdia. Agora, nesse tipo, 404
  devolve 500 e o Mercado Pago reenvia. O mesmo código existia no `portal-vendas`.
  O aviso perdido foi reenviado assinado e processado. Teste 28/28, type-check e lint limpos.
- Não feito no G5: `LOJA_URL` no Preview do site (a proteção do Preview bloqueia o
  repasse site → loja; fica para a produção) e Pix (opcional).
- Lista para o G6 (produção, aprovação escrita): Supabase de produção nas variáveis de
  Production do `portal-vendas`; credenciais reais do Mercado Pago (aplicação "CCyber") e
  webhook de produção; `CRON_SECRET`; `LOJA_URL` no site; URLs de retorno do Supabase Auth;
  plano Pro da Vercel (o Hobby não permite uso comercial); merge de `feat/m55-loja`.


## 10. G6 - lançamento só da loja em produção (plano, 11/12/2026)

Decisão do Joaquim (11/12/2026): lançar **só a loja**. A produção (`main`) está em
`130fc38` (28/09/2026, migrations até 0049). Os 40 commits do staging (0050 a 0069: PDV,
CD, NF-e etc.) **não** entram agora.

- **Ramo `release/m55-loja`**, saindo de `origin/main`, com cherry-pick de:
  - `ec43354`: loja + 0070.
  - `bcda0b7`: botão Loja e rewrite no site.
  - `8ba6e17`: correção do webhook.
- **Fica fora** `0f4d9de` (G3, financeiro e 0071), porque o painel `apps/platform` não tem projeto na Vercel.
- **STATUS-MESTRE** fica como está no `main` e volta inteiro na promoção do staging.
- **Validação local:**
  - loja: test 28/28 + 18/18 (banco), type-check, lint e build.
  - site: test 23/23, type-check, lint e build.
  - O código da loja é idêntico ao testado no G5.
- **Banco de produção:** só a 0070 (5 tabelas `loja_*` e funções). Ela usa `public.users`,
  `roles` e `user_roles`, que já existem antes da 0049.
- **Proteção da Vercel** (`all_except_custom_domains`): o endereço `.vercel.app` da loja é
  protegido, então o rewrite do site e o webhook só passam por domínio próprio.
  - A loja ganha `loja.connectioncyber.com.br` (CNAME no DNS externo).
  - O site usa `LOJA_URL=https://loja.connectioncyber.com.br`.
  - Cliente e Mercado Pago usam `https://www.connectioncyber.com.br/loja`.
- **Mercado Pago:** o site de produção tem rotas de pagamento antigas, mas nenhuma chave do
  Mercado Pago configurada. Por isso a aplicação real "CCyber" fica só para a loja.

### Passos (quem faz)

| # | Passo | Quem |
|---|---|---|
| 1 | Push de `release/m55-loja` e PR para `main`; CI verde | Claude, com OK escrito |
| 2 | Backup do banco de produção (painel do Supabase) | Joaquim |
| 3 | No SQL Editor de produção: preflight 0070, 0070, teste e `m55_0070_post_apply.sql` | Joaquim (arquivos prontos no repo) |
| 4 | Supabase Auth de produção: URL de retorno `https://www.connectioncyber.com.br/loja/**` | Joaquim |
| 5 | Vercel `portal-vendas`, Production: Supabase de produção, Mercado Pago real (CCyber), novo `CRON_SECRET`, `NEXT_PUBLIC_APP_URL=https://www.connectioncyber.com.br`, remover `MERCADOPAGO_PAYER_EMAIL_TESTE` | Joaquim (segredos) |
| 6 | Domínio `loja.connectioncyber.com.br` no `portal-vendas` + CNAME no DNS; `LOJA_URL` no site (Production) | Claude (Vercel, com OK) + Joaquim (DNS) |
| 7 | Plano Pro da Vercel (Hobby proíbe uso comercial) | Joaquim (compra) |
| 8 | Merge do PR no `main` (deploy da loja e do site) | Joaquim |
| 9 | Webhook de produção na aplicação CCyber: `https://www.connectioncyber.com.br/loja/api/webhooks/mercadopago` | Joaquim |
| 10 | Teste em produção: cadastro, compra real de menor valor, aviso, acesso, cancelamento e estorno | Joaquim + Claude |

### Critérios de aceite

- `/loja` abre em `www.connectioncyber.com.br`, e o cadastro com confirmação de e-mail funciona.
- A compra real é aprovada e gravada em `loja_payments`, o aviso de venda chega, o acesso é
  liberado no `/loja/admin`, e o cancelamento e o estorno são feitos.
- Site, platform e portal de produção sem mudança fora do botão Loja.

### Volta (rollback)

- **Código:** reverter o merge no `main` (a Vercel volta ao deploy anterior com Instant Rollback).
- **Banco:**
  - Sem cliente real na loja: `supabase/rollback/0070_m55_loja_assinaturas.rollback.sql`.
  - Com cliente real: correção para a frente.
- **Webhook:** apagar a URL na aplicação CCyber.

### Evidências do G6 (12/12/2026)

- **Passo 1:**
  - PR #2 `release/m55-loja` → `main` aberto como rascunho.
  - O 1º CI falhou no `security-static` (npm audit): o site de produção roda next 15.5.25, com falha crítica.
  - Entraram no release:
    - `afee259`: next 15.5.29 e sharp 0.35.6.
    - `103b05e`: zod 4.6.7.
    - `604f7ba`: ws 8.23.2 e protobufjs 7.6.6. Foi feito no staging primeiro.
  - O 2º CI ficou verde nos 10 jobs.
- **Passo 2:**
  - O banco de produção está no plano Free, sem backup automático.
  - Backup manual com `pg_dump` 17.11 (public, auth, storage) em `H:\backup\connectioncyber\20261212-banco-producao\producao-antes-0070.sql`.
  - Integridade: 1,5 MB, "dump complete", 261 tabelas, Postgres 17.6.
  - Marcadores: 0045 e 0049 presentes, 0050 e `loja_*` ausentes.
- **Passo 3:**
  - No SQL Editor de produção (Joaquim): preflight 0070 sem exceção e 0070 aplicada.
  - `m55_0070_post_apply.sql`: 7/7 OK.
  - Checagem `m55_g6_producao_checagem_pre_0070.sql`, após a 0070:
    - 0044 a 0049 presentes, 0050 ausente.
    - Papel admin com 1 conta.
    - 12 contas, nenhuma sem `public.users`.
  - A tabela de controle das migrations tinha 49 registros (última 0049) antes de registrar a 0070.
- **Incidente sem impacto:** a 1ª tentativa de backup usou a URI do staging com a senha dentro. Ação: trocar a senha do banco de staging.
- **Passo 3b:** 0070 registrada em `supabase_migrations.schema_migrations` da produção (Joaquim).
- **Passo 4** (Joaquim):
  - Redirect URLs `https://www.connectioncyber.com.br/loja/**` e `https://connectioncyber.com.br/loja/**` adicionadas, Site URL sem mudança.
  - SMTP próprio estava **desligado** na produção. Sem ele, o cliente não receberia a confirmação.
  - O SMTP foi ligado com o Resend (`smtp.resend.com:465`, remetente `nao-responda@connectioncyber.com.br`, chave nova só para envio).
- **Pausa em 12/12/2026:** próximo é o passo 5 (variáveis de Production do `portal-vendas`).
  - Roteiro de retomada: `connectioncyber-docs\RETOMADA-M55-G6-2026-12-12.md`.

### Evidências do G6 (13 e 14/12/2026)

- **Passo 5** (Joaquim): variáveis de Production do `portal-vendas` trocadas.
  - Supabase de produção, Mercado Pago real (CCyber), `CRON_SECRET` novo e `NEXT_PUBLIC_APP_URL=https://www.connectioncyber.com.br`.
  - `MERCADOPAGO_PAYER_EMAIL_TESTE` saiu de Production e ficou só no Preview.
- **Passo 6:**
  - Domínio `loja.connectioncyber.com.br` verificado no `portal-vendas`, CNAME no DNS, HTTPS 200.
  - `LOJA_URL` criada no projeto `connectioncyber` (site), Production.
- **Passo 7:** fora (Vercel Pro adiado, risco aceito pelo Joaquim em 12/12).
- **Passo 8:** merge do PR #2 no `main` (`39a9d2a`). Os 3 projetos da Vercel ficaram READY.
- **Defeito 1, cadastro com "Invalid Server Actions request":**
  - Causa: o site (www) repassa `/loja` para `loja.connectioncyber.com.br`, e o `origin` não batia com o host.
  - Correção: `experimental.serverActions.allowedOrigins` em `apps/loja/next.config.ts` (`e5608ac`).
  - Entrega: ramo `hotfix/m55-loja-origem`, PR #3, merge no `main` em `bf5a1bb`, deploy READY.
- **Defeito 2, links do e-mail caindo em `localhost:3000`:**
  - Causa: a Redirect URL com `www` tinha sido salva com um ponto no final.
  - Correção: Redirect URLs `https://www.connectioncyber.com.br/loja/**` e `https://connectioncyber.com.br/loja/**`.
  - O Site URL do Supabase de produção continua `http://localhost:3000` (decisão do Joaquim, 13/12; revisar depois).
- **Defeito 3, "Não foi possível abrir o pagamento":**
  - Log: `insert_undefined`. A `SUPABASE_SECRET_KEY` de Production era recusada (401).
  - Correção: chave trocada pelo Joaquim em 13/12 23:24, redeploy `portal-vendas-gu1syyndr` READY às 23:25.
- **Passo 10a** (conta `connectioncyberportal@gmail.com`): cadastro, confirmação por e-mail, login e troca de senha validados.
  - O link de redefinição só funciona no mesmo navegador do pedido (PKCE).
- **Passo 10b, checkout (14/12):** `/loja/assinar?plano=essencial&ciclo=mensal` abriu o Mercado Pago com "ConnectionCyber - plano Essencial (mensal)", R$ 120,00. Não houve pagamento.
  - Ficaram 2 assinaturas pendentes no Mercado Pago (13/12 17:05 e 14/12), sem cartão e sem cobrança. Vencem sozinhas.
- **Passo 9, webhook de produção (14/12):**
  - Painel da aplicação CCyber, modo de produção: URL `https://www.connectioncyber.com.br/loja/api/webhooks/mercadopago`, eventos "Pagamentos (legacy)" e "Planos e assinaturas".
  - "Simular notificação" para a URL de produção, `data.id` 123456:
    - `subscription_preapproval`: **200 OK**.
    - `payment`: **200 OK**.
  - O que o 200 prova (pelo código do webhook): o repasse `/loja` chega à loja, o HMAC confere com `MERCADOPAGO_WEBHOOK_SECRET` (senão 401), o token do Mercado Pago é aceito e a gravação em `loja_webhook_events` funciona com a chave nova (senão 500).
  - Ficaram 2 linhas de teste em `loja_webhook_events` (recurso 123456, inexistente). Sem efeito.
- **Decisão do Joaquim (14/12/2026):** a compra real de R$ 120 fica adiada, porque o cartão não tem limite.
  - A primeira venda real será acompanhada de perto: logs do `portal-vendas`, `loja_payments`, aviso de venda e acesso no `/loja/admin`.
  - O critério de aceite "compra real aprovada, aviso, acesso, cancelamento e estorno" continua **pendente**.
  - O G6 só fecha depois dessa primeira venda real, com cancelamento e estorno testados, ou com o estorno feito dentro da garantia de 7 dias.
