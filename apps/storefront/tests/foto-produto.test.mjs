import { test } from "node:test";
import assert from "node:assert/strict";
import {
  extensaoPeloConteudo,
  validarFoto,
  caminhoFoto,
  posicaoValida,
  FOTO_MAX_BYTES,
} from "../src/lib/foto-produto.ts";

const JPG = Uint8Array.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
const PNG = Uint8Array.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
const WEBP = Uint8Array.from([0x52, 0x49, 0x46, 0x46, 1, 2, 3, 4, 0x57, 0x45, 0x42, 0x50]);
const GIF = new TextEncoder().encode("GIF89a......");
const T1 = "7f2f05c7-94a0-42dc-bcfc-7b3105c391e3";
const ITEM = "11111111-2222-3333-4444-555555555555";

test("tipo pelo conteúdo", () => {
  assert.equal(extensaoPeloConteudo(JPG), "jpg");
  assert.equal(extensaoPeloConteudo(PNG), "png");
  assert.equal(extensaoPeloConteudo(WEBP), "webp");
  assert.equal(extensaoPeloConteudo(GIF), null);
});

test("aceita jpg, png e webp até 2 MB", () => {
  assert.deepEqual(validarFoto({ tipo: "image/jpeg", bytes: JPG }), { ok: true, ext: "jpg", contentType: "image/jpeg" });
  assert.equal(validarFoto({ tipo: "image/png", bytes: PNG }).ok, true);
  assert.equal(validarFoto({ tipo: "image/webp", bytes: WEBP }).ok, true);
});

test("recusa tipo errado, arquivo renomeado, vazio e acima de 2 MB", () => {
  assert.equal(validarFoto({ tipo: "image/gif", bytes: GIF }).ok, false);
  assert.equal(validarFoto({ tipo: "image/jpeg", bytes: PNG }).ok, false, "png com tipo jpeg");
  assert.equal(validarFoto({ tipo: "image/jpeg", bytes: new Uint8Array() }).ok, false);
  const grande = new Uint8Array(FOTO_MAX_BYTES + 1);
  grande.set(JPG);
  const r = validarFoto({ tipo: "image/jpeg", bytes: grande });
  assert.deepEqual(r, { ok: false, erro: "Imagem acima de 2 MB." });
});

test("posição 0 a 5 (capa + 5)", () => {
  assert.equal(posicaoValida("0"), 0);
  assert.equal(posicaoValida(5), 5);
  assert.equal(posicaoValida(6), null);
  assert.equal(posicaoValida(-1), null);
  assert.equal(posicaoValida("1.5"), null);
});

test("caminho sempre na pasta da empresa", () => {
  assert.equal(caminhoFoto(T1, ITEM, 2, "png", 123), `${T1}/${ITEM}/2-123.png`);
  assert.throws(() => caminhoFoto("../x", ITEM, 0, "jpg", 1));
  assert.throws(() => caminhoFoto(T1, ITEM, 6, "jpg", 1));
});
