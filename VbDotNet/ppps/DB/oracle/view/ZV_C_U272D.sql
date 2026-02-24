------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報勤務別実績情報（円筒・組立）
-- 　　英名（実名）：ZV_C_U272D
--                                   2014/09/24(Wed) 13:08:10
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U272D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U272D
    AS 
SELECT 
    CCN ,                                                                   -- 会社コード
    BUDGET_GROUP ,                                                          -- 予算単位コード
    LINE ,                                                                  -- ラインコード
    PROD_DATE ,                                                             -- 生産日
    NVL( WRK_KIND_SEQ, 0) AS WRK_KIND_SEQ ,                                 -- 勤務種別順序
    WRK_KIND ,                                                              -- 勤務種別
    NVL( TOTAL_MOV_TIME01, 0) AS TOTAL_MOV_TIME01 ,                         -- 総可動時間01（分）
    NVL( TOTAL_MOV_TIME02, 0) AS TOTAL_MOV_TIME02 ,                         -- 総可動時間02（分）
    NVL( TOTAL_MOV_TIME03, 0) AS TOTAL_MOV_TIME03 ,                         -- 総可動時間03（分）
    NVL( TOTAL_MOV_TIME04, 0) AS TOTAL_MOV_TIME04 ,                         -- 総可動時間04（分）
    NVL( TOTAL_MOV_TIME05, 0) AS TOTAL_MOV_TIME05 ,                         -- 総可動時間05（分）
    NVL( MOV_RATE01, 0) AS MOV_RATE01 ,                                     -- 可動率01（分）
    NVL( MOV_RATE02, 0) AS MOV_RATE02 ,                                     -- 可動率02（分）
    NVL( MOV_RATE03, 0) AS MOV_RATE03 ,                                     -- 可動率03（分）
    NVL( MOV_RATE04, 0) AS MOV_RATE04 ,                                     -- 可動率04（分）
    NVL( MOV_RATE05, 0) AS MOV_RATE05 ,                                     -- 可動率05（分）
    NVL( UN_WRK01, 0) AS UN_WRK01 ,                                         -- 非稼働時間01（分）
    NVL( UN_WRK02, 0) AS UN_WRK02 ,                                         -- 非稼働時間02（分）
    NVL( UN_WRK03, 0) AS UN_WRK03 ,                                         -- 非稼働時間03（分）
    NVL( UN_WRK04, 0) AS UN_WRK04 ,                                         -- 非稼働時間04（分）
    NVL( UN_WRK05, 0) AS UN_WRK05 ,                                         -- 非稼働時間05（分）
    NVL( UN_PROD01, 0) AS UN_PROD01 ,                                       -- 非生産時間01（分）
    NVL( UN_PROD02, 0) AS UN_PROD02 ,                                       -- 非生産時間02（分）
    NVL( UN_PROD03, 0) AS UN_PROD03 ,                                       -- 非生産時間03（分）
    NVL( UN_PROD04, 0) AS UN_PROD04 ,                                       -- 非生産時間04（分）
    NVL( UN_PROD05, 0) AS UN_PROD05 ,                                       -- 非生産時間05（分）
    NVL( UN_PROD06, 0) AS UN_PROD06 ,                                       -- 非生産時間06（分）
    NVL( UN_PROD07, 0) AS UN_PROD07 ,                                       -- 非生産時間07（分）
    NVL( UN_PROD08, 0) AS UN_PROD08 ,                                       -- 非生産時間08（分）
    NVL( UN_PROD09, 0) AS UN_PROD09 ,                                       -- 非生産時間09（分）
    NVL( UN_PROD10, 0) AS UN_PROD10 ,                                       -- 非生産時間10（分）
    NVL( EARLY_SHIFT_TIME01, 0) AS EARLY_SHIFT_TIME01 ,                     -- 早出時間01（人）
    NVL( EARLY_SHIFT_TIME02, 0) AS EARLY_SHIFT_TIME02 ,                     -- 早出時間02（人）
    NVL( EARLY_SHIFT_TIME03, 0) AS EARLY_SHIFT_TIME03 ,                     -- 早出時間03（人）
    NVL( EARLY_SHIFT_TIME04, 0) AS EARLY_SHIFT_TIME04 ,                     -- 早出時間04（人）
    NVL( EARLY_SHIFT_TIME05, 0) AS EARLY_SHIFT_TIME05 ,                     -- 早出時間05（人）
    NVL( EQUI_STP_TIME01, 0) AS EQUI_STP_TIME01 ,                           -- 設備停止時間01（分）
    NVL( EQUI_STP_TIME02, 0) AS EQUI_STP_TIME02 ,                           -- 設備停止時間02（分）
    NVL( EQUI_STP_TIME03, 0) AS EQUI_STP_TIME03 ,                           -- 設備停止時間03（分）
    NVL( EQUI_STP_TIME04, 0) AS EQUI_STP_TIME04 ,                           -- 設備停止時間04（分）
    NVL( EQUI_STP_TIME05, 0) AS EQUI_STP_TIME05 ,                           -- 設備停止時間05（分）
    NVL( OPERATE01, 0) AS OPERATE01 ,                                       -- 稼動人員01（人）
    NVL( OPERATE02, 0) AS OPERATE02 ,                                       -- 稼動人員02（人）
    NVL( OPERATE03, 0) AS OPERATE03 ,                                       -- 稼動人員03（人）
    NVL( OPERATE04, 0) AS OPERATE04 ,                                       -- 稼動人員04（人）
    NVL( OPERATE05, 0) AS OPERATE05 ,                                       -- 稼動人員05（人）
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
  FROM C_U272D
;

