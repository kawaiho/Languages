------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（組立・B・2.7）
-- 　　英名（実名）：ZV_C_U215D
--                                   2015/08/20(Thu) 16:20:47
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U215D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U215D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    ZONE_CD ,                                                               -- ゾーンコード
    RTG_LINE ,                                                              -- ラインコード
    HPL ,                                                                   -- 電池区分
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
    FUNCTION11 ,                                                            -- 工程コード11
    FUNCTION12 ,                                                            -- 工程コード12
    FUNCTION13 ,                                                            -- 工程コード13
    FUNCTION14 ,                                                            -- 工程コード14
    FUNCTION15 ,                                                            -- 工程コード15
    FUNCTION16 ,                                                            -- 工程コード16
    FUNCTION17 ,                                                            -- 工程コード17
    FUNCTION18 ,                                                            -- 工程コード18
    FUNCTION19 ,                                                            -- 工程コード19
    FUNCTION20 ,                                                            -- 工程コード20
    FUNCTION21 ,                                                            -- 工程コード21
    FUNCTION22 ,                                                            -- 工程コード22
    FUNCTION23 ,                                                            -- 工程コード23
    FUNCTION24 ,                                                            -- 工程コード24
    FUNCTION25 ,                                                            -- 工程コード25
    NVL( PROD_MIN01, 0) AS PROD_MIN01 ,                                     -- 生産時間01（分）
    NVL( PROD_MIN02, 0) AS PROD_MIN02 ,                                     -- 生産時間02（分）
    NVL( PROD_MIN03, 0) AS PROD_MIN03 ,                                     -- 生産時間03（分）
    NVL( PROD_MIN04, 0) AS PROD_MIN04 ,                                     -- 生産時間04（分）
    NVL( PROD_MIN05, 0) AS PROD_MIN05 ,                                     -- 生産時間05（分）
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
    NVL( MACH_STP_W_MIN01, 0) AS MACH_STP_W_MIN01 ,                         -- 設備停止-待ち時間01（分）
    NVL( MACH_STP_W_MIN02, 0) AS MACH_STP_W_MIN02 ,                         -- 設備停止-待ち時間02（分）
    NVL( MACH_STP_W_MIN03, 0) AS MACH_STP_W_MIN03 ,                         -- 設備停止-待ち時間03（分）
    NVL( MACH_STP_W_MIN04, 0) AS MACH_STP_W_MIN04 ,                         -- 設備停止-待ち時間04（分）
    NVL( MACH_STP_W_MIN05, 0) AS MACH_STP_W_MIN05 ,                         -- 設備停止-待ち時間05（分）
    NVL( MACH_STP_W_MIN06, 0) AS MACH_STP_W_MIN06 ,                         -- 設備停止-待ち時間06（分）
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
    NVL( UNKNOWN_MIN01, 0) AS UNKNOWN_MIN01 ,                               -- 不明時間01（分）
    NVL( UNKNOWN_MIN02, 0) AS UNKNOWN_MIN02 ,                               -- 不明時間02（分）
    NVL( UNKNOWN_MIN03, 0) AS UNKNOWN_MIN03 ,                               -- 不明時間03（分）
    NVL( CELL_UNPUT_QTY, 0) AS CELL_UNPUT_QTY ,                             -- セル受入数
    NVL( LAST_MONTH_STOCK_QTY, 0) AS LAST_MONTH_STOCK_QTY ,                 -- 前月在庫数
    NVL( TOTAL_WIP_STOCK_QTY, 0) AS TOTAL_WIP_STOCK_QTY ,                   -- 合計仕掛在庫
    NVL( MAT_LOSS_QTY01, 0) AS MAT_LOSS_QTY01 ,                             -- 材料不良数量01
    NVL( MAT_LOSS_QTY02, 0) AS MAT_LOSS_QTY02 ,                             -- 材料不良数量02
    NVL( MAT_LOSS_QTY03, 0) AS MAT_LOSS_QTY03 ,                             -- 材料不良数量03
    NVL( MAT_LOSS_QTY04, 0) AS MAT_LOSS_QTY04 ,                             -- 材料不良数量04
    NVL( MAT_LOSS_QTY05, 0) AS MAT_LOSS_QTY05 ,                             -- 材料不良数量05
    NVL( MACH_STP_SUPPORT01, 0) AS MACH_STP_SUPPORT01 ,                     -- 設備故障対応01
    NVL( MACH_STP_SUPPORT02, 0) AS MACH_STP_SUPPORT02 ,                     -- 設備故障対応02
    NVL( MACH_STP_SUPPORT03, 0) AS MACH_STP_SUPPORT03 ,                     -- 設備故障対応03
    NVL( MACH_STP_SUPPORT04, 0) AS MACH_STP_SUPPORT04 ,                     -- 設備故障対応04
    NVL( MACH_STP_SUPPORT05, 0) AS MACH_STP_SUPPORT05 ,                     -- 設備故障対応05
    NVL( MACH_STP_SUPPORT06, 0) AS MACH_STP_SUPPORT06 ,                     -- 設備故障対応06
    NVL( MACH_STP_SUPPORT07, 0) AS MACH_STP_SUPPORT07 ,                     -- 設備故障対応07
    NVL( MACH_STP_SUPPORT08, 0) AS MACH_STP_SUPPORT08 ,                     -- 設備故障対応08
    NVL( MACH_STP_SUPPORT09, 0) AS MACH_STP_SUPPORT09 ,                     -- 設備故障対応09
    NVL( MACH_STP_SUPPORT10, 0) AS MACH_STP_SUPPORT10 ,                     -- 設備故障対応10
    NVL( MACH_STP_SUPPORT11, 0) AS MACH_STP_SUPPORT11 ,                     -- 設備故障対応11
    NVL( MACH_STP_SUPPORT12, 0) AS MACH_STP_SUPPORT12 ,                     -- 設備故障対応12
    NVL( MACH_STP_SUPPORT13, 0) AS MACH_STP_SUPPORT13 ,                     -- 設備故障対応13
    NVL( MACH_STP_SUPPORT14, 0) AS MACH_STP_SUPPORT14 ,                     -- 設備故障対応14
    NVL( MACH_STP_SUPPORT15, 0) AS MACH_STP_SUPPORT15 ,                     -- 設備故障対応15
    NVL( MACH_STP_SUPPORT16, 0) AS MACH_STP_SUPPORT16 ,                     -- 設備故障対応16
    NVL( MACH_STP_SUPPORT17, 0) AS MACH_STP_SUPPORT17 ,                     -- 設備故障対応17
    NVL( MACH_STP_SUPPORT18, 0) AS MACH_STP_SUPPORT18 ,                     -- 設備故障対応18
    NVL( MACH_STP_SUPPORT19, 0) AS MACH_STP_SUPPORT19 ,                     -- 設備故障対応19
    NVL( MACH_STP_SUPPORT20, 0) AS MACH_STP_SUPPORT20 ,                     -- 設備故障対応20
    NVL( MACH_STP_SUPPORT21, 0) AS MACH_STP_SUPPORT21 ,                     -- 設備故障対応21
    NVL( MACH_STP_SUPPORT22, 0) AS MACH_STP_SUPPORT22 ,                     -- 設備故障対応22
    NVL( MACH_STP_SUPPORT23, 0) AS MACH_STP_SUPPORT23 ,                     -- 設備故障対応23
    NVL( MACH_STP_SUPPORT24, 0) AS MACH_STP_SUPPORT24 ,                     -- 設備故障対応24
    NVL( MACH_STP_SUPPORT25, 0) AS MACH_STP_SUPPORT25 ,                     -- 設備故障対応25
    NVL( WELDER_HRS01, 0) AS WELDER_HRS01 ,                                 -- 溶接機-時間01
    NVL( WELDER_HRS02, 0) AS WELDER_HRS02 ,                                 -- 溶接機-時間02
    NVL( WELDER_HRS03, 0) AS WELDER_HRS03 ,                                 -- 溶接機-時間03
    NVL( WELDER_HRS04, 0) AS WELDER_HRS04 ,                                 -- 溶接機-時間04
    NVL( WELDER_HRS05, 0) AS WELDER_HRS05 ,                                 -- 溶接機-時間05
    NVL( WELDER_HRS06, 0) AS WELDER_HRS06 ,                                 -- 溶接機-時間06
    NVL( WELDER_HRS07, 0) AS WELDER_HRS07 ,                                 -- 溶接機-時間07
    NVL( WELDER_HRS08, 0) AS WELDER_HRS08 ,                                 -- 溶接機-時間08
    NVL( WELDER_HRS09, 0) AS WELDER_HRS09 ,                                 -- 溶接機-時間09
    NVL( WELDER_HRS10, 0) AS WELDER_HRS10 ,                                 -- 溶接機-時間10
    NVL( WELDER_HRS11, 0) AS WELDER_HRS11 ,                                 -- 溶接機-時間11
    NVL( WELDER_HRS12, 0) AS WELDER_HRS12 ,                                 -- 溶接機-時間12
    NVL( WELDER_HRS13, 0) AS WELDER_HRS13 ,                                 -- 溶接機-時間13
    NVL( WELDER_CNT01, 0) AS WELDER_CNT01 ,                                 -- 溶接機-回数01
    NVL( WELDER_CNT02, 0) AS WELDER_CNT02 ,                                 -- 溶接機-回数02
    NVL( WELDER_CNT03, 0) AS WELDER_CNT03 ,                                 -- 溶接機-回数03
    NVL( WELDER_CNT04, 0) AS WELDER_CNT04 ,                                 -- 溶接機-回数04
    NVL( WELDER_CNT05, 0) AS WELDER_CNT05 ,                                 -- 溶接機-回数05
    NVL( WELDER_CNT06, 0) AS WELDER_CNT06 ,                                 -- 溶接機-回数06
    NVL( WELDER_CNT07, 0) AS WELDER_CNT07 ,                                 -- 溶接機-回数07
    NVL( WELDER_CNT08, 0) AS WELDER_CNT08 ,                                 -- 溶接機-回数08
    NVL( WELDER_CNT09, 0) AS WELDER_CNT09 ,                                 -- 溶接機-回数09
    NVL( WELDER_CNT10, 0) AS WELDER_CNT10 ,                                 -- 溶接機-回数10
    NVL( WELDER_CNT11, 0) AS WELDER_CNT11 ,                                 -- 溶接機-回数11
    NVL( WELDER_CNT12, 0) AS WELDER_CNT12 ,                                 -- 溶接機-回数12
    NVL( WELDER_CNT13, 0) AS WELDER_CNT13 ,                                 -- 溶接機-回数13
    NVL( OFFICE_MIN01, 0) AS OFFICE_MIN01 ,                                 -- 勤務時間01（分）
    NVL( OFFICE_MIN02, 0) AS OFFICE_MIN02 ,                                 -- 勤務時間02（分）
    NVL( OFFICE_MIN03, 0) AS OFFICE_MIN03 ,                                 -- 勤務時間03（分）
    MEMO01 ,                                                                -- 備考01
    MEMO02 ,                                                                -- 備考02
    MEMO03 ,                                                                -- 備考03
    MEMO04 ,                                                                -- 備考04
    MEMO05 ,                                                                -- 備考05
    MEMO06 ,                                                                -- 備考06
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
  FROM C_U215D
;

