# 法政生のミカタ final10（2026-12-11）

使うのは final10 のみ。final9 以前は使わないこと。

## 中身

- Web = master74（preview / production 配信中と同一）
  - マイページの「起動診断」表示を完全に削除（診断セクションごと削除。
    admin でも一般ユーザーでもゲストでも画面には一切出ない）。
  - 起動計測自体は裏側で継続（boot-diag-core / __bootMark /
    localStorage 記録はそのまま。表示経路なし）。
  - 運営入口（口コミ管理・ユーザー検索など）は従来通り admin のみ表示。
  - ログイン・検索・スプラッシュ・科目データは final9 から不変
    （index.html のみの差分）。
- ネイティブ = final9 と同一構成
  - capacitor.config.ts 不変（CapacitorHttp: { enabled: false }。
    有効化するとログインが壊れるので絶対に変えないこと）。
  - campus-fence プラグイン（requestCurrentFix 版）不変。
  - sync-www.sh 不変（splash.jpg / courses-boot.js / plan-module.js /
    i18n-en.js / plan-meta.js を www にコピー）。

## 実機確認項目

1. Google ログインと Apple ログインが通ること（最優先）。
2. マイページに「診断」「起動診断」がどこにも出ないこと
   （admin アカウントでも出ないのが正しい）。
3. 起動時にイラスト→時間割だけが出ること（アイコン＋アプリ名の
   重なりなし、真オレンジ画面なし）。
4. 授業検索で文字入力に追従すること。
5. 自宅でマップを開いて「範囲外」になること（位置情報未取得で
   止まらないこと）。
