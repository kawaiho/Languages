------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（充放電）
-- 　　英名（実名）：ZV_C_U218D
--                                   2014/05/21(Wed) 15:13:52
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U218D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U218D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    PROD_DATE ,                                                             -- 生産日
    FUNCTION_ ,                                                             -- 工程コード
    NVL( RTG_LINE_SEQ, 0) AS RTG_LINE_SEQ ,                                 -- ラインコード順序
    NVL( ITEM_TYPE_SEQ, 0) AS ITEM_TYPE_SEQ ,                               -- 品目種別順序
    NVL( CAR_SEQ, 0) AS CAR_SEQ ,                                           -- 車種コード順序
    RTG_LINE ,                                                              -- ラインコード
    ITEM_TYPE ,                                                             -- 品目種別
    CAR ,                                                                   -- 車種コード
    ITEM ,                                                                  -- 品目番号
    REVISION ,                                                              -- 版数
    NVL( ACT_QTY01, 0) AS ACT_QTY01 ,                                       -- 実績数量01
    NVL( ACT_QTY02, 0) AS ACT_QTY02 ,                                       -- 実績数量02
    NVL( ACT_QTY03, 0) AS ACT_QTY03 ,                                       -- 実績数量03
    NVL( ACT_QTY04, 0) AS ACT_QTY04 ,                                       -- 実績数量04
    NVL( ACT_QTY05, 0) AS ACT_QTY05 ,                                       -- 実績数量05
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
  FROM C_U218D
;

