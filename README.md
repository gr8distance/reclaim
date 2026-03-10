# Reclaim

macOS用の解除不能ウェブサイトブロッカー。設定した時間が経過するまでブロックを取り消すことはできません。

## 仕組み

- `/etc/hosts` にドメインを書き込んでブロック
- root権限のデーモンが60秒ごとに改ざんを検知・復元
- タイマーは最大240時間（10日間）
- ブロック中にドメインの追加が可能（削除は不可）

## アーキテクチャ

```
Reclaim.app (SwiftUI) ──Unix Socket──▸ ReclaimDaemon (root, launchd)
                                         ├── /etc/hosts 管理
                                         ├── state.json 永続化
                                         └── 60秒ごと復元ループ
```

- **ReclaimShared**: 共有ライブラリ（プロトコル、モデル、ソケット通信）
- **ReclaimDaemon**: root権限デーモン（hosts管理、状態管理、タイマー）
- **Reclaim**: SwiftUIアプリ（セットアップ、カウントダウン、ドメイン追加）

## 要件

- macOS 14.0+
- Swift 6.0+

## インストール

```bash
# ビルド＆インストール（sudo必須）
sudo ./Scripts/install.sh
```

デーモンが `/Library/LaunchDaemons/` にインストールされ、アプリが `/Applications/Reclaim.app` に配置されます。

## 使い方

```bash
open /Applications/Reclaim.app
```

1. ブロックするドメインを追加（プリセットまたは手動入力）
2. ブロック時間を設定
3. 「ブロック開始」を押す（**取消不可**）

## アンインストール

```bash
sudo ./Scripts/uninstall.sh
```

ブロック中でも `/etc/hosts` を復元してアンインストールします。

## アイコン再生成

```bash
pip install Pillow
python3 Scripts/generate_icon.py
```

## ライセンス

MIT
