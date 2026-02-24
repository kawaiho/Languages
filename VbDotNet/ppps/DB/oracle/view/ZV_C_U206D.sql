------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（源泉-練合）
-- 　　英名（実名）：ZV_C_U206D
--                                   2014/05/21(Wed) 15:13:41
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U206D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U206D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    NVL( OPE_SEQ, 0) AS OPE_SEQ ,                                           -- 工程コード順序
    PROD_DATE ,                                                             -- 生産日
    MACHINE_NUM ,                                                           -- 号機番号
    NVL( DISP_SEQ, 0) AS DISP_SEQ ,                                         -- 表示順序
    FUNCTION_ ,                                                             -- 工程コード
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 品目版数
    TYPE_MEMO ,                                                             -- 日報記載品種
    NVL( ACT_QTY01, 0) AS ACT_QTY01 ,                                       -- 実績数量01
    NVL( ACT_QTY02, 0) AS ACT_QTY02 ,                                       -- 実績数量02
    NVL( ACT_QTY03, 0) AS ACT_QTY03 ,                                       -- 実績数量03
    NVL( ACT_QTY04, 0) AS ACT_QTY04 ,                                       -- 実績数量04
    NVL( ACT_QTY05, 0) AS ACT_QTY05 ,                                       -- 実績数量05
    NVL( LOSS_QTY01, 0) AS LOSS_QTY01 ,                                     -- ロス数量01
    NVL( LOSS_QTY02, 0) AS LOSS_QTY02 ,                                     -- ロス数量02
    NVL( LOSS_QTY03, 0) AS LOSS_QTY03 ,                                     -- ロス数量03
    NVL( LOSS_QTY04, 0) AS LOSS_QTY04 ,                                     -- ロス数量04
    NVL( LOSS_QTY05, 0) AS LOSS_QTY05 ,                                     -- ロス数量05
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
  FROM C_U206D
;

