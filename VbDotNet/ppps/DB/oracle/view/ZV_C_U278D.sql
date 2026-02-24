------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（組立・6個弁）
-- 　　英名（実名）：ZV_C_U278D
--                                   2015/05/15(Fri) 15:23:57
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U278D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U278D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ZONE_CD ,                                                               -- ゾーンコード
    RTG_LINE ,                                                              -- ラインコード
    HPL ,                                                                   -- 電池区分
    PROD_DATE ,                                                             -- 生産日
    NVL( ITEM_TYPE_SEQ, 0) AS ITEM_TYPE_SEQ ,                               -- 品種順序
    ITEM_TYPE ,                                                             -- 品種タイプ
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    TYPE_MEMO ,                                                             -- 日報記載品種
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
    NVL( ACT_QTY11, 0) AS ACT_QTY11 ,                                       -- 実績数量11
    NVL( ACT_QTY12, 0) AS ACT_QTY12 ,                                       -- 実績数量12
    NVL( ACT_QTY13, 0) AS ACT_QTY13 ,                                       -- 実績数量13
    NVL( ACT_QTY14, 0) AS ACT_QTY14 ,                                       -- 実績数量14
    NVL( ACT_QTY15, 0) AS ACT_QTY15 ,                                       -- 実績数量15
    NVL( ACT_QTY16, 0) AS ACT_QTY16 ,                                       -- 実績数量16
    NVL( ACT_QTY17, 0) AS ACT_QTY17 ,                                       -- 実績数量17
    NVL( ACT_QTY18, 0) AS ACT_QTY18 ,                                       -- 実績数量18
    NVL( ACT_QTY19, 0) AS ACT_QTY19 ,                                       -- 実績数量19
    NVL( ACT_QTY20, 0) AS ACT_QTY20 ,                                       -- 実績数量20
    MAT_DEF_ITEM01 ,                                                        -- 不良材料品目01
    MAT_DEF_REVISION01 ,                                                    -- 不良材料版数01
    MAT_DEF_ITEM02 ,                                                        -- 不良材料品目02
    MAT_DEF_REVISION02 ,                                                    -- 不良材料版数02
    MAT_DEF_ITEM03 ,                                                        -- 不良材料品目03
    MAT_DEF_REVISION03 ,                                                    -- 不良材料版数03
    BUDGET_GROUP_TO01 ,                                                     -- 出庫先予算単位01
    BUDGET_GROUP_TO02 ,                                                     -- 出庫先予算単位02
    BUDGET_GROUP_TO03 ,                                                     -- 出庫先予算単位03
    BUDGET_GROUP_TO04 ,                                                     -- 出庫先予算単位04
    BUDGET_GROUP_TO05 ,                                                     -- 出庫先予算単位05
    BUDGET_GROUP_TO06 ,                                                     -- 出庫先予算単位06
    BUDGET_GROUP_TO07 ,                                                     -- 出庫先予算単位07
    BUDGET_GROUP_TO08 ,                                                     -- 出庫先予算単位08
    BUDGET_GROUP_TO09 ,                                                     -- 出庫先予算単位09
    BUDGET_GROUP_TO10 ,                                                     -- 出庫先予算単位10
    BUDGET_GROUP_TO11 ,                                                     -- 出庫先予算単位11
    BUDGET_GROUP_TO12 ,                                                     -- 出庫先予算単位12
    BUDGET_GROUP_TO13 ,                                                     -- 出庫先予算単位13
    BUDGET_GROUP_TO14 ,                                                     -- 出庫先予算単位14
    BUDGET_GROUP_TO15 ,                                                     -- 出庫先予算単位15
    BUDGET_GROUP_TO16 ,                                                     -- 出庫先予算単位16
    BUDGET_GROUP_TO17 ,                                                     -- 出庫先予算単位17
    BUDGET_GROUP_TO18 ,                                                     -- 出庫先予算単位18
    BUDGET_GROUP_TO19 ,                                                     -- 出庫先予算単位19
    BUDGET_GROUP_TO20 ,                                                     -- 出庫先予算単位20
    NVL( ISSUE_QTY01, 0) AS ISSUE_QTY01 ,                                   -- 出庫数量01
    NVL( ISSUE_QTY02, 0) AS ISSUE_QTY02 ,                                   -- 出庫数量02
    NVL( ISSUE_QTY03, 0) AS ISSUE_QTY03 ,                                   -- 出庫数量03
    NVL( ISSUE_QTY04, 0) AS ISSUE_QTY04 ,                                   -- 出庫数量04
    NVL( ISSUE_QTY05, 0) AS ISSUE_QTY05 ,                                   -- 出庫数量05
    NVL( ISSUE_QTY06, 0) AS ISSUE_QTY06 ,                                   -- 出庫数量06
    NVL( ISSUE_QTY07, 0) AS ISSUE_QTY07 ,                                   -- 出庫数量07
    NVL( ISSUE_QTY08, 0) AS ISSUE_QTY08 ,                                   -- 出庫数量08
    NVL( ISSUE_QTY09, 0) AS ISSUE_QTY09 ,                                   -- 出庫数量09
    NVL( ISSUE_QTY10, 0) AS ISSUE_QTY10 ,                                   -- 出庫数量10
    NVL( ISSUE_QTY11, 0) AS ISSUE_QTY11 ,                                   -- 出庫数量11
    NVL( ISSUE_QTY12, 0) AS ISSUE_QTY12 ,                                   -- 出庫数量12
    NVL( ISSUE_QTY13, 0) AS ISSUE_QTY13 ,                                   -- 出庫数量13
    NVL( ISSUE_QTY14, 0) AS ISSUE_QTY14 ,                                   -- 出庫数量14
    NVL( ISSUE_QTY15, 0) AS ISSUE_QTY15 ,                                   -- 出庫数量15
    NVL( ISSUE_QTY16, 0) AS ISSUE_QTY16 ,                                   -- 出庫数量16
    NVL( ISSUE_QTY17, 0) AS ISSUE_QTY17 ,                                   -- 出庫数量17
    NVL( ISSUE_QTY18, 0) AS ISSUE_QTY18 ,                                   -- 出庫数量18
    NVL( ISSUE_QTY19, 0) AS ISSUE_QTY19 ,                                   -- 出庫数量19
    NVL( ISSUE_QTY20, 0) AS ISSUE_QTY20 ,                                   -- 出庫数量20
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
    NVL( TRANS_QTY01, 0) AS TRANS_QTY01 ,                                   -- 振替数量01
    NVL( TRANS_QTY02, 0) AS TRANS_QTY02 ,                                   -- 振替数量02
    NVL( TRANS_QTY03, 0) AS TRANS_QTY03 ,                                   -- 振替数量03
    NVL( TRANS_QTY04, 0) AS TRANS_QTY04 ,                                   -- 振替数量04
    NVL( TRANS_QTY05, 0) AS TRANS_QTY05 ,                                   -- 振替数量05
    NVL( TRANS_QTY06, 0) AS TRANS_QTY06 ,                                   -- 振替数量06
    NVL( TRANS_QTY07, 0) AS TRANS_QTY07 ,                                   -- 振替数量07
    NVL( TRANS_QTY08, 0) AS TRANS_QTY08 ,                                   -- 振替数量08
    NVL( TRANS_QTY09, 0) AS TRANS_QTY09 ,                                   -- 振替数量09
    NVL( TRANS_QTY10, 0) AS TRANS_QTY10 ,                                   -- 振替数量10
    NVL( TRANS_QTY11, 0) AS TRANS_QTY11 ,                                   -- 振替数量11
    NVL( TRANS_QTY12, 0) AS TRANS_QTY12 ,                                   -- 振替数量12
    NVL( TRANS_QTY13, 0) AS TRANS_QTY13 ,                                   -- 振替数量13
    NVL( TRANS_QTY14, 0) AS TRANS_QTY14 ,                                   -- 振替数量14
    NVL( TRANS_QTY15, 0) AS TRANS_QTY15 ,                                   -- 振替数量15
    NVL( DEFECT_DTL_QTY01, 0) AS DEFECT_DTL_QTY01 ,                         -- 不良詳細数量01
    NVL( DEFECT_DTL_QTY02, 0) AS DEFECT_DTL_QTY02 ,                         -- 不良詳細数量02
    NVL( DEFECT_DTL_QTY03, 0) AS DEFECT_DTL_QTY03 ,                         -- 不良詳細数量03
    NVL( DEFECT_DTL_QTY04, 0) AS DEFECT_DTL_QTY04 ,                         -- 不良詳細数量04
    NVL( DEFECT_DTL_QTY05, 0) AS DEFECT_DTL_QTY05 ,                         -- 不良詳細数量05
    NVL( DEFECT_DTL_QTY06, 0) AS DEFECT_DTL_QTY06 ,                         -- 不良詳細数量06
    NVL( DEFECT_DTL_QTY07, 0) AS DEFECT_DTL_QTY07 ,                         -- 不良詳細数量07
    NVL( DEFECT_DTL_QTY08, 0) AS DEFECT_DTL_QTY08 ,                         -- 不良詳細数量08
    NVL( DEFECT_DTL_QTY09, 0) AS DEFECT_DTL_QTY09 ,                         -- 不良詳細数量09
    NVL( DEFECT_DTL_QTY10, 0) AS DEFECT_DTL_QTY10 ,                         -- 不良詳細数量10
    NVL( DEFECT_DTL_QTY11, 0) AS DEFECT_DTL_QTY11 ,                         -- 不良詳細数量11
    NVL( DEFECT_DTL_QTY12, 0) AS DEFECT_DTL_QTY12 ,                         -- 不良詳細数量12
    NVL( DEFECT_DTL_QTY13, 0) AS DEFECT_DTL_QTY13 ,                         -- 不良詳細数量13
    NVL( DEFECT_DTL_QTY14, 0) AS DEFECT_DTL_QTY14 ,                         -- 不良詳細数量14
    NVL( DEFECT_DTL_QTY15, 0) AS DEFECT_DTL_QTY15 ,                         -- 不良詳細数量15
    NVL( DEFECT_DTL_QTY16, 0) AS DEFECT_DTL_QTY16 ,                         -- 不良詳細数量16
    NVL( DEFECT_DTL_QTY17, 0) AS DEFECT_DTL_QTY17 ,                         -- 不良詳細数量17
    NVL( DEFECT_DTL_QTY18, 0) AS DEFECT_DTL_QTY18 ,                         -- 不良詳細数量18
    NVL( DEFECT_DTL_QTY19, 0) AS DEFECT_DTL_QTY19 ,                         -- 不良詳細数量19
    NVL( DEFECT_DTL_QTY20, 0) AS DEFECT_DTL_QTY20 ,                         -- 不良詳細数量20
    NVL( DEFECT_DTL_QTY21, 0) AS DEFECT_DTL_QTY21 ,                         -- 不良詳細数量21
    NVL( DEFECT_DTL_QTY22, 0) AS DEFECT_DTL_QTY22 ,                         -- 不良詳細数量22
    NVL( DEFECT_DTL_QTY23, 0) AS DEFECT_DTL_QTY23 ,                         -- 不良詳細数量23
    NVL( DEFECT_DTL_QTY24, 0) AS DEFECT_DTL_QTY24 ,                         -- 不良詳細数量24
    NVL( DEFECT_DTL_QTY25, 0) AS DEFECT_DTL_QTY25 ,                         -- 不良詳細数量25
    NVL( DEFECT_DTL_QTY26, 0) AS DEFECT_DTL_QTY26 ,                         -- 不良詳細数量26
    NVL( DEFECT_DTL_QTY27, 0) AS DEFECT_DTL_QTY27 ,                         -- 不良詳細数量27
    NVL( DEFECT_DTL_QTY28, 0) AS DEFECT_DTL_QTY28 ,                         -- 不良詳細数量28
    NVL( DEFECT_DTL_QTY29, 0) AS DEFECT_DTL_QTY29 ,                         -- 不良詳細数量29
    NVL( DEFECT_DTL_QTY30, 0) AS DEFECT_DTL_QTY30 ,                         -- 不良詳細数量30
    NVL( DEFECT_DTL_QTY31, 0) AS DEFECT_DTL_QTY31 ,                         -- 不良詳細数量31
    NVL( DEFECT_DTL_QTY32, 0) AS DEFECT_DTL_QTY32 ,                         -- 不良詳細数量32
    NVL( DEFECT_DTL_QTY33, 0) AS DEFECT_DTL_QTY33 ,                         -- 不良詳細数量33
    NVL( DEFECT_DTL_QTY34, 0) AS DEFECT_DTL_QTY34 ,                         -- 不良詳細数量34
    NVL( DEFECT_DTL_QTY35, 0) AS DEFECT_DTL_QTY35 ,                         -- 不良詳細数量35
    NVL( DEFECT_DTL_QTY36, 0) AS DEFECT_DTL_QTY36 ,                         -- 不良詳細数量36
    NVL( DEFECT_DTL_QTY37, 0) AS DEFECT_DTL_QTY37 ,                         -- 不良詳細数量37
    NVL( DEFECT_DTL_QTY38, 0) AS DEFECT_DTL_QTY38 ,                         -- 不良詳細数量38
    NVL( DEFECT_DTL_QTY39, 0) AS DEFECT_DTL_QTY39 ,                         -- 不良詳細数量39
    NVL( DEFECT_DTL_QTY40, 0) AS DEFECT_DTL_QTY40 ,                         -- 不良詳細数量40
    NVL( DEFECT_DTL_QTY41, 0) AS DEFECT_DTL_QTY41 ,                         -- 不良詳細数量41
    NVL( DEFECT_DTL_QTY42, 0) AS DEFECT_DTL_QTY42 ,                         -- 不良詳細数量42
    NVL( DEFECT_DTL_QTY43, 0) AS DEFECT_DTL_QTY43 ,                         -- 不良詳細数量43
    NVL( DEFECT_DTL_QTY44, 0) AS DEFECT_DTL_QTY44 ,                         -- 不良詳細数量44
    NVL( DEFECT_DTL_QTY45, 0) AS DEFECT_DTL_QTY45 ,                         -- 不良詳細数量45
    NVL( DEFECT_DTL_QTY46, 0) AS DEFECT_DTL_QTY46 ,                         -- 不良詳細数量46
    NVL( DEFECT_DTL_QTY47, 0) AS DEFECT_DTL_QTY47 ,                         -- 不良詳細数量47
    NVL( DEFECT_DTL_QTY48, 0) AS DEFECT_DTL_QTY48 ,                         -- 不良詳細数量48
    NVL( DEFECT_DTL_QTY49, 0) AS DEFECT_DTL_QTY49 ,                         -- 不良詳細数量49
    NVL( DEFECT_DTL_QTY50, 0) AS DEFECT_DTL_QTY50 ,                         -- 不良詳細数量50
    NVL( DEFECT_DTL_QTY51, 0) AS DEFECT_DTL_QTY51 ,                         -- 不良詳細数量51
    NVL( DEFECT_DTL_QTY52, 0) AS DEFECT_DTL_QTY52 ,                         -- 不良詳細数量52
    NVL( DEFECT_DTL_QTY53, 0) AS DEFECT_DTL_QTY53 ,                         -- 不良詳細数量53
    NVL( DEFECT_DTL_QTY54, 0) AS DEFECT_DTL_QTY54 ,                         -- 不良詳細数量54
    NVL( DEFECT_DTL_QTY55, 0) AS DEFECT_DTL_QTY55 ,                         -- 不良詳細数量55
    NVL( DEFECT_DTL_QTY56, 0) AS DEFECT_DTL_QTY56 ,                         -- 不良詳細数量56
    NVL( DEFECT_DTL_QTY57, 0) AS DEFECT_DTL_QTY57 ,                         -- 不良詳細数量57
    NVL( DEFECT_DTL_QTY58, 0) AS DEFECT_DTL_QTY58 ,                         -- 不良詳細数量58
    NVL( DEFECT_DTL_QTY59, 0) AS DEFECT_DTL_QTY59 ,                         -- 不良詳細数量59
    NVL( DEFECT_DTL_QTY60, 0) AS DEFECT_DTL_QTY60 ,                         -- 不良詳細数量60
    NVL( DEFECT_DTL_QTY61, 0) AS DEFECT_DTL_QTY61 ,                         -- 不良詳細数量61
    NVL( DEFECT_DTL_QTY62, 0) AS DEFECT_DTL_QTY62 ,                         -- 不良詳細数量62
    NVL( DEFECT_DTL_QTY63, 0) AS DEFECT_DTL_QTY63 ,                         -- 不良詳細数量63
    NVL( DEFECT_DTL_QTY64, 0) AS DEFECT_DTL_QTY64 ,                         -- 不良詳細数量64
    NVL( DEFECT_DTL_QTY65, 0) AS DEFECT_DTL_QTY65 ,                         -- 不良詳細数量65
    NVL( DEFECT_DTL_QTY66, 0) AS DEFECT_DTL_QTY66 ,                         -- 不良詳細数量66
    NVL( DEFECT_DTL_QTY67, 0) AS DEFECT_DTL_QTY67 ,                         -- 不良詳細数量67
    NVL( DEFECT_DTL_QTY68, 0) AS DEFECT_DTL_QTY68 ,                         -- 不良詳細数量68
    NVL( DEFECT_DTL_QTY69, 0) AS DEFECT_DTL_QTY69 ,                         -- 不良詳細数量69
    NVL( DEFECT_DTL_QTY70, 0) AS DEFECT_DTL_QTY70 ,                         -- 不良詳細数量70
    NVL( DEFECT_DTL_QTY71, 0) AS DEFECT_DTL_QTY71 ,                         -- 不良詳細数量71
    NVL( DEFECT_DTL_QTY72, 0) AS DEFECT_DTL_QTY72 ,                         -- 不良詳細数量72
    NVL( DEFECT_DTL_QTY73, 0) AS DEFECT_DTL_QTY73 ,                         -- 不良詳細数量73
    NVL( DEFECT_DTL_QTY74, 0) AS DEFECT_DTL_QTY74 ,                         -- 不良詳細数量74
    NVL( DEFECT_DTL_QTY75, 0) AS DEFECT_DTL_QTY75 ,                         -- 不良詳細数量75
    NVL( DEFECT_DTL_QTY76, 0) AS DEFECT_DTL_QTY76 ,                         -- 不良詳細数量76
    NVL( DEFECT_DTL_QTY77, 0) AS DEFECT_DTL_QTY77 ,                         -- 不良詳細数量77
    NVL( DEFECT_DTL_QTY78, 0) AS DEFECT_DTL_QTY78 ,                         -- 不良詳細数量78
    NVL( DEFECT_DTL_QTY79, 0) AS DEFECT_DTL_QTY79 ,                         -- 不良詳細数量79
    NVL( DEFECT_DTL_QTY80, 0) AS DEFECT_DTL_QTY80 ,                         -- 不良詳細数量80
    NVL( DEFECT_DTL_QTY81, 0) AS DEFECT_DTL_QTY81 ,                         -- 不良詳細数量81
    NVL( DEFECT_DTL_QTY82, 0) AS DEFECT_DTL_QTY82 ,                         -- 不良詳細数量82
    NVL( DEFECT_DTL_QTY83, 0) AS DEFECT_DTL_QTY83 ,                         -- 不良詳細数量83
    NVL( DEFECT_DTL_QTY84, 0) AS DEFECT_DTL_QTY84 ,                         -- 不良詳細数量84
    NVL( DEFECT_DTL_QTY85, 0) AS DEFECT_DTL_QTY85 ,                         -- 不良詳細数量85
    NVL( DEFECT_DTL_QTY86, 0) AS DEFECT_DTL_QTY86 ,                         -- 不良詳細数量86
    NVL( DEFECT_DTL_QTY87, 0) AS DEFECT_DTL_QTY87 ,                         -- 不良詳細数量87
    NVL( DEFECT_DTL_QTY88, 0) AS DEFECT_DTL_QTY88 ,                         -- 不良詳細数量88
    NVL( DEFECT_DTL_QTY89, 0) AS DEFECT_DTL_QTY89 ,                         -- 不良詳細数量89
    NVL( DEFECT_DTL_QTY90, 0) AS DEFECT_DTL_QTY90 ,                         -- 不良詳細数量90
    NVL( DEFECT_DTL_QTY91, 0) AS DEFECT_DTL_QTY91 ,                         -- 不良詳細数量91
    NVL( DEFECT_DTL_QTY92, 0) AS DEFECT_DTL_QTY92 ,                         -- 不良詳細数量92
    NVL( DEFECT_DTL_QTY93, 0) AS DEFECT_DTL_QTY93 ,                         -- 不良詳細数量93
    NVL( DEFECT_DTL_QTY94, 0) AS DEFECT_DTL_QTY94 ,                         -- 不良詳細数量94
    NVL( DEFECT_DTL_QTY95, 0) AS DEFECT_DTL_QTY95 ,                         -- 不良詳細数量95
    NVL( DEFECT_DTL_QTY96, 0) AS DEFECT_DTL_QTY96 ,                         -- 不良詳細数量96
    NVL( DEFECT_DTL_QTY97, 0) AS DEFECT_DTL_QTY97 ,                         -- 不良詳細数量97
    NVL( DEFECT_DTL_QTY98, 0) AS DEFECT_DTL_QTY98 ,                         -- 不良詳細数量98
    NVL( DEFECT_DTL_QTY99, 0) AS DEFECT_DTL_QTY99 ,                         -- 不良詳細数量99
    NVL( DEFECT_DTL_QTY100, 0) AS DEFECT_DTL_QTY100 ,                       -- 不良詳細数量100
    NVL( DEFECT_DTL_QTY101, 0) AS DEFECT_DTL_QTY101 ,                       -- 不良詳細数量101
    NVL( DEFECT_DTL_QTY102, 0) AS DEFECT_DTL_QTY102 ,                       -- 不良詳細数量102
    NVL( DEFECT_DTL_QTY103, 0) AS DEFECT_DTL_QTY103 ,                       -- 不良詳細数量103
    NVL( DEFECT_DTL_QTY104, 0) AS DEFECT_DTL_QTY104 ,                       -- 不良詳細数量104
    NVL( DEFECT_DTL_QTY105, 0) AS DEFECT_DTL_QTY105 ,                       -- 不良詳細数量105
    NVL( DEFECT_DTL_QTY106, 0) AS DEFECT_DTL_QTY106 ,                       -- 不良詳細数量106
    NVL( DEFECT_DTL_QTY107, 0) AS DEFECT_DTL_QTY107 ,                       -- 不良詳細数量107
    NVL( DEFECT_DTL_QTY108, 0) AS DEFECT_DTL_QTY108 ,                       -- 不良詳細数量108
    NVL( DEFECT_DTL_QTY109, 0) AS DEFECT_DTL_QTY109 ,                       -- 不良詳細数量109
    NVL( DEFECT_DTL_QTY110, 0) AS DEFECT_DTL_QTY110 ,                       -- 不良詳細数量110
    NVL( DEFECT_DTL_QTY111, 0) AS DEFECT_DTL_QTY111 ,                       -- 不良詳細数量111
    NVL( DEFECT_DTL_QTY112, 0) AS DEFECT_DTL_QTY112 ,                       -- 不良詳細数量112
    NVL( DEFECT_DTL_QTY113, 0) AS DEFECT_DTL_QTY113 ,                       -- 不良詳細数量113
    NVL( DEFECT_DTL_QTY114, 0) AS DEFECT_DTL_QTY114 ,                       -- 不良詳細数量114
    NVL( DEFECT_DTL_QTY115, 0) AS DEFECT_DTL_QTY115 ,                       -- 不良詳細数量115
    NVL( DEFECT_DTL_QTY116, 0) AS DEFECT_DTL_QTY116 ,                       -- 不良詳細数量116
    NVL( DEFECT_DTL_QTY117, 0) AS DEFECT_DTL_QTY117 ,                       -- 不良詳細数量117
    NVL( DEFECT_DTL_QTY118, 0) AS DEFECT_DTL_QTY118 ,                       -- 不良詳細数量118
    NVL( DEFECT_DTL_QTY119, 0) AS DEFECT_DTL_QTY119 ,                       -- 不良詳細数量119
    NVL( DEFECT_DTL_QTY120, 0) AS DEFECT_DTL_QTY120 ,                       -- 不良詳細数量120
    NVL( DEFECT_DTL_QTY121, 0) AS DEFECT_DTL_QTY121 ,                       -- 不良詳細数量121
    NVL( DEFECT_DTL_QTY122, 0) AS DEFECT_DTL_QTY122 ,                       -- 不良詳細数量122
    NVL( DEFECT_DTL_QTY123, 0) AS DEFECT_DTL_QTY123 ,                       -- 不良詳細数量123
    NVL( DEFECT_DTL_QTY124, 0) AS DEFECT_DTL_QTY124 ,                       -- 不良詳細数量124
    NVL( DEFECT_DTL_QTY125, 0) AS DEFECT_DTL_QTY125 ,                       -- 不良詳細数量125
    NVL( DEFECT_DTL_QTY126, 0) AS DEFECT_DTL_QTY126 ,                       -- 不良詳細数量126
    NVL( DEFECT_DTL_QTY127, 0) AS DEFECT_DTL_QTY127 ,                       -- 不良詳細数量127
    NVL( DEFECT_DTL_QTY128, 0) AS DEFECT_DTL_QTY128 ,                       -- 不良詳細数量128
    NVL( DEFECT_DTL_QTY129, 0) AS DEFECT_DTL_QTY129 ,                       -- 不良詳細数量129
    NVL( DEFECT_DTL_QTY130, 0) AS DEFECT_DTL_QTY130 ,                       -- 不良詳細数量130
    NVL( DEFECT_DTL_QTY131, 0) AS DEFECT_DTL_QTY131 ,                       -- 不良詳細数量131
    NVL( DEFECT_DTL_QTY132, 0) AS DEFECT_DTL_QTY132 ,                       -- 不良詳細数量132
    NVL( DEFECT_DTL_QTY133, 0) AS DEFECT_DTL_QTY133 ,                       -- 不良詳細数量133
    NVL( DEFECT_DTL_QTY134, 0) AS DEFECT_DTL_QTY134 ,                       -- 不良詳細数量134
    NVL( DEFECT_DTL_QTY135, 0) AS DEFECT_DTL_QTY135 ,                       -- 不良詳細数量135
    NVL( DEFECT_DTL_QTY136, 0) AS DEFECT_DTL_QTY136 ,                       -- 不良詳細数量136
    NVL( DEFECT_DTL_QTY137, 0) AS DEFECT_DTL_QTY137 ,                       -- 不良詳細数量137
    NVL( DEFECT_DTL_QTY138, 0) AS DEFECT_DTL_QTY138 ,                       -- 不良詳細数量138
    NVL( DEFECT_DTL_QTY139, 0) AS DEFECT_DTL_QTY139 ,                       -- 不良詳細数量139
    NVL( DEFECT_DTL_QTY140, 0) AS DEFECT_DTL_QTY140 ,                       -- 不良詳細数量140
    NVL( DEFECT_DTL_QTY141, 0) AS DEFECT_DTL_QTY141 ,                       -- 不良詳細数量141
    NVL( DEFECT_DTL_QTY142, 0) AS DEFECT_DTL_QTY142 ,                       -- 不良詳細数量142
    NVL( DEFECT_DTL_QTY143, 0) AS DEFECT_DTL_QTY143 ,                       -- 不良詳細数量143
    NVL( DEFECT_DTL_QTY144, 0) AS DEFECT_DTL_QTY144 ,                       -- 不良詳細数量144
    NVL( DEFECT_DTL_QTY145, 0) AS DEFECT_DTL_QTY145 ,                       -- 不良詳細数量145
    NVL( DEFECT_DTL_QTY146, 0) AS DEFECT_DTL_QTY146 ,                       -- 不良詳細数量146
    NVL( DEFECT_DTL_QTY147, 0) AS DEFECT_DTL_QTY147 ,                       -- 不良詳細数量147
    NVL( DEFECT_DTL_QTY148, 0) AS DEFECT_DTL_QTY148 ,                       -- 不良詳細数量148
    NVL( DEFECT_DTL_QTY149, 0) AS DEFECT_DTL_QTY149 ,                       -- 不良詳細数量149
    NVL( DEFECT_DTL_QTY150, 0) AS DEFECT_DTL_QTY150 ,                       -- 不良詳細数量150
    NVL( DEFECT_DTL_QTY151, 0) AS DEFECT_DTL_QTY151 ,                       -- 不良詳細数量151
    NVL( DEFECT_DTL_QTY152, 0) AS DEFECT_DTL_QTY152 ,                       -- 不良詳細数量152
    NVL( DEFECT_DTL_QTY153, 0) AS DEFECT_DTL_QTY153 ,                       -- 不良詳細数量153
    NVL( DEFECT_DTL_QTY154, 0) AS DEFECT_DTL_QTY154 ,                       -- 不良詳細数量154
    NVL( DEFECT_DTL_QTY155, 0) AS DEFECT_DTL_QTY155 ,                       -- 不良詳細数量155
    NVL( DEFECT_DTL_QTY156, 0) AS DEFECT_DTL_QTY156 ,                       -- 不良詳細数量156
    NVL( DEFECT_DTL_QTY157, 0) AS DEFECT_DTL_QTY157 ,                       -- 不良詳細数量157
    NVL( DEFECT_DTL_QTY158, 0) AS DEFECT_DTL_QTY158 ,                       -- 不良詳細数量158
    NVL( DEFECT_DTL_QTY159, 0) AS DEFECT_DTL_QTY159 ,                       -- 不良詳細数量159
    NVL( DEFECT_DTL_QTY160, 0) AS DEFECT_DTL_QTY160 ,                       -- 不良詳細数量160
    NVL( DEFECT_DTL_QTY161, 0) AS DEFECT_DTL_QTY161 ,                       -- 不良詳細数量161
    NVL( DEFECT_DTL_QTY162, 0) AS DEFECT_DTL_QTY162 ,                       -- 不良詳細数量162
    NVL( DEFECT_DTL_QTY163, 0) AS DEFECT_DTL_QTY163 ,                       -- 不良詳細数量163
    NVL( DEFECT_DTL_QTY164, 0) AS DEFECT_DTL_QTY164 ,                       -- 不良詳細数量164
    NVL( DEFECT_DTL_QTY165, 0) AS DEFECT_DTL_QTY165 ,                       -- 不良詳細数量165
    NVL( DEFECT_DTL_QTY166, 0) AS DEFECT_DTL_QTY166 ,                       -- 不良詳細数量166
    NVL( DEFECT_DTL_QTY167, 0) AS DEFECT_DTL_QTY167 ,                       -- 不良詳細数量167
    NVL( DEFECT_DTL_QTY168, 0) AS DEFECT_DTL_QTY168 ,                       -- 不良詳細数量168
    NVL( DEFECT_DTL_QTY169, 0) AS DEFECT_DTL_QTY169 ,                       -- 不良詳細数量169
    NVL( DEFECT_DTL_QTY170, 0) AS DEFECT_DTL_QTY170 ,                       -- 不良詳細数量170
    NVL( DEFECT_DTL_QTY171, 0) AS DEFECT_DTL_QTY171 ,                       -- 不良詳細数量171
    NVL( DEFECT_DTL_QTY172, 0) AS DEFECT_DTL_QTY172 ,                       -- 不良詳細数量172
    NVL( DEFECT_DTL_QTY173, 0) AS DEFECT_DTL_QTY173 ,                       -- 不良詳細数量173
    NVL( DEFECT_DTL_QTY174, 0) AS DEFECT_DTL_QTY174 ,                       -- 不良詳細数量174
    NVL( DEFECT_DTL_QTY175, 0) AS DEFECT_DTL_QTY175 ,                       -- 不良詳細数量175
    NVL( DEFECT_DTL_QTY176, 0) AS DEFECT_DTL_QTY176 ,                       -- 不良詳細数量176
    NVL( DEFECT_DTL_QTY177, 0) AS DEFECT_DTL_QTY177 ,                       -- 不良詳細数量177
    NVL( DEFECT_DTL_QTY178, 0) AS DEFECT_DTL_QTY178 ,                       -- 不良詳細数量178
    NVL( DEFECT_DTL_QTY179, 0) AS DEFECT_DTL_QTY179 ,                       -- 不良詳細数量179
    NVL( DEFECT_DTL_QTY180, 0) AS DEFECT_DTL_QTY180 ,                       -- 不良詳細数量180
    NVL( DEFECT_DTL_QTY181, 0) AS DEFECT_DTL_QTY181 ,                       -- 不良詳細数量181
    NVL( DEFECT_DTL_QTY182, 0) AS DEFECT_DTL_QTY182 ,                       -- 不良詳細数量182
    NVL( DEFECT_DTL_QTY183, 0) AS DEFECT_DTL_QTY183 ,                       -- 不良詳細数量183
    NVL( DEFECT_DTL_QTY184, 0) AS DEFECT_DTL_QTY184 ,                       -- 不良詳細数量184
    NVL( DEFECT_DTL_QTY185, 0) AS DEFECT_DTL_QTY185 ,                       -- 不良詳細数量185
    NVL( DEFECT_DTL_QTY186, 0) AS DEFECT_DTL_QTY186 ,                       -- 不良詳細数量186
    NVL( DEFECT_DTL_QTY187, 0) AS DEFECT_DTL_QTY187 ,                       -- 不良詳細数量187
    NVL( DEFECT_DTL_QTY188, 0) AS DEFECT_DTL_QTY188 ,                       -- 不良詳細数量188
    NVL( DEFECT_DTL_QTY189, 0) AS DEFECT_DTL_QTY189 ,                       -- 不良詳細数量189
    NVL( DEFECT_DTL_QTY190, 0) AS DEFECT_DTL_QTY190 ,                       -- 不良詳細数量190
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
  FROM C_U278D
;

