CREATE OR REPLACE PACKAGE GLOVIA.C_Y0204Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 標準原価積上情報初期設定NEW
  概要   : [品目マスタ]からLLCの降順に品目を抽出し、[原価品目]から原価を取得し、
           [部品表]から下位構成情報を取得して原価を積み上げ、[標準原価積上情報]
           および[標準原価積上情報（内訳）]に設定する。
           ただし、[購買単価調達費内訳]が設定されている品目については、当該
           データの自品番付加価値内訳に反映する。
           [標準原価積上情報]および[標準原価積上情報（内訳）]の現行'STD'情報は、
           'PRV'に退避する。
  名前   : C_Y0204Q
  履歴   :
    2014-11-05  FW)MAKITA    新規作成  V1.001
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_y0204q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2)
    RETURN NUMBER;

END C_Y0204Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_Y0204Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_Y0204Q';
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
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_prv            CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：前期（標準）
  c_bcr_type_cur            CONSTANT VARCHAR2(3) := 'CUR';    -- BCR種別：現在
  c_max_past                CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD'); -- 最大過去
  c_max_future              CONSTANT DATE := TO_DATE('20991231', 'YYYYMMDD'); -- 最大未来
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [品目マスタ] から [原価品目] を検索するカーソル
  CURSOR cu_item_ccn(x_ccn item_ccn.ccn%TYPE) IS
    SELECT q.ccn,
           q.item,
           q.revision,
           q.make,
           q.phantom,
           CASE WHEN q.buy_um <> q.stock_um THEN
               NVL(ci.user_num3, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0)
             ELSE
               NVL(ci.user_num3, 0)
           END AS unit_cost,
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
--         0 AS mkt_va_cost_dtl30,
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
           NVL(case when f5i.ccn is null then f5.va_cost1 else f5i.va_cost1 end, 0) AS make_va_cost1,
           NVL(case when f5i.ccn is null then f5.va_cost2 else f5i.va_cost2 end, 0) AS make_va_cost2,
           NVL(case when f5i.ccn is null then f5.va_cost3 else f5i.va_cost3 end, 0) AS make_va_cost3,
           NVL(case when f5i.ccn is null then f5.va_cost4 else f5i.va_cost4 end, 0) AS make_va_cost4,
           NVL(case when f5i.ccn is null then f5.va_cost5 else f5i.va_cost5 end, 0) AS make_va_cost5,
           NVL(case when f5i.ccn is null then f5.va_cost6 else f5i.va_cost6 end, 0) AS make_va_cost6,
           NVL(case when f5i.ccn is null then f5.va_cost7 else f5i.va_cost7 end, 0) AS make_va_cost7,
           NVL(case when f5i.ccn is null then f5.va_cost8 else f5i.va_cost8 end, 0) AS make_va_cost8,
           NVL(case when f5i.ccn is null then f5.va_cost9 else f5i.va_cost9 end, 0) AS make_va_cost9,
           NVL(case when f5i.ccn is null then f5.va_cost10 else f5i.va_cost10 end, 0) AS make_va_cost10,
           NVL(case when f5i.ccn is null then f5.va_cost11 else f5i.va_cost11 end, 0) AS make_va_cost11,
           NVL(case when f5i.ccn is null then f5.va_cost12 else f5i.va_cost12 end, 0) AS make_va_cost12,
           NVL(case when f5i.ccn is null then f5.va_cost13 else f5i.va_cost13 end, 0) AS make_va_cost13,
           NVL(case when f5i.ccn is null then f5.va_cost14 else f5i.va_cost14 end, 0) AS make_va_cost14,
           NVL(case when f5i.ccn is null then f5.va_cost15 else f5i.va_cost15 end, 0) AS make_va_cost15,
           NVL(case when f5i.ccn is null then f5.va_cost16 else f5i.va_cost16 end, 0) AS make_va_cost16,
           NVL(case when f5i.ccn is null then f5.va_cost17 else f5i.va_cost17 end, 0) AS make_va_cost17,
           NVL(case when f5i.ccn is null then f5.va_cost18 else f5i.va_cost18 end, 0) AS make_va_cost18,
           NVL(case when f5i.ccn is null then f5.va_cost19 else f5i.va_cost19 end, 0) AS make_va_cost19,
           NVL(case when f6i.ccn is null then f6.va_cost1 else f6i.va_cost1 end, 0) AS target_va_cost1,
           NVL(case when f6i.ccn is null then f6.va_cost2 else f6i.va_cost2 end, 0) AS target_va_cost2,
           NVL(case when f6i.ccn is null then f6.va_cost3 else f6i.va_cost3 end, 0) AS target_va_cost3,
           NVL(case when f6i.ccn is null then f6.va_cost4 else f6i.va_cost4 end, 0) AS target_va_cost4,
           NVL(case when f6i.ccn is null then f6.va_cost5 else f6i.va_cost5 end, 0) AS target_va_cost5,
           NVL(case when f6i.ccn is null then f6.va_cost6 else f6i.va_cost6 end, 0) AS target_va_cost6,
           NVL(case when f6i.ccn is null then f6.va_cost7 else f6i.va_cost7 end, 0) AS target_va_cost7,
           NVL(case when f6i.ccn is null then f6.va_cost8 else f6i.va_cost8 end, 0) AS target_va_cost8,
           NVL(case when f6i.ccn is null then f6.va_cost9 else f6i.va_cost9 end, 0) AS target_va_cost9,
           NVL(case when f6i.ccn is null then f6.va_cost10 else f6i.va_cost10 end, 0) AS target_va_cost10,
           NVL(case when f6i.ccn is null then f6.va_cost11 else f6i.va_cost11 end, 0) AS target_va_cost11,
           NVL(case when f6i.ccn is null then f6.va_cost12 else f6i.va_cost12 end, 0) AS target_va_cost12,
           NVL(case when f6i.ccn is null then f6.va_cost13 else f6i.va_cost13 end, 0) AS target_va_cost13,
           NVL(case when f6i.ccn is null then f6.va_cost14 else f6i.va_cost14 end, 0) AS target_va_cost14,
           NVL(case when f6i.ccn is null then f6.va_cost15 else f6i.va_cost15 end, 0) AS target_va_cost15,
           NVL(case when f6i.ccn is null then f6.va_cost16 else f6i.va_cost16 end, 0) AS target_va_cost16,
           NVL(case when f6i.ccn is null then f6.va_cost17 else f6i.va_cost17 end, 0) AS target_va_cost17,
           NVL(case when f6i.ccn is null then f6.va_cost18 else f6i.va_cost18 end, 0) AS target_va_cost18,
           NVL(case when f6i.ccn is null then f6.va_cost19 else f6i.va_cost19 end, 0) AS target_va_cost19,
           NVL(case when f6i.ccn is null then f6.va_cost20 else f6i.va_cost20 end, 0) AS target_va_cost20,
           NVL(f6i.except, c_glovia_null_string) AS target_except,
           NVL2(NVL(f6i.ccn, f6.ccn), c_glovia_yes, c_glovia_null_string)  AS target_exists
      FROM (
             SELECT i.ccn,
                    i.item,
                    i.revision,
                    i.llc,
                    i.make,
                    i.phantom,
                    i.buy_um,
                    i.stock_um,
                    SUBSTR(a.user_alpha1, 1, 4) AS zone_cd
               FROM item_ccn i
              INNER JOIN c_a105d a
                 ON a.ccn      = i.ccn
                AND a.item     = i.item
                AND a.revision = i.revision
              WHERE i.ccn = x_ccn
                AND ( i.make       = c_glovia_yes    -- 製造品
                   OR a.direct_div = c_glovia_yes )  -- 購入品直材
           ) q
      LEFT JOIN cost_itm ci                     -- [原価品目]
        ON ci.ccn      = q.ccn
       AND ci.bcr_type = c_bcr_type_std
       AND ci.item     = q.item
       AND ci.revision = q.revision
       AND ci.bcr_alt  = c_glovia_null_string
       AND q.make      = c_glovia_null_string
      LEFT JOIN c_f105d f5                      -- [ゾーン/工程標準付加価値単価]
        ON f5.ccn          = q.ccn
       AND f5.zone_cd      = q.zone_cd
       AND f5.budget_group = c_budget_group_all
       AND f5.item         = ' '
       AND f5.revision     = ' '
       AND q.make          = c_glovia_yes
      LEFT JOIN c_f105d f5i                      -- [ゾーン/工程標準付加価値単価]
        ON f5i.ccn          = q.ccn
       AND f5i.zone_cd      = q.zone_cd
       AND f5i.budget_group = c_budget_group_all
       AND f5i.item         = q.item
       AND f5i.revision     = q.revision
       AND q.make          = c_glovia_yes
      LEFT JOIN c_f106d f6                      -- [品目標準付加価値原価]
        ON f6.ccn      = q.ccn
       AND f6.zone     = q.zone_cd
       AND f6.item     = c_glovia_null_string
       AND f6.revision = c_glovia_null_string
      LEFT JOIN c_f106d f6i                      -- [品目標準付加価値原価]
        ON f6i.ccn      = q.ccn
       AND f6i.zone     = q.zone_cd
       AND f6i.item     = q.item
       AND f6i.revision = q.revision
      LEFT JOIN um_itm_s uis
        ON uis.item       = q.item
       AND uis.revision   = q.revision
       AND uis.um_itm_in  = q.buy_um
       AND uis.um_itm_out = q.stock_um
      LEFT JOIN um_gen_s ugs
        ON ugs.um_in      = q.buy_um
       AND ugs.um_out     = q.stock_um
      ORDER BY q.llc DESC,
              q.item ASC,
              q.revision ASC;

  -- [部品表] から下位構成品の [標準原価積上情報], [標準原価積上情報（内訳）] を検索するカーソル
  CURSOR cu_bom(
    x_ccn           bom.ccn%TYPE,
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
           q.sel_dummy_flg
      FROM (
           SELECT b.ccn,
                  b.comp_item,
                  b.comp_rev,
                  b.comp_qty,
                  b.bom_useq,
                  j.phantom,
                  SUBSTR(j.user2, 1, 1) AS sel_dummy_flg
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
                      SELECT *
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
       AND f3.bcr_type = c_bcr_type_std
       AND f3.item     = q.comp_item
       AND f3.revision = q.comp_rev
       AND f3.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f104d f4                      -- [標準原価積上情報（内訳）]
        ON f4.ccn      = q.ccn
       AND f4.bcr_type = c_bcr_type_std
       AND f4.item     = q.comp_item
       AND f4.revision = q.comp_rev
       AND f4.bcr_alt  = c_glovia_null_string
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
    p_jobcode   IN  VARCHAR2,
    p_ccn       IN  VARCHAR2,
    p_ret_code  OUT NUMBER);

  -- [標準原価積上情報] 退避
  PROCEDURE pr_backup_f103d(p_ccn IN c_f103d.ccn%TYPE);

  -- [標準原価積上情報（内訳）] 退避
  PROCEDURE pr_backup_f104d(p_ccn IN c_f104d.ccn%TYPE);

  -- [標準原価積上情報] 設定
  PROCEDURE pr_setup_f103d(
    p_item_info     IN  cu_item_ccn%ROWTYPE,
    p_posting_date  IN  c_f103d.cost_asof%TYPE,
    p_f103d         OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 設定
  PROCEDURE pr_setup_f104d(
    p_item_info     IN  cu_item_ccn%ROWTYPE,
    p_posting_date  IN  c_f104d.cost_asof%TYPE,
    p_f104d         OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 積上げ
  PROCEDURE pr_rollup_f103d(
    p_make        IN     item_ccn.make%TYPE,
    p_comp_info   IN     cu_bom%ROWTYPE,
    p_f103d       IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 積上げ
  PROCEDURE pr_rollup_f104d(
    p_make        IN     item_ccn.make%TYPE,
    p_comp_info   IN     cu_bom%ROWTYPE,
    p_f104d       IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 合計値算出
  PROCEDURE pr_sumup_f103d(p_f103d IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報] 各値補正
  PROCEDURE pr_edit_f103d(
    p_item_info     IN     cu_item_ccn%ROWTYPE,
    p_f103d         IN OUT c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 合計値算出
  PROCEDURE pr_sumup_f104d(p_f104d IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 各値補正
  PROCEDURE pr_edit_f104d(
    p_arrange       IN     NUMBER,
    p_f104d         IN OUT c_f104d%ROWTYPE);

  -- [標準原価積上情報] 追加
  PROCEDURE pr_add_f103d(p_f103d IN c_f103d%ROWTYPE);

  -- [標準原価積上情報（内訳）] 追加
  PROCEDURE pr_add_f104d(p_f104d IN c_f104d%ROWTYPE);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_y0204q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_y0204q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_y0204q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（原価積上計算）
  pr_main(p_jobcode, p_ccn, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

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

    RETURN c_ret_code_error;

END fn_y0204q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理（原価積上計算）
  概要   : [品目マスタ]から全ての直材の品目をLLCの降順で取得し、標準原価および
           標準直接材料費内訳を積み上げる。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode  : IN  ジョブコード
    p_ccn      : IN  会社コード
    p_ret_code : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode   IN  VARCHAR2,
  p_ccn       IN  VARCHAR2,
  p_ret_code  OUT NUMBER)
IS

  v_posting_date      DATE;                     -- 作業用処理日
  v_f103d             c_f103d%ROWTYPE;          -- [標準原価積上情報]作業用レコード
  v_f104d             c_f104d%ROWTYPE;          -- [標準原価積上情報（内訳）]作業用レコード
  v_add_count         NUMBER(6);                -- 追加件数
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_arrange           NUMBER(15,4);             -- 材料費補正値

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 処理日（処理対象年月末日）を算出
  v_posting_date := TRUNC(SYSDATE);

  -- [標準原価積上情報] を退避
  pr_backup_f103d(p_ccn);

  -- [標準原価積上情報（内訳）] を退避
  pr_backup_f104d(p_ccn);

  -- [品目マスタ] から [原価品目] を抽出
  v_add_count := 0;
  FOR rec_item IN cu_item_ccn(p_ccn) LOOP

    -- [原価品目] から [標準原価積上情報] を設定
    pr_setup_f103d(rec_item, v_posting_date, v_f103d);

    -- [原価品目] から [標準原価積上情報（内訳）] を設定
    pr_setup_f104d(rec_item, v_posting_date, v_f104d);

    -- [部品表] から下位構成品の [標準原価積上情報], [標準原価積上情報（内訳）] を抽出
    FOR rec_comp IN cu_bom(
      p_ccn,
      rec_item.item,
      rec_item.revision,
      v_posting_date)
    LOOP

      -- [標準原価積上情報] を積上げ
      pr_rollup_f103d(rec_item.make, rec_comp, v_f103d);

      -- [標準原価積上情報（内訳）] を積上げ
      pr_rollup_f104d(rec_item.make, rec_comp, v_f104d);

      -- 親品目がダミー品で選択フラグがONならば、先頭エントリのみ処理してループ脱出
      EXIT WHEN rec_comp.phantom = c_glovia_yes AND rec_comp.sel_dummy_flg = c_glovia_yes;

    END LOOP;

    -- [標準原価積上情報] の各種合計値を算出
    pr_sumup_f103d(v_f103d);

    IF rec_item.target_exists = c_glovia_yes AND rec_item.target_except = c_glovia_null_string THEN
        -- 材料費補正値の保管
        v_arrange := rec_item.target_va_cost1 - v_f103d.sum_va_cost1;

        -- [標準原価積上情報] の各種値を実際の値に補正
        pr_edit_f103d(rec_item, v_f103d);
    END IF;

    -- [標準原価積上情報] を追加
    pr_add_f103d(v_f103d);

    -- [標準原価積上情報（内訳）] の各種合計値を算出
    pr_sumup_f104d(v_f104d);

    IF rec_item.target_exists = c_glovia_yes AND rec_item.target_except = c_glovia_null_string THEN
        -- [標準原価積上情報（内訳）] の各種値を実際の値に補正
        pr_edit_f104d(v_arrange, v_f104d);
    END IF;

    -- [標準原価積上情報（内訳）] を追加
    pr_add_f104d(v_f104d);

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

<<lb_error_exit>>
  ROLLBACK;

  --!★異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 退避
  概要   : [標準原価積上情報] を退避する。
  名前   : pr_backup_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
*******************************************************************************/
PROCEDURE pr_backup_f103d(p_ccn IN c_f103d.ccn%TYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f103d       VARCHAR2(1);              -- 作業用[標準原価積上情報]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_backup_f103d';

  -- [標準原価積上情報](STD) 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f103d
      FROM c_f103d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_std
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f103d := c_glovia_null_string;
  END;

  IF v_exist_f103d = c_glovia_yes THEN
    -- [標準原価積上情報](STD) が存在する場合

    -- [標準原価積上情報](PRV) を削除
    DELETE
      FROM c_f103d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_prv;

    -- [標準原価積上情報](STD) を退避(PRV)
    UPDATE c_f103d f
       SET bcr_type       = c_bcr_type_prv,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = c_program_name,
           update_id      = c_opr_bat
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_std;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_backup_f103d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報（内訳）] 退避
  概要   : [標準原価積上情報（内訳）] を退避する。
  名前   : pr_backup_f104d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
*******************************************************************************/
PROCEDURE pr_backup_f104d(p_ccn IN c_f104d.ccn%TYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f104d       VARCHAR2(1);              -- 作業用[標準原価積上情報（内訳）]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_backup_f104d';

  -- [標準原価積上情報（内訳）](STD) 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f104d
      FROM c_f104d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_std
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f104d := c_glovia_null_string;
  END;

  IF v_exist_f104d = c_glovia_yes THEN
    -- [標準原価積上情報（内訳）](STD) が存在する場合

    -- [標準原価積上情報（内訳）](PRV) を削除
    DELETE
      FROM c_f104d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_prv;

    -- [標準原価積上情報（内訳）](STD) を退避(PRV)
    UPDATE c_f104d f
       SET bcr_type       = c_bcr_type_prv,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = c_program_name,
           update_id      = c_opr_bat
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = c_bcr_type_std;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_backup_f104d;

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

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f103d';

  p_f103d.ccn       := p_item_info.ccn;
  p_f103d.bcr_type  := c_bcr_type_std;
  p_f103d.item      := p_item_info.item;
  p_f103d.revision  := p_item_info.revision;
  p_f103d.bcr_alt   := c_glovia_null_string;
  p_f103d.cost_asof := p_posting_date;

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

      p_f103d.self_va_cost1 := p_item_info.make_va_cost1;
      p_f103d.self_va_cost2 := p_item_info.make_va_cost2;
      p_f103d.self_va_cost3 := p_item_info.make_va_cost3;
      p_f103d.self_va_cost4 := p_item_info.make_va_cost4;
      p_f103d.self_va_cost5 := p_item_info.make_va_cost5;
      p_f103d.self_va_cost6 := p_item_info.make_va_cost6;
      p_f103d.self_va_cost7 := p_item_info.make_va_cost7;
      p_f103d.self_va_cost8 := p_item_info.make_va_cost8;
      p_f103d.self_va_cost9 := p_item_info.make_va_cost9;
      p_f103d.self_va_cost10 := p_item_info.make_va_cost10;
      p_f103d.self_va_cost11 := p_item_info.make_va_cost11;
      p_f103d.self_va_cost12 := p_item_info.make_va_cost12;
      p_f103d.self_va_cost13 := p_item_info.make_va_cost13;
      p_f103d.self_va_cost14 := p_item_info.make_va_cost14;
      p_f103d.self_va_cost15 := p_item_info.make_va_cost15;
      p_f103d.self_va_cost16 := p_item_info.make_va_cost16;
      p_f103d.self_va_cost17 := p_item_info.make_va_cost17;
      p_f103d.self_va_cost18 := p_item_info.make_va_cost18;
      p_f103d.self_va_cost19 := p_item_info.make_va_cost19;

    END IF;

  ELSE
    -- 品目が購入品の場合

    p_f103d.self_va_cost1 := p_item_info.unit_cost;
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
  p_f104d.bcr_type  := c_bcr_type_std;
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

    p_f104d.mkt_slf_va_cst_dtl1 := p_item_info.mkt_va_cost_dtl1;
    p_f104d.mkt_slf_va_cst_dtl2 := p_item_info.mkt_va_cost_dtl2;
    p_f104d.mkt_slf_va_cst_dtl3 := p_item_info.mkt_va_cost_dtl3;
    p_f104d.mkt_slf_va_cst_dtl4 := p_item_info.mkt_va_cost_dtl4;
    p_f104d.mkt_slf_va_cst_dtl5 := p_item_info.mkt_va_cost_dtl5;
    p_f104d.mkt_slf_va_cst_dtl6 := p_item_info.mkt_va_cost_dtl6;
    p_f104d.mkt_slf_va_cst_dtl7 := p_item_info.mkt_va_cost_dtl7;
    p_f104d.mkt_slf_va_cst_dtl8 := p_item_info.mkt_va_cost_dtl8;
    p_f104d.mkt_slf_va_cst_dtl9 := p_item_info.mkt_va_cost_dtl9;
    p_f104d.mkt_slf_va_cst_dtl10 := p_item_info.mkt_va_cost_dtl10;
    p_f104d.mkt_slf_va_cst_dtl11 := p_item_info.mkt_va_cost_dtl11;
    p_f104d.mkt_slf_va_cst_dtl12 := p_item_info.mkt_va_cost_dtl12;
    p_f104d.mkt_slf_va_cst_dtl13 := p_item_info.mkt_va_cost_dtl13;
    p_f104d.mkt_slf_va_cst_dtl14 := p_item_info.mkt_va_cost_dtl14;
    p_f104d.mkt_slf_va_cst_dtl15 := p_item_info.mkt_va_cost_dtl15;
    p_f104d.mkt_slf_va_cst_dtl16 := p_item_info.mkt_va_cost_dtl16;
    p_f104d.mkt_slf_va_cst_dtl17 := p_item_info.mkt_va_cost_dtl17;
    p_f104d.mkt_slf_va_cst_dtl18 := p_item_info.mkt_va_cost_dtl18;
    p_f104d.mkt_slf_va_cst_dtl19 := p_item_info.mkt_va_cost_dtl19;
    p_f104d.mkt_slf_va_cst_dtl20 := p_item_info.mkt_va_cost_dtl20;
    p_f104d.mkt_slf_va_cst_dtl21 := p_item_info.mkt_va_cost_dtl21;
    p_f104d.mkt_slf_va_cst_dtl22 := p_item_info.mkt_va_cost_dtl22;
    p_f104d.mkt_slf_va_cst_dtl23 := p_item_info.mkt_va_cost_dtl23;
    p_f104d.mkt_slf_va_cst_dtl24 := p_item_info.mkt_va_cost_dtl24;
    p_f104d.mkt_slf_va_cst_dtl25 := p_item_info.mkt_va_cost_dtl25;
    p_f104d.mkt_slf_va_cst_dtl26 := p_item_info.mkt_va_cost_dtl26;
    p_f104d.mkt_slf_va_cst_dtl27 := p_item_info.mkt_va_cost_dtl27;
    p_f104d.mkt_slf_va_cst_dtl28 := p_item_info.mkt_va_cost_dtl28;
    p_f104d.mkt_slf_va_cst_dtl29 := p_item_info.mkt_va_cost_dtl29;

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

    p_f104d.dsc_slf_va_cst_dtl1 := p_item_info.dsc_va_cost_dtl1;
    p_f104d.dsc_slf_va_cst_dtl2 := p_item_info.dsc_va_cost_dtl2;
    p_f104d.dsc_slf_va_cst_dtl3 := p_item_info.dsc_va_cost_dtl3;
    p_f104d.dsc_slf_va_cst_dtl4 := p_item_info.dsc_va_cost_dtl4;
    p_f104d.dsc_slf_va_cst_dtl5 := p_item_info.dsc_va_cost_dtl5;
    p_f104d.dsc_slf_va_cst_dtl6 := p_item_info.dsc_va_cost_dtl6;
    p_f104d.dsc_slf_va_cst_dtl7 := p_item_info.dsc_va_cost_dtl7;
    p_f104d.dsc_slf_va_cst_dtl8 := p_item_info.dsc_va_cost_dtl8;
    p_f104d.dsc_slf_va_cst_dtl9 := p_item_info.dsc_va_cost_dtl9;
    p_f104d.dsc_slf_va_cst_dtl10 := p_item_info.dsc_va_cost_dtl10;
    p_f104d.dsc_slf_va_cst_dtl11 := p_item_info.dsc_va_cost_dtl11;
    p_f104d.dsc_slf_va_cst_dtl12 := p_item_info.dsc_va_cost_dtl12;
    p_f104d.dsc_slf_va_cst_dtl13 := p_item_info.dsc_va_cost_dtl13;
    p_f104d.dsc_slf_va_cst_dtl14 := p_item_info.dsc_va_cost_dtl14;
    p_f104d.dsc_slf_va_cst_dtl15 := p_item_info.dsc_va_cost_dtl15;
    p_f104d.dsc_slf_va_cst_dtl16 := p_item_info.dsc_va_cost_dtl16;
    p_f104d.dsc_slf_va_cst_dtl17 := p_item_info.dsc_va_cost_dtl17;
    p_f104d.dsc_slf_va_cst_dtl18 := p_item_info.dsc_va_cost_dtl18;
    p_f104d.dsc_slf_va_cst_dtl19 := p_item_info.dsc_va_cost_dtl19;
    p_f104d.dsc_slf_va_cst_dtl20 := p_item_info.dsc_va_cost_dtl20;
    p_f104d.dsc_slf_va_cst_dtl21 := p_item_info.dsc_va_cost_dtl21;
    p_f104d.dsc_slf_va_cst_dtl22 := p_item_info.dsc_va_cost_dtl22;
    p_f104d.dsc_slf_va_cst_dtl23 := p_item_info.dsc_va_cost_dtl23;
    p_f104d.dsc_slf_va_cst_dtl24 := p_item_info.dsc_va_cost_dtl24;
    p_f104d.dsc_slf_va_cst_dtl25 := p_item_info.dsc_va_cost_dtl25;
    p_f104d.dsc_slf_va_cst_dtl26 := p_item_info.dsc_va_cost_dtl26;
    p_f104d.dsc_slf_va_cst_dtl27 := p_item_info.dsc_va_cost_dtl27;
    p_f104d.dsc_slf_va_cst_dtl28 := p_item_info.dsc_va_cost_dtl28;
    p_f104d.dsc_slf_va_cst_dtl29 := p_item_info.dsc_va_cost_dtl29;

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

  -- [購買単価調達費内訳] による再設定
  IF p_item_info.make = c_glovia_null_string THEN
    -- 品目が購入品の場合

    -- [購買単価調達費内訳] 存在確認
    BEGIN

      SELECT c_glovia_yes
        INTO v_exist_c111d
        FROM c_f107d c
       WHERE c.ccn      = p_item_info.ccn
         AND c.item     = p_item_info.item
         AND c.revision = p_item_info.revision
         AND ROWNUM     = 1;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN

        v_exist_c111d := c_glovia_null_string;

    END;

    IF v_exist_c111d = c_glovia_yes THEN
      -- [購買単価調達費内訳] が存在する場合

      -- [購買単価調達費内訳] の各値を標準原価に合わせて設定
      SELECT q.mkt_untprc_dtl1 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl2 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl3 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl4 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl5 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl6 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl7 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl8 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl9 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl10 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl11 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl12 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl13 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl14 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl15 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl16 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl17 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl18 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl19 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl20 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl21 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl22 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl23 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl24 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl25 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl26 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl27 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl28 * NVL(u.um_scalar, 1),
             q.mkt_untprc_dtl29 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl1 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl2 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl3 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl4 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl5 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl6 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl7 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl8 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl9 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl10 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl11 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl12 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl13 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl14 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl15 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl16 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl17 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl18 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl19 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl20 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl21 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl22 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl23 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl24 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl25 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl26 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl27 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl28 * NVL(u.um_scalar, 1),
             q.dsc_untprc_dtl29 * NVL(u.um_scalar, 1)
        INTO p_f104d.mkt_slf_va_cst_dtl1,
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
             p_f104d.dsc_slf_va_cst_dtl29
        FROM c_f107d q
        LEFT OUTER JOIN item_ccn i
         ON q.ccn = i.ccn
        AND q.item = i.item
        AND q.revision = i.revision
        LEFT OUTER JOIN um_gen_s u
         ON i.buy_um = u.um_out
        AND i.stock_um = u.um_in
        WHERE q.ccn      = p_item_info.ccn
          AND q.item     = p_item_info.item
          AND q.revision = p_item_info.revision
        ;

    END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f104d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 積上げ
  概要   : 下位構成品情報レコードから [標準原価積上情報] を積み上げる。
  名前   : pr_rollup_f103d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_make      : IN  親品目製造品フラグ
    p_comp_info : IN  下位構成品情報レコード
    p_f103d     : I/O [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f103d(
  p_make        IN     item_ccn.make%TYPE,
  p_comp_info   IN     cu_bom%ROWTYPE,
  p_f103d       IN OUT c_f103d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- 下位構成品付加価値に下位構成品の合計付加価値を加算
  PROCEDURE pr_add_sum_va_cost IS

  BEGIN

    -- 下位構成品付加価値
    p_f103d.comp_va_cost1 := p_f103d.comp_va_cost1 + p_comp_info.sum_va_cost1;
    p_f103d.comp_va_cost2 := p_f103d.comp_va_cost2 + p_comp_info.sum_va_cost2;
    p_f103d.comp_va_cost3 := p_f103d.comp_va_cost3 + p_comp_info.sum_va_cost3;
    p_f103d.comp_va_cost4 := p_f103d.comp_va_cost4 + p_comp_info.sum_va_cost4;
    p_f103d.comp_va_cost5 := p_f103d.comp_va_cost5 + p_comp_info.sum_va_cost5;
    p_f103d.comp_va_cost6 := p_f103d.comp_va_cost6 + p_comp_info.sum_va_cost6;
    p_f103d.comp_va_cost7 := p_f103d.comp_va_cost7 + p_comp_info.sum_va_cost7;
    p_f103d.comp_va_cost8 := p_f103d.comp_va_cost8 + p_comp_info.sum_va_cost8;
    p_f103d.comp_va_cost9 := p_f103d.comp_va_cost9 + p_comp_info.sum_va_cost9;
    p_f103d.comp_va_cost10 := p_f103d.comp_va_cost10 + p_comp_info.sum_va_cost10;
    p_f103d.comp_va_cost11 := p_f103d.comp_va_cost11 + p_comp_info.sum_va_cost11;
    p_f103d.comp_va_cost12 := p_f103d.comp_va_cost12 + p_comp_info.sum_va_cost12;
    p_f103d.comp_va_cost13 := p_f103d.comp_va_cost13 + p_comp_info.sum_va_cost13;
    p_f103d.comp_va_cost14 := p_f103d.comp_va_cost14 + p_comp_info.sum_va_cost14;
    p_f103d.comp_va_cost15 := p_f103d.comp_va_cost15 + p_comp_info.sum_va_cost15;
    p_f103d.comp_va_cost16 := p_f103d.comp_va_cost16 + p_comp_info.sum_va_cost16;
    p_f103d.comp_va_cost17 := p_f103d.comp_va_cost17 + p_comp_info.sum_va_cost17;
    p_f103d.comp_va_cost18 := p_f103d.comp_va_cost18 + p_comp_info.sum_va_cost18;
    p_f103d.comp_va_cost19 := p_f103d.comp_va_cost19 + p_comp_info.sum_va_cost19;

  END pr_add_sum_va_cost;

  -- 自品番付加価値から下位構成品の合計付加価値を減算
  PROCEDURE pr_sub_sum_va_cost IS

  BEGIN

    -- 下位構成品付加価値
    p_f103d.self_va_cost1 := p_f103d.self_va_cost1 - p_comp_info.sum_va_cost1;
    p_f103d.self_va_cost2 := p_f103d.self_va_cost2 - p_comp_info.sum_va_cost2;
    p_f103d.self_va_cost3 := p_f103d.self_va_cost3 - p_comp_info.sum_va_cost3;
    p_f103d.self_va_cost4 := p_f103d.self_va_cost4 - p_comp_info.sum_va_cost4;
    p_f103d.self_va_cost5 := p_f103d.self_va_cost5 - p_comp_info.sum_va_cost5;
    p_f103d.self_va_cost6 := p_f103d.self_va_cost6 - p_comp_info.sum_va_cost6;
    p_f103d.self_va_cost7 := p_f103d.self_va_cost7 - p_comp_info.sum_va_cost7;
    p_f103d.self_va_cost8 := p_f103d.self_va_cost8 - p_comp_info.sum_va_cost8;
    p_f103d.self_va_cost9 := p_f103d.self_va_cost9 - p_comp_info.sum_va_cost9;
    p_f103d.self_va_cost10 := p_f103d.self_va_cost10 - p_comp_info.sum_va_cost10;
    p_f103d.self_va_cost11 := p_f103d.self_va_cost11 - p_comp_info.sum_va_cost11;
    p_f103d.self_va_cost12 := p_f103d.self_va_cost12 - p_comp_info.sum_va_cost12;
    p_f103d.self_va_cost13 := p_f103d.self_va_cost13 - p_comp_info.sum_va_cost13;
    p_f103d.self_va_cost14 := p_f103d.self_va_cost14 - p_comp_info.sum_va_cost14;
    p_f103d.self_va_cost15 := p_f103d.self_va_cost15 - p_comp_info.sum_va_cost15;
    p_f103d.self_va_cost16 := p_f103d.self_va_cost16 - p_comp_info.sum_va_cost16;
    p_f103d.self_va_cost17 := p_f103d.self_va_cost17 - p_comp_info.sum_va_cost17;
    p_f103d.self_va_cost18 := p_f103d.self_va_cost18 - p_comp_info.sum_va_cost18;
    p_f103d.self_va_cost19 := p_f103d.self_va_cost19 - p_comp_info.sum_va_cost19;

  END pr_sub_sum_va_cost;

  -- 自品番付加価値、下位構成品付加価値に下位構成品の
  -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
  PROCEDURE pr_add_self_and_comp_va_cost IS

  BEGIN

    -- 自品番付加価値
    p_f103d.self_va_cost1 := p_f103d.self_va_cost1 + p_comp_info.self_va_cost1;
    p_f103d.self_va_cost2 := p_f103d.self_va_cost2 + p_comp_info.self_va_cost2;
    p_f103d.self_va_cost3 := p_f103d.self_va_cost3 + p_comp_info.self_va_cost3;
    p_f103d.self_va_cost4 := p_f103d.self_va_cost4 + p_comp_info.self_va_cost4;
    p_f103d.self_va_cost5 := p_f103d.self_va_cost5 + p_comp_info.self_va_cost5;
    p_f103d.self_va_cost6 := p_f103d.self_va_cost6 + p_comp_info.self_va_cost6;
    p_f103d.self_va_cost7 := p_f103d.self_va_cost7 + p_comp_info.self_va_cost7;
    p_f103d.self_va_cost8 := p_f103d.self_va_cost8 + p_comp_info.self_va_cost8;
    p_f103d.self_va_cost9 := p_f103d.self_va_cost9 + p_comp_info.self_va_cost9;
    p_f103d.self_va_cost10 := p_f103d.self_va_cost10 + p_comp_info.self_va_cost10;
    p_f103d.self_va_cost11 := p_f103d.self_va_cost11 + p_comp_info.self_va_cost11;
    p_f103d.self_va_cost12 := p_f103d.self_va_cost12 + p_comp_info.self_va_cost12;
    p_f103d.self_va_cost13 := p_f103d.self_va_cost13 + p_comp_info.self_va_cost13;
    p_f103d.self_va_cost14 := p_f103d.self_va_cost14 + p_comp_info.self_va_cost14;
    p_f103d.self_va_cost15 := p_f103d.self_va_cost15 + p_comp_info.self_va_cost15;
    p_f103d.self_va_cost16 := p_f103d.self_va_cost16 + p_comp_info.self_va_cost16;
    p_f103d.self_va_cost17 := p_f103d.self_va_cost17 + p_comp_info.self_va_cost17;
    p_f103d.self_va_cost18 := p_f103d.self_va_cost18 + p_comp_info.self_va_cost18;
    p_f103d.self_va_cost19 := p_f103d.self_va_cost19 + p_comp_info.self_va_cost19;
    -- 下位構成品付加価値
    p_f103d.comp_va_cost1 := p_f103d.comp_va_cost1 + p_comp_info.comp_va_cost1;
    p_f103d.comp_va_cost2 := p_f103d.comp_va_cost2 + p_comp_info.comp_va_cost2;
    p_f103d.comp_va_cost3 := p_f103d.comp_va_cost3 + p_comp_info.comp_va_cost3;
    p_f103d.comp_va_cost4 := p_f103d.comp_va_cost4 + p_comp_info.comp_va_cost4;
    p_f103d.comp_va_cost5 := p_f103d.comp_va_cost5 + p_comp_info.comp_va_cost5;
    p_f103d.comp_va_cost6 := p_f103d.comp_va_cost6 + p_comp_info.comp_va_cost6;
    p_f103d.comp_va_cost7 := p_f103d.comp_va_cost7 + p_comp_info.comp_va_cost7;
    p_f103d.comp_va_cost8 := p_f103d.comp_va_cost8 + p_comp_info.comp_va_cost8;
    p_f103d.comp_va_cost9 := p_f103d.comp_va_cost9 + p_comp_info.comp_va_cost9;
    p_f103d.comp_va_cost10 := p_f103d.comp_va_cost10 + p_comp_info.comp_va_cost10;
    p_f103d.comp_va_cost11 := p_f103d.comp_va_cost11 + p_comp_info.comp_va_cost11;
    p_f103d.comp_va_cost12 := p_f103d.comp_va_cost12 + p_comp_info.comp_va_cost12;
    p_f103d.comp_va_cost13 := p_f103d.comp_va_cost13 + p_comp_info.comp_va_cost13;
    p_f103d.comp_va_cost14 := p_f103d.comp_va_cost14 + p_comp_info.comp_va_cost14;
    p_f103d.comp_va_cost15 := p_f103d.comp_va_cost15 + p_comp_info.comp_va_cost15;
    p_f103d.comp_va_cost16 := p_f103d.comp_va_cost16 + p_comp_info.comp_va_cost16;
    p_f103d.comp_va_cost17 := p_f103d.comp_va_cost17 + p_comp_info.comp_va_cost17;
    p_f103d.comp_va_cost18 := p_f103d.comp_va_cost18 + p_comp_info.comp_va_cost18;
    p_f103d.comp_va_cost19 := p_f103d.comp_va_cost19 + p_comp_info.comp_va_cost19;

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

        -- 下位構成品付加価値に下位構成品の合計付加価値を加算
        pr_add_sum_va_cost;

      ELSE
        -- 構成品が購入品の場合

        -- 自品番付加価値、下位構成品付加価値に下位構成品の
        -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
        pr_add_self_and_comp_va_cost;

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

        -- 下位構成品付加価値に下位構成品の合計付加価値を加算
        pr_add_sum_va_cost;

        -- 加算した値は標準単価の一部なので減算する
--        pr_sub_sum_va_cost;

      END IF;

    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値、下位構成品付加価値に下位構成品の
      -- 自品番付加価値、下位構成品付加価値を、それぞれ加算
      pr_add_self_and_comp_va_cost;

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
    p_make      : IN  親品目製造品フラグ
    p_comp_info : IN  下位構成品情報レコード
    p_f104d     : I/O [標準原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f104d(
  p_make        IN     item_ccn.make%TYPE,
  p_comp_info   IN     cu_bom%ROWTYPE,
  p_f104d       IN OUT c_f104d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
  PROCEDURE pr_add_sum_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_sum_va_cst_dtl1;
    p_f104d.mkt_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_sum_va_cst_dtl2;
    p_f104d.mkt_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_sum_va_cst_dtl3;
    p_f104d.mkt_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_sum_va_cst_dtl4;
    p_f104d.mkt_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_sum_va_cst_dtl5;
    p_f104d.mkt_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_sum_va_cst_dtl6;
    p_f104d.mkt_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_sum_va_cst_dtl7;
    p_f104d.mkt_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_sum_va_cst_dtl8;
    p_f104d.mkt_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_sum_va_cst_dtl9;
    p_f104d.mkt_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_sum_va_cst_dtl10;
    p_f104d.mkt_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_sum_va_cst_dtl11;
    p_f104d.mkt_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_sum_va_cst_dtl12;
    p_f104d.mkt_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_sum_va_cst_dtl13;
    p_f104d.mkt_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_sum_va_cst_dtl14;
    p_f104d.mkt_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_sum_va_cst_dtl15;
    p_f104d.mkt_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_sum_va_cst_dtl16;
    p_f104d.mkt_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_sum_va_cst_dtl17;
    p_f104d.mkt_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_sum_va_cst_dtl18;
    p_f104d.mkt_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_sum_va_cst_dtl19;
    p_f104d.mkt_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_sum_va_cst_dtl20;
    p_f104d.mkt_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_sum_va_cst_dtl21;
    p_f104d.mkt_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_sum_va_cst_dtl22;
    p_f104d.mkt_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_sum_va_cst_dtl23;
    p_f104d.mkt_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_sum_va_cst_dtl24;
    p_f104d.mkt_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_sum_va_cst_dtl25;
    p_f104d.mkt_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_sum_va_cst_dtl26;
    p_f104d.mkt_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_sum_va_cst_dtl27;
    p_f104d.mkt_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_sum_va_cst_dtl28;
    p_f104d.mkt_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_sum_va_cst_dtl29;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_cmp_va_cst_dtl1 := p_f104d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_sum_va_cst_dtl1;
    p_f104d.dsc_cmp_va_cst_dtl2 := p_f104d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_sum_va_cst_dtl2;
    p_f104d.dsc_cmp_va_cst_dtl3 := p_f104d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_sum_va_cst_dtl3;
    p_f104d.dsc_cmp_va_cst_dtl4 := p_f104d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_sum_va_cst_dtl4;
    p_f104d.dsc_cmp_va_cst_dtl5 := p_f104d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_sum_va_cst_dtl5;
    p_f104d.dsc_cmp_va_cst_dtl6 := p_f104d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_sum_va_cst_dtl6;
    p_f104d.dsc_cmp_va_cst_dtl7 := p_f104d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_sum_va_cst_dtl7;
    p_f104d.dsc_cmp_va_cst_dtl8 := p_f104d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_sum_va_cst_dtl8;
    p_f104d.dsc_cmp_va_cst_dtl9 := p_f104d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_sum_va_cst_dtl9;
    p_f104d.dsc_cmp_va_cst_dtl10 := p_f104d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_sum_va_cst_dtl10;
    p_f104d.dsc_cmp_va_cst_dtl11 := p_f104d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_sum_va_cst_dtl11;
    p_f104d.dsc_cmp_va_cst_dtl12 := p_f104d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_sum_va_cst_dtl12;
    p_f104d.dsc_cmp_va_cst_dtl13 := p_f104d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_sum_va_cst_dtl13;
    p_f104d.dsc_cmp_va_cst_dtl14 := p_f104d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_sum_va_cst_dtl14;
    p_f104d.dsc_cmp_va_cst_dtl15 := p_f104d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_sum_va_cst_dtl15;
    p_f104d.dsc_cmp_va_cst_dtl16 := p_f104d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_sum_va_cst_dtl16;
    p_f104d.dsc_cmp_va_cst_dtl17 := p_f104d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_sum_va_cst_dtl17;
    p_f104d.dsc_cmp_va_cst_dtl18 := p_f104d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_sum_va_cst_dtl18;
    p_f104d.dsc_cmp_va_cst_dtl19 := p_f104d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_sum_va_cst_dtl19;
    p_f104d.dsc_cmp_va_cst_dtl20 := p_f104d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_sum_va_cst_dtl20;
    p_f104d.dsc_cmp_va_cst_dtl21 := p_f104d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_sum_va_cst_dtl21;
    p_f104d.dsc_cmp_va_cst_dtl22 := p_f104d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_sum_va_cst_dtl22;
    p_f104d.dsc_cmp_va_cst_dtl23 := p_f104d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_sum_va_cst_dtl23;
    p_f104d.dsc_cmp_va_cst_dtl24 := p_f104d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_sum_va_cst_dtl24;
    p_f104d.dsc_cmp_va_cst_dtl25 := p_f104d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_sum_va_cst_dtl25;
    p_f104d.dsc_cmp_va_cst_dtl26 := p_f104d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_sum_va_cst_dtl26;
    p_f104d.dsc_cmp_va_cst_dtl27 := p_f104d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_sum_va_cst_dtl27;
    p_f104d.dsc_cmp_va_cst_dtl28 := p_f104d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_sum_va_cst_dtl28;
    p_f104d.dsc_cmp_va_cst_dtl29 := p_f104d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_sum_va_cst_dtl29;

  END pr_add_sum_va_cst_dtl;

  -- 自品番付加価値原価内訳から下位構成品の合計付加価値原価内訳を減算
  PROCEDURE pr_sub_sum_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_slf_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 - p_comp_info.mkt_sum_va_cst_dtl1;
    p_f104d.mkt_slf_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 - p_comp_info.mkt_sum_va_cst_dtl2;
    p_f104d.mkt_slf_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 - p_comp_info.mkt_sum_va_cst_dtl3;
    p_f104d.mkt_slf_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 - p_comp_info.mkt_sum_va_cst_dtl4;
    p_f104d.mkt_slf_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 - p_comp_info.mkt_sum_va_cst_dtl5;
    p_f104d.mkt_slf_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 - p_comp_info.mkt_sum_va_cst_dtl6;
    p_f104d.mkt_slf_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 - p_comp_info.mkt_sum_va_cst_dtl7;
    p_f104d.mkt_slf_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 - p_comp_info.mkt_sum_va_cst_dtl8;
    p_f104d.mkt_slf_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 - p_comp_info.mkt_sum_va_cst_dtl9;
    p_f104d.mkt_slf_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 - p_comp_info.mkt_sum_va_cst_dtl10;
    p_f104d.mkt_slf_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 - p_comp_info.mkt_sum_va_cst_dtl11;
    p_f104d.mkt_slf_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 - p_comp_info.mkt_sum_va_cst_dtl12;
    p_f104d.mkt_slf_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 - p_comp_info.mkt_sum_va_cst_dtl13;
    p_f104d.mkt_slf_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 - p_comp_info.mkt_sum_va_cst_dtl14;
    p_f104d.mkt_slf_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 - p_comp_info.mkt_sum_va_cst_dtl15;
    p_f104d.mkt_slf_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 - p_comp_info.mkt_sum_va_cst_dtl16;
    p_f104d.mkt_slf_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 - p_comp_info.mkt_sum_va_cst_dtl17;
    p_f104d.mkt_slf_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 - p_comp_info.mkt_sum_va_cst_dtl18;
    p_f104d.mkt_slf_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 - p_comp_info.mkt_sum_va_cst_dtl19;
    p_f104d.mkt_slf_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 - p_comp_info.mkt_sum_va_cst_dtl20;
    p_f104d.mkt_slf_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 - p_comp_info.mkt_sum_va_cst_dtl21;
    p_f104d.mkt_slf_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 - p_comp_info.mkt_sum_va_cst_dtl22;
    p_f104d.mkt_slf_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 - p_comp_info.mkt_sum_va_cst_dtl23;
    p_f104d.mkt_slf_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 - p_comp_info.mkt_sum_va_cst_dtl24;
    p_f104d.mkt_slf_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 - p_comp_info.mkt_sum_va_cst_dtl25;
    p_f104d.mkt_slf_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 - p_comp_info.mkt_sum_va_cst_dtl26;
    p_f104d.mkt_slf_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 - p_comp_info.mkt_sum_va_cst_dtl27;
    p_f104d.mkt_slf_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 - p_comp_info.mkt_sum_va_cst_dtl28;
    p_f104d.mkt_slf_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 - p_comp_info.mkt_sum_va_cst_dtl29;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_slf_va_cst_dtl1 := p_f104d.dsc_slf_va_cst_dtl1 - p_comp_info.dsc_sum_va_cst_dtl1;
    p_f104d.dsc_slf_va_cst_dtl2 := p_f104d.dsc_slf_va_cst_dtl2 - p_comp_info.dsc_sum_va_cst_dtl2;
    p_f104d.dsc_slf_va_cst_dtl3 := p_f104d.dsc_slf_va_cst_dtl3 - p_comp_info.dsc_sum_va_cst_dtl3;
    p_f104d.dsc_slf_va_cst_dtl4 := p_f104d.dsc_slf_va_cst_dtl4 - p_comp_info.dsc_sum_va_cst_dtl4;
    p_f104d.dsc_slf_va_cst_dtl5 := p_f104d.dsc_slf_va_cst_dtl5 - p_comp_info.dsc_sum_va_cst_dtl5;
    p_f104d.dsc_slf_va_cst_dtl6 := p_f104d.dsc_slf_va_cst_dtl6 - p_comp_info.dsc_sum_va_cst_dtl6;
    p_f104d.dsc_slf_va_cst_dtl7 := p_f104d.dsc_slf_va_cst_dtl7 - p_comp_info.dsc_sum_va_cst_dtl7;
    p_f104d.dsc_slf_va_cst_dtl8 := p_f104d.dsc_slf_va_cst_dtl8 - p_comp_info.dsc_sum_va_cst_dtl8;
    p_f104d.dsc_slf_va_cst_dtl9 := p_f104d.dsc_slf_va_cst_dtl9 - p_comp_info.dsc_sum_va_cst_dtl9;
    p_f104d.dsc_slf_va_cst_dtl10 := p_f104d.dsc_slf_va_cst_dtl10 - p_comp_info.dsc_sum_va_cst_dtl10;
    p_f104d.dsc_slf_va_cst_dtl11 := p_f104d.dsc_slf_va_cst_dtl11 - p_comp_info.dsc_sum_va_cst_dtl11;
    p_f104d.dsc_slf_va_cst_dtl12 := p_f104d.dsc_slf_va_cst_dtl12 - p_comp_info.dsc_sum_va_cst_dtl12;
    p_f104d.dsc_slf_va_cst_dtl13 := p_f104d.dsc_slf_va_cst_dtl13 - p_comp_info.dsc_sum_va_cst_dtl13;
    p_f104d.dsc_slf_va_cst_dtl14 := p_f104d.dsc_slf_va_cst_dtl14 - p_comp_info.dsc_sum_va_cst_dtl14;
    p_f104d.dsc_slf_va_cst_dtl15 := p_f104d.dsc_slf_va_cst_dtl15 - p_comp_info.dsc_sum_va_cst_dtl15;
    p_f104d.dsc_slf_va_cst_dtl16 := p_f104d.dsc_slf_va_cst_dtl16 - p_comp_info.dsc_sum_va_cst_dtl16;
    p_f104d.dsc_slf_va_cst_dtl17 := p_f104d.dsc_slf_va_cst_dtl17 - p_comp_info.dsc_sum_va_cst_dtl17;
    p_f104d.dsc_slf_va_cst_dtl18 := p_f104d.dsc_slf_va_cst_dtl18 - p_comp_info.dsc_sum_va_cst_dtl18;
    p_f104d.dsc_slf_va_cst_dtl19 := p_f104d.dsc_slf_va_cst_dtl19 - p_comp_info.dsc_sum_va_cst_dtl19;
    p_f104d.dsc_slf_va_cst_dtl20 := p_f104d.dsc_slf_va_cst_dtl20 - p_comp_info.dsc_sum_va_cst_dtl20;
    p_f104d.dsc_slf_va_cst_dtl21 := p_f104d.dsc_slf_va_cst_dtl21 - p_comp_info.dsc_sum_va_cst_dtl21;
    p_f104d.dsc_slf_va_cst_dtl22 := p_f104d.dsc_slf_va_cst_dtl22 - p_comp_info.dsc_sum_va_cst_dtl22;
    p_f104d.dsc_slf_va_cst_dtl23 := p_f104d.dsc_slf_va_cst_dtl23 - p_comp_info.dsc_sum_va_cst_dtl23;
    p_f104d.dsc_slf_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 - p_comp_info.dsc_sum_va_cst_dtl24;
    p_f104d.dsc_slf_va_cst_dtl25 := p_f104d.dsc_slf_va_cst_dtl25 - p_comp_info.dsc_sum_va_cst_dtl25;
    p_f104d.dsc_slf_va_cst_dtl26 := p_f104d.dsc_slf_va_cst_dtl26 - p_comp_info.dsc_sum_va_cst_dtl26;
    p_f104d.dsc_slf_va_cst_dtl27 := p_f104d.dsc_slf_va_cst_dtl27 - p_comp_info.dsc_sum_va_cst_dtl27;
    p_f104d.dsc_slf_va_cst_dtl28 := p_f104d.dsc_slf_va_cst_dtl28 - p_comp_info.dsc_sum_va_cst_dtl28;
    p_f104d.dsc_slf_va_cst_dtl29 := p_f104d.dsc_slf_va_cst_dtl29 - p_comp_info.dsc_sum_va_cst_dtl29;

  END pr_sub_sum_va_cst_dtl;

  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
  PROCEDURE pr_add_slf_and_cmp_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分自品番付加価値原価内訳(1-29)
    p_f104d.mkt_slf_va_cst_dtl1 := p_f104d.mkt_slf_va_cst_dtl1 + p_comp_info.mkt_slf_va_cst_dtl1;
    p_f104d.mkt_slf_va_cst_dtl2 := p_f104d.mkt_slf_va_cst_dtl2 + p_comp_info.mkt_slf_va_cst_dtl2;
    p_f104d.mkt_slf_va_cst_dtl3 := p_f104d.mkt_slf_va_cst_dtl3 + p_comp_info.mkt_slf_va_cst_dtl3;
    p_f104d.mkt_slf_va_cst_dtl4 := p_f104d.mkt_slf_va_cst_dtl4 + p_comp_info.mkt_slf_va_cst_dtl4;
    p_f104d.mkt_slf_va_cst_dtl5 := p_f104d.mkt_slf_va_cst_dtl5 + p_comp_info.mkt_slf_va_cst_dtl5;
    p_f104d.mkt_slf_va_cst_dtl6 := p_f104d.mkt_slf_va_cst_dtl6 + p_comp_info.mkt_slf_va_cst_dtl6;
    p_f104d.mkt_slf_va_cst_dtl7 := p_f104d.mkt_slf_va_cst_dtl7 + p_comp_info.mkt_slf_va_cst_dtl7;
    p_f104d.mkt_slf_va_cst_dtl8 := p_f104d.mkt_slf_va_cst_dtl8 + p_comp_info.mkt_slf_va_cst_dtl8;
    p_f104d.mkt_slf_va_cst_dtl9 := p_f104d.mkt_slf_va_cst_dtl9 + p_comp_info.mkt_slf_va_cst_dtl9;
    p_f104d.mkt_slf_va_cst_dtl10 := p_f104d.mkt_slf_va_cst_dtl10 + p_comp_info.mkt_slf_va_cst_dtl10;
    p_f104d.mkt_slf_va_cst_dtl11 := p_f104d.mkt_slf_va_cst_dtl11 + p_comp_info.mkt_slf_va_cst_dtl11;
    p_f104d.mkt_slf_va_cst_dtl12 := p_f104d.mkt_slf_va_cst_dtl12 + p_comp_info.mkt_slf_va_cst_dtl12;
    p_f104d.mkt_slf_va_cst_dtl13 := p_f104d.mkt_slf_va_cst_dtl13 + p_comp_info.mkt_slf_va_cst_dtl13;
    p_f104d.mkt_slf_va_cst_dtl14 := p_f104d.mkt_slf_va_cst_dtl14 + p_comp_info.mkt_slf_va_cst_dtl14;
    p_f104d.mkt_slf_va_cst_dtl15 := p_f104d.mkt_slf_va_cst_dtl15 + p_comp_info.mkt_slf_va_cst_dtl15;
    p_f104d.mkt_slf_va_cst_dtl16 := p_f104d.mkt_slf_va_cst_dtl16 + p_comp_info.mkt_slf_va_cst_dtl16;
    p_f104d.mkt_slf_va_cst_dtl17 := p_f104d.mkt_slf_va_cst_dtl17 + p_comp_info.mkt_slf_va_cst_dtl17;
    p_f104d.mkt_slf_va_cst_dtl18 := p_f104d.mkt_slf_va_cst_dtl18 + p_comp_info.mkt_slf_va_cst_dtl18;
    p_f104d.mkt_slf_va_cst_dtl19 := p_f104d.mkt_slf_va_cst_dtl19 + p_comp_info.mkt_slf_va_cst_dtl19;
    p_f104d.mkt_slf_va_cst_dtl20 := p_f104d.mkt_slf_va_cst_dtl20 + p_comp_info.mkt_slf_va_cst_dtl20;
    p_f104d.mkt_slf_va_cst_dtl21 := p_f104d.mkt_slf_va_cst_dtl21 + p_comp_info.mkt_slf_va_cst_dtl21;
    p_f104d.mkt_slf_va_cst_dtl22 := p_f104d.mkt_slf_va_cst_dtl22 + p_comp_info.mkt_slf_va_cst_dtl22;
    p_f104d.mkt_slf_va_cst_dtl23 := p_f104d.mkt_slf_va_cst_dtl23 + p_comp_info.mkt_slf_va_cst_dtl23;
    p_f104d.mkt_slf_va_cst_dtl24 := p_f104d.mkt_slf_va_cst_dtl24 + p_comp_info.mkt_slf_va_cst_dtl24;
    p_f104d.mkt_slf_va_cst_dtl25 := p_f104d.mkt_slf_va_cst_dtl25 + p_comp_info.mkt_slf_va_cst_dtl25;
    p_f104d.mkt_slf_va_cst_dtl26 := p_f104d.mkt_slf_va_cst_dtl26 + p_comp_info.mkt_slf_va_cst_dtl26;
    p_f104d.mkt_slf_va_cst_dtl27 := p_f104d.mkt_slf_va_cst_dtl27 + p_comp_info.mkt_slf_va_cst_dtl27;
    p_f104d.mkt_slf_va_cst_dtl28 := p_f104d.mkt_slf_va_cst_dtl28 + p_comp_info.mkt_slf_va_cst_dtl28;
    p_f104d.mkt_slf_va_cst_dtl29 := p_f104d.mkt_slf_va_cst_dtl29 + p_comp_info.mkt_slf_va_cst_dtl29;
    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f104d.mkt_cmp_va_cst_dtl1 := p_f104d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_cmp_va_cst_dtl1;
    p_f104d.mkt_cmp_va_cst_dtl2 := p_f104d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_cmp_va_cst_dtl2;
    p_f104d.mkt_cmp_va_cst_dtl3 := p_f104d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_cmp_va_cst_dtl3;
    p_f104d.mkt_cmp_va_cst_dtl4 := p_f104d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_cmp_va_cst_dtl4;
    p_f104d.mkt_cmp_va_cst_dtl5 := p_f104d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_cmp_va_cst_dtl5;
    p_f104d.mkt_cmp_va_cst_dtl6 := p_f104d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_cmp_va_cst_dtl6;
    p_f104d.mkt_cmp_va_cst_dtl7 := p_f104d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_cmp_va_cst_dtl7;
    p_f104d.mkt_cmp_va_cst_dtl8 := p_f104d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_cmp_va_cst_dtl8;
    p_f104d.mkt_cmp_va_cst_dtl9 := p_f104d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_cmp_va_cst_dtl9;
    p_f104d.mkt_cmp_va_cst_dtl10 := p_f104d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_cmp_va_cst_dtl10;
    p_f104d.mkt_cmp_va_cst_dtl11 := p_f104d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_cmp_va_cst_dtl11;
    p_f104d.mkt_cmp_va_cst_dtl12 := p_f104d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_cmp_va_cst_dtl12;
    p_f104d.mkt_cmp_va_cst_dtl13 := p_f104d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_cmp_va_cst_dtl13;
    p_f104d.mkt_cmp_va_cst_dtl14 := p_f104d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_cmp_va_cst_dtl14;
    p_f104d.mkt_cmp_va_cst_dtl15 := p_f104d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_cmp_va_cst_dtl15;
    p_f104d.mkt_cmp_va_cst_dtl16 := p_f104d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_cmp_va_cst_dtl16;
    p_f104d.mkt_cmp_va_cst_dtl17 := p_f104d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_cmp_va_cst_dtl17;
    p_f104d.mkt_cmp_va_cst_dtl18 := p_f104d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_cmp_va_cst_dtl18;
    p_f104d.mkt_cmp_va_cst_dtl19 := p_f104d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_cmp_va_cst_dtl19;
    p_f104d.mkt_cmp_va_cst_dtl20 := p_f104d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_cmp_va_cst_dtl20;
    p_f104d.mkt_cmp_va_cst_dtl21 := p_f104d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_cmp_va_cst_dtl21;
    p_f104d.mkt_cmp_va_cst_dtl22 := p_f104d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_cmp_va_cst_dtl22;
    p_f104d.mkt_cmp_va_cst_dtl23 := p_f104d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_cmp_va_cst_dtl23;
    p_f104d.mkt_cmp_va_cst_dtl24 := p_f104d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_cmp_va_cst_dtl24;
    p_f104d.mkt_cmp_va_cst_dtl25 := p_f104d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_cmp_va_cst_dtl25;
    p_f104d.mkt_cmp_va_cst_dtl26 := p_f104d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_cmp_va_cst_dtl26;
    p_f104d.mkt_cmp_va_cst_dtl27 := p_f104d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_cmp_va_cst_dtl27;
    p_f104d.mkt_cmp_va_cst_dtl28 := p_f104d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_cmp_va_cst_dtl28;
    p_f104d.mkt_cmp_va_cst_dtl29 := p_f104d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_cmp_va_cst_dtl29;
    -- 調達努力可能分自品番付加価値原価内訳(1-29)
    p_f104d.dsc_slf_va_cst_dtl1 := p_f104d.dsc_slf_va_cst_dtl1 + p_comp_info.dsc_slf_va_cst_dtl1;
    p_f104d.dsc_slf_va_cst_dtl2 := p_f104d.dsc_slf_va_cst_dtl2 + p_comp_info.dsc_slf_va_cst_dtl2;
    p_f104d.dsc_slf_va_cst_dtl3 := p_f104d.dsc_slf_va_cst_dtl3 + p_comp_info.dsc_slf_va_cst_dtl3;
    p_f104d.dsc_slf_va_cst_dtl4 := p_f104d.dsc_slf_va_cst_dtl4 + p_comp_info.dsc_slf_va_cst_dtl4;
    p_f104d.dsc_slf_va_cst_dtl5 := p_f104d.dsc_slf_va_cst_dtl5 + p_comp_info.dsc_slf_va_cst_dtl5;
    p_f104d.dsc_slf_va_cst_dtl6 := p_f104d.dsc_slf_va_cst_dtl6 + p_comp_info.dsc_slf_va_cst_dtl6;
    p_f104d.dsc_slf_va_cst_dtl7 := p_f104d.dsc_slf_va_cst_dtl7 + p_comp_info.dsc_slf_va_cst_dtl7;
    p_f104d.dsc_slf_va_cst_dtl8 := p_f104d.dsc_slf_va_cst_dtl8 + p_comp_info.dsc_slf_va_cst_dtl8;
    p_f104d.dsc_slf_va_cst_dtl9 := p_f104d.dsc_slf_va_cst_dtl9 + p_comp_info.dsc_slf_va_cst_dtl9;
    p_f104d.dsc_slf_va_cst_dtl10 := p_f104d.dsc_slf_va_cst_dtl10 + p_comp_info.dsc_slf_va_cst_dtl10;
    p_f104d.dsc_slf_va_cst_dtl11 := p_f104d.dsc_slf_va_cst_dtl11 + p_comp_info.dsc_slf_va_cst_dtl11;
    p_f104d.dsc_slf_va_cst_dtl12 := p_f104d.dsc_slf_va_cst_dtl12 + p_comp_info.dsc_slf_va_cst_dtl12;
    p_f104d.dsc_slf_va_cst_dtl13 := p_f104d.dsc_slf_va_cst_dtl13 + p_comp_info.dsc_slf_va_cst_dtl13;
    p_f104d.dsc_slf_va_cst_dtl14 := p_f104d.dsc_slf_va_cst_dtl14 + p_comp_info.dsc_slf_va_cst_dtl14;
    p_f104d.dsc_slf_va_cst_dtl15 := p_f104d.dsc_slf_va_cst_dtl15 + p_comp_info.dsc_slf_va_cst_dtl15;
    p_f104d.dsc_slf_va_cst_dtl16 := p_f104d.dsc_slf_va_cst_dtl16 + p_comp_info.dsc_slf_va_cst_dtl16;
    p_f104d.dsc_slf_va_cst_dtl17 := p_f104d.dsc_slf_va_cst_dtl17 + p_comp_info.dsc_slf_va_cst_dtl17;
    p_f104d.dsc_slf_va_cst_dtl18 := p_f104d.dsc_slf_va_cst_dtl18 + p_comp_info.dsc_slf_va_cst_dtl18;
    p_f104d.dsc_slf_va_cst_dtl19 := p_f104d.dsc_slf_va_cst_dtl19 + p_comp_info.dsc_slf_va_cst_dtl19;
    p_f104d.dsc_slf_va_cst_dtl20 := p_f104d.dsc_slf_va_cst_dtl20 + p_comp_info.dsc_slf_va_cst_dtl20;
    p_f104d.dsc_slf_va_cst_dtl21 := p_f104d.dsc_slf_va_cst_dtl21 + p_comp_info.dsc_slf_va_cst_dtl21;
    p_f104d.dsc_slf_va_cst_dtl22 := p_f104d.dsc_slf_va_cst_dtl22 + p_comp_info.dsc_slf_va_cst_dtl22;
    p_f104d.dsc_slf_va_cst_dtl23 := p_f104d.dsc_slf_va_cst_dtl23 + p_comp_info.dsc_slf_va_cst_dtl23;
    p_f104d.dsc_slf_va_cst_dtl24 := p_f104d.dsc_slf_va_cst_dtl24 + p_comp_info.dsc_slf_va_cst_dtl24;
    p_f104d.dsc_slf_va_cst_dtl25 := p_f104d.dsc_slf_va_cst_dtl25 + p_comp_info.dsc_slf_va_cst_dtl25;
    p_f104d.dsc_slf_va_cst_dtl26 := p_f104d.dsc_slf_va_cst_dtl26 + p_comp_info.dsc_slf_va_cst_dtl26;
    p_f104d.dsc_slf_va_cst_dtl27 := p_f104d.dsc_slf_va_cst_dtl27 + p_comp_info.dsc_slf_va_cst_dtl27;
    p_f104d.dsc_slf_va_cst_dtl28 := p_f104d.dsc_slf_va_cst_dtl28 + p_comp_info.dsc_slf_va_cst_dtl28;
    p_f104d.dsc_slf_va_cst_dtl29 := p_f104d.dsc_slf_va_cst_dtl29 + p_comp_info.dsc_slf_va_cst_dtl29;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f104d.dsc_cmp_va_cst_dtl1 := p_f104d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_cmp_va_cst_dtl1;
    p_f104d.dsc_cmp_va_cst_dtl2 := p_f104d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_cmp_va_cst_dtl2;
    p_f104d.dsc_cmp_va_cst_dtl3 := p_f104d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_cmp_va_cst_dtl3;
    p_f104d.dsc_cmp_va_cst_dtl4 := p_f104d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_cmp_va_cst_dtl4;
    p_f104d.dsc_cmp_va_cst_dtl5 := p_f104d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_cmp_va_cst_dtl5;
    p_f104d.dsc_cmp_va_cst_dtl6 := p_f104d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_cmp_va_cst_dtl6;
    p_f104d.dsc_cmp_va_cst_dtl7 := p_f104d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_cmp_va_cst_dtl7;
    p_f104d.dsc_cmp_va_cst_dtl8 := p_f104d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_cmp_va_cst_dtl8;
    p_f104d.dsc_cmp_va_cst_dtl9 := p_f104d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_cmp_va_cst_dtl9;
    p_f104d.dsc_cmp_va_cst_dtl10 := p_f104d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_cmp_va_cst_dtl10;
    p_f104d.dsc_cmp_va_cst_dtl11 := p_f104d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_cmp_va_cst_dtl11;
    p_f104d.dsc_cmp_va_cst_dtl12 := p_f104d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_cmp_va_cst_dtl12;
    p_f104d.dsc_cmp_va_cst_dtl13 := p_f104d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_cmp_va_cst_dtl13;
    p_f104d.dsc_cmp_va_cst_dtl14 := p_f104d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_cmp_va_cst_dtl14;
    p_f104d.dsc_cmp_va_cst_dtl15 := p_f104d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_cmp_va_cst_dtl15;
    p_f104d.dsc_cmp_va_cst_dtl16 := p_f104d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_cmp_va_cst_dtl16;
    p_f104d.dsc_cmp_va_cst_dtl17 := p_f104d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_cmp_va_cst_dtl17;
    p_f104d.dsc_cmp_va_cst_dtl18 := p_f104d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_cmp_va_cst_dtl18;
    p_f104d.dsc_cmp_va_cst_dtl19 := p_f104d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_cmp_va_cst_dtl19;
    p_f104d.dsc_cmp_va_cst_dtl20 := p_f104d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_cmp_va_cst_dtl20;
    p_f104d.dsc_cmp_va_cst_dtl21 := p_f104d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_cmp_va_cst_dtl21;
    p_f104d.dsc_cmp_va_cst_dtl22 := p_f104d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_cmp_va_cst_dtl22;
    p_f104d.dsc_cmp_va_cst_dtl23 := p_f104d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_cmp_va_cst_dtl23;
    p_f104d.dsc_cmp_va_cst_dtl24 := p_f104d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_cmp_va_cst_dtl24;
    p_f104d.dsc_cmp_va_cst_dtl25 := p_f104d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_cmp_va_cst_dtl25;
    p_f104d.dsc_cmp_va_cst_dtl26 := p_f104d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_cmp_va_cst_dtl26;
    p_f104d.dsc_cmp_va_cst_dtl27 := p_f104d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_cmp_va_cst_dtl27;
    p_f104d.dsc_cmp_va_cst_dtl28 := p_f104d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_cmp_va_cst_dtl28;
    p_f104d.dsc_cmp_va_cst_dtl29 := p_f104d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_cmp_va_cst_dtl29;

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

        -- 自品番構成品付加価値原価内訳から下位構成品の合計付加価値原価内訳を減算
--        pr_sub_sum_va_cst_dtl;

      END IF;

    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
      pr_add_slf_and_cmp_va_cst_dtl;

    END IF;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_rollup_f104d;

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
    p_f103d : IN  [標準原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_add_f103d(p_f103d IN c_f103d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f103d';

  -- [標準原価積上情報] に１レコード追加
  INSERT
    INTO c_f103d (
         ccn,
         bcr_type,
         item,
         revision,
         bcr_alt,
         cost_asof,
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

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f104d';

  -- [標準原価積上情報（内訳）] に１レコード追加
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

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f104d;

END C_Y0204Q;
/
