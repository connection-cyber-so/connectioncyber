import { Suspense } from "react";
import { nomeDoPlano, nomeDoProduto, produtos, type PlanoId } from "@/data/catalogo";
import { exigirAdmin } from "@/lib/auth/sessao";
import {
  dataBR,
  limitesDoMes,
  mesAtual,
  mrrCentavos,
  periodoPagoValido,
  reais,
  rotuloAssinatura,
  textoDoMotivo,
} from "@/lib/assinatura/regras";
import { agoraDaRequisicao } from "@/lib/hora";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";
import { BotaoLiberarPlano, FormConceder, FormRevogar } from "./formularios";
import s from "./admin.module.css";
import { comBase } from "@/lib/base";

// Painel do admin (passo 10, L3 e L7). So entra quem tem role = 'admin' no banco.
// Le pelo cliente com a chave secreta, depois de conferir o papel (o RLS nao da acesso a admin).
export default function Admin() {
  return (
    <Suspense fallback={<p className={s.discreto}>Carregando o painel</p>}>
      <Painel />
    </Suspense>
  );
}

type Sub = {
  id: string;
  owner_user_id: string;
  plan: string;
  cycle: string;
  amount_cents: number;
  status: string;
  paid_until: string | null;
  cancelled_at: string | null;
  created_at: string;
};

async function Painel() {
  await exigirAdmin();
  if (!adminConfigurado()) {
    return <p className={s.erro}>SUPABASE_SECRET_KEY ausente no servidor: o painel não lê o banco.</p>;
  }

  const agora = await agoraDaRequisicao();
  const mes = mesAtual(agora);
  const limites = limitesDoMes(mes)!;
  const db = criarClienteAdmin();

  const [subsR, pendentesR, direitosR, pagosMesR, motivosR] = await Promise.all([
    db
      .from("loja_subscriptions")
      .select("id, owner_user_id, plan, cycle, amount_cents, status, paid_until, cancelled_at, created_at")
      .neq("status", "pending")
      .order("created_at", { ascending: false })
      .limit(200)
      .returns<Sub[]>(),
    db.from("loja_subscriptions").select("id", { count: "exact", head: true }).eq("status", "pending"),
    db
      .from("loja_entitlements")
      .select("id, owner_user_id, product_slug, origin, origin_id, valid_until, reason")
      .eq("status", "ativo")
      .order("created_at", { ascending: false })
      .limit(300),
    db
      .from("loja_payments")
      .select("amount_cents")
      .eq("status", "approved")
      .gte("paid_at", limites.inicio)
      .lt("paid_at", limites.fim),
    db
      .from("loja_audit_logs")
      .select("after")
      .eq("action", "assinatura.cancelada_pelo_cliente")
      .gte("created_at", limites.inicio)
      .lt("created_at", limites.fim),
  ]);

  const subs = subsR.data ?? [];
  const direitos = direitosR.data ?? [];

  // Nome e e-mail de quem aparece nas listas.
  const donos = [...new Set([...subs.map((x) => x.owner_user_id), ...direitos.map((d) => d.owner_user_id)])];
  const { data: perfis } = donos.length
    ? await db.from("users").select("id, full_name:nome, email").in("id", donos)
    : { data: [] as { id: string; full_name: string; email: string }[] };
  const pessoa = new Map((perfis ?? []).map((p) => [p.id, p]));
  const quem = (id: string) => {
    const p = pessoa.get(id);
    return p ? (p.full_name ? `${p.full_name} (${p.email})` : p.email) : id.slice(0, 8);
  };

  const ativas = subs.filter((x) => x.status === "authorized");
  const canceladasMes = subs.filter(
    (x) => x.cancelled_at != null && Date.parse(x.cancelled_at) >= Date.parse(limites.inicio),
  ).length;
  const receitaMes = (pagosMesR.data ?? []).reduce((t, p) => t + p.amount_cents, 0);
  const motivos = new Map<string, number>();
  for (const linha of motivosR.data ?? []) {
    const m = (linha.after as { motivo?: string } | null)?.motivo ?? "sem motivo";
    motivos.set(m, (motivos.get(m) ?? 0) + 1);
  }
  const liberadosPorSub = new Map<string, number>();
  for (const d of direitos) {
    if (d.origin === "assinatura" && d.origin_id) {
      liberadosPorSub.set(d.origin_id, (liberadosPorSub.get(d.origin_id) ?? 0) + 1);
    }
  }

  return (
    <>
      <h1 className={s.titulo}>Painel do admin</h1>

      <section className={s.metricas} aria-label="Números do mês">
        <div>
          <span>Receita recorrente (MRR)</span>
          <strong>{reais.format(mrrCentavos(subs) / 100)}</strong>
        </div>
        <div>
          <span>Assinantes ativos</span>
          <strong>{ativas.length}</strong>
        </div>
        <div>
          <span>Recebido em {mes.split("-").reverse().join("/")}</span>
          <strong>{reais.format(receitaMes / 100)}</strong>
        </div>
        <div>
          <span>Cancelamentos no mês</span>
          <strong>{canceladasMes}</strong>
        </div>
      </section>
      {motivos.size > 0 && (
        <p className={s.discreto}>
          Motivos de cancelamento no mês:{" "}
          {[...motivos.entries()].map(([m, n]) => `${textoDoMotivo(m)} (${n})`).join(", ")}
        </p>
      )}

      <section className={s.secao} aria-labelledby="t-assinaturas">
        <h2 id="t-assinaturas" className={s.subtitulo}>
          Assinaturas
        </h2>
        <p className={s.discreto}>
          {pendentesR.count ?? 0} checkout(s) aberto(s) sem pagamento não aparecem aqui.
        </p>
        <div className={s.rolagem}>
          <table className={s.tabela}>
            <thead>
              <tr>
                <th scope="col">Cliente</th>
                <th scope="col">Plano</th>
                <th scope="col">Situação</th>
                <th scope="col">Pago até</th>
                <th scope="col">Produtos</th>
              </tr>
            </thead>
            <tbody>
              {subs.length === 0 && (
                <tr>
                  <td colSpan={5}>Nenhuma assinatura paga ainda.</td>
                </tr>
              )}
              {subs.map((x) => {
                const liberados = liberadosPorSub.get(x.id) ?? 0;
                return (
                  <tr key={x.id}>
                    <td>{quem(x.owner_user_id)}</td>
                    <td>
                      {nomeDoPlano(x.plan as PlanoId)} {x.cycle}
                      <br />
                      <span className={s.discreto}>{reais.format(x.amount_cents / 100)}</span>
                    </td>
                    <td>{rotuloAssinatura(x.status)}</td>
                    <td>{dataBR(x.paid_until) || "—"}</td>
                    <td>
                      {liberados} liberado(s)
                      {periodoPagoValido(x.paid_until, agora) && <BotaoLiberarPlano id={x.id} />}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </section>

      <section className={s.secao} aria-labelledby="t-liberar">
        <h2 id="t-liberar" className={s.subtitulo}>
          Liberar acesso avulso
        </h2>
        <FormConceder produtos={produtos.map((p) => ({ id: p.id, nome: p.nome }))} />
      </section>

      <section className={s.secao} aria-labelledby="t-acessos">
        <h2 id="t-acessos" className={s.subtitulo}>
          Acessos ativos
        </h2>
        <div className={s.rolagem}>
          <table className={s.tabela}>
            <thead>
              <tr>
                <th scope="col">Cliente</th>
                <th scope="col">Produto</th>
                <th scope="col">Origem</th>
                <th scope="col">Até</th>
                <th scope="col">Ação</th>
              </tr>
            </thead>
            <tbody>
              {direitos.length === 0 && (
                <tr>
                  <td colSpan={5}>Nenhum acesso liberado.</td>
                </tr>
              )}
              {direitos.map((d) => {
                const vencido = d.valid_until != null && Date.parse(d.valid_until) <= agora;
                return (
                  <tr key={d.id} className={vencido ? s.vencido : undefined}>
                    <td>{quem(d.owner_user_id)}</td>
                    <td>{nomeDoProduto(d.product_slug)}</td>
                    <td>
                      {d.origin}
                      {d.reason && <span className={s.discreto}> · {d.reason}</span>}
                    </td>
                    <td>{d.valid_until ? `${dataBR(d.valid_until)}${vencido ? " (vencido)" : ""}` : "sem prazo"}</td>
                    <td>
                      <FormRevogar id={d.id} />
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </section>

      <section className={s.secao} aria-labelledby="t-nota">
        <h2 id="t-nota" className={s.subtitulo}>
          Lista para nota fiscal
        </h2>
        <form action={comBase("/admin/exportar")} method="get" className={s.inline}>
          <label>
            <span className={s.discreto}>Mês </span>
            <input type="month" name="mes" defaultValue={mes} required />
          </label>
          <button type="submit" className={s.botaoPequeno}>
            Baixar CSV
          </button>
        </form>
        <p className={s.discreto}>
          Pagamentos aprovados no mês (horário de Brasília). Abre no Excel. O CPF não fica na loja
          (D9): pegue no painel do Mercado Pago quando a nota pedir.
        </p>
      </section>
    </>
  );
}
