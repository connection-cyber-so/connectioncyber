"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import s from "../assinar.module.css";

const INTERVALO_MS = 4000;
const TENTATIVAS = 30; // cerca de 2 minutos

// Recarrega os dados do servidor ate o webhook gravar o status da assinatura.
export function AtualizarSozinho() {
  const router = useRouter();
  const [tentativa, setTentativa] = useState(0);

  useEffect(() => {
    if (tentativa >= TENTATIVAS) return;
    const t = setTimeout(() => {
      router.refresh();
      setTentativa((n) => n + 1);
    }, INTERVALO_MS);
    return () => clearTimeout(t);
  }, [tentativa, router]);

  if (tentativa < TENTATIVAS) {
    return (
      <p className={s.carregando} aria-live="polite">
        Verificando…
      </p>
    );
  }
  return (
    <>
      <p className={s.alertaErro} role="alert">
        A confirmação ainda não chegou. Ela pode levar alguns minutos. Se o valor foi cobrado e nada
        mudar em 1 hora, fale com a gente.
      </p>
      <Link href="/minhas-compras" className={s.botao}>
        Ver minhas compras
      </Link>
    </>
  );
}
