CREATE OR REPLACE PACKAGE GLOVIA.C_F1204Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 標準原価積上
  概要   : [品目マスタ]からLLCの降順に品目を抽出し、[原価品目]から原価を取得し、
           [部品表]から下位構成情報を取得して原価を積み上げ、[標準原価積上情報]
           および[標準原価積上情報（内訳）]に設定する。
           ただし、[購買単価調達費内訳]が設定されている品目については、当該
           データの自品番付加価値内訳に反映する。
  名前   : C_F1204Q
  履歴   :
    2014-11-05  FW)MAKITA    新規作成  V1.001
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_f1204q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_bcr_type          IN  VARCHAR2,
    p_rollup_date       IN  VARCHAR2)
    RETURN NUMBER;

  -- 外部呼出し口
  PROCEDURE pr_f1204q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_bcr_type          IN  VARCHAR2,
    p_rollup_date       IN  VARCHAR2);

END C_F1204Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1204Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1204Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_budget_group_all        CONSTANT VARCHAR2(3) := 'ALL';    -- 予算単位：全体
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- 予算単位：全体
  c_bcr_type_ftr            CONSTANT VARCHAR2(3) := 'FTR';    -- BCR種別：次期
  c_bcr_type_ftr_01         CONSTANT VARCHAR2(3) := 'F01';    -- BCR種別：次期（材料退避用）
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_std_01         CONSTANT VARCHAR2(3) := 'S01';    -- BCR種別：標準（材料退避用）
  c_bcr_type_prv            CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：前期（標準）
  c_bcr_type_tmp            CONSTANT VARCHAR2(3) := 'TMP';    -- BCR種別：一時保管
  c_bcr_type_all            CONSTANT VARCHAR2(3) := 'ALL';    -- BCR種別：退避
  c_bcr_type_cur            CONSTANT VARCHAR2(3) := 'CUR';    -- BCR種別：現在
  c_max_past                CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD'); -- 最大過去
  c_max_future              CONSTANT DATE := TO_DATE('20991231', 'YYYYMMDD'); -- 最大未来
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';                    -- オペレータID：バッチ処理
  c_std_rollup_key1         CONSTANT VARCHAR2(10):= 'STD_ROLLUP';             -- 付加価値積上チェック対象ゾーン
  c_debug                   CONSTANT VARCHAR2(1) := 'Y';                      -- デバッグフラグ（Y：ログ出力）
  c_rollup_command_id       CONSTANT VARCHAR2(6) := 'F1204B';                 -- 標準原価積上げバッチコマンドID
  c_rollup_doing            CONSTANT VARCHAR2(3) := 'DOI';                    -- コマンド起動中
  c_rollup_finish           CONSTANT VARCHAR2(3) := 'FIN';                    -- コマンド正常終了
  c_rollup_error            CONSTANT VARCHAR2(3) := 'ERR';                    -- コマンドエラー

  --エラーメッセージ
  c_message_e0271           CONSTANT VARCHAR2(5) := 'E0271';
  c_message_e0271_desc      CONSTANT VARCHAR2(80):= '【エラー】ゾーンなのに付加価値設定がない（ダミー品以外）';
  c_message_e0273           CONSTANT VARCHAR2(5) := 'E0273';
  c_message_e0273_desc      CONSTANT VARCHAR2(80):= '【警告】内訳管理品で、調達費内訳が設定されていない';
  c_message_e0270           CONSTANT VARCHAR2(5) := 'E0270';
  c_message_e0270_desc      CONSTANT VARCHAR2(80):= '【エラー】下位構成品番の構成不正フラグがON';
  c_message_e0272           CONSTANT VARCHAR2(5) := 'E0272';
  c_message_e0272_desc      CONSTANT VARCHAR2(80):= '【エラー】品番の拘束数乗算フラグがONで、拘束数が0';
  c_message_e0274           CONSTANT VARCHAR2(5) := 'E0274';
  c_message_e0274_desc      CONSTANT VARCHAR2(80):= '【エラー】積上原価（合計値）が0';

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [品目マスタ] から [原価品目] を検索するカーソル
  CURSOR cu_item_ccn(x_ccn           c_f103d.ccn%TYPE,
                     x_bcr_type      c_f103d.bcr_type%TYPE,
                     x_bcr_type_01   c_f103d.bcr_type%TYPE) IS
    SELECT q.ccn,
           x_bcr_type AS bcr_type,
           q.item,
           q.revision,
           q.make,
           q.phantom,
           q.zone_cd,
           q.hpl_class,
           q.bind,
           NVL(NVL2(  f6_1.ccn
                    , f6_1.bind_multiple
                    , NVL2(  f6_2.ccn
                           , f6_2.bind_multiple
                           , f6_3.bind_multiple
                          )
                   )
               , c_glovia_null_string
               ) AS bind_multiple,
           q.scrap_pct,
           NVL(NVL2(  f6_1.ccn
                    , f6_1.zone_yeild_ratio
                    , NVL2(  f6_2.ccn
                           , f6_2.zone_yeild_ratio
                           , f6_3.zone_yeild_ratio
                          )
                    )
               , 100
               ) AS zone_yeild_ratio,
           CASE WHEN q.buy_um <> q.stock_um THEN
               NVL(ci.user_num3, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0)
             ELSE
               NVL(ci.user_num3, 0)
           END AS unit_cost,               --標準単価
           NVL2(x7.ccn, c_glovia_yes, c_glovia_null_string) AS va_cost_check_zone,
           NVL2(q.buy_detail, c_glovia_yes, c_glovia_null_string) AS buy_detail,
           0 AS mkt_va_cost_dtl1,
           0 AS mkt_va_cost_dtl2,
           0 AS mkt_va_cost_dtl3,
           0 AS mkt_va_cost_dtl4,
           0 AS mkt_va_cost_dtl5,
           0 AS mkt_va_cost_dtl6,
           0 AS mkt_va_cost_dtl7,
           0 AS mkt_va_cost_dtl8,
           0 AS mkt_va_cost_dtl9,
           0 AS mkt_va_cost_dtl10,
           0 AS mkt_va_cost_dtl11,
           0 AS mkt_va_cost_dtl12,
           0 AS mkt_va_cost_dtl13,
           0 AS mkt_va_cost_dtl14,
           0 AS mkt_va_cost_dtl15,
           0 AS mkt_va_cost_dtl16,
           0 AS mkt_va_cost_dtl17,
           0 AS mkt_va_cost_dtl18,
           0 AS mkt_va_cost_dtl19,
           0 AS mkt_va_cost_dtl20,
           0 AS mkt_va_cost_dtl21,
           0 AS mkt_va_cost_dtl22,
           0 AS mkt_va_cost_dtl23,
           0 AS mkt_va_cost_dtl24,
           0 AS mkt_va_cost_dtl25,
           0 AS mkt_va_cost_dtl26,
           0 AS mkt_va_cost_dtl27,
           0 AS mkt_va_cost_dtl28,
           0 AS mkt_va_cost_dtl29,
           0 AS dsc_va_cost_dtl1,
           0 AS dsc_va_cost_dtl2,
           0 AS dsc_va_cost_dtl3,
           0 AS dsc_va_cost_dtl4,
           0 AS dsc_va_cost_dtl5,
           0 AS dsc_va_cost_dtl6,
           0 AS dsc_va_cost_dtl7,
           0 AS dsc_va_cost_dtl8,
           0 AS dsc_va_cost_dtl9,
           0 AS dsc_va_cost_dtl10,
           0 AS dsc_va_cost_dtl11,
           0 AS dsc_va_cost_dtl12,
           0 AS dsc_va_cost_dtl13,
           0 AS dsc_va_cost_dtl14,
           0 AS dsc_va_cost_dtl15,
           0 AS dsc_va_cost_dtl16,
           0 AS dsc_va_cost_dtl17,
           0 AS dsc_va_cost_dtl18,
           0 AS dsc_va_cost_dtl19,
           0 AS dsc_va_cost_dtl20,
           0 AS dsc_va_cost_dtl21,
           0 AS dsc_va_cost_dtl22,
           0 AS dsc_va_cost_dtl23,
           CASE WHEN q.buy_um <> q.stock_um THEN
               NVL(ci.user_num3, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0)
             ELSE
               NVL(ci.user_num3, 0)
           END AS dsc_va_cost_dtl24,
           0 AS dsc_va_cost_dtl25,
           0 AS dsc_va_cost_dtl26,
           0 AS dsc_va_cost_dtl27,
           0 AS dsc_va_cost_dtl28,
           0 AS dsc_va_cost_dtl29,
        --付加価値
           NVL(NVL2(f6_1.ccn, f6_1.va_cost1, NVL2(f6_2.ccn, f6_2.va_cost1, f6_3.va_cost1)), 0) AS make_va_cost1,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost2, NVL2(f6_2.ccn, f6_2.va_cost2, f6_3.va_cost2)), 0) AS make_va_cost2,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost3, NVL2(f6_2.ccn, f6_2.va_cost3, f6_3.va_cost3)), 0) AS make_va_cost3,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost4, NVL2(f6_2.ccn, f6_2.va_cost4, f6_3.va_cost4)), 0) AS make_va_cost4,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost5, NVL2(f6_2.ccn, f6_2.va_cost5, f6_3.va_cost5)), 0) AS make_va_cost5,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost6, NVL2(f6_2.ccn, f6_2.va_cost6, f6_3.va_cost6)), 0) AS make_va_cost6,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost7, NVL2(f6_2.ccn, f6_2.va_cost7, f6_3.va_cost7)), 0) AS make_va_cost7,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost8, NVL2(f6_2.ccn, f6_2.va_cost8, f6_3.va_cost8)), 0) AS make_va_cost8,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost9, NVL2(f6_2.ccn, f6_2.va_cost9, f6_3.va_cost9)), 0) AS make_va_cost9,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost10, NVL2(f6_2.ccn, f6_2.va_cost10, f6_3.va_cost10)), 0) AS make_va_cost10,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost11, NVL2(f6_2.ccn, f6_2.va_cost11, f6_3.va_cost11)), 0) AS make_va_cost11,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost12, NVL2(f6_2.ccn, f6_2.va_cost12, f6_3.va_cost12)), 0) AS make_va_cost12,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost13, NVL2(f6_2.ccn, f6_2.va_cost13, f6_3.va_cost13)), 0) AS make_va_cost13,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost14, NVL2(f6_2.ccn, f6_2.va_cost14, f6_3.va_cost14)), 0) AS make_va_cost14,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost15, NVL2(f6_2.ccn, f6_2.va_cost15, f6_3.va_cost15)), 0) AS make_va_cost15,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost16, NVL2(f6_2.ccn, f6_2.va_cost16, f6_3.va_cost16)), 0) AS make_va_cost16,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost17, NVL2(f6_2.ccn, f6_2.va_cost17, f6_3.va_cost17)), 0) AS make_va_cost17,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost18, NVL2(f6_2.ccn, f6_2.va_cost18, f6_3.va_cost18)), 0) AS make_va_cost18,
           NVL(NVL2(f6_1.ccn, f6_1.va_cost19, NVL2(f6_2.ccn, f6_2.va_cost19, f6_3.va_cost19)), 0) AS make_va_cost19,
           NVL2(f6_1.ccn, f6_1.va_cost20, NVL2(f6_2.ccn, f6_2.va_cost20, f6_3.va_cost20))         AS make_va_cost20,     --付加価値設定存在確認の為最後はNVLしない
        --その他情報
           NVL(NVL2(f6_1.ccn, f6_1.cus_item , NVL2(f6_2.ccn, f6_2.cus_item , f6_3.cus_item )), c_glovia_null_string) AS cus_item,
        --エラー対象外フラグ（品目、版数で共通設定）
           NVL(f8_all.error_ignore, c_glovia_null_string) AS error_ignore,
        --強制設定値の有無
           NVL2(f6_y.ccn, c_glovia_yes, c_glovia_null_string)  AS target_exists,
        --強制設定値
           NVL(f6_y.va_cost1, 0) AS target_va_cost1,
           NVL(f6_y.va_cost2, 0) AS target_va_cost2,
           NVL(f6_y.va_cost3, 0) AS target_va_cost3,
           NVL(f6_y.va_cost4, 0) AS target_va_cost4,
           NVL(f6_y.va_cost5, 0) AS target_va_cost5,
           NVL(f6_y.va_cost6, 0) AS target_va_cost6,
           NVL(f6_y.va_cost7, 0) AS target_va_cost7,
           NVL(f6_y.va_cost8, 0) AS target_va_cost8,
           NVL(f6_y.va_cost9, 0) AS target_va_cost9,
           NVL(f6_y.va_cost10, 0) AS target_va_cost10,
           NVL(f6_y.va_cost11, 0) AS target_va_cost11,
           NVL(f6_y.va_cost12, 0) AS target_va_cost12,
           NVL(f6_y.va_cost13, 0) AS target_va_cost13,
           NVL(f6_y.va_cost14, 0) AS target_va_cost14,
           NVL(f6_y.va_cost15, 0) AS target_va_cost15,
           NVL(f6_y.va_cost16, 0) AS target_va_cost16,
           NVL(f6_y.va_cost17, 0) AS target_va_cost17,
           NVL(f6_y.va_cost18, 0) AS target_va_cost18,
           NVL(f6_y.va_cost19, 0) AS target_va_cost19,
           NVL(f6_y.va_cost20, 0) AS target_va_cost20,
        --設定済値
           NVL(f3.self_va_cost1, 0) AS self_va_cost1,
           NVL(f4.mkt_slf_va_cst_dtl1, 0) AS mkt_slf_va_cst_dtl1,
           NVL(f4.mkt_slf_va_cst_dtl2, 0) AS mkt_slf_va_cst_dtl2,
           NVL(f4.mkt_slf_va_cst_dtl3, 0) AS mkt_slf_va_cst_dtl3,
           NVL(f4.mkt_slf_va_cst_dtl4, 0) AS mkt_slf_va_cst_dtl4,
           NVL(f4.mkt_slf_va_cst_dtl5, 0) AS mkt_slf_va_cst_dtl5,
           NVL(f4.mkt_slf_va_cst_dtl6, 0) AS mkt_slf_va_cst_dtl6,
           NVL(f4.mkt_slf_va_cst_dtl7, 0) AS mkt_slf_va_cst_dtl7,
           NVL(f4.mkt_slf_va_cst_dtl8, 0) AS mkt_slf_va_cst_dtl8,
           NVL(f4.mkt_slf_va_cst_dtl9, 0) AS mkt_slf_va_cst_dtl9,
           NVL(f4.mkt_slf_va_cst_dtl10, 0) AS mkt_slf_va_cst_dtl10,
           NVL(f4.mkt_slf_va_cst_dtl11, 0) AS mkt_slf_va_cst_dtl11,
           NVL(f4.mkt_slf_va_cst_dtl12, 0) AS mkt_slf_va_cst_dtl12,
           NVL(f4.mkt_slf_va_cst_dtl13, 0) AS mkt_slf_va_cst_dtl13,
           NVL(f4.mkt_slf_va_cst_dtl14, 0) AS mkt_slf_va_cst_dtl14,
           NVL(f4.mkt_slf_va_cst_dtl15, 0) AS mkt_slf_va_cst_dtl15,
           NVL(f4.mkt_slf_va_cst_dtl16, 0) AS mkt_slf_va_cst_dtl16,
           NVL(f4.mkt_slf_va_cst_dtl17, 0) AS mkt_slf_va_cst_dtl17,
           NVL(f4.mkt_slf_va_cst_dtl18, 0) AS mkt_slf_va_cst_dtl18,
           NVL(f4.mkt_slf_va_cst_dtl19, 0) AS mkt_slf_va_cst_dtl19,
           NVL(f4.mkt_slf_va_cst_dtl20, 0) AS mkt_slf_va_cst_dtl20,
           NVL(f4.mkt_slf_va_cst_dtl21, 0) AS mkt_slf_va_cst_dtl21,
           NVL(f4.mkt_slf_va_cst_dtl22, 0) AS mkt_slf_va_cst_dtl22,
           NVL(f4.mkt_slf_va_cst_dtl23, 0) AS mkt_slf_va_cst_dtl23,
           NVL(f4.mkt_slf_va_cst_dtl24, 0) AS mkt_slf_va_cst_dtl24,
           NVL(f4.mkt_slf_va_cst_dtl25, 0) AS mkt_slf_va_cst_dtl25,
           NVL(f4.mkt_slf_va_cst_dtl26, 0) AS mkt_slf_va_cst_dtl26,
           NVL(f4.mkt_slf_va_cst_dtl27, 0) AS mkt_slf_va_cst_dtl27,
           NVL(f4.mkt_slf_va_cst_dtl28, 0) AS mkt_slf_va_cst_dtl28,
           NVL(f4.mkt_slf_va_cst_dtl29, 0) AS mkt_slf_va_cst_dtl29,
           NVL(f4.dsc_slf_va_cst_dtl1, 0) AS dsc_slf_va_cst_dtl1,
           NVL(f4.dsc_slf_va_cst_dtl2, 0) AS dsc_slf_va_cst_dtl2,
           NVL(f4.dsc_slf_va_cst_dtl3, 0) AS dsc_slf_va_cst_dtl3,
           NVL(f4.dsc_slf_va_cst_dtl4, 0) AS dsc_slf_va_cst_dtl4,
           NVL(f4.dsc_slf_va_cst_dtl5, 0) AS dsc_slf_va_cst_dtl5,
           NVL(f4.dsc_slf_va_cst_dtl6, 0) AS dsc_slf_va_cst_dtl6,
           NVL(f4.dsc_slf_va_cst_dtl7, 0) AS dsc_slf_va_cst_dtl7,
           NVL(f4.dsc_slf_va_cst_dtl8, 0) AS dsc_slf_va_cst_dtl8,
           NVL(f4.dsc_slf_va_cst_dtl9, 0) AS dsc_slf_va_cst_dtl9,
           NVL(f4.dsc_slf_va_cst_dtl10, 0) AS dsc_slf_va_cst_dtl10,
           NVL(f4.dsc_slf_va_cst_dtl11, 0) AS dsc_slf_va_cst_dtl11,
           NVL(f4.dsc_slf_va_cst_dtl12, 0) AS dsc_slf_va_cst_dtl12,
           NVL(f4.dsc_slf_va_cst_dtl13, 0) AS dsc_slf_va_cst_dtl13,
           NVL(f4.dsc_slf_va_cst_dtl14, 0) AS dsc_slf_va_cst_dtl14,
           NVL(f4.dsc_slf_va_cst_dtl15, 0) AS dsc_slf_va_cst_dtl15,
           NVL(f4.dsc_slf_va_cst_dtl16, 0) AS dsc_slf_va_cst_dtl16,
           NVL(f4.dsc_slf_va_cst_dtl17, 0) AS dsc_slf_va_cst_dtl17,
           NVL(f4.dsc_slf_va_cst_dtl18, 0) AS dsc_slf_va_cst_dtl18,
           NVL(f4.dsc_slf_va_cst_dtl19, 0) AS dsc_slf_va_cst_dtl19,
           NVL(f4.dsc_slf_va_cst_dtl20, 0) AS dsc_slf_va_cst_dtl20,
           NVL(f4.dsc_slf_va_cst_dtl21, 0) AS dsc_slf_va_cst_dtl21,
           NVL(f4.dsc_slf_va_cst_dtl22, 0) AS dsc_slf_va_cst_dtl22,
           NVL(f4.dsc_slf_va_cst_dtl23, 0) AS dsc_slf_va_cst_dtl23,
           NVL(f4.dsc_slf_va_cst_dtl24, 0) AS dsc_slf_va_cst_dtl24,
           NVL(f4.dsc_slf_va_cst_dtl25, 0) AS dsc_slf_va_cst_dtl25,
           NVL(f4.dsc_slf_va_cst_dtl26, 0) AS dsc_slf_va_cst_dtl26,
           NVL(f4.dsc_slf_va_cst_dtl27, 0) AS dsc_slf_va_cst_dtl27,
           NVL(f4.dsc_slf_va_cst_dtl28, 0) AS dsc_slf_va_cst_dtl28,
           NVL(f4.dsc_slf_va_cst_dtl29, 0) AS dsc_slf_va_cst_dtl29,
           NVL(f4.sum_slf_va_cst_dtl30, 0) AS sum_slf_va_cst_dtl30

      FROM (
             SELECT ic.ccn,
                    ic.item,
                    ic.revision,
                    ic.llc,
                    ic.make,
                    ic.phantom,
                    ic.buy_um,
                    ic.stock_um,
                    SUBSTR(a5.user_alpha1, 1, 4) AS zone_cd,
                    TRIM(SUBSTR(h.user_alpha3, 1, 5)) AS hpl_class,
                    NVL(TRIM(SUBSTR(a5.user_alpha2, 8, 3)), 0) AS bind,
                    ic.scrap_pct AS scrap_pct,
                    TRIM(SUBSTR(a5.user_alpha1, 6, 5)) AS buy_detail
               FROM item_ccn ic
              INNER JOIN c_a105d a5
                 ON a5.ccn      = ic.ccn
                AND a5.item     = ic.item
                AND a5.revision = ic.revision
              INNER JOIN item i
                 ON i.item = ic.item
                AND i.revision = ic.revision
              LEFT OUTER JOIN hpl h
                 ON h.HPL = i.HPL
              WHERE ic.ccn = 'PEVE'
                AND i.deleted = c_glovia_null_string
--                AND ( ic.make       = c_glovia_yes     -- 製造品
--                   OR a5.direct_div = c_glovia_yes )   -- 購入品直材
                AND (        c_bcr_type_ftr          = x_bcr_type
                     OR (    c_bcr_type_std          = x_bcr_type
                         AND NOT EXISTS (
                                         SELECT 'x'
                                         FROM c_f103d f3_init
                                         WHERE f3_init.ccn       = ic.ccn
                                           AND f3_init.bcr_type  = c_bcr_type_std
                                           AND f3_init.item      = ic.item
                                           AND f3_init.REVISION  = ic.revision
                                           AND f3_init.bcr_alt   = c_glovia_null_string
                                        )
                        )
                    )
           ) q
      LEFT JOIN cost_itm ci                     -- [原価品目]
        ON ci.ccn      = q.ccn
       AND ci.bcr_type = x_bcr_type
       AND ci.item     = q.item
       AND ci.revision = q.revision
       AND ci.bcr_alt  = c_glovia_null_string
       AND q.make      = c_glovia_null_string
      LEFT JOIN c_f106d f6_1                      -- [標準付加価値補正]（品目指定）
        ON f6_1.ccn          = q.ccn
       AND f6_1.bcr_type     = x_bcr_type
       AND f6_1.item         = q.item
       AND f6_1.revision     = q.revision
       AND f6_1.force        = c_glovia_null_string
      LEFT JOIN c_f106d f6_2                      -- [標準付加価値補正]（ゾーン、電池大分離）
        ON f6_2.ccn          = q.ccn
       AND f6_2.bcr_type     = x_bcr_type
       AND f6_2.zone_cd      = q.zone_cd
       AND f6_2.hpl_class    = q.hpl_class
       AND f6_2.item         = c_glovia_null_string
       AND f6_2.revision     = c_glovia_null_string
       AND f6_2.force        = c_glovia_null_string
       AND q.make            = c_glovia_yes
      LEFT JOIN c_f106d f6_3                      -- [標準付加価値補正]（ゾーン）
        ON f6_3.ccn          = q.ccn
       AND f6_3.bcr_type     = x_bcr_type
       AND f6_3.zone_cd      = q.zone_cd
       AND f6_3.hpl_class    = c_glovia_null_string
       AND f6_3.item         = c_glovia_null_string
       AND f6_3.revision     = c_glovia_null_string
       AND f6_3.force        = c_glovia_null_string
       AND q.make            = c_glovia_yes
      LEFT JOIN c_f106d f6_y                      -- [標準付加価値補正]（強制設定値）
        ON f6_y.ccn          = q.ccn
       AND f6_y.bcr_type     = x_bcr_type
       AND f6_y.item         = q.item
       AND f6_y.revision     = q.revision
       AND f6_y.force        = c_glovia_yes
      LEFT JOIN c_f108d f8_all                      -- [標準付加価値補正]（エラー対象外フラグ）
        ON f8_all.ccn          = q.ccn
       AND f8_all.bcr_type     = c_bcr_type_all
       AND f8_all.item         = q.item
       AND f8_all.revision     = q.revision
      LEFT OUTER JOIN c_f103d f3                    -- [標準原価積上情報]
        ON f3.ccn            = q.ccn
       AND f3.bcr_type       = x_bcr_type_01
       AND f3.item           = q.item
       AND f3.revision       = q.revision
       AND f3.bcr_alt        = c_glovia_null_string
      LEFT OUTER JOIN c_f104d f4                    -- [標準原価積上情報（内訳）]
        ON f4.ccn            = q.ccn
       AND f4.bcr_type       = x_bcr_type_01
       AND f4.item           = q.item
       AND f4.revision       = q.revision
       AND f4.bcr_alt        = c_glovia_null_string
      LEFT JOIN um_itm_s uis                         -- [品目単位変換]
        ON uis.item       = q.item
       AND uis.revision   = q.revision
       AND uis.um_itm_in  = q.buy_um
       AND uis.um_itm_out = q.stock_um
      LEFT JOIN um_gen_s ugs                         -- [一般単位変換]
        ON ugs.um_in      = q.buy_um
       AND ugs.um_out     = q.stock_um
      LEFT OUTER JOIN c_x107d x7                         -- [汎用マスタ]（付加価値必須対象ゾーン取得）
        ON x7.ccn         = q.ccn
       AND x7.mas_loc     = c_mas_loc_all
       AND x7.code_key1   = c_std_rollup_key1
       AND x7.code_key2   = q.zone_cd
      ORDER BY q.llc DESC,
               q.item ASC,
               q.revision ASC;

  -- [部品表] から下位構成品の [標準原価積上情報], [標準原価積上情報（内訳）] を検索するカーソル
  CURSOR cu_bom(
    x_ccn           bom.ccn%TYPE,
    x_bcr_type      c_f103d.bcr_type%TYPE,
    x_item          bom.item%TYPE,
    x_revision      bom.revision%TYPE,
    x_posting_date  DATE)
  IS
    SELECT q.ccn,
           q.comp_item,
           q.comp_rev,
           q.comp_qty,
           i.make AS comp_make,
           i.phantom AS comp_phantom,
           i.mat_supply AS comp_mat_supply,
           CASE i.make
             WHEN c_glovia_yes THEN
               c_glovia_null_string
             ELSE
               a.ven_payment
           END AS comp_ven_payment,
           q.comp_shrink_pct,
           q.comp_yeild_ratio,
           f3.comp_irregular,
           NVL(f3.self_va_cost1, 0) * q.comp_qty AS self_va_cost1,
           NVL(f3.self_va_cost2, 0) * q.comp_qty AS self_va_cost2,
           NVL(f3.self_va_cost3, 0) * q.comp_qty AS self_va_cost3,
           NVL(f3.self_va_cost4, 0) * q.comp_qty AS self_va_cost4,
           NVL(f3.self_va_cost5, 0) * q.comp_qty AS self_va_cost5,
           NVL(f3.self_va_cost6, 0) * q.comp_qty AS self_va_cost6,
           NVL(f3.self_va_cost7, 0) * q.comp_qty AS self_va_cost7,
           NVL(f3.self_va_cost8, 0) * q.comp_qty AS self_va_cost8,
           NVL(f3.self_va_cost9, 0) * q.comp_qty AS self_va_cost9,
           NVL(f3.self_va_cost10, 0) * q.comp_qty AS self_va_cost10,
           NVL(f3.self_va_cost11, 0) * q.comp_qty AS self_va_cost11,
           NVL(f3.self_va_cost12, 0) * q.comp_qty AS self_va_cost12,
           NVL(f3.self_va_cost13, 0) * q.comp_qty AS self_va_cost13,
           NVL(f3.self_va_cost14, 0) * q.comp_qty AS self_va_cost14,
           NVL(f3.self_va_cost15, 0) * q.comp_qty AS self_va_cost15,
           NVL(f3.self_va_cost16, 0) * q.comp_qty AS self_va_cost16,
           NVL(f3.self_va_cost17, 0) * q.comp_qty AS self_va_cost17,
           NVL(f3.self_va_cost18, 0) * q.comp_qty AS self_va_cost18,
           NVL(f3.self_va_cost19, 0) * q.comp_qty AS self_va_cost19,
           NVL(f3.comp_va_cost1, 0) * q.comp_qty AS comp_va_cost1,
           NVL(f3.comp_va_cost2, 0) * q.comp_qty AS comp_va_cost2,
           NVL(f3.comp_va_cost3, 0) * q.comp_qty AS comp_va_cost3,
           NVL(f3.comp_va_cost4, 0) * q.comp_qty AS comp_va_cost4,
           NVL(f3.comp_va_cost5, 0) * q.comp_qty AS comp_va_cost5,
           NVL(f3.comp_va_cost6, 0) * q.comp_qty AS comp_va_cost6,
           NVL(f3.comp_va_cost7, 0) * q.comp_qty AS comp_va_cost7,
           NVL(f3.comp_va_cost8, 0) * q.comp_qty AS comp_va_cost8,
           NVL(f3.comp_va_cost9, 0) * q.comp_qty AS comp_va_cost9,
           NVL(f3.comp_va_cost10, 0) * q.comp_qty AS comp_va_cost10,
           NVL(f3.comp_va_cost11, 0) * q.comp_qty AS comp_va_cost11,
           NVL(f3.comp_va_cost12, 0) * q.comp_qty AS comp_va_cost12,
           NVL(f3.comp_va_cost13, 0) * q.comp_qty AS comp_va_cost13,
           NVL(f3.comp_va_cost14, 0) * q.comp_qty AS comp_va_cost14,
           NVL(f3.comp_va_cost15, 0) * q.comp_qty AS comp_va_cost15,
           NVL(f3.comp_va_cost16, 0) * q.comp_qty AS comp_va_cost16,
           NVL(f3.comp_va_cost17, 0) * q.comp_qty AS comp_va_cost17,
           NVL(f3.comp_va_cost18, 0) * q.comp_qty AS comp_va_cost18,
           NVL(f3.comp_va_cost19, 0) * q.comp_qty AS comp_va_cost19,
           NVL(f3.sum_va_cost1, 0) * q.comp_qty AS sum_va_cost1,
           NVL(f3.sum_va_cost2, 0) * q.comp_qty AS sum_va_cost2,
           NVL(f3.sum_va_cost3, 0) * q.comp_qty AS sum_va_cost3,
           NVL(f3.sum_va_cost4, 0) * q.comp_qty AS sum_va_cost4,
           NVL(f3.sum_va_cost5, 0) * q.comp_qty AS sum_va_cost5,
           NVL(f3.sum_va_cost6, 0) * q.comp_qty AS sum_va_cost6,
           NVL(f3.sum_va_cost7, 0) * q.comp_qty AS sum_va_cost7,
           NVL(f3.sum_va_cost8, 0) * q.comp_qty AS sum_va_cost8,
           NVL(f3.sum_va_cost9, 0) * q.comp_qty AS sum_va_cost9,
           NVL(f3.sum_va_cost10, 0) * q.comp_qty AS sum_va_cost10,
           NVL(f3.sum_va_cost11, 0) * q.comp_qty AS sum_va_cost11,
           NVL(f3.sum_va_cost12, 0) * q.comp_qty AS sum_va_cost12,
           NVL(f3.sum_va_cost13, 0) * q.comp_qty AS sum_va_cost13,
           NVL(f3.sum_va_cost14, 0) * q.comp_qty AS sum_va_cost14,
           NVL(f3.sum_va_cost15, 0) * q.comp_qty AS sum_va_cost15,
           NVL(f3.sum_va_cost16, 0) * q.comp_qty AS sum_va_cost16,
           NVL(f3.sum_va_cost17, 0) * q.comp_qty AS sum_va_cost17,
           NVL(f3.sum_va_cost18, 0) * q.comp_qty AS sum_va_cost18,
           NVL(f3.sum_va_cost19, 0) * q.comp_qty AS sum_va_cost19,
           NVL(f4.mkt_slf_va_cst_dtl1, 0) * q.comp_qty AS mkt_slf_va_cst_dtl1,
           NVL(f4.mkt_slf_va_cst_dtl2, 0) * q.comp_qty AS mkt_slf_va_cst_dtl2,
           NVL(f4.mkt_slf_va_cst_dtl3, 0) * q.comp_qty AS mkt_slf_va_cst_dtl3,
           NVL(f4.mkt_slf_va_cst_dtl4, 0) * q.comp_qty AS mkt_slf_va_cst_dtl4,
           NVL(f4.mkt_slf_va_cst_dtl5, 0) * q.comp_qty AS mkt_slf_va_cst_dtl5,
           NVL(f4.mkt_slf_va_cst_dtl6, 0) * q.comp_qty AS mkt_slf_va_cst_dtl6,
           NVL(f4.mkt_slf_va_cst_dtl7, 0) * q.comp_qty AS mkt_slf_va_cst_dtl7,
           NVL(f4.mkt_slf_va_cst_dtl8, 0) * q.comp_qty AS mkt_slf_va_cst_dtl8,
           NVL(f4.mkt_slf_va_cst_dtl9, 0) * q.comp_qty AS mkt_slf_va_cst_dtl9,
           NVL(f4.mkt_slf_va_cst_dtl10, 0) * q.comp_qty AS mkt_slf_va_cst_dtl10,
           NVL(f4.mkt_slf_va_cst_dtl11, 0) * q.comp_qty AS mkt_slf_va_cst_dtl11,
           NVL(f4.mkt_slf_va_cst_dtl12, 0) * q.comp_qty AS mkt_slf_va_cst_dtl12,
           NVL(f4.mkt_slf_va_cst_dtl13, 0) * q.comp_qty AS mkt_slf_va_cst_dtl13,
           NVL(f4.mkt_slf_va_cst_dtl14, 0) * q.comp_qty AS mkt_slf_va_cst_dtl14,
           NVL(f4.mkt_slf_va_cst_dtl15, 0) * q.comp_qty AS mkt_slf_va_cst_dtl15,
           NVL(f4.mkt_slf_va_cst_dtl16, 0) * q.comp_qty AS mkt_slf_va_cst_dtl16,
           NVL(f4.mkt_slf_va_cst_dtl17, 0) * q.comp_qty AS mkt_slf_va_cst_dtl17,
           NVL(f4.mkt_slf_va_cst_dtl18, 0) * q.comp_qty AS mkt_slf_va_cst_dtl18,
           NVL(f4.mkt_slf_va_cst_dtl19, 0) * q.comp_qty AS mkt_slf_va_cst_dtl19,
           NVL(f4.mkt_slf_va_cst_dtl20, 0) * q.comp_qty AS mkt_slf_va_cst_dtl20,
           NVL(f4.mkt_slf_va_cst_dtl21, 0) * q.comp_qty AS mkt_slf_va_cst_dtl21,
           NVL(f4.mkt_slf_va_cst_dtl22, 0) * q.comp_qty AS mkt_slf_va_cst_dtl22,
           NVL(f4.mkt_slf_va_cst_dtl23, 0) * q.comp_qty AS mkt_slf_va_cst_dtl23,
           NVL(f4.mkt_slf_va_cst_dtl24, 0) * q.comp_qty AS mkt_slf_va_cst_dtl24,
           NVL(f4.mkt_slf_va_cst_dtl25, 0) * q.comp_qty AS mkt_slf_va_cst_dtl25,
           NVL(f4.mkt_slf_va_cst_dtl26, 0) * q.comp_qty AS mkt_slf_va_cst_dtl26,
           NVL(f4.mkt_slf_va_cst_dtl27, 0) * q.comp_qty AS mkt_slf_va_cst_dtl27,
           NVL(f4.mkt_slf_va_cst_dtl28, 0) * q.comp_qty AS mkt_slf_va_cst_dtl28,
           NVL(f4.mkt_slf_va_cst_dtl29, 0) * q.comp_qty AS mkt_slf_va_cst_dtl29,
           NVL(f4.mkt_cmp_va_cst_dtl1, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl1,
           NVL(f4.mkt_cmp_va_cst_dtl2, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl2,
           NVL(f4.mkt_cmp_va_cst_dtl3, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl3,
           NVL(f4.mkt_cmp_va_cst_dtl4, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl4,
           NVL(f4.mkt_cmp_va_cst_dtl5, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl5,
           NVL(f4.mkt_cmp_va_cst_dtl6, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl6,
           NVL(f4.mkt_cmp_va_cst_dtl7, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl7,
           NVL(f4.mkt_cmp_va_cst_dtl8, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl8,
           NVL(f4.mkt_cmp_va_cst_dtl9, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl9,
           NVL(f4.mkt_cmp_va_cst_dtl10, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl10,
           NVL(f4.mkt_cmp_va_cst_dtl11, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl11,
           NVL(f4.mkt_cmp_va_cst_dtl12, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl12,
           NVL(f4.mkt_cmp_va_cst_dtl13, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl13,
           NVL(f4.mkt_cmp_va_cst_dtl14, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl14,
           NVL(f4.mkt_cmp_va_cst_dtl15, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl15,
           NVL(f4.mkt_cmp_va_cst_dtl16, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl16,
           NVL(f4.mkt_cmp_va_cst_dtl17, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl17,
           NVL(f4.mkt_cmp_va_cst_dtl18, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl18,
           NVL(f4.mkt_cmp_va_cst_dtl19, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl19,
           NVL(f4.mkt_cmp_va_cst_dtl20, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl20,
           NVL(f4.mkt_cmp_va_cst_dtl21, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl21,
           NVL(f4.mkt_cmp_va_cst_dtl22, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl22,
           NVL(f4.mkt_cmp_va_cst_dtl23, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl23,
           NVL(f4.mkt_cmp_va_cst_dtl24, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl24,
           NVL(f4.mkt_cmp_va_cst_dtl25, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl25,
           NVL(f4.mkt_cmp_va_cst_dtl26, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl26,
           NVL(f4.mkt_cmp_va_cst_dtl27, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl27,
           NVL(f4.mkt_cmp_va_cst_dtl28, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl28,
           NVL(f4.mkt_cmp_va_cst_dtl29, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl29,
           NVL(f4.mkt_sum_va_cst_dtl1, 0) * q.comp_qty AS mkt_sum_va_cst_dtl1,
           NVL(f4.mkt_sum_va_cst_dtl2, 0) * q.comp_qty AS mkt_sum_va_cst_dtl2,
           NVL(f4.mkt_sum_va_cst_dtl3, 0) * q.comp_qty AS mkt_sum_va_cst_dtl3,
           NVL(f4.mkt_sum_va_cst_dtl4, 0) * q.comp_qty AS mkt_sum_va_cst_dtl4,
           NVL(f4.mkt_sum_va_cst_dtl5, 0) * q.comp_qty AS mkt_sum_va_cst_dtl5,
           NVL(f4.mkt_sum_va_cst_dtl6, 0) * q.comp_qty AS mkt_sum_va_cst_dtl6,
           NVL(f4.mkt_sum_va_cst_dtl7, 0) * q.comp_qty AS mkt_sum_va_cst_dtl7,
           NVL(f4.mkt_sum_va_cst_dtl8, 0) * q.comp_qty AS mkt_sum_va_cst_dtl8,
           NVL(f4.mkt_sum_va_cst_dtl9, 0) * q.comp_qty AS mkt_sum_va_cst_dtl9,
           NVL(f4.mkt_sum_va_cst_dtl10, 0) * q.comp_qty AS mkt_sum_va_cst_dtl10,
           NVL(f4.mkt_sum_va_cst_dtl11, 0) * q.comp_qty AS mkt_sum_va_cst_dtl11,
           NVL(f4.mkt_sum_va_cst_dtl12, 0) * q.comp_qty AS mkt_sum_va_cst_dtl12,
           NVL(f4.mkt_sum_va_cst_dtl13, 0) * q.comp_qty AS mkt_sum_va_cst_dtl13,
           NVL(f4.mkt_sum_va_cst_dtl14, 0) * q.comp_qty AS mkt_sum_va_cst_dtl14,
           NVL(f4.mkt_sum_va_cst_dtl15, 0) * q.comp_qty AS mkt_sum_va_cst_dtl15,
           NVL(f4.mkt_sum_va_cst_dtl16, 0) * q.comp_qty AS mkt_sum_va_cst_dtl16,
           NVL(f4.mkt_sum_va_cst_dtl17, 0) * q.comp_qty AS mkt_sum_va_cst_dtl17,
           NVL(f4.mkt_sum_va_cst_dtl18, 0) * q.comp_qty AS mkt_sum_va_cst_dtl18,
           NVL(f4.mkt_sum_va_cst_dtl19, 0) * q.comp_qty AS mkt_sum_va_cst_dtl19,
           NVL(f4.mkt_sum_va_cst_dtl20, 0) * q.comp_qty AS mkt_sum_va_cst_dtl20,
           NVL(f4.mkt_sum_va_cst_dtl21, 0) * q.comp_qty AS mkt_sum_va_cst_dtl21,
           NVL(f4.mkt_sum_va_cst_dtl22, 0) * q.comp_qty AS mkt_sum_va_cst_dtl22,
           NVL(f4.mkt_sum_va_cst_dtl23, 0) * q.comp_qty AS mkt_sum_va_cst_dtl23,
           NVL(f4.mkt_sum_va_cst_dtl24, 0) * q.comp_qty AS mkt_sum_va_cst_dtl24,
           NVL(f4.mkt_sum_va_cst_dtl25, 0) * q.comp_qty AS mkt_sum_va_cst_dtl25,
           NVL(f4.mkt_sum_va_cst_dtl26, 0) * q.comp_qty AS mkt_sum_va_cst_dtl26,
           NVL(f4.mkt_sum_va_cst_dtl27, 0) * q.comp_qty AS mkt_sum_va_cst_dtl27,
           NVL(f4.mkt_sum_va_cst_dtl28, 0) * q.comp_qty AS mkt_sum_va_cst_dtl28,
           NVL(f4.mkt_sum_va_cst_dtl29, 0) * q.comp_qty AS mkt_sum_va_cst_dtl29,
           NVL(f4.dsc_slf_va_cst_dtl1, 0) * q.comp_qty AS dsc_slf_va_cst_dtl1,
           NVL(f4.dsc_slf_va_cst_dtl2, 0) * q.comp_qty AS dsc_slf_va_cst_dtl2,
           NVL(f4.dsc_slf_va_cst_dtl3, 0) * q.comp_qty AS dsc_slf_va_cst_dtl3,
           NVL(f4.dsc_slf_va_cst_dtl4, 0) * q.comp_qty AS dsc_slf_va_cst_dtl4,
           NVL(f4.dsc_slf_va_cst_dtl5, 0) * q.comp_qty AS dsc_slf_va_cst_dtl5,
           NVL(f4.dsc_slf_va_cst_dtl6, 0) * q.comp_qty AS dsc_slf_va_cst_dtl6,
           NVL(f4.dsc_slf_va_cst_dtl7, 0) * q.comp_qty AS dsc_slf_va_cst_dtl7,
           NVL(f4.dsc_slf_va_cst_dtl8, 0) * q.comp_qty AS dsc_slf_va_cst_dtl8,
           NVL(f4.dsc_slf_va_cst_dtl9, 0) * q.comp_qty AS dsc_slf_va_cst_dtl9,
           NVL(f4.dsc_slf_va_cst_dtl10, 0) * q.comp_qty AS dsc_slf_va_cst_dtl10,
           NVL(f4.dsc_slf_va_cst_dtl11, 0) * q.comp_qty AS dsc_slf_va_cst_dtl11,
           NVL(f4.dsc_slf_va_cst_dtl12, 0) * q.comp_qty AS dsc_slf_va_cst_dtl12,
           NVL(f4.dsc_slf_va_cst_dtl13, 0) * q.comp_qty AS dsc_slf_va_cst_dtl13,
           NVL(f4.dsc_slf_va_cst_dtl14, 0) * q.comp_qty AS dsc_slf_va_cst_dtl14,
           NVL(f4.dsc_slf_va_cst_dtl15, 0) * q.comp_qty AS dsc_slf_va_cst_dtl15,
           NVL(f4.dsc_slf_va_cst_dtl16, 0) * q.comp_qty AS dsc_slf_va_cst_dtl16,
           NVL(f4.dsc_slf_va_cst_dtl17, 0) * q.comp_qty AS dsc_slf_va_cst_dtl17,
           NVL(f4.dsc_slf_va_cst_dtl18, 0) * q.comp_qty AS dsc_slf_va_cst_dtl18,
           NVL(f4.dsc_slf_va_cst_dtl19, 0) * q.comp_qty AS dsc_slf_va_cst_dtl19,
           NVL(f4.dsc_slf_va_cst_dtl20, 0) * q.comp_qty AS dsc_slf_va_cst_dtl20,
           NVL(f4.dsc_slf_va_cst_dtl21, 0) * q.comp_qty AS dsc_slf_va_cst_dtl21,
           NVL(f4.dsc_slf_va_cst_dtl22, 0) * q.comp_qty AS dsc_slf_va_cst_dtl22,
           NVL(f4.dsc_slf_va_cst_dtl23, 0) * q.comp_qty AS dsc_slf_va_cst_dtl23,
           NVL(f4.dsc_slf_va_cst_dtl24, 0) * q.comp_qty AS dsc_slf_va_cst_dtl24,
           NVL(f4.dsc_slf_va_cst_dtl25, 0) * q.comp_qty AS dsc_slf_va_cst_dtl25,
           NVL(f4.dsc_slf_va_cst_dtl26, 0) * q.comp_qty AS dsc_slf_va_cst_dtl26,
           NVL(f4.dsc_slf_va_cst_dtl27, 0) * q.comp_qty AS dsc_slf_va_cst_dtl27,
           NVL(f4.dsc_slf_va_cst_dtl28, 0) * q.comp_qty AS dsc_slf_va_cst_dtl28,
           NVL(f4.dsc_slf_va_cst_dtl29, 0) * q.comp_qty AS dsc_slf_va_cst_dtl29,
           NVL(f4.dsc_cmp_va_cst_dtl1, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl1,
           NVL(f4.dsc_cmp_va_cst_dtl2, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl2,
           NVL(f4.dsc_cmp_va_cst_dtl3, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl3,
           NVL(f4.dsc_cmp_va_cst_dtl4, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl4,
           NVL(f4.dsc_cmp_va_cst_dtl5, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl5,
           NVL(f4.dsc_cmp_va_cst_dtl6, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl6,
           NVL(f4.dsc_cmp_va_cst_dtl7, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl7,
           NVL(f4.dsc_cmp_va_cst_dtl8, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl8,
           NVL(f4.dsc_cmp_va_cst_dtl9, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl9,
           NVL(f4.dsc_cmp_va_cst_dtl10, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl10,
           NVL(f4.dsc_cmp_va_cst_dtl11, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl11,
           NVL(f4.dsc_cmp_va_cst_dtl12, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl12,
           NVL(f4.dsc_cmp_va_cst_dtl13, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl13,
           NVL(f4.dsc_cmp_va_cst_dtl14, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl14,
           NVL(f4.dsc_cmp_va_cst_dtl15, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl15,
           NVL(f4.dsc_cmp_va_cst_dtl16, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl16,
           NVL(f4.dsc_cmp_va_cst_dtl17, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl17,
           NVL(f4.dsc_cmp_va_cst_dtl18, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl18,
           NVL(f4.dsc_cmp_va_cst_dtl19, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl19,
           NVL(f4.dsc_cmp_va_cst_dtl20, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl20,
           NVL(f4.dsc_cmp_va_cst_dtl21, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl21,
           NVL(f4.dsc_cmp_va_cst_dtl22, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl22,
           NVL(f4.dsc_cmp_va_cst_dtl23, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl23,
           NVL(f4.dsc_cmp_va_cst_dtl24, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl24,
           NVL(f4.dsc_cmp_va_cst_dtl25, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl25,
           NVL(f4.dsc_cmp_va_cst_dtl26, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl26,
           NVL(f4.dsc_cmp_va_cst_dtl27, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl27,
           NVL(f4.dsc_cmp_va_cst_dtl28, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl28,
           NVL(f4.dsc_cmp_va_cst_dtl29, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl29,
           NVL(f4.dsc_sum_va_cst_dtl1, 0) * q.comp_qty AS dsc_sum_va_cst_dtl1,
           NVL(f4.dsc_sum_va_cst_dtl2, 0) * q.comp_qty AS dsc_sum_va_cst_dtl2,
           NVL(f4.dsc_sum_va_cst_dtl3, 0) * q.comp_qty AS dsc_sum_va_cst_dtl3,
           NVL(f4.dsc_sum_va_cst_dtl4, 0) * q.comp_qty AS dsc_sum_va_cst_dtl4,
           NVL(f4.dsc_sum_va_cst_dtl5, 0) * q.comp_qty AS dsc_sum_va_cst_dtl5,
           NVL(f4.dsc_sum_va_cst_dtl6, 0) * q.comp_qty AS dsc_sum_va_cst_dtl6,
           NVL(f4.dsc_sum_va_cst_dtl7, 0) * q.comp_qty AS dsc_sum_va_cst_dtl7,
           NVL(f4.dsc_sum_va_cst_dtl8, 0) * q.comp_qty AS dsc_sum_va_cst_dtl8,
           NVL(f4.dsc_sum_va_cst_dtl9, 0) * q.comp_qty AS dsc_sum_va_cst_dtl9,
           NVL(f4.dsc_sum_va_cst_dtl10, 0) * q.comp_qty AS dsc_sum_va_cst_dtl10,
           NVL(f4.dsc_sum_va_cst_dtl11, 0) * q.comp_qty AS dsc_sum_va_cst_dtl11,
           NVL(f4.dsc_sum_va_cst_dtl12, 0) * q.comp_qty AS dsc_sum_va_cst_dtl12,
           NVL(f4.dsc_sum_va_cst_dtl13, 0) * q.comp_qty AS dsc_sum_va_cst_dtl13,
           NVL(f4.dsc_sum_va_cst_dtl14, 0) * q.comp_qty AS dsc_sum_va_cst_dtl14,
           NVL(f4.dsc_sum_va_cst_dtl15, 0) * q.comp_qty AS dsc_sum_va_cst_dtl15,
           NVL(f4.dsc_sum_va_cst_dtl16, 0) * q.comp_qty AS dsc_sum_va_cst_dtl16,
           NVL(f4.dsc_sum_va_cst_dtl17, 0) * q.comp_qty AS dsc_sum_va_cst_dtl17,
           NVL(f4.dsc_sum_va_cst_dtl18, 0) * q.comp_qty AS dsc_sum_va_cst_dtl18,
           NVL(f4.dsc_sum_va_cst_dtl19, 0) * q.comp_qty AS dsc_sum_va_cst_dtl19,
           NVL(f4.dsc_sum_va_cst_dtl20, 0) * q.comp_qty AS dsc_sum_va_cst_dtl20,
           NVL(f4.dsc_sum_va_cst_dtl21, 0) * q.comp_qty AS dsc_sum_va_cst_dtl21,
           NVL(f4.dsc_sum_va_cst_dtl22, 0) * q.comp_qty AS dsc_sum_va_cst_dtl22,
           NVL(f4.dsc_sum_va_cst_dtl23, 0) * q.comp_qty AS dsc_sum_va_cst_dtl23,
           NVL(f4.dsc_sum_va_cst_dtl24, 0) * q.comp_qty AS dsc_sum_va_cst_dtl24,
           NVL(f4.dsc_sum_va_cst_dtl25, 0) * q.comp_qty AS dsc_sum_va_cst_dtl25,
           NVL(f4.dsc_sum_va_cst_dtl26, 0) * q.comp_qty AS dsc_sum_va_cst_dtl26,
           NVL(f4.dsc_sum_va_cst_dtl27, 0) * q.comp_qty AS dsc_sum_va_cst_dtl27,
           NVL(f4.dsc_sum_va_cst_dtl28, 0) * q.comp_qty AS dsc_sum_va_cst_dtl28,
           NVL(f4.dsc_sum_va_cst_dtl29, 0) * q.comp_qty AS dsc_sum_va_cst_dtl29,
           q.phantom,
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
           NVL(f8.error_ignore, c_glovia_null_string) AS error_ignore,
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
           q.sel_dummy_flg
      FROM (
           SELECT b.ccn,
                  b.comp_item,
                  b.comp_rev,
                  b.comp_qty,
                  b.bom_useq,
                  j.phantom,
                  SUBSTR(j.user2, 1, 1) AS sel_dummy_flg,
                  b.comp_shrink_pct,
                  b.user_num2 AS comp_yeild_ratio
             FROM bom b
            INNER JOIN item_ccn j               -- [品目マスタ]（親品目）
               ON j.ccn      = b.ccn
              AND j.item     = b.item
              AND j.revision = b.revision
            WHERE b.ccn      = x_ccn
              AND b.bcr_type = c_bcr_type_cur
              AND b.item     = x_item
              AND b.revision = x_revision
              AND b.bcr_alt  = c_glovia_null_string
              AND b.alt_comp = c_glovia_null_string
              AND b.comp_qty > 0
              AND x_posting_date
                    BETWEEN NVL(b.effbeg, c_max_past) AND NVL(b.effend, c_max_future)
              AND (                             -- 親品目が、
                    j.make = c_glovia_yes       -- 製造品であるか、または、
                 OR EXISTS (                    -- 購入品であって、顧客支給品でない
                      SELECT 'x'
                        FROM itccnadd ja        -- [外付品目マスタ]（親品目）
                       WHERE ja.ccn           = b.ccn
                         AND ja.item          = b.item
                         AND ja.revision      = b.revision
                         AND ja.cust_supplied = c_glovia_null_string)
                  )
           ) q
     INNER JOIN item_ccn i                      -- [品目マスタ]（構成品）
        ON i.ccn      = q.ccn
       AND i.item     = q.comp_item
       AND i.revision = q.comp_rev
      LEFT JOIN c_a105d a                       -- [外付品目マスタ]（構成品）
        ON a.ccn      = q.ccn
       AND a.item     = q.comp_item
       AND a.revision = q.comp_rev
       AND i.make     = c_glovia_null_string
      LEFT JOIN c_f103d f3                      -- [標準原価積上情報]
        ON f3.ccn      = q.ccn
       AND f3.bcr_type = x_bcr_type
       AND f3.item     = q.comp_item
       AND f3.revision = q.comp_rev
       AND f3.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f104d f4                      -- [標準原価積上情報（内訳）]
        ON f4.ccn      = q.ccn
       AND f4.bcr_type = x_bcr_type
       AND f4.item     = q.comp_item
       AND f4.revision = q.comp_rev
       AND f4.bcr_alt  = c_glovia_null_string
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
      LEFT JOIN c_f108d f8                      -- [標準付加価値補正]（エラー対象外フラグ）
        ON f8.ccn      = q.ccn
       AND f8.bcr_type = c_bcr_type_all
       AND f8.item     = q.comp_item
       AND f8.revision = q.comp_rev
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
     ORDER BY q.bom_useq ASC;

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);            -- ログファイル名
  g_buffer            VARCHAR2(1024);           -- 作業領域
  g_active_proc       CHAR(30);                 -- 実行中プロシジャ名

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（原価積上計算）
  PROCEDURE pr_main(
    p_jobcode      IN  VARCHAR2,
    p_ccn          IN  VARCHAR2,
    p_bcr_type     IN  VARCHAR2,
    p_rollup_date  IN  DATE,
    p_ret_code     OUT NUMBER);

  -- [シェル管理] 設定
  PROCEDURE pr_check_exec_x116(p_check_doing  OUT VARCHAR);

  -- [シェル管理] 設定
  PROCEDURE pr_update_x116d(p_exec_sts    IN VARCHAR);

  -- [標準付加価値補正] 削除
  PROCEDURE pr_delete_f106d(p_ccn      IN c_f106d.ccn%TYPE,
                            p_bcr_type IN c_f106d.bcr_type%TYPE);

  -- [標準付加価値補正] 追加
  PROCEDURE pr_setup_f106d(p_ccn      IN c_f106d.ccn%TYPE,
                           p_bcr_type IN c_f106d.bcr_type%TYPE);

  -- [標準原価積上情報（材料）] 追加
  PROCEDURE pr_add_material_f103d(p_ccn      IN c_f106d.ccn%TYPE,
                                  p_bcr_type IN c_f106d.bcr_type%TYPE);

  -- [標準原価積上情報（仕掛および構成有材料）] 削除
  PROCEDURE pr_delete_make_f103d(p_ccn      IN c_f106d.ccn%TYPE,
                                 p_bcr_type IN c_f106d.bcr_type%TYPE);

  -- [標準原価積上エラー情報] 削除
  PROCEDURE pr_delete_f209d(p_ccn      IN c_f209d.ccn%TYPE,
                            p_bcr_type IN c_f209d.bcr_type%TYPE);

  -- [標準原価積上情報] 設定
  PROCEDURE pr_setup_f103d(p_item_info     IN  cu_item_ccn%ROWTYPE,
                           p_posting_date  IN  c_f103d.cost_asof%TYPE,
                           p_f103d         OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 設定
  PROCEDURE pr_setup_f104d(p_item_info     IN  cu_item_ccn%ROWTYPE,
                           p_posting_date  IN  c_f104d.cost_asof%TYPE,
                           p_f104d         OUT c_f104d%ROWTYPE);

  -- [標準原価積上エラー情報] 追加
  PROCEDURE pr_add_f209d(p_f209d         IN  c_f209d%ROWTYPE);

  -- [標準原価積上情報] 積上げ
  PROCEDURE pr_rollup_f103d(p_make               IN     item_ccn.make%TYPE,
                            p_comp_info          IN     cu_bom%ROWTYPE,
                            p_parent_yeild_ratio IN     NUMBER,
                            p_comp_yeild_ratio   IN     NUMBER,
                            p_f103d              IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 積上げ
  PROCEDURE pr_rollup_f104d(p_make               IN     item_ccn.make%TYPE,
                            p_comp_info          IN     cu_bom%ROWTYPE,
                            p_parent_yeild_ratio IN     NUMBER,
                            p_comp_yeild_ratio   IN     NUMBER,
                            p_f104d              IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 歩留り反映
  PROCEDURE pr_budomari_f103d(p_parent_yeild_ratio IN     NUMBER,
                              p_f103d              IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 歩留り反映
  PROCEDURE pr_budomari_f104d(p_parent_yeild_ratio IN     NUMBER,
                              p_f104d              IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 合計値算出
  PROCEDURE pr_sumup_f103d(p_f103d IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報] 各値補正
  PROCEDURE pr_edit_f103d(p_item_info     IN     cu_item_ccn%ROWTYPE,
                          p_f103d         IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 合計値算出
  PROCEDURE pr_sumup_f104d(p_f104d IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 各値補正
  PROCEDURE pr_edit_f104d(p_arrange       IN     NUMBER,
                          p_f104d         IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 追加
 -- 2015/07/21 Y.KAWA UPDATE  ファントム品材料の0円エラー回避
 -- PROCEDURE pr_add_f103d(p_f103d          IN OUT c_f103d%ROWTYPE,
 --                        p_error_ignore   IN     c_f108d.error_ignore%TYPE)

  PROCEDURE pr_add_f103d(p_f103d          IN OUT c_f103d%ROWTYPE,
                         p_error_ignore   IN     c_f108d.error_ignore%TYPE,
                         p_make           IN     item_ccn.make%TYPE,
                         p_phantom        IN     item_ccn.phantom%TYPE);

 -- 2015/07/21 Y.KAWA UPDATE END ファントム品材料の0円エラー回避

  -- [標準原価積上情報（内訳）] 追加
  PROCEDURE pr_add_f104d(p_f104d IN c_f104d%ROWTYPE);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1204q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_exec_date        : IN  実行日 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  BCR種別
    p_exec_date        : IN  積上基準日 (YYYYMMDD)
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_f1204q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_bcr_type          IN  VARCHAR2,
  p_rollup_date       IN  VARCHAR2)
  RETURN NUMBER
IS

  v_bcr_type          VARCHAR2(3);              -- BCR種別
  v_exec_date         DATE;                     -- 作業用実行日
  v_rollup_date       DATE;                     -- 積上基準日
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_check_doing       CHAR(1);                  -- バッチ起動中

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_F1204q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  --BCR種別ログを出力
  IF p_bcr_type IS NULL OR p_bcr_type <> c_bcr_type_ftr THEN
    v_bcr_type := c_bcr_type_std;
  ELSE
    v_bcr_type := p_bcr_type;
  END IF;
  g_buffer := '【パラメタ】BCR_TYPE[' || v_bcr_type || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := TO_DATE(p_execute_datetime, 'YYYYMMDDHH24MISS');
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 積上基準日ログを出力
  IF p_rollup_date IS NOT NULL THEN
    v_rollup_date := TO_DATE(p_rollup_date, 'YYYYMMDD');
  ELSE
    v_rollup_date := TRUNC(SYSDATE);
  END IF;
  g_buffer := '【積上基準日】' || TO_CHAR(v_rollup_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 起動可否確認
  pr_check_exec_x116(v_check_doing);

  IF v_check_doing = c_glovia_yes THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '。。。バッチ起動中');
END IF;

    -- ☆正常終了を設定
    v_ret_code := c_ret_code_ok;

    RETURN v_ret_code;

  ELSE

    -- シェルを「起動中」にする
    pr_update_x116d(c_rollup_doing);

  END IF;

  -- 主処理（原価積上計算）
  pr_main(p_jobcode, p_ccn, p_bcr_type, v_rollup_date, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    pr_update_x116d(c_rollup_finish);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    pr_update_x116d(c_rollup_error);
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  COMMIT;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    pr_update_x116d(c_rollup_error);

    RETURN c_ret_code_error;

END fn_f1204q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_f1204q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日 (YYYYMMDD)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  BCR種別
    p_rollup_date      : IN  積上基準日 (YYYYMMDD)
*******************************************************************************/
PROCEDURE pr_f1204q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_bcr_type          IN  VARCHAR2,
  p_rollup_date       IN  VARCHAR2)
IS

  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_F1204q_main';

  -- ファンクション呼び出し（原価積上計算）
  v_ret_code := fn_f1204q_main(p_jobcode, p_execute_datetime, p_log_directory, p_ccn, p_bcr_type, p_rollup_date);

  --結果は返せないのでそのまま終了

END pr_f1204q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理（原価積上計算）
  概要   : [品目マスタ]から全ての直材の品目をLLCの降順で取得し、標準原価および
           標準直接材料費内訳を積み上げる。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode     : IN  ジョブコード
    p_ccn         : IN  会社コード
    p_bcr_type    : IN  BCR種別
    p_rollup_date : IN  積上基準日
    p_ret_code    : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_bcr_type    IN  VARCHAR2,
  p_rollup_date IN  DATE,
  p_ret_code  OUT NUMBER)
IS

  v_posting_date        DATE;                     -- 作業用処理日
  v_f103d               c_f103d%ROWTYPE;          -- [標準原価積上情報]作業用レコード
  v_f104d               c_f104d%ROWTYPE;          -- [標準原価積上情報（内訳）]作業用レコード
  v_add_count           NUMBER(6);                -- 追加件数
  v_save_active_proc    CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_arrange             NUMBER(15,4);             -- 材料費補正値
  v_parent_yeild_ratio  NUMBER;                   -- 親品目歩留り
  v_comp_yeild_ratio    NUMBER;                   -- 構成品歩留り
  v_bcr_type_zairyo     c_f103d.bcr_type%TYPE;    -- 材料保管用BCR種別
  v_debug               CHAR(1);                  -- ログ出力フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 処理日（積上基準日）を設定
  v_posting_date := p_rollup_date;

  -- [標準付加価値補正] を削除
  pr_delete_f106d(p_ccn, p_bcr_type);

  -- [標準付加価値補正] を追加
  pr_setup_f106d(p_ccn, p_bcr_type);

  -- BCR種別='FTR' の場合のみ材料情報の整備、仕掛品情報の削除を行う
  IF p_bcr_type = c_bcr_type_ftr THEN

    -- [標準原価積上情報（材料）] を追加
    pr_add_material_f103d(p_ccn, p_bcr_type);

    -- [標準原価積上情報（仕掛）] を削除
    pr_delete_make_f103d(p_ccn, p_bcr_type);

    v_bcr_type_zairyo := c_bcr_type_ftr_01;

  ELSE

    v_bcr_type_zairyo := c_bcr_type_std_01;

  END IF;

  -- [標準原価積上エラー情報] のクリア
    pr_delete_f209d(p_ccn, p_bcr_type);

  -- [品目マスタ] から [原価品目] を抽出
  v_add_count := 0;
  FOR rec_item IN cu_item_ccn(p_ccn, p_bcr_type, v_bcr_type_zairyo)
  LOOP

    -- 親品目歩留り
    IF rec_item.scrap_pct > 0 THEN
      v_parent_yeild_ratio := 100 - rec_item.scrap_pct;
      v_debug := '1';
    ELSIF rec_item.zone_yeild_ratio > 0 THEN
      v_parent_yeild_ratio := rec_item.zone_yeild_ratio;
      v_debug := '2';
    ELSE
      v_parent_yeild_ratio := 100;
      v_debug := '3';
    END IF;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
--  '品目　<' || v_f103d.bcr_type || '><' || rec_item.item || '><' || rec_item.revision || '>歩留り<' || v_parent_yeild_ratio || '>');
  '品目　<' || v_f103d.bcr_type || '><' || rec_item.item || '><' || rec_item.revision || '>歩留り<' || v_parent_yeild_ratio || '>' || 'v_debug:' || v_debug
--            || '<合計：' || v_f103d.self_va_cost1 + v_f103d.self_va_cost2 + v_f103d.self_va_cost3 + v_f103d.self_va_cost4 + v_f103d.self_va_cost5 + v_f103d.self_va_cost6 + v_f103d.self_va_cost7 + v_f103d.self_va_cost8 + v_f103d.self_va_cost9 + v_f103d.self_va_cost10 + v_f103d.self_va_cost11 + v_f103d.self_va_cost12 + v_f103d.self_va_cost13 + v_f103d.self_va_cost14 + v_f103d.self_va_cost15 + v_f103d.self_va_cost16 + v_f103d.self_va_cost17 + v_f103d.self_va_cost18 + v_f103d.self_va_cost19
            || '>');
END IF;

    -- [原価品目] から [標準原価積上情報] を設定（自品番に対する構成チェックはここで実施）
    pr_setup_f103d(rec_item, v_posting_date, v_f103d);

    -- [原価品目] から [標準原価積上情報（内訳）] を設定
    pr_setup_f104d(rec_item, v_posting_date, v_f104d);

    -- [部品表] から下位構成品の [標準原価積上情報] を抽出
    FOR rec_comp IN cu_bom(
      p_ccn,
      p_bcr_type,
      rec_item.item,
      rec_item.revision,
      v_posting_date)
    LOOP

      --構成品歩留り
      IF rec_comp.comp_shrink_pct > 0 THEN
        v_comp_yeild_ratio := 100 - rec_comp.comp_shrink_pct;
        v_debug := '1';
      ELSIF rec_comp.comp_yeild_ratio > 0 THEN
        v_comp_yeild_ratio := rec_comp.comp_yeild_ratio;
        v_debug := '2';
      ELSE
        v_comp_yeild_ratio := 100;
        v_debug := '3';
      END IF;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
--  '品目　<' || v_f103d.bcr_type || '><' || rec_item.item || '><' || rec_item.revision || '>子品目<' || rec_comp.comp_item || '><' || rec_comp.comp_rev || '>歩留り<' || v_comp_yeild_ratio || '>');
  '品目　<' || v_f103d.bcr_type || '><' || rec_item.item || '><' || rec_item.revision || '>子品目<' || rec_comp.comp_item || '><' || rec_comp.comp_rev || '>歩留り<' || v_comp_yeild_ratio || '>' || 'v_debug:' || v_debug
            || '<self_va_cost1：' || NVL(v_f103d.self_va_cost1, 0)
            || '><合計：' || NVL(v_f103d.self_va_cost1 + v_f103d.self_va_cost2 + v_f103d.self_va_cost3 + v_f103d.self_va_cost4 + v_f103d.self_va_cost5 + v_f103d.self_va_cost6 + v_f103d.self_va_cost7 + v_f103d.self_va_cost8 + v_f103d.self_va_cost9 + v_f103d.self_va_cost10 + v_f103d.self_va_cost11 + v_f103d.self_va_cost12 + v_f103d.self_va_cost13 + v_f103d.self_va_cost14 + v_f103d.self_va_cost15 + v_f103d.self_va_cost16 + v_f103d.self_va_cost17 + v_f103d.self_va_cost18 + v_f103d.self_va_cost19, 0)
            || '>');
END IF;

      -- [標準原価積上情報] を積上げ（構成品の歩留り反映）（下位構成に対する構成チェックはここで実施）
      pr_rollup_f103d(rec_item.make, rec_comp, v_parent_yeild_ratio, v_comp_yeild_ratio, v_f103d);

      -- [標準原価積上情報（内訳）] を積上げ（構成品の歩留り反映）
      pr_rollup_f104d(rec_item.make, rec_comp, v_parent_yeild_ratio, v_comp_yeild_ratio, v_f104d);

      -- 親品目がダミー品で選択フラグがONならば、先頭エントリのみ処理してループ脱出
      EXIT WHEN rec_comp.phantom = c_glovia_yes AND rec_comp.sel_dummy_flg = c_glovia_yes;

    END LOOP;

    --親品目の歩留り反映
    -- [標準原価積上情報] に反映
    pr_budomari_f103d(v_parent_yeild_ratio, v_f103d);

    -- [標準原価積上情報（内訳）] に反映
    pr_budomari_f104d(v_parent_yeild_ratio, v_f104d);


    -- [標準原価積上情報] の各種合計値を算出
    pr_sumup_f103d(v_f103d);

    IF rec_item.target_exists = c_glovia_yes THEN
        -- 材料費補正値の保管
        v_arrange := rec_item.target_va_cost1 - v_f103d.sum_va_cost1;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '　材料費補正値　<' || v_arrange || '>v_f103d補正前<' || v_f103d.self_va_cost1);
END IF;

        -- [標準原価積上情報] の各種値を実際の値に補正
        pr_edit_f103d(rec_item, v_f103d);

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '　v_f103d補正後<' || v_f103d.self_va_cost1);
END IF;

    END IF;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '品目　<' || v_f103d.bcr_type || '><' || v_f103d.item || '><' || v_f103d.revision || '><' || v_f103d.comp_irregular || '><' || v_f103d.sum_va_cost20 || '>★★★追加★★★');
END IF;

    -- [標準原価積上情報] を追加（自品番に対する構成チェックはここで実施）
    -- Y.KAWA UPDATE  2015/07/21
    -- pr_add_f103d(v_f103d, rec_item.error_ignore );
    pr_add_f103d(v_f103d, rec_item.error_ignore, rec_item.make, rec_item.phantom );
    -- Y.KAWA UPDATE END  2015/07/21

    -- [標準原価積上情報（内訳）] の各種合計値を算出
    pr_sumup_f104d(v_f104d);

    IF rec_item.target_exists = c_glovia_yes THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '　v_f104d補正前<' || v_f104d.sum_slf_va_cst_dtl24);
END IF;

        -- [標準原価積上情報（内訳）] の各種値を実際の値に補正
        pr_edit_f104d(v_arrange, v_f104d);

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '　v_f104d補正後<' || v_f104d.sum_slf_va_cst_dtl24);
END IF;

    END IF;

    --STDで、エラーのあるもの OR エラー対象外は登録しない
    IF      v_f103d.bcr_type           = c_bcr_type_ftr
        OR (    v_f103d.bcr_type       = c_bcr_type_std
            AND v_f103d.comp_irregular = c_glovia_null_string
            AND rec_item.error_ignore  = c_glovia_null_string )THEN

      -- [標準原価積上情報（内訳）] を追加
      pr_add_f104d(v_f104d);

    ELSE

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '×××登録中止(c_f104d)：構成エラー<' || v_f103d.comp_irregular || '>エラー対象外<' || rec_item.error_ignore || '>×××');
END IF;

    END IF;

    v_add_count := v_add_count + 1;

  END LOOP;

  COMMIT;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[標準原価積上情報] ' || TO_CHAR(v_add_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【追加件数】[標準原価積上情報（内訳）] ' || TO_CHAR(v_add_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

EXCEPTION
  WHEN OTHERS THEN

    ROLLBACK;

    --!★異常終了を設定
    p_ret_code := c_ret_code_error;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [シェル管理] 更新
  概要   : [シェル管理] で起動可否を確認し起動中に設定する。
  名前   : pr_check_exec_x116
--------------------------------------------------------------------------------
  パラメタ一覧
    p_check_doing   : OUT  起動中フラグ
*******************************************************************************/
PROCEDURE pr_check_exec_x116(p_check_doing     OUT VARCHAR) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_x116d       VARCHAR2(1);              -- 作業用[シェル起動]起動中確認

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_check_exec_x116';

  -- [標準付加価値補正] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_x116d
      FROM c_x116d x
     WHERE x.command_id                = c_rollup_command_id
       AND SUBSTR(x.user_alpha1, 1, 3) = c_rollup_doing;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_x116d := c_glovia_null_string;
  END;

  IF v_exist_x116d = c_glovia_yes THEN
    -- [シェル管理]起動中 が存在する場合

    p_check_doing := c_glovia_yes;

  ELSE

    p_check_doing := c_glovia_null_string;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_exec_x116;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [シェル管理] 更新
  概要   : [シェル管理] を更新する。
  名前   : pr_update_x116d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_exec_sts    : IN  ステータス
*******************************************************************************/
PROCEDURE pr_update_x116d(p_exec_sts    IN  VARCHAR) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_x116d';

  -- [標準付加価値補正] 存在確認
    -- ステータスを更新する

    UPDATE c_x116d
       SET user_alpha1 = p_exec_sts || SUBSTR(user_alpha1, 4),
           lock_date       = TRUNC(SYSDATE),
           lock_time       = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm      = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program  = c_program_name,
           update_id       = c_opr_bat
     WHERE command_id = c_rollup_command_id;

  -- コミット
  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_x116d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準付加価値補正] 削除
  概要   : [標準付加価値補正] を削除する。
  名前   : pr_delete_f106d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_delete_f106d(p_ccn      IN c_f106d.ccn%TYPE,
                          p_bcr_type IN c_f106d.bcr_type%TYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f106d       VARCHAR2(1);              -- 作業用[標準付加価値補正]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f106d';

  -- [標準付加価値補正] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f106d
      FROM c_f106d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f106d := c_glovia_null_string;
  END;

  IF v_exist_f106d = c_glovia_yes THEN
    -- [標準付加価値補正] が存在する場合

    -- [標準付加価値補正] を削除
    DELETE
      FROM c_f106d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F106D DELETE COUNT:' || SQL%ROWCOUNT);
END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f106d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 更新
  概要   : [標準原価積上情報] を更新する。
  名前   : pr_update_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_update_f103d(p_ccn      IN c_f106d.ccn%TYPE,
                          p_bcr_type IN c_f106d.bcr_type%TYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f106d       VARCHAR2(1);              -- 作業用[標準付加価値補正]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_f103d';

  -- [標準付加価値補正] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f106d
      FROM c_f106d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f106d := c_glovia_null_string;
  END;

  IF v_exist_f106d = c_glovia_yes THEN
    -- [標準付加価値補正] が存在する場合

    -- [標準付加価値補正] を削除
    DELETE
      FROM c_f106d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F106D DELETE COUNT:' || SQL%ROWCOUNT);
END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準付加価値補正] 追加
  概要   : [標準付加価値補正] を追加する。
  名前   : pr_setup_f106d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_setup_f106d(p_ccn      IN c_f106d.ccn%TYPE,
                         p_bcr_type IN c_f106d.bcr_type%TYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f106d';

  -- [標準付加価値補正] を追加
    INSERT INTO c_f106d (
        ccn
      , bcr_type
      , zone_cd
      , hpl_class, item
      , revision
      , force
      , error_ignore
      , zone_yeild_ratio
      , bind_multiple
      , cus_item
      , va_cost1
      , va_cost2
      , va_cost3
      , va_cost4
      , va_cost5
      , va_cost6
      , va_cost7
      , va_cost8
      , va_cost9
      , va_cost10
      , va_cost11
      , va_cost12
      , va_cost13
      , va_cost14
      , va_cost15
      , va_cost16
      , va_cost17
      , va_cost18
      , va_cost19
      , va_cost20
      , user_alpha1
      , user_alpha2
      , user_alpha3
      , user_num1
      , user_num2
      , user_num3
      , user_date
      , user_time
      , lock_date
      , lock_time
      , insert_dtm
      , insert_program
      , insert_id
      , update_dtm
      , update_program
      , update_id       )
    (
    SELECT
      f.ccn
     ,f.bcr_type
     ,f.zone_cd
     ,f.hpl_class
     ,f.item
     ,f.revision
     ,f.force
     ,f.error_ignore
     ,f.zone_yeild_ratio
     ,f.bind_multiple
     ,f.cus_item
     ,f.va_cost1
     ,f.va_cost2
     ,f.va_cost3
     ,f.va_cost4
     ,f.va_cost5
     ,f.va_cost6
     ,f.va_cost7
     ,f.va_cost8
     ,f.va_cost9
     ,f.va_cost10
     ,f.va_cost11
     ,f.va_cost12
     ,f.va_cost13
     ,f.va_cost14
     ,f.va_cost15
     ,f.va_cost16
     ,f.va_cost17
     ,f.va_cost18
     ,f.va_cost19
     ,f.va_cost20
     ,f.user_alpha1
     ,f.user_alpha2
     ,f.user_alpha3
     ,f.user_num1
     ,f.user_num2
     ,f.user_num3
     ,f.user_date
     ,f.user_time
     ,TRUNC(SYSDATE) AS lock_dte
     ,TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS insert_dtm
     ,c_program_name AS inser_program
     ,c_opr_bat AS inser_id
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS update_dtm
     ,c_program_name AS update_program
     ,c_opr_bat AS update_id
    FROM c_f108d f
    WHERE
         f.ccn      = p_ccn
     AND f.bcr_type = p_bcr_type
     AND f.cus_item = c_glovia_null_string
    );

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F106D INSERT COUNT:' || SQL%ROWCOUNT);
END IF;

  -- [標準付加価値補正] を追加
    INSERT INTO c_f106d (
        ccn
      , bcr_type
      , zone_cd
      , hpl_class, item
      , revision
      , force
      , error_ignore
      , zone_yeild_ratio
      , bind_multiple
      , cus_item
      , va_cost1
      , va_cost2
      , va_cost3
      , va_cost4
      , va_cost5
      , va_cost6
      , va_cost7
      , va_cost8
      , va_cost9
      , va_cost10
      , va_cost11
      , va_cost12
      , va_cost13
      , va_cost14
      , va_cost15
      , va_cost16
      , va_cost17
      , va_cost18
      , va_cost19
      , va_cost20
      , user_alpha1
      , user_alpha2
      , user_alpha3
      , user_num1
      , user_num2
      , user_num3
      , user_date
      , user_time
      , lock_date
      , lock_time
      , insert_dtm
      , insert_program
      , insert_id
      , update_dtm
      , update_program
      , update_id       )
    (
    SELECT
      f.ccn
     ,f.bcr_type
     ,f.zone_cd
     ,f.hpl_class
     ,c.item
     ,c.revision
     ,f.force
     ,f.error_ignore
     ,f.zone_yeild_ratio
     ,f.bind_multiple
     ,f.cus_item
     ,f.va_cost1
     ,f.va_cost2
     ,f.va_cost3
     ,f.va_cost4
     ,f.va_cost5
     ,f.va_cost6
     ,f.va_cost7
     ,f.va_cost8
     ,f.va_cost9
     ,f.va_cost10
     ,f.va_cost11
     ,f.va_cost12
     ,f.va_cost13
     ,f.va_cost14
     ,f.va_cost15
     ,f.va_cost16
     ,f.va_cost17
     ,f.va_cost18
     ,f.va_cost19
     ,f.va_cost20
     ,f.user_alpha1
     ,f.user_alpha2
     ,f.user_alpha3
     ,f.user_num1
     ,f.user_num2
     ,f.user_num3
     ,f.user_date
     ,f.user_time
     ,TRUNC(SYSDATE) AS lock_dte
     ,TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS insert_dtm
     ,c_program_name AS inser_program
     ,c_opr_bat AS inser_id
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS update_dtm
     ,c_program_name AS update_program
     ,c_opr_bat AS update_id
    FROM c_f108d f
    INNER JOIN (
      SELECT 
        a.CCN
      , b.CUS_ITEM
      , a.ITEM
      , a.REVISION
      FROM 
        C_F108D b
        INNER JOIN CUS_ITEM a
           on a.CCN      = b.CCN 
          and a.CUS_ITEM like b.CUS_ITEM || '%'
      GROUP BY 
        a.CCN
      , b.CUS_ITEM
      , a.ITEM
      , a.REVISION
    ) c
      ON c.ccn = f.ccn
     AND c.cus_item = f.cus_item 
    WHERE
         f.ccn       = p_ccn
     AND f.bcr_type  = p_bcr_type
     AND f.zone_cd   = c_glovia_null_string
     AND f.hpl_class = c_glovia_null_string
     AND f.cus_item  > c_glovia_null_string
     AND NOT EXISTS (
                     SELECT 'x'
                     FROM c_f106d
                     WHERE ccn = f.ccn
                       AND bcr_type = f.bcr_type
                       AND item = c.item
                       AND revision = c.revision
                    )
    );

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F106D(G品番) INSERT COUNT:' || SQL%ROWCOUNT);
END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f106d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（材料）] 追加
  概要   : [標準原価積上情報] の材料情報を追加する。
  名前   : pr_add_material_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_add_material_f103d(p_ccn      IN c_f106d.ccn%TYPE,
                                p_bcr_type IN c_f106d.bcr_type%TYPE) IS

  v_save_active_proc           CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f103d_material       VARCHAR2(1);              -- 作業用[標準原価積上情報]材料存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_material_f103d';

  -- [標準原価積上情報]材料 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f103d_material
      FROM c_f103d f
      INNER JOIN item_ccn i
        ON i.ccn = f.ccn
       AND i.item = f.item
       AND i.revision = f.revision
       AND i.deleted = c_glovia_null_string
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND i.make = c_glovia_null_string
       AND NOT EXISTS (
                        SELECT 'x'
                        FROM BOM b
                        INNER JOIN item_ccn ic
                           ON ic.ccn = b.ccn
                          AND ic.item = b.comp_item
                          AND ic.revision = b.comp_rev
                        INNER JOIN c_a105d a
                           ON a.ccn = b.ccn
                          AND a.item = b.comp_item
                          AND a.revision = b.comp_rev
                        WHERE b.ccn = f.ccn
                          AND b.bcr_type = c_bcr_type_cur
                          AND b.item = f.item
                          AND b.revision = f.revision
                          AND ic.mat_supply = c_glovia_yes
                          AND a.ven_payment = c_glovia_null_string
                       )
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f103d_material := c_glovia_null_string;
  END;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '材料データ有無<' || v_exist_f103d_material || '>');
END IF;

  IF v_exist_f103d_material = c_glovia_null_string THEN
    -- [標準原価積上情報]材料 が存在しない場合

    -- [標準原価積上情報]材料 を追加（STD→FTRコピー:自品番付加価値のみ）
    INSERT INTO c_f103d
    (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
    )
    (
    SELECT
      f.ccn
     ,c_bcr_type_ftr AS bcr_type
     ,f.item
     ,f.revision
     ,f.bcr_alt
     ,f.cost_asof
     ,f.comp_irregular
     ,f.self_va_cost1
     ,f.self_va_cost2
     ,f.self_va_cost3
     ,f.self_va_cost4
     ,f.self_va_cost5
     ,f.self_va_cost6
     ,f.self_va_cost7
     ,f.self_va_cost8
     ,f.self_va_cost9
     ,f.self_va_cost10
     ,f.self_va_cost11
     ,f.self_va_cost12
     ,f.self_va_cost13
     ,f.self_va_cost14
     ,f.self_va_cost15
     ,f.self_va_cost16
     ,f.self_va_cost17
     ,f.self_va_cost18
     ,f.self_va_cost19
     ,f.self_va_cost20
     ,f.comp_va_cost1
     ,f.comp_va_cost2
     ,f.comp_va_cost3
     ,f.comp_va_cost4
     ,f.comp_va_cost5
     ,f.comp_va_cost6
     ,f.comp_va_cost7
     ,f.comp_va_cost8
     ,f.comp_va_cost9
     ,f.comp_va_cost10
     ,f.comp_va_cost11
     ,f.comp_va_cost12
     ,f.comp_va_cost13
     ,f.comp_va_cost14
     ,f.comp_va_cost15
     ,f.comp_va_cost16
     ,f.comp_va_cost17
     ,f.comp_va_cost18
     ,f.comp_va_cost19
     ,f.comp_va_cost20
     ,f.sum_va_cost1
     ,f.sum_va_cost2
     ,f.sum_va_cost3
     ,f.sum_va_cost4
     ,f.sum_va_cost5
     ,f.sum_va_cost6
     ,f.sum_va_cost7
     ,f.sum_va_cost8
     ,f.sum_va_cost9
     ,f.sum_va_cost10
     ,f.sum_va_cost11
     ,f.sum_va_cost12
     ,f.sum_va_cost13
     ,f.sum_va_cost14
     ,f.sum_va_cost15
     ,f.sum_va_cost16
     ,f.sum_va_cost17
     ,f.sum_va_cost18
     ,f.sum_va_cost19
     ,f.sum_va_cost20
     ,f.user_alpha1
     ,f.user_alpha2
     ,f.user_alpha3
     ,f.user_num1
     ,f.user_num2
     ,f.user_num3
     ,f.user_date
     ,f.user_time
     ,TRUNC(SYSDATE) AS lock_dte
     ,TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS insert_dtm
     ,c_program_name AS inser_program
     ,c_opr_bat AS inser_id
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS update_dtm
     ,c_program_name AS update_program
     ,c_opr_bat AS update_id
    FROM c_f103d f
    INNER JOIN item_ccn i
      ON i.ccn = f.ccn
     AND i.item = f.item
     AND i.revision = f.revision
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = c_bcr_type_std_01
      AND i.make = c_glovia_null_string
    );

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F103D INSERT COUNT:' || SQL%ROWCOUNT);
END IF;

    -- [標準原価積上情報（内訳）]材料 を追加（STD→FTRコピー:自品番付加価値のみ）
    INSERT INTO c_f104d
    (
     ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
    )
    (
    SELECT
      f.ccn
     ,c_bcr_type_ftr AS bcr_type
     ,f.item
     ,f.revision
     ,f.bcr_alt
     ,f.cost_asof
     ,f.mkt_slf_va_cst_dtl1
     ,f.mkt_slf_va_cst_dtl2
     ,f.mkt_slf_va_cst_dtl3
     ,f.mkt_slf_va_cst_dtl4
     ,f.mkt_slf_va_cst_dtl5
     ,f.mkt_slf_va_cst_dtl6
     ,f.mkt_slf_va_cst_dtl7
     ,f.mkt_slf_va_cst_dtl8
     ,f.mkt_slf_va_cst_dtl9
     ,f.mkt_slf_va_cst_dtl10
     ,f.mkt_slf_va_cst_dtl11
     ,f.mkt_slf_va_cst_dtl12
     ,f.mkt_slf_va_cst_dtl13
     ,f.mkt_slf_va_cst_dtl14
     ,f.mkt_slf_va_cst_dtl15
     ,f.mkt_slf_va_cst_dtl16
     ,f.mkt_slf_va_cst_dtl17
     ,f.mkt_slf_va_cst_dtl18
     ,f.mkt_slf_va_cst_dtl19
     ,f.mkt_slf_va_cst_dtl20
     ,f.mkt_slf_va_cst_dtl21
     ,f.mkt_slf_va_cst_dtl22
     ,f.mkt_slf_va_cst_dtl23
     ,f.mkt_slf_va_cst_dtl24
     ,f.mkt_slf_va_cst_dtl25
     ,f.mkt_slf_va_cst_dtl26
     ,f.mkt_slf_va_cst_dtl27
     ,f.mkt_slf_va_cst_dtl28
     ,f.mkt_slf_va_cst_dtl29
     ,f.mkt_slf_va_cst_dtl30
     ,0 AS mkt_cmp_va_cst_dtl1
     ,0 AS mkt_cmp_va_cst_dtl2
     ,0 AS mkt_cmp_va_cst_dtl3
     ,0 AS mkt_cmp_va_cst_dtl4
     ,0 AS mkt_cmp_va_cst_dtl5
     ,0 AS mkt_cmp_va_cst_dtl6
     ,0 AS mkt_cmp_va_cst_dtl7
     ,0 AS mkt_cmp_va_cst_dtl8
     ,0 AS mkt_cmp_va_cst_dtl9
     ,0 AS mkt_cmp_va_cst_dtl10
     ,0 AS mkt_cmp_va_cst_dtl11
     ,0 AS mkt_cmp_va_cst_dtl12
     ,0 AS mkt_cmp_va_cst_dtl13
     ,0 AS mkt_cmp_va_cst_dtl14
     ,0 AS mkt_cmp_va_cst_dtl15
     ,0 AS mkt_cmp_va_cst_dtl16
     ,0 AS mkt_cmp_va_cst_dtl17
     ,0 AS mkt_cmp_va_cst_dtl18
     ,0 AS mkt_cmp_va_cst_dtl19
     ,0 AS mkt_cmp_va_cst_dtl20
     ,0 AS mkt_cmp_va_cst_dtl21
     ,0 AS mkt_cmp_va_cst_dtl22
     ,0 AS mkt_cmp_va_cst_dtl23
     ,0 AS mkt_cmp_va_cst_dtl24
     ,0 AS mkt_cmp_va_cst_dtl25
     ,0 AS mkt_cmp_va_cst_dtl26
     ,0 AS mkt_cmp_va_cst_dtl27
     ,0 AS mkt_cmp_va_cst_dtl28
     ,0 AS mkt_cmp_va_cst_dtl29
     ,0 AS mkt_cmp_va_cst_dtl30
     ,f.mkt_slf_va_cst_dtl1 AS mkt_sum_va_cst_dtl1
     ,f.mkt_slf_va_cst_dtl2 AS mkt_sum_va_cst_dtl2
     ,f.mkt_slf_va_cst_dtl3 AS mkt_sum_va_cst_dtl3
     ,f.mkt_slf_va_cst_dtl4 AS mkt_sum_va_cst_dtl4
     ,f.mkt_slf_va_cst_dtl5 AS mkt_sum_va_cst_dtl5
     ,f.mkt_slf_va_cst_dtl6 AS mkt_sum_va_cst_dtl6
     ,f.mkt_slf_va_cst_dtl7 AS mkt_sum_va_cst_dtl7
     ,f.mkt_slf_va_cst_dtl8 AS mkt_sum_va_cst_dtl8
     ,f.mkt_slf_va_cst_dtl9 AS mkt_sum_va_cst_dtl9
     ,f.mkt_slf_va_cst_dtl10 AS mkt_sum_va_cst_dtl10
     ,f.mkt_slf_va_cst_dtl11 AS mkt_sum_va_cst_dtl11
     ,f.mkt_slf_va_cst_dtl12 AS mkt_sum_va_cst_dtl12
     ,f.mkt_slf_va_cst_dtl13 AS mkt_sum_va_cst_dtl13
     ,f.mkt_slf_va_cst_dtl14 AS mkt_sum_va_cst_dtl14
     ,f.mkt_slf_va_cst_dtl15 AS mkt_sum_va_cst_dtl15
     ,f.mkt_slf_va_cst_dtl16 AS mkt_sum_va_cst_dtl16
     ,f.mkt_slf_va_cst_dtl17 AS mkt_sum_va_cst_dtl17
     ,f.mkt_slf_va_cst_dtl18 AS mkt_sum_va_cst_dtl18
     ,f.mkt_slf_va_cst_dtl19 AS mkt_sum_va_cst_dtl19
     ,f.mkt_slf_va_cst_dtl20 AS mkt_sum_va_cst_dtl20
     ,f.mkt_slf_va_cst_dtl21 AS mkt_sum_va_cst_dtl21
     ,f.mkt_slf_va_cst_dtl22 AS mkt_sum_va_cst_dtl22
     ,f.mkt_slf_va_cst_dtl23 AS mkt_sum_va_cst_dtl23
     ,f.mkt_slf_va_cst_dtl24 AS mkt_sum_va_cst_dtl24
     ,f.mkt_slf_va_cst_dtl25 AS mkt_sum_va_cst_dtl25
     ,f.mkt_slf_va_cst_dtl26 AS mkt_sum_va_cst_dtl26
     ,f.mkt_slf_va_cst_dtl27 AS mkt_sum_va_cst_dtl27
     ,f.mkt_slf_va_cst_dtl28 AS mkt_sum_va_cst_dtl28
     ,f.mkt_slf_va_cst_dtl29 AS mkt_sum_va_cst_dtl29
     ,f.mkt_slf_va_cst_dtl30 AS mkt_sum_va_cst_dtl30
     ,f.DSC_SLF_VA_CST_DTL1
     ,f.DSC_SLF_VA_CST_DTL2
     ,f.DSC_SLF_VA_CST_DTL3
     ,f.DSC_SLF_VA_CST_DTL4
     ,f.DSC_SLF_VA_CST_DTL5
     ,f.DSC_SLF_VA_CST_DTL6
     ,f.DSC_SLF_VA_CST_DTL7
     ,f.DSC_SLF_VA_CST_DTL8
     ,f.DSC_SLF_VA_CST_DTL9
     ,f.DSC_SLF_VA_CST_DTL10
     ,f.DSC_SLF_VA_CST_DTL11
     ,f.DSC_SLF_VA_CST_DTL12
     ,f.DSC_SLF_VA_CST_DTL13
     ,f.DSC_SLF_VA_CST_DTL14
     ,f.DSC_SLF_VA_CST_DTL15
     ,f.DSC_SLF_VA_CST_DTL16
     ,f.DSC_SLF_VA_CST_DTL17
     ,f.DSC_SLF_VA_CST_DTL18
     ,f.DSC_SLF_VA_CST_DTL19
     ,f.DSC_SLF_VA_CST_DTL20
     ,f.DSC_SLF_VA_CST_DTL21
     ,f.DSC_SLF_VA_CST_DTL22
     ,f.DSC_SLF_VA_CST_DTL23
     ,f.DSC_SLF_VA_CST_DTL24
     ,f.DSC_SLF_VA_CST_DTL25
     ,f.DSC_SLF_VA_CST_DTL26
     ,f.DSC_SLF_VA_CST_DTL27
     ,f.DSC_SLF_VA_CST_DTL28
     ,f.DSC_SLF_VA_CST_DTL29
     ,f.DSC_SLF_VA_CST_DTL30
     ,0 AS dsc_cmp_va_cst_dtl1
     ,0 AS dsc_cmp_va_cst_dtl2
     ,0 AS dsc_cmp_va_cst_dtl3
     ,0 AS dsc_cmp_va_cst_dtl4
     ,0 AS dsc_cmp_va_cst_dtl5
     ,0 AS dsc_cmp_va_cst_dtl6
     ,0 AS dsc_cmp_va_cst_dtl7
     ,0 AS dsc_cmp_va_cst_dtl8
     ,0 AS dsc_cmp_va_cst_dtl9
     ,0 AS dsc_cmp_va_cst_dtl10
     ,0 AS dsc_cmp_va_cst_dtl11
     ,0 AS dsc_cmp_va_cst_dtl12
     ,0 AS dsc_cmp_va_cst_dtl13
     ,0 AS dsc_cmp_va_cst_dtl14
     ,0 AS dsc_cmp_va_cst_dtl15
     ,0 AS dsc_cmp_va_cst_dtl16
     ,0 AS dsc_cmp_va_cst_dtl17
     ,0 AS dsc_cmp_va_cst_dtl18
     ,0 AS dsc_cmp_va_cst_dtl19
     ,0 AS dsc_cmp_va_cst_dtl20
     ,0 AS dsc_cmp_va_cst_dtl21
     ,0 AS dsc_cmp_va_cst_dtl22
     ,0 AS dsc_cmp_va_cst_dtl23
     ,0 AS dsc_cmp_va_cst_dtl24
     ,0 AS dsc_cmp_va_cst_dtl25
     ,0 AS dsc_cmp_va_cst_dtl26
     ,0 AS dsc_cmp_va_cst_dtl27
     ,0 AS dsc_cmp_va_cst_dtl28
     ,0 AS dsc_cmp_va_cst_dtl29
     ,0 AS dsc_cmp_va_cst_dtl30
     ,f.dsc_slf_va_cst_dtl1 AS dsc_sum_va_cst_dtl1
     ,f.dsc_slf_va_cst_dtl2 AS dsc_sum_va_cst_dtl2
     ,f.dsc_slf_va_cst_dtl3 AS dsc_sum_va_cst_dtl3
     ,f.dsc_slf_va_cst_dtl4 AS dsc_sum_va_cst_dtl4
     ,f.dsc_slf_va_cst_dtl5 AS dsc_sum_va_cst_dtl5
     ,f.dsc_slf_va_cst_dtl6 AS dsc_sum_va_cst_dtl6
     ,f.dsc_slf_va_cst_dtl7 AS dsc_sum_va_cst_dtl7
     ,f.dsc_slf_va_cst_dtl8 AS dsc_sum_va_cst_dtl8
     ,f.dsc_slf_va_cst_dtl9 AS dsc_sum_va_cst_dtl9
     ,f.dsc_slf_va_cst_dtl10 AS dsc_sum_va_cst_dtl10
     ,f.dsc_slf_va_cst_dtl11 AS dsc_sum_va_cst_dtl11
     ,f.dsc_slf_va_cst_dtl12 AS dsc_sum_va_cst_dtl12
     ,f.dsc_slf_va_cst_dtl13 AS dsc_sum_va_cst_dtl13
     ,f.dsc_slf_va_cst_dtl14 AS dsc_sum_va_cst_dtl14
     ,f.dsc_slf_va_cst_dtl15 AS dsc_sum_va_cst_dtl15
     ,f.dsc_slf_va_cst_dtl16 AS dsc_sum_va_cst_dtl16
     ,f.dsc_slf_va_cst_dtl17 AS dsc_sum_va_cst_dtl17
     ,f.dsc_slf_va_cst_dtl18 AS dsc_sum_va_cst_dtl18
     ,f.dsc_slf_va_cst_dtl19 AS dsc_sum_va_cst_dtl19
     ,f.dsc_slf_va_cst_dtl20 AS dsc_sum_va_cst_dtl20
     ,f.dsc_slf_va_cst_dtl21 AS dsc_sum_va_cst_dtl21
     ,f.dsc_slf_va_cst_dtl22 AS dsc_sum_va_cst_dtl22
     ,f.dsc_slf_va_cst_dtl23 AS dsc_sum_va_cst_dtl23
     ,f.dsc_slf_va_cst_dtl24 AS dsc_sum_va_cst_dtl24
     ,f.dsc_slf_va_cst_dtl25 AS dsc_sum_va_cst_dtl25
     ,f.dsc_slf_va_cst_dtl26 AS dsc_sum_va_cst_dtl26
     ,f.dsc_slf_va_cst_dtl27 AS dsc_sum_va_cst_dtl27
     ,f.dsc_slf_va_cst_dtl28 AS dsc_sum_va_cst_dtl28
     ,f.dsc_slf_va_cst_dtl29 AS dsc_sum_va_cst_dtl29
     ,f.dsc_slf_va_cst_dtl30 AS dsc_sum_va_cst_dtl30
     ,f.SUM_SLF_VA_CST_DTL1
     ,f.SUM_SLF_VA_CST_DTL2
     ,f.SUM_SLF_VA_CST_DTL3
     ,f.SUM_SLF_VA_CST_DTL4
     ,f.SUM_SLF_VA_CST_DTL5
     ,f.SUM_SLF_VA_CST_DTL6
     ,f.SUM_SLF_VA_CST_DTL7
     ,f.SUM_SLF_VA_CST_DTL8
     ,f.SUM_SLF_VA_CST_DTL9
     ,f.SUM_SLF_VA_CST_DTL10
     ,f.SUM_SLF_VA_CST_DTL11
     ,f.SUM_SLF_VA_CST_DTL12
     ,f.SUM_SLF_VA_CST_DTL13
     ,f.SUM_SLF_VA_CST_DTL14
     ,f.SUM_SLF_VA_CST_DTL15
     ,f.SUM_SLF_VA_CST_DTL16
     ,f.SUM_SLF_VA_CST_DTL17
     ,f.SUM_SLF_VA_CST_DTL18
     ,f.SUM_SLF_VA_CST_DTL19
     ,f.SUM_SLF_VA_CST_DTL20
     ,f.SUM_SLF_VA_CST_DTL21
     ,f.SUM_SLF_VA_CST_DTL22
     ,f.SUM_SLF_VA_CST_DTL23
     ,f.SUM_SLF_VA_CST_DTL24
     ,f.SUM_SLF_VA_CST_DTL25
     ,f.SUM_SLF_VA_CST_DTL26
     ,f.SUM_SLF_VA_CST_DTL27
     ,f.SUM_SLF_VA_CST_DTL28
     ,f.SUM_SLF_VA_CST_DTL29
     ,f.SUM_SLF_VA_CST_DTL30
     ,0 AS sum_cmp_va_cst_dtl1
     ,0 AS sum_cmp_va_cst_dtl2
     ,0 AS sum_cmp_va_cst_dtl3
     ,0 AS sum_cmp_va_cst_dtl4
     ,0 AS sum_cmp_va_cst_dtl5
     ,0 AS sum_cmp_va_cst_dtl6
     ,0 AS sum_cmp_va_cst_dtl7
     ,0 AS sum_cmp_va_cst_dtl8
     ,0 AS sum_cmp_va_cst_dtl9
     ,0 AS sum_cmp_va_cst_dtl10
     ,0 AS sum_cmp_va_cst_dtl11
     ,0 AS sum_cmp_va_cst_dtl12
     ,0 AS sum_cmp_va_cst_dtl13
     ,0 AS sum_cmp_va_cst_dtl14
     ,0 AS sum_cmp_va_cst_dtl15
     ,0 AS sum_cmp_va_cst_dtl16
     ,0 AS sum_cmp_va_cst_dtl17
     ,0 AS sum_cmp_va_cst_dtl18
     ,0 AS sum_cmp_va_cst_dtl19
     ,0 AS sum_cmp_va_cst_dtl20
     ,0 AS sum_cmp_va_cst_dtl21
     ,0 AS sum_cmp_va_cst_dtl22
     ,0 AS sum_cmp_va_cst_dtl23
     ,0 AS sum_cmp_va_cst_dtl24
     ,0 AS sum_cmp_va_cst_dtl25
     ,0 AS sum_cmp_va_cst_dtl26
     ,0 AS sum_cmp_va_cst_dtl27
     ,0 AS sum_cmp_va_cst_dtl28
     ,0 AS sum_cmp_va_cst_dtl29
     ,0 AS sum_cmp_va_cst_dtl30
     ,f.sum_slf_va_cst_dtl1 AS sum_sum_va_cst_dtl1
     ,f.sum_slf_va_cst_dtl2 AS sum_sum_va_cst_dtl2
     ,f.sum_slf_va_cst_dtl3 AS sum_sum_va_cst_dtl3
     ,f.sum_slf_va_cst_dtl4 aS sum_sum_va_cst_dtl4
     ,f.sum_slf_va_cst_dtl5 AS sum_sum_va_cst_dtl5
     ,f.sum_slf_va_cst_dtl6 AS sum_sum_va_cst_dtl6
     ,f.sum_slf_va_cst_dtl7 AS sum_sum_va_cst_dtl7
     ,f.sum_slf_va_cst_dtl8 AS sum_sum_va_cst_dtl8
     ,f.sum_slf_va_cst_dtl9 AS sum_sum_va_cst_dtl9
     ,f.sum_slf_va_cst_dtl10 AS sum_sum_va_cst_dtl10
     ,f.sum_slf_va_cst_dtl11 AS sum_sum_va_cst_dtl11
     ,f.sum_slf_va_cst_dtl12 AS sum_sum_va_cst_dtl12
     ,f.sum_slf_va_cst_dtl13 AS sum_sum_va_cst_dtl13
     ,f.sum_slf_va_cst_dtl14 AS sum_sum_va_cst_dtl14
     ,f.sum_slf_va_cst_dtl15 AS sum_sum_va_cst_dtl15
     ,f.sum_slf_va_cst_dtl16 AS sum_sum_va_cst_dtl16
     ,f.sum_slf_va_cst_dtl17 AS sum_sum_va_cst_dtl17
     ,f.sum_slf_va_cst_dtl18 AS sum_sum_va_cst_dtl18
     ,f.sum_slf_va_cst_dtl19 AS sum_sum_va_cst_dtl19
     ,f.sum_slf_va_cst_dtl20 AS sum_sum_va_cst_dtl20
     ,f.sum_slf_va_cst_dtl21 AS sum_sum_va_cst_dtl21
     ,f.sum_slf_va_cst_dtl22 AS sum_sum_va_cst_dtl22
     ,f.sum_slf_va_cst_dtl23 AS sum_sum_va_cst_dtl23
     ,f.sum_slf_va_cst_dtl24 AS sum_sum_va_cst_dtl24
     ,f.sum_slf_va_cst_dtl25 AS sum_sum_va_cst_dtl25
     ,f.sum_slf_va_cst_dtl26 AS sum_sum_va_cst_dtl26
     ,f.sum_slf_va_cst_dtl27 AS sum_sum_va_cst_dtl27
     ,f.sum_slf_va_cst_dtl28 AS sum_sum_va_cst_dtl28
     ,f.sum_slf_va_cst_dtl29 AS sum_sum_va_cst_dtl29
     ,f.sum_slf_va_cst_dtl30 AS sum_sum_va_cst_dtl30
     ,f.user_alpha1
     ,f.user_alpha2
     ,f.user_alpha3
     ,f.user_num1
     ,f.user_num2
     ,f.user_num3
     ,f.user_date
     ,f.user_time
     ,TRUNC(SYSDATE) AS lock_dte
     ,TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS insert_dtm
     ,c_program_name AS inser_program
     ,c_opr_bat AS inser_id
     ,TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI') AS update_dtm
     ,c_program_name AS update_program
     ,c_opr_bat AS update_id
    FROM c_f104d f
    INNER JOIN item_ccn i
      ON i.ccn = f.ccn
     AND i.item = f.item
     AND i.revision = f.revision
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = c_bcr_type_std_01
      AND i.make = c_glovia_null_string
    );

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F104D INSERT COUNT:' || SQL%ROWCOUNT);
END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_material_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（仕掛および構成有材料）] 削除
  概要   : [標準原価積上情報] の仕掛および構成有材料を追加する。
  名前   : pr_delete_make_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_delete_make_f103d(p_ccn      IN c_f106d.ccn%TYPE,
                               p_bcr_type IN c_f106d.bcr_type%TYPE) IS

  v_save_active_proc       CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_make_f103d';

  -- [標準原価積上情報]仕掛および構成有材料 削除
  BEGIN
    DELETE
    FROM c_f103d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_bcr_type
      AND (
           EXISTS (
                   SELECT 'x'
                   FROM item_ccn i
                   WHERE i.ccn = f.ccn
                     AND i.item = f.item
                     AND i.revision = f.revision
                     AND i.make = c_glovia_yes
                  )
--        OR EXISTS (
--                   SELECT 'x'
--                   FROM BOM b
--                   WHERE b.CCN = f.CCN
--                     AND b.BCR_TYPE = c_bcr_type_cur
--                     AND b.ITEM = f.ITEM
--                     AND b.REVISION = f.REVISION
--                   )
          );
--  EXCEPTION
--    WHEN NO_DATA_FOUND THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F103D DELETE COUNT:' || SQL%ROWCOUNT);
END IF;

  END;

  -- [標準原価積上情報（内訳）]仕掛および構成有材料 削除
  BEGIN
    DELETE
    FROM c_f104d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_bcr_type
      AND (
           EXISTS (
                   SELECT 'x'
                   FROM item_ccn i
                   WHERE i.ccn = f.ccn
                     AND i.item = f.item
                     AND i.revision = f.revision
                     AND i.make = c_glovia_yes
                  )
--        OR EXISTS (
--                   SELECT 'x'
--                   FROM BOM b
--                   WHERE b.ccn = f.ccn
--                     AND b.bcr_type = c_bcr_type_cur
--                     AND b.item = f.item
--                     AND b.revision = f.revision
--                   )
          );
--  EXCEPTION
--    WHEN NO_DATA_FOUND THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F104D DELETE COUNT:' || SQL%ROWCOUNT);
END IF;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_make_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上エラー情報] 削除
  概要   : [標準原価積上エラー情報] を削除する。
  名前   : pr_delete_f209d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCR種別
*******************************************************************************/
PROCEDURE pr_delete_f209d(p_ccn      IN c_f209d.ccn%TYPE,
                          p_bcr_type IN c_f209d.bcr_type%TYPE) IS

  v_save_active_proc       CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f209d';

  -- [標準原価積上エラー情報] 削除
  BEGIN

    DELETE
    FROM c_f209d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_bcr_type;

--  EXCEPTION
--    WHEN NO_DATA_FOUND THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  'C_F209D DELETE COUNT:' || SQL%ROWCOUNT);
END IF;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f209d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 設定
  概要   : 品目情報レコードから [標準原価積上情報] を設定する。
  名前   : pr_setup_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info    : IN  品目情報レコード
    p_posting_date : IN  処理日
    p_f103d        : OUT [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_setup_f103d(
  p_item_info     IN  cu_item_ccn%ROWTYPE,
  p_posting_date  IN  c_f103d.cost_asof%TYPE,
  p_f103d         OUT c_f103d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_f209d             c_f209d%ROWTYPE;          -- 標準原価積上エラー情報作成用
  v_bind              NUMBER;                   -- 拘束数

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f103d';

  p_f103d.ccn            := p_item_info.ccn;
  p_f103d.bcr_type       := p_item_info.bcr_type;
  p_f103d.item           := p_item_info.item;
  p_f103d.revision       := p_item_info.revision;
  p_f103d.bcr_alt        := c_glovia_null_string;
  p_f103d.cost_asof      := p_posting_date;
  p_f103d.comp_irregular := c_glovia_null_string;
  p_f103d.user_alpha2    := p_item_info.error_ignore;

  --構成不正フラグの設定

  --品番の拘束数乗算フラグがONで、拘束数が0
  IF p_item_info.bind_multiple = c_glovia_yes AND p_item_info.bind = 0 THEN

    p_f103d.comp_irregular := c_glovia_yes;

    v_f209d.ccn           := p_f103d.ccn;
    v_f209d.bcr_type      := p_f103d.bcr_type;
    v_f209d.item          := p_f103d.item;
    v_f209d.revision      := p_f103d.revision;
    v_f209d.bcr_alt       := p_f103d.bcr_alt;
    v_f209d.comp_item     := c_glovia_null_string;
    v_f209d.comp_revision := c_glovia_null_string;
    v_f209d.message_id    := c_message_e0272;
    v_f209d.message       := c_message_e0272_desc;

      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_e0272_desc);

    pr_add_f209d(v_f209d);

  END IF;

  --ダミー品以外の場合で、付加価値設定が0
  IF     TRIM(p_item_info.zone_cd) IS NOT NULL
     AND p_item_info.phantom = c_glovia_null_string
     AND p_item_info.make_va_cost20 IS NULL               THEN

    p_f103d.comp_irregular := c_glovia_yes;

    v_f209d.ccn           := p_f103d.ccn;
    v_f209d.bcr_type      := p_f103d.bcr_type;
    v_f209d.item          := p_f103d.item;
    v_f209d.revision      := p_f103d.revision;
    v_f209d.bcr_alt       := p_f103d.bcr_alt;
    v_f209d.comp_item     := c_glovia_null_string;
    v_f209d.comp_revision := c_glovia_null_string;
    v_f209d.message_id    := c_message_e0271;
    v_f209d.message       := c_message_e0271_desc;

      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_e0271_desc);

    pr_add_f209d(v_f209d);

  END IF;
  --内訳管理品で、調達費内訳が0
  IF p_item_info.buy_detail = c_glovia_yes AND p_item_info.sum_slf_va_cst_dtl30 = 0 THEN

      --エラーフラグは設定しない（エラー情報として登録するのみ）
--    p_f103d.comp_irregular := c_glovia_yes;

    v_f209d.ccn           := p_f103d.ccn;
    v_f209d.bcr_type      := p_f103d.bcr_type;
    v_f209d.item          := p_f103d.item;
    v_f209d.revision      := p_f103d.revision;
    v_f209d.bcr_alt       := p_f103d.bcr_alt;
    v_f209d.comp_item     := c_glovia_null_string;
    v_f209d.comp_revision := c_glovia_null_string;
    v_f209d.message_id    := c_message_e0273;
    v_f209d.message       := c_message_e0273_desc;

      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_e0273_desc);

    pr_add_f209d(v_f209d);

  END IF;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    IF p_item_info.phantom = c_glovia_yes THEN
      -- 品目がダミー品の場合

      p_f103d.self_va_cost1 := 0;
      p_f103d.self_va_cost2 := 0;
      p_f103d.self_va_cost3 := 0;
      p_f103d.self_va_cost4 := 0;
      p_f103d.self_va_cost5 := 0;
      p_f103d.self_va_cost6 := 0;
      p_f103d.self_va_cost7 := 0;
      p_f103d.self_va_cost8 := 0;
      p_f103d.self_va_cost9 := 0;
      p_f103d.self_va_cost10 := 0;
      p_f103d.self_va_cost11 := 0;
      p_f103d.self_va_cost12 := 0;
      p_f103d.self_va_cost13 := 0;
      p_f103d.self_va_cost14 := 0;
      p_f103d.self_va_cost15 := 0;
      p_f103d.self_va_cost16 := 0;
      p_f103d.self_va_cost17 := 0;
      p_f103d.self_va_cost18 := 0;
      p_f103d.self_va_cost19 := 0;

    ELSE
      -- 品目がダミー品でない場合

      IF p_item_info.bind_multiple = c_glovia_yes THEN
        v_bind :=  p_item_info.bind;
      ELSE
        v_bind := 1;
      END IF;

      p_f103d.self_va_cost1 := 0;
      p_f103d.self_va_cost2 := p_item_info.make_va_cost2 * v_bind;
      p_f103d.self_va_cost3 := p_item_info.make_va_cost3 * v_bind;
      p_f103d.self_va_cost4 := p_item_info.make_va_cost4 * v_bind;
      p_f103d.self_va_cost5 := p_item_info.make_va_cost5 * v_bind;
      p_f103d.self_va_cost6 := p_item_info.make_va_cost6 * v_bind;
      p_f103d.self_va_cost7 := p_item_info.make_va_cost7 * v_bind;
      p_f103d.self_va_cost8 := p_item_info.make_va_cost8 * v_bind;
      p_f103d.self_va_cost9 := p_item_info.make_va_cost9 * v_bind;
      p_f103d.self_va_cost10 := p_item_info.make_va_cost10 * v_bind;
      p_f103d.self_va_cost11 := p_item_info.make_va_cost11 * v_bind;
      p_f103d.self_va_cost12 := p_item_info.make_va_cost12 * v_bind;
      p_f103d.self_va_cost13 := p_item_info.make_va_cost13 * v_bind;
      p_f103d.self_va_cost14 := p_item_info.make_va_cost14 * v_bind;
      p_f103d.self_va_cost15 := p_item_info.make_va_cost15 * v_bind;
      p_f103d.self_va_cost16 := p_item_info.make_va_cost16 * v_bind;
      p_f103d.self_va_cost17 := p_item_info.make_va_cost17 * v_bind;
      p_f103d.self_va_cost18 := p_item_info.make_va_cost18 * v_bind;
      p_f103d.self_va_cost19 := p_item_info.make_va_cost19 * v_bind;

    END IF;

  ELSE
    -- 品目が購入品の場合

    --[原価品目]は調達でメンテされている可能性があるので違いがある場合は[原価品目]を正とする
    IF p_item_info.unit_cost <> p_item_info.self_va_cost1 THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'COST_ITMの値を使用');
END IF;

      --c_f103d(*01)を補正
      UPDATE
        c_f103d
      SET
          self_va_cost1   = p_item_info.unit_cost
        , self_va_cost2   = 0
        , self_va_cost3   = 0
        , self_va_cost4   = 0
        , self_va_cost5   = 0
        , self_va_cost6   = 0
        , self_va_cost7   = 0
        , self_va_cost8   = 0
        , self_va_cost9   = 0
        , self_va_cost10  = 0
        , self_va_cost11  = 0
        , self_va_cost12  = 0
        , self_va_cost13  = 0
        , self_va_cost14  = 0
        , self_va_cost15  = 0
        , self_va_cost16  = 0
        , self_va_cost17  = 0
        , self_va_cost18  = 0
        , self_va_cost19  = 0
        , self_va_cost20  = p_item_info.unit_cost
      WHERE
           ccn           = p_f103d.ccn
       AND bcr_type      = SUBSTR(p_f103d.bcr_type, 1, 1) || '01'
       AND item          = p_f103d.item
       AND revision      = p_f103d.revision
       AND bcr_alt       = p_f103d.bcr_alt
      ;

      p_f103d.self_va_cost1 := p_item_info.unit_cost;
    ELSE
      p_f103d.self_va_cost1 := p_item_info.self_va_cost1;
    END IF;

    p_f103d.self_va_cost2 := 0;
    p_f103d.self_va_cost3 := 0;
    p_f103d.self_va_cost4 := 0;
    p_f103d.self_va_cost5 := 0;
    p_f103d.self_va_cost6 := 0;
    p_f103d.self_va_cost7 := 0;
    p_f103d.self_va_cost8 := 0;
    p_f103d.self_va_cost9 := 0;
    p_f103d.self_va_cost10 := 0;
    p_f103d.self_va_cost11 := 0;
    p_f103d.self_va_cost12 := 0;
    p_f103d.self_va_cost13 := 0;
    p_f103d.self_va_cost14 := 0;
    p_f103d.self_va_cost15 := 0;
    p_f103d.self_va_cost16 := 0;
    p_f103d.self_va_cost17 := 0;
    p_f103d.self_va_cost18 := 0;
    p_f103d.self_va_cost19 := 0;

  END IF;

  p_f103d.comp_va_cost1 := 0;
  p_f103d.comp_va_cost2 := 0;
  p_f103d.comp_va_cost3 := 0;
  p_f103d.comp_va_cost4 := 0;
  p_f103d.comp_va_cost5 := 0;
  p_f103d.comp_va_cost6 := 0;
  p_f103d.comp_va_cost7 := 0;
  p_f103d.comp_va_cost8 := 0;
  p_f103d.comp_va_cost9 := 0;
  p_f103d.comp_va_cost10 := 0;
  p_f103d.comp_va_cost11 := 0;
  p_f103d.comp_va_cost12 := 0;
  p_f103d.comp_va_cost13 := 0;
  p_f103d.comp_va_cost14 := 0;
  p_f103d.comp_va_cost15 := 0;
  p_f103d.comp_va_cost16 := 0;
  p_f103d.comp_va_cost17 := 0;
  p_f103d.comp_va_cost18 := 0;
  p_f103d.comp_va_cost19 := 0;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 設定
  概要   : 品目情報レコードから [標準原価積上情報（内訳）] を設定する。
  名前   : pr_setup_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info    : IN  品目情報レコード
    p_posting_date : IN  処理日
    p_f104d        : OUT [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_setup_f104d(
  p_item_info     IN  cu_item_ccn%ROWTYPE,
  p_posting_date  IN  c_f104d.cost_asof%TYPE,
  p_f104d         OUT c_f104d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_c111d       VARCHAR2(1);              -- 作業用[購買単価調達費内訳]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f104d';

  p_f104d.ccn       := p_item_info.ccn;
  p_f104d.bcr_type  := p_item_info.bcr_type;
  p_f104d.item      := p_item_info.item;
  p_f104d.revision  := p_item_info.revision;
  p_f104d.bcr_alt   := c_glovia_null_string;
  p_f104d.cost_asof := p_posting_date;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    p_f104d.mkt_slf_va_cst_dtl1 := 0;
    p_f104d.mkt_slf_va_cst_dtl2 := 0;
    p_f104d.mkt_slf_va_cst_dtl3 := 0;
    p_f104d.mkt_slf_va_cst_dtl4 := 0;
    p_f104d.mkt_slf_va_cst_dtl5 := 0;
    p_f104d.mkt_slf_va_cst_dtl6 := 0;
    p_f104d.mkt_slf_va_cst_dtl7 := 0;
    p_f104d.mkt_slf_va_cst_dtl8 := 0;
    p_f104d.mkt_slf_va_cst_dtl9 := 0;
    p_f104d.mkt_slf_va_cst_dtl10 := 0;
    p_f104d.mkt_slf_va_cst_dtl11 := 0;
    p_f104d.mkt_slf_va_cst_dtl12 := 0;
    p_f104d.mkt_slf_va_cst_dtl13 := 0;
    p_f104d.mkt_slf_va_cst_dtl14 := 0;
    p_f104d.mkt_slf_va_cst_dtl15 := 0;
    p_f104d.mkt_slf_va_cst_dtl16 := 0;
    p_f104d.mkt_slf_va_cst_dtl17 := 0;
    p_f104d.mkt_slf_va_cst_dtl18 := 0;
    p_f104d.mkt_slf_va_cst_dtl19 := 0;
    p_f104d.mkt_slf_va_cst_dtl20 := 0;
    p_f104d.mkt_slf_va_cst_dtl21 := 0;
    p_f104d.mkt_slf_va_cst_dtl22 := 0;
    p_f104d.mkt_slf_va_cst_dtl23 := 0;
    p_f104d.mkt_slf_va_cst_dtl24 := 0;
    p_f104d.mkt_slf_va_cst_dtl25 := 0;
    p_f104d.mkt_slf_va_cst_dtl26 := 0;
    p_f104d.mkt_slf_va_cst_dtl27 := 0;
    p_f104d.mkt_slf_va_cst_dtl28 := 0;
    p_f104d.mkt_slf_va_cst_dtl29 := 0;

  ELSE
    -- 品目が購入品の場合

    --[原価品目]は調達でメンテされている可能性があるので違いがある場合は[原価品目]を正とする
    --単価の登録しかないのですべてその他に振る
    IF    p_item_info.unit_cost <> p_item_info.self_va_cost1
       OR p_item_info.unit_cost <> p_item_info.sum_slf_va_cst_dtl30 THEN

      --c_f104d(*01)を補正
      UPDATE
        c_f104d
      SET
            mkt_slf_va_cst_dtl1 = 0
          , mkt_slf_va_cst_dtl2 = 0
          , mkt_slf_va_cst_dtl3 = 0
          , mkt_slf_va_cst_dtl4 = 0
          , mkt_slf_va_cst_dtl5 = 0
          , mkt_slf_va_cst_dtl6 = 0
          , mkt_slf_va_cst_dtl7 = 0
          , mkt_slf_va_cst_dtl8 = 0
          , mkt_slf_va_cst_dtl9 = 0
          , mkt_slf_va_cst_dtl10 = 0
          , mkt_slf_va_cst_dtl11 = 0
          , mkt_slf_va_cst_dtl12 = 0
          , mkt_slf_va_cst_dtl13 = 0
          , mkt_slf_va_cst_dtl14 = 0
          , mkt_slf_va_cst_dtl15 = 0
          , mkt_slf_va_cst_dtl16 = 0
          , mkt_slf_va_cst_dtl17 = 0
          , mkt_slf_va_cst_dtl18 = 0
          , mkt_slf_va_cst_dtl19 = 0
          , mkt_slf_va_cst_dtl20 = 0
          , mkt_slf_va_cst_dtl21 = 0
          , mkt_slf_va_cst_dtl22 = 0
          , mkt_slf_va_cst_dtl23 = 0
          , mkt_slf_va_cst_dtl24 = 0
          , mkt_slf_va_cst_dtl25 = 0
          , mkt_slf_va_cst_dtl26 = 0
          , mkt_slf_va_cst_dtl27 = 0
          , mkt_slf_va_cst_dtl28 = 0
          , mkt_slf_va_cst_dtl29 = 0
          , mkt_slf_va_cst_dtl30 = 0

          , mkt_sum_va_cst_dtl1 = 0
          , mkt_sum_va_cst_dtl2 = 0
          , mkt_sum_va_cst_dtl3 = 0
          , mkt_sum_va_cst_dtl4 = 0
          , mkt_sum_va_cst_dtl5 = 0
          , mkt_sum_va_cst_dtl6 = 0
          , mkt_sum_va_cst_dtl7 = 0
          , mkt_sum_va_cst_dtl8 = 0
          , mkt_sum_va_cst_dtl9 = 0
          , mkt_sum_va_cst_dtl10 = 0
          , mkt_sum_va_cst_dtl11 = 0
          , mkt_sum_va_cst_dtl12 = 0
          , mkt_sum_va_cst_dtl13 = 0
          , mkt_sum_va_cst_dtl14 = 0
          , mkt_sum_va_cst_dtl15 = 0
          , mkt_sum_va_cst_dtl16 = 0
          , mkt_sum_va_cst_dtl17 = 0
          , mkt_sum_va_cst_dtl18 = 0
          , mkt_sum_va_cst_dtl19 = 0
          , mkt_sum_va_cst_dtl20 = 0
          , mkt_sum_va_cst_dtl21 = 0
          , mkt_sum_va_cst_dtl22 = 0
          , mkt_sum_va_cst_dtl23 = 0
          , mkt_sum_va_cst_dtl24 = 0
          , mkt_sum_va_cst_dtl25 = 0
          , mkt_sum_va_cst_dtl26 = 0
          , mkt_sum_va_cst_dtl27 = 0
          , mkt_sum_va_cst_dtl28 = 0
          , mkt_sum_va_cst_dtl29 = 0
          , mkt_sum_va_cst_dtl30 = 0

          , dsc_slf_va_cst_dtl1 = 0
          , dsc_slf_va_cst_dtl2 = 0
          , dsc_slf_va_cst_dtl3 = 0
          , dsc_slf_va_cst_dtl4 = 0
          , dsc_slf_va_cst_dtl5 = 0
          , dsc_slf_va_cst_dtl6 = 0
          , dsc_slf_va_cst_dtl7 = 0
          , dsc_slf_va_cst_dtl8 = 0
          , dsc_slf_va_cst_dtl9 = 0
          , dsc_slf_va_cst_dtl10 = 0
          , dsc_slf_va_cst_dtl11 = 0
          , dsc_slf_va_cst_dtl12 = 0
          , dsc_slf_va_cst_dtl13 = 0
          , dsc_slf_va_cst_dtl14 = 0
          , dsc_slf_va_cst_dtl15 = 0
          , dsc_slf_va_cst_dtl16 = 0
          , dsc_slf_va_cst_dtl17 = 0
          , dsc_slf_va_cst_dtl18 = 0
          , dsc_slf_va_cst_dtl19 = 0
          , dsc_slf_va_cst_dtl20 = 0
          , dsc_slf_va_cst_dtl21 = 0
          , dsc_slf_va_cst_dtl22 = 0
          , dsc_slf_va_cst_dtl23 = 0
          , dsc_slf_va_cst_dtl24 = p_item_info.unit_cost
          , dsc_slf_va_cst_dtl25 = 0
          , dsc_slf_va_cst_dtl26 = 0
          , dsc_slf_va_cst_dtl27 = 0
          , dsc_slf_va_cst_dtl28 = 0
          , dsc_slf_va_cst_dtl29 = 0
          , dsc_slf_va_cst_dtl30 = p_item_info.unit_cost

          , dsc_sum_va_cst_dtl1 = 0
          , dsc_sum_va_cst_dtl2 = 0
          , dsc_sum_va_cst_dtl3 = 0
          , dsc_sum_va_cst_dtl4 = 0
          , dsc_sum_va_cst_dtl5 = 0
          , dsc_sum_va_cst_dtl6 = 0
          , dsc_sum_va_cst_dtl7 = 0
          , dsc_sum_va_cst_dtl8 = 0
          , dsc_sum_va_cst_dtl9 = 0
          , dsc_sum_va_cst_dtl10 = 0
          , dsc_sum_va_cst_dtl11 = 0
          , dsc_sum_va_cst_dtl12 = 0
          , dsc_sum_va_cst_dtl13 = 0
          , dsc_sum_va_cst_dtl14 = 0
          , dsc_sum_va_cst_dtl15 = 0
          , dsc_sum_va_cst_dtl16 = 0
          , dsc_sum_va_cst_dtl17 = 0
          , dsc_sum_va_cst_dtl18 = 0
          , dsc_sum_va_cst_dtl19 = 0
          , dsc_sum_va_cst_dtl20 = 0
          , dsc_sum_va_cst_dtl21 = 0
          , dsc_sum_va_cst_dtl22 = 0
          , dsc_sum_va_cst_dtl23 = 0
          , dsc_sum_va_cst_dtl24 = p_item_info.unit_cost
          , dsc_sum_va_cst_dtl25 = 0
          , dsc_sum_va_cst_dtl26 = 0
          , dsc_sum_va_cst_dtl27 = 0
          , dsc_sum_va_cst_dtl28 = 0
          , dsc_sum_va_cst_dtl29 = 0
          , dsc_sum_va_cst_dtl30 = p_item_info.unit_cost

          , sum_slf_va_cst_dtl1 = 0
          , sum_slf_va_cst_dtl2 = 0
          , sum_slf_va_cst_dtl3 = 0
          , sum_slf_va_cst_dtl4 = 0
          , sum_slf_va_cst_dtl5 = 0
          , sum_slf_va_cst_dtl6 = 0
          , sum_slf_va_cst_dtl7 = 0
          , sum_slf_va_cst_dtl8 = 0
          , sum_slf_va_cst_dtl9 = 0
          , sum_slf_va_cst_dtl10 = 0
          , sum_slf_va_cst_dtl11 = 0
          , sum_slf_va_cst_dtl12 = 0
          , sum_slf_va_cst_dtl13 = 0
          , sum_slf_va_cst_dtl14 = 0
          , sum_slf_va_cst_dtl15 = 0
          , sum_slf_va_cst_dtl16 = 0
          , sum_slf_va_cst_dtl17 = 0
          , sum_slf_va_cst_dtl18 = 0
          , sum_slf_va_cst_dtl19 = 0
          , sum_slf_va_cst_dtl20 = 0
          , sum_slf_va_cst_dtl21 = 0
          , sum_slf_va_cst_dtl22 = 0
          , sum_slf_va_cst_dtl23 = 0
          , sum_slf_va_cst_dtl24 = p_item_info.unit_cost
          , sum_slf_va_cst_dtl25 = 0
          , sum_slf_va_cst_dtl26 = 0
          , sum_slf_va_cst_dtl27 = 0
          , sum_slf_va_cst_dtl28 = 0
          , sum_slf_va_cst_dtl29 = 0
          , sum_slf_va_cst_dtl30 = p_item_info.unit_cost

          , sum_sum_va_cst_dtl1 = 0
          , sum_sum_va_cst_dtl2 = 0
          , sum_sum_va_cst_dtl3 = 0
          , sum_sum_va_cst_dtl4 = 0
          , sum_sum_va_cst_dtl5 = 0
          , sum_sum_va_cst_dtl6 = 0
          , sum_sum_va_cst_dtl7 = 0
          , sum_sum_va_cst_dtl8 = 0
          , sum_sum_va_cst_dtl9 = 0
          , sum_sum_va_cst_dtl10 = 0
          , sum_sum_va_cst_dtl11 = 0
          , sum_sum_va_cst_dtl12 = 0
          , sum_sum_va_cst_dtl13 = 0
          , sum_sum_va_cst_dtl14 = 0
          , sum_sum_va_cst_dtl15 = 0
          , sum_sum_va_cst_dtl16 = 0
          , sum_sum_va_cst_dtl17 = 0
          , sum_sum_va_cst_dtl18 = 0
          , sum_sum_va_cst_dtl19 = 0
          , sum_sum_va_cst_dtl20 = 0
          , sum_sum_va_cst_dtl21 = 0
          , sum_sum_va_cst_dtl22 = 0
          , sum_sum_va_cst_dtl23 = 0
          , sum_sum_va_cst_dtl24 = p_item_info.unit_cost
          , sum_sum_va_cst_dtl25 = 0
          , sum_sum_va_cst_dtl26 = 0
          , sum_sum_va_cst_dtl27 = 0
          , sum_sum_va_cst_dtl28 = 0
          , sum_sum_va_cst_dtl29 = 0
          , sum_sum_va_cst_dtl30 = p_item_info.unit_cost

      WHERE
           ccn           = p_f104d.ccn
       AND bcr_type      = SUBSTR(p_f104d.bcr_type, 1, 1) || '01'
       AND item          = p_f104d.item
       AND revision      = p_f104d.revision
       AND bcr_alt       = p_f104d.bcr_alt
      ;

      p_f104d.mkt_slf_va_cst_dtl1 := 0;
      p_f104d.mkt_slf_va_cst_dtl2 := 0;
      p_f104d.mkt_slf_va_cst_dtl3 := 0;
      p_f104d.mkt_slf_va_cst_dtl4 := 0;
      p_f104d.mkt_slf_va_cst_dtl5 := 0;
      p_f104d.mkt_slf_va_cst_dtl6 := 0;
      p_f104d.mkt_slf_va_cst_dtl7 := 0;
      p_f104d.mkt_slf_va_cst_dtl8 := 0;
      p_f104d.mkt_slf_va_cst_dtl9 := 0;
      p_f104d.mkt_slf_va_cst_dtl10 := 0;
      p_f104d.mkt_slf_va_cst_dtl11 := 0;
      p_f104d.mkt_slf_va_cst_dtl12 := 0;
      p_f104d.mkt_slf_va_cst_dtl13 := 0;
      p_f104d.mkt_slf_va_cst_dtl14 := 0;
      p_f104d.mkt_slf_va_cst_dtl15 := 0;
      p_f104d.mkt_slf_va_cst_dtl16 := 0;
      p_f104d.mkt_slf_va_cst_dtl17 := 0;
      p_f104d.mkt_slf_va_cst_dtl18 := 0;
      p_f104d.mkt_slf_va_cst_dtl19 := 0;
      p_f104d.mkt_slf_va_cst_dtl20 := 0;
      p_f104d.mkt_slf_va_cst_dtl21 := 0;
      p_f104d.mkt_slf_va_cst_dtl22 := 0;
      p_f104d.mkt_slf_va_cst_dtl23 := 0;
      p_f104d.mkt_slf_va_cst_dtl24 := 0;
      p_f104d.mkt_slf_va_cst_dtl25 := 0;
      p_f104d.mkt_slf_va_cst_dtl26 := 0;
      p_f104d.mkt_slf_va_cst_dtl27 := 0;
      p_f104d.mkt_slf_va_cst_dtl28 := 0;
      p_f104d.mkt_slf_va_cst_dtl29 := 0;

    ELSE

      p_f104d.mkt_slf_va_cst_dtl1 := p_item_info.mkt_slf_va_cst_dtl1;
      p_f104d.mkt_slf_va_cst_dtl2 := p_item_info.mkt_slf_va_cst_dtl2;
      p_f104d.mkt_slf_va_cst_dtl3 := p_item_info.mkt_slf_va_cst_dtl3;
      p_f104d.mkt_slf_va_cst_dtl4 := p_item_info.mkt_slf_va_cst_dtl4;
      p_f104d.mkt_slf_va_cst_dtl5 := p_item_info.mkt_slf_va_cst_dtl5;
      p_f104d.mkt_slf_va_cst_dtl6 := p_item_info.mkt_slf_va_cst_dtl6;
      p_f104d.mkt_slf_va_cst_dtl7 := p_item_info.mkt_slf_va_cst_dtl7;
      p_f104d.mkt_slf_va_cst_dtl8 := p_item_info.mkt_slf_va_cst_dtl8;
      p_f104d.mkt_slf_va_cst_dtl9 := p_item_info.mkt_slf_va_cst_dtl9;
      p_f104d.mkt_slf_va_cst_dtl10 := p_item_info.mkt_slf_va_cst_dtl10;
      p_f104d.mkt_slf_va_cst_dtl11 := p_item_info.mkt_slf_va_cst_dtl11;
      p_f104d.mkt_slf_va_cst_dtl12 := p_item_info.mkt_slf_va_cst_dtl12;
      p_f104d.mkt_slf_va_cst_dtl13 := p_item_info.mkt_slf_va_cst_dtl13;
      p_f104d.mkt_slf_va_cst_dtl14 := p_item_info.mkt_slf_va_cst_dtl14;
      p_f104d.mkt_slf_va_cst_dtl15 := p_item_info.mkt_slf_va_cst_dtl15;
      p_f104d.mkt_slf_va_cst_dtl16 := p_item_info.mkt_slf_va_cst_dtl16;
      p_f104d.mkt_slf_va_cst_dtl17 := p_item_info.mkt_slf_va_cst_dtl17;
      p_f104d.mkt_slf_va_cst_dtl18 := p_item_info.mkt_slf_va_cst_dtl18;
      p_f104d.mkt_slf_va_cst_dtl19 := p_item_info.mkt_slf_va_cst_dtl19;
      p_f104d.mkt_slf_va_cst_dtl20 := p_item_info.mkt_slf_va_cst_dtl20;
      p_f104d.mkt_slf_va_cst_dtl21 := p_item_info.mkt_slf_va_cst_dtl21;
      p_f104d.mkt_slf_va_cst_dtl22 := p_item_info.mkt_slf_va_cst_dtl22;
      p_f104d.mkt_slf_va_cst_dtl23 := p_item_info.mkt_slf_va_cst_dtl23;
      p_f104d.mkt_slf_va_cst_dtl24 := p_item_info.mkt_slf_va_cst_dtl24;
      p_f104d.mkt_slf_va_cst_dtl25 := p_item_info.mkt_slf_va_cst_dtl25;
      p_f104d.mkt_slf_va_cst_dtl26 := p_item_info.mkt_slf_va_cst_dtl26;
      p_f104d.mkt_slf_va_cst_dtl27 := p_item_info.mkt_slf_va_cst_dtl27;
      p_f104d.mkt_slf_va_cst_dtl28 := p_item_info.mkt_slf_va_cst_dtl28;
      p_f104d.mkt_slf_va_cst_dtl29 := p_item_info.mkt_slf_va_cst_dtl29;

    END IF;


  END IF;

  p_f104d.mkt_cmp_va_cst_dtl1 := 0;
  p_f104d.mkt_cmp_va_cst_dtl2 := 0;
  p_f104d.mkt_cmp_va_cst_dtl3 := 0;
  p_f104d.mkt_cmp_va_cst_dtl4 := 0;
  p_f104d.mkt_cmp_va_cst_dtl5 := 0;
  p_f104d.mkt_cmp_va_cst_dtl6 := 0;
  p_f104d.mkt_cmp_va_cst_dtl7 := 0;
  p_f104d.mkt_cmp_va_cst_dtl8 := 0;
  p_f104d.mkt_cmp_va_cst_dtl9 := 0;
  p_f104d.mkt_cmp_va_cst_dtl10 := 0;
  p_f104d.mkt_cmp_va_cst_dtl11 := 0;
  p_f104d.mkt_cmp_va_cst_dtl12 := 0;
  p_f104d.mkt_cmp_va_cst_dtl13 := 0;
  p_f104d.mkt_cmp_va_cst_dtl14 := 0;
  p_f104d.mkt_cmp_va_cst_dtl15 := 0;
  p_f104d.mkt_cmp_va_cst_dtl16 := 0;
  p_f104d.mkt_cmp_va_cst_dtl17 := 0;
  p_f104d.mkt_cmp_va_cst_dtl18 := 0;
  p_f104d.mkt_cmp_va_cst_dtl19 := 0;
  p_f104d.mkt_cmp_va_cst_dtl20 := 0;
  p_f104d.mkt_cmp_va_cst_dtl21 := 0;
  p_f104d.mkt_cmp_va_cst_dtl22 := 0;
  p_f104d.mkt_cmp_va_cst_dtl23 := 0;
  p_f104d.mkt_cmp_va_cst_dtl24 := 0;
  p_f104d.mkt_cmp_va_cst_dtl25 := 0;
  p_f104d.mkt_cmp_va_cst_dtl26 := 0;
  p_f104d.mkt_cmp_va_cst_dtl27 := 0;
  p_f104d.mkt_cmp_va_cst_dtl28 := 0;
  p_f104d.mkt_cmp_va_cst_dtl29 := 0;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    p_f104d.dsc_slf_va_cst_dtl1 := 0;
    p_f104d.dsc_slf_va_cst_dtl2 := 0;
    p_f104d.dsc_slf_va_cst_dtl3 := 0;
    p_f104d.dsc_slf_va_cst_dtl4 := 0;
    p_f104d.dsc_slf_va_cst_dtl5 := 0;
    p_f104d.dsc_slf_va_cst_dtl6 := 0;
    p_f104d.dsc_slf_va_cst_dtl7 := 0;
    p_f104d.dsc_slf_va_cst_dtl8 := 0;
    p_f104d.dsc_slf_va_cst_dtl9 := 0;
    p_f104d.dsc_slf_va_cst_dtl10 := 0;
    p_f104d.dsc_slf_va_cst_dtl11 := 0;
    p_f104d.dsc_slf_va_cst_dtl12 := 0;
    p_f104d.dsc_slf_va_cst_dtl13 := 0;
    p_f104d.dsc_slf_va_cst_dtl14 := 0;
    p_f104d.dsc_slf_va_cst_dtl15 := 0;
    p_f104d.dsc_slf_va_cst_dtl16 := 0;
    p_f104d.dsc_slf_va_cst_dtl17 := 0;
    p_f104d.dsc_slf_va_cst_dtl18 := 0;
    p_f104d.dsc_slf_va_cst_dtl19 := 0;
    p_f104d.dsc_slf_va_cst_dtl20 := 0;
    p_f104d.dsc_slf_va_cst_dtl21 := 0;
    p_f104d.dsc_slf_va_cst_dtl22 := 0;
    p_f104d.dsc_slf_va_cst_dtl23 := 0;
    p_f104d.dsc_slf_va_cst_dtl24 := 0;
    p_f104d.dsc_slf_va_cst_dtl25 := 0;
    p_f104d.dsc_slf_va_cst_dtl26 := 0;
    p_f104d.dsc_slf_va_cst_dtl27 := 0;
    p_f104d.dsc_slf_va_cst_dtl28 := 0;
    p_f104d.dsc_slf_va_cst_dtl29 := 0;

  ELSE
    -- 品目が購入品の場合

    --[原価品目]は調達でメンテされている可能性があるので違いがある場合は[原価品目]を正とする
    --単価の登録しかないのですべてその他に振る
    IF    p_item_info.unit_cost <> p_item_info.self_va_cost1
       OR p_item_info.unit_cost <> p_item_info.sum_slf_va_cst_dtl30 THEN

      p_f104d.dsc_slf_va_cst_dtl1 := 0;
      p_f104d.dsc_slf_va_cst_dtl2 := 0;
      p_f104d.dsc_slf_va_cst_dtl3 := 0;
      p_f104d.dsc_slf_va_cst_dtl4 := 0;
      p_f104d.dsc_slf_va_cst_dtl5 := 0;
      p_f104d.dsc_slf_va_cst_dtl6 := 0;
      p_f104d.dsc_slf_va_cst_dtl7 := 0;
      p_f104d.dsc_slf_va_cst_dtl8 := 0;
      p_f104d.dsc_slf_va_cst_dtl9 := 0;
      p_f104d.dsc_slf_va_cst_dtl10 := 0;
      p_f104d.dsc_slf_va_cst_dtl11 := 0;
      p_f104d.dsc_slf_va_cst_dtl12 := 0;
      p_f104d.dsc_slf_va_cst_dtl13 := 0;
      p_f104d.dsc_slf_va_cst_dtl14 := 0;
      p_f104d.dsc_slf_va_cst_dtl15 := 0;
      p_f104d.dsc_slf_va_cst_dtl16 := 0;
      p_f104d.dsc_slf_va_cst_dtl17 := 0;
      p_f104d.dsc_slf_va_cst_dtl18 := 0;
      p_f104d.dsc_slf_va_cst_dtl19 := 0;
      p_f104d.dsc_slf_va_cst_dtl20 := 0;
      p_f104d.dsc_slf_va_cst_dtl21 := 0;
      p_f104d.dsc_slf_va_cst_dtl22 := 0;
      p_f104d.dsc_slf_va_cst_dtl23 := 0;
      p_f104d.dsc_slf_va_cst_dtl24 := p_item_info.unit_cost;
      p_f104d.dsc_slf_va_cst_dtl25 := 0;
      p_f104d.dsc_slf_va_cst_dtl26 := 0;
      p_f104d.dsc_slf_va_cst_dtl27 := 0;
      p_f104d.dsc_slf_va_cst_dtl28 := 0;
      p_f104d.dsc_slf_va_cst_dtl29 := 0;

    ELSE

      p_f104d.dsc_slf_va_cst_dtl1 := p_item_info.dsc_slf_va_cst_dtl1;
      p_f104d.dsc_slf_va_cst_dtl2 := p_item_info.dsc_slf_va_cst_dtl2;
      p_f104d.dsc_slf_va_cst_dtl3 := p_item_info.dsc_slf_va_cst_dtl3;
      p_f104d.dsc_slf_va_cst_dtl4 := p_item_info.dsc_slf_va_cst_dtl4;
      p_f104d.dsc_slf_va_cst_dtl5 := p_item_info.dsc_slf_va_cst_dtl5;
      p_f104d.dsc_slf_va_cst_dtl6 := p_item_info.dsc_slf_va_cst_dtl6;
      p_f104d.dsc_slf_va_cst_dtl7 := p_item_info.dsc_slf_va_cst_dtl7;
      p_f104d.dsc_slf_va_cst_dtl8 := p_item_info.dsc_slf_va_cst_dtl8;
      p_f104d.dsc_slf_va_cst_dtl9 := p_item_info.dsc_slf_va_cst_dtl9;
      p_f104d.dsc_slf_va_cst_dtl10 := p_item_info.dsc_slf_va_cst_dtl10;
      p_f104d.dsc_slf_va_cst_dtl11 := p_item_info.dsc_slf_va_cst_dtl11;
      p_f104d.dsc_slf_va_cst_dtl12 := p_item_info.dsc_slf_va_cst_dtl12;
      p_f104d.dsc_slf_va_cst_dtl13 := p_item_info.dsc_slf_va_cst_dtl13;
      p_f104d.dsc_slf_va_cst_dtl14 := p_item_info.dsc_slf_va_cst_dtl14;
      p_f104d.dsc_slf_va_cst_dtl15 := p_item_info.dsc_slf_va_cst_dtl15;
      p_f104d.dsc_slf_va_cst_dtl16 := p_item_info.dsc_slf_va_cst_dtl16;
      p_f104d.dsc_slf_va_cst_dtl17 := p_item_info.dsc_slf_va_cst_dtl17;
      p_f104d.dsc_slf_va_cst_dtl18 := p_item_info.dsc_slf_va_cst_dtl18;
      p_f104d.dsc_slf_va_cst_dtl19 := p_item_info.dsc_slf_va_cst_dtl19;
      p_f104d.dsc_slf_va_cst_dtl20 := p_item_info.dsc_slf_va_cst_dtl20;
      p_f104d.dsc_slf_va_cst_dtl21 := p_item_info.dsc_slf_va_cst_dtl21;
      p_f104d.dsc_slf_va_cst_dtl22 := p_item_info.dsc_slf_va_cst_dtl22;
      p_f104d.dsc_slf_va_cst_dtl23 := p_item_info.dsc_slf_va_cst_dtl23;
      p_f104d.dsc_slf_va_cst_dtl24 := p_item_info.dsc_slf_va_cst_dtl24;
      p_f104d.dsc_slf_va_cst_dtl25 := p_item_info.dsc_slf_va_cst_dtl25;
      p_f104d.dsc_slf_va_cst_dtl26 := p_item_info.dsc_slf_va_cst_dtl26;
      p_f104d.dsc_slf_va_cst_dtl27 := p_item_info.dsc_slf_va_cst_dtl27;
      p_f104d.dsc_slf_va_cst_dtl28 := p_item_info.dsc_slf_va_cst_dtl28;
      p_f104d.dsc_slf_va_cst_dtl29 := p_item_info.dsc_slf_va_cst_dtl29;

    END IF;

  END IF;

  p_f104d.dsc_cmp_va_cst_dtl1 := 0;
  p_f104d.dsc_cmp_va_cst_dtl2 := 0;
  p_f104d.dsc_cmp_va_cst_dtl3 := 0;
  p_f104d.dsc_cmp_va_cst_dtl4 := 0;
  p_f104d.dsc_cmp_va_cst_dtl5 := 0;
  p_f104d.dsc_cmp_va_cst_dtl6 := 0;
  p_f104d.dsc_cmp_va_cst_dtl7 := 0;
  p_f104d.dsc_cmp_va_cst_dtl8 := 0;
  p_f104d.dsc_cmp_va_cst_dtl9 := 0;
  p_f104d.dsc_cmp_va_cst_dtl10 := 0;
  p_f104d.dsc_cmp_va_cst_dtl11 := 0;
  p_f104d.dsc_cmp_va_cst_dtl12 := 0;
  p_f104d.dsc_cmp_va_cst_dtl13 := 0;
  p_f104d.dsc_cmp_va_cst_dtl14 := 0;
  p_f104d.dsc_cmp_va_cst_dtl15 := 0;
  p_f104d.dsc_cmp_va_cst_dtl16 := 0;
  p_f104d.dsc_cmp_va_cst_dtl17 := 0;
  p_f104d.dsc_cmp_va_cst_dtl18 := 0;
  p_f104d.dsc_cmp_va_cst_dtl19 := 0;
  p_f104d.dsc_cmp_va_cst_dtl20 := 0;
  p_f104d.dsc_cmp_va_cst_dtl21 := 0;
  p_f104d.dsc_cmp_va_cst_dtl22 := 0;
  p_f104d.dsc_cmp_va_cst_dtl23 := 0;
  p_f104d.dsc_cmp_va_cst_dtl24 := 0;
  p_f104d.dsc_cmp_va_cst_dtl25 := 0;
  p_f104d.dsc_cmp_va_cst_dtl26 := 0;
  p_f104d.dsc_cmp_va_cst_dtl27 := 0;
  p_f104d.dsc_cmp_va_cst_dtl28 := 0;
  p_f104d.dsc_cmp_va_cst_dtl29 := 0;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上エラー情報] 追加
  概要   : [標準原価積上エラー情報] を追加する。
  名前   : pr_add_f209d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info    : IN  品目情報レコード
    p_posting_date : IN  処理日
    p_f103d        : OUT [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_add_f209d(
  p_f209d         IN  c_f209d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f209d';

  -- [標準原価積上情報] に１レコード追加

  BEGIN

    INSERT INTO c_f209d (
                             ccn,
                             bcr_type,
                             item,
                             revision,
                             bcr_alt,
                             comp_item,
                             comp_revision,
                             message_id,
                             message,
                             user_alpha1,
                             user_alpha2,
                             user_alpha3,
                             user_num1,
                             user_num2,
                             user_num3,
                             user_date,
                             user_time,
                             lock_date,
                             lock_time,
                             insert_dtm,
                             insert_program,
                             insert_id,
                             update_dtm,
                             update_program,
                             update_id
                        )
              VALUES    (
                             p_f209d.ccn,
                             p_f209d.bcr_type,
                             p_f209d.item,
                             p_f209d.revision,
                             p_f209d.bcr_alt,
                             p_f209d.comp_item,
                             p_f209d.comp_revision,
                             p_f209d.message_id,
                             p_f209d.message,
                             c_glovia_null_string,
                             c_glovia_null_string,
                             c_glovia_null_string,
                             0,
                             0,
                             0,
                             NULL,
                             c_glovia_null_string,
                             SYSDATE,
                             TO_CHAR(SYSDATE, 'HH24MISS'),
                             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24MISS'),
                             c_program_name,
                             c_opr_bat,
                             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24MISS'),
                             c_program_name,
                             c_opr_bat
                        );

  EXCEPTION

    WHEN DUP_VAL_ON_INDEX THEN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
      '一意制約違反<' || p_f209d.item || '><' || p_f209d.revision || '><' || p_f209d.comp_item || '><' || p_f209d.comp_revision || '>' || p_f209d.message
       );

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f209d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 積上げ
  概要   : 下位構成品情報レコードから [標準原価積上情報] を積み上げる。
  名前   : pr_rollup_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_make               : IN  親品目製造品フラグ
    p_comp_info          : IN  下位構成品情報レコード
    p_parent_yeild_ratio : IN  親品目用原価歩留り
    p_comp_yeild_ratio   : IN  構成品用原価歩留り
    p_f103d     : I/O [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f103d(
  p_make               IN     item_ccn.make%TYPE,
  p_comp_info          IN     cu_bom%ROWTYPE,
  p_parent_yeild_ratio IN     NUMBER,
  p_comp_yeild_ratio   IN     NUMBER,
  p_f103d              IN OUT c_f103d%ROWTYPE)
IS

  v_save_active_proc    CHAR(30);               -- 実行中プロシジャ名退避領域
  v_f209d               c_f209d%ROWTYPE;          -- 標準原価積上エラー情報作成用


  --構成品のエラーチェック
  PROCEDURE pr_check_error IS

  BEGIN

    --下位構成品番の構成不正フラグがON
    IF p_comp_info.comp_irregular = c_glovia_yes THEN

      p_f103d.comp_irregular := c_glovia_yes;

      v_f209d.ccn           := p_f103d.ccn;
      v_f209d.bcr_type      := p_f103d.bcr_type;
      v_f209d.item          := p_f103d.item;
      v_f209d.revision      := p_f103d.revision;
      v_f209d.bcr_alt       := p_f103d.bcr_alt;
      v_f209d.comp_item     := p_comp_info.comp_item;
      v_f209d.comp_revision := p_comp_info.comp_rev;
      v_f209d.message_id    := c_message_e0270;
      v_f209d.message       := c_message_e0270_desc;

      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_e0270_desc);

      pr_add_f209d(v_f209d);

    END IF;

  END pr_check_error;

  -- 下位構成品付加価値に下位構成品の合計付加価値を加算
  PROCEDURE pr_add_sum_va_cost IS

  BEGIN

    -- 積上げ時のみエラーチェック
    pr_check_error;

    -- 下位構成品付加価値
    p_f103d.comp_va_cost1 := p_f103d.comp_va_cost1 + p_comp_info.sum_va_cost1 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost2 := p_f103d.comp_va_cost2 + p_comp_info.sum_va_cost2 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost3 := p_f103d.comp_va_cost3 + p_comp_info.sum_va_cost3 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost4 := p_f103d.comp_va_cost4 + p_comp_info.sum_va_cost4 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost5 := p_f103d.comp_va_cost5 + p_comp_info.sum_va_cost5 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost6 := p_f103d.comp_va_cost6 + p_comp_info.sum_va_cost6 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost7 := p_f103d.comp_va_cost7 + p_comp_info.sum_va_cost7 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost8 := p_f103d.comp_va_cost8 + p_comp_info.sum_va_cost8 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost9 := p_f103d.comp_va_cost9 + p_comp_info.sum_va_cost9 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost10 := p_f103d.comp_va_cost10 + p_comp_info.sum_va_cost10 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost11 := p_f103d.comp_va_cost11 + p_comp_info.sum_va_cost11 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost12 := p_f103d.comp_va_cost12 + p_comp_info.sum_va_cost12 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost13 := p_f103d.comp_va_cost13 + p_comp_info.sum_va_cost13 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost14 := p_f103d.comp_va_cost14 + p_comp_info.sum_va_cost14 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost15 := p_f103d.comp_va_cost15 + p_comp_info.sum_va_cost15 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost16 := p_f103d.comp_va_cost16 + p_comp_info.sum_va_cost16 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost17 := p_f103d.comp_va_cost17 + p_comp_info.sum_va_cost17 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost18 := p_f103d.comp_va_cost18 + p_comp_info.sum_va_cost18 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost19 := p_f103d.comp_va_cost19 + p_comp_info.sum_va_cost19 * 100 / p_comp_yeild_ratio;

  END pr_add_sum_va_cost;

  -- 自品番付加価値、下位構成品付加価値に下位構成品の
  -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
  PROCEDURE pr_add_self_and_comp_va_cost IS

  BEGIN

    -- 積上げ時のみエラーチェック
    pr_check_error;

    -- 自品番付加価値
    p_f103d.self_va_cost1 := p_f103d.self_va_cost1 + p_comp_info.self_va_cost1 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost2 := p_f103d.self_va_cost2 + p_comp_info.self_va_cost2 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost3 := p_f103d.self_va_cost3 + p_comp_info.self_va_cost3 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost4 := p_f103d.self_va_cost4 + p_comp_info.self_va_cost4 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost5 := p_f103d.self_va_cost5 + p_comp_info.self_va_cost5 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost6 := p_f103d.self_va_cost6 + p_comp_info.self_va_cost6 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost7 := p_f103d.self_va_cost7 + p_comp_info.self_va_cost7 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost8 := p_f103d.self_va_cost8 + p_comp_info.self_va_cost8 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost9 := p_f103d.self_va_cost9 + p_comp_info.self_va_cost9 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost10 := p_f103d.self_va_cost10 + p_comp_info.self_va_cost10 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost11 := p_f103d.self_va_cost11 + p_comp_info.self_va_cost11 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost12 := p_f103d.self_va_cost12 + p_comp_info.self_va_cost12 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost13 := p_f103d.self_va_cost13 + p_comp_info.self_va_cost13 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost14 := p_f103d.self_va_cost14 + p_comp_info.self_va_cost14 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost15 := p_f103d.self_va_cost15 + p_comp_info.self_va_cost15 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost16 := p_f103d.self_va_cost16 + p_comp_info.self_va_cost16 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost17 := p_f103d.self_va_cost17 + p_comp_info.self_va_cost17 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost18 := p_f103d.self_va_cost18 + p_comp_info.self_va_cost18 * 100 / p_comp_yeild_ratio;
    p_f103d.self_va_cost19 := p_f103d.self_va_cost19 + p_comp_info.self_va_cost19 * 100 / p_comp_yeild_ratio;
    -- 下位構成品付加価値
    p_f103d.comp_va_cost1 := p_f103d.comp_va_cost1 + p_comp_info.comp_va_cost1 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost2 := p_f103d.comp_va_cost2 + p_comp_info.comp_va_cost2 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost3 := p_f103d.comp_va_cost3 + p_comp_info.comp_va_cost3 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost4 := p_f103d.comp_va_cost4 + p_comp_info.comp_va_cost4 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost5 := p_f103d.comp_va_cost5 + p_comp_info.comp_va_cost5 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost6 := p_f103d.comp_va_cost6 + p_comp_info.comp_va_cost6 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost7 := p_f103d.comp_va_cost7 + p_comp_info.comp_va_cost7 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost8 := p_f103d.comp_va_cost8 + p_comp_info.comp_va_cost8 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost9 := p_f103d.comp_va_cost9 + p_comp_info.comp_va_cost9 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost10 := p_f103d.comp_va_cost10 + p_comp_info.comp_va_cost10 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost11 := p_f103d.comp_va_cost11 + p_comp_info.comp_va_cost11 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost12 := p_f103d.comp_va_cost12 + p_comp_info.comp_va_cost12 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost13 := p_f103d.comp_va_cost13 + p_comp_info.comp_va_cost13 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost14 := p_f103d.comp_va_cost14 + p_comp_info.comp_va_cost14 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost15 := p_f103d.comp_va_cost15 + p_comp_info.comp_va_cost15 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost16 := p_f103d.comp_va_cost16 + p_comp_info.comp_va_cost16 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost17 := p_f103d.comp_va_cost17 + p_comp_info.comp_va_cost17 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost18 := p_f103d.comp_va_cost18 + p_comp_info.comp_va_cost18 * 100 / p_comp_yeild_ratio;
    p_f103d.comp_va_cost19 := p_f103d.comp_va_cost19 + p_comp_info.comp_va_cost19 * 100 / p_comp_yeild_ratio;

  END pr_add_self_and_comp_va_cost;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_rollup_f103d';


  IF p_make = c_glovia_yes THEN
    -- 親品目が製造品の場合

    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合

      IF p_comp_info.comp_make = c_glovia_yes THEN
        -- 構成品が製造品の場合

-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
          IF  p_comp_info.error_ignore = c_glovia_null_string THEN
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定

        -- 下位構成品付加価値に下位構成品の合計付加価値を加算
               pr_add_sum_va_cost;

-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
          END IF;
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定


-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
--      ELSE
      ELSE
          IF  p_comp_info.error_ignore = c_glovia_null_string THEN
        -- 構成品が購入品の場合
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
        -- 構成品が購入品、かつエラー無視フラグ対象外の場合

        -- 自品番付加価値、下位構成品付加価値に下位構成品の
        -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
             pr_add_self_and_comp_va_cost;

-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
          END IF;
-- 2015/08/03 Update Y.KAWA エラー無視フラグは積み上げ対象外設定
      END IF;

    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値、下位構成品付加価値に下位構成品の
      -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
      pr_add_self_and_comp_va_cost;

    END IF;

  ELSE
    -- 親品目が購入品の場合

    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合

      IF p_comp_info.comp_mat_supply = c_glovia_yes
          AND p_comp_info.comp_ven_payment = c_glovia_null_string
      THEN
        -- 構成品が仕入先無償支給の場合

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '★★★親が購入品で子が無償支給★★★');
END IF;

        -- 下位構成品付加価値に下位構成品の合計付加価値を加算
        pr_add_sum_va_cost;

      END IF;

--  2015/07/31 UPDATE Start  Y.KAWA 購入品の下位構成品がダミー品で0円のものは対象外とする。
--
--    ELSE

      ELSE IF (
                (p_comp_info.sum_va_cost1 + p_comp_info.sum_va_cost4 + p_comp_info.sum_va_cost12   ) > 0
               )
             THEN

--  2015/07/31 UPDATE End  Y.KAWA 購入品の下位構成品がダミー品で0円のものは対象外とする。
--
      -- 構成品がダミー品の場合

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '★★★親が購入品で子がダミー★★★');
END IF;

        -- 下位構成品付加価値に下位構成品の合計付加価値を加算
        pr_add_sum_va_cost;

--  2015/07/31 UPDATE Start  Y.KAWA 購入品の下位構成品がダミー品で0円のものは対象外とする。
         END IF;
--  2015/07/31 UPDATE End    Y.KAWA 購入品の下位構成品がダミー品で0円のものは対象外とする。
--

    END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_rollup_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 積上げ
  概要   : 下位構成品情報レコードから [標準原価積上情報（内訳）] を積み上げる。
  名前   : pr_rollup_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_make               : IN  親品目製造品フラグ
    p_comp_info          : IN  下位構成品情報レコード
    p_parent_yeild_ratio : IN  親品目用原価歩留り
    p_comp_yeild_ratio   : IN  構成品用原価歩留り
    p_f104d              : I/O [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f104d(
  p_make               IN     item_ccn.make%TYPE,
  p_comp_info          IN     cu_bom%ROWTYPE,
  p_parent_yeild_ratio IN     NUMBER,
  p_comp_yeild_ratio   IN     NUMBER,
  p_f104d              IN OUT c_f104d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
  PROCEDURE pr_add_sum_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_sum_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_sum_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_sum_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_sum_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_sum_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_sum_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_sum_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_sum_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_sum_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_sum_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_sum_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_sum_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_sum_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_sum_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_sum_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_sum_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_sum_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_sum_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_sum_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_sum_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_sum_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_sum_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_sum_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_sum_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_sum_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_sum_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_sum_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_sum_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_sum_va_cst_dtl29 * 100 / p_comp_yeild_ratio;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_cmp_va_cst_dtl1 := p_f104d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_sum_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl2 := p_f104d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_sum_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl3 := p_f104d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_sum_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl4 := p_f104d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_sum_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl5 := p_f104d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_sum_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl6 := p_f104d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_sum_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl7 := p_f104d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_sum_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl8 := p_f104d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_sum_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl9 := p_f104d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_sum_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl10 := p_f104d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_sum_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl11 := p_f104d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_sum_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl12 := p_f104d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_sum_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl13 := p_f104d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_sum_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl14 := p_f104d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_sum_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl15 := p_f104d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_sum_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl16 := p_f104d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_sum_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl17 := p_f104d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_sum_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl18 := p_f104d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_sum_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl19 := p_f104d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_sum_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl20 := p_f104d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_sum_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl21 := p_f104d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_sum_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl22 := p_f104d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_sum_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl23 := p_f104d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_sum_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl24 := p_f104d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_sum_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl25 := p_f104d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_sum_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl26 := p_f104d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_sum_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl27 := p_f104d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_sum_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl28 := p_f104d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_sum_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl29 := p_f104d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_sum_va_cst_dtl29 * 100 / p_comp_yeild_ratio;

  END pr_add_sum_va_cst_dtl;

  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
  PROCEDURE pr_add_slf_and_cmp_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分自品番付加価値原価内訳(1-29)
    p_f104d.mkt_slf_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 + p_comp_info.mkt_slf_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 + p_comp_info.mkt_slf_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 + p_comp_info.mkt_slf_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 + p_comp_info.mkt_slf_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 + p_comp_info.mkt_slf_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 + p_comp_info.mkt_slf_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 + p_comp_info.mkt_slf_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 + p_comp_info.mkt_slf_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 + p_comp_info.mkt_slf_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 + p_comp_info.mkt_slf_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 + p_comp_info.mkt_slf_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 + p_comp_info.mkt_slf_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 + p_comp_info.mkt_slf_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 + p_comp_info.mkt_slf_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 + p_comp_info.mkt_slf_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 + p_comp_info.mkt_slf_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 + p_comp_info.mkt_slf_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 + p_comp_info.mkt_slf_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 + p_comp_info.mkt_slf_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 + p_comp_info.mkt_slf_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 + p_comp_info.mkt_slf_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 + p_comp_info.mkt_slf_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 + p_comp_info.mkt_slf_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 + p_comp_info.mkt_slf_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 + p_comp_info.mkt_slf_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 + p_comp_info.mkt_slf_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 + p_comp_info.mkt_slf_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 + p_comp_info.mkt_slf_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 + p_comp_info.mkt_slf_va_cst_dtl29 * 100 / p_comp_yeild_ratio;
    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_cmp_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_cmp_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_cmp_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_cmp_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_cmp_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_cmp_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_cmp_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_cmp_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_cmp_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_cmp_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_cmp_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_cmp_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_cmp_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_cmp_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_cmp_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_cmp_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_cmp_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_cmp_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_cmp_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_cmp_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_cmp_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_cmp_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_cmp_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_cmp_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_cmp_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_cmp_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_cmp_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_cmp_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_cmp_va_cst_dtl29 * 100 / p_comp_yeild_ratio;
    -- 調達努力可能分自品番付加価値原価内訳(1-29)
    p_f104d.dsc_slf_va_cst_dtl1 := p_f104d.dsc_slf_va_cst_dtl1 + p_comp_info.dsc_slf_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl2 := p_f104d.dsc_slf_va_cst_dtl2 + p_comp_info.dsc_slf_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl3 := p_f104d.dsc_slf_va_cst_dtl3 + p_comp_info.dsc_slf_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl4 := p_f104d.dsc_slf_va_cst_dtl4 + p_comp_info.dsc_slf_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl5 := p_f104d.dsc_slf_va_cst_dtl5 + p_comp_info.dsc_slf_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl6 := p_f104d.dsc_slf_va_cst_dtl6 + p_comp_info.dsc_slf_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl7 := p_f104d.dsc_slf_va_cst_dtl7 + p_comp_info.dsc_slf_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl8 := p_f104d.dsc_slf_va_cst_dtl8 + p_comp_info.dsc_slf_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl9 := p_f104d.dsc_slf_va_cst_dtl9 + p_comp_info.dsc_slf_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl10 := p_f104d.dsc_slf_va_cst_dtl10 + p_comp_info.dsc_slf_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl11 := p_f104d.dsc_slf_va_cst_dtl11 + p_comp_info.dsc_slf_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl12 := p_f104d.dsc_slf_va_cst_dtl12 + p_comp_info.dsc_slf_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl13 := p_f104d.dsc_slf_va_cst_dtl13 + p_comp_info.dsc_slf_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl14 := p_f104d.dsc_slf_va_cst_dtl14 + p_comp_info.dsc_slf_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl15 := p_f104d.dsc_slf_va_cst_dtl15 + p_comp_info.dsc_slf_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl16 := p_f104d.dsc_slf_va_cst_dtl16 + p_comp_info.dsc_slf_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl17 := p_f104d.dsc_slf_va_cst_dtl17 + p_comp_info.dsc_slf_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl18 := p_f104d.dsc_slf_va_cst_dtl18 + p_comp_info.dsc_slf_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl19 := p_f104d.dsc_slf_va_cst_dtl19 + p_comp_info.dsc_slf_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl20 := p_f104d.dsc_slf_va_cst_dtl20 + p_comp_info.dsc_slf_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl21 := p_f104d.dsc_slf_va_cst_dtl21 + p_comp_info.dsc_slf_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl22 := p_f104d.dsc_slf_va_cst_dtl22 + p_comp_info.dsc_slf_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl23 := p_f104d.dsc_slf_va_cst_dtl23 + p_comp_info.dsc_slf_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 + p_comp_info.dsc_slf_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl25 := p_f104d.dsc_slf_va_cst_dtl25 + p_comp_info.dsc_slf_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl26 := p_f104d.dsc_slf_va_cst_dtl26 + p_comp_info.dsc_slf_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl27 := p_f104d.dsc_slf_va_cst_dtl27 + p_comp_info.dsc_slf_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl28 := p_f104d.dsc_slf_va_cst_dtl28 + p_comp_info.dsc_slf_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl29 := p_f104d.dsc_slf_va_cst_dtl29 + p_comp_info.dsc_slf_va_cst_dtl29 * 100 / p_comp_yeild_ratio;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_cmp_va_cst_dtl1 := p_f104d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_cmp_va_cst_dtl1 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl2 := p_f104d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_cmp_va_cst_dtl2 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl3 := p_f104d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_cmp_va_cst_dtl3 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl4 := p_f104d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_cmp_va_cst_dtl4 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl5 := p_f104d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_cmp_va_cst_dtl5 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl6 := p_f104d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_cmp_va_cst_dtl6 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl7 := p_f104d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_cmp_va_cst_dtl7 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl8 := p_f104d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_cmp_va_cst_dtl8 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl9 := p_f104d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_cmp_va_cst_dtl9 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl10 := p_f104d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_cmp_va_cst_dtl10 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl11 := p_f104d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_cmp_va_cst_dtl11 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl12 := p_f104d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_cmp_va_cst_dtl12 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl13 := p_f104d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_cmp_va_cst_dtl13 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl14 := p_f104d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_cmp_va_cst_dtl14 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl15 := p_f104d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_cmp_va_cst_dtl15 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl16 := p_f104d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_cmp_va_cst_dtl16 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl17 := p_f104d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_cmp_va_cst_dtl17 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl18 := p_f104d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_cmp_va_cst_dtl18 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl19 := p_f104d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_cmp_va_cst_dtl19 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl20 := p_f104d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_cmp_va_cst_dtl20 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl21 := p_f104d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_cmp_va_cst_dtl21 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl22 := p_f104d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_cmp_va_cst_dtl22 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl23 := p_f104d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_cmp_va_cst_dtl23 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl24 := p_f104d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_cmp_va_cst_dtl24 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl25 := p_f104d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_cmp_va_cst_dtl25 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl26 := p_f104d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_cmp_va_cst_dtl26 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl27 := p_f104d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_cmp_va_cst_dtl27 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl28 := p_f104d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_cmp_va_cst_dtl28 * 100 / p_comp_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl29 := p_f104d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_cmp_va_cst_dtl29 * 100 / p_comp_yeild_ratio;

  END pr_add_slf_and_cmp_va_cst_dtl;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_rollup_f104d';

  IF p_make = c_glovia_yes THEN
    -- 親品目が製造品の場合

    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合

      IF p_comp_info.comp_make = c_glovia_yes THEN
        -- 構成品が製造品の場合

        -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
        pr_add_sum_va_cst_dtl;

      ELSE
        -- 構成品が購入品の場合

        -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
        -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
        pr_add_slf_and_cmp_va_cst_dtl;

      END IF;

    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
      pr_add_slf_and_cmp_va_cst_dtl;

    END IF;

  ELSE
    -- 親品目が購入品の場合

    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合

      IF p_comp_info.comp_mat_supply = c_glovia_yes
          AND p_comp_info.comp_ven_payment = c_glovia_null_string
      THEN
        -- 構成品が仕入先無償支給の場合

        -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
        pr_add_sum_va_cst_dtl;

      END IF;

    ELSE
      -- 構成品がダミー品の場合

        -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
        pr_add_sum_va_cst_dtl;

    END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_rollup_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 歩留り反映
  概要   : [標準原価積上情報] に歩留りを反映させる。
  名前   : pr_budomari_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_parent_yeild_ratio : IN  親品目用原価歩留り
    p_f103d     : I/O [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_budomari_f103d(
  p_parent_yeild_ratio IN     NUMBER,
  p_f103d              IN OUT c_f103d%ROWTYPE)
IS

  v_save_active_proc    CHAR(30);               -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budomari_f103d';

    -- 自品番付加価値
    p_f103d.self_va_cost1 := p_f103d.self_va_cost1 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost2 := p_f103d.self_va_cost2 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost3 := p_f103d.self_va_cost3 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost4 := p_f103d.self_va_cost4 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost5 := p_f103d.self_va_cost5 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost6 := p_f103d.self_va_cost6 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost7 := p_f103d.self_va_cost7 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost8 := p_f103d.self_va_cost8 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost9 := p_f103d.self_va_cost9 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost10 := p_f103d.self_va_cost10 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost11 := p_f103d.self_va_cost11 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost12 := p_f103d.self_va_cost12 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost13 := p_f103d.self_va_cost13 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost14 := p_f103d.self_va_cost14 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost15 := p_f103d.self_va_cost15 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost16 := p_f103d.self_va_cost16 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost17 := p_f103d.self_va_cost17 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost18 := p_f103d.self_va_cost18 * 100 / p_parent_yeild_ratio;
    p_f103d.self_va_cost19 := p_f103d.self_va_cost19 * 100 / p_parent_yeild_ratio;
    -- 下位構成品付加価値
    p_f103d.comp_va_cost1 := p_f103d.comp_va_cost1 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost2 := p_f103d.comp_va_cost2 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost3 := p_f103d.comp_va_cost3 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost4 := p_f103d.comp_va_cost4 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost5 := p_f103d.comp_va_cost5 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost6 := p_f103d.comp_va_cost6 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost7 := p_f103d.comp_va_cost7 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost8 := p_f103d.comp_va_cost8 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost9 := p_f103d.comp_va_cost9 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost10 := p_f103d.comp_va_cost10 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost11 := p_f103d.comp_va_cost11 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost12 := p_f103d.comp_va_cost12 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost13 := p_f103d.comp_va_cost13 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost14 := p_f103d.comp_va_cost14 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost15 := p_f103d.comp_va_cost15 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost16 := p_f103d.comp_va_cost16 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost17 := p_f103d.comp_va_cost17 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost18 := p_f103d.comp_va_cost18 * 100 / p_parent_yeild_ratio;
    p_f103d.comp_va_cost19 := p_f103d.comp_va_cost19 * 100 / p_parent_yeild_ratio;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_budomari_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 歩留り反映
  概要   : [標準原価積上情報（内訳）] に歩留りを反映させる。
  名前   : pr_budomari_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_parent_yeild_ratio : IN  親品目用原価歩留り
    p_f104d              : I/O [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_budomari_f104d(
  p_parent_yeild_ratio IN     NUMBER,
  p_f104d              IN OUT c_f104d%ROWTYPE)
IS

  v_save_active_proc    CHAR(30);               -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budomari_f104d';

    -- 変動相場見合分自品番付加価値原価内訳(1-29)
    p_f104d.mkt_slf_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_slf_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 * 100 / p_parent_yeild_ratio;
    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 * 100 / p_parent_yeild_ratio;
    p_f104d.mkt_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 * 100 / p_parent_yeild_ratio;
    -- 調達努力可能分自品番付加価値原価内訳(1-29)
    p_f104d.dsc_slf_va_cst_dtl1 := p_f104d.dsc_slf_va_cst_dtl1 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl2 := p_f104d.dsc_slf_va_cst_dtl2 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl3 := p_f104d.dsc_slf_va_cst_dtl3 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl4 := p_f104d.dsc_slf_va_cst_dtl4 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl5 := p_f104d.dsc_slf_va_cst_dtl5 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl6 := p_f104d.dsc_slf_va_cst_dtl6 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl7 := p_f104d.dsc_slf_va_cst_dtl7 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl8 := p_f104d.dsc_slf_va_cst_dtl8 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl9 := p_f104d.dsc_slf_va_cst_dtl9 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl10 := p_f104d.dsc_slf_va_cst_dtl10 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl11 := p_f104d.dsc_slf_va_cst_dtl11 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl12 := p_f104d.dsc_slf_va_cst_dtl12 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl13 := p_f104d.dsc_slf_va_cst_dtl13 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl14 := p_f104d.dsc_slf_va_cst_dtl14 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl15 := p_f104d.dsc_slf_va_cst_dtl15 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl16 := p_f104d.dsc_slf_va_cst_dtl16 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl17 := p_f104d.dsc_slf_va_cst_dtl17 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl18 := p_f104d.dsc_slf_va_cst_dtl18 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl19 := p_f104d.dsc_slf_va_cst_dtl19 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl20 := p_f104d.dsc_slf_va_cst_dtl20 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl21 := p_f104d.dsc_slf_va_cst_dtl21 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl22 := p_f104d.dsc_slf_va_cst_dtl22 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl23 := p_f104d.dsc_slf_va_cst_dtl23 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl25 := p_f104d.dsc_slf_va_cst_dtl25 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl26 := p_f104d.dsc_slf_va_cst_dtl26 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl27 := p_f104d.dsc_slf_va_cst_dtl27 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl28 := p_f104d.dsc_slf_va_cst_dtl28 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_slf_va_cst_dtl29 := p_f104d.dsc_slf_va_cst_dtl29 * 100 / p_parent_yeild_ratio;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_cmp_va_cst_dtl1 := p_f104d.dsc_cmp_va_cst_dtl1 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl2 := p_f104d.dsc_cmp_va_cst_dtl2 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl3 := p_f104d.dsc_cmp_va_cst_dtl3 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl4 := p_f104d.dsc_cmp_va_cst_dtl4 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl5 := p_f104d.dsc_cmp_va_cst_dtl5 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl6 := p_f104d.dsc_cmp_va_cst_dtl6 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl7 := p_f104d.dsc_cmp_va_cst_dtl7 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl8 := p_f104d.dsc_cmp_va_cst_dtl8 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl9 := p_f104d.dsc_cmp_va_cst_dtl9 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl10 := p_f104d.dsc_cmp_va_cst_dtl10 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl11 := p_f104d.dsc_cmp_va_cst_dtl11 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl12 := p_f104d.dsc_cmp_va_cst_dtl12 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl13 := p_f104d.dsc_cmp_va_cst_dtl13 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl14 := p_f104d.dsc_cmp_va_cst_dtl14 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl15 := p_f104d.dsc_cmp_va_cst_dtl15 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl16 := p_f104d.dsc_cmp_va_cst_dtl16 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl17 := p_f104d.dsc_cmp_va_cst_dtl17 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl18 := p_f104d.dsc_cmp_va_cst_dtl18 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl19 := p_f104d.dsc_cmp_va_cst_dtl19 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl20 := p_f104d.dsc_cmp_va_cst_dtl20 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl21 := p_f104d.dsc_cmp_va_cst_dtl21 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl22 := p_f104d.dsc_cmp_va_cst_dtl22 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl23 := p_f104d.dsc_cmp_va_cst_dtl23 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl24 := p_f104d.dsc_cmp_va_cst_dtl24 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl25 := p_f104d.dsc_cmp_va_cst_dtl25 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl26 := p_f104d.dsc_cmp_va_cst_dtl26 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl27 := p_f104d.dsc_cmp_va_cst_dtl27 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl28 := p_f104d.dsc_cmp_va_cst_dtl28 * 100 / p_parent_yeild_ratio;
    p_f104d.dsc_cmp_va_cst_dtl29 := p_f104d.dsc_cmp_va_cst_dtl29 * 100 / p_parent_yeild_ratio;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_budomari_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 合計値算出
  概要   : [標準原価積上情報] の各種合計値を算出をする。
  名前   : pr_sumup_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f103d : I/O [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_sumup_f103d(p_f103d         IN OUT c_f103d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_sumup_f103d';

  --親品目の歩留り反映

  p_f103d.self_va_cost20 := p_f103d.self_va_cost1 + p_f103d.self_va_cost2 +
      p_f103d.self_va_cost3 + p_f103d.self_va_cost4 + p_f103d.self_va_cost5 +
      p_f103d.self_va_cost6 + p_f103d.self_va_cost7 + p_f103d.self_va_cost8 +
      p_f103d.self_va_cost9 + p_f103d.self_va_cost10 + p_f103d.self_va_cost11 +
      p_f103d.self_va_cost12 + p_f103d.self_va_cost13 + p_f103d.self_va_cost14 +
      p_f103d.self_va_cost15 + p_f103d.self_va_cost16 + p_f103d.self_va_cost17 +
      p_f103d.self_va_cost18 + p_f103d.self_va_cost19;

  p_f103d.comp_va_cost20 := p_f103d.comp_va_cost1 + p_f103d.comp_va_cost2 +
      p_f103d.comp_va_cost3 + p_f103d.comp_va_cost4 + p_f103d.comp_va_cost5 +
      p_f103d.comp_va_cost6 + p_f103d.comp_va_cost7 + p_f103d.comp_va_cost8 +
      p_f103d.comp_va_cost9 + p_f103d.comp_va_cost10 + p_f103d.comp_va_cost11 +
      p_f103d.comp_va_cost12 + p_f103d.comp_va_cost13 + p_f103d.comp_va_cost14 +
      p_f103d.comp_va_cost15 + p_f103d.comp_va_cost16 + p_f103d.comp_va_cost17 +
      p_f103d.comp_va_cost18 + p_f103d.comp_va_cost19;

  p_f103d.sum_va_cost1 := p_f103d.self_va_cost1 + p_f103d.comp_va_cost1;
  p_f103d.sum_va_cost2 := p_f103d.self_va_cost2 + p_f103d.comp_va_cost2;
  p_f103d.sum_va_cost3 := p_f103d.self_va_cost3 + p_f103d.comp_va_cost3;
  p_f103d.sum_va_cost4 := p_f103d.self_va_cost4 + p_f103d.comp_va_cost4;
  p_f103d.sum_va_cost5 := p_f103d.self_va_cost5 + p_f103d.comp_va_cost5;
  p_f103d.sum_va_cost6 := p_f103d.self_va_cost6 + p_f103d.comp_va_cost6;
  p_f103d.sum_va_cost7 := p_f103d.self_va_cost7 + p_f103d.comp_va_cost7;
  p_f103d.sum_va_cost8 := p_f103d.self_va_cost8 + p_f103d.comp_va_cost8;
  p_f103d.sum_va_cost9 := p_f103d.self_va_cost9 + p_f103d.comp_va_cost9;
  p_f103d.sum_va_cost10 := p_f103d.self_va_cost10 + p_f103d.comp_va_cost10;
  p_f103d.sum_va_cost11 := p_f103d.self_va_cost11 + p_f103d.comp_va_cost11;
  p_f103d.sum_va_cost12 := p_f103d.self_va_cost12 + p_f103d.comp_va_cost12;
  p_f103d.sum_va_cost13 := p_f103d.self_va_cost13 + p_f103d.comp_va_cost13;
  p_f103d.sum_va_cost14 := p_f103d.self_va_cost14 + p_f103d.comp_va_cost14;
  p_f103d.sum_va_cost15 := p_f103d.self_va_cost15 + p_f103d.comp_va_cost15;
  p_f103d.sum_va_cost16 := p_f103d.self_va_cost16 + p_f103d.comp_va_cost16;
  p_f103d.sum_va_cost17 := p_f103d.self_va_cost17 + p_f103d.comp_va_cost17;
  p_f103d.sum_va_cost18 := p_f103d.self_va_cost18 + p_f103d.comp_va_cost18;
  p_f103d.sum_va_cost19 := p_f103d.self_va_cost19 + p_f103d.comp_va_cost19;

  p_f103d.sum_va_cost20 := p_f103d.sum_va_cost1 +
      p_f103d.sum_va_cost2 + p_f103d.sum_va_cost3 +
      p_f103d.sum_va_cost4 + p_f103d.sum_va_cost5 +
      p_f103d.sum_va_cost6 + p_f103d.sum_va_cost7 +
      p_f103d.sum_va_cost8 + p_f103d.sum_va_cost9 +
      p_f103d.sum_va_cost10 + p_f103d.sum_va_cost11 +
      p_f103d.sum_va_cost12 + p_f103d.sum_va_cost13 +
      p_f103d.sum_va_cost14 + p_f103d.sum_va_cost15 +
      p_f103d.sum_va_cost16 + p_f103d.sum_va_cost17 +
      p_f103d.sum_va_cost18 + p_f103d.sum_va_cost19;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_sumup_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 各値補正
  概要   : [標準原価積上情報] の各種値を実際の値に補正
  名前   : pr_edit_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info    : IN  品目情報レコード
    p_f103d        : I/O [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_edit_f103d(p_item_info     IN     cu_item_ccn%ROWTYPE,
                        p_f103d         IN OUT c_f103d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_edit_f103d';

  p_f103d.self_va_cost1 := p_f103d.self_va_cost1 + (p_item_info.target_va_cost1 - p_f103d.sum_va_cost1);
  p_f103d.self_va_cost2 := p_f103d.self_va_cost2 + (p_item_info.target_va_cost2 - p_f103d.sum_va_cost2);
  p_f103d.self_va_cost3 := p_f103d.self_va_cost3 + (p_item_info.target_va_cost3 - p_f103d.sum_va_cost3);
  p_f103d.self_va_cost4 := p_f103d.self_va_cost4 + (p_item_info.target_va_cost4 - p_f103d.sum_va_cost4);
  p_f103d.self_va_cost5 := p_f103d.self_va_cost5 + (p_item_info.target_va_cost5 - p_f103d.sum_va_cost5);
  p_f103d.self_va_cost6 := p_f103d.self_va_cost6 + (p_item_info.target_va_cost6 - p_f103d.sum_va_cost6);
  p_f103d.self_va_cost7 := p_f103d.self_va_cost7 + (p_item_info.target_va_cost7 - p_f103d.sum_va_cost7);
  p_f103d.self_va_cost8 := p_f103d.self_va_cost8 + (p_item_info.target_va_cost8 - p_f103d.sum_va_cost8);
  p_f103d.self_va_cost9 := p_f103d.self_va_cost9 + (p_item_info.target_va_cost9 - p_f103d.sum_va_cost9);
  p_f103d.self_va_cost10 := p_f103d.self_va_cost10 + (p_item_info.target_va_cost10 - p_f103d.sum_va_cost10);
  p_f103d.self_va_cost11 := p_f103d.self_va_cost11 + (p_item_info.target_va_cost11 - p_f103d.sum_va_cost11);
  p_f103d.self_va_cost12 := p_f103d.self_va_cost12 + (p_item_info.target_va_cost12 - p_f103d.sum_va_cost12);
  p_f103d.self_va_cost13 := p_f103d.self_va_cost13 + (p_item_info.target_va_cost13 - p_f103d.sum_va_cost13);
  p_f103d.self_va_cost14 := p_f103d.self_va_cost14 + (p_item_info.target_va_cost14 - p_f103d.sum_va_cost14);
  p_f103d.self_va_cost15 := p_f103d.self_va_cost15 + (p_item_info.target_va_cost15 - p_f103d.sum_va_cost15);
  p_f103d.self_va_cost16 := p_f103d.self_va_cost16 + (p_item_info.target_va_cost16 - p_f103d.sum_va_cost16);
  p_f103d.self_va_cost17 := p_f103d.self_va_cost17 + (p_item_info.target_va_cost17 - p_f103d.sum_va_cost17);
  p_f103d.self_va_cost18 := p_f103d.self_va_cost18 + (p_item_info.target_va_cost18 - p_f103d.sum_va_cost18);
  p_f103d.self_va_cost19 := p_f103d.self_va_cost19 + (p_item_info.target_va_cost19 - p_f103d.sum_va_cost19);
  p_f103d.self_va_cost20 := p_f103d.self_va_cost20 + (p_item_info.target_va_cost20 - p_f103d.sum_va_cost20);

  p_f103d.sum_va_cost1 := p_item_info.target_va_cost1;
  p_f103d.sum_va_cost2 := p_item_info.target_va_cost2;
  p_f103d.sum_va_cost3 := p_item_info.target_va_cost3;
  p_f103d.sum_va_cost4 := p_item_info.target_va_cost4;
  p_f103d.sum_va_cost5 := p_item_info.target_va_cost5;
  p_f103d.sum_va_cost6 := p_item_info.target_va_cost6;
  p_f103d.sum_va_cost7 := p_item_info.target_va_cost7;
  p_f103d.sum_va_cost8 := p_item_info.target_va_cost8;
  p_f103d.sum_va_cost9 := p_item_info.target_va_cost9;
  p_f103d.sum_va_cost10 := p_item_info.target_va_cost10;
  p_f103d.sum_va_cost11 := p_item_info.target_va_cost11;
  p_f103d.sum_va_cost12 := p_item_info.target_va_cost12;
  p_f103d.sum_va_cost13 := p_item_info.target_va_cost13;
  p_f103d.sum_va_cost14 := p_item_info.target_va_cost14;
  p_f103d.sum_va_cost15 := p_item_info.target_va_cost15;
  p_f103d.sum_va_cost16 := p_item_info.target_va_cost16;
  p_f103d.sum_va_cost17 := p_item_info.target_va_cost17;
  p_f103d.sum_va_cost18 := p_item_info.target_va_cost18;
  p_f103d.sum_va_cost19 := p_item_info.target_va_cost19;
  p_f103d.sum_va_cost20 := p_item_info.target_va_cost20;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_edit_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 合計値算出
  概要   : [標準原価積上情報（内訳）] の各種合計値を算出をする。
  名前   : pr_sumup_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f104d : I/O [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_sumup_f104d(p_f104d IN OUT c_f104d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_sumup_f104d';

  p_f104d.mkt_slf_va_cst_dtl30 := p_f104d.mkt_slf_va_cst_dtl1 +
      p_f104d.mkt_slf_va_cst_dtl2 + p_f104d.mkt_slf_va_cst_dtl3 +
      p_f104d.mkt_slf_va_cst_dtl4 + p_f104d.mkt_slf_va_cst_dtl5 +
      p_f104d.mkt_slf_va_cst_dtl6 + p_f104d.mkt_slf_va_cst_dtl7 +
      p_f104d.mkt_slf_va_cst_dtl8 + p_f104d.mkt_slf_va_cst_dtl9 +
      p_f104d.mkt_slf_va_cst_dtl10 + p_f104d.mkt_slf_va_cst_dtl11 +
      p_f104d.mkt_slf_va_cst_dtl12 + p_f104d.mkt_slf_va_cst_dtl13 +
      p_f104d.mkt_slf_va_cst_dtl14 + p_f104d.mkt_slf_va_cst_dtl15 +
      p_f104d.mkt_slf_va_cst_dtl16 + p_f104d.mkt_slf_va_cst_dtl17 +
      p_f104d.mkt_slf_va_cst_dtl18 + p_f104d.mkt_slf_va_cst_dtl19 +
      p_f104d.mkt_slf_va_cst_dtl20 + p_f104d.mkt_slf_va_cst_dtl21 +
      p_f104d.mkt_slf_va_cst_dtl22 + p_f104d.mkt_slf_va_cst_dtl23 +
      p_f104d.mkt_slf_va_cst_dtl24 + p_f104d.mkt_slf_va_cst_dtl25 +
      p_f104d.mkt_slf_va_cst_dtl26 + p_f104d.mkt_slf_va_cst_dtl27 +
      p_f104d.mkt_slf_va_cst_dtl28 + p_f104d.mkt_slf_va_cst_dtl29;

  p_f104d.mkt_cmp_va_cst_dtl30 := p_f104d.mkt_cmp_va_cst_dtl1 +
      p_f104d.mkt_cmp_va_cst_dtl2 + p_f104d.mkt_cmp_va_cst_dtl3 +
      p_f104d.mkt_cmp_va_cst_dtl4 + p_f104d.mkt_cmp_va_cst_dtl5 +
      p_f104d.mkt_cmp_va_cst_dtl6 + p_f104d.mkt_cmp_va_cst_dtl7 +
      p_f104d.mkt_cmp_va_cst_dtl8 + p_f104d.mkt_cmp_va_cst_dtl9 +
      p_f104d.mkt_cmp_va_cst_dtl10 + p_f104d.mkt_cmp_va_cst_dtl11 +
      p_f104d.mkt_cmp_va_cst_dtl12 + p_f104d.mkt_cmp_va_cst_dtl13 +
      p_f104d.mkt_cmp_va_cst_dtl14 + p_f104d.mkt_cmp_va_cst_dtl15 +
      p_f104d.mkt_cmp_va_cst_dtl16 + p_f104d.mkt_cmp_va_cst_dtl17 +
      p_f104d.mkt_cmp_va_cst_dtl18 + p_f104d.mkt_cmp_va_cst_dtl19 +
      p_f104d.mkt_cmp_va_cst_dtl20 + p_f104d.mkt_cmp_va_cst_dtl21 +
      p_f104d.mkt_cmp_va_cst_dtl22 + p_f104d.mkt_cmp_va_cst_dtl23 +
      p_f104d.mkt_cmp_va_cst_dtl24 + p_f104d.mkt_cmp_va_cst_dtl25 +
      p_f104d.mkt_cmp_va_cst_dtl26 + p_f104d.mkt_cmp_va_cst_dtl27 +
      p_f104d.mkt_cmp_va_cst_dtl28 + p_f104d.mkt_cmp_va_cst_dtl29;

  p_f104d.mkt_sum_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 + p_f104d.mkt_cmp_va_cst_dtl1;
  p_f104d.mkt_sum_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 + p_f104d.mkt_cmp_va_cst_dtl2;
  p_f104d.mkt_sum_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 + p_f104d.mkt_cmp_va_cst_dtl3;
  p_f104d.mkt_sum_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 + p_f104d.mkt_cmp_va_cst_dtl4;
  p_f104d.mkt_sum_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 + p_f104d.mkt_cmp_va_cst_dtl5;
  p_f104d.mkt_sum_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 + p_f104d.mkt_cmp_va_cst_dtl6;
  p_f104d.mkt_sum_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 + p_f104d.mkt_cmp_va_cst_dtl7;
  p_f104d.mkt_sum_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 + p_f104d.mkt_cmp_va_cst_dtl8;
  p_f104d.mkt_sum_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 + p_f104d.mkt_cmp_va_cst_dtl9;
  p_f104d.mkt_sum_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 + p_f104d.mkt_cmp_va_cst_dtl10;
  p_f104d.mkt_sum_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 + p_f104d.mkt_cmp_va_cst_dtl11;
  p_f104d.mkt_sum_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 + p_f104d.mkt_cmp_va_cst_dtl12;
  p_f104d.mkt_sum_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 + p_f104d.mkt_cmp_va_cst_dtl13;
  p_f104d.mkt_sum_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 + p_f104d.mkt_cmp_va_cst_dtl14;
  p_f104d.mkt_sum_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 + p_f104d.mkt_cmp_va_cst_dtl15;
  p_f104d.mkt_sum_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 + p_f104d.mkt_cmp_va_cst_dtl16;
  p_f104d.mkt_sum_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 + p_f104d.mkt_cmp_va_cst_dtl17;
  p_f104d.mkt_sum_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 + p_f104d.mkt_cmp_va_cst_dtl18;
  p_f104d.mkt_sum_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 + p_f104d.mkt_cmp_va_cst_dtl19;
  p_f104d.mkt_sum_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 + p_f104d.mkt_cmp_va_cst_dtl20;
  p_f104d.mkt_sum_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 + p_f104d.mkt_cmp_va_cst_dtl21;
  p_f104d.mkt_sum_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 + p_f104d.mkt_cmp_va_cst_dtl22;
  p_f104d.mkt_sum_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 + p_f104d.mkt_cmp_va_cst_dtl23;
  p_f104d.mkt_sum_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 + p_f104d.mkt_cmp_va_cst_dtl24;
  p_f104d.mkt_sum_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 + p_f104d.mkt_cmp_va_cst_dtl25;
  p_f104d.mkt_sum_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 + p_f104d.mkt_cmp_va_cst_dtl26;
  p_f104d.mkt_sum_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 + p_f104d.mkt_cmp_va_cst_dtl27;
  p_f104d.mkt_sum_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 + p_f104d.mkt_cmp_va_cst_dtl28;
  p_f104d.mkt_sum_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 + p_f104d.mkt_cmp_va_cst_dtl29;

  p_f104d.mkt_sum_va_cst_dtl30 := p_f104d.mkt_sum_va_cst_dtl1 +
      p_f104d.mkt_sum_va_cst_dtl2 + p_f104d.mkt_sum_va_cst_dtl3 +
      p_f104d.mkt_sum_va_cst_dtl4 + p_f104d.mkt_sum_va_cst_dtl5 +
      p_f104d.mkt_sum_va_cst_dtl6 + p_f104d.mkt_sum_va_cst_dtl7 +
      p_f104d.mkt_sum_va_cst_dtl8 + p_f104d.mkt_sum_va_cst_dtl9 +
      p_f104d.mkt_sum_va_cst_dtl10 + p_f104d.mkt_sum_va_cst_dtl11 +
      p_f104d.mkt_sum_va_cst_dtl12 + p_f104d.mkt_sum_va_cst_dtl13 +
      p_f104d.mkt_sum_va_cst_dtl14 + p_f104d.mkt_sum_va_cst_dtl15 +
      p_f104d.mkt_sum_va_cst_dtl16 + p_f104d.mkt_sum_va_cst_dtl17 +
      p_f104d.mkt_sum_va_cst_dtl18 + p_f104d.mkt_sum_va_cst_dtl19 +
      p_f104d.mkt_sum_va_cst_dtl20 + p_f104d.mkt_sum_va_cst_dtl21 +
      p_f104d.mkt_sum_va_cst_dtl22 + p_f104d.mkt_sum_va_cst_dtl23 +
      p_f104d.mkt_sum_va_cst_dtl24 + p_f104d.mkt_sum_va_cst_dtl25 +
      p_f104d.mkt_sum_va_cst_dtl26 + p_f104d.mkt_sum_va_cst_dtl27 +
      p_f104d.mkt_sum_va_cst_dtl28 + p_f104d.mkt_sum_va_cst_dtl29;

  p_f104d.dsc_slf_va_cst_dtl30 := p_f104d.dsc_slf_va_cst_dtl1 +
      p_f104d.dsc_slf_va_cst_dtl2 + p_f104d.dsc_slf_va_cst_dtl3 +
      p_f104d.dsc_slf_va_cst_dtl4 + p_f104d.dsc_slf_va_cst_dtl5 +
      p_f104d.dsc_slf_va_cst_dtl6 + p_f104d.dsc_slf_va_cst_dtl7 +
      p_f104d.dsc_slf_va_cst_dtl8 + p_f104d.dsc_slf_va_cst_dtl9 +
      p_f104d.dsc_slf_va_cst_dtl10 + p_f104d.dsc_slf_va_cst_dtl11 +
      p_f104d.dsc_slf_va_cst_dtl12 + p_f104d.dsc_slf_va_cst_dtl13 +
      p_f104d.dsc_slf_va_cst_dtl14 + p_f104d.dsc_slf_va_cst_dtl15 +
      p_f104d.dsc_slf_va_cst_dtl16 + p_f104d.dsc_slf_va_cst_dtl17 +
      p_f104d.dsc_slf_va_cst_dtl18 + p_f104d.dsc_slf_va_cst_dtl19 +
      p_f104d.dsc_slf_va_cst_dtl20 + p_f104d.dsc_slf_va_cst_dtl21 +
      p_f104d.dsc_slf_va_cst_dtl22 + p_f104d.dsc_slf_va_cst_dtl23 +
      p_f104d.dsc_slf_va_cst_dtl24 + p_f104d.dsc_slf_va_cst_dtl25 +
      p_f104d.dsc_slf_va_cst_dtl26 + p_f104d.dsc_slf_va_cst_dtl27 +
      p_f104d.dsc_slf_va_cst_dtl28 + p_f104d.dsc_slf_va_cst_dtl29;

  p_f104d.dsc_cmp_va_cst_dtl30 := p_f104d.dsc_cmp_va_cst_dtl1 +
      p_f104d.dsc_cmp_va_cst_dtl2 + p_f104d.dsc_cmp_va_cst_dtl3 +
      p_f104d.dsc_cmp_va_cst_dtl4 + p_f104d.dsc_cmp_va_cst_dtl5 +
      p_f104d.dsc_cmp_va_cst_dtl6 + p_f104d.dsc_cmp_va_cst_dtl7 +
      p_f104d.dsc_cmp_va_cst_dtl8 + p_f104d.dsc_cmp_va_cst_dtl9 +
      p_f104d.dsc_cmp_va_cst_dtl10 + p_f104d.dsc_cmp_va_cst_dtl11 +
      p_f104d.dsc_cmp_va_cst_dtl12 + p_f104d.dsc_cmp_va_cst_dtl13 +
      p_f104d.dsc_cmp_va_cst_dtl14 + p_f104d.dsc_cmp_va_cst_dtl15 +
      p_f104d.dsc_cmp_va_cst_dtl16 + p_f104d.dsc_cmp_va_cst_dtl17 +
      p_f104d.dsc_cmp_va_cst_dtl18 + p_f104d.dsc_cmp_va_cst_dtl19 +
      p_f104d.dsc_cmp_va_cst_dtl20 + p_f104d.dsc_cmp_va_cst_dtl21 +
      p_f104d.dsc_cmp_va_cst_dtl22 + p_f104d.dsc_cmp_va_cst_dtl23 +
      p_f104d.dsc_cmp_va_cst_dtl24 + p_f104d.dsc_cmp_va_cst_dtl25 +
      p_f104d.dsc_cmp_va_cst_dtl26 + p_f104d.dsc_cmp_va_cst_dtl27 +
      p_f104d.dsc_cmp_va_cst_dtl28 + p_f104d.dsc_cmp_va_cst_dtl29;

  p_f104d.dsc_sum_va_cst_dtl1 := p_f104d.dsc_slf_va_cst_dtl1 + p_f104d.dsc_cmp_va_cst_dtl1;
  p_f104d.dsc_sum_va_cst_dtl2 := p_f104d.dsc_slf_va_cst_dtl2 + p_f104d.dsc_cmp_va_cst_dtl2;
  p_f104d.dsc_sum_va_cst_dtl3 := p_f104d.dsc_slf_va_cst_dtl3 + p_f104d.dsc_cmp_va_cst_dtl3;
  p_f104d.dsc_sum_va_cst_dtl4 := p_f104d.dsc_slf_va_cst_dtl4 + p_f104d.dsc_cmp_va_cst_dtl4;
  p_f104d.dsc_sum_va_cst_dtl5 := p_f104d.dsc_slf_va_cst_dtl5 + p_f104d.dsc_cmp_va_cst_dtl5;
  p_f104d.dsc_sum_va_cst_dtl6 := p_f104d.dsc_slf_va_cst_dtl6 + p_f104d.dsc_cmp_va_cst_dtl6;
  p_f104d.dsc_sum_va_cst_dtl7 := p_f104d.dsc_slf_va_cst_dtl7 + p_f104d.dsc_cmp_va_cst_dtl7;
  p_f104d.dsc_sum_va_cst_dtl8 := p_f104d.dsc_slf_va_cst_dtl8 + p_f104d.dsc_cmp_va_cst_dtl8;
  p_f104d.dsc_sum_va_cst_dtl9 := p_f104d.dsc_slf_va_cst_dtl9 + p_f104d.dsc_cmp_va_cst_dtl9;
  p_f104d.dsc_sum_va_cst_dtl10 := p_f104d.dsc_slf_va_cst_dtl10 + p_f104d.dsc_cmp_va_cst_dtl10;
  p_f104d.dsc_sum_va_cst_dtl11 := p_f104d.dsc_slf_va_cst_dtl11 + p_f104d.dsc_cmp_va_cst_dtl11;
  p_f104d.dsc_sum_va_cst_dtl12 := p_f104d.dsc_slf_va_cst_dtl12 + p_f104d.dsc_cmp_va_cst_dtl12;
  p_f104d.dsc_sum_va_cst_dtl13 := p_f104d.dsc_slf_va_cst_dtl13 + p_f104d.dsc_cmp_va_cst_dtl13;
  p_f104d.dsc_sum_va_cst_dtl14 := p_f104d.dsc_slf_va_cst_dtl14 + p_f104d.dsc_cmp_va_cst_dtl14;
  p_f104d.dsc_sum_va_cst_dtl15 := p_f104d.dsc_slf_va_cst_dtl15 + p_f104d.dsc_cmp_va_cst_dtl15;
  p_f104d.dsc_sum_va_cst_dtl16 := p_f104d.dsc_slf_va_cst_dtl16 + p_f104d.dsc_cmp_va_cst_dtl16;
  p_f104d.dsc_sum_va_cst_dtl17 := p_f104d.dsc_slf_va_cst_dtl17 + p_f104d.dsc_cmp_va_cst_dtl17;
  p_f104d.dsc_sum_va_cst_dtl18 := p_f104d.dsc_slf_va_cst_dtl18 + p_f104d.dsc_cmp_va_cst_dtl18;
  p_f104d.dsc_sum_va_cst_dtl19 := p_f104d.dsc_slf_va_cst_dtl19 + p_f104d.dsc_cmp_va_cst_dtl19;
  p_f104d.dsc_sum_va_cst_dtl20 := p_f104d.dsc_slf_va_cst_dtl20 + p_f104d.dsc_cmp_va_cst_dtl20;
  p_f104d.dsc_sum_va_cst_dtl21 := p_f104d.dsc_slf_va_cst_dtl21 + p_f104d.dsc_cmp_va_cst_dtl21;
  p_f104d.dsc_sum_va_cst_dtl22 := p_f104d.dsc_slf_va_cst_dtl22 + p_f104d.dsc_cmp_va_cst_dtl22;
  p_f104d.dsc_sum_va_cst_dtl23 := p_f104d.dsc_slf_va_cst_dtl23 + p_f104d.dsc_cmp_va_cst_dtl23;
  p_f104d.dsc_sum_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 + p_f104d.dsc_cmp_va_cst_dtl24;
  p_f104d.dsc_sum_va_cst_dtl25 := p_f104d.dsc_slf_va_cst_dtl25 + p_f104d.dsc_cmp_va_cst_dtl25;
  p_f104d.dsc_sum_va_cst_dtl26 := p_f104d.dsc_slf_va_cst_dtl26 + p_f104d.dsc_cmp_va_cst_dtl26;
  p_f104d.dsc_sum_va_cst_dtl27 := p_f104d.dsc_slf_va_cst_dtl27 + p_f104d.dsc_cmp_va_cst_dtl27;
  p_f104d.dsc_sum_va_cst_dtl28 := p_f104d.dsc_slf_va_cst_dtl28 + p_f104d.dsc_cmp_va_cst_dtl28;
  p_f104d.dsc_sum_va_cst_dtl29 := p_f104d.dsc_slf_va_cst_dtl29 + p_f104d.dsc_cmp_va_cst_dtl29;

  p_f104d.dsc_sum_va_cst_dtl30 := p_f104d.dsc_sum_va_cst_dtl1 +
      p_f104d.dsc_sum_va_cst_dtl2 + p_f104d.dsc_sum_va_cst_dtl3 +
      p_f104d.dsc_sum_va_cst_dtl4 + p_f104d.dsc_sum_va_cst_dtl5 +
      p_f104d.dsc_sum_va_cst_dtl6 + p_f104d.dsc_sum_va_cst_dtl7 +
      p_f104d.dsc_sum_va_cst_dtl8 + p_f104d.dsc_sum_va_cst_dtl9 +
      p_f104d.dsc_sum_va_cst_dtl10 + p_f104d.dsc_sum_va_cst_dtl11 +
      p_f104d.dsc_sum_va_cst_dtl12 + p_f104d.dsc_sum_va_cst_dtl13 +
      p_f104d.dsc_sum_va_cst_dtl14 + p_f104d.dsc_sum_va_cst_dtl15 +
      p_f104d.dsc_sum_va_cst_dtl16 + p_f104d.dsc_sum_va_cst_dtl17 +
      p_f104d.dsc_sum_va_cst_dtl18 + p_f104d.dsc_sum_va_cst_dtl19 +
      p_f104d.dsc_sum_va_cst_dtl20 + p_f104d.dsc_sum_va_cst_dtl21 +
      p_f104d.dsc_sum_va_cst_dtl22 + p_f104d.dsc_sum_va_cst_dtl23 +
      p_f104d.dsc_sum_va_cst_dtl24 + p_f104d.dsc_sum_va_cst_dtl25 +
      p_f104d.dsc_sum_va_cst_dtl26 + p_f104d.dsc_sum_va_cst_dtl27 +
      p_f104d.dsc_sum_va_cst_dtl28 + p_f104d.dsc_sum_va_cst_dtl29;

  p_f104d.sum_slf_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 + p_f104d.dsc_slf_va_cst_dtl1;
  p_f104d.sum_slf_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 + p_f104d.dsc_slf_va_cst_dtl2;
  p_f104d.sum_slf_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 + p_f104d.dsc_slf_va_cst_dtl3;
  p_f104d.sum_slf_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 + p_f104d.dsc_slf_va_cst_dtl4;
  p_f104d.sum_slf_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 + p_f104d.dsc_slf_va_cst_dtl5;
  p_f104d.sum_slf_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 + p_f104d.dsc_slf_va_cst_dtl6;
  p_f104d.sum_slf_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 + p_f104d.dsc_slf_va_cst_dtl7;
  p_f104d.sum_slf_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 + p_f104d.dsc_slf_va_cst_dtl8;
  p_f104d.sum_slf_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 + p_f104d.dsc_slf_va_cst_dtl9;
  p_f104d.sum_slf_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 + p_f104d.dsc_slf_va_cst_dtl10;
  p_f104d.sum_slf_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 + p_f104d.dsc_slf_va_cst_dtl11;
  p_f104d.sum_slf_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 + p_f104d.dsc_slf_va_cst_dtl12;
  p_f104d.sum_slf_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 + p_f104d.dsc_slf_va_cst_dtl13;
  p_f104d.sum_slf_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 + p_f104d.dsc_slf_va_cst_dtl14;
  p_f104d.sum_slf_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 + p_f104d.dsc_slf_va_cst_dtl15;
  p_f104d.sum_slf_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 + p_f104d.dsc_slf_va_cst_dtl16;
  p_f104d.sum_slf_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 + p_f104d.dsc_slf_va_cst_dtl17;
  p_f104d.sum_slf_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 + p_f104d.dsc_slf_va_cst_dtl18;
  p_f104d.sum_slf_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 + p_f104d.dsc_slf_va_cst_dtl19;
  p_f104d.sum_slf_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 + p_f104d.dsc_slf_va_cst_dtl20;
  p_f104d.sum_slf_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 + p_f104d.dsc_slf_va_cst_dtl21;
  p_f104d.sum_slf_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 + p_f104d.dsc_slf_va_cst_dtl22;
  p_f104d.sum_slf_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 + p_f104d.dsc_slf_va_cst_dtl23;
  p_f104d.sum_slf_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 + p_f104d.dsc_slf_va_cst_dtl24;
  p_f104d.sum_slf_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 + p_f104d.dsc_slf_va_cst_dtl25;
  p_f104d.sum_slf_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 + p_f104d.dsc_slf_va_cst_dtl26;
  p_f104d.sum_slf_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 + p_f104d.dsc_slf_va_cst_dtl27;
  p_f104d.sum_slf_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 + p_f104d.dsc_slf_va_cst_dtl28;
  p_f104d.sum_slf_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 + p_f104d.dsc_slf_va_cst_dtl29;

  p_f104d.sum_slf_va_cst_dtl30 := p_f104d.sum_slf_va_cst_dtl1 +
      p_f104d.sum_slf_va_cst_dtl2 + p_f104d.sum_slf_va_cst_dtl3 +
      p_f104d.sum_slf_va_cst_dtl4 + p_f104d.sum_slf_va_cst_dtl5 +
      p_f104d.sum_slf_va_cst_dtl6 + p_f104d.sum_slf_va_cst_dtl7 +
      p_f104d.sum_slf_va_cst_dtl8 + p_f104d.sum_slf_va_cst_dtl9 +
      p_f104d.sum_slf_va_cst_dtl10 + p_f104d.sum_slf_va_cst_dtl11 +
      p_f104d.sum_slf_va_cst_dtl12 + p_f104d.sum_slf_va_cst_dtl13 +
      p_f104d.sum_slf_va_cst_dtl14 + p_f104d.sum_slf_va_cst_dtl15 +
      p_f104d.sum_slf_va_cst_dtl16 + p_f104d.sum_slf_va_cst_dtl17 +
      p_f104d.sum_slf_va_cst_dtl18 + p_f104d.sum_slf_va_cst_dtl19 +
      p_f104d.sum_slf_va_cst_dtl20 + p_f104d.sum_slf_va_cst_dtl21 +
      p_f104d.sum_slf_va_cst_dtl22 + p_f104d.sum_slf_va_cst_dtl23 +
      p_f104d.sum_slf_va_cst_dtl24 + p_f104d.sum_slf_va_cst_dtl25 +
      p_f104d.sum_slf_va_cst_dtl26 + p_f104d.sum_slf_va_cst_dtl27 +
      p_f104d.sum_slf_va_cst_dtl28 + p_f104d.sum_slf_va_cst_dtl29;

  p_f104d.sum_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 + p_f104d.dsc_cmp_va_cst_dtl1;
  p_f104d.sum_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 + p_f104d.dsc_cmp_va_cst_dtl2;
  p_f104d.sum_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 + p_f104d.dsc_cmp_va_cst_dtl3;
  p_f104d.sum_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 + p_f104d.dsc_cmp_va_cst_dtl4;
  p_f104d.sum_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 + p_f104d.dsc_cmp_va_cst_dtl5;
  p_f104d.sum_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 + p_f104d.dsc_cmp_va_cst_dtl6;
  p_f104d.sum_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 + p_f104d.dsc_cmp_va_cst_dtl7;
  p_f104d.sum_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 + p_f104d.dsc_cmp_va_cst_dtl8;
  p_f104d.sum_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 + p_f104d.dsc_cmp_va_cst_dtl9;
  p_f104d.sum_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 + p_f104d.dsc_cmp_va_cst_dtl10;
  p_f104d.sum_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 + p_f104d.dsc_cmp_va_cst_dtl11;
  p_f104d.sum_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 + p_f104d.dsc_cmp_va_cst_dtl12;
  p_f104d.sum_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 + p_f104d.dsc_cmp_va_cst_dtl13;
  p_f104d.sum_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 + p_f104d.dsc_cmp_va_cst_dtl14;
  p_f104d.sum_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 + p_f104d.dsc_cmp_va_cst_dtl15;
  p_f104d.sum_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 + p_f104d.dsc_cmp_va_cst_dtl16;
  p_f104d.sum_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 + p_f104d.dsc_cmp_va_cst_dtl17;
  p_f104d.sum_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 + p_f104d.dsc_cmp_va_cst_dtl18;
  p_f104d.sum_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 + p_f104d.dsc_cmp_va_cst_dtl19;
  p_f104d.sum_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 + p_f104d.dsc_cmp_va_cst_dtl20;
  p_f104d.sum_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 + p_f104d.dsc_cmp_va_cst_dtl21;
  p_f104d.sum_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 + p_f104d.dsc_cmp_va_cst_dtl22;
  p_f104d.sum_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 + p_f104d.dsc_cmp_va_cst_dtl23;
  p_f104d.sum_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 + p_f104d.dsc_cmp_va_cst_dtl24;
  p_f104d.sum_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 + p_f104d.dsc_cmp_va_cst_dtl25;
  p_f104d.sum_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 + p_f104d.dsc_cmp_va_cst_dtl26;
  p_f104d.sum_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 + p_f104d.dsc_cmp_va_cst_dtl27;
  p_f104d.sum_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 + p_f104d.dsc_cmp_va_cst_dtl28;
  p_f104d.sum_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 + p_f104d.dsc_cmp_va_cst_dtl29;

  p_f104d.sum_cmp_va_cst_dtl30 := p_f104d.sum_cmp_va_cst_dtl1 +
      p_f104d.sum_cmp_va_cst_dtl2 + p_f104d.sum_cmp_va_cst_dtl3 +
      p_f104d.sum_cmp_va_cst_dtl4 + p_f104d.sum_cmp_va_cst_dtl5 +
      p_f104d.sum_cmp_va_cst_dtl6 + p_f104d.sum_cmp_va_cst_dtl7 +
      p_f104d.sum_cmp_va_cst_dtl8 + p_f104d.sum_cmp_va_cst_dtl9 +
      p_f104d.sum_cmp_va_cst_dtl10 + p_f104d.sum_cmp_va_cst_dtl11 +
      p_f104d.sum_cmp_va_cst_dtl12 + p_f104d.sum_cmp_va_cst_dtl13 +
      p_f104d.sum_cmp_va_cst_dtl14 + p_f104d.sum_cmp_va_cst_dtl15 +
      p_f104d.sum_cmp_va_cst_dtl16 + p_f104d.sum_cmp_va_cst_dtl17 +
      p_f104d.sum_cmp_va_cst_dtl18 + p_f104d.sum_cmp_va_cst_dtl19 +
      p_f104d.sum_cmp_va_cst_dtl20 + p_f104d.sum_cmp_va_cst_dtl21 +
      p_f104d.sum_cmp_va_cst_dtl22 + p_f104d.sum_cmp_va_cst_dtl23 +
      p_f104d.sum_cmp_va_cst_dtl24 + p_f104d.sum_cmp_va_cst_dtl25 +
      p_f104d.sum_cmp_va_cst_dtl26 + p_f104d.sum_cmp_va_cst_dtl27 +
      p_f104d.sum_cmp_va_cst_dtl28 + p_f104d.sum_cmp_va_cst_dtl29;

  p_f104d.sum_sum_va_cst_dtl1 := p_f104d.sum_slf_va_cst_dtl1 + p_f104d.sum_cmp_va_cst_dtl1;
  p_f104d.sum_sum_va_cst_dtl2 := p_f104d.sum_slf_va_cst_dtl2 + p_f104d.sum_cmp_va_cst_dtl2;
  p_f104d.sum_sum_va_cst_dtl3 := p_f104d.sum_slf_va_cst_dtl3 + p_f104d.sum_cmp_va_cst_dtl3;
  p_f104d.sum_sum_va_cst_dtl4 := p_f104d.sum_slf_va_cst_dtl4 + p_f104d.sum_cmp_va_cst_dtl4;
  p_f104d.sum_sum_va_cst_dtl5 := p_f104d.sum_slf_va_cst_dtl5 + p_f104d.sum_cmp_va_cst_dtl5;
  p_f104d.sum_sum_va_cst_dtl6 := p_f104d.sum_slf_va_cst_dtl6 + p_f104d.sum_cmp_va_cst_dtl6;
  p_f104d.sum_sum_va_cst_dtl7 := p_f104d.sum_slf_va_cst_dtl7 + p_f104d.sum_cmp_va_cst_dtl7;
  p_f104d.sum_sum_va_cst_dtl8 := p_f104d.sum_slf_va_cst_dtl8 + p_f104d.sum_cmp_va_cst_dtl8;
  p_f104d.sum_sum_va_cst_dtl9 := p_f104d.sum_slf_va_cst_dtl9 + p_f104d.sum_cmp_va_cst_dtl9;
  p_f104d.sum_sum_va_cst_dtl10 := p_f104d.sum_slf_va_cst_dtl10 + p_f104d.sum_cmp_va_cst_dtl10;
  p_f104d.sum_sum_va_cst_dtl11 := p_f104d.sum_slf_va_cst_dtl11 + p_f104d.sum_cmp_va_cst_dtl11;
  p_f104d.sum_sum_va_cst_dtl12 := p_f104d.sum_slf_va_cst_dtl12 + p_f104d.sum_cmp_va_cst_dtl12;
  p_f104d.sum_sum_va_cst_dtl13 := p_f104d.sum_slf_va_cst_dtl13 + p_f104d.sum_cmp_va_cst_dtl13;
  p_f104d.sum_sum_va_cst_dtl14 := p_f104d.sum_slf_va_cst_dtl14 + p_f104d.sum_cmp_va_cst_dtl14;
  p_f104d.sum_sum_va_cst_dtl15 := p_f104d.sum_slf_va_cst_dtl15 + p_f104d.sum_cmp_va_cst_dtl15;
  p_f104d.sum_sum_va_cst_dtl16 := p_f104d.sum_slf_va_cst_dtl16 + p_f104d.sum_cmp_va_cst_dtl16;
  p_f104d.sum_sum_va_cst_dtl17 := p_f104d.sum_slf_va_cst_dtl17 + p_f104d.sum_cmp_va_cst_dtl17;
  p_f104d.sum_sum_va_cst_dtl18 := p_f104d.sum_slf_va_cst_dtl18 + p_f104d.sum_cmp_va_cst_dtl18;
  p_f104d.sum_sum_va_cst_dtl19 := p_f104d.sum_slf_va_cst_dtl19 + p_f104d.sum_cmp_va_cst_dtl19;
  p_f104d.sum_sum_va_cst_dtl20 := p_f104d.sum_slf_va_cst_dtl20 + p_f104d.sum_cmp_va_cst_dtl20;
  p_f104d.sum_sum_va_cst_dtl21 := p_f104d.sum_slf_va_cst_dtl21 + p_f104d.sum_cmp_va_cst_dtl21;
  p_f104d.sum_sum_va_cst_dtl22 := p_f104d.sum_slf_va_cst_dtl22 + p_f104d.sum_cmp_va_cst_dtl22;
  p_f104d.sum_sum_va_cst_dtl23 := p_f104d.sum_slf_va_cst_dtl23 + p_f104d.sum_cmp_va_cst_dtl23;
  p_f104d.sum_sum_va_cst_dtl24 := p_f104d.sum_slf_va_cst_dtl24 + p_f104d.sum_cmp_va_cst_dtl24;
  p_f104d.sum_sum_va_cst_dtl25 := p_f104d.sum_slf_va_cst_dtl25 + p_f104d.sum_cmp_va_cst_dtl25;
  p_f104d.sum_sum_va_cst_dtl26 := p_f104d.sum_slf_va_cst_dtl26 + p_f104d.sum_cmp_va_cst_dtl26;
  p_f104d.sum_sum_va_cst_dtl27 := p_f104d.sum_slf_va_cst_dtl27 + p_f104d.sum_cmp_va_cst_dtl27;
  p_f104d.sum_sum_va_cst_dtl28 := p_f104d.sum_slf_va_cst_dtl28 + p_f104d.sum_cmp_va_cst_dtl28;
  p_f104d.sum_sum_va_cst_dtl29 := p_f104d.sum_slf_va_cst_dtl29 + p_f104d.sum_cmp_va_cst_dtl29;

  p_f104d.sum_sum_va_cst_dtl30 := p_f104d.sum_sum_va_cst_dtl1 +
      p_f104d.sum_sum_va_cst_dtl2 + p_f104d.sum_sum_va_cst_dtl3 +
      p_f104d.sum_sum_va_cst_dtl4 + p_f104d.sum_sum_va_cst_dtl5 +
      p_f104d.sum_sum_va_cst_dtl6 + p_f104d.sum_sum_va_cst_dtl7 +
      p_f104d.sum_sum_va_cst_dtl8 + p_f104d.sum_sum_va_cst_dtl9 +
      p_f104d.sum_sum_va_cst_dtl10 + p_f104d.sum_sum_va_cst_dtl11 +
      p_f104d.sum_sum_va_cst_dtl12 + p_f104d.sum_sum_va_cst_dtl13 +
      p_f104d.sum_sum_va_cst_dtl14 + p_f104d.sum_sum_va_cst_dtl15 +
      p_f104d.sum_sum_va_cst_dtl16 + p_f104d.sum_sum_va_cst_dtl17 +
      p_f104d.sum_sum_va_cst_dtl18 + p_f104d.sum_sum_va_cst_dtl19 +
      p_f104d.sum_sum_va_cst_dtl20 + p_f104d.sum_sum_va_cst_dtl21 +
      p_f104d.sum_sum_va_cst_dtl22 + p_f104d.sum_sum_va_cst_dtl23 +
      p_f104d.sum_sum_va_cst_dtl24 + p_f104d.sum_sum_va_cst_dtl25 +
      p_f104d.sum_sum_va_cst_dtl26 + p_f104d.sum_sum_va_cst_dtl27 +
      p_f104d.sum_sum_va_cst_dtl28 + p_f104d.sum_sum_va_cst_dtl29;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_sumup_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 各値補正
  概要   : [標準原価積上情報（内訳）] の各種値を実際の値に補正。
  名前   : pr_edit_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_arrange      : IN  材料費補正値
    p_f104d        : I/O [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_edit_f104d(p_arrange       IN     NUMBER,
                        p_f104d         IN OUT c_f104d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_edit_f104d';

  -- 調達努力可能分自品番付加価値（その他で補正する）
  p_f104d.dsc_slf_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 + p_arrange;
  p_f104d.dsc_slf_va_cst_dtl30 := p_f104d.dsc_slf_va_cst_dtl30 + p_arrange;

  -- 合計自品番付加価値（その他で補正する）
  p_f104d.sum_slf_va_cst_dtl24 := p_f104d.sum_slf_va_cst_dtl24 + p_arrange;
  p_f104d.sum_slf_va_cst_dtl30 := p_f104d.sum_slf_va_cst_dtl30 + p_arrange;

  -- 調達努力可能分合計付加価値（その他で補正する）
  p_f104d.dsc_sum_va_cst_dtl24 := p_f104d.dsc_sum_va_cst_dtl24 + p_arrange;
  p_f104d.dsc_sum_va_cst_dtl30 := p_f104d.dsc_sum_va_cst_dtl30 + p_arrange;

  -- 合計合計付加価値（その他で補正する）
  p_f104d.sum_sum_va_cst_dtl24 := p_f104d.sum_sum_va_cst_dtl24 + p_arrange;
  p_f104d.sum_sum_va_cst_dtl30 := p_f104d.sum_sum_va_cst_dtl30 + p_arrange;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_edit_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 追加
  概要   : 処理対象年月の [標準原価積上情報] を１レコード追加する。
  名前   : pr_add_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f103d        : IN OUT  [標準原価積上情報]作業用レコード
    p_error_ignore : IN      エラー対象外フラグ
    p_make         : IN      製造/購買フラグ
    p_phantom      : IN      ファントム品フラグ
*******************************************************************************/
PROCEDURE pr_add_f103d(p_f103d         IN OUT c_f103d%ROWTYPE,
                       p_error_ignore  IN     c_f108d.error_ignore%TYPE,
                       p_make          IN     item_ccn.make%TYPE,
                       p_phantom       IN     item_ccn.phantom%TYPE
                          ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f103d       CHAR(1);                  -- 積上げ情報の存在確認
  v_f209d             c_f209d%ROWTYPE;          -- 標準原価積上エラー情報作成用

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f103d';

  BEGIN

    -- 存在確認
    SELECT c_glovia_yes
      INTO v_exist_f103d
      FROM c_f103d
     WHERE ccn      = p_f103d.ccn
       AND bcr_type = p_f103d.bcr_type
       AND item     = p_f103d.item
       AND revision = p_f103d.revision
       AND bcr_alt  = p_f103d.bcr_alt;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      v_exist_f103d := c_glovia_null_string;

  END;

  --構成不正フラグの設定

  --積上合計値が0
-- 2015/07/28 UPDATE END Y.KAWA 購入/仕掛品のファントム品は、積み上げエラー対象外
--  IF p_f103d.sum_va_cost20 = 0 THEN
  IF ( p_f103d.sum_va_cost20 = 0
--      AND p_phantom = c_glovia_null_string
       AND (    ( p_make = c_glovia_null_string  AND p_phantom = c_glovia_null_string  )
            OR  ( p_make = c_glovia_yes          AND p_phantom = c_glovia_null_string  )
--            OR  ( p_make = c_glovia_yes  )
            )
      )  THEN
-- 2015/07/28 UPDATE END Y.KAWA 購入品のファントム品は、積み上げエラー対象外


    p_f103d.comp_irregular := c_glovia_yes;

    v_f209d.ccn           := p_f103d.ccn;
    v_f209d.bcr_type      := p_f103d.bcr_type;
    v_f209d.item          := p_f103d.item;
    v_f209d.revision      := p_f103d.revision;
    v_f209d.bcr_alt       := p_f103d.bcr_alt;
    v_f209d.comp_item     := c_glovia_null_string;
    v_f209d.comp_revision := c_glovia_null_string;
    v_f209d.message_id    := c_message_e0274;
    v_f209d.message       := c_message_e0274_desc;

      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_e0274_desc);

    pr_add_f209d(v_f209d);

  END IF;

  --STDで、エラーのあるもの OR エラー対象外は登録しない
  IF      p_f103d.bcr_type = c_bcr_type_std
     AND (   p_f103d.comp_irregular = c_glovia_yes
          OR p_error_ignore = c_glovia_yes        )THEN

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
  '×××登録中止：構成エラー<' || p_f103d.comp_irregular || '>エラー対象外<' || p_error_ignore || '>×××');
END IF;

      -- 実行中プロシジャ名を復元
      g_active_proc := v_save_active_proc;
      RETURN;

  END IF;

  IF v_exist_f103d = c_glovia_yes THEN

    UPDATE c_f103d
       SET
         cost_asof       = p_f103d.cost_asof,
         comp_irregular  = p_f103d.comp_irregular,
         self_va_cost1   = p_f103d.self_va_cost1,
         self_va_cost2   = p_f103d.self_va_cost2,
         self_va_cost3   = p_f103d.self_va_cost3,
         self_va_cost4   = p_f103d.self_va_cost4,
         self_va_cost5   = p_f103d.self_va_cost5,
         self_va_cost6   = p_f103d.self_va_cost6,
         self_va_cost7   = p_f103d.self_va_cost7,
         self_va_cost8   = p_f103d.self_va_cost8,
         self_va_cost9   = p_f103d.self_va_cost9,
         self_va_cost10  = p_f103d.self_va_cost10,
         self_va_cost11  = p_f103d.self_va_cost11,
         self_va_cost12  = p_f103d.self_va_cost12,
         self_va_cost13  = p_f103d.self_va_cost13,
         self_va_cost14  = p_f103d.self_va_cost14,
         self_va_cost15  = p_f103d.self_va_cost15,
         self_va_cost16  = p_f103d.self_va_cost16,
         self_va_cost17  = p_f103d.self_va_cost17,
         self_va_cost18  = p_f103d.self_va_cost18,
         self_va_cost19  = p_f103d.self_va_cost19,
         self_va_cost20  = p_f103d.self_va_cost20,
         comp_va_cost1   = p_f103d.comp_va_cost1,
         comp_va_cost2   = p_f103d.comp_va_cost2,
         comp_va_cost3   = p_f103d.comp_va_cost3,
         comp_va_cost4   = p_f103d.comp_va_cost4,
         comp_va_cost5   = p_f103d.comp_va_cost5,
         comp_va_cost6   = p_f103d.comp_va_cost6,
         comp_va_cost7   = p_f103d.comp_va_cost7,
         comp_va_cost8   = p_f103d.comp_va_cost8,
         comp_va_cost9   = p_f103d.comp_va_cost9,
         comp_va_cost10  = p_f103d.comp_va_cost10,
         comp_va_cost11  = p_f103d.comp_va_cost11,
         comp_va_cost12  = p_f103d.comp_va_cost12,
         comp_va_cost13  = p_f103d.comp_va_cost13,
         comp_va_cost14  = p_f103d.comp_va_cost14,
         comp_va_cost15  = p_f103d.comp_va_cost15,
         comp_va_cost16  = p_f103d.comp_va_cost16,
         comp_va_cost17  = p_f103d.comp_va_cost17,
         comp_va_cost18  = p_f103d.comp_va_cost18,
         comp_va_cost19  = p_f103d.comp_va_cost19,
         comp_va_cost20  = p_f103d.comp_va_cost20,
         sum_va_cost1    = p_f103d.sum_va_cost1,
         sum_va_cost2    = p_f103d.sum_va_cost2,
         sum_va_cost3    = p_f103d.sum_va_cost3,
         sum_va_cost4    = p_f103d.sum_va_cost4,
         sum_va_cost5    = p_f103d.sum_va_cost5,
         sum_va_cost6    = p_f103d.sum_va_cost6,
         sum_va_cost7    = p_f103d.sum_va_cost7,
         sum_va_cost8    = p_f103d.sum_va_cost8,
         sum_va_cost9    = p_f103d.sum_va_cost9,
         sum_va_cost10   = p_f103d.sum_va_cost10,
         sum_va_cost11   = p_f103d.sum_va_cost11,
         sum_va_cost12   = p_f103d.sum_va_cost12,
         sum_va_cost13   = p_f103d.sum_va_cost13,
         sum_va_cost14   = p_f103d.sum_va_cost14,
         sum_va_cost15   = p_f103d.sum_va_cost15,
         sum_va_cost16   = p_f103d.sum_va_cost16,
         sum_va_cost17   = p_f103d.sum_va_cost17,
         sum_va_cost18   = p_f103d.sum_va_cost18,
         sum_va_cost19   = p_f103d.sum_va_cost19,
         sum_va_cost20   = p_f103d.sum_va_cost20,
         lock_date       = TRUNC(SYSDATE),
         lock_time       = TO_CHAR(SYSDATE, 'HH24MISS'),
--         insert_dtm      = p_f103d.insert_dtm,
--         insert_program  = p_f103d.insert_program,
--         insert_id       = p_f103d.insert_id,
         update_dtm      = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program  = c_program_name,
         update_id       = c_opr_bat
    WHERE ccn      = p_f103d.ccn
      AND bcr_type = p_f103d.bcr_type
      AND item     = p_f103d.item
      AND revision = p_f103d.revision
      AND bcr_alt  = p_f103d.bcr_alt;

  ELSE

    -- [標準原価積上情報] に１レコード追加
    INSERT
    INTO c_f103d (
         ccn,
         bcr_type,
         item,
         revision,
         bcr_alt,
         cost_asof,
         comp_irregular,
         self_va_cost1,
         self_va_cost2,
         self_va_cost3,
         self_va_cost4,
         self_va_cost5,
         self_va_cost6,
         self_va_cost7,
         self_va_cost8,
         self_va_cost9,
         self_va_cost10,
         self_va_cost11,
         self_va_cost12,
         self_va_cost13,
         self_va_cost14,
         self_va_cost15,
         self_va_cost16,
         self_va_cost17,
         self_va_cost18,
         self_va_cost19,
         self_va_cost20,
         comp_va_cost1,
         comp_va_cost2,
         comp_va_cost3,
         comp_va_cost4,
         comp_va_cost5,
         comp_va_cost6,
         comp_va_cost7,
         comp_va_cost8,
         comp_va_cost9,
         comp_va_cost10,
         comp_va_cost11,
         comp_va_cost12,
         comp_va_cost13,
         comp_va_cost14,
         comp_va_cost15,
         comp_va_cost16,
         comp_va_cost17,
         comp_va_cost18,
         comp_va_cost19,
         comp_va_cost20,
         sum_va_cost1,
         sum_va_cost2,
         sum_va_cost3,
         sum_va_cost4,
         sum_va_cost5,
         sum_va_cost6,
         sum_va_cost7,
         sum_va_cost8,
         sum_va_cost9,
         sum_va_cost10,
         sum_va_cost11,
         sum_va_cost12,
         sum_va_cost13,
         sum_va_cost14,
         sum_va_cost15,
         sum_va_cost16,
         sum_va_cost17,
         sum_va_cost18,
         sum_va_cost19,
         sum_va_cost20,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
    VALUES (
         p_f103d.ccn,
         p_f103d.bcr_type,
         p_f103d.item,
         p_f103d.revision,
         p_f103d.bcr_alt,
         p_f103d.cost_asof,
         p_f103d.comp_irregular,
         p_f103d.self_va_cost1,
         p_f103d.self_va_cost2,
         p_f103d.self_va_cost3,
         p_f103d.self_va_cost4,
         p_f103d.self_va_cost5,
         p_f103d.self_va_cost6,
         p_f103d.self_va_cost7,
         p_f103d.self_va_cost8,
         p_f103d.self_va_cost9,
         p_f103d.self_va_cost10,
         p_f103d.self_va_cost11,
         p_f103d.self_va_cost12,
         p_f103d.self_va_cost13,
         p_f103d.self_va_cost14,
         p_f103d.self_va_cost15,
         p_f103d.self_va_cost16,
         p_f103d.self_va_cost17,
         p_f103d.self_va_cost18,
         p_f103d.self_va_cost19,
         p_f103d.self_va_cost20,
         p_f103d.comp_va_cost1,
         p_f103d.comp_va_cost2,
         p_f103d.comp_va_cost3,
         p_f103d.comp_va_cost4,
         p_f103d.comp_va_cost5,
         p_f103d.comp_va_cost6,
         p_f103d.comp_va_cost7,
         p_f103d.comp_va_cost8,
         p_f103d.comp_va_cost9,
         p_f103d.comp_va_cost10,
         p_f103d.comp_va_cost11,
         p_f103d.comp_va_cost12,
         p_f103d.comp_va_cost13,
         p_f103d.comp_va_cost14,
         p_f103d.comp_va_cost15,
         p_f103d.comp_va_cost16,
         p_f103d.comp_va_cost17,
         p_f103d.comp_va_cost18,
         p_f103d.comp_va_cost19,
         p_f103d.comp_va_cost20,
         p_f103d.sum_va_cost1,
         p_f103d.sum_va_cost2,
         p_f103d.sum_va_cost3,
         p_f103d.sum_va_cost4,
         p_f103d.sum_va_cost5,
         p_f103d.sum_va_cost6,
         p_f103d.sum_va_cost7,
         p_f103d.sum_va_cost8,
         p_f103d.sum_va_cost9,
         p_f103d.sum_va_cost10,
         p_f103d.sum_va_cost11,
         p_f103d.sum_va_cost12,
         p_f103d.sum_va_cost13,
         p_f103d.sum_va_cost14,
         p_f103d.sum_va_cost15,
         p_f103d.sum_va_cost16,
         p_f103d.sum_va_cost17,
         p_f103d.sum_va_cost18,
         p_f103d.sum_va_cost19,
         p_f103d.sum_va_cost20,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 追加
  概要   : 処理対象年月の [標準原価積上情報（内訳）] を１レコード追加する。
  名前   : pr_add_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f104d : IN  [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_add_f104d(p_f104d IN c_f104d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f104d       CHAR(1);                  -- 積上げ情報の存在確認

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f104d';

  BEGIN

    -- 存在確認
    SELECT c_glovia_yes
      INTO v_exist_f104d
      FROM c_f104d
     WHERE ccn      = p_f104d.ccn
       AND bcr_type = p_f104d.bcr_type
       AND item     = p_f104d.item
       AND revision = p_f104d.revision
       AND bcr_alt  = p_f104d.bcr_alt;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      v_exist_f104d := c_glovia_null_string;

  END;

  -- [標準原価積上情報（内訳）] に１レコード追加
  IF v_exist_f104d = c_glovia_yes THEN

    UPDATE c_f104d
       SET
         cost_asof              = p_f104d.cost_asof,
         mkt_slf_va_cst_dtl1    = p_f104d.mkt_slf_va_cst_dtl1,
         mkt_slf_va_cst_dtl2    = p_f104d.mkt_slf_va_cst_dtl2,
         mkt_slf_va_cst_dtl3    = p_f104d.mkt_slf_va_cst_dtl3,
         mkt_slf_va_cst_dtl4    = p_f104d.mkt_slf_va_cst_dtl4,
         mkt_slf_va_cst_dtl5    = p_f104d.mkt_slf_va_cst_dtl5,
         mkt_slf_va_cst_dtl6    = p_f104d.mkt_slf_va_cst_dtl6,
         mkt_slf_va_cst_dtl7    = p_f104d.mkt_slf_va_cst_dtl7,
         mkt_slf_va_cst_dtl8    = p_f104d.mkt_slf_va_cst_dtl8,
         mkt_slf_va_cst_dtl9    = p_f104d.mkt_slf_va_cst_dtl9,
         mkt_slf_va_cst_dtl10   = p_f104d.mkt_slf_va_cst_dtl10,
         mkt_slf_va_cst_dtl11   = p_f104d.mkt_slf_va_cst_dtl11,
         mkt_slf_va_cst_dtl12   = p_f104d.mkt_slf_va_cst_dtl12,
         mkt_slf_va_cst_dtl13   = p_f104d.mkt_slf_va_cst_dtl13,
         mkt_slf_va_cst_dtl14   = p_f104d.mkt_slf_va_cst_dtl14,
         mkt_slf_va_cst_dtl15   = p_f104d.mkt_slf_va_cst_dtl15,
         mkt_slf_va_cst_dtl16   = p_f104d.mkt_slf_va_cst_dtl16,
         mkt_slf_va_cst_dtl17   = p_f104d.mkt_slf_va_cst_dtl17,
         mkt_slf_va_cst_dtl18   = p_f104d.mkt_slf_va_cst_dtl18,
         mkt_slf_va_cst_dtl19   = p_f104d.mkt_slf_va_cst_dtl19,
         mkt_slf_va_cst_dtl20   = p_f104d.mkt_slf_va_cst_dtl20,
         mkt_slf_va_cst_dtl21   = p_f104d.mkt_slf_va_cst_dtl21,
         mkt_slf_va_cst_dtl22   = p_f104d.mkt_slf_va_cst_dtl22,
         mkt_slf_va_cst_dtl23   = p_f104d.mkt_slf_va_cst_dtl23,
         mkt_slf_va_cst_dtl24   = p_f104d.mkt_slf_va_cst_dtl24,
         mkt_slf_va_cst_dtl25   = p_f104d.mkt_slf_va_cst_dtl25,
         mkt_slf_va_cst_dtl26   = p_f104d.mkt_slf_va_cst_dtl26,
         mkt_slf_va_cst_dtl27   = p_f104d.mkt_slf_va_cst_dtl27,
         mkt_slf_va_cst_dtl28   = p_f104d.mkt_slf_va_cst_dtl28,
         mkt_slf_va_cst_dtl29   = p_f104d.mkt_slf_va_cst_dtl29,
         mkt_slf_va_cst_dtl30   = p_f104d.mkt_slf_va_cst_dtl30,
         mkt_cmp_va_cst_dtl1    = p_f104d.mkt_cmp_va_cst_dtl1,
         mkt_cmp_va_cst_dtl2    = p_f104d.mkt_cmp_va_cst_dtl2,
         mkt_cmp_va_cst_dtl3    = p_f104d.mkt_cmp_va_cst_dtl3,
         mkt_cmp_va_cst_dtl4    = p_f104d.mkt_cmp_va_cst_dtl4,
         mkt_cmp_va_cst_dtl5    = p_f104d.mkt_cmp_va_cst_dtl5,
         mkt_cmp_va_cst_dtl6    = p_f104d.mkt_cmp_va_cst_dtl6,
         mkt_cmp_va_cst_dtl7    = p_f104d.mkt_cmp_va_cst_dtl7,
         mkt_cmp_va_cst_dtl8    = p_f104d.mkt_cmp_va_cst_dtl8,
         mkt_cmp_va_cst_dtl9    = p_f104d.mkt_cmp_va_cst_dtl9,
         mkt_cmp_va_cst_dtl10   = p_f104d.mkt_cmp_va_cst_dtl10,
         mkt_cmp_va_cst_dtl11   = p_f104d.mkt_cmp_va_cst_dtl11,
         mkt_cmp_va_cst_dtl12   = p_f104d.mkt_cmp_va_cst_dtl12,
         mkt_cmp_va_cst_dtl13   = p_f104d.mkt_cmp_va_cst_dtl13,
         mkt_cmp_va_cst_dtl14   = p_f104d.mkt_cmp_va_cst_dtl14,
         mkt_cmp_va_cst_dtl15   = p_f104d.mkt_cmp_va_cst_dtl15,
         mkt_cmp_va_cst_dtl16   = p_f104d.mkt_cmp_va_cst_dtl16,
         mkt_cmp_va_cst_dtl17   = p_f104d.mkt_cmp_va_cst_dtl17,
         mkt_cmp_va_cst_dtl18   = p_f104d.mkt_cmp_va_cst_dtl18,
         mkt_cmp_va_cst_dtl19   = p_f104d.mkt_cmp_va_cst_dtl19,
         mkt_cmp_va_cst_dtl20   = p_f104d.mkt_cmp_va_cst_dtl20,
         mkt_cmp_va_cst_dtl21   = p_f104d.mkt_cmp_va_cst_dtl21,
         mkt_cmp_va_cst_dtl22   = p_f104d.mkt_cmp_va_cst_dtl22,
         mkt_cmp_va_cst_dtl23   = p_f104d.mkt_cmp_va_cst_dtl23,
         mkt_cmp_va_cst_dtl24   = p_f104d.mkt_cmp_va_cst_dtl24,
         mkt_cmp_va_cst_dtl25   = p_f104d.mkt_cmp_va_cst_dtl25,
         mkt_cmp_va_cst_dtl26   = p_f104d.mkt_cmp_va_cst_dtl26,
         mkt_cmp_va_cst_dtl27   = p_f104d.mkt_cmp_va_cst_dtl27,
         mkt_cmp_va_cst_dtl28   = p_f104d.mkt_cmp_va_cst_dtl28,
         mkt_cmp_va_cst_dtl29   = p_f104d.mkt_cmp_va_cst_dtl29,
         mkt_cmp_va_cst_dtl30   = p_f104d.mkt_cmp_va_cst_dtl30,
         mkt_sum_va_cst_dtl1    = p_f104d.mkt_sum_va_cst_dtl1,
         mkt_sum_va_cst_dtl2    = p_f104d.mkt_sum_va_cst_dtl2,
         mkt_sum_va_cst_dtl3    = p_f104d.mkt_sum_va_cst_dtl3,
         mkt_sum_va_cst_dtl4    = p_f104d.mkt_sum_va_cst_dtl4,
         mkt_sum_va_cst_dtl5    = p_f104d.mkt_sum_va_cst_dtl5,
         mkt_sum_va_cst_dtl6    = p_f104d.mkt_sum_va_cst_dtl6,
         mkt_sum_va_cst_dtl7    = p_f104d.mkt_sum_va_cst_dtl7,
         mkt_sum_va_cst_dtl8    = p_f104d.mkt_sum_va_cst_dtl8,
         mkt_sum_va_cst_dtl9    = p_f104d.mkt_sum_va_cst_dtl9,
         mkt_sum_va_cst_dtl10   = p_f104d.mkt_sum_va_cst_dtl10,
         mkt_sum_va_cst_dtl11   = p_f104d.mkt_sum_va_cst_dtl11,
         mkt_sum_va_cst_dtl12   = p_f104d.mkt_sum_va_cst_dtl12,
         mkt_sum_va_cst_dtl13   = p_f104d.mkt_sum_va_cst_dtl13,
         mkt_sum_va_cst_dtl14   = p_f104d.mkt_sum_va_cst_dtl14,
         mkt_sum_va_cst_dtl15   = p_f104d.mkt_sum_va_cst_dtl15,
         mkt_sum_va_cst_dtl16   = p_f104d.mkt_sum_va_cst_dtl16,
         mkt_sum_va_cst_dtl17   = p_f104d.mkt_sum_va_cst_dtl17,
         mkt_sum_va_cst_dtl18   = p_f104d.mkt_sum_va_cst_dtl18,
         mkt_sum_va_cst_dtl19   = p_f104d.mkt_sum_va_cst_dtl19,
         mkt_sum_va_cst_dtl20   = p_f104d.mkt_sum_va_cst_dtl20,
         mkt_sum_va_cst_dtl21   = p_f104d.mkt_sum_va_cst_dtl21,
         mkt_sum_va_cst_dtl22   = p_f104d.mkt_sum_va_cst_dtl22,
         mkt_sum_va_cst_dtl23   = p_f104d.mkt_sum_va_cst_dtl23,
         mkt_sum_va_cst_dtl24   = p_f104d.mkt_sum_va_cst_dtl24,
         mkt_sum_va_cst_dtl25   = p_f104d.mkt_sum_va_cst_dtl25,
         mkt_sum_va_cst_dtl26   = p_f104d.mkt_sum_va_cst_dtl26,
         mkt_sum_va_cst_dtl27   = p_f104d.mkt_sum_va_cst_dtl27,
         mkt_sum_va_cst_dtl28   = p_f104d.mkt_sum_va_cst_dtl28,
         mkt_sum_va_cst_dtl29   = p_f104d.mkt_sum_va_cst_dtl29,
         mkt_sum_va_cst_dtl30   = p_f104d.mkt_sum_va_cst_dtl30,
         dsc_slf_va_cst_dtl1    = p_f104d.dsc_slf_va_cst_dtl1,
         dsc_slf_va_cst_dtl2    = p_f104d.dsc_slf_va_cst_dtl2,
         dsc_slf_va_cst_dtl3    = p_f104d.dsc_slf_va_cst_dtl3,
         dsc_slf_va_cst_dtl4    = p_f104d.dsc_slf_va_cst_dtl4,
         dsc_slf_va_cst_dtl5    = p_f104d.dsc_slf_va_cst_dtl5,
         dsc_slf_va_cst_dtl6    = p_f104d.dsc_slf_va_cst_dtl6,
         dsc_slf_va_cst_dtl7    = p_f104d.dsc_slf_va_cst_dtl7,
         dsc_slf_va_cst_dtl8    = p_f104d.dsc_slf_va_cst_dtl8,
         dsc_slf_va_cst_dtl9    = p_f104d.dsc_slf_va_cst_dtl9,
         dsc_slf_va_cst_dtl10   = p_f104d.dsc_slf_va_cst_dtl10,
         dsc_slf_va_cst_dtl11   = p_f104d.dsc_slf_va_cst_dtl11,
         dsc_slf_va_cst_dtl12   = p_f104d.dsc_slf_va_cst_dtl12,
         dsc_slf_va_cst_dtl13   = p_f104d.dsc_slf_va_cst_dtl13,
         dsc_slf_va_cst_dtl14   = p_f104d.dsc_slf_va_cst_dtl14,
         dsc_slf_va_cst_dtl15   = p_f104d.dsc_slf_va_cst_dtl15,
         dsc_slf_va_cst_dtl16   = p_f104d.dsc_slf_va_cst_dtl16,
         dsc_slf_va_cst_dtl17   = p_f104d.dsc_slf_va_cst_dtl17,
         dsc_slf_va_cst_dtl18   = p_f104d.dsc_slf_va_cst_dtl18,
         dsc_slf_va_cst_dtl19   = p_f104d.dsc_slf_va_cst_dtl19,
         dsc_slf_va_cst_dtl20   = p_f104d.dsc_slf_va_cst_dtl20,
         dsc_slf_va_cst_dtl21   = p_f104d.dsc_slf_va_cst_dtl21,
         dsc_slf_va_cst_dtl22   = p_f104d.dsc_slf_va_cst_dtl22,
         dsc_slf_va_cst_dtl23   = p_f104d.dsc_slf_va_cst_dtl23,
         dsc_slf_va_cst_dtl24   = p_f104d.dsc_slf_va_cst_dtl24,
         dsc_slf_va_cst_dtl25   = p_f104d.dsc_slf_va_cst_dtl25,
         dsc_slf_va_cst_dtl26   = p_f104d.dsc_slf_va_cst_dtl26,
         dsc_slf_va_cst_dtl27   = p_f104d.dsc_slf_va_cst_dtl27,
         dsc_slf_va_cst_dtl28   = p_f104d.dsc_slf_va_cst_dtl28,
         dsc_slf_va_cst_dtl29   = p_f104d.dsc_slf_va_cst_dtl29,
         dsc_slf_va_cst_dtl30   = p_f104d.dsc_slf_va_cst_dtl30,
         dsc_cmp_va_cst_dtl1    = p_f104d.dsc_cmp_va_cst_dtl1,
         dsc_cmp_va_cst_dtl2    = p_f104d.dsc_cmp_va_cst_dtl2,
         dsc_cmp_va_cst_dtl3    = p_f104d.dsc_cmp_va_cst_dtl3,
         dsc_cmp_va_cst_dtl4    = p_f104d.dsc_cmp_va_cst_dtl4,
         dsc_cmp_va_cst_dtl5    = p_f104d.dsc_cmp_va_cst_dtl5,
         dsc_cmp_va_cst_dtl6    = p_f104d.dsc_cmp_va_cst_dtl6,
         dsc_cmp_va_cst_dtl7    = p_f104d.dsc_cmp_va_cst_dtl7,
         dsc_cmp_va_cst_dtl8    = p_f104d.dsc_cmp_va_cst_dtl8,
         dsc_cmp_va_cst_dtl9    = p_f104d.dsc_cmp_va_cst_dtl9,
         dsc_cmp_va_cst_dtl10   = p_f104d.dsc_cmp_va_cst_dtl10,
         dsc_cmp_va_cst_dtl11   = p_f104d.dsc_cmp_va_cst_dtl11,
         dsc_cmp_va_cst_dtl12   = p_f104d.dsc_cmp_va_cst_dtl12,
         dsc_cmp_va_cst_dtl13   = p_f104d.dsc_cmp_va_cst_dtl13,
         dsc_cmp_va_cst_dtl14   = p_f104d.dsc_cmp_va_cst_dtl14,
         dsc_cmp_va_cst_dtl15   = p_f104d.dsc_cmp_va_cst_dtl15,
         dsc_cmp_va_cst_dtl16   = p_f104d.dsc_cmp_va_cst_dtl16,
         dsc_cmp_va_cst_dtl17   = p_f104d.dsc_cmp_va_cst_dtl17,
         dsc_cmp_va_cst_dtl18   = p_f104d.dsc_cmp_va_cst_dtl18,
         dsc_cmp_va_cst_dtl19   = p_f104d.dsc_cmp_va_cst_dtl19,
         dsc_cmp_va_cst_dtl20   = p_f104d.dsc_cmp_va_cst_dtl20,
         dsc_cmp_va_cst_dtl21   = p_f104d.dsc_cmp_va_cst_dtl21,
         dsc_cmp_va_cst_dtl22   = p_f104d.dsc_cmp_va_cst_dtl22,
         dsc_cmp_va_cst_dtl23   = p_f104d.dsc_cmp_va_cst_dtl23,
         dsc_cmp_va_cst_dtl24   = p_f104d.dsc_cmp_va_cst_dtl24,
         dsc_cmp_va_cst_dtl25   = p_f104d.dsc_cmp_va_cst_dtl25,
         dsc_cmp_va_cst_dtl26   = p_f104d.dsc_cmp_va_cst_dtl26,
         dsc_cmp_va_cst_dtl27   = p_f104d.dsc_cmp_va_cst_dtl27,
         dsc_cmp_va_cst_dtl28   = p_f104d.dsc_cmp_va_cst_dtl28,
         dsc_cmp_va_cst_dtl29   = p_f104d.dsc_cmp_va_cst_dtl29,
         dsc_cmp_va_cst_dtl30   = p_f104d.dsc_cmp_va_cst_dtl30,
         dsc_sum_va_cst_dtl1    = p_f104d.dsc_sum_va_cst_dtl1,
         dsc_sum_va_cst_dtl2    = p_f104d.dsc_sum_va_cst_dtl2,
         dsc_sum_va_cst_dtl3    = p_f104d.dsc_sum_va_cst_dtl3,
         dsc_sum_va_cst_dtl4    = p_f104d.dsc_sum_va_cst_dtl4,
         dsc_sum_va_cst_dtl5    = p_f104d.dsc_sum_va_cst_dtl5,
         dsc_sum_va_cst_dtl6    = p_f104d.dsc_sum_va_cst_dtl6,
         dsc_sum_va_cst_dtl7    = p_f104d.dsc_sum_va_cst_dtl7,
         dsc_sum_va_cst_dtl8    = p_f104d.dsc_sum_va_cst_dtl8,
         dsc_sum_va_cst_dtl9    = p_f104d.dsc_sum_va_cst_dtl9,
         dsc_sum_va_cst_dtl10   = p_f104d.dsc_sum_va_cst_dtl10,
         dsc_sum_va_cst_dtl11   = p_f104d.dsc_sum_va_cst_dtl11,
         dsc_sum_va_cst_dtl12   = p_f104d.dsc_sum_va_cst_dtl12,
         dsc_sum_va_cst_dtl13   = p_f104d.dsc_sum_va_cst_dtl13,
         dsc_sum_va_cst_dtl14   = p_f104d.dsc_sum_va_cst_dtl14,
         dsc_sum_va_cst_dtl15   = p_f104d.dsc_sum_va_cst_dtl15,
         dsc_sum_va_cst_dtl16   = p_f104d.dsc_sum_va_cst_dtl16,
         dsc_sum_va_cst_dtl17   = p_f104d.dsc_sum_va_cst_dtl17,
         dsc_sum_va_cst_dtl18   = p_f104d.dsc_sum_va_cst_dtl18,
         dsc_sum_va_cst_dtl19   = p_f104d.dsc_sum_va_cst_dtl19,
         dsc_sum_va_cst_dtl20   = p_f104d.dsc_sum_va_cst_dtl20,
         dsc_sum_va_cst_dtl21   = p_f104d.dsc_sum_va_cst_dtl21,
         dsc_sum_va_cst_dtl22   = p_f104d.dsc_sum_va_cst_dtl22,
         dsc_sum_va_cst_dtl23   = p_f104d.dsc_sum_va_cst_dtl23,
         dsc_sum_va_cst_dtl24   = p_f104d.dsc_sum_va_cst_dtl24,
         dsc_sum_va_cst_dtl25   = p_f104d.dsc_sum_va_cst_dtl25,
         dsc_sum_va_cst_dtl26   = p_f104d.dsc_sum_va_cst_dtl26,
         dsc_sum_va_cst_dtl27   = p_f104d.dsc_sum_va_cst_dtl27,
         dsc_sum_va_cst_dtl28   = p_f104d.dsc_sum_va_cst_dtl28,
         dsc_sum_va_cst_dtl29   = p_f104d.dsc_sum_va_cst_dtl29,
         dsc_sum_va_cst_dtl30   = p_f104d.dsc_sum_va_cst_dtl30,
         sum_slf_va_cst_dtl1    = p_f104d.sum_slf_va_cst_dtl1,
         sum_slf_va_cst_dtl2    = p_f104d.sum_slf_va_cst_dtl2,
         sum_slf_va_cst_dtl3    = p_f104d.sum_slf_va_cst_dtl3,
         sum_slf_va_cst_dtl4    = p_f104d.sum_slf_va_cst_dtl4,
         sum_slf_va_cst_dtl5    = p_f104d.sum_slf_va_cst_dtl5,
         sum_slf_va_cst_dtl6    = p_f104d.sum_slf_va_cst_dtl6,
         sum_slf_va_cst_dtl7    = p_f104d.sum_slf_va_cst_dtl7,
         sum_slf_va_cst_dtl8    = p_f104d.sum_slf_va_cst_dtl8,
         sum_slf_va_cst_dtl9    = p_f104d.sum_slf_va_cst_dtl9,
         sum_slf_va_cst_dtl10   = p_f104d.sum_slf_va_cst_dtl10,
         sum_slf_va_cst_dtl11   = p_f104d.sum_slf_va_cst_dtl11,
         sum_slf_va_cst_dtl12   = p_f104d.sum_slf_va_cst_dtl12,
         sum_slf_va_cst_dtl13   = p_f104d.sum_slf_va_cst_dtl13,
         sum_slf_va_cst_dtl14   = p_f104d.sum_slf_va_cst_dtl14,
         sum_slf_va_cst_dtl15   = p_f104d.sum_slf_va_cst_dtl15,
         sum_slf_va_cst_dtl16   = p_f104d.sum_slf_va_cst_dtl16,
         sum_slf_va_cst_dtl17   = p_f104d.sum_slf_va_cst_dtl17,
         sum_slf_va_cst_dtl18   = p_f104d.sum_slf_va_cst_dtl18,
         sum_slf_va_cst_dtl19   = p_f104d.sum_slf_va_cst_dtl19,
         sum_slf_va_cst_dtl20   = p_f104d.sum_slf_va_cst_dtl20,
         sum_slf_va_cst_dtl21   = p_f104d.sum_slf_va_cst_dtl21,
         sum_slf_va_cst_dtl22   = p_f104d.sum_slf_va_cst_dtl22,
         sum_slf_va_cst_dtl23   = p_f104d.sum_slf_va_cst_dtl23,
         sum_slf_va_cst_dtl24   = p_f104d.sum_slf_va_cst_dtl24,
         sum_slf_va_cst_dtl25   = p_f104d.sum_slf_va_cst_dtl25,
         sum_slf_va_cst_dtl26   = p_f104d.sum_slf_va_cst_dtl26,
         sum_slf_va_cst_dtl27   = p_f104d.sum_slf_va_cst_dtl27,
         sum_slf_va_cst_dtl28   = p_f104d.sum_slf_va_cst_dtl28,
         sum_slf_va_cst_dtl29   = p_f104d.sum_slf_va_cst_dtl29,
         sum_slf_va_cst_dtl30   = p_f104d.sum_slf_va_cst_dtl30,
         sum_cmp_va_cst_dtl1    = p_f104d.sum_cmp_va_cst_dtl1,
         sum_cmp_va_cst_dtl2    = p_f104d.sum_cmp_va_cst_dtl2,
         sum_cmp_va_cst_dtl3    = p_f104d.sum_cmp_va_cst_dtl3,
         sum_cmp_va_cst_dtl4    = p_f104d.sum_cmp_va_cst_dtl4,
         sum_cmp_va_cst_dtl5    = p_f104d.sum_cmp_va_cst_dtl5,
         sum_cmp_va_cst_dtl6    = p_f104d.sum_cmp_va_cst_dtl6,
         sum_cmp_va_cst_dtl7    = p_f104d.sum_cmp_va_cst_dtl7,
         sum_cmp_va_cst_dtl8    = p_f104d.sum_cmp_va_cst_dtl8,
         sum_cmp_va_cst_dtl9    = p_f104d.sum_cmp_va_cst_dtl9,
         sum_cmp_va_cst_dtl10   = p_f104d.sum_cmp_va_cst_dtl10,
         sum_cmp_va_cst_dtl11   = p_f104d.sum_cmp_va_cst_dtl11,
         sum_cmp_va_cst_dtl12   = p_f104d.sum_cmp_va_cst_dtl12,
         sum_cmp_va_cst_dtl13   = p_f104d.sum_cmp_va_cst_dtl13,
         sum_cmp_va_cst_dtl14   = p_f104d.sum_cmp_va_cst_dtl14,
         sum_cmp_va_cst_dtl15   = p_f104d.sum_cmp_va_cst_dtl15,
         sum_cmp_va_cst_dtl16   = p_f104d.sum_cmp_va_cst_dtl16,
         sum_cmp_va_cst_dtl17   = p_f104d.sum_cmp_va_cst_dtl17,
         sum_cmp_va_cst_dtl18   = p_f104d.sum_cmp_va_cst_dtl18,
         sum_cmp_va_cst_dtl19   = p_f104d.sum_cmp_va_cst_dtl19,
         sum_cmp_va_cst_dtl20   = p_f104d.sum_cmp_va_cst_dtl20,
         sum_cmp_va_cst_dtl21   = p_f104d.sum_cmp_va_cst_dtl21,
         sum_cmp_va_cst_dtl22   = p_f104d.sum_cmp_va_cst_dtl22,
         sum_cmp_va_cst_dtl23   = p_f104d.sum_cmp_va_cst_dtl23,
         sum_cmp_va_cst_dtl24   = p_f104d.sum_cmp_va_cst_dtl24,
         sum_cmp_va_cst_dtl25   = p_f104d.sum_cmp_va_cst_dtl25,
         sum_cmp_va_cst_dtl26   = p_f104d.sum_cmp_va_cst_dtl26,
         sum_cmp_va_cst_dtl27   = p_f104d.sum_cmp_va_cst_dtl27,
         sum_cmp_va_cst_dtl28   = p_f104d.sum_cmp_va_cst_dtl28,
         sum_cmp_va_cst_dtl29   = p_f104d.sum_cmp_va_cst_dtl29,
         sum_cmp_va_cst_dtl30   = p_f104d.sum_cmp_va_cst_dtl30,
         sum_sum_va_cst_dtl1    = p_f104d.sum_sum_va_cst_dtl1,
         sum_sum_va_cst_dtl2    = p_f104d.sum_sum_va_cst_dtl2,
         sum_sum_va_cst_dtl3    = p_f104d.sum_sum_va_cst_dtl3,
         sum_sum_va_cst_dtl4    = p_f104d.sum_sum_va_cst_dtl4,
         sum_sum_va_cst_dtl5    = p_f104d.sum_sum_va_cst_dtl5,
         sum_sum_va_cst_dtl6    = p_f104d.sum_sum_va_cst_dtl6,
         sum_sum_va_cst_dtl7    = p_f104d.sum_sum_va_cst_dtl7,
         sum_sum_va_cst_dtl8    = p_f104d.sum_sum_va_cst_dtl8,
         sum_sum_va_cst_dtl9    = p_f104d.sum_sum_va_cst_dtl9,
         sum_sum_va_cst_dtl10   = p_f104d.sum_sum_va_cst_dtl10,
         sum_sum_va_cst_dtl11   = p_f104d.sum_sum_va_cst_dtl11,
         sum_sum_va_cst_dtl12   = p_f104d.sum_sum_va_cst_dtl12,
         sum_sum_va_cst_dtl13   = p_f104d.sum_sum_va_cst_dtl13,
         sum_sum_va_cst_dtl14   = p_f104d.sum_sum_va_cst_dtl14,
         sum_sum_va_cst_dtl15   = p_f104d.sum_sum_va_cst_dtl15,
         sum_sum_va_cst_dtl16   = p_f104d.sum_sum_va_cst_dtl16,
         sum_sum_va_cst_dtl17   = p_f104d.sum_sum_va_cst_dtl17,
         sum_sum_va_cst_dtl18   = p_f104d.sum_sum_va_cst_dtl18,
         sum_sum_va_cst_dtl19   = p_f104d.sum_sum_va_cst_dtl19,
         sum_sum_va_cst_dtl20   = p_f104d.sum_sum_va_cst_dtl20,
         sum_sum_va_cst_dtl21   = p_f104d.sum_sum_va_cst_dtl21,
         sum_sum_va_cst_dtl22   = p_f104d.sum_sum_va_cst_dtl22,
         sum_sum_va_cst_dtl23   = p_f104d.sum_sum_va_cst_dtl23,
         sum_sum_va_cst_dtl24   = p_f104d.sum_sum_va_cst_dtl24,
         sum_sum_va_cst_dtl25   = p_f104d.sum_sum_va_cst_dtl25,
         sum_sum_va_cst_dtl26   = p_f104d.sum_sum_va_cst_dtl26,
         sum_sum_va_cst_dtl27   = p_f104d.sum_sum_va_cst_dtl27,
         sum_sum_va_cst_dtl28   = p_f104d.sum_sum_va_cst_dtl28,
         sum_sum_va_cst_dtl29   = p_f104d.sum_sum_va_cst_dtl29,
         sum_sum_va_cst_dtl30   = p_f104d.sum_sum_va_cst_dtl30,
         lock_date              = TRUNC(SYSDATE),
         lock_time              = TO_CHAR(SYSDATE, 'HH24MISS'),
--         insert_dtm             = p_f103d.insert_dtm,
--         insert_program         = p_f103d.insert_program,
--         insert_id              = p_f103d.insert_id,
         update_dtm             = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program         = c_program_name,
         update_id              = c_opr_bat
    WHERE ccn                   = p_f104d.ccn
      AND bcr_type              = p_f104d.bcr_type
      AND item                  = p_f104d.item
      AND revision              = p_f104d.revision
      AND bcr_alt               = p_f104d.bcr_alt;

  ELSE

    INSERT
    INTO c_f104d (
         ccn,
         bcr_type,
         item,
         revision,
         bcr_alt,
         cost_asof,
         mkt_slf_va_cst_dtl1,
         mkt_slf_va_cst_dtl2,
         mkt_slf_va_cst_dtl3,
         mkt_slf_va_cst_dtl4,
         mkt_slf_va_cst_dtl5,
         mkt_slf_va_cst_dtl6,
         mkt_slf_va_cst_dtl7,
         mkt_slf_va_cst_dtl8,
         mkt_slf_va_cst_dtl9,
         mkt_slf_va_cst_dtl10,
         mkt_slf_va_cst_dtl11,
         mkt_slf_va_cst_dtl12,
         mkt_slf_va_cst_dtl13,
         mkt_slf_va_cst_dtl14,
         mkt_slf_va_cst_dtl15,
         mkt_slf_va_cst_dtl16,
         mkt_slf_va_cst_dtl17,
         mkt_slf_va_cst_dtl18,
         mkt_slf_va_cst_dtl19,
         mkt_slf_va_cst_dtl20,
         mkt_slf_va_cst_dtl21,
         mkt_slf_va_cst_dtl22,
         mkt_slf_va_cst_dtl23,
         mkt_slf_va_cst_dtl24,
         mkt_slf_va_cst_dtl25,
         mkt_slf_va_cst_dtl26,
         mkt_slf_va_cst_dtl27,
         mkt_slf_va_cst_dtl28,
         mkt_slf_va_cst_dtl29,
         mkt_slf_va_cst_dtl30,
         mkt_cmp_va_cst_dtl1,
         mkt_cmp_va_cst_dtl2,
         mkt_cmp_va_cst_dtl3,
         mkt_cmp_va_cst_dtl4,
         mkt_cmp_va_cst_dtl5,
         mkt_cmp_va_cst_dtl6,
         mkt_cmp_va_cst_dtl7,
         mkt_cmp_va_cst_dtl8,
         mkt_cmp_va_cst_dtl9,
         mkt_cmp_va_cst_dtl10,
         mkt_cmp_va_cst_dtl11,
         mkt_cmp_va_cst_dtl12,
         mkt_cmp_va_cst_dtl13,
         mkt_cmp_va_cst_dtl14,
         mkt_cmp_va_cst_dtl15,
         mkt_cmp_va_cst_dtl16,
         mkt_cmp_va_cst_dtl17,
         mkt_cmp_va_cst_dtl18,
         mkt_cmp_va_cst_dtl19,
         mkt_cmp_va_cst_dtl20,
         mkt_cmp_va_cst_dtl21,
         mkt_cmp_va_cst_dtl22,
         mkt_cmp_va_cst_dtl23,
         mkt_cmp_va_cst_dtl24,
         mkt_cmp_va_cst_dtl25,
         mkt_cmp_va_cst_dtl26,
         mkt_cmp_va_cst_dtl27,
         mkt_cmp_va_cst_dtl28,
         mkt_cmp_va_cst_dtl29,
         mkt_cmp_va_cst_dtl30,
         mkt_sum_va_cst_dtl1,
         mkt_sum_va_cst_dtl2,
         mkt_sum_va_cst_dtl3,
         mkt_sum_va_cst_dtl4,
         mkt_sum_va_cst_dtl5,
         mkt_sum_va_cst_dtl6,
         mkt_sum_va_cst_dtl7,
         mkt_sum_va_cst_dtl8,
         mkt_sum_va_cst_dtl9,
         mkt_sum_va_cst_dtl10,
         mkt_sum_va_cst_dtl11,
         mkt_sum_va_cst_dtl12,
         mkt_sum_va_cst_dtl13,
         mkt_sum_va_cst_dtl14,
         mkt_sum_va_cst_dtl15,
         mkt_sum_va_cst_dtl16,
         mkt_sum_va_cst_dtl17,
         mkt_sum_va_cst_dtl18,
         mkt_sum_va_cst_dtl19,
         mkt_sum_va_cst_dtl20,
         mkt_sum_va_cst_dtl21,
         mkt_sum_va_cst_dtl22,
         mkt_sum_va_cst_dtl23,
         mkt_sum_va_cst_dtl24,
         mkt_sum_va_cst_dtl25,
         mkt_sum_va_cst_dtl26,
         mkt_sum_va_cst_dtl27,
         mkt_sum_va_cst_dtl28,
         mkt_sum_va_cst_dtl29,
         mkt_sum_va_cst_dtl30,
         dsc_slf_va_cst_dtl1,
         dsc_slf_va_cst_dtl2,
         dsc_slf_va_cst_dtl3,
         dsc_slf_va_cst_dtl4,
         dsc_slf_va_cst_dtl5,
         dsc_slf_va_cst_dtl6,
         dsc_slf_va_cst_dtl7,
         dsc_slf_va_cst_dtl8,
         dsc_slf_va_cst_dtl9,
         dsc_slf_va_cst_dtl10,
         dsc_slf_va_cst_dtl11,
         dsc_slf_va_cst_dtl12,
         dsc_slf_va_cst_dtl13,
         dsc_slf_va_cst_dtl14,
         dsc_slf_va_cst_dtl15,
         dsc_slf_va_cst_dtl16,
         dsc_slf_va_cst_dtl17,
         dsc_slf_va_cst_dtl18,
         dsc_slf_va_cst_dtl19,
         dsc_slf_va_cst_dtl20,
         dsc_slf_va_cst_dtl21,
         dsc_slf_va_cst_dtl22,
         dsc_slf_va_cst_dtl23,
         dsc_slf_va_cst_dtl24,
         dsc_slf_va_cst_dtl25,
         dsc_slf_va_cst_dtl26,
         dsc_slf_va_cst_dtl27,
         dsc_slf_va_cst_dtl28,
         dsc_slf_va_cst_dtl29,
         dsc_slf_va_cst_dtl30,
         dsc_cmp_va_cst_dtl1,
         dsc_cmp_va_cst_dtl2,
         dsc_cmp_va_cst_dtl3,
         dsc_cmp_va_cst_dtl4,
         dsc_cmp_va_cst_dtl5,
         dsc_cmp_va_cst_dtl6,
         dsc_cmp_va_cst_dtl7,
         dsc_cmp_va_cst_dtl8,
         dsc_cmp_va_cst_dtl9,
         dsc_cmp_va_cst_dtl10,
         dsc_cmp_va_cst_dtl11,
         dsc_cmp_va_cst_dtl12,
         dsc_cmp_va_cst_dtl13,
         dsc_cmp_va_cst_dtl14,
         dsc_cmp_va_cst_dtl15,
         dsc_cmp_va_cst_dtl16,
         dsc_cmp_va_cst_dtl17,
         dsc_cmp_va_cst_dtl18,
         dsc_cmp_va_cst_dtl19,
         dsc_cmp_va_cst_dtl20,
         dsc_cmp_va_cst_dtl21,
         dsc_cmp_va_cst_dtl22,
         dsc_cmp_va_cst_dtl23,
         dsc_cmp_va_cst_dtl24,
         dsc_cmp_va_cst_dtl25,
         dsc_cmp_va_cst_dtl26,
         dsc_cmp_va_cst_dtl27,
         dsc_cmp_va_cst_dtl28,
         dsc_cmp_va_cst_dtl29,
         dsc_cmp_va_cst_dtl30,
         dsc_sum_va_cst_dtl1,
         dsc_sum_va_cst_dtl2,
         dsc_sum_va_cst_dtl3,
         dsc_sum_va_cst_dtl4,
         dsc_sum_va_cst_dtl5,
         dsc_sum_va_cst_dtl6,
         dsc_sum_va_cst_dtl7,
         dsc_sum_va_cst_dtl8,
         dsc_sum_va_cst_dtl9,
         dsc_sum_va_cst_dtl10,
         dsc_sum_va_cst_dtl11,
         dsc_sum_va_cst_dtl12,
         dsc_sum_va_cst_dtl13,
         dsc_sum_va_cst_dtl14,
         dsc_sum_va_cst_dtl15,
         dsc_sum_va_cst_dtl16,
         dsc_sum_va_cst_dtl17,
         dsc_sum_va_cst_dtl18,
         dsc_sum_va_cst_dtl19,
         dsc_sum_va_cst_dtl20,
         dsc_sum_va_cst_dtl21,
         dsc_sum_va_cst_dtl22,
         dsc_sum_va_cst_dtl23,
         dsc_sum_va_cst_dtl24,
         dsc_sum_va_cst_dtl25,
         dsc_sum_va_cst_dtl26,
         dsc_sum_va_cst_dtl27,
         dsc_sum_va_cst_dtl28,
         dsc_sum_va_cst_dtl29,
         dsc_sum_va_cst_dtl30,
         sum_slf_va_cst_dtl1,
         sum_slf_va_cst_dtl2,
         sum_slf_va_cst_dtl3,
         sum_slf_va_cst_dtl4,
         sum_slf_va_cst_dtl5,
         sum_slf_va_cst_dtl6,
         sum_slf_va_cst_dtl7,
         sum_slf_va_cst_dtl8,
         sum_slf_va_cst_dtl9,
         sum_slf_va_cst_dtl10,
         sum_slf_va_cst_dtl11,
         sum_slf_va_cst_dtl12,
         sum_slf_va_cst_dtl13,
         sum_slf_va_cst_dtl14,
         sum_slf_va_cst_dtl15,
         sum_slf_va_cst_dtl16,
         sum_slf_va_cst_dtl17,
         sum_slf_va_cst_dtl18,
         sum_slf_va_cst_dtl19,
         sum_slf_va_cst_dtl20,
         sum_slf_va_cst_dtl21,
         sum_slf_va_cst_dtl22,
         sum_slf_va_cst_dtl23,
         sum_slf_va_cst_dtl24,
         sum_slf_va_cst_dtl25,
         sum_slf_va_cst_dtl26,
         sum_slf_va_cst_dtl27,
         sum_slf_va_cst_dtl28,
         sum_slf_va_cst_dtl29,
         sum_slf_va_cst_dtl30,
         sum_cmp_va_cst_dtl1,
         sum_cmp_va_cst_dtl2,
         sum_cmp_va_cst_dtl3,
         sum_cmp_va_cst_dtl4,
         sum_cmp_va_cst_dtl5,
         sum_cmp_va_cst_dtl6,
         sum_cmp_va_cst_dtl7,
         sum_cmp_va_cst_dtl8,
         sum_cmp_va_cst_dtl9,
         sum_cmp_va_cst_dtl10,
         sum_cmp_va_cst_dtl11,
         sum_cmp_va_cst_dtl12,
         sum_cmp_va_cst_dtl13,
         sum_cmp_va_cst_dtl14,
         sum_cmp_va_cst_dtl15,
         sum_cmp_va_cst_dtl16,
         sum_cmp_va_cst_dtl17,
         sum_cmp_va_cst_dtl18,
         sum_cmp_va_cst_dtl19,
         sum_cmp_va_cst_dtl20,
         sum_cmp_va_cst_dtl21,
         sum_cmp_va_cst_dtl22,
         sum_cmp_va_cst_dtl23,
         sum_cmp_va_cst_dtl24,
         sum_cmp_va_cst_dtl25,
         sum_cmp_va_cst_dtl26,
         sum_cmp_va_cst_dtl27,
         sum_cmp_va_cst_dtl28,
         sum_cmp_va_cst_dtl29,
         sum_cmp_va_cst_dtl30,
         sum_sum_va_cst_dtl1,
         sum_sum_va_cst_dtl2,
         sum_sum_va_cst_dtl3,
         sum_sum_va_cst_dtl4,
         sum_sum_va_cst_dtl5,
         sum_sum_va_cst_dtl6,
         sum_sum_va_cst_dtl7,
         sum_sum_va_cst_dtl8,
         sum_sum_va_cst_dtl9,
         sum_sum_va_cst_dtl10,
         sum_sum_va_cst_dtl11,
         sum_sum_va_cst_dtl12,
         sum_sum_va_cst_dtl13,
         sum_sum_va_cst_dtl14,
         sum_sum_va_cst_dtl15,
         sum_sum_va_cst_dtl16,
         sum_sum_va_cst_dtl17,
         sum_sum_va_cst_dtl18,
         sum_sum_va_cst_dtl19,
         sum_sum_va_cst_dtl20,
         sum_sum_va_cst_dtl21,
         sum_sum_va_cst_dtl22,
         sum_sum_va_cst_dtl23,
         sum_sum_va_cst_dtl24,
         sum_sum_va_cst_dtl25,
         sum_sum_va_cst_dtl26,
         sum_sum_va_cst_dtl27,
         sum_sum_va_cst_dtl28,
         sum_sum_va_cst_dtl29,
         sum_sum_va_cst_dtl30,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
    VALUES (
         p_f104d.ccn,
         p_f104d.bcr_type,
         p_f104d.item,
         p_f104d.revision,
         p_f104d.bcr_alt,
         p_f104d.cost_asof,
         p_f104d.mkt_slf_va_cst_dtl1,
         p_f104d.mkt_slf_va_cst_dtl2,
         p_f104d.mkt_slf_va_cst_dtl3,
         p_f104d.mkt_slf_va_cst_dtl4,
         p_f104d.mkt_slf_va_cst_dtl5,
         p_f104d.mkt_slf_va_cst_dtl6,
         p_f104d.mkt_slf_va_cst_dtl7,
         p_f104d.mkt_slf_va_cst_dtl8,
         p_f104d.mkt_slf_va_cst_dtl9,
         p_f104d.mkt_slf_va_cst_dtl10,
         p_f104d.mkt_slf_va_cst_dtl11,
         p_f104d.mkt_slf_va_cst_dtl12,
         p_f104d.mkt_slf_va_cst_dtl13,
         p_f104d.mkt_slf_va_cst_dtl14,
         p_f104d.mkt_slf_va_cst_dtl15,
         p_f104d.mkt_slf_va_cst_dtl16,
         p_f104d.mkt_slf_va_cst_dtl17,
         p_f104d.mkt_slf_va_cst_dtl18,
         p_f104d.mkt_slf_va_cst_dtl19,
         p_f104d.mkt_slf_va_cst_dtl20,
         p_f104d.mkt_slf_va_cst_dtl21,
         p_f104d.mkt_slf_va_cst_dtl22,
         p_f104d.mkt_slf_va_cst_dtl23,
         p_f104d.mkt_slf_va_cst_dtl24,
         p_f104d.mkt_slf_va_cst_dtl25,
         p_f104d.mkt_slf_va_cst_dtl26,
         p_f104d.mkt_slf_va_cst_dtl27,
         p_f104d.mkt_slf_va_cst_dtl28,
         p_f104d.mkt_slf_va_cst_dtl29,
         p_f104d.mkt_slf_va_cst_dtl30,
         p_f104d.mkt_cmp_va_cst_dtl1,
         p_f104d.mkt_cmp_va_cst_dtl2,
         p_f104d.mkt_cmp_va_cst_dtl3,
         p_f104d.mkt_cmp_va_cst_dtl4,
         p_f104d.mkt_cmp_va_cst_dtl5,
         p_f104d.mkt_cmp_va_cst_dtl6,
         p_f104d.mkt_cmp_va_cst_dtl7,
         p_f104d.mkt_cmp_va_cst_dtl8,
         p_f104d.mkt_cmp_va_cst_dtl9,
         p_f104d.mkt_cmp_va_cst_dtl10,
         p_f104d.mkt_cmp_va_cst_dtl11,
         p_f104d.mkt_cmp_va_cst_dtl12,
         p_f104d.mkt_cmp_va_cst_dtl13,
         p_f104d.mkt_cmp_va_cst_dtl14,
         p_f104d.mkt_cmp_va_cst_dtl15,
         p_f104d.mkt_cmp_va_cst_dtl16,
         p_f104d.mkt_cmp_va_cst_dtl17,
         p_f104d.mkt_cmp_va_cst_dtl18,
         p_f104d.mkt_cmp_va_cst_dtl19,
         p_f104d.mkt_cmp_va_cst_dtl20,
         p_f104d.mkt_cmp_va_cst_dtl21,
         p_f104d.mkt_cmp_va_cst_dtl22,
         p_f104d.mkt_cmp_va_cst_dtl23,
         p_f104d.mkt_cmp_va_cst_dtl24,
         p_f104d.mkt_cmp_va_cst_dtl25,
         p_f104d.mkt_cmp_va_cst_dtl26,
         p_f104d.mkt_cmp_va_cst_dtl27,
         p_f104d.mkt_cmp_va_cst_dtl28,
         p_f104d.mkt_cmp_va_cst_dtl29,
         p_f104d.mkt_cmp_va_cst_dtl30,
         p_f104d.mkt_sum_va_cst_dtl1,
         p_f104d.mkt_sum_va_cst_dtl2,
         p_f104d.mkt_sum_va_cst_dtl3,
         p_f104d.mkt_sum_va_cst_dtl4,
         p_f104d.mkt_sum_va_cst_dtl5,
         p_f104d.mkt_sum_va_cst_dtl6,
         p_f104d.mkt_sum_va_cst_dtl7,
         p_f104d.mkt_sum_va_cst_dtl8,
         p_f104d.mkt_sum_va_cst_dtl9,
         p_f104d.mkt_sum_va_cst_dtl10,
         p_f104d.mkt_sum_va_cst_dtl11,
         p_f104d.mkt_sum_va_cst_dtl12,
         p_f104d.mkt_sum_va_cst_dtl13,
         p_f104d.mkt_sum_va_cst_dtl14,
         p_f104d.mkt_sum_va_cst_dtl15,
         p_f104d.mkt_sum_va_cst_dtl16,
         p_f104d.mkt_sum_va_cst_dtl17,
         p_f104d.mkt_sum_va_cst_dtl18,
         p_f104d.mkt_sum_va_cst_dtl19,
         p_f104d.mkt_sum_va_cst_dtl20,
         p_f104d.mkt_sum_va_cst_dtl21,
         p_f104d.mkt_sum_va_cst_dtl22,
         p_f104d.mkt_sum_va_cst_dtl23,
         p_f104d.mkt_sum_va_cst_dtl24,
         p_f104d.mkt_sum_va_cst_dtl25,
         p_f104d.mkt_sum_va_cst_dtl26,
         p_f104d.mkt_sum_va_cst_dtl27,
         p_f104d.mkt_sum_va_cst_dtl28,
         p_f104d.mkt_sum_va_cst_dtl29,
         p_f104d.mkt_sum_va_cst_dtl30,
         p_f104d.dsc_slf_va_cst_dtl1,
         p_f104d.dsc_slf_va_cst_dtl2,
         p_f104d.dsc_slf_va_cst_dtl3,
         p_f104d.dsc_slf_va_cst_dtl4,
         p_f104d.dsc_slf_va_cst_dtl5,
         p_f104d.dsc_slf_va_cst_dtl6,
         p_f104d.dsc_slf_va_cst_dtl7,
         p_f104d.dsc_slf_va_cst_dtl8,
         p_f104d.dsc_slf_va_cst_dtl9,
         p_f104d.dsc_slf_va_cst_dtl10,
         p_f104d.dsc_slf_va_cst_dtl11,
         p_f104d.dsc_slf_va_cst_dtl12,
         p_f104d.dsc_slf_va_cst_dtl13,
         p_f104d.dsc_slf_va_cst_dtl14,
         p_f104d.dsc_slf_va_cst_dtl15,
         p_f104d.dsc_slf_va_cst_dtl16,
         p_f104d.dsc_slf_va_cst_dtl17,
         p_f104d.dsc_slf_va_cst_dtl18,
         p_f104d.dsc_slf_va_cst_dtl19,
         p_f104d.dsc_slf_va_cst_dtl20,
         p_f104d.dsc_slf_va_cst_dtl21,
         p_f104d.dsc_slf_va_cst_dtl22,
         p_f104d.dsc_slf_va_cst_dtl23,
         p_f104d.dsc_slf_va_cst_dtl24,
         p_f104d.dsc_slf_va_cst_dtl25,
         p_f104d.dsc_slf_va_cst_dtl26,
         p_f104d.dsc_slf_va_cst_dtl27,
         p_f104d.dsc_slf_va_cst_dtl28,
         p_f104d.dsc_slf_va_cst_dtl29,
         p_f104d.dsc_slf_va_cst_dtl30,
         p_f104d.dsc_cmp_va_cst_dtl1,
         p_f104d.dsc_cmp_va_cst_dtl2,
         p_f104d.dsc_cmp_va_cst_dtl3,
         p_f104d.dsc_cmp_va_cst_dtl4,
         p_f104d.dsc_cmp_va_cst_dtl5,
         p_f104d.dsc_cmp_va_cst_dtl6,
         p_f104d.dsc_cmp_va_cst_dtl7,
         p_f104d.dsc_cmp_va_cst_dtl8,
         p_f104d.dsc_cmp_va_cst_dtl9,
         p_f104d.dsc_cmp_va_cst_dtl10,
         p_f104d.dsc_cmp_va_cst_dtl11,
         p_f104d.dsc_cmp_va_cst_dtl12,
         p_f104d.dsc_cmp_va_cst_dtl13,
         p_f104d.dsc_cmp_va_cst_dtl14,
         p_f104d.dsc_cmp_va_cst_dtl15,
         p_f104d.dsc_cmp_va_cst_dtl16,
         p_f104d.dsc_cmp_va_cst_dtl17,
         p_f104d.dsc_cmp_va_cst_dtl18,
         p_f104d.dsc_cmp_va_cst_dtl19,
         p_f104d.dsc_cmp_va_cst_dtl20,
         p_f104d.dsc_cmp_va_cst_dtl21,
         p_f104d.dsc_cmp_va_cst_dtl22,
         p_f104d.dsc_cmp_va_cst_dtl23,
         p_f104d.dsc_cmp_va_cst_dtl24,
         p_f104d.dsc_cmp_va_cst_dtl25,
         p_f104d.dsc_cmp_va_cst_dtl26,
         p_f104d.dsc_cmp_va_cst_dtl27,
         p_f104d.dsc_cmp_va_cst_dtl28,
         p_f104d.dsc_cmp_va_cst_dtl29,
         p_f104d.dsc_cmp_va_cst_dtl30,
         p_f104d.dsc_sum_va_cst_dtl1,
         p_f104d.dsc_sum_va_cst_dtl2,
         p_f104d.dsc_sum_va_cst_dtl3,
         p_f104d.dsc_sum_va_cst_dtl4,
         p_f104d.dsc_sum_va_cst_dtl5,
         p_f104d.dsc_sum_va_cst_dtl6,
         p_f104d.dsc_sum_va_cst_dtl7,
         p_f104d.dsc_sum_va_cst_dtl8,
         p_f104d.dsc_sum_va_cst_dtl9,
         p_f104d.dsc_sum_va_cst_dtl10,
         p_f104d.dsc_sum_va_cst_dtl11,
         p_f104d.dsc_sum_va_cst_dtl12,
         p_f104d.dsc_sum_va_cst_dtl13,
         p_f104d.dsc_sum_va_cst_dtl14,
         p_f104d.dsc_sum_va_cst_dtl15,
         p_f104d.dsc_sum_va_cst_dtl16,
         p_f104d.dsc_sum_va_cst_dtl17,
         p_f104d.dsc_sum_va_cst_dtl18,
         p_f104d.dsc_sum_va_cst_dtl19,
         p_f104d.dsc_sum_va_cst_dtl20,
         p_f104d.dsc_sum_va_cst_dtl21,
         p_f104d.dsc_sum_va_cst_dtl22,
         p_f104d.dsc_sum_va_cst_dtl23,
         p_f104d.dsc_sum_va_cst_dtl24,
         p_f104d.dsc_sum_va_cst_dtl25,
         p_f104d.dsc_sum_va_cst_dtl26,
         p_f104d.dsc_sum_va_cst_dtl27,
         p_f104d.dsc_sum_va_cst_dtl28,
         p_f104d.dsc_sum_va_cst_dtl29,
         p_f104d.dsc_sum_va_cst_dtl30,
         p_f104d.sum_slf_va_cst_dtl1,
         p_f104d.sum_slf_va_cst_dtl2,
         p_f104d.sum_slf_va_cst_dtl3,
         p_f104d.sum_slf_va_cst_dtl4,
         p_f104d.sum_slf_va_cst_dtl5,
         p_f104d.sum_slf_va_cst_dtl6,
         p_f104d.sum_slf_va_cst_dtl7,
         p_f104d.sum_slf_va_cst_dtl8,
         p_f104d.sum_slf_va_cst_dtl9,
         p_f104d.sum_slf_va_cst_dtl10,
         p_f104d.sum_slf_va_cst_dtl11,
         p_f104d.sum_slf_va_cst_dtl12,
         p_f104d.sum_slf_va_cst_dtl13,
         p_f104d.sum_slf_va_cst_dtl14,
         p_f104d.sum_slf_va_cst_dtl15,
         p_f104d.sum_slf_va_cst_dtl16,
         p_f104d.sum_slf_va_cst_dtl17,
         p_f104d.sum_slf_va_cst_dtl18,
         p_f104d.sum_slf_va_cst_dtl19,
         p_f104d.sum_slf_va_cst_dtl20,
         p_f104d.sum_slf_va_cst_dtl21,
         p_f104d.sum_slf_va_cst_dtl22,
         p_f104d.sum_slf_va_cst_dtl23,
         p_f104d.sum_slf_va_cst_dtl24,
         p_f104d.sum_slf_va_cst_dtl25,
         p_f104d.sum_slf_va_cst_dtl26,
         p_f104d.sum_slf_va_cst_dtl27,
         p_f104d.sum_slf_va_cst_dtl28,
         p_f104d.sum_slf_va_cst_dtl29,
         p_f104d.sum_slf_va_cst_dtl30,
         p_f104d.sum_cmp_va_cst_dtl1,
         p_f104d.sum_cmp_va_cst_dtl2,
         p_f104d.sum_cmp_va_cst_dtl3,
         p_f104d.sum_cmp_va_cst_dtl4,
         p_f104d.sum_cmp_va_cst_dtl5,
         p_f104d.sum_cmp_va_cst_dtl6,
         p_f104d.sum_cmp_va_cst_dtl7,
         p_f104d.sum_cmp_va_cst_dtl8,
         p_f104d.sum_cmp_va_cst_dtl9,
         p_f104d.sum_cmp_va_cst_dtl10,
         p_f104d.sum_cmp_va_cst_dtl11,
         p_f104d.sum_cmp_va_cst_dtl12,
         p_f104d.sum_cmp_va_cst_dtl13,
         p_f104d.sum_cmp_va_cst_dtl14,
         p_f104d.sum_cmp_va_cst_dtl15,
         p_f104d.sum_cmp_va_cst_dtl16,
         p_f104d.sum_cmp_va_cst_dtl17,
         p_f104d.sum_cmp_va_cst_dtl18,
         p_f104d.sum_cmp_va_cst_dtl19,
         p_f104d.sum_cmp_va_cst_dtl20,
         p_f104d.sum_cmp_va_cst_dtl21,
         p_f104d.sum_cmp_va_cst_dtl22,
         p_f104d.sum_cmp_va_cst_dtl23,
         p_f104d.sum_cmp_va_cst_dtl24,
         p_f104d.sum_cmp_va_cst_dtl25,
         p_f104d.sum_cmp_va_cst_dtl26,
         p_f104d.sum_cmp_va_cst_dtl27,
         p_f104d.sum_cmp_va_cst_dtl28,
         p_f104d.sum_cmp_va_cst_dtl29,
         p_f104d.sum_cmp_va_cst_dtl30,
         p_f104d.sum_sum_va_cst_dtl1,
         p_f104d.sum_sum_va_cst_dtl2,
         p_f104d.sum_sum_va_cst_dtl3,
         p_f104d.sum_sum_va_cst_dtl4,
         p_f104d.sum_sum_va_cst_dtl5,
         p_f104d.sum_sum_va_cst_dtl6,
         p_f104d.sum_sum_va_cst_dtl7,
         p_f104d.sum_sum_va_cst_dtl8,
         p_f104d.sum_sum_va_cst_dtl9,
         p_f104d.sum_sum_va_cst_dtl10,
         p_f104d.sum_sum_va_cst_dtl11,
         p_f104d.sum_sum_va_cst_dtl12,
         p_f104d.sum_sum_va_cst_dtl13,
         p_f104d.sum_sum_va_cst_dtl14,
         p_f104d.sum_sum_va_cst_dtl15,
         p_f104d.sum_sum_va_cst_dtl16,
         p_f104d.sum_sum_va_cst_dtl17,
         p_f104d.sum_sum_va_cst_dtl18,
         p_f104d.sum_sum_va_cst_dtl19,
         p_f104d.sum_sum_va_cst_dtl20,
         p_f104d.sum_sum_va_cst_dtl21,
         p_f104d.sum_sum_va_cst_dtl22,
         p_f104d.sum_sum_va_cst_dtl23,
         p_f104d.sum_sum_va_cst_dtl24,
         p_f104d.sum_sum_va_cst_dtl25,
         p_f104d.sum_sum_va_cst_dtl26,
         p_f104d.sum_sum_va_cst_dtl27,
         p_f104d.sum_sum_va_cst_dtl28,
         p_f104d.sum_sum_va_cst_dtl29,
         p_f104d.sum_sum_va_cst_dtl30,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f104d;

END C_F1204Q;
/
