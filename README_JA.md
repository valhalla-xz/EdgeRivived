# EdgeRevived

[English](README.md)

**2015年の元の Microsoft Edge を、EdgeHTML エンジンのまま Windows 11 で動かします。**

Windows 10 バージョン1507の `MicrosoftEdge.exe` そのものです。Chromium 版 Edge、WebView、仮想マシン、作り直しではありません。このリポジトリに Microsoft のファイルは含まれません。自分で用意した Windows 10 の ISO から、インストーラーがその PC でパッケージを組み立てます。

> **v0.5.0-alpha（.107）はページの隔離が弱くなります。** ページとブラウザー本体が同じ AppContainer で動きます。ページの処理が乗っ取られると、子コンテナで制限されていた本体側のリソースにアクセスされるおそれがあります。2015年版のエンジンはセキュリティ更新が終了しています。信頼できるローカルページでの試験に限定し、ログインや個人情報の入力、外部サイトの閲覧は避けてください。

配布版は .107 です。ページでの英字・日本語入力と F12 コンソール入力を試験機で確認しました。子コンテナを使う .108 は比較試験用で、手入力が不安定です。

## 現状

| | |
| --- | --- |
| 動くもの | 起動、終了、再起動、ローカルと外部のページ、スクロール、リンク、タブ、開発者ツール（一部） |
| 分かっている問題 | Ctrl+Space で IME が切り替わらない。 開発者ツールのネットワークタブは開始エラーになり、メモリタブは真っ白。後ろにあるときは、ページ部分をクリックしても前面に出ない（タブや上のバーのクリックなら出る）。最近のサイトの多くは完全には表示できない。 |
| Chromium 版 Edge との共存 | Windows 11 ビルド26300.10253で、元の EdgeHTML 版と Chromium 版 Edge を同時に起動して確認。 |
| 確認した環境 | Windows 11 ビルド26300.10253と日本語版 ISO。以前のバージョンは2台目の PC でも動作。 |

## 試すには

必要なもの、PC に加える変更、元に戻す方法は、[インストーラーの説明](installer/README_JA.md)にあります。

## 仕組み

2015年のブラウザーに必要な機能の多くは今も Windows 11 にありますが、非公開の部分の一部が変わっています。インストーラーは、世代の合うライブラリをこのパッケージ専用に置き、6つのファイルを直します。足りない引数、ずれた関数の位置と番号、変わった識別子、新旧の描画のつなぎ方、クリックの扱いです。

それぞれの修正は[移植の仕組み](docs/technical-overview_JA.md)で説明しています。

## スクリーンショット

![元のEdgeHTML版とChromium版Edgeで開いたWhatIsMyBrowserの判定結果](docs/images/edgehtml-browser-detection-coexistence.png)

*WhatIsMyBrowserでは、元のEdgeHTML版が「Edge on Windows 10」、Chromium版が「Edge 159 on Windows 11」と判定されています。Windows 11 ビルド26300.10253の同じ試験機で両方を起動した記録です。古いブラウザーで外部サイトを閲覧することを推奨するものではありません。*

![EdgeHTML RTM ブラウザーのスタート画面](docs/images/edgehtml-start-page.jpeg)

*Windows 11 上で元のブラウザーウィンドウとスタート画面が表示されています。*

![EdgeHTML RTM ブラウザーの読み取りビュー設定とアプリ情報](docs/images/edgehtml-reading-settings.jpeg)

*読み取りビューの設定と EdgeHTML RTM Broker Test のアプリ情報が表示されています。*

## ドキュメント

- [移植の仕組み](docs/technical-overview_JA.md)：技術的な解説
- [調査レポート](docs/research-report_JA.md)：結果、訂正した結論、限界
- [残っている問題](next-diagnostic_JA.md)：次に調べること
- [開発経過](docs/development-history_JA.md)：長い調査記録

## 含めていないもの

Microsoft のプログラム、Windows から取り出したファイル、パッケージ、証明書、生のトレースやダンプは含めていません。

## ライセンス

[LICENSE](LICENSE) を参照してください。このライセンスはプロジェクト独自の文書に適用され、Microsoft ソフトウェアや第三者の資料に対する権利を与えるものではありません。
