"use client";

import { createContext, useContext } from "react";
import { MARCA_VAZIA, type Marca } from "@/lib/marca-tipos";

// Marca da loja para os componentes do navegador. Preenchida pelo layout
// raiz com getMarca() (servidor); nada aqui vem do usuário.
const MarcaContext = createContext<Marca>(MARCA_VAZIA);

export function MarcaProvider({ marca, children }: { marca: Marca; children: React.ReactNode }) {
  return <MarcaContext.Provider value={marca}>{children}</MarcaContext.Provider>;
}

export function useMarca(): Marca {
  return useContext(MarcaContext);
}
