# Rascunho da Ficha do projeto (NÃO GRAVADO no CLAUDE.md/AGENTS.md)

Montado em 12/12/2026 19:49. Falta o ok do Joaquim e 4 respostas (marcadas com `<?>`).
Perguntas em aberto:
1. Time da Vercel: o REGISTRO diz `connectioncyberso`, mas uma sessão anterior viu só o time `nuvem-de-papel`. Qual é o certo?
2. O projeto do site na Vercel se chama `connectioncyber`? A loja fica no projeto `portal-vendas`?
3. Qual é a URL do site de TESTE?
4. Qual é a organização do Supabase?

Com o ok: gravar o mesmo texto no `CLAUDE.md` e no `AGENTS.md` da pasta de staging, avisar o hub (`REGISTRO-AMBIENTES.md`: `ficha: FALTA` vira feita) e fazer commit só com "commit local".

---

```markdown
## Ficha do projeto

Atualizada em 2026-12-12. Fonte: REGISTRO-AMBIENTES.md e INVENTARIO-GERAL-2026-12-11.md (hub, 00.05), docs\retomada\retomada-20261212-1757.md, connectioncyber-docs\RETOMADA-M55-G6-2026-12-12.md, supabase\.temp\project-ref, git remote -v. Antes de qualquer SQL, link ou comando, escrever **Onde / Projeto / Ambiente / Banco** com os dados desta ficha.

**Pastas**

- Pasta de trabalho (TESTE): `F:\newproject\connectioncyber\connectioncyber-staging`
- Pasta de produção (só leitura para agentes): `F:\newproject\connectioncyber\connectioncyber`
- Primeiro comando de qualquer sequência: `Set-Location -LiteralPath "F:\newproject\connectioncyber\connectioncyber-staging"`

**Bancos (Supabase)**

| Banco | Ref / nome | Ambiente | Situação | Uso |
|---|---|---|---|---|
| Produção | `qfggetvashdxyuvlhihq` | **PRODUÇÃO** | ATIVO (plano Free, sem backup automático) | Portal e loja M55 (0070 aplicada em 12/12). Mudança só com autorização e checklist próprios. |
| Teste | `ozvylnaipubrmaadikvk` | TESTE | ATIVO | Dev local, CI e Preview. |

**Links**

- SQL PRODUÇÃO: https://supabase.com/dashboard/project/qfggetvashdxyuvlhihq/sql/new
- SQL TESTE: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
- Site PRODUÇÃO: https://www.connectioncyber.com.br
- Loja PRODUÇÃO: https://www.connectioncyber.com.br/loja (domínio loja.connectioncyber.com.br entra no G6 passo 6)
- Site TESTE: <?>
- Vercel (site): https://vercel.com/<?>/<?>
- Vercel (loja): https://vercel.com/<?>/portal-vendas
- GitHub: https://github.com/connection-cyber-so/connectioncyber
- GitHub PRs: https://github.com/connection-cyber-so/connectioncyber/pulls

**Contas**

- GitHub: conta `connection-cyber-so` no `gh`. Depois de usar, voltar para `connection-adega-sb`.
- Vercel: time `<?>`.
- Supabase: organização `<?>`.

**Contato do produto**

- Padrão: dados da empresa (`F:\connectioncyber-technology-hub\00 Central de Controle e Governança\00.05 Inventário de Projetos\DADOS-EMPRESA.md`).
- Contato próprio do produto: nenhum.

**Regra:** banco, site ou conta que não estiver nesta ficha é "ficha do projeto ausente": perguntar ao Joaquim, nunca adivinhar.
```
