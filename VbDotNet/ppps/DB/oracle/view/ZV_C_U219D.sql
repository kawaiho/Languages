------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報入出庫情報（充放電）
-- 　　英名（実名）：ZV_C_U219D
--                                   2014/05/21(Wed) 15:13:52
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U219D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U219D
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
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    NVL( INV_QTY, 0) AS INV_QTY ,                                           -- 在庫数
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
    NVL( DEL_QTY_PER_UM, 0) AS DEL_QTY_PER_UM ,                             -- 単位当り引渡し数量
    NVL( MOVE_QTY01, 0) AS MOVE_QTY01 ,                                     -- ライン間移動数量01
    NVL( MOVE_QTY02, 0) AS MOVE_QTY02 ,                                     -- ライン間移動数量02
    NVL( MOVE_QTY03, 0) AS MOVE_QTY03 ,                                     -- ライン間移動数量03
    NVL( MOVE_QTY04, 0) AS MOVE_QTY04 ,                                     -- ライン間移動数量04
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
  FROM C_U219D
;

