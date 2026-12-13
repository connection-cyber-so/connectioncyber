// A loja roda dentro de connectioncyber.com.br, no caminho /loja (next.config.ts, basePath).
// Link, redirect() e router ja somam o prefixo sozinhos. Use BASE so onde o Next nao soma:
// URL absoluta (e-mail, Mercado Pago), NextResponse.redirect e src de next/image.
export const BASE = "/loja";

export function comBase(caminho: string): string {
  return `${BASE}${caminho.startsWith("/") ? caminho : `/${caminho}`}`;
}
