// M55-G3 · Tipos das tabelas cc_fin_* (migration 0071) e do painel da loja.
export type Tipo = 'receber' | 'pagar';
export type StatusTitulo = 'aberto' | 'pago' | 'cancelado';
export const FORMAS = ['boleto', 'pix', 'cartao', 'transferencia', 'debito', 'dinheiro', 'outro'] as const;
export type Forma = (typeof FORMAS)[number];

export type Titulo = {
  id: string;
  tipo: Tipo;
  contrato_id: string | null;
  competencia: string | null;
  contraparte: string;
  descricao: string;
  categoria: string | null;
  vencimento: string;
  valor_cents: number;
  forma: Forma;
  status: StatusTitulo;
  pago_em: string | null;
  valor_pago_cents: number | null;
  observacao: string | null;
};

export type ValorVigente = { vigente_desde: string; valor_cents: number };

export type Contrato = {
  id: string;
  tipo: Tipo;
  tenant_id: string | null;
  contraparte: string;
  documento: string | null;
  descricao: string;
  dia_vencimento: number;
  forma: Forma;
  inicio: string;
  fim: string | null;
  ativo: boolean;
  observacao: string | null;
  cc_fin_contrato_valores: ValorVigente[];
};

export type LojaAssinatura = {
  id: string;
  cliente: string;
  email: string;
  plan: string;
  cycle: string;
  amount_cents: number;
  status: string;
  paid_until: string | null;
  next_payment_date: string | null;
  created_at: string;
};

export type LojaPagamento = {
  payment_id: string;
  cliente: string;
  email: string;
  status: string;
  amount_cents: number;
  paid_at: string | null;
  created_at: string;
};
