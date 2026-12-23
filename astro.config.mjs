// @ts-check
import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import { starlightSidebar } from './src/data/book.mjs';

const site = process.env.SITE_URL;

export default defineConfig({
  ...(site ? { site } : {}),
  integrations: [
    starlight({
      title: 'Blood を手で書く本',
      description:
        'AI エージェント時代に、あえて人間が書くための Blood 0.0.19 入門。全10章＋寄り道＋付録。手で書いて、わざと失敗して、テストで確かめる。',
      titleDelimiter: '—',
      locales: {
        root: { label: '日本語', lang: 'ja' },
      },
      favicon: '/favicon.svg',
      customCss: ['./src/styles/custom.css'],
      tableOfContents: { minHeadingLevel: 2, maxHeadingLevel: 3 },
      pagination: true,
      credits: false,
      sidebar: starlightSidebar,
      components: {
        Hero: './src/components/Hero.astro',
        SiteTitle: './src/components/SiteTitle.astro',
        PageTitle: './src/components/PageTitle.astro',
        Footer: './src/components/Footer.astro',
      },
      expressiveCode: {
        themes: ['rose-pine-dawn', 'rose-pine'],
        useStarlightUiThemeColors: true,
        defaultProps: {
          wrap: true,
        },
        shiki: {
          langAlias: {
            blood: 'rust',
          },
        },
        styleOverrides: {
          borderRadius: '0.55rem',
          codeFontFamily: 'var(--book-mono), ui-monospace, monospace',
          codeFontSize: '0.86rem',
          codeLineHeight: '1.75',
          uiFontFamily: 'var(--book-mono), ui-monospace, monospace',
          uiFontSize: '0.72rem',
        },
      },
      head: [
        {
          tag: 'link',
          attrs: { rel: 'preconnect', href: 'https://fonts.googleapis.com' },
        },
        {
          tag: 'link',
          attrs: { rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: 'anonymous' },
        },
        {
          tag: 'link',
          attrs: {
            rel: 'stylesheet',
            href: 'https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:ital,wght@0,400;0,500;0,600;1,400&family=Shippori+Mincho:wght@500;600;700;800&family=Zen+Kaku+Gothic+New:wght@400;500;700&display=swap',
          },
        },
        { tag: 'meta', attrs: { name: 'theme-color', content: '#f7f1e8' } },
      ],
    }),
  ],
});
