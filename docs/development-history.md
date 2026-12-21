# Development history: investigation log and technical narrative

## 開発経過：調査ログと技術的な経緯

> This is the long-form, sanitized history of the project. It explains the branches of investigation, what each experiment established, and why the current blocker matters. It is not a setup guide or a transcript of commands.
>
> これはプロジェクトの経緯を詳しく記録した、個人情報を除いたレポートです。調査の分岐、各試験から分かったこと、現在の障害が重要な理由を説明します。セットアップ手順やコマンドの記録ではありません。

## 1. Project goal and boundaries / 目的と調査範囲

### 1.1 The target is the original browser / 対象は元のブラウザー

- The goal is to run the original EdgeHTML-era `MicrosoftEdge.exe` on a current Windows 11 system.

- 目的は、現行 Windows 11 上で EdgeHTML 世代の元の `MicrosoftEdge.exe` を動かすことです。

- The executable is a packaged Windows application from the Windows 10 RTM generation, not a standalone desktop browser.

- 対象の実行ファイルは Windows 10 RTM 世代のパッケージアプリであり、単体で動くデスクトップブラウザーではありません。

- The browser depends on the application identity, activation context, XAML, WinRT, COM, RPC, and platform services around it.

- ブラウザーはアプリ ID、アクティブ化コンテキスト、XAML、WinRT、COM、RPC、および周辺の OS サービスに依存します。

- Launching an executable and seeing a process briefly is only an early startup milestone.

- 実行ファイルを起動してプロセスが一瞬見えることは、起動初期の到達点にすぎません。

- A usable result requires the original browser to remain open and render content through its own EdgeHTML path.

- 実用上の成功には、元のブラウザーが終了せず、EdgeHTML 自身の経路でコンテンツを描画する必要があります。

### 1.2 Explicit non-goals / 明示した対象外

- Chromium-based Microsoft Edge is not the target.

- Chromium 版 Microsoft Edge は対象ではありません。

- Replacing the original browser with a WebView host does not satisfy the main goal.

- 元のブラウザーを WebView ホストで置き換えても、本題の達成とはみなしません。

- A virtual machine can be a useful comparison environment, but it does not answer whether the browser runs on the host Windows 11 system.

- 仮想マシンは比較環境としては役立ちますが、ホストの Windows 11 上で動くかという問いには答えません。

- Reimplementing the browser or replacing the EdgeHTML engine would be a different project.

- ブラウザーを再実装したり EdgeHTML エンジンを置き換えたりするのは別のプロジェクトです。

- Disabling security checks or changing the broker's authorization behavior is not treated as proof of compatibility.

- セキュリティ検査や Broker の認可動作を無効にしても、互換性が証明されたとは扱いません。

### 1.3 Evidence standard / 証拠の扱い

- The project distinguishes observed behavior from an explanation inferred from that behavior.

- 本プロジェクトでは、観測事実と、その事実から推測した説明を分けます。

- A crash module and offset locate a failure boundary but do not automatically identify the initiating defect.

- クラッシュしたモジュールとオフセットは失敗境界を示しますが、原因の起点まで自動的に特定するものではありません。

- A single process-start event does not prove that a dependency loaded or that a COM call completed.

- プロセス起動イベントだけでは、依存 DLL の読み込みや COM 呼び出しの完了は証明できません。

- A test is called successful only for the milestone it actually observed.

- 試験を成功と呼ぶのは、実際に確認できた到達点に限ります。

## 2. First launch and package identity / 初期起動とパッケージ ID

### 2.1 Why packaged activation mattered / パッケージ起動が必要な理由

- The first attempts showed that EdgeHTML expects a package activation context rather than an ordinary executable launch.

- 初期の試行から、EdgeHTML は通常の実行ファイル起動ではなく、パッケージのアクティブ化コンテキストを前提としていることが分かりました。

- AppX identity participates in application activation, package resource lookup, and broker registration.

- AppX ID はアプリ起動、パッケージリソース検索、Broker 登録に関わります。

- Launching `MicrosoftEdge.exe` directly can therefore select a different path or fail before the browser initializes.

- そのため `MicrosoftEdge.exe` の直接起動では別の経路が選ばれたり、ブラウザー初期化前に失敗したりします。

- The investigation moved to packaged activation so the tests would exercise the intended platform path.

- 以後は想定されたプラットフォーム経路を試すため、パッケージ経由の起動に切り替えました。

### 2.2 Manifest and resource failures / マニフェストとリソースの失敗

- Early package attempts failed before EdgeHTML code ran because required package assets or declarations were absent.

- 初期のパッケージ試験では、必要なアセットや宣言が不足し、EdgeHTML のコードが動く前に失敗しました。

- A missing or unsuitable splash asset prevented package registration in one branch.

- ある試験分岐では、スプラッシュ画像の不足または不適合によりパッケージ登録が拒否されました。

- Adding a valid fallback image moved registration past that specific validation error.

- 既定の代替画像を追加すると、その登録検査は通過しました。

- A package that registers is not necessarily launchable; registration and activation are separate milestones.

- 登録できたパッケージが必ず起動できるとは限りません。登録とアクティブ化は別の到達点です。

- Resource URI failures later showed that a valid manifest alone does not ensure that the expected resource map is available.

- 後のリソース URI の失敗から、マニフェストが正しくても期待するリソースマップが使えるとは限らないことが分かりました。

### 2.3 Side-by-side activation context / Side-by-Side アクティブ化コンテキスト

- A package activation attempt reported a missing `Microsoft.Windows.Common-Controls` side-by-side dependency.

- あるパッケージ起動では `Microsoft.Windows.Common-Controls` の Side-by-Side 依存関係が見つからないと報告されました。

- The diagnostic named the external application manifest as the source of the activation-context request.

- 診断では、外部のアプリケーションマニフェストがアクティブ化コンテキスト要求元として示されました。

- Removing that dependency from a test copy advanced activation beyond the original Side-by-Side rejection.

- 試験用コピーから該当依存宣言を除くと、最初の Side-by-Side 拒否を越えて起動が進みました。

- This was a useful isolation result, not evidence that the dependency is unnecessary for every UI path.

- これは切り分けとして有用な結果ですが、すべての UI 経路で依存関係が不要だと示したわけではありません。

- The resulting process still failed later during application startup.

- その後もアプリ起動中の別の地点でプロセスは失敗しました。

### 2.4 Application identity collisions / アプリ ID の衝突

- Tests initially reused the original Edge package family or application ID in some variants.

- 初期の試験の一部では、元の Edge のパッケージファミリーやアプリ ID を再利用しました。

- Reusing the original identity could route activation to the installed Chromium Edge registration.

- 元の ID を再利用すると、インストール済み Chromium Edge の登録へ起動が向かうことがありました。

- A visible Chromium Edge window was therefore not evidence that the EdgeHTML package had launched.

- したがって Chromium Edge のウィンドウが見えても、EdgeHTML パッケージが起動した証拠にはなりません。

- Distinct test identities helped separate activation experiments from the installed browser registration.

- 試験用の別 ID により、アクティブ化試験と既存ブラウザー登録を分離しやすくなりました。

- A different identity also changes package identity and may change behavior, so those tests are not equivalent controls for the original identity.

- 別 ID はパッケージ ID 自体を変えるため挙動も変わり得ます。元 ID と同一条件の対照試験ではありません。

## 3. Establishing the first reproducible crash / 最初の再現可能なクラッシュ

### 3.1 Activation HRESULT versus process failure / 起動 HRESULT とプロセス障害

- Some activation calls returned an error while a process was briefly created.

- 一部のアクティブ化呼び出しでは、プロセスが一時的に生成された後にエラーが返りました。

- The activation HRESULT described the launch request's final result, not necessarily the first internal failure.

- アクティブ化 HRESULT は起動要求の最終結果を示すもので、必ずしも内部で最初に起きた失敗を示しません。

- Windows Error Reporting and Application Error events provided a separate view of the process crash.

- Windows Error Reporting と Application Error イベントは、プロセスクラッシュを別の視点から示しました。

- Comparing the activation result with the application fault helped distinguish package-manager errors from runtime crashes.

- 起動結果とアプリ障害を比較することで、パッケージ管理エラーと実行時クラッシュを区別できました。

- The first stable crash family implicated `Windows.UI.Xaml.dll` with exception `0xC000027B`.

- 最初に安定して再現したクラッシュ群では、例外 `0xC000027B` とともに `Windows.UI.Xaml.dll` が示されました。

### 3.2 Reading the stowed exception / Stowed Exception の読み取り

- The outer exception code alone did not explain the failure.

- 外側の例外コードだけでは失敗の説明になりませんでした。

- Dump analysis recovered a stowed HRESULT of `0x8007000E` for a representative run.

- 代表的な実行のダンプ解析では Stowed HRESULT `0x8007000E` が得られました。

- At first, that value could have been mistaken for a straightforward memory shortage.

- 当初、この値は単純なメモリ不足と誤解される可能性がありました。

- Later instruction-level observation showed that the code constructed this HRESULT after receiving a successful result with a null URI output.

- 後の命令単位の観測で、URI 出力が NULL のまま成功 HRESULT が返った後、この値がコード内で組み立てられることが分かりました。

- The available evidence therefore does not support interpreting `0x8007000E` as proof of exhausted physical memory.

- したがって、利用可能な証拠は `0x8007000E` を物理メモリ枯渇の証明と解釈する根拠になりません。

### 3.3 Correctly interpreting `0xC0000409` / `0xC0000409` の正しい解釈

- Several earlier runs reported `0xC0000409` and raised concern about stack-buffer corruption.

- 初期の複数試験では `0xC0000409` が報告され、スタックバッファー破壊の懸念が生じました。

- The exception code is used for fail-fast termination and can represent multiple fail-fast reasons.

- この例外コードは fail-fast 終了に使われ、複数の理由を表し得ます。

- A fail-fast subcode and the surrounding stack are needed to interpret a particular event.

- 個々のイベントを解釈するには、fail-fast サブコードと周辺スタックが必要です。

- One Edge-side stack localized a deliberate fatal-app-exit path after broker attachment failed.

- Edge 側のあるスタックでは、Broker 接続失敗後の致命的アプリ終了経路が特定されました。

- The later BrowserBroker failure has a different server-side cleanup stack and should not be conflated with that earlier Edge-side fail-fast.

- 後に確認した BrowserBroker の失敗はサーバー側の後処理スタックであり、以前の Edge 側 fail-fast と混同すべきではありません。

## 4. XAML, resources, and URI initialization / XAML・リソース・URI 初期化

### 4.1 Repeated XAML crash / XAML クラッシュの再現

- Repeated package variants reached a XAML startup path and failed at a consistent `Windows.UI.Xaml.dll` offset.

- 複数のパッケージ変種が XAML 起動経路に達し、同じ `Windows.UI.Xaml.dll` オフセット付近で失敗しました。

- The failure occurred before the browser reached a visible, usable window.

- 失敗はブラウザーが利用可能なウィンドウを表示する前に発生しました。

- Adding the browser engine DLLs did not move this earliest failure boundary.

- ブラウザーエンジン DLL を追加しても、この最初の失敗境界は先へ進みませんでした。

- A test package that declared an RTM XAML component still loaded the current system XAML in the observed path.

- RTM XAML コンポーネントを宣言した試験パッケージでも、観測経路では現行システム XAML が読み込まれました。

- This showed that placing a DLL in a package is not proof that the loader selected it.

- これにより、DLL をパッケージに置いただけではローダーが選択した証明にならないことが分かりました。

### 4.2 Direct observation of `CreateUri` / `CreateUri` の直接観測

- A package-scoped debugger capture was used to observe the failing XAML startup call.

- 失敗する XAML 起動呼び出しを観測するため、パッケージ対象のデバッガー取得を行いました。

- XAML called the URI creation path with a resource URI and flags used by the application.

- XAML はアプリが使うフラグとリソース URI を指定して URI 作成経路を呼び出しました。

- The call returned a success-like status while the output URI pointer remained null.

- 呼び出しは成功相当の状態を返しましたが、出力 URI ポインターは NULL のままでした。

- XAML treated the null output as an invalid state and entered its fatal error path.

- XAML は NULL 出力を不正状態として扱い、致命的エラー経路に入りました。

- This explained the later `0x8007000E` without requiring a memory-pressure hypothesis.

- これにより、メモリ圧迫の仮説を持ち出さずに後段の `0x8007000E` を説明できました。

### 4.3 Mixed-generation URI dependencies / 世代混在した URI 依存 DLL

- The resource URI call loaded the current system `urlmon.dll` in the observed package run.

- 観測したパッケージ実行では、リソース URI 呼び出しで現行システムの `urlmon.dll` が読み込まれました。

- The package also contained an RTM `iertutil.dll` for the old browser.

- パッケージには旧ブラウザー用の RTM `iertutil.dll` も含まれていました。

- A loader first-chance failure occurred while resolving an ordinal required by the current URLMON.

- 現行 URLMON が要求する ordinal を解決する際に、ローダーの first-chance 失敗が発生しました。

- Static import/export comparison found seven current URLMON ordinals absent from the RTM utility DLL.

- 静的な import/export 比較では、現行 URLMON が要求する ordinal のうち7個が RTM utility DLL にないことが分かりました。

- The reverse comparison found that the RTM URLMON's required ordinal set was present in its RTM utility partner.

- 逆方向の比較では、RTM URLMON が必要とする ordinal は同世代 utility DLL にそろっていました。

- The observed ordinal value matched one of the missing exports, linking the loader failure to the generation mismatch.

- 観測した ordinal 値は欠落 export の一つと一致し、ローダー失敗を世代不一致に結び付けました。

### 4.4 Bundling URL and engine DLLs / URL・エンジン DLL の同梱

- RTM `urlmon.dll`, `iertutil.dll`, and `edgehtml.dll` were considered or staged in package-local experiments.

- パッケージ内の試験では RTM `urlmon.dll`、`iertutil.dll`、`edgehtml.dll` の同梱を検討または実施しました。

- The original `MicrosoftEdge.exe` and platform files remained distinct from these DLL experiments.

- 元の `MicrosoftEdge.exe` とプラットフォームファイルは、これら DLL の試験とは分けて扱いました。

- Merely placing RTM URLMON at the package root did not make the XAML URI call select it.

- RTM URLMON をパッケージルートに置いただけでは、XAML の URI 呼び出しで選択されませんでした。

- The loader path and actual module-load event mattered more than the package file list.

- パッケージ内のファイル一覧より、ローダー経路と実際の DLL 読み込みイベントが重要でした。

- Static comparison also showed that the RTM rendering engine expects utility ordinals not all provided by the current system utility DLL.

- 静的比較では、RTM 描画エンジンが要求する utility ordinal のすべてを現行システム utility DLL が提供していないことも分かりました。

- Because the browser stopped before engine initialization, that engine import mismatch was a later compatibility risk, not the immediate crash cause.

- ブラウザーはエンジン初期化前に停止したため、その import 不一致は将来の互換性リスクであり、直近のクラッシュ原因ではありませんでした。

### 4.5 Separating the old and current utility DLL / 旧版・現行 utility DLL の分離

- A diagnostic copy used a distinct filename for the RTM utility DLL while leaving the current system DLL available to URLMON.

- 診断用コピーでは RTM utility DLL のファイル名を分け、URLMON が現行システム DLL を使えるようにしました。

- This allowed the XAML `CreateUri` path to pass the earlier null-output failure.

- これにより XAML の `CreateUri` 経路は、先ほどの NULL 出力障害を越えました。

- The process then entered a later initialization path in the current utility DLL.

- その後、プロセスは現行 utility DLL の後段初期化経路に入りました。

- The later path classified the host as the legacy browser and returned failure before an interactive window appeared.

- 後段経路はホストを旧ブラウザーと分類し、対話ウィンドウ表示前に失敗を返しました。

- This demonstrated that correcting one mixed-generation dependency exposed another compatibility boundary.

- これにより、一つの世代混在を直すと別の互換性境界が表面化することが分かりました。

## 5. Testing RTM XAML / RTM XAML の試験

### 5.1 Motivation / 動機

- Because the current XAML runtime was implicated, the team tested whether package-local RTM XAML could move startup further.

- 現行 XAML ランタイムが関与していたため、パッケージ内 RTM XAML で起動が進むかを試しました。

- This was a compatibility experiment, not an attempt to replace the system-wide XAML runtime.

- これは互換性試験であり、システム全体の XAML ランタイム置換を目的としていません。

- The source RTM metadata and DLL generation were checked against the supplied matching operating-system image.

- RTM メタデータと DLL の世代は、提供された対応 OS イメージと照合しました。

- Matching file generation removed a stale-copy hypothesis but did not establish runtime compatibility.

- ファイル世代の一致により古いコピーという仮説は除けましたが、実行時互換性が証明されたわけではありません。

### 5.2 Package-local redirection / パッケージ内リダイレクト

- The documented package-local DLL redirection mechanism was investigated as a way to test private copies.

- 非公開 DLL コピーを試す方法として、文書化されたパッケージ内 DLL リダイレクトを調べました。

- The package layout was used to keep the experiment scoped to one test package.

- 試験パッケージ一つに範囲を限定できるよう、パッケージ内の配置を利用しました。

- A host setting was needed for the redirection mechanism to take effect on the tested system.

- 対象システムでリダイレクトを有効にするにはホスト設定が必要でした。

- After that setting was enabled and the system restarted, loader traces confirmed that package-local RTM XAML and utility DLLs were selected.

- 設定を有効にして再起動した後、ローダートレースでパッケージ内 RTM XAML と utility DLL が選ばれたことを確認しました。

- Package-local `urlmon.dll` still was not loaded at the earlier failing point.

- それでも、先の失敗地点ではパッケージ内 `urlmon.dll` は読み込まれませんでした。

### 5.3 WinRT activation failure / WinRT アクティブ化失敗

- With RTM XAML loaded, startup advanced beyond the prior current-XAML call site.

- RTM XAML を読み込ませると、以前の現行 XAML の呼び出し地点を越えて起動が進みました。

- The next captured failure was a WinRT activation-factory request for XAML metadata.

- 次に捕捉した失敗は XAML メタデータに対する WinRT activation factory 要求でした。

- The activation request returned `0x80070002` in the observed run.

- 観測した実行では、アクティブ化要求が `0x80070002` を返しました。

- The system's current XAML class registration did not prove that the RTM implementation could satisfy the request.

- 現行 XAML クラス登録が存在しても、RTM 実装が要求を満たせる証明にはなりませんでした。

- WinMD metadata, resource maps, package identity, and class activation were all plausible contributors.

- WinMD メタデータ、リソースマップ、パッケージ ID、クラスアクティブ化はいずれも候補要因でした。

- Adding the matching RTM WinMD was considered, but that branch did not establish a successful XAML activation path.

- 対応する RTM WinMD の追加も検討しましたが、その分岐で XAML アクティブ化成功は確認できませんでした。

### 5.4 Diagnostics port and CoreMessaging / 診断ポートと CoreMessaging

- RTM XAML startup also initialized a visual-diagnostics registration path.

- RTM XAML 起動では visual diagnostics 登録経路も初期化されました。

- A read-only debugger observation tied a failure to the diagnostics registrar connection path.

- 読み取り専用デバッガー観測で、失敗が診断レジストラ接続経路に関係することが分かりました。

- Skipping that call in a debugger did not yield a working browser.

- デバッガー上でその呼び出しを飛ばしても、動作するブラウザーにはなりませんでした。

- The run continued to a later RPC failure in the current runtime stack.

- 実行は現行ランタイムスタックの後段 RPC 失敗へ進みました。

- Keeping RTM AppCore while changing only CoreMessaging did not remove the later RPC failure.

- RTM AppCore を維持して CoreMessaging だけを変えても、後段 RPC 失敗は解消しませんでした。

- The result argued against a one-DLL fix for the XAML diagnostics branch.

- この結果は、XAML 診断分岐が DLL 一つの差し替えで直るという見方に反しました。

## 6. BrowserBroker and COM activation / BrowserBroker と COM 起動

### 6.1 Why BrowserBroker was investigated / Broker を調べた理由

- Edge's desktop-frame startup requests BrowserBroker through COM.

- Edge のデスクトップフレーム起動は COM 経由で BrowserBroker を要求します。

- When the broker activation failed, Edge followed a fatal startup path.

- Broker のアクティブ化が失敗すると、Edge は起動失敗経路に入りました。

- The browser's dependence on a broker meant that broker compatibility was part of the original-browser goal.

- ブラウザーが Broker に依存するため、Broker 互換性も元ブラウザーを動かす目標の一部でした。

- A separate broker process could not be treated as an optional detail without evidence.

- 証拠なしに別プロセスの Broker を任意の付属機能として扱うことはできませんでした。

### 6.2 COM registration and identity / COM 登録と ID

- The BrowserBroker class is identified by the public COM class identifier `{0002DF02-0000-0000-C000-000000000046}`.

- BrowserBroker クラスは公開 COM クラス識別子 `{0002DF02-0000-0000-C000-000000000046}` で識別されます。

- The class registration points to a local-server executable and an associated AppID.

- クラス登録はローカルサーバー実行ファイルと対応する AppID を参照します。

- Registry inspection of a matched RTM image gave a baseline for the historical registration shape.

- 対応する RTM イメージのレジストリ調査により、当時の登録構造を確認しました。

- A matching registration shape is not proof that current COM security will authorize the packaged client.

- 登録構造が一致しても、現行 COM セキュリティがパッケージクライアントを認可する証明にはなりません。

- Package identity affects the caller security context and can change the result.

- パッケージ ID は呼び出し元のセキュリティコンテキストに影響し、結果を変え得ます。

### 6.3 Authorization failures / 認可失敗

- Early COM tests encountered launch or activation access denials.

- 初期の COM 試験では起動またはアクティブ化のアクセス拒否がありました。

- Event traces showed that a test package identity lacked a required local activation permission in some configurations.

- イベントトレースでは、一部構成で試験パッケージ ID に必要なローカルアクティブ化権限がないことが示されました。

- Narrow permission experiments were used to learn whether activation could reach the broker.

- Broker 起動まで進めるかを調べるため、対象を絞った権限試験を実施しました。

- A later package manifest contained a stale package SID in its packaged COM permission declaration.

- 後のパッケージマニフェストでは、パッケージ COM 権限宣言に古いパッケージ SID が含まれていました。

- Updating the test declaration advanced the call beyond the earlier broker-attach denial.

- 試験宣言を更新すると、以前の Broker 接続拒否より先へ進みました。

- Passing one authorization boundary exposed a later XAML or broker-runtime boundary rather than proving the whole broker path correct.

- 認可境界を一つ越えても Broker 経路全体の正常性を証明したわけではなく、後段の XAML または Broker ランタイム境界が現れました。

### 6.4 What the permission experiments do not prove / 権限試験で証明されないこと

- A DCOM permission event can explain a denied activation but does not automatically explain a later RPC crash.

- DCOM 権限イベントは起動拒否を説明し得ますが、後段 RPC クラッシュまで自動的に説明するものではありません。

- A successful process start does not prove that the broker accepted and completed the requested COM method.

- プロセス起動成功は、Broker が要求された COM メソッドを受理・完了した証明ではありません。

- Changing a machine-wide default permission can affect unrelated COM servers.

- マシン全体の既定権限変更は、無関係な COM サーバーにも影響し得ます。

- The project documentation therefore records the narrow observation and avoids presenting global permission changes as a general fix.

- そのため公開文書では限定された観測だけを記録し、全体権限変更を一般的な修正として提示しません。

## 7. Direct COM/RPC tracing / COM・RPC の直接トレース

### 7.1 Establishing whether the request arrived / 要求到達の確認

- Process-only observations could not show whether the client had actually entered the broker interface.

- プロセスだけの観測では、クライアントが Broker インターフェイスに実際に入ったか分かりませんでした。

- COM/RPC tracing and debugger breakpoints were added to separate activation from method execution.

- アクティブ化とメソッド実行を分けるため、COM/RPC トレースとデバッガーブレークポイントを追加しました。

- Some debugger attempts failed before arming because the command string or target form was invalid.

- デバッガー試験の一部は、コマンド文字列またはターゲット形式が正しくなく、ブレークポイント設定前に失敗しました。

- Those failures were harness failures and did not count as evidence about BrowserBroker behavior.

- これらは試験ハーネスの失敗であり、BrowserBroker の動作証拠には数えませんでした。

- A later capture reached the intended packaged process and observed the COM/RPC path.

- 後の取得では対象パッケージプロセスに到達し、COM/RPC 経路を観測しました。

### 7.2 Interface and operation / インターフェイスと操作

- The observed factory interface was `IBrowserBrokerFactory`.

- 観測した factory インターフェイスは `IBrowserBrokerFactory` でした。

- Its IID was `{2DCC0BD5-890B-401C-9801-23B043FF491A}`.

- その IID は `{2DCC0BD5-890B-401C-9801-23B043FF491A}` でした。

- The relevant captured operation was operation number 3 in the interface's RPC sequence.

- 関連する取得対象は、そのインターフェイスの RPC 列における操作番号3でした。

- The server-side trace showed that the request reached BrowserBroker.

- サーバー側トレースは要求が BrowserBroker に届いたことを示しました。

- This ruled out the simple hypothesis that the client never contacted the broker.

- これにより、クライアントが Broker に接続していないだけという単純な仮説は除外されました。

- It did not yet establish that argument unmarshalling completed successfully.

- ただし、引数のマーシャリング解除が正常完了したことまでは示しませんでした。

### 7.3 The current RPC cleanup failure / 現行 RPC 後処理の失敗

- The broker failed in a server-side NDR cleanup path after the call arrived.

- 呼び出し到達後、Broker はサーバー側 NDR 後処理経路で失敗しました。

- The captured stack included `NdrStubCall2`, `NdrpFreeParams`, and `NdrOleFree` before heap-free processing.

- 取得したスタックにはヒープ解放処理前に `NdrStubCall2`、`NdrpFreeParams`、`NdrOleFree` が含まれていました。

- The process then terminated through fail-fast with code `0xC0000409` and subcode `0x23`.

- その後、プロセスはコード `0xC0000409`、サブコード `0x23` の fail-fast で終了しました。

- The argument observed at `NdrOleFree` was the small value `0x3`.

- `NdrOleFree` で観測した引数は小さい値 `0x3` でした。

- That value is suspicious as an address-like argument but is not enough on its own to prove pointer corruption.

- アドレスらしい引数としては不審ですが、この値だけでポインター破壊を証明することはできません。

- The interface format and ownership annotations must be decoded before assigning responsibility.

- 責任箇所を判断する前に、インターフェイス形式と所有権属性を解析する必要があります。

## 8. Runtime-generation experiments / ランタイム世代の試験

### 8.1 RTM OLE Automation / RTM OLE Automation

- One experiment loaded an RTM OLE Automation DLL on the client side.

- ある試験ではクライアント側で RTM OLE Automation DLL を読み込みました。

- The BrowserBroker server still failed in its NDR cleanup path.

- BrowserBroker サーバーは引き続き NDR 後処理経路で失敗しました。

- The result shows that this client-side substitution alone was insufficient.

- この結果は、クライアント側の単独差し替えでは不十分であることを示します。

- It does not rule out other ABI or allocator mismatches across the client/server boundary.

- クライアントとサーバー間の別の ABI またはアロケーター不一致まで否定するものではありません。

### 8.2 RTM RPC runtime / RTM RPC ランタイム

- A separate experiment staged an RTM RPC runtime for a package-local load test.

- 別の試験ではパッケージ内読み込み試験用に RTM RPC ランタイムを配置しました。

- Activation failed with `0x8027025B` before either target process was observed.

- 対象プロセスを観測する前に `0x8027025B` でアクティブ化が失敗しました。

- That run provides no evidence that the RTM RPC runtime loaded.

- その実行は RTM RPC ランタイムが読み込まれた証拠を提供しません。

- It also provides no evidence about how that runtime would marshal or free the broker call.

- そのランタイムが Broker 呼び出しをどうマーシャリングまたは解放するかについても証拠はありません。

- A controlled loader confirmation would be required before interpreting this branch as an RPC-runtime comparison.

- この分岐を RPC ランタイム比較として解釈するには、制御された読み込み確認が必要です。

### 8.3 Why a one-DLL compatibility layer is unlikely to be enough / DLL 一つの互換レイヤーでは足りない可能性

- The evidence spans package activation, XAML, resource loading, URI dependencies, COM authorization, NDR, and broker cleanup.

- 証拠はパッケージ起動、XAML、リソース読み込み、URI 依存、COM 認可、NDR、Broker 後処理にまたがります。

- Some failures are solved only to reveal the next generation boundary.

- ある失敗を越えると、次の世代間境界が表面化するケースがあります。

- A DLL can load successfully while its class activation or ABI contract remains incompatible.

- DLL が正常に読み込まれても、クラスアクティブ化や ABI 契約が非互換のままの場合があります。

- File-version matching is necessary for controlled comparisons but is not proof of an interoperable stack.

- ファイル世代の一致は制御された比較に必要ですが、相互運用可能なスタックの証明ではありません。

## 9. Comparison branches / 比較用の調査分岐

### 9.1 Standalone EdgeHTML through public APIs / 公開 API による独立 EdgeHTML

- A separate small host using the public WebViewControl API was built as a diagnostic comparison.

- 公開 WebViewControl API を使う小さな独立ホストを診断比較用に作成しました。

- The comparison initially encountered an access denial in one execution context.

- 比較試験は、ある実行コンテキストで最初アクセス拒否に遭いました。

- A normal interactive desktop run later acquired the public activation factory successfully.

- 後に通常の対話デスクトップで実行すると、公開 activation factory の取得に成功しました。

- The host rendered an included local HTML document and observed a DOM marker.

- ホストは同梱のローカル HTML を描画し、DOM マーカーを確認しました。

- A preview capture also confirmed the expected CSS color in the rendered output.

- プレビュー画像でも描画結果に期待した CSS 色が含まれることを確認しました。

- This proves a public EdgeHTML-backed WebView route can render in that environment.

- これは、その環境で公開 EdgeHTML ベース WebView 経路が描画できる証拠です。

- It does not prove that the original Edge browser application works.

- 元の Edge ブラウザーアプリが動く証拠ではありません。

### 9.2 Other Windows generations / 別の Windows 世代

- A later Windows 10-generation browser payload was tried as a comparison.

- 比較として後の Windows 10 世代のブラウザーペイロードを試しました。

- It failed at a different startup boundary and did not produce a usable browser window.

- 別の起動境界で失敗し、利用可能なブラウザーウィンドウにはなりませんでした。

- The available older dependency set was not sufficient to make this a controlled full-stack comparison.

- 利用可能な旧依存セットだけでは、制御されたフルスタック比較になりませんでした。

- The result is kept separate from the RTM baseline because the browser generation and package identity differed.

- ブラウザー世代とパッケージ ID が異なるため、この結果は RTM 基準試験と分けています。

- A later-generation failure does not establish the cause of the RTM failure.

- 後世代の失敗は RTM 失敗の原因を証明しません。

## 10. Tests that failed before answering the question / 問いに答える前に失敗した試験

### 10.1 Debugger harness failures / デバッガーハーネスの失敗

- Some debugger command lines were rejected before a debug target could be initialized.

- デバッグ対象を初期化する前に、一部のデバッガーコマンドラインが拒否されました。

- Some capture runs did not arm their breakpoints within the expected interval.

- 一部の取得実行では、想定時間内にブレークポイントを設定できませんでした。

- A protected broker process denied a debug-break request with access denied.

- 保護された Broker プロセスがアクセス拒否でデバッグブレーク要求を拒否しました。

- These results describe debugger access and harness behavior, not the browser's COM semantics.

- これらの結果が示すのはデバッガーアクセスとハーネス動作であり、ブラウザーの COM 意味論ではありません。

- The diagnostic was redesigned to record a failure reason and avoid treating a missing dump as a successful capture.

- 診断は失敗理由を記録し、ダンプがない状態を取得成功と扱わないよう改善しました。

### 10.2 Registration and signer failures / 登録・署名の失敗

- Test packages sometimes failed manifest validation before activation.

- 試験パッケージがアクティブ化前のマニフェスト検査で失敗することがありました。

- A package publisher and its signing certificate had to match for deployment validation.

- 配置検査ではパッケージ Publisher と署名証明書の一致が必要でした。

- A test certificate could enable a lab package to be evaluated, but it did not make the package a Microsoft-signed product.

- 試験証明書でラボ用パッケージを評価できても、Microsoft 署名製品になるわけではありません。

- AppX registration success did not guarantee COM activation or runtime compatibility.

- AppX 登録成功は COM アクティブ化や実行時互換性を保証しません。

- Failed deployment experiments were separated from process-level crash observations.

- 配置に失敗した試験は、プロセスレベルのクラッシュ観測と分けました。

### 10.3 Protected registry and ACL repair attempts / 保護レジストリ・ACL の修復試行

- Some AppID keys were protected by system ownership and access-control policy.

- 一部 AppID キーはシステム所有者とアクセス制御ポリシーで保護されていました。

- Administrative registry APIs did not always have the rights required to save a descriptor.

- 管理者レジストリ API でも、セキュリティ記述子を保存する権限が常にあるわけではありませんでした。

- Attempts to change owner or ACL encountered access failures and PowerShell/.NET API mismatches.

- 所有者や ACL の変更試行では、アクセス失敗と PowerShell/.NET API の不一致が発生しました。

- A restoration helper later verified the AppID owner as SYSTEM while leaving DACL and launch permission data unchanged.

- 後の復元補助処理では AppID 所有者が SYSTEM であることを確認し、DACL と起動権限データは変更しませんでした。

- This history is a reason to keep the published report descriptive rather than publish privileged repair scripts.

- この経緯を踏まえ、公開レポートは特権修復スクリプトではなく説明にとどめています。

## 11. Current interpretation / 現時点の解釈

### 11.1 There are multiple sequential blockers / 連続した複数の障害

- The launch path has crossed package activation and reached XAML and BrowserBroker initialization.

- 起動経路はパッケージ起動を越え、XAML と BrowserBroker 初期化に達しました。

- Earlier XAML URI failures were tied to a mixed-generation URLMON/utility dependency path.

- 初期の XAML URI 失敗は、URLMON と utility の世代混在経路に結び付きました。

- Using RTM components advanced that path but exposed WinRT class activation and later host-initialization problems.

- RTM コンポーネントを使うとその経路は進みましたが、WinRT クラス起動や後段ホスト初期化の問題が現れました。

- Correcting package COM permission metadata advanced the broker path but did not prove the broker method completed.

- パッケージ COM 権限メタデータを直すと Broker 経路は進みましたが、Broker メソッド完了は証明されませんでした。

- The latest direct trace places the active failure in server-side RPC parameter cleanup.

- 直近の直接トレースでは、現在の失敗はサーバー側 RPC パラメーター後処理にあります。

- These observations describe a chain of compatibility boundaries, not one isolated missing file.

- これらの観測は、一つのファイル不足ではなく連続した互換性境界を示します。

### 11.2 What is established / 確認済み

- The original EdgeHTML application can be activated far enough to exercise its startup path in a packaged test context.

- 元の EdgeHTML アプリはパッケージ試験コンテキストで起動経路を調べられる段階までアクティブ化できます。

- BrowserBroker receives at least the observed factory call.

- BrowserBroker は少なくとも観測した factory 呼び出しを受信します。

- The broker's failure occurs after request arrival, during NDR parameter cleanup.

- Broker の失敗は要求到達後、NDR パラメーター後処理中に発生します。

- RTM OLE Automation on the client alone did not fix that failure.

- クライアント側 RTM OLE Automation の単独利用では、その失敗は直りませんでした。

- The RTM RPC-runtime test did not establish that the runtime loaded.

- RTM RPC ランタイム試験では、ランタイムの読み込みを確認できませんでした。

- The original browser has not been demonstrated to render a page successfully.

- 元のブラウザーでページを正常描画したことは実証されていません。

### 11.3 What remains unknown / 未解明

- The exact NDR procedure format and parameter ownership attributes for the observed operation remain to be fully decoded.

- 観測操作の正確な NDR 手続き形式とパラメーター所有権属性は、まだ完全に解析されていません。

- It is not yet known which component first supplies the value later passed to `NdrOleFree`.

- 後に `NdrOleFree` へ渡された値を最初に供給したコンポーネントは未特定です。

- The evidence does not prove whether the issue is an old proxy/stub contract, allocator mismatch, invalid parameter, or another broker defect.

- 問題が旧 proxy/stub 契約、アロケーター不一致、不正パラメーター、または別の Broker 欠陥かは証明できていません。

- No controlled run has shown the RTM RPC runtime handling the same broker call.

- 同じ Broker 呼び出しを RTM RPC ランタイムが処理した制御試験はありません。

- It is not established that allowing the call to continue after a broker failure would produce safe browser behavior.

- Broker 失敗後に処理を続ければ安全に動作するとは確認されていません。

## 12. Why the current next step is specific / 次の調査対象を絞る理由

### 12.1 Decode the interface contract / インターフェイス契約の解析

- The observed stack is in the server stub's cleanup path, so the NDR metadata is directly relevant.

- 観測スタックはサーバースタブの後処理にあるため、NDR メタデータが直接関係します。

- The procedure description can identify which parameters are pointers, arrays, interfaces, or user-marshalled values.

- 手続き記述から、各パラメーターがポインター、配列、インターフェイス、ユーザーマーシャリング値のどれかを特定できます。

- Ownership and release flags can clarify why `NdrOleFree` is called for a given argument.

- 所有権と解放フラグにより、特定引数に `NdrOleFree` が呼ばれる理由を明らかにできます。

- Comparing the generated proxy/stub metadata with the RTM interface definition is more discriminating than changing unrelated DLLs.

- 生成された proxy/stub メタデータと RTM インターフェイス定義の比較は、無関係な DLL を差し替えるより判別力があります。

### 12.2 Capture values at both sides / 両側で値を取得

- The client-side marshalled values and server-side unmarshalled values should be compared.

- クライアント側でマーシャリングした値と、サーバー側で復元された値を比較する必要があります。

- Lengths, nullability, allocator provenance, and interface identity matter alongside raw pointer values.

- 生ポインター値に加えて、長さ、NULL 可否、アロケーター由来、インターフェイス ID が重要です。

- A debugger should observe these values without changing the call contract.

- デバッガーは呼び出し契約を変更せずに値を観測する必要があります。

- The capture should be considered incomplete if the broker process cannot be observed or the symbols do not match.

- Broker プロセスを観測できない場合やシンボルが一致しない場合、取得は未完了として扱います。

### 12.3 Keep experiments comparable / 比較可能な試験を保つ

- Use one package identity and one payload baseline when comparing a single runtime component.

- ランタイム要素一つを比較するときは、パッケージ ID とペイロード基準を一つに固定します。

- Record actual loaded module paths rather than assuming that an included DLL was selected.

- 同梱 DLL が選ばれたと仮定せず、実際に読み込まれたモジュールパスを記録します。

- Separate package-registration failures from process-start failures and process crashes.

- パッケージ登録失敗、プロセス起動失敗、プロセスクラッシュを分けます。

- Preserve the distinction between the original browser and standalone WebView comparison results.

- 元ブラウザーと独立 WebView 比較結果の区別を維持します。

## 13. Safety and publication choices / 安全性と公開方針

### 13.1 Host state / ホスト状態

- Experiments have used non-default development and compatibility settings on the host.

- 試験ではホスト上の既定値以外の開発・互換性設定を使いました。

- Some settings affect more than the test package, even when the observed experiment is package-scoped.

- 観測試験がパッケージ単位でも、一部設定は試験パッケージ以外に影響します。

- The history records this as context and does not recommend reproducing the host state.

- 経過報告ではその事実を背景として記録し、同じホスト状態の再現は勧めません。

- The project does not claim that its experimental host configuration is supported by Microsoft.

- 実験用ホスト構成が Microsoft のサポート対象だとは主張しません。

### 13.2 Excluded material / 除外した資料

- No Microsoft executable, DLL, manifest, resource package, or operating-system image is included.

- Microsoft の実行ファイル、DLL、マニフェスト、リソースパッケージ、OS イメージは含めていません。

- No package installer, certificate generator, registry editor, ACL editor, or privileged repair script is included.

- パッケージインストーラー、証明書生成器、レジストリ編集、ACL 編集、特権修復スクリプトは含めていません。

- No raw trace, dump, event export, or host-specific command transcript is included.

- 生トレース、ダンプ、イベント書き出し、ホスト固有のコマンド記録は含めていません。

- Stable technical identifiers are included only where they explain the COM/RPC interface being discussed.

- COM/RPC インターフェイスの説明に必要な場合に限り、安定した技術識別子を掲載しています。

### 13.3 History rewrite / 履歴の書き換え

- The original long diagnostic note contained host paths, package identifiers, security identifiers, run details, and raw diagnostic conclusions.

- 元の長い診断メモには、ホストパス、パッケージ識別子、セキュリティ識別子、実行詳細、生診断結果が含まれていました。

- Before publishing the expanded report, the repository history was replaced with a clean root commit.

- 詳細レポートを公開する前に、リポジトリ履歴を新しいルートコミットへ置き換えました。

- The current branch contains only documentation and the project license.

- 現在のブランチには文書とプロジェクトライセンスだけが含まれます。

- Previously cloned copies, forks, or hosting caches can retain unreachable old objects.

- 過去の clone、fork、ホスティング側キャッシュには到達不能になった旧オブジェクトが残る可能性があります。

## 14. Consolidated experiment matrix / 試験結果のまとめ

| Branch / 分岐 | What was tested / 試験内容 | What changed / 得られた変化 | What it establishes / 分かること | What it does not establish / 分からないこと |
|---|---|---|---|---|
| Package activation / パッケージ起動 | Original EdgeHTML package activation / 元 EdgeHTML のパッケージ起動 | Reached browser startup / ブラウザー起動へ到達 | App identity and activation can be exercised / アプリ ID と起動を試せる | Stable UI / 安定した UI |
| Splash and manifest / スプラッシュ・マニフェスト | Package validation fixes / パッケージ検査の修正 | Registration passed specific checks / 特定検査を通過 | Early deployment blockers can be isolated / 初期配置障害を分離できる | Runtime compatibility / 実行時互換性 |
| XAML crash / XAML クラッシュ | Repeated page-free activation / ページなし起動の再現 | Same XAML failure family / 同系列 XAML 障害 | Failure occurs during startup / 起動中の障害 | Exact cause from code alone / コードだけでの正確な原因 |
| URI dependency / URI 依存関係 | RTM and current URL components / RTM・現行 URL 要素 | Import mismatch identified / import 不一致を特定 | Mixed generation is one blocker / 世代混在が一障害 | Full browser compatibility / 全体互換性 |
| RTM XAML / RTM XAML | Package-local redirection / パッケージ内リダイレクト | RTM XAML loaded / RTM XAML 読み込み | Loader redirection worked / リダイレクト動作 | WinRT activation compatibility / WinRT 起動互換性 |
| XAML WinRT / XAML WinRT | Activation factory path / activation factory 経路 | Failure moved to class activation / クラス起動へ障害移動 | Earlier XAML boundary was passed / 前段境界を通過 | Root cause of factory failure / factory 失敗の根因 |
| COM authorization / COM 認可 | Package-scoped permission declarations / パッケージ単位権限宣言 | Broker path advanced / Broker 経路が進行 | Permission metadata matters / 権限メタデータの影響 | Broker method correctness / Broker メソッドの正常性 |
| Broker RPC / Broker RPC | Factory operation trace / factory 操作トレース | Request reached server / 要求がサーバー到達 | Client did contact broker / クライアントが Broker に接触 | Successful unmarshalling / マーシャリング解除成功 |
| RTM OLEAUT32 / RTM OLEAUT32 | Client runtime substitution / クライアント側ランタイム差し替え | Same server cleanup failure / 同じサーバー後処理失敗 | Swap alone is insufficient / 単独差し替えでは不足 | Other ABI causes / 他 ABI 原因 |
| RTM RPCRT4 / RTM RPCRT4 | Package-local runtime test / パッケージ内ランタイム試験 | Activation failed early / 起動前段で失敗 | Attempt is inconclusive / 試験は未確定 | RTM runtime behavior / RTM ランタイムの挙動 |
| Standalone WebView / 独立 WebView | Public API HTML rendering / 公開 API による HTML 描画 | DOM and image checks passed / DOM と画像検査成功 | EdgeHTML component can render / EdgeHTML 部品は描画可能 | Original browser works / 元ブラウザーの動作 |

## 15. Glossary / 用語集

- **AUMID:** Application User Model ID used by Windows to identify a packaged application entry point.

- **AUMID:** Windows がパッケージアプリの起動点を識別するために使う Application User Model ID です。

- **AppX/MSIX:** Windows package formats that provide identity, manifest declarations, and application registration.

- **AppX/MSIX:** アプリ ID、マニフェスト宣言、アプリ登録を提供する Windows パッケージ形式です。

- **COM:** Component Object Model, used here for activation and calls between Edge and BrowserBroker.

- **COM:** Edge と BrowserBroker 間のアクティブ化や呼び出しに使われる Component Object Model です。

- **NDR:** Network Data Representation, the RPC format used to marshal interface parameters.

- **NDR:** RPC がインターフェイス引数をマーシャリングする形式 Network Data Representation です。

- **Proxy/stub:** The client and server components that encode, transmit, decode, and release COM interface parameters.

- **Proxy/stub:** COM インターフェイス引数を符号化、転送、復元、解放するクライアント・サーバー側構成要素です。

- **Fail-fast:** A deliberate process-termination mechanism used when code considers continuing unsafe or invalid.

- **Fail-fast:** 続行が危険または不正と判断された際に使われる、意図的なプロセス終了機構です。

- **DotLocal:** A package-aware DLL redirection mechanism used here to test private DLL copies.

- **DotLocal:** 非公開 DLL コピーの試験に使った、パッケージ対応の DLL リダイレクト機構です。

- **Stowed exception:** A Windows mechanism that preserves an earlier error for later reporting by an application framework.

- **Stowed exception:** アプリケーションフレームワークが後から報告できるよう、先行エラーを保持する Windows 機構です。

## 16. Open questions and next research / 未解決事項と次の調査

### 16.1 RPC contract / RPC 契約

- Which exact procedure descriptor describes the observed factory operation?

- 観測した factory 操作を記述する正確な手続き記述子はどれか。

- Which parameter is passed to `NdrOleFree`, and what ownership annotation applies to it?

- `NdrOleFree` に渡されるパラメーターはどれで、どの所有権属性が付いているか。

- Does the client marshal the value differently from what the current server stub expects?

- クライアントのマーシャリング値は現行サーバースタブの期待と異なるのか。

- Does the value originate in the client, the proxy, the server stub, or an allocator conversion?

- 値はクライアント、proxy、サーバースタブ、アロケーター変換のどこから来るのか。

### 16.2 Runtime comparison / ランタイム比較

- Can a controlled test prove that the RTM RPC runtime loads in the intended process?

- 意図したプロセスで RTM RPC ランタイムが読み込まれることを制御試験で証明できるか。

- Can the same package identity and same broker call be compared across runtime generations?

- 同じパッケージ ID と Broker 呼び出しでランタイム世代を比較できるか。

- Can the comparison be made without global broker registration or authorization changes?

- 全体 Broker 登録や認可変更なしで比較できるか。

### 16.3 Browser milestones / ブラウザーの到達点

- Can EdgeHTML complete no-page startup without a fail-fast?

- EdgeHTML はページなし起動を fail-fast せず完了できるか。

- Can the original browser create its window and remain alive after broker initialization?

- 元ブラウザーは Broker 初期化後にウィンドウを作り、終了せずに残れるか。

- Can it render a controlled local document through the original browser entry point?

- 元ブラウザーの起動点から制御されたローカル文書を描画できるか。

- Which later services are required after the BrowserBroker factory call?

- BrowserBroker factory 呼び出しの後にどのサービスが必要か。

## 17. Final status / 最終状況

- The project has mapped a sequence of startup barriers instead of a single missing-file problem.

- プロジェクトは、単一ファイル不足ではなく起動障害が連続する構造を明らかにしました。

- The URI/XAML investigation identified a mixed-generation dependency issue and a later host-initialization boundary.

- URI/XAML 調査では世代混在依存と後段ホスト初期化境界を特定しました。

- Package-local RTM XAML loading was demonstrated, but WinRT class activation remained incompatible.

- パッケージ内 RTM XAML の読み込みは確認しましたが、WinRT クラス起動の非互換性が残りました。

- BrowserBroker authorization barriers were separated from the later server-side RPC failure.

- BrowserBroker の認可障害と後段サーバー側 RPC 失敗を分離しました。

- The latest direct evidence is a fail-fast during NDR parameter cleanup after the broker receives the factory request.

- 直近の直接証拠は、Broker が factory 要求を受信した後の NDR パラメーター後処理中に起きる fail-fast です。

- No supported, stable compatibility configuration has yet been demonstrated for the original browser on the target Windows generation.

- 対象 Windows 世代で元ブラウザーを動かす、サポート済みで安定した互換構成はまだ実証されていません。

- The long-term question remains open, but the next useful step is now a precise RPC contract and value comparison.

- 最終的な可否は未確定ですが、次に有効な調査は RPC 契約と実値の精密な比較です。
