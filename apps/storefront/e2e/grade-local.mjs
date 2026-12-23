/* E2E M56-G3 (catálogo com grade cor x tamanho e fotos), 19/12/2026.
 * Só roda contra o Supabase LOCAL (Docker, http://127.0.0.1:54321): recusa qualquer outro.
 * Requisitos:
 *   1. supabase start (pasta do repo) com as migrations até 0080;
 *   2. vitrine em http://localhost:3006 ligada ao banco local, com
 *      STOREFRONT_DEFAULT_TENANT_ID=e2e0a000-0000-4000-8000-00000000000a (empresa A).
 * Uso: node e2e/grade-local.mjs [BASE]   (padrão http://localhost:3006)
 * Empresa B responde em http://e2e-b.localhost:3006 (domínio gravado no banco local).
 * Cobre os critérios 1, 2, 3, 4, 5 e 7 do RELATORIO-M56-G3-CATALOGO-GRADE.md. */
import { spawnSync } from "node:child_process";
import { randomBytes } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createClient } from "@supabase/supabase-js";
import { chromium } from "playwright-core";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(AQUI, "..", "..", "..");
const BASE = process.argv[2] || "http://localhost:3006";
const BASE_B = BASE.replace("localhost", "e2e-b.localhost");
const CHROME = process.env.CHROME_PATH || "C:/Program Files/Google/Chrome/Application/chrome.exe";

export const TENANT_A = "e2e0a000-0000-4000-8000-00000000000a";
export const TENANT_B = "e2e0b000-0000-4000-8000-00000000000b";
const RODADA = Date.now().toString(36).slice(-5).toUpperCase();
const P = `E2EG${RODADA}`; // principal Azul P
const NOME = `Blusa Grade E2E ${RODADA}`;
const N = `E2EN${RODADA}`; // grade antiga, sem tamanho (critério 7)
const BSKU = `E2EB${RODADA}`; // produto da empresa B
const PNG = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
  "base64"
);

function lerEnvLocal() {
  const r = spawnSync("supabase", ["status", "-o", "env"], { cwd: REPO, shell: true, encoding: "utf8" });
  const env = {};
  for (const l of (r.stdout || "").split(/\r?\n/)) {
    const m = l.match(/^([A-Z_]+)="?(.*?)"?$/);
    if (m) env[m[1]] = m[2];
  }
  if (env.API_URL !== "http://127.0.0.1:54321") throw new Error("grade-local.mjs só roda contra o Supabase local");
  return env;
}
const env = lerEnvLocal();
const admin = createClient(env.API_URL, env.SERVICE_ROLE_KEY, { auth: { persistSession: false } });

const resultados = [];
function check(nome, cond, detalhe = "") {
  resultados.push(!!cond);
  console.log(`${cond ? "PASS" : "FAIL"} - ${nome}${detalhe ? " | " + detalhe : ""}`);
}
async function ok(res, oque) {
  if (res.error) throw new Error(`${oque}: ${res.error.message}`);
  return res.data;
}

// ---- semente --------------------------------------------------------------
async function prepararEmpresa(id, nome, slug, tokens) {
  await ok(await admin.from("tenants").upsert({ id, nome, slug, ativo: true }, { onConflict: "id" }), "tenant");
  await ok(await admin.rpc("varejo_preparar_empresa", { p_tenant: id }), "preparar empresa");
  await ok(
    await admin.from("tenant_branding").upsert({ tenant_id: id, branding_tokens: tokens }, { onConflict: "tenant_id" }),
    "branding"
  );
}

async function prepararUsuario(tenantId, email) {
  const senha = randomBytes(18).toString("base64url");
  const lista = await ok(await admin.auth.admin.listUsers({ perPage: 1000 }), "listar usuários");
  let user = lista.users.find((u) => u.email === email);
  if (user) {
    await ok(await admin.auth.admin.updateUserById(user.id, { password: senha }), "senha");
  } else {
    user = (await ok(await admin.auth.admin.createUser({ email, password: senha, email_confirm: true }), "criar usuário")).user;
  }
  await ok(
    await admin
      .from("varejo_profiles")
      .upsert(
        { tenant_id: tenantId, user_id: user.id, email, full_name: "Master E2E", role: "master", status: "ativo" },
        { onConflict: "tenant_id,user_id" }
      ),
    "perfil"
  );
  return { email, senha };
}

async function criarItem(tenantId, sku, { cor = null, tamanho = null, grupoPai = null, preco, saldo = 0, nome = NOME }) {
  const item = await ok(
    await admin
      .from("catalog_items")
      .insert({ tenant_id: tenantId, sku, name: nome, category: "E2E", cor, tamanho, grupo_pai: grupoPai, active: true })
      .select("id")
      .single(),
    `item ${sku}`
  );
  await ok(await admin.from("item_fiscal_data").insert({ item_id: item.id, tenant_id: tenantId }), "fiscal");
  await ok(await admin.from("item_prices").insert({ item_id: item.id, channel: "varejo", price: preco, min_quantity: 1 }), "preço");
  if (saldo) {
    await ok(
      await admin.rpc("register_stock_movement", {
        p_item_id: item.id, p_type: "ajuste", p_quantity: saldo,
        p_reference_type: "manual", p_reference_id: null, p_notes: "saldo E2E G3", p_created_by: null,
      }),
      "saldo"
    );
  }
  return item.id;
}

async function semear() {
  await prepararEmpresa(TENANT_A, "E2E Grade A", "e2e-grade-a", {});
  await prepararEmpresa(TENANT_B, "E2E Grade B", "e2e-grade-b", { grade: { tamanhos: ["U"] } });
  await ok(
    await admin.from("erp_tenant_domains").upsert(
      { tenant_id: TENANT_B, hostname: "e2e-b.localhost", domain_type: "custom", status: "active", verified_at: new Date().toISOString() },
      { onConflict: "hostname" }
    ),
    "domínio B"
  );
  // rodadas anteriores saem da vitrine (o ledger não deixa apagar)
  for (const t of [TENANT_A, TENANT_B]) {
    await admin.from("catalog_items").update({ active: false }).eq("tenant_id", t).like("sku", "E2E%");
  }
  const ids = {
    P: await criarItem(TENANT_A, P, { cor: "Azul", tamanho: "P", grupoPai: P, preco: 50, saldo: 5 }),
    AM: await criarItem(TENANT_A, `${P}-2`, { cor: "Azul", tamanho: "M", grupoPai: P, preco: 45, saldo: 0 }),
    VP: await criarItem(TENANT_A, `${P}-3`, { cor: "Verde", tamanho: "P", grupoPai: P, preco: 40, saldo: 2 }),
    N: await criarItem(TENANT_A, N, { cor: "Modelo 1", grupoPai: N, preco: 20, saldo: 1, nome: `Caderno E2E ${RODADA}` }),
    N2: await criarItem(TENANT_A, `${N}-2`, { cor: "Modelo 2", grupoPai: N, preco: 22, saldo: 1, nome: `Caderno E2E ${RODADA}` }),
    B: await criarItem(TENANT_B, BSKU, { preco: 10, saldo: 1, nome: `Produto B ${RODADA}` }),
  };
  const contaA = await prepararUsuario(TENANT_A, "master-a@e2e-grade.test");
  const contaB = await prepararUsuario(TENANT_B, "master-b@e2e-grade.test");
  return { ids, contaA, contaB };
}


// ---- navegador -------------------------------------------------------------
async function entrar(browser, base, conta) {
  const ctx = await browser.newContext();
  const page = await ctx.newPage();
  await page.goto(`${base}/login`, { waitUntil: "networkidle", timeout: 90000 });
  // o React só aceita o que foi digitado depois de hidratar: confere antes de enviar
  for (let i = 0; i < 5; i++) {
    await page.fill("#email", conta.email);
    await page.fill("#senha", conta.senha);
    await page.waitForTimeout(300);
    if ((await page.inputValue("#email")) === conta.email && (await page.inputValue("#senha")) === conta.senha) break;
  }
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((u) => !u.pathname.startsWith("/login"), { timeout: 30000 });
  return page;
}

async function abrirCadastro(page, base, sku) {
  await page.goto(`${base}/configuracoes/cadastro?tela=produto&sku=${encodeURIComponent(sku)}`, { waitUntil: "networkidle", timeout: 90000 });
  await page.locator("#ct-prod-tamanho").waitFor({ timeout: 30000 });
}

async function esperarAviso(page, texto, timeout = 30000) {
  try {
    await page.waitForFunction(
    (t) => [...document.querySelectorAll(".ct-feed")].some((e) => e.textContent.includes(t)),
    texto,
    { timeout }
  );
  } catch (e) {
    const avisos = await page.locator(".ct-feed").allInnerTexts().catch(() => []);
    throw new Error(`aviso "${texto}" não apareceu; na tela: ${avisos.join(" / ") || "(nenhum)"}`);
  }
}

const botaoSalvar = (page) => page.locator("button.ct-act.primary").filter({ hasText: /^\s*Salvar\s*$/ }).first();

async function fotosDe(itemId) {
  return ok(await admin.from("item_images").select("position, url").eq("item_id", itemId).order("position"), "fotos");
}

async function painelEmpresaA(browser, ids, contaA) {
  const page = await entrar(browser, BASE, contaA);

  // Critério 1: 4ª variante (Verde · M) pelo painel, com Replicar
  await abrirCadastro(page, BASE, `${P}-3`);
  await page.locator("#ct-btn-replicar").click();
  await page.fill("#ct-prod-cor", "Verde");
  await page.selectOption("#ct-prod-tamanho", "M");
  await botaoSalvar(page).click();
  let nova = null;
  for (let i = 0; i < 30 && !nova; i++) {
    await page.waitForTimeout(1000);
    const r = await admin.from("catalog_items").select("id, sku, cor, tamanho, grupo_pai").eq("tenant_id", TENANT_A).eq("grupo_pai", P).eq("tamanho", "M").eq("cor", "Verde").maybeSingle();
    nova = r.data;
  }
  check("1 painel cria a variante Verde · M na grade", !!nova, nova ? nova.sku : "não gravou");
  if (nova) ids.VM = nova.id;

  // Critério 1: repetir cor + tamanho é recusado
  await abrirCadastro(page, BASE, `${P}-3`);
  await page.locator("#ct-btn-replicar").click();
  await page.fill("#ct-prod-cor", "verde");
  await page.selectOption("#ct-prod-tamanho", "M");
  await botaoSalvar(page).click();
  const recusou = await esperarAviso(page, "já existe nesta grade").then(() => true, () => false);
  check("1 cor + tamanho repetido é recusado com mensagem clara", recusou);

  // Lista de tamanhos da loja (1A): ordem M antes de P
  await abrirCadastro(page, BASE, P);
  await page.locator('[data-testid="ct-tamanhos-editar"]').click();
  await page.fill("#ct-tamanhos-texto", "M, P, G");
  await page.locator("button.ct-act.primary", { hasText: "Salvar tamanhos" }).click();
  await esperarAviso(page, "Tamanhos da loja:").catch(() => {});
  const marcaA = await ok(await admin.from("tenant_branding").select("branding_tokens").eq("tenant_id", TENANT_A).single(), "marca A");
  check("1A lista de tamanhos gravada em branding_tokens.grade", JSON.stringify(marcaA.branding_tokens?.grade?.tamanhos) === '["M","P","G"]');

  // Critério 4: capa + 5 fotos pelo painel
  await abrirCadastro(page, BASE, P);
  await page.locator("button.ct-extra-tab", { hasText: "1. Foto" }).click();
  for (let pos = 0; pos <= 5; pos++) {
    const rotulo = pos === 0 ? "Enviar capa" : `Enviar foto ${pos}`;
    await page.locator(`input[aria-label="${rotulo}"]`).setInputFiles({ name: `f${pos}.png`, mimeType: "image/png", buffer: PNG });
    await esperarAviso(page, pos === 0 ? "Capa enviada." : `Foto ${pos} enviada.`);
  }
  const fotos = await fotosDe(ids.P);
  check("4 capa + 5 fotos gravadas (posições 0 a 5)", fotos.map((f) => f.position).join() === "0,1,2,3,4,5");
  check("4 fotos na pasta da empresa A", fotos.every((f) => f.url.includes(`/produtos/${TENANT_A}/${ids.P}/`)));

  await page.locator('input[aria-label="Enviar foto 1"]').setInputFiles({ name: "grande.png", mimeType: "image/png", buffer: Buffer.alloc(3 * 1024 * 1024, 1) });
  check("4 arquivo acima de 2 MB recusado", await esperarAviso(page, "acima de 2 MB").then(() => true, () => false));
  await page.locator('input[aria-label="Enviar foto 1"]').setInputFiles({ name: "x.gif", mimeType: "image/gif", buffer: Buffer.from("GIF89a......") });
  check("4 GIF recusado", await esperarAviso(page, "JPG, PNG ou WEBP").then(() => true, () => false));
  check("4 recusas não mexem nas fotos", JSON.stringify(await fotosDe(ids.P)) === JSON.stringify(fotos));
  await page.context().close();
  return fotos;
}

async function vitrineEmpresaA(browser, ids, fotos) {
  const ctx = await browser.newContext();
  const page = await ctx.newPage();

  // Critério 2: 1 card com "4 modelos" e o menor preço
  await page.goto(`${BASE}/produtos`, { waitUntil: "networkidle", timeout: 90000 });
  const cards = page.locator("h3", { hasText: NOME });
  const qtdCards = await cards.count();
  check("2 vitrine mostra 1 card da grade", qtdCards === 1, `cards=${qtdCards}`);
  const textoCard = qtdCards ? await cards.first().locator("xpath=..").innerText() : "";
  check("2 card diz 4 modelos e o menor preço", /4 modelos/.test(textoCard) && /40,00/.test(textoCard), textoCard.replace(/\s+/g, " ").slice(0, 120));

  // Critério 3: 2 seletores; ordem da loja; sem estoque apagado; ?v= abre selecionado
  await page.goto(`${BASE}/produtos/${P}`, { waitUntil: "networkidle" });
  const seletor = page.locator('[data-testid="seletor-grade"]');
  check("3 página tem os seletores Cor e Tamanho", (await seletor.count()) === 1);
  const cores = await seletor.locator("[data-cor]").evaluateAll((els) => els.map((e) => e.dataset.cor));
  const tams = await seletor.locator("[data-tamanho]").evaluateAll((els) => els.map((e) => e.dataset.tamanho));
  check("3 cores na ordem de cadastro", cores.join() === "Azul,Verde", cores.join());
  check("3 tamanhos na ordem da loja (M antes de P)", tams.join() === "M,P", tams.join());
  const mAzul = seletor.locator('[data-tamanho="M"]');
  check("3 Azul · M sem estoque fica apagado", (await mAzul.getAttribute("data-sem-estoque")) === "true");
  await mAzul.click();
  await page.waitForURL((u) => u.searchParams.get("v") === `${P}-2`, { timeout: 30000 });
  check("3 clicar M leva para ?v= da Azul · M", true);
  check("3 linha do SKU mostra Azul · M", (await page.locator("body").innerText()).includes(`${P}-2 · Azul · M`));

  await page.goto(`${BASE}/produtos/${P}?v=${P}-3`, { waitUntil: "networkidle" });
  const verde = await page.locator('[data-cor="Verde"]').getAttribute("aria-current");
  const p = await page.locator('[data-tamanho="P"]').getAttribute("aria-current");
  check("3 ?v= abre Verde · P já selecionado", verde === "true" && p === "true");

  // Critério 4: fotos na página, na ordem certa
  await page.goto(`${BASE}/produtos/${P}`, { waitUntil: "networkidle" });
  const html = await page.content();
  const posicoes = fotos.map((f) => html.indexOf(f.url));
  check("4 as 6 fotos aparecem na página", posicoes.every((i) => i >= 0), posicoes.join());
  const extras = posicoes.slice(1);
  check("4 fotos 1 a 5 na ordem", extras.every((v, i) => i === 0 || v > extras[i - 1]));

  // E5: o carrinho leva o rótulo da variante
  await page.getByRole("button", { name: "Adicionar ao carrinho", exact: true }).click();
  await page.waitForTimeout(800);
  const carrinho = JSON.parse((await page.evaluate(() => localStorage.getItem("ndp_carrinho_v1"))) || "[]");
  check("E5 carrinho leva 'Nome (Azul · P)'", carrinho.some((i) => i.name === `${NOME} (Azul · P)`), carrinho.map((i) => i.name).join(" | "));

  // Critério 7: grade sem tamanho continua com o seletor antigo
  await page.goto(`${BASE}/produtos/${N}`, { waitUntil: "networkidle" });
  const textoN = await page.locator("body").innerText();
  check("7 grade sem tamanho não usa o seletor novo", (await page.locator('[data-testid="seletor-grade"]').count()) === 0);
  check("7 seletor antigo mostra Modelo 2", textoN.includes("Modelo 2"));
  await ctx.close();
}

async function isolamentoEmpresaB(browser, ids, contaB, fotosA) {
  // Critério 5: a empresa B não vê nem altera o que é da A
  const page = await entrar(browser, BASE_B, contaB);
  const r404 = await page.goto(`${BASE_B}/produtos/${P}`, { waitUntil: "domcontentloaded" });
  check("5 B não abre a página do produto da A (404)", r404.status() === 404, `status=${r404.status()}`);

  await abrirCadastro(page, BASE_B, P);
  {
    // o SKU pedido volta no HTML (URL e campo de busca); o que não pode vir é o produto da A
    const html = await page.content();
    const trechos = [...html.matchAll(new RegExp(P, "g"))].map((m) => html.slice(Math.max(0, m.index - 60), m.index + 20).replace(/\s+/g, " "));
    console.log("   ocorrências do SKU da A no cadastro da B:", trechos.length, JSON.stringify(trechos.slice(0, 6)));
    check("5 cadastro da B não traz o produto da A (nome e id)", !html.includes(NOME) && !html.includes(ids.P) && !html.includes(ids.VP));
  }

  // B envia a própria capa (vai para a pasta da B)
  await abrirCadastro(page, BASE_B, BSKU);
  await page.locator("button.ct-extra-tab", { hasText: "1. Foto" }).click();
  await page.locator('input[aria-label="Enviar capa"]').setInputFiles({ name: "b.png", mimeType: "image/png", buffer: PNG });
  await esperarAviso(page, "Capa enviada.");
  const fotosB = await fotosDe(ids.B);
  check("5 foto da B fica na pasta da B", fotosB.length === 1 && fotosB[0].url.includes(`/produtos/${TENANT_B}/`));

  // Ataque: troca o id do produto da B pelo da A no pedido da ação do servidor
  await page.route("**/configuracoes/cadastro**", async (route) => {
    const req = route.request();
    const corpo = req.postDataBuffer();
    if (req.method() === "POST" && corpo && corpo.includes(ids.B)) {
      const trocado = Buffer.from(corpo.toString("latin1").split(ids.B).join(ids.P), "latin1");
      return route.continue({ postData: trocado });
    }
    return route.continue();
  });
  await page.locator('input[aria-label="Enviar foto 1"]').setInputFiles({ name: "b1.png", mimeType: "image/png", buffer: PNG });
  check("5 B não envia foto para o produto da A", await esperarAviso(page, "Produto não encontrado").then(() => true, () => false));
  await page.getByRole("button", { name: "Tirar", exact: true }).first().click();
  check("5 B não tira foto do produto da A", await esperarAviso(page, "Produto não encontrado").then(() => true, () => false));
  await page.unroute("**/configuracoes/cadastro**");
  check("5 fotos da A intactas", JSON.stringify(await fotosDe(ids.P)) === JSON.stringify(fotosA));

  // Lista de tamanhos: a da B muda, a da A não
  await page.locator('[data-testid="ct-tamanhos-editar"]').click();
  await page.fill("#ct-tamanhos-texto", "U, 36, 38");
  await page.locator("button.ct-act.primary", { hasText: "Salvar tamanhos" }).click();
  await esperarAviso(page, "Tamanhos da loja:").catch(() => {});
  const marcas = await ok(await admin.from("tenant_branding").select("tenant_id, branding_tokens").in("tenant_id", [TENANT_A, TENANT_B]), "marcas");
  const de = (t) => JSON.stringify(marcas.find((m) => m.tenant_id === t)?.branding_tokens?.grade?.tamanhos);
  check("5 lista da B gravada só na B", de(TENANT_B) === '["U","36","38"]' && de(TENANT_A) === '["M","P","G"]', `A=${de(TENANT_A)} B=${de(TENANT_B)}`);
  await page.context().close();
}

async function vitrineSemOutraEmpresa(browser) {
  // Vazamento V1 (22/12/2026): a lista da vitrine (getStoreProducts) partia de
  // item_prices, sem tenant_id, e a empresa A listava o produto da B.
  const ctx = await browser.newContext();
  const page = await ctx.newPage();
  const busca = async (base) => {
    await page.goto(`${base}/api/produtos/busca?q=${RODADA}`, { waitUntil: "domcontentloaded" });
    return JSON.parse(await page.locator("body").innerText()).itens.map((i) => i.sku);
  };
  const skusA = await busca(BASE);
  const skusB = await busca(BASE_B);
  check("V1 busca da A acha o produto da A", skusA.includes(P), JSON.stringify(skusA));
  check("V1 busca da A não traz o produto da B", !skusA.includes(BSKU), JSON.stringify(skusA));
  check("V1 busca da B acha o produto da B", skusB.includes(BSKU), JSON.stringify(skusB));
  check("V1 busca da B não traz produto da A", skusB.every((s) => s === BSKU), JSON.stringify(skusB));

  await page.goto(`${BASE_B}/produtos`, { waitUntil: "networkidle" });
  const vitrineB = await page.locator("body").innerText();
  check("V1 vitrine /produtos da B não lista produto da A", !vitrineB.includes(NOME));
  await page.goto(`${BASE}/produtos`, { waitUntil: "networkidle" });
  const vitrineA = await page.locator("body").innerText();
  check("V1 vitrine /produtos da A não lista produto da B", !vitrineA.includes(`Produto B ${RODADA}`));
  await ctx.close();
}

// ---- execução --------------------------------------------------------------
const { ids, contaA, contaB } = await semear();
console.log(`rodada ${RODADA}: principal ${P}`);
const browser = await chromium.launch({ executablePath: CHROME, headless: true });
try {
  const fotos = await painelEmpresaA(browser, ids, contaA);
  await vitrineEmpresaA(browser, ids, fotos);
  await isolamentoEmpresaB(browser, ids, contaB, fotos);
  await vitrineSemOutraEmpresa(browser);
} catch (e) {
  check("execução sem erro inesperado", false, e.message.split("\n")[0]);
} finally {
  await browser.close();
}
const passou = resultados.filter(Boolean).length;
console.log(`\n${passou}/${resultados.length} PASS`);
process.exit(passou === resultados.length ? 0 : 1);
