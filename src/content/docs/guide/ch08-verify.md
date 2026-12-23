---
title: "第8章 テストと検証"
description: "verify.property のプロパティテスト、状態機械のモデル検査、verify.breaks による変異テスト。"
---

> **この章の学習目標**
>
> - `verify.property` で、入力をランダムに生成して性質を確かめるプロパティテストを書けるようになる
> - `verify.Model` を実装して、状態機械のモデル検査を動かせるようになる
> - 検証結果 `Proof` の種類（`Proved` など）と、`assert_ok()` の正しい呼び方を知る
> - `verify.breaks` で、わざと仕込んだバグを検証器が捕まえるかを確かめられるようになる
> - `verify` パッケージの依存を追加し、`package.lock` が生成される流れを見る
> - `unknown_field` と `type_mismatch` の診断を読んで直せるようになる

この章のコードは `examples/ch08_verify/` にあります（5テスト成功）。ここまでは「具体例を1つずつ `assert` する」テストを書いてきました。この章では、**入力を機械に選ばせて性質を確かめる**プロパティテストと、**状態機械の取りうる全状態を探索して不変条件を確かめる**モデル検査に進みます。Blood ではこれらが標準のテスト構文の延長として `verify` パッケージで提供されています。

## 8.1 テストの限界と、プロパティ

`clamp_percent` を思い出してください。0..=100 に収める関数です。

```blood
/// パーセントを 0..=100 に収める。
pub fn clamp_percent(n: u64) -> u64 {
    if n > 100 { 100 } else { n }
}
```

普通のテストは、代表的な値を自分で選んで確かめます。

```blood
test "ordinary test: clamp keeps values in range" {
    assert clamp_percent(0) == 0
    assert clamp_percent(42) == 42
    assert clamp_percent(100) == 100
    assert clamp_percent(101) == 100
}
```

これで `0`・`42`・`100`・`101` では正しいと分かりました。でも、`u64` の値は約 1844 京通りあります。「`42` だけ特別扱いしていないか？」「`4_294_967_296` のような巨大な値で計算が壊れないか？」を全部手で書くのは無理です。

そこで、**関数が満たすべき性質（property）** を書き、入力を機械にランダム生成させます。`clamp_percent` なら「2回掛けても1回と同じ」「結果は常に 100 以下」という性質です。

```blood
test "property: clamping twice is the same as clamping once" {
    verify.property(seed: 42u64, trials: 200u64) { mut t =>
        let n = t.draw<u64>()
        clamp_percent(clamp_percent(n)) == clamp_percent(n) && clamp_percent(n) <= 100
    }
}
```

`verify.property(seed: 42u64, trials: 200u64) { mut t => ... }` は、

- `seed: 42u64` を種にして、
- `trials: 200u64` 回、入力を生成して、
- ブロックが `true` を返すかを確かめる

というテストです。`t` は `std.Tape` という、テスト用の入力ストリームです。`t.draw<u64>()` を呼ぶたびに、種から決まる `u64` が1つ出てきます。同じ種なら同じ入力列になるので、失敗したときの再現が簡単です。

もっと複雑な入力も作れます。`t.vec<u64>(16u64) { mut t => t.draw<u64>() }` は、最大16個の `u64` からなる `Vec` を生成します。

```blood
test "property: reverse twice is identity" {
    verify.property(seed: 7u64, trials: 100u64) { mut t =>
        let xs = t.vec<u64>(16u64) { mut t => t.draw<u64>() }
        let rev: Vec<u64> = []
        let i = xs.len()
        while i > 0u64 {
            i -= 1
            rev.push(xs[i])
        }
        let back: Vec<u64> = []
        let j = rev.len()
        while j > 0u64 {
            j -= 1
            back.push(rev[j])
        }
        let same = back.len() == xs.len()
        let k = 0
        while k < xs.len() {
            if back[k] != xs[k] { same = false }
            k += 1
        }
        same
    }
}
```

このテストでは、生成した `Vec` を2回逆順にたどり、元に戻るかを全部の要素で比べています。`seed` と `trials` を型付きで書くのがポイントです（`seed: 42u64`）。`verify.property` はブロックが `bool` を返すことを期待しています。

> **メモ** プロパティテストは「ランダムに試して見つからなかった」という証拠です。すべての入力を数学的に証明したわけではありません。`verify` は結果を `Proof` として返し、ランダム試行を通過したものは `Sampled` と呼びます（8.3 で詳しく見ます）。

## 8.2 状態機械をモデルにする

もう1つ、Blood の検証で面白いのが**モデル検査**です。「改札機」を例に考えてみましょう。

改札機には2つの状態があります：`locked`（施錠中）と `passed`（通過済み）。操作は3つです：`Unlock`（解錠）、`Lock`（施錠）、`Pass`（通過）。守りたい不変条件は次の1つです。

> **通過済みなのに施錠中（`passed && locked`）という状態は存在しない。**

まず、状態と操作を `@derive(Copy, Eq, Hash)` の小さな型にします。

```blood
/// テスト用の、入力にバグを仕込める改札モデル。
@derive(Copy, Eq, Hash)
struct GateState {
    locked: bool,
    passed: bool,
}

@derive(Copy, Eq, Hash)
enum GateAct {
    Unlock,
    Lock,
    Pass,
}

@derive(Copy)
pub struct GateModel {
    bug: bool,
}
```

`GateModel` の `bug` フィールドが、この章の主役です。`bug: false` なら正しい改札機、`bug: true` なら「施錠中でも `Pass` できてしまう」というバグを仕込んだ改札機として振る舞う、というわけです。

モデルは `verify.Model<状態, 操作>` トレイトで定義します。実装するのは4つのメソッドです。

```blood
impl verify.Model<GateState, GateAct> for GateModel {
    fn init(_m: Self, mut out: Vec<GateState>) {
        out.push(GateState { locked: true, passed: false })
    }

    fn actions(m: Self, s: GateState, mut out: Vec<GateAct>) {
        if s.passed { return }
        if s.locked {
            out.push(GateAct.Unlock)
            if m.bug { out.push(GateAct.Pass) }
        } else {
            out.push(GateAct.Lock)
            out.push(GateAct.Pass)
        }
    }

    fn step(m: Self, s: GateState, a: GateAct) -> Option<GateState> {
        match a {
            GateAct.Unlock => if s.locked && !s.passed {
                .Some(GateState { locked: false, passed: s.passed })
            } else {
                .None
            },
            GateAct.Lock => if !s.locked && !s.passed {
                .Some(GateState { locked: true, passed: s.passed })
            } else {
                .None
            },
            GateAct.Pass => if !s.passed && (!s.locked || m.bug) {
                .Some(GateState { locked: s.locked, passed: true })
            } else {
                .None
            },
        }
    }

    fn check(_m: Self, s: GateState, mut broken: Vec<verify.FailureId>) {
        if s.passed && s.locked {
            broken.push(verify.FailureId.invariant("pass", verify.FailureKind.Custom("passed_while_locked")))
        }
    }
}
```

1つずつ見ましょう。

- `init(初期状態の一覧)`：最初の状態を `out` に追加します。ここでは「施錠中で未通過」の1状態だけです。
- `actions(モデル, 状態, 操作の一覧)`：その状態で実行できる操作を `out` に追加します。通過済みなら何もできません（早期 `return`）。施錠中なら `Unlock`、さらにバグ付きモデルでは `Pass` も許してしまいます。解錠中なら `Lock` と `Pass` です。
- `step(モデル, 状態, 操作) -> Option<状態>`：操作を適用した次の状態を返します。その操作が今の状態で不正なら `.None` です。`GateAct.Unlock` なら施錠中かつ未通過のときだけ解錠します。`Pass` は「未通過で、かつ（解錠中またはバグ付き）」なら通過済みにします。
- `check(モデル, 状態, 失敗の一覧)`：状態が不変条件に違反していたら `broken` に追加します。`verify.FailureId.invariant("pass", verify.FailureKind.Custom("passed_while_locked"))` は、「`"pass"` という検査での失敗。種類は `"passed_while_locked"`」という印です。`verify.FailureKind.Custom("...")` で自分だけの失敗の名前を付けられます。

`actions` と `check` が `out` / `broken` に追記する形になっているのは、探索のたびに `Vec` を新しく確保しなくて済むようにするためです。第7章のクロージャのところで「ヒープに確保して持ち回るより、その場で使う」設計だと書きましたが、検証器の API にもそれが表れています。

## 8.3 検証器を回す

モデルができたら、`verify.spec` で仕様を作り、探索します。

```blood
test "model checker proves the sound gate has no way to pass while locked" {
    let sp = verify.spec<GateModel, GateState, GateAct>(GateModel { bug: false })
    let explored = sp.try_explore(.{ name: "gate-sound", deadlock: false })
    assert explored.verdict is .Proved { .. }
    explored.verdict.assert_ok()
}
```

`verify.spec<GateModel, GateState, GateAct>(GateModel { bug: false })` は、モデル・状態・操作の3つの型を明示して仕様 `Spec` を作ります。`sp.try_explore(.{ name: "gate-sound", deadlock: false })` は、初期状態から到達できる状態を幅優先で探索します。

- `name`：探索に付ける名前
- `deadlock: false`：行き止まり（操作が1つもない状態）を失敗とみなさない

返ってくる `explored` は `Explored { space, verdict }` で、`.verdict` に探索結果が入っています。正しいモデルなら、結果は `Proved { stats: ... }` になります。`assert explored.verdict is .Proved { .. }` で「`Proved` であること」を確かめられます。

その次の `explored.verdict.assert_ok()` が少し奇妙に見えるかもしれません。`assert` が付いていないのに、エラーが出るとテストを失敗させます。

これは**メソッドが自分でテストを失敗させる**からです。`assert_ok()` は `bool` ではなく `()`（何も返さない）を返すので、`assert explored.verdict.assert_ok()` と書くと「`assert` に `()` を渡した」と型エラーになります。`assert_ok()` は文として呼び出します。`Proved` だけでなく、ランダム試行を通過した `Sampled` も成功として扱います。一方、`Bounded`（状態数や深さの上限で打ち切られた）や `Unknown`（探索できなかった）は成功ではありません。

> **メモ** 「最初から検証結果を検査したい」ときは `try_explore`、「失敗したらテストを止めてよい」ときは `explore` や `assert_ok` を使う、というのが `verify` の基本方針です。`try_` 付きの API は失敗を値として返し、asserting な API はテストを失敗させます。

このテストでは、正しいモデルは次のように探索されます。

1. 開始状態：`{ locked: true, passed: false }`
2. `Unlock` → `{ locked: false, passed: false }`
3. そこから `Lock` → 開始状態に戻る、`Pass` → `{ locked: false, passed: true }`
4. 通過済みの状態では操作がない（deadlock は無視）

到達する状態は3つ、遷移は3本です。`check` はどの状態でも `passed && locked` にならないので、`broken` は空のまま。全状態を調べ尽くしたので `Proved` になります。

## 8.4 バグを仕込んで、検証器の腕を試す

正しいモデルが `Proved` になるだけでは、検証器が本当にバグを見つけられるのか分かりません。そこで、`bug: true` のモデルを探索し、期待通りの失敗が出るかを確かめます。これを**ミューテーションテスト**（変異テスト）と呼びます。

```blood
test "mutation gate catches the planted bug" {
    let sp = verify.spec<GateModel, GateState, GateAct>(GateModel { bug: true })
    let bad = sp.try_explore(.{ name: "gate-bug", deadlock: false }).verdict
    verify.breaks(
        "tailgate",
        bad,
        op: Option.Some("pass"),
        kind: Option.Some(verify.FailureKind.Custom("passed_while_locked")),
    ).assert_caught()
}
```

`verify.spec(...)` で `bug: true` のモデルを渡し、`try_explore(...).verdict` で結果 `bad` を取り出します。バグ付きモデルでは、開始状態（施錠中）から `Pass` が選べてしまい、`{ locked: true, passed: true }` に到達します。そこで `check` が `passed_while_locked` を報告するので、結果は `Violated { ... }` になります。

`verify.breaks("tailgate", bad, op: Option.Some("pass"), kind: Option.Some(verify.FailureKind.Custom("passed_while_locked")))` の第1引数 `"tailgate"` は、わざと仕込んだバグ（ミュータント）に付けた名前です。この呼び出しは、「`tailgate` が、操作 `"pass"` で、失敗種別 `passed_while_locked` として捕まっているか」を確認します。最後の `.assert_caught()` が、期待通りに捕まっていれば何もせず、捕まっていなければテストを失敗させます。

`op:` と `kind:` には `Option.Some(...)` を渡しています。`None` にすれば「操作や種類は問わない」という確認もできます。

これで、検証器が「正しいモデルは通し、バグ付きモデルは期待した理由で落とす」ことを両方向から確かめました。片方だけでは、検証器が何も見ていないだけかもしれません。両方向をテストしておくのが、検証器を使ったテストの作法です。

## 8.5 `verify` パッケージを依存に追加する

ここまでの example は標準ライブラリだけを使っていましたが、`verify` は別パッケージです。`package.blood` の `deps` に追加します。

```blood
Package {
    name: "ch08_verify"
    version: "0.1.0"
    deps: [Dep { name: "verify", source: .Blood }]
}
```

`source: .Blood` は「Blood リポジトリ内のパッケージ」という意味です。コマンドでも追加できます。

```sh
blood pkg add verify
```

本書の環境では、次のように表示されました。

```text
pkg: reconciled lockfile for verify
  + verify 0.1.0 (2d107f137191)
```

`blood pkg add verify` は依存を `package.blood` に追記するだけでなく、`package.lock` も更新します。実際に生成されたロックファイルは次のとおりです（抜粋）。

```blood
Lock {
  deps: [
    LockedDep {
      name: "verify"
      url: "https://github.com/anomalyco/blood.git"
      version: "0.1.0"
      ref: "refs/tags/v0.0.19"
      commit: "2d107f137191b2c89b36998034017627a48fbf34"
      hash: "blake3:bb86ae2aaf9c1f2d3bfd1e104877c48ea7acab8fa62a836935cc54aeada63147"
      path: "pkg/verify"
    }
  ]
}
```

使っているコンパイラと同じバージョンタグ（`v0.0.19`）の `verify` が固定されているのが分かります。`package.lock` はバージョン管理に含めるのがおすすめです。そうすれば、勉強会の参加者全員が同じ検証ライブラリを使えます。

## 8.6 テストを走らせる

第8章のテストは5本です。前半3本は `verify` を使わない普通のテストとプロパティテスト、後半2本がモデル検査とミューテーションゲートです。

```sh
blood test
```

```text
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
```

5本とも通れば、`clamp_percent` の性質と、改札モデルの安全性、そして検証器がバグを捕まえる能力の両方が確かめられたことになります。

## 8.7 わざと失敗してみる

### (1) `explored` ではなく `space` の `.verdict` を見ようとする

`try_explore` は `Explored { space, verdict }` を返しますが、asserting な `explore` は `Space` を返します。`explore` の戻り値に対して `.verdict` と書いてみましょう。

```blood
let space = sp.explore(.{ name: "gate-sound", deadlock: false })
assert space.verdict is .Proved { .. }
```

```text
[check] rejected unknown_field: no `verdict` field on verify.Space: it has `states`, `arrivals`, `depth`, ... (12 fields) (ch08.model checker proves the sound gate has no way to pass while locked) at main.blood:112:12 (expr 12)
```

`Space` にあるのは `states` や `arrivals`、`depth` などで、`verdict` はないよ、と教えてくれています。結果を自分で見たいなら `try_explore` を使います。`explore` は結果を確かめて失敗させるので、戻り値の `Space` をさらに調べたいとき以外は `try_explore` で `explored.verdict` を見るのが分かりやすいでしょう。

### (2) `assert_ok()` の戻り値を `assert` しようとする

```blood
assert explored.verdict.assert_ok()
```

```text
[check] rejected type_mismatch: expected `bool`, found `()` (ch08.model checker proves the sound gate has no way to pass while locked) at main.blood:112:12 (expr 11)
 --> main.blood:112:12
  |
112 |     assert explored.verdict.assert_ok()
error: 1 definition(s) refused
```

`assert_ok()` は `()` を返します。`assert` は `bool` を期待しているので型が合いません。`assert` を外して、`explored.verdict.assert_ok()` と文として呼びます。

### (3) バグを仕込んでいないモデルをミューテーションテストに渡す

ミューテーションテストの `GateModel { bug: true }` を `GateModel { bug: false }` に変えて `blood test` を走らせると、テストは失敗します（バグがないので検証器は `Proved` を返し、`verify.breaks` が「破られなかった」と報告する）。実際の出力を見てみましょう。

```text
"SURVIVED tailgate survived (proved 3 states, 3 edges): a check you have never seen fail proves nothing
" != ""
```

これは `verify.breaks(...).assert_caught()` が「ミュータントが生き残った（`SURVIVED`）」とテストを失敗させたときのメッセージです。「一度も失敗するのを見ていない検査は何も証明しない」——検証器のテスト自体をテストする、二重の構えになっています。

## 8.8 手を動かそう

**演習 8-1** 0..=100 に収める `clamp100(n: u64) -> u64` を書き、プロパティテストで**単調性**を確かめてください。単調性とは「`a <= b` ならば `clamp100(a) <= clamp100(b)`」という性質です。`verify.property` の中で `t.draw<u64>()` を2回呼んで `a` と `b` を作り、`a > b || clamp100(a) <= clamp100(b)` が常に成り立つことを確かめます。`seed` と `trials` は好みの値で構いません。

**演習 8-2** 上限つきカウンタのモデルを作って、モデル検査を体験してください。

- 状態 `CounterState { n: u64 }`、操作 `CounterAct { Inc }`、モデル `CounterModel { bug: bool }` を定義する。
- `init` は `n: 0`。`actions` は `s.n < 11` のとき `Inc` を返す。
- `step` は、`bug: false` なら `s.n < 10` のときだけ `n + 1` に進める。`bug: true` なら `s.n < 11` のとき `n + 1` に進めてしまう（上限10を超える）。
- `check` は `s.n > 10` のとき `verify.FailureId.invariant("inc", verify.FailureKind.Custom("over_limit"))` を追加する。
- `bug: false` のモデルが `Proved` になること、`bug: true` のモデルが `verify.breaks` で `op: Option.Some("inc")`、`kind: Option.Some(verify.FailureKind.Custom("over_limit"))` として捕まえられることをテストする。

解答は付録 D にあります（`examples/solutions/ch08.blood`）。

## 8.9 まとめ

- `verify.property(seed: ..., trials: ...) { mut t => ... }` で、ランダム生成によるプロパティテストを書ける。`t.draw<T>()` や `t.vec<T>(最大長) { ... }` で入力を取り出す。
- `verify.Model<状態, 操作>` は `init`・`actions`・`step`・`check` の4つのメソッドで状態機械を記述する。
- `verify.spec<M, S, A>(model)` で仕様を作り、`try_explore(.{ name, deadlock })` で探索して `Explored { space, verdict }` を得る。asserting な `explore` は `Space` を返す。
- `verdict.assert_ok()` は `()` を返すメソッド。`assert` を付けず文として呼ぶ。`Proved` や `Sampled` を成功として扱う。
- `verify.breaks(label, proof, op: ..., kind: ...).assert_caught()` で、仕込んだバグが期待通りの失敗として捕まるかを確かめる。
- `verify` は `deps: [Dep { name: "verify", source: .Blood }]` で追加し、`blood pkg add verify` で `package.lock` を更新できる。

次の章では、 `needs { std.tasks.Tasks }` を使って並行処理を書きます。`all`、`par_map`、`scope` / `fork`、`Atomic`、`race` と、テスト用の `PoolTasks` / `Deterministic` が登場します。
