---
description: 現在のコミットからStacked PRs（依存関係のある複数のPR）を自動作成
---

現在のブランチの最新コミットから、Stacked PRsを自動作成してください。

以下のスクリプトを実行してください：

```bash
./.claude/scripts/stack-pr.sh 3
```

スクリプトが実行する内容：
1. 各コミットごとに独立したブランチを作成
2. 依存関係を設定（step2のbase = step1のブランチ）
3. Draft PRを作成（コミットメッセージからdescription自動生成）

実行後、作成されたPRのリストを表示してください。
