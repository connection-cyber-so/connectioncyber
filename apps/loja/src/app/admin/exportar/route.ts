import { NextResponse, type NextRequest } from "next/server";
import { nomeDoPlano, type PlanoId } from "@/data/catalogo";
import { obterSessao } from "@/lib/auth/sessao";
import { csvNotaFiscal, dataBR, limitesDoMes, type LinhaNota } from "@/lib/assinatura/regras";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";

// Lista mensal para a nota fiscal manual (L7): pagamentos aprovados no mes, em CSV.
// Quem nao e admin recebe 404, igual a pagina do painel.
export async function GET(request: NextRequest) {
  const { perfil } = await obterSessao();
  if (perfil?.role !== "admin") return new NextResponse(null, { status: 404 });

  const mes = request.nextUrl.searchParams.get("mes") ?? "";
  const limites = limitesDoMes(mes);
  if (!limites) return NextResponse.json({ erro: "mes_invalido" }, { status: 400 });
  if (!adminConfigurado()) return NextResponse.json({ erro: "sem_chave" }, { status: 500 });

  const db = criarClienteAdmin();
  const { data: pagamentos, error } = await db
    .from("loja_payments")
    .select("payment_id, owner_user_id, subscription_id, amount_cents, paid_at")
    .eq("status", "approved")
    .gte("paid_at", limites.inicio)
    .lt("paid_at", limites.fim)
    .order("paid_at");
  if (error) return NextResponse.json({ erro: "consulta" }, { status: 500 });

  const lista = pagamentos ?? [];
  const donos = [...new Set(lista.map((p) => p.owner_user_id))];
  const subsIds = [...new Set(lista.map((p) => p.subscription_id).filter(Boolean))] as string[];
  const [{ data: perfis }, { data: subs }] = await Promise.all([
    donos.length
      ? db.from("users").select("id, full_name:nome, email").in("id", donos)
      : Promise.resolve({ data: [] as { id: string; full_name: string; email: string }[] }),
    subsIds.length
      ? db.from("loja_subscriptions").select("id, plan, cycle").in("id", subsIds)
      : Promise.resolve({ data: [] as { id: string; plan: string; cycle: string }[] }),
  ]);
  const pessoa = new Map((perfis ?? []).map((p) => [p.id, p]));
  const sub = new Map((subs ?? []).map((x) => [x.id, x]));

  const linhas: LinhaNota[] = lista.map((p) => {
    const quem = pessoa.get(p.owner_user_id);
    const s = p.subscription_id ? sub.get(p.subscription_id) : undefined;
    return {
      data: dataBR(p.paid_at),
      nome: quem?.full_name ?? "",
      email: quem?.email ?? "",
      plano: s ? nomeDoPlano(s.plan as PlanoId) : "",
      ciclo: s?.cycle ?? "",
      valorCentavos: p.amount_cents,
      pagamentoId: p.payment_id,
    };
  });

  return new NextResponse(csvNotaFiscal(linhas), {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="nota-fiscal-${mes}.csv"`,
      "Cache-Control": "no-store",
    },
  });
}
