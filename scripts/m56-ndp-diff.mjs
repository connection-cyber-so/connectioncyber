#!/usr/bin/env node
// M56 - comparação NDP -> ConnectionCyber (só leitura na NDP).
//
// Lê o marco em docs/m56/NDP-BASE.md (ndp_codigo, ndp_migration) e compara com
// o origin/staging da Nuvem de Papel. Nunca grava na pasta da NDP; com --fetch
// (e no modo --hook) roda só `git fetch origin staging`, que atualiza a ref
// remota e não mexe em arquivo nem no ramo de trabalho.
//
// Uso:
//   node scripts/m56-ndp-diff.mjs            relatório em markdown na tela
//   node scripts/m56-ndp-diff.mjs --fetch    idem, buscando antes o GitHub
//   node scripts/m56-ndp-diff.mjs --hook     aviso curto em JSON (SessionStart)
// Pasta da NDP: variável NDP_DIR (padrão abaixo). Marco: variável NDP_BASE
// (padrão docs/m56/NDP-BASE.md; outro arquivo só para teste).
//
// Avisos de divergência (opção 1, 19/12/2026): migration nova da NDP que cita
// uma tabela de `vigiar_tabela:` e commit novo da NDP que mexe num arquivo da
// tabela "Arquivos que divergem da NDP de propósito" saem destacados.

import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..");
const NDP_DIR = process.env.NDP_DIR || "F:/newproject/nuvem-de-papel/nuvem-de-papel-staging";
const REF = "origin/staging";
const args = new Set(process.argv.slice(2));
const modoHook = args.has("--hook");
const BASE = process.env.NDP_BASE || join(RAIZ, "docs/m56/NDP-BASE.md");

function git(...a) {
  return execFileSync("git", ["--no-optional-locks", "-C", NDP_DIR, ...a], {
    encoding: "utf8",
    stdio: ["ignore", "pipe", "ignore"],
    timeout: 15000,
  }).trim();
}

export function lerMarco(texto) {
  const codigo = /^ndp_codigo:\s*([0-9a-f]{7,40})\s*$/m.exec(texto)?.[1];
  const migration = /^ndp_migration:\s*(\d{4})\s*$/m.exec(texto)?.[1];
  if (!codigo || !migration) throw new Error("NDP-BASE.md sem as linhas ndp_codigo/ndp_migration");
  return { codigo, migration };
}

export function migrationsNovas(nomes, ultima) {
  return nomes
    .filter((n) => /^\d{4}_.+\.sql$/.test(n) && n.slice(0, 4) > ultima)
    .sort();
}

// Tabelas (`vigiar_tabela: nome`) e arquivos (1a coluna da tabela "Arquivos que
// divergem", relativos a apps/storefront/src/ = src/ na NDP) que divergem da NDP.
export function lerVigiados(texto) {
  const tabelas = [...texto.matchAll(/^vigiar_tabela:\s*([a-z_][a-z0-9_]*)\s*$/gm)].map((m) => m[1]);
  const secao = /^## Arquivos que divergem[^\n]*\n([\s\S]*?)(?=^## |(?![\s\S]))/m.exec(texto)?.[1] ?? "";
  const arquivos = [];
  for (const linha of secao.split("\n")) {
    if (!linha.startsWith("|")) continue;
    const celula = linha.split("|")[1] ?? "";
    for (const m of celula.matchAll(/`([^`]+)`/g)) {
      const caminho = m[1].trim().replace(/^\/+/, "");
      if (/\.(tsx?|mjs|js|css)$/.test(caminho) && !arquivos.includes(`src/${caminho}`)) arquivos.push(`src/${caminho}`);
    }
  }
  return { tabelas, arquivos };
}

// Migrations novas da NDP que citam uma tabela vigiada (nome inteiro, sem
// diferenciar maiúsculas). Prefere avisar demais a deixar passar.
export function migrationsQueTocam(migracoes, tabelas) {
  const avisos = [];
  for (const { nome, sql } of migracoes) {
    const achadas = tabelas.filter((t) => new RegExp(`(^|[^a-z0-9_])${t}([^a-z0-9_]|$)`, "i").test(sql));
    if (achadas.length) avisos.push({ nome, tabelas: achadas });
  }
  return avisos;
}

// Linhas de `git diff --name-status` (inclui renomeado R100\tvelho\tnovo) que
// mexem num arquivo que diverge de propósito.
export function arquivosQueTocam(linhas, arquivos) {
  return linhas.filter((l) => l.split("\t").slice(1).some((c) => arquivos.includes(c)));
}

function levantar() {
  const textoBase = readFileSync(BASE, "utf8");
  const marco = lerMarco(textoBase);
  const vigiados = lerVigiados(textoBase);
  if (!existsSync(NDP_DIR)) throw new Error(`pasta da NDP não encontrada: ${NDP_DIR}`);
  if (modoHook || args.has("--fetch")) {
    try { git("fetch", "--quiet", "origin", "staging"); } catch { /* sem rede: usa a ref local */ }
  }
  const alvo = git("rev-parse", "--short", REF);
  const dataAlvo = git("log", "-1", "--format=%ad", "--date=short", REF);
  const commits = git("log", "--no-merges", "--reverse", "--format=%h %ad %s", "--date=short", `${marco.codigo}..${REF}`)
    .split("\n").filter(Boolean);
  const migs = migrationsNovas(git("ls-tree", "--name-only", `${REF}:supabase/migrations`).split("\n"), marco.migration);
  const arquivos = git("diff", "--name-status", marco.codigo, REF).split("\n").filter(Boolean);
  const avisosBanco = migrationsQueTocam(
    migs.map((nome) => ({ nome, sql: git("show", `${REF}:supabase/migrations/${nome}`) })),
    vigiados.tabelas,
  );
  const avisosCodigo = arquivosQueTocam(arquivos, vigiados.arquivos);
  return { marco, alvo, dataAlvo, commits, migs, arquivos, avisosBanco, avisosCodigo };
}

function relatorio(r) {
  const src = r.arquivos.filter((l) => /\tsrc\//.test(l));
  const outros = r.arquivos.filter((l) => !/\tsrc\//.test(l) && !/\tsupabase\/migrations\//.test(l));
  const linhas = [
    `# Comparação NDP -> ConnectionCyber (${new Date().toISOString().slice(0, 10)})`,
    "",
    `- Marco: código \`${r.marco.codigo}\`, migrations até \`${r.marco.migration}\``,
    `- NDP agora: \`${REF}\` = \`${r.alvo}\` (${r.dataAlvo})`,
    `- Commits novos (sem merge): ${r.commits.length}`,
    `- Migrations novas: ${r.migs.length}`,
    `- Arquivos de src/ alterados: ${src.length}`,
    `- Avisos de divergência: ${r.avisosBanco.length} migration(s), ${r.avisosCodigo.length} arquivo(s)`,
    "",
    "## Avisos: mexe no que é só da M56 (ver NDP-BASE.md, seções de divergência)",
    ...(r.avisosBanco.length || r.avisosCodigo.length
      ? [
          ...r.avisosBanco.map((a) => `- BANCO ${a.nome}: cita ${a.tabelas.join(", ")}; manter o que é só nosso`),
          ...r.avisosCodigo.map((l) => `- CÓDIGO ${l.replace(/\t/g, " ")}: juntar à mão`),
        ]
      : ["- nenhum"]),
    "",
    "## Commits",
    ...r.commits.map((c) => `- ${c}`),
    "",
    "## Migrations novas",
    ...(r.migs.length ? r.migs.map((m) => `- ${m}`) : ["- nenhuma"]),
    "",
    "## src/",
    ...src.map((l) => `- ${l.replace("\t", " ")}`),
    "",
    "## Outros arquivos",
    ...outros.map((l) => `- ${l.replace("\t", " ")}`),
  ];
  return linhas.join("\n");
}

function principal() {
  try {
    const r = levantar();
    if (modoHook) {
      if (!r.commits.length && !r.migs.length) return;
      const msg =
        `NDP com mudanças não trazidas para a M56: ${r.commits.length} commit(s) e ${r.migs.length} migration(s) ` +
        `desde o marco ${r.marco.codigo} (NDP agora ${r.alvo}, ${r.dataAlvo}). ` +
        (r.avisosBanco.length || r.avisosCodigo.length
          ? `ATENÇÃO: ${r.avisosBanco.length} migration(s) e ${r.avisosCodigo.length} arquivo(s) mexem no que é só da M56 (tamanho, fotos 0 a 5). `
          : "") +
        "Rode `node scripts/m56-ndp-diff.mjs` e veja docs/m56/NDP-BASE.md antes de abrir a próxima fase.";
      process.stdout.write(JSON.stringify({
        systemMessage: msg,
        hookSpecificOutput: { hookEventName: "SessionStart", additionalContext: msg },
      }));
      return;
    }
    console.log(relatorio(r));
  } catch (e) {
    if (modoHook) return; // o aviso nunca trava a abertura da sessão
    console.error(`m56-ndp-diff: ${e.message}`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && resolve(fileURLToPath(import.meta.url)) === resolve(process.argv[1])) principal();
