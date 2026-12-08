# 起動スムーズ化・ネイティブ側パッチ（2026-12-09）

## 症状
TestFlight アプリの起動で、スプラッシュの後に **真っ黒な画面が約1.5秒** 出てから
Web 側の画面に移っていた（康裕の画面録画 2026-12-09 で確認）。

## 原因
- LaunchScreen.storyboard は法政オレンジ（#E67E00）で正しい。
- しかし storyboard の表示が終わって Web ページの初回描画が出るまでの間、
  **UIWindow / WKWebView の背景（デフォルト＝黒）** が見えていた。
- SplashScreen プラグインは入っていないので、`plugins.SplashScreen` の
  設定では直らない。効くのは Capacitor 本体の `backgroundColor`。

## このパッチの内容（2ファイル差し替え）
1. `native/capacitor.config.ts`
   - トップレベルに `backgroundColor: '#E67E00'` を追加。
   - Capacitor が WKWebView とその scrollView の背景にこの色を塗るため、
     storyboard（オレンジ）→ WebView（オレンジ）→ アプリ内スプラッシュ
     （#e67e00）→ 時間割、と色が切れなくなる。
2. `native/ios/App/App/SceneDelegate.swift`
   - `window?.backgroundColor` に同じオレンジ（RGB 0.902 / 0.494 / 0.0 =
     LaunchScreen の背景色そのもの）を設定。ブリッジ表示前の窓側の保険。

## 反映手順
1. この zip の `native/` 以下 2 ファイルをリポジトリの同パスへ上書きコピー。
2. コミット（例: `Startup smoothness: orange WebView/window background`）して push。
3. いつもの iOS リリース workflow を実行 → TestFlight の次ビルドから有効。
   ※ `npx cap sync` は workflow 内で実行されるため追加作業は不要。

## 注意
- Web 側の起動高速化（初回描画の前倒し・起動時 geolocation 抑止・ブートゲート
  緩和）は master50 としてプレビュー #92 にデプロイ済み。このネイティブパッチは
  「黒画面」部分だけを担当する。
- 色を変える場合は LaunchScreen の背景・アプリ内スプラッシュ（#e67e00）と
  3点セットで合わせること。
