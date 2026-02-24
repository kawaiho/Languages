------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（源泉-負極）
-- 　　英名（実名）：ZV_C_U203D
--                                   2014/05/21(Wed) 15:13:39
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U203D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U203D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    NVL( OPE_SEQ, 0) AS OPE_SEQ ,                                           -- 工程コード順序
    PROD_DATE ,                                                             -- 生産日
    MACHINE_NUM ,                                                           -- 号機番号
    FUNCTION_ ,                                                             -- 工程コード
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
    NVL( UN_WRK_MIN01, 0) AS UN_WRK_MIN01 ,                                 -- 非可動時間01（分）
    NVL( UN_WRK_MIN02, 0) AS UN_WRK_MIN02 ,                                 -- 非可動時間02（分）
    NVL( UN_WRK_MIN03, 0) AS UN_WRK_MIN03 ,                                 -- 非可動時間03（分）
    NVL( UN_WRK_MIN04, 0) AS UN_WRK_MIN04 ,                                 -- 非可動時間04（分）
    NVL( UN_WRK_MIN05, 0) AS UN_WRK_MIN05 ,                                 -- 非可動時間05（分）
    NVL( UN_WRK_MIN06, 0) AS UN_WRK_MIN06 ,                                 -- 非可動時間06（分）
    NVL( UN_WRK_MIN07, 0) AS UN_WRK_MIN07 ,                                 -- 非可動時間07（分）
    NVL( UN_WRK_MIN08, 0) AS UN_WRK_MIN08 ,                                 -- 非可動時間08（分）
    NVL( UN_WRK_MIN09, 0) AS UN_WRK_MIN09 ,                                 -- 非可動時間09（分）
    NVL( UN_WRK_MIN10, 0) AS UN_WRK_MIN10 ,                                 -- 非可動時間10（分）
    NVL( UN_WRK_MIN11, 0) AS UN_WRK_MIN11 ,                                 -- 非可動時間11（分）
    NVL( UN_WRK_MIN12, 0) AS UN_WRK_MIN12 ,                                 -- 非可動時間12（分）
    NVL( UN_WRK_MIN13, 0) AS UN_WRK_MIN13 ,                                 -- 非可動時間13（分）
    NVL( UN_WRK_MIN14, 0) AS UN_WRK_MIN14 ,                                 -- 非可動時間14（分）
    NVL( UN_WRK_MIN15, 0) AS UN_WRK_MIN15 ,                                 -- 非可動時間15（分）
    NVL( UN_WRK_MIN16, 0) AS UN_WRK_MIN16 ,                                 -- 非可動時間16（分）
    NVL( UN_WRK_MIN17, 0) AS UN_WRK_MIN17 ,                                 -- 非可動時間17（分）
    NVL( UN_WRK_MIN18, 0) AS UN_WRK_MIN18 ,                                 -- 非可動時間18（分）
    NVL( UN_WRK_MIN19, 0) AS UN_WRK_MIN19 ,                                 -- 非可動時間19（分）
    NVL( UN_WRK_MIN20, 0) AS UN_WRK_MIN20 ,                                 -- 非可動時間20（分）
    NVL( MACH_STP_W_MIN01, 0) AS MACH_STP_W_MIN01 ,                         -- 設備停止-待ち時間01（分）
    NVL( MACH_STP_W_MIN02, 0) AS MACH_STP_W_MIN02 ,                         -- 設備停止-待ち時間02（分）
    NVL( MACH_STP_W_MIN03, 0) AS MACH_STP_W_MIN03 ,                         -- 設備停止-待ち時間03（分）
    NVL( MACH_STP_W_MIN04, 0) AS MACH_STP_W_MIN04 ,                         -- 設備停止-待ち時間04（分）
    NVL( MACH_STP_W_MIN05, 0) AS MACH_STP_W_MIN05 ,                         -- 設備停止-待ち時間05（分）
    NVL( MACH_STP_MT_MIN01, 0) AS MACH_STP_MT_MIN01 ,                       -- 設備停止-設備トラブル01（分）
    NVL( MACH_STP_MT_MIN02, 0) AS MACH_STP_MT_MIN02 ,                       -- 設備停止-設備トラブル02（分）
    NVL( MACH_STP_MT_MIN03, 0) AS MACH_STP_MT_MIN03 ,                       -- 設備停止-設備トラブル03（分）
    NVL( MACH_STP_MT_MIN04, 0) AS MACH_STP_MT_MIN04 ,                       -- 設備停止-設備トラブル04（分）
    NVL( MACH_STP_MT_MIN05, 0) AS MACH_STP_MT_MIN05 ,                       -- 設備停止-設備トラブル05（分）
    NVL( MACH_STP_HT_MIN01, 0) AS MACH_STP_HT_MIN01 ,                       -- 設備停止-人的トラブル01（分）
    NVL( MACH_STP_HT_MIN02, 0) AS MACH_STP_HT_MIN02 ,                       -- 設備停止-人的トラブル02（分）
    NVL( MACH_STP_HT_MIN03, 0) AS MACH_STP_HT_MIN03 ,                       -- 設備停止-人的トラブル03（分）
    NVL( MACH_STP_HT_MIN04, 0) AS MACH_STP_HT_MIN04 ,                       -- 設備停止-人的トラブル04（分）
    NVL( MACH_STP_HT_MIN05, 0) AS MACH_STP_HT_MIN05 ,                       -- 設備停止-人的トラブル05（分）
    NVL( MACH_STP_MA_MIN01, 0) AS MACH_STP_MA_MIN01 ,                       -- 設備停止-材料トラブル01（分）
    NVL( MACH_STP_MA_MIN02, 0) AS MACH_STP_MA_MIN02 ,                       -- 設備停止-材料トラブル02（分）
    NVL( MACH_STP_MA_MIN03, 0) AS MACH_STP_MA_MIN03 ,                       -- 設備停止-材料トラブル03（分）
    NVL( MACH_STP_MA_MIN04, 0) AS MACH_STP_MA_MIN04 ,                       -- 設備停止-材料トラブル04（分）
    NVL( MACH_STP_MA_MIN05, 0) AS MACH_STP_MA_MIN05 ,                       -- 設備停止-材料トラブル05（分）
    NVL( BAD_PROD_MIN01, 0) AS BAD_PROD_MIN01 ,                             -- 不良生産時間01（分）
    NVL( BAD_PROD_MIN02, 0) AS BAD_PROD_MIN02 ,                             -- 不良生産時間02（分）
    NVL( BAD_PROD_MIN03, 0) AS BAD_PROD_MIN03 ,                             -- 不良生産時間03（分）
    NVL( UNKNOWN_MIN01, 0) AS UNKNOWN_MIN01 ,                               -- 不明時間01（分）
    NVL( UNKNOWN_MIN02, 0) AS UNKNOWN_MIN02 ,                               -- 不明時間02（分）
    NVL( UNKNOWN_MIN03, 0) AS UNKNOWN_MIN03 ,                               -- 不明時間03（分）
    NVL( OFFICE_MIN01, 0) AS OFFICE_MIN01 ,                                 -- 勤務時間01（分）
    NVL( OFFICE_MIN02, 0) AS OFFICE_MIN02 ,                                 -- 勤務時間02（分）
    NVL( OFFICE_MIN03, 0) AS OFFICE_MIN03 ,                                 -- 勤務時間03（分）
    NVL( MACH_CAPA01, 0) AS MACH_CAPA01 ,                                   -- 設備能力01
    NVL( MACH_CAPA02, 0) AS MACH_CAPA02 ,                                   -- 設備能力02
    MACH_CAPA_UM01 ,                                                        -- 設備能力単位01
    MACH_CAPA_UM02 ,                                                        -- 設備能力単位02
    NVL( EQUIP_STOP, 0) AS EQUIP_STOP ,                                     -- 設備停止回数
    NVL( OTHER_QTY01, 0) AS OTHER_QTY01 ,                                   -- その他数量01
    NVL( OTHER_QTY02, 0) AS OTHER_QTY02 ,                                   -- その他数量02
    NVL( OTHER_QTY03, 0) AS OTHER_QTY03 ,                                   -- その他数量03
    NVL( OTHER_QTY04, 0) AS OTHER_QTY04 ,                                   -- その他数量04
    NVL( OTHER_QTY05, 0) AS OTHER_QTY05 ,                                   -- その他数量05
    NVL( OTHER_QTY06, 0) AS OTHER_QTY06 ,                                   -- その他数量06
    NVL( OTHER_QTY07, 0) AS OTHER_QTY07 ,                                   -- その他数量07
    NVL( OTHER_QTY08, 0) AS OTHER_QTY08 ,                                   -- その他数量08
    NVL( OTHER_QTY09, 0) AS OTHER_QTY09 ,                                   -- その他数量09
    NVL( OTHER_QTY10, 0) AS OTHER_QTY10 ,                                   -- その他数量10
    OTHER_ALPHA01 ,                                                         -- その他英字01
    OTHER_ALPHA02 ,                                                         -- その他英字02
    OTHER_ALPHA03 ,                                                         -- その他英字03
    OTHER_ALPHA04 ,                                                         -- その他英字04
    OTHER_ALPHA05 ,                                                         -- その他英字05
    OTHER_ALPHA06 ,                                                         -- その他英字06
    OTHER_ALPHA07 ,                                                         -- その他英字07
    OTHER_ALPHA08 ,                                                         -- その他英字08
    OTHER_ALPHA09 ,                                                         -- その他英字09
    OTHER_ALPHA10 ,                                                         -- その他英字10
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
  FROM C_U203D
;

