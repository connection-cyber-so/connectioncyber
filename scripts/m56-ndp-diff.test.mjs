// node --test scripts/m56-ndp-diff.test.mjs
import test from "node:test";
import assert from "node:assert/strict";
import { lerMarco, migrationsNovas } from "./m56-ndp-diff.mjs";

test("lê o marco do NDP-BASE.md", () => {
  assert.deepEqual(lerMarco("x\nndp_codigo: bda65d3\nndp_migration: 0061\n"), { codigo: "bda65d3", migration: "0061" });
});

test("marco sem as linhas dá erro", () => {
  assert.throws(() => lerMarco("ndp_codigo: bda65d3\n"), /NDP-BASE/);
});

test("só migrations acima do marco, em ordem", () => {
  const nomes = ["0063_b.sql", "0061_a.sql", "0062_c.sql", "README.md", "0060_x.sql"];
  assert.deepEqual(migrationsNovas(nomes, "0061"), ["0062_c.sql", "0063_b.sql"]);
});

// ---- Opção 1 (19/12/2026): avisos de divergência ---------------------------
import { readFileSync } from "node:fs";
import { lerVigiados, migrationsQueTocam, arquivosQueTocam } from "./m56-ndp-diff.mjs";

const BASE_EXEMPLO = [
  "## Arquivos que divergem da NDP de propósito",
  "| Arquivo (`apps/storefront/src/`) | Desde | Por quê |",
  "|---|---|---|",
  "| `lib/products.ts` | G3 | x |",
  "| `components/produtos/ProductActions.tsx`, `app/checkout/actions.ts` | G3 | y |",
  "",
  "## Banco que diverge da NDP de propósito",
  "| `catalog_items.tamanho` | 0073 | não existe | z |",
  "vigiar_tabela: catalog_items",
  "vigiar_tabela: item_images",
  "",
  "## Como sincronizar",
  "| `lib/fora-da-secao.ts` | | |",
].join("\n");

test("lê tabelas vigiadas e arquivos que divergem (só da seção certa)", () => {
  const v = lerVigiados(BASE_EXEMPLO);
  assert.deepEqual(v.tabelas, ["catalog_items", "item_images"]);
  assert.deepEqual(v.arquivos, [
    "src/lib/products.ts",
    "src/components/produtos/ProductActions.tsx",
    "src/app/checkout/actions.ts",
  ]);
});

test("NDP-BASE.md real vigia catalog_items, item_images e tenant_branding", () => {
  const v = lerVigiados(readFileSync(new URL("../docs/m56/NDP-BASE.md", import.meta.url), "utf8"));
  assert.deepEqual(v.tabelas, ["catalog_items", "item_images", "tenant_branding"]);
  assert.ok(v.arquivos.includes("src/components/conta/CadastrosTelaUnica.tsx"));
  assert.ok(v.arquivos.includes("src/lib/products.ts"));
});

test("migration que cita tabela vigiada gera aviso; nome parecido não", () => {
  const avisos = migrationsQueTocam(
    [
      { nome: "0065_a.sql", sql: "alter table public.CATALOG_ITEMS add column x int;" },
      { nome: "0066_b.sql", sql: "create table public.catalog_items_log (id int);" },
      { nome: "0067_c.sql", sql: "select 1 from item_images, catalog_items;" },
    ],
    ["catalog_items", "item_images"],
  );
  assert.deepEqual(avisos, [
    { nome: "0065_a.sql", tabelas: ["catalog_items"] },
    { nome: "0067_c.sql", tabelas: ["catalog_items", "item_images"] },
  ]);
});

test("commit que mexe em arquivo que diverge gera aviso, inclusive renomeado", () => {
  const linhas = ["M\tsrc/lib/products.ts", "M\tsrc/lib/outro.ts", "R100\tsrc/lib/velho.ts\tsrc/app/checkout/actions.ts"];
  assert.deepEqual(arquivosQueTocam(linhas, ["src/lib/products.ts", "src/app/checkout/actions.ts"]), [
    "M\tsrc/lib/products.ts",
    "R100\tsrc/lib/velho.ts\tsrc/app/checkout/actions.ts",
  ]);
});
