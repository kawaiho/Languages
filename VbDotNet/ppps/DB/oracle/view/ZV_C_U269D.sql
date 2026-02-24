------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報機種情報（ECU）
-- 　　英名（実名）：ZV_C_U269D
--                                   2014/06/26(Thu) 10:46:40
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U269D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U269D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    CYCLE_START_DATE ,                                                      -- サイクル開始日
    MODEL ,                                                                 -- 機種
    ITEM01 ,                                                                -- 品番01
    ITEM02 ,                                                                -- 品番02
    ITEM03 ,                                                                -- 品番03
    ITEM04 ,                                                                -- 品番04
    REVISION01 ,                                                            -- 版数01
    REVISION02 ,                                                            -- 版数02
    REVISION03 ,                                                            -- 版数03
    REVISION04 ,                                                            -- 版数04
    PROD_MODEL1 ,                                                           -- 生産機種1
    PROD_MODEL2 ,                                                           -- 生産機種2
    NVL( PARTS_EXP01, 0) AS PARTS_EXP01 ,                                   -- 部品消費数01
    NVL( PARTS_EXP02, 0) AS PARTS_EXP02 ,                                   -- 部品消費数02
    NVL( PARTS_EXP03, 0) AS PARTS_EXP03 ,                                   -- 部品消費数03
    NVL( PARTS_EXP04, 0) AS PARTS_EXP04 ,                                   -- 部品消費数04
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
  FROM C_U269D
;

