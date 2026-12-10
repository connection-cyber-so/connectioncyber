"use client";

// O roteiro tem funcoes (concluido), que nao passam do servidor para o cliente:
// por isso a config e importada aqui, ja no lado do cliente.
import DemoSistema from "@/components/demo/DemoSistema";
import { casaDeBolos } from "@/data/demos/casa-de-bolos";

export default function Demo() {
  return <DemoSistema demo={casaDeBolos} />;
}
