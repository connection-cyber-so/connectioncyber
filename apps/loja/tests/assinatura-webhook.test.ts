// Rodar: npm run test:unit
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { assinaturaWebhookValida } from "../src/lib/mercadopago/assinatura-webhook.ts";

const segredo = "segredo-de-teste";
const assinar = (manifesto: string) =>
  createHmac("sha256", segredo).update(manifesto).digest("hex");

test("aceita assinatura correta e normaliza id alfanumerico", () => {
  const v1 = assinar("id:abc123;request-id:req-1;ts:1704908010;");
  assert.equal(
    assinaturaWebhookValida({
      xSignature: `ts=1704908010,v1=${v1}`,
      xRequestId: "req-1",
      dataId: "ABC123",
      segredo,
    }),
    true,
  );
});

test("recusa assinatura de outro id, outro segredo ou cabecalho malformado", () => {
  const v1 = assinar("id:111;request-id:req-1;ts:1;");
  const base = { xSignature: `ts=1,v1=${v1}`, xRequestId: "req-1", dataId: "111", segredo };
  assert.equal(assinaturaWebhookValida(base), true);
  assert.equal(assinaturaWebhookValida({ ...base, dataId: "222" }), false);
  assert.equal(assinaturaWebhookValida({ ...base, xRequestId: "req-2" }), false);
  assert.equal(assinaturaWebhookValida({ ...base, segredo: "outro" }), false);
  assert.equal(assinaturaWebhookValida({ ...base, xSignature: null }), false);
  assert.equal(assinaturaWebhookValida({ ...base, xSignature: "ts=1" }), false);
  assert.equal(assinaturaWebhookValida({ ...base, xSignature: "ts=1,v1=zz" }), false);
  assert.equal(assinaturaWebhookValida({ ...base, segredo: "" }), false);
});

test("omite request-id ausente do manifesto", () => {
  const v1 = assinar("id:111;ts:5;");
  assert.equal(
    assinaturaWebhookValida({ xSignature: `ts=5,v1=${v1}`, xRequestId: null, dataId: "111", segredo }),
    true,
  );
});
