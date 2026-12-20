import "server-only";

import { cache } from "react";
import { createAdminClient } from "@/lib/supabase/admin";
import { tamanhosDaEmpresa, TAMANHOS_PADRAO } from "@/lib/grade";

/**
 * Lista de tamanhos da empresa do endereco atual (M56-G3, decisao 1A):
 * tenant_branding.branding_tokens.grade.tamanhos. Uma busca por requisicao.
 * Cliente admin ja preso a empresa (lib/escopo-empresa.ts). Falha aberta para
 * a lista padrao: nunca quebra a pagina.
 */
export const getTamanhosGrade = cache(async (): Promise<string[]> => {
  try {
    const { data } = await createAdminClient().from("tenant_branding").select("branding_tokens").maybeSingle();
    return tamanhosDaEmpresa(data?.branding_tokens ?? null);
  } catch (err) {
    console.error("getTamanhosGrade:", err);
    return [...TAMANHOS_PADRAO];
  }
});
