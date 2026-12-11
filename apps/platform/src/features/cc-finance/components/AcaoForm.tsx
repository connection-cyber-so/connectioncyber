'use client';

// M55-G3 · Formulário genérico para as ações do financeiro: mostra o botão,
// o "Salvando…" e a mensagem de erro ou de sucesso devolvida pela server action.
import type { ReactNode } from 'react';
import { useActionState, useEffect, useRef } from 'react';
import { useFormStatus } from 'react-dom';
import type { AcaoState } from '../actions';

type Acao = (estado: AcaoState, fd: FormData) => Promise<AcaoState>;

function Botao({ rotulo, secundario }: { rotulo: string; secundario?: boolean }) {
  const { pending } = useFormStatus();
  return (
    <button className={secundario ? 'pf-button pf-button-secondary' : 'pf-button'} type="submit" disabled={pending}>
      {pending ? 'Salvando…' : rotulo}
    </button>
  );
}

export function AcaoForm({
  acao,
  rotulo,
  children,
  linha,
  secundario,
  onSucesso,
  onCancelar,
  rotuloCancelar = 'Cancelar',
}: {
  acao: Acao;
  rotulo: string;
  children?: ReactNode;
  linha?: boolean;
  secundario?: boolean;
  onSucesso?: (mensagem: string) => void;
  onCancelar?: () => void;
  rotuloCancelar?: string;
}) {
  const [estado, formAction] = useActionState(acao, { error: null, ok: null });
  const avisado = useRef<AcaoState | null>(null);
  useEffect(() => {
    if (estado.ok && onSucesso && avisado.current !== estado) {
      avisado.current = estado;
      onSucesso(estado.ok);
    }
  }, [estado, onSucesso]);

  return (
    <form action={formAction} className={linha ? 'cc-fin-linha' : 'cc-fin-form'}>
      {children}
      <div className="cc-fin-botoes">
        <Botao rotulo={rotulo} secundario={secundario} />
        {onCancelar && (
          <button type="button" className="pf-button pf-button-secondary" onClick={onCancelar}>
            {rotuloCancelar}
          </button>
        )}
      </div>
      {estado.error && <p className="pf-error">{estado.error}</p>}
      {estado.ok && !onSucesso && <p className="pf-success">{estado.ok}</p>}
    </form>
  );
}
