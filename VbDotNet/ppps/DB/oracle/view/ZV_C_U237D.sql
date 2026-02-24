------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報不良情報（充放電）
-- 　　英名（実名）：ZV_C_U237D
--                                   2014/09/01(Mon) 15:52:44
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U237D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U237D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    DEF_YM ,                                                                -- 不良年月
    BUDGET_GROUP ,                                                          -- 予算単位コード
    CAR ,                                                                   -- 車種コード
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    NVL( RETURN_QTY, 0) AS RETURN_QTY ,                                     -- 判定戻し数量
    NVL( RECLASS_QTY, 0) AS RECLASS_QTY ,                                   -- 組替使用数量
    NVL( DEFECT_QTY, 0) AS DEFECT_QTY ,                                     -- 不良数量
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
  FROM C_U237D
;

