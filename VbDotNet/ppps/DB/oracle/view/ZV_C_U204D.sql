------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（源泉-負極）
-- 　　英名（実名）：ZV_C_U204D
--                                   2014/05/21(Wed) 15:13:40
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U204D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U204D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    NVL( OPE_SEQ, 0) AS OPE_SEQ ,                                           -- 工程コード順序
    PROD_DATE ,                                                             -- 生産日
    MACHINE_NUM ,                                                           -- 号機番号
    NVL( HPL_SEQ, 0) AS HPL_SEQ ,                                           -- 電池区分順序
    FUNCTION_ ,                                                             -- 工程コード
    HPL ,                                                                   -- 電池区分
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 品目版数
    TYPE_MEMO ,                                                             -- 日報記載品種
    NVL( PROD_QTY, 0) AS PROD_QTY ,                                         -- 計画数
    NVL( ISSUE_QTY, 0) AS ISSUE_QTY ,                                       -- 出庫数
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
    NVL( LOSS_QTY01, 0) AS LOSS_QTY01 ,                                     -- ロス数量01
    NVL( LOSS_QTY02, 0) AS LOSS_QTY02 ,                                     -- ロス数量02
    NVL( LOSS_QTY03, 0) AS LOSS_QTY03 ,                                     -- ロス数量03
    NVL( LOSS_QTY04, 0) AS LOSS_QTY04 ,                                     -- ロス数量04
    NVL( LOSS_QTY05, 0) AS LOSS_QTY05 ,                                     -- ロス数量05
    NVL( LOSS_QTY06, 0) AS LOSS_QTY06 ,                                     -- ロス数量06
    NVL( LOSS_QTY07, 0) AS LOSS_QTY07 ,                                     -- ロス数量07
    NVL( LOSS_QTY08, 0) AS LOSS_QTY08 ,                                     -- ロス数量08
    NVL( LOSS_QTY09, 0) AS LOSS_QTY09 ,                                     -- ロス数量09
    NVL( LOSS_QTY10, 0) AS LOSS_QTY10 ,                                     -- ロス数量10
    NVL( LOSS_QTY11, 0) AS LOSS_QTY11 ,                                     -- ロス数量11
    NVL( LOSS_QTY12, 0) AS LOSS_QTY12 ,                                     -- ロス数量12
    NVL( LOSS_QTY13, 0) AS LOSS_QTY13 ,                                     -- ロス数量13
    NVL( LOSS_QTY14, 0) AS LOSS_QTY14 ,                                     -- ロス数量14
    NVL( LOSS_QTY15, 0) AS LOSS_QTY15 ,                                     -- ロス数量15
    NVL( LOSS_QTY16, 0) AS LOSS_QTY16 ,                                     -- ロス数量16
    NVL( LOSS_QTY17, 0) AS LOSS_QTY17 ,                                     -- ロス数量17
    NVL( LOSS_QTY18, 0) AS LOSS_QTY18 ,                                     -- ロス数量18
    NVL( LOSS_QTY19, 0) AS LOSS_QTY19 ,                                     -- ロス数量19
    NVL( LOSS_QTY20, 0) AS LOSS_QTY20 ,                                     -- ロス数量20
    NVL( LOSS_QTY21, 0) AS LOSS_QTY21 ,                                     -- ロス数量21
    NVL( LOSS_QTY22, 0) AS LOSS_QTY22 ,                                     -- ロス数量22
    NVL( LOSS_QTY23, 0) AS LOSS_QTY23 ,                                     -- ロス数量23
    NVL( LOSS_QTY24, 0) AS LOSS_QTY24 ,                                     -- ロス数量24
    NVL( LOSS_QTY25, 0) AS LOSS_QTY25 ,                                     -- ロス数量25
    NVL( LOSS_QTY26, 0) AS LOSS_QTY26 ,                                     -- ロス数量26
    NVL( LOSS_QTY27, 0) AS LOSS_QTY27 ,                                     -- ロス数量27
    NVL( LOSS_QTY28, 0) AS LOSS_QTY28 ,                                     -- ロス数量28
    NVL( LOSS_QTY29, 0) AS LOSS_QTY29 ,                                     -- ロス数量29
    NVL( LOSS_QTY30, 0) AS LOSS_QTY30 ,                                     -- ロス数量30
    NVL( TRANS_QTY01, 0) AS TRANS_QTY01 ,                                   -- 振替数量01
    NVL( TRANS_QTY02, 0) AS TRANS_QTY02 ,                                   -- 振替数量02
    NVL( TRANS_QTY03, 0) AS TRANS_QTY03 ,                                   -- 振替数量03
    NVL( TRANS_QTY04, 0) AS TRANS_QTY04 ,                                   -- 振替数量04
    NVL( TRANS_QTY05, 0) AS TRANS_QTY05 ,                                   -- 振替数量05
    NVL( DEFECT_QTY01, 0) AS DEFECT_QTY01 ,                                 -- 不良数量01
    NVL( DEFECT_QTY02, 0) AS DEFECT_QTY02 ,                                 -- 不良数量02
    NVL( DEFECT_QTY03, 0) AS DEFECT_QTY03 ,                                 -- 不良数量03
    NVL( DEFECT_QTY04, 0) AS DEFECT_QTY04 ,                                 -- 不良数量04
    NVL( DEFECT_QTY05, 0) AS DEFECT_QTY05 ,                                 -- 不良数量05
    NVL( DEFECT_QTY06, 0) AS DEFECT_QTY06 ,                                 -- 不良数量06
    NVL( DEFECT_QTY07, 0) AS DEFECT_QTY07 ,                                 -- 不良数量07
    NVL( DEFECT_QTY08, 0) AS DEFECT_QTY08 ,                                 -- 不良数量08
    NVL( DEFECT_QTY09, 0) AS DEFECT_QTY09 ,                                 -- 不良数量09
    NVL( DEFECT_QTY10, 0) AS DEFECT_QTY10 ,                                 -- 不良数量10
    NVL( DEFECT_QTY11, 0) AS DEFECT_QTY11 ,                                 -- 不良数量11
    NVL( DEFECT_QTY12, 0) AS DEFECT_QTY12 ,                                 -- 不良数量12
    NVL( DEFECT_QTY13, 0) AS DEFECT_QTY13 ,                                 -- 不良数量13
    NVL( DEFECT_QTY14, 0) AS DEFECT_QTY14 ,                                 -- 不良数量14
    NVL( DEFECT_QTY15, 0) AS DEFECT_QTY15 ,                                 -- 不良数量15
    NVL( DEFECT_QTY16, 0) AS DEFECT_QTY16 ,                                 -- 不良数量16
    NVL( DEFECT_QTY17, 0) AS DEFECT_QTY17 ,                                 -- 不良数量17
    NVL( DEFECT_QTY18, 0) AS DEFECT_QTY18 ,                                 -- 不良数量18
    NVL( DEFECT_QTY19, 0) AS DEFECT_QTY19 ,                                 -- 不良数量19
    NVL( DEFECT_QTY20, 0) AS DEFECT_QTY20 ,                                 -- 不良数量20
    NVL( DEFECT_QTY21, 0) AS DEFECT_QTY21 ,                                 -- 不良数量21
    NVL( DEFECT_QTY22, 0) AS DEFECT_QTY22 ,                                 -- 不良数量22
    NVL( DEFECT_QTY23, 0) AS DEFECT_QTY23 ,                                 -- 不良数量23
    NVL( DEFECT_QTY24, 0) AS DEFECT_QTY24 ,                                 -- 不良数量24
    NVL( DEFECT_QTY25, 0) AS DEFECT_QTY25 ,                                 -- 不良数量25
    NVL( DEFECT_QTY26, 0) AS DEFECT_QTY26 ,                                 -- 不良数量26
    NVL( DEFECT_QTY27, 0) AS DEFECT_QTY27 ,                                 -- 不良数量27
    NVL( DEFECT_QTY28, 0) AS DEFECT_QTY28 ,                                 -- 不良数量28
    NVL( DEFECT_QTY29, 0) AS DEFECT_QTY29 ,                                 -- 不良数量29
    NVL( DEFECT_QTY30, 0) AS DEFECT_QTY30 ,                                 -- 不良数量30
    NVL( OTHER_QTY01, 0) AS OTHER_QTY01 ,                                   -- その他数量01
    NVL( OTHER_QTY02, 0) AS OTHER_QTY02 ,                                   -- その他数量02
    NVL( OTHER_QTY03, 0) AS OTHER_QTY03 ,                                   -- その他数量03
    NVL( OTHER_QTY04, 0) AS OTHER_QTY04 ,                                   -- その他数量04
    NVL( OTHER_QTY05, 0) AS OTHER_QTY05 ,                                   -- その他数量05
    NVL( OTHER_QTY06, 0) AS OTHER_QTY06 ,                                   -- その他数量06
    NVL( MAT_SCHED_QTY01, 0) AS MAT_SCHED_QTY01 ,                           -- 材料使用予定数01
    NVL( MAT_SCHED_QTY02, 0) AS MAT_SCHED_QTY02 ,                           -- 材料使用予定数02
    NVL( MAT_SCHED_QTY03, 0) AS MAT_SCHED_QTY03 ,                           -- 材料使用予定数03
    NVL( MAT_SCHED_QTY04, 0) AS MAT_SCHED_QTY04 ,                           -- 材料使用予定数04
    NVL( MAT_SCHED_QTY05, 0) AS MAT_SCHED_QTY05 ,                           -- 材料使用予定数05
    NVL( MAT_SCHED_QTY06, 0) AS MAT_SCHED_QTY06 ,                           -- 材料使用予定数06
    NVL( MAT_SCHED_QTY07, 0) AS MAT_SCHED_QTY07 ,                           -- 材料使用予定数07
    NVL( MAT_SCHED_QTY08, 0) AS MAT_SCHED_QTY08 ,                           -- 材料使用予定数08
    NVL( MAT_SCHED_QTY09, 0) AS MAT_SCHED_QTY09 ,                           -- 材料使用予定数09
    NVL( MAT_SCHED_QTY10, 0) AS MAT_SCHED_QTY10 ,                           -- 材料使用予定数10
    NVL( MAT_ACT_QTY01, 0) AS MAT_ACT_QTY01 ,                               -- 材料使用実績数01
    NVL( MAT_ACT_QTY02, 0) AS MAT_ACT_QTY02 ,                               -- 材料使用実績数02
    NVL( MAT_ACT_QTY03, 0) AS MAT_ACT_QTY03 ,                               -- 材料使用実績数03
    NVL( MAT_ACT_QTY04, 0) AS MAT_ACT_QTY04 ,                               -- 材料使用実績数04
    NVL( MAT_ACT_QTY05, 0) AS MAT_ACT_QTY05 ,                               -- 材料使用実績数05
    NVL( MAT_ACT_QTY06, 0) AS MAT_ACT_QTY06 ,                               -- 材料使用実績数06
    NVL( MAT_ACT_QTY07, 0) AS MAT_ACT_QTY07 ,                               -- 材料使用実績数07
    NVL( MAT_ACT_QTY08, 0) AS MAT_ACT_QTY08 ,                               -- 材料使用実績数08
    NVL( MAT_ACT_QTY09, 0) AS MAT_ACT_QTY09 ,                               -- 材料使用実績数09
    NVL( MAT_ACT_QTY10, 0) AS MAT_ACT_QTY10 ,                               -- 材料使用実績数10
    NVL( MAT_DISP_QTY01, 0) AS MAT_DISP_QTY01 ,                             -- 材料廃棄実績数01
    NVL( MAT_DISP_QTY02, 0) AS MAT_DISP_QTY02 ,                             -- 材料廃棄実績数02
    NVL( MAT_DISP_QTY03, 0) AS MAT_DISP_QTY03 ,                             -- 材料廃棄実績数03
    NVL( MAT_DISP_QTY04, 0) AS MAT_DISP_QTY04 ,                             -- 材料廃棄実績数04
    NVL( MAT_DISP_QTY05, 0) AS MAT_DISP_QTY05 ,                             -- 材料廃棄実績数05
    NVL( MAT_DISP_QTY06, 0) AS MAT_DISP_QTY06 ,                             -- 材料廃棄実績数06
    NVL( MAT_DISP_QTY07, 0) AS MAT_DISP_QTY07 ,                             -- 材料廃棄実績数07
    NVL( MAT_DISP_QTY08, 0) AS MAT_DISP_QTY08 ,                             -- 材料廃棄実績数08
    NVL( MAT_DISP_QTY09, 0) AS MAT_DISP_QTY09 ,                             -- 材料廃棄実績数09
    NVL( MAT_DISP_QTY10, 0) AS MAT_DISP_QTY10 ,                             -- 材料廃棄実績数10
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
  FROM C_U204D
;

