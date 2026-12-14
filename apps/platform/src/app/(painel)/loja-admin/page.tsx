import { createClient } from '@/lib/supabase/server';
import { AbasFinanceiro, SemPermissao } from '@/features/cc-finance/components/Campos';
import { brl, dataBR, hojeSP } from '@/features/cc-finance/format';
import { ehAdmin, listarAssinaturasLoja, listarPagamentosLoja } from '@/features/cc-finance/service';

export const dynamic = 'force-dynamic';

const STATUS_ASSINATURA: Record<string, string> = {
  pending: 'Aguardando pagamento',
  authorized: 'Ativa',
  paused: 'Pausada',
  cancelled: 'Cancelada',
};
const STATUS_PAGAMENTO: Record<string, string> = {
  approved: 'Aprovado',
  pending: 'Pendente',
  in_process: 'Em análise',
  rejected: 'Recusado',
  refunded: 'Estornado',
  charged_back: 'Contestado',
  cancelled: 'Cancelado',
};

// M55-G3 · Visão da loja (connectioncyber.com.br/loja) para o admin: assinaturas e pagamentos
// do Mercado Pago. Só leitura; o acesso do cliente nasce do webhook (apps/loja).
export default async function LojaAdminPage() {
  const supabase = await createClient();
  if (!(await ehAdmin(supabase))) return <SemPermissao />;
  const hoje = hojeSP();
  const [ano, m, d] = hoje.split('-').map(Number);
  const desde = new Date(Date.UTC(ano, m - 1, d - 90)).toISOString().slice(0, 10);
  const [assinaturas, pagamentos] = await Promise.all([listarAssinaturasLoja(supabase), listarPagamentosLoja(supabase, desde)]);
  const ativas = assinaturas.filter((a) => a.status === 'authorized');
  const receitaMensal = ativas.reduce((s, a) => s + (a.cycle === 'anual' ? Math.round(a.amount_cents / 12) : a.amount_cents), 0);
  const aprovados90 = pagamentos.filter((p) => p.status === 'approved').reduce((s, p) => s + p.amount_cents, 0);

  return (
    <>
      <div className="pf-page-header">
        <div>
          <p className="pf-eyebrow">Financeiro da Connection Cyber</p>
          <h1>Loja: assinaturas e pagamentos</h1>
          <p>Vendas feitas em connectioncyber.com.br/loja, pagas pelo Mercado Pago.</p>
        </div>
      </div>
      <AbasFinanceiro atual="loja" />

      <div className="pf-grid-3 cc-fin-cards">
        <div className="pf-stat-card">
          <h2>Assinaturas ativas</h2>
          <strong>{ativas.length}</strong>
          <p>{assinaturas.length} no total</p>
        </div>
        <div className="pf-stat-card">
          <h2>Receita mensal da loja</h2>
          <strong>{brl(receitaMensal)}</strong>
          <p>Planos anuais divididos por 12</p>
        </div>
        <div className="pf-stat-card">
          <h2>Recebido em 90 dias</h2>
          <strong>{brl(aprovados90)}</strong>
          <p>{pagamentos.filter((p) => p.status === 'approved').length} pagamento(s) aprovado(s)</p>
        </div>
      </div>

      <div className="pf-content-card">
        <h2>Assinaturas</h2>
        {assinaturas.length === 0 ? (
          <p className="pf-empty">Nenhuma assinatura ainda.</p>
        ) : (
          <div className="pf-identity-table-wrap">
            <table className="pf-identity-table cc-fin-tabela">
              <thead>
                <tr>
                  <th>Cliente</th>
                  <th>Plano</th>
                  <th>Valor</th>
                  <th>Situação</th>
                  <th>Pago até</th>
                  <th>Próxima cobrança</th>
                </tr>
              </thead>
              <tbody>
                {assinaturas.map((a) => (
                  <tr key={a.id}>
                    <td>
                      {a.cliente}
                      <small>{a.email}</small>
                    </td>
                    <td>
                      {a.plan}
                      <small>{a.cycle}</small>
                    </td>
                    <td>{brl(a.amount_cents)}</td>
                    <td>
                      <span className={a.status === 'authorized' ? 'pf-pill cc-pill-pago' : 'pf-pill'}>
                        {STATUS_ASSINATURA[a.status] ?? a.status}
                      </span>
                    </td>
                    <td>{dataBR(a.paid_until)}</td>
                    <td>{dataBR(a.next_payment_date)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <div className="pf-content-card">
        <h2>Pagamentos dos últimos 90 dias</h2>
        {pagamentos.length === 0 ? (
          <p className="pf-empty">Nenhum pagamento no período.</p>
        ) : (
          <div className="pf-identity-table-wrap">
            <table className="pf-identity-table cc-fin-tabela">
              <thead>
                <tr>
                  <th>Data</th>
                  <th>Cliente</th>
                  <th>Valor</th>
                  <th>Situação</th>
                  <th>ID Mercado Pago</th>
                </tr>
              </thead>
              <tbody>
                {pagamentos.map((p) => (
                  <tr key={p.payment_id}>
                    <td>{dataBR(p.paid_at ?? p.created_at)}</td>
                    <td>
                      {p.cliente}
                      <small>{p.email}</small>
                    </td>
                    <td>{brl(p.amount_cents)}</td>
                    <td>
                      <span className={p.status === 'approved' ? 'pf-pill cc-pill-pago' : 'pf-pill'}>
                        {STATUS_PAGAMENTO[p.status] ?? p.status}
                      </span>
                    </td>
                    <td>{p.payment_id}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </>
  );
}
