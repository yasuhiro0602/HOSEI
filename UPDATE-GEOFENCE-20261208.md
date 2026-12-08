# UPDATE-GEOFENCE-20261208 — 法政アプリ更新パッケージ（ジオフェンス方式）

iOS の位置情報の矢印が出っぱなしになる問題への対策（上智で実装した方式の移植）。
**このパッケージはまだ push しないでください。** 準備完了の報告を受けてから、案内に従って入れてください。

## 何が変わるか

- iOS：バックグラウンドの常時測位（watcher）をやめ、自作プラグイン `CampusFence`
  （CoreLocation の region monitoring）に切り替える。キャンパスのフェンスに
  入ったときだけアプリが起きて、ワンショット測位を1回だけ行い、従来と同じ
  精密判定（geoOnCampusAt：中心円＋建物17棟の円）で出席を判定する。
  フェンスは目覚まし専用で、出席の判定には使わない。
- フェンスは法政・市ケ谷の建物データから計算した4円：
  center（35.6959, 139.7399, r435m）/ west（35.6964, 139.7366, r405m）/
  east（35.6963, 139.7433, r385m）/ south（35.6929, 139.7427, r275m）。
  判定エリア全体（全17棟＋中心円の周囲まで）を覆うことを検証済み。
- Android：従来の watcher のまま（変更なし）。
- Web（プレビュー #91 = master49 にも同じ橋渡しコードが入っている。
  プラグインが無い環境では無力で、従来動作は変わらない）。

## 中身

- Web 一式（master49）：index.html / sw.js (v42) / courses-* / icons ほか。
  master48 からの差分は位置情報まわりだけ（ブリッジ置き換え、設定ON時の
  ネイティブ即時開始、設定画面の案内文）。
- native/plugins/campus-fence/：プラグイン本体（Swift / Package.swift /
  package.json / README）。
- native/package.json・package-lock.json：`mikata-campus-fence` を
  ローカル依存として追加（lock の差分はこの分だけ）。
- Info.plist 等は従来パッケージと同一（位置情報の許可文言
  NSLocationAlwaysAndWhenInUseUsageDescription は既存のものを使用）。

## 入れ方（案内を受けてから）

1. この zip を HOSEI リポジトリに展開（上書き）。
2. git add . → commit → push。
3. ios-release ワークフローを新規 Run（Re-run ではなく新規実行）。
   ワークフロー内の `npm ci` と `npx cap sync ios` がプラグインを自動で組み込む。

## 実機で確認が要ること（TestFlight 配信後）

- 位置情報の矢印が出っぱなしにならないこと。
- 初回 ON 時に「常に許可」への案内が出て、許可できること。
- アプリを閉じた状態でキャンパスに入ると、そのコマの出席が自動記録されること。
- Android で従来どおり自動記録されること。

## 既知の違い（今回の範囲外・従来から）

- 法政の自動記録は sessState 経由のため、同期レコードの src が "man" と
  表示される（上智の現行方式は "auto"）。記録そのもの（出席として残る）は
  同じ。ゲート本体の方式統一は別途移植が必要で、このパッケージには含めていない。
