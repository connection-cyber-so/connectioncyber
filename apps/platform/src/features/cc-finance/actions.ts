'use server';

// M55-G3 · Escritas do financeiro da Connection Cyber.
// Cliente da sessão (RLS + funções security definer que exigem papel admin).
// Baixa, estorno, cancelamento e geração do mês só pelas funções da 0071
// (com trilha em cc_fin_eventos); a tabela de títulos não aceita UPDATE direto.
import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';
import { centavos } from './format';
import { FORMAS } from './types';

export type AcaoState = { error: string | null; ok: string | null };

const ERROS: Record<string, string> = {
  sem_permissao: 'Só administradores podem mexer no financeiro.',
  data_futura: 'A data do pagamento não pode ser no futuro.',
  titulo_nao_aberto: 'Esse título não está em aberto.',
  motivo_obrigatorio: 'Informe o motivo (mínimo 3 letras).',
  acao_invalida: 'Essa mudança não vale para a situação atual do título.',
  titulo_inexistente: 'Título não encontrado.',
  dados_invalidos: 'Dados inválidos.',
  'row-level security': 'Só administradores podem mexer no financeiro.',
  duplicate: 'Já existe um valor com essa data de início.',
};

function falha(mensagem: string): AcaoState {
  const chave = Object.keys(ERROS).find((k) => mensagem.includes(k));
  return { error: chave ? ERROS[chave] : 'Não foi possível salvar. Tente de novo.', ok: null };
}

function revalidar() {
  revalidatePath('/contas');
  revalidatePath('/contas/contratos');
}

const data = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Data inválida.');
const mes = z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/, 'Mês inválido.');
const id = z.string().uuid('Registro inválido.');
const dinheiro = z
  .string()
  .transform((v, ctx) => {
    const c = centavos(v);
    if (c === null) ctx.addIssue({ code: 'custom', message: 'Valor inválido. Use, por exemplo, 130,00.' });
    return c ?? 0;
  });
const tipo = z.enum(['receber', 'pagar']);
const forma = z.enum(FORMAS);
const texto = (min: number, max: number, rotulo: string) =>
  z.string().trim().min(min, `${rotulo}: mínimo ${min} letras.`).max(max, `${rotulo}: máximo ${max} letras.`);
const opcional = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .transform((v) => (v === '' ? null : v));

function campos(fd: FormData, nomes: string[]) {
  return Object.fromEntries(nomes.map((n) => [n, String(fd.get(n) ?? '')]));
}

function primeiroErro(e: z.ZodError): AcaoState {
  return { error: e.issues[0]?.message ?? 'Dados inválidos.', ok: null };
}

export async function gerarTitulosAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z.object({ mes }).safeParse(campos(fd, ['mes']));
  if (!p.success) return primeiroErro(p.error);
  const supabase = await createClient();
  const { data: criados, error } = await supabase.rpc('cc_fin_gerar_titulos', { p_competencia: `${p.data.mes}-01` });
  if (error) return falha(error.message);
  revalidar();
  return { error: null, ok: criados ? `${criados} título(s) criado(s).` : 'Nada novo: as mensalidades do mês já existiam.' };
}

export async function baixarTituloAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z.object({ id, pago_em: data, valor: dinheiro, forma }).safeParse(campos(fd, ['id', 'pago_em', 'valor', 'forma']));
  if (!p.success) return primeiroErro(p.error);
  const supabase = await createClient();
  const { error } = await supabase.rpc('cc_fin_baixar_titulo', {
    p_titulo: p.data.id,
    p_pago_em: p.data.pago_em,
    p_valor_cents: p.data.valor,
    p_forma: p.data.forma,
  });
  if (error) return falha(error.message);
  revalidar();
  return { error: null, ok: 'Baixa registrada.' };
}

export async function alterarStatusAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z
    .object({ id, acao: z.enum(['estornar', 'cancelar', 'reabrir']), motivo: texto(3, 300, 'Motivo') })
    .safeParse(campos(fd, ['id', 'acao', 'motivo']));
  if (!p.success) return primeiroErro(p.error);
  const supabase = await createClient();
  const { error } = await supabase.rpc('cc_fin_alterar_status', { p_titulo: p.data.id, p_acao: p.data.acao, p_motivo: p.data.motivo });
  if (error) return falha(error.message);
  revalidar();
  return { error: null, ok: 'Situação atualizada.' };
}

export async function criarTituloAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z
    .object({
      tipo,
      contraparte: texto(2, 160, 'Nome'),
      descricao: texto(2, 160, 'Descrição'),
      categoria: opcional(60),
      vencimento: data,
      valor: dinheiro,
      forma,
      observacao: opcional(500),
    })
    .safeParse(campos(fd, ['tipo', 'contraparte', 'descricao', 'categoria', 'vencimento', 'valor', 'forma', 'observacao']));
  if (!p.success) return primeiroErro(p.error);
  const { valor, ...resto } = p.data;
  const supabase = await createClient();
  const { error } = await supabase.from('cc_fin_titulos').insert({ ...resto, valor_cents: valor });
  if (error) return falha(error.message);
  revalidar();
  return { error: null, ok: 'Lançamento criado.' };
}

export async function criarContratoAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z
    .object({
      tipo,
      contraparte: texto(2, 160, 'Nome'),
      documento: z
        .string()
        .transform((v) => v.replace(/\D/g, ''))
        .refine((v) => v === '' || v.length === 11 || v.length === 14, 'CPF ou CNPJ inválido.')
        .transform((v) => (v === '' ? null : v)),
      descricao: texto(2, 160, 'Descrição'),
      dia_vencimento: z.coerce.number().int().min(1, 'Dia entre 1 e 31.').max(31, 'Dia entre 1 e 31.'),
      forma,
      inicio: data,
      valor: dinheiro,
      observacao: opcional(500),
    })
    .safeParse(campos(fd, ['tipo', 'contraparte', 'documento', 'descricao', 'dia_vencimento', 'forma', 'inicio', 'valor', 'observacao']));
  if (!p.success) return primeiroErro(p.error);
  const { valor, ...contrato } = p.data;
  const supabase = await createClient();
  const { data: novo, error } = await supabase.from('cc_fin_contratos').insert(contrato).select('id').single();
  if (error || !novo) return falha(error?.message ?? '');
  const { error: erroValor } = await supabase
    .from('cc_fin_contrato_valores')
    .insert({ contrato_id: novo.id, vigente_desde: `${contrato.inicio.slice(0, 7)}-01`, valor_cents: valor });
  if (erroValor) return { error: 'Contrato criado, mas o valor não foi salvo. Lance o valor em "Reajuste".', ok: null };
  revalidar();
  return { error: null, ok: 'Contrato criado.' };
}

export async function reajustarContratoAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z.object({ id, a_partir: mes, valor: dinheiro }).safeParse(campos(fd, ['id', 'a_partir', 'valor']));
  if (!p.success) return primeiroErro(p.error);
  const supabase = await createClient();
  const { error } = await supabase
    .from('cc_fin_contrato_valores')
    .insert({ contrato_id: p.data.id, vigente_desde: `${p.data.a_partir}-01`, valor_cents: p.data.valor });
  if (error) return falha(error.message);
  revalidar();
  return { error: null, ok: 'Novo valor agendado.' };
}

export async function encerrarContratoAction(_: AcaoState, fd: FormData): Promise<AcaoState> {
  const p = z.object({ id, fim: data }).safeParse(campos(fd, ['id', 'fim']));
  if (!p.success) return primeiroErro(p.error);
  const supabase = await createClient();
  const { data: linha, error } = await supabase
    .from('cc_fin_contratos')
    .update({ fim: p.data.fim })
    .eq('id', p.data.id)
    .select('id')
    .maybeSingle();
  if (error) return falha(error.message);
  if (!linha) return { error: 'Contrato não encontrado ou sem permissão.', ok: null };
  revalidar();
  return { error: null, ok: 'Contrato encerrado nessa data.' };
}
