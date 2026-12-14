import { createClient } from '@/lib/supabase/server';
import { criarContratoAction, encerrarContratoAction, reajustarContratoAction } from '@/features/cc-finance/actions';
import { Gaveta } from '@/features/cc-finance/components/Gaveta';
import { AbasFinanceiro, rotuloForma, SelectForma, SemPermissao } from '@/features/cc-finance/components/Campos';
import { brl, dataBR, hojeSP, somarMeses } from '@/features/cc-finance/format';
import { ehAdmin, listarContratos, valorNoMes } from '@/features/cc-finance/service';
import type { Contrato } from '@/features/cc-finance/types';

export const dynamic = 'force-dynamic';

function documentoFmt(d: string | null): string {
  if (!d) return '';
  if (d.length === 14) return d.replace(/^(\d{2})(\d{3})(\d{3})(\d{4})(\d{2})$/, '$1.$2.$3/$4-$5');
  return d.replace(/^(\d{3})(\d{3})(\d{3})(\d{2})$/, '$1.$2.$3-$4');
}

// M55-G3 · Contratos recorrentes da Connection Cyber (mensalidades a receber e contas fixas a pagar).
export default async function ContratosPage() {
  const hoje = hojeSP();
  const mes = hoje.slice(0, 7);
  const supabase = await createClient();
  if (!(await ehAdmin(supabase))) return <SemPermissao />;
  const contratos = await listarContratos(supabase);
  const ativos = contratos.filter((c) => !c.fim || c.fim >= hoje);
  const mrr = ativos
    .filter((c) => c.tipo === 'receber')
    .reduce((s, c) => s + (valorNoMes(c.cc_fin_contrato_valores, mes).atual?.valor_cents ?? 0), 0);
  const fixos = ativos
    .filter((c) => c.tipo === 'pagar')
    .reduce((s, c) => s + (valorNoMes(c.cc_fin_contrato_valores, mes).atual?.valor_cents ?? 0), 0);

  return (
    <>
      <div className="pf-page-header">
        <div>
          <p className="pf-eyebrow">Financeiro da Connection Cyber</p>
          <h1>Contratos e mensalidades</h1>
          <p>Cada contrato gera um título por mês. Reajuste = novo valor a partir de um mês.</p>
        </div>
      </div>
      <AbasFinanceiro atual="contratos" />

      <div className="pf-grid-3 cc-fin-cards">
        <div className="pf-stat-card">
          <h2>Receita mensal (este mês)</h2>
          <strong>{brl(mrr)}</strong>
          <p>{ativos.filter((c) => c.tipo === 'receber').length} contrato(s) a receber ativos</p>
        </div>
        <div className="pf-stat-card">
          <h2>Custos fixos (este mês)</h2>
          <strong>{brl(fixos)}</strong>
          <p>{ativos.filter((c) => c.tipo === 'pagar').length} contrato(s) a pagar ativos</p>
        </div>
        <div className="pf-stat-card">
          <h2>Resultado previsto</h2>
          <strong>{brl(mrr - fixos)}</strong>
          <p>Receita menos custos fixos</p>
        </div>
      </div>

      <TabelaContratos titulo="A receber (clientes)" contratos={contratos.filter((c) => c.tipo === 'receber')} mes={mes} hoje={hoje} />
      <TabelaContratos titulo="A pagar (custos fixos)" contratos={contratos.filter((c) => c.tipo === 'pagar')} mes={mes} hoje={hoje} />

      <div className="pf-content-card">
        <h2>Novo contrato</h2>
        <p className="pf-muted">Cliente com mensalidade ou custo fixo mensal (internet, contador, ferramentas).</p>
        <Gaveta abrir="+ Novo contrato" titulo="Novo contrato" acao={criarContratoAction} rotulo="Criar contrato">
          <div className="cc-fin-grade">
            <div className="pf-field">
              <label htmlFor="c-tipo">Tipo</label>
              <select id="c-tipo" name="tipo" defaultValue="receber">
                <option value="receber">A receber (cliente)</option>
                <option value="pagar">A pagar (custo fixo)</option>
              </select>
            </div>
            <div className="pf-field">
              <label htmlFor="c-contraparte">Nome</label>
              <input id="c-contraparte" name="contraparte" required minLength={2} maxLength={160} />
            </div>
            <div className="pf-field">
              <label htmlFor="c-documento">CPF ou CNPJ</label>
              <input id="c-documento" name="documento" inputMode="numeric" placeholder="só números" />
            </div>
            <div className="pf-field">
              <label htmlFor="c-descricao">Descrição</label>
              <input id="c-descricao" name="descricao" required defaultValue="Mensalidade" maxLength={160} />
            </div>
            <div className="pf-field">
              <label htmlFor="c-dia">Dia do vencimento</label>
              <input id="c-dia" name="dia_vencimento" type="number" min={1} max={31} required defaultValue={21} />
            </div>
            <div className="pf-field">
              <label htmlFor="c-inicio">Início</label>
              <input id="c-inicio" name="inicio" type="date" required defaultValue={hoje} />
            </div>
            <div className="pf-field">
              <label htmlFor="c-valor">Valor mensal (R$)</label>
              <input id="c-valor" name="valor" required inputMode="decimal" placeholder="120,00" />
            </div>
            <div className="pf-field">
              <label htmlFor="c-forma">Forma</label>
              <SelectForma id="c-forma" />
            </div>
            <div className="pf-field">
              <label htmlFor="c-observacao">Observação (email, telefone)</label>
              <input id="c-observacao" name="observacao" maxLength={500} />
            </div>
          </div>
        </Gaveta>
      </div>
    </>
  );
}

function TabelaContratos({ titulo, contratos, mes, hoje }: { titulo: string; contratos: Contrato[]; mes: string; hoje: string }) {
  return (
    <div className="pf-content-card">
      <h2>
        {titulo} <span className="pf-muted">({contratos.length})</span>
      </h2>
      {contratos.length === 0 ? (
        <p className="pf-empty">Nenhum contrato.</p>
      ) : (
        <div className="pf-identity-table-wrap">
          <table className="pf-identity-table cc-fin-tabela">
            <thead>
              <tr>
                <th>Nome</th>
                <th>Dia</th>
                <th>Valor hoje</th>
                <th>Próximo valor</th>
                <th>Vigência</th>
                <th>Ações</th>
              </tr>
            </thead>
            <tbody>
              {contratos.map((c) => {
                const { atual, proximo } = valorNoMes(c.cc_fin_contrato_valores, mes);
                const encerrado = c.fim !== null && c.fim < hoje;
                return (
                  <tr key={c.id} className={encerrado ? 'cc-fin-encerrado' : undefined}>
                    <td>
                      {c.contraparte}
                      <small>
                        {documentoFmt(c.documento)} · {c.descricao} · {rotuloForma(c.forma)}
                      </small>
                      {c.observacao && <small>{c.observacao}</small>}
                    </td>
                    <td>{c.dia_vencimento}</td>
                    <td>{atual ? brl(atual.valor_cents) : '—'}</td>
                    <td>{proximo ? `${brl(proximo.valor_cents)} a partir de ${dataBR(proximo.vigente_desde).slice(3)}` : '—'}</td>
                    <td>
                      {dataBR(c.inicio)}
                      <small>{c.fim ? `até ${dataBR(c.fim)}` : 'sem data de fim'}</small>
                    </td>
                    <td>
                      <Gaveta abrir="Reajuste" acao={reajustarContratoAction} rotulo="Agendar" pequeno>
                        <input type="hidden" name="id" value={c.id} />
                        <input name="a_partir" type="month" required defaultValue={somarMeses(mes, 1)} aria-label="A partir do mês" />
                        <input name="valor" required inputMode="decimal" placeholder="130,00" size={8} aria-label="Novo valor" />
                      </Gaveta>
                      {!c.fim && (
                        <Gaveta abrir="Encerrar" acao={encerrarContratoAction} rotulo="Encerrar contrato" pequeno secundario>
                          <input type="hidden" name="id" value={c.id} />
                          <input name="fim" type="date" required defaultValue={hoje} aria-label="Último dia do contrato" />
                        </Gaveta>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
