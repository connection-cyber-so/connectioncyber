import { test } from "node:test";
import assert from "node:assert/strict";
import {
  acaoParaPendente,
  assinaturaDoPagamento,
  checkoutAindaAberto,
  contaDoPagamentoSemAssinatura,
  csvNotaFiscal,
  falha404Definitiva,
  fimDoDia,
  limitesDoMes,
  mesAtual,
  mrrCentavos,
  periodoPagoValido,
  precisaTrocarCartao,
  rotuloAssinatura,
  textoDoMotivo,
} from "../src/lib/assinatura/regras.ts";
import { produtosDoPlano, produtos } from "../src/data/catalogo.ts";

test("mrr soma so as ativas e divide a anual por 12", () => {
  const mrr = mrrCentavos([
    { status: "authorized", cycle: "mensal", amount_cents: 12000 },
    { status: "authorized", cycle: "anual", amount_cents: 120000 },
    { status: "cancelled", cycle: "mensal", amount_cents: 25000 },
    { status: "pending", cycle: "mensal", amount_cents: 18000 },
  ]);
  assert.equal(mrr, 12000 + 10000);
});

test("periodo pago vale ate paid_until, inclusive depois de cancelar", () => {
  const agora = Date.parse("2026-12-05T12:00:00Z");
  assert.equal(periodoPagoValido("2027-01-05T00:00:00Z", agora), true);
  assert.equal(periodoPagoValido("2026-12-01T00:00:00Z", agora), false);
  assert.equal(periodoPagoValido(null, agora), false);
});

test("trocar cartao: cobranca recusada ou assinatura pausada", () => {
  assert.equal(precisaTrocarCartao("authorized", { status: "rejected" }), true);
  assert.equal(precisaTrocarCartao("authorized", { status: "approved" }), false);
  assert.equal(precisaTrocarCartao("authorized", null), false);
  assert.equal(precisaTrocarCartao("paused", null), true);
  assert.equal(precisaTrocarCartao("cancelled", { status: "rejected" }), false);
});

test("limites do mes no horario de Brasilia, com virada de ano", () => {
  assert.deepEqual(limitesDoMes("2026-12"), {
    inicio: "2026-12-01T00:00:00-03:00",
    fim: "2027-01-01T00:00:00-03:00",
  });
  for (const ruim of ["2026-13", "2026-1", "abc", "2026-12-01", ""]) {
    assert.equal(limitesDoMes(ruim), null, ruim);
  }
});

test("mes atual usa o horario de Brasilia", () => {
  // 01/01/2027 01h UTC ainda e 31/12/2026 em Brasilia.
  assert.equal(mesAtual(Date.parse("2027-01-01T01:00:00Z")), "2026-12");
  assert.equal(mesAtual(Date.parse("2027-01-01T04:00:00Z")), "2027-01");
});

test("fim do dia aceita so AAAA-MM-DD", () => {
  assert.equal(fimDoDia("2027-01-31"), "2027-01-31T23:59:59-03:00");
  assert.equal(fimDoDia("31/01/2027"), null);
  assert.equal(fimDoDia(""), null);
});

test("csv da nota: BOM, separador ; e protecao contra formula", () => {
  const csv = csvNotaFiscal([
    {
      data: "05/12/2026",
      nome: "=HYPERLINK(\"x\")",
      email: "a@b.com",
      plano: "Essencial",
      ciclo: "mensal",
      valorCentavos: 12000,
      pagamentoId: "123",
    },
  ]);
  assert.ok(csv.startsWith("﻿data_pagamento;nome;"));
  const linha = csv.split("\r\n")[1];
  assert.equal(linha, `05/12/2026;"'=HYPERLINK(""x"")";a@b.com;Essencial;mensal;120,00;="123"`);
});

test("rotulos e motivos em portugues", () => {
  assert.equal(rotuloAssinatura("authorized"), "Ativa");
  assert.equal(rotuloAssinatura("xyz"), "xyz");
  assert.equal(textoDoMotivo("preco"), "Ficou caro para mim");
});

test("cada plano libera os produtos do plano minimo para baixo", () => {
  const essencial = produtosDoPlano("essencial").map((p) => p.id);
  assert.ok(essencial.includes("cardapio"));
  assert.ok(!essencial.includes("pdv-adega"));
  assert.equal(produtosDoPlano("completo").length, produtos.length);
});

test("D16/D18: pendente no banco, rotina decide pelo status real e pela idade", () => {
  const agora = Date.parse("2026-12-07T09:00:00Z");
  assert.equal(acaoParaPendente("cancelled", "2026-12-07T08:00:00Z", agora), "sincronizar");
  assert.equal(acaoParaPendente("authorized", "2026-12-01T08:00:00Z", agora), "sincronizar");
  assert.equal(acaoParaPendente("pending", "2026-12-06T09:00:00Z", agora), "cancelar");
  assert.equal(acaoParaPendente("pending", "2026-12-06T09:00:01Z", agora), "esperar");
});

test("D16: checkout aberto vale por 24 h", () => {
  const agora = Date.parse("2026-12-07T09:00:00Z");
  assert.equal(checkoutAindaAberto("2026-12-07T08:00:00Z", agora), true);
  assert.equal(checkoutAindaAberto("2026-12-06T09:00:00Z", agora), false);
});

test("D18: pagamento sem assinatura so vira conta se for desta loja e nao aprovado", () => {
  const conta = "2dcee7a7-55bd-4027-b53f-ce837b73eef2";
  const recusado = { status: "rejected", external_reference: conta, description: "ConnectionCyber - plano Essencial (mensal)" };
  assert.equal(contaDoPagamentoSemAssinatura(recusado, "ConnectionCyber"), conta);
  assert.equal(contaDoPagamentoSemAssinatura({ ...recusado, status: "approved" }, "ConnectionCyber"), null);
  assert.equal(contaDoPagamentoSemAssinatura({ ...recusado, description: "CyberCalorias - plano mensal" }, "ConnectionCyber"), null);
  assert.equal(contaDoPagamentoSemAssinatura({ ...recusado, external_reference: "prova-e2e" }, "ConnectionCyber"), null);
});

test("D18: escolhe a assinatura mais recente, de mesmo valor, criada antes do pagamento", () => {
  const subs = [
    { preapproval_id: "antiga", amount_cents: 12000, created_at: "2026-12-05T02:21:01Z" },
    { preapproval_id: "outra-valor", amount_cents: 25000, created_at: "2026-12-06T18:00:00Z" },
    { preapproval_id: "certa", amount_cents: 12000, created_at: "2026-12-06T18:08:26Z" },
    { preapproval_id: "depois", amount_cents: 12000, created_at: "2026-12-06T19:00:00Z" },
  ];
  assert.equal(assinaturaDoPagamento(subs, 12000, "2026-12-06T14:14:01.000-04:00"), "certa");
  assert.equal(assinaturaDoPagamento(subs, 9900, "2026-12-06T14:14:01.000-04:00"), null);
});

test("falha404Definitiva: 404 da cobranca da assinatura e temporario (teste G5)", () => {
  assert.equal(falha404Definitiva("subscription_authorized_payment"), false);
  assert.equal(falha404Definitiva("subscription_preapproval"), true);
  assert.equal(falha404Definitiva("payment"), true);
});
