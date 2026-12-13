import "server-only";
import { headers } from "next/headers";
import { BASE } from "@/lib/base";

// Endereco publico da loja, ja com o /loja: para links de e-mail, retorno do Mercado Pago
// e redirecionamentos absolutos. Ex.: https://connectioncyber.com.br/loja
// NEXT_PUBLIC_APP_URL fixa o dominio (producao), sem o /loja. Sem ela, usa o host da requisicao.
export async function urlDoSite(): Promise<string> {
  const fixa = process.env.NEXT_PUBLIC_APP_URL?.trim();
  if (fixa) return `${fixa.replace(/\/+$/, "")}${BASE}`;

  const h = await headers();
  const host = h.get("x-forwarded-host") ?? h.get("host") ?? "localhost:3000";
  const local = host.startsWith("localhost") || host.startsWith("127.0.0.1");
  const proto = h.get("x-forwarded-proto") ?? (local ? "http" : "https");
  return `${proto}://${host}${BASE}`;
}
