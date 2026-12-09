# UPDATE-20261209-FINAL — 法政アプリ最終版パッケージ（全部入り）

**これが現時点の最終版。m57.zip / m57-loginfix.zip は使わず、こちらを使うこと。**

## 中身

- **Web 一式 = master58 配信バイト**（プレビュー #100・本番 v#14 と同一）
  - index.html MD5 `e246377341f81f19272ee80aa378daff`
  - 起動スナップショット高速化（master56）＋ iCal 連携（master57）
    ＋ iCal ファイル取り込み・自動更新（master58）を含む最新状態
  - sw.js は master58 の index ハッシュでスタンプされた配信版
  - plan-meta.js 収録（sync-www.sh のコピー行あり）
- **native/capacitor.config.ts = loginfix 版**
  （m57-loginfix.zip とバイト同一）
  - `CapacitorHttp: { enabled: false }` ＋ LOGIN GATE コメント
  - enabled=true は fetch/XHR パッチが Firebase のログイン通信を壊すため
    **絶対に再有効化しないこと**（ログインが通ることが全ビルドの完了条件）
  - backgroundColor `#E67E00`、appId `com.yotuya.hosei`、
    FirebaseAuthentication（google/apple）は保持

## loginfix パッケージとの差分

index.html / sw.js / UPDATE 文書のみ（Web を master57 → master58 に更新）。
config を含む他の全ファイルは loginfix とバイト同一。
