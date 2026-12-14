# rex-plugins

Rex のプラグインと、それを git で取ってきて読み込むローダー。

- `lua/rex_plugins`: ローダー
- `lua/pane_list`: 全セッション・全タブのペインを一覧して移動する

## 使い方

`~/.config/rex/init.lua` に書く。手元に clone があればそれを読み、無ければ `~/.local/share/rex/plugins` に clone する。

```lua
local dev = os.getenv("HOME") .. "/workspace/rex-plugins"
local root = os.getenv("HOME") .. "/.local/share/rex/plugins/rex-plugins"
local self = io.open(dev) and dev or root
if not io.open(self) then
  rex.exec({ "git", "clone", "--filter=blob:none", "https://github.com/<owner>/rex-plugins.git", root })
end
package.path = self .. "/lua/?/init.lua;" .. package.path

require("rex_plugins").setup({
  -- rev を書くとそのコミットに固定する。dir があればそれを読み、clone しない
  {
    "<owner>/rex-plugins",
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

取れない・読めないプラグインは警告のログを出して飛ばし、ほかのプラグインと Rex の起動は止めない。

## テスト

```sh
./test/run.sh
```
