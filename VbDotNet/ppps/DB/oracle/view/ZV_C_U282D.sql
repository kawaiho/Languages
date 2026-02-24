------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報(円筒・リビルト)
-- 　　英名（実名）：ZV_C_U282D
--                                   2015/06/01(Mon) 08:57:13
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U282D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U282D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ZONE_CD ,                                                               -- ゾーンコード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( SEQ, 0) AS SEQ ,                                                   -- 順序
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    ITEM_MEMO ,                                                             -- 品番メモ
    ITEM_DESC ,                                                             -- 品名
    NVL( INV_QTY01, 0) AS INV_QTY01 ,                                       -- 在庫数量01
    NVL( INV_QTY02, 0) AS INV_QTY02 ,                                       -- 在庫数量02
    NVL( INV_QTY03, 0) AS INV_QTY03 ,                                       -- 在庫数量03
    NVL( INV_QTY04, 0) AS INV_QTY04 ,                                       -- 在庫数量04
    NVL( INV_QTY05, 0) AS INV_QTY05 ,                                       -- 在庫数量05
    NVL( INV_QTY06, 0) AS INV_QTY06 ,                                       -- 在庫数量06
    NVL( INV_QTY07, 0) AS INV_QTY07 ,                                       -- 在庫数量07
    NVL( INV_QTY08, 0) AS INV_QTY08 ,                                       -- 在庫数量08
    NVL( INV_QTY09, 0) AS INV_QTY09 ,                                       -- 在庫数量09
    NVL( INV_QTY10, 0) AS INV_QTY10 ,                                       -- 在庫数量10
    NVL( INV_QTY11, 0) AS INV_QTY11 ,                                       -- 在庫数量11
    NVL( INV_QTY12, 0) AS INV_QTY12 ,                                       -- 在庫数量12
    NVL( INV_QTY13, 0) AS INV_QTY13 ,                                       -- 在庫数量13
    NVL( INV_QTY14, 0) AS INV_QTY14 ,                                       -- 在庫数量14
    NVL( INV_QTY15, 0) AS INV_QTY15 ,                                       -- 在庫数量15
    NVL( INV_QTY16, 0) AS INV_QTY16 ,                                       -- 在庫数量16
    NVL( INV_QTY17, 0) AS INV_QTY17 ,                                       -- 在庫数量17
    NVL( INV_QTY18, 0) AS INV_QTY18 ,                                       -- 在庫数量18
    NVL( INV_QTY19, 0) AS INV_QTY19 ,                                       -- 在庫数量19
    NVL( INV_QTY20, 0) AS INV_QTY20 ,                                       -- 在庫数量20
    NVL( IN_OUT_QTY01, 0) AS IN_OUT_QTY01 ,                                 -- 入出庫数01
    NVL( IN_OUT_QTY02, 0) AS IN_OUT_QTY02 ,                                 -- 入出庫数02
    NVL( IN_OUT_QTY03, 0) AS IN_OUT_QTY03 ,                                 -- 入出庫数03
    NVL( IN_OUT_QTY04, 0) AS IN_OUT_QTY04 ,                                 -- 入出庫数04
    NVL( IN_OUT_QTY05, 0) AS IN_OUT_QTY05 ,                                 -- 入出庫数05
    NVL( IN_OUT_QTY06, 0) AS IN_OUT_QTY06 ,                                 -- 入出庫数06
    NVL( IN_OUT_QTY07, 0) AS IN_OUT_QTY07 ,                                 -- 入出庫数07
    NVL( IN_OUT_QTY08, 0) AS IN_OUT_QTY08 ,                                 -- 入出庫数08
    NVL( IN_OUT_QTY09, 0) AS IN_OUT_QTY09 ,                                 -- 入出庫数09
    NVL( IN_OUT_QTY10, 0) AS IN_OUT_QTY10 ,                                 -- 入出庫数10
    NVL( IN_OUT_QTY11, 0) AS IN_OUT_QTY11 ,                                 -- 入出庫数11
    NVL( IN_OUT_QTY12, 0) AS IN_OUT_QTY12 ,                                 -- 入出庫数12
    NVL( IN_OUT_QTY13, 0) AS IN_OUT_QTY13 ,                                 -- 入出庫数13
    NVL( IN_OUT_QTY14, 0) AS IN_OUT_QTY14 ,                                 -- 入出庫数14
    NVL( IN_OUT_QTY15, 0) AS IN_OUT_QTY15 ,                                 -- 入出庫数15
    NVL( IN_OUT_QTY16, 0) AS IN_OUT_QTY16 ,                                 -- 入出庫数16
    NVL( IN_OUT_QTY17, 0) AS IN_OUT_QTY17 ,                                 -- 入出庫数17
    NVL( IN_OUT_QTY18, 0) AS IN_OUT_QTY18 ,                                 -- 入出庫数18
    NVL( IN_OUT_QTY19, 0) AS IN_OUT_QTY19 ,                                 -- 入出庫数19
    NVL( IN_OUT_QTY20, 0) AS IN_OUT_QTY20 ,                                 -- 入出庫数20
    NVL( LOSS_QTY01, 0) AS LOSS_QTY01 ,                                     -- 廃棄数量01
    NVL( LOSS_QTY02, 0) AS LOSS_QTY02 ,                                     -- 廃棄数量02
    NVL( LOSS_QTY03, 0) AS LOSS_QTY03 ,                                     -- 廃棄数量03
    NVL( LOSS_QTY04, 0) AS LOSS_QTY04 ,                                     -- 廃棄数量04
    NVL( LOSS_QTY05, 0) AS LOSS_QTY05 ,                                     -- 廃棄数量05
    USER_ALPHA1 ,                                                           -- ユーザ英字１
    USER_ALPHA2 ,                                                           -- ユーザ英字２
    USER_ALPHA3 ,                                                           -- ユーザ英字３
    NVL( USER_NUM1, 0) AS USER_NUM1 ,                                       -- ユーザ数字１
    NVL( USER_NUM2, 0) AS USER_NUM2 ,                                       -- ユーザ数字２
    NVL( USER_NUM3, 0) AS USER_NUM3 ,                                       -- ユーザ数字３
    USER_DATE ,                                                             -- ユーザ日付
    USER_TIME ,                                                             -- ユーザ時間
    LOCK_DATE ,                                                             -- タイムスタンプ日付
    LOCK_TIME ,                                                             -- タイムスタンプ時刻
    INSERT_DTM ,                                                            -- データ登録日時
    INSERT_PROGRAM ,                                                        -- データ登録元プログラム
    INSERT_ID ,                                                             -- データ登録元リソース
    UPDATE_DTM ,                                                            -- データ更新日時
    UPDATE_PROGRAM ,                                                        -- データ更新元プログラム
    UPDATE_ID ,                                                             -- データ更新元リソース
    DBS_STATUS ,                                                            -- DBSステータス
    DBS_CREATE_USER ,                                                       -- DBS登録ユーザ
    DBS_CREATE_DATE ,                                                       -- DBS登録日時
    DBS_UPDATE_USER ,                                                       -- DBS更新ユーザ
    DBS_UPDATE_DATE                                                         -- DBS更新日時
  FROM C_U282D
;

