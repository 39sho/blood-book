---
title: "第6章 パッケージとモジュール"
description: "package.blood、namespace、pub と priv、複数ファイルのパッケージを組み立てる。"
---

> **この章の学習目標**
>
> - `package.blood` にパッケージの名前・バージョン・入口を書けるようになる
> - `namespace` とドット区切りのパスで、複数ファイルの定義を呼び出せるようになる
> - `pub` と `priv` の使いどころを理解する
> - 複数ファイルのパッケージを `blood run` / `blood build` / `blood test` で動かせるようになる
> - ファイルをまたぐときの所有権（`move book`）の理由を説明できるようになる

この章のコードは `examples/ch06_packages/` にあります（4テスト成功、`blood run` と `blood build` も確認済み）。本棚を管理する小さなパッケージを、4つのファイルに分けて作ります。

## 6.1 パッケージの設計図 — `package.blood`

Blood では、1つのディレクトリが1つのパッケージです。パッケージのルートには `package.blood` を置きます。

```blood
/// 小さな読書管理ライブラリ。複数ファイルを1つのパッケージにまとめる。
Package {
    name: "ch06_packages"
    version: "0.1.0"
    entry: "ch06.main"
}
```

- `name`：パッケージ名。ディレクトリ名と一致していなくても構いませんが、揃えると分かりやすいです。
- `version`：バージョン。
- `entry`：プログラムの入口。`namespace.関数名` の形で書きます。ここでは `namespace ch06` の `main` です。

> **メモ** テストだけを走らせるパッケージ（第2〜5章の一部）では `entry` を省略しています。`entry` は `blood run` や `blood build` で実行ファイルを作るときに必要です。

## 6.2 ファイルと `namespace`

このパッケージは次の4つの `.blood` ファイルで構成されています。

| ファイル | namespace | 役割 |
| --- | --- | --- |
| `model.blood` | `ch06.model` | `Book` 構造体とそのメソッド、補助関数 |
| `shelf.blood` | `ch06.shelf` | `Shelf` 構造体とそのメソッド |
| `main.blood` | `ch06` | `report` 関数、`main`、簡単なテスト |
| `shelf_tests.blood` | `ch06.tests` | 本棚のテスト |

Blood には **`import` がありません**。その代わり、すべての定義は `namespace` を先頭に付けたフルパスで参照します。

```blood
let shelf = ch06.shelf.Shelf.new()
shelf.add(ch06.model.Book.from_parts("Blood を手で書く本", "  人間  ", 320))
```

`ch06.model.Book.from_parts` は「`ch06.model` 名前空間の `Book` 型の関連関数 `from_parts`」です。Rust の `::` の代わりに `.` を使う、と思えばよいでしょう。

`Vec` や `Option`、`Result`、`Map`、`Set` のような標準の名前は、`@prelude` としてどのファイルからでも裸の名前で使えます。`std.sys.Fs` や `std.sys.Clock` のように、`std` のサービスはフルパスで書きます。

1つのファイルに複数の `namespace` を書くこともできます。`namespace` は次の `namespace` かファイルの終わりまで有効です。本書では1ファイル1名前空間に統一しています。

## 6.3 `pub` と `priv`

Blood の可視性には、`pub`・`priv`・何も書かないの3通りがあります。ただし 0.0.19 の現在、**何も書かない定義も `pub` と同じく他のパッケージから見えます**。公式ガイドはこれを移行期の挙動と位置づけ、公開する定義には `pub`、隠す定義には `priv` を明示するよう勧めています（将来、無印はパッケージ内だけに閉じる予定です）。本書もその方針に従い、公開 API には `pub`、隠したいものには `priv` を書きます。

| 書き方 | 同じファイル | 同じパッケージの別ファイル | 他のパッケージ |
| --- | --- | --- | --- |
| `pub` | 見える | 見える | 見える（公開 API） |
| 何も書かない | 見える | 見える | 現状は見える（移行期。将来は非公開予定） |
| `priv` | 見える | 同じ namespace なら短い名前で見える。別 namespace からは呼べない | 見えない |

このパッケージの `Book` は、利用者に見せる公開 API として、構造体にもフィールドにも `pub` を付けています。

```blood
/// 1冊の本。公開 API なのでフィールドにも pub を付ける。
pub struct Book {
    pub title: str,
    pub author: str,
    pub pages: u64,
}
```

`pub` を付けたフィールドは、他のパッケージからも `b.title` のように読んだり、`Book { title: ..., author: ..., pages: ... }` と組み立てたりできます。フィールドを隠したいときは `priv` を付けます（無印は現状公開扱いなので使いません）。

`Shelf` の `books` フィールドは `priv` にして、本棚の内部表現を外から組み立てたり書き換えたりできないようにしています。

```blood
/// 本棚。Vec<Book> を所有し、追加や集計をメソッドで提供する。
pub struct Shelf {
    priv books: Vec<ch06.model.Book>,
}
```

`priv` を付けたフィールドは、その型のホーム（同じパッケージ・同じ namespace）の外では、構造体リテラルで組み立てたり、書き換えたり、`mut` で借りたりできません。`Shelf` は `namespace ch06.shelf`、`main.blood` は `namespace ch06` なので、`books` を組み立て・書き換えできるのは `shelf.blood` だけです。外からは `Shelf` のメソッドを通して操作します。フィールドを隠すことで、本棚の内部表現を後から変えても、外のコードが壊れにくくなります。

ファイルの中だけで使う関数は `priv` を付けます。

```blood
/// ch06.model の中だけで使う補助関数。他の namespace や他パッケージからは見えない。
priv fn clean(s: str) -> str {
    s.trim()
}

/// 著者名を整えて本を作る。priv fn は同じファイル（同じ namespace）から呼べる。
pub fn Book.from_parts(title: str, author: str, pages: u64) -> Book {
    Book {
        title: title.clone(),
        author: clean(author).clone(),
        pages,
    }
}
```

`clean(author)` は前後の空白を取り除きます。`Book.from_parts("x", "  ann  ", 10).author` は `"ann"` になります。`priv fn clean` は同じ `model.blood` の中からは呼べます。同じ `namespace ch06.model` の兄弟ファイルがあれば `clean(...)` と短い名前で呼べますが、修飾名 `ch06.model.clean(...)` を使えるのは宣言した `model.blood` だけです。`main.blood`（`namespace ch06`）や `shelf.blood`（`namespace ch06.shelf`）は別 namespace なので呼べず、`unbound_name` になります。

> **メモ** 本書では、公開 API に `pub`、隠したい定義とフィールドに `priv` を明示します。0.0.19 では無印も公開扱いなので、「無印ならパッケージ内」とは覚えないでください。公式ガイドによれば、無印は将来パッケージ内（フィールドはパッケージ・namespace 内）に閉じる予定です。`priv` を付けた関数を別 namespace のファイルから呼ぶと `unbound_name`、`priv` を付けたフィールドをホーム外で組み立てようとすると `privacy_violation` になります。

## 6.4 `Book` と `Shelf` を組み立てる

`Shelf` のメソッドを見てみましょう。

```blood
/// 空の本棚を作る。
pub fn Shelf.new() -> Shelf {
    Shelf { books: [] }
}

/// 本を1冊追加する。本棚を書き換えるので mut。
pub fn Shelf.add(mut s: Shelf, move book: ch06.model.Book) {
    s.books.push(book)
}

/// 本の冊数。
pub fn Shelf.len(s: Shelf) -> u64 {
    s.books.len()
}

/// ページ数の合計。
pub fn Shelf.total_pages(s: Shelf) -> u64 {
    let total: u64 = 0
    for b in s.books {
        total += b.pages
    }
    total
}

/// 指定した著者の本のタイトルを集める。
pub fn Shelf.titles_by(s: Shelf, author: str) -> Vec<str> {
    let out: Vec<str> = []
    for b in s.books {
        if b.author == author {
            out.push(b.title.clone())
        }
    }
    out
}
```

`Shelf.add` の第2引数が `move book: ch06.model.Book` になっていることに注目してください。`book` は受け取ったあと、`s.books.push(book)` で本棚の `Vec` の中に**移動**されます。もし第2引数が普通の read パラメータ `book: ch06.model.Book` のままだと、借りている本を `Vec` に所有させようとして `convention_mismatch` エラーになります（この章の最後で実際に見ます）。

`move book` にすると、呼び出し側は本の所有権を `add` に渡し、`add` はそれを本棚に移します。所有権の流れが型に表れているわけです。

次に、これらを呼び出す `main.blood` です。

```blood
/// 本棚の内容を1つの文字列にまとめる。
pub fn report() -> str {
    let shelf = ch06.shelf.Shelf.new()
    shelf.add(ch06.model.Book.from_parts("Blood を手で書く本", "  人間  ", 320))
    shelf.add(ch06.model.Book.from_parts("小さな本", "人間", 120))
    let out: str = "冊数: ${shelf.len()}\n"
    out.push("合計ページ: ${shelf.total_pages()}\n")
    for title in shelf.titles_by("人間") {
        out.push("- $title\n")
    }
    out
}

/// プログラムの入口。標準出力へレポートを書く。
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(report())?
}

test "report includes titles by the author" {
    let text = report()
    assert text.contains("冊数: 2\n")
    assert text.contains("合計ページ: 440\n")
    assert text.contains("- 小さな本\n")
}
```

`Book.from_parts(...)` はその場で新しい `Book` を作る一時的な値なので、`move` を書かなくても `add` の `move book` に渡せます。もし変数に入れた本を渡すなら、`let b = ...; shelf.add(move b)` のように書けます（ローカル変数では省略も可能ですが、本書では明示します）。

`books` フィールドは `priv` で、本棚のホーム（`ch06.shelf`）の外からは組み立てたり書き換えたりできないので、`main.blood` は `shelf.len()` や `shelf.total_pages()` というメソッドを通して本棚に尋ねています。

## 6.5 テストを別ファイルに置く

テストは同じファイルに書いてもよいですし、`shelf_tests.blood` のように別ファイルに分けても構いません。パッケージ内のすべての `test` ブロックが `blood test` の対象になります。

```blood
namespace ch06.tests

/// テスト用に本を1冊作る小さなヘルパー。
priv fn book(title: str, author: str, pages: u64) -> ch06.model.Book {
    ch06.model.Book.from_parts(title, author, pages)
}

test "books add up" {
    let shelf = ch06.shelf.Shelf.new()
    shelf.add(book("A", "ann", 100))
    shelf.add(book("B", "bob", 250))
    assert shelf.len() == 2
    assert shelf.total_pages() == 350
    assert shelf.titles_by("ann") == ["A"]
    assert shelf.titles_by("nobody").len() == 0
}
```

テスト用の `priv fn book` はこのテストファイル専用のヘルパーです（同じ `namespace ch06.tests` の兄弟ファイルがあれば短い名前で呼べます）。`Vec<str>` の比較は `==` でできます（`["A"]` のようなリテラルとも比較可能）。4つのテストは、空の本棚、冊数と合計ページ、著者での絞り込み、ページ数による分類を確認しています。

## 6.6 動かしてみる

テストを走らせます。

```sh
blood test
```

```text
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

プログラムを実行します。

```sh
blood run
```

```text
冊数: 2
合計ページ: 440
- Blood を手で書く本
- 小さな本
```

ネイティブの実行ファイルも作れます。

```sh
blood build -o ch06-report
./ch06-report
```

```text
ok: built ch06.main -> ch06-report
```

実行すると、`blood run` と同じ出力が得られます。`report()` の中で著者名の前後の空白が `clean` で取り除かれ、`"人間"` の本だけが2冊とも選ばれているのが分かります。

## 6.7 わざと失敗してみる

### (1) read パラメータの本をそのまま `Vec` に入れようとする

`Shelf.add` の第2引数から `move` を外してみます。

```blood
pub fn Shelf.add(mut s: Shelf, book: ch06.model.Book) {
    s.books.push(book)
}
```

```text
[check] rejected convention_mismatch: takes argument 2 by `move`, but this argument is `view`; the callee keeps this argument: write `move` on it, or `.clone()` it (ch06.shelf.Shelf.add) at shelf.blood:15:18 (expr 3)
  hint: pass `move <arg>` to transfer ownership, or `<arg>.clone()` to keep using it (if `<arg>` is a read parameter, change it to `move` or `.clone()` it)
```

`Vec.push` は要素の所有権を受け取ります。`book` は借りているだけなので、`s.books.push(move book)` と書くか、引数を `move book: ch06.model.Book` に変更します。所有権を本棚に移すのが自然なので、後者を選びました。

### (2) `priv fn` を別 namespace のファイルから呼ぶ

`model.blood` の `priv fn clean` を `main.blood`（`namespace ch06`）から `ch06.model.clean(" x ")` と呼んでみると、別 namespace からは見えていないので「そんな名前はない」と報告されます。実際に別の小さなパッケージで `priv fn hidden` を別ファイルから呼んだときの出力は次のとおりです。

```text
[load] rejected unbound_name: demo.other.hidden (main.blood) at main.blood:3:13
```

`priv` を付けた関数は、他のパッケージからは見えず、同じパッケージでも別の namespace のファイルからは呼べません。`main.blood` は `namespace ch06`、`model.blood` は `namespace ch06.model` なので、上の呼び出しは通りません。別 namespace から使いたいなら `pub fn clean` にして公開します。（同じ `namespace ch06.model` の兄弟ファイルなら `clean(" x ")` と短い名前で呼べますが、修飾名 `ch06.model.clean` を使えるのは宣言した `model.blood` だけです。）

### (3) `priv` フィールドをホーム外から組み立てようとする

`Shelf` の `books` から `priv` を外すと、現在の 0.0.19 では無印は公開扱いなので、別の namespace や他のパッケージからも `Shelf { books: [] }` と書けます。一方、`priv` を付けたフィールドは、型のホーム（同じパッケージ・同じ namespace）の外では構造体リテラルで初期化できません。`Shelf` のホームは `ch06.shelf`、`main.blood` は `namespace ch06` なので、次のように拒否されます。

```text
[check] rejected privacy_violation: priv struct literal (demo.main) at main.blood:3:13 (expr 1)
```

`Shelf.new()` のようなコンストラクタを用意して、内部のフィールドは `priv` のまま隠すのがよい設計です。

## 6.8 手を動かそう

**演習 6-1** 第6章のパッケージに「指定したページ数以上の本のタイトルを集める」機能を追加してください。

- `model.blood` の `Book` に `pub fn Book.is_longer_than(b: Book, min_pages: u64) -> bool` を追加する（`b.pages >= min_pages`）。
- `shelf.blood` の `Shelf` に `pub fn Shelf.long_titles(s: Shelf, min_pages: u64) -> Vec<str>` を追加する。各本について `b.is_longer_than(min_pages)` なら `b.title.clone()` を集める。
- `shelf_tests.blood` に、300ページ以上の本が正しく選ばれるテストを追加する。

解答は付録 D に、独立したパッケージ `answers06` として検証したコードを載せています。

**考えてみよう** `Shelf.add` を `move book` ではなく `book: ch06.model.Book` のままにして、中で `book.clone()` する設計も考えられます。呼び出し側にとってどちらが使いやすいでしょうか？　所有権を渡す設計と、複製して受け取る設計の長所短所を話し合ってみましょう。

## 6.9 まとめ

- 1ディレクトリ＝1パッケージ。`package.blood` に `name`、`version`、`entry` を書く。
- ファイルごとに `namespace` を宣言する。`import` はなく、`ch06.model.Book.from_parts` のようにフルパスで参照する。
- `Vec`、`Option`、`Result`、`Map`、`Set` などは `@prelude` で裸の名前が使える。
- 公開 API の定義とフィールドには `pub` を付ける。隠したい定義とフィールドには `priv` を付ける（0.0.19 の無印は公開扱い。将来は非公開予定）。
- テストは同じファイルでも別ファイルでもよい。`test` ブロックはパッケージ全体から集められる。
- 別ファイルの構造体を `Vec` に所有させるときは、`move book` のように所有権の移動を型に書く。

次の章では、いよいよ Blood の抽象化機能に踏み込みます。`Map` と `Set`、クロージャ、ジェネリクス、トレイトを使って、「どんな型でも動く関数」と「データを変換する短い式」を手に入れます。
