// Telas da secao "Por dentro dos sistemas".
// Prints dos prototipos em F:\newproject\_referencias, tirados com o WhatsApp original trocado.
// Ordem das camadas: de baixo (gestao) para cima (o que o cliente ou a equipe ve primeiro).

export type Tela = {
  /** Arquivo em public/telas, sem a extensao. */
  arquivo: string;
  titulo: string;
  texto: string;
};

export type NegocioDemo = {
  id: "adega" | "confeitaria" | "papelaria";
  nome: string;
  ramo: string;
  telas: [Tela, Tela, Tela];
};

export const negociosDemo: NegocioDemo[] = [
  {
    id: "adega",
    nome: "Adega SB",
    ramo: "Adega e delivery de bebidas",
    telas: [
      {
        arquivo: "adega-vendas",
        titulo: "Vendas e notas",
        texto: "Balcão, loja online e atacado na mesma lista, com NF-e e NFC-e.",
      },
      {
        arquivo: "adega-pdv",
        titulo: "Ponto de venda",
        texto: "Leitor de código, comanda e pagamento em PIX, cartão ou dinheiro.",
      },
      {
        arquivo: "adega-site",
        titulo: "Site da loja",
        texto: "O cliente escolhe as bebidas e o pedido chega no caixa.",
      },
    ],
  },
  {
    id: "confeitaria",
    nome: "Casa de Bolos Aconchego",
    ramo: "Confeitaria",
    telas: [
      {
        arquivo: "casa-compras",
        titulo: "Compras",
        texto: "Pedidos a fornecedores, nota de entrada, recebimento e contas a pagar.",
      },
      {
        arquivo: "casa-pdv",
        titulo: "Ponto de venda",
        texto: "Comanda por nome ou código, com atalho para a cozinha.",
      },
      {
        arquivo: "casa-site",
        titulo: "Site da loja",
        texto: "Cardápio, encomendas e delivery, com o pedido acompanhado ao vivo.",
      },
    ],
  },
  {
    id: "papelaria",
    nome: "Nuvem de Papel",
    ramo: "Papelaria e livraria",
    telas: [
      {
        arquivo: "nuvem-vendas",
        titulo: "Vendas e notas",
        texto: "Varejo, atacado e marketplace na mesma lista, com expedição.",
      },
      {
        arquivo: "nuvem-pdv",
        titulo: "Ponto de venda",
        texto: "Caixa aberto por operador, comanda e forma de pagamento.",
      },
      {
        arquivo: "nuvem-cadastros",
        titulo: "Cadastros",
        texto: "Um cadastro só para clientes, fornecedores e equipe.",
      },
    ],
  },
];
