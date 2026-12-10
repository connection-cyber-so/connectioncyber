import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { brl, centavosPorCobranca, planos } from "@/data/catalogo";
import { exigirLogin } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { FormPagar } from "./form-pagar";
import s from "./assinar.module.css";

export const metadata: Metadata = {
  title: "Resumo da assinatura",
};

export default function Assinar({ searchParams }: PageProps<"/assinar">) {
  return (
    <main className={`envelope ${s.pagina}`}>
      <Link href="/#planos" className={s.voltar}>
        Voltar aos planos
      </Link>
      <Suspense fallback={<p className={s.carregando}>Carregando resumo</p>}>
        <Resumo searchParams={searchParams} />
      </Suspense>
    </main>
  );
}

async function Resumo({ searchParams }: Pick<PageProps<"/assinar">, "searchParams">) {
  const { plano: planoId, ciclo: cicloParam } = await searchParams;
  const plano = planos.find((p) => p.id === planoId) ?? planos[0];
  const anual = cicloParam === "anual";
  // Mesma conta que o servidor usa para cobrar.
  const total = centavosPorCobranca(plano, anual ? "anual" : "mensal") / 100;
  // A conta nasce antes do pagamento (decisao L2). O proxy ja barra quem nao entrou.
  const perfil = await exigirLogin(`/assinar?plano=${plano.id}&ciclo=${anual ? "anual" : "mensal"}`);

  // Ja assina? Avisa antes de mostrar o botao (o servidor confere de novo ao clicar).
  // O RLS so mostra as assinaturas da propria pessoa.
  const supabase = await criarClienteServidor();
  const { count } = await supabase
    .from("loja_subscriptions")
    .select("id", { count: "exact", head: true })
    .eq("status", "authorized");
  if (count) {
    return (
      <>
        <h1 className={s.titulo}>Você já tem uma assinatura ativa</h1>
        <p className={s.alertaOk}>
          A conta {perfil.email} já assina um plano. Para ver os detalhes ou cancelar, abra{" "}
          <Link href="/minhas-compras">Minhas compras</Link>.
        </p>
      </>
    );
  }

  return (
    <>
      <h1 className={s.titulo}>Assinar o plano {plano.nome}</h1>

      <dl className={s.resumo}>
        <div>
          <dt>Conta</dt>
          <dd>{perfil.email}</dd>
        </div>
        <div>
          <dt>Plano</dt>
          <dd>{plano.nome}</dd>
        </div>
        <div>
          <dt>Pagamento</dt>
          <dd>{anual ? "Anual, 2 meses grátis" : "Mensal"}</dd>
        </div>
        <div>
          <dt>{anual ? "Total por ano" : "Total por mês"}</dt>
          <dd className={s.valor}>{brl.format(total)}</dd>
        </div>
      </dl>

      <FormPagar plano={plano.id} ciclo={anual ? "anual" : "mensal"} />
    </>
  );
}
