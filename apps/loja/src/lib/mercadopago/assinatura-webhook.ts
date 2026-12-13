import { createHmac, timingSafeEqual } from "node:crypto";

// Confere o cabecalho x-signature do Mercado Pago (HMAC SHA-256), adaptado do CyberCalorias.
// Manifesto: "id:<data.id>;request-id:<x-request-id>;ts:<ts>;", sem as partes ausentes.
// Documentacao: https://www.mercadopago.com.br/developers/pt/docs/your-integrations/notifications/webhooks
// Sem "server-only" de proposito: o teste de unidade importa este arquivo direto.
export function assinaturaWebhookValida(params: {
  xSignature: string | null;
  xRequestId: string | null;
  dataId: string | null;
  segredo: string;
}): boolean {
  const { xSignature, xRequestId, dataId, segredo } = params;
  if (!xSignature || !segredo) return false;

  let ts: string | undefined;
  let v1: string | undefined;
  for (const parte of xSignature.split(",")) {
    const [chave, valor] = parte.split("=", 2).map((s) => s.trim());
    if (chave === "ts") ts = valor;
    if (chave === "v1") v1 = valor;
  }
  if (!ts || !v1 || !/^[0-9a-f]{64}$/i.test(v1)) return false;

  // Ids alfanumericos entram em minusculas no calculo do Mercado Pago.
  const id = dataId && /^[a-z0-9]+$/i.test(dataId) ? dataId.toLowerCase() : dataId;
  let manifesto = "";
  if (id) manifesto += `id:${id};`;
  if (xRequestId) manifesto += `request-id:${xRequestId};`;
  manifesto += `ts:${ts};`;

  const esperado = createHmac("sha256", segredo).update(manifesto).digest();
  const recebido = Buffer.from(v1, "hex");
  return recebido.length === esperado.length && timingSafeEqual(recebido, esperado);
}
