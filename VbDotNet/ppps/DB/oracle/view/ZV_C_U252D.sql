------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報不良情報（充放電・2.7）
-- 　　英名（実名）：ZV_C_U252D
--                                   2014/11/28(Fri) 13:40:57
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U252D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U252D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ITEM_TYPE ,                                                             -- 品目種別
    PROD_DATE ,                                                             -- 生産日
    NVL( HPL_SEQ, 0) AS HPL_SEQ ,                                           -- 電池区分順序
    NVL( FUNC_DISP_SEQ, 0) AS FUNC_DISP_SEQ ,                               -- 工程表示順序
    NVL( DIV_SEQ, 0) AS DIV_SEQ ,                                           -- 詳細表示順序
    DEF_HOLD_DIV ,                                                          -- 不良・保留区分
    DETAIL_DIV ,                                                            -- 詳細区分
    HPL ,                                                                   -- 電池区分
    FUNCTION_ ,                                                             -- 工程コード
    IN_FUNCTION_ ,                                                          -- 内部工程コード
    ITEM ,                                                                  -- 品目
    REVISION ,                                                              -- 版数
    NVL( QTY, 0) AS QTY ,                                                   -- 数量
    DETAILS ,                                                               -- 詳細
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
  FROM C_U252D
;

