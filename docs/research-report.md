# Research report: EdgeHTML on current Windows

# 調査レポート：現行 Windows 上の EdgeHTML

## Summary / 要約

The original Windows 10 RTM EdgeHTML application has been made to start far enough to exercise its packaged application and BrowserBroker integration on a current Windows 11 build. The latest useful boundary is a BrowserBroker COM/RPC call: the request reaches the server, but the broker fails during NDR parameter cleanup. No successful interactive browser session has been established.

Windows 10 RTM 世代の EdgeHTML アプリを、現行 Windows 11 上でパッケージアプリおよび BrowserBroker 連携の調査ができる段階まで起動しました。直近で確認できた境界は BrowserBroker への COM/RPC 呼び出しです。要求はサーバーに届きますが、NDR パラメーターの後処理中に Broker が失敗します。対話可能なブラウザーセッションの動作は確認できていません。

## Observations / 観測結果

1. **The launch path is real.** Packaged activation starts the legacy Edge process and reaches the BrowserBroker integration. This distinguishes the current blocker from a simple missing executable or an activation request that never launches the app.
2. **The broker receives a COM/RPC request.** Tracing identified the BrowserBroker factory interface (`IBrowserBrokerFactory`, IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}`) and operation 3 in the observed path.
3. **The broker fails during RPC cleanup.** The captured failure path goes through `NdrStubCall2`, `NdrpFreeParams`, `NdrOleFree`, and heap freeing, followed by fail-fast `0xC0000409` (subcode `0x23`). The observed `NdrOleFree` argument was `0x3`. This is evidence of a marshalling/ownership incompatibility or invalid data reaching cleanup; it does not by itself identify which side supplied the invalid value or prove memory corruption.
4. **One client-side DLL substitution was insufficient.** Loading the RTM OLEAUT32 in the client did not eliminate the broker-side failure.
5. **The RTM RPC-runtime test is inconclusive.** Staging the RTM RPCRT4 was followed by activation failure `0x8027025B` before either target process was observed. There is no evidence from that run that the RTM RPC runtime loaded or handled the call.

1. **起動経路は実際に進んでいます。** パッケージ経由のアクティブ化で旧 Edge プロセスが起動し、BrowserBroker 連携まで到達します。単なる実行ファイル不足や、アプリを起動できていない状態とは区別できます。
2. **Broker は COM/RPC 要求を受信します。** トレースでは BrowserBroker factory インターフェイス（`IBrowserBrokerFactory`、IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}`）と、観測された経路の opnum 3 を特定しました。
3. **RPC の後処理中に Broker が失敗します。** 取得した失敗経路は `NdrStubCall2`、`NdrpFreeParams`、`NdrOleFree`、ヒープ解放を通り、fail-fast `0xC0000409`（サブコード `0x23`）に至ります。観測時の `NdrOleFree` 引数は `0x3` でした。マーシャリングまたは所有権の非互換性、あるいは後処理に不正な値が渡った可能性を示しますが、どちら側が値を渡したかや、メモリ破壊の有無までは確定しません。
4. **クライアント側 DLL の単独差し替えでは不十分でした。** クライアントで RTM OLEAUT32 を読み込ませても、Broker 側の失敗は解消しませんでした。
5. **RTM RPC ランタイム試験は未確定です。** RTM RPCRT4 を配置した試験では、対象プロセスを確認する前に `0x8027025B` でアクティブ化に失敗しました。その実行で RTM RPC ランタイムが読み込まれた、または呼び出しを処理した証拠はありません。

## What this does and does not establish / 分かったこと・未確定のこと

The evidence narrows the next investigation to the COM proxy/stub contract, NDR format and ownership rules, and the exact parameter values at the broker boundary. It does not yet prove that a particular Windows 11 RPC defect is responsible. It also does not establish that bypassing BrowserBroker would be safe or sufficient; EdgeHTML uses broker-mediated platform services as part of its normal startup.

この証拠により、次の調査対象は COM proxy/stub の契約、NDR の形式と所有権ルール、Broker 境界での実際のパラメーター値に絞られます。特定の Windows 11 RPC の欠陥が原因だとはまだ証明できていません。BrowserBroker を迂回すれば安全または十分だとも確認できていません。EdgeHTML は通常の起動処理で Broker 経由のプラットフォーム機能を利用します。

The test runs were page-free. The report deliberately omits machine and user paths, account and package SIDs, process identifiers, certificate details, exact run times, raw traces, dumps, and command lines. No Microsoft executable, DLL, manifest, resource package, or other Microsoft-authored asset is distributed here.

試験はページを開かずに実施しました。このレポートでは、端末やユーザーのパス、アカウントおよびパッケージ SID、プロセス ID、証明書の詳細、正確な実行時刻、生トレース、ダンプ、コマンドラインを省いています。Microsoft の実行ファイル、DLL、マニフェスト、リソースパッケージなどの著作物は配布していません。
