import "server-only";
import { createClient } from "@supabase/supabase-js";

// Unico arquivo que le SUPABASE_SECRET_KEY. Ignora o RLS: usar so no servidor,
// depois de conferir quem esta chamando (Server Action com login, ou webhook com HMAC valido).
export function adminConfigurado() {
  return Boolean(process.env.SUPABASE_SECRET_KEY);
}

export function criarClienteAdmin() {
  const chave = process.env.SUPABASE_SECRET_KEY;
  if (!chave) throw new Error("SUPABASE_SECRET_KEY ausente");
  return createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, chave, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
