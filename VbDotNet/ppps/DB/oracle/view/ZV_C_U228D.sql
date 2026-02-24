------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（円筒：単セル機）
-- 　　英名（実名）：ZV_C_U228D
--                                   2015/09/17(Thu) 13:41:15
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U228D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U228D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( ITEM_TYPE_SEQ, 0) AS ITEM_TYPE_SEQ ,                               -- 品種順序
    RANK ,                                                                  -- ランク
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    M_ITEM ,                                                                -- モジュール品目
    M_REVISION ,                                                            -- モジュール版数
    NVL( INSTOCK_QTY, 0) AS INSTOCK_QTY ,                                   -- 入荷数
    NVL( TRANS_QTY, 0) AS TRANS_QTY ,                                       -- 振替
    NVL( INJECT_QTY, 0) AS INJECT_QTY ,                                     -- 投入数
    NVL( ACT_QTY, 0) AS ACT_QTY ,                                           -- 実績数量（セル）
    NVL( M_ACT_QTY, 0) AS M_ACT_QTY ,                                       -- 実績数量（モジュール）
    NVL( COMP_QTY, 0) AS COMP_QTY ,                                         -- 生産完了数量
    NVL( RET_QTY01, 0) AS RET_QTY01 ,                                       -- 返品数01
    NVL( RET_QTY02, 0) AS RET_QTY02 ,                                       -- 返品数02
    NVL( RET_QTY03, 0) AS RET_QTY03 ,                                       -- 返品数03
    NVL( RET_QTY04, 0) AS RET_QTY04 ,                                       -- 返品数04
    NVL( RET_QTY05, 0) AS RET_QTY05 ,                                       -- 返品数05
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
  FROM C_U228D
;

