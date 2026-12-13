import Image from "next/image";
import { comBase } from "@/lib/base";
import s from "./Logotipo.module.css";

/**
 * Logotipo do manual: símbolo + "Connection" marinho + "Cyber" vermelho.
 * Sempre sobre placa clara, porque o manual pede o símbolo em área clara quando o fundo é escuro.
 * O arquivo do símbolo é cópia de connectioncyber-staging/logo/logosf.png (sem alteração).
 */
export default function Logotipo() {
  return (
    <span className={s.placa}>
      <Image
        src={comBase("/marca/simbolo-connectioncyber.png")}
        alt=""
        width={28}
        height={40}
        className={s.simbolo}
      />
      <span className={s.nome}>
        Connection<span className={s.cyber}>Cyber</span>
      </span>
    </span>
  );
}
