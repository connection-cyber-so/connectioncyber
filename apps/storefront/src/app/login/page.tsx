import type { Metadata } from "next";
import { LoginForm } from "@/components/login/LoginForm";
import { CamadasFundo } from "@/components/FundoRotativo";

export const metadata: Metadata = {
  title: "Entrar",
  description: "Entrar na sua conta.",
};

export default function LoginPage() {
  // 19/11/2026: fundo rotativo (3 fotos) atras do cartao de vidro.
  return (
    <div className="fundo-rotativo fundo-ate-rodape" style={{ minHeight: "calc(100vh - 110px)" }}>
      <CamadasFundo />
      <LoginForm />
    </div>
  );
}
