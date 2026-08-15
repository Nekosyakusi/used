# NS-UsedCarDealer 統合ドキュメント

本ドキュメントは、NS-UsedCarDealer（中古車オークションシステム）の実装に関する全ての技術情報をまとめたものです。

---

## 📚 目次

1. [構想案・要件定義](#構想案要件定義)
2. [参考スクリプト分析](#参考スクリプト分析)
3. [実装チートシート](#実装チートシート)
4. [NUI実装ガイド](#nui実装ガイド)
5. [jg-dealerships コード集](#jg-dealerships-コード集)
6. [jg-dealerships 詳細分析](#jg-dealerships-詳細分析)

---

## 構想案・要件定義

### システムビジョン

中古車オークションプラットフォームを構築し、プレイヤーが所有する車両を以下のいずれかの方法で売却できるシステム。

### 実装要件一覧

#### 📋 コア要件

| 要件 | ステータス | 説明 |
|------|-----------|------|

#### 🎯 詳細要件

**出品期間の自由設定**
```
要件: "出品期間は自由に決めれるようにしたい"
実装方法: 
- 数値入力フォームに変更
- 最小値: 1日
- 最大値: 14日

**カスタム価格サポート**
```
要件: "基準価格を超える価格設定をしたい"

計算ロジック:
- 基準価格（dealership_vehicles.price）をベースに
- ユーザーが追加のカスタマイズ価格を入力
- 最終価格 = 基準価格 + カスタマイズ価格
- ただし上限チェック:
  if finalPrice > (basePrice × customizationMaxMultiplier) then
    finalPrice = basePrice × customizationMaxMultiplier

例）基準価格が100,000円、カスタマイズ+50,000円
  最終価格 = 150,000円
  上限チェック: 150,000 <= (100,000 × 1.5) ✅ OK
```

**職業制限による配送制御**
```
要件: "redline職のみが車両を配送できるようにしたい"


**デュアル所有モデル**
```
要件: "即時販売時に会社と個人で利益を分ける"

プレイヤー販売の場合:
  落札金額 = 100,000円
  ↓
  プレイヤーが受け取る = 100,000 × 0.70 = 70,000円
  会社が受け取る = 100,000 × 0.30 = 30,000円
  
  DB記録:
  - seller_type = 'player_owned' → 'company_owned' に変更
  - original_owner_citizenid = プレイヤーのID
  - company_payout_on_export = 30,000円

会社所有車の輸出時:
  ExportVehicle()実行
  ↓
  okokBanking 'redline' に 30,000円を自動入金
  usedcar_exports にレコード作成
  usedcar_vehicles から削除
```

**会社車両オークション**
```
要件: "会社所有車もオークションに出品したい"

手順:
1. GetCompanyOwnedVehicles()でリストを取得
2. 出品したい車両を選択
3. 期間と開始入札金を設定
4. PublishCompanyVehicle()を実行
5. 期間終了後、最高入札者に売却
6. 売却金は全額会社資金へ入金

特徴:
- 写真データを添付可能
- 配分比率の適用なし（全額会社資金）
- オークション履歴が記録される
```

---

## 参考スクリプト分析

### 流用可能な技術

#### jg-advancedgarages
- **ガレージシステム**: 車両の保管・取出し管理
- **フレームワーク**: QBCore対応の汎用関数群
- **NUI**: Bootstrap 5ベースのUI
- **実装への流用**:
  - 車両の所有権管理パターン
  - 職業別アクセス制限
  - NUIコンポーネント構造

#### jg-dealerships ⭐ 主要参考
- **販売システム**: 新車販売機能
- **ローン機能**: 分割払い計算
- **テストドライブ**: 試乗機能
- **管理画面**: 7タブ構成のUI ← **本システムで採用**
- **実装への流用**:
  - 価格計算ロジック
  - 権限管理システム（Owner/Manager/Buyer）
  - NUI Vue.jsコンポーネント設計
  - ココBanking連携パターン

#### jg-mechanic
- **修理システム**: 車両メンテナンス
- **部品管理**: 修理部品の在庫管理
- **実装への流用**:
  - 車両データベース操作
  - サーバーイベントハンドラーパターン

#### okokBanking ⭐ 会社資金管理に採用
- **銀行システム**: 会社資金管理
- **Society**: 団体アカウント機能

#### okokBilling
- **請求書システム**: 支払い管理
- **未使用**: 本システムでは不要（オークションで購入者が直接入札）

#### okokNotify ⭐ ユーザー通知に採用
- **通知表示**: ゲーム内メッセージ表示


#### LBphone ⭐ SMS通知に採用
- **SMS機能**: プレイヤー通知
- **メッセージシステム**: ゲーム内通信


---

## 実装チートシート

### どのスクリプトを使うか

#### 1. 会社資金管理（即時販売・輸出利益）
**使用**: `okokBanking`


#### 2. プレイヤー通知
**使用**: `okokNotify` / `LBphone SMS`


-- LBphone SMS

```

#### 3. NUI通信


#### 4. 車両データ保存


#### 5. オークション管理


---

## NUI実装ガイド

### 基本フロー

```
プレイヤーがEキー
↓
サーバー: 車両をDBに登録
↓
NUI表示: 売却方式選択画面
↓
プレイヤー選択
  ├─ 即時販売 → ProcessInstantSale()
  └─ オークション → CreateAuction()
↓
完了
```

### NUI側のコンポーネント構成

#### SaleMethodSelector
- 即時販売と出品を選択
- 出品時は期間入力（1～14日）と入札額入力

#### AuctionList
- 出品中のオークション一覧表示
- 検索・フィルタリング機能

#### BidDialog
- 入札ダイアログ
- 最高入札額の表示と更新

#### ManagementPanel
- 7タブ構成
  1. Dashboard（売上統計）
  2. Auctions（出品管理）
  3. Sales（売却履歴）
  4. BidHistory（入札履歴）
  5. Company（会社資金）
  6. Settings（設定）
  7. Permissions（権限管理）

### Props受け渡し

```javascript
// 売却方式選択画面に渡す情報
{
    vehicleId: 1,
    vehicleData: { model, plate, ... },
    prices: { minPrice, instantPrice, basePrice },
    auctionDurationMin: 1,
    auctionDurationMax: 14,
    auctionDurationDefault: 7
}
```

---

## jg-dealerships コード集

### NUI通信テンプレート

#### 基本的なUI開閉


#### コールバック受信パターン


### Vue.js コンポーネント構造


// マウント時の処理
```

---

## jg-dealerships 詳細分析

### ファイル構成

#### server/sv-finance.lua
**役割**: ローン機能の計算と管理


#### client/cl-admin.lua
**役割**: 管理者機能

- 車両価格の設定・変更
- ユーザー権限の管理
- 販売統計の確認

### 権限システム

| 権限レベル | 権限 |
|-----------|------|
| Owner（3） | 全操作可能 |
| Manager（2） | 出品・キャンセル・管理 |
| Buyer（1） | 出品・入札 |
| Guest（0） | 閲覧のみ |

---

## 設定値リファレンス

### config.lua


---

## トラブルシューティング

## 参考ドキュメント

- **QBCore**: https://github.com/qbcore-framework/qb-core
- **oxmysql**: https://github.com/overextended/oxmysql
- **okokBanking**: 公式ドキュメント参照
- **Vue.js 3**: https://vuejs.org
- **Bootstrap 5**: https://getbootstrap.com

---

**最終更新**: 2026年8月13日  
**バージョン**: 1.0

---

## データベース自動初期化

### 概要

スクリプト起動時に以下の処理が自動実行されます：

```

### 動作詳細


### InitializeDatabase() 関数

**役割**: 6つのテーブルを自動作成

### 特徴


### 起動時のコンソール出力


### テーブル詳細


### トラブルシューティング

---

## ショップ管理画面の設置方法

### redline ジョブ グレード構成

jobs.lua の redline ジョブの グレード定義:

```lua
redline = {
    label = 'Energy RedLine',
    defaultDuty = false,
    offDutyPay = false,
    grades = {
        ['0'] = { name = '体験', payment = 30000 },
        ['1'] = { name = '正社員', payment = 60000 },
        ['2'] = { name = 'マネージャ', payment = 80000 },
        ['3'] = { name = '店長', isboss = true, payment = 100000 },
        ['4'] = { name = 'オーナー', isboss = true, payment = 100000 },
    },
}
```

### config.lua での権限設定

NS-UsedCarDealer の config.lua で、各グレードの権限を定義:


### Step 1: ショップ位置を config.lua で設定

### Step 2: ゲーム内でEキーを押す

```
手順:
1. ショップの指定位置に移動
2. Eキー を押す
3. 職業と権限が自動チェックされる
4. 条件を満たせば管理画面が開く
```

### Step 3: アクセス権限

### サーバー側処理フロー

```
クライアント
  ↓
Eキー検出
  ↓
サーバー
  ↓
職業チェック: job.name == 'redline' ?
  ├─ NG → エラー返信「redline職のみがアクセスできます」
  └─ OK ↓
グレードチェック:
  ├─ NG → エラー返信「グレード1以上のみがアクセスできます」
  └─ OK ↓
権限テーブル検索: Config.JobSettings.roles から job.grade.level に対応する定義を検索
  ├─ グレード0: 権限なし（アクセス不可）
  ├─ グレード1: 限定権限（正社員）
  ├─ グレード2: マネージャー権限（マネージャ）
  ├─ グレード3: 全権限（店長）
  └─ グレード4: 全権限（オーナー）
  ↓
プレイヤー情報を構築
  - citizenid
  - firstname, lastname
  - jobLabel (jobs.lua の name)
  - jobGrade (jobs.lua の grade level)
  - jobGradeLabel (jobs.lua の grade name)
  ↓
TriggerClientEvent('usedcar:showManagementPanel', source, data)
  ↓
クライアント
  ↓
SetNuiFocus(true, true)
  ↓
NUI表示: 管理画面（7タブ）
  ├─ 📊 Dashboard（全権限対象）
  ├─ 🏷️ Auctions（全権限対象）
  ├─ 💰 Sales（全権限対象）
  ├─ 📝 BidHistory（全権限対象）
  ├─ 🏢 Company（マネージャ以上）
  ├─ ⚙️ Settings（店長/オーナーのみ）
  └─ 👥 Permissions（オーナーのみ）
```

### 権限テーブル詳細

### 実装コード箇所



## 実装済み機能との対応

### 構想案 → 実装コードの対応表

| 構想案の要件 | 実装ファイル | 対応コード |
|-----------|-----------|---------|
| **柔軟な出品期間（1～14日）** | sv-main.lua | イベント内でバリデーション |
| | config.lua | 
| | config.lua | 
| | app.js |:max="auctionDurationMax">` |
| **カスタム価格サポート（上限1.5倍）** | sv-main.lua | `CalculateAuctionPrices(vehicleModel, customData)` 関数 |
| | config.lua | `Config.PriceCalculation.customizationMaxMultiplier = 1.5` |
| | app.js | `auctionStartingAmount` 入力ボックス |
| **職業制限（redlineのみ）** | sv-main.lua | `CanDeliverVehicle(source)` 関数 |
| | config.lua | `Config.JobSettings.vehicleDeliveryJobs = {'redline'}` |
| | cl-main.lua | Eキー検出時にサーバーへ送信 |
| **70/30配分（デュアル所有）** | sv-main.lua | `ProcessInstantSale(vehicleId, vehicleModel, ownerCitizenid, customData)` |
| | config.lua | `Config.CompanySettings.instantSalePercentage = 0.70` |
| | run-usedcar.sql | `seller_type`, `original_owner_citizenid`, `company_payout_on_export` カラム |
| **会社資金の自動入金** | sv-main.lua | `ExportVehicle(vehicleId, exportedByCitizenid)` 関数 |
| | sv-main.lua | `exports['okokBanking']:AddMoney('redline', amount)` |
| **会社車両のオークション** | sv-main.lua | `usedcar:publishCompanyVehicle` イベント |
| | sv-main.lua | `GetCompanyOwnedVehicles()` 関数 |
| | app.js | ManagementPanel コンポーネント内 Company タブ |
| **自動決済処理** | sv-main.lua | `CheckExpiredAuctions()` スレッド（60秒ごと） |
| | sv-main.lua | `ProcessSale()` / `ProcessFallenThrough()` 関数 |
| **管理画面（7タブ）** | app.js | ManagementPanel コンポーネント |
| | web/dist/ | Dashboard/Auctions/Sales/BidHistory/Company/Settings/Permissions |
| **SMS通知** | sv-main.lua | `TriggerEvent('LBphone:addMessage', ...)` |
| | config.lua | デフォルトメッセージテンプレート |

### 実装の変更履歴

**Phase 1: 基本システム**
- オークション機能
- 即時販売機能
- 管理画面

**Phase 2: 柔軟性向上**
- 出品期間を固定オプション → 数値入力に変更（1～14日）
- バリデーション強化

**Phase 3: カスタマイズ対応**
- カスタム価格入力の実装
- 上限チェック（1.5倍）の導入

**Phase 4: ビジネスロジック強化**
- 職業制限（redline のみ）
- デュアル所有モデル（70/30配分）
- 会社資金の自動管理

**Phase 5: 完全なシステム統合**
- 会社車両の管理・出品機能
- SMS通知の完全実装
- 自動決済処理の最適化
