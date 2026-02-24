------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（円筒・組立）
-- 　　英名（実名）：ZV_C_U230D
--                                   2014/06/26(Thu) 10:46:37
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U230D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U230D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    FUNCTION_ ,                                                             -- 工程コード
    LINE ,                                                                  -- ラインコード
    NVL( TYPE_SEQ, 0) AS TYPE_SEQ ,                                         -- 品種コード順序
    PROD_DATE ,                                                             -- 生産日
    ITEM_TYPE ,                                                             -- 品種
    CUS_BUY_LOC ,                                                           -- 顧客品目番号
    CUS_REV ,                                                               -- 顧客品目版数
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    DESTINATION ,                                                           -- 仕向地
    SERIAL ,                                                                -- シリアルNo
    NVL( ACT_QTY, 0) AS ACT_QTY ,                                           -- 実績数量
    NVL( ISSUE_QTY, 0) AS ISSUE_QTY ,                                       -- 出庫数
    NVL( OH_QTY, 0) AS OH_QTY ,                                             -- 現在庫数量
    AUTH_NAME ,                                                             -- 発行者名
    CONF_NAME ,                                                             -- 確認者名
    NVL( OTHER_QTY01, 0) AS OTHER_QTY01 ,                                   -- その他数量01
    NVL( OTHER_QTY02, 0) AS OTHER_QTY02 ,                                   -- その他数量02
    NVL( OTHER_QTY03, 0) AS OTHER_QTY03 ,                                   -- その他数量03
    NVL( OTHER_QTY04, 0) AS OTHER_QTY04 ,                                   -- その他数量04
    NVL( OTHER_QTY05, 0) AS OTHER_QTY05 ,                                   -- その他数量05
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
  FROM C_U230D
;

