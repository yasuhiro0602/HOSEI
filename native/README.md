# 法政生のミカタ — ネイティブ版（Capacitor）準備フォルダ

上智のネイティブ土台（Yotuya リポジトリの `native/`、2026-12-06 時点）を
法政向けに複製したもの。Web版は試作用のみで、リリースはストアアプリ
（App Store / Google Play）という方針は上智と同じ。

> **appId = `com.yotuya.hosei` は仮置き（未確定）**。上智 `com.yotuya.mikata`
> のパターン（com.<チーム>.<略称>）にならったが、「mikata」だけだと上智と
> 衝突するため大学名を入れた。**Apple App ID を作る前にチームと確定すること。
> 提出後は変更できない。**

## 現在の状態（2026-12-06 時点）

- Capacitor **8.6.3**（@capacitor/core / ios / android / cli）+ TypeScript
- プラグインは上智と同一：`@capacitor-firebase/authentication` 8.7.0、
  `@capacitor/push-notifications` 8.1.3、`@capacitor/local-notifications` 8.3.1、
  `@capacitor-community/background-geolocation` 1.3.2
- Web資産は master19（プレビュー #52）と同期する前提。ネイティブ用 JS
  （`isNativeApp` 分岐、ネイティブ Google/Apple 認証、プッシュ登録、
  セーフエリア／ピンチズーム）は master19 にすでに入っている
- アカウント登録・支払い・署名・Mac が要るビルドはまだ一切やっていない

## フォルダ構成

```
native/
├─ package.json / package-lock.json   Capacitor 8.6.3（上智と同一バージョン）
├─ capacitor.config.ts                appId / appName / webDir の設定
├─ sync-www.sh                        マスター → www/ へのコピースクリプト
├─ ci/                                CIビルドのドラフト（ios-build.yml / android-build.yml / ios-release.yml）
├─ www/                               Web資産の置き場（生成物・手で編集しない）
├─ android/                           Android プロジェクト
└─ ios/                               iOS プロジェクト
```

## www/ の中身と更新方法

マスター（`../index.html` ほか）が更新されたら、ここで2コマンド：

```sh
./sync-www.sh     # ../ から資産を www/ にコピーし直す
npx cap sync      # www/ を android/ ios/ の各プロジェクトへ反映
```

`sync-www.sh` がコピーする資産（HOSEI リポジトリのルート＝master19）：

- `../index.html`、`../terms.html`、`../privacy.html`
- `../courses-light.js`、`../courses-rich-1.js` ～ `courses-rich-6.js`
- `../icons/icon-{192,512,180}.png`

### あえて入れていないもの

- **`sw.js`**：Capacitor 内では Service Worker は使わない。入れると古い
  キャッシュが残る事故の元になるので除外。
- **`manifest.webmanifest`**：PWA 用マニフェストはネイティブシェルでは
  無視されるため除外。
- **スプラッシュ画像**：Webのスプラッシュは index.html 内の base64 画像。
  ネイティブ起動画面の原画は `assets/splash.jpg`（master19 の #app-splash
  から抽出）に置いてあり、`@capacitor/assets` で生成する。
- **leaflet/**：法政には実地図がまだない（新規作業）。上智にも Leaflet
  コードは存在しないため、移植対象ではない。

## 起動スプラッシュ／アイコン

- `assets/icon.png`（1024×1024）：法政の `icons/icon-512.png` を2倍に
  拡大したもの。1024px の原画ができたら差し替えること。
- `assets/splash.jpg`：master19 の #app-splash 画像（1884×4096、法政
  オレンジ #E67E00 地）。LaunchScreen の背景色も #E67E00 にしてある。
- 生成は `@capacitor/assets`（`npm ci` 後に下記で再生成できる）：
  `node node_modules/@capacitor/assets/bin/capacitor-assets generate`

## プレースホルダの決定事項（未確定・要確認）

- **appId = `com.yotuya.hosei` は仮置き**。確定前に Apple App ID を作らないこと。
- **`ios/App/App/GoogleService-Info.plist` は仮ファイル**。Firebase コンソール
  （hosei-no-mikata → iOS アプリを bundle ID で登録）から本物をダウンロードして
  上書きすること。あわせて Info.plist の `CFBundleURLSchemes` の
  `com.googleusercontent.apps.REPLACE-ME-...` も本物の REVERSED_CLIENT_ID に置き換える。
- **Android の `google-services.json` は未配置**（上智のリポジトリにも無い）。
  Android でプッシュを使う段になったら Firebase コンソールから取得して
  `android/app/` に置くこと。
- **プロビジョニングプロファイル名 `Hosei App Store` は仮**。Apple Developer
  ポータルで App Store 用プロファイルを作り、名前が違えば
  `ios-release.yml` と `project.pbxproj` の両方を合わせること。

## バックグラウンド位置情報

上智と同一の設定を適用済み（`@capacitor-community/background-geolocation` 1.3.2）。

- iOS `Info.plist`：位置情報の利用目的文言（日本語）＋ `UIBackgroundModes`
  `[location, remote-notification]`
- Android `AndroidManifest.xml`：`ACCESS_FINE_LOCATION` /
  `ACCESS_BACKGROUND_LOCATION` / `FOREGROUND_SERVICE_LOCATION` /
  `POST_NOTIFICATIONS` ほか
- 座標そのものは保存も送信もしない（端末内で距離判定にだけ使う）。
  法政のキャンパス座標は Web版の GEO3（市ヶ谷・多摩・小金井）を使う。
  ただし per-course キャンパス判定（GEO_FAC_CAMPUS）は 2026-12-06 の
  康裕の決定で未実装のまま。

## 提出可能ビルドまでのチェックリスト

### ユーザー／チームが必要なもの

- [ ] **appId の最終決定**：`com.yotuya.hosei` で確定するか（提出後は変更不可）
- [ ] **Apple Developer Program 登録**：年 **¥12,800**（提出の段で支払う）
- [ ] **Google Play デベロッパー登録**：**$25**（1回のみ）
- [ ] **GoogleService-Info.plist の本物**：Firebase コンソールから取得して上書き
- [ ] **Apple プロバイダー**：Firebase Authentication で Apple を有効化。
      チームの鍵待ちではない（康裕本人が Apple のパスワードをすべて知っている、
      2026-12-06 14:47）。パスワードはチャットに貼らず、secure entry で。
- [ ] **APNs キー**：プッシュを iPhone に届けるには Apple Developer の
      APNs キーを Firebase Cloud Messaging へ登録（Team ID 58RP7QNSTN）。
      パスワードは康裕本人が知っているので自分で作れる。ただしプッシュ送信側
      自体は未実装（康裕の決定 2026-12-06）のため、APNs は送信側を作る段で。
- [ ] **署名まわりの用意**：Apple 証明書＋プロビジョニングプロファイル
      （`Hosei App Store`）、GitHub Secrets への登録（`ci/ios-release.yml` 参照）
- [ ] **実機テスト**：ユーザーの iPhone で、ログイン・キャンパス到着検知・
      権限ダイアログを確認
- [ ] **審査まわりの素材**：プライバシーポリシーの公開、バックグラウンド
      位置情報の正当化メモ

### コード側で残っているもの

- [ ] **CI の実配置と初回実行**：`.github/workflows/` に3本を置き、コンパイルが
      通ることを確認（iOS は共有スキーム "App" の有無もこのとき確認）
- [ ] **プッシュ送信側（Cloud Functions）は未実装**（康裕の決定 2026-12-06：
      上智にもないので作らない。受信側＝トークン保存だけ master19 にある）
- [ ] **`useLegacyBridge` の要否**を実機で検証（community プラグイン README の案内）
- [ ] 必要なら `index.html` の `sw.js` 登録を Capacitor 環境ではスキップする分岐
      （マスター側。実機コンソールで問題になった場合のみ）

## やっていないこと（この準備の範囲外）

- どちらのプラットフォームも実ビルド（Android は SDK、iOS は Mac が要る。
  CI ドラフトは作成済みだが未実行）
- 署名・証明書・ストア申請の一切
- マスター `../index.html` への変更（一切触っていない）
