# Edge Revived / EdgeHTML復活計画

**Research project / 調査プロジェクト**

This project investigates whether the original Microsoft EdgeHTML browser from the Windows 10 RTM era can run on a current Windows 11 system. The target is the original `MicrosoftEdge.exe` and its platform integration, including BrowserBroker. It is not Chromium-based Microsoft Edge, a WebView replacement, or a browser rewrite.

本プロジェクトは、Windows 10 RTM 世代の Microsoft EdgeHTML ブラウザーを、現行の Windows 11 上で動作させられるか調査します。対象は元の `MicrosoftEdge.exe` と BrowserBroker などのプラットフォーム連携です。Chromium 版 Microsoft Edge、WebView による代替、ブラウザーの再実装は対象外です。

## Status / 現状

The legacy executable can be activated in a packaged test environment, and investigation has reached its BrowserBroker COM/RPC path. Current evidence points to a failure while the modern RPC runtime unmarshals/frees parameters in the broker process. Replacing the client-side OLE Automation DLL did not remove the failure. This is a research result, not a working port: a stable browser window and successful page navigation have not been demonstrated.

旧版実行ファイルはパッケージ化した試験環境でアクティブ化でき、BrowserBroker の COM/RPC 経路まで調査が進んでいます。現時点の証拠では、Broker 側で現行 RPC ランタイムがパラメーターをマーシャリング解除・解放する際に失敗しています。クライアント側の OLE Automation DLL を差し替えても解消しませんでした。これは調査結果であり、移植の完成を意味しません。安定したブラウザーウィンドウ表示やページ遷移は確認できていません。

## Documents / 文書

- [Research report / 調査レポート](docs/research-report.md) — sanitized findings and limits / 個人情報を除いた結果と限界
- [Development history / 開発経過](docs/development-history.md) — long-form timeline, experiments, and interpretation / 詳細な時系列、試験、解釈
- [Technical overview / 技術解説](docs/technical-overview.md) — components, activation, and RPC path / 構成要素、起動経路、RPC
- [Diagnostic handoff / 調査メモ](next-diagnostic.md) — short current-state pointer / 現状の短い引き継ぎ

## Scope and safety / 範囲と安全性

This repository contains documentation only. It intentionally excludes Microsoft binaries, extracted operating-system files, package images, signing material, installation scripts, registry/ACL modification scripts, and raw traces or dumps. Testing has involved non-default developer and compatibility settings on a Windows host; the documents do not provide a ready-to-run setup procedure. Do not treat this work as a supported configuration or deploy it on a production machine.

このリポジトリには文書だけを含めます。Microsoft のバイナリ、OS から抽出したファイル、パッケージイメージ、署名関連ファイル、インストールスクリプト、レジストリや ACL の変更スクリプト、生のトレースやダンプは含めません。試験では Windows ホスト上で既定値以外の開発・互換性設定を使用しています。文書はそのまま実行できるセットアップ手順を提供しません。本作業をサポート対象の構成とみなしたり、本番機へ導入したりしないでください。

## License / ライセンス

See [LICENSE](LICENSE). The license applies to original project documentation and does not grant rights to Microsoft software or other third-party material.

[LICENSE](LICENSE) を参照してください。このライセンスはプロジェクト独自の文書に適用され、Microsoft ソフトウェアや第三者の資料に対する権利を与えるものではありません。
