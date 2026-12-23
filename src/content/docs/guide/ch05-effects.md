---
title: "第5章 エラーとエフェクト"
description: "fails と ?、??、try / catch、requires / ensures、defer / errdefer、needs / provide を学ぶ。"
---

> **この章の学習目標**
>
> - `fails { E }` で関数が起こしうる失敗を宣言し、`fail` で失敗させ、`?` で伝播させられるようになる
> - `try { ... } catch { ... }` で失敗を捕まえ、パターンごとに処理できるようになる
> - `??` の既定値と、`Result` の `.unwrap_or` との違いを理解する
> - `requires` / `ensures` の契約、`defer` / `errdefer` の後始末を使えるようになる
> - `needs { S }` と `provide { L } { ... }` で、必要な環境を宣言し、テストで差し替えられるようになる

この章のコードは `examples/ch05_effects/` にあります（7テスト成功）。Blood の一番の特徴である「失敗」と「環境」を型に書く仕組みを、在庫引き当ての例を通して学びます。

## 5.1 `fails` — 失敗を署名に書く

これまで、失敗するかもしれない処理は `Result<T, E>` で返す方法を見ました。Blood はもう1つ、**関数の署名に失敗を宣言する**方法を持っています。

```blood
/// 在庫が足りないときのエラー。エラー型は struct か enum にする。
pub struct OutOfStock {
    sku: str,
    want: u64,
    have: u64,
}

/// 注文そのものが不正なときのエラー。
@derive(Copy, Eq)
pub enum BadOrder {
    Empty,
    TooMany { n: u64 },
}

pub const MAX_ORDER: u64 = 5

/// 在庫から注文数を引く。失敗は fails に宣言する。
pub fn reserve(stock: u64, want: u64) -> u64 fails { OutOfStock, BadOrder } {
    if want == 0 { fail .Empty }
    if want > MAX_ORDER { fail .TooMany { n: want } }
    if want > stock {
        fail OutOfStock { sku: "blood-0.0.19", want, have: stock }
    }
    stock - want
}
```

`fn reserve(...) -> u64 fails { OutOfStock, BadOrder }` は、「成功すれば `u64` を返すが、`OutOfStock` か `BadOrder` で失敗することがある」という意味です。戻り値型のあとに `fails { ... }` を書くのがポイントです。

失敗させるには `fail` を使います。

- `fail .Empty`：`fails` に列挙されているエラーの中から、`.Empty` というバリアントを持つ型（`BadOrder`）をコンパイラが推論してくれます。
- `fail .TooMany { n: want }`：同じく `BadOrder.TooMany { n: want }` の省略形です。
- `fail OutOfStock { sku: "blood-0.0.19", want, have: stock }`：構造体エラーを直接作って失敗させます。

`fails` に書けるエラー型は、`struct` か `enum` です。`str` や `u64` そのものはエラー型にできません（第4章で見たとおりです）。また、`fails` に書かれていない型で `fail` するとコンパイラに止められます。

## 5.2 `?` で失敗を伝播する

`reserve` を呼ぶ側は、失敗をどうにかしないと先に進めません。失敗をそのまま上に流したいときは `?` を付けます。

```blood
/// 注文の結果を日本語にする。try / catch ですべての失敗を扱う。
pub fn describe_order(stock: u64, want: u64) -> str {
    try {
        let left = reserve(stock, want)?
        "確保できた。残り $left 個"
    } catch {
        BadOrder.Empty => "数量が 0 です",
        BadOrder.TooMany { n } => "一度に $n 個は多すぎます",
        OutOfStock { want, have, .. } => "在庫不足: $want 個欲しいが $have 個しかない",
    }
}
```

`try { ... }` の中では、`reserve(...)?` が失敗すると、その場で `try` の外へ失敗が飛びます。成功した場合は `left` に値が入り、次の行に進みます。`catch { ... }` には失敗のパターンと、そのときに返す値を書きます。

- `BadOrder.Empty => ...`：`BadOrder` の `Empty` バリアントにマッチ。
- `BadOrder.TooMany { n } => ...`：フィールド `n` を取り出す。
- `OutOfStock { want, have, .. } => ...`：`want` と `have` を取り出し、残りのフィールド（`sku`）は無視する。

`catch` の腕は、`try` ブロックの中で起こりうる失敗を**すべて**扱うか、`_ => ?` のように「残りはそのまま上位へ流す」必要があります。`describe_order` は `reserve` の失敗を全部扱っているので、自分自身は `fails` を宣言していません。

> **メモ** `test "..." { ... }` ブロックの中では、`?` を付けた呼び出しが失敗するとそのテストが失敗します。テストに `fails` の宣言は要りません。テスト内で `?` を気軽に使えるのは便利です。

## 5.3 `??` — 失敗したら既定値

「失敗したらこの値でいい」というときは `??` が使えます。

```blood
assert (reserve(10, 3) ?? 0) == 7
assert (reserve(2, 4) ?? 0) == 0
```

`reserve(10, 3)` は成功して `7` を返すので `7`、`reserve(2, 4)` は `OutOfStock` で失敗するので既定値の `0` になります。`??` は `Option` にも使えます。

```blood
/// Option に既定値を与える ?? の例。
pub fn stock_or_zero(stock: Option<u64>) -> u64 {
    stock ?? 0
}
```

`stock_or_zero(.Some(9))` は `9`、`stock_or_zero(.None)` は `0` です。`??` は右結合なので、`a ?? b ?? c` は `a ?? (b ?? c)` として扱われます。

ただし、**`Result<T, E>` の値には `??` を使えません**。第4章で見たとおり、`Result` には `.unwrap_or(...)` を使います。

```blood
let p = parse_priority("high").unwrap_or(Priority.Low)   // Result のとき
let n = stock ?? 0                                       // Option のとき
let left = reserve(10, 3) ?? 0                           // fails 付き呼び出しのとき
```

この3つは似ているようでいて別物です。整理すると次のようになります。

| 対象 | 失敗・不在を既定値にする方法 |
| --- | --- |
| `Option<T>` の値 | `value ?? 既定値` |
| `fails` 付きの関数呼び出し | `call(...) ?? 既定値` |
| `Result<T, E>` の値 | `result.unwrap_or(既定値)` |

## 5.4 `requires` / `ensures` — 契約を添える

関数の署名には、事前条件と事後条件を書くこともできます。

```blood
/// 0 以上 100 以下でなければ呼び出し側のバグ。戻り値は常に 100 以下。
pub fn percent(n: u64) -> u64 requires n <= 100 ensures { r => r <= 100 } {
    n
}
```

- `requires 条件`：**呼び出し側**が満たすべき事前条件です。関数に入るときにチェックされ、破られていれば `RequiresViolation` で止まります（呼び出し側の責任）。
- `ensures { r => 条件 }`：**関数側**が返すときに満たすべき事後条件です。`r` が戻り値を表します。通常の終わり方でチェックされ、破られていれば `EnsuresViolation` で止まります（関数側の責任）。`fail` で抜けるときはスキップされます。

これらの契約は実行時のチェックとして働くほか、境界の証明や最適化の材料としても使われます。ただし Blood 全体が静的に証明されるわけではありません。まずは「署名に書ける実行時チェック付きの約束」と理解しておくとよいでしょう。

この章のテストでは、契約を満たす入力だけを渡しています。

```blood
test "contracts hold for valid inputs" {
    assert percent(0) == 0
    assert percent(100) == 100
}
```

## 5.5 `defer` / `errdefer` — 後始末を保証する

ファイルを開いたら、正常終了でも失敗でも閉じたい。そんなときに使うのが `defer` です。

```blood
/// ファイルを開いて書き、どの終わり方でも defer で閉じる。
pub fn save_note(path: str, line: str) -> () needs { std.sys.Fs } fails { std.sys.IoError } {
    let fd = std.sys.Fs.open(path, std.sys.OpenHow.Truncate)?
    defer std.sys.Fs.close_quiet(move fd)
    std.sys.Fs.write_all(fd, line)?
}
```

`defer 式` は、そのスコープを抜けるときに必ず実行されます。ここでは `close_quiet(move fd)` を登録しています。`write_all` が `?` で失敗して抜けるときも、`defer` は実行されます。

`errdefer` は**失敗したときだけ**実行されます。順序をテストで確かめてみましょう。

```blood
/// defer は成功でも失敗でも逆順に、errdefer は失敗時だけ走る。
pub fn deferred_log(mut log: Vec<u64>, should_fail: bool) fails { std.NotFound } {
    defer log.push(1)
    defer log.push(2)
    errdefer log.push(3)
    if should_fail { fail std.NotFound {} }
}
```

- 成功時（`should_fail == false`）：登録した `defer` が逆順に実行され、`log` は `[2, 1]` になります。`errdefer` は実行されません。
- 失敗時（`should_fail == true`）：`errdefer` が `3` を追加し、そのあと `defer` が逆順に `2`、`1` を追加して、`log` は `[3, 2, 1]` になります。

```blood
let ok: Vec<u64> = []
deferred_log(mut ok, false)?
let ok_want: Vec<u64> = [2, 1]
assert ok == ok_want
```

`defer` は通常の終わり方のほか、`return`、`?`、`fail`、`break`、`continue` で抜けるときにも実行されます。ただし、実行時トラップ（契約違反など）で止まるときはスキップされます。

> **メモ** `defer` に書く式は `close_quiet` のように失敗しないものにするか、失敗を自分で処理しましょう。`defer` の中で `?` を使うと、通常終了時には伝播できますが、すでに別の失敗で抜けようとしているときは元の失敗が優先されます。

## 5.6 `needs` と `provide` — 環境を型に書く

Blood のもう1つの柱が、**必要な環境サービスを `needs` に書く**ことです。

```blood
/// 現在時刻をサービスから受け取る関数。テストでは Clock.Fixed を差し込める。
pub fn deadline_remaining(deadline: u64) -> str needs { std.sys.Clock } {
    let now = std.sys.Clock.now()
    if now > deadline {
        "期限切れ"
    } else {
        "あと ${deadline - now} 秒"
    }
}
```

`deadline_remaining` は「`std.sys.Clock` サービスが使える環境でなければ呼べない」関数です。`std.sys.Clock.now()` を呼ぶと、コンパイラはこの関数が `std.sys.Clock` を必要だと認識し、`needs` に書かれていなければ止めます。

実際に動かすときは、ルート（`main` や `test`）で `provide` を使ってサービスを供給します。

```blood
test "a helper can demand Clock and a test can provide it" {
    provide { std.sys.Clock.Fixed } {
        assert deadline_remaining(100) == "あと 100 秒"
    }
}
```

`provide { std.sys.Clock.Fixed } { ... }` は、`std.sys.Clock` の代わりに `Clock.Fixed` というテスト用の層を使う宣言です。`Clock.Fixed` は固定時刻を返す時計で、このテストでは `now()` が `0` になるため、`deadline_remaining(100)` は `"あと 100 秒"` を返します。

ファイルシステムも同じです。`save_note` は `needs { std.sys.Fs }` を宣言しているので、テストではメモリ上のファイルシステム `std.sys.MemFs` を差し込みます。

```blood
test "writing a file under in-memory Fs" {
    provide { std.sys.MemFs } {
        save_note("/note.txt", "血は赤い")?
        assert std.sys.Fs.read_text("/note.txt")? == "血は赤い"
        save_note("/note.txt", "書き直した")?
        assert std.sys.Fs.read_text("/note.txt")? == "書き直した"
    }
}
```

`provide` ブロックはテストごとに新しい状態を用意します。`MemFs` の中に作った `/note.txt` は、その `provide` ブロックの中だけで有効です。モックライブラリも、グローバルなセットアップも要りません。

> **メモ** 実環境では `std.sys.SystemFs` や `std.sys.Clock.Live` などの既定の層が使われます。`main` が使えるサービスは `std.sys.Host` にまとまっており、第10章の `main` は `needs { std.sys.Host }` と書いて、ホストの既定の層を使います。一部をテスト用の層に差し替えたいときは、ルートで `provide { ... }` を使います。`needs` を書き忘れると `service_wiring` エラーになります（付録 B 参照）。

## 5.7 テストを走らせる

第5章のテストは7本です。

```text
ok listed=0 picked=7 executed=7 passed=7 failed=0 skipped=0 refused=0
```

`reserve` の成功・失敗、`describe_order`、`??`、契約、`MemFs`、`defer` / `errdefer`、`Clock.Fixed` をそれぞれ確かめています。

## 5.8 わざと失敗してみる

### (1) `?` も `??` も付けずに失敗しうる呼び出しをする

テストの中で `assert reserve(10, 3) == 7` と書いてみます。

```text
[check] rejected unhandled_failure: `ch05.reserve` raises `ch05.OutOfStock`, `ch05.BadOrder`, which are not handled here — write `try ...`, or handle them with `catch` (ch05.reserve succeeds or fails with a typed error) at main.blood:77:12 (expr 3)
  hint: propagate it with `expr?` (adding `fails { ch05.OutOfStock, ch05.BadOrder }` to the signature), or handle it here: `try { expr? } catch { ch05.OutOfStock { .. } => fallback }` (or `expr ?? fallback` for a default). Inside a `test "..." { ... }` block no `fails` row is needed: a `?` there fails the test with that error
```

`reserve` は失敗しうるのに、失敗を無視して `7` と比較しようとしています。直し方は `reserve(10, 3)?`（テストなら失敗がそのままテスト失敗になる）、`reserve(10, 3) ?? 0`、`try { ... } catch { ... }` のいずれかです。

### (2) `fails` に書かずに `fail` する

```blood
pub fn parse(s: str) -> u64 {
    if s == "one" { 1 } else { fail std.NotFound {} }
}
```

```text
[check] rejected unhandled_failure: `std.NotFound` is not handled here — add `std.NotFound` to this function's `fails { ... }` clause (`fails { std.NotFound }` where it has none), or handle it with `try { ... } catch { std.NotFound { .. } => ... }` (demo.parse) at main.blood:3:32 (expr 5)
```

`fails { std.NotFound }` を付け忘れています。

### (3) `needs` を書かずにサービスを使う

```blood
pub fn helper() -> u64 {
    std.sys.Clock.now()
}
```

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (demo.helper) at main.blood:3:5 (expr 0)
  hint: add `needs { std.sys.Clock }` after the return type (`fn f(...) -> R needs { std.sys.Clock }`), or wire it at a root (`main` / `test`) with `provide { std.sys.Clock } { ... }` (or `provide { std.sys.Clock = MyLayer } { ... }`)
```

`helper` に `needs { std.sys.Clock }` を付けます。テストから呼ぶなら、そのテストに `provide { std.sys.Clock.Fixed }` も必要です。

## 5.9 手を動かそう

**演習 5-1** 銀行口座の引き出しをモデル化してください。

- エラー型 `AccountError` を `enum` で定義する。バリアントは `Zero` と `Insufficient { balance: u64, amount: u64 }`。`@derive(Copy, Eq)` を付ける。
- `pub fn withdraw(balance: u64, amount: u64) -> u64 fails { AccountError }` を書く。`amount == 0` なら `.Zero`、`amount > balance` なら `.Insufficient { balance, amount }` で失敗、そうでなければ `balance - amount` を返す。
- `pub fn describe_withdraw(balance: u64, amount: u64) -> str` を `try` / `catch` で書き、成功なら `"残高は 70 円"`、`Zero` なら `"金額が 0 です"`、`Insufficient` なら `"残高 100 円では 150 円を引き出せません"` の形で返す。
- `withdraw(100, 30) ?? 0 == 70`、`withdraw(100, 0) ?? 0 == 0` などをテストする。

**演習 5-2** `pub fn save_flag(path: str, flag: bool) -> () needs { std.sys.Fs } fails { std.sys.IoError }` を書いてください。`std.sys.Fs.open(path, std.sys.OpenHow.Truncate)?` で開き、`defer std.sys.Fs.close_quiet(move fd)` で閉じ、`flag` が `true` なら `"on"`、`false` なら `"off"` を書き込みます。`provide { std.sys.MemFs }` のテストで、`true` のあと `false` に上書きされるところまで確かめましょう。

解答は付録 D にあります。

## 5.10 まとめ

| 書き方 | 意味 |
| --- | --- |
| `fn f(...) -> T fails { E }` | `E` で失敗しうる関数 |
| `fail E { ... }` / `fail .Variant` | 失敗させる |
| `expr?` | 失敗を上位へ伝播する。テスト内ではテスト失敗になる |
| `try { ... ? ... } catch { パターン => 値 }` | 失敗を捕まえて値を返す。腕は網羅するか `_ => ?` |
| `expr ?? 既定値` | `Option` の `.None` や `fails` 付き呼び出しの失敗を既定値に変える。`Result` には使えない |
| `requires 条件` / `ensures { r => 条件 }` | 入口・出口の契約。破ると実行時トラップ |
| `defer 式` / `errdefer 式` | スコープ終了時・失敗時に実行する後始末 |
| `needs { S }` | 必要な環境サービスを宣言する |
| `provide { L } { ... }` | ルートでサービス層を差し込む。テストでは `MemFs` や `Clock.Fixed` など |

- エラー型は `struct` か `enum`。`str` などは使えない。
- 失敗しうる呼び出しを放置すると `unhandled_failure`。`?`、`??`、`try` / `catch` で扱う。
- `needs` の書き忘れは `service_wiring`。テストでは `provide` で必要な層を差し込む。
- `provide` ブロックごとに状態はまっさら。モックフレームワークなしで現実を差し替えられる。

次の章では、ファイルを分けてパッケージを組み立てる方法を学びます。`pub` と `priv`、`namespace`、そして `shelf.blood` で見た `move book` の理由が繋がります。
