---
title: "寄り道 画面を描く — ネイティブ UI と WebAssembly"
description: "pkg/ui の Model / Msg / draw / on から WebAssembly の surface.wasm を作り、ブラウザで動かす。"
---

> **この章の学習目標**
>
> - Blood の UI が `Model`・`Msg`・`draw`・`on` という小さな約束で書けることを知る
> - `ui.View<Msg>` と `ui.kit.switch` を使って、スイッチのある画面を組み立てられるようになる
> - `tools/ui-preview/build.sh` が何を staging し、どうやって `surface.wasm` を作るのかを理解する
> - Wasm とブラウザホストの境界（import 0、フレームヘッダ、HTML オーバーレイ、WebGPU / Canvas 2D）を知る
> - 手元でビルドしてブラウザで動かし、`on` の網羅性エラーを読んで直せるようになる

ここまでの章で、Blood の言語機能と std の使い方を一通り見てきました。この寄り道では、Blood が標準で持っている UI パッケージ `pkg/ui` と、それを WebAssembly にしてブラウザで動かす仕組みを覗いてみます。新しい構文はほとんど出てきません。`Model`・`Msg`・`draw`・`on` という、第9章までの考え方の延長です。

## 11.1 UI も Blood で書く

`pkg/ui` は、Blood でネイティブのデスクトップウィンドウを描くためのパッケージです。ウィンドウに表示する内容は `draw` 関数で記述し、ユーザーの操作で状態を変える処理は `on` 関数で書きます。`pkg/ui` の README にある最小の例を見てみましょう。

```blood
namespace counter

@derive(Copy, Eq) enum Msg { Add, Reset }
@derive(Copy) struct State { count: u64 = 0 }

fn draw(s: State, mut v: ui.View<Msg>) {
    ...
    v.button("add", "Add one", .Add)
    ...
}

fn on(mut s: State, move msg: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> {
    match msg {
        .Add => s.count += 1
        .Reset => s.count = 0
    }
    move cmds
}

pub fn main() -> u8 {
    provide { ui.WindowHost } { ui.run("Counter", 320.0, 160.0, State {}, draw, on) }
}
```

`draw` は「今の状態 `s` をこう描く」と宣言し、ボタンが押されたら `.Add` や `.Reset` というメッセージを送るように書きます。`on` はメッセージを受け取って状態を更新します。どちらもブラウザや OS の関数を直接呼びません。描画や入力の面倒は、`ui.run` や後述する Web ホストが見てくれます。

> **メモ** 公式ガイド（`blood guide ui`）は、マルチウィンドウにも使える `ui.app.run` をデスクトップの入口として案内しています。この節の例は `pkg/ui` の README にある `ui.run` を使ったものです（どちらも現在のリポジトリにあります）。

> **メモ** この章では、デスクトップウィンドウを開く `ui.run` の経路は追いかけません。Blood リポジトリの `pkg/ui` と `tools/ui-preview` を使って、**単一ファイルのビューをブラウザで動かす**経路を実際にビルドして確かめます。Linux でデスクトップ UI をビルドするには Vulkan や Wayland などの開発パッケージが必要ですが、今回の Wasm ビルドはそれらなしで動きました。

## 11.2 `switches.blood` を読む

題材は Blood リポジトリの `tools/ui-preview/switches.blood` です。2つの設定スイッチ（Clean up speech と Show aliases）と、それらの行の順番を入れ替える Reverse rows スイッチがあります。ファイル全体は50行ほどです。

```blood
/// Two preferences with distinct identities. The third control exchanges their
/// positions, so a host that uses indices instead of IDs will misroute actions.
namespace preview

@derive(Copy)
enum Msg { Cleanup, Aliases, Reverse, Availability }

struct Model {
    cleanup: bool = true
    aliases: bool = false
    reversed: bool = false
    disabled: bool = false
}

fn aliases(s: Model, mut v: ui.View<Msg>) {
    let st = if s.disabled { v.style(ui.Style { opacity: 0.45 }) } else { ui.StyleId.none() }
    v.col("alias-row", ui.Box { style: st, h: .Fixed { pt: 42.0 } }, |mut v| {
        if s.disabled {
            v.describe(ui.DISABLED, "")
        }
        ui.kit.switch(mut v, "aliases", "Show aliases", s.aliases, Msg.Aliases, .Dark)
    })
}

/// Draws the switch demo view from `s`.
pub fn draw(s: Model, mut v: ui.View<Msg>) {
    v.key(.Char { ch: 'r' }, ui.Mods {}, Msg.Reverse)
    v.key(.Char { ch: 'd' }, ui.Mods {}, Msg.Availability)
    let st = v.style(ui.Style { pad: ui.Insets.xy(0.0, 4.0), snap_children: true })
    v.col("general", ui.Box { style: st }, |mut v| {
        if s.reversed { aliases(s, mut v) }
        ui.kit.switch(mut v, "cleanup", "Clean up speech", s.cleanup, Msg.Cleanup, .Dark)
        if !s.reversed { aliases(s, mut v) }
        ui.kit.switch(mut v, "reorder", "Reverse rows", s.reversed, Msg.Reverse, .Dark)
    })
}

/// Applies `change` to `s` and returns the command sink.
pub fn on(mut s: Model, move change: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> {
    match change {
        Msg.Cleanup => s.cleanup = !s.cleanup
        Msg.Aliases => s.aliases = !s.aliases
        Msg.Reverse => s.reversed = !s.reversed
        Msg.Availability => s.disabled = !s.disabled
    }
    cmds
}
```

`Model` は4つの `bool` を持ちます。`cleanup` は初期値 `true`、ほかは `false` です。`Model {}` と書くと既定値で作れます。`Msg` は `@derive(Copy)` の列挙型で、4種類の操作を表します。

`draw` を見てください。

- `v.key(.Char { ch: 'r' }, ui.Mods {}, Msg.Reverse)`：`R` キーが押されたら `Msg.Reverse` を送る、というキーバインドです。次の行で `D` キーに `Msg.Availability` を割り当てています。
- `v.style(ui.Style { pad: ui.Insets.xy(0.0, 4.0), snap_children: true })`：このフレーム用のスタイルを作り、`StyleId` を受け取ります。
- `v.col("general", ui.Box { style: st }, |mut v| { ... })`：`"general"` というキーの縦並びコンテナを作り、中に子を置きます。
- 中では `s.reversed` に応じて `aliases` と `cleanup` の順番を入れ替えています。`aliases` は `"alias-row"` という別のコンテナで、`Show aliases` スイッチを置いています。`s.disabled` のときは `opacity: 0.45` のスタイルと `v.describe(ui.DISABLED, "")` で無効であることを伝えます。
- `ui.kit.switch(mut v, "cleanup", "Clean up speech", s.cleanup, Msg.Cleanup, .Dark)`：スイッチを1つ置きます。キー `"cleanup"`、ラベル、現在の値、押されたときに送るメッセージ、テーマ（`.Dark`）を渡しています。`"aliases"` と `"reorder"` も同じ形です。

キー（`"cleanup"`、`"aliases"`、`"alias-row"` など）は、**兄弟の中で一意で安定した名前**にします。画面の見た目が入れ替わっても、同じキーのノードは同じものとして扱われ、フォーカスやアニメーションが保たれます。この例の面白いところは、Reverse rows で行の順番が入れ替わっても、スイッチのキーが変わらないので、フォーカスが同じスイッチに留まることです。もしホストが位置（インデックス）でメッセージを振り分けていたら、入れ替えたあとに違うスイッチが反応してしまうでしょう。

`on` は `match change` でメッセージごとに `Model` を更新し、最後に `cmds` を返します。`cmds` は「あとで何かをしてほしい」というコマンドの置き場ですが、この例では使わないのでそのまま返しています。`draw` も `on` も、ブラウザや DOM を直接触らないのが約束です。

## 11.3 `pkg/ui` から WebAssembly へ — 橋渡しの `frame.blood`

デスクトップでは `ui.run` がウィンドウを開いて `draw` / `on` を呼びます。ブラウザでは、その役割を `pkg/ui/web` の `Surface` が担当します。`tools/ui-preview/frame.blood` は、この `switches.blood` の `Model` と `Msg` を `ui.web.Surface<Msg>` に結び付ける薄い Wasm エクスポートです。

```blood
struct State {
    model: Model
    surface: ui.web.Surface<Msg>
}

@export("open_surface")
pub fn open_surface(width: f32, height: f32, reduced: bool) -> u64 {
    std.hot.box_new<State>(State {
        model: Model {}
        surface: ui.web.Surface.open<Msg>(width, height, reduced)
    })
}
```

`open_surface` は、`Model` と `Surface` をまとめた `State` を `std.hot.box_new<State>` で確保し、そのハンドル（`u64`）をブラウザに返します。`width`、`height`、`reduced`（視差効果を減らす設定かどうか）を受け取ります。`reduced` は、OS やブラウザの「視差効果を減らす / Reduce motion」の設定に対応しています。

次に、1フレーム進める `step_surface` です。

```blood
@export("step_surface")
pub fn step_surface(
    handle: u64, now_ns: u64, kind: u32, mods: u32, a: i32, b: i32, mut header: [u32],
) -> u32 {
    let .Some(s) = std.hot.try_box_take<State>(handle) else { return 0u32 }
    defer { std.hot.box_put<State>(handle, move s) }
    let h = s.surface.step_with(mut s.model, now_ns, kind, mods, a, b, draw, on)
    ui.web.write_header(h, mut header)
}
```

`step_surface` は、ハンドルから `State` を取り出し（`let .Some(s) = ... else { return 0u32 }`）、`defer` で必ず箱に戻します。`s.surface.step_with(mut s.model, now_ns, kind, mods, a, b, draw, on)` は、現在時刻・入力の種類・修飾キー・座標を受け取って `draw` と `on` を呼び、フレームのヘッダを返します。`ui.web.write_header(h, mut header)` が、そのヘッダを `header` バッファに書き込みます。

ほかにも、編集操作を伝える `edit_surface`、テキストやクアッド（四角形）などの各プレーンを読み出す `read_surface_text` / `read_surface_quads` / `read_surface_tris` / `read_surface_icons` などが `@export` されています。名前が `@export("...")` で指定されているので、Wasm のエクスポート名そのままブラウザから呼べます。

## 11.4 ビルドの仕組み — staging と `wasm32-unknown-unknown`

`tools/ui-preview/build.sh` は、リポジトリ全体のパッケージをそのまま使うのではなく、必要なものだけを `.blood/ui-preview` に staging してからビルドします。

1. `std`、`pkg/verify`、`pkg/abi`、`pkg/ui` を `rsync` で `.blood/ui-preview/` にコピーする。
2. `workspace.blood` に、使うパッケージを列挙した `Workspace { members: [...] }` を書く。`pkg/preview` もここに含まれます。
3. `tools/ui-preview` の `frame.blood` と `package.blood`、それにビュー（既定は `switches.blood`）を `pkg/preview/` にコピーする。
4. `blood --db db load .` でワークスペースを読み込み、`blood --db db build preview --cdylib --target wasm32-unknown-unknown -o surface.wasm` でビルドする。

4番目のコマンドが、Wasm を作る本体です。

```sh
blood --db db build preview --cdylib --target wasm32-unknown-unknown -o surface.wasm
```

`--cdylib` は C ABI の共有ライブラリ相当（ここでは Wasm モジュール）を出力する指定で、公式ガイドでは `--emit cdylib` と書きます（`build.sh` は同じ指定を `--cdylib` と書いています）。`--target wasm32-unknown-unknown` がターゲットです。Blood は Wasm 向けのビルドで SIMD128 を既定で有効にします。

スクリプトは、コンパイラや staging したソースの内容をハッシュし、同じ入力なら前回の `surface.wasm` を再利用します。実際、2回目に実行したときは次のように表示されました。

```text
preview: reused identical Wasm inputs
```

初回だけコンパイルが走り、それ以降は一瞬で終わります。ビルドが終わると、`target/ui-preview/` に次のファイルが出力されます（`PREVIEW_HEIGHT` などの設定はここでは既定値です）。

| ファイル | 役割 |
| --- | --- |
| `surface.wasm` | Blood で書いた UI の Wasm モジュール |
| `index.html` | プレビューの HTML ページ |
| `host.js` / `window.js` / `render.js` | ブラウザ側のホスト（Wasm の読み込み、入力、描画） |
| `abi.js` / `trap.js` / `editor.js` | ABI 定数、Wasm トラップのデコード、テキスト編集の橋渡し |
| `ui.wgsl` | WebGPU 用のシェーダ |
| `view.txt` | ビルドしたビューのソース |

## 11.5 ブラウザ側のホスト — import 0 の Wasm と HTML オーバーレイ

ブラウザ側のホストは、npm パッケージを一切使いません。`pkg/ui/web/js/` にある素の JavaScript が `surface.wasm` を読み込み、`open_surface` や `step_surface` を呼び出します。

面白いのは、**`surface.wasm` の import が 0 個**だということです。`WebAssembly.Module.imports(new WebAssembly.Module(bytes))` は空配列を返します。Wasm モジュールは外部の JavaScript 関数を一切呼ばず、自分の中だけでレイアウト・フォーカス管理・アニメーション・描画用のデータ生成を行います。ホストはエクスポートされた関数を呼び、共有メモリから結果を読み取るだけです。

`step_surface` が返すフレームヘッダは **128 バイト（32 個の 32 ビットワード）** で、描画に必要な7つの GPU プレーンの件数（`quads`、`tris`、`icons`、`runs`、`glyphs`、`strokes`、`images`）のほか、クリップ、UTF-8 テキスト、コントロール、名前、ポータル配置の情報を持ちます。ホストは必要なプレーンだけを必要な分だけ確保し、足りなくなったら成長させます。

描画は2つの経路を持ちます。

- **WebGPU**：`ui.wgsl` のシェーダを使って、クアッドやテキストのグリフ、アイコン、ストロークなどを GPU に描かせます。
- **Canvas 2D フォールバック**：WebGPU が使えない環境では、Canvas 2D で同じプレーンを描きます。

どちらの経路でも、角丸クリップのスロット（`QUAD_CLIP_INDEX` や `RUN_CLIP_INDEX`）は共通に扱われます。テキストは、Canvas 側でフォントの計量を行い、HTML の入力欄やボタンと組み合わせます。

アクセシビリティとテキスト入力のために、**HTML オーバーレイ**が使われます。

- スイッチやボタンは、ネイティブの HTML ボタンとして透明に重ねられ、`Tab` キーでフォーカスできます。スクリーンリーダーからも読めます。
- 無効なコントロールには `disabled` が付き、`Tab` の対象から外れてクリックもできません。
- テキスト入力欄は HTML の `input` として重ねられます。選択や IME の変換はブラウザに任せ、確定した編集だけを Blood 側に送ります。
- ページの「HTML targets + IDs」をオンにすると、HTML のボタンに Blood 側の 64 ビット ID が表示されます。Reverse rows で行を入れ替えても、フォーカスは同じ ID のスイッチに付いたままです。

`draw` と `on` がブラウザのことを知らなくてよいのは、このホストが間に入ってくれているからです。

## 11.6 実際にビルドして動かす

Blood リポジトリのルートで次を実行します。`BLOOD` には使っているコンパイラの絶対パスを指定します。

```sh
BLOOD=/path/to/blood tools/ui-preview/build.sh
```

出力された `target/ui-preview/` を、ローカルサーバで配信します。ES モジュールと `fetch` を使うので、`file://` で開くのではなくローカル HTTP サーバ経由で開きます。

```sh
python3 -m http.server 8765 --bind 127.0.0.1 --directory target/ui-preview
```

ブラウザで `http://127.0.0.1:8765/` を開きます。次のように操作してみてください。

1. `Tab` を何度か押して、スイッチにフォーカスを移します。
2. `R` を押します。最初の2行（Clean up speech と Show aliases）の位置が入れ替わります。フォーカスの輪は、**同じスイッチ**に付いたままです。
3. `Space` を押します。フォーカスしているスイッチが切り替わります。
4. `D` を押します。Show aliases が無効になったり、元に戻ったりします。

本書の検証環境では、次の数値と挙動を確認しました。

- `surface.wasm` のサイズは **712,530 バイト**。`gzip -9` 圧縮後は **254,019 バイト**。
- `surface.wasm` の Wasm import は **0 個**。
- ヘッドレス Chrome では WebGPU 経路で描画された。
- T3 Code のプレビューで使われるサーバ側の Chrome は `--disable-gpu` 付きで起動されていたため、その環境では WebGPU が使えず、**Canvas 2D フォールバック**で表示された。この環境で `Tab` → `R` → `Space` の操作と、行を入れ替えてもフォーカスが同じスイッチに留まることを確認した。
- 通常の Chrome で `http://127.0.0.1:8765/` を開けば、GPU を使う WebGPU 経路になる。

> **メモ** WebGPU が使えない環境でも Canvas 2D で動くので、「見えない」ことはありません。どちらの経路で描かれているかは、ページ下部のステータス表示で確認できます。また、HTML オーバーレイのチェックボックス（Shapes / Labels / HTML targets + IDs）を切り替えると、描画の層とアクセシビリティ用の層を別々に確かめられます。

## 11.7 わざと失敗してみる

`on` から `Msg.Reverse` の腕を1つ消して、ビルド（またはチェック）してみましょう。

```blood
pub fn on(mut s: Model, move change: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> {
    match change {
        Msg.Cleanup => s.cleanup = !s.cleanup
        Msg.Aliases => s.aliases = !s.aliases
        Msg.Availability => s.disabled = !s.disabled
    }
    cmds
}
```

staging された `pkg/preview/view.blood` を `blood --db db check preview` でチェックすると、次のように報告されました。

```text
[check] rejected non_exhaustive_match: no arm matches `Reverse`; add an arm for each, or a `_ =>` arm (preview.on) at pkg/preview/view.blood:40:5 (expr 1)
  --> pkg/preview/view.blood:40:5
   |
40 |     match change {
41 |         Msg.Cleanup => s.cleanup = !s.cleanup
42 |         Msg.Aliases => s.aliases = !s.aliases
43 |         Msg.Availability => s.disabled = !s.disabled
44 |     }
error: 1 definition(s) refused
```

`Msg` のバリアントを1つでも処理し忘れると、`match` が網羅的でないと怒られます。画面のキーバインドは `v.key(..., Msg.Reverse)` で `Msg.Reverse` を送るのに、`on` がそれを受け取らない——という食い違いを、コンパイラがコンパイル時に見つけてくれるわけです。`_ => ...` を足して黙らせることもできますが、ここは `Msg.Reverse => s.reversed = !s.reversed` と明示的に書くのがよいでしょう。

## 11.8 手を動かそう

**演習 11-1** `tools/ui-preview/switches.blood` をコピーして、自分だけのビューを作ってみましょう。たとえば、モデルにもう1つ `bool` のフィールド `compact: bool = false` を追加し、`ui.kit.switch` で切り替えられるようにします。`Msg` にバリアントを追加し、`on` で切り替え、`draw` でラベルや余白に反映させます。

```sh
PREVIEW_HEIGHT=220 BLOOD=/path/to/blood tools/ui-preview/build.sh path/to/view.blood target/my-view
python3 -m http.server 8766 --bind 127.0.0.1 --directory target/my-view
```

既定の `switches.blood` 以外のファイルをビルドすると、サンプル固有の見出しや JavaScript が取り除かれ、`PREVIEW_HEIGHT` で高さを指定できます。`PREVIEW_HEIGHT` は正の整数にしてください。

**考えてみよう** `switches.blood` の3つのスイッチは、それぞれ `"cleanup"`、`"aliases"`、`"reorder"` というキーを持っています。もし `"aliases"` と `"cleanup"` のキーを同じにしてしまったら、何が起きるでしょうか？　キーは「兄弟の中で一意で安定」と書きました。なぜインデックスではなくキーなのか、第4章の「名前付きフィールド」や第10章の ID と関連付けて考えてみてください。

**発展** `on` の `cmds` は使わずにそのまま返しています。`Cmds` は「あとで実行してほしいコマンド」を積むためのものですが、たとえば一定時間後に状態を戻す、といった使い方が考えられます。`pkg/ui` の README や `std.time` を眺めて、何ができそうか想像してみてください。

## 11.9 まとめ

- `pkg/ui` の UI は `Model`・`Msg`・`draw`・`on` で書く。`draw` は状態から画面とメッセージを宣言し、`on` はメッセージから状態を更新する。
- `ui.View<Msg>` に `ui.kit.switch` や `v.col`、`v.style`、`v.key` を組み合わせて画面を作る。キーは兄弟の中で一意で安定させる。
- `tools/ui-preview/build.sh` は必要なパッケージを `.blood/ui-preview` に staging し、`blood build preview --cdylib --target wasm32-unknown-unknown -o surface.wasm` で Wasm を作る。入力が同じならキャッシュを再利用する。
- `surface.wasm` は import 0 個。フレームヘッダは 128 バイト（32 ワード）で、7つの GPU プレーンの件数などを運ぶ。
- ブラウザ側は WebGPU と Canvas 2D の2経路を持ち、アクセシビリティとテキスト入力は HTML オーバーレイが担う。
- 本書の検証では `surface.wasm` は 712,530 バイト（gzip -9 で 254,019 バイト）。T3 Code のプレビューは `--disable-gpu` のため Canvas 2D で表示され、`Tab` → `R` → `Space` の操作を確認した。WebGPU 経路は通常の Chrome で `http://127.0.0.1:8765/` を開いて確認できる。
- `on` の `match` からメッセージの腕を消すと `non_exhaustive_match` になる。

これで寄り道はおしまいです。次の付録 A では、本書を使って実際に勉強会を開くための進行案を見ます。
