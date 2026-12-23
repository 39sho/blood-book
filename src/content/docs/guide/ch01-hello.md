---
title: "第1章 Hello, Blood!"
description: "最初の Blood プログラム。パッケージ、関数、main、テスト、blood コマンドを使えるようになる。"
---

> **この章の学習目標**
>
> - Blood のパッケージの最小構成を理解する
> - `fn` で関数を定義し、最後の式を戻り値にする感覚をつかむ
> - `main` の `needs` / `fails` と `?` を、まずは「おまじない」として眺める
> - `test` を書いて `blood test` で動かし、`blood run` と `blood build` を使う
> - コンパイルエラーを1つ読んで、直せるようになる

この章のコードは `examples/ch01_hello/` にあります（`blood test` 成功、1テスト）。写経しながら読み進めてください。

## 1.1 最初の一歩 — パッケージを作る

Blood では、1つのディレクトリが1つの**パッケージ**です。新しいパッケージは `blood new` で作れます。

```sh
blood new hello
cd hello
```

生成される `package.blood` は、パッケージの名刺のようなファイルです。

```blood
Package {
    name: "hello"
    version: "0.1.0"
    entry: "hello.main"
}
```

`name` はパッケージ名、`version` はバージョン、`entry` はプログラムの入口（`main` 関数）がどこにあるかを表します。`hello.main` は「`namespace hello` の中の `main`」という意味です。

> **メモ** `Package { ... }` のような、型名と波かっこで書く構文は Blood の随所に出てきます。フィールドの区切りはカンマでも改行でも構いません。文末のセミコロンは書きません。コメントは `//` と `///` だけです（`/* */` は使えません）。

## 1.2 関数を書く

`main.blood` に、挨拶を返す関数を書いてみます。本書の最終形は次のとおりです。

```blood
namespace ch01

/// 名前を受け取り、挨拶の一文を返す。
pub fn greet(name: str) -> str {
    "こんにちは、$name！\n"
}
```

いくつか新しいものが登場しました。

- `namespace ch01`：このファイルの宣言です。`package.blood` の `entry` を `"ch01.main"` にするなら、ここも `namespace ch01` に合わせます。本書の `ch01_hello` はこの名前です。
- `/// 名前を受け取り...`：ドキュメンテーションコメントです。定義の直前に書きます。
- `pub fn greet(name: str) -> str`：`name` は `str` 型、戻り値も `str` 型の関数です。`pub` は「この関数をパッケージの外にも公開する」という印です（第6章で詳しく扱います）。
- `"こんにちは、$name！\n"`：文字列の中の `$name` が変数の値に置き換わります。`\n` は改行です。

関数の本体には、**最後に評価した式がそのまま戻り値**になります。`return` は書かなくても構いません。戻り値の式のあとにセミコロンがないことに注目してください。Blood には文末のセミコロンがありません。

## 1.3 `main` と3つのキーワード

プログラムの入口 `main` は次のようになります。

```blood
/// プログラムの入口。標準出力に挨拶を書く。
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(greet("Blood"))?
}
```

ここには見慣れないものが3つあります。この章では雰囲気だけつかめば大丈夫です。

- `needs { std.sys.Stdio }`：「この関数は標準入出力のサービスを使います」という宣言。
- `fails { std.sys.IoError }`：「この関数は I/O エラーで失敗する可能性があります」という宣言。
- `write_out(...)?`：末尾の `?` は「この呼び出しは失敗しうる。失敗したら、その失敗をそのまま呼び出し元（ここでは `main`）に渡してね」という印。

`std.sys.Stdio.write_out(text)` は文字列を標準出力に書く関数で、`std.sys.Stdio` サービスを必要とし、`std.sys.IoError` で失敗しうるので `?` を付けています。`needs` と `fails` は、関数の「必要な環境」と「起こしうる失敗」を型の一部として宣言する Blood の特徴です。第5章でじっくり学びます。

> **メモ** `?` を付け忘れると、「この失敗をどう扱うか」をコンパイラに尋ねられます。まずは「失敗しうる呼び出しには `?`」と覚えておきましょう。

## 1.4 テストを書いて走らせる

Blood では、テストをソースファイルの中に直接書けます。`test "説明" { ... }` の中に、`assert` で期待を書きます。

```blood
test "greet includes the name" {
    assert greet("Blood") == "こんにちは、Blood！\n"
    assert greet("人間") == "こんにちは、人間！\n"
}
```

テストの名前は自由な文字列です。では実行してみましょう。

```sh
blood test
```

本書の環境では、次のように表示されました。

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

`picked=1` が選ばれたテストの数、`passed=1` が通った数です。`failed=0 refused=0` なら合格です。

`blood run` でプログラムを実行すると、挨拶が表示されます。

```sh
blood run
```

```text
こんにちは、Blood！
```

さらに、ネイティブの実行ファイルを作ることもできます。

```sh
blood build -o hello-bin
./hello-bin
```

```text
こんにちは、Blood！
```

> **メモ** はじめてのビルドでは少し時間がかかることがあります。コンパイルやテストのキャッシュはパッケージ内の `.blood/` に作られます。バージョン管理するなら `.blood/` は無視しましょう。

## 1.5 わざと失敗してみる

エラーを読む練習をしましょう。試しに `main` の中で `greet("Blood")` を `greet(42)` に変えてみます。

```blood
std.sys.Stdio.write_out(greet(42))?
```

すると `blood check` は次のように言います（実際の検証時の出力です）。

```text
[check] rejected type_mismatch: expected `str`, found `u64` (demo.main) at main.blood:4:19 (expr 2)
```

読み方はこうです。

- `[check]`：チェック段階で拒否された
- `type_mismatch`：型が合わない
- `expected str, found u64`：`str` を期待したが `u64` が来た
- `(demo.main)`：`demo` パッケージの `main` の中
- `main.blood:4:19`：ファイル名・行・桁

`42` は整数リテラルで、ここでは `u64` と推論されたのでした。直すには `greet("42")` のように文字列を渡します。Blood の診断は「どの式が」「何を期待されて」「実際は何だったか」を教えてくれるので、まずこの3点を探す癖をつけましょう。

## 1.6 手を動かそう

**演習 1-1** `greet` の隣に、別れの挨拶を返す関数 `farewell(name: str) -> str` を追加してください。返す文字列は `"さようなら、$name！\n"` とします。`test` を追加して、`farewell("Blood")` と `farewell("人間")` を確かめましょう。

**演習 1-2** `blood run` の引数を `greet("Blood")` から `greet("あなたの名前")` に変えて、表示を確かめてください。`blood test` も通りますか？

**考えてみよう** `main` から `needs { std.sys.Stdio }` を消すと、何が起きるでしょうか？　予想してから実際に消して `blood check` を走らせてみましょう。

解答は付録 D（[付録 D 演習のヒントと解答](/appendix/d-solutions/)）にあります。

## 1.7 まとめ

- 1ディレクトリ＝1パッケージ。`package.blood` に名前・バージョン・入口を書く。
- 関数は `fn 名前(引数: 型) -> 戻り値型 { ... }`。最後の式が戻り値になる。
- `$name` で文字列に値を埋め込める。
- テストは `test "名前" { assert ... }` として同じファイルに書ける。
- `blood test`、`blood run`、`blood check`、`blood build` を使い分ける。
- `needs` は必要な環境、`fails` は起こしうる失敗、`?` は失敗の伝播。詳しくは第5章。

次の章では、`let` で値を作り、`if`・`loop`・`while`・`for` で計算し、`Vec` と `Option` に触れます。Blood の「`let` は既定で書き換えられる」という、Rust 経験者には新鮮な（逆に Rust 未経験者には自然な）ルールも登場します。
