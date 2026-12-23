---
title: "付録 B 診断メッセージの読み方"
description: "Blood のコンパイルエラーを題材に、診断の読み方と直し方を辞典としてまとめる。"
---

本書の「わざと失敗してみる」で実際に出た診断を、読み方の練習帳としてまとめた付録です。載せている英文は、Blood 0.0.19 の検証環境で実際に表示されたものを中心にしています。

行番号、`expr` の番号、パッケージ名や定義名は、コードの書き方やファイル構成で変わります。大事なのは、**どの段階の、どのコードの、何が問題だと言っているか**を拾うことです。

## B.1 診断の解剖

典型的な診断は、次のような形をしています。

```text
[check] rejected type_mismatch: expected `str`, found `u64` (demo.main) at main.blood:4:19 (expr 2)
   --> main.blood:4:19
    |
  4 |     std.sys.Stdio.write_out(greet(42))?
    |                                   ^^
  hint: ...
error: 1 definition(s) refused
```

| 部分 | 例 | 意味 |
| --- | --- | --- |
| 段階 | `[check]` | コンパイラのどの処理で拒否されたか（B.1 の表） |
| 判定 | `rejected` | その定義を受け付けられなかった |
| コード | `type_mismatch` | 診断の種類。機械にも人間にも読める短い名前 |
| 説明 | `` expected `str`, found `u64` `` | 何を期待したのに、実際は何だったか |
| 定義 | `(demo.main)` | どのパッケージの、どの定義か |
| 位置 | `at main.blood:4:19 (expr 2)` | ファイル名・行・桁と、式の番号 |
| 抜粋 | `--> main.blood:4:19` 以下 | 該当行と、ときどき `^` の目印 |
| ヒント | `hint: ...` | 直し方の候補。付いていることが多い |
| 締め | `error: 1 definition(s) refused` | この実行で拒否された定義の数 |

### 段階（`[load]` / `[expand]` / `[access]` / `[check]`）

| 印 | おもに何を見る段階 | 出やすいコード |
| --- | --- | --- |
| `[load]` | ファイルの読み込み、構文、名前の解決 | `old_syntax`、`unbound_name`、`syntax_error` |
| `[expand]` | `@derive` など、展開してから分かること | `derive_attr` |
| `[access]` | 所有権、借用、移動 | `moved_read_param`、`use_after_move`、`view_escapes` |
| `[check]` | 型、失敗、環境、可視性、網羅性、トレイト実装 | `type_mismatch`、`unhandled_failure`、`service_wiring`、`non_exhaustive_match`、`trait_impl` など |

段階はあくまで「どのへんで気づいたか」です。バージョンによって段階が変わることがあるので、段階名だけで決めつけず、メッセージとコードを読みます。

### 英文メッセージのよく出る形

| 英語の表現 | 読み方 |
| --- | --- |
| `expected A, found B` | `A` を期待したが、`B` が来た |
| `` no `field` field on Type: it has ... `` | その型にそのフィールドはない。あるのは… |
| `` no arm matches `Variant`; add an arm for each, or a `_ =>` arm `` | `match` にそのバリアントの腕がない。追加するか `_ =>` を |
| `X is not bound; did you mean Y?` | `X` という名前が見つからない。もしかして `Y`？ |
| `use of moved value` | 移動済みの値を使おうとしている |
| `cannot move out of read parameter` | read パラメータ（借用）から所有権を持ち出そうとしている |
| `borrowed view ... past its lender` | 借用が、持ち主より長生きしようとしている |
| `... which the enclosing definition does not hold` | その関数が、必要なサービスや失敗を宣言していない |
| `... which no layer provides` | ルートで層が差し込まれていない |
| `no impl of Trait for Type` | その型にトレイトの実装がない |
| `` its type has no `Trait` impl `` | `@derive` するには、要素の型がそのトレイトを実装している必要がある |
| `` fork must appear inside a `scope { ... }` block `` | `fork` は `scope` の中だけで使える |
| `priv struct literal` | `priv` のフィールドをホーム（同じパッケージ・namespace）の外で組み立てようとしている |

### 診断を読む4ステップ

1. **段階とコードを見る。** `[check] rejected type_mismatch` なら「型の段階で型の不一致」。
2. **説明の主語を探す。** 「何が」「何を期待されて」「実際は何だったか」を拾う。`expected` と `found`、`which` の先行詞が手がかり。
3. **位置を見る。** `at ファイル:行:桁` と `-->` の抜粋で、どの行かを確認する。移動元など、別の場所を指すこともある。
4. **`hint:` を読んで直す。** ヒントが状況に合わないこともあるので、まずは一番素直な直し方を試し、`blood check` か `blood test` を再実行する。

> **メモ** `blood check` は型やエフェクトを検査するだけで、テストは実行しません。成功すると `ok: check` と出ます。`blood test` はテストをビルドして実行し、`ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0` のように結果を出します。`cached=3` は、その回にキャッシュから結果を再利用したテストの数です。

## B.2 テーマ別・診断辞典

### B.2.1 型・名前・基本構文（第1・2・7章）

#### `type_mismatch` — 型の取り違え（第1章）

```blood
std.sys.Stdio.write_out(greet(42))?
```

```text
[check] rejected type_mismatch: expected `str`, found `u64` (demo.main) at main.blood:4:19 (expr 2)
```

`greet` の引数は `str` なのに、`42` は整数リテラルで `u64` と推論されました。`greet("42")` のように文字列を渡すか、`"$n"` で文字列にします。

#### `service_wiring` — `main` から `needs` を外した（第1章）

```blood
pub fn main() {
    let _ = std.sys.Stdio.write_out("hi")
}
```

```text
[check] rejected service_wiring: this call needs `std.sys.Stdio`, which the enclosing definition does not hold — write `needs { std.sys.Stdio }` on it, or provide it at the root (diagx.main) at main.blood:3:13 (expr 1)
  hint: add `needs { std.sys.Stdio }` after the return type (`fn f(...) -> R needs { std.sys.Stdio }`), or wire it at a root (`main` / `test`) with `provide { std.sys.Stdio } { ... }` (or `provide { std.sys.Stdio = MyLayer } { ... }`)
```

`std.sys.Stdio.write_out` は標準出力を使うので、呼び出し元に `std.sys.Stdio` が必要です。`pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError }` のように書きます。

#### `old_syntax` — `let mut`（第2章）

```blood
let mut i: u64 = 0
```

```text
[load] rejected old_syntax: `let mut` was removed; write `let` instead (locals are mutable until borrowed) (main.blood) at main.blood:3:9
```

Blood のローカル変数は `let` だけで書き換えられます。`let` に直します。

#### `dot_call` — 空の `Vec` の型が決まらない（第2章）

```blood
let xs = []
xs.len()
```

```text
[check] rejected dot_call: len (diagx.bad) at main.blood:4:5 (expr 2)
 --> main.blood:4:5
  |
4 |     xs.len()
  hint: `x.len()` is the length method on `str`, `[T]`, `[T; N]`, `Vec<T>`, `Map<K, V>`, `Set<T>` and `std.bytes.Bytes`; this receiver declares no `len`, so check its type
error: 1 definition(s) refused
```

`[]` だけでは要素の型が決まらないので、`xs` の型が決まらず、`.len()` も見つかりません。`let xs: Vec<u64> = []` のように型注釈を付けます。

#### `type_mismatch` — 型の違う値を比較した（第2章）

```blood
let n: u64 = 3
let s: str = "3"
n == s
```

```text
[check] rejected type_mismatch: expected `u64`, found `str` (diagx.bad) at main.blood:5:5 (expr 4)
```

`n` は `u64`、`s` は `str` です。Blood は暗黙の型変換をほとんどしません。`"$n" == s` のように文字列に揃えるか、数値にするならパースします。

#### `syntax_error` — `/* */` のブロックコメント（Rust 経験者向け）

```blood
/* block comment */
```

```text
[load] rejected syntax_error: Blood has no `/*` block comments; write each line as a `//` comment (main.blood) at main.blood:2:1
```

コメントは `//` と `///` を使います。`/* ... */` はありません。

### B.2.2 所有権と借用（第3・4・7章）

#### `convention_mismatch` — 呼び出し側の `mut` 忘れ（第3章）

```blood
pub fn scale(mut xs: Vec<u64>) { xs.push(1) }

pub fn main() {
    let xs: Vec<u64> = [1]
    scale(xs)
}
```

```text
[check] rejected convention_mismatch: `demo.scale` takes argument 1 by `mut`, but this argument is `view`; the callee writes it: write `mut` at the call (demo.main) at main.blood:6:11 (expr 4)
 --> main.blood:6:11
  |
6 |     scale(xs)
  hint: write `mut <arg>` at the call site (never `<arg>: mut`); if `<arg>` is a parameter of this function, mark it `mut p: T` in the signature too
error: 1 definition(s) refused
```

呼び出しを `scale(mut xs)` にします。`mut` は引数の前です。

#### `cannot_mutate_immutable_borrow` — 借用したまま書き換えた（第3章）

```blood
pub fn bump(mut xs: Vec<u64>) {
    for x in xs {
        x += 1
    }
}
```

```text
[check] rejected cannot_mutate_immutable_borrow: cannot mutate local `x` through an immutable borrow — bind a mutable owner or `.clone()` it (demo.bump) at main.blood:4:9 (expr 3)
 --> main.blood:4:9
  |
4 |         x += 1
  hint: mutate a writable copy if cloneable (`let owned = x.clone()`, or `.to_vec()` for a slice); to write a `for` loop element in place, iterate `for x in mut xs`
error: 1 definition(s) refused
```

`for x in xs` は借りるだけなので、ループ変数 `x` は書き換えられません。`for x in mut xs` にします（`.clone()` してコピーを書き換える手もあります）。

#### `use_after_move` — 移動後の値を使った（第3章）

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
[access] rejected use_after_move: use of moved value `xs` (moved at expr 5) — `.clone()` `xs` before moving it (demo:demo.main) at main.blood:7:13 (expr 7)
 --> main.blood:7:13
  |
7 |     let m = xs.len()
 at main.blood:6:18 (expr 5): `xs` moved here
 --> main.blood:6:18
  |
6 |     let n = take(xs)
error: 1 definition(s) refused
```

`take` は `move xs` で所有権を受け取るので、呼び出し `take(xs)` の時点で `xs` は移動済みです。その後で `xs` を使うなら、移動前に `xs.clone()` を渡すか、`take` の引数を read パラメータにします。

#### `moved_read_param` — read パラメータから持ち出そうとした（第3・4章）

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

`t: Task` は借りているだけなのに、`t.title` の所有権を返そうとしています。`move t: Task` に変えるか、`t.title.clone()` を返します。

第4章の `Task.next_day` で `..t` を使うときも同じです。

```text
[access] rejected moved_read_param: cannot move out of read parameter `t`; parameter 1 is a read borrow; its value is moved into an owned result here — write `move` on that parameter, or `.clone()` it (ch04_shapes:ch04.Task.next_day) at main.blood:59:33 (expr 7)
  hint: change parameter `t` to `move t: T` (and pass `move` at call sites), or pass `t.clone()` here
```

`..t` は残りのフィールドを新しい値に移すので、`t` を `move t: Task` にして所有権ごと受け取ります。

#### `view_escapes` — `mut` パラメータをそのまま返した（第7章）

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

`mut scores: Vec<u64>` は書き換え可能な借用なので、`scores` 自身の所有権は呼び出し側にあります。整列した結果をそのまま返したいなら、`move scores: Vec<u64>` にして所有権ごと受け取るか、`.clone()` して返します。`-> view T from { scores }` は借用のまま返す上級の書き方です。

### B.2.3 失敗・エフェクト・環境（第5・8・9章）

#### `unhandled_failure` — 失敗する呼び出しを放置した（第5章）

```blood
assert reserve(10, 3) == 7
```

```text
[check] rejected unhandled_failure: `ch05.reserve` raises `ch05.OutOfStock`, `ch05.BadOrder`, which are not handled here — write `try ...`, or handle them with `catch` (ch05.reserve succeeds or fails with a typed error) at main.blood:77:12 (expr 3)
  hint: propagate it with `expr?` (adding `fails { ch05.OutOfStock, ch05.BadOrder }` to the signature), or handle it here: `try { expr? } catch { ch05.OutOfStock { .. } => fallback }` (or `expr ?? fallback` for a default). Inside a `test "..." { ... }` block no `fails` row is needed: a `?` there fails the test with that error
```

`reserve` は `OutOfStock` と `BadOrder` で失敗しうるのに、失敗を無視して `7` と比べています。テストの中なら `reserve(10, 3)?`、既定値でよければ `reserve(10, 3) ?? 0`、細かく分けるなら `try { ... } catch { ... }` にします。

#### `unhandled_failure` — `fails` に書かずに `fail` した（第5章）

```blood
pub fn parse(s: str) -> u64 {
    if s == "one" { 1 } else { fail std.NotFound {} }
}
```

```text
[check] rejected unhandled_failure: `std.NotFound` is not handled here — add `std.NotFound` to this function's `fails { ... }` clause (`fails { std.NotFound }` where it has none), or handle it with `try { ... } catch { std.NotFound { .. } => ... }` (demo.parse) at main.blood:3:32 (expr 5)
```

`fail` するなら、その失敗を関数の署名に書きます。`pub fn parse(s: str) -> u64 fails { std.NotFound }` です。

#### `service_wiring` — `needs` を書かずに Clock を使った（第5章）

```blood
pub fn helper() -> u64 {
    std.sys.Clock.now()
}
```

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (demo.helper) at main.blood:3:5 (expr 0)
  hint: add `needs { std.sys.Clock }` after the return type (`fn f(...) -> R needs { std.sys.Clock }`), or wire it at a root (`main` / `test`) with `provide { std.sys.Clock } { ... }` (or `provide { std.sys.Clock = MyLayer } { ... }`)
```

`helper` に `needs { std.sys.Clock }` を付けます。テストから呼ぶなら、テストのルートで `provide { std.sys.Clock.Fixed } { ... }` も必要です。

並行処理（第9章）の `service_wiring` は B.2.6 にまとめました。

### B.2.4 データ型・パターンマッチ・可視性・JSON（第4・6・10章）

#### `non_exhaustive_match` — `match` の腕の書き忘れ（第4章）

```blood
pub enum Color { Red, Green, Blue }
pub fn name(c: Color) -> str {
    match c { .Red => "red", .Green => "green" }
}
```

```text
[check] rejected non_exhaustive_match: no arm matches `Blue`; add an arm for each, or a `_ =>` arm (demo.name) at main.blood:4:5 (expr 0)
```

`Blue` の腕を足すか、`_ => "other"` を追加します。`match` は網羅的でなければなりません。

#### `type_mismatch` — `Result` に `??` を使った（第4章）

```blood
let p = parse_priority("high") ?? Priority.Low
```

```text
[check] rejected type_mismatch: `??` needs an `Option`-shaped enum: one variant with no fields and one with one (ch04.Result and defaulting with ??) at main.blood:150:13 (expr 2)
```

`??` は `Option` 型の値か、`fails` 付きの呼び出しに使えます。`parse_priority` が返す `Result<Priority, BadPriority>` には使えません。`parse_priority("high").unwrap_or(Priority.Low)` のように `.unwrap_or` を使います。

#### `invalid_error_type` — `Result<T, str>` を `?` で伝播させた（第4章）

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

`?` が `str` を失敗として伝播させようとしましたが、`str` はエラー型になれません。エラー型は `struct` か `enum` にします。

#### `convention_mismatch` — 借りている本をそのまま `Vec` に入れた（第6章）

```blood
pub fn Shelf.add(mut s: Shelf, book: ch06.model.Book) {
    s.books.push(book)
}
```

```text
[check] rejected convention_mismatch: takes argument 2 by `move`, but this argument is `view`; the callee keeps this argument: write `move` on it, or `.clone()` it (ch06.shelf.Shelf.add) at shelf.blood:15:18 (expr 3)
  hint: pass `move <arg>` to transfer ownership, or `<arg>.clone()` to keep using it (if `<arg>` is a read parameter, change it to `move` or `.clone()` it)
```

`Vec.push` は要素の所有権を受け取ります。`s.books.push(move book)` と書くか、引数を `move book: ch06.model.Book` にします。本棚に所有させるのが自然なら後者です。

#### `unbound_name` — `priv fn` を別 namespace のファイルから呼んだ（第6章）

```blood
// main.blood
ch06.model.clean(" x ")
```

```text
[load] rejected unbound_name: demo.other.hidden (main.blood) at main.blood:3:13
```

`priv` を付けた関数は、他のパッケージからは見えず、同じパッケージでも別の namespace のファイルからは呼べません（上の例は `namespace ch06` の `main.blood` が `ch06.model` の関数を修飾名で呼んだ形です）。同じ namespace の兄弟ファイルなら短い名前で呼べますが、修飾名を使えるのは宣言したファイルだけです。別 namespace から使いたいなら `pub fn` にして公開します。

#### `privacy_violation` — `priv` フィールドをホーム外から組み立てた（第6章）

```blood
// 別ファイルから
Shelf { books: [] }
```

```text
[check] rejected privacy_violation: priv struct literal (demo.main) at main.blood:3:13 (expr 1)
```

`priv` のフィールドは、型のホーム（同じパッケージ・同じ namespace）の外で構造体リテラル・更新・パターン・書き込みに使えません（書き込みは `sealed_field_write`）。`Shelf.new()` のようなコンストラクタを用意します。

#### `derive_attr` — 要素型に `std.Json` が付いていない（第10章）

```blood
@derive(std.Eq)
pub struct Entry { ... }

@derive(std.Json, std.Eq)
pub struct Log { pub entries: Vec<Entry> }
```

```text
[expand] rejected derive_attr: entries: its type has no `Json` impl (Json_for_Log) (in model.blood:11:1)
  hint: from `@derive` on `reading_log.model.Log`
error: 1 definition(s) refused
```

`Log` の `entries: Vec<Entry>` を JSON にするには、`Entry` も `std.Json` を実装している必要があります。`Entry` に `@derive(std.Json, std.Eq)` を付けます。

#### `trait_impl` — `Log` に `std.Json` が付いていない（第10章）

```blood
@derive(std.Eq)
pub struct Log { pub entries: Vec<Entry> }
```

```text
[check] rejected trait_impl: no impl of `std.Json` for `reading_log.model.Log` (reading_log.store.load) at store.blood:18:9 (expr 35)
 --> store.blood:18:9
  |
18 |         std.json.decode<reading_log.model.Log>(text)?
  hint: add `@derive(std.Json)` on `reading_log.model.Log`, or write `impl std.Json for reading_log.model.Log { ... }`
[check] rejected trait_impl: no impl of `std.Json` for `reading_log.model.Log` (reading_log.store.save) at store.blood:26:16 (expr 1)
 --> store.blood:26:16
  |
26 |     let text = std.json.encode<reading_log.model.Log>(log)
  hint: add `@derive(std.Json)` on `reading_log.model.Log`, or write `impl std.Json for reading_log.model.Log { ... }`
error: 2 definition(s) refused
```

使う側の `decode` と `encode` の両方で報告されます。`Log` に `@derive(std.Json, std.Eq)` を付けます。

### B.2.5 ジェネリクス・トレイト・検証（第7・8章）

#### `type_argument` — 型注釈のないジェネリック構造体リテラル（第7章）

```blood
let p = Pair { first: 7, second: "blood" }
```

```text
[check] rejected type_argument: this target takes 2 type arguments, but 1 was written — name the type arguments, or annotate the value's type; the call's type arguments are missing or ambiguous: write them at the call (`f<u64>(x)`), or annotate the value's type (ch07.generic structs and functions) at main.blood:88:13 (expr 1)
```

`let p: Pair<u64, str> = Pair { first: 7, second: "blood" }` のように、左辺に型を書きます。

#### `untyped_literal` — リテラルだけを渡したジェネリック関数（第7章）

```blood
assert bigger(3, 9) == 9
```

```text
[check] rejected untyped_literal: the literal has no type from its slot: annotate the binding (`let n: u64 = 0`), suffix it (`1u64`), or type the field or parameter it fills (ch07.generic structs and functions) at main.blood:95:19 (expr 21)
```

`bigger<u64>(3, 9)` か `bigger(3u64, 9u64)` にします。型が文脈から決まらないリテラルには、型を教えてあげます。

#### `unknown_field` — `explore` の戻り値 `Space` に `.verdict` はない（第8章）

```blood
let space = sp.explore(.{ name: "gate-sound", deadlock: false })
assert space.verdict is .Proved { .. }
```

```text
[check] rejected unknown_field: no `verdict` field on verify.Space: it has `states`, `arrivals`, `depth`, ... (12 fields) (ch08.model checker proves the sound gate has no way to pass while locked) at main.blood:112:12 (expr 12)
```

`try_explore` は `Explored { space, verdict }` を返しますが、`explore` は `Space` を返します。結果を自分で見たいときは `try_explore` を使います。

#### `type_mismatch` — `assert_ok()` の戻り値を `assert` しようとした（第8章）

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

`assert_ok()` は `()` を返すので、`assert` は付けられません。`explored.verdict.assert_ok()` と文として呼びます。

#### `SURVIVED` — ミューテーションテストでバグを仕込んでいないモデルを渡した（第8章）

`GateModel { bug: true }` を `GateModel { bug: false }` に変えて `blood test` を走らせると、テストは失敗します。

```text
"SURVIVED tailgate survived (proved 3 states, 3 edges): a check you have never seen fail proves nothing
" != ""
```

これはコンパイルエラーではなく、`verify.breaks(...).assert_caught()` がテストを失敗させたときのメッセージです。「`tailgate` は生き残った（3状態・3辺を証明した）：一度も失敗するのを見たことのない検査は何も証明しない」。`bug: true` のモデルなら `Violated` になるはずなので、`verify.breaks` の引数（`op` や `kind`）が期待した失敗を指しているかも確認します。

### B.2.6 並行性（第9章）

`service_wiring` は、並行処理でもっともよく出る診断です。書く場所によってメッセージが少しずつ変わります。

#### テストで `provide` を忘れた

```blood
test "all waits for both arms and combines them" {
    assert parallel_add(10, 4) == 27
}
```

```text
[check] rejected service_wiring: this call needs `std.tasks.Tasks`, which the enclosing definition does not hold — write `needs { std.tasks.Tasks }` on it, or provide it at the root (ch09.all waits for both arms and combines them) at main.blood:45:12 (expr 2)
  hint: add `needs { std.tasks.Tasks }` after the return type (`fn f(...) -> R needs { std.tasks.Tasks }`), or wire it at a root (`main` / `test`) with `provide { std.tasks.Tasks } { ... }` (or `provide { std.tasks.Tasks = MyLayer } { ... }`)
```

テストブロックは `needs` ではなく `provide` で層を差し込みます。`provide { std.tasks.PoolTasks } { ... }` か `provide { std.tasks.Tasks.Deterministic } { ... }` で囲みます。

#### 関数に `needs` を書き忘れた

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

`all` を使う関数には `needs { std.tasks.Tasks }` を付けます。

#### `main` に `needs { std.tasks.Tasks }` を書いた

```blood
pub fn main() -> u64 needs { std.tasks.Tasks } {
    0
}
```

```text
[check] rejected service_wiring: the program root needs `std.tasks.Tasks`, which no layer provides: a root has no caller to hand it one (diag.root.main) (in root.blood:2:1)
```

`main` には呼び出し元がありません。`needs { std.tasks.Tasks }` で誰かに渡してもらうことはできないので、`main` の中でも `provide { std.tasks.Tasks } { ... }` を使うか、`needs { std.sys.Host }` の範囲で収めます。

#### `scope` の外で `fork` を使った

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

`fork` は `scope { ... }` の中で使います。`scope` が子タスクの寿命の境界を作ります。

#### `unbound_name` — 裸の `Task` 型

```blood
let t: Task = fork { 1u64 }
```

```text
[load] rejected unbound_name: Task is not bound; did you mean std.tasks.Task? (main.blood) at main.blood:3:12
```

`Task` は裸の名前では使えません。`std.tasks.Task` と書きます（付録 C の「裸の名前が使えるもの」も参照）。

### B.2.7 UI・Wasm（第11章）

#### `non_exhaustive_match` — `on` から `Msg.Reverse` の腕を消した

staging された `pkg/preview/view.blood` から `Msg.Reverse` の腕を消して `blood --db db check preview` を実行すると、次のように報告されます。

```text
[check] rejected non_exhaustive_match: no arm matches `Reverse`; add an arm for each, or a `_ =>` arm (preview.on) at pkg/preview/view.blood:40:5 (expr 1)
  --> pkg/preview/view.blood:40:5
   |
40 |     match change {
41 |         Msg.Cleanup => s.cleanup = !s.cleanup
42 |         Msg.Aliases => s.aliases = !s.aliases
43 |         Msg.Availability => s.disabled = !s.disabled
44 |     }
error: 1 definition(s) refused
```

`draw` の `v.key(..., Msg.Reverse)` が送るメッセージを、`on` が受け取らない状態です。`Msg.Reverse => s.reversed = !s.reversed` の腕を足します。

### B.2.8 実行時のメッセージ（第10章）

コンパイルが通っても、実行時に失敗することはあります。第10章の `reading-log` で実際に見たものを挙げます。

#### 壊れた JSON を読ませた

```sh
printf '{not json' > reading-log.json
./reading-log list
```

```text
reading-log: JSON として読めません: reading-log.json
```

終了コードは `1` です。`store.load` が `std.json.Bad` を捕まえて `StoreError` に変え、`main` が `reading-log: $message` と標準エラーに書いて `1` を返しています。スタックトレースではなく、アプリが用意した日本語のメッセージが出ています。

#### サブコマンドの引数が足りない

```sh
./reading-log add
```

```text
error: the following required arguments were not provided:
  <TITLE>

Usage: reading-log add <TITLE>

For more information, try '--help'.
```

終了コードは `2` です。

#### 数値の引数に文字列を渡した

```sh
./reading-log done abc
```

```text
error: invalid value 'abc' for '<ID>': expected a number

Usage: reading-log done <ID>

For more information, try '--help'.
```

終了コードは `2` です。

#### 知らないサブコマンドを渡した

```sh
./reading-log nope
```

```text
error: unrecognized subcommand 'nope'

  tip: a similar subcommand exists: 'done'

Usage: reading-log <COMMAND>

For more information, try '--help'.
```

終了コードは `2` です。「もしかして `done`？」という `tip` まで付きます。

#### 終了コードの整理

| 状況 | 終了コード | 出力先 |
| --- | --- | --- |
| 成功、`--help` | `0` | 標準出力（ヘルプなど） |
| アプリのエラー（ファイル読み書き失敗、壊れた JSON など） | `1` | 標準エラー |
| CLI の使い方のエラー（引数不足、型の不一致、不明なサブコマンド） | `2` | 標準エラー |

この振り分けは、`cli.report(u)` の戻り値と、`main() -> u8` が返す値で決まっています（第10章）。

## B.3 コード別索引

| コード | 一言でいうと | 主な直し方 | この付録の節 |
| --- | --- | --- | --- |
| `cannot_mutate_immutable_borrow` | 借用した値を書き換えた | `for x in mut xs`、`.clone()`、`mut` レシーバ | B.2.2 |
| `convention_mismatch` | `mut` / `move` の付け方の食い違い | 呼び出しに `mut` / `move`、または定義を合わせる | B.2.2, B.2.4 |
| `derive_attr` | `@derive` に必要な実装が要素型にない | 要素型にも `@derive` を付ける | B.2.4 |
| `dot_call` | レシーバにそのメソッドがない（型が決まっていない） | 型注釈を付ける（空の `Vec` など） | B.2.1 |
| `invalid_error_type` | `str` などをエラー型に使おうとした | エラー型を `struct` か `enum` にする | B.2.4 |
| `moved_read_param` | read パラメータから所有権を持ち出した | `move t: T` にする、`.clone()` する | B.2.2 |
| `non_exhaustive_match` | `match` の腕が足りない | 足りないバリアントの腕を足す、または `_ =>` | B.2.4, B.2.7 |
| `old_syntax` | 古い書き方（`let mut` など） | `let` に直す | B.2.1 |
| `privacy_violation` | `priv` のフィールドをホーム外で組み立てた・更新した | コンストラクタやメソッドを用意する | B.2.4 |
| `service_wiring` | `needs` / `provide` が足りない、または置き場所が違う | 関数なら `needs`、ルートなら `provide`、`fork` は `scope` 内 | B.2.3, B.2.6 |
| `syntax_error` | 構文エラー | メッセージに従う（例：`/* */` はない） | B.2.1 |
| `trait_impl` | 型にトレイトの実装がない | `@derive` を付ける、または `impl` を書く | B.2.4 |
| `type_argument` | 型引数が足りない・曖昧 | 型注釈か呼び出しの `<型>` を書く | B.2.5 |
| `type_mismatch` | 型が合わない | `expected` と `found` を見て揃える | B.2.1, B.2.4, B.2.5 |
| `unbound_name` | 名前が見つからない | パス、`namespace`、`pub` / `priv`、型のフルパスを確認 | B.2.4, B.2.6 |
| `unhandled_failure` | 失敗の処理を書いていない | `?`、`??`、`try` / `catch`、`fails` への追加 | B.2.3 |
| `unknown_field` | 型にそのフィールドがない | 正しい戻り値の型を使う、フィールド名を確認 | B.2.5 |
| `untyped_literal` | リテラルの型が決まらない | 型注釈、サフィックス（`1u64`）、型引数 | B.2.5 |
| `use_after_move` | 移動済みの値を使った | 移動前に `.clone()`、または所有権を渡さない設計に | B.2.2 |
| `view_escapes` | 借用を元の値より長く持ち出した | `move` で受け取る、`.clone()`、`-> view T from { ... }` | B.2.2 |

（`SURVIVED` はコンパイラの診断コードではなく、`verify.breaks(...).assert_caught()` によるテスト失敗メッセージです。B.2.5 を参照。）

## B.4 症状から逆引き

| こんな症状が出たら | まず見るコード | 最初に確認すること |
| --- | --- | --- |
| 型が合わないと言われた | `type_mismatch`、`type_argument`、`untyped_literal` | `expected` と `found`。型注釈や型引数を足せるか |
| 名前が見つからないと言われた | `unbound_name` | パスの区切りは `.` か。`namespace` は合っているか。`priv` になっていないか。裸の名前で使える型か |
| `mut` や `move` で怒られた | `convention_mismatch`、`moved_read_param`、`use_after_move` | 定義側は `mut x: T` / `move x: T`、呼び出し側は `f(mut x)` / `f(move x)` か |
| 借用したものを返せないと言われた | `view_escapes` | 所有権ごと受け取る `move` にできるか。`.clone()` でよいか |
| 失敗を扱えと言われた | `unhandled_failure` | `?`、`??`、`try` / `catch` のどれで扱うか。関数なら `fails` にも書いたか |
| 環境が足りないと言われた | `service_wiring` | その関数に `needs` があるか。テストなら `provide` で囲ったか。`main` なら `std.sys.Host` か。`fork` は `scope` の中か |
| `match` が網羅的でないと言われた | `non_exhaustive_match` | 足りないバリアントの腕、または `_ =>` を書いたか |
| `@derive` やトレイト実装で怒られた | `derive_attr`、`trait_impl` | 親の型と要素の型の両方に `@derive` が付いているか |
| 別ファイルの関数やフィールドが見えない | `unbound_name`、`privacy_violation` | 公開は `pub`、隠すものは `priv`。無印は 0.0.19 では公開扱い（将来は非公開予定）。`priv fn` は同じ namespace の兄弟ファイルから短い名前で呼べるが、別 namespace からは呼べない |
| テストが `SURVIVED` で落ちた | `verify.breaks` | 仕込んだモデルが本当に失敗を踏むか。`op` や `kind` の指定が正しいか |
| 実行したら英語でないメッセージが出た | アプリ自身のエラー処理 | 終了コードと、どのファイルを読もうとしているか |

診断が読めなくなったら、まず `[load]` などの段階と、`rejected` のあとのコードだけを見てください。それだけで「型」「名前」「所有権」「環境」「網羅性」のどれなのか、当たりを付けられます。
