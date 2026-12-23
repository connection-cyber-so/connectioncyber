import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { CadastroBasicoForm } from "@/components/checkout/CadastroBasicoForm";
import { CamadasFundo } from "@/components/FundoRotativo";

export const dynamic = "force-dynamic";
// M56: o nome da loja entra pelo template do layout (getMarca).
export const metadata: Metadata = { title: "Criar minha conta" };

// Criar conta sem compra (19/12/2026, NDP 6f9996d). Aberta pelo botao "Criar
// minha conta" do Esqueci a senha. Usa o mesmo cadastro do checkout (Auth +
// customers da empresa atual) e volta para /conta. Quem ja esta logado vai
// direto para a conta.
// 20/12/2026 (NDP 7524266 e 2bd3f7e): fundo rotativo e cartao de vidro, iguais
// ao /login, com a foto encostando no rodape.
export default async function CriarContaPage() {
  const supabase = createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) redirect("/conta");
  return (
    <div className="fundo-rotativo fundo-ate-rodape" style={{ minHeight: "calc(100vh - 110px)" }}>
      <CamadasFundo />
      <CadastroBasicoForm origem="conta" />
    </div>
  );
}
