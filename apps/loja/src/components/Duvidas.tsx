import { EMPRESA } from "@/lib/empresa";
import s from "./Duvidas.module.css";

// Respostas alinhadas ao lancamento (L1: so assinatura; L7: nota manual; D9: sem CPF
// guardado) e aos Termos de Uso (passo 11, 06/12/2026).
const perguntas = [
  {
    p: "Posso comprar um produto avulso?",
    r: "Por enquanto, não. No lançamento a loja vende só assinatura: você usa todos os produtos do plano enquanto ela estiver ativa. A compra avulsa chega depois.",
  },
  {
    p: "Posso trocar de plano depois?",
    r: `Pode. Por enquanto a troca é feita pelo atendimento: escreva para ${EMPRESA.email} dizendo o plano que quer, e combinamos a mudança sem cobrar duas vezes pelo mesmo período.`,
  },
  {
    p: "Como cancelo?",
    r: "Entre na sua conta, abra Minhas compras e clique em Cancelar assinatura. Você continua usando até o fim do período já pago. Não há multa.",
  },
  {
    p: "E se eu me arrepender?",
    r: "Em até 7 dias depois do primeiro pagamento, devolvemos o valor inteiro. Peça pelo e-mail de atendimento; os detalhes estão nos Termos de Uso.",
  },
  {
    p: "Vocês emitem nota fiscal?",
    r: `Sim, das cobranças pagas. Para a nota sair no seu CPF ou no CNPJ da sua empresa, mande o número para ${EMPRESA.email}.`,
  },
];

export default function Duvidas() {
  return (
    <section id="duvidas" className={s.duvidas} aria-labelledby="titulo-duvidas">
      <div className={`envelope ${s.grade}`}>
        <h2 id="titulo-duvidas" className={s.titulo}>
          Dúvidas
        </h2>
        <div className={s.lista}>
          {perguntas.map((q) => (
            <details key={q.p} className={s.item}>
              <summary>{q.p}</summary>
              <p>{q.r}</p>
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}
