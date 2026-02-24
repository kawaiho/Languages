------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（円筒・組立・生産）
-- 　　英名（実名）：ZV_C_U229D
--                                   2014/09/24(Wed) 13:08:07
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U229D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U229D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    APPR01 ,                                                                -- 承認者01
    APPR02 ,                                                                -- 承認者02
    APPR03 ,                                                                -- 承認者03
    APPR04 ,                                                                -- 承認者04
    APPR05 ,                                                                -- 承認者05
    APPR06 ,                                                                -- 承認者06
    APPR07 ,                                                                -- 承認者07
    APPR08 ,                                                                -- 承認者08
    APPR09 ,                                                                -- 承認者09
    APPR10 ,                                                                -- 承認者10
    NVL( DEFECT_QTY01, 0) AS DEFECT_QTY01 ,                                 -- 不良数01
    NVL( DEFECT_QTY02, 0) AS DEFECT_QTY02 ,                                 -- 不良数02
    NVL( DEFECT_QTY03, 0) AS DEFECT_QTY03 ,                                 -- 不良数03
    NVL( DEFECT_QTY04, 0) AS DEFECT_QTY04 ,                                 -- 不良数04
    NVL( DEFECT_QTY05, 0) AS DEFECT_QTY05 ,                                 -- 不良数05
    NVL( DEFECT_QTY06, 0) AS DEFECT_QTY06 ,                                 -- 不良数06
    NVL( DEFECT_QTY07, 0) AS DEFECT_QTY07 ,                                 -- 不良数07
    NVL( DEFECT_QTY08, 0) AS DEFECT_QTY08 ,                                 -- 不良数08
    NVL( DEFECT_QTY09, 0) AS DEFECT_QTY09 ,                                 -- 不良数09
    NVL( DEFECT_QTY10, 0) AS DEFECT_QTY10 ,                                 -- 不良数10
    NVL( DEFECT_QTY11, 0) AS DEFECT_QTY11 ,                                 -- 不良数11
    NVL( DEFECT_QTY12, 0) AS DEFECT_QTY12 ,                                 -- 不良数12
    NVL( DEFECT_QTY13, 0) AS DEFECT_QTY13 ,                                 -- 不良数13
    NVL( DEFECT_QTY14, 0) AS DEFECT_QTY14 ,                                 -- 不良数14
    NVL( DEFECT_QTY15, 0) AS DEFECT_QTY15 ,                                 -- 不良数15
    NVL( DEFECT_QTY16, 0) AS DEFECT_QTY16 ,                                 -- 不良数16
    NVL( DEFECT_QTY17, 0) AS DEFECT_QTY17 ,                                 -- 不良数17
    NVL( DEFECT_QTY18, 0) AS DEFECT_QTY18 ,                                 -- 不良数18
    NVL( DEFECT_QTY19, 0) AS DEFECT_QTY19 ,                                 -- 不良数19
    NVL( DEFECT_QTY20, 0) AS DEFECT_QTY20 ,                                 -- 不良数20
    DEFECT_DETAIL01 ,                                                       -- 不良内容01
    DEFECT_DETAIL02 ,                                                       -- 不良内容02
    DEFECT_DETAIL03 ,                                                       -- 不良内容03
    DEFECT_DETAIL04 ,                                                       -- 不良内容04
    DEFECT_DETAIL05 ,                                                       -- 不良内容05
    LINK_FLG ,                                                              -- 連携フラグ
    TIGHTENED_FLG ,                                                         -- 月締フラグ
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
  FROM C_U229D
;

