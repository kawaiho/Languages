------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（組立・S・電槽目視検査・2.7）
-- 　　英名（実名）：ZV_C_U210D
--                                   2014/05/21(Wed) 15:13:45
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U210D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U210D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ZONE_CD ,                                                               -- ゾーンコード
    RTG_LINE ,                                                              -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( ITEM_TYPE_SEQ, 0) AS ITEM_TYPE_SEQ ,                               -- 品種順序
    KIND ,                                                                  -- 種類
    NVL( TOTAL_QTY01, 0) AS TOTAL_QTY01 ,                                   -- 総生産数01
    NVL( TOTAL_QTY02, 0) AS TOTAL_QTY02 ,                                   -- 総生産数02
    NVL( TOTAL_QTY03, 0) AS TOTAL_QTY03 ,                                   -- 総生産数03
    NVL( TOTAL_QTY04, 0) AS TOTAL_QTY04 ,                                   -- 総生産数04
    NVL( TOTAL_QTY05, 0) AS TOTAL_QTY05 ,                                   -- 総生産数05
    NVL( DEF_DTL_VENT_QTY01, 0) AS DEF_DTL_VENT_QTY01 ,                     -- 不良詳細-液口01
    NVL( DEF_DTL_VENT_QTY02, 0) AS DEF_DTL_VENT_QTY02 ,                     -- 不良詳細-液口02
    NVL( DEF_DTL_VENT_QTY03, 0) AS DEF_DTL_VENT_QTY03 ,                     -- 不良詳細-液口03
    NVL( DEF_DTL_VENT_QTY04, 0) AS DEF_DTL_VENT_QTY04 ,                     -- 不良詳細-液口04
    NVL( DEF_DTL_VENT_QTY05, 0) AS DEF_DTL_VENT_QTY05 ,                     -- 不良詳細-液口05
    NVL( DEF_DTL_VENT_QTY06, 0) AS DEF_DTL_VENT_QTY06 ,                     -- 不良詳細-液口06
    NVL( DEF_DTL_VENT_QTY07, 0) AS DEF_DTL_VENT_QTY07 ,                     -- 不良詳細-液口07
    NVL( DEF_DTL_VENT_QTY08, 0) AS DEF_DTL_VENT_QTY08 ,                     -- 不良詳細-液口08
    NVL( DEF_DTL_VENT_QTY09, 0) AS DEF_DTL_VENT_QTY09 ,                     -- 不良詳細-液口09
    NVL( DEF_DTL_VENT_QTY10, 0) AS DEF_DTL_VENT_QTY10 ,                     -- 不良詳細-液口10
    NVL( DEF_DTL_VENT_QTY11, 0) AS DEF_DTL_VENT_QTY11 ,                     -- 不良詳細-液口11
    NVL( DEF_DTL_VENT_QTY12, 0) AS DEF_DTL_VENT_QTY12 ,                     -- 不良詳細-液口12
    NVL( DEF_DTL_VENT_QTY13, 0) AS DEF_DTL_VENT_QTY13 ,                     -- 不良詳細-液口13
    NVL( DEF_DTL_VENT_QTY14, 0) AS DEF_DTL_VENT_QTY14 ,                     -- 不良詳細-液口14
    NVL( DEF_DTL_VENT_QTY15, 0) AS DEF_DTL_VENT_QTY15 ,                     -- 不良詳細-液口15
    NVL( DEF_DTL_POSI_GKT_QTY01, 0) AS DEF_DTL_POSI_GKT_QTY01 ,             -- 不良詳細-正極01
    NVL( DEF_DTL_POSI_GKT_QTY02, 0) AS DEF_DTL_POSI_GKT_QTY02 ,             -- 不良詳細-正極02
    NVL( DEF_DTL_POSI_GKT_QTY03, 0) AS DEF_DTL_POSI_GKT_QTY03 ,             -- 不良詳細-正極03
    NVL( DEF_DTL_POSI_GKT_QTY04, 0) AS DEF_DTL_POSI_GKT_QTY04 ,             -- 不良詳細-正極04
    NVL( DEF_DTL_POSI_GKT_QTY05, 0) AS DEF_DTL_POSI_GKT_QTY05 ,             -- 不良詳細-正極05
    NVL( DEF_DTL_POSI_GKT_QTY06, 0) AS DEF_DTL_POSI_GKT_QTY06 ,             -- 不良詳細-正極06
    NVL( DEF_DTL_POSI_GKT_QTY07, 0) AS DEF_DTL_POSI_GKT_QTY07 ,             -- 不良詳細-正極07
    NVL( DEF_DTL_POSI_GKT_QTY08, 0) AS DEF_DTL_POSI_GKT_QTY08 ,             -- 不良詳細-正極08
    NVL( DEF_DTL_POSI_GKT_QTY09, 0) AS DEF_DTL_POSI_GKT_QTY09 ,             -- 不良詳細-正極09
    NVL( DEF_DTL_POSI_GKT_QTY10, 0) AS DEF_DTL_POSI_GKT_QTY10 ,             -- 不良詳細-正極10
    NVL( DEF_DTL_POSI_GKT_QTY11, 0) AS DEF_DTL_POSI_GKT_QTY11 ,             -- 不良詳細-正極11
    NVL( DEF_DTL_POSI_GKT_QTY12, 0) AS DEF_DTL_POSI_GKT_QTY12 ,             -- 不良詳細-正極12
    NVL( DEF_DTL_POSI_GKT_QTY13, 0) AS DEF_DTL_POSI_GKT_QTY13 ,             -- 不良詳細-正極13
    NVL( DEF_DTL_POSI_GKT_QTY14, 0) AS DEF_DTL_POSI_GKT_QTY14 ,             -- 不良詳細-正極14
    NVL( DEF_DTL_POSI_GKT_QTY15, 0) AS DEF_DTL_POSI_GKT_QTY15 ,             -- 不良詳細-正極15
    NVL( DEF_DTL_BTRY_QTY01, 0) AS DEF_DTL_BTRY_QTY01 ,                     -- 不良詳細-電槽01
    NVL( DEF_DTL_BTRY_QTY02, 0) AS DEF_DTL_BTRY_QTY02 ,                     -- 不良詳細-電槽02
    NVL( DEF_DTL_BTRY_QTY03, 0) AS DEF_DTL_BTRY_QTY03 ,                     -- 不良詳細-電槽03
    NVL( DEF_DTL_BTRY_QTY04, 0) AS DEF_DTL_BTRY_QTY04 ,                     -- 不良詳細-電槽04
    NVL( DEF_DTL_BTRY_QTY05, 0) AS DEF_DTL_BTRY_QTY05 ,                     -- 不良詳細-電槽05
    NVL( DEF_DTL_BTRY_QTY06, 0) AS DEF_DTL_BTRY_QTY06 ,                     -- 不良詳細-電槽06
    NVL( DEF_DTL_BTRY_QTY07, 0) AS DEF_DTL_BTRY_QTY07 ,                     -- 不良詳細-電槽07
    NVL( DEF_DTL_BTRY_QTY08, 0) AS DEF_DTL_BTRY_QTY08 ,                     -- 不良詳細-電槽08
    NVL( DEF_DTL_BTRY_QTY09, 0) AS DEF_DTL_BTRY_QTY09 ,                     -- 不良詳細-電槽09
    NVL( DEF_DTL_BTRY_QTY10, 0) AS DEF_DTL_BTRY_QTY10 ,                     -- 不良詳細-電槽10
    NVL( DEF_DTL_BTRY_QTY11, 0) AS DEF_DTL_BTRY_QTY11 ,                     -- 不良詳細-電槽11
    NVL( DEF_DTL_BTRY_QTY12, 0) AS DEF_DTL_BTRY_QTY12 ,                     -- 不良詳細-電槽12
    NVL( DEF_DTL_BTRY_QTY13, 0) AS DEF_DTL_BTRY_QTY13 ,                     -- 不良詳細-電槽13
    NVL( DEF_DTL_BTRY_QTY14, 0) AS DEF_DTL_BTRY_QTY14 ,                     -- 不良詳細-電槽14
    NVL( DEF_DTL_BTRY_QTY15, 0) AS DEF_DTL_BTRY_QTY15 ,                     -- 不良詳細-電槽15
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
  FROM C_U210D
;

