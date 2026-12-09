# UPDATE-20261210-FINAL4 — 法政アプリ更新パッケージ（青枠ハイライト削除）

**final3（master66）の次の版。これを使ってください。final3 は使わないこと。**

## final3 からの差分（これだけ）

- **キャンパスマップの「今日の授業がある建物」青い枠ハイライトを削除**
  （康裕の指示 2026-12-10、全大学共通）
  - 削除したもの：青枠の描画処理（`renderMapTodayBldgs()` とその呼出）、
    青枠のスタイル（`.map-hl.today`）、説明文
    「青い枠は、今日の授業がある建物です。」とその表示要素
  - 触っていないもの：マップ本体・ピン・教室検索（検索時のハイライトは
    別機能なので残してある）・現在地表示・出欠判定（判定円/フェンス）
  - Web はデプロイ済み：プレビュー #109・本番 #22（master67）

## 中身

- **Web 一式 = master67 配信バイト**（プレビュー #109・本番 #22 と同一）
  - index.html MD5 `949dab965c36e0a67cef8a45e3487bc6`
  - sw.js は master67 の index ハッシュでスタンプされた配信版
    （VERSION `"949dab965c"`）
  - plan-meta.js / plan-module.js / i18n-en.js 収録
    （sync-www.sh のコピー行あり）
- **native/capacitor.config.ts = loginfix 版**（final3 とバイト同一）
  - `CapacitorHttp: { enabled: false }` ＋ LOGIN GATE コメント
  - **絶対に再有効化しないこと**（ログインが通ることが全ビルドの完了条件）
  - backgroundColor `#E67E00`、appId `com.yotuya.hosei`、
    FirebaseAuthentication（google/apple）は保持
- Web の index.html / sw.js と UPDATE 文書以外は final3 とバイト同一

## 検証（パッケージ組立時）

- zip 内 index.html の MD5 がプレビュー・本番の配信バイトと一致
  （`949dab965c36e0a67cef8a45e3487bc6`、両 Worker で 3 回取得確認）
- sw.js の VERSION スタンプが `"949dab965c"` であることを確認
- 青枠関連（青い枠の文言・描画処理・スタイル）が index から消えている
  ことを確認。マップのピン・教室検索・現在地表示はハーネスで動作確認済み
  （harness-map67.js 14/14 PASS、全回帰 harness-ical65.js 91/91 PASS）

## 実機で確認してほしいこと（次の TestFlight ビルドで）

- Google ログイン・Apple ログインが通ること
- マップタブを開いて、青い枠と「青い枠は…」の説明文が出ないこと
- 教室検索で建物のハイライト（検索時の枠）が出ること、現在地ピンが出ること
