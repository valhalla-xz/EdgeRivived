# Technical overview

# 技術解説

## System path under investigation / 調査対象の構成

```mermaid
flowchart LR
    A[Packaged activation / パッケージ起動] --> B[EdgeHTML-era MicrosoftEdge.exe]
    B --> C[Legacy eModel / XAML startup]
    C --> D[COM activation]
    D --> E[BrowserBroker server]
    E --> F[RPC proxy/stub and NDR]
    F --> G[Windows RPC runtime]
```

The diagram is a simplified view of the observed startup path. It does not claim that all browser services or all COM interfaces have been mapped.

図は観測された起動経路を簡略化したものです。ブラウザーの全サービスや COM インターフェイスを特定したという意味ではありません。

## Components / 構成要素

- **Packaged activation (PLM/AppX):** supplies the application identity and launch context expected by this generation of Edge. A direct executable launch is not equivalent to packaged activation.
- **Legacy Edge and XAML:** the original browser executable enters its desktop-frame startup path and initializes UI/platform components. A process appearing briefly only proves that startup began.
- **BrowserBroker COM server:** a separate broker process is requested through COM. The observed factory call uses `IBrowserBrokerFactory`, IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}`.
- **RPC proxy/stub and NDR:** COM marshals the request between client and broker. The proxy/stub's interface description determines how arguments are encoded, decoded, and released.
- **RPC/OLE memory ownership:** unmarshalled values must be freed according to the contract and allocator expected by the proxy/stub and runtime. A value that is valid in one generation or allocator context may be invalid in another, but the current evidence does not prove that this is the specific defect.

- **パッケージ起動（PLM/AppX）：** この世代の Edge が要求するアプリ ID と起動コンテキストを用意します。実行ファイルを直接起動することは、パッケージ起動と同じではありません。
- **旧 Edge と XAML：** 元のブラウザー実行ファイルはデスクトップフレームの起動処理に入り、UI とプラットフォーム要素を初期化します。プロセスが一瞬現れることだけでは、起動完了を意味しません。
- **BrowserBroker COM サーバー：** COM 経由で別プロセスの Broker が要求されます。観測された factory 呼び出しは `IBrowserBrokerFactory`、IID `{2DCC0BD5-890B-401C-9801-23B043FF491A}` を使います。
- **RPC proxy/stub と NDR：** COM はクライアントと Broker の間で要求をマーシャリングします。インターフェイス記述により、引数の符号化、復元、解放方法が決まります。
- **RPC/OLE のメモリ所有権：** マーシャリング解除された値は、proxy/stub とランタイムが想定する契約およびアロケーターに従って解放する必要があります。ある世代やアロケーターでは有効な値が別の環境で不正になる可能性はありますが、現時点の証拠はそれが今回の具体的原因だとは証明していません。

## Failure boundary / 失敗境界

The useful observation is that the broker receives the call and then fails in the server-side NDR cleanup path (`NdrStubCall2` → `NdrpFreeParams` → `NdrOleFree` → heap free). The process terminates through a fail-fast path. This makes the proxy/stub ABI, allocator contract, and actual unmarshalled argument values the best next areas to compare between the RTM and current stacks.

重要な観測点は、Broker が呼び出しを受信した後、サーバー側 NDR 後処理（`NdrStubCall2` → `NdrpFreeParams` → `NdrOleFree` → ヒープ解放）で失敗することです。プロセスは fail-fast 経路で終了します。次に比較すべき対象は、RTM と現行環境の proxy/stub ABI、アロケーター契約、マーシャリング解除後の実引数です。

An `NdrOleFree` argument of `0x3` is suspicious in this context, but an argument value alone is not enough to conclude that a pointer was corrupted: the interface format, call frame, and ownership annotations must be interpreted together. Likewise, `0xC0000409` denotes fail-fast termination and is not, by itself, proof of a stack-buffer overwrite.

この状況で `NdrOleFree` の引数 `0x3` は不審ですが、引数値だけでポインター破壊と断定はできません。インターフェイス形式、呼び出しフレーム、所有権の指定を合わせて解釈する必要があります。同様に `0xC0000409` は fail-fast 終了を示すものであり、それだけでスタックバッファーの上書きを証明するものではありません。

## Tests and interpretation / 試験と解釈

| Experiment / 試験 | Observation / 観測 | Interpretation / 解釈 |
|---|---|---|
| Load RTM OLEAUT32 in the client / クライアントで RTM OLEAUT32 を読み込む | Broker still failed in NDR cleanup / Broker は NDR 後処理で引き続き失敗 | A client-side OLE Automation swap alone is insufficient / クライアント側 OLE Automation の単独差し替えでは不十分 |
| Stage RTM RPCRT4 / RTM RPCRT4 を配置 | Activation failed before target processes were observed / 対象プロセス確認前にアクティブ化失敗 | Runtime loading and RPC behavior remain unverified / ランタイムの読み込みと RPC 動作は未検証 |

## Next evidence needed / 次に必要な証拠

1. Decode the exact interface procedure format and parameter attributes for the observed factory operation.
2. Capture the marshalled and unmarshalled argument values, their lengths, and ownership/free annotations on both sides.
3. Compare the relevant RTM proxy/stub and runtime behavior against the current stack in a controlled, reversible test.
4. Confirm a successful no-page startup milestone before testing navigation or broader functionality.

1. 観測した factory 操作のインターフェイス手続き形式とパラメーター属性を解析する。
2. 両側でマーシャリング前後の引数値、長さ、所有権および解放指定を記録する。
3. 関係する RTM proxy/stub と現行スタックの動作を、制御可能で元に戻せる試験で比較する。
4. ナビゲーションや広い機能を試す前に、ページなし起動の成功地点を確認する。

## Limits / 制約

This is an experimental compatibility investigation, not a supported port. It has not demonstrated a stable browser window, a successful page load, or safe coexistence with all Windows 11 components. The repository intentionally contains no install, signing, registry, ACL, or system-configuration scripts.

これは実験的な互換性調査であり、サポート対象の移植ではありません。安定したブラウザーウィンドウ、ページ読み込み、Windows 11 の全コンポーネントとの安全な共存は実証していません。リポジトリにはインストール、署名、レジストリ、ACL、システム設定のスクリプトを含めません。
