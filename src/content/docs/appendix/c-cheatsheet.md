---
title: "付録 C 早見表"
description: "コマンド、パッケージ、型、構文、所有権、エフェクト、UI、Rust との対応表。"
---

詰まったときに開く早見表です。上から順に、コマンド、パッケージ、型、構文、エフェクト、テスト、並行性、CLI、UI、そして Rust との対応表を並べています。コードはすべて本書の example か、その最小形から取っています。

## C.1 コマンド

| コマンド | 何をする | 使う場面 |
| --- | --- | --- |
| `blood --version` | バージョンを表示する | 最初に確認。本書は `blood 0.0.19` |
| `blood new NAME` | 新しいパッケージの雛形を作る | 第1章。`examples/` を使うなら不要 |
| `blood check` | 型・所有権・エフェクトなどを検査する。テストは実行しない | エラーを素早く読むとき |
| `blood test` | パッケージ内の `test` をビルドして実行する | 変更のたびに走らせる |
| `blood run` | `entry` の `main` を実行する | 簡単な動作確認 |
| `blood build -o OUT` | ネイティブの実行ファイルを作る | 第6章・第10章 |
| `blood guide` / `blood guide language` | 公式ガイドを読む | 本書の先へ進むとき |
| `blood pkg add verify` | `verify` への依存を追加し、`package.lock` を更新する | 第8章 |

`blood test` の出力の読み方：

```text
ok listed=0 picked=6 executed=0 passed=6 failed=0 skipped=0 refused=0 cached=6
```

- `picked`：選ばれたテストの数、`passed`：成功した数、`failed`：失敗した数。
- `cached`：キャッシュから結果を再利用した数。ソースを変えれば再実行される。
- コンパイルエラーで定義が拒否されたときは `error: N definition(s) refused` と表示され、テストは走らない。
- キャッシュはパッケージ内の `.blood/` に作られる。バージョン管理するなら `.blood/` は無視する。

## C.2 パッケージとファイル

1ディレクトリ＝1パッケージです。最小構成は次のとおりです。

```blood
// package.blood
Package {
    name: "hello"
    version: "0.1.0"
    entry: "hello.main"
}
```

```blood
// main.blood
namespace hello

pub fn main() -> u8 needs { std.sys.Host } {
    0
}
```

| ファイル | 役割 |
| --- | --- |
| `package.blood` | パッケージ名、バージョン、`entry`（`blood run` / `blood build` で使う入口）、`deps` |
| `*.blood` | ソースファイル。先頭に `namespace パッケージ名.モジュール名` を書く |
| `package.lock` | 依存のバージョン固定。バージョン管理に含める |

- `import` や `use` はありません。`ch06.model.Book.from_parts` のようにフルパスで参照します。パッケージの外からは `パッケージ名.モジュール名.名前` です。
- テストだけのパッケージ（実行ファイルを作らない）は `entry` を省略できます。
- パスは Rust の `::` ではなく、`.` 区切りです。

### 可視性（`pub` / `priv` / 無印）

| 書き方 | 同じファイル | 同じパッケージの別ファイル | 他のパッケージ |
| --- | --- | --- | --- |
| `pub` | 見える | 見える | 見える（公開 API） |
| 何も書かない | 見える | 見える | 0.0.19 では見える（移行期。将来は非公開予定） |
| `priv` | 見える | 同じ namespace なら短い名前で見える。別 namespace からは呼べない | 見えない |

- 公開する定義とフィールドには `pub`、隠すものには `priv` を明示します。無印は 0.0.19 では公開扱いなので、新しく書くコードでは頼りません。
- `priv fn` は同じ namespace の兄弟ファイルから短い名前で呼べます。修飾名を使えるのは宣言ファイルだけ。`priv fn Type.method` は同じファイル内だけです。
- `priv` フィールドは、型のホーム（同じパッケージ・namespace）の外で組み立て・更新・書き込みできません（`privacy_violation` / `sealed_field_write`）。読み取りはユーザー型ならできる場合がありますが、API としてはメソッドを通します。
- テストは同じファイルでも、別ファイル（`*_tests.blood`）でも構いません。

## C.3 型とリテラル

| 型 | 説明 | 例 |
| --- | --- | --- |
| `bool` | 真偽値 | `true`, `false` |
| `u8`, `u32`, `u64` | 符号なし整数 | `0`, `42`, `0u64`, `1u64` |
| `i64` | 符号つき整数 | `-5`, `2`（型注釈や文脈で決まる） |
| `f32` | 単精度浮動小数 | `42.0`, `0.45`, `1_000.0` |
| `str` | 所有権を持つ文字列。伸縮できる。`Copy` ではない | `"Blood"`, `"$name"`, `"$id"` |
| `()` | 何も返さない | 戻り値なしの関数 |
| `Vec<T>` | 可変長配列 | `[1, 2, 3]`, `let xs: Vec<u64> = []` |
| `Option<T>` | あるかないか | `.Some(9)`, `.None` |
| `Result<T, E>` | 成功か失敗か。`E` は `struct` / `enum` | `.Ok(値)`, `.Err(エラー)` |
| `Map<K, V>` | キーと値の対応表。`K` は `Eq + Hash` | `Map.new()` |
| `Set<T>` | 重複しない集合 | `Set.new()` |

- 整数リテラルは、文脈から型が決まるときはサフィックス不要です。決まらないときは `0u64`、`1u64` のように型を付けます。
- 暗黙の型変換はほとんどありません。`u64` と `str` を `==` で比べると `type_mismatch` です。
- 文字列補間は `"こんにちは、$name！\n"`、式を埋め込むときは `"${e.id}"` のように `{}` を使います。
- `b"..."` はバイト列リテラルです（`std.sys.Fs.write(path, b"{not json")` のように使う）。
- 空のコレクションは型注釈が必要です：`let out: Vec<str> = []`。付け忘れると `dot_call` などで怒られます。

### `Vec<T>` と `str` のよく使うメソッド

| 操作 | 書き方 |
| --- | --- |
| 添字 | `xs[i]`（`i` は `u64` など） |
| 長さ | `xs.len()` |
| 追加 | `xs.push(x)`（`x` の所有権を移す） |
| 削除 | `xs.remove(i)`（範囲外なら `std.NotFound` で失敗。`?` で扱う） |
| 変換・絞り込み | `xs.filter { x => ... }`、`xs.map { x => ... }`、`xs.fold(0) { acc, x => ... }` |
| 並べ替え | `scores.sort_by { a, b => b.cmp(a) }`（`mut` レシーバか `move` 引数） |
| 借用ビュー | `xs.view_of()`（`par_map` などに渡す） |
| 文字列 | `s.contains(word)`、`s.ends_with("\n")`、`s.trim()`、`s.split(" ")`、`s.push(x)`、`s.clone()` |
| 複製 | `x.clone()` |

## C.4 変数と制御構文

```blood
let x: u64 = 0          // 型注釈は必要に応じて
let xs: Vec<u64> = []   // 空の Vec は型注釈が必須
let y = "Blood"
```

- **`let` で宣言した変数は書き換え可能です。`let mut` はありません。**
- 文の終わりの `;` は不要です（書いても通ります）。ブロックの最後の式が値になります。
- コメントは `//` と `///`（ドキュメントコメント）。`/* ... */` はありません。
- 文と式の区別は、関数の最後の式が戻り値になることを思い出すと分かりやすいです。

```blood
// if は式
let mark = if done { "x" } else { " " }

// 状態つき loop
pub fn sum_to(n: u64) -> u64 {
    loop (i: u64 = 1, acc: u64 = 0) {
        if i > n { break acc }
        continue(i + 1, acc + i)
    }
}

// while
let i = n
while i > 0 {
    i -= 1
}

// for の範囲とコレクション
for i in 0..n { ... }       // 0 <= i < n
for i in 1..=n { ... }      // 1 <= i <= n
for x in xs { ... }         // xs を借りるだけ（ループ後も xs は使える）
for x in mut xs { ... }     // xs の要素を書き換える
for x in move xs { ... }    // xs の所有権ごと要素を取り出す
for _ in 0..n { ... }       // 値を無視して n 回
```

- `if` を値として使うときは、全分岐が同じ型を返します。`else` のない `if` は `()` 型です。
- `loop (状態...)` は `continue(新しい値, ...)` で次の周回へ、`break 値` で抜けます。状態変数の順番どおりに渡します。
- `return 値` で早期リターン。関数の最後の式も戻り値です。

## C.5 データ定義・メソッド・パターンマッチ

```blood
// フィールドに既定値を持てる構造体
struct Model {
    cleanup: bool = true
    aliases: bool = false
}

// 列挙型（ユニットバリアントと、名前付きフィールドのバリアント）
enum Command {
    List,
    Add { title: str },
}

// メソッドと関連関数
struct Entry { id: u64, title: str, done: bool }

pub fn Entry.new(id: u64, title: str) -> Entry {
    Entry { id, title: title.clone(), done: false }   // フィールド省略記法
}

pub fn Entry.finish(mut e: Entry) {
    e.done = true
}
```

- メソッド定義は `fn 型名.メソッド名(レシーバ, ...)`。書き換えるレシーバは `mut e: Entry` で、呼び出しは `e.finish()`（呼び出し側に `mut` は書かない）。
- 構造体更新構文：`Task { status: 新しい値, ..t }`。残りのフィールドを `t` から移すので、`t` は `move t: Task` で受ける。
- リテラルのフィールドには `title: title.clone()` のように書け、変数名と同じなら `id` と省略できる。

```blood
match cmd {
    .Add { title } => ...,
    .List => ...,
    _ => ...,
}

match change {
    Msg.Cleanup => s.cleanup = !s.cleanup,
    Msg.Reverse => s.reversed = !s.reversed,
}
```

- 式の中では `Priority.Low` または文脈が分かるとき `.Low`。`match` の腕では `.Cleanup`、`Type.Cleanup`、ワイルドカード `_` が使えます。
- `match` は網羅的でなければ `non_exhaustive_match` になります。
- バリアントの判定：`assert x is .Some(5)`、`assert explored.verdict is .Proved { .. }`。
- `let ... else`：`let .Some(i) = l.find_index(id) else { return false }`。`else` ブロックは必ず抜けます。

### `@derive` とトレイト

```blood
@derive(Copy, Eq, Hash)
struct GateState { locked: bool, passed: bool }

@derive(std.Json, std.Eq)
pub struct Entry { pub id: u64, pub title: str, pub done: bool }

@derive(cli.Command)
@cli.Command(name: "reading-log", about: "読書メモを JSON ファイルに残す")
pub enum Command { ... }
```

| derive | 何のため | 注意 |
| --- | --- | --- |
| `Copy` | 代入や引数渡しでコピーになる | すべてのフィールドが `Copy` な型だけ。`str` を含む型には付けられない |
| `Eq` | `==` で比べる | 比較したい型に |
| `Hash` | `Map` / `Set` のキーにできる | `Eq` と一緒に付けることが多い |
| `std.Json` | JSON へのエンコード・デコード | 入れ子の要素型にも必要 |
| `cli.Command` | CLI のサブコマンド定義 | `@cli.Command(...)` 属性と一緒に使う |

```blood
pub trait Priced {
    fn price(x: Self) -> u64;
}

impl Priced for Tea {
    fn price(x: Tea) -> u64 { x.cups * 300 }
}

pub fn total_prices<T: Priced>(items: Vec<T>) -> u64 {
    let sum: u64 = 0
    for item in items {
        sum += Priced.price(item)   // ジェネリックな文脈では トレイト名.メソッド(値)
    }
    sum
}
```

- ジェネリック関数：`fn bigger<T: std.Ord + std.Copy>(a: T, b: T) -> T`。呼び出しは `bigger<u64>(3, 9)`。
- ジェネリック構造体のリテラルは型注釈が必要：`let p: Pair<u64, str> = Pair { first: 7, second: "blood" }`。
- 境界で使う標準トレイト：`std.Ord`（`>` で比較）、`std.Copy`（コピー可能）。

## C.6 所有権と借用

| やりたいこと | 定義側 | 呼び出し側 | 呼び出し後の値 |
| --- | --- | --- | --- |
| 読むだけ（既定） | `x: T` | `f(x)` | そのまま使える |
| 書き換える | `mut x: T` | `f(mut x)` | 書き換わっている。使える |
| 所有権を渡す | `move x: T` | `f(move x)` | 使えない（移動済み） |
| 独立したコピーを渡す | `x: T` | `f(x.clone())` | 元の値は使える |

- `mut` と `move` は引数の**前**に書きます。`x: mut T` ではありません。
- メソッドの `mut` レシーバは定義側だけ：`fn Entry.finish(mut e: Entry)`、呼び出しは `e.finish()`。
- `for x in xs` は借りる、`for x in mut xs` は書き換える、`for x in move xs` は所有権を取り出す。
- read パラメータからフィールドや `..t` で所有権を持ち出すと `moved_read_param`。`move t: T` にするか `.clone()` します。
- `mut` パラメータをそのまま所有値として返すと `view_escapes`。`move` に変えるか `.clone()` します。
- 借用のまま返す上級の書き方：`-> view T from { scores }`。
- 移動後の値を使うと `use_after_move`。`mut` 忘れは `convention_mismatch`。

## C.7 失敗・エフェクト・環境

```blood
// 失敗を宣言する
pub fn withdraw(balance: u64, amount: u64) -> u64 fails { AccountError } {
    if amount == 0 { fail .Zero }
    if amount > balance { fail .Insufficient { balance, amount } }
    balance - amount
}

// 伝播する（?）／捕まえる（try ... catch）／既定値（??）
fn f() -> u64 fails { AccountError } {
    let left = try {
        withdraw(100, 30)?
    } catch {
        AccountError.Zero => 0,
        AccountError.Insufficient { balance, amount } => 0,
    }
    let x = withdraw(100, 30) ?? 0
    left + x
}
```

| 書き方 | 意味 |
| --- | --- |
| `fn f(...) -> T fails { E }` | `E` で失敗しうる関数。`E` は `struct` か `enum`（`str` は不可） |
| `fail E { ... }` / `fail .Variant` | 失敗させる |
| `expr?` | 失敗を上位へ伝播する。テストの中ではテスト失敗になる |
| `try { ... ? ... } catch { パターン => 値 }` | 失敗を捕まえて値を返す。腕は網羅するか `_ =>` |
| `expr ?? 既定値` | `Option` の `.None` や `fails` 付き呼び出しの失敗を既定値にする。**`Result` には使えない** |
| `Result<T, E>` + `.unwrap_or(既定値)` | `Result` の既定値取り出し |
| `requires 条件` | 入口の事前条件。破ると実行時トラップ |
| `ensures { r => 条件 }` | 出口の事後条件。`r` が戻り値。破ると実行時トラップ |
| `defer 式` | スコープを抜けるときに必ず実行（逆順）。トラップ時は走らない |
| `errdefer 式` | 失敗で抜けるときだけ実行。`defer` とまとめて、登録した逆順に走る |
| `needs { サービス }` | 必要な環境サービスを宣言する |
| `provide { 層 } { ... }` | ルートでサービス層を差し込む |

### サービスと層

| サービス | 主な操作 | テスト用の層 | メモ |
| --- | --- | --- | --- |
| `std.sys.Stdio` | `write_out(text)?`、`eprintln(text)` | — | 標準出力・標準エラー |
| `std.sys.Fs` | `read_text(path)?`、`write(path, b"...")?`、`write_atomic(path, bytes)?`、`open(path, std.sys.OpenHow.Truncate)?`、`write_all(fd, text)?`、`close_quiet(move fd)` | `std.sys.MemFs` | 実環境は `std.sys.SystemFs` |
| `std.sys.Clock` | `now()` | `std.sys.Clock.Fixed` | 実環境は `std.sys.Clock.Live` |
| `std.sys.Host` | `std.sys.Fs` や `std.sys.Stdio` などをまとめて使える | — | `main` の `needs` に書く |
| `std.tasks.Tasks` | 並行構文（C.8） | `std.tasks.PoolTasks`、`std.tasks.Tasks.Deterministic` | 第9章 |

- ファイルの読み書きは `std.sys.Fs` を使う関数に `needs { std.sys.Fs }` を付けます。`write_atomic` は `Vec<u8>` を取るので、`std.bytes.of_str(text)` で文字列をバイト列にします。
- `MemFs` の中身は `provide` ブロックごとに新品です。テストの間で共有されません。
- `main` はルートなので、`needs { std.sys.Host }` を書くとホストの既定の層が使えます。個別の層に差し替えたいときは `provide` を使います。

## C.8 テスト・検証・並行性

### テスト

```blood
test "greet includes the name" {
    assert greet("Blood") == "こんにちは、Blood！\n"
    assert greet("人間") == "こんにちは、人間！\n"
}

test "save_flag works under MemFs" {
    provide { std.sys.MemFs } {
        save_flag("/flag.txt", true)?
        assert std.sys.Fs.read_text("/flag.txt")? == "on"
    }
}
```

- `#[test]` は不要。`test "名前" { ... }` をパッケージ内のどこに書いても `blood test` が集めます。
- `assert 条件` は文です。`assert_eq!` はなく、`assert a == b` と書きます。
- テストの中では `?` がそのままテスト失敗になります（テストに `fails` は書きません）。
- `provide { ... } { ... }` で、テストの中だけ現実を差し替えられます。

### 検証（`verify` パッケージ）

```blood
// package.blood
Package {
    name: "ch08_verify"
    version: "0.1.0"
    deps: [Dep { name: "verify", source: .Blood }]
}
```

```blood
// プロパティテスト
verify.property(seed: 42u64, trials: 200u64) { mut t =>
    let n = t.draw<u64>()
    let xs = t.vec<u64>(16u64) { mut t => t.draw<u64>() }
    clamp_percent(clamp_percent(n)) == clamp_percent(n) && clamp_percent(n) <= 100
}

// モデル検査
let sp = verify.spec<GateModel, GateState, GateAct>(GateModel { bug: false })
let explored = sp.try_explore(.{ name: "gate-sound", deadlock: false })
assert explored.verdict is .Proved { .. }
explored.verdict.assert_ok()          // assert は付けない（() を返す）

// バグを仕込んだモデルを検証器が捕まえるか
let bad = sp.try_explore(.{ name: "gate-bug", deadlock: false }).verdict
verify.breaks(
    "tailgate",
    bad,
    op: Option.Some("pass"),
    kind: Option.Some(verify.FailureKind.Custom("passed_while_locked")),
).assert_caught()
```

- `verify.Model<状態, 操作>` のメソッドは `init`、`actions`、`step`、`check`。
- `sp.try_explore(...)` は `Explored { space, verdict }`、`sp.explore(...)` は `Space` を返す。
- `Proof` は `Proved`、`Bounded`、`Sampled`、`Violated`、`Unknown`。`assert_ok()` は `Proved` と `Sampled` を成功として扱う。
- `verify.breaks(...).assert_caught()` は、`Violated` にならなかった（`Proved` / `Bounded` / `Sampled` / `Unknown` の）検証結果を「`SURVIVED`」としてテスト失敗させます。
- 依存を追加したら `package.lock` も一緒に管理します。コマンドは `blood pkg add verify`。

### 並行性

```blood
// 2つの腕を並行に走らせ、両方待つ
pub fn parallel_add(x: u64, y: u64) -> u64 needs { std.tasks.Tasks } {
    let (a, b) = all { x * 2, y + 3 }
    a + b
}

// 並列 map（入力順を保つ）
pub fn squares(xs: Vec<u64>) -> Vec<u64> needs { std.tasks.Tasks } {
    std.tasks.par_map(xs.view_of()) { x => x * x }
}

// scope の中で fork。Task はリニアなので join_ok などで必ず消費する
pub fn count_parallel(n: u64) -> u64 needs { std.tasks.Tasks } {
    let counter = std.sync.Atomic.new<u64>(0u64)
    scope {
        for _ in 0..n {
            let t = fork { counter.fetch_add(1u64, std.sync.Ordering.Relaxed) }
            let _ = std.tasks.Task.join_ok(move t)
        }
    }
    std.sync.Atomic.into_inner(move counter)
}

// race は最初の結果、race_ok は最初の成功
pub fn first_of(a: u64, b: u64) -> u64 needs { std.tasks.Tasks } {
    race { a, b }
}

// テストでは層を差し込む
test "eight forked tasks increment once each" {
    provide { std.tasks.PoolTasks } {
        assert count_parallel(8) == 8
    }
}
```

| 書き方 | 意味 |
| --- | --- |
| `all { 式1, 式2 }` | 全腕の結果を待ち、タプルで返す |
| `std.tasks.par_map(xs.view_of()) { x => ... }` | 並列変換。出力順は入力順のまま |
| `scope { ... }` | 子タスクの寿命の境界。抜けるときに待ち合わせる |
| `fork { 式 }` | `scope` 内でタスクを起動し、リニアな `std.tasks.Task` を返す |
| `std.tasks.Task.join_ok(move t)` | タスクの完了を待ち、結果を受け取る（失敗しないタスク） |
| `race { 腕1, 腕2 }` | 最初に返った値（または失敗）を採用。負けた腕はキャンセルして待つ |
| `race_ok { 腕1, 腕2 }` | 最初に成功した値を採用。失敗した腕は他をキャンセルしない |
| `std.sync.Atomic.new<T>(初期値)` | 複数タスクから安全に更新できる値 |
| `Atomic.fetch_add(v, std.sync.Ordering.Relaxed)` | 加算して前の値を返す。単純なカウンタ向き |
| `std.sync.Atomic.into_inner(move counter)` | アトミックでなくした値を取り出す |
| `std.tasks.fiber_sleep(ns)` | ナノ秒待つ |
| `provide { std.tasks.PoolTasks }` | 実スレッドの層（並列性・競合を確かめる） |
| `provide { std.tasks.Tasks.Deterministic }` | 決定的な順序の層（論理を再現しやすくテストする） |

## C.9 JSON と CLI

```blood
// モデル：JSON に保存できる形
@derive(std.Json, std.Eq)
pub struct Entry {
    pub id: u64,
    pub title: str,
    pub done: bool,
}

@derive(std.Json, std.Eq)
pub struct Log {
    pub entries: Vec<Entry>,
}
```

```blood
// 読み書き
let text: str = std.sys.Fs.read_text(path)?
let log = std.json.decode<Log>(text)?
let out = std.json.encode<Log>(log)
std.sys.Fs.write_atomic(path, std.bytes.of_str(out))?
```

- `std.json.encode<T>(値)` は `str` を返し、`std.json.decode<T>(text)` は `T` を返します（失敗は `std.json.Bad`）。
- `std.sys.IoError { kind: .NotFound, .. }` でファイル不在を区別できます。ほかの `IoError` や `std.Malformed`、`std.json.Bad` は `catch` で分けます。
- `@derive(std.Json)` は、保存する親の型だけでなく、その要素の型にも必要です。

```blood
// CLI の定義
@derive(cli.Command)
@cli.Command(name: "reading-log", about: "読書メモを JSON ファイルに残す")
pub enum Command {
    @cli.Command(help: "読書メモを追加する")
    Add {
        @cli.Command(positional: true, help: "本のタイトル")
        title: str,
    },
    @cli.Command(help: "読書メモを一覧する")
    List,
    @cli.Command(help: "読了にする")
    Done {
        @cli.Command(positional: true, help: "エントリ番号")
        id: u64,
    },
}
```

```blood
// 入口
pub fn main() -> u8 needs { std.sys.Host } {
    let args = std.os.args()               // プログラム名を除いた argv[1..]
    let cmd: Command = try {
        cli.parse<Command>(args)?
    } catch {
        u => return cli.report(u),         // ヘルプなら 0、エラーなら 2
    }
    let text: str = try {
        execute(cmd, "reading-log.json")?
    } catch {
        StoreError { message } => {
            std.sys.Stdio.eprintln("reading-log: $message")
            return 1
        },
    }
    ...
    0
}
```

- `cli.parse<T>(args)` は失敗を `cli.Usage` で返します。`cli.report(u)` がヘルプ／エラーを表示し、`0` か `2` の終了コードを返します。
- 終了コード：成功 `0`、アプリのエラー `1`、CLI の使い方のエラー `2`。
- `std.os.args()` はプログラム名を含みません（`argv[1..]`）。

## C.10 UI と WebAssembly（寄り道）

```blood
// tools/ui-preview/switches.blood の骨格
namespace preview

@derive(Copy)
enum Msg { Cleanup, Aliases, Reverse, Availability }

struct Model {
    cleanup: bool = true
    aliases: bool = false
    reversed: bool = false
    disabled: bool = false
}

pub fn draw(s: Model, mut v: ui.View<Msg>) {
    v.key(.Char { ch: 'r' }, ui.Mods {}, Msg.Reverse)
    let st = v.style(ui.Style { pad: ui.Insets.xy(0.0, 4.0), snap_children: true })
    v.col("general", ui.Box { style: st }, |mut v| {
        ui.kit.switch(mut v, "cleanup", "Clean up speech", s.cleanup, Msg.Cleanup, .Dark)
        // ...
    })
}

pub fn on(mut s: Model, move change: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> {
    match change {
        Msg.Cleanup => s.cleanup = !s.cleanup
        // ...
    }
    cmds
}
```

| 要素 | 意味 |
| --- | --- |
| `Model` | 画面の状態。既定値で作れる（`Model {}`） |
| `Msg` | ユーザー操作を表す列挙型。`ui.View<Msg>` に載せる |
| `draw(s, mut v)` | 状態から画面とメッセージを宣言する。ブラウザや DOM は触らない |
| `on(mut s, move msg, move cmds)` | メッセージで状態を更新し、次のコマンドを返す |
| `v.col(key, ui.Box { ... }, |mut v| { ... })` | 縦並びコンテナ。キーは兄弟の中で一意で安定させる |
| `ui.kit.switch(mut v, key, label, value, msg, .Dark)` | スイッチを置く |
| `v.key(.Char { ch: 'r' }, ui.Mods {}, Msg.Reverse)` | キーにメッセージを割り当てる |
| `v.describe(ui.DISABLED, "")` | 無効状態を支援技術に伝える |
| `v.style(ui.Style { ... })` | このフレーム用のスタイルを作り、`StyleId` を受け取る |

ビルドと配信（Blood リポジトリのルートで）：

```sh
BLOOD=/absolute/path/to/blood tools/ui-preview/build.sh
# 既定のビューは tools/ui-preview/switches.blood、出力は target/ui-preview/

PREVIEW_HEIGHT=220 BLOOD=/absolute/path/to/blood tools/ui-preview/build.sh path/to/view.blood target/my-view

python3 -m http.server 8765 --bind 127.0.0.1 --directory target/ui-preview
# ブラウザで http://127.0.0.1:8765/ を開く
```

`build.sh` は `--cdylib` を使います。公式ガイドの表記は `--emit cdylib` です。

| 事実 | 値・挙動 |
| --- | --- |
| 必要なもの | `blood`、`rsync`、sha256 を計算できるコマンド（`sha256sum` か `shasum`）。`bun` は任意の `replay.js` 用 |
| staging | `.blood/ui-preview/` に `std`、`pkg/verify`、`pkg/abi`、`pkg/ui`、`pkg/preview` をコピーしてからビルド |
| Wasm ビルド | `blood --db db build preview --cdylib --target wasm32-unknown-unknown -o surface.wasm` |
| 再ビルド | 入力が同じなら `preview: reused identical Wasm inputs` と表示され、前回の結果を再利用 |
| `surface.wasm` | 712,530 バイト。`gzip -9` で 254,019 バイト。Wasm import は 0 個 |
| フレームヘッダ | 128 バイト（32 個の 32 ビットワード）。7つの GPU プレーン（quads / tris / icons / runs / glyphs / strokes / images）の件数など |
| 描画経路 | WebGPU（`ui.wgsl`）と Canvas 2D フォールバック。どちらも角丸クリップを扱う |
| HTML オーバーレイ | ボタン・スイッチのフォーカスとアクセシビリティ、テキスト入力、64 ビット ID の表示 |
| キー操作 | `Tab` でフォーカス、`R` で行の入れ替え、`Space` でスイッチ、`D` で無効化の切り替え |
| T3 Code のプレビュー | サーバ側 Chrome が `--disable-gpu` のため WebGPU 不可。Canvas 2D フォールバックで動作する |
| WebGPU を見るには | 通常の Chrome で `http://127.0.0.1:8765/` を開く |

## C.11 Rust との対応表

| やりたいこと | Rust | Blood |
| --- | --- | --- |
| 再代入できる変数 | `let mut x = 0;` | `let x = 0`（`let mut` は `old_syntax`） |
| 文の区切り | `;` が必要 | 不要。最後の式が値。`;` を書いても通る |
| 読み取り借用の引数 | `x: &T` | `x: T`（既定で read 借用） |
| 可変借用の引数 | `x: &mut T`、呼び出し `f(&mut x)` | `mut x: T`、呼び出し `f(mut x)` |
| 所有権を移す引数 | `x: T`、呼び出し `f(x)`（既定で移動） | `move x: T`、呼び出し `f(move x)` |
| 複製 | `x.clone()` | `x.clone()`（同じ） |
| コピー型 | `#[derive(Copy, Clone)]` | `@derive(Copy)` |
| パス | `std::fs::read` | `std.sys.Fs.read_text`（`.` 区切り） |
| モジュール | `mod` + `use` | ファイル先頭の `namespace`、`use` なしでフルパス参照 |
| 可視性 | `pub`、`pub(crate)`、非公開 | `pub`、`priv`（ホームの外に非公開）。無印は 0.0.19 では公開扱い（将来は非公開予定） |
| 文字列 | `String` と `&str` | `str`（所有権を持ち、伸縮できる。`Copy` ではない） |
| 文字列の整形 | `format!("...")` | `"$name"`、`"${expr}"` |
| 標準出力 | `println!` / `eprintln!` | `std.sys.Stdio.write_out(text)?` / `std.sys.Stdio.eprintln(text)` |
| 文字列と数値の変換 | `to_string()` / `parse()` | `"$n"` で文字列化。数値化は明示的な変換（`$n` の逆は型で扱う） |
| `Vec` リテラル | `vec![1, 2, 3]` | `[1, 2, 3]`（型は文脈から。空なら `let xs: Vec<u64> = []`） |
| `Option` | `Some(x)` / `None` | `.Some(x)` / `.None`（式では先頭に `.`、`Option.Some(x)` も可） |
| `Result` | `Ok(x)` / `Err(e)` | `.Ok(x)` / `.Err(e)` |
| エラー伝播 | `?`（`Result` と `Option`） | `?`（`fails` の伝播。`Option` / `Result` を返す関数では `.None` / `.Err` で早期リターン）。`Option` の既定値は `??`、取り出しは `let else` / `match` |
| エラー型 | `Result<T, E>`、`Box<dyn Error>` | `fails { E }` + `try` / `catch`。`E` は `struct` / `enum` |
| 既定値 | `unwrap_or` | `??`（`Option` と `fails` 呼び出し）、`Result` は `.unwrap_or` |
| 後始末 | `Drop` 実装 | `defer` / `errdefer` |
| 依存の注入 | trait オブジェクトや DI | `needs { サービス }` / `provide { 層 }` |
| クロージャ | `\|x\| x + 1` | `{ x => x + 1 }` |
| `HashMap` / `HashSet` | `HashMap` / `HashSet` | `Map<K, V>` / `Set<T>` |
| トレイトのジェネリクス | `fn f<T: Trait>(x: T)`、`T::method(x)` | `fn f<T: Trait>(x: T)`、`Trait.method(x)` |
| 派生 | `#[derive(Debug, Clone)]` | `@derive(Copy, Eq, Hash)` など |
| 属性 | `#[command(...)]` | `@cli.Command(...)` |
| テスト | `#[test] fn t()`、`assert_eq!` | `test "..." { assert a == b }` |
| モック | モックライブラリや trait 差し替え | `provide { std.sys.MemFs } { ... }` |
| ブロックコメント | `/* ... */` | なし（`//` を行ごとに。`/*` は `syntax_error`） |

## C.12 はまりどころチェックリスト

- [ ] `let mut` と書いていないか → `let`
- [ ] 空の `Vec` に型注釈を付けたか → `let xs: Vec<u64> = []`
- [ ] `mut` / `move` は引数の前か → `mut x: T` / `move x: T`、呼び出し `f(mut x)` / `f(move x)`
- [ ] 書き換えたい `for` は `for x in mut xs`、所有権を取り出したいなら `for x in move xs`
- [ ] `str` を `Copy` の型にしていないか → `Copy` は小さい値だけ
- [ ] `??` を `Result` に使っていないか → `.unwrap_or`
- [ ] `?` を使う関数の `fails` を書いたか。テストなら `?` のままでよい
- [ ] サービスを使う関数に `needs`、テストや `main` のルートに `provide` を書いたか
- [ ] `main` は `needs { std.sys.Host }`。個別の `needs { std.tasks.Tasks }` を `main` に書いていないか
- [ ] 公開は `pub`、隠すものは `priv` を明示したか（無印は 0.0.19 では公開扱い）
- [ ] `@derive(std.Json)` を親の型と要素の型の両方に付けたか
- [ ] `assert_ok()` を `assert` で包んでいないか → 文として呼ぶ
- [ ] `explore` は `Space`、`try_explore` は `Explored { space, verdict }` を返す
- [ ] `fork` は `scope` の中か。`Task` は `join_ok(move t)` などで消費したか
- [ ] `verify` の依存を `package.blood` と `package.lock` に入れたか
- [ ] テストが `cached=` で古い結果のままになっていないか（ソースを変えれば再実行される）
- [ ] UI のビューは `BLOOD=/絶対パス/to/blood` でビルドし、HTTP サーバ経由で開いたか
- [ ] T3 Code のプレビューで WebGPU が出なくても、Canvas 2D フォールバックなら正常か
- [ ] 暗号・TLS は学習の範囲外。本番利用禁止の機能をサンプルに混ぜていないか
