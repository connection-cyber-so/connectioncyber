"use client";

import Link from "next/link";
import { useActionState } from "react";
import { abrirPagamento, type EstadoPagamento } from "@/actions/assinatura/abrir-pagamento";
import s from "./assinar.module.css";

export function FormPagar({ plano, ciclo }: { plano: string; ciclo: string }) {
  const [estado, acao, enviando] = useActionState<EstadoPagamento, FormData>(abrirPagamento, {});

  return (
    <form action={acao} className={s.form}>
      {estado.erro && (
        <p className={s.alertaErro} role="alert">
          {estado.erro}
        </p>
      )}
      <input type="hidden" name="plano" value={plano} />
      <input type="hidden" name="ciclo" value={ciclo} />
      <button type="submit" disabled={enviando} className={s.botao}>
        {enviando ? "Abrindo o Mercado Pago…" : "Ir para o pagamento"}
      </button>
      {/* Garantia de 7 dias (D11): o primeiro pagamento volta inteiro se pedir nesse prazo. */}
      <p className={s.garantia}>
        <strong>Garantia de 7 dias.</strong> Não gostou? Devolvemos o primeiro pagamento inteiro.
      </p>
      <p className={s.nota}>
        Você paga com cartão no Mercado Pago. A cobrança se repete sozinha a cada{" "}
        {ciclo === "anual" ? "12 meses" : "mês"}, e você pode cancelar quando quiser, sem multa.
      </p>
      <p className={s.nota}>
        Ao assinar, você concorda com os{" "}
        <Link href="/termos" target="_blank">
          Termos de Uso
        </Link>{" "}
        e a{" "}
        <Link href="/privacidade" target="_blank">
          Política de Privacidade
        </Link>
        .
      </p>
    </form>
  );
}
