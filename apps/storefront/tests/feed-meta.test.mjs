import { test } from "node:test";
import assert from "node:assert/strict";
import { COLUNAS_FEED_META, montarFeedMeta, tituloFeed } from "../src/lib/feed-meta.ts";

const base = { description: null, estoque: 3, fotoUrl: "/f.jpg", grupoPai: null, cor: null, tamanho: null };
const ORIGEM = "https://mania.exemplo";

function linhas(csv) {
  return csv.trim().split("\n").map((l) => l.slice(1, -1).split('","'));
}

test("título leva cor e tamanho que o nome não traz", () => {
  assert.equal(tituloFeed("Blusa", "Azul", "M"), "Blusa - Azul - M");
  assert.equal(tituloFeed("Blusa Azul", "Azul", "M"), "Blusa Azul - M");
  assert.equal(tituloFeed("Blusa Premium", null, "M"), "Blusa Premium - M");
  assert.equal(tituloFeed("Caderno", null, null), "Caderno");
  assert.equal(tituloFeed("Vestido Azul Marinho", "Azul Marinho", ""), "Vestido Azul Marinho");
});

test("cabeçalho com as colunas do Meta, incluindo color e size", () => {
  const { csv } = montarFeedMeta([], { origem: ORIGEM, marca: "Mania de Moda" });
  assert.equal(csv, COLUNAS_FEED_META.join(",") + "\n");
  assert.ok(COLUNAS_FEED_META.includes("color") && COLUNAS_FEED_META.includes("size"));
});

test("marca da empresa, grade pelo item_group_id e link da variante", () => {
  const itens = [
    { ...base, sku: "BL1", name: "Blusa", price: 50, grupoPai: "BL1", cor: "Azul", tamanho: "P" },
    { ...base, sku: "BL1-2", name: "Blusa", price: 55, grupoPai: "BL1", cor: "Azul", tamanho: "M" },
    { ...base, sku: "CAD", name: "Caderno", price: 9.9 },
  ];
  const { csv, total, ignorados } = montarFeedMeta(itens, { origem: ORIGEM, marca: "Mania de Moda" });
  assert.equal(total, 3);
  assert.equal(ignorados, 0);
  const [cab, pai, modelo, solto] = linhas(csv).map((l, i) => (i === 0 ? l : Object.fromEntries(COLUNAS_FEED_META.map((c, j) => [c, l[j]]))));
  assert.ok(cab);
  assert.equal(pai.item_group_id, "BL1");
  assert.equal(modelo.item_group_id, "BL1");
  assert.equal(modelo.link, `${ORIGEM}/produtos/BL1?v=BL1-2`);
  assert.equal(modelo.title, "Blusa - Azul - M");
  assert.equal(modelo.color, "Azul");
  assert.equal(modelo.size, "M");
  assert.equal(modelo.price, "55.00 BRL");
  assert.equal(modelo.image_link, `${ORIGEM}/f.jpg`);
  assert.equal(solto.item_group_id, "");
  assert.equal(solto.brand, "Mania de Moda");
  assert.ok(!csv.includes("Nuvem de Papel"));
});

test("fica de fora: sem preço, sem foto ou sem saldo", () => {
  const itens = [
    { ...base, sku: "A", name: "A", price: 0 },
    { ...base, sku: "B", name: "B", price: 10, fotoUrl: null },
    { ...base, sku: "C", name: "C", price: 10, estoque: 0 },
    { ...base, sku: "D", name: "D", price: 10, estoque: null },
    { ...base, sku: "E", name: "E", price: 10 },
  ];
  const r = montarFeedMeta(itens, { origem: ORIGEM, marca: "X" });
  assert.equal(r.total, 1);
  assert.equal(r.ignorados, 4);
});

test("aspas e quebras de linha não quebram o CSV", () => {
  const itens = [{ ...base, sku: "Q", name: 'Caneca "top"', price: 10, description: "linha 1\nlinha 2" }];
  const { csv } = montarFeedMeta(itens, { origem: ORIGEM, marca: "X" });
  assert.equal(csv.trim().split("\n").length, 2);
  assert.ok(csv.includes('"Caneca ""top"""'));
  assert.ok(csv.includes('"linha 1 linha 2"'));
});
