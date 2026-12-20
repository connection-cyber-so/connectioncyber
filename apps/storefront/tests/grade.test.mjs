import { test } from "node:test";
import assert from "node:assert/strict";
import {
  TAMANHOS_PADRAO,
  tamanhosDaEmpresa,
  lerListaTamanhos,
  rotuloVariante,
  nomeComVariante,
  ordenarTamanhos,
  combinacaoRepetida,
  montarSeletorGrade,
  limparTamanho,
} from "../src/lib/grade.ts";

test("lista padrão quando a empresa não tem tamanhos", () => {
  assert.deepEqual(tamanhosDaEmpresa(null), [...TAMANHOS_PADRAO]);
  assert.deepEqual(tamanhosDaEmpresa({ marca: {} }), ["P", "M", "G", "GG", "XG"]);
  assert.deepEqual(tamanhosDaEmpresa({ grade: { tamanhos: [] } }), [...TAMANHOS_PADRAO]);
  assert.deepEqual(tamanhosDaEmpresa({ grade: { tamanhos: "P,M" } }), [...TAMANHOS_PADRAO]);
});

test("lista da empresa: limpa, sem repetir, sem itens inválidos", () => {
  const tokens = { grade: { tamanhos: [" 36 ", "38", "38", 40, "", "x".repeat(21), "40"] } };
  assert.deepEqual(tamanhosDaEmpresa(tokens), ["36", "38", "40"]);
});

test("texto do painel vira lista", () => {
  assert.deepEqual(lerListaTamanhos("PP, P; M\nG, g"), { ok: true, lista: ["PP", "P", "M", "G"] });
  assert.equal(lerListaTamanhos("  , ").ok, false);
  assert.equal(lerListaTamanhos("x".repeat(21)).ok, false);
  assert.equal(lerListaTamanhos(Array.from({ length: 31 }, (_, i) => `T${i}`).join(",")).ok, false);
});

test("tamanho para gravar respeita o check da 0073", () => {
  assert.equal(limparTamanho("  M "), "M");
  assert.equal(limparTamanho(""), null);
  assert.equal(limparTamanho("x".repeat(21)), null);
  assert.equal(limparTamanho(42), null);
});

test("rótulo e nome da variante (carrinho e pedido)", () => {
  assert.equal(rotuloVariante("Azul", "M"), "Azul · M");
  assert.equal(rotuloVariante("Azul", null), "Azul");
  assert.equal(rotuloVariante(null, " M "), "M");
  assert.equal(rotuloVariante(null, null), "");
  assert.equal(nomeComVariante("Vestido Midi", "Azul", "M"), "Vestido Midi (Azul · M)");
  assert.equal(nomeComVariante("Vestido Midi", null, null), "Vestido Midi");
  assert.equal(nomeComVariante("Vestido Midi (Azul · M)", "Azul", "M"), "Vestido Midi (Azul · M)");
});

test("ordem dos tamanhos segue a lista da empresa", () => {
  assert.deepEqual(ordenarTamanhos(["GG", "U", "P", "40", "M", "38"], TAMANHOS_PADRAO), ["P", "M", "GG", "38", "40", "U"]);
  assert.deepEqual(ordenarTamanhos(["g", "p"], TAMANHOS_PADRAO), ["p", "g"]);
});

test("cor + tamanho repetido no grupo é recusado", () => {
  const grupo = [
    { id: "1", sku: "VM", cor: "Azul", tamanho: "P" },
    { id: "2", sku: "VM-2", cor: "Azul", tamanho: "M" },
    { id: "3", sku: "VM-3", cor: "Rosa", tamanho: "P" },
  ];
  assert.equal(combinacaoRepetida(grupo, { id: null, cor: "azul ", tamanho: "m" })?.sku, "VM-2");
  assert.equal(combinacaoRepetida(grupo, { id: "2", cor: "Azul", tamanho: "M" }), null, "o próprio item não conta");
  assert.equal(combinacaoRepetida(grupo, { id: null, cor: "Rosa", tamanho: "M" }), null);
  assert.equal(combinacaoRepetida(grupo, { id: null, cor: null, tamanho: null }), null, "grade sem rótulo segue como antes");
  assert.equal(combinacaoRepetida([{ id: "9", sku: "X", cor: null, tamanho: "P" }], { id: null, cor: "", tamanho: "P" })?.sku, "X");
});

const variantes = [
  { sku: "VM", cor: "Azul", tamanho: "P", estoque: 3 },
  { sku: "VM-2", cor: "Azul", tamanho: "M", estoque: 0 },
  { sku: "VM-3", cor: "Rosa", tamanho: "P", estoque: 5 },
  { sku: "VM-4", cor: "Rosa", tamanho: "G", estoque: 2 },
];

test("sem tamanho em nenhuma variante, a página fica com o seletor antigo", () => {
  assert.equal(
    montarSeletorGrade([{ sku: "A", cor: "Modelo 1", tamanho: null, estoque: 1 }, { sku: "B", cor: "Modelo 2", tamanho: null, estoque: 1 }], "A", TAMANHOS_PADRAO),
    null
  );
});

test("seletor: cores, tamanhos, combinação sem estoque e inexistente", () => {
  const s = montarSeletorGrade(variantes, "VM", TAMANHOS_PADRAO);
  assert.deepEqual(s.cores, [
    { cor: "Azul", sku: "VM", ativo: true },
    { cor: "Rosa", sku: "VM-3", ativo: false },
  ]);
  assert.deepEqual(s.tamanhos, [
    { tamanho: "P", sku: "VM", ativo: true, semEstoque: false },
    { tamanho: "M", sku: "VM-2", ativo: false, semEstoque: true },
    { tamanho: "G", sku: null, ativo: false, semEstoque: true },
  ]);
});

test("trocar de cor mantém o tamanho quando existe; senão vai para um com estoque", () => {
  const noM = montarSeletorGrade(variantes, "VM-2", TAMANHOS_PADRAO);
  // Rosa nao tem M: abre a primeira Rosa com estoque
  assert.equal(noM.cores.find((c) => c.cor === "Rosa").sku, "VM-3");
  const naRosaG = montarSeletorGrade(variantes, "VM-4", TAMANHOS_PADRAO);
  assert.equal(naRosaG.cores.find((c) => c.cor === "Azul").sku, "VM", "Azul não tem G: vai para o primeiro Azul com estoque (P)");
  assert.deepEqual(
    naRosaG.tamanhos.map((t) => [t.tamanho, t.sku, t.ativo]),
    [["P", "VM-3", false], ["M", null, false], ["G", "VM-4", true]]
  );
});

test("?v= com SKU desconhecido cai no primeiro (principal)", () => {
  const s = montarSeletorGrade(variantes, "NAO-EXISTE", TAMANHOS_PADRAO);
  assert.equal(s.cores[0].ativo, true);
  assert.equal(s.tamanhos[0].ativo, true);
});
