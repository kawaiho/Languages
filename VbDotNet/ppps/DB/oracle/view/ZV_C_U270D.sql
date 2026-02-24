------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報実装工程詳細情報（ECU）
-- 　　英名（実名）：ZV_C_U270D
--                                   2014/08/25(Mon) 14:19:02
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U270D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U270D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    CYCLE_START_DATE ,                                                      -- サイクル開始日
    MODEL ,                                                                 -- 機種
    NVL( EQUIP_TRACK1, 0) AS EQUIP_TRACK1 ,                                 -- 生産実績1
    NVL( EQUIP_TRACK2, 0) AS EQUIP_TRACK2 ,                                 -- 生産実績2
    NVL( EQUIP_TRACK3, 0) AS EQUIP_TRACK3 ,                                 -- 生産実績3
    NVL( EQUIP_TRACK4, 0) AS EQUIP_TRACK4 ,                                 -- 生産実績4
    NVL( EQUIP_TRACK5, 0) AS EQUIP_TRACK5 ,                                 -- 生産実績5
    NVL( EQUIP_TRACK6, 0) AS EQUIP_TRACK6 ,                                 -- 生産実績6
    NVL( EQUIP_TRACK7, 0) AS EQUIP_TRACK7 ,                                 -- 生産実績7
    NVL( EQUIP_TRACK8, 0) AS EQUIP_TRACK8 ,                                 -- 生産実績8
    NVL( PARTS_EXP_COST01, 0) AS PARTS_EXP_COST01 ,                         -- 部品消費数01
    NVL( PARTS_EXP_COST02, 0) AS PARTS_EXP_COST02 ,                         -- 部品消費数02
    NVL( PARTS_EXP_COST03, 0) AS PARTS_EXP_COST03 ,                         -- 部品消費数03
    NVL( PARTS_EXP_COST04, 0) AS PARTS_EXP_COST04 ,                         -- 部品消費数04
    NVL( PARTS_EXP_COST05, 0) AS PARTS_EXP_COST05 ,                         -- 部品消費数05
    NVL( PARTS_NOERROR01, 0) AS PARTS_NOERROR01 ,                           -- 部品無エラー01
    NVL( PARTS_NOERROR02, 0) AS PARTS_NOERROR02 ,                           -- 部品無エラー02
    NVL( PARTS_NOERROR03, 0) AS PARTS_NOERROR03 ,                           -- 部品無エラー03
    NVL( PARTS_NOERROR04, 0) AS PARTS_NOERROR04 ,                           -- 部品無エラー04
    NVL( PARTS_NOERROR05, 0) AS PARTS_NOERROR05 ,                           -- 部品無エラー05
    NVL( PARTS_ERROR01, 0) AS PARTS_ERROR01 ,                               -- 部品エラー01
    NVL( PARTS_ERROR02, 0) AS PARTS_ERROR02 ,                               -- 部品エラー02
    NVL( PARTS_ERROR03, 0) AS PARTS_ERROR03 ,                               -- 部品エラー03
    NVL( PARTS_ERROR04, 0) AS PARTS_ERROR04 ,                               -- 部品エラー04
    NVL( PARTS_ERROR05, 0) AS PARTS_ERROR05 ,                               -- 部品エラー05
    PARTS_EXP_CHECK01 ,                                                     -- 部品確認01
    PARTS_EXP_CHECK02 ,                                                     -- 部品確認02
    PARTS_EXP_CHECK03 ,                                                     -- 部品確認03
    PARTS_EXP_CHECK04 ,                                                     -- 部品確認04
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
  FROM C_U270D
;

