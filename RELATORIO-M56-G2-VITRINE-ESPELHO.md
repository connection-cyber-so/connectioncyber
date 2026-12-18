# RELATÓRIO M56 G2: vitrine e painel no espelho da NDP

Gravado em 16/12/2026, na sessão do Claude Code em `F:\newproject\connectioncyber\connectioncyber-staging`, com o Joaquim tendo dito "ok ponta a ponta" (passos 1 a 4). Checkpoint: `docs/m56/G2-CHECKPOINT-PONTA-A-PONTA.md`.

| Item | Valor |
|---|---|
| Ramo | `feat/m56-piloto-mania-de-modas` |
| Base | `d02a851` (G1) |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`). Nenhuma escrita em banco remoto, nenhum push, nenhum deploy. |
| Situação | `GATE_CONCLUIDO` em 18/12/2026 (ver §6). Aberta em 16/12/2026; passos 1 a 5 concluídos. |

## 1. O que mudou

1. **Caminho A (decisão do Joaquim, 16/12).**
   - O `apps/storefront/src` foi recopiado da Nuvem de Papel atual (`nuvem-de-papel-staging`, commit `bda65d3`).
   - A camada da ConnectionCyber foi reaplicada por cima: `tenant-host.ts`, `tenant.ts`, middleware e `getCurrentTenantId()` em 61 arquivos.
   - As telas que faltavam vieram junto: `corporativo`, `orcamento`, `configuracoes/setores`, `conta/*`, `produtos/[sku]`, busca e acessibilidade.
2. **Envoltório da empresa (`src/lib/escopo-empresa.ts`).** Envolve os 3 clientes Supabase (servidor, admin/service_role e navegador) e:
   - filtra todo select, update e delete pela empresa do endereço, mesmo quando o código pede outra empresa;
   - grava `tenant_id` em todo insert e upsert, por cima do que o código mandar;
   - manda `p_tenant` nas RPCs do espelho;
   - deixa passar as tabelas sem `tenant_id`;
   - lê `tenants` só pelo próprio `id` e recusa gravação nela;
   - recusa os nomes antigos da NDP (`profiles`, `orders`, `order_items`) com o nome novo na mensagem.
3. **Acesso pelo `varejo_profiles`.**
   - O middleware exige `auth.getUser()` e uma linha `ativo` em `varejo_profiles` com papel permitido no módulo; sem isso, 403.
   - O papel do ERP (`storefront_has_permission`, migration 0061) não abre mais o painel.
   - `profiles` virou `varejo_profiles` (68 chamadas; `id` virou `user_id`) e `orders`/`order_items` viraram `varejo_*`.
4. **Marca vinda da empresa.**
   - `lib/marca.ts` (`getMarca()`) lê `tenant_company`, `tenants.nome` e `tenant_branding.branding_tokens.marca`. Se o banco falhar, cai num nome neutro, sem derrubar a página.
   - Título das páginas, cabeçalho, login, painel, rodapé (endereço, contato, CNPJ, redes), chat de WhatsApp, e-mails, PDF, comprovante, descritor do Mercado Pago e prompts de IA usam a marca da empresa.
   - Os dados da NDP (CNPJ `49.163.008/0001-68`, endereços, telefone, e-mail, logo e imagens de banner) saíram do código.
   - Sem WhatsApp cadastrado, o botão e o chat somem.
5. **E-mail.**
   - O remetente vem de `RESEND_FROM`, e o nome exibido é o da empresa.
   - Sem `RESEND_FROM` válido, o e-mail não sai (`remetente_ausente`), em vez de sair com o remetente da NDP.
   - Os avisos internos vão para `EMAIL_AVISOS` ou, sem ela, para o e-mail da empresa.

## 2. Testes e evidências

| Teste | Resultado |
|---|---|
| `npx tsc --noEmit` | exit 0 |
| `npx next lint` | exit 0, 0 erros (só avisos de `<img>`) |
| `npm run build` | exit 0. Uma correção: `lib/gruposSetores.ts` importava `next/headers` no cabeçalho do navegador; o filtro saiu porque o cliente já vem preso à empresa. |
| `node --test tests/escopo-empresa.test.mjs` | 10 de 10 |
| `npx tsx --test src/lib/acessibilidade.test.ts src/lib/whats-chat.test.ts` | 6 de 6 |
| `localhost:3005` (Mania, `7f2f05c7…`) | home 200, `<title>Mania de Modas</title>`, `data-tenant` da Mania, "Clube Mania de Modas", 0 menções à NDP |
| `localhost:3006` (empresa `…0001`) | home 200, título e nome da própria empresa (no TESTE ela se chama "Nuvem de Papel") |
| Páginas públicas nas 2 | `/produtos`, `/login`, `/carrinho`, `/clube`, `/como-navegar`, `/orcamento`, `/seja-revenda`: todas 200 |
| Rotas trancadas sem login nas 2 | `/crm`, `/configuracoes/usuarios`, `/pdv`, `/financeiro`, `/vendas`: 307 para `/login?next=...` |
| Logs dos 2 servidores | nenhum erro de consulta (só um aviso de cache do webpack, inofensivo) |
| `next start` (modo produção) em localhost | 404 "Endereco nao associado a nenhuma empresa", como deve: em produção o atalho de localhost fica desligado |

Backups no H: (antes de cada passo):
- `H:\backup\connectioncyber\20261216-1405-m56-g2-inicio\storefront-d02a851.tar`, SHA-256 `98f8bdde488570cae0ab956b44f89d53ba3e293f24ed35c91bc375621c2870f8`;
- `H:\backup\connectioncyber\20261216-1419-m56-g2-antes-marca\storefront-src.tar`, SHA-256 `4fd1e5acf4036e24c33a0f460da6d9d68e53a021b29dcc90c8cbeb1a77066801`;
- `H:\backup\connectioncyber\20261216-1432-m56-g2-status\`: os 2 STATUS-MESTRE e o checkpoint, antes desta atualização.

Limite do teste: no TESTE, nenhuma das 2 empresas tem produto à venda (o canal varejo está vazio). A separação dos dados foi provada pelo teste do envoltório, não com produtos reais. Ela será conferida com produtos na G3, depois da planilha.

## 3. Passo 5 (JOAQUIM)

1. Rodar no TESTE `supabase\sql-manual\20261215-2315-g1-papel-admin-mania-de-modas.sql`: `admin@maniademoda.com.br` ganha o papel `master`.
2. Rodar no TESTE `supabase\sql-manual\20261216-1431-g2-papel-maniademodacc.sql`: `maniademodacc@gmail.com` ganha o papel `master`. Sem isso, essa conta perde o painel, porque o `owner` do ERP não vale mais.
3. Entrar em `localhost:3005/login` com as 2 contas e abrir `/crm`.
4. Dizer "commit local".

Resultado (16/12): os 2 SQL rodaram no TESTE (`criado agora`, `master`, `ativo`). O `admin@maniademoda.com.br` entrou e o `/crm` abriu com "Mania de Modas" e o papel Master. O `maniademodacc@gmail.com` também entrou: `/crm` com "Conta de validacao Mania…", papel Master, e o menu Configurações com os 8 itens. O caixa aberto e o 1 cliente do painel são da Mania: as consultas filtram pela empresa duas vezes.

## 4. Pendências encontradas (não bloqueiam a G2)

Antes do go-live (Joaquim):
1. **Promoções da NDP na vitrine:** `/produtos` e `BannerSlider` ainda trazem as campanhas da NDP ("Escolar 2027", "40% OFF", "Frete grátis acima de R$ 199,00"). Rever o conteúdo com a Mania. A home também: foto de papelaria no fundo do Hero, o cartão "Planner Semanal 2027" e o selo "Frete grátis acima de R$ 199" (visto no login do `admin@`, 16/12).
2. **Dados da empresa:** a Mania não tem linha em `tenant_company` no TESTE. Hoje o nome vem de `tenants.nome`, e o rodapé fica sem CNPJ, endereço e contato.
3. **Logo, slogan e redes:** ficam em `tenant_branding.branding_tokens.marca` (`logo_url`, `slogan`, `subtitulo`, `redes`). Não há nenhum cadastrado.
4. **E-mail:** sem `RESEND_FROM` no projeto Vercel da vitrine, nenhum e-mail sai. Também conferir `EMAIL_AVISOS`.

Técnicas (próximas G):
- Imagens de fundo da NDP que não vieram: `/fundos/fundo-1..3.jpg`, `laterais-papelaria.jpg` e `login-hero.jpg`, em `globals.css`. Dão 404 sem quebrar a tela.
- `sefaz.ts:457` `verProc NUVEM1.0`. Foi mantido de propósito: trocar só na fase fiscal.
- Crons e webhooks da Vercel (`/api/webhooks/*`, cobrança, carrinho) chegam por um endereço que precisa resolver uma empresa. Definir isso na G5/G7, junto do Mercado Pago por empresa.
- Upserts cujo `onConflict` não inclui `tenant_id`: conferir com os índices únicos do espelho na G3.
- Slug `maniademodas` no TESTE contra a D19 `maniademoda`: decidir antes da G7.

## 5. Dados e marca da Mania (16/12, depois do commit ed581e5)

- Causa dos dados em branco: a G1 criou `tenant_company` (espelho) e nada gravou nela; o povoamento antigo de CNPJ (0006) tinha 10 empresas e não a Mania. Fonte usada: cartão CNPJ em `connectioncyber-clientes\CNPJs\` (emitido 17/08/2026).
- SQL no TESTE (Joaquim): `20261216-1645-g2-dados-empresa-mania.sql` (conferido por `20261216-1700-...`: "gravado") e `20261216-1830-g2-marca-mania.sql` (logo, Instagram `mdmoda_`, WhatsApp 11 94296-7031, frase).
- Código: `marca-tipos.ts` aceita `branding_tokens.marca.whatsapp` (o telefone do cartão é fixo); teste `tests/marca-tipos.test.mjs` (3) incluído no `npm test` (13 de 13). Logo recortado de `logo1.jpeg` (SHA-256 `a3297597…26df2`) em `public/marcas/maniademodas/logo.jpg`.
- Validação: home em `localhost:3005` com logo, Instagram, WhatsApp e rodapé com CNPJ e endereço; Configurações → Empresa preenchida (print do Joaquim).
- Achado: a tela fiscal (`CadastrosTelaUnica.tsx`, linhas 2162 e 2228) mostra "Homologação ok" e "Certificado A1, carregado" como texto fixo, herdado da NDP. A Mania não tem certificado: pendência antes de publicar.
- Guia de marca (`Downloads\mania de modas\identidade-visual.md`): loja ainda nas cores da NDP; link ouro `#8F6B45` sobre marfim dá 4,19:1 (abaixo de 4,5): usar `#7C5B39` em link de texto.
- Decisões do Joaquim (16/12, noite): nome exibido na loja **"Mania de Moda"** (logo e Instagram), gravado em `branding_tokens.marca.nome` pelo SQL `20261216-2300-g2-nome-exibicao-mania.sql`; o fantasia fiscal "MANIA DE MODAS" fica no cadastro (NF-e). `montarMarca` usa `marca.nome` antes do fantasia (teste novo; `npm test` 14 de 14, tsc limpo). Tema com as cores do guia: **depois da G3** (catálogo com grade).
- Validação (17/12): SQL `2300` devolveu `nome_loja` = "Mania de Moda"; print do Joaquim em `localhost:3005/login` mostra "Mania de Moda" no topo e no aviso do chat, logo no topo e no login, Instagram e WhatsApp na lateral. Cores rosa e lilás ainda são da NDP (tema fica para depois da G3).

## 6. Fechamento (18/12/2026, GATE_CONCLUIDO)

- Tela fiscal sem texto falso (commit `4e1065b`, 17 a 18/12): o selo fixo "Homologação ok" virou o selo laranja "Ambiente: homologação" (ou "Ambiente: produção", se `empresa.ambiente` = `producao`), e "A1, carregado" virou "A1, não enviado". Print do Joaquim (18/12) em `localhost:3005/configuracoes/cadastro?tela=empresa`: selo "AMBIENTE: HOMOLOGAÇÃO" e "Certificado digital A1, não enviado". O pre-commit rodou type-check e `npm test` (14 de 14).
- Commits da G2: `ed581e5` (vitrine no espelho), `5f873bf` (dados e marca da Mania), `926bf02` (ficha e retomada), `4e1065b` (tela fiscal). Push do ramo em 17/12, até `926bf02`; `4e1065b` e este fechamento ainda são só locais.
- Certificado e CSC (Joaquim, 18/12): o A1 da Mania está instalado no Windows do PC do Joaquim, e ele tem o CSC original. A vitrine não lê nenhum dos dois; o pontilhado do campo CSC é só exemplo fixo (`CadastrosTelaUnica.tsx:2235`), e o botão "Configurar CSC" não tem ação. Os dois entram só no portão fiscal, só em homologação, e o CSC nunca passa pelo chat.
- Fica para depois (não bloqueia o fechamento): promoções e fotos da NDP na vitrine; `RESEND_FROM`; tema com as cores do guia (depois da G3); slug `maniademodas` contra a D19 (antes da G7); projeto Vercel `connectioncyber-vitrine` (D20); planilha, grade e conta do Mercado Pago (G0).
