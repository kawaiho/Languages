------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報車種別生産実績情報（パック）
-- 　　英名（実名）：ZV_C_U225D
--                                   2014/12/17(Wed) 16:47:33
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U225D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U225D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( SEQ, 0) AS SEQ ,                                                   -- 順序
    WRK ,                                                                   -- 勤務
    WORK_START_TIME ,                                                       -- 作業開始時間
    WORK_END_TIME ,                                                         -- 作業終了時間
    CAR ,                                                                   -- 車種
    NVL( BIND_QTY, 0) AS BIND_QTY ,                                         -- 拘束数
    ITEM ,                                                                  -- 品番
    REVISION ,                                                              -- 版数
    NVL( MOV_TIME, 0) AS MOV_TIME ,                                         -- 可動時間（分）
    NVL( TACT, 0) AS TACT ,                                                 -- タクト（秒/台）
    NVL( ACTUAL_RESULTS_QTY, 0) AS ACTUAL_RESULTS_QTY ,                     -- 実績生産数（台）
    REMARKS ,                                                               -- 備考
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
  FROM C_U225D
;

