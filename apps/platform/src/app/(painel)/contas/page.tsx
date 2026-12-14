import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import {
  alterarStatusAction,
  baixarTituloAction,
  criarTituloAction,
  gerarTitulosAction,
} from '@/features/cc-finance/actions';
import { AcaoForm } from '@/features/cc-finance/components/AcaoForm';
import { Gaveta } from '@/features/cc-finance/components/Gaveta';
import { AbasFinanceiro, rotuloForma, SelectForma, SemPermissao } from '@/features/cc-finance/components/Campos';
import { brl, dataBR, hojeSP, mesExtenso, mesValido, reais, somarMeses } from '@/features/cc-finance/format';
import { ehAdmin, listarAtrasados, listarTitulosDoMes } from '@/features/cc-finance/service';
import type { Tipo, Titulo } from '@/features/cc-finance/types';

export const dynamic = 'force-dynamic';

// M55-G3 · Contas a receber e a pagar da própria Connection Cyber (não dos tenants).
// Rota nova de propósito: /financeiro é o demo do ERP e não pode usar Supabase (testes m18).
export default async function ContasPage({ searchParams }: { searchParams: Promise<{ mes?: string }> }) {
  const params = await searchParams;
  const hoje = hojeSP();
  const mes = mesValido(params.mes) ? params.mes : hoje.slice(0, 7);
  const supabase = await createClient();
  if (!(await ehAdmin(supabase))) return <SemPermissao />;

  const [titulos, atrasados] = await Promise.all([listarTitulosDoMes(supabase, mes), listarAtrasados(supabase, hoje)]);
  const soma = (lista: Titulo[], f: (t: Titulo) => boolean, campo: 'valor_cents' | 'valor_pago_cents' = 'valor_cents') =>
    lista.filter(f).reduce((s, t) => s + (t[campo] ?? 0), 0);
  const receberAberto = soma(titulos, (t) => t.tipo === 'receber' && t.status === 'aberto');
  const recebido = soma(titulos, (t) => t.tipo === 'receber' && t.status === 'pago', 'valor_pago_cents');
  const pagarAberto = soma(titulos, (t) => t.tipo === 'pagar' && t.status === 'aberto');
  const atrasoReceber = atrasados.filter((t) => t.tipo === 'receber');

  return (
    <>
      <div className="pf-page-header">
        <div>
          <p className="pf-eyebrow">Financeiro da Connection Cyber</p>
          <h1>Contas de {mesExtenso(mes)}</h1>
          <p>Mensalidades dos clientes, contas a pagar e baixas. Vencimento no dia do contrato ou no próximo dia útil.</p>
        </div>
      </div>
      <AbasFinanceiro atual="contas" />

      <div className="cc-fin-mesnav">
        <Link className="pf-button pf-button-secondary" href={`/contas?mes=${somarMeses(mes, -1)}`}>
          ◂ {mesExtenso(somarMeses(mes, -1))}
        </Link>
        <Link className="pf-button pf-button-secondary" href={`/contas?mes=${somarMeses(mes, 1)}`}>
          {mesExtenso(somarMeses(mes, 1))} ▸
        </Link>
      </div>

      <div className="pf-grid-3 cc-fin-cards">
        <div className="pf-stat-card">
          <h2>A receber no mês</h2>
          <strong>{brl(receberAberto)}</strong>
          <p>{titulos.filter((t) => t.tipo === 'receber' && t.status === 'aberto').length} título(s) em aberto</p>
        </div>
        <div className="pf-stat-card">
          <h2>Recebido no mês</h2>
          <strong>{brl(recebido)}</strong>
          <p>{titulos.filter((t) => t.tipo === 'receber' && t.status === 'pago').length} baixa(s)</p>
        </div>
        <div className="pf-stat-card">
          <h2>A pagar no mês</h2>
          <strong>{brl(pagarAberto)}</strong>
          <p>{titulos.filter((t) => t.tipo === 'pagar' && t.status === 'aberto').length} conta(s) em aberto</p>
        </div>
        <div className="pf-stat-card">
          <h2>Em atraso (todos os meses)</h2>
          <strong>{brl(soma(atrasoReceber, () => true))}</strong>
          <p>{atrasoReceber.length} cliente(s) a receber · {atrasados.length - atrasoReceber.length} conta(s) a pagar</p>
        </div>
      </div>

      <div className="pf-content-card">
        <h2>Gerar mensalidades de {mesExtenso(mes)}</h2>
        <p className="pf-muted">Cria um título para cada contrato ativo no mês. Rodar de novo não duplica.</p>
        <AcaoForm acao={gerarTitulosAction} rotulo="Gerar mensalidades" linha>
          <input type="hidden" name="mes" value={mes} />
        </AcaoForm>
      </div>

      <TabelaTitulos titulo="A receber" tipo="receber" titulos={titulos} hoje={hoje} />
      <TabelaTitulos titulo="A pagar" tipo="pagar" titulos={titulos} hoje={hoje} />

      <div className="pf-content-card">
        <h2>Lançamento avulso</h2>
        <p className="pf-muted">Conta a pagar (fornecedor, imposto, ferramenta) ou receita extra fora dos contratos.</p>
        <Gaveta abrir="+ Novo lançamento" titulo="Novo lançamento avulso" acao={criarTituloAction} rotulo="Criar lançamento">
          <div className="cc-fin-grade">
            <div className="pf-field">
              <label htmlFor="n-tipo">Tipo</label>
              <select id="n-tipo" name="tipo" defaultValue="pagar">
                <option value="pagar">A pagar</option>
                <option value="receber">A receber</option>
              </select>
            </div>
            <div className="pf-field">
              <label htmlFor="n-contraparte">Fornecedor ou cliente</label>
              <input id="n-contraparte" name="contraparte" required minLength={2} maxLength={160} placeholder="Ex.: Vercel" />
            </div>
            <div className="pf-field">
              <label htmlFor="n-descricao">Descrição</label>
              <input id="n-descricao" name="descricao" required minLength={2} maxLength={160} placeholder="Ex.: Plano Pro de janeiro" />
            </div>
            <div className="pf-field">
              <label htmlFor="n-categoria">Categoria</label>
              <input id="n-categoria" name="categoria" maxLength={60} placeholder="Ex.: Infraestrutura" />
            </div>
            <div className="pf-field">
              <label htmlFor="n-vencimento">Vencimento</label>
              <input id="n-vencimento" name="vencimento" type="date" required defaultValue={hoje} />
            </div>
            <div className="pf-field">
              <label htmlFor="n-valor">Valor (R$)</label>
              <input id="n-valor" name="valor" required inputMode="decimal" placeholder="130,00" />
            </div>
            <div className="pf-field">
              <label htmlFor="n-forma">Forma</label>
              <SelectForma id="n-forma" />
            </div>
            <div className="pf-field">
              <label htmlFor="n-observacao">Observação</label>
              <input id="n-observacao" name="observacao" maxLength={500} />
            </div>
          </div>
        </Gaveta>
      </div>
    </>
  );
}

function Situacao({ t, hoje }: { t: Titulo; hoje: string }) {
  if (t.status === 'pago') return <span className="pf-pill cc-pill-pago">Pago {dataBR(t.pago_em)}</span>;
  if (t.status === 'cancelado') return <span className="pf-pill">Cancelado</span>;
  if (t.vencimento < hoje) return <span className="pf-pill cc-pill-atraso">Atrasado</span>;
  return <span className="pf-pill cc-pill-aberto">Em aberto</span>;
}

function TabelaTitulos({ titulo, tipo, titulos, hoje }: { titulo: string; tipo: Tipo; titulos: Titulo[]; hoje: string }) {
  const lista = titulos.filter((t) => t.tipo === tipo);
  return (
    <div className="pf-content-card">
      <h2>
        {titulo} <span className="pf-muted">({lista.length})</span>
      </h2>
      {lista.length === 0 ? (
        <p className="pf-empty">Nada neste mês.</p>
      ) : (
        <div className="pf-identity-table-wrap">
          <table className="pf-identity-table cc-fin-tabela">
            <thead>
              <tr>
                <th>Vencimento</th>
                <th>{tipo === 'receber' ? 'Cliente' : 'Fornecedor'}</th>
                <th>Valor</th>
                <th>Situação</th>
                <th>Ações</th>
              </tr>
            </thead>
            <tbody>
              {lista.map((t) => (
                <tr key={t.id}>
                  <td>{dataBR(t.vencimento)}</td>
                  <td>
                    {t.contraparte}
                    <small>
                      {t.descricao}
                      {t.categoria ? ` · ${t.categoria}` : ''} · {rotuloForma(t.forma)}
                    </small>
                  </td>
                  <td>
                    {brl(t.valor_cents)}
                    {t.status === 'pago' && t.valor_pago_cents !== t.valor_cents && <small>pago {brl(t.valor_pago_cents)}</small>}
                  </td>
                  <td>
                    <Situacao t={t} hoje={hoje} />
                  </td>
                  <td>
                    <AcoesTitulo t={t} hoje={hoje} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}

function AcoesTitulo({ t, hoje }: { t: Titulo; hoje: string }) {
  if (t.status === 'aberto') {
    return (
      <>
        <AcaoForm acao={baixarTituloAction} rotulo={t.tipo === 'receber' ? 'Recebi' : 'Paguei'} linha>
          <input type="hidden" name="id" value={t.id} />
          <input name="pago_em" type="date" defaultValue={hoje} max={hoje} required aria-label="Data do pagamento" />
          <input name="valor" defaultValue={reais(t.valor_cents)} inputMode="decimal" required size={8} aria-label="Valor pago" />
          <SelectForma padrao={t.forma} />
        </AcaoForm>
        <MudarSituacao id={t.id} acao="cancelar" rotulo="Cancelar título" />
      </>
    );
  }
  if (t.status === 'pago') return <MudarSituacao id={t.id} acao="estornar" rotulo="Desfazer baixa" />;
  return <MudarSituacao id={t.id} acao="reabrir" rotulo="Reabrir" />;
}

function MudarSituacao({ id, acao, rotulo }: { id: string; acao: 'cancelar' | 'estornar' | 'reabrir'; rotulo: string }) {
  return (
    <Gaveta abrir={rotulo} acao={alterarStatusAction} rotulo="Confirmar" pequeno secundario>
      <input type="hidden" name="id" value={id} />
      <input type="hidden" name="acao" value={acao} />
      <input name="motivo" required minLength={3} maxLength={300} placeholder="Motivo" aria-label="Motivo" />
    </Gaveta>
  );
}
