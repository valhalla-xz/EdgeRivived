# EdgeRevived

**調査プロジェクト**

本プロジェクトは、Windows 10 RTM 世代の Microsoft EdgeHTML ブラウザーを、現行の Windows 11 上で動作させられるか調査します。対象は元の `MicrosoftEdge.exe` と BrowserBroker などのプラットフォーム連携です。Chromium 版 Microsoft Edge、WebView による代替、ブラウザーの再実装は対象外です。

## 現状

旧版実行ファイルはパッケージ化した試験環境でアクティブ化でき、BrowserBroker の COM/RPC 経路まで調査が進んでいます。現時点の証拠では、Broker 側で現行 RPC ランタイムがパラメーターをマーシャリング解除・解放する際に失敗しています。クライアント側の OLE Automation DLL を差し替えても解消しませんでした。元のブラウザーウィンドウが描画される様子は撮影できましたが、ページ遷移時にはクラッシュし、安定したセッションやページ読み込みは確認できていません。

## ウィンドウ描画のスクリーンショット

以下では、元の EdgeHTML ブラウザーウィンドウが表示され、基本的な UI が描画されています。一方、ページ遷移時にはクラッシュするため、安定したブラウザーセッションや外部ページの読み込み成功は示していません。

![EdgeHTML RTM ブラウザーのスタート画面](docs/images/edgehtml-start-page.jpeg)

*Windows 11 上で元のブラウザーウィンドウとスタート画面が表示されています。*

![EdgeHTML RTM ブラウザーの読み取りビュー設定とアプリ情報](docs/images/edgehtml-reading-settings.jpeg)

*読み取りビューの設定と EdgeHTML RTM Broker Test のアプリ情報が表示されています。*

## ドキュメント

- [調査レポート](docs/research-report_JA.md) — 個人情報を除いた結果と限界
- [開発経過](docs/development-history_JA.md) — 詳細な時系列、試験、解釈
- [技術解説](docs/technical-overview_JA.md) — 構成要素、起動経路、RPC
- [調査メモ](next-diagnostic_JA.md) — 現状の短い引き継ぎ

English versions:

- [Research report](docs/research-report.md)
- [Development history](docs/development-history.md)
- [Technical overview](docs/technical-overview.md)
- [Diagnostic handoff](next-diagnostic.md)

## 範囲と安全性

このリポジトリにはプロジェクト文書と、`installer/` 配下の実験的なインストーラーを含めます。インストーラーはまだ最後まで動作していません。同じ補正は Windows 11 ビルド26300の日本語版 ISO を使った1台の試験 PC で、起動中のブラウザーに適用した際には動作しましたが、インストーラー自体で確認できているのはオフライン検査までです。ほかの Windows ビルドや ISO 言語は未確認です。Microsoft のバイナリ、OS から抽出したファイル、パッケージイメージ、署名関連ファイル、生のトレースやダンプは含めません。本作業をサポート対象の構成とみなしたり、本番機へ導入したりしないでください。

## ライセンス

[LICENSE](LICENSE) を参照してください。このライセンスはプロジェクト独自の文書に適用され、Microsoft ソフトウェアや第三者の資料に対する権利を与えるものではありません。
