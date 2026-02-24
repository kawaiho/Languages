------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（組立・安全弁・2.7）
-- 　　英名（実名）：ZV_C_U216D
--                                   2014/11/12(Wed) 09:49:18
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U216D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U216D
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
    NVL( MACH_STP_MT_MIN07, 0) AS MACH_STP_MT_MIN07 ,                       -- 設備停止-設備トラブル07（分）
    NVL( MACH_STP_MT_MIN08, 0) AS MACH_STP_MT_MIN08 ,                       -- 設備停止-設備トラブル08（分）
    NVL( MACH_STP_MT_MIN09, 0) AS MACH_STP_MT_MIN09 ,                       -- 設備停止-設備トラブル09（分）
    NVL( MACH_STP_MT_MIN10, 0) AS MACH_STP_MT_MIN10 ,                       -- 設備停止-設備トラブル10（分）
    NVL( MACH_STP_MT_MIN11, 0) AS MACH_STP_MT_MIN11 ,                       -- 設備停止-設備トラブル11（分）
    NVL( MACH_STP_MT_MIN12, 0) AS MACH_STP_MT_MIN12 ,                       -- 設備停止-設備トラブル12（分）
    NVL( MACH_STP_MT_MIN13, 0) AS MACH_STP_MT_MIN13 ,                       -- 設備停止-設備トラブル13（分）
    NVL( MACH_STP_MT_MIN14, 0) AS MACH_STP_MT_MIN14 ,                       -- 設備停止-設備トラブル14（分）
    NVL( MACH_STP_MT_MIN15, 0) AS MACH_STP_MT_MIN15 ,                       -- 設備停止-設備トラブル15（分）
    NVL( MACH_STP_MT_MIN16, 0) AS MACH_STP_MT_MIN16 ,                       -- 設備停止-設備トラブル16（分）
    NVL( MACH_STP_MT_MIN17, 0) AS MACH_STP_MT_MIN17 ,                       -- 設備停止-設備トラブル17（分）
    NVL( MACH_STP_MT_MIN18, 0) AS MACH_STP_MT_MIN18 ,                       -- 設備停止-設備トラブル18（分）
    NVL( MACH_STP_MT_MIN19, 0) AS MACH_STP_MT_MIN19 ,                       -- 設備停止-設備トラブル19（分）
    NVL( MACH_STP_MT_MIN20, 0) AS MACH_STP_MT_MIN20 ,                       -- 設備停止-設備トラブル20（分）
    NVL( MACH_STP_MT_MIN21, 0) AS MACH_STP_MT_MIN21 ,                       -- 設備停止-設備トラブル21（分）
    NVL( MACH_STP_MT_MIN22, 0) AS MACH_STP_MT_MIN22 ,                       -- 設備停止-設備トラブル22（分）
    NVL( MACH_STP_MT_MIN23, 0) AS MACH_STP_MT_MIN23 ,                       -- 設備停止-設備トラブル23（分）
    NVL( MACH_STP_MT_MIN24, 0) AS MACH_STP_MT_MIN24 ,                       -- 設備停止-設備トラブル24（分）
    NVL( MACH_STP_MT_MIN25, 0) AS MACH_STP_MT_MIN25 ,                       -- 設備停止-設備トラブル25（分）
    NVL( MACH_STP_MT_MIN26, 0) AS MACH_STP_MT_MIN26 ,                       -- 設備停止-設備トラブル26（分）
    NVL( MACH_STP_MT_MIN27, 0) AS MACH_STP_MT_MIN27 ,                       -- 設備停止-設備トラブル27（分）
    NVL( MACH_STP_MT_MIN28, 0) AS MACH_STP_MT_MIN28 ,                       -- 設備停止-設備トラブル28（分）
    NVL( MACH_STP_MT_MIN29, 0) AS MACH_STP_MT_MIN29 ,                       -- 設備停止-設備トラブル29（分）
    NVL( MACH_STP_MT_MIN30, 0) AS MACH_STP_MT_MIN30 ,                       -- 設備停止-設備トラブル30（分）
    NVL( MACH_STP_MT_MIN31, 0) AS MACH_STP_MT_MIN31 ,                       -- 設備停止-設備トラブル31（分）
    NVL( MACH_STP_MT_MIN32, 0) AS MACH_STP_MT_MIN32 ,                       -- 設備停止-設備トラブル32（分）
    NVL( MACH_STP_MT_MIN33, 0) AS MACH_STP_MT_MIN33 ,                       -- 設備停止-設備トラブル33（分）
    NVL( MACH_STP_MT_MIN34, 0) AS MACH_STP_MT_MIN34 ,                       -- 設備停止-設備トラブル34（分）
    NVL( MACH_STP_MT_MIN35, 0) AS MACH_STP_MT_MIN35 ,                       -- 設備停止-設備トラブル35（分）
    NVL( MACH_STP_MT_MIN36, 0) AS MACH_STP_MT_MIN36 ,                       -- 設備停止-設備トラブル36（分）
    NVL( MACH_STP_MT_MIN37, 0) AS MACH_STP_MT_MIN37 ,                       -- 設備停止-設備トラブル37（分）
    NVL( MACH_STP_MT_MIN38, 0) AS MACH_STP_MT_MIN38 ,                       -- 設備停止-設備トラブル38（分）
    NVL( MACH_STP_MT_MIN39, 0) AS MACH_STP_MT_MIN39 ,                       -- 設備停止-設備トラブル39（分）
    NVL( MACH_STP_MT_MIN40, 0) AS MACH_STP_MT_MIN40 ,                       -- 設備停止-設備トラブル40（分）
    NVL( MACH_STP_MT_MIN41, 0) AS MACH_STP_MT_MIN41 ,                       -- 設備停止-設備トラブル41（分）
    NVL( MACH_STP_MT_MIN42, 0) AS MACH_STP_MT_MIN42 ,                       -- 設備停止-設備トラブル42（分）
    NVL( MACH_STP_MT_MIN43, 0) AS MACH_STP_MT_MIN43 ,                       -- 設備停止-設備トラブル43（分）
    NVL( MACH_STP_MT_MIN44, 0) AS MACH_STP_MT_MIN44 ,                       -- 設備停止-設備トラブル44（分）
    NVL( MACH_STP_MT_MIN45, 0) AS MACH_STP_MT_MIN45 ,                       -- 設備停止-設備トラブル45（分）
    NVL( MACH_STP_MT_MIN46, 0) AS MACH_STP_MT_MIN46 ,                       -- 設備停止-設備トラブル46（分）
    NVL( MACH_STP_MT_MIN47, 0) AS MACH_STP_MT_MIN47 ,                       -- 設備停止-設備トラブル47（分）
    NVL( MACH_STP_MT_MIN48, 0) AS MACH_STP_MT_MIN48 ,                       -- 設備停止-設備トラブル48（分）
    NVL( MACH_STP_MT_MIN49, 0) AS MACH_STP_MT_MIN49 ,                       -- 設備停止-設備トラブル49（分）
    NVL( MACH_STP_MT_MIN50, 0) AS MACH_STP_MT_MIN50 ,                       -- 設備停止-設備トラブル50（分）
    NVL( MACH_STP_MT_MIN51, 0) AS MACH_STP_MT_MIN51 ,                       -- 設備停止-設備トラブル51（分）
    NVL( MACH_STP_MT_MIN52, 0) AS MACH_STP_MT_MIN52 ,                       -- 設備停止-設備トラブル52（分）
    NVL( MACH_STP_MT_MIN53, 0) AS MACH_STP_MT_MIN53 ,                       -- 設備停止-設備トラブル53（分）
    NVL( MACH_STP_MT_MIN54, 0) AS MACH_STP_MT_MIN54 ,                       -- 設備停止-設備トラブル54（分）
    NVL( MACH_STP_MT_MIN55, 0) AS MACH_STP_MT_MIN55 ,                       -- 設備停止-設備トラブル55（分）
    NVL( MACH_STP_MT_MIN56, 0) AS MACH_STP_MT_MIN56 ,                       -- 設備停止-設備トラブル56（分）
    NVL( MACH_STP_MT_MIN57, 0) AS MACH_STP_MT_MIN57 ,                       -- 設備停止-設備トラブル57（分）
    NVL( MACH_STP_MT_MIN58, 0) AS MACH_STP_MT_MIN58 ,                       -- 設備停止-設備トラブル58（分）
    NVL( MACH_STP_MT_MIN59, 0) AS MACH_STP_MT_MIN59 ,                       -- 設備停止-設備トラブル59（分）
    NVL( MACH_STP_MT_MIN60, 0) AS MACH_STP_MT_MIN60 ,                       -- 設備停止-設備トラブル60（分）
    NVL( MACH_STP_MT_MIN61, 0) AS MACH_STP_MT_MIN61 ,                       -- 設備停止-設備トラブル61（分）
    NVL( MACH_STP_MT_MIN62, 0) AS MACH_STP_MT_MIN62 ,                       -- 設備停止-設備トラブル62（分）
    NVL( MACH_STP_MT_MIN63, 0) AS MACH_STP_MT_MIN63 ,                       -- 設備停止-設備トラブル63（分）
    NVL( MACH_STP_MT_MIN64, 0) AS MACH_STP_MT_MIN64 ,                       -- 設備停止-設備トラブル64（分）
    NVL( MACH_STP_MT_MIN65, 0) AS MACH_STP_MT_MIN65 ,                       -- 設備停止-設備トラブル65（分）
    NVL( MACH_STP_MT_MIN66, 0) AS MACH_STP_MT_MIN66 ,                       -- 設備停止-設備トラブル66（分）
    NVL( MACH_STP_MT_MIN67, 0) AS MACH_STP_MT_MIN67 ,                       -- 設備停止-設備トラブル67（分）
    NVL( MACH_STP_MT_MIN68, 0) AS MACH_STP_MT_MIN68 ,                       -- 設備停止-設備トラブル68（分）
    NVL( MACH_STP_MT_MIN69, 0) AS MACH_STP_MT_MIN69 ,                       -- 設備停止-設備トラブル69（分）
    NVL( MACH_STP_MT_MIN70, 0) AS MACH_STP_MT_MIN70 ,                       -- 設備停止-設備トラブル70（分）
    NVL( MACH_STP_MT_MIN71, 0) AS MACH_STP_MT_MIN71 ,                       -- 設備停止-設備トラブル71（分）
    NVL( MACH_STP_MT_MIN72, 0) AS MACH_STP_MT_MIN72 ,                       -- 設備停止-設備トラブル72（分）
    NVL( MACH_STP_MT_MIN73, 0) AS MACH_STP_MT_MIN73 ,                       -- 設備停止-設備トラブル73（分）
    NVL( MACH_STP_MT_MIN74, 0) AS MACH_STP_MT_MIN74 ,                       -- 設備停止-設備トラブル74（分）
    NVL( MACH_STP_MT_MIN75, 0) AS MACH_STP_MT_MIN75 ,                       -- 設備停止-設備トラブル75（分）
    NVL( MACH_STP_MT_MIN76, 0) AS MACH_STP_MT_MIN76 ,                       -- 設備停止-設備トラブル76（分）
    NVL( MACH_STP_MT_MIN77, 0) AS MACH_STP_MT_MIN77 ,                       -- 設備停止-設備トラブル77（分）
    NVL( MACH_STP_MT_MIN78, 0) AS MACH_STP_MT_MIN78 ,                       -- 設備停止-設備トラブル78（分）
    NVL( MACH_STP_MT_MIN79, 0) AS MACH_STP_MT_MIN79 ,                       -- 設備停止-設備トラブル79（分）
    NVL( MACH_STP_MT_MIN80, 0) AS MACH_STP_MT_MIN80 ,                       -- 設備停止-設備トラブル80（分）
    NVL( EQUIP_STOP01, 0) AS EQUIP_STOP01 ,                                 -- 設備停止回数01
    NVL( EQUIP_STOP02, 0) AS EQUIP_STOP02 ,                                 -- 設備停止回数02
    NVL( EQUIP_STOP03, 0) AS EQUIP_STOP03 ,                                 -- 設備停止回数03
    NVL( EQUIP_STOP04, 0) AS EQUIP_STOP04 ,                                 -- 設備停止回数04
    NVL( EQUIP_STOP05, 0) AS EQUIP_STOP05 ,                                 -- 設備停止回数05
    NVL( EQUIP_STOP06, 0) AS EQUIP_STOP06 ,                                 -- 設備停止回数06
    NVL( EQUIP_STOP07, 0) AS EQUIP_STOP07 ,                                 -- 設備停止回数07
    NVL( EQUIP_STOP08, 0) AS EQUIP_STOP08 ,                                 -- 設備停止回数08
    NVL( EQUIP_STOP09, 0) AS EQUIP_STOP09 ,                                 -- 設備停止回数09
    NVL( EQUIP_STOP10, 0) AS EQUIP_STOP10 ,                                 -- 設備停止回数10
    NVL( EQUIP_STOP11, 0) AS EQUIP_STOP11 ,                                 -- 設備停止回数11
    NVL( EQUIP_STOP12, 0) AS EQUIP_STOP12 ,                                 -- 設備停止回数12
    NVL( EQUIP_STOP13, 0) AS EQUIP_STOP13 ,                                 -- 設備停止回数13
    NVL( EQUIP_STOP14, 0) AS EQUIP_STOP14 ,                                 -- 設備停止回数14
    NVL( EQUIP_STOP15, 0) AS EQUIP_STOP15 ,                                 -- 設備停止回数15
    NVL( EQUIP_STOP16, 0) AS EQUIP_STOP16 ,                                 -- 設備停止回数16
    NVL( EQUIP_STOP17, 0) AS EQUIP_STOP17 ,                                 -- 設備停止回数17
    NVL( EQUIP_STOP18, 0) AS EQUIP_STOP18 ,                                 -- 設備停止回数18
    NVL( EQUIP_STOP19, 0) AS EQUIP_STOP19 ,                                 -- 設備停止回数19
    NVL( EQUIP_STOP20, 0) AS EQUIP_STOP20 ,                                 -- 設備停止回数20
    NVL( EQUIP_STOP21, 0) AS EQUIP_STOP21 ,                                 -- 設備停止回数21
    NVL( EQUIP_STOP22, 0) AS EQUIP_STOP22 ,                                 -- 設備停止回数22
    NVL( EQUIP_STOP23, 0) AS EQUIP_STOP23 ,                                 -- 設備停止回数23
    NVL( EQUIP_STOP24, 0) AS EQUIP_STOP24 ,                                 -- 設備停止回数24
    NVL( EQUIP_STOP25, 0) AS EQUIP_STOP25 ,                                 -- 設備停止回数25
    NVL( EQUIP_STOP26, 0) AS EQUIP_STOP26 ,                                 -- 設備停止回数26
    NVL( EQUIP_STOP27, 0) AS EQUIP_STOP27 ,                                 -- 設備停止回数27
    NVL( EQUIP_STOP28, 0) AS EQUIP_STOP28 ,                                 -- 設備停止回数28
    NVL( EQUIP_STOP29, 0) AS EQUIP_STOP29 ,                                 -- 設備停止回数29
    NVL( EQUIP_STOP30, 0) AS EQUIP_STOP30 ,                                 -- 設備停止回数30
    NVL( EQUIP_STOP31, 0) AS EQUIP_STOP31 ,                                 -- 設備停止回数31
    NVL( EQUIP_STOP32, 0) AS EQUIP_STOP32 ,                                 -- 設備停止回数32
    NVL( EQUIP_STOP33, 0) AS EQUIP_STOP33 ,                                 -- 設備停止回数33
    NVL( EQUIP_STOP34, 0) AS EQUIP_STOP34 ,                                 -- 設備停止回数34
    NVL( EQUIP_STOP35, 0) AS EQUIP_STOP35 ,                                 -- 設備停止回数35
    NVL( EQUIP_STOP36, 0) AS EQUIP_STOP36 ,                                 -- 設備停止回数36
    NVL( EQUIP_STOP37, 0) AS EQUIP_STOP37 ,                                 -- 設備停止回数37
    NVL( EQUIP_STOP38, 0) AS EQUIP_STOP38 ,                                 -- 設備停止回数38
    NVL( EQUIP_STOP39, 0) AS EQUIP_STOP39 ,                                 -- 設備停止回数39
    NVL( EQUIP_STOP40, 0) AS EQUIP_STOP40 ,                                 -- 設備停止回数40
    NVL( EQUIP_STOP41, 0) AS EQUIP_STOP41 ,                                 -- 設備停止回数41
    NVL( EQUIP_STOP42, 0) AS EQUIP_STOP42 ,                                 -- 設備停止回数42
    NVL( EQUIP_STOP43, 0) AS EQUIP_STOP43 ,                                 -- 設備停止回数43
    NVL( EQUIP_STOP44, 0) AS EQUIP_STOP44 ,                                 -- 設備停止回数44
    NVL( EQUIP_STOP45, 0) AS EQUIP_STOP45 ,                                 -- 設備停止回数45
    NVL( EQUIP_STOP46, 0) AS EQUIP_STOP46 ,                                 -- 設備停止回数46
    NVL( EQUIP_STOP47, 0) AS EQUIP_STOP47 ,                                 -- 設備停止回数47
    NVL( EQUIP_STOP48, 0) AS EQUIP_STOP48 ,                                 -- 設備停止回数48
    NVL( EQUIP_STOP49, 0) AS EQUIP_STOP49 ,                                 -- 設備停止回数49
    NVL( EQUIP_STOP50, 0) AS EQUIP_STOP50 ,                                 -- 設備停止回数50
    NVL( EQUIP_STOP51, 0) AS EQUIP_STOP51 ,                                 -- 設備停止回数51
    NVL( EQUIP_STOP52, 0) AS EQUIP_STOP52 ,                                 -- 設備停止回数52
    NVL( EQUIP_STOP53, 0) AS EQUIP_STOP53 ,                                 -- 設備停止回数53
    NVL( EQUIP_STOP54, 0) AS EQUIP_STOP54 ,                                 -- 設備停止回数54
    NVL( EQUIP_STOP55, 0) AS EQUIP_STOP55 ,                                 -- 設備停止回数55
    NVL( EQUIP_STOP56, 0) AS EQUIP_STOP56 ,                                 -- 設備停止回数56
    NVL( EQUIP_STOP57, 0) AS EQUIP_STOP57 ,                                 -- 設備停止回数57
    NVL( EQUIP_STOP58, 0) AS EQUIP_STOP58 ,                                 -- 設備停止回数58
    NVL( EQUIP_STOP59, 0) AS EQUIP_STOP59 ,                                 -- 設備停止回数59
    NVL( EQUIP_STOP60, 0) AS EQUIP_STOP60 ,                                 -- 設備停止回数60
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
    NVL( MAT_ACT_QTY01, 0) AS MAT_ACT_QTY01 ,                               -- 材料使用実績数01
    NVL( MAT_ACT_QTY02, 0) AS MAT_ACT_QTY02 ,                               -- 材料使用実績数02
    NVL( MAT_ACT_QTY03, 0) AS MAT_ACT_QTY03 ,                               -- 材料使用実績数03
    NVL( MAT_ACT_QTY04, 0) AS MAT_ACT_QTY04 ,                               -- 材料使用実績数04
    NVL( MAT_ACT_QTY05, 0) AS MAT_ACT_QTY05 ,                               -- 材料使用実績数05
    NVL( MAT_ACT_QTY06, 0) AS MAT_ACT_QTY06 ,                               -- 材料使用実績数06
    NVL( EMISSION_PROD_NUM01, 0) AS EMISSION_PROD_NUM01 ,                   -- 設備排出生産数01
    NVL( EMISSION_PROD_NUM02, 0) AS EMISSION_PROD_NUM02 ,                   -- 設備排出生産数02
    NVL( EMISSION_PROD_NUM03, 0) AS EMISSION_PROD_NUM03 ,                   -- 設備排出生産数03
    NVL( EMISSION_PROD_NUM04, 0) AS EMISSION_PROD_NUM04 ,                   -- 設備排出生産数04
    NVL( EMISSION_PROD_NUM05, 0) AS EMISSION_PROD_NUM05 ,                   -- 設備排出生産数05
    NVL( EMISSION_NUM01, 0) AS EMISSION_NUM01 ,                             -- 設備排出再検査数01
    NVL( EMISSION_NUM02, 0) AS EMISSION_NUM02 ,                             -- 設備排出再検査数02
    NVL( EMISSION_NUM03, 0) AS EMISSION_NUM03 ,                             -- 設備排出再検査数03
    NVL( EMISSION_NUM04, 0) AS EMISSION_NUM04 ,                             -- 設備排出再検査数04
    NVL( EMISSION_NUM05, 0) AS EMISSION_NUM05 ,                             -- 設備排出再検査数05
    INPUT_TYPE01 ,                                                          -- 投入型番01
    INPUT_TYPE02 ,                                                          -- 投入型番02
    INPUT_TYPE03 ,                                                          -- 投入型番03
    INPUT_TYPE04 ,                                                          -- 投入型番04
    INPUT_TYPE05 ,                                                          -- 投入型番05
    INPUT_TYPE06 ,                                                          -- 投入型番06
    INPUT_TYPE07 ,                                                          -- 投入型番07
    INPUT_TYPE08 ,                                                          -- 投入型番08
    INPUT_TYPE09 ,                                                          -- 投入型番09
    INPUT_TYPE10 ,                                                          -- 投入型番10
    INPUT_TYPE11 ,                                                          -- 投入型番11
    INPUT_TYPE12 ,                                                          -- 投入型番12
    INPUT_TYPE13 ,                                                          -- 投入型番13
    INPUT_TYPE14 ,                                                          -- 投入型番14
    INPUT_TYPE15 ,                                                          -- 投入型番15
    INPUT_TYPE16 ,                                                          -- 投入型番16
    INPUT_TYPE17 ,                                                          -- 投入型番17
    INPUT_TYPE18 ,                                                          -- 投入型番18
    INPUT_TYPE19 ,                                                          -- 投入型番19
    INPUT_TYPE20 ,                                                          -- 投入型番20
    NVL( OPE_PRESS_SEARCH_NG_QTY01, 0) AS OPE_PRESS_SEARCH_NG_QTY01 ,       -- 作動圧調査-NG数量01
    NVL( OPE_PRESS_SEARCH_NG_QTY02, 0) AS OPE_PRESS_SEARCH_NG_QTY02 ,       -- 作動圧調査-NG数量02
    NVL( OPE_PRESS_SEARCH_NG_QTY03, 0) AS OPE_PRESS_SEARCH_NG_QTY03 ,       -- 作動圧調査-NG数量03
    NVL( OPE_PRESS_SEARCH_NG_QTY04, 0) AS OPE_PRESS_SEARCH_NG_QTY04 ,       -- 作動圧調査-NG数量04
    NVL( OPE_PRESS_SEARCH_NG_QTY05, 0) AS OPE_PRESS_SEARCH_NG_QTY05 ,       -- 作動圧調査-NG数量05
    NVL( OPE_PRESS_SEARCH_NG_QTY06, 0) AS OPE_PRESS_SEARCH_NG_QTY06 ,       -- 作動圧調査-NG数量06
    NVL( OPE_PRESS_SEARCH_NG_QTY07, 0) AS OPE_PRESS_SEARCH_NG_QTY07 ,       -- 作動圧調査-NG数量07
    NVL( OPE_PRESS_SEARCH_NG_QTY08, 0) AS OPE_PRESS_SEARCH_NG_QTY08 ,       -- 作動圧調査-NG数量08
    NVL( OPE_PRESS_SEARCH_NG_QTY09, 0) AS OPE_PRESS_SEARCH_NG_QTY09 ,       -- 作動圧調査-NG数量09
    NVL( OPE_PRESS_SEARCH_NG_QTY10, 0) AS OPE_PRESS_SEARCH_NG_QTY10 ,       -- 作動圧調査-NG数量10
    NVL( OPE_PRESS_SEARCH_NG_QTY11, 0) AS OPE_PRESS_SEARCH_NG_QTY11 ,       -- 作動圧調査-NG数量11
    NVL( OPE_PRESS_SEARCH_NG_QTY12, 0) AS OPE_PRESS_SEARCH_NG_QTY12 ,       -- 作動圧調査-NG数量12
    NVL( OPE_PRESS_SEARCH_RG_QTY01, 0) AS OPE_PRESS_SEARCH_RG_QTY01 ,       -- 作動圧調査-再良数量01
    NVL( OPE_PRESS_SEARCH_RG_QTY02, 0) AS OPE_PRESS_SEARCH_RG_QTY02 ,       -- 作動圧調査-再良数量02
    NVL( OPE_PRESS_SEARCH_RG_QTY03, 0) AS OPE_PRESS_SEARCH_RG_QTY03 ,       -- 作動圧調査-再良数量03
    NVL( OPE_PRESS_SEARCH_RG_QTY04, 0) AS OPE_PRESS_SEARCH_RG_QTY04 ,       -- 作動圧調査-再良数量04
    NVL( OPE_PRESS_SEARCH_RG_QTY05, 0) AS OPE_PRESS_SEARCH_RG_QTY05 ,       -- 作動圧調査-再良数量05
    NVL( OPE_PRESS_SEARCH_RG_QTY06, 0) AS OPE_PRESS_SEARCH_RG_QTY06 ,       -- 作動圧調査-再良数量06
    NVL( OPE_PRESS_SEARCH_RG_QTY07, 0) AS OPE_PRESS_SEARCH_RG_QTY07 ,       -- 作動圧調査-再良数量07
    NVL( OPE_PRESS_SEARCH_RG_QTY08, 0) AS OPE_PRESS_SEARCH_RG_QTY08 ,       -- 作動圧調査-再良数量08
    NVL( OPE_PRESS_SEARCH_RG_QTY09, 0) AS OPE_PRESS_SEARCH_RG_QTY09 ,       -- 作動圧調査-再良数量09
    NVL( OPE_PRESS_SEARCH_RG_QTY10, 0) AS OPE_PRESS_SEARCH_RG_QTY10 ,       -- 作動圧調査-再良数量10
    NVL( OPE_PRESS_SEARCH_RG_QTY11, 0) AS OPE_PRESS_SEARCH_RG_QTY11 ,       -- 作動圧調査-再良数量11
    NVL( OPE_PRESS_SEARCH_RG_QTY12, 0) AS OPE_PRESS_SEARCH_RG_QTY12 ,       -- 作動圧調査-再良数量12
    NVL( HEIGHT_DEFECT_NG_QTY01, 0) AS HEIGHT_DEFECT_NG_QTY01 ,             -- 高さ不良-NG数量01
    NVL( HEIGHT_DEFECT_NG_QTY02, 0) AS HEIGHT_DEFECT_NG_QTY02 ,             -- 高さ不良-NG数量02
    NVL( HEIGHT_DEFECT_NG_QTY03, 0) AS HEIGHT_DEFECT_NG_QTY03 ,             -- 高さ不良-NG数量03
    NVL( HEIGHT_DEFECT_NG_QTY04, 0) AS HEIGHT_DEFECT_NG_QTY04 ,             -- 高さ不良-NG数量04
    NVL( WASTE_MATERIAL01, 0) AS WASTE_MATERIAL01 ,                         -- 資材廃材記録数量01
    NVL( WASTE_MATERIAL02, 0) AS WASTE_MATERIAL02 ,                         -- 資材廃材記録数量02
    NVL( WASTE_MATERIAL03, 0) AS WASTE_MATERIAL03 ,                         -- 資材廃材記録数量03
    NVL( WASTE_MATERIAL04, 0) AS WASTE_MATERIAL04 ,                         -- 資材廃材記録数量04
    NVL( WASTE_MATERIAL05, 0) AS WASTE_MATERIAL05 ,                         -- 資材廃材記録数量05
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
  FROM C_U216D
;

