# Hako

Roblox 向け UI ライブラリ。墨色のダークテーマに朱色のアクセント、タッチ操作前提で作られています。

## 使い方

```lua
local Hako = loadstring(game:HttpGet("https://raw.githubusercontent.com/socoolkka/Hako/main/Library.lua"))()

local win = Hako:Window({ Title = "my script", Folder = "myscript" })
local main = win:Tab("Main")
local aim = main:Group("Aim", "left")

aim:Toggle("Enabled", { Flag = "aim", Callback = function(v) print(v) end })
aim:Slider("Smooth", { Flag = "smooth", Min = 1, Max = 30, Default = 8 })

win:UITab("UI")
Hako:Load("default")
```

詳しいサンプルは [Example.lua](Example.lua) を見てください。
API の全容と注意点は [For ai.txt](For%20ai.txt) にまとめてあります（AI にコードを書かせる時用）。

## 特徴

- Window → Tab → Group → 要素 のシンプルな構成。値は `Flag` で管理し `Hako.Flags` から読める
- 要素: Toggle / Slider / Dropdown（検索・複数選択・Player/Team 対応）/ Input / Button / Label / Paragraph / Code / Divider / Graph
- Obsidian 式カラーピッカー（SV・色相・透明度・Hex/RGB）に、旗型ストップで編集できるグラデーション付き
- Keybind / KeyPicker（Press / Toggle / Hold / Always、MB1・MB2 対応）
- Depbox（条件を満たす時だけ要素を表示）
- テーマと config は別ファイル。テーマは組み込み5種 + 自作保存、アクセントはグラデーションが流れる
- カスタムボタンと浮動パネルを画面に置けて、位置や見た目を config に保存できる
- 要素検索（find ボタン）、通知（位置・出てくる方向を変更可）、ウォーターマーク、カスタムカーソル（タップ対応）
- ウィンドウドラッグはゴースト枠方式（ドラッグ中は枠だけ動き、離すと本体がそこへ移動）
- フォント・文字サイズ・透明度・角丸・枠線・タブ位置・背景画像などを UI タブから変更可能
- スマホ対応：全要素タッチ操作可、開閉ボタン表示、ドラッグは指ごとに判定

## 保存について

自動保存・自動ロードはありません。ファイルに書くのは明示的な保存だけです。

- config: `Hako:Save("名前")` / `Hako:Load("名前")` → `<Folder>/<名前>.json`
- テーマ: `Hako:SaveTheme("名前")` / `Hako:LoadTheme("名前")` → `<Folder>/themes/<名前>.json`
- 保存先フォルダは Window の `Folder` で決められます（例: `Folder = "myscript"`）

## 互換性

以下の UI ライブラリで作られたスクリプトは、読み込みリンクを Hako に変えるだけで動きます。

Obsidian（ThemeManager / SaveManager 含む）/ LinoriaLib / Rayfield / Rayfield Gen2 / Orion / WindUI / Fluent / Fluent-Renewed / Kavo / MacLib / Luna / DrRay / Venyx / MaterialLua / Bracket / Finity / DiscordLib / Solaris / Pepsis / Airstrike / Turtle / Wally / Ligma / Neverlose / RXM / VibeUI / Flux / informant.wtf / Tokyo / Abyss / Gamesneeze / Jan / xsx / Octernal / Yun V2 / PPHud / Criminality / Venus

## ライセンス

使用は自由ですが、改造・再配布は禁止です（[LICENSE](LICENSE)）
