import "server-only";
import { connection } from "next/server";

// Hora da requisicao para Server Components. O connection() deixa claro ao
// cacheComponents que a pagina e por requisicao (nada de hora congelada no prerender).
export async function agoraDaRequisicao(): Promise<number> {
  await connection();
  return Date.now();
}
