# Blood を手で書く本

**AI エージェント時代に、あえて人間が書くための Blood 0.0.19 入門**

> 血は赤い。コードは手で書く。

**ブラウザで試す**: [Blood Playground](https://blood-playground.39sho.workers.dev/) — ブラウザ内の Linux（unkernel）で本物の Blood 0.0.19 コンパイラを動かし、`check`・VM テスト・`main` の実行ができます（[ソース](https://github.com/39sho/blood-playground)）。

> **注意：未校閲の草稿です**
> 本書は AI が執筆した草稿であり、人間による校閲・監修を受けていません。コード例は Blood 0.0.19 のツールチェーンで自動検証していますが、説明の正確さや最新の仕様との一致は保証されません。誤りを見つけたら [Issue](https://github.com/39sho/blood-book/issues) でお知らせください。

Blood を自分の手と頭で書いて学ぶための、非公式の学習ガイドです。本文は [Astro Starlight](https://starlight.astro.build/) で作り、Cloudflare Workers の Static Assets として配信します。

## 収録内容

- 前書き、第1章〜第10章、寄り道（第11章：ネイティブ UI と WebAssembly）
- 付録 A 勉強会の進め方（準備回＋全6回、1日合宿案）
- 付録 B 診断メッセージの読み方
- 付録 C 早見表
- 付録 D 演習のヒントと解答
- おわりに

各章は「学習目標 → 本文 → わざと失敗してみる → 手を動かそう → まとめ」で進みます。

## 開発

Node.js 22.23.4 以上と npm が必要です。

```sh
npm install
npm run dev       # http://localhost:4321/ でプレビュー
npm run build     # dist/ に静的サイトを生成
npm run preview   # 生成した dist/ を確認
```

### ディレクトリ

| パス | 内容 |
| --- | --- |
| `src/content/docs/` | 本文の Markdown（Starlight のコンテンツコレクション） |
| `src/data/book.mjs` | サイドバーとトップページの目次データ |
| `src/components/` | トップのヒーロー、本文の見出し、フッターなどの Astro コンポーネント |
| `src/styles/custom.css` | テーマ（生成りの紙、紅、明朝体、罫線） |
| `astro.config.mjs` | Starlight の設定（サイドバー、フォント、コードハイライト） |
| `wrangler.jsonc` | Cloudflare Workers の Static Assets 設定 |
| `examples/` | 本文と演習解答の Blood パッケージ |
| `scripts/verify-all.sh` | Blood のテスト・ビルド・CLI を一括で検証するスクリプト |

### Cloudflare Workers へデプロイ

`dist/` をそのまま Workers の Static Assets として配信します。Worker のコードや Cloudflare 用アダプターは不要です。

```sh
npx wrangler login   # 初回のみ
npm run deploy       # astro build && wrangler deploy
```

ローカルで Workers の配信を確認するときは `npm run cf:preview` を使います。独自ドメインやルートは Cloudflare のダッシュボード、または `wrangler.jsonc` の `routes` で設定してください。

`SITE_URL` を設定すると、canonical URL とサイトマップにその URL が使われます。

```sh
SITE_URL=https://your-domain.example npm run deploy
```

#### GitHub からの自動デプロイ（Workers Builds）

Cloudflare Workers Builds で GitHub リポジトリを接続すると、`main` への push のたびにビルドとデプロイが自動で実行されます。

1. Cloudflare ダッシュボードの **Workers & Pages** → **Create application** → **Import a repository** から GitHub を連携し、`blood-book` リポジトリを選ぶ
2. 次の設定で **Save and Deploy**
   - Worker name: `blood-book`（`wrangler.jsonc` の `name` と一致させる）
   - Build command: `npm run build`
   - Deploy command: `npx wrangler deploy`（デフォルトのまま）
3. 以降は `main` に push するたびに自動デプロイされる

本番ブランチ以外のビルドはプレビューとして扱われ、ダッシュボードの **Previews** から確認できます。独自ドメインを割り当てたうえで canonical URL とサイトマップにもその URL を使いたい場合は、Worker の **Settings** → **Build** → **Build variables and secrets** に `SITE_URL`（例: `https://your-domain.example`）を追加してください。

## 内容の検証

本文と演習の Blood コードは、Blood 0.0.19 で検証しています。`blood`（Blood 0.0.19 と Clang 16+）を `PATH` に通した状態で次を実行します。

```sh
npm run verify       # ./scripts/verify-all.sh --clean
```

- 本文用パッケージと演習解答、合計12パッケージ・66テストがすべて成功
- 第6章と第10章のパッケージを `blood build` し、実行ファイルの出力を確認
- 第10章の読書メモ CLI を実際に動かし、`add` / `list` / `done` / `remove` / 不正な引数 / 壊れた JSON / 出力される JSON を確認
- 第11章の UI プレビューを `wasm32-unknown-unknown` 向けにビルド

`solutions` パッケージの `book_shelf.blood` は、本文の方針に合わせて `books` フィールドを `priv` にしています。

### 公式ガイド・スキルとの照合

本文は Blood リポジトリの `docs/guide/` と `skills/blood/`（`SKILL.md`、`references/language.md`、`references/errors.md`、`references/traps.md`）を照らし合わせて確認しました。主な修正点は次のとおりです。

- **可視性**: 0.0.19 では何も付けない定義も他のパッケージから見える（公式ガイドは将来パッケージ内に閉じる予定としている）。本文では、公開は `pub`、隠すものは `priv` を明示する方針に統一し、`priv fn` は同じ namespace の兄弟ファイルから短い名前で呼べること、`priv` フィールドは型のホーム（同じパッケージ・namespace）の外で組み立て・書き換えできないことを明記しました。
- **実環境の Clock 層**: 存在しない `std.sys.SystemClock` を、実際の `std.sys.Clock.Live` に修正しました。
- **`defer` / `errdefer` の順序**: `errdefer` が常に `defer` より先に走るのではなく、両者をまとめて登録の逆順に走ることを確認して修正しました。
- **`verify.breaks` の第1引数**: テスト用の失敗名ではなく、わざと仕込んだバグ（ミュータント）に付ける名前であることを明確にしました。
- 第1章の `blood test` 出力から、実行結果と一致しない内部ログ行を取り除きました。
- 第11章の UI の入口について、`pkg/ui` README の `ui.run` と公式ガイドの `ui.app.run` の関係を補足しました。
- 第6章・付録 A・付録 D に残っていた検証環境の `/tmp/opencode` パスを、読者がそのまま使えるパスに直しました。
- 第2章・第5章・第8章・第11章と付録の記述を公式ガイドと突き合わせて見直しました（`std.sys.Clock.Live`、`verify.breaks` の第1引数、`defer` / `errdefer` の順序、UI の入口の補足など）。

## 注意

Blood は early pre-alpha であり、後方互換性は約束されていません。同じ 0.0.19 でも環境によって挙動が変わる可能性があります。暗号・TLS 機能は未監査であり、本番利用は禁止されています。

本書は Blood の公式ドキュメントではなく、Blood 本体のライセンスには従わない独立した学習教材です。Blood を開発・文書化してきた人々と、テスト層や検証パッケージという面白い設計に感謝します。
