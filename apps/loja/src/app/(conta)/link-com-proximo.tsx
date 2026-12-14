"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import type { ReactNode } from "react";

// Link entre as telas de conta que leva junto o `proximo` (ex.: voltar ao plano escolhido).
export function LinkComProximo({
  href,
  className,
  children,
}: {
  href: string;
  className?: string;
  children: ReactNode;
}) {
  const proximo = useSearchParams().get("proximo");
  const destino = proximo ? `${href}?proximo=${encodeURIComponent(proximo)}` : href;
  return (
    <Link href={destino} className={className}>
      {children}
    </Link>
  );
}
