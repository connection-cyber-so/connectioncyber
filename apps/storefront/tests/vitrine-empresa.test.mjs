// Vazamento V1 (M56, 22/12/2026): item_prices não tem tenant_id e fica fora do
// escopo automático (TABELAS_SEM_EMPRESA). Toda consulta da vitrine que parte
// dela tem de filtrar pela empresa do item, senão a loja A lista produto da B.
// Este teste trava a correção para a próxima sincronização com a NDP (que é de
// uma empresa só e não tem o filtro) não a apagar sem querer.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { TABELAS_SEM_EMPRESA } from "../src/lib/escopo-empresa.ts";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const PRODUCTS = readFileSync(path.join(AQUI, "..", "src", "lib", "products.ts"), "utf8");

/** Trechos de cada consulta: do `.from("item_prices")` até o fim do comando (`;`). */
function consultasDe(fonte, tabela) {
  const trechos = [];
  const alvo = `.from("${tabela}")`;
  let i = fonte.indexOf(alvo);
  while (i !== -1) {
    const fim = fonte.indexOf(";", i);
    trechos.push(fonte.slice(i, fim === -1 ? undefined : fim));
    i = fonte.indexOf(alvo, i + alvo.length);
  }
  return trechos;
}

test("item_prices continua fora do escopo automático (motivo do filtro explícito)", () => {
  assert.ok(TABELAS_SEM_EMPRESA.has("item_prices"));
});

test("products.ts: toda consulta em item_prices filtra catalog_items.tenant_id pela empresa", () => {
  const consultas = consultasDe(PRODUCTS, "item_prices");
  assert.ok(consultas.length >= 1, "esperava ao menos uma consulta em item_prices");
  for (const c of consultas) {
    assert.match(c, /catalog_items!inner\(/, "precisa do join !inner para o filtro valer");
    assert.match(c, /\.eq\("catalog_items\.tenant_id", getCurrentTenantId\(\)\)/, c.slice(0, 120));
  }
});

test("o detector acha uma consulta sem o filtro", () => {
  const ruim = 'x.from("item_prices").select("price, catalog_items!inner(id)").eq("channel", "varejo");';
  const [c] = consultasDe(ruim, "item_prices");
  assert.doesNotMatch(c, /catalog_items\.tenant_id/);
});
