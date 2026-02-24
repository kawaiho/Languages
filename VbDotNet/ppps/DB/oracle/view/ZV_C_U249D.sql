------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報振替情報（充放電）
-- 　　英名（実名）：ZV_C_U249D
--                                   2014/09/01(Mon) 15:52:55
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U249D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U249D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    DELIVERY_DATE ,                                                         -- 受渡日
    TRANSFER_KBN ,                                                          -- 振替区分
    NVL( SEQ, 0) AS SEQ ,                                                   -- SEQ
    CAR_MODEL1 ,                                                            -- 振替車種1
    CAR_MODEL2 ,                                                            -- 振替車種2
    CAR_MODEL3 ,                                                            -- 振替車種3
    CAR_MODEL4 ,                                                            -- 振替車種4
    CAR_MODEL5 ,                                                            -- 振替車種5
    NVL( BIND_QTY1, 0) AS BIND_QTY1 ,                                       -- 拘束数1
    NVL( BIND_QTY2, 0) AS BIND_QTY2 ,                                       -- 拘束数2
    NVL( BIND_QTY3, 0) AS BIND_QTY3 ,                                       -- 拘束数3
    NVL( BIND_QTY4, 0) AS BIND_QTY4 ,                                       -- 拘束数4
    NVL( BIND_QTY5, 0) AS BIND_QTY5 ,                                       -- 拘束数5
    TYPE1 ,                                                                 -- 振替品種1
    TYPE2 ,                                                                 -- 振替品種2
    TYPE3 ,                                                                 -- 振替品種3
    TYPE4 ,                                                                 -- 振替品種4
    TYPE5 ,                                                                 -- 振替品種5
    ITEM1 ,                                                                 -- 品目番号1
    ITEM2 ,                                                                 -- 品目番号2
    ITEM3 ,                                                                 -- 品目番号3
    ITEM4 ,                                                                 -- 品目番号4
    ITEM5 ,                                                                 -- 品目番号5
    REVISION1 ,                                                             -- 品目版数1
    REVISION2 ,                                                             -- 品目版数2
    REVISION3 ,                                                             -- 品目版数3
    REVISION4 ,                                                             -- 品目版数4
    REVISION5 ,                                                             -- 品目版数5
    NVL( QTY_FROM1, 0) AS QTY_FROM1 ,                                       -- 振替スタック数量1
    NVL( QTY_FROM2, 0) AS QTY_FROM2 ,                                       -- 振替スタック数量2
    NVL( QTY_FROM3, 0) AS QTY_FROM3 ,                                       -- 振替スタック数量3
    NVL( QTY_FROM4, 0) AS QTY_FROM4 ,                                       -- 振替スタック数量4
    NVL( QTY_FROM5, 0) AS QTY_FROM5 ,                                       -- 振替スタック数量5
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
  FROM C_U249D
;

