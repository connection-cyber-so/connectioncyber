import "server-only";

import { createClient as createSupabaseClient } from "@supabase/supabase-js";
import { comEscopoDaEmpresa } from "@/lib/escopo-empresa";
import { getCurrentTenantId } from "@/lib/tenant";

// Cliente ADMIN (service role) — uso exclusivo no servidor.
// Ignora RLS por design: só deve ser usado para dados administrativos
// (CRM) que nunca têm policy de leitura pública. NUNCA importar isto
// em um Client Component ou em código que rode no navegador.
// M56-G2: como ignora RLS, sai SEMPRE preso à empresa do endereço
// (lib/escopo-empresa.ts): sem isso, um select leria todas as lojas.
export function createAdminClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL!;
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY!;
  const cliente = createSupabaseClient(url, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  return comEscopoDaEmpresa(cliente, getCurrentTenantId());
}
