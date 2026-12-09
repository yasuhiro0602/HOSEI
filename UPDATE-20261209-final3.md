# UPDATE-20261209-FINAL3 — 法政アプリ最終版パッケージ（全部入り・最終）

**これが現時点の最終版。15:44 の final.zip（master58）と 17:32 の final2.zip（master65）は古いので使わず、こちらを使うこと。**

## 中身

- **Web 一式 = master66 配信バイト**（プレビュー #108・本番 #21 と同一）
  - index.html MD5 `acdea578886e49bcdbd31f53edd295a1`
  - sw.js は master66 の index ハッシュでスタンプされた配信版（VERSION `"acdea57888"`）
  - plan-meta.js / plan-module.js / i18n-en.js 収録
    （sync-www.sh のコピー行あり。plan-module.js と i18n-en.js が無いと
    履修プランと言語切替がアプリ版で動かない）
- **native/capacitor.config.ts = loginfix 版**（前回 final とバイト同一）
  - `CapacitorHttp: { enabled: false }` ＋ LOGIN GATE コメント
  - enabled=true は fetch/XHR パッチが Firebase のログイン通信を壊すため
    **絶対に再有効化しないこと**（ログインが通ることが全ビルドの完了条件）
  - backgroundColor `#E67E00`、appId `com.yotuya.hosei`、
    FirebaseAuthentication（google/apple）は保持

## final2（master65）からの追加内容 — 上智 #373 移植

- スナップショットの週チェック：保存時に週キー `wk`（月曜始まり、
  法政では既存の `mondayStr()` を使用）を保存。今週と違う・`wk` の無い
  スナップショットは描かず消去
- スナップショット保存時のハイライト除去：保存前にグリッドを clone し
  `.today` / `.now` / `.nowcell` を外してから保存
- 確定描画の保護：認証解決済みで描画が確定実データなら
  MutationObserver 保護を即解除
- 認証 uid マーカー：サインイン時に `mikata-auth-uid-v1` へ uid だけ保存、
  サインアウト時に消去。`tt-snap-boot` はこれを最優先で読む
- 同期の競合ゲート：`window.__syncPullDone`（初期 false）。
  ゲスト移行直後のセッションでは端末が空でクラウドに時間割があれば
  時刻比較によらずクラウドを取り込む。初回プル完了まで送信ゲートは
  閉じたまま（120 秒で自動開放の保険＋1.5 秒リトライタイマ付き）
- Sortable.js の script タグを `<head>` から `tt-snap-boot` の直後へ移動

## master58（前回 final）からの追加内容（final2 から引き継ぎ）

- 上智 #369 移植：スナップショット・プライバシー（アカウント別キー／
  ゲストキー非描画・起動時削除／未ログイン時不保存／ログアウト時全消去）
  ＋ iCal 自動更新を 3 時間間隔・サイレント化（試行時刻も記録）
- 締切リマインド（端末内ローカル通知）：課題タブ全課題を締切の
  前日 20:00 と当日 8:00 に通知（締切が朝 8 時より早い課題は当日分を
  締切 1 時間前に前倒し）。既定 OFF。サーバー送信なし。
  ※上智 #372 仕様は前日 21:00／当日 9:00。機能は同等で法政版は
  検証済みのため今回は法政版のまま（時刻だけの差分）。
- 友だち時間割共有スイッチの無反応バグ修正（上智 #371 移植）：
  空リストでも無効化しない／タップ時は必ず反応（未ログインは案内、
  読込失敗はその場で再読込＋友だちタブ内に失敗表示）
- 起動の「時間割が変わる」競合の修正：同期 uid init（初回描画を
  スナップショットと同じアカウント状態から出す）＋
  plan-module.js / i18n-en.js を defer 化し index 10.43MB → 4.55MB
- iCal パネル簡素化（表示のみ）：常時表示は説明 1 行／Hoppii ボタン
  （https://hoppii2025.hosei.ac.jp/portal/）／ファイル取込／
  URL 入力＋「取り込む」。手順・注意は折りたたみへ。
  連携済みは状態＋「更新」「解除」のみ。機能は無変更。

## 前回 final パッケージとの差分

Web（index.html / sw.js）と UPDATE 文書のみ。config を含む他の
全ファイルは final2 とバイト同一。master65→master66 の差分は
index.html のみであることを diff で確認済み。

## 検証（パッケージ組立時）

- zip 内 index.html の MD5 がプレビュー・本番の配信バイトと一致
  （`acdea578886e49bcdbd31f53edd295a1`、両 Worker で 3 回取得確認）
- sw.js の VERSION スタンプが `"acdea57888"` であることを確認
- `CapacitorHttp: { enabled: false }` を config 内で確認
- plan-module.js / i18n-en.js の同梱を確認
- 各項目のマーカー確認：週キー `wk`／`mikata-auth-uid-v1`／
  `__syncPullDone`／`ical-help`／共有修正／リマインド／
  スナップショット・プライバシー／3 時間自動更新

## 実機で確認してほしいこと（次の TestFlight ビルドで）

- Google ログイン・Apple ログインが通ること
- 起動して何回開いても同じ全コマの時間割が変わらず出ること
- 友だちタブの共有スイッチがタップで反応すること
- 課題タブのリマインド設定が ON にできること
