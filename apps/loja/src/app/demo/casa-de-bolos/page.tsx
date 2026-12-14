import type { Metadata } from "next";
import Demo from "./Demo";

export const metadata: Metadata = {
  title: "Demonstração: Casa de Bolos Aconchego",
  description:
    "Teste o sistema por dentro: cadastro de produto, ponto de venda, pedido do site e caixa do dia. Dados fictícios.",
};

export default function Page() {
  return (
    <main>
      <Demo />
    </main>
  );
}
