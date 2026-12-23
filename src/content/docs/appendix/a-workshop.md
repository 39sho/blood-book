---
title: "付録 A 勉強会の進め方"
description: "準備回と全6回の進行案、各回の問い、1日合宿案、運営のコツ。"
---

この付録は、本書を使って「逆張りで、人間が手で書く勉強会」を開くための進行案です。週1回・90分を6回、その前に環境構築の準備回を1回。参加者は4〜8人、ファシリテータは1人を想定しています。

大事なのは、**説明を聞く時間より、手を動かしてエラーを読む時間を長く取る**ことです。本書の各章は、読めば分かるように書いてあります。勉強会の場では、読んできたことを前提に、動かして、つまずいて、診断を読み合わせてください。

## A.1 全体の流れ

| 回 | テーマ | 範囲 | 事前読書 | 演習 | この回のゴール |
| --- | --- | --- | --- | --- | --- |
| 準備回 | 環境構築と最初の一歩 | 第1章 | 前書き・第1章 | 1-1, 1-2 | 全員の手元で `blood test` と `blood run` が動き、診断を1つ読める |
| 第1回 | 値・型・関数 | 第1章の復習＋第2章 | 第2章 | 2-1, 2-2 | `let`・`if`・`loop`・`for`・`Vec`・`Option` を使える |
| 第2回 | 所有権とデータの形 | 第3〜4章 | 第3章・第4章 | 3-1, 3-2, 4-1 | `mut` / `move` / `.clone()` の位置と、`struct` / `enum` / `match` を体で覚える |
| 第3回 | 失敗と環境、パッケージ | 第5〜6章 | 第5章・第6章 | 5-1, 5-2, 6-1 | `fails` / `?` / `try` / `catch` と、`needs` / `provide` を書ける |
| 第4回 | 抽象化と検証 | 第7〜8章 | 第7章・第8章 | 7-1, 7-2, 8-1, 8-2 | クロージャ・ジェネリクス・トレイトと、プロパティテスト・モデル検査を使える |
| 第5回 | 並行性と画面 | 第9章＋寄り道 | 第9章・第11章 | 9-1, 9-2 | `Tasks` の並行処理を書き、Wasm の UI を動かせる |
| 第6回 | 総合演習と発表 | 第10章 | 第10章 | 10-1 | 読書メモ CLI をビルドして使える。学びを言葉で共有する |

準備回で環境を揃え、第1回以降は毎回「前回の復習 → 今日の章 → 演習 → わざと失敗 → 共有」を回します。第1回は準備回で触った第1章を軽く振り返ってから第2章に入る、という位置づけです。

章の演習は時間内に終わらないことがあります。終わらなくて構いません。続きは宿題にして、次の回の最初に共有しましょう。解答は付録 D にあります。

## A.2 毎回の共通進行（90分）

| 時間 | 内容 | ねらい |
| --- | --- | --- |
| 0:00–0:05 | チェックイン | 前回からの詰まりや疑問を1人1つ出してもらう |
| 0:05–0:15 | 前回の振り返りと宿題の共有 | 演習の解答を発表してもらう。別解も歓迎する |
| 0:15–0:30 | 今日の章の要点 | 学習目標を読み上げ、本文のコードを1つずつ確認する |
| 0:30–0:55 | ハンズオン | `examples/` の章を動かし、写経し、章末演習に挑戦する |
| 0:55–1:10 | わざと失敗してみる | 実際に壊して、診断を声に出して読む。`hint:` まで読む |
| 1:10–1:22 | エラー共有 | 今日出会ったエラーを1人1つ共有する。原因と直し方を言う |
| 1:22–1:28 | 話し合う問い | 正解のない問いについて、隣の人と話す |
| 1:28–1:30 | 次回の予告 | 事前読書と演習を確認する |

ポイントは、**「わざと失敗してみる」を飛ばさない**ことです。Blood の診断はこの本の大きな教材です。壊して、英文のメッセージを声に出して読み、`hint:` の指示に従って直す。この繰り返しで、エラーを恐れない体になります。

もう1つのポイントは、「エラー共有」で**実際に出たエラーをそのまま共有する**ことです。みんなが同じところでつまずくこともあれば、環境によって違うメッセージが出ることもあります。共有された診断は、その日の終わりに付録 B の余白に書き足していくと、自分たちだけの診断辞典が育ちます。

## A.3 準備回（90分）— 環境構築と第1章

**事前読書**：前書き、第1章。できる人は Blood 0.0.19 のインストールまで済ませておく。

**この回のゴール**：全員の手元で `blood test` と `blood run` が動く。診断を1つ読める。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | オリエンテーション。なぜ今さら手で書くのか、本書の歩き方、3つのルール（前書き）を確認する |
| 0:10–0:30 | 環境構築。`blood --version`、Clang の確認、`examples/ch01_hello` で `blood test` と `blood run` |
| 0:30–0:50 | 第1章を読む。`main.blood` を自分の `hello` パッケージに写経する |
| 0:50–1:05 | 演習 1-1（`farewell`）と 1-2（`greet` の引数変更） |
| 1:05–1:20 | わざと失敗：`greet(42)` の型エラー、`main` から `needs` を外したときのエラーを読む |
| 1:20–1:30 | エラー共有と次回予告（第2章を読む。付録 C を眺めておく） |

**環境構築で確認すること**

```sh
blood --version
# blood 0.0.19 (#5e13f0cd, store vintage #c0ae8ad1)

cd examples/ch01_hello
blood test
blood run
```

- `blood: command not found` の人は、`PATH` に `~/.blood/bin` などを通します。本書の検証環境では `blood` は `~/.blood/bin/blood` にありました。
- ネイティブビルドで Clang などが見つからない人は、C ツールチェーンをインストールして `PATH` に通します。本書の検証環境では Clang 21.1.8 を使いました。
- 初回の `blood test` や `blood build` は、コンパイルと `.blood/` キャッシュの作成のため時間がかかります。2回目以降は速くなります。

**わざと失敗で読むもの**

```text
[check] rejected type_mismatch: expected `str`, found `u64` (demo.main) at main.blood:4:19 (expr 2)
```

`greet` は `str` を期待しているのに、`42` は `u64` と推論された、という意味です。`main` から `needs { std.sys.Stdio }` を外すと `service_wiring` になります（付録 B の B.2.1 参照）。

**ファシリテータメモ**

- 準備回は環境トラブルが必ず出ます。動く環境を1台用意しておき、詰まった人とペアを組ませましょう。
- 最初の `blood test` を待っている間に、前書きの「本書の歩き方」と「勉強会で大切にしたいこと」を読み合わせると時間を有効に使えます。
- `blood check` と `blood test` の違いをこの回で押さえます。`check` は型やエフェクトを検査するだけで、テストは実行しません。`test` はテストをビルドして実行します。
- `blood run` はテストではなく `main` を実行します。1-2 で `blood run` の表示が変わるところを見せましょう。

**話し合う問い**：`main` にわざわざ `needs { std.sys.Stdio }` と書かなければならないのは、なぜだと思いますか？　書かなくても動く言語と比べて、何がうれしいでしょうか？

## A.4 第1回（90分）— 値・型・関数（第2章）

**事前読書**：第2章。付録 C の「基本の型」「制御構文」を眺めておく。

**この回のゴール**：`let` は書き換え可能だと知る。`if` が式であることに慣れる。状態つき `loop`・`while`・`for`・`Vec`・`Option` を使える。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | チェックイン。準備回の宿題（演習 1-1, 1-2）を共有する |
| 0:10–0:25 | 第2章の要点：`let`、型注釈、式指向、`if`、状態つき `loop` |
| 0:25–0:45 | `examples/ch02_basics` を動かし、`main.blood` を読む。FizzBuzz と `loop` の `continue` / `break` を確認する |
| 0:45–1:05 | 演習 2-1（`fib`）と 2-2（`last_even`） |
| 1:05–1:20 | わざと失敗：`let mut`、空の `Vec`、`n == s` の型エラーを読む |
| 1:20–1:30 | エラー共有、話し合う問い、次回予告（第3章・第4章） |

**演習のヒント**

- 2-1 の `fib` は `loop (i: u64 = 0, a: u64 = 0, b: u64 = 1)` のように3つの状態を持たせます。`i >= n` なら `break a`、そうでなければ `continue(i + 1, b, a + b)` です。`fib(0)` が `0` になるかも確かめましょう。
- 2-2 の `last_even` は `let best: Option<u64> = .None` を用意し、偶数のたびに `best = .Some(x)` で上書きします。ループのあとに `best` を返します。

**わざと失敗で読むもの**

```text
[load] rejected old_syntax: `let mut` was removed; write `let` instead (locals are mutable until borrowed) (main.blood) at main.blood:3:9
```

```text
[check] rejected dot_call: len (diagx.bad) at main.blood:4:5 (expr 2)
  hint: `x.len()` is the length method on `str`, `[T]`, `[T; N]`, `Vec<T>`, `Map<K, V>`, `Set<T>` and `std.bytes.Bytes`; this receiver declares no `len`, so check its type
```

```text
[check] rejected type_mismatch: expected `u64`, found `str` (diagx.bad) at main.blood:5:5 (expr 4)
```

**つまずきどころ**

- Rust 経験者は無意識に `let mut` と書きます。Blood では `let` だけです。
- `let xs = []` は型が決まりません。`let xs: Vec<u64> = []` のように注釈を付けます。
- `0u64` や `1u64` のサフィックスは、型が文脈から決まらないとき（数値の `for` 範囲、`Atomic` の初期値など）に使います。`fib` の中で `0` と `0u64` が混ざると型エラーになることがあります。
- 状態つき `loop` の `continue(...)` の引数は、宣言した状態変数の順番どおりです。`break` には値を渡します。
- `if` を値として使うときは、すべての分岐の型を揃えます。

**話し合う問い**：`let` が最初から書き換え可能であることの長所と短所は何でしょう？　状態つき `loop` は `while` や再帰と比べて、どんなときに読みやすいですか？

## A.5 第2回（90分）— 所有権とデータの形（第3〜4章）

**事前読書**：第3章、第4章。付録 C の所有権の表を眺めておく。

**この回のゴール**：`mut` と `move` を書く位置（定義側と呼び出し側）を体で覚える。`struct` / `enum` / `match` / `is` / `let ... else` を使える。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | 前回の復習。`fib` と `last_even` の解答を共有する |
| 0:10–0:30 | 第3章：`examples/ch03_ownership` を動かし、所有権の3択と `.clone()` を確認する |
| 0:30–0:42 | 演習 3-1（`count_long`）と 3-2（`keep_long`） |
| 0:42–1:00 | 第4章：`examples/ch04_shapes` を動かし、`struct`・`enum`・`match`・`is`・`let ... else` を読む |
| 1:00–1:15 | 演習 4-1（`ReadingBook`） |
| 1:15–1:30 | わざと失敗：`mut` 忘れ、`move` の位置、`moved_read_param`、`match` の腕忘れ、`??` と `Result`。共有と次回予告 |

**演習のヒント**

- 3-1 は `for w in words` で借りるだけ。`count += 1` は `let count: u64 = 0` で宣言し、ループ後に `count` を返します。
- 3-2 は `for w in move words` とすると、各要素 `w` をそのまま `out.push(w)` できます。`for w in words` のままだと所有権を持ち出せません。
- 4-1 の `ReadingBook.thicker` は `ReadingBook { pages: b.pages + extra, ..b }` で書けます。`..b` が残りのフィールドを `b` から移すので、引数は `move b: ReadingBook` にします。`rate` は `mut b: ReadingBook` で、`1 <= stars && stars <= 5` のときだけ `b.rating = .Some(stars)` にします。

**わざと失敗で読むもの**

```text
[check] rejected convention_mismatch: `demo.scale` takes argument 1 by `mut`, but this argument is `view`; the callee writes it: write `mut` at the call (demo.main) at main.blood:5:11 (expr 4)
  hint: write `mut <arg>` at the call site (never `<arg>: mut`); if `<arg>` is a parameter of this function, mark it `mut p: T` in the signature too
```

```text
[access] rejected moved_read_param: cannot move out of read parameter `t`; parameter 1 is a read borrow; its value is moved into an owned result here — write `move` on that parameter, or `.clone()` it (demo.title_of) at main.blood:4:5 (expr 0)
  hint: change parameter `t` to `move t: T` (and pass `move` at call sites), or pass `t.clone()` here
```

```text
[check] rejected non_exhaustive_match: no arm matches `Blue`; add an arm for each, or a `_ =>` arm (demo.name) at main.blood:4:5 (expr 0)
```

**つまずきどころ**

- `scale(mut xs)` と呼び、定義は `fn scale(mut xs: Vec<u64>)` です。`xs: mut Vec<u64>` ではありません。
- `move` も同じく、定義は `move xs: Vec<u64>`、呼び出しは `f(move xs)` です。
- `for x in xs` は `xs` を借ります。ループの中で `x` を書き換えたいなら `for x in mut xs`、`Vec` の要素を別の `Vec` に移したいなら `for x in move xs` です。
- `str` は `Copy` ではありません。`@derive(Copy)` は `u64` や `bool` だけの型に付けます。
- `let .Some(i) = ... else { ... }` の `else` は必ず抜ける必要があります（`return` や `fail`、`break` など）。
- `??` は `Option` と `fails` 付き呼び出しには使えますが、`Result` の値には使えません。`parse_priority("high").unwrap_or(Priority.Low)` のように `.unwrap_or` を使います。

**話し合う問い**：Blood は所有権の移動を呼び出し側にも `move` と書かせます。Rust のように「渡せば移る」のと比べて、書く側・読む側にとってどちらが楽でしょうか？　`ReadingBook` に `@derive(Copy)` を付けるとしたら、どのフィールドを変える必要があるでしょう？

## A.6 第3回（90分）— 失敗と環境、パッケージ（第5〜6章）

**事前読書**：第5章、第6章。

**この回のゴール**：`fails` と `?` で失敗を伝え、`try` / `catch` と `??` で捌ける。`needs` と `provide` で環境を宣言・差し替えできる。複数ファイルのパッケージを組める。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | 前回の復習。`keep_long` を read 引数にするとどうなるか話す |
| 0:10–0:30 | 第5章：`examples/ch05_effects` を動かす。`fails`、`?`、`try` / `catch`、`??`、契約、`defer` / `errdefer` |
| 0:30–0:45 | `needs` / `provide` と `MemFs` / `Clock.Fixed`。演習 5-1（口座）をその場で |
| 0:45–1:00 | 第6章：`examples/ch06_packages` を読み、`namespace`・`pub` / `priv`・複数ファイルを確認する |
| 1:00–1:15 | 演習 5-2（`save_flag`）と 6-1（`long_titles`） |
| 1:15–1:30 | わざと失敗：`unhandled_failure`、`needs` 忘れ、`priv` 関連。共有と次回予告 |

**演習のヒント**

- 5-1 の `withdraw` は `amount == 0` なら `fail .Zero`、`amount > balance` なら `fail .Insufficient { balance, amount }` です。`describe_withdraw` は `try { let left = withdraw(balance, amount)?; "残高は $left 円" } catch { ... }` の形にします。`??` を使えば `(withdraw(100, 30) ?? 0) == 70` とも書けます。
- 5-2 の `save_flag` は `open(path, std.sys.OpenHow.Truncate)?` で開き、すぐに `defer std.sys.Fs.close_quiet(move fd)` を登録します。`flag` に応じて `"on"` か `"off"` を `write_all` します。
- 6-1 は `Book.is_longer_than` を `model.blood` に、`Shelf.long_titles` を `shelf.blood` に追加します。`long_titles` では `for b in s.books` の中で `b.is_longer_than(min_pages)` なら `b.title.clone()` を `out` に積みます。

**わざと失敗で読むもの**

```text
[check] rejected unhandled_failure: `ch05.reserve` raises `ch05.OutOfStock`, `ch05.BadOrder`, which are not handled here — write `try ...`, or handle them with `catch` (ch05.reserve succeeds or fails with a typed error) at main.blood:77:12 (expr 3)
  hint: propagate it with `expr?` (adding `fails { ch05.OutOfStock, ch05.BadOrder }` to the signature), or handle it here: `try { expr? } catch { ch05.OutOfStock { .. } => fallback }` (or `expr ?? fallback` for a default). Inside a `test "..." { ... }` block no `fails` row is needed: a `?` there fails the test with that error
```

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (demo.helper) at main.blood:3:5 (expr 0)
  hint: add `needs { std.sys.Clock }` after the return type (`fn f(...) -> R needs { std.sys.Clock }`), or wire it at a root (`main` / `test`) with `provide { std.sys.Clock } { ... }` (or `provide { std.sys.Clock = MyLayer } { ... }`)
```

```text
[check] rejected privacy_violation: priv struct literal (demo.main) at main.blood:3:13 (expr 1)
```

**つまずきどころ**

- `fails { str }` とは書けません。エラー型は `struct` か `enum` です。
- `fail` の書き方は、構造体なら `fail StoreError { message: "..." }`、列挙型のバリアントなら `fail .Zero` や `fail std.NotFound {}` です。
- `?` はテストの中では `fails` なしで使えます。テストが失敗するとテスト自体が失敗します。関数で `?` を使うなら、その失敗を `fails { ... }` に書くか、`try` / `catch` で捕まえます。
- `provide { ... } { ... }` はブロックです。ブロックを抜けると、その層の中の状態（`MemFs` に書いたファイルなど）は失われます。テストごとに新しい `provide` を用意するのが基本です。
- `main` はルートなので `needs { std.sys.Host }` を書きます。`needs { std.sys.Clock }` のように個別の層を `main` に要求することはできません。必要なら `provide` を中で使います。
- `priv` を付けた関数やフィールドは、型のホーム（同じパッケージ・namespace）の外には公開されません。関数は同じ namespace の兄弟ファイルから短い名前で呼べますが、別 namespace や他パッケージからは呼べません。フィールドはホームの外で組み立てたり書き換えたりできません。
- 何も付けない定義は、0.0.19 の現在は `pub` と同じく他のパッケージからも見えます（将来は非公開になる予定）。公開するものには `pub`、隠すものには `priv` を明示します。

**話し合う問い**：`?` と `try` / `catch` をどう使い分けていますか？　`MemFs` のような差し替えを、モックライブラリではなく `needs` / `provide` で行う設計の利点と欠点は何でしょう？

## A.7 第4回（90分）— 抽象化と検証（第7〜8章）

**事前読書**：第7章、第8章。

**この回のゴール**：クロージャ、`Map` / `Set`、ジェネリクス、トレイトを使える。プロパティテストとモデル検査を書き、`verify.breaks` で検証器の腕を確かめられる。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | 前回の復習。`save_flag` と `long_titles` の解答を共有する |
| 0:10–0:30 | 第7章：`examples/ch07_generics` を動かす。クロージャ、`Map` / `Set`、ジェネリクス、トレイト |
| 0:30–0:45 | 演習 7-1（`largest`）と 7-2（`Priced`） |
| 0:45–1:00 | 第8章：`examples/ch08_verify` を動かす。プロパティテストとモデル検査 |
| 1:00–1:15 | 演習 8-1（単調性）と 8-2（`CounterModel`）。`package.lock` を確認する |
| 1:15–1:30 | わざと失敗：`type_argument`、`untyped_literal`、`view_escapes`、`Space.verdict`、`assert_ok()`、`SURVIVED`。共有と次回予告 |

**演習のヒント**

- 7-1 の `largest<T: std.Ord + std.Copy>(xs: Vec<T>) -> Option<T>` は、`let best: Option<T> = .None` を用意して各 `x` と比べます。`match best` で `.Some(b)` なら `x > b` のときだけ更新、`.None` なら無条件で `.Some(x)` にします。空の `Vec` では `.None` が返ります。`str` は `Copy` ではないので `largest<str>` は境界を満たしません。
- 7-2 は `Priced` を定義し、`Tea` と `Coffee` に `impl Priced for ...` を書きます。`total_prices<T: Priced>(items: Vec<T>) -> u64` の中では `Priced.price(item)` と呼びます。`Tea` 2杯と1杯で `900`、`Coffee` 1ショットと3ショットで `800`、空で `0` です。
- 8-1 は `verify.property(seed: 11u64, trials: 200u64) { mut t => ... }` の中で `a` と `b` を `t.draw<u64>()` で2回取り、`a > b || clamp100(a) <= clamp100(b)` を返します。
- 8-2 の `CounterModel` は `actions` で `s.n < 11` のとき `CounterAct.Inc` を返します。`step` は `bug: false` なら `s.n < 10` のときだけ `n + 1`、`bug: true` なら `s.n < 11` のとき `n + 1` に進めます。`check` は `s.n > 10` のとき `verify.FailureKind.Custom("over_limit")` を追加します。

**わざと失敗で読むもの**

```text
[check] rejected type_argument: this target takes 2 type arguments, but 1 was written — name the type arguments, or annotate the value's type; the call's type arguments are missing or ambiguous: write them at the call (`f<u64>(x)`), or annotate the value's type (ch07.generic structs and functions) at main.blood:88:13 (expr 1)
```

```text
[access] rejected view_escapes: borrowed view (borrowed at expr 4) (ch07_generics:ch07.ranked) at main.blood:73:5 (expr 7)
  hint: the view borrows `scores` past its lender: return `-> view T from { scores }` to hand it back, write `.clone()` where the view is kept, take `move` if the caller can give it up, or declare `from {}` on the service or trait op when its result owns what it returns
```

```text
[check] rejected unknown_field: no `verdict` field on verify.Space: it has `states`, `arrivals`, `depth`, ... (12 fields) (ch08.model checker proves the sound gate has no way to pass while locked) at main.blood:112:12 (expr 12)
```

```text
[check] rejected type_mismatch: expected `bool`, found `()` (ch08.model checker proves the sound gate has no way to pass while locked) at main.blood:112:12 (expr 11)
```

**つまずきどころ**

- ジェネリックな構造体リテラルは型注釈が必要です：`let p: Pair<u64, str> = Pair { first: 7, second: "blood" }`。関数も、リテラルだけを渡すなら `bigger<u64>(3, 9)` のように型引数を明示します。
- クロージャは `{ x => x * 2 }`、`fold` なら `{ acc, x => acc + x }` です。Rust の `|x|` ではありません。
- トレイト境界を使った文脈では `Priced.price(item)` のように `トレイト名.メソッド(値)` で呼びます。
- `mut` レシーバの関数で整列してから返すとき、`mut scores: Vec<u64>` のまま `scores` を返すと `view_escapes` になります。`move scores` で所有権を受け取るか、`.clone()` して返します。
- `verify` は別パッケージです。`package.blood` に `deps: [Dep { name: "verify", source: .Blood }]` を追加し、`package.lock` も一緒に管理します。`blood pkg add verify` でも追加できます。
- `sp.explore(...)` は `Space` を返し、`sp.try_explore(...)` は `Explored { space, verdict }` を返します。結果を自分で見たいときは `try_explore` を使います。
- `verdict.assert_ok()` は `()` を返すので、`assert` を付けずに文として呼びます。
- ミューテーションテストは、`bug: true` のモデルが期待どおり落ちることを確かめます。`bug: false` のモデルを渡すと、テストは「`SURVIVED`」と失敗します。

**話し合う問い**：プロパティテストは「ランダムに試して見つからなかった」という証拠にすぎません。モデル検査も含めて、`Proved` / `Bounded` / `Sampled` / `Violated` / `Unknown` はそれぞれ何を保証しているのでしょう？　なぜ「正しいモデルが通る」テストだけでなく「バグ付きモデルが落ちる」テストも必要なのですか？

## A.8 第5回（90分）— 並行性と画面（第9章＋寄り道）

**事前読書**：第9章、第11章（寄り道）。

**この回のゴール**：`needs { std.tasks.Tasks }` を宣言し、`all`・`par_map`・`scope` / `fork`・`Atomic`・`race` を使える。Wasm の UI プレビューをビルドし、キーボードで操作できる。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | 前回の復習。`CounterModel` のミューテーションと `SURVIVED` を確認する |
| 0:10–0:30 | 第9章：`examples/ch09_tasks` を動かす。`all`、`par_map`、`scope` / `fork`、`Atomic`、`race` / `race_ok` |
| 0:30–0:45 | 演習 9-1（`par_sum`）と 9-2（`fork_squares`） |
| 0:45–1:00 | 寄り道：`switches.blood` を読み、`tools/ui-preview/build.sh` を実際に走らせる |
| 1:00–1:15 | `target/ui-preview/` をローカルサーバで配信し、`Tab` → `R` → `Space` → `D` を操作する |
| 1:15–1:30 | わざと失敗：`service_wiring` の4パターンと `non_exhaustive_match`。共有と次回予告 |

**演習のヒント**

- 9-1 の `par_sum` は `let squared = std.tasks.par_map(xs.view_of()) { x => x * x }` のあと、`squared.fold(0) { acc, x => acc + x }` を返します。
- 9-2 の `fork_squares` は `for i in 1..=n` で `let t = fork { i * i }` し、`total += std.tasks.Task.join_ok(move t)` で合計します。`scope { ... }` で囲むのを忘れないでください。`fork_squares(5)` は `1 + 4 + 9 + 16 + 25 = 55` です。

**わざと失敗で読むもの**

```text
[check] rejected service_wiring: this call needs `std.tasks.Tasks`, which the enclosing definition does not hold — write `needs { std.tasks.Tasks }` on it, or provide it at the root (ch09.all waits for both arms and combines them) at main.blood:45:12 (expr 2)
  hint: add `needs { std.tasks.Tasks }` after the return type (`fn f(...) -> R needs { std.tasks.Tasks }`), or wire it at a root (`main` / `test`) with `provide { std.tasks.Tasks } { ... }` (or `provide { std.tasks.Tasks = MyLayer } { ... }`)
```

```text
[check] rejected service_wiring: this concurrent construct needs `std.tasks.Tasks`, which the enclosing definition does not hold (ch09.parallel_add) at main.blood:5:18 (expr 1)
  hint: add `needs { std.tasks.Tasks }` after the return type (`fn f(...) -> R needs { std.tasks.Tasks }`), or wire it at a root with `provide { std.tasks.Tasks } { ... }`
```

```text
[check] rejected service_wiring: the program root needs `std.tasks.Tasks`, which no layer provides: a root has no caller to hand it one (diag.root.main) (in root.blood:2:1)
```

```text
[check] rejected service_wiring: fork must appear inside a `scope { ... }` block (diag.bad) at main.blood:3:13 (expr 1)
  hint: wrap the call in `scope { ... }` inside a function with `needs { std.tasks.Tasks }` (or `provide { std.tasks.Tasks } { ... }` at the root)
```

```text
[load] rejected unbound_name: Task is not bound; did you mean std.tasks.Task? (main.blood) at main.blood:3:12
```

**つまずきどころ**

- `all` や `par_map` などの並行構文は、関数に `needs { std.tasks.Tasks }` が必要です。テストでは `provide { std.tasks.PoolTasks }`（実スレッド）か `provide { std.tasks.Tasks.Deterministic }`（決定的）で層を差し込みます。
- `fork` は必ず `scope { ... }` の中で使います。`fork` の戻り値 `std.tasks.Task` はリニアで、`join_ok(move t)` などで必ず消費します。`let _ = ...` で結果を捨てることはできますが、`Task` 自体は放置できません。
- `race` は最初に返ってきた値（失敗でも）を採用します。`race_ok` は最初に成功した値を採用し、失敗した腕は他をキャンセルしません。
- UI のビルドは `BLOOD=/絶対パス/to/blood tools/ui-preview/build.sh` を Blood リポジトリのルートで実行します。`rsync` と sha256 を計算できるコマンド（`sha256sum` か `shasum`）が必要です。1つのチェックアウトで同時に2つビルドしないでください。
- プレビューは ES モジュールと `fetch` を使うので、`file://` ではなくローカル HTTP サーバ経由で開きます。CSP やファイアウォールのない `127.0.0.1` で構いません。
- T3 Code などの埋め込みプレビューの Chrome は `--disable-gpu` 付きで動くことがあり、その場合は WebGPU が使えず Canvas 2D にフォールバックします。それでも操作は動きます。WebGPU 経路を見たいときは、通常の Chrome で `http://127.0.0.1:8765/` を開きます。

**話し合う問い**：`Task` を「使わないとコンパイルが通らない」リニアな値にしたことで、どんなバグが防げますか？　`Deterministic` と `PoolTasks` の両方でテストするのはなぜでしょう？　Wasm の import が 0 個で、HTML オーバーレイがアクセシビリティを担当する設計をどう思いますか？

## A.9 第6回（90分）— 総合演習と発表（第10章）

**事前読書**：第10章。

**この回のゴール**：読書メモ CLI をテストし、ビルドし、実際に使う。`search` 演習に挑戦する。学んだことを言葉で発表する。

| 時間 | 内容 |
| --- | --- |
| 0:00–0:10 | 前回の復習。`par_sum` と `fork_squares` の解答、UI の感想を共有する |
| 0:10–0:30 | 第10章：`examples/ch10_reading_log` を動かし、`blood build -o reading-log` で実行ファイルを作る |
| 0:30–0:48 | `model.blood` と `store.blood` の読み合わせ。JSON、`Fs`、`try` / `catch` |
| 0:48–1:05 | `main.blood` と `main_tests.blood`。CLI の引数、終了コード、`MemFs` のテスト |
| 1:05–1:20 | 演習 10-1（`search`）と、`solutions_ch10` との見比べ |
| 1:20–1:30 | 発表（1人2〜3分）と振り返り。次に学ぶことの案内 |

**演習のヒント**

- `Log.search_lines(l: Log, word: str) -> Vec<str>` は、`for e in l.entries` の中で `e.title.contains(word)` なら1行を作って `out` に積みます。行の形は `render` と同じ `[x] #1 ...` / `[ ] #2 ...` です。
- `Command` に `Search { word: str }` を追加し、`execute` の `match` に `.Search { word }` を足します。結果が空なら `"見つかりません: $word"`、あれば各行を改行でつなぎます。
- `main_tests.blood` には、`cli.parse` が `search` を解釈するテストと、`MemFs` 上で `Search` が正しく絞り込むテストを追加します。

**実行して確かめること**

```sh
cd examples/ch10_reading_log
blood test
blood build -o /tmp/reading-log
mkdir -p /tmp/cli-demo && cd /tmp/cli-demo
/tmp/reading-log --help; echo "exit=$?"
/tmp/reading-log add "Blood を手で書く本"; echo "exit=$?"
/tmp/reading-log list; echo "exit=$?"
/tmp/reading-log done 1; echo "exit=$?"
/tmp/reading-log done abc; echo "exit=$?"
printf '{not json' > reading-log.json
/tmp/reading-log list; echo "exit=$?"
```

**わざと失敗で読むもの**

```text
[expand] rejected derive_attr: entries: its type has no `Json` impl (Json_for_Log) (in model.blood:11:1)
  hint: from `@derive` on `reading_log.model.Log`
```

```text
[check] rejected trait_impl: no impl of `std.Json` for `reading_log.model.Log` (reading_log.store.load) at store.blood:18:9 (expr 35)
  hint: add `@derive(std.Json)` on `reading_log.model.Log`, or write `impl std.Json for reading_log.model.Log { ... }`
```

```text
reading-log: JSON として読めません: reading-log.json
```

**つまずきどころ**

- `reading-log.json` はカレントディレクトリにできます。実行するディレクトリを変えると、別のファイルが使われます。
- 終了コードは、成功が `0`、アプリのエラー（保存先の読み書き失敗など）が `1`、CLI の使い方のエラーが `2` です。`--help` は `0` です。
- `main` の戻り値は `u8` です。`return 0` や最後の式 `0` がプロセスの終了コードになります。
- `@derive(std.Json)` は、保存する構造体と、その入れ子になっている要素の型の両方に必要です。`Entry` に付いていても `Log` に付いていなければ、使う側（`decode` / `encode`）で `trait_impl` になります。
- `MemFs` のテストは、実際のファイルを触りません。`provide` ブロックの中だけで完結します。

**話し合う問い**：モデル・保存・CLI・テストを4つのファイルに分けました。あなたならほかの分け方をしますか？　エラーを「人間が読める言葉」で画面に出すとき、どの層でどの情報を残すべきでしょう？　AI に書かせた CLI を、この本の診断とテストでどうレビューできるでしょうか？

## A.10 1日合宿でやるなら

平日の夜に6回通うのが難しいときは、1日合宿にまとめることもできます。90分×6回の内容を圧縮するので、演習は「全員が解き切る」より「1問は自分で書き、残りは解答を読んで動かす」くらいの気持ちで臨みます。

| 時間 | 内容 |
| --- | --- |
| 9:30–9:45 | 開場・オリエンテーション。環境チェック（`blood test` を1回走らせる） |
| 9:45–11:00 | 第1〜3章ウォーミングアップ。第1章は駆け足、第2章の `loop` と第3章の所有権を演習中心に |
| 11:15–12:30 | 第4〜5章。`struct` / `enum` / `match` と、`fails` / `needs` / `provide` |
| 12:30–13:30 | 昼休み |
| 13:30–14:45 | 第6〜7章。複数ファイルのパッケージに `verify` を追加し、ジェネリクスとトレイトを演習する |
| 15:00–16:15 | 第8〜9章。プロパティテストとモデル検査、`Tasks` の並行処理 |
| 16:15–17:15 | 第10章。読書メモ CLI をビルドして動かし、`search` に挑戦する |
| 17:15–17:45 | 軽い発表と振り返り。次に読むもの・作るものを共有する |

寄り道（第11章の UI / Wasm）は、合宿では時間内に入れず、最後に「余力がある人向けのデモ」にするのが現実的です。ファシリテータが `target/ui-preview/` を配信して見せ、興味のある人だけでビルドします。ビルドに数分かかることがあるので、デモを先に始めておくと待ち時間が退屈になりません。

合宿では、**昼休みのあとに一番重い内容を置かない**のもコツです。午前中に診断を読む癖づけ、午後は演習と統合、最後に発表という流れがおすすめです。

## A.11 運営のコツとつまずきどころ

### 会場と機材

- 各自の PC（Linux または macOS）。ターミナルとエディタが使えれば十分です。
- プロジェクタにファシリテータの画面を映します。コードを写経するときは、文字を大きめにします。
- 講師用に、動く環境をもう1台（または1アカウント）準備しておきます。
- ネットワークは、`examples/` を配れれば最低限足ります。`verify` の追加や、依存の取得に備えて、`blood pkg add verify` が成功した状態のコピー（`package.blood` と `package.lock` を含む）も用意しておきましょう。

### 当日までに主催者がやること

1. 本書の `examples/` で `./scripts/verify-all.sh` を走らせ、全テストが通ることを確認します。UI を扱う回では、Blood リポジトリで `tools/ui-preview/build.sh` も一度走らせておきます。
2. 各章の「わざと失敗してみる」を自分で一度再現し、出力の行番号は環境で変わってよいことを知っておきます。大事なのは、文章の型（`type_mismatch` など）と直し方です。
3. 第1回の演習解答（付録 D）を印刷または共有しておくと、進行が楽になります。

### よくあるつまずきと対策

| 症状 | 原因 | 対策 |
| --- | --- | --- |
| `blood: command not found` | `PATH` が通っていない | `export PATH="$HOME/.blood/bin:$PATH"` などで `blood` のあるディレクトリを追加する |
| ビルドで Clang が見つからない | C ツールチェーンが `PATH` にない | Clang などをインストールし `PATH` に通す。本書の検証環境は Clang 21.1.8 |
| 初回だけ遅い | コンパイルと `.blood/` キャッシュの作成 | 2回目以降は速い。`.blood/` を消すと再コンパイルになるので、消す前に理由を確認する |
| `blood check` が通るのに「動かない」 | `check` はテストを実行しない | テストは `blood test`。実行ファイルは `blood run` か `blood build` |
| `let mut` を書いてしまう | Rust の癖 | `let` に直す。`old_syntax` の診断が出る |
| `;` や `::` を書いてしまう | Rust の癖 | `;` は不要（書いても通るが、式指向なら省略）。パスは `std.sys.Fs.read_text` のように `.` 区切り |
| 空の `Vec` で `dot_call` になる | 型を推論できない | `let xs: Vec<u64> = []` のように型注釈を付ける |
| `mut` / `move` の位置で迷う | 定義側と呼び出し側の両方に書くルール | 定義は `mut x: T` / `move x: T`、呼び出しは `f(mut x)` / `f(move x)` |
| `convention_mismatch` が出る | `mut` や `move` の付け忘れ | 診断の `hint:` に従って、呼び出し側か定義側に足す |
| `needs` 忘れ・`provide` 忘れ | 環境が型に出るから | 関数には `needs { ... }`、テストのルートには `provide { ... } { ... }`。`main` は `needs { std.sys.Host }` |
| `verify` が使えない | 依存の追加漏れ | `package.blood` の `deps` と `package.lock` を確認。`blood pkg add verify`。`ch08_verify` の動くコピーを会場に用意する |
| `priv` や `unbound_name` でつまずく | 可視性の取り違え | 公開は `pub`、隠すものは `priv`。無印は 0.0.19 では公開扱い（将来は非公開予定）。`priv` は同じ namespace の兄弟ファイルから短い名前で呼べるが、別 namespace からは呼べない |
| 壊れた JSON を渡したときのエラーが出ない | `reading-log.json` の場所が違う | 実行したカレントディレクトリの `reading-log.json` を見ているか確認する |
| UI ビルドが動かない | `rsync` や `BLOOD` の指定漏れ、同時ビルド | `BLOOD=/絶対パス/to/blood tools/ui-preview/build.sh`。`rsync` と sha256 コマンドを確認。1チェックアウトにつき1ビルドずつ |
| T3 Code のプレビューで WebGPU にならない | サーバ側 Chrome が `--disable-gpu` | Canvas 2D にフォールバックするので操作はできる。WebGPU は通常の Chrome で `http://127.0.0.1:8765/` を開く |
| UI が真っ白のまま | `file://` で開いている、またはサーバが配信していない | `python3 -m http.server 8765 --bind 127.0.0.1 --directory target/ui-preview` などで配信し、`http://127.0.0.1:8765/` を開く |

### 学習を続けるためのルール

- **まず自分で診断を読む。** AI に貼る前に、`[check]` などの段階、メッセージ、`hint:` を自分の言葉で言い換えてみる。
- **コピー＆ペーストより写経。** 特に `mut` と `move` の位置、`needs` と `provide` の対応は、指で打つと覚えます。
- **15分詰まったら、質問する。** 質問するときは、出ている診断と、自分が期待したこと、試したことをセットで話す。それだけで解決することがあります。
- **動いたら、理由を説明する。** 「なぜこの借用で足りたのか」「なぜ `move` が要らなかったのか」を隣の人に説明できたら、その知識は自分のものです。
- **暗号・TLS は学習会の範囲外。** Blood の暗号・TLS 周辺は未監査で、本番利用は禁止されています。教材のサンプルでも、暗号や TLS を扱うコードは書きません。

### 記録を残す

毎回の終わりに、次の3つを共有ドキュメントに残しておくと、次の回や次の勉強会が楽になります。

1. 今日出た診断と、その直し方（付録 B に追記するつもりで）
2. みんなが詰まったポイントと、解決までの時間
3. 話し合う問いで出た意見（正解はなくてよい）

付録 B の診断辞典は、本書の検証環境での実測です。みなさんの環境や、これから書くコードでは、違う診断にも出会うでしょう。出会った診断を書き足していけば、この本はあなたの勉強会の本になります。

それでは、よい勉強会を。血は赤い。コードは手で書く。
