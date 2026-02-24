------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（ECU）
-- 　　英名（実名）：ZV_C_U231D
--                                   2015/08/24(Mon) 17:13:03
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U231D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U231D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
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
    NVL( MACH_CAPA, 0) AS MACH_CAPA ,                                       -- 設備能力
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
    NVL( UN_PROD_MIN11, 0) AS UN_PROD_MIN11 ,                               -- 非生産時間11（分）
    NVL( UN_PROD_MIN12, 0) AS UN_PROD_MIN12 ,                               -- 非生産時間12（分）
    NVL( UN_PROD_MIN13, 0) AS UN_PROD_MIN13 ,                               -- 非生産時間13（分）
    NVL( UN_PROD_MIN14, 0) AS UN_PROD_MIN14 ,                               -- 非生産時間14（分）
    NVL( UN_PROD_MIN15, 0) AS UN_PROD_MIN15 ,                               -- 非生産時間15（分）
    NVL( UN_PROD_MIN16, 0) AS UN_PROD_MIN16 ,                               -- 非生産時間16（分）
    NVL( UN_PROD_MIN17, 0) AS UN_PROD_MIN17 ,                               -- 非生産時間17（分）
    NVL( UN_PROD_MIN18, 0) AS UN_PROD_MIN18 ,                               -- 非生産時間18（分）
    NVL( UN_PROD_MIN19, 0) AS UN_PROD_MIN19 ,                               -- 非生産時間19（分）
    NVL( UN_PROD_MIN20, 0) AS UN_PROD_MIN20 ,                               -- 非生産時間20（分）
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
    NVL( UN_WRK_MIN16, 0) AS UN_WRK_MIN16 ,                                 -- 非稼働時間16（分）
    NVL( UN_WRK_MIN17, 0) AS UN_WRK_MIN17 ,                                 -- 非稼働時間17（分）
    NVL( UN_WRK_MIN18, 0) AS UN_WRK_MIN18 ,                                 -- 非稼働時間18（分）
    NVL( UN_WRK_MIN19, 0) AS UN_WRK_MIN19 ,                                 -- 非稼働時間19（分）
    NVL( UN_WRK_MIN20, 0) AS UN_WRK_MIN20 ,                                 -- 非稼働時間20（分）
    NVL( UN_WRK_MIN21, 0) AS UN_WRK_MIN21 ,                                 -- 非稼働時間21（分）
    NVL( UN_WRK_MIN22, 0) AS UN_WRK_MIN22 ,                                 -- 非稼働時間22（分）
    NVL( UN_WRK_MIN23, 0) AS UN_WRK_MIN23 ,                                 -- 非稼働時間23（分）
    NVL( UN_WRK_MIN24, 0) AS UN_WRK_MIN24 ,                                 -- 非稼働時間24（分）
    NVL( UN_WRK_MIN25, 0) AS UN_WRK_MIN25 ,                                 -- 非稼働時間25（分）
    NVL( UN_WRK_MIN26, 0) AS UN_WRK_MIN26 ,                                 -- 非稼働時間26（分）
    NVL( UN_WRK_MIN27, 0) AS UN_WRK_MIN27 ,                                 -- 非稼働時間27（分）
    NVL( UN_WRK_MIN28, 0) AS UN_WRK_MIN28 ,                                 -- 非稼働時間28（分）
    NVL( UN_WRK_MIN29, 0) AS UN_WRK_MIN29 ,                                 -- 非稼働時間29（分）
    NVL( UN_WRK_MIN30, 0) AS UN_WRK_MIN30 ,                                 -- 非稼働時間30（分）
    NVL( WRK_TIME_MIN01, 0) AS WRK_TIME_MIN01 ,                             -- 勤務時間01（分）
    NVL( WRK_TIME_MIN02, 0) AS WRK_TIME_MIN02 ,                             -- 勤務時間02（分）
    NVL( OVER_TIME_MIN01, 0) AS OVER_TIME_MIN01 ,                           -- 残業時間01（分）
    NVL( OVER_TIME_MIN02, 0) AS OVER_TIME_MIN02 ,                           -- 残業時間02（分）
    NVL( MACH_STP_W_MIN01, 0) AS MACH_STP_W_MIN01 ,                         -- 設備停止-待ち時間01（分）
    NVL( MACH_STP_W_MIN02, 0) AS MACH_STP_W_MIN02 ,                         -- 設備停止-待ち時間02（分）
    NVL( MACH_STP_W_MIN03, 0) AS MACH_STP_W_MIN03 ,                         -- 設備停止-待ち時間03（分）
    NVL( MACH_STP_W_MIN04, 0) AS MACH_STP_W_MIN04 ,                         -- 設備停止-待ち時間04（分）
    NVL( MACH_STP_W_MIN05, 0) AS MACH_STP_W_MIN05 ,                         -- 設備停止-待ち時間05（分）
    NVL( MACH_STP_W_MIN06, 0) AS MACH_STP_W_MIN06 ,                         -- 設備停止-待ち時間06（分）
    NVL( MACH_STP_W_MIN07, 0) AS MACH_STP_W_MIN07 ,                         -- 設備停止-待ち時間07（分）
    NVL( MACH_STP_W_MIN08, 0) AS MACH_STP_W_MIN08 ,                         -- 設備停止-待ち時間08（分）
    NVL( MACH_STP_W_MIN09, 0) AS MACH_STP_W_MIN09 ,                         -- 設備停止-待ち時間09（分）
    NVL( MACH_STP_W_MIN10, 0) AS MACH_STP_W_MIN10 ,                         -- 設備停止-待ち時間10（分）
    NVL( MACH_STP_MT_MIN01, 0) AS MACH_STP_MT_MIN01 ,                       -- 設備停止-設備トラブル01（分）
    NVL( MACH_STP_MT_MIN02, 0) AS MACH_STP_MT_MIN02 ,                       -- 設備停止-設備トラブル02（分）
    NVL( MACH_STP_MT_MIN03, 0) AS MACH_STP_MT_MIN03 ,                       -- 設備停止-設備トラブル03（分）
    NVL( MACH_STP_MT_MIN04, 0) AS MACH_STP_MT_MIN04 ,                       -- 設備停止-設備トラブル04（分）
    NVL( MACH_STP_MT_MIN05, 0) AS MACH_STP_MT_MIN05 ,                       -- 設備停止-設備トラブル05（分）
    NVL( MACH_STP_MT_MIN06, 0) AS MACH_STP_MT_MIN06 ,                       -- 設備停止-設備トラブル06（分）
    NVL( MACH_STP_HT_MIN01, 0) AS MACH_STP_HT_MIN01 ,                       -- 設備停止-人的トラブル01（分）
    NVL( MACH_STP_HT_MIN02, 0) AS MACH_STP_HT_MIN02 ,                       -- 設備停止-人的トラブル02（分）
    NVL( MACH_STP_HT_MIN03, 0) AS MACH_STP_HT_MIN03 ,                       -- 設備停止-人的トラブル03（分）
    NVL( MACH_STP_HT_MIN04, 0) AS MACH_STP_HT_MIN04 ,                       -- 設備停止-人的トラブル04（分）
    NVL( MACH_STP_HT_MIN05, 0) AS MACH_STP_HT_MIN05 ,                       -- 設備停止-人的トラブル05（分）
    NVL( MACH_STP_HT_MIN06, 0) AS MACH_STP_HT_MIN06 ,                       -- 設備停止-人的トラブル06（分）
    NVL( MACH_STP_MA_MIN01, 0) AS MACH_STP_MA_MIN01 ,                       -- 設備停止-材料トラブル01（分）
    NVL( MACH_STP_MA_MIN02, 0) AS MACH_STP_MA_MIN02 ,                       -- 設備停止-材料トラブル02（分）
    NVL( MACH_STP_MA_MIN03, 0) AS MACH_STP_MA_MIN03 ,                       -- 設備停止-材料トラブル03（分）
    NVL( MACH_STP_MA_MIN04, 0) AS MACH_STP_MA_MIN04 ,                       -- 設備停止-材料トラブル04（分）
    NVL( MACH_STP_MA_MIN05, 0) AS MACH_STP_MA_MIN05 ,                       -- 設備停止-材料トラブル05（分）
    NVL( MACH_STP_MA_MIN06, 0) AS MACH_STP_MA_MIN06 ,                       -- 設備停止-材料トラブル06（分）
    NVL( BAD_PROD_MIN01, 0) AS BAD_PROD_MIN01 ,                             -- 不良生産時間01（分）
    NVL( BAD_PROD_MIN02, 0) AS BAD_PROD_MIN02 ,                             -- 不良生産時間02（分）
    NVL( BAD_PROD_MIN03, 0) AS BAD_PROD_MIN03 ,                             -- 不良生産時間03（分）
    NVL( BAD_PROD_MIN04, 0) AS BAD_PROD_MIN04 ,                             -- 不良生産時間04（分）
    NVL( BAD_PROD_MIN05, 0) AS BAD_PROD_MIN05 ,                             -- 不良生産時間05（分）
    NVL( BAD_PROD_MIN06, 0) AS BAD_PROD_MIN06 ,                             -- 不良生産時間06（分）
    NOTE ,                                                                  -- 備考
    LINK_FLG ,                                                              -- 連携フラグ
    TIGHTENED_FLG ,                                                         -- 月締フラグ
    USER_ALPHA1 ,                                                           -- ユーザ文字１
    USER_ALPHA2 ,                                                           -- ユーザ文字２
    USER_ALPHA3 ,                                                           -- ユーザ文字３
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
  FROM C_U231D
;

