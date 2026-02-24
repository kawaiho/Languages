------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（充放電・2.7）
-- 　　英名（実名）：ZV_C_U251D
--                                   2015/01/22(Thu) 13:16:39
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U251D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U251D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ITEM_TYPE ,                                                             -- 品目種別
    PROD_DATE ,                                                             -- 生産日
    NVL( HPL_SEQ, 0) AS HPL_SEQ ,                                           -- 電池区分順序
    NVL( FUNC_DISP_SEQ, 0) AS FUNC_DISP_SEQ ,                               -- 工程表示順序
    HPL ,                                                                   -- 電池区分
    FUNCTION_ ,                                                             -- 工程コード
    IN_FUNCTION_ ,                                                          -- 内部工程コード
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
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
  FROM C_U251D
;

