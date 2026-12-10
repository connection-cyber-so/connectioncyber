// Motor das demonstracoes guiadas (/demo/...). Regras puras, sem imports:
// o teste de unidade (tests/demo-roteiro.test.ts) importa este arquivo direto.
// Nada aqui e salvo: o estado vive so no navegador e some ao fechar a pagina.

export type Tela = "cadastro" | "pdv" | "delivery" | "vendas";
export type Pagamento = "pix" | "cartao" | "dinheiro";
export type StatusPedido = "recebido" | "preparo" | "saiu" | "entregue";

export type ProdutoDemo = {
  codigo: string;
  nome: string;
  categoria: string;
  /** Preco em centavos. */
  preco: number;
  estoque: number;
  novo?: boolean;
};

export type ItemComanda = { codigo: string; qtd: number };

export type PedidoDelivery = {
  id: string;
  cliente: string;
  bairro: string;
  itens: string;
  qtdItens: number;
  total: number;
  status: StatusPedido;
};

export type Venda = {
  id: number;
  total: number;
  pagamento: Pagamento;
  itens: number;
  origem: "balcao" | "site";
};

export type Rascunho = { nome: string; categoria: string; preco: string; estoque: string };

export type EstadoDemo = {
  tela: Tela;
  produtos: ProdutoDemo[];
  rascunho: Rascunho;
  busca: string;
  comanda: ItemComanda[];
  pagamento: Pagamento | null;
  vendas: Venda[];
  pedidos: PedidoDelivery[];
  proximoCodigo: number;
  erro: string | null;
};

export type Acao =
  | { tipo: "irPara"; tela: Tela }
  | { tipo: "rascunho"; campo: keyof Rascunho; valor: string }
  | { tipo: "salvarProduto" }
  | { tipo: "buscar"; texto: string }
  | { tipo: "adicionar"; codigo: string }
  | { tipo: "alterarQtd"; codigo: string; delta: number }
  | { tipo: "remover"; codigo: string }
  | { tipo: "limparComanda" }
  | { tipo: "pagamento"; forma: Pagamento }
  | { tipo: "finalizar" }
  | { tipo: "chegarPedido"; pedido: PedidoDelivery }
  | { tipo: "avancarPedido"; id: string };

/** Uma acao que o modo "assistir" executa sozinho, com a pausa antes dela. */
export type AcaoAuto = { acao: Acao; espera: number };

export type Passo = {
  id: string;
  tela: Tela;
  titulo: string;
  instrucao: string;
  /** Nome do data-alvo destacado na tela. */
  alvo: string;
  concluido: (e: EstadoDemo) => boolean;
  /** Executadas ao comecar o passo (nos dois modos). */
  aoEntrar?: Acao[];
  /** O que o modo "assistir" faz para concluir o passo. */
  auto: AcaoAuto[];
};

export type ConfigDemo = {
  id: string;
  nome: string;
  ramo: string;
  /** Cores do negocio: barra, destaque e fundo claro. */
  cores: { barra: string; destaque: string; claro: string; texto: string };
  categorias: string[];
  inicial: EstadoDemo;
  passos: Passo[];
};

export const PROXIMO_STATUS: Record<StatusPedido, StatusPedido | null> = {
  recebido: "preparo",
  preparo: "saiu",
  saiu: "entregue",
  entregue: null,
};

export const NOME_STATUS: Record<StatusPedido, string> = {
  recebido: "Recebido",
  preparo: "Em preparo",
  saiu: "Saiu para entrega",
  entregue: "Entregue",
};

export const NOME_PAGAMENTO: Record<Pagamento, string> = {
  pix: "PIX",
  cartao: "Cartão",
  dinheiro: "Dinheiro",
};

const brl = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });

export function formatarCentavos(c: number) {
  return brl.format(c / 100);
}

/** "14,90", "14.90" ou "R$ 14,90" viram 1490. Texto invalido vira null. */
export function lerPreco(texto: string): number | null {
  const limpo = texto.replace(/[R$\s]/g, "").replace(/\./g, "").replace(",", ".");
  if (!/^\d+(\.\d{1,2})?$/.test(limpo)) return null;
  const c = Math.round(Number(limpo) * 100);
  return c > 0 ? c : null;
}

export function semAcento(t: string) {
  return t.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
}

export function produtosDaBusca(e: EstadoDemo) {
  const termo = semAcento(e.busca.trim());
  if (!termo) return e.produtos;
  return e.produtos.filter(
    (p) => semAcento(p.nome).includes(termo) || p.codigo.includes(termo),
  );
}

export function totalDaComanda(e: EstadoDemo) {
  return e.comanda.reduce((soma, i) => {
    const p = e.produtos.find((x) => x.codigo === i.codigo);
    return soma + (p ? p.preco * i.qtd : 0);
  }, 0);
}

export function reduzir(e: EstadoDemo, a: Acao): EstadoDemo {
  switch (a.tipo) {
    case "irPara":
      return { ...e, tela: a.tela, erro: null };
    case "rascunho":
      return { ...e, rascunho: { ...e.rascunho, [a.campo]: a.valor }, erro: null };
    case "salvarProduto": {
      const r = e.rascunho;
      const nome = r.nome.trim();
      const preco = lerPreco(r.preco);
      const estoque = Number(r.estoque);
      if (nome.length < 3) return { ...e, erro: "Escreva o nome do produto." };
      if (!r.categoria) return { ...e, erro: "Escolha a categoria." };
      if (preco === null) return { ...e, erro: "Preço inválido. Exemplo: 14,90." };
      if (!Number.isInteger(estoque) || estoque < 0 || r.estoque.trim() === "")
        return { ...e, erro: "Estoque inválido. Use um número inteiro." };
      const novo: ProdutoDemo = {
        codigo: String(e.proximoCodigo),
        nome,
        categoria: r.categoria,
        preco,
        estoque,
        novo: true,
      };
      return {
        ...e,
        produtos: [novo, ...e.produtos],
        proximoCodigo: e.proximoCodigo + 1,
        rascunho: { nome: "", categoria: "", preco: "", estoque: "" },
        erro: null,
      };
    }
    case "buscar":
      return { ...e, busca: a.texto };
    case "adicionar": {
      const p = e.produtos.find((x) => x.codigo === a.codigo);
      if (!p) return e;
      const ja = e.comanda.find((i) => i.codigo === a.codigo);
      const comanda = ja
        ? e.comanda.map((i) => (i.codigo === a.codigo ? { ...i, qtd: i.qtd + 1 } : i))
        : [...e.comanda, { codigo: a.codigo, qtd: 1 }];
      return { ...e, comanda };
    }
    case "alterarQtd": {
      const comanda = e.comanda
        .map((i) => (i.codigo === a.codigo ? { ...i, qtd: i.qtd + a.delta } : i))
        .filter((i) => i.qtd > 0);
      return { ...e, comanda };
    }
    case "remover":
      return { ...e, comanda: e.comanda.filter((i) => i.codigo !== a.codigo) };
    case "limparComanda":
      return { ...e, comanda: [], pagamento: null };
    case "pagamento":
      return { ...e, pagamento: a.forma, erro: null };
    case "finalizar": {
      if (e.comanda.length === 0) return { ...e, erro: "A comanda está vazia." };
      if (!e.pagamento) return { ...e, erro: "Escolha a forma de pagamento." };
      const venda: Venda = {
        id: e.vendas.length + 1,
        total: totalDaComanda(e),
        pagamento: e.pagamento,
        itens: e.comanda.reduce((s, i) => s + i.qtd, 0),
        origem: "balcao",
      };
      const produtos = e.produtos.map((p) => {
        const item = e.comanda.find((i) => i.codigo === p.codigo);
        return item ? { ...p, estoque: Math.max(0, p.estoque - item.qtd) } : p;
      });
      return { ...e, produtos, vendas: [...e.vendas, venda], comanda: [], pagamento: null, busca: "", erro: null };
    }
    case "chegarPedido":
      if (e.pedidos.some((p) => p.id === a.pedido.id)) return e;
      return { ...e, pedidos: [a.pedido, ...e.pedidos] };
    case "avancarPedido": {
      const pedido = e.pedidos.find((p) => p.id === a.id);
      const proximo = pedido ? PROXIMO_STATUS[pedido.status] : null;
      if (!pedido || !proximo) return e;
      const pedidos = e.pedidos.map((p) => (p.id === a.id ? { ...p, status: proximo } : p));
      const vendas =
        proximo === "entregue"
          ? [
              ...e.vendas,
              {
                id: e.vendas.length + 1,
                total: pedido.total,
                pagamento: "pix" as const,
                itens: pedido.qtdItens,
                origem: "site" as const,
              },
            ]
          : e.vendas;
      return { ...e, pedidos, vendas };
    }
  }
}

/** Simula a digitacao: um passo a cada 2 letras. */
export function digitar(campo: keyof Rascunho, texto: string, espera = 90): AcaoAuto[] {
  const out: AcaoAuto[] = [];
  for (let i = 2; i < texto.length + 2; i += 2) {
    out.push({ acao: { tipo: "rascunho", campo, valor: texto.slice(0, i) }, espera });
  }
  return out;
}
