// M55-G3 · Financeiro da Connection Cyber e painel da loja: contratos estáticos.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (p) => readFileSync(new URL(`../${p}`, import.meta.url), 'utf8');
const nav = read('src/components/SidebarNav.tsx');
const contas = read('src/app/(painel)/contas/page.tsx');
const contratos = read('src/app/(painel)/contas/contratos/page.tsx');
const loja = read('src/app/(painel)/loja-admin/page.tsx');
const actions = read('src/features/cc-finance/actions.ts');
const service = read('src/features/cc-finance/service.ts');
const financeiroDemo = read('src/app/(painel)/financeiro/page.tsx');

test('rotas novas registradas no menu', () => {
  for (const href of ['/contas', '/contas/contratos', '/loja-admin']) assert.match(nav, new RegExp(`href: '${href}'`));
});

test('as três telas checam admin antes de ler dados', () => {
  for (const page of [contas, contratos, loja]) assert.match(page, /if \(!\(await ehAdmin\(supabase\)\)\) return <SemPermissao \/>/);
  assert.match(service, /rpc\('cc_eh_admin'\)/);
});

test('baixa, estorno, cancelamento e geração só pelas funções da 0071', () => {
  assert.match(actions, /rpc\('cc_fin_baixar_titulo'/);
  assert.match(actions, /rpc\('cc_fin_alterar_status'/);
  assert.match(actions, /rpc\('cc_fin_gerar_titulos'/);
  assert.doesNotMatch(actions, /from\('cc_fin_titulos'\)\s*\.update/);
  assert.doesNotMatch(actions, /\.delete\(/);
});

test('actions validam com zod e usam o cliente da sessão, sem service role', () => {
  assert.match(actions, /^'use server';/);
  assert.match(actions, /from 'zod'/);
  assert.doesNotMatch(actions + service, /service_role|SERVICE_ROLE/);
  assert.doesNotMatch(actions, /created_by|tenant_id/);
});

test('erro do banco não vaza para a tela', () => {
  assert.match(actions, /'Não foi possível salvar\. Tente de novo\.'/);
  assert.doesNotMatch(actions, /error:\s*error\.message/);
});

test('painel da loja só lê pelas funções loja_painel_*', () => {
  assert.match(service, /rpc\('loja_painel_assinaturas'\)/);
  assert.match(service, /rpc\('loja_painel_pagamentos'/);
  assert.doesNotMatch(service, /from\('loja_/);
});

test('o demo /financeiro continua sem Supabase', () => {
  assert.doesNotMatch(financeiroDemo, /cc-finance|cc_fin_/);
});
