'use client';

// M55-G3 · Botão que abre um formulário e fecha de novo: pelo "Cancelar", pelo
// "✕" ou sozinho depois de salvar (a mensagem de sucesso fica ao lado do botão).
// Substitui o <details> com setinha, que era pequeno e não deixava claro como sair.
import type { ReactNode } from 'react';
import { useCallback, useState } from 'react';
import type { AcaoState } from '../actions';
import { AcaoForm } from './AcaoForm';

type Acao = (estado: AcaoState, fd: FormData) => Promise<AcaoState>;

export function Gaveta({
  abrir,
  titulo,
  acao,
  rotulo,
  children,
  pequeno,
  secundario,
}: {
  abrir: string;
  titulo?: string;
  acao: Acao;
  rotulo: string;
  children: ReactNode;
  pequeno?: boolean;
  secundario?: boolean;
}) {
  const [aberto, setAberto] = useState(false);
  const [aviso, setAviso] = useState<string | null>(null);
  const fechar = useCallback(() => setAberto(false), []);
  const salvou = useCallback((mensagem: string) => {
    setAviso(mensagem);
    setAberto(false);
  }, []);

  if (!aberto) {
    return (
      <div className={pequeno ? 'cc-fin-gaveta-fechada mini' : 'cc-fin-gaveta-fechada'}>
        <button
          type="button"
          className={pequeno ? 'cc-fin-mini' : 'pf-button cc-fin-abrir'}
          aria-expanded="false"
          onClick={() => {
            setAviso(null);
            setAberto(true);
          }}
        >
          {abrir}
        </button>
        {aviso && <p className="pf-success">{aviso}</p>}
      </div>
    );
  }

  if (pequeno) {
    return (
      <div className="cc-fin-gaveta-mini">
        <AcaoForm acao={acao} rotulo={rotulo} linha secundario={secundario} onSucesso={salvou} onCancelar={fechar} rotuloCancelar="Voltar">
          {children}
        </AcaoForm>
      </div>
    );
  }

  return (
    <div className="cc-fin-gaveta">
      <div className="cc-fin-gaveta-topo">
        <strong>{titulo ?? abrir}</strong>
        <button type="button" className="cc-fin-fechar" onClick={fechar} aria-label="Fechar sem salvar" title="Fechar sem salvar">
          ✕
        </button>
      </div>
      <AcaoForm acao={acao} rotulo={rotulo} secundario={secundario} onSucesso={salvou} onCancelar={fechar}>
        {children}
      </AcaoForm>
    </div>
  );
}
