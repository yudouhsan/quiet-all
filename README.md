# QuietAll

Dock からワンクリックで起動中のアプリを一斉終了し、開いている Finder ウィンドウもすっきり片付けられる macOS ユーティリティです。作業の区切りやシャットダウン前の整理に最適です。

> One-click macOS workspace cleaner that quits running apps and tidies Finder windows.

## 主な機能

- **ワンクリックでデスクトップ整理**: 起動するとバックグラウンドで起動中の通常アプリを終了し、Finder のウィンドウ・タブをすべて閉じます（メニューバー常駐アプリは終了しません）。
- **完了通知 HUD**: 整理したアプリ数と Finder の状態を小さな通知 HUD で表示して自動終了します。
- **除外アプリ & 設定画面**: 終了したくないアプリを除外リストに登録したり、Finder を再起動してメモリを解放するモードへ切り替えたりできます。

## 使い方

- **そのまま起動**: 即座に全アプリ終了と Finder 整理を実行して終了します。
- **設定を開く**: `⌥ Option` キーを押しながらアプリを起動するか、`--settings` オプション付きで起動すると設定画面が開きます。

## 必要な権限

Finder のウィンドウを閉じる操作に **オートメーション（Finder の制御）** の許可が求められる場合があります。

## ビルド・起動方法

macOS 14 以降と Swift 6 以降の環境（Xcode または Command Line Tools）でビルドできます。

```sh
./build.sh
open build/QuietAll.app
```

## ライセンス

[MIT License](LICENSE)
