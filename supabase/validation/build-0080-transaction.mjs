// Gera o pacote manual da 0080 (M56 SYNC-NDP-02) para o SQL Editor do TESTE.
// Uso (na raiz do repo): node supabase/validation/build-0080-transaction.mjs <AAAAMMDD-HHMM>
// Ordem: preflight -> 0080 (sem begin/commit próprios) -> verificação numa tabela temporária
// -> erro se alguma checagem falhar -> linha '0080' no histórico do CLI -> commit -> resultado.
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';

const carimbo = process.argv[2];
if (!/^\d{8}-\d{4}$/.test(carimbo ?? '')) {
  console.error('uso: node supabase/validation/build-0080-transaction.mjs AAAAMMDD-HHMM');
  process.exit(1);
}

const fontes = {
  preflight: 'supabase/preflight/0080_m56_sync_ndp_email_cliente_preflight.sql',
  migration: 'supabase/migrations/0080_m56_sync_ndp_email_cliente.sql',
  verificacao: 'supabase/verification/m56_0080_post_apply.sql',
};
const ler = (p) => readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const sha = (p) => createHash('sha256').update(readFileSync(p)).digest('hex');

// preflight: só o bloco de checagens (a consulta informativa do fim fica de fora)
const preflightCompleto = ler(fontes.preflight);
const corte = preflightCompleto.indexOf('-- Para conferir antes');
if (corte < 0) throw new Error('marcador "-- Para conferir antes" não achado no preflight');
const preflight = preflightCompleto.slice(0, corte).trimEnd();

// migration: tira o begin; e o commit; de nível de topo (linhas inteiras)
const linhas = ler(fontes.migration).split('\n');
const nBegin = linhas.filter((l) => l === 'begin;').length;
const nCommit = linhas.filter((l) => l === 'commit;').length;
if (nBegin !== 1 || nCommit !== 1) throw new Error(`esperava 1 begin; e 1 commit; (achou ${nBegin} e ${nCommit})`);
const migration = linhas.filter((l) => l !== 'begin;' && l !== 'commit;').join('\n').trimEnd();

const verificacao = ler(fontes.verificacao).trimEnd().replace(/;\s*$/, '');

const barra = '-- ' + '='.repeat(86);
const bloco = (titulo) => `${barra}\n-- ${titulo}\n${barra}`;

const saida = `-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 SYNC-NDP-02: migration 0080 (NDP 0064: cliente de e-mail com contas, chave do master,
-- pastas e regras), numa transação só.
-- Gerado por supabase\\validation\\build-0080-transaction.mjs a partir dos arquivos abaixo
-- (SHA-256). Não editar à mão: gerar de novo.
-- Ordem: preflight -> 0080 -> verificação. Se qualquer parte falhar, dá erro e NADA fica gravado.
-- Rodar uma vez só. Se rodar de novo, o preflight recusa (0080 já aplicada) e nada muda.
-- Resultado esperado no fim: 1 linha, migration 0080, checagens 12, ok 12, falhas 0.
--
-- SHA-256 ${sha(fontes.preflight)}  ${fontes.preflight.replaceAll('/', '\\')}
-- SHA-256 ${sha(fontes.migration)}  ${fontes.migration.replaceAll('/', '\\')}
-- SHA-256 ${sha(fontes.verificacao)}  ${fontes.verificacao.replaceAll('/', '\\')}

begin;
create temp table sync02_verificacao (migration text, checagem text, ok boolean) on commit preserve rows;

${bloco('preflight 0080')}
${preflight}

${bloco('migration 0080')}
${migration}

${bloco('verificação 0080')}
insert into sync02_verificacao (migration, checagem, ok)
select '0080', x.checagem, x.ok from (
${verificacao}
) x;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from sync02_verificacao where ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0080 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- histórico do CLI (supabase migration list): registra 0080 como aplicada
do $$
begin
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    insert into supabase_migrations.schema_migrations (version, name)
    values ('0080', 'm56_sync_ndp_email_cliente')
    on conflict (version) do nothing;
  end if;
end;
$$;

commit;

-- Resultado (a única tabela que o SQL Editor mostra)
select migration,
       count(*) as checagens,
       count(*) filter (where ok) as ok,
       count(*) filter (where ok is not true) as falhas
  from sync02_verificacao
 group by migration;
`;

const destino = `supabase/sql-manual/${carimbo}-m56-sync-ndp-02-0080.sql`;
writeFileSync(destino, saida);
console.log(`${destino}  sha256 ${createHash('sha256').update(readFileSync(destino)).digest('hex')}`);
