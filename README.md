# rex-plugins

Rex のプラグインを集めたモノレポ。各プラグインの使い方は、それぞれのディレクトリの README に書く。

| ディレクトリ | 中身 |
| --- | --- |
| [lua/rex_plugins](lua/rex_plugins) | プラグインを git で取ってきて読み込むローダー |
| [lua/pane_list](lua/pane_list) | 全セッション・全タブのペインを一覧して移動する |

## 入れ方

`~/.config/rex/init.lua` の先頭に、ローダーを読み込む数行を書く。手元に clone があればそれを読み、無ければ `~/.local/share/rex/plugins` に clone する。

```lua
local dev = os.getenv("HOME") .. "/workspace/rex-plugins"
local root = os.getenv("HOME") .. "/.local/share/rex/plugins/rex-plugins"
local self = io.open(dev) and dev or root
if not io.open(self) then
  rex.exec({ "git", "clone", "--filter=blob:none", "https://github.com/rin2yh/rex-plugins.git", root })
end
package.path = self .. "/lua/?/init.lua;" .. package.path
```

そのあとローダーに、使うプラグインを渡す。書き方は [ローダーの README](lua/rex_plugins/README.md) を見る。

## 開発

ツールは [mise](https://mise.jdx.dev/) で入れる。コミットのたびに lint・フォーマットの確認・テストを走らせるには、git hooks を有効にする。

```sh
mise install
git config core.hooksPath .githooks
```

テストは Rex の Lua で動くので、`rex` コマンドが要る。

## ライセンス

MIT
