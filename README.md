# Git Branch Cleanup Command

`git cleanup-branches` は、マージ済みのローカルブランチを安全に整理するための Git カスタムコマンドです。

Bash で動作する単体スクリプト `git-cleanup-branches` として提供します。`PATH` が通っている場所に置くと、任意の Git リポジトリで `git cleanup-branches` として実行できます。

## 特徴

- デフォルトは `--dry-run` です。
- 削除は `git branch -d` のみを使用します。
- 強制削除は実装していません。
- `.branch-clean-ignore` で保護ブランチを指定できます。
- 現在チェックアウト中のブランチ、保護ブランチ、未マージブランチは削除しません。
- `--dry-run` と `--run` のどちらでもログを保存します。

## セットアップ

Git Bash で `install.sh` を実行します。

```bash
./scripts/install.sh
```

デフォルトでは `~/.local/bin` に `git-cleanup-branches` をインストールします。`~/.local/bin` に `PATH` が通っていない場合、`install.sh` は `~/.bashrc` に次の設定を追加します。

```bash
export PATH="$HOME/.local/bin:$PATH"
```

設定を反映してから、任意の Git リポジトリで確認します。

```bash
source ~/.bashrc
git cleanup-branches --help
```

インストール先を指定したい場合は `--dir` を使います。

```bash
./scripts/install.sh --dir ~/bin
```

`~/.bashrc` を自動更新したくない場合は `--no-path-update` を指定します。

```bash
./scripts/install.sh --no-path-update
```

### 手動セットアップ

自動インストールを使わない場合は、`git-cleanup-branches` を `PATH` が通っている場所に配置します。

```bash
mkdir -p ~/.local/bin
cp ./bin/git-cleanup-branches ~/.local/bin/
chmod +x ~/.local/bin/git-cleanup-branches
```

## アンインストール

Git Bash で `uninstall.sh` を実行します。

```bash
./scripts/uninstall.sh
```

インストール先を指定していた場合は、同じディレクトリを指定します。

```bash
./scripts/uninstall.sh --dir ~/bin
```

## 使い方

まずは `--dry-run` で削除対象を確認します。

```bash
git cleanup-branches
git cleanup-branches --dry-run
git cleanup-branches --dry-run --verbose
```

内容を確認して問題なければ、`--run` で削除します。

```bash
git cleanup-branches --run
```

## オプション

| オプション | 内容 |
| --- | --- |
| `--dry-run` | 削除は行わず、削除予定ブランチ・未マージブランチ・保護ブランチなどを表示します。省略時はこのモードです。 |
| `--run` | 削除対象ブランチを実際に `git branch -d` で削除します。未マージブランチや保護ブランチは削除しません。 |
| `--verbose` | `.branch-clean-ignore` の読み込み状況や、各ブランチが削除対象・保護対象・未マージ対象になった理由を表示します。 |
| `--help` | 使い方とオプションの説明を表示します。 |

## 保護ルール

削除したくないブランチは、リポジトリルートの `.branch-clean-ignore` に記述します。

```text
main
docs
feature/base
feature/base/*
release/*
```

空行と `#` で始まるコメント行は無視されます。
`.branch-clean-ignore` が存在しない場合は、`main` がデフォルトで保護されます。

## ログ

`--dry-run` と `--run` のどちらでも、実行ログが次の場所に保存されます。

```text
.git/branch-cleanup/logs/
```

## テスト

Git Bash から次のコマンドでテストを実行できます。

```bash
./tests/test-git-cleanup-branches.sh
```
