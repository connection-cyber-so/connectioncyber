"use client";

import { startTransition, useActionState, useEffect, useRef } from "react";
import {
  concederManual,
  liberarPlano,
  revogar,
  type EstadoAdmin,
} from "@/actions/admin/acessos";
import s from "./admin.module.css";

function Retorno({ estado }: { estado: EstadoAdmin }) {
  if (estado.erro) {
    return (
      <p className={s.erro} role="alert">
        {estado.erro}
      </p>
    );
  }
  if (estado.ok) {
    return (
      <p className={s.ok} role="status">
        {estado.ok}
      </p>
    );
  }
  return null;
}

export function BotaoLiberarPlano({ id }: { id: string }) {
  const [estado, acao, enviando] = useActionState<EstadoAdmin, FormData>(liberarPlano, {});
  return (
    <form action={acao} className={s.inline}>
      <input type="hidden" name="id" value={id} />
      <button type="submit" disabled={enviando} className={s.botaoPequeno}>
        {enviando ? "Liberando…" : "Liberar produtos do plano"}
      </button>
      <Retorno estado={estado} />
    </form>
  );
}

export function FormConceder({ produtos }: { produtos: { id: string; nome: string }[] }) {
  const [estado, acao, enviando] = useActionState<EstadoAdmin, FormData>(concederManual, {});
  const formRef = useRef<HTMLFormElement>(null);
  // Limpa so quando deu certo; com erro os campos ficam para corrigir (o action={} do React limpa sempre).
  useEffect(() => {
    if (estado.ok) formRef.current?.reset();
  }, [estado]);
  return (
    <form
      ref={formRef}
      className={s.grade}
      onSubmit={(e) => {
        e.preventDefault();
        const dados = new FormData(e.currentTarget);
        startTransition(() => acao(dados));
      }}
    >
      <label>
        <span>E-mail da conta</span>
        <input name="email" type="email" required autoComplete="off" />
      </label>
      <label>
        <span>Produto</span>
        <select name="produto" required defaultValue="">
          <option value="" disabled>
            Escolha
          </option>
          {produtos.map((p) => (
            <option key={p.id} value={p.id}>
              {p.nome}
            </option>
          ))}
        </select>
      </label>
      <label>
        <span>Origem</span>
        <select name="origem" defaultValue="manual">
          <option value="manual">Manual (pago por fora)</option>
          <option value="cortesia">Cortesia</option>
        </select>
      </label>
      <label>
        <span>Válido até (vazio = sem prazo)</span>
        <input name="ate" type="date" />
      </label>
      <label className={s.largo}>
        <span>Motivo (obrigatório)</span>
        <input name="motivo" required minLength={3} maxLength={200} />
      </label>
      <div className={s.largo}>
        <button type="submit" disabled={enviando} className={s.botao}>
          {enviando ? "Liberando…" : "Liberar acesso"}
        </button>
        <Retorno estado={estado} />
      </div>
    </form>
  );
}

export function FormRevogar({ id }: { id: string }) {
  const [estado, acao, enviando] = useActionState<EstadoAdmin, FormData>(revogar, {});
  return (
    <details className={s.revogar}>
      <summary>Revogar</summary>
      <form action={acao} className={s.inline}>
        <input type="hidden" name="id" value={id} />
        <input name="motivo" required minLength={3} maxLength={200} placeholder="Motivo" />
        <button type="submit" disabled={enviando} className={s.botaoPequenoPerigo}>
          {enviando ? "Revogando…" : "Confirmar"}
        </button>
        <Retorno estado={estado} />
      </form>
    </details>
  );
}
