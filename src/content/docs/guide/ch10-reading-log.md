---
title: "第10章 読書メモ CLI を作る"
description: "モデル・JSON 保存・CLI・テストを1つのパッケージにまとめ、動く読書メモ CLI を作る。"
---

> **この章の学習目標**
>
> - これまで学んだことを1つのパッケージにまとめ、実際に動くコマンドラインツールを作る
> - `@derive(std.Json)` と `std.json.encode` / `decode` で構造体を JSON に保存できるようになる
> - `@derive(cli.Command)` でサブコマンド付きの CLI を定義し、`cli.parse` / `cli.report` を使えるようになる
> - `std.sys.Fs.read_text` / `write_atomic` と `try` / `catch` でファイルの失敗を丁寧に扱えるようになる
> - `main() -> u8` で終了コードを返し、テストで `MemFs` を使って永続化を確かめられるようになる
> - 最後に、自分の手で `search` サブコマンドを追加する

この章のコードは `examples/ch10_reading_log/` にあります（4テスト成功、`blood build` と CLI 実行も確認済み）。モデル・JSON 保存・CLI・テストを4つのファイルに分け、最後にネイティブの実行ファイルを作って実際にコマンドを打ちます。

## 10.1 完成形 — `reading-log`

作るのは「読書メモを JSON ファイルに残す」小さな CLI です。次の4つのサブコマンドを持ちます。

| コマンド | 動作 |
| --- | --- |
| `add <TITLE>` | 読書メモを追加する。番号（id）が自動で振られる |
| `list` | 一覧を表示する。完了済みは `[x]`、未完了は `[ ]` |
| `done <ID>` | 指定した番号を完了にする |
| `remove <ID>` | 指定した番号を削除する |

データはカレントディレクトリの `reading-log.json` に保存します。ファイルがなければ空のログとして始まり、最初の `add` でファイルが作られます。

ファイル構成は次のとおりです。

| ファイル | namespace | 役割 |
| --- | --- | --- |
| `model.blood` | `reading_log.model` | `Entry` / `Log` と、追加・完了・削除・描画 |
| `store.blood` | `reading_log.store` | JSON ファイルの読み書きと `StoreError` |
| `main.blood` | `reading_log` | `Command` の定義、`execute`、`main` |
| `main_tests.blood` | `reading_log.tests` | モデル・パーサ・`MemFs` 永続化・壊れた JSON のテスト |

`package.blood` はこれだけです。

```blood
/// 読書メモを JSON ファイルに保存する小さな CLI。
Package {
    name: "reading_log"
    version: "0.1.0"
    entry: "reading_log.main"
}
```

外部の依存はありません。`std.json` も `cli` も `std` の中にあるので、追加のパッケージは不要です。

## 10.2 モデル — データと振る舞い

まず、保存するデータの形を定義します。

```blood
/// 読書メモ1件。JSON にそのまま保存できるよう std.Json を導出する。
@derive(std.Json, std.Eq)
pub struct Entry {
    pub id: u64,
    pub title: str,
    pub done: bool,
}

/// 読書メモ全体。entries は追加順に並ぶ。
@derive(std.Json, std.Eq)
pub struct Log {
    pub entries: Vec<Entry>,
}
```

`@derive(std.Json, std.Eq)` が新しいですね。`std.Json` を導出すると、その型を JSON にエンコードしたり JSON からデコードしたりする実装が自動で生成されます。`Entry` が `std.Json` を実装しているので、`Vec<Entry>` を持つ `Log` も導出できます。`std.Eq` は `==` で比べるための導出です。

フィールドはすべて `pub` にしています。`Log` の `entries` は、テストや他のファイルから読んだり `Log { entries: [] }` と組み立てたりしたいからです。

次に、`Log` のメソッドを書きます。

```blood
/// 記録が何件あるか。
pub fn Log.len(l: Log) -> u64 {
    l.entries.len()
}

/// 次に使う番号。既存の最大 id + 1 を返す。
pub fn Log.next_id(l: Log) -> u64 {
    let max: u64 = 0
    for e in l.entries {
        if e.id > max { max = e.id }
    }
    max + 1
}
```

`next_id` は「今ある中で一番大きい id + 1」を返します。末尾の id + 1 ではありません。途中のメモを削除しても id が再利用されないようにするためと、`entries` が削除で詰まっても最大値から次の番号を決められるようにするためです。

```blood
/// タイトルを追加し、割り当てた番号を返す。
pub fn Log.add(mut l: Log, title: str) -> u64 {
    let id = l.next_id()
    l.entries.push(Entry { id, title: title.clone(), done: false })
    id
}

/// id が一致する最初の位置を返す。
pub fn Log.find_index(l: Log, id: u64) -> Option<u64> {
    for i in 0..l.entries.len() {
        if l.entries[i].id == id {
            return .Some(i)
        }
    }
    .None
}
```

`Log.add` は `mut l: Log` を受け取り、`title` を `.clone()` して `Entry` に所有させます。`find_index` は一致する `id` の位置を `Option<u64>` で返します。見つからないかもしれないので `Option` です。

`find_index` の結果を使って、完了と削除を書きます。ここで第4章の `let ... else` が効いてきます。

```blood
/// 完了済みにする。見つからなければ false。すでに完了なら false。
pub fn Log.mark_done(mut l: Log, id: u64) -> bool {
    let .Some(i) = l.find_index(id) else {
        return false
    }
    if l.entries[i].done { return false }
    l.entries[i].done = true
    true
}

/// 1件削除する。見つからなければ false。
pub fn Log.remove(mut l: Log, id: u64) -> bool {
    let .Some(i) = l.find_index(id) else {
        return false
    }
    try {
        let _ = l.entries.remove(i)?
    } catch {
        std.NotFound { .. } => return false,
    }
    true
}
```

`mark_done` は、見つからなければ `false`、すでに完了済みでも `false`、未完了なら `true` にして完了にします。`let .Some(i) = l.find_index(id) else { return false }` は「`Some(i)` なら続行、`None` なら `false` を返して抜ける」という構文でした。

`remove` では `l.entries.remove(i)?` としています。`Vec.remove(i)` は範囲外のインデックスなら `std.NotFound` で失敗します。ここでは `find_index` が見つけた `i` なので範囲外にはなりませんが、`?` を使うには失敗を扱う必要があるので、`try` / `catch` で `std.NotFound` を捕まえて `false` を返しています。

最後に、一覧を文字列にする `render` です。

```blood
/// 一覧を人間が読みやすい文字列にする。
pub fn Log.render(l: Log) -> str {
    if l.entries.len() == 0 {
        return "まだ何も記録されていません。\n"
    }
    let out: str = ""
    for e in l.entries {
        let mark = if e.done { "x" } else { " " }
        out.push("[$mark] #${e.id} ${e.title}\n")
    }
    out
}
```

`let mark = if e.done { "x" } else { " " }` のように、`if` は値を返すのでしたね。出力は `[x] #1 Blood を手で書く本` のような行になります。末尾には改行を付けます。

## 10.3 保存層 — JSON ファイルとのやり取り

`store.blood` は、モデルを JSON ファイルに読み書きする層です。失敗は `StoreError` にまとめます。

```blood
/// 読み書きの失敗を1つのエラー型にまとめる。
pub struct StoreError {
    pub message: str,
}
```

読み込みの `load` を見てみましょう。

```blood
/// JSON ファイルを読む。ファイルがまだ無ければ空のログを返す。
pub fn load(path: str) -> reading_log.model.Log needs { std.sys.Fs } fails { StoreError } {
    let text: str = try {
        std.sys.Fs.read_text(path)?
    } catch {
        std.sys.IoError { kind: .NotFound, .. } => return reading_log.model.Log { entries: [] },
        std.sys.IoError { kind, .. } => fail StoreError { message: "読み込みに失敗しました（$kind）: $path" },
        std.Malformed { .. } => fail StoreError { message: "UTF-8 として読めません: $path" },
    }
    try {
        std.json.decode<reading_log.model.Log>(text)?
    } catch {
        std.json.Bad { .. } => fail StoreError { message: "JSON として読めません: $path" },
    }
}
```

`std.sys.Fs.read_text(path)` はファイル全体を `str` として読む関数で、`std.sys.IoError` などで失敗します。ここでは `try { ... }` を式として使って、結果を `let text: str = ...` に代入しています。

`catch` のパターンに注目してください。

- `std.sys.IoError { kind: .NotFound, .. }`：ファイルが存在しない。これは初回なので、空のログ `Log { entries: [] }` を返して正常終了です。
- `std.sys.IoError { kind, .. }`：それ以外の I/O エラー。`kind` をメッセージに埋め込んで `StoreError` で失敗します。
- `std.Malformed { .. }`：ファイルの内容が UTF-8 として読めない。日本語のメッセージで失敗します。

ファイルが読めたら、`std.json.decode<reading_log.model.Log>(text)?` で JSON を `Log` に変換します。壊れた JSON なら `std.json.Bad` が飛んでくるので、`catch` で捕まえて「JSON として読めません: `$path`」と失敗します。

次に保存の `save` です。

```blood
/// JSON に変換して原子的に書き込む。
pub fn save(path: str, log: reading_log.model.Log) needs { std.sys.Fs } fails { StoreError } {
    let text = std.json.encode<reading_log.model.Log>(log)
    let bytes: Vec<u8> = std.bytes.of_str(text)
    try {
        std.sys.Fs.write_atomic(path, bytes)?
    } catch {
        std.sys.IoError { kind, .. } => fail StoreError { message: "保存に失敗しました（$kind）: $path" },
    }
}
```

`std.json.encode<Log>(log)` は `Log` を JSON 文字列にします。`std.sys.Fs.write_atomic(path, bytes)` は `Vec<u8>` を受け取るので、`std.bytes.of_str(text)` で文字列をバイト列に変換します。

`write_atomic` は名前のとおり、一時ファイルに書いてから置き換えるなどして、途中で書き込みが失敗してもファイルが半端な状態になりにくい書き方です。アプリのデータを保存するときは、このように「原子的に書く」関数を選ぶと安心です。

> **メモ** `load` は `needs { std.sys.Fs }`、`save` も `needs { std.sys.Fs }` です。テストでは `provide { std.sys.MemFs }` を差し込むことで、実際のディスクに触らずに読み書きを再現できます。

## 10.4 CLI を定義する

`main.blood` の冒頭で、コマンドの形を定義します。

```blood
/// コマンドラインのサブコマンド。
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
    @cli.Command(help: "エントリを削除する")
    Remove {
        @cli.Command(positional: true, help: "エントリ番号")
        id: u64,
    },
}
```

`@derive(cli.Command)` を付けた `enum` の各バリアントが、サブコマンドになります。`@cli.Command(...)` 属性で名前や説明を付けます。

- enum 全体の `@cli.Command(name: "reading-log", about: "読書メモを JSON ファイルに残す")`：プログラム名と説明。
- 各バリアントの `@cli.Command(help: "...")`：サブコマンドの説明。`List` のようにフィールドを持たないバリアントは、そのまま `list` コマンドになります。
- フィールドの `@cli.Command(positional: true, help: "...")`：そのフィールドが位置引数（`<TITLE>` や `<ID>`）であることを示します。`title: str` は文字列、`id: u64` は数値としてパースされます。

`cli.parse<Command>(std.os.args())` で、コマンドライン引数を `Command` に変換できます。`std.os.args()` はプログラム名を除いた引数（`argv[1..]`）を返します。`add "Blood を手で書く本"` なら `["add", "Blood を手で書く本"]` が渡され、`.Add { title: "Blood を手で書く本" }` になります。

パースに失敗したときは `cli.Usage` という失敗が返ります。`cli.report(u)` は、`u` が `--help` ならヘルプを標準出力に出して `0` を、パースエラーならエラーメッセージを標準エラーに出して `2` を返します。

## 10.5 1コマンドを実行する — `execute`

`Command` を受け取って実際の処理を行い、画面に出す文字列を返す関数が `execute` です。

```blood
/// 1コマンドを実行し、画面に出す文字列を返す。
pub fn execute(cmd: Command, path: str) -> str needs { std.sys.Fs } fails { reading_log.store.StoreError } {
    let log = reading_log.store.load(path)?
    match cmd {
        .Add { title } => {
            let id = log.add(title)
            reading_log.store.save(path, log)?
            "追加しました: #$id ${title}"
        },
        .List => log.render(),
        .Done { id } => {
            if log.mark_done(id) {
                reading_log.store.save(path, log)?
                "完了にしました: #$id"
            } else {
                "見つかりません、またはすでに完了しています: #$id"
            }
        },
        .Remove { id } => {
            if log.remove(id) {
                reading_log.store.save(path, log)?
                "削除しました: #$id"
            } else {
                "見つかりません: #$id"
            }
        },
    }
}
```

最初に必ず `load(path)?` で現在のログを読み込みます。ファイルがなければ空のログになります。あとは `match cmd` で各サブコマンドに分岐します。

- `Add`：`log.add(title)` で追加し、`save` で保存してから「追加しました: #1 ...」を返します。
- `List`：`log.render()` をそのまま返します。保存はしません。
- `Done`：`log.mark_done(id)` が `true` なら保存して「完了にしました」、`false` なら「見つかりません、またはすでに完了しています」を返します。
- `Remove`：`log.remove(id)` が `true` なら保存して「削除しました」、`false` なら「見つかりません」を返します。

`execute` は `needs { std.sys.Fs }` と `fails { reading_log.store.StoreError }` を宣言しています。`load` や `save` の失敗は `?` でそのまま呼び出し元へ伝わります。

`execute` をテストから呼べるように `pub` にしているのもポイントです。CLI のロジックをテストするときに、プロセスを起動しなくても関数を直接呼べます。

## 10.6 `main` — 終了コードを返す入口

最後にプログラムの入口です。

```blood
/// 末尾に改行がなければ補って標準出力に書く。
fn print_result(text: str) needs { std.sys.Stdio } fails { std.sys.IoError } {
    if text.ends_with("\n") {
        std.sys.Stdio.write_out(text)?
    } else {
        std.sys.Stdio.write_out("$text\n")?
    }
}

/// プログラムの入口。既定の保存先はカレントディレクトリの reading-log.json。
pub fn main() -> u8 needs { std.sys.Host } {
    let args = std.os.args()
    let cmd: Command = try {
        cli.parse<Command>(args)?
    } catch {
        u => return cli.report(u),
    }
    let text: str = try {
        execute(cmd, "reading-log.json")?
    } catch {
        reading_log.store.StoreError { message } => {
            std.sys.Stdio.eprintln("reading-log: $message")
            return 1
        },
    }
    try {
        print_result(text)?
        0
    } catch {
        std.sys.IoError { .. } => 1,
    }
}
```

`main` の戻り値は `u8` です。これがプロセスの終了コードになります。`0` は成功、`1` はアプリケーションのエラー、`2` は CLI の使い方のエラー、という約束にしています。

流れを追いましょう。

1. `let args = std.os.args()`：コマンドライン引数を取得します。
2. `let cmd: Command = try { cli.parse<Command>(args)? } catch { u => return cli.report(u) }`：パースします。`--help` やパースエラーは `cli.Usage` として返ってくるので、`cli.report(u)` に渡して終了コードをそのまま `return` します。ヘルプなら `0`、エラーなら `2` です。
3. `let text: str = try { execute(cmd, "reading-log.json")? } catch { StoreError { message } => { eprintln("reading-log: $message"); return 1 } }`：実行します。ファイルの読み書きに失敗したら、`reading-log: ...` と標準エラーに表示して `1` で終了します。
4. `try { print_result(text)?; 0 } catch { std.sys.IoError { .. } => 1 }`：結果を標準出力に書きます。`print_result` は末尾に改行がなければ補ってくれるので、`list` や `render` の出力がそのまま綺麗に表示されます。出力に失敗したら `1` です。

`main` は `needs { std.sys.Host }` を宣言しています。`std.sys.Host` は、プログラムがホストから使える標準的なサービス（標準入出力やファイルシステムなど）のまとまりです。`std.os.args()` も `std.sys.Stdio` も `cli.report`（内部で `Stdio` を使う）も、この `Host` の範囲で使えます。

> **メモ** 第5章で見たとおり、`main` はルートなので `needs { std.tasks.Tasks }` のように個別の層を要求することはできません。`std.sys.Host` を `needs` に書き、必要なら中で `provide` する、というのがルートの作法です。

## 10.7 テスト — `MemFs` で永続化を確かめる

`main_tests.blood` には4本のテストがあります。

### (1) モデルのテスト

```blood
test "the model adds, completes, renders and removes entries" {
    let log = reading_log.model.Log { entries: [] }
    let id1 = log.add("Blood を手で書く")
    let id2 = log.add("TRPL を読む")
    assert id1 == 1 && id2 == 2
    assert log.len() == 2
    assert log.mark_done(id1)
    assert !log.mark_done(id1)
    let text = log.render()
    assert text.contains("[x] #1 Blood を手で書く\n")
    assert text.contains("[ ] #2 TRPL を読む\n")
    assert log.remove(id2)
    assert !log.remove(id2)
    assert log.len() == 1
    assert log.mark_done(999) == false
}
```

`Log { entries: [] }` は空のログです。`add` で2件追加し、`mark_done` を2回呼んで「1回目は成功、2回目は false」、`render` の文字列、`remove` の成否、存在しない id への `mark_done` を確かめています。

### (2) CLI パーサのテスト

```blood
test "the CLI parser understands every subcommand" {
    let add = cli.parse<reading_log.Command>(["add", "読みたい本"])?
    match add {
        .Add { title } => assert title == "読みたい本",
        _ => assert false,
    }
    ...
    assert cli.parse<reading_log.Command>(["list"])? is .List
    ...
}
```

`cli.parse<reading_log.Command>` に文字列の配列を渡すと、`Command` が返ります。`add` の `title`、`done` の `id` が正しく取り出せること、`list` が `.List` になること、ほかのサブコマンドも同様にパースできることを確かめています。`?` が使えるのは、テストブロックの中では失敗がそのままテスト失敗になるからでした（第5章）。

### (3) `MemFs` で保存と再読み込みを確かめる

```blood
test "commands persist to JSON through the in-memory filesystem" {
    provide { std.sys.MemFs } {
        let path = "/reading-log.json"
        let first = reading_log.execute(.Add { title: "最初の一冊" }, path)?
        assert first.contains("追加しました: #1")
        ...
        let raw = std.sys.Fs.read_text(path)?
        assert raw.contains("\"entries\"")
        assert raw.contains("最初の一冊")
        let reloaded = reading_log.store.load(path)?
        assert reloaded.len() == 1
        let intact = reloaded.render()
        assert intact.contains("[x] #1 最初の一冊")
    }
}
```

`provide { std.sys.MemFs }` の中で `execute` を呼び、`.Add`・`.List`・`.Done`・`.Remove` が期待どおりのメッセージを返すこと、保存されたファイルの中身が JSON になっていること、`store.load` で読み直しても状態が保たれていることを確かめています。実際のディスクには一切触れません。

### (4) 壊れた JSON のテスト

```blood
test "a broken JSON file becomes a readable error" {
    provide { std.sys.MemFs } {
        std.sys.Fs.write("/broken.json", b"{not json")?
        let failed = try {
            let _ = reading_log.store.load("/broken.json")?
            false
        } catch {
            reading_log.store.StoreError { message } => message.contains("JSON として読めません"),
        }
        assert failed
    }
}
```

`b"{not json"` はバイト文字列リテラルです。壊れた JSON を書いてから `store.load` を呼び、`StoreError` の `message` に「JSON として読めません」が含まれることを確かめています。`load` が成功してしまったら `false` になり、`assert failed` が失敗するので、テストとして意味があります。

テストを走らせましょう。

```sh
blood test
```

```text
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

## 10.8 ビルドして、実際に使う

いよいよ実行ファイルを作ります。

```sh
blood build -o reading-log
```

```text
ok: built reading_log.main -> reading-log
```

`--help` を付けてみます。

```text
読書メモを JSON ファイルに残す

Usage: reading-log <COMMAND>

Commands:
  add     読書メモを追加する
  list    読書メモを一覧する
  done    読了にする
  remove  エントリを削除する

Options:
  -h, --help  Print help
```

`@cli.Command(name: "reading-log", ...)` や各バリアントの `help` が、そのままヘルプに反映されています。終了コードは `0` です。

実際に使ってみましょう。空のディレクトリで次のように実行します。

```sh
./reading-log add "Blood を手で書く本"
./reading-log add "TRPL を読む"
./reading-log list
```

```text
追加しました: #1 Blood を手で書く本
追加しました: #2 TRPL を読む
[ ] #1 Blood を手で書く本
[ ] #2 TRPL を読む
```

`done 1` で1冊目を完了にし、`done 1` をもう一度実行します。

```sh
./reading-log done 1
./reading-log done 1
./reading-log done 99
```

```text
完了にしました: #1
見つかりません、またはすでに完了しています: #1
見つかりません、またはすでに完了しています: #99
```

2回目の `done 1` は、すでに完了しているのでその旨が表示されます。`remove 2` を2回実行します。

```sh
./reading-log remove 2
./reading-log remove 2
./reading-log list
```

```text
削除しました: #2
見つかりません: #2
[x] #1 Blood を手で書く本
```

`reading-log.json` の中身も見てみましょう。

```json
{"entries":[{"id":1,"title":"Blood を手で書く本","done":true}]}
```

モデルの `Log` と `Entry` が、そのまま JSON の `entries` 配列になり、各要素に `id`・`title`・`done` が入っています。

数値が必要なところに文字列を渡すと、CLI のパーサがエラーを出します。

```sh
./reading-log done abc
```

```text
error: invalid value 'abc' for '<ID>': expected a number

Usage: reading-log done <ID>

For more information, try '--help'.
```

終了コードは `2` です。`--help` は `0`、パースエラーは `2`、アプリのエラーは `1`、成功は `0`。`cli.report` と `main` の戻り値の設計が、そのまま終了コードの振る舞いになっています。

## 10.9 わざと失敗してみる

### (1) `Entry` の `@derive(std.Json)` を外す

`Entry` から `std.Json` を外し、`@derive(std.Eq)` だけにしてみます。

```blood
@derive(std.Eq)
pub struct Entry {
    pub id: u64,
    pub title: str,
    pub done: bool,
}
```

```text
[expand] rejected derive_attr: entries: its type has no `Json` impl (Json_for_Log) (in model.blood:11:1)
  hint: from `@derive` on `reading_log.model.Log`
error: 1 definition(s) refused
```

`Log` の `entries: Vec<Entry>` を JSON にするには、要素の `Entry` が `Json` を実装している必要があります。エラーは「どの導出が原因か」（`hint: from @derive on reading_log.model.Log`）まで教えてくれます。

### (2) `Log` の `@derive(std.Json)` を外す

今度は `Log` から `std.Json` を外してみます。

```blood
@derive(std.Eq)
pub struct Log {
    pub entries: Vec<Entry>,
}
```

```text
[check] rejected trait_impl: no impl of `std.Json` for `reading_log.model.Log` (reading_log.store.load) at store.blood:18:9 (expr 35)
  --> store.blood:18:9
   |
18 |         std.json.decode<reading_log.model.Log>(text)?
   |
  hint: add `@derive(std.Json)` on `reading_log.model.Log`, or write `impl std.Json for reading_log.model.Log { ... }`
```

今度は使う側（`store.blood` の `decode` と `encode`）で、`Log` が `std.Json` を実装していないと報告されます。ヒントも「`@derive(std.Json)` を付け忘れていませんか」と教えてくれます。

### (3) 壊れた JSON を実行時に読ませる

ビルドした `reading-log` があるディレクトリで、`reading-log.json` を壊してから `list` を実行してみます。

```sh
printf '{not json' > reading-log.json
./reading-log list
```

```text
reading-log: JSON として読めません: reading-log.json
```

終了コードは `1` です。スタックトレースではなく、`store.load` が返した `StoreError` のメッセージがそのまま表示されます。テスト（(4)）で確かめた内容が、実行ファイルでも同じように動いているのが分かります。

## 10.10 手を動かそう — `search` コマンドを追加する

**演習 10-1** `reading-log` に、タイトルに指定した語を含む記録だけを表示する `search` サブコマンドを追加してください。

1. `model.blood` に、`word` をタイトルに含む記録の行を集めるメソッドを追加する。

   ```blood
   pub fn Log.search_lines(l: Log, word: str) -> Vec<str>
   ```

   各行は `render` と同じ形式（`[x] #1 ...` または `[ ] #2 ...`）で、`e.title.contains(word)` が真の記録だけを入れる。完了済みかどうかで `x` と空白を切り替える。

2. `main.blood` の `Command` に `Search { word: str }` バリアントを追加する。

   ```blood
   @cli.Command(help: "タイトルを検索する")
   Search {
       @cli.Command(positional: true, help: "タイトルに含まれる語")
       word: str,
   },
   ```

3. `execute` の `match` に `.Search { word }` を追加する。`log.search_lines(word)` の結果が空なら `"見つかりません: $word"`、そうでなければ各行を改行でつないだ文字列を返す。

4. `main_tests.blood` に、`cli.parse` が `search` を解釈することと、`MemFs` の上で `Search` が正しく絞り込むことのテストを追加する。

解答は `examples/solutions_ch10/` に、`search` を追加した完全なパッケージとして置いてあります（`reading_log_plus` パッケージ、4テスト成功）。本文の `examples/ch10_reading_log/` は `search` を追加する前の状態なので、見比べながら自分の手で差分を入れてみてください。

余力があれば、次のような拡張にも挑戦してみましょう。

- `done` で「すでに完了している」と「見つからない」を区別して表示する（`find_index` と `done` を分けて調べる）
- `search` の結果を `render` と共通のヘルパーで作る
- 保存先を `--file <PATH>` のようなオプションで変えられるようにする（`@cli.Command` のオプション引数）

## 10.11 まとめ

- `@derive(std.Json, std.Eq)` を付けた構造体は、`std.json.encode<T>(値)` と `std.json.decode<T>(text)` で JSON に変換できる。
- ファイルの読み書きは `std.sys.Fs.read_text` / `write_atomic` を使い、`IoError { kind: .NotFound, .. }` や `std.Malformed`、`std.json.Bad` を `try` / `catch` で振り分ける。
- `@derive(cli.Command)` と `@cli.Command(name/about/help/positional)` でサブコマンド付き CLI を定義し、`cli.parse<T>(std.os.args())` でパース、`cli.report(u)` でヘルプやエラーを表示する。
- `main() -> u8 needs { std.sys.Host }` で終了コードを返す。ヘルプは `0`、CLI のエラーは `2`、アプリのエラーは `1`、成功は `0`。
- テストでは `provide { std.sys.MemFs }` を使い、`execute` を直接呼んで永続化を確かめる。
- 明示的な `std.Json` の導出漏れは `[expand]` や `[check]` の段階で、原因の型とヒント付きで報告される。

これで Blood の基本的な道具は一通り揃いました。次の寄り道では、`pkg/ui` を使ってネイティブ UI を描き、それを WebAssembly にしてブラウザで動かす話をします。
