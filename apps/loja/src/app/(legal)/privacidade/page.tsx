import type { Metadata } from "next";
import Link from "next/link";
import { ATUALIZACAO_LEGAL, EMPRESA } from "@/lib/empresa";
import { MARCA } from "@/lib/marca";
import s from "../legal.module.css";

// Texto aprovado pelo Joaquim em 06/12/2026 (passo 11). Mudou o texto? Troque ATUALIZACAO_LEGAL.
// Trocou de fornecedor? Atualize a secao 4. E-mails da conta saem pelo Resend desde 07/12/2026 (D6); aviso interno de venda tambem (12b, aprovado pelo Joaquim em 07/12).
export const metadata: Metadata = {
  title: "Política de Privacidade",
  description: `Quais dados pessoais a loja ${MARCA} coleta, para quê e como exercer seus direitos (LGPD).`,
};

const email = <a href={`mailto:${EMPRESA.email}`}>{EMPRESA.email}</a>;

const dados = [
  {
    dado: "Nome, e-mail e senha",
    origem:
      "Você informa ao criar a conta. A senha é guardada de forma criptografada; ninguém da equipe consegue lê-la.",
  },
  {
    dado: "Plano, ciclo, valor, situação da assinatura, datas de cobrança e códigos do pagamento",
    origem: "Do Mercado Pago, quando você assina e a cada cobrança.",
  },
  {
    dado: "Produtos liberados para você e até quando",
    origem: "Registrados pela nossa equipe ao liberar o acesso.",
  },
  { dado: "Motivo do cancelamento (opcional)", origem: "Você escolhe ao cancelar, se quiser." },
  {
    dado: "CPF ou CNPJ (opcional)",
    origem: "Só se você mandar para a nota fiscal sair no seu documento.",
  },
  {
    dado: "Registros técnicos: endereço IP, navegador, data e hora de acesso",
    origem: "Gerados automaticamente pela hospedagem e pelo sistema de login.",
  },
];

const usos = [
  {
    uso: "Criar e manter sua conta, cobrar a assinatura, liberar os produtos e mostrar sua situação em Minhas compras",
    base: "Execução do contrato",
  },
  { uso: "Emitir nota fiscal e guardar registros fiscais", base: "Cumprimento de obrigação legal" },
  {
    uso: "Guardar registros de acesso",
    base: "Cumprimento de obrigação legal (Marco Civil da Internet, art. 15)",
  },
  { uso: "Segurança da conta e prevenção de fraude", base: "Legítimo interesse" },
  {
    uso: "Entender por que as pessoas cancelam e melhorar os produtos (motivo do cancelamento)",
    base: "Legítimo interesse",
  },
];

export default function Privacidade() {
  return (
    <>
      <h1>Política de Privacidade</h1>
      <p className={s.atualizacao}>Última atualização: {ATUALIZACAO_LEGAL}</p>
      <p>
        Esta política explica quais dados pessoais a loja {MARCA} coleta, para quê, com quem
        compartilha e como você exerce seus direitos, conforme a Lei Geral de Proteção de Dados (Lei
        13.709/2018, LGPD).
      </p>

      <h2>1. Quem cuida dos seus dados</h2>
      <p>
        O controlador dos dados é {EMPRESA.razaoSocial}, {EMPRESA.tipo}, CNPJ {EMPRESA.cnpj}, com
        endereço na {EMPRESA.endereco}.
      </p>
      <p>
        Canal para assuntos de dados pessoais: {email}. Por ser agente de tratamento de pequeno
        porte, a empresa não é obrigada a indicar um encarregado (Resolução CD/ANPD nº 2/2022, art.
        11), e todos os pedidos sobre seus dados são atendidos por este canal.
      </p>

      <h2>2. Quais dados coletamos</h2>
      <table className={s.tabela}>
        <thead>
          <tr>
            <th scope="col">Dado</th>
            <th scope="col">Como chega até nós</th>
          </tr>
        </thead>
        <tbody>
          {dados.map((d) => (
            <tr key={d.dado}>
              <td>{d.dado}</td>
              <td>{d.origem}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p>
        <strong>Não guardamos</strong> o número do cartão. Ele fica com o Mercado Pago, que pede o
        que for necessário no pagamento.
      </p>

      <h2>3. Para que usamos e com qual base legal</h2>
      <table className={s.tabela}>
        <thead>
          <tr>
            <th scope="col">Uso</th>
            <th scope="col">Base legal (LGPD, art. 7º)</th>
          </tr>
        </thead>
        <tbody>
          {usos.map((u) => (
            <tr key={u.uso}>
              <td>{u.uso}</td>
              <td>{u.base}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p>
        Só enviamos e-mails sobre a sua conta e assinatura. Não enviamos propaganda sem o seu
        consentimento.
      </p>

      <h2>4. Com quem compartilhamos</h2>
      <p>Não vendemos seus dados. Compartilhamos só o necessário com:</p>
      <ul>
        <li>
          <strong>Mercado Pago</strong>: processa o pagamento e a assinatura.
        </li>
        <li>
          <strong>Supabase</strong>: guarda o banco de dados e cuida do login.
        </li>
        <li>
          <strong>Resend</strong>: envia os e-mails da conta (confirmação de cadastro e troca de
          senha) e o aviso interno de cada nova assinatura, com o seu nome e e-mail, para a nossa
          equipe liberar o acesso.
        </li>
        <li>
          <strong>Vercel</strong>: hospeda o site.
        </li>
        <li>
          <strong>Contabilidade</strong>: só os dados necessários para as notas fiscais.
        </li>
        <li>
          <strong>Autoridades públicas</strong>, quando a lei ou uma ordem judicial exigir.
        </li>
      </ul>
      <p>
        Alguns desses fornecedores guardam dados em servidores fora do Brasil. Nesses casos, a
        transferência segue as garantias do art. 33 da LGPD (contratos com cláusulas de proteção de
        dados).
      </p>

      <h2>5. Cookies</h2>
      <p>
        Usamos só cookies necessários para manter você conectado à sua conta. Não usamos cookies de
        publicidade nem de rastreamento de terceiros.
      </p>

      <h2>6. Por quanto tempo guardamos</h2>
      <ul>
        <li>
          <strong>Dados da conta</strong>: enquanto a conta existir.
        </li>
        <li>
          <strong>Registros de pagamento e notas fiscais</strong>: 5 anos depois da última
          cobrança, pelo prazo da legislação fiscal, mesmo que você peça a exclusão da conta.
        </li>
        <li>
          <strong>Registros de acesso (IP, data e hora)</strong>: 6 meses (Marco Civil da Internet).
        </li>
      </ul>
      <p>Depois desses prazos, os dados são apagados ou anonimizados.</p>

      <h2>7. Seus direitos</h2>
      <p>Você pode pedir, a qualquer momento (LGPD, art. 18):</p>
      <ul>
        <li>confirmação de que tratamos seus dados e acesso a eles;</li>
        <li>correção de dados incompletos ou errados;</li>
        <li>anonimização, bloqueio ou eliminação de dados desnecessários;</li>
        <li>portabilidade dos dados;</li>
        <li>
          exclusão da conta: encerramos o acesso e apagamos o que não for obrigatório guardar; os
          registros fiscais do item 6 ficam guardados pelo prazo legal;
        </li>
        <li>informação sobre com quem compartilhamos seus dados.</li>
      </ul>
      <p>
        Para pedir, escreva para {email} a partir do e-mail da sua conta. Respondemos em até 15
        dias. Você também pode reclamar à Autoridade Nacional de Proteção de Dados (ANPD).
      </p>

      <h2>8. Segurança</h2>
      <p>
        O site usa conexão criptografada (HTTPS), a senha é guardada criptografada e cada cliente só
        enxerga os próprios dados. O acesso da equipe aos dados é restrito a quem precisa para
        atender você.
      </p>

      <h2>9. Menores de idade</h2>
      <p>
        A loja é para maiores de 18 anos. Não coletamos dados de crianças e adolescentes de
        propósito.
      </p>

      <h2>10. Mudanças nesta política</h2>
      <p>
        Se mudarmos esta política, publicamos a nova versão nesta página com a data de atualização.
        Mudanças importantes são avisadas por e-mail. Veja também os{" "}
        <Link href="/termos">Termos de Uso</Link>.
      </p>
    </>
  );
}
