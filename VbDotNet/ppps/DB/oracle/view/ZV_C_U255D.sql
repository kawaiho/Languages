------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報完成実績情報（ECU）
-- 　　英名（実名）：ZV_C_U255D
--                                   2014/09/24(Wed) 13:08:09
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U255D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U255D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    CYCLE_START_DATE ,                                                      -- サイクル開始日
    MODEL ,                                                                 -- 機種
    PROD_DATE ,                                                             -- 生産日
    FUNCTION_ ,                                                             -- 工程コード
    NVL( INJECTION, 0) AS INJECTION ,                                       -- 投入数
    NVL( RE_INJECTION, 0) AS RE_INJECTION ,                                 -- 再投入
    NVL( FAILURE, 0) AS FAILURE ,                                           -- 仕損
    NVL( CHANGE, 0) AS CHANGE ,                                             -- 振替
    NVL( SUSPENSION, 0) AS SUSPENSION ,                                     -- 保留
    NVL( TRACK, 0) AS TRACK ,                                               -- 実績
    NVL( MECHANISM, 0) AS MECHANISM ,                                       -- 仕掛り
    NVL( NUM, 0) AS NUM ,                                                   -- 台数
    NVL( REMAINDER, 0) AS REMAINDER ,                                       -- 残数
    USER_ALPHA1 ,                                                           -- ユーザ文字１
    USER_ALPHA2 ,                                                           -- ユーザ文字２
    USER_ALPHA3 ,                                                           -- ユーザ文字３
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
  FROM C_U255D
;

