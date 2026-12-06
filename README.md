# 法政生のミカタ — ネイティブ土台（Capacitor）の入れ方

上智のネイティブ土台を法政向けに複製したパッケージ。Web版（master19）は
そのままで、ネイティブの土台だけを追加する。

## 入っているもの

- `native/` — Capacitor プロジェクト（iOS + Android、上智と同一構成）
- `.github/workflows/` — GitHub Actions 3本（ios-build / ios-release / android-build）
- 詳しい説明は `native/README.md`、全記録は `NATIVE-BASE.md`（ワークスペース直下）

## 入れる手順（VSCodeのターミナルで）

HOSEIフォルダでこのzipを解凍してある状態で：

```powershell
Copy-Item "$env:USERPROFILE\Downloads\hosei-native-base\native" -Destination . -Recurse -Force
Copy-Item "$env:USERPROFILE\Downloads\hosei-native-base\.github" -Destination . -Recurse -Force
git add .
git commit -m "Add native base: Capacitor iOS/Android (Hosei master19)"
git push -u origin main
```

`native/` と `.github/` が HOSEIリポジトリのルートに入ればOK。
Webファイル（`index.html` など）は触っていない。

## 先に決めること（ビルドする前に必須）

1. **バンドルIDの確定**：今は仮で `com.yotuya.hosei`。App ID を作る前に
   チームと確定すること。提出後は変更できない。
2. **GoogleService-Info.plist の差し替え**：
   `native/ios/App/App/GoogleService-Info.plist` は仮ファイル。
   Firebase コンソール（hosei-no-mikata → iOS アプリをバンドルIDで登録）
   から本物をダウンロードして上書きする。あわせて
   `native/ios/App/App/Info.plist` の
   `com.googleusercontent.apps.REPLACE-ME-...` も本物の値に置き換える。

## そのあと（ストア提出までに要るもの）

- Apple Developer Program 登録（年 ¥12,800）
- Apple プロバイダーの有効化（康裕本人がパスワードを知っているので自分でできる。
  パスワードはチャットに貼らないこと）
- 署名まわり：Apple 証明書＋プロビジョニングプロファイル（`Hosei App Store`）を
  GitHub Secrets に登録（`native/ci/ios-release.yml` のコメント参照）
- 初回ビルド：GitHub の Actions から `iOS build (unsigned compile check)` を
  手動実行して、コンパイルが通ることを確認する

署名なしのコンパイル確認までは、お金も証明書も要らない。
