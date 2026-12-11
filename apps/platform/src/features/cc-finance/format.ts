// M55-G3 · Formatação do financeiro da Connection Cyber (contas a pagar/receber).
// Datas em texto 'YYYY-MM-DD' (sem fuso) e valores em centavos.

const brlFmt = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });

export function brl(cents: number | null | undefined): string {
  return brlFmt.format((cents ?? 0) / 100);
}

export function dataBR(iso: string | null | undefined): string {
  if (!iso) return '—';
  const [a, m, d] = iso.slice(0, 10).split('-');
  return `${d}/${m}/${a}`;
}

// Hoje em São Paulo, no formato YYYY-MM-DD.
export function hojeSP(): string {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Sao_Paulo' }).format(new Date());
}

export function mesValido(mes: string | undefined): mes is string {
  return typeof mes === 'string' && /^\d{4}-(0[1-9]|1[0-2])$/.test(mes);
}

export function somarMeses(mes: string, n: number): string {
  const [a, m] = mes.split('-').map(Number);
  const total = a * 12 + (m - 1) + n;
  return `${Math.floor(total / 12)}-${String((total % 12) + 1).padStart(2, '0')}`;
}

const MESES = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

export function mesExtenso(mes: string): string {
  const [a, m] = mes.split('-').map(Number);
  return `${MESES[m - 1]} de ${a}`;
}

// "1.234,56", "130,00", "130" ou "130.5" -> centavos inteiros; inválido -> null.
export function centavos(texto: string): number | null {
  const limpo = texto.trim().replace(/^R\$\s*/, '');
  if (!/^\d{1,3}(\.\d{3})*(,\d{1,2})?$|^\d+([.,]\d{1,2})?$/.test(limpo)) return null;
  // "1.234" (milhar sem centavos) vale mil e duzentos e trinta e quatro; "130.5" vale 130,50.
  const normal = limpo.includes(',')
    ? limpo.replace(/\./g, '').replace(',', '.')
    : /\.\d{3}$/.test(limpo)
      ? limpo.replace(/\./g, '')
      : limpo;
  const valor = Math.round(Number(normal) * 100);
  return Number.isFinite(valor) && valor > 0 ? valor : null;
}

export function reais(cents: number): string {
  return (cents / 100).toFixed(2).replace('.', ',');
}
