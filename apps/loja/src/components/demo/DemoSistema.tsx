"use client";

import Link from "next/link";
import { useEffect, useReducer, useRef, useState, type CSSProperties } from "react";
import {
  NOME_PAGAMENTO,
  NOME_STATUS,
  PROXIMO_STATUS,
  formatarCentavos as brl,
  produtosDaBusca,
  reduzir,
  totalDaComanda,
  type ConfigDemo,
  type Pagamento,
  type Tela,
} from "@/lib/demo/motor";
import { EMPRESA } from "@/lib/empresa";
import s from "./DemoSistema.module.css";

type Modo = "escolher" | "assistir" | "fazer" | "fim";

const ABAS: { id: Tela; nome: string; alvo: string }[] = [
  { id: "cadastro", nome: "Cadastro de produto", alvo: "aba-cadastro" },
  { id: "pdv", nome: "Ponto de venda", alvo: "aba-pdv" },
  { id: "delivery", nome: "Delivery", alvo: "aba-delivery" },
  { id: "vendas", nome: "Vendas do dia", alvo: "aba-vendas" },
];

export default function DemoSistema({ demo }: { demo: ConfigDemo }) {
  const [e, despachar] = useReducer(reduzir, demo.inicial);
  const [modo, setModo] = useState<Modo>("escolher");
  const [indice, setIndice] = useState(0);
  const [pausado, setPausado] = useState(false);
  const progresso = useRef(0);
  const passo = modo === "assistir" || modo === "fazer" ? demo.passos[indice] : null;
  // Passo concluido: espera um pouco e segue para o proximo.
  const feito = passo ? passo.concluido(e) : false;

  function comecarPasso(i: number) {
    for (const a of demo.passos[i].aoEntrar ?? []) despachar(a);
    progresso.current = 0;
    setIndice(i);
  }

  function comecar(m: "assistir" | "fazer") {
    setModo(m);
    setPausado(false);
    comecarPasso(0);
  }

  // Modo assistir: executa as acoes do passo, uma por vez. Pausar guarda onde parou.
  useEffect(() => {
    if (modo !== "assistir" || pausado || feito) return;
    const acoes = demo.passos[indice].auto;
    let timer: ReturnType<typeof setTimeout>;
    const proxima = () => {
      const item = acoes[progresso.current];
      if (!item) return;
      timer = setTimeout(() => {
        despachar(item.acao);
        progresso.current += 1;
        proxima();
      }, item.espera * 1.4);
    };
    proxima();
    return () => clearTimeout(timer);
  }, [modo, pausado, indice, feito, demo]);

  useEffect(() => {
    if (!feito || (modo === "assistir" && pausado)) return;
    const t = setTimeout(() => {
      if (indice + 1 < demo.passos.length) comecarPasso(indice + 1);
      else setModo("fim");
    }, 1400);
    return () => clearTimeout(t);
    // comecarPasso so usa despachar e setters estaveis
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [feito, pausado, modo, indice, demo]);

  function recomecar() {
    window.location.reload();
  }

  const alvo = (nome: string) => ({
    "data-alvo": nome,
    "data-ativo": passo?.alvo === nome && !feito ? true : undefined,
  });
  const travado = modo === "assistir" && !pausado;

  const estilo = {
    "--demo-barra": demo.cores.barra,
    "--demo-destaque": demo.cores.destaque,
    "--demo-claro": demo.cores.claro,
    "--demo-texto": demo.cores.texto,
  } as CSSProperties;

  const assunto = encodeURIComponent(`Orçamento: sistema como o da ${demo.nome}`);

  return (
    <div className={s.raiz} style={estilo}>
      <aside className={s.guia} aria-label="Guia da demonstração">
        <p className={s.selo}>Demonstração · {demo.ramo}</p>
        <h1 className={s.guiaTitulo}>{demo.nome}</h1>

        {modo === "escolher" && (
          <div className={s.guiaCorpo}>
            <p>
              Veja como funciona o sistema por dentro: cadastro de produto, ponto de venda, pedido do
              site e o caixa do dia. Leva uns 2 minutos.
            </p>
            <div className={s.botoes}>
              <button type="button" className={s.primario} onClick={() => comecar("assistir")}>
                Assistir sozinho
              </button>
              <button type="button" className={s.secundario} onClick={() => comecar("fazer")}>
                Fazer eu mesmo
              </button>
            </div>
          </div>
        )}

        {passo && (
          <div className={s.guiaCorpo}>
            <ol className={s.trilha} aria-label="Passos">
              {demo.passos.map((p, i) => (
                <li key={p.id} data-estado={i < indice || (i === indice && feito) ? "ok" : i === indice ? "agora" : "depois"}>
                  <span className={s.srOnly}>
                    {i < indice ? "Feito: " : i === indice ? "Agora: " : ""}
                    {p.titulo}
                  </span>
                </li>
              ))}
            </ol>
            <p className={s.contador}>
              Passo {indice + 1} de {demo.passos.length}
            </p>
            <div aria-live="polite">
              <h2 className={s.passoTitulo}>{feito ? "Pronto!" : passo.titulo}</h2>
              <p>{feito ? "Indo para o próximo passo…" : passo.instrucao}</p>
            </div>
            <div className={s.botoes}>
              {modo === "assistir" ? (
                <>
                  <button type="button" className={s.secundario} onClick={() => setPausado(!pausado)}>
                    {pausado ? "Continuar" : "Pausar"}
                  </button>
                  <button type="button" className={s.secundario} onClick={() => setModo("fazer")}>
                    Fazer eu mesmo
                  </button>
                </>
              ) : (
                <button type="button" className={s.secundario} onClick={() => setModo("assistir")}>
                  Fazer por mim
                </button>
              )}
            </div>
          </div>
        )}

        {modo === "fim" && (
          <div className={s.guiaCorpo} aria-live="polite">
            <h2 className={s.passoTitulo}>Demonstração concluída</h2>
            <p>
              Você cadastrou um produto, vendeu no caixa, atendeu um pedido do site e viu o caixa do
              dia. Tudo isso no mesmo sistema, nas cores da sua loja.
            </p>
            <div className={s.botoes}>
              <a className={s.primario} href={`mailto:${EMPRESA.email}?subject=${assunto}`}>
                Quero um sistema assim
              </a>
              <Link className={s.secundario} href="/#planos">
                Ver os planos
              </Link>
              <button type="button" className={s.link} onClick={recomecar}>
                Recomeçar
              </button>
            </div>
          </div>
        )}

        <p className={s.aviso}>Dados fictícios. Nada aqui é salvo.</p>
        <Link href="/#por-dentro" className={s.voltar}>
          ← Voltar à loja
        </Link>
      </aside>

      <section className={s.sistema} aria-label={`Sistema da ${demo.nome} (simulação)`} inert={travado || modo === "escolher" ? true : undefined}>
        <header className={s.barra}>
          <strong>{demo.nome}</strong>
          <span className={s.caixa}>Caixa #01 aberto</span>
        </header>
        <nav className={s.abas} aria-label="Telas do sistema">
          {ABAS.map((a) => {
            const novos = a.id === "delivery" ? e.pedidos.filter((p) => p.status === "recebido").length : 0;
            return (
              <button
                key={a.id}
                type="button"
                className={s.aba}
                aria-current={e.tela === a.id ? "page" : undefined}
                onClick={() => despachar({ tipo: "irPara", tela: a.id })}
                {...alvo(a.alvo)}
              >
                {a.nome}
                {novos > 0 && <span className={s.badge}>{novos}</span>}
              </button>
            );
          })}
        </nav>

        <div className={s.tela}>
          {e.tela === "cadastro" && <TelaCadastro e={e} demo={demo} despachar={despachar} alvo={alvo} />}
          {e.tela === "pdv" && <TelaPdv e={e} despachar={despachar} alvo={alvo} />}
          {e.tela === "delivery" && <TelaDelivery e={e} despachar={despachar} alvo={alvo} />}
          {e.tela === "vendas" && <TelaVendas e={e} />}
        </div>
      </section>
    </div>
  );
}

type Props = {
  e: ReturnType<typeof reduzir>;
  despachar: (a: Parameters<typeof reduzir>[1]) => void;
  alvo: (nome: string) => Record<string, unknown>;
};

function TelaCadastro({ e, demo, despachar, alvo }: Props & { demo: ConfigDemo }) {
  const r = e.rascunho;
  return (
    <div className={s.duas}>
      <form
        className={s.cartao}
        onSubmit={(ev) => {
          ev.preventDefault();
          despachar({ tipo: "salvarProduto" });
        }}
        {...alvo("form-produto")}
      >
        <h2 className={s.telaTitulo}>Novo produto</h2>
        <label className={s.campo}>
          Nome
          <input value={r.nome} onChange={(ev) => despachar({ tipo: "rascunho", campo: "nome", valor: ev.target.value })} placeholder="Ex.: Bolo de Pote de Ninho" />
        </label>
        <label className={s.campo}>
          Categoria
          <select value={r.categoria} onChange={(ev) => despachar({ tipo: "rascunho", campo: "categoria", valor: ev.target.value })}>
            <option value="">Escolha…</option>
            {demo.categorias.map((c) => (
              <option key={c}>{c}</option>
            ))}
          </select>
        </label>
        <div className={s.linhaCampos}>
          <label className={s.campo}>
            Preço (R$)
            <input inputMode="decimal" value={r.preco} onChange={(ev) => despachar({ tipo: "rascunho", campo: "preco", valor: ev.target.value })} placeholder="14,90" />
          </label>
          <label className={s.campo}>
            Estoque
            <input inputMode="numeric" value={r.estoque} onChange={(ev) => despachar({ tipo: "rascunho", campo: "estoque", valor: ev.target.value })} placeholder="12" />
          </label>
        </div>
        {e.erro && <p className={s.erro} role="alert">{e.erro}</p>}
        <button type="submit" className={s.acao}>Salvar produto</button>
      </form>

      <div className={s.cartao}>
        <h2 className={s.telaTitulo}>Produtos cadastrados ({e.produtos.length})</h2>
        <ul className={s.lista}>
          {e.produtos.map((p) => (
            <li key={p.codigo} data-novo={p.novo || undefined}>
              <span>
                {p.nome}
                <small>{p.categoria} · estoque {p.estoque}</small>
              </span>
              <strong>{brl(p.preco)}</strong>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}

function TelaPdv({ e, despachar, alvo }: Props) {
  const achados = produtosDaBusca(e);
  return (
    <div className={s.pdv}>
      <div className={s.cartao}>
        <label className={s.campo} {...alvo("busca")}>
          Buscar produto ou código
          <input type="search" value={e.busca} onChange={(ev) => despachar({ tipo: "buscar", texto: ev.target.value })} placeholder="Ex.: bolo" />
        </label>
        <ul className={s.lista}>
          {achados.map((p) => {
            const qtd = e.comanda.find((i) => i.codigo === p.codigo)?.qtd ?? 0;
            return (
              <li key={p.codigo} data-novo={p.novo || undefined}>
                <span>
                  {p.nome}
                  <small>
                    {p.codigo} · estoque {p.estoque}
                    {p.estoque <= 5 && <em className={s.baixo}> baixo</em>}
                  </small>
                </span>
                <strong>{brl(p.preco)}</strong>
                <button type="button" className={s.mais} aria-label={`Adicionar ${p.nome}`} onClick={() => despachar({ tipo: "adicionar", codigo: p.codigo })}>
                  {qtd > 0 ? qtd : "+"}
                </button>
              </li>
            );
          })}
          {achados.length === 0 && <li>Nenhum produto encontrado.</li>}
        </ul>
      </div>

      <div className={s.cartao}>
        <h2 className={s.telaTitulo}>Comanda</h2>
        {e.comanda.length === 0 && <p className={s.vazio}>Adicione produtos com o +.</p>}
        <ul className={s.lista}>
          {e.comanda.map((i) => {
            const p = e.produtos.find((x) => x.codigo === i.codigo)!;
            return (
              <li key={i.codigo}>
                <span>
                  {p.nome}
                  <small>{brl(p.preco)} × {i.qtd} = {brl(p.preco * i.qtd)}</small>
                </span>
                <span className={s.qtd}>
                  <button type="button" aria-label={`Tirar um ${p.nome}`} onClick={() => despachar({ tipo: "alterarQtd", codigo: i.codigo, delta: -1 })}>−</button>
                  <button type="button" aria-label={`Mais um ${p.nome}`} onClick={() => despachar({ tipo: "alterarQtd", codigo: i.codigo, delta: 1 })}>+</button>
                </span>
              </li>
            );
          })}
        </ul>
        <p className={s.total}>
          Total <strong>{brl(totalDaComanda(e))}</strong>
        </p>
        <div className={s.pagamentos} role="group" aria-label="Forma de pagamento" {...alvo("pagamento")}>
          {(Object.keys(NOME_PAGAMENTO) as Pagamento[]).map((f) => (
            <button key={f} type="button" aria-pressed={e.pagamento === f} onClick={() => despachar({ tipo: "pagamento", forma: f })}>
              {NOME_PAGAMENTO[f]}
            </button>
          ))}
        </div>
        {e.erro && <p className={s.erro} role="alert">{e.erro}</p>}
        <button type="button" className={s.acao} onClick={() => despachar({ tipo: "finalizar" })}>
          Finalizar venda
        </button>
      </div>
    </div>
  );
}

function TelaDelivery({ e, despachar, alvo }: Props) {
  if (e.pedidos.length === 0) return <p className={s.vazio}>Nenhum pedido do site agora.</p>;
  return (
    <ul className={s.pedidos}>
      {e.pedidos.map((p) => {
        const proximo = PROXIMO_STATUS[p.status];
        return (
          <li key={p.id} className={s.cartao} {...alvo("pedido-novo")}>
            <p className={s.pedidoTopo}>
              <strong>Pedido {p.id}</strong>
              <span className={s.status} data-status={p.status}>{NOME_STATUS[p.status]}</span>
            </p>
            <p>{p.cliente} · {p.bairro}</p>
            <p className={s.vazio}>{p.itens}</p>
            <p className={s.total}>
              Total <strong>{brl(p.total)}</strong> <small>pago no site (PIX)</small>
            </p>
            <ol className={s.etapas}>
              {(Object.keys(NOME_STATUS) as (keyof typeof NOME_STATUS)[]).map((st) => (
                <li key={st} data-feita={Object.keys(NOME_STATUS).indexOf(st) <= Object.keys(NOME_STATUS).indexOf(p.status) || undefined}>
                  {NOME_STATUS[st]}
                </li>
              ))}
            </ol>
            {proximo && (
              <button type="button" className={s.acao} onClick={() => despachar({ tipo: "avancarPedido", id: p.id })}>
                {p.status === "recebido" ? "Aceitar pedido" : `Marcar: ${NOME_STATUS[proximo]}`}
              </button>
            )}
          </li>
        );
      })}
    </ul>
  );
}

function TelaVendas({ e }: Pick<Props, "e">) {
  const total = e.vendas.reduce((soma, v) => soma + v.total, 0);
  const porForma = (Object.keys(NOME_PAGAMENTO) as Pagamento[]).map((f) => ({
    f,
    valor: e.vendas.filter((v) => v.pagamento === f).reduce((soma, v) => soma + v.total, 0),
  }));
  return (
    <div className={s.duas}>
      <div className={s.cartao}>
        <h2 className={s.telaTitulo}>Vendas de hoje ({e.vendas.length})</h2>
        {e.vendas.length === 0 && <p className={s.vazio}>Nenhuma venda ainda.</p>}
        <ul className={s.lista}>
          {e.vendas.map((v) => (
            <li key={v.id}>
              <span>
                Venda #{v.id} · {v.origem === "site" ? "Site (delivery)" : "Balcão"}
                <small>{v.itens} itens · {NOME_PAGAMENTO[v.pagamento]}</small>
              </span>
              <strong>{brl(v.total)}</strong>
            </li>
          ))}
        </ul>
      </div>
      <div className={s.cartao}>
        <h2 className={s.telaTitulo}>Caixa do dia</h2>
        <ul className={s.lista}>
          {porForma.map(({ f, valor }) => (
            <li key={f}>
              <span>{NOME_PAGAMENTO[f]}</span>
              <strong>{brl(valor)}</strong>
            </li>
          ))}
        </ul>
        <p className={s.total}>
          Total <strong>{brl(total)}</strong>
        </p>
      </div>
    </div>
  );
}
