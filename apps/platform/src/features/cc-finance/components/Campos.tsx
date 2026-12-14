// M55-G3 · Pedaços de formulário reaproveitados nas telas do financeiro.
import Link from 'next/link';
import { FORMAS, type Forma } from '../types';

const ROTULO_FORMA: Record<Forma, string> = {
  boleto: 'Boleto',
  pix: 'Pix',
  cartao: 'Cartão',
  transferencia: 'Transferência',
  debito: 'Débito automático',
  dinheiro: 'Dinheiro',
  outro: 'Outro',
};

export function rotuloForma(forma: string): string {
  return ROTULO_FORMA[forma as Forma] ?? forma;
}

export function SelectForma({ padrao = 'boleto', id }: { padrao?: string; id?: string }) {
  return (
    <select name="forma" id={id} defaultValue={padrao} aria-label="Forma de pagamento">
      {FORMAS.map((f) => (
        <option key={f} value={f}>
          {ROTULO_FORMA[f]}
        </option>
      ))}
    </select>
  );
}

export function SemPermissao() {
  return (
    <div className="pf-content-card">
      <p className="pf-notice">Só administradores veem o financeiro da Connection Cyber e a loja.</p>
      <Link href="/">Voltar ao início</Link>
    </div>
  );
}

export function AbasFinanceiro({ atual }: { atual: 'contas' | 'contratos' | 'loja' }) {
  const abas = [
    { chave: 'contas', href: '/contas', rotulo: 'Contas a receber e a pagar' },
    { chave: 'contratos', href: '/contas/contratos', rotulo: 'Contratos e mensalidades' },
    { chave: 'loja', href: '/loja-admin', rotulo: 'Loja' },
  ] as const;
  return (
    <nav className="cc-fin-abas" aria-label="Financeiro da Connection Cyber">
      {abas.map((a) => (
        <Link key={a.chave} href={a.href} aria-current={a.chave === atual ? 'page' : undefined}>
          {a.rotulo}
        </Link>
      ))}
    </nav>
  );
}
