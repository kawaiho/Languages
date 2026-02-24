------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：タクト履歴マスタ
-- 　　英名（実名）：ZV_C_U105D
--                                   2015/02/20(Fri) 08:55:36
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U105D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U105D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    CAR ,                                                                   -- 車種
    NVL( BIND_QTY, 0) AS BIND_QTY ,                                         -- 拘束数
    ITEM ,                                                                  -- 品目番号
    REVISION ,                                                              -- 版数
    EFFDT_ST ,                                                              -- 有効開始日(日)
    EFFTM_ST ,                                                              -- 有効開始日(時)
    EFFDT_ED ,                                                              -- 有効終了日(日)
    EFFTM_ED ,                                                              -- 有効終了日(時)
    NVL( TACT, 0) AS TACT ,                                                 -- タクト
    DEL_FLG ,                                                               -- 削除フラグ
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
  FROM C_U105D
;

