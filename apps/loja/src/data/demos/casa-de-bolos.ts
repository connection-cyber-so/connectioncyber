// Roteiro da demonstracao da Casa de Bolos Aconchego (/demo/casa-de-bolos).
// Produtos e precos copiados do prototipo (print em public/telas/casa-pdv.jpg). Dados ficticios.
// Mudou um passo? Rode `npm run test:unit`: o teste percorre o roteiro inteiro no modo "assistir".
import { digitar, type ConfigDemo } from "../../lib/demo/motor.ts";

const CODIGO_NOVO = "7899050";

export const casaDeBolos: ConfigDemo = {
  id: "casa-de-bolos",
  nome: "Casa de Bolos Aconchego",
  ramo: "Confeitaria",
  cores: { barra: "#6b4226", destaque: "#b5501a", claro: "#fdf3ea", texto: "#3b2416" },
  categorias: ["Bolos tradicionais", "Bolos de aniversário", "Doces", "Sobremesas"],
  inicial: {
    tela: "cadastro",
    produtos: [
      { codigo: "7899001", nome: "Bolo de Cenoura com Chocolate (fatia)", categoria: "Bolos tradicionais", preco: 1190, estoque: 34 },
      { codigo: "7899003", nome: "Bolo de Fubá Cremoso (fatia)", categoria: "Bolos tradicionais", preco: 990, estoque: 22 },
      { codigo: "7899017", nome: "Bolo de Laranja com Calda (fatia)", categoria: "Bolos tradicionais", preco: 990, estoque: 20 },
      { codigo: "7899018", nome: "Bolo de Milho Caseiro (fatia)", categoria: "Bolos tradicionais", preco: 990, estoque: 5 },
      { codigo: "7899021", nome: "Bolo Prestígio (fatia)", categoria: "Bolos tradicionais", preco: 1290, estoque: 23 },
      { codigo: "7899014", nome: "Bolo de Aniversário Brigadeiro (1 kg)", categoria: "Bolos de aniversário", preco: 8990, estoque: 6 },
      { codigo: "7899040", nome: "Brownie com Nozes", categoria: "Doces", preco: 1090, estoque: 18 },
      { codigo: "7899041", nome: "Pudim de Leite Condensado (fatia)", categoria: "Sobremesas", preco: 1290, estoque: 12 },
      { codigo: "7899042", nome: "Quindim", categoria: "Sobremesas", preco: 790, estoque: 15 },
    ],
    rascunho: { nome: "", categoria: "", preco: "", estoque: "" },
    busca: "",
    comanda: [],
    pagamento: null,
    vendas: [],
    pedidos: [],
    proximoCodigo: Number(CODIGO_NOVO),
    erro: null,
  },
  passos: [
    {
      id: "cadastro",
      tela: "cadastro",
      titulo: "Cadastre um produto",
      instrucao:
        "Preencha o formulário com um produto novo, por exemplo \"Bolo de Pote de Ninho\", categoria Sobremesas, preço 14,90 e estoque 12. Depois clique em Salvar produto.",
      alvo: "form-produto",
      aoEntrar: [{ tipo: "irPara", tela: "cadastro" }],
      concluido: (e) => e.produtos.some((p) => p.novo),
      auto: [
        ...digitar("nome", "Bolo de Pote de Ninho"),
        { acao: { tipo: "rascunho", campo: "categoria", valor: "Sobremesas" }, espera: 500 },
        ...digitar("preco", "14,90", 150),
        ...digitar("estoque", "12", 150),
        { acao: { tipo: "salvarProduto" }, espera: 700 },
      ],
    },
    {
      id: "pdv-item",
      tela: "pdv",
      titulo: "Venda o produto novo no caixa",
      instrucao:
        "Este é o ponto de venda. Busque \"pote\" e clique em + para colocar o produto novo na comanda.",
      alvo: "busca",
      aoEntrar: [{ tipo: "irPara", tela: "pdv" }],
      concluido: (e) => e.comanda.some((i) => e.produtos.find((p) => p.codigo === i.codigo)?.novo),
      auto: [
        { acao: { tipo: "buscar", texto: "p" }, espera: 600 },
        { acao: { tipo: "buscar", texto: "pot" }, espera: 150 },
        { acao: { tipo: "buscar", texto: "pote" }, espera: 150 },
        { acao: { tipo: "adicionar", codigo: CODIGO_NOVO }, espera: 800 },
      ],
    },
    {
      id: "pdv-pagar",
      tela: "pdv",
      titulo: "Feche a venda",
      instrucao:
        "Limpe a busca, adicione uma fatia de Bolo de Cenoura, escolha PIX e clique em Finalizar venda. O estoque baixa sozinho.",
      alvo: "pagamento",
      concluido: (e) => e.vendas.some((v) => v.origem === "balcao"),
      auto: [
        { acao: { tipo: "buscar", texto: "" }, espera: 600 },
        { acao: { tipo: "adicionar", codigo: "7899001" }, espera: 700 },
        { acao: { tipo: "pagamento", forma: "pix" }, espera: 800 },
        { acao: { tipo: "finalizar" }, espera: 900 },
      ],
    },
    {
      id: "delivery-aceitar",
      tela: "delivery",
      titulo: "Chegou um pedido do site",
      instrucao:
        "Um cliente pediu pelo site da loja e o pedido caiu aqui. Clique em Aceitar para mandar para a cozinha.",
      alvo: "pedido-novo",
      aoEntrar: [
        { tipo: "irPara", tela: "delivery" },
        {
          tipo: "chegarPedido",
          pedido: {
            id: "S-1042",
            cliente: "Mariana",
            bairro: "Vila Camilópolis",
            itens: "1 Bolo de Aniversário Brigadeiro (1 kg), 2 Brownie com Nozes",
            qtdItens: 3,
            total: 8990 + 2 * 1090,
            status: "recebido",
          },
        },
      ],
      concluido: (e) => e.pedidos.some((p) => p.id === "S-1042" && p.status !== "recebido"),
      auto: [{ acao: { tipo: "avancarPedido", id: "S-1042" }, espera: 1400 }],
    },
    {
      id: "delivery-entregar",
      tela: "delivery",
      titulo: "Despache e entregue",
      instrucao:
        "Com o bolo pronto, avance o pedido para Saiu para entrega e depois para Entregue. O cliente acompanha cada etapa pelo site.",
      alvo: "pedido-novo",
      concluido: (e) => e.pedidos.some((p) => p.id === "S-1042" && p.status === "entregue"),
      auto: [
        { acao: { tipo: "avancarPedido", id: "S-1042" }, espera: 1000 },
        { acao: { tipo: "avancarPedido", id: "S-1042" }, espera: 1000 },
      ],
    },
    {
      id: "vendas",
      tela: "vendas",
      titulo: "Veja o caixa do dia",
      instrucao:
        "Abra a aba Vendas do dia: a venda do balcão e a do site aparecem juntas, com o total por forma de pagamento.",
      alvo: "aba-vendas",
      concluido: (e) => e.tela === "vendas",
      auto: [{ acao: { tipo: "irPara", tela: "vendas" }, espera: 900 }],
    },
  ],
};
