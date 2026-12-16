import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { cookies } from "next/headers";
import { comEscopoDaEmpresa } from "@/lib/escopo-empresa";
import { getCurrentTenantId } from "@/lib/tenant";

type CookieToSet = {
  name: string;
  value: string;
  options: CookieOptions;
};

// Preso à empresa do endereço (M56-G2, lib/escopo-empresa.ts).
export function createClient() {
  const cookieStore = cookies();

  const cliente = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll();
        },
        setAll(cookiesToSet: CookieToSet[]) {
          try {
            cookiesToSet.forEach(({ name, value, options }) =>
              cookieStore.set(name, value, options)
            );
          } catch {
            // chamado de um Server Component — ignorado se houver middleware
            // atualizando a sessão.
          }
        },
      },
    }
  );
  return comEscopoDaEmpresa(cliente, getCurrentTenantId());
}
