// M55-G4: o site repassa /loja para a loja (apps/loja, basePath /loja) e mostra o link "Loja".
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

const ler = (p) => readFile(new URL(`../${p}`, import.meta.url), 'utf8');

test('next.config repassa /loja e /loja/* para LOJA_URL, so quando ela existe', async () => {
  const cfg = await ler('next.config.js');
  assert.match(cfg, /process\.env\.LOJA_URL/);
  assert.match(cfg, /if \(!loja\) return \[\];/);
  assert.match(cfg, /source: '\/loja', destination: `\$\{loja\}\/loja`/);
  assert.match(cfg, /source: '\/loja\/:path\+', destination: `\$\{loja\}\/loja\/:path\+`/);
});

test('a CSP do site nao vale para /loja e continua valendo para o resto', async () => {
  const cfg = await ler('next.config.js');
  assert.match(cfg, /source: '\/:path\(\(\?!loja\(\?:\/\|\$\)\)\.\*\)', headers: securityHeaders/);
  const re = /^\/((?!loja(?:\/|$)).*)$/;
  for (const p of ['/', '/sobre', '/lojas', '/lojinha', '/membros/x']) assert.ok(re.test(p), p);
  for (const p of ['/loja', '/loja/', '/loja/assinar']) assert.ok(!re.test(p), p);
});

test('menu tem Loja e usa <a> comum para a outra zona', async () => {
  const rotas = await ler('src/config/routes.ts');
  assert.match(rotas, /loja: '\/loja'/);
  assert.match(rotas, /\{ key: 'loja', labelKey: 'nav\.store' \}/);
  for (const comp of ['src/components/Header.tsx', 'src/components/Footer.tsx']) {
    const src = await ler(comp);
    assert.match(src, /ehOutraZona\(/, comp);
  }
});

test('rotulo da Loja nos tres idiomas', async () => {
  const esperado = { 'pt-BR': 'Loja', 'en-US': 'Store', 'es-419': 'Tienda' };
  for (const [loc, txt] of Object.entries(esperado)) {
    const d = JSON.parse(await ler(`src/i18n/${loc}.json`));
    assert.equal(d.nav.store, txt, loc);
  }
});
