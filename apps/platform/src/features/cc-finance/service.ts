// M55-G3 · Leituras do financeiro da Connection Cyber e do painel da loja.
// Sempre com o cliente da sessão (RLS): só o papel admin enxerga cc_fin_*;
// as funções loja_painel_* recusam quem não é admin (sem_permissao).
import type { SupabaseClient } from '@supabase/supabase-js';
import { somarMeses } from './format';
import type { Contrato, LojaAssinatura, LojaPagamento, Titulo } from './types';

const COLUNAS_TITULO =
  'id,tipo,contrato_id,competencia,contraparte,descricao,categoria,vencimento,valor_cents,forma,status,pago_em,valor_pago_cents,observacao';

export async function ehAdmin(supabase: SupabaseClient): Promise<boolean> {
  const { data, error } = await supabase.rpc('cc_eh_admin');
  if (error) return false;
  return data === true;
}

export async function listarTitulosDoMes(supabase: SupabaseClient, mes: string): Promise<Titulo[]> {
  const { data, error } = await supabase
    .from('cc_fin_titulos')
    .select(COLUNAS_TITULO)
    .gte('vencimento', `${mes}-01`)
    .lt('vencimento', `${somarMeses(mes, 1)}-01`)
    .order('vencimento')
    .order('contraparte');
  if (error) throw new Error(error.message);
  return (data ?? []) as Titulo[];
}

export async function listarAtrasados(supabase: SupabaseClient, hoje: string): Promise<Titulo[]> {
  const { data, error } = await supabase
    .from('cc_fin_titulos')
    .select(COLUNAS_TITULO)
    .eq('status', 'aberto')
    .lt('vencimento', hoje)
    .order('vencimento');
  if (error) throw new Error(error.message);
  return (data ?? []) as Titulo[];
}

export async function listarContratos(supabase: SupabaseClient): Promise<Contrato[]> {
  const { data, error } = await supabase
    .from('cc_fin_contratos')
    .select('id,tipo,tenant_id,contraparte,documento,descricao,dia_vencimento,forma,inicio,fim,ativo,observacao,cc_fin_contrato_valores(vigente_desde,valor_cents)')
    .order('tipo')
    .order('contraparte');
  if (error) throw new Error(error.message);
  return (data ?? []) as Contrato[];
}

// Valor que vale no mês (YYYY-MM) e o próximo reajuste já agendado, se houver.
export function valorNoMes(valores: { vigente_desde: string; valor_cents: number }[], mes: string) {
  const ordenados = [...valores].sort((a, b) => a.vigente_desde.localeCompare(b.vigente_desde));
  const inicioMes = `${mes}-01`;
  const atual = ordenados.filter((v) => v.vigente_desde <= inicioMes).at(-1) ?? null;
  const proximo = ordenados.find((v) => v.vigente_desde > inicioMes) ?? null;
  return { atual, proximo };
}

export async function listarAssinaturasLoja(supabase: SupabaseClient): Promise<LojaAssinatura[]> {
  const { data, error } = await supabase.rpc('loja_painel_assinaturas');
  if (error) throw new Error(error.message);
  return (data ?? []) as LojaAssinatura[];
}

export async function listarPagamentosLoja(supabase: SupabaseClient, desde: string): Promise<LojaPagamento[]> {
  const { data, error } = await supabase.rpc('loja_painel_pagamentos', { p_desde: desde });
  if (error) throw new Error(error.message);
  return (data ?? []) as LojaPagamento[];
}
