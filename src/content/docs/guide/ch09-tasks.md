---
title: "第9章 並行性"
description: "all、par_map、scope / fork、Atomic、race / race_ok。構造化された並行性を学ぶ。"
---

> **この章の学習目標**
>
> - 並行処理に必要な環境 `std.tasks.Tasks` を `needs` に書き、テストで `provide` できるようになる
> - `all` で複数の腕を並行に走らせ、結果を待ち合わせられるようになる
> - `par_map` で `Vec` の要素を並列に変換し、順序を保てるようになる
> - `scope` / `fork` でタスクを起動し、`Task.join_ok` で必ず回収できるようになる
> - `Atomic` で複数タスクから安全にカウンタを更新できるようになる
> - `race` / `race_ok` の違いを理解し、キャンセルと待ち合わせの考え方を知る
> - `service_wiring` の診断を読んで、`needs` と `provide` を直せるようになる

この章のコードは `examples/ch09_tasks/` にあります（4テスト成功）。ここまで何度も「テストでは `provide { std.sys.MemFs }` や `provide { std.sys.Clock.Fixed }` で環境を差し替える」と書いてきました。並行処理も同じです。**並行処理は魔法ではなく、`std.tasks.Tasks` という環境サービス**として扱われます。

## 9.1 並行処理には `needs { std.tasks.Tasks }`

並行処理を使う関数は、必ず `needs { std.tasks.Tasks }` を宣言します。

```blood
/// 2つの腕を並行に走らせ、両方の結果がそろうまで待つ。
pub fn parallel_add(x: u64, y: u64) -> u64 needs { std.tasks.Tasks } {
    let (a, b) = all { x * 2, y + 3 }
    a + b
}
```

これは「この関数はタスクを走らせる環境を必要とする」という意味です。呼び出す側も `needs { std.tasks.Tasks }` を持つか、テストや `main` のようなルートで `provide` を使って層を差し込みます。

テストでは、目的に応じて2つの層を使い分けます。

- `provide { std.tasks.PoolTasks }`：実際のスレッドプールで並行に走らせる層。並列性能や実際の競合を確かめたいときに使います。
- `provide { std.tasks.Tasks.Deterministic }`：決まった順序で実行する層。結果が再現しやすいので、ロジックのテストに向きます。

たとえば `parallel_add` のテストは次のようになります。

```blood
test "all waits for both arms and combines them" {
    provide { std.tasks.Tasks.Deterministic } {
        assert parallel_add(10, 4) == 27
    }
}
```

`10 * 2` と `4 + 3` が並行に計算され、`20 + 7 = 27` になります。

## 9.2 `all` — 全部そろうまで待つ

`all { 式1, 式2, ... }` は、複数の腕を並行に走らせ、**すべての結果がそろうまで待ち**、タプルとして返します。

```blood
let (a, b) = all { x * 2, y + 3 }
```

`all` の結果はタプルなので、`let (a, b) = ...` で受け取れます。腕が失敗しうるもので、`?` を付けた場合は、1つの腕が失敗すると残りの腕を**キャンセルして待ち合わせ**、その失敗を `fails` として上位に伝えます（この例の腕は失敗しないので、`?` は不要です）。

`all` は「両方の結果が必要なとき」に使います。片方だけ早く終わっても、もう片方が終わるまで待つところが `race` との違いです。

## 9.3 `par_map` — 要素を並列に変換し、順序を保つ

`std.tasks.par_map(xs, f)` は、`Vec` の各要素に関数を適用した新しい `Vec` を返します。**出力の順序は入力の順序と同じ**です。

```blood
/// 各要素を2乗した新しい Vec を返す。順序は保たれる。
pub fn squares(xs: Vec<u64>) -> Vec<u64> needs { std.tasks.Tasks } {
    std.tasks.par_map(xs.view_of()) { x => x * x }
}
```

第3章で予告した `xs.view_of()` がここで登場しました。`view_of()` は `xs` の所有権を手放さずに、`Vec` 全体を軽く見せるビューを渡します。`par_map` は入力を借りるだけなので、呼び出し後も `xs` はそのまま使えます。

テストでは、入力 `[1, 2, 3, 4, 5]` に対して出力が `[1, 4, 9, 16, 25]` の順になることを確かめます。

```blood
test "par_map keeps the input order" {
    provide { std.tasks.PoolTasks } {
        let xs: Vec<u64> = [1, 2, 3, 4, 5]
        let ys = squares(xs)
        let want: Vec<u64> = [1, 4, 9, 16, 25]
        assert ys == want
    }
}
```

`par_map` はスレッドプールで並行に計算しますが、結果は入力順に並ぶので、並行処理をしていないかのように扱えます。

## 9.4 `scope` と `fork` — タスクを起動し、必ず回収する

`fork { 式 }` で新しいタスクを起動できます。`fork` は `scope { ... }` の中で使います。

```blood
/// n 個のタスクを fork し、Atomic カウンタを1ずつ増やす。
pub fn count_parallel(n: u64) -> u64 needs { std.tasks.Tasks } {
    let counter = std.sync.Atomic.new<u64>(0u64)
    scope {
        for _ in 0..n {
            let t = fork {
                counter.fetch_add(1u64, std.sync.Ordering.Relaxed)
            }
            let _ = std.tasks.Task.join_ok(move t)
        }
    }
    std.sync.Atomic.into_inner(move counter)
}
```

順に読んでいきましょう。

1. `std.sync.Atomic.new<u64>(0u64)` で、0 に初期化されたアトミックな `u64` カウンタを作ります。`Atomic` は `fork` したタスク同士で共有できるので、複数タスクから同時に `fetch_add` できます。
2. `scope { ... }` は、その中で起動した子タスクの範囲を区切ります。`scope` を抜けるとき、残っている子タスクはすべて待ち合わされます（必要ならキャンセルもされます）。
3. `let t = fork { counter.fetch_add(1u64, std.sync.Ordering.Relaxed) }` で、タスクを1つ起動します。`fork` の戻り値は `std.tasks.Task` です。`Task` は**リニア**なハンドルで、`join`・`join_ok`・`cancel` のいずれかで消費しないとコンパイルエラーになります。「起動したタスクを放置する」ことができないのです。
4. `std.tasks.Task.join_ok(move t)` で、そのタスクの完了を待ち、結果を受け取ります。このタスクは失敗しないので `join_ok` が使えます（失敗しうるタスクなら `join` が `Result` を返します）。結果は使わないので `let _ = ...` で受けています。
5. `std.sync.Atomic.into_inner(move counter)` で、アトミックでなくしたただの `u64` を取り出します。

`Atomic` の `fetch_add(1u64, std.sync.Ordering.Relaxed)` は、「1を加算して、前の値を返す」操作です。ここでは戻り値を使っていません。`Relaxed` はメモリ順序の指定で、単純なカウンタのように「加算が失われないこと」だけが必要なときに使います。

テストでは、8個のタスクがそれぞれ1回ずつ加算するので、結果は `8` になります。

```blood
test "eight forked tasks each increment an atomic counter once" {
    provide { std.tasks.PoolTasks } {
        assert count_parallel(8) == 8
    }
}
```

実際に複数のスレッドから同じ `Atomic` を更新しているので、`PoolTasks` で走らせる意味のあるテストです。もし `counter` がただの `u64` だったら、複数タスクから書き換えることは許されません。

> **メモ** `for _ in 0..n` の `_` は「ループ変数を使わない」という意味です。`for _ in 0..n { ... }` で、値を無視して `n` 回繰り返せます。

## 9.5 `race` と `race_ok` — 最初の結果を採用する

`race { 式1, 式2, ... }` は、複数の腕を並行に走らせ、**最初に返ってきた値（または失敗）を採用**します。負けた腕はキャンセルされ、すべての腕の終了を待ち合わせます。

```blood
/// どちらか早い方を採用し、負けた方はキャンセルして待ち合わせる。
pub fn first_of(a: u64, b: u64) -> u64 needs { std.tasks.Tasks } {
    race {
        a,
        b,
    }
}
```

`race_ok { ... }` はもう少し優しい版です。**最初に成功した値**を返します。腕が失敗しても、他の腕が成功すればその成功値を返します。全部の腕が失敗したときは、最初の失敗を返します。失敗した腕は他の腕をキャンセルしません。

```blood
/// 失敗する腕があっても、最初に成功した値を返す。
pub fn first_ok() -> u64 needs { std.tasks.Tasks } {
    race_ok {
        { std.tasks.fiber_sleep(1_000_000u64); 99u64 },
        { 7u64 },
    }
}
```

`std.tasks.fiber_sleep(1_000_000u64)` は 1,000,000 ナノ秒（1ミリ秒）待つ関数です。この例の1つ目の腕は1ミリ秒待ってから `99u64` を返しますが、2つ目の腕はすぐに `7u64` を返します。

テストでは `Deterministic` 層を使い、`first_of(3, 4) == 3`、`first_ok() == 7` を確かめています。

```blood
test "race returns the first arm and race_ok keeps the first success" {
    provide { std.tasks.Tasks.Deterministic } {
        assert first_of(3, 4) == 3
        assert first_ok() == 7
    }
}
```

`race` 系は「タイムアウト付きの代替処理」や「複数のデータソースから一番早く返ったものを使う」といった場面で役立ちます。大事なのは、負けた腕を**キャンセルして待つ**ので、タスクが宙に浮いたままにならないことです。

## 9.6 テストを走らせる

第9章のテストは4本です。

```sh
blood test
```

```text
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

`all`、`par_map`、`Atomic` を使った `fork`、`race` / `race_ok` を、`Deterministic` と `PoolTasks` の両方の層で確かめています。

## 9.7 わざと失敗してみる

並行処理のコードを書いたとき、最も多い間違いは `needs` や `provide` の書き忘れです。診断を読んでみましょう。

### (1) テストで `provide` を忘れる

`parallel_add` のテストから `provide { std.tasks.Tasks.Deterministic } { ... }` を外してみます。

```blood
test "all waits for both arms and combines them" {
    assert parallel_add(10, 4) == 27
}
```

```text
[check] rejected service_wiring: this call needs `std.tasks.Tasks`, which the enclosing definition does not hold — write `needs { std.tasks.Tasks }` on it, or provide it at the root (ch09.all waits for both arms and combines them) at main.blood:45:12 (expr 2)
  hint: add `needs { std.tasks.Tasks }` after the return type (`fn f(...) -> R needs { std.tasks.Tasks }`), or wire it at a root (`main` / `test`) with `provide { std.tasks.Tasks } { ... }` (or `provide { std.tasks.Tasks = MyLayer } { ... }`)
```

テストブロックは `needs` ではなく `provide` で層を差し込みます。「テストルートで `provide { std.tasks.Tasks }`（または `provide { std.tasks.Tasks.Deterministic }` や `provide { std.tasks.PoolTasks }`）を書いてね」と言われています。

### (2) 関数に `needs` を書き忘れる

`parallel_add` の `needs { std.tasks.Tasks }` を外してみます。

```blood
pub fn parallel_add(x: u64, y: u64) -> u64 {
    let (a, b) = all { x * 2, y + 3 }
    a + b
}
```

```text
[check] rejected service_wiring: this concurrent construct needs `std.tasks.Tasks`, which the enclosing definition does not hold (ch09.parallel_add) at main.blood:5:18 (expr 1)
 --> main.blood:5:18
  |
5 |     let (a, b) = all { x * 2, y + 3 }
  hint: add `needs { std.tasks.Tasks }` after the return type (`fn f(...) -> R needs { std.tasks.Tasks }`), or wire it at a root with `provide { std.tasks.Tasks } { ... }`
error: 1 definition(s) refused
```

`all` は「並行処理を必要とする構文」なので、関数の署名に `needs { std.tasks.Tasks }` が要ります。

### (3) `main` に `needs { std.tasks.Tasks }` を書く

プログラムのルートで `provide` せずに、`main` 自身に `needs { std.tasks.Tasks }` を書いてみます。

```blood
pub fn main() -> u64 needs { std.tasks.Tasks } {
    0
}
```

```text
[check] rejected service_wiring: the program root needs `std.tasks.Tasks`, which no layer provides: a root has no caller to hand it one (diag.root.main) (in root.blood:2:1)
```

`main` には呼び出し元がいません。だから `needs` で誰かに渡してもらうことはできず、`provide` で自分の層を用意する必要があります。`main` が使えるのは `needs { std.sys.Host }` のようにホストが用意するサービスです。

### (4) `scope` の外で `fork` を使う

```blood
pub fn bad() -> u64 needs { std.tasks.Tasks } {
    let t = fork { 1u64 }
    std.tasks.Task.join_ok(move t)
}
```

```text
[check] rejected service_wiring: fork must appear inside a `scope { ... }` block (diag.bad) at main.blood:3:13 (expr 1)
 --> main.blood:3:13
  |
3 |     let t = fork { 1u64 }
  hint: wrap the call in `scope { ... }` inside a function with `needs { std.tasks.Tasks }` (or `provide { std.tasks.Tasks } { ... }` at the root)
error: 1 definition(s) refused
```

`fork` は必ず `scope` の中で使います。`scope` が「このタスクの寿命はここまで」という境界を作るからです。

## 9.8 手を動かそう

**演習 9-1** `Vec<u64>` の各要素を並列に2乗してから合計する `par_sum(xs: Vec<u64>) -> u64 needs { std.tasks.Tasks }` を書いてください。`std.tasks.par_map(xs.view_of()) { x => x * x }` で2乗の `Vec` を作り、`.fold(0) { acc, x => acc + x }` で合計します。`PoolTasks` のテストで、`[1, 2, 3, 4, 5]` が `55`、空の `Vec` が `0` になることを確かめましょう。

**演習 9-2** `n` 個のタスクを `scope` の中で `fork` し、それぞれに `i * i` を計算させ、合計を返す `fork_squares(n: u64) -> u64 needs { std.tasks.Tasks }` を書いてください。`let t = fork { i * i }` の結果を `total += std.tasks.Task.join_ok(move t)` で足していきます。`PoolTasks` のテストで `fork_squares(5) == 55`（`1 + 4 + 9 + 16 + 25`）と `fork_squares(0) == 0` を確かめましょう。

解答は付録 D にあります（`examples/solutions/ch09.blood`）。

## 9.9 まとめ

- 並行処理は `needs { std.tasks.Tasks }` で宣言し、テストでは `provide { std.tasks.PoolTasks }`（実スレッド）か `provide { std.tasks.Tasks.Deterministic }`（決定的）で層を差し込む。
- `all { ... }` は全部の腕の結果を待ち、タプルを返す。腕の失敗は他の腕をキャンセルして上位へ伝播する。
- `std.tasks.par_map(xs.view_of()) { x => ... }` は並列に変換し、入力の順序を保つ。
- `scope { ... }` の中で `fork { ... }` を使う。`fork` の戻り値 `std.tasks.Task` はリニアで、`join_ok(move t)` などで必ず消費する。
- `std.sync.Atomic.new<T>(初期値)`、`fetch_add(値, 順序)`、`std.sync.Atomic.into_inner(move counter)` で複数タスクから安全に更新する。
- `race { ... }` は最初の結果（成功でも失敗でも）、`race_ok { ... }` は最初の成功を採用する。負けた腕はキャンセルして待つ。
- `needs` の書き忘れ、`provide` の書き忘れ、`main` への `needs { std.tasks.Tasks }`、`scope` 外の `fork` は、すべて `service_wiring` として分かりやすく報告される。

次の章では、いよいよ総合演習です。モデル・JSON 保存・CLI・テストを1つのパッケージにまとめ、実際にコマンドとして動く「読書メモ CLI」を作ります。
