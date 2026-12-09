# UPDATE-20261209-m57-LOGINFIX — 法政アプリ緊急修正パッケージ

**m57 パッケージ（hosei-update-20261209-m57.zip）の差し替え版。**
m57.zip は使わず、こちらを使うこと。Web 一式は m57 と完全同一
（index.html MD5 `1b610808e1e465d45f835ff79db3d4d6` = master57 配信バイト）。
**唯一の実質変更は native/capacitor.config.ts の CapacitorHttp 設定だけ。**

## 何が起きたか（原因）

- m57 で初めて同梱した capacitor.config.ts が
  `plugins.CapacitorHttp.enabled = true` を含んでいた。
- Capacitor 8 では enabled=true により、ネイティブブリッジが
  WebView の `window.fetch` と `XMLHttpRequest` を**アプリ全体で**
  ネイティブHTTPへ差し替える（パッチする）。
  （根拠: @capacitor/ios 8.6.3 の CapacitorBridge.swift が
  plugins.CapacitorHttp.enabled を読み httpEnabled として
  native-bridge.js に渡し、ブリッジが fetch/XHR を置換する）
- このパッチが Firebase の通信と衝突し、ログインが壊れた：
  - 公式リポジトリの既知 issue（ionic-team/capacitor #6534）：
    CapacitorHttp 有効化で Firestore 呼び出しが
    「WebChannel transport errored / Could not reach Cloud Firestore
    backend」で失敗し、**config を戻すと正常に戻る**。
  - 駒澤 build 11 でも同じ有効化で signInWithCredential が壊れた実例あり。
  - 法政の API キー／リファラ制限は正常（プローブで全リファラ通常応答、
    403 ではない）＝サーバー側の拒否ではない。

## 修正内容

- `native/capacitor.config.ts`:
  `CapacitorHttp: { enabled: true }` → **`enabled: false`** に変更。
  - enabled が制御するのは fetch/XHR のパッチだけ（Capacitor 公式
    ドキュメント）。パッチが切れれば Firebase の通信は従来ビルド
    （geofence／カメラ／起動色修正の各ビルド＝ログイン正常だった世代）
    と完全に同じ経路に戻る。
  - iCal 取込が使うのはプラグイン API の直接呼び出し
    （CapacitorHttp.get）であり、これは enabled=false でも動作する
    （公式ドキュメント明記）。よって iCal 機能は維持される想定。
  - config 内の他設定（appId、backgroundColor '#E67E00'、
    FirebaseAuthentication の google/apple 等）は m57 と同一。
    変更前（コミット 1155cad 時点）の config との差分は、この
    CapacitorHttp ブロック（enabled:false）だけになる。

## 切り分け・確認方法（ビルド後）

1. このパッケージでビルドし、実機で **Google ログインと Apple
   ログインが両方通ること**を確認する（＝今回の完了条件）。
2. ついでに課題タブの iCal 取込（URL を貼って取得できるか）も確認する。
3. もしログインがまだ壊れる場合は CapacitorHttp 以外が原因：
   その場合は Web 側（master50〜57 の変更）か認証設定側を次に疑う。
   ただしネイティブ側の差分はこの config だけだったため、可能性は低い。

## 中身（m57 パッケージとの差分）

- native/capacitor.config.ts：上記の enabled:false 化のみ。
- 本書（UPDATE-20261209-loginfix.md）：差し替え。
- 他の全ファイル（index.html、sw.js スタンプ版、plan-meta.js、
  courses-light/rich、icons、terms/privacy、manifest、
  native/sync-www.sh＝plan-meta コピー行入り）は m57 パッケージと
  バイト同一。

## ロールバック

- Web 側は変更なし（プレビュー #99 / 本番 v#13 = master57 のまま）。
- ネイティブを m57 以前に戻す場合は、従来どおり master46 世代の
  パッケージを使うこと。
