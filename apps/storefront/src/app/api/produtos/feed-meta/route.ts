import { NextRequest, NextResponse } from "next/server";
import { getItensFeedCatalogo } from "@/lib/products";
import { getMarca } from "@/lib/marca";
import { montarFeedMeta } from "@/lib/feed-meta";

// Feed do catalogo do Meta (NDP a2c696d, 21/12/2026; na M56 desde a SYNC-NDP-04):
// o Gerenciador de Comercio le este CSV em horario agendado e o catalogo vai
// para a loja do WhatsApp Business. Regras e ajustes da M56 em lib/feed-meta.ts.
// Leitura publica: os mesmos dados da vitrine, so da empresa do endereco
// (products.ts filtra catalog_items.tenant_id; vazamento V1).
export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  const [itens, marca] = await Promise.all([getItensFeedCatalogo(), getMarca()]);
  const { csv, total, ignorados } = montarFeedMeta(itens, { origem: req.nextUrl.origin, marca: marca.nome });

  return new NextResponse(csv, {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Cache-Control": "public, s-maxage=3600, stale-while-revalidate=600",
      "X-Itens-Feed": String(total),
      "X-Itens-Ignorados": String(ignorados),
    },
  });
}
