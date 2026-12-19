// Camada de e-mail da empresa (F6.5) — envio via API do Resend com trilha
// em email_messages (0010): fila local ANTES do envio (Idempotency-Key = id
// da linha) e status evolui queued → sent → (webhook) delivered/opened/
// bounced. Sem RESEND_API_KEY continua no-op (dev sem credencial): nada é
// gravado nem enviado. Recebimento entra na mesma tabela via
// /api/webhooks/resend (Etapa 3). Segredos só em env do servidor.

import { createAdminClient } from "@/lib/supabase/admin";
import { getCurrentTenantId } from "@/lib/tenant";
import { getMarca } from "@/lib/marca";
import { nomeParaCaminho } from "@/lib/email-anexos";

type ResultadoEnvio = { ok: boolean; motivo?: string; id?: string };

export type OpcoesEnvio = {
  replyTo?: string;
  fonte?: "system" | "manual";
  actorUserId?: string | null;
  relatedEntity?: string | null;
  relatedId?: string | null;
  inReplyTo?: string | null;
  threadId?: string | null;
  // Copia gravada na trilha (email_messages) no lugar do html enviado.
  // Usada quando o e-mail leva um link secreto (redefinir senha, NDP 069e2ab):
  // a equipe le a Caixa de e-mails e nao pode ver o link de outra pessoa.
  htmlTrilha?: string;
  // Anexos enviados pela Caixa de e-mail (NDP c6aafcc). Os limites ficam em
  // src/lib/email-anexos.ts e são conferidos antes de chegar aqui.
  anexos?: AnexoEnvio[];
};

export type AnexoEnvio = { filename: string; contentType: string | null; dados: Buffer };

// Endereço da API da Resend. RESEND_API_URL só existe no teste local (E2E com
// servidor falso em 127.0.0.1); em produção fica vazio e vale o padrão.
export function apiResend(): string {
  return (process.env.RESEND_API_URL || "https://api.resend.com").replace(/\/+$/, "");
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export function resendConfigurado(): boolean {
  return Boolean(process.env.RESEND_API_KEY);
}

// M56-G2: sem remetente fixo da Nuvem de Papel. O endereço vem de
// RESEND_FROM (domínio verificado no Resend); sem ele, nada é enviado.
// O nome de exibição, quando RESEND_FROM não traz um, é o da loja.
async function remetente(): Promise<{ email: string; nome: string | null } | null> {
  const bruto = (process.env.RESEND_FROM ?? "").trim();
  if (!bruto) return null;
  const m = /^(.*)<([^>]+)>$/.exec(bruto);
  const email = (m ? m[2] : bruto).trim();
  if (!EMAIL_RE.test(email)) return null;
  const nome = m ? m[1].trim().replace(/^"|"$/g, "") : "";
  return { email, nome: nome || (await getMarca()).nome };
}

// Remetente pronto para a API da Resend ("Nome" <email>), usado também pela
// conta "empresa" do cliente de e-mail (email-envio.ts). null = sem
// RESEND_FROM válido: nada é enviado. Substitui o remetenteBruto() da NDP,
// que tinha o endereço da Nuvem de Papel como padrão (SYNC-NDP-02).
export async function remetenteFormatado(): Promise<string | null> {
  const de = await remetente();
  if (!de) return null;
  return de.nome ? `"${de.nome.replace(/["\\<>\r\n]/g, "")}" <${de.email}>` : de.email;
}

// Caixa de avisos internos (ex.: novo pedido de revenda para o master):
// EMAIL_AVISOS, senão o e-mail do cadastro da empresa. Vazio = não envia.
export async function emailAvisos(): Promise<string> {
  return process.env.EMAIL_AVISOS || (await getMarca()).email;
}

function escaparHtml(valor: string): string {
  return valor
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

function brl(valor: number): string {
  return valor.toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
}

export function codigoPedido(pedidoId: string): string {
  return "#" + pedidoId.slice(0, 8).toUpperCase();
}

function rodape(): string {
  return (
    '<p style="color:#8A8296;font-size:12px;margin-top:24px">' +
    "Esta é uma mensagem automática.</p>"
  );
}

export async function enviarEmail(
  destinatario: string,
  assunto: string,
  html: string,
  opcoes: OpcoesEnvio = {}
): Promise<ResultadoEnvio> {
  const para = (destinatario ?? "").trim().toLowerCase();
  if (!EMAIL_RE.test(para)) return { ok: false, motivo: "destinatario_invalido" };

  if (!resendConfigurado()) {
    console.info(
      `[email] RESEND_API_KEY ausente — nada enviado. para=${para} assunto="${assunto}" (${html.length}b)`
    );
    return { ok: false, motivo: "resend_ausente" };
  }

  const de = await remetente();
  if (!de) {
    console.info(`[email] RESEND_FROM ausente ou inválido — nada enviado. para=${para} assunto="${assunto}"`);
    return { ok: false, motivo: "remetente_ausente" };
  }
  const admin = createAdminClient();

  // 1) fila local: sem trilha não envia (idempotência + auditoria da caixa)
  const { data: linha, error: erroInsert } = await admin
    .from("email_messages")
    .insert({
      tenant_id: getCurrentTenantId(),
      direction: "outbound",
      status: "queued",
      source: opcoes.fonte ?? "system",
      from_email: de.email,
      from_name: de.nome,
      to_emails: [para],
      reply_to: opcoes.replyTo ? [opcoes.replyTo] : [],
      subject: assunto,
      html: opcoes.htmlTrilha ?? html,
      actor_user_id: opcoes.actorUserId ?? null,
      related_entity: opcoes.relatedEntity ?? null,
      related_id: opcoes.relatedId ?? null,
      in_reply_to: opcoes.inReplyTo ?? null,
      thread_id: opcoes.threadId ?? null,
    })
    .select("id")
    .single();
  if (erroInsert || !linha) {
    console.error("[email] fila local falhou:", erroInsert?.message);
    return { ok: false, motivo: "fila_falhou" };
  }

  const falhar = async (motivo: string): Promise<ResultadoEnvio> => {
    await admin
      .from("email_messages")
      .update({ status: "failed", error: motivo, updated_at: new Date().toISOString() })
      .eq("id", linha.id);
    return { ok: false, motivo, id: linha.id };
  };

  // 1b) cópia dos anexos no bucket privado (a aba Enviados mostra e baixa).
  // Best-effort, como no recebimento: se a cópia falhar o e-mail sai igual.
  const anexos = opcoes.anexos ?? [];
  if (anexos.length > 0) {
    const guardados: {
      filename: string;
      content_type: string | null;
      size: number;
      storage_path?: string;
    }[] = [];
    for (const [i, a] of anexos.entries()) {
      const caminho = `enviados/${linha.id}/${i + 1}-${nomeParaCaminho(a.filename)}`;
      const up = await admin.storage.from("email-attachments").upload(caminho, a.dados, {
        contentType: a.contentType || "application/octet-stream",
        upsert: true,
      });
      if (up.error) console.error("[email] cópia do anexo falhou:", up.error.message);
      guardados.push({
        filename: a.filename,
        content_type: a.contentType,
        size: a.dados.length,
        ...(up.error ? {} : { storage_path: caminho }),
      });
    }
    await admin.from("email_messages").update({ attachments: guardados }).eq("id", linha.id);
  }

  // 2) envio na API do Resend (Idempotency-Key = id da fila local)
  try {
    const resp = await fetch(`${apiResend()}/emails`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
        "Content-Type": "application/json",
        "Idempotency-Key": linha.id,
      },
      body: JSON.stringify({
        // nome entre aspas: o nome da loja pode ter vírgula ou ponto
        from: (await remetenteFormatado()) ?? de.email,
        to: [para],
        subject: assunto,
        html,
        ...(opcoes.replyTo ? { reply_to: [opcoes.replyTo] } : {}),
        ...(anexos.length > 0
          ? {
              attachments: anexos.map((a) => ({
                filename: a.filename,
                content: a.dados.toString("base64"),
              })),
            }
          : {}),
      }),
      signal: AbortSignal.timeout(anexos.length > 0 ? 30000 : 15000),
    });
    const corpo = (await resp.json().catch(() => null)) as {
      id?: string;
      data?: { id?: string };
      message?: string;
      name?: string;
    } | null;
    // a API do Resend devolve {id} no topo (o wrapper data é legado)
    const resendId = corpo?.id ?? corpo?.data?.id;
    if (!resp.ok || !resendId) {
      const motivo = corpo?.name || corpo?.message || `http_${resp.status}`;
      return await falhar(motivo);
    }
    await admin
      .from("email_messages")
      .update({
        status: "sent",
        resend_id: resendId,
        updated_at: new Date().toISOString(),
      })
      .eq("id", linha.id);
    return { ok: true, id: linha.id };
  } catch (e) {
    return await falhar(e instanceof Error ? e.message.slice(0, 200) : "falha_rede");
  }
}

// --------------------------------------------------------------- templates --
export function templateConvite(
  nome: string,
  email: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || email);
  const emailSeguro = escaparHtml(email);
  return {
    assunto: "Seu acesso à equipe da loja foi criado",
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>Seu acesso à área da equipe da loja foi criado com o e-mail <strong>${emailSeguro}</strong>.</p>`,
      `<p>Use a senha que foi informada fora deste e-mail. Se precisar redefini-la, use “Esqueci minha senha” na tela de login.</p>`,
      rodape(),
    ].join(""),
  };
}

// Redefinir senha (NDP 069e2ab, 17/12/2026). O link leva o token: vai so no
// e-mail enviado; a trilha guarda `htmlTrilha`, sem o link. M56: o nome e o
// da loja (getMarca), e o assunto e fixo porque o limite de 1 pedido a cada
// 2 minutos procura por ele na trilha.
export const ASSUNTO_REDEFINIR_SENHA = "Redefinir sua senha";

export function templateRedefinirSenha(
  link: string,
  nomeLoja: string
): { assunto: string; html: string; htmlTrilha: string } {
  const lojaSegura = escaparHtml(nomeLoja || "loja");
  const corpo = (alvo: string) =>
    [
      "<p>Olá,</p>",
      `<p>Recebemos um pedido para redefinir a senha da sua conta na ${lojaSegura}.</p>`,
      alvo,
      "<p>O link vale por 1 hora e só pode ser usado uma vez.</p>",
      "<p>Se não foi você que pediu, ignore este e-mail: sua senha continua a mesma.</p>",
      rodape(),
    ].join("");
  const linkSeguro = escaparHtml(link);
  return {
    assunto: ASSUNTO_REDEFINIR_SENHA,
    html: corpo(
      `<p><a href="${linkSeguro}" style="display:inline-block;padding:12px 22px;border-radius:999px;` +
        `background:#111;color:#fff;font-weight:700;text-decoration:none">Criar nova senha</a></p>` +
        `<p style="font-size:12px;color:#555">Se o botão não abrir, copie este endereço no navegador:<br>${linkSeguro}</p>`
    ),
    htmlTrilha: corpo("<p>[link de redefinição oculto nesta cópia]</p>"),
  };
}

export function templatePedidoCriado(
  nome: string,
  codigo: string,
  total: number
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pedido ${codigo} recebido`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>Recebemos o seu pedido <strong>${codigo}</strong> no valor de <strong>${brl(total)}</strong>.</p>`,
      "<p>Assim que o pagamento for confirmado, ele entra em separação. Você pode acompanhar em Minha conta → Meus pedidos.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoPago(
  nome: string,
  codigo: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pagamento do pedido ${codigo} confirmado`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>O pagamento do pedido <strong>${codigo}</strong> foi confirmado — ele já está sendo separado.</p>`,
      "<p>Acompanhe o status em Minha conta → Meus pedidos.</p>",
      rodape(),
    ].join(""),
  };
}

// avisos de status do pedido (F4 logística / entrega 2 "Notificação automática
// de clientes"): um template por transição de orders.status. Best-effort e
// mensagens de serviço — só o fato do pedido, sem propaganda (CDC).
export function templatePedidoSeparado(
  nome: string,
  codigo: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pedido ${codigo} em separação`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>O pedido <strong>${codigo}</strong> entrou em separação — já estamos preparando tudo.</p>`,
      "<p>Assim que sair para entrega, você recebe um novo aviso. Acompanhe em Minha conta → Meus pedidos.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoEnviado(
  nome: string,
  codigo: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pedido ${codigo} saiu para entrega`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>Boa notícia: o pedido <strong>${codigo}</strong> saiu para entrega.</p>`,
      "<p>Acompanhe o status em Minha conta → Meus pedidos.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoEntregue(
  nome: string,
  codigo: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pedido ${codigo} entregue`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>O pedido <strong>${codigo}</strong> foi entregue. Obrigado pela preferência!</p>`,
      "<p>Se algo não saiu como esperado, responda este e-mail e a gente resolve.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoCancelado(
  nome: string,
  codigo: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  return {
    assunto: `Pedido ${codigo} cancelado`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>O pedido <strong>${codigo}</strong> foi cancelado.</p>`,
      "<p>Se isso não foi o que você esperou, ou se quiser refazer o pedido, é só responder este e-mail.</p>",
      rodape(),
    ].join(""),
  };
}

// avisos de reativação e avaliação (entrega 4): sem IA, sem propaganda, só
// mensagem de serviço. Regra do Google: o pedido de avaliação sai para TODOS
// por igual (sem review gating) e nunca pede nota alta nem oferece vantagem.
export function templateReativacao(
  nome: string,
  primeiroItem: string,
  linkSair: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  const itemSeguro = escaparHtml(primeiroItem || "");
  return {
    assunto: "Tudo bem por aí? Temos novidades na loja",
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      "<p>Faz tempo que você passa por aqui e a gente queria saber como está tudo.</p>",
      itemSeguro
        ? `<p>Da última vez você levou <strong>${itemSeguro}</strong>. Se precisar de mais — ou de algo novo — é só falar.</p>`
        : "<p>Se precisar de alguma coisa — papelaria, presentes, material de escritório — é só falar.</p>",
      "<p>Se não quiser mais receber mensagens nossas, <a href=\"" +
        escaparHtml(linkSair) +
        "\">clique aqui para sair da lista</a>.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoAvaliado(
  nome: string,
  codigo: string,
  linkAvaliacao: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome || "cliente");
  const linkSeguro = escaparHtml(linkAvaliacao);
  return {
    assunto: `Obrigado pelo pedido ${codigo}! Avalie sua compra`,
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      `<p>Obrigado por comprar com a gente no pedido <strong>${codigo}</strong>.</p>`,
      "<p>Se puder, leva 30 segundos para avaliar a loja no Google. Sua opinião ajuda bastante quem está procurando onde comprar:</p>",
      `<p><a href="${linkSeguro}">Avaliar a loja no Google</a></p>`,
      "<p>Se algo não saiu como esperado, responda este e-mail e a gente resolve antes.</p>",
      rodape(),
    ].join(""),
  };
}

export function templateRevendaSolicitada(
  nome: string,
  email: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome);
  const emailSeguro = escaparHtml(email);
  return {
    assunto: "Novo pedido de revenda aguardando aprovação",
    html: [
      "<p>Olá,</p>",
      `<p><strong>${nomeSeguro}</strong> (${emailSeguro}) pediu conta de revenda e está <strong>pendente</strong> de aprovação.</p>`,
      "<p>Aprove ou rejeite em Configurações → Usuários.</p>",
      rodape(),
    ].join(""),
  };
}

export function templateRevendaAprovada(
  nome: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome);
  return {
    assunto: "Sua revenda foi aprovada",
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      "<p>Sua conta de revenda foi <strong>aprovada</strong> — a tabela de atacado já está liberada na vitrine.</p>",
      "<p>Entre com o seu e-mail e senha para comprar com preço de revenda.</p>",
      rodape(),
    ].join(""),
  };
}

export function templateRevendaRejeitada(
  nome: string
): { assunto: string; html: string } {
  const nomeSeguro = escaparHtml(nome);
  return {
    assunto: "Atualização sobre o seu pedido de revenda",
    html: [
      `<p>Olá ${nomeSeguro},</p>`,
      "<p>Não foi possível aprovar o seu pedido de revenda neste momento. Se quiser reenviar a solicitação ou falar com a equipe, responda este e-mail.</p>",
      rodape(),
    ].join(""),
  };
}

export function templatePedidoCompra(
  codigo: string,
  total: number
): { assunto: string; html: string } {
  return {
    assunto: `Novo pedido de compra ${codigo}`,
    html: [
      "<p>Olá,</p>",
      `<p>Emitimos o pedido de compra <strong>${codigo}</strong> no valor de <strong>${brl(total)}</strong>.</p>`,
      "<p>O acompanhamento (recebimentos e saldo a pagar) está no Portal do Fornecedor.</p>",
      rodape(),
    ].join(""),
  };
}

// Aviso interno de pedido corporativo (etapa 4 de "Contas do Cliente" -
// 21/11/2026): cada pedido PJ avisa a loja para o atendimento acompanhar de
// perto. E-mail agora; WhatsApp fica para quando houver conta Meta Business.
export type DadosAlertaCorporativo = {
  razaoSocial: string;
  cnpj: string;
  comprador: string;
  vendaNumero: string | null;
  pedidoId: string;
  total: number;
  condicao: string | null;
  vencimento: string | null;
  itens: { sku: string; nome: string; quantidade: number; total: number }[];
  entrega: { logradouro?: string | null; numero?: string | null; bairro?: string | null; cidade?: string | null; uf?: string | null; cep?: string | null } | null;
  observacao: string | null;
  linkPainel: string | null;
};

function cnpjFormatado(cnpj: string): string {
  const d = cnpj.replace(/\D/g, "");
  if (d.length !== 14) return cnpj;
  return `${d.slice(0, 2)}.${d.slice(2, 5)}.${d.slice(5, 8)}/${d.slice(8, 12)}-${d.slice(12)}`;
}

export function templateAlertaPedidoCorporativo(d: DadosAlertaCorporativo): { assunto: string; html: string } {
  const numero = d.vendaNumero || codigoPedido(d.pedidoId);
  const vence = d.vencimento ? d.vencimento.split("-").reverse().join("/") : null;
  const linhas = d.itens
    .map(
      (i) =>
        `<tr><td style="padding:4px 8px">${escaparHtml(i.sku)}</td><td style="padding:4px 8px">${escaparHtml(i.nome)}</td>` +
        `<td style="padding:4px 8px;text-align:right">${i.quantidade}</td><td style="padding:4px 8px;text-align:right">${brl(i.total)}</td></tr>`
    )
    .join("");
  const e = d.entrega;
  const entrega = e
    ? escaparHtml(
        [[e.logradouro, e.numero].filter(Boolean).join(", "), e.bairro, [e.cidade, e.uf].filter(Boolean).join("/"), e.cep]
          .filter(Boolean)
          .join(" - ")
      )
    : "Retirada na loja";
  return {
    assunto: `Pedido corporativo ${numero} - ${d.razaoSocial} - ${brl(d.total)}`,
    html: [
      "<p>Olá,</p>",
      `<p>Novo <strong>pedido corporativo</strong> de <strong>${escaparHtml(d.razaoSocial)}</strong> (CNPJ ${cnpjFormatado(d.cnpj)}), feito por ${escaparHtml(d.comprador)}.</p>`,
      `<p>Pedido <strong>${escaparHtml(numero)}</strong> · total <strong>${brl(d.total)}</strong>` +
        (d.condicao ? ` · ${escaparHtml(d.condicao)}` : "") +
        (vence ? ` · vence em ${vence}` : "") +
        "</p>",
      '<table style="border-collapse:collapse;font-size:14px"><thead><tr>' +
        '<th style="padding:4px 8px;text-align:left">SKU</th><th style="padding:4px 8px;text-align:left">Produto</th>' +
        '<th style="padding:4px 8px;text-align:right">Qtd</th><th style="padding:4px 8px;text-align:right">Total</th>' +
        `</tr></thead><tbody>${linhas}</tbody></table>`,
      `<p><strong>Entrega:</strong> ${entrega}</p>`,
      d.observacao ? `<p><strong>Observação:</strong> ${escaparHtml(d.observacao)}</p>` : "",
      d.linkPainel ? `<p><a href="${escaparHtml(d.linkPainel)}">Abrir em Vendas</a></p>` : "<p>Veja o pedido em Vendas.</p>",
      rodape(),
    ].join(""),
  };
}
