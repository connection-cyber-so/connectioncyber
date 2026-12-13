"use client";

import { useState, type InputHTMLAttributes } from "react";
import s from "./CampoSenha.module.css";

type Props = Omit<InputHTMLAttributes<HTMLInputElement>, "type"> & { className?: string };

// Campo de senha com botao para mostrar o que foi digitado.
export function CampoSenha({ className, ...props }: Props) {
  const [visivel, setVisivel] = useState(false);
  return (
    <div className={s.caixa}>
      <input {...props} type={visivel ? "text" : "password"} className={className} />
      <button
        type="button"
        className={s.mostrar}
        onClick={() => setVisivel((v) => !v)}
        aria-pressed={visivel}
        aria-controls={props.id}
      >
        {visivel ? "Ocultar" : "Mostrar"}
      </button>
    </div>
  );
}
