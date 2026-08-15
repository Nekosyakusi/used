# NS-UsedCarDealer
## QBCore & FiveM 中古車オークション・ディーラー管理システム

`NS-UsedCarDealer` は、QBCore / FiveM 向けの高機能な中古車オークション＆ディーラー管理スクリプトです。  
プレイヤーが出品・入札・即決購入できるだけでなく、redlineジョブ従業員による納車・出品・管理、jg-mechanicのパフォーマンス連携、LBphoneのSMS通知連携、okokBanking/okokBilling連携などを完備しています。

---

### ✨ 主な機能と特徴

1. **入札仕様 (出金なし)**
   - 入札時は形だけ記録し、銀行口座からは出金されません。
   - オークション落札時または即決落札時に初めて銀行口座から出金（不足時は自動請求書発行）。

2. **jg-mechanic パフォーマンス連携**
   - エンジン、ブレーキ、サスペンション、トランスミッション、アーマー、ターボチャージャーのチューニングパーツ状況を完全抽出＆UIにビジュアル表示。

3. **jg-dealerships & jg-advancedgarages 連携**
   - ディーラー基準価格（`/dealeradmin` 設定）から設定されたパーセンテージ割引を適用。
   - 保管ガレージ・出庫の完全なステータス管理。

4. **LBphone SMS 自動通知**
   - 入札受付、他者による入札更新（上回られ通知）、落札完了、元所有者への落札通知、出金完了通知、入札なし期限切れ通知、キャンセル通知、返却通知を自動送信。

5. **管理者ホーム画面 & 4大管理タブ**
   - **オークション管理UI**: 出品中車両の確認・出品キャンセル
   - **保有車両管理UI**: 会社保管車両の「元の所有者へ戻す」または「海外輸出」
   - **車両価格管理UI**: jg-dealerships基準価格・割引価格・カスタム価格調整と保存
   - **履歴UI**: 落札履歴・海外輸出履歴の確認、個別削除、全削除
   - **全タブ共通**: 「ホームに戻る」ボタンを完備

6. **スムーズなインタラクション**
   - 納車スポット: 車両乗車中の [E] キー納車
   - 出品端末 / 管理者端末: `ox_target` 対応
   - オークション閲覧NPC / 車両受取場所NPC: [E] キーおよび `ox_target` 対応

---

### 📦 依存リソース
- `qb-core`
- `oxmysql`
- `ox_lib`
- `ox_target` (推奨)
- `jg-dealerships` / `jg-mechanic` / `jg-advancedgarages` (推奨)
- `lb-phone` (推奨)
- `okokBanking` / `okokBilling` / `okokNotify` (推奨)

---

### 🚀 インストール手順
1. `NS-UsedCarDealer` を `resources/` フォルダに配置します。
2. 必要に応じて `install/run-usedcar.sql` を実行（起動時に自動テーブル作成も行われます）。
3. `server.cfg` に `ensure NS-UsedCarDealer` を追記します。
4. `config/config.lua` で座標、ジョブ名、割引率等を調整します。
