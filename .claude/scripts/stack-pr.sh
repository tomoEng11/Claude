#!/bin/bash
# Stacked PRs 作成スクリプト
# 使い方: ./stack-pr.sh [コミット数]

set -e

# 色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# エラーハンドリング
error_exit() {
    echo -e "${RED}❌ エラー: $1${NC}" >&2
    exit 1
}

# ghコマンドの確認
if ! command -v gh &> /dev/null; then
    error_exit "GitHub CLI (gh) がインストールされていません\nインストール: brew install gh"
fi

# Gitリポジトリの確認
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    error_exit "Gitリポジトリではありません"
fi

# 引数の取得
COMMIT_COUNT=${1:-3}
CURRENT_BRANCH=$(git branch --show-current)
BASE_BRANCH="main"

echo -e "${BLUE}🚀 Stacked PRs を作成します${NC}"
echo -e "${BLUE}📊 対象: 最新 ${COMMIT_COUNT} コミット${NC}"
echo ""

# 現在のブランチがmainかどうか確認
if [ "$CURRENT_BRANCH" = "$BASE_BRANCH" ]; then
    error_exit "mainブランチで実行しないでください\nfeatureブランチで作業してください"
fi

# コミット数の確認
AVAILABLE_COMMITS=$(git rev-list --count HEAD ^$BASE_BRANCH)
if [ "$AVAILABLE_COMMITS" -lt "$COMMIT_COUNT" ]; then
    echo -e "${YELLOW}⚠️  利用可能なコミット数: ${AVAILABLE_COMMITS}${NC}"
    COMMIT_COUNT=$AVAILABLE_COMMITS
fi

if [ "$COMMIT_COUNT" -lt 1 ]; then
    error_exit "mainブランチとの差分がありません"
fi

# コミット情報を取得
echo -e "${BLUE}📝 コミット一覧:${NC}"
git log --oneline HEAD~${COMMIT_COUNT}..HEAD

echo ""
read -p "これらのコミットでStacked PRsを作成しますか? (y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "キャンセルしました"
    exit 0
fi

# 各コミットごとにブランチとPRを作成
PREV_BRANCH="$BASE_BRANCH"
PR_NUMBERS=()

for i in $(seq 1 $COMMIT_COUNT); do
    COMMIT_INDEX=$((COMMIT_COUNT - i))
    COMMIT_HASH=$(git rev-parse HEAD~${COMMIT_INDEX})
    COMMIT_SHORT_HASH=$(git rev-parse --short HEAD~${COMMIT_INDEX})
    COMMIT_MSG=$(git log -1 --pretty=%s $COMMIT_HASH)
    COMMIT_BODY=$(git log -1 --pretty=%b $COMMIT_HASH)

    # ブランチ名を生成
    BRANCH_NAME="stack/${CURRENT_BRANCH}/step${i}-${COMMIT_SHORT_HASH}"

    echo ""
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}📦 Step ${i}/${COMMIT_COUNT}: ${COMMIT_MSG}${NC}"
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # ブランチを作成
    echo -e "${BLUE}🌿 ブランチ作成: ${BRANCH_NAME}${NC}"
    if [ "$i" -eq 1 ]; then
        # 最初のコミット
        git checkout -b "$BRANCH_NAME" HEAD~${COMMIT_COUNT}
        git cherry-pick $COMMIT_HASH
    else
        # 2番目以降のコミット
        git checkout "$PREV_BRANCH"
        git checkout -b "$BRANCH_NAME"
        git cherry-pick $COMMIT_HASH
    fi

    # ブランチをpush
    echo -e "${BLUE}⬆️  Push中...${NC}"
    git push -u origin "$BRANCH_NAME"

    # PR descriptionを生成
    PR_TITLE="[Stack ${i}/${COMMIT_COUNT}] ${COMMIT_MSG}"
    PR_BODY="## 📦 Stacked PR - Step ${i}/${COMMIT_COUNT}

### 変更内容
${COMMIT_MSG}

${COMMIT_BODY}

### 📚 Stack情報
- **順序**: ${i}/${COMMIT_COUNT}
- **Base**: \`${PREV_BRANCH}\`
"

    if [ "$i" -gt 1 ]; then
        PREV_PR_NUMBER=${PR_NUMBERS[$((i-2))]}
        PR_BODY="${PR_BODY}- **依存PR**: #${PREV_PR_NUMBER}

"
    fi

    PR_BODY="${PR_BODY}### ⚠️ マージ順序
この変更は **Step ${i}** です。"

    if [ "$i" -gt 1 ]; then
        PR_BODY="${PR_BODY}
**Step $((i-1)) がマージされた後**にマージしてください。"
    fi

    PR_BODY="${PR_BODY}

### 🔍 確認事項
- [ ] コードレビュー完了
- [ ] SwiftLint チェック通過
- [ ] ビルド成功
"

    if [ "$i" -gt 1 ]; then
        PR_BODY="${PR_BODY}- [ ] Step $((i-1)) がマージ済み
"
    fi

    PR_BODY="${PR_BODY}
---
🤖 Generated with [Claude Code](https://claude.com/claude-code)
"

    # Draft PRを作成
    echo -e "${BLUE}📝 Draft PR作成中...${NC}"
    PR_URL=$(gh pr create \
        --base "$PREV_BRANCH" \
        --title "$PR_TITLE" \
        --body "$PR_BODY" \
        --draft)

    # PR番号を取得
    PR_NUMBER=$(echo "$PR_URL" | grep -o '[0-9]*$')
    PR_NUMBERS+=("$PR_NUMBER")

    echo -e "${GREEN}✅ Draft PR作成完了: ${PR_URL}${NC}"

    # 次のループのために前のブランチを更新
    PREV_BRANCH="$BRANCH_NAME"
done

# 元のブランチに戻る
git checkout "$CURRENT_BRANCH"

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}🎉 Stacked PRs作成完了！${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${BLUE}📋 作成されたPR:${NC}"
for i in "${!PR_NUMBERS[@]}"; do
    PR_NUM=${PR_NUMBERS[$i]}
    echo -e "  ${GREEN}Step $((i+1)): #${PR_NUM}${NC} - $(gh pr view $PR_NUM --json title -q .title)"
done

echo ""
echo -e "${YELLOW}📝 次のステップ:${NC}"
echo -e "  1. 各PRをレビュー"
echo -e "  2. Draft → Ready for reviewに変更"
echo -e "  3. ${GREEN}Step 1から順番にマージ${NC}"
echo -e "  4. マージ後、次のPRのbaseを更新:"
echo -e "     ${BLUE}gh pr edit <pr-number> --base main${NC}"
echo ""
