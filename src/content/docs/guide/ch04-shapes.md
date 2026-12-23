---
title: "第4章 構造体・列挙型・パターンマッチ"
description: "struct と enum でデータの形を定義し、match・is・let ... else・Result・@derive を使う。"
---

> **この章の学習目標**
>
> - `struct` でデータをまとめ、フィールドの既定値と省略記法を使えるようになる
> - `enum` で「取りうる形」を表し、名前付きフィールドを持つバリアントを書けるようになる
> - `fn 型名.メソッド名(...)` でメソッドを定義し、`match` / `is` / `let ... else` で分解できるようになる
> - `@derive(Copy, Eq)` の意味を理解する
> - `Result<T, E>` と、エラー型に使える型・使えない型を知る

この章のコードは `examples/ch04_shapes/` にあります（5テスト成功）。タスク管理の小さなモデルを作りながら、Blood のデータ定義を一通り見ていきます。

## 4.1 列挙型で「状態」を表す

タスクの優先度を考えてみましょう。低・中・高の3つです。

```blood
/// タスクの優先度。Copy なので代入や関数渡しでコピーされる。
@derive(Copy, Eq)
pub enum Priority {
    Low,
    Normal,
    High,
}
```

`enum` は「この型はこのバリアントのどれか」を表します。`Priority` は `Low` / `Normal` / `High` のどれかです。

`@derive(Copy, Eq)` は、コンパイラに性質を自動実装してもらう指示です。

- `Copy`：値を代入したり関数に渡したりするとき、移動ではなくコピーになる。`u64` と同じように気軽に使える。
- `Eq`：`==` と `!=` で等価比較できる。

メソッドは `fn 型名.メソッド名(...)` で定義します。

```blood
/// 優先度を数値の重みに変えるメソッド。
pub fn Priority.weight(p: Priority) -> u64 {
    match p {
        .Low => 1,
        .Normal => 2,
        .High => 3,
    }
}
```

`match p { ... }` は `p` のバリアントごとに処理を分けます。`Priority.Low` は文脈から型が分かるので `.Low` と省略できます。`match` は**網羅的**でなければなりません。3つのバリアントすべてに腕（アーム）を書く必要があります（書き忘れると `non_exhaustive_match` エラーになります）。

`Copy` な型なので、`Priority.High` を変数に入れて別の変数に代入しても、元の変数は使えます。

```blood
let p = Priority.High
let q = p
assert q.weight() == 3
assert Priority.Low.weight() == 1
```

## 4.2 名前付きフィールドを持つ列挙型

列挙型のバリアントは、データを持つこともできます。名前付きフィールドを持たせると、状態ごとに違う情報を保持できます。

```blood
/// タスクの状態。名前付きフィールドを持つ列挙型。
@derive(Copy, Eq)
pub enum Status {
    Todo,
    Doing { since_day: u64 },
    Done { day: u64 },
}
```

`Status` は「まだ着手していない」「`since_day` 日目から着手中」「`day` 日目に完了」の3つの状態を表します。`Priority` と同様に `Copy` なので、`Status` の値を取り出して比較しても元の `Task` は使えます。

## 4.3 構造体と既定値

タスクそのものは `Task` 構造体にまとめます。

```blood
/// 1つのタスク。status は省略できるフィールド。
@derive(Eq)
pub struct Task {
    id: u64,
    title: str,
    priority: Priority,
    status: Status = Status.Todo,
}
```

`status: Status = Status.Todo` のように、フィールドには既定値を書けます。`Task` を作るときに `status` を省略すれば、自動的に `Status.Todo` になります。

`Task` には `@derive(Eq)` だけを付けていて、`Copy` は付けていません。`title: str` が所有権を持つデータであり、`Copy` にできないからです。`Priority` や `Status` は `Copy` なので、`Task` の中から取り出しても `Task` 全体の一部としてコピーされるだけです。

コンストラクタは、型と同じ名前のメソッドとして書くのが Blood の慣習です。

```blood
/// 新しいタスクを作る。文字列は clone して所有権を自分で持つ。
pub fn Task.new(id: u64, title: str, priority: Priority) -> Task {
    Task { id, title: title.clone(), priority }
}
```

`Task { id, title: title.clone(), priority }` はフィールド省略記法です。フィールド名と同じ名前の変数があれば `id` と書くだけで `id: id` の意味になります。`title` は引数名が `title` ですが、借用のままでは構造体に所有させられないので、`title: title.clone()` としています。`status` は書いていないので既定値の `Status.Todo` になります。

## 4.4 メソッドと `mut` レシーバ

構造体を書き換えるメソッドでは、第一引数に `mut` を付けます。

```blood
/// タスクを完了にする。構造体を書き換えるので、レシーバは mut。
pub fn Task.finish(mut t: Task, day: u64) {
    t.status = Status.Done { day }
}
```

呼び出すときは普通に `t2.finish(5)` と書きます。メソッド呼び出しのドットレシーバは、コンパイラが自動で可変借用してくれるので、呼び出し側に `mut` は付けません（自由関数 `scale(mut xs, 10)` では呼び出し側にも `mut` が必要だったのと対比すると面白いところです）。

状態を調べる読み取りメソッドは `t: Task` のままで大丈夫です。

```blood
/// 完了しているかどうかを is で判定する。
pub fn Task.is_done(t: Task) -> bool {
    t.status is .Done { .. }
}

/// 状態を日本語の説明にする。
pub fn Task.describe(t: Task) -> str {
    match t.status {
        .Todo => "未着手",
        .Doing { since_day } => "着手中（${since_day}日目）",
        .Done { day } => "完了（${day}日目）",
    }
}
```

`t.status is .Done { .. }` は「`status` が `Done` バリアントかどうか」を `bool` で返します。`{ .. }` は「残りのフィールドは気にしない」という意味です。`match` の `Doing { since_day }` では、フィールド `since_day` の値を同名の変数として取り出しています。`${since_day}` で文字列に埋め込めます。

## 4.5 構造体更新構文 `..t`

状態を1つ進める `next_day` を書いてみます。

```blood
/// 1日進める。状態ごとに次の状態を返す。
pub fn Task.next_day(move t: Task) -> Task {
    match t.status {
        .Todo => Task {
            status: Status.Doing { since_day: 1 },
            ..t
        },
        .Doing { since_day } => Task {
            status: Status.Doing { since_day: since_day + 1 },
            ..t
        },
        .Done { .. } => t,
    }
}
```

`Task { status: ..., ..t }` は**構造体更新構文**です。`status` だけを新しい値に置き換え、残りのフィールド（`id`、`title`、`priority`）は `t` から引き継ぎます。Rust と同じ書き方です。

ここで引数が `t: Task` ではなく `move t: Task` になっている理由を考えてみましょう。`..t` は `t` の残りのフィールドを新しい `Task` に**移動**します。`t` が読み取り専用の借用（read パラメータ）のままだと、借りているものの所有権を持ち出そうとして `moved_read_param` エラーになります。所有権ごと受け取る `move t` にすることで、`title` をそのまま新しい `Task` に移せるのです。

`next_day` は `t` を消費するので、呼び出し側は `t0.next_day()` と呼ぶと `t0` を使えなくなります。状態を進めるたびに新しいタスクが生まれる、という設計です。

テストで一連の流れを確認してみます。

```blood
let t0 = Task.new(1, "原稿を書く", Priority.Normal)
assert t0.status is .Todo
let t1 = t0.next_day()
assert t1.status is .Doing { since_day: 1 }
let t2 = t1.next_day()
assert t2.status is .Doing { since_day: 2 }
assert t2.describe() == "着手中（2日目）"
t2.finish(5)
assert t2.is_done()
assert t2.describe() == "完了（5日目）"
assert t2.next_day().status is .Done { day: 5 }
```

`t2` は `finish` で書き換わったあとも使えています（`let` は書き換え可能、メソッドの `mut` レシーバは自動借用）。最後の `t2.next_day()` は `t2` を消費しますが、その結果にすぐ `.status` を付けて確認しているので問題ありません。

## 4.6 `Option` を `let ... else` で取り出す

`Option<T>` を扱うもう1つの強力な構文が `let ... else` です。

```blood
/// 見つからなければ既定の文字列を返す。let ... else の例。
pub fn title_or(tasks: Vec<Task>, id: u64) -> str {
    let .Some(i) = find_task(tasks, id) else {
        return "見つからない"
    }
    tasks[i].title.clone()
}
```

```blood
/// id が一致する最初のタスクの位置を返す。
pub fn find_task(tasks: Vec<Task>, id: u64) -> Option<u64> {
    for i in 0..tasks.len() {
        if tasks[i].id == id {
            return .Some(i)
        }
    }
    .None
}
```

`find_task` は id が一致するタスクの位置を `Option<u64>` で返します。`let .Some(i) = ... else { ... }` は、「`.Some(i)` に当てはまれば `i` を取り出して続行、当てはまらなければ `else` ブロックを実行する」という構文です。`else` ブロックは必ず抜ける（`return` する、`fail` するなど）必要があります。ここでは「見つからない」を返しています。

`tasks[i].title.clone()` で `title` を複製して返している点にも注目してください。`tasks` は借用なので、`title` をそのまま返すわけにはいきません。

## 4.7 `Result` とエラー型

失敗するかもしれない処理の結果は `Result<T, E>` で表すこともできます。`Option<T>` が「あるかないか」なら、`Result<T, E>` は「成功したか、`E` 型のエラーか」です。

```blood
/// 優先度の変換に失敗したときのエラー。エラー型は struct か enum にする。
pub struct BadPriority {
    text: str,
}

/// 文字列を優先度に変換する。失敗は Result で返す。
pub fn parse_priority(s: str) -> Result<Priority, BadPriority> {
    match s {
        "low" => .Ok(.Low),
        "normal" => .Ok(.Normal),
        "high" => .Ok(.High),
        _ => .Err(BadPriority { text: s.clone() }),
    }
}
```

`Result<Priority, BadPriority>` の `.Ok` 側が成功値、`.Err` 側がエラー値です。エラー型には `BadPriority` のような `struct` か `enum` を使います。**`str` や `u64` のような組み込み型はエラー型にできません**（第5章の `fails` でも同じルールです）。

受け取った `Result` を既定値付きで取り出すには `.unwrap_or(既定値)` を使います。

```blood
let p = parse_priority("high").unwrap_or(Priority.Low)
assert p == Priority.High
let bad = parse_priority("urgent").unwrap_or(Priority.Normal)
assert bad == Priority.Normal
```

`?` と `try` / `catch` で分岐することもできます。

```blood
let msg = try {
    let _ = parse_priority("urgent")?
    "ok"
} catch {
    BadPriority { .. } => "failed"
}
assert msg == "failed"
```

`try { ... }` の中で `?` を付けた呼び出しが `.Err(e)` を返すと、`try` の外へエラーが飛び、`catch` の対応する腕が実行されます。`try` / `catch` は第5章で詳しく学びます。

> **メモ** この章の `parse_priority` は `Result` を返していますが、Blood の関数は `fails { ... }` で失敗を宣言して `fail` で投げることもできます。どちらを使うかは、失敗を値として持ち回りたいか、関数のシグネチャに書いて `?` で伝播させたいかで選びます。第5章では `fails` を中心に扱います。

## 4.8 `@derive` をもう少し

この章では `@derive(Copy, Eq)` と `@derive(Eq)` を使いました。よく使うものを整理しておきます。

| derive | 意味 |
| --- | --- |
| `Copy` | 代入・関数渡しで移動せずコピーする。すべてのフィールドが `Copy` な型に付けられる |
| `Eq` | `==` / `!=` で比較できる |
| `Hash` | `Map` のキーや `Set` の要素にできる（第7章） |
| `std.Json`, `std.Eq` など | 名前空間付きの derive もある。`std.Json` は第10章で使う |

`@derive(Copy)` は「その型をコピーで扱いたい」という意思表示です。`str` や `Vec` を含む型には付けられません。逆に、フィールドがすべて `u64` や `bool` のような小さい値なら、`Copy` を付けておくと所有権の移動を気にせず扱えて便利です。

## 4.9 わざと失敗してみる

### (1) read パラメータから `..t` で持ち出そうとする

`next_day` の引数を `t: Task` に戻してみます。

```text
[access] rejected moved_read_param: cannot move out of read parameter `t`; parameter 1 is a read borrow; its value is moved into an owned result here — write `move` on that parameter, or `.clone()` it (ch04_shapes:ch04.Task.next_day) at main.blood:59:33 (expr 7)
  hint: change parameter `t` to `move t: T` (and pass `move` at call sites), or pass `t.clone()` here
```

`move t: Task` に直します。

### (2) `Result` に `??` を使う

```blood
let p = parse_priority("high") ?? Priority.Low
```

```text
[check] rejected type_mismatch: `??` needs an `Option`-shaped enum: one variant with no fields and one with one (ch04.Result and defaulting with ??) at main.blood:150:13 (expr 2)
```

`??` は `Option` 型の値か、`fails` 付きの呼び出しに使えます。`Result` の値には使えないので、`.unwrap_or(...)` を使います。

### (3) `match` の腕の書き忘れ

```blood
pub enum Color { Red, Green, Blue }
pub fn name(c: Color) -> str {
    match c { .Red => "red", .Green => "green" }
}
```

```text
[check] rejected non_exhaustive_match: no arm matches `Blue`; add an arm for each, or a `_ =>` arm (demo.name) at main.blood:4:5 (expr 0)
```

`Blue` の腕を足すか、`_ => "other"` を追加します。

### (4) `Result<T, str>` を `?` で伝播させる

```blood
pub fn parse(s: str) -> Result<u64, str> { ... }
pub fn answer(s: str) -> u64 {
    try {
        parse(s)?
    } catch {
        _ => 0,
    }
}
```

```text
[check] rejected invalid_error_type (demo.answer) at main.blood:7:9 (expr 2)
```

`?` が `str` を失敗として伝播させようとしましたが、`str` はエラー型になれません。`parse` のエラー型を `struct` か `enum` に変えましょう。

## 4.10 手を動かそう

**演習 4-1** 読書記録を表す構造体 `ReadingBook` を作ってください。

- フィールド：`title: str`、`pages: u64`、`rating: Option<u64>`
- `ReadingBook.new(title: str, pages: u64) -> ReadingBook`：未評価（`rating: .None`）の本を作る
- `ReadingBook.rate(mut b: ReadingBook, stars: u64)`：1〜5 の範囲なら `rating` を `.Some(stars)` にする。範囲外は何もしない
- `ReadingBook.summary(b: ReadingBook) -> str`：評価があれば `"「タイトル」（320ページ、評価 5）"`、なければ `"「タイトル」（320ページ、未評価）"` の形で返す
- `ReadingBook.is_long(b: ReadingBook) -> bool`：300ページ以上なら `true`
- `ReadingBook.thicker(move b: ReadingBook, extra: u64) -> ReadingBook`：`pages` に `extra` を足した新しい本を、構造体更新構文 `..b` で返す

テストも書いて、`ReadingBook` の一連の操作を確かめてください。

**考えてみよう** `ReadingBook` に `@derive(Copy)` を付けられるでしょうか？　付けるとしたらどのフィールドを変える必要があるでしょう？

解答は付録 D にあります。

## 4.11 まとめ

- フィールドを持たない列挙型も、名前付きフィールドを持つ列挙型も、`enum` で定義する。
- `struct` のフィールドには既定値を書ける。`Type { field, ..old }` の省略記法と更新構文を使いこなす。
- `fn 型.メソッド(...)` でメソッドを定義する。書き換えるメソッドは `mut` レシーバ、メソッド呼び出し側に `mut` は書かない。
- `match` は網羅的。`is` でバリアントを判定し、`let ... else` で `Option` を取り出す。
- `@derive(Copy, Eq)` は小さい値の型に付けると便利。`str` を含む型は `Copy` にできない。
- `Result<T, E>` の `E` は `struct` か `enum`。`??` は `Result` には使えないので `.unwrap_or` を使う。

次の章では、エラーを `Result` で返すだけでなく、関数の署名に `fails` として宣言し、`?` で伝播させ、`try` / `catch` で捕まえる方法を学びます。さらに `needs` と `provide` で、テストが現実を差し替える仕組みに触れます。
