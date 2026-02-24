------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報生産出荷実績情報（パック）
-- 　　英名（実名）：ZV_C_U222D
--                                   2015/07/06(Mon) 11:06:41
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U222D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U222D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( SEQ, 0) AS SEQ ,                                                   -- 順序
    WRK ,                                                                   -- 勤務
    CUS_BUY_LOC ,                                                           -- 顧客品目番号
    CUS_REV ,                                                               -- 顧客品目版数
    ITEM ,                                                                  -- 品目番号
    REVISION ,                                                              -- 品目版数
    ISSUE_NUM ,                                                             -- 号口品番
    NVL( BIND_QTY, 0) AS BIND_QTY ,                                         -- 拘束数
    NVL( BEFORE_PEND, 0) AS BEFORE_PEND ,                                   -- 前日保留
    NVL( ACCEPTED, 0) AS ACCEPTED ,                                         -- 受入
    NVL( DISCHARGE_TEST, 0) AS DISCHARGE_TEST ,                             -- 放電検査
    NVL( PEND_GENERATE, 0) AS PEND_GENERATE ,                               -- 保留復活
    NVL( PEND, 0) AS PEND ,                                                 -- 保留
    NVL( DEFECTIVE, 0) AS DEFECTIVE ,                                       -- 不良
    NVL( SHIPPING, 0) AS SHIPPING ,                                         -- 出荷
    NVL( CAPTIVE_USE, 0) AS CAPTIVE_USE ,                                   -- 自家消費
    NVL( COMPLETION, 0) AS COMPLETION ,                                     -- 完成在庫
    REMARKS ,                                                               -- 備考
    BUDGET_GROUP_TO ,                                                       -- 送り先予算単位コード
    NVL( SHIP_QTY, 0) AS SHIP_QTY ,                                         -- 送り数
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
  FROM C_U222D
;

