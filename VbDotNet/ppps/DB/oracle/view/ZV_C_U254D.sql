------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報(組立・電解液)
-- 　　英名（実名）：ZV_C_U254D
--                                   2015/09/17(Thu) 13:41:16
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U254D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U254D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ZONE_CD ,                                                               -- ゾーンコード
    PROD_DATE ,                                                             -- 生産日
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    NVL( ACT_QTY01, 0) AS ACT_QTY01 ,                                       -- 実績数量01
    NVL( ACT_QTY02, 0) AS ACT_QTY02 ,                                       -- 実績数量02
    NVL( ACT_QTY03, 0) AS ACT_QTY03 ,                                       -- 実績数量03
    NVL( ACT_QTY04, 0) AS ACT_QTY04 ,                                       -- 実績数量04
    NVL( ACT_QTY05, 0) AS ACT_QTY05 ,                                       -- 実績数量05
    NVL( ACT_QTY06, 0) AS ACT_QTY06 ,                                       -- 実績数量06
    NVL( ACT_QTY07, 0) AS ACT_QTY07 ,                                       -- 実績数量07
    NVL( ACT_QTY08, 0) AS ACT_QTY08 ,                                       -- 実績数量08
    NVL( ACT_QTY09, 0) AS ACT_QTY09 ,                                       -- 実績数量09
    NVL( ACT_QTY10, 0) AS ACT_QTY10 ,                                       -- 実績数量10
    NVL( ISSUE_QTY01, 0) AS ISSUE_QTY01 ,                                   -- 出庫数量01
    NVL( ISSUE_QTY02, 0) AS ISSUE_QTY02 ,                                   -- 出庫数量02
    NVL( ISSUE_QTY03, 0) AS ISSUE_QTY03 ,                                   -- 出庫数量03
    NVL( ISSUE_QTY04, 0) AS ISSUE_QTY04 ,                                   -- 出庫数量04
    NVL( ISSUE_QTY05, 0) AS ISSUE_QTY05 ,                                   -- 出庫数量05
    NVL( TRANS_QTY01, 0) AS TRANS_QTY01 ,                                   -- 振替数量01
    NVL( TRANS_QTY02, 0) AS TRANS_QTY02 ,                                   -- 振替数量02
    NVL( TRANS_QTY03, 0) AS TRANS_QTY03 ,                                   -- 振替数量03
    NVL( TRANS_QTY04, 0) AS TRANS_QTY04 ,                                   -- 振替数量04
    NVL( TRANS_QTY05, 0) AS TRANS_QTY05 ,                                   -- 振替数量05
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
  FROM C_U254D
;

