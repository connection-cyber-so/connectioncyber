import "server-only";

import { cache } from "react";
import { createAdminClient } from "@/lib/supabase/admin";
import { montarMarca, type Marca } from "@/lib/marca-tipos";

export type { Marca } from "@/lib/marca-tipos";

/**
 * Marca da empresa do endereço atual (uma busca por requisição).
 * Cliente admin já preso à empresa (lib/escopo-empresa.ts): só lê a linha
 * desta loja. Falha aberta para o nome do tenant: nunca quebra a página.
 */
export const getMarca = cache(async (): Promise<Marca> => {
  try {
    const admin = createAdminClient();
    const [empresa, tenant, branding] = await Promise.all([
      admin
        .from("tenant_company")
        .select("razao_social, fantasia, cnpj, email, telefone, site, endereco")
        .maybeSingle(),
      admin.from("tenants").select("nome").maybeSingle(),
      admin.from("tenant_branding").select("branding_tokens").maybeSingle(),
    ]);
    return montarMarca({
      empresa: empresa.data ?? null,
      tenantNome: tenant.data?.nome ?? null,
      tokens: (branding.data?.branding_tokens as Record<string, unknown> | null) ?? null,
    });
  } catch (err) {
    console.error("getMarca:", err);
    return montarMarca({});
  }
});
