import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { CadastroBasicoForm } from "@/components/checkout/CadastroBasicoForm";

export const dynamic = "force-dynamic";
// M56: o nome da loja entra pelo template do layout (getMarca).
export const metadata: Metadata = { title: "Criar minha conta" };

// Criar conta sem compra (19/12/2026, NDP 6f9996d). Aberta pelo botao "Criar
// minha conta" do Esqueci a senha. Usa o mesmo cadastro do checkout (Auth +
// customers da empresa atual) e volta para /conta. Quem ja esta logado vai
// direto para a conta.
export default async function CriarContaPage() {
  const supabase = createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) redirect("/conta");
  return <CadastroBasicoForm origem="conta" />;
}
