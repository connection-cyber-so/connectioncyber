import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import { sair } from "@/actions/auth/sair";
import { nomeDoPlano, nomeDoProduto, type PlanoId } from "@/data/catalogo";
import { exigirLogin, primeiroNome } from "@/lib/auth/sessao";
import {
  dataBR,
  periodoPagoValido,
  precisaTrocarCartao,
  reais,
  rotuloAssinatura,
  rotuloPagamento,
} from "@/lib/assinatura/regras";
import { agoraDaRequisicao } from "@/lib/hora";
import { URL_ASSINATURAS_MP } from "@/lib/mercadopago/cliente";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { FormCancelar } from "./form-cancelar";
import c from "../conta.module.css";
import s from "./compras.module.css";

export const metadata: Metadata = { title: "Minhas compras" };

type Assinatura = {
  id: string;
  plan: string;
  cycle: string;
  amount_cents: number;
  status: string;
  next_payment_date: string | null;
  paid_until: string | null;
  cancelled_at: string | null;
  created_at: string;
};
type Pagamento = {
  id: string;
  subscription_id: string | null;
  status: string;
  amount_cents: number;
  paid_at: string | null;
  created_at: string;
};
type Direito = {
  id: string;
  product_slug: string;
  status: string;
  valid_until: string | null;
};

// Area do assinante (passo 10): assinaturas, produtos liberados, pagamentos e cancelar.
// Tudo pelo cliente com a chave publica: o RLS so devolve as linhas da propria pessoa.
export default function MinhasCompras({ searchParams }: PageProps<"/minhas-compras">) {
  return (
    <Suspense fallback={<p className={c.carregando}>Carregando</p>}>
      <Conteudo searchParams={searchParams} />
    </Suspense>
  );
}

async function Conteudo({ searchParams }: Pick<PageProps<"/minhas-compras">, "searchParams">) {
  const perfil = await exigirLogin();
  const { senha, assinatura: aviso } = await searchParams;
  const nome = primeiroNome(perfil.full_name);

  const supabase = await criarClienteServidor();
  const [{ data: assinaturas }, { data: pagamentos }, { data: direitos }] = await Promise.all([
    supabase
      .from("loja_subscriptions")
      .select("id, plan, cycle, amount_cents, status, next_payment_date, paid_until, cancelled_at, created_at")
      .neq("status", "pending")
      .order("created_at", { ascending: false })
      .returns<Assinatura[]>(),
    supabase
      .from("loja_payments")
      .select("id, subscription_id, status, amount_cents, paid_at, created_at")
      .order("created_at", { ascending: false })
      .limit(24)
      .returns<Pagamento[]>(),
    supabase
      .from("loja_entitlements")
      .select("id, product_slug, status, valid_until")
      .eq("status", "ativo")
      .order("product_slug")
      .returns<Direito[]>(),
  ]);

  const agora = await agoraDaRequisicao();
  const produtosAtivos = (direitos ?? []).filter(
    (d) => d.valid_until == null || Date.parse(d.valid_until) > agora,
  );
  const listaAssinaturas = assinaturas ?? [];
  const listaPagamentos = pagamentos ?? [];
  const temAcessoPago = listaAssinaturas.some((a) => periodoPagoValido(a.paid_until, agora));

  return (
    <>
      <h1 className={c.titulo}>{nome ? `Olá, ${nome}` : "Sua conta"}</h1>
      <p className={c.apoio}>
        Conta <strong>{perfil.email}</strong>
      </p>

      {senha === "trocada" && (
        <p className={`${c.alertaOk} ${s.aviso}`} role="status">
          Senha nova salva.
        </p>
      )}
      {aviso === "cancelada" && (
        <p className={`${c.alertaOk} ${s.aviso}`} role="status">
          Assinatura cancelada. Nada mais será cobrado.
        </p>
      )}

      <section className={s.secao} aria-labelledby="t-assinaturas">
        <h2 id="t-assinaturas" className={s.subtitulo}>
          Assinatura
        </h2>
        {listaAssinaturas.length === 0 ? (
          <div className={s.vazio}>
            <p>Você ainda não tem assinatura.</p>
            <Link href="/#planos" className={c.link}>
              Ver os planos
            </Link>
          </div>
        ) : (
          listaAssinaturas.map((a) => {
            const ultimo = listaPagamentos.find((p) => p.subscription_id === a.id);
            const trocarCartao = precisaTrocarCartao(a.status, ultimo);
            const acessoAte = periodoPagoValido(a.paid_until, agora) ? dataBR(a.paid_until) : null;
            return (
              <article key={a.id} className={s.cartao}>
                <header className={s.cartaoTopo}>
                  <strong>Plano {nomeDoPlano(a.plan as PlanoId)}</strong>
                  <span className={s.selo} data-status={a.status}>
                    {rotuloAssinatura(a.status)}
                  </span>
                </header>
                <dl className={s.dados}>
                  <div>
                    <dt>Valor</dt>
                    <dd>
                      {reais.format(a.amount_cents / 100)} {a.cycle === "anual" ? "por ano" : "por mês"}
                    </dd>
                  </div>
                  {a.status === "authorized" && a.next_payment_date && (
                    <div>
                      <dt>Próxima cobrança</dt>
                      <dd>{dataBR(a.next_payment_date)}</dd>
                    </div>
                  )}
                  {acessoAte && (
                    <div>
                      <dt>Acesso pago até</dt>
                      <dd>{acessoAte}</dd>
                    </div>
                  )}
                  {a.status === "cancelled" && a.cancelled_at && (
                    <div>
                      <dt>Cancelada em</dt>
                      <dd>{dataBR(a.cancelled_at)}</dd>
                    </div>
                  )}
                </dl>

                {trocarCartao && (
                  <p className={`${c.alertaErro} ${s.aviso}`} role="alert">
                    A última cobrança não passou no cartão.{" "}
                    <a href={URL_ASSINATURAS_MP} target="_blank" rel="noopener noreferrer">
                      Trocar o cartão no Mercado Pago
                    </a>
                    . O Mercado Pago tenta de novo nos próximos dias.
                  </p>
                )}

                {(a.status === "authorized" || a.status === "paused") && (
                  <FormCancelar id={a.id} acessoAte={acessoAte} />
                )}
              </article>
            );
          })
        )}
      </section>

      <section className={s.secao} aria-labelledby="t-produtos">
        <h2 id="t-produtos" className={s.subtitulo}>
          Seus produtos
        </h2>
        {produtosAtivos.length > 0 ? (
          <ul className={s.lista}>
            {produtosAtivos.map((d) => (
              <li key={d.id}>
                <span>{nomeDoProduto(d.product_slug)}</span>
                <span className={s.discreto}>
                  {d.valid_until ? `até ${dataBR(d.valid_until)}` : "sem prazo"}
                </span>
              </li>
            ))}
          </ul>
        ) : temAcessoPago ? (
          <p className={s.vazio}>
            Pagamento confirmado. A gente está liberando seus produtos e avisa você por e-mail, em
            até 1 dia útil.
          </p>
        ) : (
          <p className={s.vazio}>Os produtos aparecem aqui depois do primeiro pagamento.</p>
        )}
      </section>

      {listaPagamentos.length > 0 && (
        <section className={s.secao} aria-labelledby="t-pagamentos">
          <h2 id="t-pagamentos" className={s.subtitulo}>
            Pagamentos
          </h2>
          <table className={s.tabela}>
            <thead>
              <tr>
                <th scope="col">Data</th>
                <th scope="col">Valor</th>
                <th scope="col">Situação</th>
              </tr>
            </thead>
            <tbody>
              {listaPagamentos.map((p) => (
                <tr key={p.id}>
                  <td>{dataBR(p.paid_at ?? p.created_at)}</td>
                  <td>{reais.format(p.amount_cents / 100)}</td>
                  <td>{rotuloPagamento(p.status)}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className={s.discreto}>
            Reembolso do primeiro pagamento em até 7 dias corridos: é só responder o e-mail de
            confirmação ou escrever para o suporte.
          </p>
        </section>
      )}

      <div className={c.rodape}>
        {perfil.role === "admin" && (
          <Link href="/admin" className={c.link}>
            Painel do admin
          </Link>
        )}
        <form action={sair}>
          <button type="submit" className={c.botao}>
            Sair
          </button>
        </form>
      </div>
    </>
  );
}
