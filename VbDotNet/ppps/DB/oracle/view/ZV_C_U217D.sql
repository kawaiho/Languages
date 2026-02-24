------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（充放電）
-- 　　英名（実名）：ZV_C_U217D
--                                   2014/05/21(Wed) 15:13:51
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U217D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U217D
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
    RTG_LINE1 ,                                                             -- ラインコード1
    RTG_LINE2 ,                                                             -- ラインコード2
    RTG_LINE3 ,                                                             -- ラインコード3
    RTG_LINE4 ,                                                             -- ラインコード4
    RTG_LINE5 ,                                                             -- ラインコード5
    ITEM_TYPE01 ,                                                           -- 品目種別01
    ITEM_TYPE02 ,                                                           -- 品目種別02
    ITEM_TYPE03 ,                                                           -- 品目種別03
    ITEM_TYPE04 ,                                                           -- 品目種別04
    ITEM_TYPE05 ,                                                           -- 品目種別05
    ITEM_TYPE06 ,                                                           -- 品目種別06
    ITEM_TYPE07 ,                                                           -- 品目種別07
    ITEM_TYPE08 ,                                                           -- 品目種別08
    ITEM_TYPE09 ,                                                           -- 品目種別09
    ITEM_TYPE10 ,                                                           -- 品目種別10
    NVL( RESTRAINT01, 0) AS RESTRAINT01 ,                                   -- 拘束数01
    NVL( RESTRAINT02, 0) AS RESTRAINT02 ,                                   -- 拘束数02
    NVL( RESTRAINT03, 0) AS RESTRAINT03 ,                                   -- 拘束数03
    NVL( RESTRAINT04, 0) AS RESTRAINT04 ,                                   -- 拘束数04
    NVL( RESTRAINT05, 0) AS RESTRAINT05 ,                                   -- 拘束数05
    NVL( RESTRAINT06, 0) AS RESTRAINT06 ,                                   -- 拘束数06
    NVL( RESTRAINT07, 0) AS RESTRAINT07 ,                                   -- 拘束数07
    NVL( RESTRAINT08, 0) AS RESTRAINT08 ,                                   -- 拘束数08
    NVL( RESTRAINT09, 0) AS RESTRAINT09 ,                                   -- 拘束数09
    NVL( RESTRAINT10, 0) AS RESTRAINT10 ,                                   -- 拘束数10
    NVL( RESTRAINT11, 0) AS RESTRAINT11 ,                                   -- 拘束数11
    NVL( RESTRAINT12, 0) AS RESTRAINT12 ,                                   -- 拘束数12
    NVL( RESTRAINT13, 0) AS RESTRAINT13 ,                                   -- 拘束数13
    NVL( RESTRAINT14, 0) AS RESTRAINT14 ,                                   -- 拘束数14
    NVL( RESTRAINT15, 0) AS RESTRAINT15 ,                                   -- 拘束数15
    NVL( RESTRAINT16, 0) AS RESTRAINT16 ,                                   -- 拘束数16
    NVL( RESTRAINT17, 0) AS RESTRAINT17 ,                                   -- 拘束数17
    NVL( RESTRAINT18, 0) AS RESTRAINT18 ,                                   -- 拘束数18
    NVL( RESTRAINT19, 0) AS RESTRAINT19 ,                                   -- 拘束数19
    NVL( RESTRAINT20, 0) AS RESTRAINT20 ,                                   -- 拘束数20
    NVL( RESTRAINT21, 0) AS RESTRAINT21 ,                                   -- 拘束数21
    NVL( RESTRAINT22, 0) AS RESTRAINT22 ,                                   -- 拘束数22
    NVL( RESTRAINT23, 0) AS RESTRAINT23 ,                                   -- 拘束数23
    NVL( RESTRAINT24, 0) AS RESTRAINT24 ,                                   -- 拘束数24
    NVL( RESTRAINT25, 0) AS RESTRAINT25 ,                                   -- 拘束数25
    POINT01 ,                                                               -- 設置方向01
    POINT02 ,                                                               -- 設置方向02
    POINT03 ,                                                               -- 設置方向03
    POINT04 ,                                                               -- 設置方向04
    POINT05 ,                                                               -- 設置方向05
    POINT06 ,                                                               -- 設置方向06
    POINT07 ,                                                               -- 設置方向07
    POINT08 ,                                                               -- 設置方向08
    POINT09 ,                                                               -- 設置方向09
    POINT10 ,                                                               -- 設置方向10
    POINT11 ,                                                               -- 設置方向11
    POINT12 ,                                                               -- 設置方向12
    POINT13 ,                                                               -- 設置方向13
    POINT14 ,                                                               -- 設置方向14
    POINT15 ,                                                               -- 設置方向15
    POINT16 ,                                                               -- 設置方向16
    POINT17 ,                                                               -- 設置方向17
    POINT18 ,                                                               -- 設置方向18
    POINT19 ,                                                               -- 設置方向19
    POINT20 ,                                                               -- 設置方向20
    POINT21 ,                                                               -- 設置方向21
    POINT22 ,                                                               -- 設置方向22
    POINT23 ,                                                               -- 設置方向23
    POINT24 ,                                                               -- 設置方向24
    POINT25 ,                                                               -- 設置方向25
    CAR01 ,                                                                 -- 車種01
    CAR02 ,                                                                 -- 車種02
    CAR03 ,                                                                 -- 車種03
    CAR04 ,                                                                 -- 車種04
    CAR05 ,                                                                 -- 車種05
    CAR06 ,                                                                 -- 車種06
    CAR07 ,                                                                 -- 車種07
    CAR08 ,                                                                 -- 車種08
    CAR09 ,                                                                 -- 車種09
    CAR10 ,                                                                 -- 車種10
    CAR11 ,                                                                 -- 車種11
    CAR12 ,                                                                 -- 車種12
    CAR13 ,                                                                 -- 車種13
    CAR14 ,                                                                 -- 車種14
    CAR15 ,                                                                 -- 車種15
    CAR16 ,                                                                 -- 車種16
    CAR17 ,                                                                 -- 車種17
    CAR18 ,                                                                 -- 車種18
    CAR19 ,                                                                 -- 車種19
    CAR20 ,                                                                 -- 車種20
    CAR21 ,                                                                 -- 車種21
    CAR22 ,                                                                 -- 車種22
    CAR23 ,                                                                 -- 車種23
    CAR24 ,                                                                 -- 車種24
    CAR25 ,                                                                 -- 車種25
    ITEM01 ,                                                                -- 品目番号01
    ITEM02 ,                                                                -- 品目番号02
    ITEM03 ,                                                                -- 品目番号03
    ITEM04 ,                                                                -- 品目番号04
    ITEM05 ,                                                                -- 品目番号05
    ITEM06 ,                                                                -- 品目番号06
    ITEM07 ,                                                                -- 品目番号07
    ITEM08 ,                                                                -- 品目番号08
    ITEM09 ,                                                                -- 品目番号09
    ITEM10 ,                                                                -- 品目番号10
    ITEM11 ,                                                                -- 品目番号11
    ITEM12 ,                                                                -- 品目番号12
    ITEM13 ,                                                                -- 品目番号13
    ITEM14 ,                                                                -- 品目番号14
    ITEM15 ,                                                                -- 品目番号15
    ITEM16 ,                                                                -- 品目番号16
    ITEM17 ,                                                                -- 品目番号17
    ITEM18 ,                                                                -- 品目番号18
    ITEM19 ,                                                                -- 品目番号19
    ITEM20 ,                                                                -- 品目番号20
    ITEM21 ,                                                                -- 品目番号21
    ITEM22 ,                                                                -- 品目番号22
    ITEM23 ,                                                                -- 品目番号23
    ITEM24 ,                                                                -- 品目番号24
    ITEM25 ,                                                                -- 品目番号25
    REVISION01 ,                                                            -- 版数01
    REVISION02 ,                                                            -- 版数02
    REVISION03 ,                                                            -- 版数03
    REVISION04 ,                                                            -- 版数04
    REVISION05 ,                                                            -- 版数05
    REVISION06 ,                                                            -- 版数06
    REVISION07 ,                                                            -- 版数07
    REVISION08 ,                                                            -- 版数08
    REVISION09 ,                                                            -- 版数09
    REVISION10 ,                                                            -- 版数10
    REVISION11 ,                                                            -- 版数11
    REVISION12 ,                                                            -- 版数12
    REVISION13 ,                                                            -- 版数13
    REVISION14 ,                                                            -- 版数14
    REVISION15 ,                                                            -- 版数15
    REVISION16 ,                                                            -- 版数16
    REVISION17 ,                                                            -- 版数17
    REVISION18 ,                                                            -- 版数18
    REVISION19 ,                                                            -- 版数19
    REVISION20 ,                                                            -- 版数20
    REVISION21 ,                                                            -- 版数21
    REVISION22 ,                                                            -- 版数22
    REVISION23 ,                                                            -- 版数23
    REVISION24 ,                                                            -- 版数24
    REVISION25 ,                                                            -- 版数25
    NVL( OPE_HRS1, 0) AS OPE_HRS1 ,                                         -- 操業時間1
    NVL( OPE_HRS2, 0) AS OPE_HRS2 ,                                         -- 操業時間2
    NVL( OPE_HRS3, 0) AS OPE_HRS3 ,                                         -- 操業時間3
    NVL( OPE_HRS4, 0) AS OPE_HRS4 ,                                         -- 操業時間4
    NVL( OPE_HRS5, 0) AS OPE_HRS5 ,                                         -- 操業時間5
    NVL( OVER_HRS1, 0) AS OVER_HRS1 ,                                       -- 残業時間1
    NVL( OVER_HRS2, 0) AS OVER_HRS2 ,                                       -- 残業時間2
    NVL( OVER_HRS3, 0) AS OVER_HRS3 ,                                       -- 残業時間3
    NVL( OVER_HRS4, 0) AS OVER_HRS4 ,                                       -- 残業時間4
    NVL( OVER_HRS5, 0) AS OVER_HRS5 ,                                       -- 残業時間5
    NVL( TACT1, 0) AS TACT1 ,                                               -- タクト1
    NVL( TACT2, 0) AS TACT2 ,                                               -- タクト2
    NVL( TACT3, 0) AS TACT3 ,                                               -- タクト3
    NVL( TACT4, 0) AS TACT4 ,                                               -- タクト4
    NVL( TACT5, 0) AS TACT5 ,                                               -- タクト5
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
    NVL( UN_PROD_MIN21, 0) AS UN_PROD_MIN21 ,                               -- 非生産時間21（分）
    NVL( UN_PROD_MIN22, 0) AS UN_PROD_MIN22 ,                               -- 非生産時間22（分）
    NVL( UN_PROD_MIN23, 0) AS UN_PROD_MIN23 ,                               -- 非生産時間23（分）
    NVL( UN_PROD_MIN24, 0) AS UN_PROD_MIN24 ,                               -- 非生産時間24（分）
    NVL( UN_PROD_MIN25, 0) AS UN_PROD_MIN25 ,                               -- 非生産時間25（分）
    NVL( UN_PROD_MIN26, 0) AS UN_PROD_MIN26 ,                               -- 非生産時間26（分）
    NVL( UN_PROD_MIN27, 0) AS UN_PROD_MIN27 ,                               -- 非生産時間27（分）
    NVL( UN_PROD_MIN28, 0) AS UN_PROD_MIN28 ,                               -- 非生産時間28（分）
    NVL( UN_PROD_MIN29, 0) AS UN_PROD_MIN29 ,                               -- 非生産時間29（分）
    NVL( UN_PROD_MIN30, 0) AS UN_PROD_MIN30 ,                               -- 非生産時間30（分）
    NVL( UN_PROD_MIN31, 0) AS UN_PROD_MIN31 ,                               -- 非生産時間31（分）
    NVL( UN_PROD_MIN32, 0) AS UN_PROD_MIN32 ,                               -- 非生産時間32（分）
    NVL( UN_PROD_MIN33, 0) AS UN_PROD_MIN33 ,                               -- 非生産時間33（分）
    NVL( UN_PROD_MIN34, 0) AS UN_PROD_MIN34 ,                               -- 非生産時間34（分）
    NVL( UN_PROD_MIN35, 0) AS UN_PROD_MIN35 ,                               -- 非生産時間35（分）
    NVL( UN_PROD_MIN36, 0) AS UN_PROD_MIN36 ,                               -- 非生産時間36（分）
    NVL( UN_PROD_MIN37, 0) AS UN_PROD_MIN37 ,                               -- 非生産時間37（分）
    NVL( UN_PROD_MIN38, 0) AS UN_PROD_MIN38 ,                               -- 非生産時間38（分）
    NVL( UN_PROD_MIN39, 0) AS UN_PROD_MIN39 ,                               -- 非生産時間39（分）
    NVL( UN_PROD_MIN40, 0) AS UN_PROD_MIN40 ,                               -- 非生産時間40（分）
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
    NVL( UN_WRK_MIN31, 0) AS UN_WRK_MIN31 ,                                 -- 非稼働時間31（分）
    NVL( UN_WRK_MIN32, 0) AS UN_WRK_MIN32 ,                                 -- 非稼働時間32（分）
    NVL( UN_WRK_MIN33, 0) AS UN_WRK_MIN33 ,                                 -- 非稼働時間33（分）
    NVL( UN_WRK_MIN34, 0) AS UN_WRK_MIN34 ,                                 -- 非稼働時間34（分）
    NVL( UN_WRK_MIN35, 0) AS UN_WRK_MIN35 ,                                 -- 非稼働時間35（分）
    NVL( UN_WRK_MIN36, 0) AS UN_WRK_MIN36 ,                                 -- 非稼働時間36（分）
    NVL( UN_WRK_MIN37, 0) AS UN_WRK_MIN37 ,                                 -- 非稼働時間37（分）
    NVL( UN_WRK_MIN38, 0) AS UN_WRK_MIN38 ,                                 -- 非稼働時間38（分）
    NVL( UN_WRK_MIN39, 0) AS UN_WRK_MIN39 ,                                 -- 非稼働時間39（分）
    NVL( UN_WRK_MIN40, 0) AS UN_WRK_MIN40 ,                                 -- 非稼働時間40（分）
    NVL( UN_WRK_MIN41, 0) AS UN_WRK_MIN41 ,                                 -- 非稼働時間41（分）
    NVL( UN_WRK_MIN42, 0) AS UN_WRK_MIN42 ,                                 -- 非稼働時間42（分）
    NVL( UN_WRK_MIN43, 0) AS UN_WRK_MIN43 ,                                 -- 非稼働時間43（分）
    NVL( UN_WRK_MIN44, 0) AS UN_WRK_MIN44 ,                                 -- 非稼働時間44（分）
    NVL( UN_WRK_MIN45, 0) AS UN_WRK_MIN45 ,                                 -- 非稼働時間45（分）
    NVL( UN_WRK_MIN46, 0) AS UN_WRK_MIN46 ,                                 -- 非稼働時間46（分）
    NVL( UN_WRK_MIN47, 0) AS UN_WRK_MIN47 ,                                 -- 非稼働時間47（分）
    NVL( UN_WRK_MIN48, 0) AS UN_WRK_MIN48 ,                                 -- 非稼働時間48（分）
    NVL( UN_WRK_MIN49, 0) AS UN_WRK_MIN49 ,                                 -- 非稼働時間49（分）
    NVL( UN_WRK_MIN50, 0) AS UN_WRK_MIN50 ,                                 -- 非稼働時間50（分）
    NVL( UN_WRK_MIN51, 0) AS UN_WRK_MIN51 ,                                 -- 非稼働時間51（分）
    NVL( UN_WRK_MIN52, 0) AS UN_WRK_MIN52 ,                                 -- 非稼働時間52（分）
    NVL( UN_WRK_MIN53, 0) AS UN_WRK_MIN53 ,                                 -- 非稼働時間53（分）
    NVL( UN_WRK_MIN54, 0) AS UN_WRK_MIN54 ,                                 -- 非稼働時間54（分）
    NVL( UN_WRK_MIN55, 0) AS UN_WRK_MIN55 ,                                 -- 非稼働時間55（分）
    NVL( UN_WRK_MIN56, 0) AS UN_WRK_MIN56 ,                                 -- 非稼働時間56（分）
    NVL( UN_WRK_MIN57, 0) AS UN_WRK_MIN57 ,                                 -- 非稼働時間57（分）
    NVL( UN_WRK_MIN58, 0) AS UN_WRK_MIN58 ,                                 -- 非稼働時間58（分）
    NVL( UN_WRK_MIN59, 0) AS UN_WRK_MIN59 ,                                 -- 非稼働時間59（分）
    NVL( UN_WRK_MIN60, 0) AS UN_WRK_MIN60 ,                                 -- 非稼働時間60（分）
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
    NVL( MACH_STP_W_MIN11, 0) AS MACH_STP_W_MIN11 ,                         -- 設備停止-待ち時間11（分）
    NVL( MACH_STP_W_MIN12, 0) AS MACH_STP_W_MIN12 ,                         -- 設備停止-待ち時間12（分）
    NVL( MACH_STP_MT_MIN01, 0) AS MACH_STP_MT_MIN01 ,                       -- 設備停止-設備トラブル01（分）
    NVL( MACH_STP_MT_MIN02, 0) AS MACH_STP_MT_MIN02 ,                       -- 設備停止-設備トラブル02（分）
    NVL( MACH_STP_MT_MIN03, 0) AS MACH_STP_MT_MIN03 ,                       -- 設備停止-設備トラブル03（分）
    NVL( MACH_STP_MT_MIN04, 0) AS MACH_STP_MT_MIN04 ,                       -- 設備停止-設備トラブル04（分）
    NVL( MACH_STP_MT_MIN05, 0) AS MACH_STP_MT_MIN05 ,                       -- 設備停止-設備トラブル05（分）
    NVL( MACH_STP_MT_MIN06, 0) AS MACH_STP_MT_MIN06 ,                       -- 設備停止-設備トラブル06（分）
    NVL( MACH_STP_MT_MIN07, 0) AS MACH_STP_MT_MIN07 ,                       -- 設備停止-設備トラブル07（分）
    NVL( MACH_STP_MT_MIN08, 0) AS MACH_STP_MT_MIN08 ,                       -- 設備停止-設備トラブル08（分）
    NVL( MACH_STP_MT_MIN09, 0) AS MACH_STP_MT_MIN09 ,                       -- 設備停止-設備トラブル09（分）
    NVL( MACH_STP_MT_MIN10, 0) AS MACH_STP_MT_MIN10 ,                       -- 設備停止-設備トラブル10（分）
    NVL( MACH_STP_MT_MIN11, 0) AS MACH_STP_MT_MIN11 ,                       -- 設備停止-設備トラブル11（分）
    NVL( MACH_STP_MT_MIN12, 0) AS MACH_STP_MT_MIN12 ,                       -- 設備停止-設備トラブル12（分）
    NVL( MACH_STP_HT_MIN01, 0) AS MACH_STP_HT_MIN01 ,                       -- 設備停止-人的トラブル01（分）
    NVL( MACH_STP_HT_MIN02, 0) AS MACH_STP_HT_MIN02 ,                       -- 設備停止-人的トラブル02（分）
    NVL( MACH_STP_HT_MIN03, 0) AS MACH_STP_HT_MIN03 ,                       -- 設備停止-人的トラブル03（分）
    NVL( MACH_STP_HT_MIN04, 0) AS MACH_STP_HT_MIN04 ,                       -- 設備停止-人的トラブル04（分）
    NVL( MACH_STP_HT_MIN05, 0) AS MACH_STP_HT_MIN05 ,                       -- 設備停止-人的トラブル05（分）
    NVL( MACH_STP_HT_MIN06, 0) AS MACH_STP_HT_MIN06 ,                       -- 設備停止-人的トラブル06（分）
    NVL( MACH_STP_HT_MIN07, 0) AS MACH_STP_HT_MIN07 ,                       -- 設備停止-人的トラブル07（分）
    NVL( MACH_STP_HT_MIN08, 0) AS MACH_STP_HT_MIN08 ,                       -- 設備停止-人的トラブル08（分）
    NVL( MACH_STP_HT_MIN09, 0) AS MACH_STP_HT_MIN09 ,                       -- 設備停止-人的トラブル09（分）
    NVL( MACH_STP_HT_MIN10, 0) AS MACH_STP_HT_MIN10 ,                       -- 設備停止-人的トラブル10（分）
    NVL( MACH_STP_HT_MIN11, 0) AS MACH_STP_HT_MIN11 ,                       -- 設備停止-人的トラブル11（分）
    NVL( MACH_STP_HT_MIN12, 0) AS MACH_STP_HT_MIN12 ,                       -- 設備停止-人的トラブル12（分）
    NVL( MACH_STP_MA_MIN01, 0) AS MACH_STP_MA_MIN01 ,                       -- 設備停止-材料トラブル01（分）
    NVL( MACH_STP_MA_MIN02, 0) AS MACH_STP_MA_MIN02 ,                       -- 設備停止-材料トラブル02（分）
    NVL( MACH_STP_MA_MIN03, 0) AS MACH_STP_MA_MIN03 ,                       -- 設備停止-材料トラブル03（分）
    NVL( MACH_STP_MA_MIN04, 0) AS MACH_STP_MA_MIN04 ,                       -- 設備停止-材料トラブル04（分）
    NVL( MACH_STP_MA_MIN05, 0) AS MACH_STP_MA_MIN05 ,                       -- 設備停止-材料トラブル05（分）
    NVL( MACH_STP_MA_MIN06, 0) AS MACH_STP_MA_MIN06 ,                       -- 設備停止-材料トラブル06（分）
    NVL( MACH_STP_MA_MIN07, 0) AS MACH_STP_MA_MIN07 ,                       -- 設備停止-材料トラブル07（分）
    NVL( MACH_STP_MA_MIN08, 0) AS MACH_STP_MA_MIN08 ,                       -- 設備停止-材料トラブル08（分）
    NVL( MACH_STP_MA_MIN09, 0) AS MACH_STP_MA_MIN09 ,                       -- 設備停止-材料トラブル09（分）
    NVL( MACH_STP_MA_MIN10, 0) AS MACH_STP_MA_MIN10 ,                       -- 設備停止-材料トラブル10（分）
    NVL( MACH_STP_MA_MIN11, 0) AS MACH_STP_MA_MIN11 ,                       -- 設備停止-材料トラブル11（分）
    NVL( MACH_STP_MA_MIN12, 0) AS MACH_STP_MA_MIN12 ,                       -- 設備停止-材料トラブル12（分）
    NVL( BAD_PROD_MIN01, 0) AS BAD_PROD_MIN01 ,                             -- 不良生産時間01（分）
    NVL( BAD_PROD_MIN02, 0) AS BAD_PROD_MIN02 ,                             -- 不良生産時間02（分）
    NVL( BAD_PROD_MIN03, 0) AS BAD_PROD_MIN03 ,                             -- 不良生産時間03（分）
    NVL( BAD_PROD_MIN04, 0) AS BAD_PROD_MIN04 ,                             -- 不良生産時間04（分）
    NVL( BAD_PROD_MIN05, 0) AS BAD_PROD_MIN05 ,                             -- 不良生産時間05（分）
    NVL( BAD_PROD_MIN06, 0) AS BAD_PROD_MIN06 ,                             -- 不良生産時間06（分）
    NVL( BAD_PROD_MIN07, 0) AS BAD_PROD_MIN07 ,                             -- 不良生産時間07（分）
    NVL( BAD_PROD_MIN08, 0) AS BAD_PROD_MIN08 ,                             -- 不良生産時間08（分）
    NVL( BAD_PROD_MIN09, 0) AS BAD_PROD_MIN09 ,                             -- 不良生産時間09（分）
    NVL( BAD_PROD_MIN10, 0) AS BAD_PROD_MIN10 ,                             -- 不良生産時間10（分）
    NVL( BAD_PROD_MIN11, 0) AS BAD_PROD_MIN11 ,                             -- 不良生産時間11（分）
    NVL( BAD_PROD_MIN12, 0) AS BAD_PROD_MIN12 ,                             -- 不良生産時間12（分）
    H_DEFECT_DIV01 ,                                                        -- 不良区分（初充放電不良）01
    H_DEFECT_DIV02 ,                                                        -- 不良区分（初充放電不良）02
    H_DEFECT_DIV03 ,                                                        -- 不良区分（初充放電不良）03
    H_DEFECT_DIV04 ,                                                        -- 不良区分（初充放電不良）04
    H_DEFECT_DIV05 ,                                                        -- 不良区分（初充放電不良）05
    H_DEFECT_DIV06 ,                                                        -- 不良区分（初充放電不良）06
    H_DEFECT_DIV07 ,                                                        -- 不良区分（初充放電不良）07
    H_DEFECT_DIV08 ,                                                        -- 不良区分（初充放電不良）08
    H_DEFECT_DIV09 ,                                                        -- 不良区分（初充放電不良）09
    H_DEFECT_DIV10 ,                                                        -- 不良区分（初充放電不良）10
    H_DEFECT_DIV11 ,                                                        -- 不良区分（初充放電不良）11
    H_DEFECT_DIV12 ,                                                        -- 不良区分（初充放電不良）12
    H_DEFECT_DIV13 ,                                                        -- 不良区分（初充放電不良）13
    H_DEFECT_DIV14 ,                                                        -- 不良区分（初充放電不良）14
    H_DEFECT_DIV15 ,                                                        -- 不良区分（初充放電不良）15
    H_DEFECT_DIV16 ,                                                        -- 不良区分（初充放電不良）16
    H_DEFECT_DIV17 ,                                                        -- 不良区分（初充放電不良）17
    H_DEFECT_DIV18 ,                                                        -- 不良区分（初充放電不良）18
    H_DEFECT_DIV19 ,                                                        -- 不良区分（初充放電不良）19
    H_DEFECT_DIV20 ,                                                        -- 不良区分（初充放電不良）20
    H_DEFECT_DIV21 ,                                                        -- 不良区分（初充放電不良）21
    H_DEFECT_DIV22 ,                                                        -- 不良区分（初充放電不良）22
    H_DEFECT_DIV23 ,                                                        -- 不良区分（初充放電不良）23
    H_DEFECT_DIV24 ,                                                        -- 不良区分（初充放電不良）24
    H_DEFECT_DIV25 ,                                                        -- 不良区分（初充放電不良）25
    H_DEFECT_DIV26 ,                                                        -- 不良区分（初充放電不良）26
    H_DEFECT_DIV27 ,                                                        -- 不良区分（初充放電不良）27
    H_DEFECT_DIV28 ,                                                        -- 不良区分（初充放電不良）28
    H_DEFECT_DIV29 ,                                                        -- 不良区分（初充放電不良）29
    H_DEFECT_DIV30 ,                                                        -- 不良区分（初充放電不良）30
    H_ITEM_TYPE01 ,                                                         -- 品目種別（初充放電不良）01
    H_ITEM_TYPE02 ,                                                         -- 品目種別（初充放電不良）02
    H_ITEM_TYPE03 ,                                                         -- 品目種別（初充放電不良）03
    H_ITEM_TYPE04 ,                                                         -- 品目種別（初充放電不良）04
    H_ITEM_TYPE05 ,                                                         -- 品目種別（初充放電不良）05
    H_ITEM_TYPE06 ,                                                         -- 品目種別（初充放電不良）06
    H_ITEM_TYPE07 ,                                                         -- 品目種別（初充放電不良）07
    H_ITEM_TYPE08 ,                                                         -- 品目種別（初充放電不良）08
    H_ITEM_TYPE09 ,                                                         -- 品目種別（初充放電不良）09
    H_ITEM_TYPE10 ,                                                         -- 品目種別（初充放電不良）10
    H_ITEM_TYPE11 ,                                                         -- 品目種別（初充放電不良）11
    H_ITEM_TYPE12 ,                                                         -- 品目種別（初充放電不良）12
    H_ITEM_TYPE13 ,                                                         -- 品目種別（初充放電不良）13
    H_ITEM_TYPE14 ,                                                         -- 品目種別（初充放電不良）14
    H_ITEM_TYPE15 ,                                                         -- 品目種別（初充放電不良）15
    H_ITEM_TYPE16 ,                                                         -- 品目種別（初充放電不良）16
    H_ITEM_TYPE17 ,                                                         -- 品目種別（初充放電不良）17
    H_ITEM_TYPE18 ,                                                         -- 品目種別（初充放電不良）18
    H_ITEM_TYPE19 ,                                                         -- 品目種別（初充放電不良）19
    H_ITEM_TYPE20 ,                                                         -- 品目種別（初充放電不良）20
    H_ITEM_TYPE21 ,                                                         -- 品目種別（初充放電不良）21
    H_ITEM_TYPE22 ,                                                         -- 品目種別（初充放電不良）22
    H_ITEM_TYPE23 ,                                                         -- 品目種別（初充放電不良）23
    H_ITEM_TYPE24 ,                                                         -- 品目種別（初充放電不良）24
    H_ITEM_TYPE25 ,                                                         -- 品目種別（初充放電不良）25
    H_ITEM_TYPE26 ,                                                         -- 品目種別（初充放電不良）26
    H_ITEM_TYPE27 ,                                                         -- 品目種別（初充放電不良）27
    H_ITEM_TYPE28 ,                                                         -- 品目種別（初充放電不良）28
    H_ITEM_TYPE29 ,                                                         -- 品目種別（初充放電不良）29
    H_ITEM_TYPE30 ,                                                         -- 品目種別（初充放電不良）30
    NVL( H_DEFECT_QTY01, 0) AS H_DEFECT_QTY01 ,                             -- 不良数量（初充放電不良）01
    NVL( H_DEFECT_QTY02, 0) AS H_DEFECT_QTY02 ,                             -- 不良数量（初充放電不良）02
    NVL( H_DEFECT_QTY03, 0) AS H_DEFECT_QTY03 ,                             -- 不良数量（初充放電不良）03
    NVL( H_DEFECT_QTY04, 0) AS H_DEFECT_QTY04 ,                             -- 不良数量（初充放電不良）04
    NVL( H_DEFECT_QTY05, 0) AS H_DEFECT_QTY05 ,                             -- 不良数量（初充放電不良）05
    NVL( H_DEFECT_QTY06, 0) AS H_DEFECT_QTY06 ,                             -- 不良数量（初充放電不良）06
    NVL( H_DEFECT_QTY07, 0) AS H_DEFECT_QTY07 ,                             -- 不良数量（初充放電不良）07
    NVL( H_DEFECT_QTY08, 0) AS H_DEFECT_QTY08 ,                             -- 不良数量（初充放電不良）08
    NVL( H_DEFECT_QTY09, 0) AS H_DEFECT_QTY09 ,                             -- 不良数量（初充放電不良）09
    NVL( H_DEFECT_QTY10, 0) AS H_DEFECT_QTY10 ,                             -- 不良数量（初充放電不良）10
    NVL( H_DEFECT_QTY11, 0) AS H_DEFECT_QTY11 ,                             -- 不良数量（初充放電不良）11
    NVL( H_DEFECT_QTY12, 0) AS H_DEFECT_QTY12 ,                             -- 不良数量（初充放電不良）12
    NVL( H_DEFECT_QTY13, 0) AS H_DEFECT_QTY13 ,                             -- 不良数量（初充放電不良）13
    NVL( H_DEFECT_QTY14, 0) AS H_DEFECT_QTY14 ,                             -- 不良数量（初充放電不良）14
    NVL( H_DEFECT_QTY15, 0) AS H_DEFECT_QTY15 ,                             -- 不良数量（初充放電不良）15
    NVL( H_DEFECT_QTY16, 0) AS H_DEFECT_QTY16 ,                             -- 不良数量（初充放電不良）16
    NVL( H_DEFECT_QTY17, 0) AS H_DEFECT_QTY17 ,                             -- 不良数量（初充放電不良）17
    NVL( H_DEFECT_QTY18, 0) AS H_DEFECT_QTY18 ,                             -- 不良数量（初充放電不良）18
    NVL( H_DEFECT_QTY19, 0) AS H_DEFECT_QTY19 ,                             -- 不良数量（初充放電不良）19
    NVL( H_DEFECT_QTY20, 0) AS H_DEFECT_QTY20 ,                             -- 不良数量（初充放電不良）20
    NVL( H_DEFECT_QTY21, 0) AS H_DEFECT_QTY21 ,                             -- 不良数量（初充放電不良）21
    NVL( H_DEFECT_QTY22, 0) AS H_DEFECT_QTY22 ,                             -- 不良数量（初充放電不良）22
    NVL( H_DEFECT_QTY23, 0) AS H_DEFECT_QTY23 ,                             -- 不良数量（初充放電不良）23
    NVL( H_DEFECT_QTY24, 0) AS H_DEFECT_QTY24 ,                             -- 不良数量（初充放電不良）24
    NVL( H_DEFECT_QTY25, 0) AS H_DEFECT_QTY25 ,                             -- 不良数量（初充放電不良）25
    NVL( H_DEFECT_QTY26, 0) AS H_DEFECT_QTY26 ,                             -- 不良数量（初充放電不良）26
    NVL( H_DEFECT_QTY27, 0) AS H_DEFECT_QTY27 ,                             -- 不良数量（初充放電不良）27
    NVL( H_DEFECT_QTY28, 0) AS H_DEFECT_QTY28 ,                             -- 不良数量（初充放電不良）28
    NVL( H_DEFECT_QTY29, 0) AS H_DEFECT_QTY29 ,                             -- 不良数量（初充放電不良）29
    NVL( H_DEFECT_QTY30, 0) AS H_DEFECT_QTY30 ,                             -- 不良数量（初充放電不良）30
    JF_DEFECT_DIV01 ,                                                       -- 不良区分（判定不良）01
    JF_DEFECT_DIV02 ,                                                       -- 不良区分（判定不良）02
    JF_DEFECT_DIV03 ,                                                       -- 不良区分（判定不良）03
    JF_DEFECT_DIV04 ,                                                       -- 不良区分（判定不良）04
    JF_DEFECT_DIV05 ,                                                       -- 不良区分（判定不良）05
    JF_DEFECT_DIV06 ,                                                       -- 不良区分（判定不良）06
    JF_DEFECT_DIV07 ,                                                       -- 不良区分（判定不良）07
    JF_DEFECT_DIV08 ,                                                       -- 不良区分（判定不良）08
    JF_DEFECT_DIV09 ,                                                       -- 不良区分（判定不良）09
    JF_DEFECT_DIV10 ,                                                       -- 不良区分（判定不良）10
    JF_DEFECT_DIV11 ,                                                       -- 不良区分（判定不良）11
    JF_DEFECT_DIV12 ,                                                       -- 不良区分（判定不良）12
    JF_DEFECT_DIV13 ,                                                       -- 不良区分（判定不良）13
    JF_DEFECT_DIV14 ,                                                       -- 不良区分（判定不良）14
    JF_DEFECT_DIV15 ,                                                       -- 不良区分（判定不良）15
    JF_DEFECT_DIV16 ,                                                       -- 不良区分（判定不良）16
    JF_DEFECT_DIV17 ,                                                       -- 不良区分（判定不良）17
    JF_DEFECT_DIV18 ,                                                       -- 不良区分（判定不良）18
    JF_DEFECT_DIV19 ,                                                       -- 不良区分（判定不良）19
    JF_DEFECT_DIV20 ,                                                       -- 不良区分（判定不良）20
    JF_DEFECT_DIV21 ,                                                       -- 不良区分（判定不良）21
    JF_DEFECT_DIV22 ,                                                       -- 不良区分（判定不良）22
    JF_DEFECT_DIV23 ,                                                       -- 不良区分（判定不良）23
    JF_DEFECT_DIV24 ,                                                       -- 不良区分（判定不良）24
    JF_DEFECT_DIV25 ,                                                       -- 不良区分（判定不良）25
    JF_DEFECT_DIV26 ,                                                       -- 不良区分（判定不良）26
    JF_DEFECT_DIV27 ,                                                       -- 不良区分（判定不良）27
    JF_DEFECT_DIV28 ,                                                       -- 不良区分（判定不良）28
    JF_DEFECT_DIV29 ,                                                       -- 不良区分（判定不良）29
    JF_DEFECT_DIV30 ,                                                       -- 不良区分（判定不良）30
    JF_ITEM_TYPE01 ,                                                        -- 品目種別（判定不良）01
    JF_ITEM_TYPE02 ,                                                        -- 品目種別（判定不良）02
    JF_ITEM_TYPE03 ,                                                        -- 品目種別（判定不良）03
    JF_ITEM_TYPE04 ,                                                        -- 品目種別（判定不良）04
    JF_ITEM_TYPE05 ,                                                        -- 品目種別（判定不良）05
    JF_ITEM_TYPE06 ,                                                        -- 品目種別（判定不良）06
    JF_ITEM_TYPE07 ,                                                        -- 品目種別（判定不良）07
    JF_ITEM_TYPE08 ,                                                        -- 品目種別（判定不良）08
    JF_ITEM_TYPE09 ,                                                        -- 品目種別（判定不良）09
    JF_ITEM_TYPE10 ,                                                        -- 品目種別（判定不良）10
    JF_ITEM_TYPE11 ,                                                        -- 品目種別（判定不良）11
    JF_ITEM_TYPE12 ,                                                        -- 品目種別（判定不良）12
    JF_ITEM_TYPE13 ,                                                        -- 品目種別（判定不良）13
    JF_ITEM_TYPE14 ,                                                        -- 品目種別（判定不良）14
    JF_ITEM_TYPE15 ,                                                        -- 品目種別（判定不良）15
    JF_ITEM_TYPE16 ,                                                        -- 品目種別（判定不良）16
    JF_ITEM_TYPE17 ,                                                        -- 品目種別（判定不良）17
    JF_ITEM_TYPE18 ,                                                        -- 品目種別（判定不良）18
    JF_ITEM_TYPE19 ,                                                        -- 品目種別（判定不良）19
    JF_ITEM_TYPE20 ,                                                        -- 品目種別（判定不良）20
    JF_ITEM_TYPE21 ,                                                        -- 品目種別（判定不良）21
    JF_ITEM_TYPE22 ,                                                        -- 品目種別（判定不良）22
    JF_ITEM_TYPE23 ,                                                        -- 品目種別（判定不良）23
    JF_ITEM_TYPE24 ,                                                        -- 品目種別（判定不良）24
    JF_ITEM_TYPE25 ,                                                        -- 品目種別（判定不良）25
    JF_ITEM_TYPE26 ,                                                        -- 品目種別（判定不良）26
    JF_ITEM_TYPE27 ,                                                        -- 品目種別（判定不良）27
    JF_ITEM_TYPE28 ,                                                        -- 品目種別（判定不良）28
    JF_ITEM_TYPE29 ,                                                        -- 品目種別（判定不良）29
    JF_ITEM_TYPE30 ,                                                        -- 品目種別（判定不良）30
    NVL( JF_DEFECT_QTY01, 0) AS JF_DEFECT_QTY01 ,                           -- 不良数量（判定不良）01
    NVL( JF_DEFECT_QTY02, 0) AS JF_DEFECT_QTY02 ,                           -- 不良数量（判定不良）02
    NVL( JF_DEFECT_QTY03, 0) AS JF_DEFECT_QTY03 ,                           -- 不良数量（判定不良）03
    NVL( JF_DEFECT_QTY04, 0) AS JF_DEFECT_QTY04 ,                           -- 不良数量（判定不良）04
    NVL( JF_DEFECT_QTY05, 0) AS JF_DEFECT_QTY05 ,                           -- 不良数量（判定不良）05
    NVL( JF_DEFECT_QTY06, 0) AS JF_DEFECT_QTY06 ,                           -- 不良数量（判定不良）06
    NVL( JF_DEFECT_QTY07, 0) AS JF_DEFECT_QTY07 ,                           -- 不良数量（判定不良）07
    NVL( JF_DEFECT_QTY08, 0) AS JF_DEFECT_QTY08 ,                           -- 不良数量（判定不良）08
    NVL( JF_DEFECT_QTY09, 0) AS JF_DEFECT_QTY09 ,                           -- 不良数量（判定不良）09
    NVL( JF_DEFECT_QTY10, 0) AS JF_DEFECT_QTY10 ,                           -- 不良数量（判定不良）10
    NVL( JF_DEFECT_QTY11, 0) AS JF_DEFECT_QTY11 ,                           -- 不良数量（判定不良）11
    NVL( JF_DEFECT_QTY12, 0) AS JF_DEFECT_QTY12 ,                           -- 不良数量（判定不良）12
    NVL( JF_DEFECT_QTY13, 0) AS JF_DEFECT_QTY13 ,                           -- 不良数量（判定不良）13
    NVL( JF_DEFECT_QTY14, 0) AS JF_DEFECT_QTY14 ,                           -- 不良数量（判定不良）14
    NVL( JF_DEFECT_QTY15, 0) AS JF_DEFECT_QTY15 ,                           -- 不良数量（判定不良）15
    NVL( JF_DEFECT_QTY16, 0) AS JF_DEFECT_QTY16 ,                           -- 不良数量（判定不良）16
    NVL( JF_DEFECT_QTY17, 0) AS JF_DEFECT_QTY17 ,                           -- 不良数量（判定不良）17
    NVL( JF_DEFECT_QTY18, 0) AS JF_DEFECT_QTY18 ,                           -- 不良数量（判定不良）18
    NVL( JF_DEFECT_QTY19, 0) AS JF_DEFECT_QTY19 ,                           -- 不良数量（判定不良）19
    NVL( JF_DEFECT_QTY20, 0) AS JF_DEFECT_QTY20 ,                           -- 不良数量（判定不良）20
    NVL( JF_DEFECT_QTY21, 0) AS JF_DEFECT_QTY21 ,                           -- 不良数量（判定不良）21
    NVL( JF_DEFECT_QTY22, 0) AS JF_DEFECT_QTY22 ,                           -- 不良数量（判定不良）22
    NVL( JF_DEFECT_QTY23, 0) AS JF_DEFECT_QTY23 ,                           -- 不良数量（判定不良）23
    NVL( JF_DEFECT_QTY24, 0) AS JF_DEFECT_QTY24 ,                           -- 不良数量（判定不良）24
    NVL( JF_DEFECT_QTY25, 0) AS JF_DEFECT_QTY25 ,                           -- 不良数量（判定不良）25
    NVL( JF_DEFECT_QTY26, 0) AS JF_DEFECT_QTY26 ,                           -- 不良数量（判定不良）26
    NVL( JF_DEFECT_QTY27, 0) AS JF_DEFECT_QTY27 ,                           -- 不良数量（判定不良）27
    NVL( JF_DEFECT_QTY28, 0) AS JF_DEFECT_QTY28 ,                           -- 不良数量（判定不良）28
    NVL( JF_DEFECT_QTY29, 0) AS JF_DEFECT_QTY29 ,                           -- 不良数量（判定不良）29
    NVL( JF_DEFECT_QTY30, 0) AS JF_DEFECT_QTY30 ,                           -- 不良数量（判定不良）30
    JH_RSV_DIV01 ,                                                          -- 保留区分（判定保留）01
    JH_RSV_DIV02 ,                                                          -- 保留区分（判定保留）02
    JH_RSV_DIV03 ,                                                          -- 保留区分（判定保留）03
    JH_RSV_DIV04 ,                                                          -- 保留区分（判定保留）04
    JH_RSV_DIV05 ,                                                          -- 保留区分（判定保留）05
    JH_RSV_DIV06 ,                                                          -- 保留区分（判定保留）06
    JH_RSV_DIV07 ,                                                          -- 保留区分（判定保留）07
    JH_RSV_DIV08 ,                                                          -- 保留区分（判定保留）08
    JH_RSV_DIV09 ,                                                          -- 保留区分（判定保留）09
    JH_RSV_DIV10 ,                                                          -- 保留区分（判定保留）10
    JH_RSV_DIV11 ,                                                          -- 保留区分（判定保留）11
    JH_RSV_DIV12 ,                                                          -- 保留区分（判定保留）12
    JH_RSV_DIV13 ,                                                          -- 保留区分（判定保留）13
    JH_RSV_DIV14 ,                                                          -- 保留区分（判定保留）14
    JH_RSV_DIV15 ,                                                          -- 保留区分（判定保留）15
    JH_RSV_DIV16 ,                                                          -- 保留区分（判定保留）16
    JH_RSV_DIV17 ,                                                          -- 保留区分（判定保留）17
    JH_RSV_DIV18 ,                                                          -- 保留区分（判定保留）18
    JH_RSV_DIV19 ,                                                          -- 保留区分（判定保留）19
    JH_RSV_DIV20 ,                                                          -- 保留区分（判定保留）20
    JH_RSV_DIV21 ,                                                          -- 保留区分（判定保留）21
    JH_RSV_DIV22 ,                                                          -- 保留区分（判定保留）22
    JH_RSV_DIV23 ,                                                          -- 保留区分（判定保留）23
    JH_RSV_DIV24 ,                                                          -- 保留区分（判定保留）24
    JH_RSV_DIV25 ,                                                          -- 保留区分（判定保留）25
    JH_RSV_DIV26 ,                                                          -- 保留区分（判定保留）26
    JH_RSV_DIV27 ,                                                          -- 保留区分（判定保留）27
    JH_RSV_DIV28 ,                                                          -- 保留区分（判定保留）28
    JH_RSV_DIV29 ,                                                          -- 保留区分（判定保留）29
    JH_RSV_DIV30 ,                                                          -- 保留区分（判定保留）30
    JH_ITEM_TYPE01 ,                                                        -- 品目種別（判定保留）01
    JH_ITEM_TYPE02 ,                                                        -- 品目種別（判定保留）02
    JH_ITEM_TYPE03 ,                                                        -- 品目種別（判定保留）03
    JH_ITEM_TYPE04 ,                                                        -- 品目種別（判定保留）04
    JH_ITEM_TYPE05 ,                                                        -- 品目種別（判定保留）05
    JH_ITEM_TYPE06 ,                                                        -- 品目種別（判定保留）06
    JH_ITEM_TYPE07 ,                                                        -- 品目種別（判定保留）07
    JH_ITEM_TYPE08 ,                                                        -- 品目種別（判定保留）08
    JH_ITEM_TYPE09 ,                                                        -- 品目種別（判定保留）09
    JH_ITEM_TYPE10 ,                                                        -- 品目種別（判定保留）10
    JH_ITEM_TYPE11 ,                                                        -- 品目種別（判定保留）11
    JH_ITEM_TYPE12 ,                                                        -- 品目種別（判定保留）12
    JH_ITEM_TYPE13 ,                                                        -- 品目種別（判定保留）13
    JH_ITEM_TYPE14 ,                                                        -- 品目種別（判定保留）14
    JH_ITEM_TYPE15 ,                                                        -- 品目種別（判定保留）15
    JH_ITEM_TYPE16 ,                                                        -- 品目種別（判定保留）16
    JH_ITEM_TYPE17 ,                                                        -- 品目種別（判定保留）17
    JH_ITEM_TYPE18 ,                                                        -- 品目種別（判定保留）18
    JH_ITEM_TYPE19 ,                                                        -- 品目種別（判定保留）19
    JH_ITEM_TYPE20 ,                                                        -- 品目種別（判定保留）20
    JH_ITEM_TYPE21 ,                                                        -- 品目種別（判定保留）21
    JH_ITEM_TYPE22 ,                                                        -- 品目種別（判定保留）22
    JH_ITEM_TYPE23 ,                                                        -- 品目種別（判定保留）23
    JH_ITEM_TYPE24 ,                                                        -- 品目種別（判定保留）24
    JH_ITEM_TYPE25 ,                                                        -- 品目種別（判定保留）25
    JH_ITEM_TYPE26 ,                                                        -- 品目種別（判定保留）26
    JH_ITEM_TYPE27 ,                                                        -- 品目種別（判定保留）27
    JH_ITEM_TYPE28 ,                                                        -- 品目種別（判定保留）28
    JH_ITEM_TYPE29 ,                                                        -- 品目種別（判定保留）29
    JH_ITEM_TYPE30 ,                                                        -- 品目種別（判定保留）30
    NVL( JH_RSV_QTY01, 0) AS JH_RSV_QTY01 ,                                 -- 保留数量（判定保留）01
    NVL( JH_RSV_QTY02, 0) AS JH_RSV_QTY02 ,                                 -- 保留数量（判定保留）02
    NVL( JH_RSV_QTY03, 0) AS JH_RSV_QTY03 ,                                 -- 保留数量（判定保留）03
    NVL( JH_RSV_QTY04, 0) AS JH_RSV_QTY04 ,                                 -- 保留数量（判定保留）04
    NVL( JH_RSV_QTY05, 0) AS JH_RSV_QTY05 ,                                 -- 保留数量（判定保留）05
    NVL( JH_RSV_QTY06, 0) AS JH_RSV_QTY06 ,                                 -- 保留数量（判定保留）06
    NVL( JH_RSV_QTY07, 0) AS JH_RSV_QTY07 ,                                 -- 保留数量（判定保留）07
    NVL( JH_RSV_QTY08, 0) AS JH_RSV_QTY08 ,                                 -- 保留数量（判定保留）08
    NVL( JH_RSV_QTY09, 0) AS JH_RSV_QTY09 ,                                 -- 保留数量（判定保留）09
    NVL( JH_RSV_QTY10, 0) AS JH_RSV_QTY10 ,                                 -- 保留数量（判定保留）10
    NVL( JH_RSV_QTY11, 0) AS JH_RSV_QTY11 ,                                 -- 保留数量（判定保留）11
    NVL( JH_RSV_QTY12, 0) AS JH_RSV_QTY12 ,                                 -- 保留数量（判定保留）12
    NVL( JH_RSV_QTY13, 0) AS JH_RSV_QTY13 ,                                 -- 保留数量（判定保留）13
    NVL( JH_RSV_QTY14, 0) AS JH_RSV_QTY14 ,                                 -- 保留数量（判定保留）14
    NVL( JH_RSV_QTY15, 0) AS JH_RSV_QTY15 ,                                 -- 保留数量（判定保留）15
    NVL( JH_RSV_QTY16, 0) AS JH_RSV_QTY16 ,                                 -- 保留数量（判定保留）16
    NVL( JH_RSV_QTY17, 0) AS JH_RSV_QTY17 ,                                 -- 保留数量（判定保留）17
    NVL( JH_RSV_QTY18, 0) AS JH_RSV_QTY18 ,                                 -- 保留数量（判定保留）18
    NVL( JH_RSV_QTY19, 0) AS JH_RSV_QTY19 ,                                 -- 保留数量（判定保留）19
    NVL( JH_RSV_QTY20, 0) AS JH_RSV_QTY20 ,                                 -- 保留数量（判定保留）20
    NVL( JH_RSV_QTY21, 0) AS JH_RSV_QTY21 ,                                 -- 保留数量（判定保留）21
    NVL( JH_RSV_QTY22, 0) AS JH_RSV_QTY22 ,                                 -- 保留数量（判定保留）22
    NVL( JH_RSV_QTY23, 0) AS JH_RSV_QTY23 ,                                 -- 保留数量（判定保留）23
    NVL( JH_RSV_QTY24, 0) AS JH_RSV_QTY24 ,                                 -- 保留数量（判定保留）24
    NVL( JH_RSV_QTY25, 0) AS JH_RSV_QTY25 ,                                 -- 保留数量（判定保留）25
    NVL( JH_RSV_QTY26, 0) AS JH_RSV_QTY26 ,                                 -- 保留数量（判定保留）26
    NVL( JH_RSV_QTY27, 0) AS JH_RSV_QTY27 ,                                 -- 保留数量（判定保留）27
    NVL( JH_RSV_QTY28, 0) AS JH_RSV_QTY28 ,                                 -- 保留数量（判定保留）28
    NVL( JH_RSV_QTY29, 0) AS JH_RSV_QTY29 ,                                 -- 保留数量（判定保留）29
    NVL( JH_RSV_QTY30, 0) AS JH_RSV_QTY30 ,                                 -- 保留数量（判定保留）30
    NOTE ,                                                                  -- 備考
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
  FROM C_U217D
;

