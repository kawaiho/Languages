------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（源泉-練合）
-- 　　英名（実名）：ZV_C_U205D
--                                   2014/05/21(Wed) 15:13:40
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U205D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U205D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    NVL( OPE_SEQ, 0) AS OPE_SEQ ,                                           -- 工程コード順序
    PROD_DATE ,                                                             -- 生産日
    FUNCTION_ ,                                                             -- 工程コード
    APPR01 ,                                                                -- 承認者01
    APPR02 ,                                                                -- 承認者02
    APPR03 ,                                                                -- 承認者03
    APPR04 ,                                                                -- 承認者04
    APPR05 ,                                                                -- 承認者05
    APPR06 ,                                                                -- 承認者06
    APPR07 ,                                                                -- 承認者07
    APPR08 ,                                                                -- 承認者08
    APPR09 ,                                                                -- 承認者09
    APPR10 ,                                                                -- 承認者10
    NVL( MAT_DEF_QTY01, 0) AS MAT_DEF_QTY01 ,                               -- 材料不良数量01
    NVL( MAT_DEF_QTY02, 0) AS MAT_DEF_QTY02 ,                               -- 材料不良数量02
    NVL( MAT_DEF_QTY03, 0) AS MAT_DEF_QTY03 ,                               -- 材料不良数量03
    NVL( MAT_DEF_QTY04, 0) AS MAT_DEF_QTY04 ,                               -- 材料不良数量04
    NVL( MAT_DEF_QTY05, 0) AS MAT_DEF_QTY05 ,                               -- 材料不良数量05
    NVL( MAT_DEF_QTY06, 0) AS MAT_DEF_QTY06 ,                               -- 材料不良数量06
    NVL( MAT_DEF_QTY07, 0) AS MAT_DEF_QTY07 ,                               -- 材料不良数量07
    NVL( MAT_DEF_QTY08, 0) AS MAT_DEF_QTY08 ,                               -- 材料不良数量08
    NVL( MAT_DEF_QTY09, 0) AS MAT_DEF_QTY09 ,                               -- 材料不良数量09
    NVL( MAT_DEF_QTY10, 0) AS MAT_DEF_QTY10 ,                               -- 材料不良数量10
    NVL( MAT_DEF_QTY11, 0) AS MAT_DEF_QTY11 ,                               -- 材料不良数量11
    NVL( MAT_DEF_QTY12, 0) AS MAT_DEF_QTY12 ,                               -- 材料不良数量12
    NVL( MAT_DEF_QTY13, 0) AS MAT_DEF_QTY13 ,                               -- 材料不良数量13
    NVL( MAT_DEF_QTY14, 0) AS MAT_DEF_QTY14 ,                               -- 材料不良数量14
    NVL( MAT_DEF_QTY15, 0) AS MAT_DEF_QTY15 ,                               -- 材料不良数量15
    NVL( MAT_DEF_QTY16, 0) AS MAT_DEF_QTY16 ,                               -- 材料不良数量16
    NVL( MAT_DEF_QTY17, 0) AS MAT_DEF_QTY17 ,                               -- 材料不良数量17
    NVL( MAT_DEF_QTY18, 0) AS MAT_DEF_QTY18 ,                               -- 材料不良数量18
    NVL( MAT_DEF_QTY19, 0) AS MAT_DEF_QTY19 ,                               -- 材料不良数量19
    NVL( MAT_DEF_QTY20, 0) AS MAT_DEF_QTY20 ,                               -- 材料不良数量20
    NVL( MAT_DEF_QTY21, 0) AS MAT_DEF_QTY21 ,                               -- 材料不良数量21
    NVL( MAT_DEF_QTY22, 0) AS MAT_DEF_QTY22 ,                               -- 材料不良数量22
    NVL( MAT_DEF_QTY23, 0) AS MAT_DEF_QTY23 ,                               -- 材料不良数量23
    NVL( MAT_DEF_QTY24, 0) AS MAT_DEF_QTY24 ,                               -- 材料不良数量24
    NVL( MAT_DEF_QTY25, 0) AS MAT_DEF_QTY25 ,                               -- 材料不良数量25
    NVL( MAT_DEF_QTY26, 0) AS MAT_DEF_QTY26 ,                               -- 材料不良数量26
    NVL( MAT_DEF_QTY27, 0) AS MAT_DEF_QTY27 ,                               -- 材料不良数量27
    NVL( MAT_DEF_QTY28, 0) AS MAT_DEF_QTY28 ,                               -- 材料不良数量28
    NVL( MAT_DEF_QTY29, 0) AS MAT_DEF_QTY29 ,                               -- 材料不良数量29
    NVL( MAT_DEF_QTY30, 0) AS MAT_DEF_QTY30 ,                               -- 材料不良数量30
    NVL( MAT_LOSS_QTY01, 0) AS MAT_LOSS_QTY01 ,                             -- 材料ロス数量01
    NVL( MAT_LOSS_QTY02, 0) AS MAT_LOSS_QTY02 ,                             -- 材料ロス数量02
    NVL( MAT_LOSS_QTY03, 0) AS MAT_LOSS_QTY03 ,                             -- 材料ロス数量03
    NVL( MAT_LOSS_QTY04, 0) AS MAT_LOSS_QTY04 ,                             -- 材料ロス数量04
    NVL( MAT_LOSS_QTY05, 0) AS MAT_LOSS_QTY05 ,                             -- 材料ロス数量05
    NVL( MAT_LOSS_QTY06, 0) AS MAT_LOSS_QTY06 ,                             -- 材料ロス数量06
    NVL( MAT_LOSS_QTY07, 0) AS MAT_LOSS_QTY07 ,                             -- 材料ロス数量07
    NVL( MAT_LOSS_QTY08, 0) AS MAT_LOSS_QTY08 ,                             -- 材料ロス数量08
    NVL( MAT_LOSS_QTY09, 0) AS MAT_LOSS_QTY09 ,                             -- 材料ロス数量09
    NVL( MAT_LOSS_QTY10, 0) AS MAT_LOSS_QTY10 ,                             -- 材料ロス数量10
    NVL( MAT_LOSS_QTY11, 0) AS MAT_LOSS_QTY11 ,                             -- 材料ロス数量11
    NVL( MAT_LOSS_QTY12, 0) AS MAT_LOSS_QTY12 ,                             -- 材料ロス数量12
    NVL( MAT_LOSS_QTY13, 0) AS MAT_LOSS_QTY13 ,                             -- 材料ロス数量13
    NVL( MAT_LOSS_QTY14, 0) AS MAT_LOSS_QTY14 ,                             -- 材料ロス数量14
    NVL( MAT_LOSS_QTY15, 0) AS MAT_LOSS_QTY15 ,                             -- 材料ロス数量15
    NVL( MAT_LOSS_QTY16, 0) AS MAT_LOSS_QTY16 ,                             -- 材料ロス数量16
    NVL( MAT_LOSS_QTY17, 0) AS MAT_LOSS_QTY17 ,                             -- 材料ロス数量17
    NVL( MAT_LOSS_QTY18, 0) AS MAT_LOSS_QTY18 ,                             -- 材料ロス数量18
    NVL( MAT_LOSS_QTY19, 0) AS MAT_LOSS_QTY19 ,                             -- 材料ロス数量19
    NVL( MAT_LOSS_QTY20, 0) AS MAT_LOSS_QTY20 ,                             -- 材料ロス数量20
    NVL( MAT_LOSS_QTY21, 0) AS MAT_LOSS_QTY21 ,                             -- 材料ロス数量21
    NVL( MAT_LOSS_QTY22, 0) AS MAT_LOSS_QTY22 ,                             -- 材料ロス数量22
    NVL( MAT_LOSS_QTY23, 0) AS MAT_LOSS_QTY23 ,                             -- 材料ロス数量23
    NVL( MAT_LOSS_QTY24, 0) AS MAT_LOSS_QTY24 ,                             -- 材料ロス数量24
    NVL( MAT_LOSS_QTY25, 0) AS MAT_LOSS_QTY25 ,                             -- 材料ロス数量25
    NVL( MAT_LOSS_QTY26, 0) AS MAT_LOSS_QTY26 ,                             -- 材料ロス数量26
    NVL( MAT_LOSS_QTY27, 0) AS MAT_LOSS_QTY27 ,                             -- 材料ロス数量27
    NVL( MAT_LOSS_QTY28, 0) AS MAT_LOSS_QTY28 ,                             -- 材料ロス数量28
    NVL( MAT_LOSS_QTY29, 0) AS MAT_LOSS_QTY29 ,                             -- 材料ロス数量29
    NVL( MAT_LOSS_QTY30, 0) AS MAT_LOSS_QTY30 ,                             -- 材料ロス数量30
    LINK_FLG ,                                                              -- 連携フラグ
    TIGHTENED_FLG ,                                                         -- 月締フラグ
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
  FROM C_U205D
;

