import "server-only";
import { EMPRESA } from "@/lib/empresa";
import { MARCA } from "@/lib/marca";

// Unico arquivo que le RESEND_API_KEY (D6). Envia pela API HTTP do Resend, sem SDK.
// Mesmo remetente dos e-mails de login (SMTP do Supabase); respostas vao para o atendimento.
const REMETENTE = `${MARCA} <nao-responda@connectioncyber.com.br>`;

export function resendConfigurado() {
  return Boolean(process.env.RESEND_API_KEY?.trim());
}

export async function enviarEmail(m: { para: string; assunto: string; texto: string; html: string }) {
  const chave = process.env.RESEND_API_KEY?.trim();
  if (!chave) throw new Error("RESEND_API_KEY ausente");
  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${chave}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      from: REMETENTE,
      to: [m.para],
      reply_to: EMPRESA.email,
      subject: m.assunto,
      text: m.texto,
      html: m.html,
    }),
    signal: AbortSignal.timeout(10_000),
  });
  // Sem detalhes da resposta no log: pode trazer o e-mail do cliente.
  if (!r.ok) throw new Error(`resend ${r.status}`);
}
