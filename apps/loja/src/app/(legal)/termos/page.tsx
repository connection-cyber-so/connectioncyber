import type { Metadata } from "next";
import Link from "next/link";
import { ATUALIZACAO_LEGAL, EMPRESA } from "@/lib/empresa";
import { MARCA } from "@/lib/marca";
import s from "../legal.module.css";

// Texto aprovado pelo Joaquim em 06/12/2026 (passo 11). Mudou o texto? Troque ATUALIZACAO_LEGAL.
export const metadata: Metadata = {
  title: "Termos de Uso",
  description: `Regras de assinatura, pagamento, cancelamento e garantia da loja ${MARCA}.`,
};

const email = <a href={`mailto:${EMPRESA.email}`}>{EMPRESA.email}</a>;

export default function Termos() {
  return (
    <>
      <h1>Termos de Uso</h1>
      <p className={s.atualizacao}>Última atualização: {ATUALIZACAO_LEGAL}</p>

      <h2>1. Quem somos</h2>
      <p>
        A loja {MARCA} ({EMPRESA.site}) é mantida por {EMPRESA.razaoSocial}, {EMPRESA.tipo}, CNPJ{" "}
        {EMPRESA.cnpj}, com endereço na {EMPRESA.endereco}. Contato: {email}.
      </p>
      <p>
        Ao criar uma conta ou assinar um plano, você concorda com estes Termos e com a nossa{" "}
        <Link href="/privacidade">Política de Privacidade</Link>.
      </p>

      <h2>2. O que vendemos</h2>
      <p>
        Vendemos assinaturas de planos (Essencial, Negócio e Completo). Cada plano dá acesso a um
        conjunto de sistemas, apps, cursos e materiais digitais, listados na seção{" "}
        <Link href="/#planos">Planos</Link> da página inicial. Um plano maior inclui tudo o que os
        menores incluem.
      </p>
      <p>
        Podemos incluir, atualizar ou retirar produtos do catálogo. Se retirarmos um produto que faz
        parte do seu plano, avisamos por e-mail com pelo menos 30 dias de antecedência, e você pode
        cancelar sem multa.
      </p>

      <h2>3. Sua conta</h2>
      <ul>
        <li>Para assinar, você cria uma conta com nome, e-mail e senha.</li>
        <li>Você precisa ter 18 anos ou mais e informar dados verdadeiros.</li>
        <li>
          A conta é pessoal. Não compartilhe a senha. Se suspeitar de uso indevido, troque a senha e
          nos avise.
        </li>
      </ul>

      <h2>4. Pagamento e renovação</h2>
      <ul>
        <li>
          O pagamento é feito pelo Mercado Pago, com cartão de crédito. Nós não vemos nem guardamos
          o número do seu cartão.
        </li>
        <li>
          A assinatura se renova sozinha: a cada mês no plano mensal, ou a cada 12 meses no plano
          anual (que custa o valor de 10 mensalidades).
        </li>
        <li>Os preços estão em reais e aparecem antes do pagamento.</li>
        <li>
          Se o preço mudar, avisamos por e-mail com pelo menos 30 dias de antecedência. O novo preço
          só vale a partir da cobrança seguinte ao aviso, e você pode cancelar antes dela.
        </li>
      </ul>

      <h2>5. Liberação do acesso</h2>
      <p>
        O acesso começa quando o Mercado Pago confirma o pagamento. A liberação dos produtos do
        plano é feita pela nossa equipe em até 1 dia útil. A situação da sua assinatura e dos
        produtos fica em <Link href="/minhas-compras">Minhas compras</Link>.
      </p>

      <h2>6. Cobrança recusada</h2>
      <p>
        Se o cartão recusar uma cobrança, mostramos um aviso em Minhas compras com o link para trocar
        o cartão no Mercado Pago. O Mercado Pago pode tentar cobrar de novo. Se a cobrança não for
        paga, a assinatura pode ser cancelada, e o acesso termina no fim do último período pago.
      </p>

      <h2>7. Cancelamento</h2>
      <p>
        Você pode cancelar quando quiser, em Minhas compras, sem multa. Depois de cancelar, não há
        novas cobranças e você continua usando os produtos até o fim do período já pago.
      </p>
      <p>
        Fora do prazo de arrependimento (item 8), não há devolução proporcional do período restante.
      </p>

      <h2>8. Arrependimento e garantia de 7 dias</h2>
      <p>
        Você pode desistir em até 7 dias corridos depois do primeiro pagamento da assinatura e
        receber o valor de volta por inteiro (Código de Defesa do Consumidor, art. 49). Para pedir,
        escreva para {email} a partir do e-mail da sua conta.
      </p>
      <p>
        O estorno é feito pelo Mercado Pago, no mesmo cartão, e o prazo para aparecer na fatura
        depende do banco emissor. Com o estorno, o acesso aos produtos é encerrado. A garantia vale
        só para o primeiro pagamento; as renovações seguem o item 7.
      </p>

      <h2>9. Nota fiscal</h2>
      <p>
        Emitimos nota fiscal de serviço das cobranças pagas. Para a nota sair no seu CPF ou no CNPJ
        da sua empresa, mande o número para {email}.
      </p>

      <h2>10. Uso permitido</h2>
      <p>
        Os produtos são licenciados para uso seu ou do seu negócio enquanto a assinatura estiver
        ativa. Não é permitido:
      </p>
      <ul>
        <li>revender, alugar ou redistribuir os produtos, cursos ou materiais;</li>
        <li>compartilhar o acesso com pessoas fora da sua conta;</li>
        <li>copiar, gravar ou publicar as aulas e materiais;</li>
        <li>tentar burlar a segurança da loja ou dos sistemas.</li>
      </ul>
      <p>
        Os direitos sobre os produtos, marcas e conteúdos continuam sendo da {MARCA} ou dos seus
        autores. Se houver violação destas regras, podemos suspender o acesso depois de avisar você
        por e-mail.
      </p>

      <h2>11. Disponibilidade</h2>
      <p>
        Trabalhamos para manter a loja e os produtos no ar, mas pode haver pausas para manutenção ou
        falhas de terceiros (hospedagem, Mercado Pago, internet). Quando uma pausa planejada afetar o
        uso, avisamos antes sempre que possível.
      </p>

      <h2>12. Responsabilidade</h2>
      <p>
        Respondemos pelos produtos e serviços que vendemos, nos termos do Código de Defesa do
        Consumidor. Não respondemos por danos causados por uso fora destes Termos, por falhas do seu
        equipamento ou da sua internet, ou por dados que você mesmo apagar.
      </p>

      <h2>13. Mudanças nestes Termos</h2>
      <p>
        Se mudarmos estes Termos, publicamos a nova versão nesta página com a data de atualização.
        Mudanças importantes são avisadas por e-mail antes de valer.
      </p>

      <h2>14. Lei e foro</h2>
      <p>
        Estes Termos seguem as leis do Brasil. Fica eleito o foro do domicílio do consumidor.
      </p>
    </>
  );
}
