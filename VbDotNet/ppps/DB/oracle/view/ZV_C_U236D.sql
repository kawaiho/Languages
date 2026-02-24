------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報出庫指示情報
-- 　　英名（実名）：ZV_C_U236D
--                                   2014/09/01(Mon) 15:52:35
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U236D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U236D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    SHIP_DATE ,                                                             -- 出庫日
    BUDGET_GROUP_FROM ,                                                     -- 出庫元予算単位コード
    RTG_LINE_FROM ,                                                         -- 出庫元ラインコード
    OPERATION_FROM ,                                                        -- 出庫元工程コード
    MACHINE_NUM ,                                                           -- 出庫元号機番号
    ITEM ,                                                                  -- 品目番号
    REVISION ,                                                              -- 版数
    TYPE_ ,                                                                 -- 品種タイプ
    CAR ,                                                                   -- 車種
    BUDGET_GROUP_TO ,                                                       -- 出庫先予算単位コード
    NVL( QTY, 0) AS QTY ,                                                   -- 送り数
    ZONE_FROM ,                                                             -- 出庫元ゾーンコード
    HPL ,                                                                   -- 電池区分コード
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
  FROM C_U236D
;

