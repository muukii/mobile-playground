# 実装メモ

- 解釈: 画像の SwiftUI 複数 Text の選択グループを playground で再現し、実装の内部構造を調査する。
- 調査: Xcode 27.1 SDK とローカルにある Reveal / LookInside を使用する。Simulator 接続は通常のシェルから権限エラーになった。
- 未解決: 非公開 SPI の利用可能性と実行時の内部ビュー構造を確認する。
- 設計判断: 既存アプリの SDK 設定を変えず、非公開 SPI の検証を独立アプリに分離。SDK に宣言がないため、コピーした SwiftUI インターフェースへエクスポート済みシンボルから復元した宣言を追加する。
- 逸脱点: 元の投稿の selection order と copied text のカスタマイズは未実装。具体的な SPI の契約を確認できていないため。
- 調査結果: iOS 27 Simulator で起動。Reveal Server を一時的に注入した実行アプリを Reveal で検査し、複数の SwiftUI.TextSelectionInteractionView を確認。LookInside は実行中アプリへの接続時に Pro 有効化を要求した。
- 未解決: 1 段落の選択は確認したが、複数 Text をまたぐドラッグとコピー内容は検証できていない。ビュー階層だけから選択の統合機構は特定できない。
- トレードオフ: 仮の公開 API や連結した UITextView を代用せず、実際の非公開シンボルを呼ぶ。OS 依存で App Store 用ではない。
- 追加の指示: 画面を `apple/apple-playground/Book/BookTextSelectionGroup.swift` へ移動し、Book の Preview を追加。通常の playground ビルドには private SPI 宣言がないため、Preview はその旨を表示して修飾子を適用しない。別途用意したビルドスクリプトでは同じ Book のコードに SPI を適用する。
- `_textSelectionGroup()` の直接呼び出しを Xcode 27.1 の iOS Simulator SDK で型チェックしたが、`View` にそのメンバーが存在しないというエラーになった。公開 Swift インターフェースにも宣言はない。
- 続報: Swift の module ABI name を利用した小さな `SwiftUI_SPI.swiftinterface` で非公開シンボルの宣言を提供できることを確認。Book で直接 `._textSelectionGroup_v1()` を呼び、コンパイルフラグと独立実験アプリを削除した。iOS 27 未満では Preview に対応バージョンを表示する。Xcode の iOS Simulator ビルド成功。複数 Text をまたぐ選択とコピーの実操作は未検証のまま。
- 不具合調査: iOS 27.0 Simulator の SwiftUI `_textSelectionGroup_v1` は `Text.TextSelectionGroup` を条件とする `StaticIf` を構築する。LLDB の逆アセンブルでは `defaultFeatureValue` は false、`cachedValue` getter は 0 を返す。`-TextSelectionGroup YES` で起動し UserDefaults が YES であることも確認したが、同 getter は 0 のまま。したがってシンボルのリンク成功だけではグループ機能が有効とは言えず、現状の Book は目的を満たさない。有効化や回避方法は未確認。
- 投稿者の追記 https://x.com/vistar941/status/2117194625937252784 によると、動画は iOS 27.2 以降の v2 の挙動で、内部 NSTextSelectionDataSource が選択範囲の取得などを担当する。この環境の Xcode は 27.1、利用可能な最新 Simulator は iOS 27.0 なので v2 は検証できない。v1 が動かない原因が OS バージョン差だけだとは断定できない。

- 2026-11-07: Xcode 27.2 SDK に `_textSelectionGroup_v2()` があるため Book を v2 に変更し、iOS 27.2 Simulator で選択とコピーを検証する。iOS 27.0 の v1 は機能が無効だったため対象にしない。
- 2026-11-07 検証結果: Xcode 27.2 (27B52) と iOS 27.2 Simulator で実アプリの Book を起動。`_textSelectionGroup_v2()` により、見出しから別の段落・2列のテキストへハンドルをドラッグすると複数 Text が選択された。`.textSelection(.disabled)` の example.com はハイライトされなかった。Copy 操作後、mobile clipboard ツールは空を返し、コピー文字列や除外結果は確認できていない。v2 の宣言は SDK シンボルに合わせた復元であり、非公開 SPI に依存する。

## Reveal SDK 導入
- 指定された公式 `ittybittyapps/reveal-sdk` を Swift Package Manager で統合する。Reveal.app はバージョン 59 のため SDK 59.0.0 を採用する。
- 公式手順に従い弱リンクと integration script を使用し、Debug のみで SDK を利用する。既存の SwiftUI SPI の変更と Xcode のユーザー状態は保持する。
- 検証: Simulator の Debug 接続と Release からの除外を確認する。実機での Bonjour 接続は実機が必要。
- Reveal SDK 59.0.0 を公式 Swift Package として追加。提供元の手順に合わせて weak link、統合スクリプト、スクリプトサンドボックス無効化を設定。Debug iOS 27.2 Simulator でビルド・起動し、Reveal 59 から接続してビュー階層の取得を確認。
- Release iOS Simulator ビルドでは RevealServer.framework がバンドルされないことを確認。弱リンクのロードコマンドは残る。Release 実機ビルドと実機接続は未検証。公式スクリプトは Simulator では早期終了するため、実機向け Bonjour 処理も未検証。
- 追記: Xcode はパッケージ製品の Weak 属性だけでは Release のリンクを強参照にしたため、`-weak_framework RevealServer` を明示。Release の実行ファイルが `LC_LOAD_WEAK_DYLIB` を持ち、SDK 本体なしで Simulator 上で起動することを確認。修正後 Debug を再ビルドして Reveal に再接続できた。

## Reveal MCP による複数 Text 選択の調査（iOS 27.2）
- Reveal MCP の `list_apps` と `snapshot` で実験 Book の選択中と選択解除後を取得。スナップショットは Reveal コンテナ内の一時領域に保存される。Reveal UI の階層とインスペクターで中身を確認。
- `HostingScrollView.PlatformGroupContainer` 配下にグループ全体を覆う `SwiftUI.UIKitTextGroupInteractionView` が存在。選択中の frame は 370 × 519.667 pt。アクセシビリティ値は見出し・段落・列・表を連結し、選択無効の example.com を含まなかった。これはコピー結果ではない。
- そのビュー配下には複数の `SwiftUI.CGDrawingLayer`、`_UITextSelectionLollipopView`、`_UITextSelectionHighlightView`、`_UITextSelectionRangeView` 等、同ビューに `UITextRangeAdjustmentGestureRecognizer` 等がある。選択解除後も highlight 等の子ビューの存在は確認できたため、選択時に生成されるとは断定しない。
- LLDB で Reveal が示す同一インスタンスが `UITextInput` に準拠し、`selectedTextRange` が `SwiftUI.GroupTextRange`（location 18、length 389）であることを確認。`textInRange:` は複数 Text の内容を区切りなしで返し、example.com を含まなかった。コピー結果と同一とは未確認。
- ランタイムシンボルには `TextSelectionGroupDataSource.items(in:)`（item と localRange の配列）、`updateItemSelections(for:)`、`documentRange`、`UIKitTextGroupInteractionView.selectionRects(for:)` とその item/localRange ごとの処理、`NSTextSelectionNavigation`、`bridge(for:)` が存在。`TextSelectionGroupDataSource` が `NSTextSelectionDataSource` に準拠することを runtime で確認。詳細な計算手順・Copy の書式は未解明。
- 調査時に LLDB の `_ivarDescription` が EXC_BAD_ACCESS を返し、デバッガは評価前の状態へ復帰した。デバッグセッションは切断した。
