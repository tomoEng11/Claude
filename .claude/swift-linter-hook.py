#!/usr/bin/env python3
"""
SwiftLint Hook for Claude Code
プロンプト送信時に自動的にSwiftLintを実行するフック
"""

import json
import sys
import subprocess
import os

def get_changed_swift_files(cwd):
    """
    変更されたSwiftファイルのリストを取得
    - 未追跡のファイル
    - 変更されたファイル
    - ステージングされたファイル
    """
    changed_files = set()

    try:
        # Gitリポジトリかどうかを確認
        result = subprocess.run(
            ["git", "rev-parse", "--git-dir"],
            cwd=cwd,
            capture_output=True,
            timeout=5
        )
        if result.returncode != 0:
            # Gitリポジトリでない場合は、全てのSwiftファイルを対象にする
            result = subprocess.run(
                ["find", ".", "-name", "*.swift", "-not", "-path", "*/.*"],
                cwd=cwd,
                capture_output=True,
                text=True,
                timeout=10
            )
            if result.returncode == 0:
                files = [f.strip().lstrip('./') for f in result.stdout.split('\n') if f.strip()]
                return files[:50]  # 最大50ファイルまで
            return []

        # 変更されたファイル（ステージング済み）
        result = subprocess.run(
            ["git", "diff", "--cached", "--name-only", "--diff-filter=d"],
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=5
        )
        if result.returncode == 0:
            for file in result.stdout.split('\n'):
                if file.endswith('.swift'):
                    changed_files.add(file.strip())

        # 変更されたファイル（未ステージング）
        result = subprocess.run(
            ["git", "diff", "--name-only", "--diff-filter=d"],
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=5
        )
        if result.returncode == 0:
            for file in result.stdout.split('\n'):
                if file.endswith('.swift'):
                    changed_files.add(file.strip())

        # 未追跡のファイル
        result = subprocess.run(
            ["git", "ls-files", "--others", "--exclude-standard"],
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=5
        )
        if result.returncode == 0:
            for file in result.stdout.split('\n'):
                if file.endswith('.swift'):
                    changed_files.add(file.strip())

    except (subprocess.TimeoutExpired, Exception) as e:
        print(f"⚠️  Git操作エラー: {e}", file=sys.stderr)
        return []

    return list(changed_files)

def main():
    try:
        # stdinからJSON入力を読み取る
        input_data = json.load(sys.stdin)
    except json.JSONDecodeError as e:
        print(f"JSON parse error: {e}", file=sys.stderr)
        sys.exit(1)

    prompt = input_data.get("prompt", "")
    cwd = input_data.get("cwd", "")

    if not cwd:
        sys.exit(0)

    # Swift関連のプロンプトかどうかを判定
    # .swift ファイルの言及、または lint/review/build などのキーワードを検出
    swift_keywords = [".swift", "swift", "lint", "review", "build", "コード", "実装"]
    should_run_lint = any(keyword in prompt.lower() for keyword in swift_keywords)

    if not should_run_lint:
        # Swift関連でない場合はスキップ
        sys.exit(0)

    # .swiftlint.yml が存在するか確認
    swiftlint_config = os.path.join(cwd, ".swiftlint.yml")
    if not os.path.exists(swiftlint_config):
        print("⚠️  .swiftlint.yml が見つかりません")
        sys.exit(0)

    # swiftlintコマンドが利用可能か確認
    try:
        subprocess.run(
            ["which", "swiftlint"],
            capture_output=True,
            check=True,
            timeout=5
        )
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
        print("⚠️  swiftlint がインストールされていません")
        print("インストール: brew install swiftlint")
        sys.exit(0)

    # 変更されたSwiftファイルを取得
    changed_files = get_changed_swift_files(cwd)

    if not changed_files:
        # 変更されたSwiftファイルがない場合はスキップ
        sys.exit(0)

    # SwiftLintを実行
    print("🔍 SwiftLint チェック実行中...")
    print(f"📝 チェック対象: {len(changed_files)} ファイル")
    try:
        # 変更されたファイルのみをチェック
        result = subprocess.run(
            ["swiftlint", "lint", "--quiet", "--strict"] + changed_files,
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=30
        )

        if result.stdout:
            lines = result.stdout.strip().split('\n')
            # 最大20行まで表示
            displayed_lines = lines[:20]
            print("\n📋 SwiftLint結果:")
            print('\n'.join(displayed_lines))

            if len(lines) > 20:
                print(f"\n... 他 {len(lines) - 20} 件の警告/エラー")

            # エラーがある場合は警告を表示
            if result.returncode != 0:
                print("\n⚠️  Lintエラーが検出されました。修正を検討してください。")
        else:
            print("✅ SwiftLint チェック完了: 問題なし")

    except subprocess.TimeoutExpired:
        print("⚠️  SwiftLint実行がタイムアウトしました", file=sys.stderr)
        sys.exit(0)
    except Exception as e:
        print(f"⚠️  SwiftLint実行エラー: {e}", file=sys.stderr)
        sys.exit(0)

    # 常に成功として終了（exit 0）
    # エラーがあってもプロンプトをブロックしない
    sys.exit(0)

if __name__ == "__main__":
    main()
