'use client';

import Link from 'next/link';
import { useState } from 'react';
import { usePathname } from 'next/navigation';

// Menu por módulos (M55-G3, 2026-12-10). Antes eram 8 seções com 24 links
// sempre abertos, e "Financeiro" (demo do ERP) se misturava com o financeiro
// da própria Connection Cyber. Agora cada módulo é um botão que abre os seus
// itens; o módulo da página atual já vem aberto. As URLs não mudaram.
type Item = { href: string; label: string };
type Modulo = { id: string; label: string; icon: keyof typeof ICONES; items: Item[] };

const GROUPS: Modulo[] = [
  {
    id: 'cc-financeiro',
    label: 'Financeiro Connection Cyber',
    icon: 'carteira',
    items: [
      { href: '/contas', label: 'Contas a receber e a pagar' },
      { href: '/contas/contratos', label: 'Contratos e mensalidades' },
      { href: '/loja-admin', label: 'Loja: assinaturas' },
    ],
  },
  {
    id: 'clientes',
    label: 'Clientes da plataforma',
    icon: 'pessoas',
    items: [
      { href: '/tenants', label: 'Tenants' },
      { href: '/identidades', label: 'Identidades e acessos' },
      { href: '/capacidades', label: 'Capacidades e planos' },
      { href: '/implantacao', label: 'Implantação em ondas' },
    ],
  },
  {
    id: 'erp-cadastros',
    label: 'ERP: cadastros',
    icon: 'pasta',
    items: [
      { href: '/cadastros', label: 'Clientes e fornecedores' },
      { href: '/catalogo', label: 'Catálogo universal' },
      { href: '/empresa', label: 'Empresa' },
    ],
  },
  {
    id: 'erp-operacao',
    label: 'ERP: vendas e estoque',
    icon: 'carrinho',
    items: [
      { href: '/operacoes', label: 'Preços, estoque e compras' },
      { href: '/vendas', label: 'Orçamentos e vendas' },
      { href: '/pdv', label: 'PDV e caixa' },
    ],
  },
  {
    id: 'erp-financeiro',
    label: 'ERP: financeiro',
    icon: 'banco',
    items: [
      { href: '/financeiro', label: 'Financeiro do ERP' },
      { href: '/bancos', label: 'Bancos e conciliação' },
    ],
  },
  {
    id: 'segmentos',
    label: 'Segmentos',
    icon: 'camadas',
    items: [
      { href: '/servicos', label: 'Serviços e oficinas' },
      { href: '/alimentacao', label: 'Restaurantes e lanchonetes' },
    ],
  },
  {
    id: 'atendimento',
    label: 'Atendimento',
    icon: 'fone',
    items: [{ href: '/atendimento', label: 'Atendimento e acesso remoto' }],
  },
  {
    id: 'marketing',
    label: 'Marketing e conteúdo (IA)',
    icon: 'brilho',
    items: [
      { href: '/diagnostics', label: 'Diagnóstico Digital' },
      { href: '/products', label: 'Produtos' },
      { href: '/offers', label: 'Ofertas' },
      { href: '/video-scripts', label: 'Roteiros de Vídeo' },
      { href: '/landing-pages', label: 'Landing Pages' },
    ],
  },
];

// Ícones de traço simples (24x24), sem biblioteca nova.
const ICONES = {
  carteira: 'M3 7h15a3 3 0 0 1 3 3v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7Zm0 0 2-3h11v3M16 14h.01',
  pessoas: 'M16 20v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M9 10a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm13 10v-2a4 4 0 0 0-3-3.9M16 4.1a3 3 0 0 1 0 5.8',
  pasta: 'M3 6a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6Z',
  carrinho: 'M3 3h2l2.4 12.2a1 1 0 0 0 1 .8h9.7a1 1 0 0 0 1-.8L21 7H6M9 21h.01M18 21h.01',
  banco: 'M3 10h18M5 10v8M9.5 10v8M14.5 10v8M19 10v8M3 21h18M12 3l9 5H3l9-5Z',
  camadas: 'm12 3 9 5-9 5-9-5 9-5Zm-9 9 9 5 9-5M3 16l9 5 9-5',
  fone: 'M4 14v-2a8 8 0 0 1 16 0v2M4 14h3v6H5a1 1 0 0 1-1-1v-5Zm16 0h-3v6h2a1 1 0 0 0 1-1v-5Z',
  brilho: 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8L12 3ZM19 17v4M17 19h4',
} as const;

function Icone({ nome }: { nome: keyof typeof ICONES }) {
  return (
    <svg className="pf-sidebar-icon" viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
      <path d={ICONES[nome]} fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function SidebarNav() {
  const pathname = usePathname();
  const atual = GROUPS.find((g) => g.items.some((i) => pathname === i.href || pathname.startsWith(`${i.href}/`)));
  const [abertos, setAbertos] = useState<Set<string>>(() => new Set(atual ? [atual.id] : []));

  function alternar(id: string) {
    setAbertos((antes) => {
      const novo = new Set(antes);
      if (novo.has(id)) novo.delete(id);
      else novo.add(id);
      return novo;
    });
  }

  return (
    <nav className="pf-sidebar" aria-label="Módulos do painel">
      <Link href="/" className={`pf-sidebar-home${pathname === '/' ? ' active' : ''}`} aria-current={pathname === '/' ? 'page' : undefined}>
        Início
      </Link>
      {GROUPS.map((group) => {
        const aberto = abertos.has(group.id);
        const temAtivo = group.id === atual?.id;
        return (
          <div key={group.id} className={`pf-sidebar-group${aberto ? ' open' : ''}`}>
            <button
              type="button"
              className={`pf-sidebar-module${temAtivo ? ' current' : ''}`}
              aria-expanded={aberto}
              aria-controls={`modulo-${group.id}`}
              onClick={() => alternar(group.id)}
            >
              <Icone nome={group.icon} />
              <span>{group.label}</span>
              <svg className="pf-sidebar-chevron" viewBox="0 0 24 24" width="14" height="14" aria-hidden="true">
                <path d="m9 6 6 6-6 6" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
              </svg>
            </button>
            <div id={`modulo-${group.id}`} className="pf-sidebar-items" hidden={!aberto}>
              {group.items.map((item) => {
                const active = pathname === item.href;
                return (
                  <a
                    key={item.href}
                    href={item.href}
                    className={`pf-sidebar-link${active ? ' active' : ''}`}
                    aria-current={active ? 'page' : undefined}
                  >
                    {item.label}
                  </a>
                );
              })}
            </div>
          </div>
        );
      })}
    </nav>
  );
}
