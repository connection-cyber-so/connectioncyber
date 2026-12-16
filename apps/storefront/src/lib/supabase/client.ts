import { createBrowserClient } from "@supabase/ssr";
import { comEscopoDaEmpresa } from "@/lib/escopo-empresa";

// Empresa do endereço: o layout raiz grava em <html data-tenant>, vinda do
// middleware (nunca do usuário). O navegador usa o mesmo escopo do servidor
// (M56-G2, lib/escopo-empresa.ts); a RLS continua valendo por baixo.
function empresaDaPagina(): string {
  if (typeof document === "undefined") {
    throw new Error("Cliente do navegador usado fora do navegador.");
  }
  const tenantId = document.documentElement.dataset.tenant;
  if (!tenantId) throw new Error("Pagina sem empresa (data-tenant ausente).");
  return tenantId;
}

export function createClient() {
  const cliente = createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!
  );
  return comEscopoDaEmpresa(cliente, empresaDaPagina());
}
