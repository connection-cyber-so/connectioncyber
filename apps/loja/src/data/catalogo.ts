// Catalogo e planos da vitrine.
// Precos e nomes sao provisorios. A vitrine mostra "Sob consulta" em todo produto:
// fora do plano cada um e negociado a parte (Joaquim, 07/12/2026). `avulso` fica so como referencia interna.

export type PlanoId = "essencial" | "negocio" | "completo";

export type Categoria = "sistemas" | "apps" | "cursos" | "materiais";

export type Produto = {
  id: string;
  nome: string;
  categoria: Categoria;
  resumo: string;
  /** Lista curta do que a pessoa consegue fazer com o produto. */
  destaques: string[];
  /** Plano mais barato que ja inclui o produto. */
  planoMinimo: PlanoId;
  /** Preco para comprar sem assinar. null = so na assinatura. */
  avulso: number | null;
  /** Como o avulso e cobrado. */
  avulsoTipo?: "unico" | "mensal";
  novo?: boolean;
};

export type Plano = {
  id: PlanoId;
  nome: string;
  paraQuem: string;
  mensal: number;
  /** Itens impressos no cupom, na ordem. */
  itens: string[];
};

export const categorias: { id: Categoria; nome: string; descricao: string }[] = [
  {
    id: "sistemas",
    nome: "Sistemas",
    descricao: "Para rodar a operação: caixa, estoque, financeiro, alunos.",
  },
  {
    id: "apps",
    nome: "Apps",
    descricao: "Ferramentas menores que resolvem uma tarefa do dia.",
  },
  {
    id: "cursos",
    nome: "Cursos",
    descricao: "Aulas gravadas, no seu ritmo, com certificado.",
  },
  {
    id: "materiais",
    nome: "E-books e modelos",
    descricao: "Guias e arquivos prontos para baixar e usar.",
  },
];

export const produtos: Produto[] = [
  {
    id: "pdv-adega",
    nome: "PDV Adega & Bar",
    categoria: "sistemas",
    resumo: "Caixa, estoque e comandas para adegas, bares e conveniências.",
    destaques: ["Venda no balcão e na mesa", "Fiado com limite por cliente", "Estoque baixa sozinho"],
    planoMinimo: "negocio",
    avulso: 129,
    avulsoTipo: "mensal",
  },
  {
    id: "portal-ead",
    nome: "Portal de Cursos",
    categoria: "sistemas",
    resumo: "Sua escola online: matrícula, aulas, provas e certificados.",
    destaques: ["Turmas e trilhas", "Provas com nota automática", "Certificado em PDF"],
    planoMinimo: "completo",
    avulso: 249,
    avulsoTipo: "mensal",
  },
  {
    id: "bpo-financeiro",
    nome: "Financeiro BPO",
    categoria: "sistemas",
    resumo: "Contas a pagar e a receber de várias empresas num painel só.",
    destaques: ["Várias empresas por login", "Conciliação por extrato", "Relatório mensal pronto"],
    planoMinimo: "completo",
    avulso: 199,
    avulsoTipo: "mensal",
    novo: true,
  },
  {
    id: "crm-vendas",
    nome: "CRM de Vendas",
    categoria: "sistemas",
    resumo: "Funil de vendas com lembrete de retorno para cada cliente.",
    destaques: ["Funil arrastável", "Lembrete de follow-up", "Histórico por cliente"],
    planoMinimo: "negocio",
    avulso: 89,
    avulsoTipo: "mensal",
  },
  {
    id: "autozap",
    nome: "AutoZap",
    categoria: "apps",
    resumo: "Respostas automáticas no WhatsApp fora do horário de atendimento.",
    destaques: ["Mensagens por palavra-chave", "Horário de atendimento", "Fila para o humano"],
    planoMinimo: "negocio",
    avulso: 59,
    avulsoTipo: "mensal",
    novo: true,
  },
  {
    id: "cardapio",
    nome: "Cardápio Digital",
    categoria: "apps",
    resumo: "Cardápio por QR Code que você atualiza pelo celular.",
    destaques: ["QR Code para a mesa", "Esgota item com um toque", "Pedido vai para o WhatsApp"],
    planoMinimo: "essencial",
    avulso: 29,
    avulsoTipo: "mensal",
  },
  {
    id: "calorias",
    nome: "Diário de Calorias",
    categoria: "apps",
    resumo: "App para clientes de nutricionistas e academias anotarem refeições.",
    destaques: ["Base de alimentos brasileiros", "Meta diária", "Relatório para o profissional"],
    planoMinimo: "negocio",
    avulso: 39,
    avulsoTipo: "mensal",
  },
  {
    id: "curso-ia",
    nome: "IA na prática para pequenos negócios",
    categoria: "cursos",
    resumo: "Use IA para atender, vender e organizar a rotina, sem programar.",
    destaques: ["14 aulas curtas", "Modelos de prompts prontos", "Certificado"],
    planoMinimo: "essencial",
    avulso: 197,
    avulsoTipo: "unico",
    novo: true,
  },
  {
    id: "curso-marketing",
    nome: "Marketing para loja de bairro",
    categoria: "cursos",
    resumo: "Instagram, Google e WhatsApp para quem vende na região.",
    destaques: ["Perfil no Google em 1 dia", "Calendário de posts", "Anúncio com R$ 10"],
    planoMinimo: "essencial",
    avulso: 147,
    avulsoTipo: "unico",
  },
  {
    id: "guia-marco-zero",
    nome: "Guia do marco zero",
    categoria: "materiais",
    resumo: "Passo a passo para abrir, formalizar e organizar a empresa.",
    destaques: ["MEI, ME ou LTDA", "Checklist de documentos", "Planilha de custos"],
    planoMinimo: "essencial",
    avulso: 47,
    avulsoTipo: "unico",
  },
  {
    id: "kit-posts",
    nome: "Kit de posts para redes",
    categoria: "materiais",
    resumo: "120 artes editáveis para datas, promoções e avisos da loja.",
    destaques: ["Arquivos para Canva", "Datas do ano todo", "Legendas sugeridas"],
    planoMinimo: "essencial",
    avulso: 67,
    avulsoTipo: "unico",
  },
];

export const planos: Plano[] = [
  {
    id: "essencial",
    nome: "Essencial",
    paraQuem: "Para quem está começando",
    mensal: 120,
    itens: ["Todos os cursos", "Todos os e-books e modelos", "Cardápio Digital", "Suporte por e-mail"],
  },
  {
    id: "negocio",
    nome: "Negócio",
    paraQuem: "Para a loja que já vende todo dia",
    mensal: 180,
    itens: [
      "Tudo do Essencial",
      "Apps de gestão",
      "PDV Adega & Bar",
      "CRM de Vendas",
      "Até 3 usuários",
      "Suporte por WhatsApp",
    ],
  },
  {
    id: "completo",
    nome: "Completo",
    paraQuem: "Para empresas com equipe",
    mensal: 250,
    itens: [
      "Tudo do Negócio",
      "Portal de Cursos",
      "Financeiro BPO",
      "Usuários ilimitados",
      "Implantação com a gente",
      "Suporte prioritário",
      "Novos sistemas sem custo extra",
    ],
  },
];

export type Ciclo = "mensal" | "anual";

/** Valor de cada cobranca, em centavos. Anual: 10 mensalidades a cada 12 meses (decisao L6). */
export function centavosPorCobranca(plano: Plano, ciclo: Ciclo) {
  return (ciclo === "anual" ? plano.mensal * 10 : plano.mensal) * 100;
}

const ordem: PlanoId[] = ["essencial", "negocio", "completo"];

export function planoInclui(plano: PlanoId, produto: Produto) {
  return ordem.indexOf(plano) >= ordem.indexOf(produto.planoMinimo);
}

/** Produtos que o plano libera (cada um vira um direito em `entitlements`). */
export function produtosDoPlano(plano: PlanoId): Produto[] {
  return produtos.filter((p) => planoInclui(plano, p));
}

export function nomeDoProduto(slug: string) {
  return produtos.find((p) => p.id === slug)?.nome ?? slug;
}

/** Plano mais barato que inclui todos os produtos da lista. */
export function planoQueIncluiTudo(itens: Produto[]): PlanoId {
  const maior = Math.max(...itens.map((p) => ordem.indexOf(p.planoMinimo)));
  return ordem[Math.max(0, maior)];
}

export function nomeDoPlano(id: PlanoId) {
  return planos.find((p) => p.id === id)?.nome ?? id;
}

export const brl = new Intl.NumberFormat("pt-BR", {
  style: "currency",
  currency: "BRL",
  maximumFractionDigits: 0,
});
