# EdgeRevived

[English](README.md)

**2015年の元の Microsoft Edge を、EdgeHTML エンジンのまま Windows 11 で動かします。**

Windows 10 バージョン1507の `MicrosoftEdge.exe` そのものです。Chromium 版 Edge、WebView、仮想マシン、作り直しではありません。このリポジトリに Microsoft のファイルは含まれません。自分で用意した Windows 10 の ISO から、インストーラーがその PC でパッケージを組み立てます。

> セキュリティ更新のないブラウザーを使った実験です。ログインや個人情報の入力には使わないでください。

## 現状

| | |
| --- | --- |
| 動くもの | 起動、終了、再起動、ローカルと外部のページ、スクロール、リンク、入力欄、タブ |
| 分かっている問題 | 開発者ツールの中身が真っ白。起動中はタスクマネージャーが終了する。後ろにあるときは、ページ部分をクリックしても前面に出ない（タブや上のバーのクリックなら出る）。最近のサイトの多くは完全には表示できない。 |
| 確認した環境 | Windows ビルド26300と日本語版 ISO。以前のバージョンは2台目の PC でも動作。 |

## 試すには

必要なもの、PC に加える変更、元に戻す方法は、[インストーラーの説明](installer/README_JA.md)にあります。

## 仕組み

2015年のブラウザーに必要な機能の多くは今も Windows 11 にありますが、非公開の部分の一部が変わっています。インストーラーは、世代の合うライブラリをこのパッケージ専用に置き、5つのファイルを直します。足りない引数、ずれた関数の位置と番号、変わった識別子、新旧の描画のつなぎ方、クリックの扱いです。

それぞれの修正は[移植の仕組み](docs/technical-overview_JA.md)で説明しています。

## スクリーンショット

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
