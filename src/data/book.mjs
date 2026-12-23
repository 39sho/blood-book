/**
 * Single source of truth for navigation and the book map on the landing page.
 * `label` is used in the sidebar, `title` on the landing page and `<title>`.
 */
export const bookParts = [
  {
    id: 'start',
    label: 'はじめに',
    eyebrow: 'Prologue',
    plain: true,
    items: [
      {
        slug: 'guide/preface',
        label: '前書き — なぜ今さら手で書くのか',
        title: '前書き — なぜ今さら手で書くのか',
        mark: '序',
        blurb: 'AI エージェント時代に、あえて人間が Blood を手で書く理由。本書の前提と読み方。',
      },
    ],
  },
  {
    id: 'part-1',
    label: '第1部 基本',
    eyebrow: 'Part I · Foundations',
    items: [
      {
        slug: 'guide/ch01-hello',
        label: '第1章 Hello, Blood!',
        title: '第1章 Hello, Blood!',
        mark: '01',
        blurb: 'パッケージ、関数、main、テスト。最初のひとつを動かす。',
      },
      {
        slug: 'guide/ch02-basics',
        label: '第2章 値・型・関数',
        title: '第2章 値・型・関数',
        mark: '02',
        blurb: '書き換えられる let、式指向の if、状態つき loop、Vec、Option。',
      },
      {
        slug: 'guide/ch03-ownership',
        label: '第3章 所有権と借用',
        title: '第3章 所有権と借用',
        mark: '03',
        blurb: '貸す・書き換える・渡すの3択。mut、move、.clone() を指で覚える。',
      },
    ],
  },
  {
    id: 'part-2',
    label: '第2部 データと失敗',
    eyebrow: 'Part II · Data & Failure',
    items: [
      {
        slug: 'guide/ch04-shapes',
        label: '第4章 構造体・列挙型・パターンマッチ',
        title: '第4章 構造体・列挙型・パターンマッチ',
        mark: '04',
        blurb: 'struct と enum でデータの形を定義し、match で分解する。',
      },
      {
        slug: 'guide/ch05-effects',
        label: '第5章 エラーとエフェクト',
        title: '第5章 エラーとエフェクト',
        mark: '05',
        blurb: 'fails と needs を署名に書く。?、try / catch、defer、provide。',
      },
      {
        slug: 'guide/ch06-packages',
        label: '第6章 パッケージとモジュール',
        title: '第6章 パッケージとモジュール',
        mark: '06',
        blurb: 'package.blood、namespace、可視性、複数ファイルの組み立て。',
      },
    ],
  },
  {
    id: 'part-3',
    label: '第3部 抽象化と検証',
    eyebrow: 'Part III · Abstraction & Proof',
    items: [
      {
        slug: 'guide/ch07-generics',
        label: '第7章 コレクション・クロージャ・ジェネリクス・トレイト',
        title: '第7章 コレクション・クロージャ・ジェネリクス・トレイト',
        mark: '07',
        blurb: 'Map と Set、クロージャ、ジェネリクス、トレイト境界。',
      },
      {
        slug: 'guide/ch08-verify',
        label: '第8章 テストと検証',
        title: '第8章 テストと検証',
        mark: '08',
        blurb: 'プロパティテスト、モデル検査、わざとバグを仕込む変異テスト。',
      },
      {
        slug: 'guide/ch09-tasks',
        label: '第9章 並行性',
        title: '第9章 並行性',
        mark: '09',
        blurb: 'all、par_map、scope / fork、Atomic、race / race_ok。',
      },
    ],
  },
  {
    id: 'part-4',
    label: '第4部 総合演習',
    eyebrow: 'Part IV · Build',
    items: [
      {
        slug: 'guide/ch10-reading-log',
        label: '第10章 読書メモ CLI を作る',
        title: '第10章 読書メモ CLI を作る',
        mark: '10',
        blurb: 'モデル・JSON 保存・CLI・テストを1つのパッケージにまとめる。',
      },
    ],
  },
  {
    id: 'detour',
    label: '寄り道',
    eyebrow: 'Detour · UI & Wasm',
    items: [
      {
        slug: 'guide/ch11-ui-and-wasm',
        label: '寄り道 画面を描く — UI と WebAssembly',
        title: '寄り道 画面を描く — ネイティブ UI と WebAssembly',
        mark: '11',
        blurb: 'pkg/ui の Model / Msg / draw / on から surface.wasm を作る。',
      },
    ],
  },
  {
    id: 'appendix',
    label: '付録',
    eyebrow: 'Appendices',
    items: [
      {
        slug: 'appendix/a-workshop',
        label: '付録 A 勉強会の進め方',
        title: '付録 A 勉強会の進め方',
        mark: 'A',
        blurb: '準備回と全6回の進行案、各回の問い、1日合宿プラン。',
      },
      {
        slug: 'appendix/b-diagnostics',
        label: '付録 B 診断メッセージの読み方',
        title: '付録 B 診断メッセージの読み方',
        mark: 'B',
        blurb: '実際のコンパイルエラーを題材にした、診断の読み方辞典。',
      },
      {
        slug: 'appendix/c-cheatsheet',
        label: '付録 C 早見表',
        title: '付録 C 早見表',
        mark: 'C',
        blurb: 'コマンド、型、構文、エフェクト、Rust との対応を1枚に。',
      },
      {
        slug: 'appendix/d-solutions',
        label: '付録 D 演習のヒントと解答',
        title: '付録 D 演習のヒントと解答',
        mark: 'D',
        blurb: '全章の演習ヒント・解答と「考えてみよう」への答え。',
      },
    ],
  },
  {
    id: 'end',
    label: 'おわりに',
    eyebrow: 'Afterword',
    plain: true,
    items: [
      {
        slug: 'afterword',
        label: 'おわりに — 手で書くということ',
        title: 'おわりに — 手で書くということ',
        mark: '終',
        blurb: '手で書くということは、何を身につけることなのか。',
      },
    ],
  },
];

export const starlightSidebar = bookParts.flatMap((part) => {
  const items = part.items.map((item) => ({ label: item.label, slug: item.slug }));
  return part.plain ? items : [{ label: part.label, collapsed: true, items }];
});
