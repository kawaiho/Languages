------------------------------------------------------------------
--  ***** ビュー作成用SQLスクリプト(DLL) *****
-- 【ビュー名】
-- 　　日本語名　　：作業日報ヘッダ（組立・AA・2.2）
-- 　　英名（実名）：ZV_C_U211D
--                                   2015/09/17(Thu) 13:41:13
------------------------------------------------------------------

--以下は「DROP VIEW～」文です。すでに既存のビューがあれば使用。新規のときは無視。
DROP VIEW ZV_C_U211D
;

--以下は「CREATE VIEW～」文です。
CREATE VIEW ZV_C_U211D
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
    PROD_START_TIME ,                                                       -- 生産開始時間
    PROD_END_TIME ,                                                         -- 生産終了時間
    NVL( MAT_LOSS_QTY01, 0) AS MAT_LOSS_QTY01 ,                             -- 材料ロス数量01
    NVL( MAT_LOSS_QTY02, 0) AS MAT_LOSS_QTY02 ,                             -- 材料ロス数量02
    NVL( MAT_LOSS_QTY03, 0) AS MAT_LOSS_QTY03 ,                             -- 材料ロス数量03
    NVL( MAT_LOSS_QTY04, 0) AS MAT_LOSS_QTY04 ,                             -- 材料ロス数量04
    NVL( MAT_LOSS_QTY05, 0) AS MAT_LOSS_QTY05 ,                             -- 材料ロス数量05
    NVL( MAT_LOSS_QTY06, 0) AS MAT_LOSS_QTY06 ,                             -- 材料ロス数量06
    NVL( MAT_LOSS_QTY07, 0) AS MAT_LOSS_QTY07 ,                             -- 材料ロス数量07
    NVL( MAT_LOSS_QTY08, 0) AS MAT_LOSS_QTY08 ,                             -- 材料ロス数量08
    NVL( MAT_LOSS_QTY09, 0) AS MAT_LOSS_QTY09 ,                             -- 材料ロス数量09
    NVL( MAT_LOSS_QTY10, 0) AS MAT_LOSS_QTY10 ,                             -- 材料ロス数量10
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
    NVL( DEFECT_DTL_QTY01, 0) AS DEFECT_DTL_QTY01 ,                         -- 不良詳細数量01
    NVL( DEFECT_DTL_QTY02, 0) AS DEFECT_DTL_QTY02 ,                         -- 不良詳細数量02
    NVL( DEFECT_DTL_QTY03, 0) AS DEFECT_DTL_QTY03 ,                         -- 不良詳細数量03
    NVL( DEFECT_DTL_QTY04, 0) AS DEFECT_DTL_QTY04 ,                         -- 不良詳細数量04
    NVL( DEFECT_DTL_QTY05, 0) AS DEFECT_DTL_QTY05 ,                         -- 不良詳細数量05
    NVL( DEFECT_DTL_QTY06, 0) AS DEFECT_DTL_QTY06 ,                         -- 不良詳細数量06
    NVL( DEFECT_DTL_QTY07, 0) AS DEFECT_DTL_QTY07 ,                         -- 不良詳細数量07
    NVL( DEFECT_DTL_QTY08, 0) AS DEFECT_DTL_QTY08 ,                         -- 不良詳細数量08
    NVL( DEFECT_DTL_QTY09, 0) AS DEFECT_DTL_QTY09 ,                         -- 不良詳細数量09
    NVL( DEFECT_DTL_QTY10, 0) AS DEFECT_DTL_QTY10 ,                         -- 不良詳細数量10
    NVL( DEFECT_DTL_QTY11, 0) AS DEFECT_DTL_QTY11 ,                         -- 不良詳細数量11
    NVL( DEFECT_DTL_QTY12, 0) AS DEFECT_DTL_QTY12 ,                         -- 不良詳細数量12
    NVL( DEFECT_DTL_QTY13, 0) AS DEFECT_DTL_QTY13 ,                         -- 不良詳細数量13
    NVL( DEFECT_DTL_QTY14, 0) AS DEFECT_DTL_QTY14 ,                         -- 不良詳細数量14
    NVL( DEFECT_DTL_QTY15, 0) AS DEFECT_DTL_QTY15 ,                         -- 不良詳細数量15
    NVL( DEFECT_DTL_QTY16, 0) AS DEFECT_DTL_QTY16 ,                         -- 不良詳細数量16
    NVL( DEFECT_DTL_QTY17, 0) AS DEFECT_DTL_QTY17 ,                         -- 不良詳細数量17
    NVL( DEFECT_DTL_QTY18, 0) AS DEFECT_DTL_QTY18 ,                         -- 不良詳細数量18
    NVL( DEFECT_DTL_QTY19, 0) AS DEFECT_DTL_QTY19 ,                         -- 不良詳細数量19
    NVL( DEFECT_DTL_QTY20, 0) AS DEFECT_DTL_QTY20 ,                         -- 不良詳細数量20
    NVL( DEFECT_DTL_QTY21, 0) AS DEFECT_DTL_QTY21 ,                         -- 不良詳細数量21
    NVL( DEFECT_DTL_QTY22, 0) AS DEFECT_DTL_QTY22 ,                         -- 不良詳細数量22
    NVL( DEFECT_DTL_QTY23, 0) AS DEFECT_DTL_QTY23 ,                         -- 不良詳細数量23
    NVL( DEFECT_DTL_QTY24, 0) AS DEFECT_DTL_QTY24 ,                         -- 不良詳細数量24
    NVL( DEFECT_DTL_QTY25, 0) AS DEFECT_DTL_QTY25 ,                         -- 不良詳細数量25
    NVL( DEFECT_DTL_QTY26, 0) AS DEFECT_DTL_QTY26 ,                         -- 不良詳細数量26
    NVL( DEFECT_DTL_QTY27, 0) AS DEFECT_DTL_QTY27 ,                         -- 不良詳細数量27
    NVL( DEFECT_DTL_QTY28, 0) AS DEFECT_DTL_QTY28 ,                         -- 不良詳細数量28
    NVL( DEFECT_DTL_QTY29, 0) AS DEFECT_DTL_QTY29 ,                         -- 不良詳細数量29
    NVL( DEFECT_DTL_QTY30, 0) AS DEFECT_DTL_QTY30 ,                         -- 不良詳細数量30
    NVL( DEFECT_DTL_QTY31, 0) AS DEFECT_DTL_QTY31 ,                         -- 不良詳細数量31
    NVL( DEFECT_DTL_QTY32, 0) AS DEFECT_DTL_QTY32 ,                         -- 不良詳細数量32
    NVL( DEFECT_DTL_QTY33, 0) AS DEFECT_DTL_QTY33 ,                         -- 不良詳細数量33
    NVL( DEFECT_DTL_QTY34, 0) AS DEFECT_DTL_QTY34 ,                         -- 不良詳細数量34
    NVL( DEFECT_DTL_QTY35, 0) AS DEFECT_DTL_QTY35 ,                         -- 不良詳細数量35
    NVL( DEFECT_DTL_QTY36, 0) AS DEFECT_DTL_QTY36 ,                         -- 不良詳細数量36
    NVL( DEFECT_DTL_QTY37, 0) AS DEFECT_DTL_QTY37 ,                         -- 不良詳細数量37
    NVL( DEFECT_DTL_QTY38, 0) AS DEFECT_DTL_QTY38 ,                         -- 不良詳細数量38
    NVL( DEFECT_DTL_QTY39, 0) AS DEFECT_DTL_QTY39 ,                         -- 不良詳細数量39
    NVL( DEFECT_DTL_QTY40, 0) AS DEFECT_DTL_QTY40 ,                         -- 不良詳細数量40
    NVL( DEFECT_DTL_QTY41, 0) AS DEFECT_DTL_QTY41 ,                         -- 不良詳細数量41
    NVL( DEFECT_DTL_QTY42, 0) AS DEFECT_DTL_QTY42 ,                         -- 不良詳細数量42
    NVL( DEFECT_DTL_QTY43, 0) AS DEFECT_DTL_QTY43 ,                         -- 不良詳細数量43
    NVL( DEFECT_DTL_QTY44, 0) AS DEFECT_DTL_QTY44 ,                         -- 不良詳細数量44
    NVL( DEFECT_DTL_QTY45, 0) AS DEFECT_DTL_QTY45 ,                         -- 不良詳細数量45
    NVL( DEFECT_DTL_QTY46, 0) AS DEFECT_DTL_QTY46 ,                         -- 不良詳細数量46
    NVL( DEFECT_DTL_QTY47, 0) AS DEFECT_DTL_QTY47 ,                         -- 不良詳細数量47
    NVL( DEFECT_DTL_QTY48, 0) AS DEFECT_DTL_QTY48 ,                         -- 不良詳細数量48
    NVL( DEFECT_DTL_QTY49, 0) AS DEFECT_DTL_QTY49 ,                         -- 不良詳細数量49
    NVL( DEFECT_DTL_QTY50, 0) AS DEFECT_DTL_QTY50 ,                         -- 不良詳細数量50
    NVL( DEFECT_DTL_QTY51, 0) AS DEFECT_DTL_QTY51 ,                         -- 不良詳細数量51
    NVL( DEFECT_DTL_QTY52, 0) AS DEFECT_DTL_QTY52 ,                         -- 不良詳細数量52
    NVL( DEFECT_DTL_QTY53, 0) AS DEFECT_DTL_QTY53 ,                         -- 不良詳細数量53
    NVL( DEFECT_DTL_QTY54, 0) AS DEFECT_DTL_QTY54 ,                         -- 不良詳細数量54
    NVL( DEFECT_DTL_QTY55, 0) AS DEFECT_DTL_QTY55 ,                         -- 不良詳細数量55
    NVL( DEFECT_DTL_QTY56, 0) AS DEFECT_DTL_QTY56 ,                         -- 不良詳細数量56
    NVL( DEFECT_DTL_QTY57, 0) AS DEFECT_DTL_QTY57 ,                         -- 不良詳細数量57
    NVL( DEFECT_DTL_QTY58, 0) AS DEFECT_DTL_QTY58 ,                         -- 不良詳細数量58
    NVL( DEFECT_DTL_QTY59, 0) AS DEFECT_DTL_QTY59 ,                         -- 不良詳細数量59
    NVL( DEFECT_DTL_QTY60, 0) AS DEFECT_DTL_QTY60 ,                         -- 不良詳細数量60
    NVL( DEFECT_DTL_QTY61, 0) AS DEFECT_DTL_QTY61 ,                         -- 不良詳細数量61
    NVL( DEFECT_DTL_QTY62, 0) AS DEFECT_DTL_QTY62 ,                         -- 不良詳細数量62
    NVL( DEFECT_DTL_QTY63, 0) AS DEFECT_DTL_QTY63 ,                         -- 不良詳細数量63
    NVL( DEFECT_DTL_QTY64, 0) AS DEFECT_DTL_QTY64 ,                         -- 不良詳細数量64
    NVL( DEFECT_DTL_QTY65, 0) AS DEFECT_DTL_QTY65 ,                         -- 不良詳細数量65
    NVL( DEFECT_DTL_QTY66, 0) AS DEFECT_DTL_QTY66 ,                         -- 不良詳細数量66
    NVL( DEFECT_DTL_QTY67, 0) AS DEFECT_DTL_QTY67 ,                         -- 不良詳細数量67
    NVL( DEFECT_DTL_QTY68, 0) AS DEFECT_DTL_QTY68 ,                         -- 不良詳細数量68
    NVL( DEFECT_DTL_QTY69, 0) AS DEFECT_DTL_QTY69 ,                         -- 不良詳細数量69
    NVL( DEFECT_DTL_QTY70, 0) AS DEFECT_DTL_QTY70 ,                         -- 不良詳細数量70
    NVL( DEFECT_DTL_QTY71, 0) AS DEFECT_DTL_QTY71 ,                         -- 不良詳細数量71
    NVL( DEFECT_DTL_QTY72, 0) AS DEFECT_DTL_QTY72 ,                         -- 不良詳細数量72
    NVL( DEFECT_DTL_QTY73, 0) AS DEFECT_DTL_QTY73 ,                         -- 不良詳細数量73
    NVL( DEFECT_DTL_QTY74, 0) AS DEFECT_DTL_QTY74 ,                         -- 不良詳細数量74
    NVL( DEFECT_DTL_QTY75, 0) AS DEFECT_DTL_QTY75 ,                         -- 不良詳細数量75
    NVL( DEFECT_DTL_QTY76, 0) AS DEFECT_DTL_QTY76 ,                         -- 不良詳細数量76
    NVL( DEFECT_DTL_QTY77, 0) AS DEFECT_DTL_QTY77 ,                         -- 不良詳細数量77
    NVL( DEFECT_DTL_QTY78, 0) AS DEFECT_DTL_QTY78 ,                         -- 不良詳細数量78
    NVL( DEFECT_DTL_QTY79, 0) AS DEFECT_DTL_QTY79 ,                         -- 不良詳細数量79
    NVL( DEFECT_DTL_QTY80, 0) AS DEFECT_DTL_QTY80 ,                         -- 不良詳細数量80
    NVL( DEFECT_DTL_QTY81, 0) AS DEFECT_DTL_QTY81 ,                         -- 不良詳細数量81
    NVL( DEFECT_DTL_QTY82, 0) AS DEFECT_DTL_QTY82 ,                         -- 不良詳細数量82
    NVL( DEFECT_DTL_QTY83, 0) AS DEFECT_DTL_QTY83 ,                         -- 不良詳細数量83
    NVL( DEFECT_DTL_QTY84, 0) AS DEFECT_DTL_QTY84 ,                         -- 不良詳細数量84
    NVL( DEFECT_DTL_QTY85, 0) AS DEFECT_DTL_QTY85 ,                         -- 不良詳細数量85
    NVL( DEFECT_DTL_QTY86, 0) AS DEFECT_DTL_QTY86 ,                         -- 不良詳細数量86
    NVL( DEFECT_DTL_QTY87, 0) AS DEFECT_DTL_QTY87 ,                         -- 不良詳細数量87
    NVL( DEFECT_DTL_QTY88, 0) AS DEFECT_DTL_QTY88 ,                         -- 不良詳細数量88
    NVL( DEFECT_DTL_QTY89, 0) AS DEFECT_DTL_QTY89 ,                         -- 不良詳細数量89
    NVL( DEFECT_DTL_QTY90, 0) AS DEFECT_DTL_QTY90 ,                         -- 不良詳細数量90
    NVL( DEFECT_DTL_QTY91, 0) AS DEFECT_DTL_QTY91 ,                         -- 不良詳細数量91
    NVL( DEFECT_DTL_QTY92, 0) AS DEFECT_DTL_QTY92 ,                         -- 不良詳細数量92
    NVL( DEFECT_DTL_QTY93, 0) AS DEFECT_DTL_QTY93 ,                         -- 不良詳細数量93
    NVL( DEFECT_DTL_QTY94, 0) AS DEFECT_DTL_QTY94 ,                         -- 不良詳細数量94
    NVL( DEFECT_DTL_QTY95, 0) AS DEFECT_DTL_QTY95 ,                         -- 不良詳細数量95
    NVL( DEFECT_DTL_QTY96, 0) AS DEFECT_DTL_QTY96 ,                         -- 不良詳細数量96
    NVL( DEFECT_DTL_QTY97, 0) AS DEFECT_DTL_QTY97 ,                         -- 不良詳細数量97
    NVL( DEFECT_DTL_QTY98, 0) AS DEFECT_DTL_QTY98 ,                         -- 不良詳細数量98
    NVL( DEFECT_DTL_QTY99, 0) AS DEFECT_DTL_QTY99 ,                         -- 不良詳細数量99
    NVL( DEFECT_DTL_QTY100, 0) AS DEFECT_DTL_QTY100 ,                       -- 不良詳細数量100
    NVL( DEFECT_DTL_QTY101, 0) AS DEFECT_DTL_QTY101 ,                       -- 不良詳細数量101
    NVL( DEFECT_DTL_QTY102, 0) AS DEFECT_DTL_QTY102 ,                       -- 不良詳細数量102
    NVL( DEFECT_DTL_QTY103, 0) AS DEFECT_DTL_QTY103 ,                       -- 不良詳細数量103
    NVL( DEFECT_DTL_QTY104, 0) AS DEFECT_DTL_QTY104 ,                       -- 不良詳細数量104
    NVL( DEFECT_DTL_QTY105, 0) AS DEFECT_DTL_QTY105 ,                       -- 不良詳細数量105
    NVL( DEFECT_DTL_QTY106, 0) AS DEFECT_DTL_QTY106 ,                       -- 不良詳細数量106
    NVL( DEFECT_DTL_QTY107, 0) AS DEFECT_DTL_QTY107 ,                       -- 不良詳細数量107
    NVL( DEFECT_DTL_QTY108, 0) AS DEFECT_DTL_QTY108 ,                       -- 不良詳細数量108
    NVL( DEFECT_DTL_QTY109, 0) AS DEFECT_DTL_QTY109 ,                       -- 不良詳細数量109
    NVL( DEFECT_DTL_QTY110, 0) AS DEFECT_DTL_QTY110 ,                       -- 不良詳細数量110
    NVL( DEFECT_DTL_QTY111, 0) AS DEFECT_DTL_QTY111 ,                       -- 不良詳細数量111
    NVL( DEFECT_DTL_QTY112, 0) AS DEFECT_DTL_QTY112 ,                       -- 不良詳細数量112
    NVL( DEFECT_DTL_QTY113, 0) AS DEFECT_DTL_QTY113 ,                       -- 不良詳細数量113
    NVL( DEFECT_DTL_QTY114, 0) AS DEFECT_DTL_QTY114 ,                       -- 不良詳細数量114
    NVL( DEFECT_DTL_QTY115, 0) AS DEFECT_DTL_QTY115 ,                       -- 不良詳細数量115
    NVL( DEFECT_DTL_QTY116, 0) AS DEFECT_DTL_QTY116 ,                       -- 不良詳細数量116
    NVL( DEFECT_DTL_QTY117, 0) AS DEFECT_DTL_QTY117 ,                       -- 不良詳細数量117
    NVL( DEFECT_DTL_QTY118, 0) AS DEFECT_DTL_QTY118 ,                       -- 不良詳細数量118
    NVL( DEFECT_DTL_QTY119, 0) AS DEFECT_DTL_QTY119 ,                       -- 不良詳細数量119
    NVL( DEFECT_DTL_QTY120, 0) AS DEFECT_DTL_QTY120 ,                       -- 不良詳細数量120
    NVL( DEFECT_DTL_QTY121, 0) AS DEFECT_DTL_QTY121 ,                       -- 不良詳細数量121
    NVL( DEFECT_DTL_QTY122, 0) AS DEFECT_DTL_QTY122 ,                       -- 不良詳細数量122
    NVL( DEFECT_DTL_QTY123, 0) AS DEFECT_DTL_QTY123 ,                       -- 不良詳細数量123
    NVL( DEFECT_DTL_QTY124, 0) AS DEFECT_DTL_QTY124 ,                       -- 不良詳細数量124
    NVL( DEFECT_DTL_QTY125, 0) AS DEFECT_DTL_QTY125 ,                       -- 不良詳細数量125
    NVL( DEFECT_DTL_QTY126, 0) AS DEFECT_DTL_QTY126 ,                       -- 不良詳細数量126
    NVL( DEFECT_DTL_QTY127, 0) AS DEFECT_DTL_QTY127 ,                       -- 不良詳細数量127
    NVL( DEFECT_DTL_QTY128, 0) AS DEFECT_DTL_QTY128 ,                       -- 不良詳細数量128
    NVL( DEFECT_DTL_QTY129, 0) AS DEFECT_DTL_QTY129 ,                       -- 不良詳細数量129
    NVL( DEFECT_DTL_QTY130, 0) AS DEFECT_DTL_QTY130 ,                       -- 不良詳細数量130
    NVL( DEFECT_DTL_QTY131, 0) AS DEFECT_DTL_QTY131 ,                       -- 不良詳細数量131
    NVL( DEFECT_DTL_QTY132, 0) AS DEFECT_DTL_QTY132 ,                       -- 不良詳細数量132
    NVL( DEFECT_DTL_QTY133, 0) AS DEFECT_DTL_QTY133 ,                       -- 不良詳細数量133
    NVL( DEFECT_DTL_QTY134, 0) AS DEFECT_DTL_QTY134 ,                       -- 不良詳細数量134
    NVL( DEFECT_DTL_QTY135, 0) AS DEFECT_DTL_QTY135 ,                       -- 不良詳細数量135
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
    NVL( FUNCTION_DEFECT_QTY01, 0) AS FUNCTION_DEFECT_QTY01 ,               -- 工程別不良数量01
    NVL( FUNCTION_DEFECT_QTY02, 0) AS FUNCTION_DEFECT_QTY02 ,               -- 工程別不良数量02
    NVL( FUNCTION_DEFECT_QTY03, 0) AS FUNCTION_DEFECT_QTY03 ,               -- 工程別不良数量03
    NVL( FUNCTION_DEFECT_QTY04, 0) AS FUNCTION_DEFECT_QTY04 ,               -- 工程別不良数量04
    NVL( FUNCTION_DEFECT_QTY05, 0) AS FUNCTION_DEFECT_QTY05 ,               -- 工程別不良数量05
    NVL( FUNCTION_DEFECT_QTY06, 0) AS FUNCTION_DEFECT_QTY06 ,               -- 工程別不良数量06
    NVL( FUNCTION_DEFECT_QTY07, 0) AS FUNCTION_DEFECT_QTY07 ,               -- 工程別不良数量07
    NVL( FUNCTION_DEFECT_QTY08, 0) AS FUNCTION_DEFECT_QTY08 ,               -- 工程別不良数量08
    NVL( FUNCTION_DEFECT_QTY09, 0) AS FUNCTION_DEFECT_QTY09 ,               -- 工程別不良数量09
    NVL( FUNCTION_DEFECT_QTY10, 0) AS FUNCTION_DEFECT_QTY10 ,               -- 工程別不良数量10
    NVL( FUNCTION_DEFECT_QTY11, 0) AS FUNCTION_DEFECT_QTY11 ,               -- 工程別不良数量11
    NVL( FUNCTION_DEFECT_QTY12, 0) AS FUNCTION_DEFECT_QTY12 ,               -- 工程別不良数量12
    NVL( FUNCTION_DEFECT_QTY13, 0) AS FUNCTION_DEFECT_QTY13 ,               -- 工程別不良数量13
    NVL( FUNCTION_DEFECT_QTY14, 0) AS FUNCTION_DEFECT_QTY14 ,               -- 工程別不良数量14
    NVL( FUNCTION_DEFECT_QTY15, 0) AS FUNCTION_DEFECT_QTY15 ,               -- 工程別不良数量15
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
    NVL( OTHER_QTY11, 0) AS OTHER_QTY11 ,                                   -- その他数量11
    NVL( OTHER_QTY12, 0) AS OTHER_QTY12 ,                                   -- その他数量12
    NVL( OTHER_QTY13, 0) AS OTHER_QTY13 ,                                   -- その他数量13
    NVL( OTHER_QTY14, 0) AS OTHER_QTY14 ,                                   -- その他数量14
    NVL( OTHER_QTY15, 0) AS OTHER_QTY15 ,                                   -- その他数量15
    NVL( OTHER_QTY16, 0) AS OTHER_QTY16 ,                                   -- その他数量16
    NVL( OTHER_QTY17, 0) AS OTHER_QTY17 ,                                   -- その他数量17
    NVL( OTHER_QTY18, 0) AS OTHER_QTY18 ,                                   -- その他数量18
    NVL( OTHER_QTY19, 0) AS OTHER_QTY19 ,                                   -- その他数量19
    NVL( OTHER_QTY20, 0) AS OTHER_QTY20 ,                                   -- その他数量20
    NVL( OTHER_QTY21, 0) AS OTHER_QTY21 ,                                   -- その他数量21
    NVL( OTHER_QTY22, 0) AS OTHER_QTY22 ,                                   -- その他数量22
    NVL( OTHER_QTY23, 0) AS OTHER_QTY23 ,                                   -- その他数量23
    NVL( OTHER_QTY24, 0) AS OTHER_QTY24 ,                                   -- その他数量24
    NVL( OTHER_QTY25, 0) AS OTHER_QTY25 ,                                   -- その他数量25
    NVL( OTHER_QTY26, 0) AS OTHER_QTY26 ,                                   -- その他数量26
    NVL( OTHER_QTY27, 0) AS OTHER_QTY27 ,                                   -- その他数量27
    NVL( OTHER_QTY28, 0) AS OTHER_QTY28 ,                                   -- その他数量28
    NVL( OTHER_QTY29, 0) AS OTHER_QTY29 ,                                   -- その他数量29
    NVL( OTHER_QTY30, 0) AS OTHER_QTY30 ,                                   -- その他数量30
    NVL( OTHER_QTY31, 0) AS OTHER_QTY31 ,                                   -- その他数量31
    NVL( OTHER_QTY32, 0) AS OTHER_QTY32 ,                                   -- その他数量32
    NVL( OTHER_QTY33, 0) AS OTHER_QTY33 ,                                   -- その他数量33
    NVL( OTHER_QTY34, 0) AS OTHER_QTY34 ,                                   -- その他数量34
    NVL( OTHER_QTY35, 0) AS OTHER_QTY35 ,                                   -- その他数量35
    NVL( OTHER_QTY36, 0) AS OTHER_QTY36 ,                                   -- その他数量36
    NVL( OTHER_QTY37, 0) AS OTHER_QTY37 ,                                   -- その他数量37
    NVL( OTHER_QTY38, 0) AS OTHER_QTY38 ,                                   -- その他数量38
    NVL( OTHER_QTY39, 0) AS OTHER_QTY39 ,                                   -- その他数量39
    NVL( OTHER_QTY40, 0) AS OTHER_QTY40 ,                                   -- その他数量40
    NVL( OTHER_QTY41, 0) AS OTHER_QTY41 ,                                   -- その他数量41
    NVL( OTHER_QTY42, 0) AS OTHER_QTY42 ,                                   -- その他数量42
    NVL( OTHER_QTY43, 0) AS OTHER_QTY43 ,                                   -- その他数量43
    NVL( OTHER_QTY44, 0) AS OTHER_QTY44 ,                                   -- その他数量44
    NVL( OTHER_QTY45, 0) AS OTHER_QTY45 ,                                   -- その他数量45
    NVL( OTHER_QTY46, 0) AS OTHER_QTY46 ,                                   -- その他数量46
    NVL( OTHER_QTY47, 0) AS OTHER_QTY47 ,                                   -- その他数量47
    NVL( OTHER_QTY48, 0) AS OTHER_QTY48 ,                                   -- その他数量48
    NVL( OTHER_QTY49, 0) AS OTHER_QTY49 ,                                   -- その他数量49
    NVL( OTHER_QTY50, 0) AS OTHER_QTY50 ,                                   -- その他数量50
    NVL( MACH_CAPA, 0) AS MACH_CAPA ,                                       -- 設備能力
    NVL( PROD_QTY01, 0) AS PROD_QTY01 ,                                     -- 生産セル数01
    NVL( PROD_QTY02, 0) AS PROD_QTY02 ,                                     -- 生産セル数02
    NVL( PROD_QTY03, 0) AS PROD_QTY03 ,                                     -- 生産セル数03
    NVL( PROD_QTY04, 0) AS PROD_QTY04 ,                                     -- 生産セル数04
    NVL( PROD_QTY05, 0) AS PROD_QTY05 ,                                     -- 生産セル数05
    NVL( PROD_QTY06, 0) AS PROD_QTY06 ,                                     -- 生産セル数06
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
    NVL( UN_WRK_MIN21, 0) AS UN_WRK_MIN21 ,                                 -- 非可動時間21（分）
    NVL( UN_WRK_MIN22, 0) AS UN_WRK_MIN22 ,                                 -- 非可動時間22（分）
    NVL( UN_WRK_MIN23, 0) AS UN_WRK_MIN23 ,                                 -- 非可動時間23（分）
    NVL( UN_WRK_MIN24, 0) AS UN_WRK_MIN24 ,                                 -- 非可動時間24（分）
    NVL( UN_WRK_MIN25, 0) AS UN_WRK_MIN25 ,                                 -- 非可動時間25（分）
    NVL( UN_WRK_MIN26, 0) AS UN_WRK_MIN26 ,                                 -- 非可動時間26（分）
    NVL( UN_WRK_MIN27, 0) AS UN_WRK_MIN27 ,                                 -- 非可動時間27（分）
    NVL( UN_WRK_MIN28, 0) AS UN_WRK_MIN28 ,                                 -- 非可動時間28（分）
    NVL( UN_WRK_MIN29, 0) AS UN_WRK_MIN29 ,                                 -- 非可動時間29（分）
    NVL( UN_WRK_MIN30, 0) AS UN_WRK_MIN30 ,                                 -- 非可動時間30（分）
    NVL( UN_WRK_MIN31, 0) AS UN_WRK_MIN31 ,                                 -- 非可動時間31（分）
    NVL( UN_WRK_MIN32, 0) AS UN_WRK_MIN32 ,                                 -- 非可動時間32（分）
    NVL( UN_WRK_MIN33, 0) AS UN_WRK_MIN33 ,                                 -- 非可動時間33（分）
    NVL( UN_WRK_MIN34, 0) AS UN_WRK_MIN34 ,                                 -- 非可動時間34（分）
    NVL( UN_WRK_MIN35, 0) AS UN_WRK_MIN35 ,                                 -- 非可動時間35（分）
    NVL( UN_WRK_MIN36, 0) AS UN_WRK_MIN36 ,                                 -- 非可動時間36（分）
    NVL( UN_WRK_MIN37, 0) AS UN_WRK_MIN37 ,                                 -- 非可動時間37（分）
    NVL( UN_WRK_MIN38, 0) AS UN_WRK_MIN38 ,                                 -- 非可動時間38（分）
    NVL( UN_WRK_MIN39, 0) AS UN_WRK_MIN39 ,                                 -- 非可動時間39（分）
    NVL( UN_WRK_MIN40, 0) AS UN_WRK_MIN40 ,                                 -- 非可動時間40（分）
    NVL( UN_WRK_MIN41, 0) AS UN_WRK_MIN41 ,                                 -- 非可動時間41（分）
    NVL( UN_WRK_MIN42, 0) AS UN_WRK_MIN42 ,                                 -- 非可動時間42（分）
    NVL( UN_WRK_MIN43, 0) AS UN_WRK_MIN43 ,                                 -- 非可動時間43（分）
    NVL( UN_WRK_MIN44, 0) AS UN_WRK_MIN44 ,                                 -- 非可動時間44（分）
    NVL( UN_WRK_MIN45, 0) AS UN_WRK_MIN45 ,                                 -- 非可動時間45（分）
    NVL( UN_WRK_MIN46, 0) AS UN_WRK_MIN46 ,                                 -- 非可動時間46（分）
    NVL( UN_WRK_MIN47, 0) AS UN_WRK_MIN47 ,                                 -- 非可動時間47（分）
    NVL( UN_WRK_MIN48, 0) AS UN_WRK_MIN48 ,                                 -- 非可動時間48（分）
    NVL( UN_WRK_MIN49, 0) AS UN_WRK_MIN49 ,                                 -- 非可動時間49（分）
    NVL( UN_WRK_MIN50, 0) AS UN_WRK_MIN50 ,                                 -- 非可動時間50（分）
    NVL( UN_WRK_MIN51, 0) AS UN_WRK_MIN51 ,                                 -- 非可動時間51（分）
    NVL( UN_WRK_MIN52, 0) AS UN_WRK_MIN52 ,                                 -- 非可動時間52（分）
    NVL( UN_WRK_MIN53, 0) AS UN_WRK_MIN53 ,                                 -- 非可動時間53（分）
    NVL( UN_WRK_MIN54, 0) AS UN_WRK_MIN54 ,                                 -- 非可動時間54（分）
    NVL( UN_WRK_MIN55, 0) AS UN_WRK_MIN55 ,                                 -- 非可動時間55（分）
    NVL( UN_WRK_MIN56, 0) AS UN_WRK_MIN56 ,                                 -- 非可動時間56（分）
    NVL( UN_WRK_MIN57, 0) AS UN_WRK_MIN57 ,                                 -- 非可動時間57（分）
    NVL( UN_WRK_MIN58, 0) AS UN_WRK_MIN58 ,                                 -- 非可動時間58（分）
    NVL( UN_WRK_MIN59, 0) AS UN_WRK_MIN59 ,                                 -- 非可動時間59（分）
    NVL( UN_WRK_MIN60, 0) AS UN_WRK_MIN60 ,                                 -- 非可動時間60（分）
    NVL( UN_WRK_MIN61, 0) AS UN_WRK_MIN61 ,                                 -- 非可動時間61（分）
    NVL( UN_WRK_MIN62, 0) AS UN_WRK_MIN62 ,                                 -- 非可動時間62（分）
    NVL( UN_WRK_MIN63, 0) AS UN_WRK_MIN63 ,                                 -- 非可動時間63（分）
    NVL( UN_WRK_MIN64, 0) AS UN_WRK_MIN64 ,                                 -- 非可動時間64（分）
    NVL( UN_WRK_MIN65, 0) AS UN_WRK_MIN65 ,                                 -- 非可動時間65（分）
    NVL( UN_WRK_MIN66, 0) AS UN_WRK_MIN66 ,                                 -- 非可動時間66（分）
    NVL( UN_WRK_MIN67, 0) AS UN_WRK_MIN67 ,                                 -- 非可動時間67（分）
    NVL( UN_WRK_MIN68, 0) AS UN_WRK_MIN68 ,                                 -- 非可動時間68（分）
    NVL( UN_WRK_MIN69, 0) AS UN_WRK_MIN69 ,                                 -- 非可動時間69（分）
    NVL( UN_WRK_MIN70, 0) AS UN_WRK_MIN70 ,                                 -- 非可動時間70（分）
    NVL( UN_WRK_MIN71, 0) AS UN_WRK_MIN71 ,                                 -- 非可動時間71（分）
    NVL( UN_WRK_MIN72, 0) AS UN_WRK_MIN72 ,                                 -- 非可動時間72（分）
    NVL( UN_WRK_MIN73, 0) AS UN_WRK_MIN73 ,                                 -- 非可動時間73（分）
    NVL( UN_WRK_MIN74, 0) AS UN_WRK_MIN74 ,                                 -- 非可動時間74（分）
    NVL( UN_WRK_MIN75, 0) AS UN_WRK_MIN75 ,                                 -- 非可動時間75（分）
    NVL( UN_WRK_MIN76, 0) AS UN_WRK_MIN76 ,                                 -- 非可動時間76（分）
    NVL( UN_WRK_MIN77, 0) AS UN_WRK_MIN77 ,                                 -- 非可動時間77（分）
    NVL( UN_WRK_MIN78, 0) AS UN_WRK_MIN78 ,                                 -- 非可動時間78（分）
    NVL( UN_WRK_MIN79, 0) AS UN_WRK_MIN79 ,                                 -- 非可動時間79（分）
    NVL( UN_WRK_MIN80, 0) AS UN_WRK_MIN80 ,                                 -- 非可動時間80（分）
    NVL( UN_WRK_MIN81, 0) AS UN_WRK_MIN81 ,                                 -- 非可動時間81（分）
    NVL( UN_WRK_MIN82, 0) AS UN_WRK_MIN82 ,                                 -- 非可動時間82（分）
    NVL( UN_WRK_MIN83, 0) AS UN_WRK_MIN83 ,                                 -- 非可動時間83（分）
    NVL( UN_WRK_MIN84, 0) AS UN_WRK_MIN84 ,                                 -- 非可動時間84（分）
    NVL( UN_WRK_MIN85, 0) AS UN_WRK_MIN85 ,                                 -- 非可動時間85（分）
    NVL( UN_WRK_MIN86, 0) AS UN_WRK_MIN86 ,                                 -- 非可動時間86（分）
    NVL( UN_WRK_MIN87, 0) AS UN_WRK_MIN87 ,                                 -- 非可動時間87（分）
    NVL( UN_WRK_MIN88, 0) AS UN_WRK_MIN88 ,                                 -- 非可動時間88（分）
    NVL( UN_WRK_MIN89, 0) AS UN_WRK_MIN89 ,                                 -- 非可動時間89（分）
    NVL( UN_WRK_MIN90, 0) AS UN_WRK_MIN90 ,                                 -- 非可動時間90（分）
    NVL( UN_WRK_MIN91, 0) AS UN_WRK_MIN91 ,                                 -- 非可動時間91（分）
    NVL( UN_WRK_MIN92, 0) AS UN_WRK_MIN92 ,                                 -- 非可動時間92（分）
    NVL( UN_WRK_MIN93, 0) AS UN_WRK_MIN93 ,                                 -- 非可動時間93（分）
    NVL( UN_WRK_MIN94, 0) AS UN_WRK_MIN94 ,                                 -- 非可動時間94（分）
    NVL( UN_WRK_MIN95, 0) AS UN_WRK_MIN95 ,                                 -- 非可動時間95（分）
    NVL( UN_WRK_MIN96, 0) AS UN_WRK_MIN96 ,                                 -- 非可動時間96（分）
    NVL( UN_WRK_MIN97, 0) AS UN_WRK_MIN97 ,                                 -- 非可動時間97（分）
    NVL( UN_WRK_MIN98, 0) AS UN_WRK_MIN98 ,                                 -- 非可動時間98（分）
    NVL( UN_WRK_MIN99, 0) AS UN_WRK_MIN99 ,                                 -- 非可動時間99（分）
    NVL( UN_WRK_MIN100, 0) AS UN_WRK_MIN100 ,                               -- 非可動時間100（分）
    NVL( UN_WRK_MIN101, 0) AS UN_WRK_MIN101 ,                               -- 非可動時間101（分）
    NVL( UN_WRK_MIN102, 0) AS UN_WRK_MIN102 ,                               -- 非可動時間102（分）
    NVL( UN_WRK_MIN103, 0) AS UN_WRK_MIN103 ,                               -- 非可動時間103（分）
    NVL( UN_WRK_MIN104, 0) AS UN_WRK_MIN104 ,                               -- 非可動時間104（分）
    NVL( UN_WRK_MIN105, 0) AS UN_WRK_MIN105 ,                               -- 非可動時間105（分）
    NVL( UN_WRK_MIN106, 0) AS UN_WRK_MIN106 ,                               -- 非可動時間106（分）
    NVL( UN_WRK_MIN107, 0) AS UN_WRK_MIN107 ,                               -- 非可動時間107（分）
    NVL( UN_WRK_MIN108, 0) AS UN_WRK_MIN108 ,                               -- 非可動時間108（分）
    NVL( UN_WRK_MIN109, 0) AS UN_WRK_MIN109 ,                               -- 非可動時間109（分）
    NVL( UN_WRK_MIN110, 0) AS UN_WRK_MIN110 ,                               -- 非可動時間110（分）
    NVL( UN_WRK_MIN111, 0) AS UN_WRK_MIN111 ,                               -- 非可動時間111（分）
    NVL( UN_WRK_MIN112, 0) AS UN_WRK_MIN112 ,                               -- 非可動時間112（分）
    NVL( UN_WRK_MIN113, 0) AS UN_WRK_MIN113 ,                               -- 非可動時間113（分）
    NVL( UN_WRK_MIN114, 0) AS UN_WRK_MIN114 ,                               -- 非可動時間114（分）
    NVL( UN_WRK_MIN115, 0) AS UN_WRK_MIN115 ,                               -- 非可動時間115（分）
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
    NVL( MACH_STP_W_MIN13, 0) AS MACH_STP_W_MIN13 ,                         -- 設備停止-待ち時間13（分）
    NVL( MACH_STP_W_MIN14, 0) AS MACH_STP_W_MIN14 ,                         -- 設備停止-待ち時間14（分）
    NVL( MACH_STP_W_MIN15, 0) AS MACH_STP_W_MIN15 ,                         -- 設備停止-待ち時間15（分）
    NVL( MACH_STP_W_MIN16, 0) AS MACH_STP_W_MIN16 ,                         -- 設備停止-待ち時間16（分）
    NVL( MACH_STP_W_MIN17, 0) AS MACH_STP_W_MIN17 ,                         -- 設備停止-待ち時間17（分）
    NVL( MACH_STP_W_MIN18, 0) AS MACH_STP_W_MIN18 ,                         -- 設備停止-待ち時間18（分）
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
    NVL( OFFICE_MIN01, 0) AS OFFICE_MIN01 ,                                 -- 勤務時間01（分）
    NVL( OFFICE_MIN02, 0) AS OFFICE_MIN02 ,                                 -- 勤務時間02（分）
    NVL( OFFICE_MIN03, 0) AS OFFICE_MIN03 ,                                 -- 勤務時間03（分）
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
  FROM C_U211D
;

