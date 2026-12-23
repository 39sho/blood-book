---
title: "第2章 値・型・関数"
description: "let は書き換えられる。式指向の if、状態つき loop、while、for、Vec、Option を学ぶ。"
---

> **この章の学習目標**
>
> - `let` で値を作り、型注釈を必要な場所に書けるようになる
> - `if` が値を返す「式指向」の書き方に慣れる
> - 状態つき `loop`、`while`、`for ... in ...` を使い分けられる
> - `Vec<T>` と `Option<T>` の基本操作を知る
> - 文字列を少しずつ組み立てられるようになる

この章のコードは `examples/ch02_basics/` にあります（6テスト成功）。FizzBuzz、フィボナッチもどきの状態ループ、偶数探しを通して、Blood の制御構文を一気に見ていきます。

## 2.1 `let` は不変ではない

まず、Blood で値を作るときの基本です。

```blood
let total: u64 = 0
let name: str = "Blood"
let ok: bool = true
```

`let` で宣言した変数は、**あとから書き換えられます**。

```blood
let i = n
while i > 0 {
    out.push(i)
    i -= 1
}
```

Rust を知っている人は `let mut i` と書きたくなるかもしれません。Blood では `let` だけで十分です。逆に `let mut` と書くと、次のように怒られます（実際の診断）。

```text
[load] rejected old_syntax: `let mut` was removed; write `let` instead (locals are mutable until borrowed) (main.blood) at main.blood:3:9
```

「`let mut` は削除されました。`let` と書いてください（ローカルは借用されるまで可変です）」——将来の借用については第3章で学びます。今は「`let` は普通に書き換えられる」と覚えましょう。

型注釈は、推論できないときや、意図を明示したいときにつけます。

```blood
let out: Vec<u64> = []
```

空の `Vec` は中身の型を推論できないので、注釈が必要です。たとえば注釈なしで `let xs = []` と書いて `xs.len()` を呼ぶと、エラーは `xs.len()` の場所で報告されます（`dot_call` のヒント：「レシーバの型に `len` がない。型を確認して」）。空のコレクションには型を書く、と覚えておくと親切です。

## 2.2 `if` は値を返す

Blood の `if` は文ではなく式です。つまり、値を返します。

```blood
/// FizzBuzz の1行分を返す。
pub fn fizzbuzz(n: u64) -> str {
    if n % 15 == 0 {
        "FizzBuzz"
    } else if n % 3 == 0 {
        "Fizz"
    } else if n % 5 == 0 {
        "Buzz"
    } else {
        "$n"
    }
}
```

`if` の各分岐の最後の式が、そのまま全体の値になります。`"$n"` は `n` を文字列に埋め込んでいます。`u64` を `str` にするには、このように文字列補間を使うのが簡単です。

`if` を値として使うときは、すべての分岐が同じ型を返す必要があります。上の例ではどの分岐も `str` を返しています。`else` のない `if` は `()` 型の値として扱われます。

> **メモ** 関数の最後の式が戻り値になるのと同じ原理です。Blood では「ブロックの最後の式が値」という考え方が一貫しています。

## 2.3 `loop` に状態を持たせる

Blood の変わった構文に、**状態つき `loop`** があります。

```blood
/// 1 から n までの和を、状態つき loop で計算する。
pub fn sum_to(n: u64) -> u64 {
    loop (i: u64 = 1, acc: u64 = 0) {
        if i > n { break acc }
        continue(i + 1, acc + i)
    }
}
```

`loop (変数: 型 = 初期値, ...) { ... }` と書くと、ループ専用の状態変数を宣言できます。

- `break 式`：ループを抜け、`式` を `loop` 全体の値として返す。ここでは `acc` を返しています。
- `continue(式1, 式2, ...)`：次の周回へ進み、状態変数に新しい値を代入する。ここでは `i` を `i + 1` に、`acc` を `acc + i` に更新しています。

`sum_to(10)` を追うと、`i=1, acc=0` → `i=2, acc=1` → … → `i=11, acc=55` となり、`i > 10` で `break acc`、結果は `55` です。`sum_to(0)` では最初から `i > n` なので `0` が返ります。

状態つき `loop` は、再帰より読みやすく、`while` より「状態が何か」を明示できるのが利点です。フィボナッチ数列のように複数の状態を持つ計算にも使えます（章末演習）。

## 2.4 `while` と `for`

普通の `while` も使えます。

```blood
/// while で n から 1 まで数え下げる。
pub fn countdown(n: u64) -> Vec<u64> {
    let out: Vec<u64> = []
    let i = n
    while i > 0 {
        out.push(i)
        i -= 1
    }
    out
}
```

`for` は範囲を回るのに便利です。`1..=n` は両端を含む範囲、`0..n` は `0` 以上 `n` 未満です。

```blood
/// 1..=n を FizzBuzz して、改行区切りの1つの文字列にする。
pub fn fizzbuzz_lines(n: u64) -> str {
    let out: str = ""
    for i in 1..=n {
        out.push(fizzbuzz(i))
        out.push("\n")
    }
    out
}
```

`str` の変数 `out` に `out.push(...)` で文字列を追記していけます。Blood の `str` は所有権を持つ文字列型で、伸縮できます。`Vec` への追加も同じく `out.push(x)` です。

`for` で `Vec` を回ることもできます。

```blood
for x in xs {
    ...
}
```

この書き方の `xs` は**借りるだけ**なので、ループのあとも `xs` をそのまま使えます。

```blood
/// 偶数の合計を求める。xs は借りるだけなので呼び出し後も使える。
pub fn sum_even(xs: Vec<u64>) -> u64 {
    let total: u64 = 0
    for x in xs {
        if x % 2 == 0 {
            total += x
        }
    }
    total
}
```

## 2.5 `Option<T>` と早期 `return`

Blood には `null` がありません。値があるかもしれないし、ないかもしれない、というときは `Option<T>` を使います。値は `.Some(値)`、不在は `.None` です。列挙型のバリアントを書くときの `.` は、文脈から型が分かる場合の省略記法です（第4章で詳しく学びます）。

```blood
/// 最初の偶数を返す。見つからなければ .None。
pub fn first_even(xs: Vec<u64>) -> Option<u64> {
    for x in xs {
        if x % 2 == 0 {
            return .Some(x)
        }
    }
    .None
}
```

`return .Some(x)` は早期リターンです。見つかった時点で関数を抜けます。見つからなかった場合は最後の式 `.None` が返ります。

`return` を使わずに `let` で探す書き方もあります（章末演習の `last_even`）。

```blood
pub fn first_multiple_of_three(xs: Vec<u64>) -> u64 {
    for x in xs {
        if x % 3 == 0 {
            return x
        }
    }
    0
}
```

見つからない場合の既定値は `0` です。`Option` を返すか、既定値を返すかは、呼び出し側にとって「見つからない」が異常かどうかで選びます。

## 2.6 テストで確かめる

この章のテストは6本あります。`Option` の確認には `is` を使っています。

```blood
test "first_even finds a value or returns None" {
    let nums: Vec<u64> = [3, 7, 8, 10]
    assert first_even(nums) is .Some(8)
    let odds: Vec<u64> = [1, 3, 5]
    assert first_even(odds) is .None
}
```

`expr is パターン` は「`expr` がこのパターンに当てはまるか」を真偽値で返します。`assert first_even(nums) is .Some(8)` は、戻り値が `.Some(8)` であることを確かめます。`==` でも書けますが、`is` はパターンの中身を取り出したり、「どのバリアントか」だけを確かめたりするときに強力です（第4章）。

テストの実行結果は次のとおりです。

```text
ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0
```

## 2.7 わざと失敗してみる

`let mut` と `let xs = []` の診断はすでに見ました。もう1つ、型の合わない比較を試してみましょう。

```blood
let n: u64 = 3
let s: str = "3"
assert n == s
```

`type_mismatch` と表示されます。急に Rust らしい厳しさが出てきましたが、`"$n"` で文字列にすれば比較できます。型が違うなら変換する。Blood は暗黙の型変換をほとんど行いません。

## 2.8 手を動かそう

**演習 2-1** 状態つき `loop` を使って、`fib(n: u64) -> u64` を書いてください。`fib(0) = 0`、`fib(1) = 1`、`fib(n) = fib(n-1) + fib(n-2)` とします。`fib(10)` が `55`、`fib(20)` が `6765` になることをテストで確かめましょう。

**演習 2-2** 偶数だけを探して、**最後に現れた**偶数を返す `last_even(xs: Vec<u64>) -> Option<u64>` を書いてください。ループの途中で見つけた偶数を `Option` の変数に覚えておき、ループのあとで返します。偶数のない `Vec` では `.None` を返します。

**考えてみよう** `for x in xs` は `xs` を借りるだけでした。では、`for x in xs` の中で `out.push(x)` のように `x` を別の `Vec` に移すにはどうすればよいでしょうか？　第3章で扱います。

解答は付録 D にあります。

## 2.9 まとめ

- `let` で作った変数は書き換えられる。`let mut` は存在しない。
- 空の `Vec` など、型を推論できない場所には型注釈を書く。
- `if` は値を返す。関数の最後の式も戻り値になる。
- `loop (状態: 型 = 初期値, ...)` は `continue(新値...)` と `break 値` で回す。
- `for i in 0..n` は半開区間、`for i in 1..=n` は閉区間。`for x in xs` は `xs` を借りるだけで、ループ後も使える。
- `Vec<T>` は `push`、`str` も `push` で伸ばせる。`Option<T>` は `.Some(x)` / `.None`。

次の章では、この章で予告した「貸す・書き換える・渡す」のルールを正面から学びます。`move` と `mut` の位置がなぜ呼び出し側と定義側の両方に書かれるのか、その理由が見えてきます。
