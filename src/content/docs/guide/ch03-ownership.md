---
title: "第3章 所有権と借用"
description: "Blood の引数は既定で借りる。mut・move・.clone() の3択と、借用からの持ち出しを読む。"
---

> **この章の学習目標**
>
> - Blood の引数が「既定で借りる」ことを理解する
> - 書き換えるときの `mut`、所有権を渡すときの `move` を、定義側と呼び出し側の両方で書けるようになる
> - `.clone()` で独立したコピーを作れるようになる
> - ムーブ後の使用や、借用からの持ち出しを、診断を読んで直せるようになる

この章のコードは `examples/ch03_ownership/` にあります（6テスト成功）。所有権は Blood に限らず最近の言語の大きなテーマですが、Blood は Rust よりもルールを単純化しています。キーワードは **「貸す・書き換える・渡す」の3択** です。

## 3.1 引数は既定で「貸す」

Blood の関数引数は、何も書かなければ**読み取り専用の借用（read borrow）**です。呼び出し側は値の所有権を手放さずに、関数に貸してあげます。

```blood
/// 一番長いタグを返す。呼び出し側の Vec は借りるだけ。
pub fn longest(tags: Vec<str>) -> str {
    let best: str = ""
    for tag in tags {
        if tag.len() > best.len() {
            best = tag.clone()
        }
    }
    best
}
```

`longest(tags)` は `tags` を借用するだけなので、呼び出し側は何度でも同じ `Vec` を渡せます。

```blood
let tags: Vec<str> = ["rust", "blood", "wasm"]
assert longest(tags) == "blood"
assert longest(tags) == "blood"
```

ここで `best = tag.clone()` に注目してください。`tag` は `tags` の要素を借りているだけなので、そのまま `best` に代入すると「借りているものを自分の所有物にする」ことになり、許されません。`.clone()` で新しい `str` を作って、その所有権を `best` に渡しています。

`str` や `Vec` は所有権を持つデータです。所有権を渡すと、渡した側はもう使えなくなります。所有権を渡したくないけれど中身を保持したいときは `.clone()`。これが基本です。

`longest` のように、`Vec` を借りて何かを計算し、新しい値（`str` や新しい `Vec`）を返す関数はよく使います。

```blood
/// 元の Vec を借りて、2倍の値を持つ新しい Vec を返す。
pub fn doubled(xs: Vec<u64>) -> Vec<u64> {
    let out: Vec<u64> = []
    for x in xs {
        out.push(x * 2)
    }
    out
}
```

呼び出し後も `xs` はそのまま残ります。

## 3.2 書き換えたいなら `mut`

呼び出し側の `Vec` を書き換えたいときは、パラメータに `mut` を付けます。

```blood
/// 所有権を奪わず、タグを1つ追記する。
pub fn add_tag(mut tags: Vec<str>, tag: str) {
    tags.push(tag.clone())
}
```

呼び出すときにも `mut` を付けます。

```blood
let tags: Vec<str> = ["rust", "blood"]
add_tag(mut tags, "wasm")
add_tag(mut tags, "human")
assert tags.len() == 4
```

`mut tags` は「書き換えてもよい借用」です。所有権は呼び出し側に残るので、呼び出し後も `tags` を使えます。`add_tag` の中で `tag.clone()` しているのは、`tag` が借用のままで、それを `Vec` に所有させたいからです。

`mut` は呼び出し側にも必要なのか、と不思議に思うかもしれません。Blood は、関数が引数を書き換えるかどうかを**呼び出し側からも見えるように**しています。`add_tag(tags, "wasm")` と書くと、読み手は「この呼び出しで `tags` が書き換わった」と見落とすかもしれません。`mut` があれば一目で分かります。

`Vec` の要素をその場で書き換えるには、`for x in mut xs` と書きます。

```blood
/// 各要素をその場で掛け算する。xs を書き換えるには呼び出し側にも mut が要る。
pub fn scale(mut xs: Vec<u64>, factor: u64) {
    for x in mut xs {
        x *= factor
    }
}

let xs: Vec<u64> = [1, 2, 3]
scale(mut xs, 10)
assert xs[0] == 10 && xs[1] == 20 && xs[2] == 30
```

`for x in xs` は読み取り専用の借用なので、`x *= factor` とは書けません。`for x in mut xs` とすると、要素への書き込み可能な借用になります。

## 3.3 所有権ごと渡すなら `move`

ときには、呼び出し側がその値を今後使わないので、所有権ごと関数に渡してしまいたいことがあります。そのときは `move` を使います。

```blood
/// タグを1つずつ所有したまま受け取り、文字数の合計を返す。
pub fn total_chars(move tags: Vec<str>) -> u64 {
    let total: u64 = 0
    for tag in move tags {
        total += tag.len()
    }
    total
}
```

呼び出し側も `move` を付けます。

```blood
let tags: Vec<str> = ["rust", "blood"]
let total = total_chars(move tags)
assert total == 9
// ここで tags はもう使えない
```

`move` で渡したあと、`tags` を使おうとすると「移動済みの値を使っている」とエラーになります（後述）。`total_chars` の中では `for tag in move tags` として、`tags` の所有権を要素ごと取り出しています。こうすると各 `tag` は借用ではなく所有物になるので、そのままでは `Vec` に入れたり別の関数に渡したりできます。

> **メモ** ローカル変数を `move` 引数に渡すとき、実は `move` を省略しても暗黙に移動されます。また、所有権を持つローカル変数に対する `for x in xs` や `for x in move xs` も、どちらも動きます。本書では「ここで所有権が移る」ことを目に見えるように、`move` を明示する方針をとります。一方、**read パラメータ（借りている値）から所有権を移すときは `move` が必須**です（第6章の `s.books.push(move book)` がその例）。

## 3.4 複製したければ `.clone()`

所有権を渡したくない、でも独立したコピーが欲しい。そんなときは `.clone()` です。

```blood
let original: Vec<str> = ["red", "blue"]
let copy = original.clone()
add_tag(mut original, "green")
assert original.len() == 3
assert copy.len() == 2
```

`copy` は `original` の中身を丸ごと複製した別の `Vec` です。片方を書き換えても、もう片方は変わりません。

`u64` や `bool` のような小さい値は、コピーしてもコストが問題になりません。第4章で出てくる `@derive(Copy)` を付けた型は、代入や関数渡しのときに自動的にコピーされます。`str` や `Vec` のようなヒープを使う型は `Copy` ではないので、`.clone()` が必要です。

## 3.5 借用の軽い参照 `view` の予告

Blood には `view` という、所有権を移さずにデータを参照するための軽い仕組みもあります。たとえば第9章の並列処理では、`xs.view_of()` として `Vec` のビューを渡します。

```blood
std.tasks.par_map(xs.view_of()) { x => x * x }
```

また、関数の戻り値として借用を返す `-> view T from { ... }` という書き方もあります。本章ではまず「read パラメータによる借用」を基本として、`view` は必要になったときに思い出せば十分です。

## 3.6 わざと失敗してみる

所有権まわりのエラーは、Blood が特に丁寧に診断してくれます。4つ見てみましょう。

### (1) 呼び出し側の `mut` 忘れ

```blood
pub fn scale(mut xs: Vec<u64>) { xs.push(1) }

pub fn main() {
    let xs: Vec<u64> = [1]
    scale(xs)
}
```

```text
[check] rejected convention_mismatch: `demo.scale` takes argument 1 by `mut`, but this argument is `view`; the callee writes it: write `mut` at the call (demo.main) at main.blood:5:11 (expr 4)
  hint: write `mut <arg>` at the call site (never `<arg>: mut`); if `<arg>` is a parameter of this function, mark it `mut p: T` in the signature too
```

`mut` を書く場所は引数の前であって、変数名の前ではありません。`scale(mut xs)` です。

### (2) 借用したまま書き換えようとした

```blood
pub fn bump(mut xs: Vec<u64>) {
    for x in xs {
        x += 1
    }
}
```

```text
[check] rejected cannot_mutate_immutable_borrow: cannot mutate local `x` through an immutable borrow — bind a mutable owner or `.clone()` it (demo.bump) at main.blood:4:9 (expr 3)
  hint: ... to write a `for` loop element in place, iterate `for x in mut xs`
```

`for x in mut xs` に直します。

### (3) 移動後の値を使った

```blood
pub fn take(move xs: Vec<u64>) -> u64 { xs.len() }

pub fn main() {
    let xs: Vec<u64> = [1]
    let n = take(xs)
    let m = xs.len()
    let _ = n + m
}
```

```text
[access] rejected use_after_move: use of moved value `xs` (moved at expr 5) — `.clone()` `xs` before moving it (demo.main) at main.blood:6:13 (expr 7)
 at main.blood:5:18 (expr 5): `xs` moved here
```

「`xs` はここ（5行目）で移動済み。使うなら移動前に `.clone()` を」と、移動した場所まで教えてくれます。

### (4) 借用しているものを持ち出そうとした

```blood
pub struct Task { title: str, done: bool }

pub fn title_of(t: Task) -> str {
    t.title
}
```

```text
[access] rejected moved_read_param: cannot move out of read parameter `t`; parameter 1 is a read borrow; its value is moved into an owned result here — write `move` on that parameter, or `.clone()` it (demo.title_of) at main.blood:4:5 (expr 0)
  hint: change parameter `t` to `move t: T` (and pass `move` at call sites), or pass `t.clone()` here
```

`t` は借りているだけなのに、`t.title` の所有権を持ち出そうとしています。直し方は2つです。

- `pub fn title_of(move t: Task) -> str { t.title }` にして、所有権ごと受け取る
- `t.title.clone()` にして、複製を返す

どちらが良いかは、呼び出し側が `Task` を今後も使いたいかどうかで決めます。

## 3.7 手を動かそう

**演習 3-1** 単語の `Vec<str>` を受け取り、4文字以上の単語の個数を返す `count_long(words: Vec<str>) -> u64` を書いてください。`words` は借りるだけなので、呼び出し後も使えるようにします。

**演習 3-2** 単語の `Vec<str>` の所有権を受け取り、4文字以上の単語だけを集めた新しい `Vec<str>` を返す `keep_long(move words: Vec<str>) -> Vec<str>` を書いてください。`words` の各要素をそのまま新しい `Vec` に移してみましょう。

**考えてみよう** `keep_long` を `keep_long(words: Vec<str>) -> Vec<str>`（read パラメータ）にすると、コンパイルできるでしょうか？　もし直すとしたら、`move` と `.clone()` のどちらを選びますか？　理由も考えてみてください。

解答は付録 D にあります。

## 3.8 まとめ

| やりたいこと | 定義側 | 呼び出し側 | 呼び出し後の値 |
| --- | --- | --- | --- |
| 読むだけ | `x: T` | `f(x)` | そのまま使える |
| 書き換える | `mut x: T` | `f(mut x)` | 書き換わっている。使える |
| 所有権を渡す | `move x: T` | `f(move x)` | 使えない（移動済み） |
| 独立したコピーを渡す | `x: T` | `f(x.clone())` | 元の値は使える |

- 省略できるのは `mut` と `move` だけ。何も書かなければ読み取り専用の借用。
- read パラメータから所有権を持ち出すときは、`move` で受け取るか `.clone()` する。
- `for x in xs` は借りる、`for x in mut xs` は書き換える、`for x in move xs` は所有権を取り出す。

次の章では、ここで学んだ所有権のルールを踏まえて、`struct` と `enum` でデータの形を定義し、`match` で分解します。
