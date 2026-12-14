# rex_plugins

プラグインを git で取ってきて `package.path` に追加し、読み込むローダー。lazy.nvim と同じく、ローダー自身もこの仕組みで更新する。

## 使い方

[リポジトリの README](../../README.md) の数行でローダーを読み込んだあと、`setup` に spec の一覧を渡す。

```lua
require("rex_plugins").setup({
  {
    "rin2yh/rex-plugins",
    rev = "<コミットの SHA>",
    dir = "~/workspace/rex-plugins",
    main = "pane_list",
    opts = { open_key = "cmd+p" },
  },
})
```

spec には次のキーを書ける。

- `[1]`: `owner/repo`（GitHub）か git の URL。
- `rev`: 固定するコミットの SHA。
- `dir`: 手元のディレクトリ。あればそれを読み、clone しない。
- `name`: clone 先のディレクトリ名。省くとリポジトリ名になる。
- `main`: 読み込むモジュール。`setup` があれば `opts` を渡して呼ぶ。
- `opts`: `setup` に渡す表。

同じリポジトリの別のプラグインを使うときは、`main` を変えた spec を並べる。clone は1つを共有する。

取れない・読めないプラグインは警告のログを出して飛ばし、ほかのプラグインと Rex の起動は止めない。

## テスト

```sh
./lua/rex_plugins/test/run.sh
```
