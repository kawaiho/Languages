------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報不良情報（円筒：単セル機）
-- 　　英名（実名）：ZV_C_U268D
--                                   2015/01/09(Fri) 13:19:25
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U268D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U268D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( ITEM_TYPE_SEQ, 0) AS ITEM_TYPE_SEQ ,                               -- 品種順序
    BOUND_UNIT ,                                                            -- 拘束単位
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    NVL( DEFECT_QTY01, 0) AS DEFECT_QTY01 ,                                 -- 不良内容01
    NVL( DEFECT_QTY02, 0) AS DEFECT_QTY02 ,                                 -- 不良内容02
    NVL( DEFECT_QTY03, 0) AS DEFECT_QTY03 ,                                 -- 不良内容03
    NVL( DEFECT_QTY04, 0) AS DEFECT_QTY04 ,                                 -- 不良内容04
    NVL( DEFECT_QTY05, 0) AS DEFECT_QTY05 ,                                 -- 不良内容05
    NVL( DEFECT_QTY06, 0) AS DEFECT_QTY06 ,                                 -- 不良内容06
    NVL( DEFECT_QTY07, 0) AS DEFECT_QTY07 ,                                 -- 不良内容07
    NVL( DEFECT_QTY08, 0) AS DEFECT_QTY08 ,                                 -- 不良内容08
    NVL( DEFECT_QTY09, 0) AS DEFECT_QTY09 ,                                 -- 不良内容09
    NVL( DEFECT_QTY10, 0) AS DEFECT_QTY10 ,                                 -- 不良内容10
    NVL( DEFECT_QTY11, 0) AS DEFECT_QTY11 ,                                 -- 不良内容11
    NVL( DEFECT_QTY12, 0) AS DEFECT_QTY12 ,                                 -- 不良内容12
    NVL( DEFECT_QTY13, 0) AS DEFECT_QTY13 ,                                 -- 不良内容13
    NVL( DEFECT_QTY14, 0) AS DEFECT_QTY14 ,                                 -- 不良内容14
    NVL( DEFECT_QTY15, 0) AS DEFECT_QTY15 ,                                 -- 不良内容15
    NVL( DEFECT_QTY16, 0) AS DEFECT_QTY16 ,                                 -- 不良内容16
    NVL( DEFECT_QTY17, 0) AS DEFECT_QTY17 ,                                 -- 不良内容17
    NVL( DEFECT_QTY18, 0) AS DEFECT_QTY18 ,                                 -- 不良内容18
    NVL( DEFECT_QTY19, 0) AS DEFECT_QTY19 ,                                 -- 不良内容19
    NVL( DEFECT_QTY20, 0) AS DEFECT_QTY20 ,                                 -- 不良内容20
    NVL( DEFECT_QTY21, 0) AS DEFECT_QTY21 ,                                 -- 不良内容21
    NVL( DEFECT_QTY22, 0) AS DEFECT_QTY22 ,                                 -- 不良内容22
    NVL( DEFECT_QTY23, 0) AS DEFECT_QTY23 ,                                 -- 不良内容23
    NVL( DEFECT_QTY24, 0) AS DEFECT_QTY24 ,                                 -- 不良内容24
    NVL( DEFECT_QTY25, 0) AS DEFECT_QTY25 ,                                 -- 不良内容25
    NVL( DEFECT_QTY26, 0) AS DEFECT_QTY26 ,                                 -- 不良内容26
    NVL( DEFECT_QTY27, 0) AS DEFECT_QTY27 ,                                 -- 不良内容27
    NVL( DEFECT_QTY28, 0) AS DEFECT_QTY28 ,                                 -- 不良内容28
    NVL( DEFECT_QTY29, 0) AS DEFECT_QTY29 ,                                 -- 不良内容29
    NVL( DEFECT_QTY30, 0) AS DEFECT_QTY30 ,                                 -- 不良内容30
    NVL( DEFECT_QTY31, 0) AS DEFECT_QTY31 ,                                 -- 不良内容31
    NVL( DEFECT_QTY32, 0) AS DEFECT_QTY32 ,                                 -- 不良内容32
    NVL( DEFECT_QTY33, 0) AS DEFECT_QTY33 ,                                 -- 不良内容33
    NVL( DEFECT_QTY34, 0) AS DEFECT_QTY34 ,                                 -- 不良内容34
    NVL( DEFECT_QTY35, 0) AS DEFECT_QTY35 ,                                 -- 不良内容35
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
  FROM C_U268D
;

