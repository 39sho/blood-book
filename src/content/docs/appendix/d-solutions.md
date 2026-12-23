---
title: "付録 D 演習のヒントと解答"
description: "全章の演習のヒントと解答、そして「考えてみよう」への答え。"
---

各章の「手を動かそう」の解答集です。まず自分で書き、詰まったらヒントを読み、それでもだめなら解答を見てください。解答は**一例**です。動いてテストが通れば、書き方が違っていても正解です。

解答コードは `examples/solutions/`（第1〜9章、15テスト）と `examples/solutions_ch10/`（第10章、4テスト）に置き、すべて実際に `blood test` で検証しています。本文用の example 47テストと合わせて、合計66テストです。

| 章 | 演習 | 解答の場所 | テスト数 |
| --- | --- | --- | --- |
| 第1章 | 1-1, 1-2 | `examples/solutions/ch01.blood` | 1 |
| 第2章 | 2-1, 2-2 | `examples/solutions/ch02.blood` | 2 |
| 第3章 | 3-1, 3-2 | `examples/solutions/ch03.blood` | 1 |
| 第4章 | 4-1 | `examples/solutions/ch04.blood` | 1 |
| 第5章 | 5-1, 5-2 | `examples/solutions/ch05.blood` | 2 |
| 第6章 | 6-1 | `examples/solutions/book_model.blood`, `book_shelf.blood`, `ch06.blood` | 1 |
| 第7章 | 7-1, 7-2 | `examples/solutions/ch07.blood` | 2 |
| 第8章 | 8-1, 8-2 | `examples/solutions/ch08.blood` | 3 |
| 第9章 | 9-1, 9-2 | `examples/solutions/ch09.blood` | 2 |
| 第10章 | 10-1 | `examples/solutions_ch10/` | 4 |
| 第11章 | 11-1 | 本付録 D.11（寄り道の任意演習） | — |

各節の最後に、本文の「考えてみよう」への答えも添えています。正解が1つではない問いもありますから、自分の言葉で説明できるかを確かめてみてください。

## D.1 第1章 Hello, Blood!

### 演習 1-1 — `farewell`

**ヒント** `greet` と同じ形の関数を隣に足します。文字列補間 `$name` を使います。

```blood
pub fn farewell(name: str) -> str {
    "さようなら、$name！\n"
}
```

テストでは `farewell("Blood")` と `farewell("人間")` の2つを確かめます。

### 演習 1-2 — `blood run` の引数を変える

`main` の中の `greet("Blood")` を `greet("あなたの名前")` に変えるだけです。

```blood
std.sys.Stdio.write_out(greet("あなたの名前"))?
```

`blood run` を実行すると「こんにちは、あなたの名前！」と表示されます。`blood test` は `test` ブロックの中の `greet("Blood")` などを確かめているので、`main` の変更とは関係なく通ります。`blood run` は `main` を、`blood test` は `test` ブロックを動かしている、という違いを確認しましょう。

### 解答 `examples/solutions/ch01.blood`

```blood
namespace answers.ch01

/// 別れの挨拶を返す。第1章の演習。
pub fn farewell(name: str) -> str {
    "さようなら、$name！\n"
}

test "farewell includes the name" {
    assert farewell("Blood") == "さようなら、Blood！\n"
    assert farewell("人間") == "さようなら、人間！\n"
}
```

### 考えてみよう — `needs { std.sys.Stdio }` を消すと

`main` は `std.sys.Stdio.write_out` を使っているのに、それを宣言しなくなるので `service_wiring` で拒否されます。実際に第1章の `main` から `needs` だけを外すと、次のように言われます。

```text
[check] rejected service_wiring: this call needs `std.sys.Stdio`, which the enclosing definition does not hold — write `needs { std.sys.Stdio }` on it, or provide it at the root (ch01.main) at main.blood:10:5 (expr 1)
  hint: add `needs { std.sys.Stdio }` after the return type (`fn f(...) -> R needs { std.sys.Stdio }`), or wire it at a root (`main` / `test`) with `provide { std.sys.Stdio } { ... }` (or `provide { std.sys.Stdio = MyLayer } { ... }`)
```

「この呼び出しは `std.sys.Stdio` を必要とするが、囲んでいる定義は持っていない。`needs { std.sys.Stdio }` を書くか、ルートで `provide` してね」という意味です。`main` はルートなので、ここでは素直に `needs { std.sys.Stdio }` を戻します。

## D.2 第2章 値・型・関数

### 演習 2-1 — `fib`

**ヒント** 状態つき `loop` に、`i`（何番目か）、`a`（`F(i)`）、`b`（`F(i+1)`）の3つを持たせます。`i >= n` なら `break a`、そうでなければ `continue(i + 1, b, a + b)` です。

`fib(0)` のとき、最初の `i = 0` で `i >= n` が成り立ち、`a = 0` が返ります。`fib(10)` は `55`、`fib(20)` は `6765` です。

### 演習 2-2 — `last_even`

**ヒント** `let best: Option<u64> = .None` を用意し、`for x in xs` の中で偶数を見つけるたびに `best = .Some(x)` で上書きします。ループの最後で `best` を返すだけです。途中で `return .Some(x)` してしまうと「最初の偶数」になるので注意しましょう。

```blood
let best: Option<u64> = .None
for x in xs {
    if x % 2 == 0 {
        best = .Some(x)
    }
}
best
```

### 解答 `examples/solutions/ch02.blood`

```blood
namespace answers.ch02

/// n 番目のフィボナッチ数。F(0) = 0, F(1) = 1。状態つき loop で回す。
pub fn fib(n: u64) -> u64 {
    loop (i: u64 = 0, a: u64 = 0, b: u64 = 1) {
        if i >= n { break a }
        continue(i + 1, b, a + b)
    }
}

/// 最後に現れる偶数を返す。偶数がなければ .None。
pub fn last_even(xs: Vec<u64>) -> Option<u64> {
    let best: Option<u64> = .None
    for x in xs {
        if x % 2 == 0 {
            best = .Some(x)
        }
    }
    best
}

test "fib uses three loop variables" {
    assert fib(0) == 0
    assert fib(1) == 1
    assert fib(10) == 55
    assert fib(20) == 6765
}

test "last_even remembers the latest match" {
    let nums: Vec<u64> = [3, 8, 5, 12, 7]
    assert last_even(nums) is .Some(12)
    let odds: Vec<u64> = [1, 3, 5]
    assert last_even(odds) is .None
    let empty: Vec<u64> = []
    assert last_even(empty) is .None
}
```

空の `Vec` には `let empty: Vec<u64> = []` と型注釈を付けています。`let mut` は使いません。

### 考えてみよう — `for x in xs` の中で `x` を `out` に移すには

ループに `move` を付けます。

```blood
let out: Vec<u64> = []
for x in move xs {
    out.push(x)
}
```

`for x in xs` の `x` は借りてきた要素なので、そのまま `out.push(x)` すると所有権を移せず `convention_mismatch` になります。`for x in move xs` は `xs` の所有権を受け取り、各要素 `x` を順に取り出します。そのため `out.push(x)` でそのまま移せます。ループのあと、元の `xs` はもう使えません。元の `xs` も残したいなら `out.push(x.clone())` にします。

## D.3 第3章 所有権と借用

### 演習 3-1 — `count_long`

**ヒント** 引数 `words: Vec<str>` は read パラメータなので、`words` は借りるだけです。`for w in words` で各単語を見て、`w.len() >= 4` ならカウンタを1増やします。カウンタは `let count: u64 = 0` で用意し、ループのあとで返します。呼び出し後も `words` が使えることをテストで確かめましょう。

### 演習 3-2 — `keep_long`

**ヒント** `words` の所有権を受け取るので `move words: Vec<str>` にします。`for w in move words` として各単語の所有権を取り出し、4文字以上なら `out.push(w)` でそのまま `out` に移します。`out` は空の `Vec` なので `let out: Vec<str> = []` と型注釈を付けます。

### 解答 `examples/solutions/ch03.blood`

```blood
namespace answers.ch03

/// 4文字以上の単語の数を数える。words は借りるだけ。
pub fn count_long(words: Vec<str>) -> u64 {
    let count: u64 = 0
    for w in words {
        if w.len() >= 4 {
            count += 1
        }
    }
    count
}

/// 4文字以上の単語だけを集めた新しい Vec を返す。words の所有権は受け取る。
pub fn keep_long(move words: Vec<str>) -> Vec<str> {
    let out: Vec<str> = []
    for w in move words {
        if w.len() >= 4 {
            out.push(w)
        }
    }
    out
}

test "count_long borrows and keep_long consumes" {
    let words: Vec<str> = ["blood", "rust", "wasm", "go", "human"]
    assert count_long(words) == 4
    assert count_long(words) == 4
    let long = keep_long(move words)
    assert long.len() == 4
    assert long[0] == "blood"
    assert long[1] == "rust"
    assert long[2] == "wasm"
    assert long[3] == "human"
}
```

`count_long` を2回続けて呼べているのは、`words` を借りるだけだからです。`keep_long(move words)` のあとは `words` を使っていません。

### 考えてみよう — read パラメータのまま `keep_long` を書けるか

`keep_long(words: Vec<str>) -> Vec<str>` にすると、`words` は借りたものになります。`for w in words` の `w` も借りた view なので、`out.push(w)` で所有権を移せず、次のように拒否されます。

```text
[check] rejected convention_mismatch: takes argument 2 by `move`, but this argument is `view`; the callee keeps this argument: write `move` on it, or `.clone()` it (diagx4.keep_long) at main.blood:6:22 (expr 12)
  hint: pass `move <arg>` to transfer ownership, or `<arg>.clone()` to keep using it (if `<arg>` is a read parameter, change it to `move` or `.clone()` it)
```

直し方は2つです。

1. **`move words: Vec<str>` にする。** 所有権ごと受け取り、`for w in move words` で各単語を移します。呼び出し側は `keep_long(move words)` と書き、そのあと `words` を使えません。新しい `Vec` に単語をそのまま移す関数なので、こちらが自然です。
2. **read のまま `.clone()` する。** `out.push(w.clone())` にします。元の `words` は呼び出し後も使えますが、残す単語1つにつき文字列の複製が1回発生します。

「呼び出し側が元の単語をまだ必要か」で選ぶとよいでしょう。元の `words` を残したいなら、呼び出し側で `keep_long(move words.clone())` として元を残す、という選び方もできます。

## D.4 第4章 構造体・列挙型・パターンマッチ

### 演習 4-1 — `ReadingBook`

**ヒント** フィールドは `title: str`、`pages: u64`、`rating: Option<u64>`。`rating` はテストで `==` を使いたいので `@derive(Eq)` を付けます（`Option<u64>` と `str` は `Eq` を持っています）。

- `ReadingBook.new` は `title: title.clone()` でタイトルを所有し、`rating: .None` にします。
- `ReadingBook.rate` は `mut b: ReadingBook` で、`1 <= stars && stars <= 5` のときだけ `b.rating = .Some(stars)` にします。
- `ReadingBook.summary` は `match b.rating` で `.Some(stars)` と `.None` の2腕に分けます。
- `ReadingBook.is_long` は `b.pages >= 300`。
- `ReadingBook.thicker` は `move b: ReadingBook` にして `ReadingBook { pages: b.pages + extra, ..b }` を返します。

### 解答 `examples/solutions/ch04.blood`

```blood
namespace answers.ch04

/// 読書記録。rating は省略できるフィールド。
@derive(Eq)
pub struct ReadingBook {
    title: str,
    pages: u64,
    rating: Option<u64>,
}

/// 未評価の本を作る。
pub fn ReadingBook.new(title: str, pages: u64) -> ReadingBook {
    ReadingBook { title: title.clone(), pages, rating: .None }
}

/// 評価を付ける。1〜5 の範囲外は無視する。
pub fn ReadingBook.rate(mut b: ReadingBook, stars: u64) {
    if stars >= 1 && stars <= 5 {
        b.rating = .Some(stars)
    }
}

/// 本の紹介文を返す。rating の有無で文を変える。
pub fn ReadingBook.summary(b: ReadingBook) -> str {
    match b.rating {
        .Some(stars) => "「${b.title}」（${b.pages}ページ、評価 $stars）",
        .None => "「${b.title}」（${b.pages}ページ、未評価）",
    }
}

/// 長編かどうか。
pub fn ReadingBook.is_long(b: ReadingBook) -> bool {
    b.pages >= 300
}

/// ページ数を増やした新しい本を返す。構造体更新構文を使う。
pub fn ReadingBook.thicker(move b: ReadingBook, extra: u64) -> ReadingBook {
    ReadingBook { pages: b.pages + extra, ..b }
}

test "rating, summary and update syntax" {
    let b = ReadingBook.new("Blood を手で書く本", 320)
    assert b.rating is .None
    assert b.summary() == "「Blood を手で書く本」（320ページ、未評価）"
    assert b.is_long()
    b.rate(5)
    assert b.rating is .Some(5)
    assert b.summary() == "「Blood を手で書く本」（320ページ、評価 5）"
    b.rate(9)
    assert b.rating is .Some(5)
    let big = b.thicker(80)
    assert big.pages == 400
    assert big.title == "Blood を手で書く本"
    assert big.rating is .Some(5)
}
```

`b.rate(5)` の呼び出し側には `mut` を書きません。メソッド定義のレシーバにだけ `mut b: ReadingBook` が付きます。`b.rate(9)` のあとも評価が `5` のままなのは、範囲外を無視する仕様をテストで固定しているからです。

### 考えてみよう — `ReadingBook` に `@derive(Copy)` を付けられるか

今のままでは付けられません。`Copy` は「代入や引数渡しでビットごとコピーできる」という性質で、所有権を持つ `str` は `Copy` ではありません。`ReadingBook` は `title: str` を持っているので、`@derive(Copy)` を付けるとエラーになります。

付けるなら、`title` を `u64` の本の ID に置き換える、タイトルを持たない別の型にするなど、**全フィールドを `Copy` な型だけ**にする必要があります。ただしタイトルを ID にすると、表示するたびに別の場所から引く必要が出ます。「コピーで気軽に扱いたいか」「文字列を所有して自己完結させたいか」のトレードオフです。

## D.5 第5章 エラーとエフェクト

### 演習 5-1 — 銀行口座の引き出し

**ヒント** エラー型は `enum AccountError { Zero, Insufficient { balance: u64, amount: u64 } }` に `@derive(Copy, Eq)` を付けます。`withdraw` では `if amount == 0 { fail .Zero }`、`if amount > balance { fail .Insufficient { balance, amount } }` の順に確認し、最後に `balance - amount` を返します。

`describe_withdraw` は `try { let left = withdraw(balance, amount)?; "残高は $left 円" } catch { ... }` の形です。`AccountError.Zero` と `AccountError.Insufficient { balance, amount }` の2腕を書きます。`catch` の腕では、名前付きフィールドの値をそのまま変数として使えます。

### 演習 5-2 — `save_flag`

**ヒント** `open(path, std.sys.OpenHow.Truncate)?` でファイルを開き、すぐに `defer std.sys.Fs.close_quiet(move fd)` を登録します。そのあと `if flag { std.sys.Fs.write_all(fd, "on")? } else { std.sys.Fs.write_all(fd, "off")? }` と書きます。テストは `provide { std.sys.MemFs } { ... }` で囲み、`read_text("/flag.txt")?` で内容を確かめます。

### 解答 `examples/solutions/ch05.blood`

```blood
namespace answers.ch05

/// 引き出しの失敗。エラー型は enum にする。
@derive(Copy, Eq)
pub enum AccountError {
    Zero,
    Insufficient { balance: u64, amount: u64 },
}

/// 残高から amount を引き出す。失敗は fails に宣言する。
pub fn withdraw(balance: u64, amount: u64) -> u64 fails { AccountError } {
    if amount == 0 { fail .Zero }
    if amount > balance { fail .Insufficient { balance, amount } }
    balance - amount
}

/// 引き出しの結果を日本語で説明する。
pub fn describe_withdraw(balance: u64, amount: u64) -> str {
    try {
        let left = withdraw(balance, amount)?
        "残高は $left 円"
    } catch {
        AccountError.Zero => "金額が 0 です",
        AccountError.Insufficient { balance, amount } => "残高 $balance 円では $amount 円を引き出せません",
    }
}

/// フラグをファイルに保存する。defer で必ずハンドルを閉じる。
pub fn save_flag(path: str, flag: bool) -> () needs { std.sys.Fs } fails { std.sys.IoError } {
    let fd = std.sys.Fs.open(path, std.sys.OpenHow.Truncate)?
    defer std.sys.Fs.close_quiet(move fd)
    if flag {
        std.sys.Fs.write_all(fd, "on")?
    } else {
        std.sys.Fs.write_all(fd, "off")?
    }
}

test "withdraw fails with typed errors and ?? gives a default" {
    assert (withdraw(100, 30) ?? 0) == 70
    assert (withdraw(100, 0) ?? 0) == 0
    assert (withdraw(100, 150) ?? 0) == 0
    assert describe_withdraw(100, 30) == "残高は 70 円"
    assert describe_withdraw(100, 0) == "金額が 0 です"
    assert describe_withdraw(100, 150) == "残高 100 円では 150 円を引き出せません"
}

test "save_flag works under MemFs" {
    provide { std.sys.MemFs } {
        save_flag("/flag.txt", true)?
        assert std.sys.Fs.read_text("/flag.txt")? == "on"
        save_flag("/flag.txt", false)?
        assert std.sys.Fs.read_text("/flag.txt")? == "off"
    }
}
```

`withdraw(...) ?? 0` の括弧は、`==` より先に `??` を評価させるために必要です。`save_flag` は2回呼ばれていますが、`provide { std.sys.MemFs }` の中の同じファイルに上書きしています。`defer` は関数を抜けるときに `close_quiet` を実行するので、`open` したハンドルを閉じ忘れません。

## D.6 第6章 パッケージとモジュール

### 演習 6-1 — `long_titles`

**ヒント** 演習では第6章のパッケージに機能を追加しますが、解答は独立したパッケージ `answers06` として `examples/solutions/` に置いています。3つのファイルに分かれています。

- `book_model.blood`（`namespace answers06.model`）：`Book`、`Book.new`、`Book.is_longer_than`。
- `book_shelf.blood`（`namespace answers06.shelf`）：`Shelf`、`Shelf.new`、`Shelf.add`、`Shelf.long_titles`。
- `ch06.blood`：テスト。`answers06.shelf.Shelf.new()` としてフルパスで呼び出します。

`long_titles` では `for b in s.books` の中で `b.is_longer_than(min_pages)` を確かめ、`b.title.clone()` を `out` に積みます。`b` は借りているだけなので、タイトルを `out` に所有させるには `.clone()` が必要です。`answers06.model.Book` と `answers06.shelf.Shelf` は別ファイル・別 namespace なので、公開する定義とフィールドには `pub` を付け、本棚の `books` は `priv` にして外から直接触れないようにしています。

### 解答 `examples/solutions/book_model.blood`

```blood
namespace answers06.model

/// 本棚に入れる本。
pub struct Book {
    pub title: str,
    pub pages: u64,
}

/// 本を作る。
pub fn Book.new(title: str, pages: u64) -> Book {
    Book { title: title.clone(), pages }
}

/// 指定ページ数以上か。
pub fn Book.is_longer_than(b: Book, min_pages: u64) -> bool {
    b.pages >= min_pages
}
```

### 解答 `examples/solutions/book_shelf.blood`

```blood
namespace answers06.shelf

/// 本棚。第6章の演習用に複数ファイルで定義する。
pub struct Shelf {
    priv books: Vec<answers06.model.Book>,
}

pub fn Shelf.new() -> Shelf {
    Shelf { books: [] }
}

pub fn Shelf.add(mut s: Shelf, move book: answers06.model.Book) {
    s.books.push(book)
}

/// min_pages 以上のページ数の本のタイトルを集める。
pub fn Shelf.long_titles(s: Shelf, min_pages: u64) -> Vec<str> {
    let out: Vec<str> = []
    for b in s.books {
        if b.is_longer_than(min_pages) {
            out.push(b.title.clone())
        }
    }
    out
}
```

### 解答 `examples/solutions/ch06.blood`

```blood
namespace answers06

test "a shelf adds books across files and filters long titles" {
    let shelf = answers06.shelf.Shelf.new()
    shelf.add(answers06.model.Book.new("短い本", 90))
    shelf.add(answers06.model.Book.new("長い本", 420))
    shelf.add(answers06.model.Book.new("普通の本", 300))
    let long = shelf.long_titles(300)
    assert long.len() == 2
    assert long[0] == "長い本"
    assert long[1] == "普通の本"
    assert shelf.long_titles(500).len() == 0
}
```

`Book.new("長い本", 420)` が返す一時的な `Book` をそのまま `shelf.add` に渡しています。`add` の第2引数は `move book` なので、この呼び出しで本の所有権が本棚に移ります。`long_titles(300)` は300ページ以上なので「長い本」と「普通の本」の2冊が選ばれます。

### 考えてみよう — `move book` と `book` を複製する設計

`Shelf.add` を `book: Book`（read）のままにして、中で `book.clone()` して `s.books` に入れる設計も考えられます。

| 観点 | `move book`（解答） | read + 中で `.clone()` |
| --- | --- | --- |
| 呼び出し後の `book` | 使えない（所有権を渡した） | そのまま使える |
| 複製のコスト | 呼び出し側が `clone()` と書いたときだけ | 追加のたびに必ず複製が起きる |
| 意図の読みやすさ | 「本棚に所有させる」が型に出る | 呼び出し側からは所有権の移動が見えない |
| 元の本も残したいとき | 呼び出し側で `s.add(book.clone())` | 何も書かなくてよい |
| 直後に元の本を使わないとき | 複製なしで済む | 使わない複製が発生する |

所有するコレクションに「入れる」操作は、`move` で所有権を渡す方が Blood らしい設計です。複製のコストを払うかどうかを呼び出し側が選べるからです。一方、呼び出し側がほぼ必ず元の本も使い続けるライブラリなら、read + `.clone()` の方が書きやすくなります。長所と短所が逆なので、どちらが正解というより「どちらの使い方が多いか」で選びます。

## D.7 第7章 コレクション・クロージャ・ジェネリクス・トレイト

### 演習 7-1 — `largest`

**ヒント** シグネチャは `largest<T: std.Ord + std.Copy>(xs: Vec<T>) -> Option<T>` です。`let best: Option<T> = .None` を用意し、`for x in xs` で各要素を見ます。`match best` で、`.None` なら `best = .Some(x)`、`.Some(b)` なら `x > b` のときだけ `best = .Some(x)` にします。`x` は `Copy` なので、`Some(x)` でコピーを入れて、ループの続きでも `x` を使えます。

`str` は `Copy` ではないので `largest<str>` は境界を満たしません。この関数を `Vec<u64>` や `Vec<i64>` で呼べること、空の `Vec` で `.None` になることをテストします。

### 演習 7-2 — `Priced` トレイト

**ヒント** `pub trait Priced { fn price(x: Self) -> u64; }` を定義します。`Tea` と `Coffee` は小さい値だけのフィールドなので `@derive(Copy, Eq)` を付けます。`impl Priced for Tea` の中で `fn price(x: Tea) -> u64 { x.cups * 300 }`、`impl Priced for Coffee` の中で `fn price(x: Coffee) -> u64 { x.shots * 150 + 100 }` とします。

`total_prices<T: Priced>(items: Vec<T>) -> u64` では、`for item in items` の各 `item` に `Priced.price(item)` を適用して合計します。ジェネリックな文脈では `item.price()` ではなく `Priced.price(item)` のようにトレイト名を付けて呼びます。

### 解答 `examples/solutions/ch07.blood`

```blood
namespace answers.ch07

/// 最大の要素を返す。空なら .None。
pub fn largest<T: std.Ord + std.Copy>(xs: Vec<T>) -> Option<T> {
    let best: Option<T> = .None
    for x in xs {
        match best {
            .Some(b) => if x > b { best = .Some(x) },
            .None => best = .Some(x),
        }
    }
    best
}

/// 値段が付いている、という性質。
pub trait Priced {
    fn price(x: Self) -> u64;
}

@derive(Copy, Eq)
pub struct Tea {
    cups: u64,
}

impl Priced for Tea {
    fn price(x: Tea) -> u64 {
        x.cups * 300
    }
}

@derive(Copy, Eq)
pub struct Coffee {
    shots: u64,
}

impl Priced for Coffee {
    fn price(x: Coffee) -> u64 {
        x.shots * 150 + 100
    }
}

/// 値段の合計。Priced を実装した型なら何でも受け取る。
pub fn total_prices<T: Priced>(items: Vec<T>) -> u64 {
    let sum: u64 = 0
    for item in items {
        sum += Priced.price(item)
    }
    sum
}

test "largest works for any Ord type" {
    let nums: Vec<u64> = [4, 9, 2, 9, 1]
    assert largest<u64>(nums) is .Some(9)
    let empty: Vec<u64> = []
    assert largest<u64>(empty) is .None
    let signed: Vec<i64> = [-5, 2, -9]
    assert largest<i64>(signed) is .Some(2)
}

test "Priced sums different types through a trait bound" {
    let teas: Vec<Tea> = [Tea { cups: 2 }, Tea { cups: 1 }]
    assert total_prices(teas) == 900
    let coffees: Vec<Coffee> = [Coffee { shots: 1 }, Coffee { shots: 3 }]
    assert total_prices(coffees) == 800
    let none: Vec<Tea> = []
    assert total_prices(none) == 0
}
```

`largest<u64>(nums)` のように型引数を明示しています。空の `Vec` を渡すときは特に型の手がかりがないので、`largest<u64>(empty)` と書きます。`Priced.price(item)` は `item` が `Copy` なので、ループの各回で値をコピーして渡せます。

## D.8 第8章 テストと検証

### 演習 8-1 — `clamp100` の単調性

**ヒント** `clamp100(n)` は `if n > 100 { 100 } else { n }` です。プロパティテストは次の形にします。

```blood
verify.property(seed: 11u64, trials: 200u64) { mut t =>
    let a = t.draw<u64>()
    let b = t.draw<u64>()
    a > b || clamp100(a) <= clamp100(b)
}
```

生成された `a` と `b` の大小はランダムなので、`a > b` のときは「`a <= b` ならば」の前提が成り立たず、性質は真です。`a <= b` のときだけ `clamp100(a) <= clamp100(b)` を確かめます。`a <= b` なら `clamp100(a) <= clamp100(b)` は成り立ちます。

### 演習 8-2 — 上限つきカウンタのモデル

**ヒント** 状態 `CounterState { n: u64 }`、操作 `CounterAct { Inc }`、モデル `CounterModel { bug: bool }` を作ります。`init` で `CounterState { n: 0 }` を `out` に積み、`actions` で `s.n < 11` なら `CounterAct.Inc` を返します。

`step` は `m.bug` で分けます。`bug: false` なら `s.n < 10` のときだけ `n + 1` に進めます。`bug: true` なら `s.n < 11` のとき `n + 1` に進めてしまい、上限10を超える状態 `n = 11` が現れます。`check` は `s.n > 10` のとき `verify.FailureId.invariant("inc", verify.FailureKind.Custom("over_limit"))` を追加します。

### 解答 `examples/solutions/ch08.blood`

```blood
namespace answers.ch08

/// 0..=100 に収める。
pub fn clamp100(n: u64) -> u64 {
    if n > 100 { 100 } else { n }
}

test "property: clamp100 is monotonic" {
    verify.property(seed: 11u64, trials: 200u64) { mut t =>
        let a = t.draw<u64>()
        let b = t.draw<u64>()
        a > b || clamp100(a) <= clamp100(b)
    }
}

/// 上限つきカウンタの状態。
@derive(Copy, Eq, Hash)
struct CounterState {
    n: u64,
}

@derive(Copy, Eq, Hash)
enum CounterAct {
    Inc,
}

/// bug が true だと上限 10 を超えて 11 まで進めてしまうモデル。
@derive(Copy)
pub struct CounterModel {
    bug: bool,
}

impl verify.Model<CounterState, CounterAct> for CounterModel {
    fn init(_m: Self, mut out: Vec<CounterState>) {
        out.push(CounterState { n: 0 })
    }

    fn actions(_m: Self, s: CounterState, mut out: Vec<CounterAct>) {
        if s.n < 11 {
            out.push(CounterAct.Inc)
        }
    }

    fn step(m: Self, s: CounterState, _a: CounterAct) -> Option<CounterState> {
        if m.bug {
            if s.n < 11 {
                .Some(CounterState { n: s.n + 1 })
            } else {
                .None
            }
        } else {
            if s.n < 10 {
                .Some(CounterState { n: s.n + 1 })
            } else {
                .None
            }
        }
    }

    fn check(_m: Self, s: CounterState, mut broken: Vec<verify.FailureId>) {
        if s.n > 10 {
            broken.push(verify.FailureId.invariant("inc", verify.FailureKind.Custom("over_limit")))
        }
    }
}

test "model checker proves the bounded counter stays within 10" {
    let sp = verify.spec<CounterModel, CounterState, CounterAct>(CounterModel { bug: false })
    let explored = sp.try_explore(.{ name: "counter-sound", deadlock: false })
    assert explored.verdict is .Proved { .. }
    explored.verdict.assert_ok()
}

test "mutation gate catches the off-by-one counter" {
    let sp = verify.spec<CounterModel, CounterState, CounterAct>(CounterModel { bug: true })
    let bad = sp.try_explore(.{ name: "counter-bug", deadlock: false }).verdict
    verify.breaks(
        "off-by-one",
        bad,
        op: Option.Some("inc"),
        kind: Option.Some(verify.FailureKind.Custom("over_limit")),
    ).assert_caught()
}
```

`CounterState` と `CounterAct` は、`verify.Model` の状態・操作として使うために `Copy`、`Eq`、`Hash` を導出しています。`explored.verdict.assert_ok()` は `()` を返すので `assert` を付けず、文として呼びます。`verify.breaks(...).assert_caught()` は、`bug: true` のモデルが期待どおりの操作と失敗種別で `Violated` になることを確かめます。

## D.9 第9章 並行性

### 演習 9-1 — `par_sum`

**ヒント** 関数のシグネチャは `par_sum(xs: Vec<u64>) -> u64 needs { std.tasks.Tasks }` です。`std.tasks.par_map(xs.view_of()) { x => x * x }` で2乗の `Vec` を作り、`.fold(0) { acc, x => acc + x }` で合計します。テストは `provide { std.tasks.PoolTasks } { ... }` で囲み、`[1, 2, 3, 4, 5]` で `55`、空の `Vec` で `0` になることを確かめます。

### 演習 9-2 — `fork_squares`

**ヒント** `scope { ... }` の中で `for i in 1..=n` を回し、`let t = fork { i * i }` を作ったら、`total += std.tasks.Task.join_ok(move t)` で結果を足します。`total` は `scope` の外で `let total: u64 = 0` と宣言しておきます。`fork_squares(5)` は `1 + 4 + 9 + 16 + 25 = 55`、`fork_squares(0)` は `0` です。

`total += ...` の `move t` を忘れると、`std.tasks.Task` はリニアな値なので `join_ok` に渡せません。また `join_ok` はタスクを消費するので、同じ `t` を2回 join することもできません。

### 解答 `examples/solutions/ch09.blood`

```blood
namespace answers.ch09

/// 並行に 2 乗してから合計する。
pub fn par_sum(xs: Vec<u64>) -> u64 needs { std.tasks.Tasks } {
    let squared = std.tasks.par_map(xs.view_of()) { x => x * x }
    squared.fold(0) { acc, x => acc + x }
}

/// n 個のタスクを fork し、それぞれ i * i を計算して合計する。
pub fn fork_squares(n: u64) -> u64 needs { std.tasks.Tasks } {
    let total: u64 = 0
    scope {
        for i in 1..=n {
            let t = fork { i * i }
            total += std.tasks.Task.join_ok(move t)
        }
    }
    total
}

test "par_sum squares in parallel and adds in order" {
    provide { std.tasks.PoolTasks } {
        let xs: Vec<u64> = [1, 2, 3, 4, 5]
        assert par_sum(xs) == 55
        let empty: Vec<u64> = []
        assert par_sum(empty) == 0
    }
}

test "fork_squares joins every child" {
    provide { std.tasks.PoolTasks } {
        assert fork_squares(5) == 55
        assert fork_squares(0) == 0
    }
}
```

`PoolTasks` は実スレッドを使う層です。`provide { std.tasks.Tasks.Deterministic }` に差し替えれば、順序を決定的にしてテストすることもできます。`par_map` は入力を並列に変換しますが、出力の順序は入力の順序を保ちます。

## D.10 第10章 読書メモ CLI — `search` コマンド

### 演習 10-1 — 追加するもの

**ヒント** 変更するのは `model.blood`、`main.blood`、`main_tests.blood` の3つです。`store.blood` は変えません。完全なパッケージは `examples/solutions_ch10/` にあります（パッケージ名は `reading_log_plus`、`entry` は `reading_log.main`）。

#### 1. `model.blood` — `Log.search_lines`

`for e in l.entries` で各記録を見て、`e.title.contains(word)` が真なら、`render` と同じ形式の行を作ります。完了済みなら `[x]`、未完了なら `[ ]` です。

```blood
/// word をタイトルに含む記録の行を集める。第10章の演習で追加。
pub fn Log.search_lines(l: Log, word: str) -> Vec<str> {
    let out: Vec<str> = []
    for e in l.entries {
        if e.title.contains(word) {
            let mark = if e.done { "x" } else { " " }
            out.push("[$mark] #${e.id} ${e.title}")
        }
    }
    out
}
```

#### 2. `main.blood` — `Command.Search` と `execute` の腕

`Command` に `Search` バリアントを足します。

```blood
@cli.Command(help: "タイトルを検索する")
Search {
    @cli.Command(positional: true, help: "タイトルに含まれる語")
    word: str,
},
```

`execute` の `match cmd` に `.Search { word }` の腕を足します。`search_lines` の結果が空なら「見つかりません」、あれば各行を改行でつないで返します。

```blood
.Search { word } => {
    let lines = log.search_lines(word)
    if lines.len() == 0 {
        "見つかりません: $word"
    } else {
        let out: str = ""
        for line in lines {
            out.push(line)
            out.push("\n")
        }
        out
    }
},
```

#### 3. `main_tests.blood` — パーサと `MemFs` のテスト

パーサのテストに、`search` が `.Search { word }` に解釈されることを足します。

```blood
let search = cli.parse<reading_log.Command>(["search", "Blood"])?
match search {
    .Search { word } => assert word == "Blood",
    _ => assert false,
}
```

`MemFs` の永続化テストには、検索が完了状態とタイトルで正しく絞り込むことを足します（`final` のあと、削除後の状態で検索しています）。

```blood
let hits = reading_log.execute(.Search { word: "一冊" }, path)?
assert hits.contains("[x] #1 最初の一冊")
assert !hits.contains("次の一冊")
let none = reading_log.execute(.Search { word: "Blood" }, path)?
assert none.contains("見つかりません")
let done_only = reading_log.execute(.Search { word: "最初" }, path)?
assert done_only.contains("[x] #1 最初の一冊")
```

### 確認する

```sh
cd examples/solutions_ch10
blood test
blood build -o /tmp/reading-log-plus
```

テストは4つ成功します（`picked=4 passed=4`）。ビルドした実行ファイルでも `search` を試せます。

```sh
mkdir -p /tmp/search-demo && cd /tmp/search-demo
/tmp/reading-log-plus add "Blood を手で書く本"
/tmp/reading-log-plus add "TRPL を読む"
/tmp/reading-log-plus done 1
/tmp/reading-log-plus search Blood
# [x] #1 Blood を手で書く本
/tmp/reading-log-plus search 見つからない語
# 見つかりません: 見つからない語
```

#### 発展 — 余力があれば

- `done` で「すでに完了している」と「見つからない」を分ける：`Log.mark_done` は今どちらも `false` を返します。`find_index` を呼んで見つかるかどうか、`done` が既に真かどうかを分けて調べ、`execute` でメッセージを出し分けます。
- 行の生成を `render` と `search_lines` で共通のヘルパーにする：`Entry` の行を作る関数を `model.blood` に置き、両方から呼びます。
- 保存先を `--file <PATH>` オプションで変える：`@cli.Command` のオプション引数を使い、`main` で受け取ったパスを `execute` に渡します。

## D.11 第11章 寄り道 — `compact` スイッチを足す

### 演習 11-1 — 自分のビューを作る

**ヒント** `tools/ui-preview/switches.blood` をコピーし、次の4か所を変えます。

1. `Msg` に `Compact` を足す。
2. `Model` に `compact: bool = false` を足す。
3. `draw` で `compact` に応じてラベルと余白を変え、`ui.kit.switch` とキー割り当てを足す。
4. `on` の `match` に `Msg.Compact => s.compact = !s.compact` を足す。

### 解答例 `compact.blood`

```blood
/// compact スイッチを足した UI プレビュー。switches.blood の派生例。
namespace preview

@derive(Copy)
enum Msg { Cleanup, Aliases, Reverse, Availability, Compact }

struct Model {
    cleanup: bool = true
    aliases: bool = false
    reversed: bool = false
    disabled: bool = false
    compact: bool = false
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

/// compact に応じて余白とラベルを変えながら描く。
pub fn draw(s: Model, mut v: ui.View<Msg>) {
    v.key(.Char { ch: 'r' }, ui.Mods {}, Msg.Reverse)
    v.key(.Char { ch: 'd' }, ui.Mods {}, Msg.Availability)
    v.key(.Char { ch: 'c' }, ui.Mods {}, Msg.Compact)
    let pad_y: f32 = if s.compact { 2.0 } else { 4.0 }
    let st = v.style(ui.Style { pad: ui.Insets.xy(0.0, pad_y), snap_children: true })
    let cleanup_label: str = if s.compact { "Cleanup (compact)" } else { "Clean up speech" }
    v.col("general", ui.Box { style: st }, |mut v| {
        if s.reversed { aliases(s, mut v) }
        ui.kit.switch(mut v, "cleanup", cleanup_label, s.cleanup, Msg.Cleanup, .Dark)
        if !s.reversed { aliases(s, mut v) }
        ui.kit.switch(mut v, "reorder", "Reverse rows", s.reversed, Msg.Reverse, .Dark)
        ui.kit.switch(mut v, "compact", "Compact spacing", s.compact, Msg.Compact, .Dark)
    })
}

/// メッセージに応じて状態を切り替える。
pub fn on(mut s: Model, move change: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> {
    match change {
        Msg.Cleanup => s.cleanup = !s.cleanup
        Msg.Aliases => s.aliases = !s.aliases
        Msg.Reverse => s.reversed = !s.reversed
        Msg.Availability => s.disabled = !s.disabled
        Msg.Compact => s.compact = !s.compact
    }
    cmds
}
```

ビルドと配信は、既定の `switches.blood` と同じです。ビューごとに高さを変えたいときは `PREVIEW_HEIGHT` を指定します。

```sh
# Blood リポジトリのルートで
PREVIEW_HEIGHT=260 BLOOD=/absolute/path/to/blood \
  tools/ui-preview/build.sh /absolute/path/to/compact.blood target/compact
python3 -m http.server 8766 --bind 127.0.0.1 --directory target/compact
# 通常の Chrome で http://127.0.0.1:8766/ を開く
```

`compact` をオンにすると、`general` の上下の余白が `4.0` から `2.0` に減り、最初のスイッチのラベルが `"Clean up speech"` から `"Cleanup (compact)"` に変わります。`C` キーでも切り替えられます。

### 考えてみよう — 兄弟のキーが重複したら

キーは「その兄弟の中で一意で、フレームをまたいで安定していること」が約束です。`"aliases"` と `"cleanup"` に同じキーを付けると、その約束が破れ、UI の更新処理が2つを別々の部品として識別できなくなります。フォーカスやアニメーション、イベントの行き先が別のスイッチに移ったり、片方の状態がもう片方に引き継がれたりする危険があります。コンパイルエラーになるとは限らないので、自分で守るべきルールです。

インデックス（何番目か）ではなくキーを使うのは、**並び替えや挿入があっても同じものを同じものとして扱える**からです。第4章の構造体がフィールドを名前で区別し、宣言順を変えても壊れないのと同じで、第10章の読書メモが配列の位置ではなく `id` で記録を指すのと同じ考え方です。`switches.blood` の `R` キーは行の順番を入れ替えますが、キーが付いていれば、入れ替わった後もそれぞれのスイッチの状態やフォーカスが正しく追従します。キーは「名前付きの安定した住所」なのです。

### 発展 — `Cmds` で時間やフォーカスを扱う

`on` の `cmds` は空のまま返していますが、`pkg/ui` の `Cmds` には次のようなコマンドが用意されています。

- `cmds.after(delay: std.time.Duration, move msg: Msg)`：一定時間後にメッセージを送る。たとえば「3秒だけ強調表示してから元に戻す」一時的な状態に使えます。
- `cmds.send(move msg: Msg)`：次のフレームで即座にメッセージを送る。
- `cmds.focus(key: ui.Id)`：指定したキーの要素にキーボードフォーカスを移す。`ui.Id.none()` で解除。
- `cmds.animate(key, prop, to, token)`：指定した要素のプロパティをアニメーションさせる。
- `cmds.quit()` / `cmds.fullscreen()`：アプリの終了要求や全画面の切り替えをホストに伝える。

画面の状態は `Model` に、時間が経って起きることやホストへの依頼は `Cmds` に、と役割を分けて書けるのが `Cmd` パターンの面白いところです。興味があれば `pkg/ui` の README と `app.blood` を読んで、自分のビューに `after` を足してみてください。

---

これで全章の演習解答はおしまいです。解答と違う書き方でテストが通ったなら、それもあなたの解答です。自分の勉強会のメンバーと見比べてみてください。
