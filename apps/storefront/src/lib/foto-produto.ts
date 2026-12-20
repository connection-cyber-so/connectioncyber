// Fotos do produto no painel (M56-G3, E6, D21): capa + 5 fotos.
// Regras puras, sem imports: rodam em `node --test`.
//
// Bucket `produtos` (0073): leitura publica, 2 MB, jpeg/png/webp. A gravacao
// e feita pelo servidor (service_role) sempre em produtos/<empresa>/<item>/...;
// o caminho nunca vem do navegador.

export const FOTO_MAX_BYTES = 2 * 1024 * 1024;
/** item_images.position: 0 = capa; 1 a 5 = fotos adicionais (check da 0073). */
export const FOTO_POSICAO_MAX = 5;

export type ExtensaoFoto = "jpg" | "png" | "webp";

const TIPOS: Record<string, ExtensaoFoto> = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };

/** Extensao pelo conteudo do arquivo (assinatura), nao pelo nome. */
export function extensaoPeloConteudo(b: Uint8Array): ExtensaoFoto | null {
  if (b.length >= 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "jpg";
  if (b.length >= 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47 && b[4] === 0x0d && b[5] === 0x0a && b[6] === 0x1a && b[7] === 0x0a) return "png";
  if (
    b.length >= 12 &&
    b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 &&
    b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50
  ) return "webp";
  return null;
}

export function posicaoValida(v: unknown): number | null {
  const n = Number(v);
  return Number.isInteger(n) && n >= 0 && n <= FOTO_POSICAO_MAX ? n : null;
}

/**
 * Confere tipo declarado, conteudo e tamanho. O tipo declarado e o conteudo
 * tem de bater (arquivo renomeado e recusado).
 */
export function validarFoto(
  arq: { tipo: string; bytes: Uint8Array }
): { ok: true; ext: ExtensaoFoto; contentType: string } | { ok: false; erro: string } {
  if (arq.bytes.length === 0) return { ok: false, erro: "Escolha uma imagem." };
  if (arq.bytes.length > FOTO_MAX_BYTES) return { ok: false, erro: "Imagem acima de 2 MB." };
  const declarada = TIPOS[arq.tipo];
  const real = extensaoPeloConteudo(arq.bytes);
  if (!declarada || !real || declarada !== real) return { ok: false, erro: "Use uma imagem JPG, PNG ou WEBP." };
  return { ok: true, ext: real, contentType: arq.tipo };
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** produtos/<empresa>/<item>/<posicao>-<carimbo>.<ext> (a policy da 0073 exige a pasta da empresa). */
export function caminhoFoto(tenantId: string, itemId: string, posicao: number, ext: ExtensaoFoto, carimbo: number): string {
  if (!UUID.test(tenantId) || !UUID.test(itemId)) throw new Error("caminhoFoto: empresa ou item inválido");
  if (posicaoValida(posicao) === null) throw new Error("caminhoFoto: posição inválida");
  return `${tenantId.toLowerCase()}/${itemId.toLowerCase()}/${posicao}-${carimbo}.${ext}`;
}
