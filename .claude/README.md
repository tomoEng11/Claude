# Claude Code - SwiftLint Hooks 設定

このディレクトリには、Claude Code でプロンプト送信時に自動的に SwiftLint を実行するための設定が含まれています。

## ファイル構成

```
.claude/
├── README.md              # このファイル
├── settings.json          # Claude Code の hooks 設定
└── swift-linter-hook.py   # SwiftLint 実行スクリプト
```

## 動作の仕組み

1. Claude Code でプロンプトを送信すると、`UserPromptSubmit` フックが発火します
2. `swift-linter-hook.py` が実行され、プロンプト内容を解析します
3. Swift 関連のキーワード（`.swift`, `lint`, `review`, `build` など）が含まれている場合、SwiftLint を実行します
4. Lint 結果が Claude Code のコンテキストに自動的に追加されます

## SwiftLint の実行条件

以下のいずれかの条件でSwiftLintが自動実行されます：

- プロンプトに `.swift` が含まれる
- `swift`, `lint`, `review`, `build` などのキーワードが含まれる
- 日本語の `コード` や `実装` などが含まれる

## 設定の詳細

### settings.json

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "./.claude/swift-linter-hook.py",
            "timeout": 60000
          }
        ]
      }
    ]
  }
}
```

- **timeout**: フックの実行タイムアウト（60秒）
- **command**: 実行するスクリプトのパス（プロジェクトルートからの相対パス）

### swift-linter-hook.py

このスクリプトは以下の処理を行います：

1. stdin から JSON 形式で入力を受け取る
2. プロンプト内容とカレントディレクトリを抽出
3. Swift 関連のキーワードを検出
4. SwiftLint を実行（`swiftlint lint --quiet --strict`）
5. 結果を標準出力に表示（最大20行）

#### 重要な仕様

- エラーがあっても**プロンプトはブロックされません**（常に exit 0）
- 最大20行まで結果を表示（それ以上は省略）
- タイムアウトは30秒
- `.swiftlint.yml` が存在しない場合はスキップ

## SwiftLint 設定

プロジェクトルートの `.swiftlint.yml` に SwiftLint のルールが定義されています。

### 主要な設定

- **行の長さ**: 警告 120文字、エラー 200文字
- **ファイルの長さ**: 警告 400行、エラー 1000行
- **関数の長さ**: 警告 50行、エラー 100行
- **カスタムルール**: `print()` の使用を警告

## 手動での SwiftLint 実行

フックを介さず、手動で SwiftLint を実行することもできます：

```bash
# プロジェクトルートで実行
swiftlint lint

# 詳細表示
swiftlint lint --verbose

# 自動修正
swiftlint --fix
```

## トラブルシューティング

### フックが動作しない場合

1. **スクリプトの実行権限を確認**:
   ```bash
   ls -la .claude/swift-linter-hook.py
   # -rwx--x--x であることを確認
   ```

2. **手動でフックをテスト**:
   ```bash
   echo '{"prompt": "swift review", "cwd": "'"$(pwd)"'"}' | ./.claude/swift-linter-hook.py
   ```

3. **Python3 が利用可能か確認**:
   ```bash
   which python3
   ```

### SwiftLint がインストールされていない場合

```bash
# Homebrew でインストール
brew install swiftlint

# インストール確認
swiftlint version
```

## フックの無効化

一時的にフックを無効化したい場合：

1. **settings.json を削除またはリネーム**:
   ```bash
   mv .claude/settings.json .claude/settings.json.bak
   ```

2. **または settings.json の hooks セクションをコメントアウト** （JSON はコメント非対応なので削除が必要）

## 参考リンク

- [Claude Code Hooks ドキュメント](https://docs.claude.com/claude-code/hooks)
- [SwiftLint 公式ドキュメント](https://github.com/realm/SwiftLint)
- [SwiftLint ルール一覧](https://realm.github.io/SwiftLint/rule-directory.html)

## カスタマイズ

### 実行条件のカスタマイズ

`swift-linter-hook.py` の `swift_keywords` リストを編集して、検出キーワードを変更できます：

```python
swift_keywords = [".swift", "swift", "lint", "review", "build", "コード", "実装"]
```

### 表示行数の変更

結果の表示行数を変更したい場合、`swift-linter-hook.py` の以下の部分を編集します：

```python
# 最大20行まで表示
displayed_lines = lines[:20]  # <- この数値を変更
```

### 追加のLinterの統合

他の linter（例: swift-format）を追加したい場合、`swift-linter-hook.py` に処理を追加するか、別のフックスクリプトを作成して `settings.json` の `hooks` 配列に追加します。

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "./.claude/swift-linter-hook.py",
            "timeout": 60000
          },
          {
            "type": "command",
            "command": "./.claude/swift-format-hook.py",
            "timeout": 60000
          }
        ]
      }
    ]
  }
}
```
