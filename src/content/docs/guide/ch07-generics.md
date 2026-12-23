---
title: "第7章 コレクション・クロージャ・ジェネリクス・トレイト"
description: "Map と Set、クロージャ、ジェネリックな構造体と関数、トレイトによる抽象化。"
---

> **この章の学習目標**
>
> - `Map` と `Set` を使って、キー付きの集計や重複除去ができるようになる
> - クロージャを `filter` / `map` / `fold` / `sort_by` に渡せるようになる
> - ジェネリックな構造体・関数を定義し、型引数の指定が必要な場面を判断できるようになる
> - `trait` を定義・実装し、トレイト境界で抽象化できるようになる
> - `untyped_literal` と `view_escapes` の診断を読んで直せるようになる

この章のコードは `examples/ch07_generics/` にあります（5テスト成功）。ここまでの道具に、コレクション・クロージャ・型の抽象化が加わります。Blood のジェネリクスとトレイトは Rust に似ていますが、メソッドの呼び方や型注釈の要求に Blood ならではの癖があります。

## 7.1 クロージャ — 短い関数を渡す

`Vec` のメソッドには、クロージャ（無名関数）を渡せます。Blood のクロージャは波かっこで書くのが基本です。

```blood
/// 偶数だけ残して2倍し、合計する。クロージャの例。
pub fn even_doubled_sum(xs: Vec<u64>) -> u64 {
    let evens = xs.filter { x => x % 2 == 0 }
    let doubled = evens.map { x => x * 2 }
    doubled.fold(0) { acc, x => acc + x }
}
```

- `xs.filter { x => x % 2 == 0 }`：条件を満たす要素だけの新しい `Vec` を返します。
- `evens.map { x => x * 2 }`：各要素を変換した新しい `Vec` を返します。
- `doubled.fold(0) { acc, x => acc + x }`：初期値 `0` から始めて、`acc` に結果を畳み込みます。

`{ 引数 => 式 }` の形が基本です。型を明示したいときは `|x: u64| -> bool { x % 2 == 0 }` のようにパイプ記法も使えますが、本書では簡潔な `{ x => ... }` を中心に使います。

`sort_by` には、2つの要素を比較して順序を返すクロージャを渡します。

```blood
/// 点数の高い順に並べ替える。sort_by に比較クロージャを渡す。
pub fn ranked(move scores: Vec<u64>) -> Vec<u64> {
    scores.sort_by { a, b => b.cmp(a) }
    scores
}
```

`b.cmp(a)` は `b` と `a` を比較して `Ordering` を返します。`b` を先にすることで降順になります。

`sort_by` は `scores` をその場で並べ替えるので、引数は `mut` が要りそうです。ここでは `move scores: Vec<u64>` として所有権ごと受け取り、そのローカル変数を並べ替えて返しています。なぜ `mut scores` ではダメなのかは、7.6 の `view_escapes` で見ます。

> **メモ** Blood のクロージャは「その場でインライン展開される短い関数」として設計されています。環境をキャプチャして読み取ることはできますが、ヒープに確保して持ち回るような使い方は想定されていません。並列処理のコールバック（第9章）もこの制約の上に成り立っています。

## 7.2 `Map` で数える

`Map<K, V>` はキーと値の対応表です。単語の出現回数を数えてみましょう。

```blood
/// 文字列を単語に分け、単語ごとの出現回数を数える。
pub fn word_counts(text: str) -> Map<str, u64> {
    let counts: Map<str, u64> = Map.new()
    for word in text.split(" ") {
        let next = (counts.lookup_str(word) ?? 0) + 1
        counts.insert(word.clone(), next)
    }
    counts
}
```

`Map.new()` で空のマップを作ります。`text.split(" ")` は空白で区切った単語を順に返すので、`for word in ...` で取り出します。

- `counts.lookup_str(word)` は `str` キーで値を探し、`Option<u64>` を返します（`str` キー専用の便利メソッドです）。
- `?? 0` で「まだ登録されていなければ `0`」にします。
- `counts.insert(word.clone(), next)` で登録します。`insert` はキーと値を所有するので、借用中の `word` は `.clone()` して渡します。

テストでは `lookup_str` の結果を `Option` として確かめています。

```blood
let counts = word_counts("blood rust blood wasm blood")
assert counts.len() == 3
assert counts.lookup_str("blood") == .Some(3)
assert counts.lookup_str("rust") == .Some(1)
assert counts.lookup_str("nope") == .None
let missing = counts.lookup_str("nope") ?? 0
assert missing == 0
```

`Map` のキーになる型は `Eq` と `Hash` を実装している必要があります。`str` はそのまま使えます。

## 7.3 `Set` で重複を除く

`Set<T>` は重複しない値の集合です。

```blood
/// 重複しない著者名だけを数える。Set は重複を無視する。
pub fn unique_authors(authors: Vec<str>) -> u64 {
    let seen: Set<str> = Set.new()
    for author in authors {
        seen.insert(author.clone())
    }
    seen.len()
}
```

`"ann", "bob", "ann", "ann", "bob"` を入れても、`seen.len()` は `2` です。`insert` は新しく追加できたら `true`、すでにあれば `false` を返します（ここでは戻り値を使っていません）。

## 7.4 ジェネリックな構造体と関数

型をパラメータにできるのがジェネリクスです。2つの値をまとめる `Pair<A, B>` を定義します。

```blood
/// 2つの値をまとめるジェネリック構造体。
pub struct Pair<A, B> {
    first: A,
    second: B,
}

/// 中身の型を入れ替える。
pub fn swap<A, B>(move p: Pair<A, B>) -> Pair<B, A> {
    Pair { first: p.second, second: p.first }
}
```

`swap` は `p` の `second` を新しい `first` に、`first` を新しい `second` に移しています。`p` の中身を両方とも持ち出すので、引数は `move p` です（read パラメータのままだと `moved_read_param` になります）。

使うときは、型を明示します。

```blood
let p: Pair<u64, str> = Pair { first: 7, second: "blood" }
let q = swap(move p)
assert q.first == "blood"
assert q.second == 7
```

`q` の型は `swap` の戻り値から `Pair<str, u64>` と分かるので、`q` には注釈がいりません。一方、`Pair { first: 7, second: "blood" }` だけでは、`A` と `B` が何型なのかをリテラルから決めきれません。そこで `let p: Pair<u64, str> = ...` と左辺に型を書いています（書かないと `type_argument` エラーになります）。

関数の型引数に、使える操作の条件（**トレイト境界**）を付けることもできます。

```blood
/// 2つの値を比較して大きい方を返す。Ord と Copy を要求する。
pub fn bigger<T: std.Ord + std.Copy>(a: T, b: T) -> T {
    if a > b { a } else { b }
}
```

`T: std.Ord + std.Copy` は「`T` は `>` で比較でき（`std.Ord`）、コピーでき（`std.Copy`）なければならない」という意味です。`u64` も `i64` も満たします。呼び出すときは型引数を明示します。

```blood
assert bigger<u64>(3, 9) == 9
assert bigger<i64>(-2, 5) == 5
```

`bigger(3, 9)` と書くと、`3` や `9` の型が決まらないので `untyped_literal` になります。`bigger<u64>(3, 9)` のように `<u64>` を付けるか、`let n: u64 = 3` のように変数の型を決めてから渡します。

> **メモ** 型引数は、引数や戻り値の期待型から一意に推論できるなら省略できます。`let p: Pair<u64, str> = ...` はその例です。逆に、リテラルだけを渡す `bigger(3, 9)` のように手がかりがないときは、明示が必要です。

## 7.5 トレイト — 共通の振る舞いを定義する

`trait` は「この型はこういうことができる」という約束です。本と映画、両方の説明文を作れるようにしてみましょう。

```blood
/// 何かを短い説明文にできる、という性質。
pub trait Described {
    fn describe(x: Self) -> str;
}

/// 本の説明を実装する。
@derive(Copy, Eq)
pub struct BookInfo {
    pages: u64,
}

impl Described for BookInfo {
    fn describe(x: BookInfo) -> str {
        "本（${x.pages}ページ）"
    }
}

/// 映画の説明を実装する。
@derive(Copy, Eq)
pub struct FilmInfo {
    minutes: u64,
}

impl Described for FilmInfo {
    fn describe(x: FilmInfo) -> str {
        "映画（${x.minutes}分）"
    }
}
```

`trait Described` には、`describe(x: Self) -> str` というメソッドの型だけを書きます。`impl Described for BookInfo { ... }` で、`BookInfo` に対する具体的な実装を書きます。

すると、`Described` を実装したどんな型でも受け取れる関数が書けます。

```blood
/// どんな Described でも紹介文を作れる。ジェネリクス + トレイト境界。
pub fn introduce<T: Described>(item: T) -> str {
    "本日の1本: ${Described.describe(item)}"
}
```

注目してほしいのは、`item.describe()` ではなく **`Described.describe(item)`** と呼んでいる点です。ジェネリックな文脈では、どのトレイトのメソッドかを明示するために `トレイト名.メソッド(値)` の形で呼びます。Rust の `T::method` や自動的なメソッド解決とは違うので、ここは Blood の癖として覚えておきましょう。

```blood
assert introduce(BookInfo { pages: 320 }) == "本日の1本: 本（320ページ）"
assert introduce(FilmInfo { minutes: 95 }) == "本日の1本: 映画（95分）"
```

`BookInfo { pages: 320 }` は `Copy` なので、`introduce` に渡しても元の値をまた使えます（ここでは直接リテラルを渡しています）。

## 7.6 わざと失敗してみる

### (1) 型注釈のないジェネリック構造体リテラル

```blood
let p = Pair { first: 7, second: "blood" }
```

```text
[check] rejected type_argument: this target takes 2 type arguments, but 1 was written — name the type arguments, or annotate the value's type; the call's type arguments are missing or ambiguous: write them at the call (`f<u64>(x)`), or annotate the value's type (ch07.generic structs and functions) at main.blood:88:13 (expr 1)
```

`let p: Pair<u64, str> = Pair { first: 7, second: "blood" }` のように、左辺に型を書きます。

### (2) リテラルだけを渡したジェネリック関数

```blood
assert bigger(3, 9) == 9
```

```text
[check] rejected untyped_literal: the literal has no type from its slot: annotate the binding (`let n: u64 = 0`), suffix it (`1u64`), or type the field or parameter it fills (ch07.generic structs and functions) at main.blood:95:19 (expr 21)
```

`bigger<u64>(3, 9)` か `bigger(3u64, 9u64)` にします。本書の example では `bigger<u64>(3, 9)` と書いています。

### (3) `mut` パラメータをそのまま返そうとする — `view_escapes`

`ranked` を `mut scores: Vec<u64>` で書いてみます。

```blood
pub fn ranked(mut scores: Vec<u64>) -> Vec<u64> {
    scores.sort_by { a, b => b.cmp(a) }
    scores
}
```

```text
[access] rejected view_escapes: borrowed view (borrowed at expr 4) (ch07_generics:ch07.ranked) at main.blood:73:5 (expr 7)
  --> main.blood:73:5
   |
73 |     scores
 at main.blood:72:30 (expr 4): borrows `scores` here
  --> main.blood:72:30
   |
72 |     scores.sort_by { a, b => b.cmp(a) }
  hint: the view borrows `scores` past its lender: return `-> view T from { scores }` to hand it back, write `.clone()` where the view is kept, take `move` if the caller can give it up, or declare `from {}` on the service or trait op when its result owns what it returns
```

`mut scores` は書き換え可能な借用なので、`scores` そのものの所有権は呼び出し側にあります。`sort_by` のあとに `scores` をそのまま返そうとすると、借用したものを借用のまま持ち出そうとして拒否されます。直し方は、`move scores: Vec<u64>` にして所有権ごと受け取るか、`.clone()` して新しい `Vec` を返すかです。並べ替えた結果だけ返せばよいので、`move scores` を選びました。呼び出し側も `ranked(move scores)` と書きます。

> **メモ** コンパイラのヒントにある `-> view T from { scores }` は、「借用した view を戻り値として返す」上級の書き方です。所有権ごと受け取る `move` で足りるなら、そちらのほうが単純です。

## 7.7 手を動かそう

**演習 7-1** ジェネリック関数 `largest<T: std.Ord + std.Copy>(xs: Vec<T>) -> Option<T>` を書いてください。`Vec` の中の最大値を返し、空なら `.None` を返します。`u64` と `i64` でテストしましょう。`str` は `Copy` ではないので、このままでは渡せないことも確認してみてください。

**演習 7-2** 値段が付いているものを表すトレイト `Priced` を定義してください。

```blood
pub trait Priced {
    fn price(x: Self) -> u64;
}
```

- `Tea { cups: u64 }` を作り、`Priced` を実装する（`cups * 300` 円）。
- `Coffee { shots: u64 }` を作り、`Priced` を実装する（`shots * 150 + 100` 円）。
- `pub fn total_prices<T: Priced>(items: Vec<T>) -> u64` を定義し、`Vec<Tea>` や `Vec<Coffee>` の合計を返せるようにする。テストでは `Tea` 2杯と1杯で `900`、`Coffee` 1ショットと3ショットで `800`、空の `Vec` で `0` になることを確かめる。

解答は付録 D にあります（型引数の大きい `largest` は example の `ch07` ではなく演習解答パッケージで検証しています）。

## 7.8 まとめ

- クロージャは `{ x => ... }`。`filter` / `map` / `fold` / `sort_by` などに渡す。
- `Map<K, V>` は `Map.new()`、`lookup_str`、`insert`、`len`。`Set<T>` は `Set.new()`、`insert`、`len`。
- ジェネリック構造体は `Pair { ... }` に型注釈を付けるか、呼び出しに `<型>` を書く。手がかりがないと `type_argument` / `untyped_literal` になる。
- トレイトは `trait`、`impl Trait for Type`、境界 `<T: Trait>`。ジェネリックな文脈での呼び出しは `Trait.method(value)`。
- `mut` パラメータをそのまま所有値として返すと `view_escapes`。`move` で受け取るか `.clone()` する。

次の章では、これまでのテストを一歩進めて、「ランダムな入力で性質を確かめるプロパティテスト」と、「状態機械のモデル検査」を使って、バグを見つける側に回ります。
