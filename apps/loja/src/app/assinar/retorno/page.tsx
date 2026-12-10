import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { nomeDoPlano, type PlanoId } from "@/data/catalogo";
import { exigirLogin } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { AtualizarSozinho } from "./atualizar-sozinho";
import s from "../assinar.module.css";

export const metadata: Metadata = {
  title: "Confirmando pagamento",
};

// Volta do checkout. Nao libera nada pela URL: so mostra o status que o webhook gravou (L4).
export default function Retorno() {
  return (
    <main className={`envelope ${s.pagina}`}>
      <Suspense fallback={<p className={s.carregando}>Carregando</p>}>
        <Conteudo />
      </Suspense>
    </main>
  );
}

async function Conteudo() {
  await exigirLogin("/assinar/retorno");
  // RLS: a pessoa so enxerga as proprias assinaturas.
  const supabase = await criarClienteServidor();
  const { data: assinatura } = await supabase
    .from("loja_subscriptions")
    .select("plan, status")
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (assinatura?.status === "authorized") {
    return (
      <>
        <h1 className={s.titulo}>Pagamento confirmado</h1>
        <p className={s.alertaOk}>
          Sua assinatura do plano {nomeDoPlano(assinatura.plan as PlanoId)} está ativa. A gente
          libera o acesso aos produtos e avisa você por e-mail.
        </p>
        <Link href="/minhas-compras" className={s.botao}>
          Ver minhas compras
        </Link>
      </>
    );
  }

  return (
    <>
      <h1 className={s.titulo}>Confirmando seu pagamento</h1>
      <p className={s.nota}>
        Estamos esperando a confirmação do Mercado Pago. Esta página se atualiza sozinha.
      </p>
      <AtualizarSozinho />
    </>
  );
}
