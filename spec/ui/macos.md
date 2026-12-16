# RemMeter UI 仕様 — macOS（informative・草案）

> 機能は `spec/specification.md` が正。本書は macOS 版の見た目・操作の取り決め。
> Windows 版と機能が同等であれば、UI は Mac の流儀に合わせて変えてよい。Phase 4 着手時に確定する。

## 対象環境
- 現行の最新メジャー macOS のみ（Apple Silicon / Intel のユニバーサルバイナリ）。
- Swift 6、SwiftUI（設定画面）＋ AppKit（タイマーバー）。

## 技術検証（Phase 1 PoC）で確認すること
- [x] PowerPoint: `NSPanel`（`.nonactivatingPanel`、`level = .statusBar` 以上、`collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]`）でスライドショーの上にバーが表示されることを確認（REQ-PLT-001）
- [ ] Keynote のスライドショー（フルスクリーン Space）でも同じパネルで確認する（REQ-PLT-001）
- [ ] ミッションコントロール・Space 切替時にバーが付いてくるか
- [ ] ホバー検出（`NSTrackingArea`）がフォーカスを奪わずに動くか（REQ-PLT-003）
- [ ] `NSScreen.visibleFrame` を作業領域として、Retina／非 Retina 混在の複数ディスプレーで REQ-LAY-002 の配置になるか
- [ ] 未署名（ad-hoc 署名）アプリの初回起動手順（システム設定 → プライバシーとセキュリティ → このまま開く）

## 設定画面（案）
- 通常のウィンドウ（SwiftUI `Window`）。項目・順序は Windows 版と同じ。
- 時間入力は桁編集の独自ビュー（`NSView` の `keyDown` で処理、`NSTextInputClient` を実装しないことで IME を無効化）。数字は 7 セグメント表示（REQ-DUR-010）。7 つのセグメントの多角形を定数で持ち、点灯するものを `NSBezierPath` で描く。プレビューも同じ描画で赤。配色・反転カーソルは Windows 版の目安に準じるが、ダークモードでは配色を反転してよい。
- 外観設定は `Settings` シーン（⌘,）に置く。色は `ColorPicker`。
- 案: メニューバーエクストラ（`MenuBarExtra`）からクイック開始・停止できるようにする（機能追加ではなく操作経路の追加。機能仕様の範囲内）。

## タイマーバー・操作パネル
- バーは `NSPanel`（枠なし・透過・影なし）。座標は機能仕様の左上原点から AppKit の左下原点へ変換する。
- 操作パネルの見た目は Mac の標準コントロールに合わせてよい（寸法は Windows 版を目安とする）。
- 位置選択は 3×3 グリッドのポップオーバー、またはメニューでもよい。

## 通知
- 自前のトーストパネル（Windows 版と同じ方針）。`UNUserNotificationCenter` は未署名アプリで不安定なため使わない。

## 配布
- zip（.app）または dmg。Apple Developer Program による署名・公証は行わない。初回起動手順を README に記載する。
