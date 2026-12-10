import { test } from "node:test";
import assert from "node:assert/strict";
import { lerPreco, reduzir, totalDaComanda, type ConfigDemo, type EstadoDemo } from "../src/lib/demo/motor.ts";
import { casaDeBolos } from "../src/data/demos/casa-de-bolos.ts";

const demos: ConfigDemo[] = [casaDeBolos];

for (const demo of demos) {
  test(`${demo.id}: o modo assistir conclui cada passo, na ordem`, () => {
    let e: EstadoDemo = demo.inicial;
    for (const passo of demo.passos) {
      for (const a of passo.aoEntrar ?? []) e = reduzir(e, a);
      assert.equal(passo.concluido(e), false, `passo ${passo.id} ja comeca concluido`);
      for (const { acao } of passo.auto) e = reduzir(e, acao);
      assert.equal(passo.concluido(e), true, `passo ${passo.id} nao concluiu`);
      assert.equal(e.erro, null, `passo ${passo.id} terminou com erro: ${e.erro}`);
    }
  });

  test(`${demo.id}: o estado inicial e coerente`, () => {
    const codigos = demo.inicial.produtos.map((p) => p.codigo);
    assert.equal(new Set(codigos).size, codigos.length, "codigo repetido");
    for (const p of demo.inicial.produtos) {
      assert.ok(demo.categorias.includes(p.categoria), `categoria fora da lista: ${p.nome}`);
      assert.ok(!codigos.includes(String(demo.inicial.proximoCodigo)));
    }
    assert.equal(new Set(demo.passos.map((p) => p.id)).size, demo.passos.length);
  });
}

test("lerPreco aceita virgula, ponto e R$; recusa texto e zero", () => {
  assert.equal(lerPreco("14,90"), 1490);
  assert.equal(lerPreco("R$ 1.299,00"), 129900);
  assert.equal(lerPreco("7"), 700);
  assert.equal(lerPreco("abc"), null);
  assert.equal(lerPreco("0"), null);
  assert.equal(lerPreco("1,999"), null);
});

test("salvar produto invalido mostra erro e nao cadastra", () => {
  const e = reduzir(casaDeBolos.inicial, { tipo: "salvarProduto" });
  assert.equal(e.produtos.length, casaDeBolos.inicial.produtos.length);
  assert.ok(e.erro);
});

test("finalizar exige comanda e forma de pagamento, e baixa o estoque", () => {
  let e = reduzir(casaDeBolos.inicial, { tipo: "finalizar" });
  assert.equal(e.vendas.length, 0);
  e = reduzir(e, { tipo: "adicionar", codigo: "7899042" });
  e = reduzir(e, { tipo: "adicionar", codigo: "7899042" });
  assert.equal(totalDaComanda(e), 1580);
  e = reduzir(e, { tipo: "finalizar" });
  assert.equal(e.vendas.length, 0, "sem pagamento nao vende");
  e = reduzir(e, { tipo: "pagamento", forma: "dinheiro" });
  e = reduzir(e, { tipo: "finalizar" });
  assert.equal(e.vendas.length, 1);
  assert.equal(e.vendas[0].total, 1580);
  assert.equal(e.produtos.find((p) => p.codigo === "7899042")?.estoque, 13);
  assert.equal(e.comanda.length, 0);
});

test("pedido do site so vira venda quando e entregue", () => {
  const passo = casaDeBolos.passos.find((p) => p.id === "delivery-aceitar")!;
  let e = casaDeBolos.inicial;
  for (const a of passo.aoEntrar ?? []) e = reduzir(e, a);
  for (const a of passo.aoEntrar ?? []) e = reduzir(e, a);
  assert.equal(e.pedidos.length, 1, "pedido repetido");
  for (let i = 0; i < 2; i++) e = reduzir(e, { tipo: "avancarPedido", id: "S-1042" });
  assert.equal(e.vendas.length, 0);
  e = reduzir(e, { tipo: "avancarPedido", id: "S-1042" });
  e = reduzir(e, { tipo: "avancarPedido", id: "S-1042" });
  assert.equal(e.vendas.length, 1);
  assert.equal(e.vendas[0].origem, "site");
});
