# Diagnostic handoff / 調査メモ

This file is a concise pointer to the sanitized public notes. The detailed working log remains outside this repository because it contains host-specific paths, identifiers, raw events, and experiment artifacts.

このファイルは、個人情報を除いた公開メモへの短い案内です。詳細な作業ログには端末固有のパス、識別子、生イベント、試験生成物が含まれるため、このリポジトリには置いていません。

## Current state / 現状

- Packaged activation reaches the legacy Edge startup and BrowserBroker COM/RPC path.
- The observed broker failure occurs during NDR parameter cleanup and ends in fail-fast.
- Loading RTM OLEAUT32 in the client did not fix the broker failure.
- The RTM RPCRT4 attempt did not reach a point where runtime loading or RPC behavior could be verified.
- No stable interactive browser window or successful page load has been demonstrated.

- パッケージ起動は旧 Edge の起動処理と BrowserBroker COM/RPC 経路まで到達します。
- 観測された Broker の失敗は NDR パラメーター後処理中に発生し、fail-fast で終了します。
- クライアントで RTM OLEAUT32 を読み込ませても Broker の失敗は解消しませんでした。
- RTM RPCRT4 試験では、ランタイムの読み込みや RPC 動作を検証できる地点に到達していません。
- 安定した対話ウィンドウやページ読み込みは実証されていません。

See [the research report](docs/research-report.md) and [technical overview](docs/technical-overview.md) for the sanitized evidence and next investigation steps.

個人情報を除いた証拠と次の調査項目は、[調査レポート](docs/research-report.md) と[技術解説](docs/technical-overview.md)を参照してください。
