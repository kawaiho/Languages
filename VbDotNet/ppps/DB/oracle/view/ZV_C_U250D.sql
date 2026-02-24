------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（充放電・2.7）
-- 　　英名（実名）：ZV_C_U250D
--                                   2015/05/26(Tue) 21:54:49
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U250D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U250D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ITEM_TYPE ,                                                             -- 品種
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
    NVL( OPE_HRS1, 0) AS OPE_HRS1 ,                                         -- 操業時間1
    NVL( OPE_HRS2, 0) AS OPE_HRS2 ,                                         -- 操業時間2
    NVL( OPE_HRS3, 0) AS OPE_HRS3 ,                                         -- 操業時間3
    NVL( OPE_HRS4, 0) AS OPE_HRS4 ,                                         -- 操業時間4
    NVL( UN_PROD_MIN01, 0) AS UN_PROD_MIN01 ,                               -- 非生産時間01（分）
    NVL( UN_PROD_MIN02, 0) AS UN_PROD_MIN02 ,                               -- 非生産時間02（分）
    NVL( UN_PROD_MIN03, 0) AS UN_PROD_MIN03 ,                               -- 非生産時間03（分）
    NVL( UN_PROD_MIN04, 0) AS UN_PROD_MIN04 ,                               -- 非生産時間04（分）
    NVL( UN_PROD_MIN05, 0) AS UN_PROD_MIN05 ,                               -- 非生産時間05（分）
    NVL( UN_PROD_MIN06, 0) AS UN_PROD_MIN06 ,                               -- 非生産時間06（分）
    NVL( UN_PROD_MIN07, 0) AS UN_PROD_MIN07 ,                               -- 非生産時間07（分）
    NVL( UN_PROD_MIN08, 0) AS UN_PROD_MIN08 ,                               -- 非生産時間08（分）
    NVL( UN_PROD_MIN09, 0) AS UN_PROD_MIN09 ,                               -- 非生産時間09（分）
    NVL( UN_PROD_MIN10, 0) AS UN_PROD_MIN10 ,                               -- 非生産時間10（分）
    NVL( UN_WRK_MIN01, 0) AS UN_WRK_MIN01 ,                                 -- 非稼働時間01（分）
    NVL( UN_WRK_MIN02, 0) AS UN_WRK_MIN02 ,                                 -- 非稼働時間02（分）
    NVL( UN_WRK_MIN03, 0) AS UN_WRK_MIN03 ,                                 -- 非稼働時間03（分）
    NVL( UN_WRK_MIN04, 0) AS UN_WRK_MIN04 ,                                 -- 非稼働時間04（分）
    NVL( UN_WRK_MIN05, 0) AS UN_WRK_MIN05 ,                                 -- 非稼働時間05（分）
    NVL( UN_WRK_MIN06, 0) AS UN_WRK_MIN06 ,                                 -- 非稼働時間06（分）
    NVL( UN_WRK_MIN07, 0) AS UN_WRK_MIN07 ,                                 -- 非稼働時間07（分）
    NVL( UN_WRK_MIN08, 0) AS UN_WRK_MIN08 ,                                 -- 非稼働時間08（分）
    NVL( UN_WRK_MIN09, 0) AS UN_WRK_MIN09 ,                                 -- 非稼働時間09（分）
    NVL( UN_WRK_MIN10, 0) AS UN_WRK_MIN10 ,                                 -- 非稼働時間10（分）
    NVL( UN_WRK_MIN11, 0) AS UN_WRK_MIN11 ,                                 -- 非稼働時間11（分）
    NVL( UN_WRK_MIN12, 0) AS UN_WRK_MIN12 ,                                 -- 非稼働時間12（分）
    NVL( UN_WRK_MIN13, 0) AS UN_WRK_MIN13 ,                                 -- 非稼働時間13（分）
    NVL( UN_WRK_MIN14, 0) AS UN_WRK_MIN14 ,                                 -- 非稼働時間14（分）
    NVL( UN_WRK_MIN15, 0) AS UN_WRK_MIN15 ,                                 -- 非稼働時間15（分）
    NVL( MACH_STP_W_MIN01, 0) AS MACH_STP_W_MIN01 ,                         -- 設備停止-待ち時間01（分）
    NVL( MACH_STP_W_MIN02, 0) AS MACH_STP_W_MIN02 ,                         -- 設備停止-待ち時間02（分）
    NVL( MACH_STP_W_MIN03, 0) AS MACH_STP_W_MIN03 ,                         -- 設備停止-待ち時間03（分）
    NVL( MACH_STP_MT_MIN01, 0) AS MACH_STP_MT_MIN01 ,                       -- 設備停止-設備トラブル01（分）
    NVL( MACH_STP_MT_MIN02, 0) AS MACH_STP_MT_MIN02 ,                       -- 設備停止-設備トラブル02（分）
    NVL( MACH_STP_MT_MIN03, 0) AS MACH_STP_MT_MIN03 ,                       -- 設備停止-設備トラブル03（分）
    NVL( MACH_STP_HT_MIN01, 0) AS MACH_STP_HT_MIN01 ,                       -- 設備停止-人的トラブル01（分）
    NVL( MACH_STP_HT_MIN02, 0) AS MACH_STP_HT_MIN02 ,                       -- 設備停止-人的トラブル02（分）
    NVL( MACH_STP_HT_MIN03, 0) AS MACH_STP_HT_MIN03 ,                       -- 設備停止-人的トラブル03（分）
    NVL( MACH_STP_MA_MIN01, 0) AS MACH_STP_MA_MIN01 ,                       -- 設備停止-材料トラブル01（分）
    NVL( MACH_STP_MA_MIN02, 0) AS MACH_STP_MA_MIN02 ,                       -- 設備停止-材料トラブル02（分）
    NVL( MACH_STP_MA_MIN03, 0) AS MACH_STP_MA_MIN03 ,                       -- 設備停止-材料トラブル03（分）
    NVL( BAD_PROD_MIN01, 0) AS BAD_PROD_MIN01 ,                             -- 不良生産時間01（分）
    NVL( BAD_PROD_MIN02, 0) AS BAD_PROD_MIN02 ,                             -- 不良生産時間02（分）
    NVL( BAD_PROD_MIN03, 0) AS BAD_PROD_MIN03 ,                             -- 不良生産時間03（分）
    NVL( TACT, 0) AS TACT ,                                                 -- タクト
    M_ITEM01 ,                                                              -- モジュール品目01
    M_REVISION01 ,                                                          -- モジュール品目版数01
    M_ITEM02 ,                                                              -- モジュール品目02
    M_REVISION02 ,                                                          -- モジュール品目版数02
    M_ITEM03 ,                                                              -- モジュール品目03
    M_REVISION03 ,                                                          -- モジュール品目版数03
    M_ITEM04 ,                                                              -- モジュール品目04
    M_REVISION04 ,                                                          -- モジュール品目版数04
    M_ITEM05 ,                                                              -- モジュール品目05
    M_REVISION05 ,                                                          -- モジュール品目版数05
    M_ITEM06 ,                                                              -- モジュール品目06
    M_REVISION06 ,                                                          -- モジュール品目版数06
    M_ITEM07 ,                                                              -- モジュール品目07
    M_REVISION07 ,                                                          -- モジュール品目版数07
    M_ITEM08 ,                                                              -- モジュール品目08
    M_REVISION08 ,                                                          -- モジュール品目版数08
    M_ITEM09 ,                                                              -- モジュール品目09
    M_REVISION09 ,                                                          -- モジュール品目版数09
    M_ITEM10 ,                                                              -- モジュール品目10
    M_REVISION10 ,                                                          -- モジュール品目版数10
    FUNCTION01 ,                                                            -- 工程コード01
    FUNCTION02 ,                                                            -- 工程コード02
    FUNCTION03 ,                                                            -- 工程コード03
    FUNCTION04 ,                                                            -- 工程コード04
    FUNCTION05 ,                                                            -- 工程コード05
    FUNCTION06 ,                                                            -- 工程コード06
    FUNCTION07 ,                                                            -- 工程コード07
    FUNCTION08 ,                                                            -- 工程コード08
    FUNCTION09 ,                                                            -- 工程コード09
    FUNCTION10 ,                                                            -- 工程コード10
    NVL( IN_OUT_QTY01, 0) AS IN_OUT_QTY01 ,                                 -- 入出庫数01
    NVL( IN_OUT_QTY02, 0) AS IN_OUT_QTY02 ,                                 -- 入出庫数02
    NVL( IN_OUT_QTY03, 0) AS IN_OUT_QTY03 ,                                 -- 入出庫数03
    NVL( IN_OUT_QTY04, 0) AS IN_OUT_QTY04 ,                                 -- 入出庫数04
    NVL( IN_OUT_QTY05, 0) AS IN_OUT_QTY05 ,                                 -- 入出庫数05
    NVL( IN_OUT_QTY06, 0) AS IN_OUT_QTY06 ,                                 -- 入出庫数06
    NVL( IN_OUT_QTY07, 0) AS IN_OUT_QTY07 ,                                 -- 入出庫数07
    NVL( IN_OUT_QTY08, 0) AS IN_OUT_QTY08 ,                                 -- 入出庫数08
    NVL( IN_OUT_QTY09, 0) AS IN_OUT_QTY09 ,                                 -- 入出庫数09
    NVL( IN_OUT_QTY10, 0) AS IN_OUT_QTY10 ,                                 -- 入出庫数10
    IN_OUT_RSN_DIV01 ,                                                      -- 入出庫理由区分01
    IN_OUT_RSN_DIV02 ,                                                      -- 入出庫理由区分02
    IN_OUT_RSN_DIV03 ,                                                      -- 入出庫理由区分03
    IN_OUT_RSN_DIV04 ,                                                      -- 入出庫理由区分04
    IN_OUT_RSN_DIV05 ,                                                      -- 入出庫理由区分05
    IN_OUT_RSN_DIV06 ,                                                      -- 入出庫理由区分06
    IN_OUT_RSN_DIV07 ,                                                      -- 入出庫理由区分07
    IN_OUT_RSN_DIV08 ,                                                      -- 入出庫理由区分08
    IN_OUT_RSN_DIV09 ,                                                      -- 入出庫理由区分09
    IN_OUT_RSN_DIV10 ,                                                      -- 入出庫理由区分10
    CAR_NAME01 ,                                                            -- 車種名01
    CAR_NAME02 ,                                                            -- 車種名02
    CAR_NAME03 ,                                                            -- 車種名03
    CAR_NAME04 ,                                                            -- 車種名04
    CAR_NAME05 ,                                                            -- 車種名05
    CAR01 ,                                                                 -- 車種01
    CAR02 ,                                                                 -- 車種02
    CAR03 ,                                                                 -- 車種03
    CAR04 ,                                                                 -- 車種04
    CAR05 ,                                                                 -- 車種05
    BUDGET_GROUP_TO01 ,                                                     -- 出庫先予算単位コード01
    BUDGET_GROUP_TO02 ,                                                     -- 出庫先予算単位コード02
    BUDGET_GROUP_TO03 ,                                                     -- 出庫先予算単位コード03
    BUDGET_GROUP_TO04 ,                                                     -- 出庫先予算単位コード04
    BUDGET_GROUP_TO05 ,                                                     -- 出庫先予算単位コード05
    NVL( MAT_DEF_QTY01, 0) AS MAT_DEF_QTY01 ,                               -- 材料不良数量01
    NVL( MAT_DEF_QTY02, 0) AS MAT_DEF_QTY02 ,                               -- 材料不良数量02
    NVL( MAT_DEF_QTY03, 0) AS MAT_DEF_QTY03 ,                               -- 材料不良数量03
    NVL( MAT_DEF_QTY04, 0) AS MAT_DEF_QTY04 ,                               -- 材料不良数量04
    NVL( MAT_DEF_QTY05, 0) AS MAT_DEF_QTY05 ,                               -- 材料不良数量05
    NVL( MAT_DEF_QTY06, 0) AS MAT_DEF_QTY06 ,                               -- 材料不良数量06
    NVL( MAT_DEF_QTY07, 0) AS MAT_DEF_QTY07 ,                               -- 材料不良数量07
    NVL( MAT_DEF_QTY08, 0) AS MAT_DEF_QTY08 ,                               -- 材料不良数量08
    NVL( MAT_DEF_QTY09, 0) AS MAT_DEF_QTY09 ,                               -- 材料不良数量09
    NVL( MAT_DEF_QTY10, 0) AS MAT_DEF_QTY10 ,                               -- 材料不良数量10
    NVL( MAT_DEF_QTY11, 0) AS MAT_DEF_QTY11 ,                               -- 材料不良数量11
    NVL( MAT_DEF_QTY12, 0) AS MAT_DEF_QTY12 ,                               -- 材料不良数量12
    NVL( MAT_DEF_QTY13, 0) AS MAT_DEF_QTY13 ,                               -- 材料不良数量13
    NVL( MAT_DEF_QTY14, 0) AS MAT_DEF_QTY14 ,                               -- 材料不良数量14
    NVL( MAT_DEF_QTY15, 0) AS MAT_DEF_QTY15 ,                               -- 材料不良数量15
    NVL( MAT_DEF_QTY16, 0) AS MAT_DEF_QTY16 ,                               -- 材料不良数量16
    NVL( MAT_DEF_QTY17, 0) AS MAT_DEF_QTY17 ,                               -- 材料不良数量17
    NVL( MAT_DEF_QTY18, 0) AS MAT_DEF_QTY18 ,                               -- 材料不良数量18
    NVL( MAT_DEF_QTY19, 0) AS MAT_DEF_QTY19 ,                               -- 材料不良数量19
    NVL( MAT_DEF_QTY20, 0) AS MAT_DEF_QTY20 ,                               -- 材料不良数量20
    NVL( MAT_DEF_QTY21, 0) AS MAT_DEF_QTY21 ,                               -- 材料不良数量21
    NVL( MAT_DEF_QTY22, 0) AS MAT_DEF_QTY22 ,                               -- 材料不良数量22
    NVL( MAT_DEF_QTY23, 0) AS MAT_DEF_QTY23 ,                               -- 材料不良数量23
    NVL( MAT_DEF_QTY24, 0) AS MAT_DEF_QTY24 ,                               -- 材料不良数量24
    NVL( MAT_DEF_QTY25, 0) AS MAT_DEF_QTY25 ,                               -- 材料不良数量25
    NVL( MAT_DEF_QTY26, 0) AS MAT_DEF_QTY26 ,                               -- 材料不良数量26
    NVL( MAT_DEF_QTY27, 0) AS MAT_DEF_QTY27 ,                               -- 材料不良数量27
    NVL( MAT_DEF_QTY28, 0) AS MAT_DEF_QTY28 ,                               -- 材料不良数量28
    NVL( MAT_DEF_QTY29, 0) AS MAT_DEF_QTY29 ,                               -- 材料不良数量29
    NVL( MAT_DEF_QTY30, 0) AS MAT_DEF_QTY30 ,                               -- 材料不良数量30
    LINK_FLG ,                                                              -- 連携フラグ
    TIGHTENED_FLG ,                                                         -- 月締フラグ
    NOTE01 ,                                                                -- 備考01
    NOTE02 ,                                                                -- 備考02
    NOTE03 ,                                                                -- 備考03
    NOTE04 ,                                                                -- 備考04
    NOTE05 ,                                                                -- 備考05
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
  FROM C_U250D
;

