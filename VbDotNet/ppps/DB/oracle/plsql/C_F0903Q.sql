CREATE OR REPLACE PACKAGE C_F0903Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 原価積上計算バッチ
  概要   : [品目マスタ]からLLCの降順に品目を抽出し、[受入実績集計]から直接材料費
           を取得し、[部品表]から下位構成情報を取得して原価を積み上げる。
  名前   : C_F0903Q
  履歴   :
    2014-02-25  FW)ISHIGURO  新規作成  V1.001
    2014-03-12  FW)ISHIGURO  修正      V1.002
     － 処理対象年月ログ、処理件数ログを追加する。
    2014-03-31  FW)ISHIGURO  修正      V1.003
     － 外部呼出し口をFUNCTIONとし、正常時にゼロを、異常時に100を返すように変更
    2014-04-01  FW)ISHIGURO  修正      V1.004
     － [受入実績集計]がなく[標準原価積上情報]もない場合には、[原価品目]の材料費
        を使用する。
    2014-05-15  FW)ISHIGURO  修正      V1.005
     － ゾーンコードを[外付品目マスタ]ユーザ英字1(1,4)から取得するように修正する。
    2014-06-04  FW)ISHIGURO  修正      V1.006
     1) 選択品の判定として、親品目がダミーで選択フラグが'Y'を追加する。
        また、親品目がダミーで選択品フラグが'Y'のとき、代表構成品として
        ALT_COMPが空白の構成品で順序番号が最も小さいものだけを処理する。
     2) 原価計算を小数点以下第4位の四捨五入に修正 (OT-009, 2014-06-11)
     3) 顧客支給品の場合は部品表展開しないように修正 (2014-06-13,24)
    2014-06-23  FW)ISHIGURO  修正      V1.007
     － 製造品に[ゾーン/工程実績付加価値単価]を加算するとき、ダミー品を除外する。
    2014-06-27  FW)ISHIGURO  修正      V1.008
     － 製造品の下位構成がダミー品の場合に、自品番付加価値、下位構成品付加価値を
        そのまま自品番付加価値、下位構成品付加価値に積み上げる。
    2014-07-07  FW)ISHIGURO  修正      V1.009
     － 購入品の下位構成がダミー品の場合に、下位構成の自品番付加価値、下位構成品
        付加価値をそのまま自品番付加価値、下位構成品付加価値に積み上げる。(OT-018)
    2014-12-03  FW)MAKITA  修正        V1.010
     － 購入実績がない場合に標準単価から調達費内訳明細を取得する際に自品番情報
        を使用する(ME-047)
    2018-01-26  FJ)MIYAGAWA  修正      V2.0
     － G2移行対応（BOM → S_MLBOM 参照に変更）
    2018-03-12  FJ)TATAMI    修正      V2.1
      1)  USER2で確認していた選択品番の親を、
          USER_ALPHA2の18バイト目でも確認するように処理を追加
    2018-03-12  FJ)Shige     修正      V2.2
      1) V2.0で選択使用の優先順位が正しく取得出来ていなかった
         のを修正。
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_f0903q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_year_month        IN  VARCHAR2 DEFAULT NULL)
    RETURN NUMBER;

END C_F0903Q;
/

CREATE OR REPLACE PACKAGE BODY C_F0903Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F0903Q';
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
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC：全社
  c_budget_group_all        CONSTANT VARCHAR2(3) := 'ALL';    -- 予算単位：全体
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_cur            CONSTANT VARCHAR2(3) := 'CUR';    -- BCR種別：現在
  c_max_past                CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD'); -- 最大過去
  c_max_future              CONSTANT DATE := TO_DATE('20991231', 'YYYYMMDD'); -- 最大未来
  c_base_month              CONSTANT VARCHAR2(2) := '04';     -- 基準月（年度の開始月）
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [品目マスタ] から [受入実績集計], [受入実績集計（内訳）] を検索するカーソル
  CURSOR cu_item_ccn(
    x_ccn              item_ccn.ccn%TYPE,
    x_year_month       c_f202d.year_month%TYPE,
    x_base_year_month  c_f202d.year_month%TYPE)
  IS
    SELECT q.ccn,
           q.item,
           q.revision,
           q.make,
           -- 2014-06-23 fw)ishiguro add-start v1.007
           q.phantom,
           -- 2014-06-23 fw)ishiguro add-end
           q.inv_um_scalar,
           x_year_month AS year_month,
           -- 2014-06-27 fw)ishiguro mod-start v1.006
           COALESCE(f22.rec_unit_price * q.inv_um_scalar, f13.self_va_cost1, ci.user_num3 * q.inv_um_scalar, 0)
             AS rec_unit_price,
           -- 2014-06-27 fw)ishiguro mod-end
           NVL2(f23.ccn, c_glovia_yes, c_glovia_null_string) AS f203d_exist,
           NVL2(f14.ccn, c_glovia_yes, c_glovia_null_string) AS f104d_exist,
           -- 2014-06-11 fw)ishiguro mod-start v1.006
           COALESCE(f23.mkt_rec_untprc_dtl1 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl1, 0)
             AS mkt_rec_untprc_dtl1,
           COALESCE(f23.mkt_rec_untprc_dtl2 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl2, 0)
             AS mkt_rec_untprc_dtl2,
           COALESCE(f23.mkt_rec_untprc_dtl3 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl3, 0)
             AS mkt_rec_untprc_dtl3,
           COALESCE(f23.mkt_rec_untprc_dtl4 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl4, 0)
             AS mkt_rec_untprc_dtl4,
           COALESCE(f23.mkt_rec_untprc_dtl5 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl5, 0)
             AS mkt_rec_untprc_dtl5,
           COALESCE(f23.mkt_rec_untprc_dtl6 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl6, 0)
             AS mkt_rec_untprc_dtl6,
           COALESCE(f23.mkt_rec_untprc_dtl7 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl7, 0)
             AS mkt_rec_untprc_dtl7,
           COALESCE(f23.mkt_rec_untprc_dtl8 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl8, 0)
             AS mkt_rec_untprc_dtl8,
           COALESCE(f23.mkt_rec_untprc_dtl9 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl9, 0)
             AS mkt_rec_untprc_dtl9,
           COALESCE(f23.mkt_rec_untprc_dtl10 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl10, 0)
             AS mkt_rec_untprc_dtl10,
           COALESCE(f23.mkt_rec_untprc_dtl11 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl11, 0)
             AS mkt_rec_untprc_dtl11,
           COALESCE(f23.mkt_rec_untprc_dtl12 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl12, 0)
             AS mkt_rec_untprc_dtl12,
           COALESCE(f23.mkt_rec_untprc_dtl13 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl13, 0)
             AS mkt_rec_untprc_dtl13,
           COALESCE(f23.mkt_rec_untprc_dtl14 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl14, 0)
             AS mkt_rec_untprc_dtl14,
           COALESCE(f23.mkt_rec_untprc_dtl15 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl15, 0)
             AS mkt_rec_untprc_dtl15,
           COALESCE(f23.mkt_rec_untprc_dtl16 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl16, 0)
             AS mkt_rec_untprc_dtl16,
           COALESCE(f23.mkt_rec_untprc_dtl17 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl17, 0)
             AS mkt_rec_untprc_dtl17,
           COALESCE(f23.mkt_rec_untprc_dtl18 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl18, 0)
             AS mkt_rec_untprc_dtl18,
           COALESCE(f23.mkt_rec_untprc_dtl19 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl19, 0)
             AS mkt_rec_untprc_dtl19,
           COALESCE(f23.mkt_rec_untprc_dtl20 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl20, 0)
             AS mkt_rec_untprc_dtl20,
           COALESCE(f23.mkt_rec_untprc_dtl21 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl21, 0)
             AS mkt_rec_untprc_dtl21,
           COALESCE(f23.mkt_rec_untprc_dtl22 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl22, 0)
             AS mkt_rec_untprc_dtl22,
           COALESCE(f23.mkt_rec_untprc_dtl23 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl23, 0)
             AS mkt_rec_untprc_dtl23,
           COALESCE(f23.mkt_rec_untprc_dtl24 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl24, 0)
             AS mkt_rec_untprc_dtl24,
           COALESCE(f23.mkt_rec_untprc_dtl25 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl25, 0)
             AS mkt_rec_untprc_dtl25,
           COALESCE(f23.mkt_rec_untprc_dtl26 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl26, 0)
             AS mkt_rec_untprc_dtl26,
           COALESCE(f23.mkt_rec_untprc_dtl27 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl27, 0)
             AS mkt_rec_untprc_dtl27,
           COALESCE(f23.mkt_rec_untprc_dtl28 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl28, 0)
             AS mkt_rec_untprc_dtl28,
           COALESCE(f23.mkt_rec_untprc_dtl29 * q.inv_um_scalar, f14.mkt_slf_va_cst_dtl29, 0)
             AS mkt_rec_untprc_dtl29,
           COALESCE(f23.dsc_rec_untprc_dtl1 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl1, 0)
             AS dsc_rec_untprc_dtl1,
           COALESCE(f23.dsc_rec_untprc_dtl2 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl2, 0)
             AS dsc_rec_untprc_dtl2,
           COALESCE(f23.dsc_rec_untprc_dtl3 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl3, 0)
             AS dsc_rec_untprc_dtl3,
           COALESCE(f23.dsc_rec_untprc_dtl4 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl4, 0)
             AS dsc_rec_untprc_dtl4,
           COALESCE(f23.dsc_rec_untprc_dtl5 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl5, 0)
             AS dsc_rec_untprc_dtl5,
           COALESCE(f23.dsc_rec_untprc_dtl6 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl6, 0)
             AS dsc_rec_untprc_dtl6,
           COALESCE(f23.dsc_rec_untprc_dtl7 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl7, 0)
             AS dsc_rec_untprc_dtl7,
           COALESCE(f23.dsc_rec_untprc_dtl8 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl8, 0)
             AS dsc_rec_untprc_dtl8,
           COALESCE(f23.dsc_rec_untprc_dtl9 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl9, 0)
             AS dsc_rec_untprc_dtl9,
           COALESCE(f23.dsc_rec_untprc_dtl10 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl10, 0)
             AS dsc_rec_untprc_dtl10,
           COALESCE(f23.dsc_rec_untprc_dtl11 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl11, 0)
             AS dsc_rec_untprc_dtl11,
           COALESCE(f23.dsc_rec_untprc_dtl12 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl12, 0)
             AS dsc_rec_untprc_dtl12,
           COALESCE(f23.dsc_rec_untprc_dtl13 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl13, 0)
             AS dsc_rec_untprc_dtl13,
           COALESCE(f23.dsc_rec_untprc_dtl14 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl14, 0)
             AS dsc_rec_untprc_dtl14,
           COALESCE(f23.dsc_rec_untprc_dtl15 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl15, 0)
             AS dsc_rec_untprc_dtl15,
           COALESCE(f23.dsc_rec_untprc_dtl16 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl16, 0)
             AS dsc_rec_untprc_dtl16,
           COALESCE(f23.dsc_rec_untprc_dtl17 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl17, 0)
             AS dsc_rec_untprc_dtl17,
           COALESCE(f23.dsc_rec_untprc_dtl18 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl18, 0)
             AS dsc_rec_untprc_dtl18,
           COALESCE(f23.dsc_rec_untprc_dtl19 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl19, 0)
             AS dsc_rec_untprc_dtl19,
           COALESCE(f23.dsc_rec_untprc_dtl20 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl20, 0)
             AS dsc_rec_untprc_dtl20,
           COALESCE(f23.dsc_rec_untprc_dtl21 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl21, 0)
             AS dsc_rec_untprc_dtl21,
           COALESCE(f23.dsc_rec_untprc_dtl22 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl22, 0)
             AS dsc_rec_untprc_dtl22,
           COALESCE(f23.dsc_rec_untprc_dtl23 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl23, 0)
             AS dsc_rec_untprc_dtl23,
           COALESCE(f23.dsc_rec_untprc_dtl24 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl24, 0)
             AS dsc_rec_untprc_dtl24,
           COALESCE(f23.dsc_rec_untprc_dtl25 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl25, 0)
             AS dsc_rec_untprc_dtl25,
           COALESCE(f23.dsc_rec_untprc_dtl26 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl26, 0)
             AS dsc_rec_untprc_dtl26,
           COALESCE(f23.dsc_rec_untprc_dtl27 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl27, 0)
             AS dsc_rec_untprc_dtl27,
           COALESCE(f23.dsc_rec_untprc_dtl28 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl28, 0)
             AS dsc_rec_untprc_dtl28,
           COALESCE(f23.dsc_rec_untprc_dtl29 * q.inv_um_scalar, f14.dsc_slf_va_cst_dtl29, 0)
             AS dsc_rec_untprc_dtl29,
           NVL(f8.va_cost1, 0) AS make_va_cost1,
           NVL(f8.va_cost2, 0) AS make_va_cost2,
           NVL(f8.va_cost3, 0) AS make_va_cost3,
           NVL(f8.va_cost4, 0) AS make_va_cost4,
           NVL(f8.va_cost5, 0) AS make_va_cost5,
           NVL(f8.va_cost6, 0) AS make_va_cost6,
           NVL(f8.va_cost7, 0) AS make_va_cost7,
           NVL(f8.va_cost8, 0) AS make_va_cost8,
           NVL(f8.va_cost9, 0) AS make_va_cost9,
           NVL(f8.va_cost10, 0) AS make_va_cost10,
           NVL(f8.va_cost11, 0) AS make_va_cost11,
           NVL(f8.va_cost12, 0) AS make_va_cost12,
           NVL(f8.va_cost13, 0) AS make_va_cost13,
           NVL(f8.va_cost14, 0) AS make_va_cost14,
           NVL(f8.va_cost15, 0) AS make_va_cost15,
           NVL(f8.va_cost16, 0) AS make_va_cost16,
           NVL(f8.va_cost17, 0) AS make_va_cost17,
           NVL(f8.va_cost18, 0) AS make_va_cost18,
           NVL(f8.va_cost19, 0) AS make_va_cost19
           -- 2014-06-11 fw)ishiguro mod-end
      FROM (
             SELECT i.ccn,
                    i.item,
                    i.revision,
                    i.llc,
                    i.make,
                    -- 2014-06-23 fw)ishiguro add-start v1.007
                    i.phantom,
                    -- 2014-06-23 fw)ishiguro add-end
                    C_X9110Q.fn_get_inv_um_scalar(i.buy_um, i.stock_um, -1) AS inv_um_scalar,
                    SUBSTR(a.user_alpha1, 1, 4) AS zone_cd,
                    (
                      SELECT MAX(f2_.year_month)
                        FROM c_f202d f2_        -- [受入実績集計]
                       WHERE f2_.ccn      = i.ccn
                         AND f2_.item     = i.item
                         AND f2_.revision = i.revision
                         AND f2_.year_month BETWEEN x_base_year_month AND x_year_month
                         AND i.make = c_glovia_null_string
                    ) AS f2_year_month,
                    (
                      SELECT MAX(f3_.year_month)
                        FROM c_f203d f3_        -- [受入実績集計（内訳）]
                       WHERE f3_.ccn      = i.ccn
                         AND f3_.item     = i.item
                         AND f3_.revision = i.revision
                         AND f3_.year_month BETWEEN x_base_year_month AND x_year_month
                         AND i.make = c_glovia_null_string
                    ) AS f3_year_month
               FROM item_ccn i
              INNER JOIN c_a105d a
                 ON a.ccn      = i.ccn
                AND a.item     = i.item
                AND a.revision = i.revision
              WHERE i.ccn = x_ccn
                AND ( i.make       = c_glovia_yes      -- 製造品
                   OR a.direct_div = c_glovia_yes )    -- 購入品直材
           ) q
      LEFT JOIN cost_itm ci                     -- [原価品目]
        ON ci.ccn      = q.ccn
       AND ci.bcr_type = c_bcr_type_std
       AND ci.item     = q.item
       AND ci.revision = q.revision
       AND ci.bcr_alt  = c_glovia_null_string
       AND q.make      = c_glovia_null_string
      LEFT JOIN c_f202d f22                     -- [受入実績集計]
        ON f22.ccn        = q.ccn
       AND f22.item       = q.item
       AND f22.revision   = q.revision
       AND f22.year_month = q.f2_year_month
       AND q.make         = c_glovia_null_string
      LEFT JOIN c_f103d f13                     -- [標準原価積上情報]
        ON f13.ccn      = q.ccn
       AND f13.bcr_type = c_bcr_type_std
       AND f13.item     = q.item
       AND f13.revision = q.revision
       AND f13.bcr_alt  = c_glovia_null_string
       AND q.make       = c_glovia_null_string
      LEFT JOIN c_f203d f23                     -- [受入実績集計（内訳）]
        ON f23.ccn        = q.ccn
       AND f23.item       = q.item
       AND f23.revision   = q.revision
       AND f23.year_month = q.f3_year_month
       AND q.make         = c_glovia_null_string
      LEFT JOIN c_f104d f14                     -- [標準原価積上情報（内訳）]
        ON f14.ccn      = q.ccn
       AND f14.bcr_type = c_bcr_type_std
       AND f14.item     = q.item
       AND f14.revision = q.revision
       AND f14.bcr_alt  = c_glovia_null_string
       AND q.make       = c_glovia_null_string
      LEFT JOIN c_f208d f8                      -- [ゾーン/工程実績付加価値単価]
        ON f8.ccn          = q.ccn
       AND f8.zone_cd      = q.zone_cd
       AND f8.budget_group = c_budget_group_all
       AND f8.year_month   = x_year_month
       AND q.make          = c_glovia_yes
     ORDER BY q.llc DESC,
              q.item ASC,
              q.revision ASC;

  -- 2018-01-30 fj)miyagawa add-start v2.0
  g_process_id        s_mlbom.process_id%TYPE;
  -- 2018-01-30 fj)miyagawa add-end

  -- [部品表] から下位構成品の [実績原価積上情報], [実績原価積上情報（内訳）] を検索するカーソル
  CURSOR cu_bom(
    x_ccn           bom.ccn%TYPE,
    x_item          bom.item%TYPE,
    x_revision      bom.revision%TYPE,
    x_year_month    c_f204d.year_month%TYPE,
    x_posting_date  DATE)
  IS
    SELECT q.ccn,
           q.comp_item,
           q.comp_rev,
           q.comp_qty,
           i.make AS comp_make,
           -- 2014-06-27 fw)ishiguro add-start v1.008
           i.phantom AS comp_phantom,
           -- 2014-06-27 fw)ishiguro add-end
           i.mat_supply AS comp_mat_supply,
           -- 2014-06-13 fw)ishiguro mod-start v1.006
           CASE i.make
             WHEN c_glovia_yes THEN
               c_glovia_null_string
             ELSE
               a.ven_payment
           END AS comp_ven_payment,
           -- 2014-06-13 fw)ishiguro mod-end
           x_year_month AS year_month,
           -- 2014-06-24 fw)ishiguro mod-start v1.006
           NVL(f24.self_va_cost1, 0) * q.comp_qty AS self_va_cost1,
           NVL(f24.self_va_cost2, 0) * q.comp_qty AS self_va_cost2,
           NVL(f24.self_va_cost3, 0) * q.comp_qty AS self_va_cost3,
           NVL(f24.self_va_cost4, 0) * q.comp_qty AS self_va_cost4,
           NVL(f24.self_va_cost5, 0) * q.comp_qty AS self_va_cost5,
           NVL(f24.self_va_cost6, 0) * q.comp_qty AS self_va_cost6,
           NVL(f24.self_va_cost7, 0) * q.comp_qty AS self_va_cost7,
           NVL(f24.self_va_cost8, 0) * q.comp_qty AS self_va_cost8,
           NVL(f24.self_va_cost9, 0) * q.comp_qty AS self_va_cost9,
           NVL(f24.self_va_cost10, 0) * q.comp_qty AS self_va_cost10,
           NVL(f24.self_va_cost11, 0) * q.comp_qty AS self_va_cost11,
           NVL(f24.self_va_cost12, 0) * q.comp_qty AS self_va_cost12,
           NVL(f24.self_va_cost13, 0) * q.comp_qty AS self_va_cost13,
           NVL(f24.self_va_cost14, 0) * q.comp_qty AS self_va_cost14,
           NVL(f24.self_va_cost15, 0) * q.comp_qty AS self_va_cost15,
           NVL(f24.self_va_cost16, 0) * q.comp_qty AS self_va_cost16,
           NVL(f24.self_va_cost17, 0) * q.comp_qty AS self_va_cost17,
           NVL(f24.self_va_cost18, 0) * q.comp_qty AS self_va_cost18,
           NVL(f24.self_va_cost19, 0) * q.comp_qty AS self_va_cost19,
           NVL(f24.comp_va_cost1, 0) * q.comp_qty AS comp_va_cost1,
           NVL(f24.comp_va_cost2, 0) * q.comp_qty AS comp_va_cost2,
           NVL(f24.comp_va_cost3, 0) * q.comp_qty AS comp_va_cost3,
           NVL(f24.comp_va_cost4, 0) * q.comp_qty AS comp_va_cost4,
           NVL(f24.comp_va_cost5, 0) * q.comp_qty AS comp_va_cost5,
           NVL(f24.comp_va_cost6, 0) * q.comp_qty AS comp_va_cost6,
           NVL(f24.comp_va_cost7, 0) * q.comp_qty AS comp_va_cost7,
           NVL(f24.comp_va_cost8, 0) * q.comp_qty AS comp_va_cost8,
           NVL(f24.comp_va_cost9, 0) * q.comp_qty AS comp_va_cost9,
           NVL(f24.comp_va_cost10, 0) * q.comp_qty AS comp_va_cost10,
           NVL(f24.comp_va_cost11, 0) * q.comp_qty AS comp_va_cost11,
           NVL(f24.comp_va_cost12, 0) * q.comp_qty AS comp_va_cost12,
           NVL(f24.comp_va_cost13, 0) * q.comp_qty AS comp_va_cost13,
           NVL(f24.comp_va_cost14, 0) * q.comp_qty AS comp_va_cost14,
           NVL(f24.comp_va_cost15, 0) * q.comp_qty AS comp_va_cost15,
           NVL(f24.comp_va_cost16, 0) * q.comp_qty AS comp_va_cost16,
           NVL(f24.comp_va_cost17, 0) * q.comp_qty AS comp_va_cost17,
           NVL(f24.comp_va_cost18, 0) * q.comp_qty AS comp_va_cost18,
           NVL(f24.comp_va_cost19, 0) * q.comp_qty AS comp_va_cost19,
           NVL(f24.sum_va_cost1, 0) * q.comp_qty AS sum_va_cost1,
           NVL(f24.sum_va_cost2, 0) * q.comp_qty AS sum_va_cost2,
           NVL(f24.sum_va_cost3, 0) * q.comp_qty AS sum_va_cost3,
           NVL(f24.sum_va_cost4, 0) * q.comp_qty AS sum_va_cost4,
           NVL(f24.sum_va_cost5, 0) * q.comp_qty AS sum_va_cost5,
           NVL(f24.sum_va_cost6, 0) * q.comp_qty AS sum_va_cost6,
           NVL(f24.sum_va_cost7, 0) * q.comp_qty AS sum_va_cost7,
           NVL(f24.sum_va_cost8, 0) * q.comp_qty AS sum_va_cost8,
           NVL(f24.sum_va_cost9, 0) * q.comp_qty AS sum_va_cost9,
           NVL(f24.sum_va_cost10, 0) * q.comp_qty AS sum_va_cost10,
           NVL(f24.sum_va_cost11, 0) * q.comp_qty AS sum_va_cost11,
           NVL(f24.sum_va_cost12, 0) * q.comp_qty AS sum_va_cost12,
           NVL(f24.sum_va_cost13, 0) * q.comp_qty AS sum_va_cost13,
           NVL(f24.sum_va_cost14, 0) * q.comp_qty AS sum_va_cost14,
           NVL(f24.sum_va_cost15, 0) * q.comp_qty AS sum_va_cost15,
           NVL(f24.sum_va_cost16, 0) * q.comp_qty AS sum_va_cost16,
           NVL(f24.sum_va_cost17, 0) * q.comp_qty AS sum_va_cost17,
           NVL(f24.sum_va_cost18, 0) * q.comp_qty AS sum_va_cost18,
           NVL(f24.sum_va_cost19, 0) * q.comp_qty AS sum_va_cost19,
           NVL(f25.mkt_slf_va_cst_dtl1, 0) * q.comp_qty AS mkt_slf_va_cst_dtl1,
           NVL(f25.mkt_slf_va_cst_dtl2, 0) * q.comp_qty AS mkt_slf_va_cst_dtl2,
           NVL(f25.mkt_slf_va_cst_dtl3, 0) * q.comp_qty AS mkt_slf_va_cst_dtl3,
           NVL(f25.mkt_slf_va_cst_dtl4, 0) * q.comp_qty AS mkt_slf_va_cst_dtl4,
           NVL(f25.mkt_slf_va_cst_dtl5, 0) * q.comp_qty AS mkt_slf_va_cst_dtl5,
           NVL(f25.mkt_slf_va_cst_dtl6, 0) * q.comp_qty AS mkt_slf_va_cst_dtl6,
           NVL(f25.mkt_slf_va_cst_dtl7, 0) * q.comp_qty AS mkt_slf_va_cst_dtl7,
           NVL(f25.mkt_slf_va_cst_dtl8, 0) * q.comp_qty AS mkt_slf_va_cst_dtl8,
           NVL(f25.mkt_slf_va_cst_dtl9, 0) * q.comp_qty AS mkt_slf_va_cst_dtl9,
           NVL(f25.mkt_slf_va_cst_dtl10, 0) * q.comp_qty AS mkt_slf_va_cst_dtl10,
           NVL(f25.mkt_slf_va_cst_dtl11, 0) * q.comp_qty AS mkt_slf_va_cst_dtl11,
           NVL(f25.mkt_slf_va_cst_dtl12, 0) * q.comp_qty AS mkt_slf_va_cst_dtl12,
           NVL(f25.mkt_slf_va_cst_dtl13, 0) * q.comp_qty AS mkt_slf_va_cst_dtl13,
           NVL(f25.mkt_slf_va_cst_dtl14, 0) * q.comp_qty AS mkt_slf_va_cst_dtl14,
           NVL(f25.mkt_slf_va_cst_dtl15, 0) * q.comp_qty AS mkt_slf_va_cst_dtl15,
           NVL(f25.mkt_slf_va_cst_dtl16, 0) * q.comp_qty AS mkt_slf_va_cst_dtl16,
           NVL(f25.mkt_slf_va_cst_dtl17, 0) * q.comp_qty AS mkt_slf_va_cst_dtl17,
           NVL(f25.mkt_slf_va_cst_dtl18, 0) * q.comp_qty AS mkt_slf_va_cst_dtl18,
           NVL(f25.mkt_slf_va_cst_dtl19, 0) * q.comp_qty AS mkt_slf_va_cst_dtl19,
           NVL(f25.mkt_slf_va_cst_dtl20, 0) * q.comp_qty AS mkt_slf_va_cst_dtl20,
           NVL(f25.mkt_slf_va_cst_dtl21, 0) * q.comp_qty AS mkt_slf_va_cst_dtl21,
           NVL(f25.mkt_slf_va_cst_dtl22, 0) * q.comp_qty AS mkt_slf_va_cst_dtl22,
           NVL(f25.mkt_slf_va_cst_dtl23, 0) * q.comp_qty AS mkt_slf_va_cst_dtl23,
           NVL(f25.mkt_slf_va_cst_dtl24, 0) * q.comp_qty AS mkt_slf_va_cst_dtl24,
           NVL(f25.mkt_slf_va_cst_dtl25, 0) * q.comp_qty AS mkt_slf_va_cst_dtl25,
           NVL(f25.mkt_slf_va_cst_dtl26, 0) * q.comp_qty AS mkt_slf_va_cst_dtl26,
           NVL(f25.mkt_slf_va_cst_dtl27, 0) * q.comp_qty AS mkt_slf_va_cst_dtl27,
           NVL(f25.mkt_slf_va_cst_dtl28, 0) * q.comp_qty AS mkt_slf_va_cst_dtl28,
           NVL(f25.mkt_slf_va_cst_dtl29, 0) * q.comp_qty AS mkt_slf_va_cst_dtl29,
           NVL(f25.mkt_cmp_va_cst_dtl1, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl1,
           NVL(f25.mkt_cmp_va_cst_dtl2, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl2,
           NVL(f25.mkt_cmp_va_cst_dtl3, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl3,
           NVL(f25.mkt_cmp_va_cst_dtl4, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl4,
           NVL(f25.mkt_cmp_va_cst_dtl5, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl5,
           NVL(f25.mkt_cmp_va_cst_dtl6, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl6,
           NVL(f25.mkt_cmp_va_cst_dtl7, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl7,
           NVL(f25.mkt_cmp_va_cst_dtl8, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl8,
           NVL(f25.mkt_cmp_va_cst_dtl9, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl9,
           NVL(f25.mkt_cmp_va_cst_dtl10, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl10,
           NVL(f25.mkt_cmp_va_cst_dtl11, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl11,
           NVL(f25.mkt_cmp_va_cst_dtl12, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl12,
           NVL(f25.mkt_cmp_va_cst_dtl13, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl13,
           NVL(f25.mkt_cmp_va_cst_dtl14, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl14,
           NVL(f25.mkt_cmp_va_cst_dtl15, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl15,
           NVL(f25.mkt_cmp_va_cst_dtl16, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl16,
           NVL(f25.mkt_cmp_va_cst_dtl17, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl17,
           NVL(f25.mkt_cmp_va_cst_dtl18, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl18,
           NVL(f25.mkt_cmp_va_cst_dtl19, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl19,
           NVL(f25.mkt_cmp_va_cst_dtl20, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl20,
           NVL(f25.mkt_cmp_va_cst_dtl21, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl21,
           NVL(f25.mkt_cmp_va_cst_dtl22, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl22,
           NVL(f25.mkt_cmp_va_cst_dtl23, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl23,
           NVL(f25.mkt_cmp_va_cst_dtl24, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl24,
           NVL(f25.mkt_cmp_va_cst_dtl25, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl25,
           NVL(f25.mkt_cmp_va_cst_dtl26, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl26,
           NVL(f25.mkt_cmp_va_cst_dtl27, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl27,
           NVL(f25.mkt_cmp_va_cst_dtl28, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl28,
           NVL(f25.mkt_cmp_va_cst_dtl29, 0) * q.comp_qty AS mkt_cmp_va_cst_dtl29,
           NVL(f25.mkt_sum_va_cst_dtl1, 0) * q.comp_qty AS mkt_sum_va_cst_dtl1,
           NVL(f25.mkt_sum_va_cst_dtl2, 0) * q.comp_qty AS mkt_sum_va_cst_dtl2,
           NVL(f25.mkt_sum_va_cst_dtl3, 0) * q.comp_qty AS mkt_sum_va_cst_dtl3,
           NVL(f25.mkt_sum_va_cst_dtl4, 0) * q.comp_qty AS mkt_sum_va_cst_dtl4,
           NVL(f25.mkt_sum_va_cst_dtl5, 0) * q.comp_qty AS mkt_sum_va_cst_dtl5,
           NVL(f25.mkt_sum_va_cst_dtl6, 0) * q.comp_qty AS mkt_sum_va_cst_dtl6,
           NVL(f25.mkt_sum_va_cst_dtl7, 0) * q.comp_qty AS mkt_sum_va_cst_dtl7,
           NVL(f25.mkt_sum_va_cst_dtl8, 0) * q.comp_qty AS mkt_sum_va_cst_dtl8,
           NVL(f25.mkt_sum_va_cst_dtl9, 0) * q.comp_qty AS mkt_sum_va_cst_dtl9,
           NVL(f25.mkt_sum_va_cst_dtl10, 0) * q.comp_qty AS mkt_sum_va_cst_dtl10,
           NVL(f25.mkt_sum_va_cst_dtl11, 0) * q.comp_qty AS mkt_sum_va_cst_dtl11,
           NVL(f25.mkt_sum_va_cst_dtl12, 0) * q.comp_qty AS mkt_sum_va_cst_dtl12,
           NVL(f25.mkt_sum_va_cst_dtl13, 0) * q.comp_qty AS mkt_sum_va_cst_dtl13,
           NVL(f25.mkt_sum_va_cst_dtl14, 0) * q.comp_qty AS mkt_sum_va_cst_dtl14,
           NVL(f25.mkt_sum_va_cst_dtl15, 0) * q.comp_qty AS mkt_sum_va_cst_dtl15,
           NVL(f25.mkt_sum_va_cst_dtl16, 0) * q.comp_qty AS mkt_sum_va_cst_dtl16,
           NVL(f25.mkt_sum_va_cst_dtl17, 0) * q.comp_qty AS mkt_sum_va_cst_dtl17,
           NVL(f25.mkt_sum_va_cst_dtl18, 0) * q.comp_qty AS mkt_sum_va_cst_dtl18,
           NVL(f25.mkt_sum_va_cst_dtl19, 0) * q.comp_qty AS mkt_sum_va_cst_dtl19,
           NVL(f25.mkt_sum_va_cst_dtl20, 0) * q.comp_qty AS mkt_sum_va_cst_dtl20,
           NVL(f25.mkt_sum_va_cst_dtl21, 0) * q.comp_qty AS mkt_sum_va_cst_dtl21,
           NVL(f25.mkt_sum_va_cst_dtl22, 0) * q.comp_qty AS mkt_sum_va_cst_dtl22,
           NVL(f25.mkt_sum_va_cst_dtl23, 0) * q.comp_qty AS mkt_sum_va_cst_dtl23,
           NVL(f25.mkt_sum_va_cst_dtl24, 0) * q.comp_qty AS mkt_sum_va_cst_dtl24,
           NVL(f25.mkt_sum_va_cst_dtl25, 0) * q.comp_qty AS mkt_sum_va_cst_dtl25,
           NVL(f25.mkt_sum_va_cst_dtl26, 0) * q.comp_qty AS mkt_sum_va_cst_dtl26,
           NVL(f25.mkt_sum_va_cst_dtl27, 0) * q.comp_qty AS mkt_sum_va_cst_dtl27,
           NVL(f25.mkt_sum_va_cst_dtl28, 0) * q.comp_qty AS mkt_sum_va_cst_dtl28,
           NVL(f25.mkt_sum_va_cst_dtl29, 0) * q.comp_qty AS mkt_sum_va_cst_dtl29,
           NVL(f25.dsc_slf_va_cst_dtl1, 0) * q.comp_qty AS dsc_slf_va_cst_dtl1,
           NVL(f25.dsc_slf_va_cst_dtl2, 0) * q.comp_qty AS dsc_slf_va_cst_dtl2,
           NVL(f25.dsc_slf_va_cst_dtl3, 0) * q.comp_qty AS dsc_slf_va_cst_dtl3,
           NVL(f25.dsc_slf_va_cst_dtl4, 0) * q.comp_qty AS dsc_slf_va_cst_dtl4,
           NVL(f25.dsc_slf_va_cst_dtl5, 0) * q.comp_qty AS dsc_slf_va_cst_dtl5,
           NVL(f25.dsc_slf_va_cst_dtl6, 0) * q.comp_qty AS dsc_slf_va_cst_dtl6,
           NVL(f25.dsc_slf_va_cst_dtl7, 0) * q.comp_qty AS dsc_slf_va_cst_dtl7,
           NVL(f25.dsc_slf_va_cst_dtl8, 0) * q.comp_qty AS dsc_slf_va_cst_dtl8,
           NVL(f25.dsc_slf_va_cst_dtl9, 0) * q.comp_qty AS dsc_slf_va_cst_dtl9,
           NVL(f25.dsc_slf_va_cst_dtl10, 0) * q.comp_qty AS dsc_slf_va_cst_dtl10,
           NVL(f25.dsc_slf_va_cst_dtl11, 0) * q.comp_qty AS dsc_slf_va_cst_dtl11,
           NVL(f25.dsc_slf_va_cst_dtl12, 0) * q.comp_qty AS dsc_slf_va_cst_dtl12,
           NVL(f25.dsc_slf_va_cst_dtl13, 0) * q.comp_qty AS dsc_slf_va_cst_dtl13,
           NVL(f25.dsc_slf_va_cst_dtl14, 0) * q.comp_qty AS dsc_slf_va_cst_dtl14,
           NVL(f25.dsc_slf_va_cst_dtl15, 0) * q.comp_qty AS dsc_slf_va_cst_dtl15,
           NVL(f25.dsc_slf_va_cst_dtl16, 0) * q.comp_qty AS dsc_slf_va_cst_dtl16,
           NVL(f25.dsc_slf_va_cst_dtl17, 0) * q.comp_qty AS dsc_slf_va_cst_dtl17,
           NVL(f25.dsc_slf_va_cst_dtl18, 0) * q.comp_qty AS dsc_slf_va_cst_dtl18,
           NVL(f25.dsc_slf_va_cst_dtl19, 0) * q.comp_qty AS dsc_slf_va_cst_dtl19,
           NVL(f25.dsc_slf_va_cst_dtl20, 0) * q.comp_qty AS dsc_slf_va_cst_dtl20,
           NVL(f25.dsc_slf_va_cst_dtl21, 0) * q.comp_qty AS dsc_slf_va_cst_dtl21,
           NVL(f25.dsc_slf_va_cst_dtl22, 0) * q.comp_qty AS dsc_slf_va_cst_dtl22,
           NVL(f25.dsc_slf_va_cst_dtl23, 0) * q.comp_qty AS dsc_slf_va_cst_dtl23,
           NVL(f25.dsc_slf_va_cst_dtl24, 0) * q.comp_qty AS dsc_slf_va_cst_dtl24,
           NVL(f25.dsc_slf_va_cst_dtl25, 0) * q.comp_qty AS dsc_slf_va_cst_dtl25,
           NVL(f25.dsc_slf_va_cst_dtl26, 0) * q.comp_qty AS dsc_slf_va_cst_dtl26,
           NVL(f25.dsc_slf_va_cst_dtl27, 0) * q.comp_qty AS dsc_slf_va_cst_dtl27,
           NVL(f25.dsc_slf_va_cst_dtl28, 0) * q.comp_qty AS dsc_slf_va_cst_dtl28,
           NVL(f25.dsc_slf_va_cst_dtl29, 0) * q.comp_qty AS dsc_slf_va_cst_dtl29,
           NVL(f25.dsc_cmp_va_cst_dtl1, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl1,
           NVL(f25.dsc_cmp_va_cst_dtl2, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl2,
           NVL(f25.dsc_cmp_va_cst_dtl3, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl3,
           NVL(f25.dsc_cmp_va_cst_dtl4, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl4,
           NVL(f25.dsc_cmp_va_cst_dtl5, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl5,
           NVL(f25.dsc_cmp_va_cst_dtl6, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl6,
           NVL(f25.dsc_cmp_va_cst_dtl7, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl7,
           NVL(f25.dsc_cmp_va_cst_dtl8, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl8,
           NVL(f25.dsc_cmp_va_cst_dtl9, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl9,
           NVL(f25.dsc_cmp_va_cst_dtl10, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl10,
           NVL(f25.dsc_cmp_va_cst_dtl11, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl11,
           NVL(f25.dsc_cmp_va_cst_dtl12, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl12,
           NVL(f25.dsc_cmp_va_cst_dtl13, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl13,
           NVL(f25.dsc_cmp_va_cst_dtl14, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl14,
           NVL(f25.dsc_cmp_va_cst_dtl15, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl15,
           NVL(f25.dsc_cmp_va_cst_dtl16, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl16,
           NVL(f25.dsc_cmp_va_cst_dtl17, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl17,
           NVL(f25.dsc_cmp_va_cst_dtl18, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl18,
           NVL(f25.dsc_cmp_va_cst_dtl19, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl19,
           NVL(f25.dsc_cmp_va_cst_dtl20, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl20,
           NVL(f25.dsc_cmp_va_cst_dtl21, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl21,
           NVL(f25.dsc_cmp_va_cst_dtl22, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl22,
           NVL(f25.dsc_cmp_va_cst_dtl23, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl23,
           NVL(f25.dsc_cmp_va_cst_dtl24, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl24,
           NVL(f25.dsc_cmp_va_cst_dtl25, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl25,
           NVL(f25.dsc_cmp_va_cst_dtl26, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl26,
           NVL(f25.dsc_cmp_va_cst_dtl27, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl27,
           NVL(f25.dsc_cmp_va_cst_dtl28, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl28,
           NVL(f25.dsc_cmp_va_cst_dtl29, 0) * q.comp_qty AS dsc_cmp_va_cst_dtl29,
           NVL(f25.dsc_sum_va_cst_dtl1, 0) * q.comp_qty AS dsc_sum_va_cst_dtl1,
           NVL(f25.dsc_sum_va_cst_dtl2, 0) * q.comp_qty AS dsc_sum_va_cst_dtl2,
           NVL(f25.dsc_sum_va_cst_dtl3, 0) * q.comp_qty AS dsc_sum_va_cst_dtl3,
           NVL(f25.dsc_sum_va_cst_dtl4, 0) * q.comp_qty AS dsc_sum_va_cst_dtl4,
           NVL(f25.dsc_sum_va_cst_dtl5, 0) * q.comp_qty AS dsc_sum_va_cst_dtl5,
           NVL(f25.dsc_sum_va_cst_dtl6, 0) * q.comp_qty AS dsc_sum_va_cst_dtl6,
           NVL(f25.dsc_sum_va_cst_dtl7, 0) * q.comp_qty AS dsc_sum_va_cst_dtl7,
           NVL(f25.dsc_sum_va_cst_dtl8, 0) * q.comp_qty AS dsc_sum_va_cst_dtl8,
           NVL(f25.dsc_sum_va_cst_dtl9, 0) * q.comp_qty AS dsc_sum_va_cst_dtl9,
           NVL(f25.dsc_sum_va_cst_dtl10, 0) * q.comp_qty AS dsc_sum_va_cst_dtl10,
           NVL(f25.dsc_sum_va_cst_dtl11, 0) * q.comp_qty AS dsc_sum_va_cst_dtl11,
           NVL(f25.dsc_sum_va_cst_dtl12, 0) * q.comp_qty AS dsc_sum_va_cst_dtl12,
           NVL(f25.dsc_sum_va_cst_dtl13, 0) * q.comp_qty AS dsc_sum_va_cst_dtl13,
           NVL(f25.dsc_sum_va_cst_dtl14, 0) * q.comp_qty AS dsc_sum_va_cst_dtl14,
           NVL(f25.dsc_sum_va_cst_dtl15, 0) * q.comp_qty AS dsc_sum_va_cst_dtl15,
           NVL(f25.dsc_sum_va_cst_dtl16, 0) * q.comp_qty AS dsc_sum_va_cst_dtl16,
           NVL(f25.dsc_sum_va_cst_dtl17, 0) * q.comp_qty AS dsc_sum_va_cst_dtl17,
           NVL(f25.dsc_sum_va_cst_dtl18, 0) * q.comp_qty AS dsc_sum_va_cst_dtl18,
           NVL(f25.dsc_sum_va_cst_dtl19, 0) * q.comp_qty AS dsc_sum_va_cst_dtl19,
           NVL(f25.dsc_sum_va_cst_dtl20, 0) * q.comp_qty AS dsc_sum_va_cst_dtl20,
           NVL(f25.dsc_sum_va_cst_dtl21, 0) * q.comp_qty AS dsc_sum_va_cst_dtl21,
           NVL(f25.dsc_sum_va_cst_dtl22, 0) * q.comp_qty AS dsc_sum_va_cst_dtl22,
           NVL(f25.dsc_sum_va_cst_dtl23, 0) * q.comp_qty AS dsc_sum_va_cst_dtl23,
           NVL(f25.dsc_sum_va_cst_dtl24, 0) * q.comp_qty AS dsc_sum_va_cst_dtl24,
           NVL(f25.dsc_sum_va_cst_dtl25, 0) * q.comp_qty AS dsc_sum_va_cst_dtl25,
           NVL(f25.dsc_sum_va_cst_dtl26, 0) * q.comp_qty AS dsc_sum_va_cst_dtl26,
           NVL(f25.dsc_sum_va_cst_dtl27, 0) * q.comp_qty AS dsc_sum_va_cst_dtl27,
           NVL(f25.dsc_sum_va_cst_dtl28, 0) * q.comp_qty AS dsc_sum_va_cst_dtl28,
           NVL(f25.dsc_sum_va_cst_dtl29, 0) * q.comp_qty AS dsc_sum_va_cst_dtl29,
           q.phantom,
           q.sel_dummy_flg
           -- 2014-06-24 fw)ishiguro mod-end
      FROM (
        -- 2018-01-30 fj)miyagawa add-start v2.0
        -- s_mlbomの取得
        WITH bom2 as 
        (
        SELECT
             x_ccn             ccn
            ,itm_srce_item     item
            ,itm_srce_rev      revision
            ,item              comp_item
            ,revision          comp_rev
            ,qty               comp_qty
            ,bom_useq          bom_useq
            ,c_bcr_type_cur    bcr_type
            ,c_glovia_null_string    bcr_alt
-- 2018/03/12 MOD-S by FJ)Shige V2.2
--            ,c_glovia_null_string    alt_comp
            ,alt               alt_comp
-- 2018/03/12 MOD-E
            ,effbeg            effbeg
            ,effend            effend
        FROM
            s_mlbom
        WHERE
            process_id    = g_process_id
        )
        -- 2018-01-30 fj)miyagawa add-end
           SELECT b.ccn,
                  b.comp_item,
                  b.comp_rev,
                  b.comp_qty,
                  -- 2014-06-24 fw)ishiguro add-start v1.006
                  b.bom_useq,
                  j.phantom,
-- 2018/03/12 MOD-S by FJ)TATAMI V2.1
--                  SUBSTR(j.user2, 1, 1) AS sel_dummy_flg
                  CASE
                    WHEN NVL( SUBSTR( j.USER_ALPHA2, 18, 1 ), c_glovia_null_string ) = c_glovia_yes THEN 'Y'
                    ELSE SUBSTR( j.USER2, 1, 1 )
                  END SEL_DUMMY_FLG
-- 2018/03/12 MOD-E
                  -- 2014-06-24 fw)ishiguro add-end
             -- 2018-01-26 fj)miyagawa mod-start v2.0
--             FROM bom b
             FROM bom2 b
             -- 2018-01-26 fj)miyagawa mod-end
            -- 2014-06-13 fw)ishiguro add-start v1.006
            INNER JOIN item_ccn j               -- [品目マスタ]（親品目）
               ON j.ccn      = b.ccn
              AND j.item     = b.item
              AND j.revision = b.revision
            -- 2014-06-13 fw)ishiguro add-end
            WHERE b.ccn      = x_ccn
              AND b.bcr_type = c_bcr_type_cur
              AND b.item     = x_item
              AND b.revision = x_revision
              AND b.bcr_alt  = c_glovia_null_string
              AND b.alt_comp = c_glovia_null_string
              AND b.comp_qty > 0
              AND x_posting_date
                    BETWEEN NVL(b.effbeg, c_max_past)
                        AND NVL(b.effend, c_max_future)
              -- 2014-06-24 fw)ishiguro add-start v1.006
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
              -- 2014-06-24 fw)ishiguro add-end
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
      LEFT JOIN c_f204d f24                     -- [実績原価積上情報]
        ON f24.ccn        = q.ccn
       AND f24.item       = q.comp_item
       AND f24.revision   = q.comp_rev
       AND f24.mas_loc    = c_mas_loc_all
       AND f24.year_month = x_year_month
      LEFT JOIN c_f205d f25                     -- [実績原価積上情報（内訳）]
        ON f25.ccn        = q.ccn
       AND f25.item       = q.comp_item
       AND f25.revision   = q.comp_rev
       AND f25.mas_loc    = c_mas_loc_all
       AND f25.year_month = x_year_month
--     -- 2014-06-04 fw)ishiguro add-start v1.006
     ORDER BY q.bom_useq ASC;
--     -- 2014-06-04 fw)ishiguro add-end

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);            -- ログファイル名
  g_buffer            VARCHAR2(1024);           -- 作業領域
  g_active_proc       CHAR(30);                 -- 実行中プロシジャ名

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（原価積上計算）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_year_month  IN  VARCHAR2,
    p_ret_code    OUT NUMBER);

  -- [実績原価積上情報] 削除
  PROCEDURE pr_delete_f204d(
    p_ccn         IN  c_f204d.ccn%TYPE,
    p_year_month  IN  c_f204d.year_month%TYPE);

  -- [実績原価積上情報（内訳）] 削除
  PROCEDURE pr_delete_f205d(
    p_ccn         IN  c_f205d.ccn%TYPE,
    p_year_month  IN  c_f205d.year_month%TYPE);

  -- [実績原価積上情報] 設定
  PROCEDURE pr_setup_f204d(
    p_item_info   IN  cu_item_ccn%ROWTYPE,
    p_f204d       OUT c_f204d%ROWTYPE);

  -- [実績原価積上情報（内訳）] 設定
  PROCEDURE pr_setup_f205d(
    p_item_info   IN  cu_item_ccn%ROWTYPE,
    p_f205d       OUT c_f205d%ROWTYPE);

  -- [実績原価積上情報] 積上げ
  PROCEDURE pr_rollup_f204d(
    p_make        IN     item_ccn.make%TYPE,
    p_comp_info   IN     cu_bom%ROWTYPE,
    p_f204d       IN OUT c_f204d%ROWTYPE);

  -- [実績原価積上情報（内訳）] 積上げ
  PROCEDURE pr_rollup_f205d(
    p_make        IN     item_ccn.make%TYPE,
    p_comp_info   IN     cu_bom%ROWTYPE,
    p_f205d       IN OUT c_f205d%ROWTYPE);

  -- [実績原価積上情報] 合計値算出
  PROCEDURE pr_sumup_f204d(p_f204d IN OUT c_f204d%ROWTYPE);

  -- [実績原価積上情報（内訳）] 合計値算出
  PROCEDURE pr_sumup_f205d(p_f205d IN OUT c_f205d%ROWTYPE);

  -- [実績原価積上情報] 追加
  PROCEDURE pr_add_f204d(p_f204d IN c_f204d%ROWTYPE);

  -- [実績原価積上情報（内訳）] 追加
  PROCEDURE pr_add_f205d(p_f205d IN c_f205d%ROWTYPE);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f0903q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM)（オプション。
                               デフォールト値: NULL）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_f0903q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_year_month        IN  VARCHAR2 DEFAULT NULL)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_f0903q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  IF p_year_month IS NOT NULL THEN
    g_buffer := g_buffer || ', 処理対象年月[' || p_year_month || ']';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（原価積上計算）
  pr_main(p_jobcode, p_ccn, p_year_month, v_ret_code);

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

END fn_f0903q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理（原価積上計算）
  概要   : 処理対象年月を決定し、[品目マスタ]から全ての直材の品目をLLCの降順で
           取得し、実績原価および実績直接材料費内訳を積み上げる。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_year_month  IN  VARCHAR2,
  p_ret_code    OUT NUMBER)
IS

  v_year_month        VARCHAR2(6);              -- 作業用処理対象年月 (YYYYMM)
  v_posting_date      DATE;                     -- 作業用処理日
  v_year              VARCHAR2(4);              -- 作業用年度 (YYYY)
  v_base_year_month   VARCHAR2(6);              -- 作業用基準年月 (YYYYMM)
  v_f204d             c_f204d%ROWTYPE;          -- [実績原価積上情報]作業用レコード
  v_f205d             c_f205d%ROWTYPE;          -- [実績原価積上情報（内訳）]作業用レコード
  v_add_count         NUMBER(6);                -- 追加件数
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 処理対象年月を設定
  IF p_year_month IS NULL THEN

    -- peve業務年月を取得、設定
    v_year_month := C_X9107Q.fn_get_peve_month(p_ccn);

    IF v_year_month = c_glovia_null_string THEN
      -- peve業務年月が取得できなかった場合

      -- 業務年月取得エラーログを出力
      g_buffer := '【エラー情報】[E0210] 業務年月の取得でエラーが発生しました。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;

    END IF;

  ELSE

    -- 処理対象年月を設定
    v_year_month := p_year_month;

  END IF;

  -- 処理対象年月ログを出力
  g_buffer := '【処理対象年月】' || substr(v_year_month, 1, 4) || '-' || substr(v_year_month, 5, 2);
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 処理日（処理対象年月末日）を算出
  v_posting_date := LAST_DAY(TO_DATE(v_year_month, 'YYYYMM'));

  -- 処理年月に対する年度を取得
  IF SUBSTR(v_year_month, -2) >= c_base_month THEN
    -- ４月から12月の場合

    -- 当年を取得
    v_year := SUBSTR(v_year_month, 1, 4);

  ELSE
    -- １月から３月の場合

    -- 前年を取得
    v_year := TO_CHAR(ADD_MONTHS(TO_DATE(v_year_month, 'YYYYMM'), -12), 'YYYY');

  END IF;

  -- 基準年月を取得
  v_base_year_month := v_year || c_base_month;

  -- 処理対象年月の [実績原価積上情報] を削除
  pr_delete_f204d(p_ccn, v_year_month);

  -- 処理対象年月の [実績原価積上情報（内訳）] を削除
  pr_delete_f205d(p_ccn, v_year_month);

  -- [品目マスタ] から [受入実績集計], [受入実績集計（内訳）] を抽出
  v_add_count := 0;
  FOR rec_item IN cu_item_ccn(p_ccn, v_year_month, v_base_year_month) LOOP

    IF rec_item.inv_um_scalar = -1 THEN
      -- 単位換算係数エラーの場合

      -- 単位換算係数エラーログを出力
      g_buffer := '【エラー情報】[E0047] 単位変換が定義されていません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;

    END IF;

    -- [受入実績集計] から [実績原価積上情報] を設定
    pr_setup_f204d(rec_item, v_f204d);

    -- [受入実績集計（内訳）] から [実績原価積上情報（内訳）] を設定
    pr_setup_f205d(rec_item, v_f205d);

    -- 2018-01-26 fj)miyagawa add-start v2.0
    -- Process_IDの取得
    select TO_CHAR(LAST_PROCESS_ID.NEXTVAL, 'FM00000000') into g_process_id from dual;

    -- s_mlbomの作成（部品表の多段階展開）
    C_R2B02Q.MAIN(
      P_PROCESS_ID   => g_process_id,
      P_CCN          => rec_item.ccn,
      P_ITEM         => rec_item.item,
      P_REVISION     => rec_item.revision,
      P_BCR_TYPE     => c_bcr_type_cur,
      P_BCR_ALT      => ' ',
      P_ASSEM_QTY    => '1',
      P_INCL_COST    => 'N',
      P_INCL_ALT     => 'Y',
      P_EFFDATE      => v_posting_date,
      P_SUMMARY      => 'N',
      P_SORT         => 'C',
      P_SERIAL_TRACE => 'N',
      P_DMY_PASS     => 'N',
      P_ML           => 'M'
    );
    -- 2018-01-26 fj)miyagawa add-end

    -- [部品表] から下位構成品の [実績原価積上情報], [実績原価積上情報（内訳）] を抽出
    FOR rec_comp IN cu_bom(p_ccn, rec_item.item, rec_item.revision, v_year_month, v_posting_date) LOOP

      -- [実績原価積上情報] を積上げ
      pr_rollup_f204d(rec_item.make, rec_comp, v_f204d);

      -- [実績原価積上情報（内訳）] を積上げ
      pr_rollup_f205d(rec_item.make, rec_comp, v_f205d);

      -- 2014-06-24 fw)ishiguro add-start v1.006
      EXIT WHEN rec_comp.phantom = c_glovia_yes AND rec_comp.sel_dummy_flg = c_glovia_yes;
      -- 2014-06-24 fw)ishiguro add-end

    END LOOP;

    -- [実績原価積上情報] の各種合計値を算出
    pr_sumup_f204d(v_f204d);

    -- [実績原価積上情報] を追加
    pr_add_f204d(v_f204d);

    -- [実績原価積上情報（内訳）] の各種合計値を算出
    pr_sumup_f205d(v_f205d);

    -- [実績原価積上情報（内訳）] を追加
    pr_add_f205d(v_f205d);

    v_add_count := v_add_count + 1;

  END LOOP;

  COMMIT;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[実績原価積上情報] ' || TO_CHAR(v_add_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【追加件数】[実績原価積上情報（内訳）] ' || TO_CHAR(v_add_count) || '件';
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
  機能   : [実績原価積上情報] 削除
  概要   : 処理対象年月の [実績原価積上情報] を削除する。
  名前   : pr_delete_f204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_delete_f204d(
  p_ccn         IN  c_f204d.ccn%TYPE,
  p_year_month  IN  c_f204d.year_month%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f204d';

  -- 処理対象年月の [実績原価積上情報] を削除
  DELETE
    FROM c_f204d c
   WHERE c.ccn        = p_ccn
     AND c.year_month = p_year_month;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報（内訳）] 削除
  概要   : 処理対象年月の [実績原価積上情報（内訳）] を削除する。
  名前   : pr_delete_f205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_delete_f205d(
  p_ccn         IN  c_f205d.ccn%TYPE,
  p_year_month  IN  c_f205d.year_month%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f205d';

  -- 処理対象年月の [実績原価積上情報（内訳）] を削除
  DELETE
    FROM c_f205d c
   WHERE c.ccn        = p_ccn
     AND c.year_month = p_year_month;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報] 設定
  概要   : 品目情報レコードから [実績原価積上情報] を設定する。
  名前   : pr_setup_f204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info : IN  品目情報レコード
    p_f204d     : OUT [実績原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_setup_f204d(
  p_item_info   IN  cu_item_ccn%ROWTYPE,
  p_f204d       OUT c_f204d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f204d';

  p_f204d.ccn        := p_item_info.ccn;
  p_f204d.item       := p_item_info.item;
  p_f204d.revision   := p_item_info.revision;
  p_f204d.mas_loc    := c_mas_loc_all;
  p_f204d.year_month := p_item_info.year_month;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    -- 2014-06-23 fw)ishiguro add-start v1.007
    IF p_item_info.phantom = c_glovia_yes THEN
      -- 品目がダミー品の場合

      p_f204d.self_va_cost1 := 0;
      p_f204d.self_va_cost2 := 0;
      p_f204d.self_va_cost3 := 0;
      p_f204d.self_va_cost4 := 0;
      p_f204d.self_va_cost5 := 0;
      p_f204d.self_va_cost6 := 0;
      p_f204d.self_va_cost7 := 0;
      p_f204d.self_va_cost8 := 0;
      p_f204d.self_va_cost9 := 0;
      p_f204d.self_va_cost10 := 0;
      p_f204d.self_va_cost11 := 0;
      p_f204d.self_va_cost12 := 0;
      p_f204d.self_va_cost13 := 0;
      p_f204d.self_va_cost14 := 0;
      p_f204d.self_va_cost15 := 0;
      p_f204d.self_va_cost16 := 0;
      p_f204d.self_va_cost17 := 0;
      p_f204d.self_va_cost18 := 0;
      p_f204d.self_va_cost19 := 0;

    ELSE
      -- 品目がダミー品でない場合
    -- 2014-06-23 fw)ishiguro add-end

      p_f204d.self_va_cost1 := p_item_info.make_va_cost1;
      p_f204d.self_va_cost2 := p_item_info.make_va_cost2;
      p_f204d.self_va_cost3 := p_item_info.make_va_cost3;
      p_f204d.self_va_cost4 := p_item_info.make_va_cost4;
      p_f204d.self_va_cost5 := p_item_info.make_va_cost5;
      p_f204d.self_va_cost6 := p_item_info.make_va_cost6;
      p_f204d.self_va_cost7 := p_item_info.make_va_cost7;
      p_f204d.self_va_cost8 := p_item_info.make_va_cost8;
      p_f204d.self_va_cost9 := p_item_info.make_va_cost9;
      p_f204d.self_va_cost10 := p_item_info.make_va_cost10;
      p_f204d.self_va_cost11 := p_item_info.make_va_cost11;
      p_f204d.self_va_cost12 := p_item_info.make_va_cost12;
      p_f204d.self_va_cost13 := p_item_info.make_va_cost13;
      p_f204d.self_va_cost14 := p_item_info.make_va_cost14;
      p_f204d.self_va_cost15 := p_item_info.make_va_cost15;
      p_f204d.self_va_cost16 := p_item_info.make_va_cost16;
      p_f204d.self_va_cost17 := p_item_info.make_va_cost17;
      p_f204d.self_va_cost18 := p_item_info.make_va_cost18;
      p_f204d.self_va_cost19 := p_item_info.make_va_cost19;

    -- 2014-06-23 fw)ishiguro add-start v1.007
    END IF;
    -- 2014-06-23 fw)ishiguro add-end

  ELSE
    -- 品目が購入品の場合

    p_f204d.self_va_cost1 := p_item_info.rec_unit_price;
    p_f204d.self_va_cost2 := 0;
    p_f204d.self_va_cost3 := 0;
    p_f204d.self_va_cost4 := 0;
    p_f204d.self_va_cost5 := 0;
    p_f204d.self_va_cost6 := 0;
    p_f204d.self_va_cost7 := 0;
    p_f204d.self_va_cost8 := 0;
    p_f204d.self_va_cost9 := 0;
    p_f204d.self_va_cost10 := 0;
    p_f204d.self_va_cost11 := 0;
    p_f204d.self_va_cost12 := 0;
    p_f204d.self_va_cost13 := 0;
    p_f204d.self_va_cost14 := 0;
    p_f204d.self_va_cost15 := 0;
    p_f204d.self_va_cost16 := 0;
    p_f204d.self_va_cost17 := 0;
    p_f204d.self_va_cost18 := 0;
    p_f204d.self_va_cost19 := 0;

  END IF;

  p_f204d.comp_va_cost1 := 0;
  p_f204d.comp_va_cost2 := 0;
  p_f204d.comp_va_cost3 := 0;
  p_f204d.comp_va_cost4 := 0;
  p_f204d.comp_va_cost5 := 0;
  p_f204d.comp_va_cost6 := 0;
  p_f204d.comp_va_cost7 := 0;
  p_f204d.comp_va_cost8 := 0;
  p_f204d.comp_va_cost9 := 0;
  p_f204d.comp_va_cost10 := 0;
  p_f204d.comp_va_cost11 := 0;
  p_f204d.comp_va_cost12 := 0;
  p_f204d.comp_va_cost13 := 0;
  p_f204d.comp_va_cost14 := 0;
  p_f204d.comp_va_cost15 := 0;
  p_f204d.comp_va_cost16 := 0;
  p_f204d.comp_va_cost17 := 0;
  p_f204d.comp_va_cost18 := 0;
  p_f204d.comp_va_cost19 := 0;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報（内訳）] 設定
  概要   : 品目情報レコードから [実績原価積上情報（内訳）] を設定する。
  名前   : pr_setup_f205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item_info : IN  品目情報レコード
    p_f205d     : OUT [実績原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_setup_f205d(
  p_item_info   IN  cu_item_ccn%ROWTYPE,
  p_f205d       OUT c_f205d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_setup_f205d';

  p_f205d.ccn        := p_item_info.ccn;
  p_f205d.item       := p_item_info.item;
  p_f205d.revision   := p_item_info.revision;
  p_f205d.mas_loc    := c_mas_loc_all;
  p_f205d.year_month := p_item_info.year_month;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    p_f205d.mkt_slf_va_cst_dtl1 := 0;
    p_f205d.mkt_slf_va_cst_dtl2 := 0;
    p_f205d.mkt_slf_va_cst_dtl3 := 0;
    p_f205d.mkt_slf_va_cst_dtl4 := 0;
    p_f205d.mkt_slf_va_cst_dtl5 := 0;
    p_f205d.mkt_slf_va_cst_dtl6 := 0;
    p_f205d.mkt_slf_va_cst_dtl7 := 0;
    p_f205d.mkt_slf_va_cst_dtl8 := 0;
    p_f205d.mkt_slf_va_cst_dtl9 := 0;
    p_f205d.mkt_slf_va_cst_dtl10 := 0;
    p_f205d.mkt_slf_va_cst_dtl11 := 0;
    p_f205d.mkt_slf_va_cst_dtl12 := 0;
    p_f205d.mkt_slf_va_cst_dtl13 := 0;
    p_f205d.mkt_slf_va_cst_dtl14 := 0;
    p_f205d.mkt_slf_va_cst_dtl15 := 0;
    p_f205d.mkt_slf_va_cst_dtl16 := 0;
    p_f205d.mkt_slf_va_cst_dtl17 := 0;
    p_f205d.mkt_slf_va_cst_dtl18 := 0;
    p_f205d.mkt_slf_va_cst_dtl19 := 0;
    p_f205d.mkt_slf_va_cst_dtl20 := 0;
    p_f205d.mkt_slf_va_cst_dtl21 := 0;
    p_f205d.mkt_slf_va_cst_dtl22 := 0;
    p_f205d.mkt_slf_va_cst_dtl23 := 0;
    p_f205d.mkt_slf_va_cst_dtl24 := 0;
    p_f205d.mkt_slf_va_cst_dtl25 := 0;
    p_f205d.mkt_slf_va_cst_dtl26 := 0;
    p_f205d.mkt_slf_va_cst_dtl27 := 0;
    p_f205d.mkt_slf_va_cst_dtl28 := 0;
    p_f205d.mkt_slf_va_cst_dtl29 := 0;

  ELSE
    -- 品目が購入品の場合

    p_f205d.mkt_slf_va_cst_dtl1 := p_item_info.mkt_rec_untprc_dtl1;
    p_f205d.mkt_slf_va_cst_dtl2 := p_item_info.mkt_rec_untprc_dtl2;
    p_f205d.mkt_slf_va_cst_dtl3 := p_item_info.mkt_rec_untprc_dtl3;
    p_f205d.mkt_slf_va_cst_dtl4 := p_item_info.mkt_rec_untprc_dtl4;
    p_f205d.mkt_slf_va_cst_dtl5 := p_item_info.mkt_rec_untprc_dtl5;
    p_f205d.mkt_slf_va_cst_dtl6 := p_item_info.mkt_rec_untprc_dtl6;
    p_f205d.mkt_slf_va_cst_dtl7 := p_item_info.mkt_rec_untprc_dtl7;
    p_f205d.mkt_slf_va_cst_dtl8 := p_item_info.mkt_rec_untprc_dtl8;
    p_f205d.mkt_slf_va_cst_dtl9 := p_item_info.mkt_rec_untprc_dtl9;
    p_f205d.mkt_slf_va_cst_dtl10 := p_item_info.mkt_rec_untprc_dtl10;
    p_f205d.mkt_slf_va_cst_dtl11 := p_item_info.mkt_rec_untprc_dtl11;
    p_f205d.mkt_slf_va_cst_dtl12 := p_item_info.mkt_rec_untprc_dtl12;
    p_f205d.mkt_slf_va_cst_dtl13 := p_item_info.mkt_rec_untprc_dtl13;
    p_f205d.mkt_slf_va_cst_dtl14 := p_item_info.mkt_rec_untprc_dtl14;
    p_f205d.mkt_slf_va_cst_dtl15 := p_item_info.mkt_rec_untprc_dtl15;
    p_f205d.mkt_slf_va_cst_dtl16 := p_item_info.mkt_rec_untprc_dtl16;
    p_f205d.mkt_slf_va_cst_dtl17 := p_item_info.mkt_rec_untprc_dtl17;
    p_f205d.mkt_slf_va_cst_dtl18 := p_item_info.mkt_rec_untprc_dtl18;
    p_f205d.mkt_slf_va_cst_dtl19 := p_item_info.mkt_rec_untprc_dtl19;
    p_f205d.mkt_slf_va_cst_dtl20 := p_item_info.mkt_rec_untprc_dtl20;
    p_f205d.mkt_slf_va_cst_dtl21 := p_item_info.mkt_rec_untprc_dtl21;
    p_f205d.mkt_slf_va_cst_dtl22 := p_item_info.mkt_rec_untprc_dtl22;
    p_f205d.mkt_slf_va_cst_dtl23 := p_item_info.mkt_rec_untprc_dtl23;
    p_f205d.mkt_slf_va_cst_dtl24 := p_item_info.mkt_rec_untprc_dtl24;
    p_f205d.mkt_slf_va_cst_dtl25 := p_item_info.mkt_rec_untprc_dtl25;
    p_f205d.mkt_slf_va_cst_dtl26 := p_item_info.mkt_rec_untprc_dtl26;
    p_f205d.mkt_slf_va_cst_dtl27 := p_item_info.mkt_rec_untprc_dtl27;
    p_f205d.mkt_slf_va_cst_dtl28 := p_item_info.mkt_rec_untprc_dtl28;
    p_f205d.mkt_slf_va_cst_dtl29 := p_item_info.mkt_rec_untprc_dtl29;

  END IF;

  p_f205d.mkt_cmp_va_cst_dtl1 := 0;
  p_f205d.mkt_cmp_va_cst_dtl2 := 0;
  p_f205d.mkt_cmp_va_cst_dtl3 := 0;
  p_f205d.mkt_cmp_va_cst_dtl4 := 0;
  p_f205d.mkt_cmp_va_cst_dtl5 := 0;
  p_f205d.mkt_cmp_va_cst_dtl6 := 0;
  p_f205d.mkt_cmp_va_cst_dtl7 := 0;
  p_f205d.mkt_cmp_va_cst_dtl8 := 0;
  p_f205d.mkt_cmp_va_cst_dtl9 := 0;
  p_f205d.mkt_cmp_va_cst_dtl10 := 0;
  p_f205d.mkt_cmp_va_cst_dtl11 := 0;
  p_f205d.mkt_cmp_va_cst_dtl12 := 0;
  p_f205d.mkt_cmp_va_cst_dtl13 := 0;
  p_f205d.mkt_cmp_va_cst_dtl14 := 0;
  p_f205d.mkt_cmp_va_cst_dtl15 := 0;
  p_f205d.mkt_cmp_va_cst_dtl16 := 0;
  p_f205d.mkt_cmp_va_cst_dtl17 := 0;
  p_f205d.mkt_cmp_va_cst_dtl18 := 0;
  p_f205d.mkt_cmp_va_cst_dtl19 := 0;
  p_f205d.mkt_cmp_va_cst_dtl20 := 0;
  p_f205d.mkt_cmp_va_cst_dtl21 := 0;
  p_f205d.mkt_cmp_va_cst_dtl22 := 0;
  p_f205d.mkt_cmp_va_cst_dtl23 := 0;
  p_f205d.mkt_cmp_va_cst_dtl24 := 0;
  p_f205d.mkt_cmp_va_cst_dtl25 := 0;
  p_f205d.mkt_cmp_va_cst_dtl26 := 0;
  p_f205d.mkt_cmp_va_cst_dtl27 := 0;
  p_f205d.mkt_cmp_va_cst_dtl28 := 0;
  p_f205d.mkt_cmp_va_cst_dtl29 := 0;

  IF p_item_info.make = c_glovia_yes THEN
    -- 品目が製造品の場合

    p_f205d.dsc_slf_va_cst_dtl1 := 0;
    p_f205d.dsc_slf_va_cst_dtl2 := 0;
    p_f205d.dsc_slf_va_cst_dtl3 := 0;
    p_f205d.dsc_slf_va_cst_dtl4 := 0;
    p_f205d.dsc_slf_va_cst_dtl5 := 0;
    p_f205d.dsc_slf_va_cst_dtl6 := 0;
    p_f205d.dsc_slf_va_cst_dtl7 := 0;
    p_f205d.dsc_slf_va_cst_dtl8 := 0;
    p_f205d.dsc_slf_va_cst_dtl9 := 0;
    p_f205d.dsc_slf_va_cst_dtl10 := 0;
    p_f205d.dsc_slf_va_cst_dtl11 := 0;
    p_f205d.dsc_slf_va_cst_dtl12 := 0;
    p_f205d.dsc_slf_va_cst_dtl13 := 0;
    p_f205d.dsc_slf_va_cst_dtl14 := 0;
    p_f205d.dsc_slf_va_cst_dtl15 := 0;
    p_f205d.dsc_slf_va_cst_dtl16 := 0;
    p_f205d.dsc_slf_va_cst_dtl17 := 0;
    p_f205d.dsc_slf_va_cst_dtl18 := 0;
    p_f205d.dsc_slf_va_cst_dtl19 := 0;
    p_f205d.dsc_slf_va_cst_dtl20 := 0;
    p_f205d.dsc_slf_va_cst_dtl21 := 0;
    p_f205d.dsc_slf_va_cst_dtl22 := 0;
    p_f205d.dsc_slf_va_cst_dtl23 := 0;
    p_f205d.dsc_slf_va_cst_dtl24 := 0;
    p_f205d.dsc_slf_va_cst_dtl25 := 0;
    p_f205d.dsc_slf_va_cst_dtl26 := 0;
    p_f205d.dsc_slf_va_cst_dtl27 := 0;
    p_f205d.dsc_slf_va_cst_dtl28 := 0;
    p_f205d.dsc_slf_va_cst_dtl29 := 0;

  ELSE
    -- 品目が購入品の場合

    p_f205d.dsc_slf_va_cst_dtl1 := p_item_info.dsc_rec_untprc_dtl1;
    p_f205d.dsc_slf_va_cst_dtl2 := p_item_info.dsc_rec_untprc_dtl2;
    p_f205d.dsc_slf_va_cst_dtl3 := p_item_info.dsc_rec_untprc_dtl3;
    p_f205d.dsc_slf_va_cst_dtl4 := p_item_info.dsc_rec_untprc_dtl4;
    p_f205d.dsc_slf_va_cst_dtl5 := p_item_info.dsc_rec_untprc_dtl5;
    p_f205d.dsc_slf_va_cst_dtl6 := p_item_info.dsc_rec_untprc_dtl6;
    p_f205d.dsc_slf_va_cst_dtl7 := p_item_info.dsc_rec_untprc_dtl7;
    p_f205d.dsc_slf_va_cst_dtl8 := p_item_info.dsc_rec_untprc_dtl8;
    p_f205d.dsc_slf_va_cst_dtl9 := p_item_info.dsc_rec_untprc_dtl9;
    p_f205d.dsc_slf_va_cst_dtl10 := p_item_info.dsc_rec_untprc_dtl10;
    p_f205d.dsc_slf_va_cst_dtl11 := p_item_info.dsc_rec_untprc_dtl11;
    p_f205d.dsc_slf_va_cst_dtl12 := p_item_info.dsc_rec_untprc_dtl12;
    p_f205d.dsc_slf_va_cst_dtl13 := p_item_info.dsc_rec_untprc_dtl13;
    p_f205d.dsc_slf_va_cst_dtl14 := p_item_info.dsc_rec_untprc_dtl14;
    p_f205d.dsc_slf_va_cst_dtl15 := p_item_info.dsc_rec_untprc_dtl15;
    p_f205d.dsc_slf_va_cst_dtl16 := p_item_info.dsc_rec_untprc_dtl16;
    p_f205d.dsc_slf_va_cst_dtl17 := p_item_info.dsc_rec_untprc_dtl17;
    p_f205d.dsc_slf_va_cst_dtl18 := p_item_info.dsc_rec_untprc_dtl18;
    p_f205d.dsc_slf_va_cst_dtl19 := p_item_info.dsc_rec_untprc_dtl19;
    p_f205d.dsc_slf_va_cst_dtl20 := p_item_info.dsc_rec_untprc_dtl20;
    p_f205d.dsc_slf_va_cst_dtl21 := p_item_info.dsc_rec_untprc_dtl21;
    p_f205d.dsc_slf_va_cst_dtl22 := p_item_info.dsc_rec_untprc_dtl22;
    p_f205d.dsc_slf_va_cst_dtl23 := p_item_info.dsc_rec_untprc_dtl23;
    p_f205d.dsc_slf_va_cst_dtl24 := p_item_info.dsc_rec_untprc_dtl24;
    p_f205d.dsc_slf_va_cst_dtl25 := p_item_info.dsc_rec_untprc_dtl25;
    p_f205d.dsc_slf_va_cst_dtl26 := p_item_info.dsc_rec_untprc_dtl26;
    p_f205d.dsc_slf_va_cst_dtl27 := p_item_info.dsc_rec_untprc_dtl27;
    p_f205d.dsc_slf_va_cst_dtl28 := p_item_info.dsc_rec_untprc_dtl28;
    p_f205d.dsc_slf_va_cst_dtl29 := p_item_info.dsc_rec_untprc_dtl29;

  END IF;

  p_f205d.dsc_cmp_va_cst_dtl1 := 0;
  p_f205d.dsc_cmp_va_cst_dtl2 := 0;
  p_f205d.dsc_cmp_va_cst_dtl3 := 0;
  p_f205d.dsc_cmp_va_cst_dtl4 := 0;
  p_f205d.dsc_cmp_va_cst_dtl5 := 0;
  p_f205d.dsc_cmp_va_cst_dtl6 := 0;
  p_f205d.dsc_cmp_va_cst_dtl7 := 0;
  p_f205d.dsc_cmp_va_cst_dtl8 := 0;
  p_f205d.dsc_cmp_va_cst_dtl9 := 0;
  p_f205d.dsc_cmp_va_cst_dtl10 := 0;
  p_f205d.dsc_cmp_va_cst_dtl11 := 0;
  p_f205d.dsc_cmp_va_cst_dtl12 := 0;
  p_f205d.dsc_cmp_va_cst_dtl13 := 0;
  p_f205d.dsc_cmp_va_cst_dtl14 := 0;
  p_f205d.dsc_cmp_va_cst_dtl15 := 0;
  p_f205d.dsc_cmp_va_cst_dtl16 := 0;
  p_f205d.dsc_cmp_va_cst_dtl17 := 0;
  p_f205d.dsc_cmp_va_cst_dtl18 := 0;
  p_f205d.dsc_cmp_va_cst_dtl19 := 0;
  p_f205d.dsc_cmp_va_cst_dtl20 := 0;
  p_f205d.dsc_cmp_va_cst_dtl21 := 0;
  p_f205d.dsc_cmp_va_cst_dtl22 := 0;
  p_f205d.dsc_cmp_va_cst_dtl23 := 0;
  p_f205d.dsc_cmp_va_cst_dtl24 := 0;
  p_f205d.dsc_cmp_va_cst_dtl25 := 0;
  p_f205d.dsc_cmp_va_cst_dtl26 := 0;
  p_f205d.dsc_cmp_va_cst_dtl27 := 0;
  p_f205d.dsc_cmp_va_cst_dtl28 := 0;
  p_f205d.dsc_cmp_va_cst_dtl29 := 0;

  IF p_item_info.make = c_glovia_null_string
      AND p_item_info.f203d_exist != c_glovia_yes AND p_item_info.f104d_exist != c_glovia_yes
  THEN
    -- 品目が購入品で[受入実績集計]も[標準原価積上情報]もない場合

    -- 受入単価（実績原価）を調達努力可能分のその他に設定
    p_f205d.dsc_slf_va_cst_dtl24 := p_item_info.rec_unit_price;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_setup_f205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報] 積上げ
  概要   : 下位構成品情報レコードから [実績原価積上情報] を積み上げる。
  名前   : pr_rollup_f204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_make      : IN  親品目製造品フラグ
    p_comp_info : IN  下位構成品情報レコード
    p_f204d     : I/O [実績原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f204d(
  p_make        IN     item_ccn.make%TYPE,
  p_comp_info   IN     cu_bom%ROWTYPE,
  p_f204d       IN OUT c_f204d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- 2014-07-07 fw)ishiguro add-start v1.009
  -- 下位構成品付加価値原価に下位構成品の合計付加価値原価を加算
  PROCEDURE pr_add_sum_va_cost IS

  BEGIN

    -- 下位構成品付加価値原価
    p_f204d.comp_va_cost1 := p_f204d.comp_va_cost1 + p_comp_info.sum_va_cost1;
    p_f204d.comp_va_cost2 := p_f204d.comp_va_cost2 + p_comp_info.sum_va_cost2;
    p_f204d.comp_va_cost3 := p_f204d.comp_va_cost3 + p_comp_info.sum_va_cost3;
    p_f204d.comp_va_cost4 := p_f204d.comp_va_cost4 + p_comp_info.sum_va_cost4;
    p_f204d.comp_va_cost5 := p_f204d.comp_va_cost5 + p_comp_info.sum_va_cost5;
    p_f204d.comp_va_cost6 := p_f204d.comp_va_cost6 + p_comp_info.sum_va_cost6;
    p_f204d.comp_va_cost7 := p_f204d.comp_va_cost7 + p_comp_info.sum_va_cost7;
    p_f204d.comp_va_cost8 := p_f204d.comp_va_cost8 + p_comp_info.sum_va_cost8;
    p_f204d.comp_va_cost9 := p_f204d.comp_va_cost9 + p_comp_info.sum_va_cost9;
    p_f204d.comp_va_cost10 := p_f204d.comp_va_cost10 + p_comp_info.sum_va_cost10;
    p_f204d.comp_va_cost11 := p_f204d.comp_va_cost11 + p_comp_info.sum_va_cost11;
    p_f204d.comp_va_cost12 := p_f204d.comp_va_cost12 + p_comp_info.sum_va_cost12;
    p_f204d.comp_va_cost13 := p_f204d.comp_va_cost13 + p_comp_info.sum_va_cost13;
    p_f204d.comp_va_cost14 := p_f204d.comp_va_cost14 + p_comp_info.sum_va_cost14;
    p_f204d.comp_va_cost15 := p_f204d.comp_va_cost15 + p_comp_info.sum_va_cost15;
    p_f204d.comp_va_cost16 := p_f204d.comp_va_cost16 + p_comp_info.sum_va_cost16;
    p_f204d.comp_va_cost17 := p_f204d.comp_va_cost17 + p_comp_info.sum_va_cost17;
    p_f204d.comp_va_cost18 := p_f204d.comp_va_cost18 + p_comp_info.sum_va_cost18;
    p_f204d.comp_va_cost19 := p_f204d.comp_va_cost19 + p_comp_info.sum_va_cost19;

  END pr_add_sum_va_cost;

  -- 自品番付加価値原価、下位構成品付加価値原価に下位構成品の
  -- 自品番付加価値原価、下位構成品付加価値原価を、それぞれ加算
  PROCEDURE pr_add_self_and_comp_va_cost IS

  BEGIN

    -- 自品番付加価値原価
    p_f204d.self_va_cost1 := p_f204d.self_va_cost1 + p_comp_info.self_va_cost1;
    p_f204d.self_va_cost2 := p_f204d.self_va_cost2 + p_comp_info.self_va_cost2;
    p_f204d.self_va_cost3 := p_f204d.self_va_cost3 + p_comp_info.self_va_cost3;
    p_f204d.self_va_cost4 := p_f204d.self_va_cost4 + p_comp_info.self_va_cost4;
    p_f204d.self_va_cost5 := p_f204d.self_va_cost5 + p_comp_info.self_va_cost5;
    p_f204d.self_va_cost6 := p_f204d.self_va_cost6 + p_comp_info.self_va_cost6;
    p_f204d.self_va_cost7 := p_f204d.self_va_cost7 + p_comp_info.self_va_cost7;
    p_f204d.self_va_cost8 := p_f204d.self_va_cost8 + p_comp_info.self_va_cost8;
    p_f204d.self_va_cost9 := p_f204d.self_va_cost9 + p_comp_info.self_va_cost9;
    p_f204d.self_va_cost10 := p_f204d.self_va_cost10 + p_comp_info.self_va_cost10;
    p_f204d.self_va_cost11 := p_f204d.self_va_cost11 + p_comp_info.self_va_cost11;
    p_f204d.self_va_cost12 := p_f204d.self_va_cost12 + p_comp_info.self_va_cost12;
    p_f204d.self_va_cost13 := p_f204d.self_va_cost13 + p_comp_info.self_va_cost13;
    p_f204d.self_va_cost14 := p_f204d.self_va_cost14 + p_comp_info.self_va_cost14;
    p_f204d.self_va_cost15 := p_f204d.self_va_cost15 + p_comp_info.self_va_cost15;
    p_f204d.self_va_cost16 := p_f204d.self_va_cost16 + p_comp_info.self_va_cost16;
    p_f204d.self_va_cost17 := p_f204d.self_va_cost17 + p_comp_info.self_va_cost17;
    p_f204d.self_va_cost18 := p_f204d.self_va_cost18 + p_comp_info.self_va_cost18;
    p_f204d.self_va_cost19 := p_f204d.self_va_cost19 + p_comp_info.self_va_cost19;
    -- 下位構成品付加価値原価
    p_f204d.comp_va_cost1 := p_f204d.comp_va_cost1 + p_comp_info.comp_va_cost1;
    p_f204d.comp_va_cost2 := p_f204d.comp_va_cost2 + p_comp_info.comp_va_cost2;
    p_f204d.comp_va_cost3 := p_f204d.comp_va_cost3 + p_comp_info.comp_va_cost3;
    p_f204d.comp_va_cost4 := p_f204d.comp_va_cost4 + p_comp_info.comp_va_cost4;
    p_f204d.comp_va_cost5 := p_f204d.comp_va_cost5 + p_comp_info.comp_va_cost5;
    p_f204d.comp_va_cost6 := p_f204d.comp_va_cost6 + p_comp_info.comp_va_cost6;
    p_f204d.comp_va_cost7 := p_f204d.comp_va_cost7 + p_comp_info.comp_va_cost7;
    p_f204d.comp_va_cost8 := p_f204d.comp_va_cost8 + p_comp_info.comp_va_cost8;
    p_f204d.comp_va_cost9 := p_f204d.comp_va_cost9 + p_comp_info.comp_va_cost9;
    p_f204d.comp_va_cost10 := p_f204d.comp_va_cost10 + p_comp_info.comp_va_cost10;
    p_f204d.comp_va_cost11 := p_f204d.comp_va_cost11 + p_comp_info.comp_va_cost11;
    p_f204d.comp_va_cost12 := p_f204d.comp_va_cost12 + p_comp_info.comp_va_cost12;
    p_f204d.comp_va_cost13 := p_f204d.comp_va_cost13 + p_comp_info.comp_va_cost13;
    p_f204d.comp_va_cost14 := p_f204d.comp_va_cost14 + p_comp_info.comp_va_cost14;
    p_f204d.comp_va_cost15 := p_f204d.comp_va_cost15 + p_comp_info.comp_va_cost15;
    p_f204d.comp_va_cost16 := p_f204d.comp_va_cost16 + p_comp_info.comp_va_cost16;
    p_f204d.comp_va_cost17 := p_f204d.comp_va_cost17 + p_comp_info.comp_va_cost17;
    p_f204d.comp_va_cost18 := p_f204d.comp_va_cost18 + p_comp_info.comp_va_cost18;
    p_f204d.comp_va_cost19 := p_f204d.comp_va_cost19 + p_comp_info.comp_va_cost19;

  END pr_add_self_and_comp_va_cost;
  -- 2014-07-07 fw)ishiguro add-end

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_rollup_f204d';

  IF p_make = c_glovia_yes THEN
    -- 親品目が製造品の場合

    -- 2014-06-27 fw)ishiguro add-start v1.008
    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合
    -- 2014-06-27 fw)ishiguro add-end

      IF p_comp_info.comp_make = c_glovia_yes THEN
        -- 構成品が製造品の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 下位構成品付加価値原価に下位構成品の合計付加価値原価を加算
        pr_add_sum_va_cost;
        -- 2014-07-07 fw)ishiguro mod-end

      ELSE
        -- 構成品が購入品の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 自品番付加価値原価、下位構成品付加価値原価に下位構成品の
        -- 自品番付加価値原価、下位構成品付加価値原価を、それぞれ加算
        pr_add_self_and_comp_va_cost;
        -- 2014-07-07 fw)ishiguro mod-end

      END IF;

    -- 2014-06-27 fw)ishiguro add-start v1.008
    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価、下位構成品付加価値原価に下位構成品の
      -- 自品番付加価値原価、下位構成品付加価値原価を、それぞれ加算
      pr_add_self_and_comp_va_cost;

    END IF;
    -- 2014-06-27 fw)ishiguro add-end

  ELSE
    -- 親品目が購入品の場合

    -- 2014-07-07 fw)ishiguro add-start v1.009
    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合
    -- 2014-07-07 fw)ishiguro add-end

      IF p_comp_info.comp_mat_supply = c_glovia_yes
          AND p_comp_info.comp_ven_payment = c_glovia_null_string
      THEN
        -- 構成品が仕入先無償支給の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 下位構成品付加価値原価に下位構成品の合計付加価値原価を加算
        pr_add_sum_va_cost;
        -- 2014-07-07 fw)ishiguro mod-end

      END IF;

    -- 2014-07-07 fw)ishiguro add-start v1.009
    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価、下位構成品付加価値原価に下位構成品の
      -- 自品番付加価値原価、下位構成品付加価値原価を、それぞれ加算
      pr_add_self_and_comp_va_cost;

    END IF;
    -- 2014-07-07 fw)ishiguro add-end

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_rollup_f204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報（内訳）] 積上げ
  概要   : 下位構成品情報レコードから [実績原価積上情報（内訳）] を積み上げる。
  名前   : pr_rollup_f205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_make      : IN  親品目製造品フラグ
    p_comp_info : IN  下位構成品情報レコード
    p_f205d     : I/O [実績原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_rollup_f205d(
  p_make        IN     item_ccn.make%TYPE,
  p_comp_info   IN     cu_bom%ROWTYPE,
  p_f205d       IN OUT c_f205d%ROWTYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- 2014-07-07 fw)ishiguro add-start v1.009
  -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
  PROCEDURE pr_add_sum_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f205d.mkt_cmp_va_cst_dtl1 := p_f205d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_sum_va_cst_dtl1;
    p_f205d.mkt_cmp_va_cst_dtl2 := p_f205d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_sum_va_cst_dtl2;
    p_f205d.mkt_cmp_va_cst_dtl3 := p_f205d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_sum_va_cst_dtl3;
    p_f205d.mkt_cmp_va_cst_dtl4 := p_f205d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_sum_va_cst_dtl4;
    p_f205d.mkt_cmp_va_cst_dtl5 := p_f205d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_sum_va_cst_dtl5;
    p_f205d.mkt_cmp_va_cst_dtl6 := p_f205d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_sum_va_cst_dtl6;
    p_f205d.mkt_cmp_va_cst_dtl7 := p_f205d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_sum_va_cst_dtl7;
    p_f205d.mkt_cmp_va_cst_dtl8 := p_f205d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_sum_va_cst_dtl8;
    p_f205d.mkt_cmp_va_cst_dtl9 := p_f205d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_sum_va_cst_dtl9;
    p_f205d.mkt_cmp_va_cst_dtl10 := p_f205d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_sum_va_cst_dtl10;
    p_f205d.mkt_cmp_va_cst_dtl11 := p_f205d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_sum_va_cst_dtl11;
    p_f205d.mkt_cmp_va_cst_dtl12 := p_f205d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_sum_va_cst_dtl12;
    p_f205d.mkt_cmp_va_cst_dtl13 := p_f205d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_sum_va_cst_dtl13;
    p_f205d.mkt_cmp_va_cst_dtl14 := p_f205d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_sum_va_cst_dtl14;
    p_f205d.mkt_cmp_va_cst_dtl15 := p_f205d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_sum_va_cst_dtl15;
    p_f205d.mkt_cmp_va_cst_dtl16 := p_f205d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_sum_va_cst_dtl16;
    p_f205d.mkt_cmp_va_cst_dtl17 := p_f205d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_sum_va_cst_dtl17;
    p_f205d.mkt_cmp_va_cst_dtl18 := p_f205d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_sum_va_cst_dtl18;
    p_f205d.mkt_cmp_va_cst_dtl19 := p_f205d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_sum_va_cst_dtl19;
    p_f205d.mkt_cmp_va_cst_dtl20 := p_f205d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_sum_va_cst_dtl20;
    p_f205d.mkt_cmp_va_cst_dtl21 := p_f205d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_sum_va_cst_dtl21;
    p_f205d.mkt_cmp_va_cst_dtl22 := p_f205d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_sum_va_cst_dtl22;
    p_f205d.mkt_cmp_va_cst_dtl23 := p_f205d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_sum_va_cst_dtl23;
    p_f205d.mkt_cmp_va_cst_dtl24 := p_f205d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_sum_va_cst_dtl24;
    p_f205d.mkt_cmp_va_cst_dtl25 := p_f205d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_sum_va_cst_dtl25;
    p_f205d.mkt_cmp_va_cst_dtl26 := p_f205d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_sum_va_cst_dtl26;
    p_f205d.mkt_cmp_va_cst_dtl27 := p_f205d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_sum_va_cst_dtl27;
    p_f205d.mkt_cmp_va_cst_dtl28 := p_f205d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_sum_va_cst_dtl28;
    p_f205d.mkt_cmp_va_cst_dtl29 := p_f205d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_sum_va_cst_dtl29;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f205d.dsc_cmp_va_cst_dtl1 := p_f205d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_sum_va_cst_dtl1;
    p_f205d.dsc_cmp_va_cst_dtl2 := p_f205d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_sum_va_cst_dtl2;
    p_f205d.dsc_cmp_va_cst_dtl3 := p_f205d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_sum_va_cst_dtl3;
    p_f205d.dsc_cmp_va_cst_dtl4 := p_f205d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_sum_va_cst_dtl4;
    p_f205d.dsc_cmp_va_cst_dtl5 := p_f205d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_sum_va_cst_dtl5;
    p_f205d.dsc_cmp_va_cst_dtl6 := p_f205d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_sum_va_cst_dtl6;
    p_f205d.dsc_cmp_va_cst_dtl7 := p_f205d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_sum_va_cst_dtl7;
    p_f205d.dsc_cmp_va_cst_dtl8 := p_f205d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_sum_va_cst_dtl8;
    p_f205d.dsc_cmp_va_cst_dtl9 := p_f205d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_sum_va_cst_dtl9;
    p_f205d.dsc_cmp_va_cst_dtl10 := p_f205d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_sum_va_cst_dtl10;
    p_f205d.dsc_cmp_va_cst_dtl11 := p_f205d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_sum_va_cst_dtl11;
    p_f205d.dsc_cmp_va_cst_dtl12 := p_f205d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_sum_va_cst_dtl12;
    p_f205d.dsc_cmp_va_cst_dtl13 := p_f205d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_sum_va_cst_dtl13;
    p_f205d.dsc_cmp_va_cst_dtl14 := p_f205d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_sum_va_cst_dtl14;
    p_f205d.dsc_cmp_va_cst_dtl15 := p_f205d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_sum_va_cst_dtl15;
    p_f205d.dsc_cmp_va_cst_dtl16 := p_f205d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_sum_va_cst_dtl16;
    p_f205d.dsc_cmp_va_cst_dtl17 := p_f205d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_sum_va_cst_dtl17;
    p_f205d.dsc_cmp_va_cst_dtl18 := p_f205d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_sum_va_cst_dtl18;
    p_f205d.dsc_cmp_va_cst_dtl19 := p_f205d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_sum_va_cst_dtl19;
    p_f205d.dsc_cmp_va_cst_dtl20 := p_f205d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_sum_va_cst_dtl20;
    p_f205d.dsc_cmp_va_cst_dtl21 := p_f205d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_sum_va_cst_dtl21;
    p_f205d.dsc_cmp_va_cst_dtl22 := p_f205d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_sum_va_cst_dtl22;
    p_f205d.dsc_cmp_va_cst_dtl23 := p_f205d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_sum_va_cst_dtl23;
    p_f205d.dsc_cmp_va_cst_dtl24 := p_f205d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_sum_va_cst_dtl24;
    p_f205d.dsc_cmp_va_cst_dtl25 := p_f205d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_sum_va_cst_dtl25;
    p_f205d.dsc_cmp_va_cst_dtl26 := p_f205d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_sum_va_cst_dtl26;
    p_f205d.dsc_cmp_va_cst_dtl27 := p_f205d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_sum_va_cst_dtl27;
    p_f205d.dsc_cmp_va_cst_dtl28 := p_f205d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_sum_va_cst_dtl28;
    p_f205d.dsc_cmp_va_cst_dtl29 := p_f205d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_sum_va_cst_dtl29;

  END pr_add_sum_va_cst_dtl;

  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
  -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
  PROCEDURE pr_add_slf_and_cmp_va_cst_dtl IS

  BEGIN

    -- 変動相場見合分自品番付加価値原価内訳(1-29)
    p_f205d.mkt_slf_va_cst_dtl1 := p_f205d.mkt_slf_va_cst_dtl1 + p_comp_info.mkt_slf_va_cst_dtl1;
    p_f205d.mkt_slf_va_cst_dtl2 := p_f205d.mkt_slf_va_cst_dtl2 + p_comp_info.mkt_slf_va_cst_dtl2;
    p_f205d.mkt_slf_va_cst_dtl3 := p_f205d.mkt_slf_va_cst_dtl3 + p_comp_info.mkt_slf_va_cst_dtl3;
    p_f205d.mkt_slf_va_cst_dtl4 := p_f205d.mkt_slf_va_cst_dtl4 + p_comp_info.mkt_slf_va_cst_dtl4;
    p_f205d.mkt_slf_va_cst_dtl5 := p_f205d.mkt_slf_va_cst_dtl5 + p_comp_info.mkt_slf_va_cst_dtl5;
    p_f205d.mkt_slf_va_cst_dtl6 := p_f205d.mkt_slf_va_cst_dtl6 + p_comp_info.mkt_slf_va_cst_dtl6;
    p_f205d.mkt_slf_va_cst_dtl7 := p_f205d.mkt_slf_va_cst_dtl7 + p_comp_info.mkt_slf_va_cst_dtl7;
    p_f205d.mkt_slf_va_cst_dtl8 := p_f205d.mkt_slf_va_cst_dtl8 + p_comp_info.mkt_slf_va_cst_dtl8;
    p_f205d.mkt_slf_va_cst_dtl9 := p_f205d.mkt_slf_va_cst_dtl9 + p_comp_info.mkt_slf_va_cst_dtl9;
    p_f205d.mkt_slf_va_cst_dtl10 := p_f205d.mkt_slf_va_cst_dtl10 + p_comp_info.mkt_slf_va_cst_dtl10;
    p_f205d.mkt_slf_va_cst_dtl11 := p_f205d.mkt_slf_va_cst_dtl11 + p_comp_info.mkt_slf_va_cst_dtl11;
    p_f205d.mkt_slf_va_cst_dtl12 := p_f205d.mkt_slf_va_cst_dtl12 + p_comp_info.mkt_slf_va_cst_dtl12;
    p_f205d.mkt_slf_va_cst_dtl13 := p_f205d.mkt_slf_va_cst_dtl13 + p_comp_info.mkt_slf_va_cst_dtl13;
    p_f205d.mkt_slf_va_cst_dtl14 := p_f205d.mkt_slf_va_cst_dtl14 + p_comp_info.mkt_slf_va_cst_dtl14;
    p_f205d.mkt_slf_va_cst_dtl15 := p_f205d.mkt_slf_va_cst_dtl15 + p_comp_info.mkt_slf_va_cst_dtl15;
    p_f205d.mkt_slf_va_cst_dtl16 := p_f205d.mkt_slf_va_cst_dtl16 + p_comp_info.mkt_slf_va_cst_dtl16;
    p_f205d.mkt_slf_va_cst_dtl17 := p_f205d.mkt_slf_va_cst_dtl17 + p_comp_info.mkt_slf_va_cst_dtl17;
    p_f205d.mkt_slf_va_cst_dtl18 := p_f205d.mkt_slf_va_cst_dtl18 + p_comp_info.mkt_slf_va_cst_dtl18;
    p_f205d.mkt_slf_va_cst_dtl19 := p_f205d.mkt_slf_va_cst_dtl19 + p_comp_info.mkt_slf_va_cst_dtl19;
    p_f205d.mkt_slf_va_cst_dtl20 := p_f205d.mkt_slf_va_cst_dtl20 + p_comp_info.mkt_slf_va_cst_dtl20;
    p_f205d.mkt_slf_va_cst_dtl21 := p_f205d.mkt_slf_va_cst_dtl21 + p_comp_info.mkt_slf_va_cst_dtl21;
    p_f205d.mkt_slf_va_cst_dtl22 := p_f205d.mkt_slf_va_cst_dtl22 + p_comp_info.mkt_slf_va_cst_dtl22;
    p_f205d.mkt_slf_va_cst_dtl23 := p_f205d.mkt_slf_va_cst_dtl23 + p_comp_info.mkt_slf_va_cst_dtl23;
    p_f205d.mkt_slf_va_cst_dtl24 := p_f205d.mkt_slf_va_cst_dtl24 + p_comp_info.mkt_slf_va_cst_dtl24;
    p_f205d.mkt_slf_va_cst_dtl25 := p_f205d.mkt_slf_va_cst_dtl25 + p_comp_info.mkt_slf_va_cst_dtl25;
    p_f205d.mkt_slf_va_cst_dtl26 := p_f205d.mkt_slf_va_cst_dtl26 + p_comp_info.mkt_slf_va_cst_dtl26;
    p_f205d.mkt_slf_va_cst_dtl27 := p_f205d.mkt_slf_va_cst_dtl27 + p_comp_info.mkt_slf_va_cst_dtl27;
    p_f205d.mkt_slf_va_cst_dtl28 := p_f205d.mkt_slf_va_cst_dtl28 + p_comp_info.mkt_slf_va_cst_dtl28;
    p_f205d.mkt_slf_va_cst_dtl29 := p_f205d.mkt_slf_va_cst_dtl29 + p_comp_info.mkt_slf_va_cst_dtl29;
    -- 変動相場見合分下位構成品付加価値原価内訳(1-29)
    p_f205d.mkt_cmp_va_cst_dtl1 := p_f205d.mkt_cmp_va_cst_dtl1 + p_comp_info.mkt_cmp_va_cst_dtl1;
    p_f205d.mkt_cmp_va_cst_dtl2 := p_f205d.mkt_cmp_va_cst_dtl2 + p_comp_info.mkt_cmp_va_cst_dtl2;
    p_f205d.mkt_cmp_va_cst_dtl3 := p_f205d.mkt_cmp_va_cst_dtl3 + p_comp_info.mkt_cmp_va_cst_dtl3;
    p_f205d.mkt_cmp_va_cst_dtl4 := p_f205d.mkt_cmp_va_cst_dtl4 + p_comp_info.mkt_cmp_va_cst_dtl4;
    p_f205d.mkt_cmp_va_cst_dtl5 := p_f205d.mkt_cmp_va_cst_dtl5 + p_comp_info.mkt_cmp_va_cst_dtl5;
    p_f205d.mkt_cmp_va_cst_dtl6 := p_f205d.mkt_cmp_va_cst_dtl6 + p_comp_info.mkt_cmp_va_cst_dtl6;
    p_f205d.mkt_cmp_va_cst_dtl7 := p_f205d.mkt_cmp_va_cst_dtl7 + p_comp_info.mkt_cmp_va_cst_dtl7;
    p_f205d.mkt_cmp_va_cst_dtl8 := p_f205d.mkt_cmp_va_cst_dtl8 + p_comp_info.mkt_cmp_va_cst_dtl8;
    p_f205d.mkt_cmp_va_cst_dtl9 := p_f205d.mkt_cmp_va_cst_dtl9 + p_comp_info.mkt_cmp_va_cst_dtl9;
    p_f205d.mkt_cmp_va_cst_dtl10 := p_f205d.mkt_cmp_va_cst_dtl10 + p_comp_info.mkt_cmp_va_cst_dtl10;
    p_f205d.mkt_cmp_va_cst_dtl11 := p_f205d.mkt_cmp_va_cst_dtl11 + p_comp_info.mkt_cmp_va_cst_dtl11;
    p_f205d.mkt_cmp_va_cst_dtl12 := p_f205d.mkt_cmp_va_cst_dtl12 + p_comp_info.mkt_cmp_va_cst_dtl12;
    p_f205d.mkt_cmp_va_cst_dtl13 := p_f205d.mkt_cmp_va_cst_dtl13 + p_comp_info.mkt_cmp_va_cst_dtl13;
    p_f205d.mkt_cmp_va_cst_dtl14 := p_f205d.mkt_cmp_va_cst_dtl14 + p_comp_info.mkt_cmp_va_cst_dtl14;
    p_f205d.mkt_cmp_va_cst_dtl15 := p_f205d.mkt_cmp_va_cst_dtl15 + p_comp_info.mkt_cmp_va_cst_dtl15;
    p_f205d.mkt_cmp_va_cst_dtl16 := p_f205d.mkt_cmp_va_cst_dtl16 + p_comp_info.mkt_cmp_va_cst_dtl16;
    p_f205d.mkt_cmp_va_cst_dtl17 := p_f205d.mkt_cmp_va_cst_dtl17 + p_comp_info.mkt_cmp_va_cst_dtl17;
    p_f205d.mkt_cmp_va_cst_dtl18 := p_f205d.mkt_cmp_va_cst_dtl18 + p_comp_info.mkt_cmp_va_cst_dtl18;
    p_f205d.mkt_cmp_va_cst_dtl19 := p_f205d.mkt_cmp_va_cst_dtl19 + p_comp_info.mkt_cmp_va_cst_dtl19;
    p_f205d.mkt_cmp_va_cst_dtl20 := p_f205d.mkt_cmp_va_cst_dtl20 + p_comp_info.mkt_cmp_va_cst_dtl20;
    p_f205d.mkt_cmp_va_cst_dtl21 := p_f205d.mkt_cmp_va_cst_dtl21 + p_comp_info.mkt_cmp_va_cst_dtl21;
    p_f205d.mkt_cmp_va_cst_dtl22 := p_f205d.mkt_cmp_va_cst_dtl22 + p_comp_info.mkt_cmp_va_cst_dtl22;
    p_f205d.mkt_cmp_va_cst_dtl23 := p_f205d.mkt_cmp_va_cst_dtl23 + p_comp_info.mkt_cmp_va_cst_dtl23;
    p_f205d.mkt_cmp_va_cst_dtl24 := p_f205d.mkt_cmp_va_cst_dtl24 + p_comp_info.mkt_cmp_va_cst_dtl24;
    p_f205d.mkt_cmp_va_cst_dtl25 := p_f205d.mkt_cmp_va_cst_dtl25 + p_comp_info.mkt_cmp_va_cst_dtl25;
    p_f205d.mkt_cmp_va_cst_dtl26 := p_f205d.mkt_cmp_va_cst_dtl26 + p_comp_info.mkt_cmp_va_cst_dtl26;
    p_f205d.mkt_cmp_va_cst_dtl27 := p_f205d.mkt_cmp_va_cst_dtl27 + p_comp_info.mkt_cmp_va_cst_dtl27;
    p_f205d.mkt_cmp_va_cst_dtl28 := p_f205d.mkt_cmp_va_cst_dtl28 + p_comp_info.mkt_cmp_va_cst_dtl28;
    p_f205d.mkt_cmp_va_cst_dtl29 := p_f205d.mkt_cmp_va_cst_dtl29 + p_comp_info.mkt_cmp_va_cst_dtl29;
    -- 調達努力可能分自品番付加価値原価内訳(1-29)
    p_f205d.dsc_slf_va_cst_dtl1 := p_f205d.dsc_slf_va_cst_dtl1 + p_comp_info.dsc_slf_va_cst_dtl1;
    p_f205d.dsc_slf_va_cst_dtl2 := p_f205d.dsc_slf_va_cst_dtl2 + p_comp_info.dsc_slf_va_cst_dtl2;
    p_f205d.dsc_slf_va_cst_dtl3 := p_f205d.dsc_slf_va_cst_dtl3 + p_comp_info.dsc_slf_va_cst_dtl3;
    p_f205d.dsc_slf_va_cst_dtl4 := p_f205d.dsc_slf_va_cst_dtl4 + p_comp_info.dsc_slf_va_cst_dtl4;
    p_f205d.dsc_slf_va_cst_dtl5 := p_f205d.dsc_slf_va_cst_dtl5 + p_comp_info.dsc_slf_va_cst_dtl5;
    p_f205d.dsc_slf_va_cst_dtl6 := p_f205d.dsc_slf_va_cst_dtl6 + p_comp_info.dsc_slf_va_cst_dtl6;
    p_f205d.dsc_slf_va_cst_dtl7 := p_f205d.dsc_slf_va_cst_dtl7 + p_comp_info.dsc_slf_va_cst_dtl7;
    p_f205d.dsc_slf_va_cst_dtl8 := p_f205d.dsc_slf_va_cst_dtl8 + p_comp_info.dsc_slf_va_cst_dtl8;
    p_f205d.dsc_slf_va_cst_dtl9 := p_f205d.dsc_slf_va_cst_dtl9 + p_comp_info.dsc_slf_va_cst_dtl9;
    p_f205d.dsc_slf_va_cst_dtl10 := p_f205d.dsc_slf_va_cst_dtl10 + p_comp_info.dsc_slf_va_cst_dtl10;
    p_f205d.dsc_slf_va_cst_dtl11 := p_f205d.dsc_slf_va_cst_dtl11 + p_comp_info.dsc_slf_va_cst_dtl11;
    p_f205d.dsc_slf_va_cst_dtl12 := p_f205d.dsc_slf_va_cst_dtl12 + p_comp_info.dsc_slf_va_cst_dtl12;
    p_f205d.dsc_slf_va_cst_dtl13 := p_f205d.dsc_slf_va_cst_dtl13 + p_comp_info.dsc_slf_va_cst_dtl13;
    p_f205d.dsc_slf_va_cst_dtl14 := p_f205d.dsc_slf_va_cst_dtl14 + p_comp_info.dsc_slf_va_cst_dtl14;
    p_f205d.dsc_slf_va_cst_dtl15 := p_f205d.dsc_slf_va_cst_dtl15 + p_comp_info.dsc_slf_va_cst_dtl15;
    p_f205d.dsc_slf_va_cst_dtl16 := p_f205d.dsc_slf_va_cst_dtl16 + p_comp_info.dsc_slf_va_cst_dtl16;
    p_f205d.dsc_slf_va_cst_dtl17 := p_f205d.dsc_slf_va_cst_dtl17 + p_comp_info.dsc_slf_va_cst_dtl17;
    p_f205d.dsc_slf_va_cst_dtl18 := p_f205d.dsc_slf_va_cst_dtl18 + p_comp_info.dsc_slf_va_cst_dtl18;
    p_f205d.dsc_slf_va_cst_dtl19 := p_f205d.dsc_slf_va_cst_dtl19 + p_comp_info.dsc_slf_va_cst_dtl19;
    p_f205d.dsc_slf_va_cst_dtl20 := p_f205d.dsc_slf_va_cst_dtl20 + p_comp_info.dsc_slf_va_cst_dtl20;
    p_f205d.dsc_slf_va_cst_dtl21 := p_f205d.dsc_slf_va_cst_dtl21 + p_comp_info.dsc_slf_va_cst_dtl21;
    p_f205d.dsc_slf_va_cst_dtl22 := p_f205d.dsc_slf_va_cst_dtl22 + p_comp_info.dsc_slf_va_cst_dtl22;
    p_f205d.dsc_slf_va_cst_dtl23 := p_f205d.dsc_slf_va_cst_dtl23 + p_comp_info.dsc_slf_va_cst_dtl23;
    p_f205d.dsc_slf_va_cst_dtl24 := p_f205d.dsc_slf_va_cst_dtl24 + p_comp_info.dsc_slf_va_cst_dtl24;
    p_f205d.dsc_slf_va_cst_dtl25 := p_f205d.dsc_slf_va_cst_dtl25 + p_comp_info.dsc_slf_va_cst_dtl25;
    p_f205d.dsc_slf_va_cst_dtl26 := p_f205d.dsc_slf_va_cst_dtl26 + p_comp_info.dsc_slf_va_cst_dtl26;
    p_f205d.dsc_slf_va_cst_dtl27 := p_f205d.dsc_slf_va_cst_dtl27 + p_comp_info.dsc_slf_va_cst_dtl27;
    p_f205d.dsc_slf_va_cst_dtl28 := p_f205d.dsc_slf_va_cst_dtl28 + p_comp_info.dsc_slf_va_cst_dtl28;
    p_f205d.dsc_slf_va_cst_dtl29 := p_f205d.dsc_slf_va_cst_dtl29 + p_comp_info.dsc_slf_va_cst_dtl29;
    -- 調達努力可能分下位構成品付加価値原価内訳(1-29)
    p_f205d.dsc_cmp_va_cst_dtl1 := p_f205d.dsc_cmp_va_cst_dtl1 + p_comp_info.dsc_cmp_va_cst_dtl1;
    p_f205d.dsc_cmp_va_cst_dtl2 := p_f205d.dsc_cmp_va_cst_dtl2 + p_comp_info.dsc_cmp_va_cst_dtl2;
    p_f205d.dsc_cmp_va_cst_dtl3 := p_f205d.dsc_cmp_va_cst_dtl3 + p_comp_info.dsc_cmp_va_cst_dtl3;
    p_f205d.dsc_cmp_va_cst_dtl4 := p_f205d.dsc_cmp_va_cst_dtl4 + p_comp_info.dsc_cmp_va_cst_dtl4;
    p_f205d.dsc_cmp_va_cst_dtl5 := p_f205d.dsc_cmp_va_cst_dtl5 + p_comp_info.dsc_cmp_va_cst_dtl5;
    p_f205d.dsc_cmp_va_cst_dtl6 := p_f205d.dsc_cmp_va_cst_dtl6 + p_comp_info.dsc_cmp_va_cst_dtl6;
    p_f205d.dsc_cmp_va_cst_dtl7 := p_f205d.dsc_cmp_va_cst_dtl7 + p_comp_info.dsc_cmp_va_cst_dtl7;
    p_f205d.dsc_cmp_va_cst_dtl8 := p_f205d.dsc_cmp_va_cst_dtl8 + p_comp_info.dsc_cmp_va_cst_dtl8;
    p_f205d.dsc_cmp_va_cst_dtl9 := p_f205d.dsc_cmp_va_cst_dtl9 + p_comp_info.dsc_cmp_va_cst_dtl9;
    p_f205d.dsc_cmp_va_cst_dtl10 := p_f205d.dsc_cmp_va_cst_dtl10 + p_comp_info.dsc_cmp_va_cst_dtl10;
    p_f205d.dsc_cmp_va_cst_dtl11 := p_f205d.dsc_cmp_va_cst_dtl11 + p_comp_info.dsc_cmp_va_cst_dtl11;
    p_f205d.dsc_cmp_va_cst_dtl12 := p_f205d.dsc_cmp_va_cst_dtl12 + p_comp_info.dsc_cmp_va_cst_dtl12;
    p_f205d.dsc_cmp_va_cst_dtl13 := p_f205d.dsc_cmp_va_cst_dtl13 + p_comp_info.dsc_cmp_va_cst_dtl13;
    p_f205d.dsc_cmp_va_cst_dtl14 := p_f205d.dsc_cmp_va_cst_dtl14 + p_comp_info.dsc_cmp_va_cst_dtl14;
    p_f205d.dsc_cmp_va_cst_dtl15 := p_f205d.dsc_cmp_va_cst_dtl15 + p_comp_info.dsc_cmp_va_cst_dtl15;
    p_f205d.dsc_cmp_va_cst_dtl16 := p_f205d.dsc_cmp_va_cst_dtl16 + p_comp_info.dsc_cmp_va_cst_dtl16;
    p_f205d.dsc_cmp_va_cst_dtl17 := p_f205d.dsc_cmp_va_cst_dtl17 + p_comp_info.dsc_cmp_va_cst_dtl17;
    p_f205d.dsc_cmp_va_cst_dtl18 := p_f205d.dsc_cmp_va_cst_dtl18 + p_comp_info.dsc_cmp_va_cst_dtl18;
    p_f205d.dsc_cmp_va_cst_dtl19 := p_f205d.dsc_cmp_va_cst_dtl19 + p_comp_info.dsc_cmp_va_cst_dtl19;
    p_f205d.dsc_cmp_va_cst_dtl20 := p_f205d.dsc_cmp_va_cst_dtl20 + p_comp_info.dsc_cmp_va_cst_dtl20;
    p_f205d.dsc_cmp_va_cst_dtl21 := p_f205d.dsc_cmp_va_cst_dtl21 + p_comp_info.dsc_cmp_va_cst_dtl21;
    p_f205d.dsc_cmp_va_cst_dtl22 := p_f205d.dsc_cmp_va_cst_dtl22 + p_comp_info.dsc_cmp_va_cst_dtl22;
    p_f205d.dsc_cmp_va_cst_dtl23 := p_f205d.dsc_cmp_va_cst_dtl23 + p_comp_info.dsc_cmp_va_cst_dtl23;
    p_f205d.dsc_cmp_va_cst_dtl24 := p_f205d.dsc_cmp_va_cst_dtl24 + p_comp_info.dsc_cmp_va_cst_dtl24;
    p_f205d.dsc_cmp_va_cst_dtl25 := p_f205d.dsc_cmp_va_cst_dtl25 + p_comp_info.dsc_cmp_va_cst_dtl25;
    p_f205d.dsc_cmp_va_cst_dtl26 := p_f205d.dsc_cmp_va_cst_dtl26 + p_comp_info.dsc_cmp_va_cst_dtl26;
    p_f205d.dsc_cmp_va_cst_dtl27 := p_f205d.dsc_cmp_va_cst_dtl27 + p_comp_info.dsc_cmp_va_cst_dtl27;
    p_f205d.dsc_cmp_va_cst_dtl28 := p_f205d.dsc_cmp_va_cst_dtl28 + p_comp_info.dsc_cmp_va_cst_dtl28;
    p_f205d.dsc_cmp_va_cst_dtl29 := p_f205d.dsc_cmp_va_cst_dtl29 + p_comp_info.dsc_cmp_va_cst_dtl29;

  END pr_add_slf_and_cmp_va_cst_dtl;
  -- 2014-07-07 fw)ishiguro add-end

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_rollup_f205d';

  IF p_make = c_glovia_yes THEN
    -- 親品目が製造品の場合

    -- 2014-06-27 fw)ishiguro add-start v1.008
    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合
    -- 2014-06-27 fw)ishiguro add-end

      IF p_comp_info.comp_make = c_glovia_yes THEN
        -- 構成品が製造品の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
        pr_add_sum_va_cst_dtl;
        -- 2014-07-07 fw)ishiguro mod-end

      ELSE
        -- 構成品が購入品の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
        -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
        pr_add_slf_and_cmp_va_cst_dtl;
        -- 2014-07-07 fw)ishiguro mod-end

      END IF;

    -- 2014-06-27 fw)ishiguro add-start v1.008
    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
      pr_add_slf_and_cmp_va_cst_dtl;

    END IF;
    -- 2014-06-27 fw)ishiguro add-end

  ELSE
    -- 親品目が購入品の場合

    -- 2014-07-07 fw)ishiguro add-start v1.009
    IF p_comp_info.comp_phantom = c_glovia_null_string THEN
      -- 構成品がダミー品でない場合
    -- 2014-07-07 fw)ishiguro add-end

      IF p_comp_info.comp_mat_supply = c_glovia_yes
          AND p_comp_info.comp_ven_payment = c_glovia_null_string
      THEN
        -- 構成品が仕入先無償支給の場合

        -- 2014-07-07 fw)ishiguro mod-start v1.009
        -- 下位構成品付加価値原価内訳に下位構成品の合計付加価値原価内訳を加算
        pr_add_sum_va_cst_dtl;
        -- 2014-07-07 fw)ishiguro mod-end

      END IF;

    -- 2014-07-07 fw)ishiguro add-start v1.009
    ELSE
      -- 構成品がダミー品の場合

      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳に下位構成品の
      -- 自品番付加価値原価内訳、下位構成品付加価値原価内訳を、それぞれ加算
      pr_add_slf_and_cmp_va_cst_dtl;

    END IF;
    -- 2014-07-07 fw)ishiguro add-end

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_rollup_f205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報] 合計値算出
  概要   : [実績原価積上情報] の各種合計値を算出をする。
  名前   : pr_sumup_f204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f204d : I/O [実績原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_sumup_f204d(p_f204d IN OUT c_f204d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_sumup_f204d';

  p_f204d.self_va_cost20 := p_f204d.self_va_cost1 + p_f204d.self_va_cost2 +
      p_f204d.self_va_cost3 + p_f204d.self_va_cost4 + p_f204d.self_va_cost5 +
      p_f204d.self_va_cost6 + p_f204d.self_va_cost7 + p_f204d.self_va_cost8 +
      p_f204d.self_va_cost9 + p_f204d.self_va_cost10 + p_f204d.self_va_cost11 +
      p_f204d.self_va_cost12 + p_f204d.self_va_cost13 + p_f204d.self_va_cost14 +
      p_f204d.self_va_cost15 + p_f204d.self_va_cost16 + p_f204d.self_va_cost17 +
      p_f204d.self_va_cost18 + p_f204d.self_va_cost19;

  p_f204d.comp_va_cost20 := p_f204d.comp_va_cost1 + p_f204d.comp_va_cost2 +
      p_f204d.comp_va_cost3 + p_f204d.comp_va_cost4 + p_f204d.comp_va_cost5 +
      p_f204d.comp_va_cost6 + p_f204d.comp_va_cost7 + p_f204d.comp_va_cost8 +
      p_f204d.comp_va_cost9 + p_f204d.comp_va_cost10 + p_f204d.comp_va_cost11 +
      p_f204d.comp_va_cost12 + p_f204d.comp_va_cost13 + p_f204d.comp_va_cost14 +
      p_f204d.comp_va_cost15 + p_f204d.comp_va_cost16 + p_f204d.comp_va_cost17 +
      p_f204d.comp_va_cost18 + p_f204d.comp_va_cost19;

  p_f204d.sum_va_cost1 := p_f204d.self_va_cost1 + p_f204d.comp_va_cost1;
  p_f204d.sum_va_cost2 := p_f204d.self_va_cost2 + p_f204d.comp_va_cost2;
  p_f204d.sum_va_cost3 := p_f204d.self_va_cost3 + p_f204d.comp_va_cost3;
  p_f204d.sum_va_cost4 := p_f204d.self_va_cost4 + p_f204d.comp_va_cost4;
  p_f204d.sum_va_cost5 := p_f204d.self_va_cost5 + p_f204d.comp_va_cost5;
  p_f204d.sum_va_cost6 := p_f204d.self_va_cost6 + p_f204d.comp_va_cost6;
  p_f204d.sum_va_cost7 := p_f204d.self_va_cost7 + p_f204d.comp_va_cost7;
  p_f204d.sum_va_cost8 := p_f204d.self_va_cost8 + p_f204d.comp_va_cost8;
  p_f204d.sum_va_cost9 := p_f204d.self_va_cost9 + p_f204d.comp_va_cost9;
  p_f204d.sum_va_cost10 := p_f204d.self_va_cost10 + p_f204d.comp_va_cost10;
  p_f204d.sum_va_cost11 := p_f204d.self_va_cost11 + p_f204d.comp_va_cost11;
  p_f204d.sum_va_cost12 := p_f204d.self_va_cost12 + p_f204d.comp_va_cost12;
  p_f204d.sum_va_cost13 := p_f204d.self_va_cost13 + p_f204d.comp_va_cost13;
  p_f204d.sum_va_cost14 := p_f204d.self_va_cost14 + p_f204d.comp_va_cost14;
  p_f204d.sum_va_cost15 := p_f204d.self_va_cost15 + p_f204d.comp_va_cost15;
  p_f204d.sum_va_cost16 := p_f204d.self_va_cost16 + p_f204d.comp_va_cost16;
  p_f204d.sum_va_cost17 := p_f204d.self_va_cost17 + p_f204d.comp_va_cost17;
  p_f204d.sum_va_cost18 := p_f204d.self_va_cost18 + p_f204d.comp_va_cost18;
  p_f204d.sum_va_cost19 := p_f204d.self_va_cost19 + p_f204d.comp_va_cost19;

  p_f204d.sum_va_cost20 := p_f204d.sum_va_cost1 +
      p_f204d.sum_va_cost2 + p_f204d.sum_va_cost3 +
      p_f204d.sum_va_cost4 + p_f204d.sum_va_cost5 +
      p_f204d.sum_va_cost6 + p_f204d.sum_va_cost7 +
      p_f204d.sum_va_cost8 + p_f204d.sum_va_cost9 +
      p_f204d.sum_va_cost10 + p_f204d.sum_va_cost11 +
      p_f204d.sum_va_cost12 + p_f204d.sum_va_cost13 +
      p_f204d.sum_va_cost14 + p_f204d.sum_va_cost15 +
      p_f204d.sum_va_cost16 + p_f204d.sum_va_cost17 +
      p_f204d.sum_va_cost18 + p_f204d.sum_va_cost19;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_sumup_f204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報（内訳）] 合計値算出
  概要   : [実績原価積上情報（内訳）] の各種合計値を算出をする。
  名前   : pr_sumup_f205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f205d : I/O [実績原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_sumup_f205d(p_f205d IN OUT c_f205d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_sumup_f205d';

  p_f205d.mkt_slf_va_cst_dtl30 := p_f205d.mkt_slf_va_cst_dtl1 +
      p_f205d.mkt_slf_va_cst_dtl2 + p_f205d.mkt_slf_va_cst_dtl3 +
      p_f205d.mkt_slf_va_cst_dtl4 + p_f205d.mkt_slf_va_cst_dtl5 +
      p_f205d.mkt_slf_va_cst_dtl6 + p_f205d.mkt_slf_va_cst_dtl7 +
      p_f205d.mkt_slf_va_cst_dtl8 + p_f205d.mkt_slf_va_cst_dtl9 +
      p_f205d.mkt_slf_va_cst_dtl10 + p_f205d.mkt_slf_va_cst_dtl11 +
      p_f205d.mkt_slf_va_cst_dtl12 + p_f205d.mkt_slf_va_cst_dtl13 +
      p_f205d.mkt_slf_va_cst_dtl14 + p_f205d.mkt_slf_va_cst_dtl15 +
      p_f205d.mkt_slf_va_cst_dtl16 + p_f205d.mkt_slf_va_cst_dtl17 +
      p_f205d.mkt_slf_va_cst_dtl18 + p_f205d.mkt_slf_va_cst_dtl19 +
      p_f205d.mkt_slf_va_cst_dtl20 + p_f205d.mkt_slf_va_cst_dtl21 +
      p_f205d.mkt_slf_va_cst_dtl22 + p_f205d.mkt_slf_va_cst_dtl23 +
      p_f205d.mkt_slf_va_cst_dtl24 + p_f205d.mkt_slf_va_cst_dtl25 +
      p_f205d.mkt_slf_va_cst_dtl26 + p_f205d.mkt_slf_va_cst_dtl27 +
      p_f205d.mkt_slf_va_cst_dtl28 + p_f205d.mkt_slf_va_cst_dtl29;

  p_f205d.mkt_cmp_va_cst_dtl30 := p_f205d.mkt_cmp_va_cst_dtl1 +
      p_f205d.mkt_cmp_va_cst_dtl2 + p_f205d.mkt_cmp_va_cst_dtl3 +
      p_f205d.mkt_cmp_va_cst_dtl4 + p_f205d.mkt_cmp_va_cst_dtl5 +
      p_f205d.mkt_cmp_va_cst_dtl6 + p_f205d.mkt_cmp_va_cst_dtl7 +
      p_f205d.mkt_cmp_va_cst_dtl8 + p_f205d.mkt_cmp_va_cst_dtl9 +
      p_f205d.mkt_cmp_va_cst_dtl10 + p_f205d.mkt_cmp_va_cst_dtl11 +
      p_f205d.mkt_cmp_va_cst_dtl12 + p_f205d.mkt_cmp_va_cst_dtl13 +
      p_f205d.mkt_cmp_va_cst_dtl14 + p_f205d.mkt_cmp_va_cst_dtl15 +
      p_f205d.mkt_cmp_va_cst_dtl16 + p_f205d.mkt_cmp_va_cst_dtl17 +
      p_f205d.mkt_cmp_va_cst_dtl18 + p_f205d.mkt_cmp_va_cst_dtl19 +
      p_f205d.mkt_cmp_va_cst_dtl20 + p_f205d.mkt_cmp_va_cst_dtl21 +
      p_f205d.mkt_cmp_va_cst_dtl22 + p_f205d.mkt_cmp_va_cst_dtl23 +
      p_f205d.mkt_cmp_va_cst_dtl24 + p_f205d.mkt_cmp_va_cst_dtl25 +
      p_f205d.mkt_cmp_va_cst_dtl26 + p_f205d.mkt_cmp_va_cst_dtl27 +
      p_f205d.mkt_cmp_va_cst_dtl28 + p_f205d.mkt_cmp_va_cst_dtl29;

  p_f205d.mkt_sum_va_cst_dtl1 := p_f205d.mkt_slf_va_cst_dtl1 + p_f205d.mkt_cmp_va_cst_dtl1;
  p_f205d.mkt_sum_va_cst_dtl2 := p_f205d.mkt_slf_va_cst_dtl2 + p_f205d.mkt_cmp_va_cst_dtl2;
  p_f205d.mkt_sum_va_cst_dtl3 := p_f205d.mkt_slf_va_cst_dtl3 + p_f205d.mkt_cmp_va_cst_dtl3;
  p_f205d.mkt_sum_va_cst_dtl4 := p_f205d.mkt_slf_va_cst_dtl4 + p_f205d.mkt_cmp_va_cst_dtl4;
  p_f205d.mkt_sum_va_cst_dtl5 := p_f205d.mkt_slf_va_cst_dtl5 + p_f205d.mkt_cmp_va_cst_dtl5;
  p_f205d.mkt_sum_va_cst_dtl6 := p_f205d.mkt_slf_va_cst_dtl6 + p_f205d.mkt_cmp_va_cst_dtl6;
  p_f205d.mkt_sum_va_cst_dtl7 := p_f205d.mkt_slf_va_cst_dtl7 + p_f205d.mkt_cmp_va_cst_dtl7;
  p_f205d.mkt_sum_va_cst_dtl8 := p_f205d.mkt_slf_va_cst_dtl8 + p_f205d.mkt_cmp_va_cst_dtl8;
  p_f205d.mkt_sum_va_cst_dtl9 := p_f205d.mkt_slf_va_cst_dtl9 + p_f205d.mkt_cmp_va_cst_dtl9;
  p_f205d.mkt_sum_va_cst_dtl10 := p_f205d.mkt_slf_va_cst_dtl10 + p_f205d.mkt_cmp_va_cst_dtl10;
  p_f205d.mkt_sum_va_cst_dtl11 := p_f205d.mkt_slf_va_cst_dtl11 + p_f205d.mkt_cmp_va_cst_dtl11;
  p_f205d.mkt_sum_va_cst_dtl12 := p_f205d.mkt_slf_va_cst_dtl12 + p_f205d.mkt_cmp_va_cst_dtl12;
  p_f205d.mkt_sum_va_cst_dtl13 := p_f205d.mkt_slf_va_cst_dtl13 + p_f205d.mkt_cmp_va_cst_dtl13;
  p_f205d.mkt_sum_va_cst_dtl14 := p_f205d.mkt_slf_va_cst_dtl14 + p_f205d.mkt_cmp_va_cst_dtl14;
  p_f205d.mkt_sum_va_cst_dtl15 := p_f205d.mkt_slf_va_cst_dtl15 + p_f205d.mkt_cmp_va_cst_dtl15;
  p_f205d.mkt_sum_va_cst_dtl16 := p_f205d.mkt_slf_va_cst_dtl16 + p_f205d.mkt_cmp_va_cst_dtl16;
  p_f205d.mkt_sum_va_cst_dtl17 := p_f205d.mkt_slf_va_cst_dtl17 + p_f205d.mkt_cmp_va_cst_dtl17;
  p_f205d.mkt_sum_va_cst_dtl18 := p_f205d.mkt_slf_va_cst_dtl18 + p_f205d.mkt_cmp_va_cst_dtl18;
  p_f205d.mkt_sum_va_cst_dtl19 := p_f205d.mkt_slf_va_cst_dtl19 + p_f205d.mkt_cmp_va_cst_dtl19;
  p_f205d.mkt_sum_va_cst_dtl20 := p_f205d.mkt_slf_va_cst_dtl20 + p_f205d.mkt_cmp_va_cst_dtl20;
  p_f205d.mkt_sum_va_cst_dtl21 := p_f205d.mkt_slf_va_cst_dtl21 + p_f205d.mkt_cmp_va_cst_dtl21;
  p_f205d.mkt_sum_va_cst_dtl22 := p_f205d.mkt_slf_va_cst_dtl22 + p_f205d.mkt_cmp_va_cst_dtl22;
  p_f205d.mkt_sum_va_cst_dtl23 := p_f205d.mkt_slf_va_cst_dtl23 + p_f205d.mkt_cmp_va_cst_dtl23;
  p_f205d.mkt_sum_va_cst_dtl24 := p_f205d.mkt_slf_va_cst_dtl24 + p_f205d.mkt_cmp_va_cst_dtl24;
  p_f205d.mkt_sum_va_cst_dtl25 := p_f205d.mkt_slf_va_cst_dtl25 + p_f205d.mkt_cmp_va_cst_dtl25;
  p_f205d.mkt_sum_va_cst_dtl26 := p_f205d.mkt_slf_va_cst_dtl26 + p_f205d.mkt_cmp_va_cst_dtl26;
  p_f205d.mkt_sum_va_cst_dtl27 := p_f205d.mkt_slf_va_cst_dtl27 + p_f205d.mkt_cmp_va_cst_dtl27;
  p_f205d.mkt_sum_va_cst_dtl28 := p_f205d.mkt_slf_va_cst_dtl28 + p_f205d.mkt_cmp_va_cst_dtl28;
  p_f205d.mkt_sum_va_cst_dtl29 := p_f205d.mkt_slf_va_cst_dtl29 + p_f205d.mkt_cmp_va_cst_dtl29;

  p_f205d.mkt_sum_va_cst_dtl30 := p_f205d.mkt_sum_va_cst_dtl1 +
      p_f205d.mkt_sum_va_cst_dtl2 + p_f205d.mkt_sum_va_cst_dtl3 +
      p_f205d.mkt_sum_va_cst_dtl4 + p_f205d.mkt_sum_va_cst_dtl5 +
      p_f205d.mkt_sum_va_cst_dtl6 + p_f205d.mkt_sum_va_cst_dtl7 +
      p_f205d.mkt_sum_va_cst_dtl8 + p_f205d.mkt_sum_va_cst_dtl9 +
      p_f205d.mkt_sum_va_cst_dtl10 + p_f205d.mkt_sum_va_cst_dtl11 +
      p_f205d.mkt_sum_va_cst_dtl12 + p_f205d.mkt_sum_va_cst_dtl13 +
      p_f205d.mkt_sum_va_cst_dtl14 + p_f205d.mkt_sum_va_cst_dtl15 +
      p_f205d.mkt_sum_va_cst_dtl16 + p_f205d.mkt_sum_va_cst_dtl17 +
      p_f205d.mkt_sum_va_cst_dtl18 + p_f205d.mkt_sum_va_cst_dtl19 +
      p_f205d.mkt_sum_va_cst_dtl20 + p_f205d.mkt_sum_va_cst_dtl21 +
      p_f205d.mkt_sum_va_cst_dtl22 + p_f205d.mkt_sum_va_cst_dtl23 +
      p_f205d.mkt_sum_va_cst_dtl24 + p_f205d.mkt_sum_va_cst_dtl25 +
      p_f205d.mkt_sum_va_cst_dtl26 + p_f205d.mkt_sum_va_cst_dtl27 +
      p_f205d.mkt_sum_va_cst_dtl28 + p_f205d.mkt_sum_va_cst_dtl29;

  p_f205d.dsc_slf_va_cst_dtl30 := p_f205d.dsc_slf_va_cst_dtl1 +
      p_f205d.dsc_slf_va_cst_dtl2 + p_f205d.dsc_slf_va_cst_dtl3 +
      p_f205d.dsc_slf_va_cst_dtl4 + p_f205d.dsc_slf_va_cst_dtl5 +
      p_f205d.dsc_slf_va_cst_dtl6 + p_f205d.dsc_slf_va_cst_dtl7 +
      p_f205d.dsc_slf_va_cst_dtl8 + p_f205d.dsc_slf_va_cst_dtl9 +
      p_f205d.dsc_slf_va_cst_dtl10 + p_f205d.dsc_slf_va_cst_dtl11 +
      p_f205d.dsc_slf_va_cst_dtl12 + p_f205d.dsc_slf_va_cst_dtl13 +
      p_f205d.dsc_slf_va_cst_dtl14 + p_f205d.dsc_slf_va_cst_dtl15 +
      p_f205d.dsc_slf_va_cst_dtl16 + p_f205d.dsc_slf_va_cst_dtl17 +
      p_f205d.dsc_slf_va_cst_dtl18 + p_f205d.dsc_slf_va_cst_dtl19 +
      p_f205d.dsc_slf_va_cst_dtl20 + p_f205d.dsc_slf_va_cst_dtl21 +
      p_f205d.dsc_slf_va_cst_dtl22 + p_f205d.dsc_slf_va_cst_dtl23 +
      p_f205d.dsc_slf_va_cst_dtl24 + p_f205d.dsc_slf_va_cst_dtl25 +
      p_f205d.dsc_slf_va_cst_dtl26 + p_f205d.dsc_slf_va_cst_dtl27 +
      p_f205d.dsc_slf_va_cst_dtl28 + p_f205d.dsc_slf_va_cst_dtl29;

  p_f205d.dsc_cmp_va_cst_dtl30 := p_f205d.dsc_cmp_va_cst_dtl1 +
      p_f205d.dsc_cmp_va_cst_dtl2 + p_f205d.dsc_cmp_va_cst_dtl3 +
      p_f205d.dsc_cmp_va_cst_dtl4 + p_f205d.dsc_cmp_va_cst_dtl5 +
      p_f205d.dsc_cmp_va_cst_dtl6 + p_f205d.dsc_cmp_va_cst_dtl7 +
      p_f205d.dsc_cmp_va_cst_dtl8 + p_f205d.dsc_cmp_va_cst_dtl9 +
      p_f205d.dsc_cmp_va_cst_dtl10 + p_f205d.dsc_cmp_va_cst_dtl11 +
      p_f205d.dsc_cmp_va_cst_dtl12 + p_f205d.dsc_cmp_va_cst_dtl13 +
      p_f205d.dsc_cmp_va_cst_dtl14 + p_f205d.dsc_cmp_va_cst_dtl15 +
      p_f205d.dsc_cmp_va_cst_dtl16 + p_f205d.dsc_cmp_va_cst_dtl17 +
      p_f205d.dsc_cmp_va_cst_dtl18 + p_f205d.dsc_cmp_va_cst_dtl19 +
      p_f205d.dsc_cmp_va_cst_dtl20 + p_f205d.dsc_cmp_va_cst_dtl21 +
      p_f205d.dsc_cmp_va_cst_dtl22 + p_f205d.dsc_cmp_va_cst_dtl23 +
      p_f205d.dsc_cmp_va_cst_dtl24 + p_f205d.dsc_cmp_va_cst_dtl25 +
      p_f205d.dsc_cmp_va_cst_dtl26 + p_f205d.dsc_cmp_va_cst_dtl27 +
      p_f205d.dsc_cmp_va_cst_dtl28 + p_f205d.dsc_cmp_va_cst_dtl29;

  p_f205d.dsc_sum_va_cst_dtl1 := p_f205d.dsc_slf_va_cst_dtl1 + p_f205d.dsc_cmp_va_cst_dtl1;
  p_f205d.dsc_sum_va_cst_dtl2 := p_f205d.dsc_slf_va_cst_dtl2 + p_f205d.dsc_cmp_va_cst_dtl2;
  p_f205d.dsc_sum_va_cst_dtl3 := p_f205d.dsc_slf_va_cst_dtl3 + p_f205d.dsc_cmp_va_cst_dtl3;
  p_f205d.dsc_sum_va_cst_dtl4 := p_f205d.dsc_slf_va_cst_dtl4 + p_f205d.dsc_cmp_va_cst_dtl4;
  p_f205d.dsc_sum_va_cst_dtl5 := p_f205d.dsc_slf_va_cst_dtl5 + p_f205d.dsc_cmp_va_cst_dtl5;
  p_f205d.dsc_sum_va_cst_dtl6 := p_f205d.dsc_slf_va_cst_dtl6 + p_f205d.dsc_cmp_va_cst_dtl6;
  p_f205d.dsc_sum_va_cst_dtl7 := p_f205d.dsc_slf_va_cst_dtl7 + p_f205d.dsc_cmp_va_cst_dtl7;
  p_f205d.dsc_sum_va_cst_dtl8 := p_f205d.dsc_slf_va_cst_dtl8 + p_f205d.dsc_cmp_va_cst_dtl8;
  p_f205d.dsc_sum_va_cst_dtl9 := p_f205d.dsc_slf_va_cst_dtl9 + p_f205d.dsc_cmp_va_cst_dtl9;
  p_f205d.dsc_sum_va_cst_dtl10 := p_f205d.dsc_slf_va_cst_dtl10 + p_f205d.dsc_cmp_va_cst_dtl10;
  p_f205d.dsc_sum_va_cst_dtl11 := p_f205d.dsc_slf_va_cst_dtl11 + p_f205d.dsc_cmp_va_cst_dtl11;
  p_f205d.dsc_sum_va_cst_dtl12 := p_f205d.dsc_slf_va_cst_dtl12 + p_f205d.dsc_cmp_va_cst_dtl12;
  p_f205d.dsc_sum_va_cst_dtl13 := p_f205d.dsc_slf_va_cst_dtl13 + p_f205d.dsc_cmp_va_cst_dtl13;
  p_f205d.dsc_sum_va_cst_dtl14 := p_f205d.dsc_slf_va_cst_dtl14 + p_f205d.dsc_cmp_va_cst_dtl14;
  p_f205d.dsc_sum_va_cst_dtl15 := p_f205d.dsc_slf_va_cst_dtl15 + p_f205d.dsc_cmp_va_cst_dtl15;
  p_f205d.dsc_sum_va_cst_dtl16 := p_f205d.dsc_slf_va_cst_dtl16 + p_f205d.dsc_cmp_va_cst_dtl16;
  p_f205d.dsc_sum_va_cst_dtl17 := p_f205d.dsc_slf_va_cst_dtl17 + p_f205d.dsc_cmp_va_cst_dtl17;
  p_f205d.dsc_sum_va_cst_dtl18 := p_f205d.dsc_slf_va_cst_dtl18 + p_f205d.dsc_cmp_va_cst_dtl18;
  p_f205d.dsc_sum_va_cst_dtl19 := p_f205d.dsc_slf_va_cst_dtl19 + p_f205d.dsc_cmp_va_cst_dtl19;
  p_f205d.dsc_sum_va_cst_dtl20 := p_f205d.dsc_slf_va_cst_dtl20 + p_f205d.dsc_cmp_va_cst_dtl20;
  p_f205d.dsc_sum_va_cst_dtl21 := p_f205d.dsc_slf_va_cst_dtl21 + p_f205d.dsc_cmp_va_cst_dtl21;
  p_f205d.dsc_sum_va_cst_dtl22 := p_f205d.dsc_slf_va_cst_dtl22 + p_f205d.dsc_cmp_va_cst_dtl22;
  p_f205d.dsc_sum_va_cst_dtl23 := p_f205d.dsc_slf_va_cst_dtl23 + p_f205d.dsc_cmp_va_cst_dtl23;
  p_f205d.dsc_sum_va_cst_dtl24 := p_f205d.dsc_slf_va_cst_dtl24 + p_f205d.dsc_cmp_va_cst_dtl24;
  p_f205d.dsc_sum_va_cst_dtl25 := p_f205d.dsc_slf_va_cst_dtl25 + p_f205d.dsc_cmp_va_cst_dtl25;
  p_f205d.dsc_sum_va_cst_dtl26 := p_f205d.dsc_slf_va_cst_dtl26 + p_f205d.dsc_cmp_va_cst_dtl26;
  p_f205d.dsc_sum_va_cst_dtl27 := p_f205d.dsc_slf_va_cst_dtl27 + p_f205d.dsc_cmp_va_cst_dtl27;
  p_f205d.dsc_sum_va_cst_dtl28 := p_f205d.dsc_slf_va_cst_dtl28 + p_f205d.dsc_cmp_va_cst_dtl28;
  p_f205d.dsc_sum_va_cst_dtl29 := p_f205d.dsc_slf_va_cst_dtl29 + p_f205d.dsc_cmp_va_cst_dtl29;

  p_f205d.dsc_sum_va_cst_dtl30 := p_f205d.dsc_sum_va_cst_dtl1 +
      p_f205d.dsc_sum_va_cst_dtl2 + p_f205d.dsc_sum_va_cst_dtl3 +
      p_f205d.dsc_sum_va_cst_dtl4 + p_f205d.dsc_sum_va_cst_dtl5 +
      p_f205d.dsc_sum_va_cst_dtl6 + p_f205d.dsc_sum_va_cst_dtl7 +
      p_f205d.dsc_sum_va_cst_dtl8 + p_f205d.dsc_sum_va_cst_dtl9 +
      p_f205d.dsc_sum_va_cst_dtl10 + p_f205d.dsc_sum_va_cst_dtl11 +
      p_f205d.dsc_sum_va_cst_dtl12 + p_f205d.dsc_sum_va_cst_dtl13 +
      p_f205d.dsc_sum_va_cst_dtl14 + p_f205d.dsc_sum_va_cst_dtl15 +
      p_f205d.dsc_sum_va_cst_dtl16 + p_f205d.dsc_sum_va_cst_dtl17 +
      p_f205d.dsc_sum_va_cst_dtl18 + p_f205d.dsc_sum_va_cst_dtl19 +
      p_f205d.dsc_sum_va_cst_dtl20 + p_f205d.dsc_sum_va_cst_dtl21 +
      p_f205d.dsc_sum_va_cst_dtl22 + p_f205d.dsc_sum_va_cst_dtl23 +
      p_f205d.dsc_sum_va_cst_dtl24 + p_f205d.dsc_sum_va_cst_dtl25 +
      p_f205d.dsc_sum_va_cst_dtl26 + p_f205d.dsc_sum_va_cst_dtl27 +
      p_f205d.dsc_sum_va_cst_dtl28 + p_f205d.dsc_sum_va_cst_dtl29;

  p_f205d.sum_slf_va_cst_dtl1 := p_f205d.mkt_slf_va_cst_dtl1 + p_f205d.dsc_slf_va_cst_dtl1;
  p_f205d.sum_slf_va_cst_dtl2 := p_f205d.mkt_slf_va_cst_dtl2 + p_f205d.dsc_slf_va_cst_dtl2;
  p_f205d.sum_slf_va_cst_dtl3 := p_f205d.mkt_slf_va_cst_dtl3 + p_f205d.dsc_slf_va_cst_dtl3;
  p_f205d.sum_slf_va_cst_dtl4 := p_f205d.mkt_slf_va_cst_dtl4 + p_f205d.dsc_slf_va_cst_dtl4;
  p_f205d.sum_slf_va_cst_dtl5 := p_f205d.mkt_slf_va_cst_dtl5 + p_f205d.dsc_slf_va_cst_dtl5;
  p_f205d.sum_slf_va_cst_dtl6 := p_f205d.mkt_slf_va_cst_dtl6 + p_f205d.dsc_slf_va_cst_dtl6;
  p_f205d.sum_slf_va_cst_dtl7 := p_f205d.mkt_slf_va_cst_dtl7 + p_f205d.dsc_slf_va_cst_dtl7;
  p_f205d.sum_slf_va_cst_dtl8 := p_f205d.mkt_slf_va_cst_dtl8 + p_f205d.dsc_slf_va_cst_dtl8;
  p_f205d.sum_slf_va_cst_dtl9 := p_f205d.mkt_slf_va_cst_dtl9 + p_f205d.dsc_slf_va_cst_dtl9;
  p_f205d.sum_slf_va_cst_dtl10 := p_f205d.mkt_slf_va_cst_dtl10 + p_f205d.dsc_slf_va_cst_dtl10;
  p_f205d.sum_slf_va_cst_dtl11 := p_f205d.mkt_slf_va_cst_dtl11 + p_f205d.dsc_slf_va_cst_dtl11;
  p_f205d.sum_slf_va_cst_dtl12 := p_f205d.mkt_slf_va_cst_dtl12 + p_f205d.dsc_slf_va_cst_dtl12;
  p_f205d.sum_slf_va_cst_dtl13 := p_f205d.mkt_slf_va_cst_dtl13 + p_f205d.dsc_slf_va_cst_dtl13;
  p_f205d.sum_slf_va_cst_dtl14 := p_f205d.mkt_slf_va_cst_dtl14 + p_f205d.dsc_slf_va_cst_dtl14;
  p_f205d.sum_slf_va_cst_dtl15 := p_f205d.mkt_slf_va_cst_dtl15 + p_f205d.dsc_slf_va_cst_dtl15;
  p_f205d.sum_slf_va_cst_dtl16 := p_f205d.mkt_slf_va_cst_dtl16 + p_f205d.dsc_slf_va_cst_dtl16;
  p_f205d.sum_slf_va_cst_dtl17 := p_f205d.mkt_slf_va_cst_dtl17 + p_f205d.dsc_slf_va_cst_dtl17;
  p_f205d.sum_slf_va_cst_dtl18 := p_f205d.mkt_slf_va_cst_dtl18 + p_f205d.dsc_slf_va_cst_dtl18;
  p_f205d.sum_slf_va_cst_dtl19 := p_f205d.mkt_slf_va_cst_dtl19 + p_f205d.dsc_slf_va_cst_dtl19;
  p_f205d.sum_slf_va_cst_dtl20 := p_f205d.mkt_slf_va_cst_dtl20 + p_f205d.dsc_slf_va_cst_dtl20;
  p_f205d.sum_slf_va_cst_dtl21 := p_f205d.mkt_slf_va_cst_dtl21 + p_f205d.dsc_slf_va_cst_dtl21;
  p_f205d.sum_slf_va_cst_dtl22 := p_f205d.mkt_slf_va_cst_dtl22 + p_f205d.dsc_slf_va_cst_dtl22;
  p_f205d.sum_slf_va_cst_dtl23 := p_f205d.mkt_slf_va_cst_dtl23 + p_f205d.dsc_slf_va_cst_dtl23;
  p_f205d.sum_slf_va_cst_dtl24 := p_f205d.mkt_slf_va_cst_dtl24 + p_f205d.dsc_slf_va_cst_dtl24;
  p_f205d.sum_slf_va_cst_dtl25 := p_f205d.mkt_slf_va_cst_dtl25 + p_f205d.dsc_slf_va_cst_dtl25;
  p_f205d.sum_slf_va_cst_dtl26 := p_f205d.mkt_slf_va_cst_dtl26 + p_f205d.dsc_slf_va_cst_dtl26;
  p_f205d.sum_slf_va_cst_dtl27 := p_f205d.mkt_slf_va_cst_dtl27 + p_f205d.dsc_slf_va_cst_dtl27;
  p_f205d.sum_slf_va_cst_dtl28 := p_f205d.mkt_slf_va_cst_dtl28 + p_f205d.dsc_slf_va_cst_dtl28;
  p_f205d.sum_slf_va_cst_dtl29 := p_f205d.mkt_slf_va_cst_dtl29 + p_f205d.dsc_slf_va_cst_dtl29;

  p_f205d.sum_slf_va_cst_dtl30 := p_f205d.sum_slf_va_cst_dtl1 +
      p_f205d.sum_slf_va_cst_dtl2 + p_f205d.sum_slf_va_cst_dtl3 +
      p_f205d.sum_slf_va_cst_dtl4 + p_f205d.sum_slf_va_cst_dtl5 +
      p_f205d.sum_slf_va_cst_dtl6 + p_f205d.sum_slf_va_cst_dtl7 +
      p_f205d.sum_slf_va_cst_dtl8 + p_f205d.sum_slf_va_cst_dtl9 +
      p_f205d.sum_slf_va_cst_dtl10 + p_f205d.sum_slf_va_cst_dtl11 +
      p_f205d.sum_slf_va_cst_dtl12 + p_f205d.sum_slf_va_cst_dtl13 +
      p_f205d.sum_slf_va_cst_dtl14 + p_f205d.sum_slf_va_cst_dtl15 +
      p_f205d.sum_slf_va_cst_dtl16 + p_f205d.sum_slf_va_cst_dtl17 +
      p_f205d.sum_slf_va_cst_dtl18 + p_f205d.sum_slf_va_cst_dtl19 +
      p_f205d.sum_slf_va_cst_dtl20 + p_f205d.sum_slf_va_cst_dtl21 +
      p_f205d.sum_slf_va_cst_dtl22 + p_f205d.sum_slf_va_cst_dtl23 +
      p_f205d.sum_slf_va_cst_dtl24 + p_f205d.sum_slf_va_cst_dtl25 +
      p_f205d.sum_slf_va_cst_dtl26 + p_f205d.sum_slf_va_cst_dtl27 +
      p_f205d.sum_slf_va_cst_dtl28 + p_f205d.sum_slf_va_cst_dtl29;

  p_f205d.sum_cmp_va_cst_dtl1 := p_f205d.mkt_cmp_va_cst_dtl1 + p_f205d.dsc_cmp_va_cst_dtl1;
  p_f205d.sum_cmp_va_cst_dtl2 := p_f205d.mkt_cmp_va_cst_dtl2 + p_f205d.dsc_cmp_va_cst_dtl2;
  p_f205d.sum_cmp_va_cst_dtl3 := p_f205d.mkt_cmp_va_cst_dtl3 + p_f205d.dsc_cmp_va_cst_dtl3;
  p_f205d.sum_cmp_va_cst_dtl4 := p_f205d.mkt_cmp_va_cst_dtl4 + p_f205d.dsc_cmp_va_cst_dtl4;
  p_f205d.sum_cmp_va_cst_dtl5 := p_f205d.mkt_cmp_va_cst_dtl5 + p_f205d.dsc_cmp_va_cst_dtl5;
  p_f205d.sum_cmp_va_cst_dtl6 := p_f205d.mkt_cmp_va_cst_dtl6 + p_f205d.dsc_cmp_va_cst_dtl6;
  p_f205d.sum_cmp_va_cst_dtl7 := p_f205d.mkt_cmp_va_cst_dtl7 + p_f205d.dsc_cmp_va_cst_dtl7;
  p_f205d.sum_cmp_va_cst_dtl8 := p_f205d.mkt_cmp_va_cst_dtl8 + p_f205d.dsc_cmp_va_cst_dtl8;
  p_f205d.sum_cmp_va_cst_dtl9 := p_f205d.mkt_cmp_va_cst_dtl9 + p_f205d.dsc_cmp_va_cst_dtl9;
  p_f205d.sum_cmp_va_cst_dtl10 := p_f205d.mkt_cmp_va_cst_dtl10 + p_f205d.dsc_cmp_va_cst_dtl10;
  p_f205d.sum_cmp_va_cst_dtl11 := p_f205d.mkt_cmp_va_cst_dtl11 + p_f205d.dsc_cmp_va_cst_dtl11;
  p_f205d.sum_cmp_va_cst_dtl12 := p_f205d.mkt_cmp_va_cst_dtl12 + p_f205d.dsc_cmp_va_cst_dtl12;
  p_f205d.sum_cmp_va_cst_dtl13 := p_f205d.mkt_cmp_va_cst_dtl13 + p_f205d.dsc_cmp_va_cst_dtl13;
  p_f205d.sum_cmp_va_cst_dtl14 := p_f205d.mkt_cmp_va_cst_dtl14 + p_f205d.dsc_cmp_va_cst_dtl14;
  p_f205d.sum_cmp_va_cst_dtl15 := p_f205d.mkt_cmp_va_cst_dtl15 + p_f205d.dsc_cmp_va_cst_dtl15;
  p_f205d.sum_cmp_va_cst_dtl16 := p_f205d.mkt_cmp_va_cst_dtl16 + p_f205d.dsc_cmp_va_cst_dtl16;
  p_f205d.sum_cmp_va_cst_dtl17 := p_f205d.mkt_cmp_va_cst_dtl17 + p_f205d.dsc_cmp_va_cst_dtl17;
  p_f205d.sum_cmp_va_cst_dtl18 := p_f205d.mkt_cmp_va_cst_dtl18 + p_f205d.dsc_cmp_va_cst_dtl18;
  p_f205d.sum_cmp_va_cst_dtl19 := p_f205d.mkt_cmp_va_cst_dtl19 + p_f205d.dsc_cmp_va_cst_dtl19;
  p_f205d.sum_cmp_va_cst_dtl20 := p_f205d.mkt_cmp_va_cst_dtl20 + p_f205d.dsc_cmp_va_cst_dtl20;
  p_f205d.sum_cmp_va_cst_dtl21 := p_f205d.mkt_cmp_va_cst_dtl21 + p_f205d.dsc_cmp_va_cst_dtl21;
  p_f205d.sum_cmp_va_cst_dtl22 := p_f205d.mkt_cmp_va_cst_dtl22 + p_f205d.dsc_cmp_va_cst_dtl22;
  p_f205d.sum_cmp_va_cst_dtl23 := p_f205d.mkt_cmp_va_cst_dtl23 + p_f205d.dsc_cmp_va_cst_dtl23;
  p_f205d.sum_cmp_va_cst_dtl24 := p_f205d.mkt_cmp_va_cst_dtl24 + p_f205d.dsc_cmp_va_cst_dtl24;
  p_f205d.sum_cmp_va_cst_dtl25 := p_f205d.mkt_cmp_va_cst_dtl25 + p_f205d.dsc_cmp_va_cst_dtl25;
  p_f205d.sum_cmp_va_cst_dtl26 := p_f205d.mkt_cmp_va_cst_dtl26 + p_f205d.dsc_cmp_va_cst_dtl26;
  p_f205d.sum_cmp_va_cst_dtl27 := p_f205d.mkt_cmp_va_cst_dtl27 + p_f205d.dsc_cmp_va_cst_dtl27;
  p_f205d.sum_cmp_va_cst_dtl28 := p_f205d.mkt_cmp_va_cst_dtl28 + p_f205d.dsc_cmp_va_cst_dtl28;
  p_f205d.sum_cmp_va_cst_dtl29 := p_f205d.mkt_cmp_va_cst_dtl29 + p_f205d.dsc_cmp_va_cst_dtl29;

  p_f205d.sum_cmp_va_cst_dtl30 := p_f205d.sum_cmp_va_cst_dtl1 +
      p_f205d.sum_cmp_va_cst_dtl2 + p_f205d.sum_cmp_va_cst_dtl3 +
      p_f205d.sum_cmp_va_cst_dtl4 + p_f205d.sum_cmp_va_cst_dtl5 +
      p_f205d.sum_cmp_va_cst_dtl6 + p_f205d.sum_cmp_va_cst_dtl7 +
      p_f205d.sum_cmp_va_cst_dtl8 + p_f205d.sum_cmp_va_cst_dtl9 +
      p_f205d.sum_cmp_va_cst_dtl10 + p_f205d.sum_cmp_va_cst_dtl11 +
      p_f205d.sum_cmp_va_cst_dtl12 + p_f205d.sum_cmp_va_cst_dtl13 +
      p_f205d.sum_cmp_va_cst_dtl14 + p_f205d.sum_cmp_va_cst_dtl15 +
      p_f205d.sum_cmp_va_cst_dtl16 + p_f205d.sum_cmp_va_cst_dtl17 +
      p_f205d.sum_cmp_va_cst_dtl18 + p_f205d.sum_cmp_va_cst_dtl19 +
      p_f205d.sum_cmp_va_cst_dtl20 + p_f205d.sum_cmp_va_cst_dtl21 +
      p_f205d.sum_cmp_va_cst_dtl22 + p_f205d.sum_cmp_va_cst_dtl23 +
      p_f205d.sum_cmp_va_cst_dtl24 + p_f205d.sum_cmp_va_cst_dtl25 +
      p_f205d.sum_cmp_va_cst_dtl26 + p_f205d.sum_cmp_va_cst_dtl27 +
      p_f205d.sum_cmp_va_cst_dtl28 + p_f205d.sum_cmp_va_cst_dtl29;

  p_f205d.sum_sum_va_cst_dtl1 := p_f205d.sum_slf_va_cst_dtl1 + p_f205d.sum_cmp_va_cst_dtl1;
  p_f205d.sum_sum_va_cst_dtl2 := p_f205d.sum_slf_va_cst_dtl2 + p_f205d.sum_cmp_va_cst_dtl2;
  p_f205d.sum_sum_va_cst_dtl3 := p_f205d.sum_slf_va_cst_dtl3 + p_f205d.sum_cmp_va_cst_dtl3;
  p_f205d.sum_sum_va_cst_dtl4 := p_f205d.sum_slf_va_cst_dtl4 + p_f205d.sum_cmp_va_cst_dtl4;
  p_f205d.sum_sum_va_cst_dtl5 := p_f205d.sum_slf_va_cst_dtl5 + p_f205d.sum_cmp_va_cst_dtl5;
  p_f205d.sum_sum_va_cst_dtl6 := p_f205d.sum_slf_va_cst_dtl6 + p_f205d.sum_cmp_va_cst_dtl6;
  p_f205d.sum_sum_va_cst_dtl7 := p_f205d.sum_slf_va_cst_dtl7 + p_f205d.sum_cmp_va_cst_dtl7;
  p_f205d.sum_sum_va_cst_dtl8 := p_f205d.sum_slf_va_cst_dtl8 + p_f205d.sum_cmp_va_cst_dtl8;
  p_f205d.sum_sum_va_cst_dtl9 := p_f205d.sum_slf_va_cst_dtl9 + p_f205d.sum_cmp_va_cst_dtl9;
  p_f205d.sum_sum_va_cst_dtl10 := p_f205d.sum_slf_va_cst_dtl10 + p_f205d.sum_cmp_va_cst_dtl10;
  p_f205d.sum_sum_va_cst_dtl11 := p_f205d.sum_slf_va_cst_dtl11 + p_f205d.sum_cmp_va_cst_dtl11;
  p_f205d.sum_sum_va_cst_dtl12 := p_f205d.sum_slf_va_cst_dtl12 + p_f205d.sum_cmp_va_cst_dtl12;
  p_f205d.sum_sum_va_cst_dtl13 := p_f205d.sum_slf_va_cst_dtl13 + p_f205d.sum_cmp_va_cst_dtl13;
  p_f205d.sum_sum_va_cst_dtl14 := p_f205d.sum_slf_va_cst_dtl14 + p_f205d.sum_cmp_va_cst_dtl14;
  p_f205d.sum_sum_va_cst_dtl15 := p_f205d.sum_slf_va_cst_dtl15 + p_f205d.sum_cmp_va_cst_dtl15;
  p_f205d.sum_sum_va_cst_dtl16 := p_f205d.sum_slf_va_cst_dtl16 + p_f205d.sum_cmp_va_cst_dtl16;
  p_f205d.sum_sum_va_cst_dtl17 := p_f205d.sum_slf_va_cst_dtl17 + p_f205d.sum_cmp_va_cst_dtl17;
  p_f205d.sum_sum_va_cst_dtl18 := p_f205d.sum_slf_va_cst_dtl18 + p_f205d.sum_cmp_va_cst_dtl18;
  p_f205d.sum_sum_va_cst_dtl19 := p_f205d.sum_slf_va_cst_dtl19 + p_f205d.sum_cmp_va_cst_dtl19;
  p_f205d.sum_sum_va_cst_dtl20 := p_f205d.sum_slf_va_cst_dtl20 + p_f205d.sum_cmp_va_cst_dtl20;
  p_f205d.sum_sum_va_cst_dtl21 := p_f205d.sum_slf_va_cst_dtl21 + p_f205d.sum_cmp_va_cst_dtl21;
  p_f205d.sum_sum_va_cst_dtl22 := p_f205d.sum_slf_va_cst_dtl22 + p_f205d.sum_cmp_va_cst_dtl22;
  p_f205d.sum_sum_va_cst_dtl23 := p_f205d.sum_slf_va_cst_dtl23 + p_f205d.sum_cmp_va_cst_dtl23;
  p_f205d.sum_sum_va_cst_dtl24 := p_f205d.sum_slf_va_cst_dtl24 + p_f205d.sum_cmp_va_cst_dtl24;
  p_f205d.sum_sum_va_cst_dtl25 := p_f205d.sum_slf_va_cst_dtl25 + p_f205d.sum_cmp_va_cst_dtl25;
  p_f205d.sum_sum_va_cst_dtl26 := p_f205d.sum_slf_va_cst_dtl26 + p_f205d.sum_cmp_va_cst_dtl26;
  p_f205d.sum_sum_va_cst_dtl27 := p_f205d.sum_slf_va_cst_dtl27 + p_f205d.sum_cmp_va_cst_dtl27;
  p_f205d.sum_sum_va_cst_dtl28 := p_f205d.sum_slf_va_cst_dtl28 + p_f205d.sum_cmp_va_cst_dtl28;
  p_f205d.sum_sum_va_cst_dtl29 := p_f205d.sum_slf_va_cst_dtl29 + p_f205d.sum_cmp_va_cst_dtl29;

  p_f205d.sum_sum_va_cst_dtl30 := p_f205d.sum_sum_va_cst_dtl1 +
      p_f205d.sum_sum_va_cst_dtl2 + p_f205d.sum_sum_va_cst_dtl3 +
      p_f205d.sum_sum_va_cst_dtl4 + p_f205d.sum_sum_va_cst_dtl5 +
      p_f205d.sum_sum_va_cst_dtl6 + p_f205d.sum_sum_va_cst_dtl7 +
      p_f205d.sum_sum_va_cst_dtl8 + p_f205d.sum_sum_va_cst_dtl9 +
      p_f205d.sum_sum_va_cst_dtl10 + p_f205d.sum_sum_va_cst_dtl11 +
      p_f205d.sum_sum_va_cst_dtl12 + p_f205d.sum_sum_va_cst_dtl13 +
      p_f205d.sum_sum_va_cst_dtl14 + p_f205d.sum_sum_va_cst_dtl15 +
      p_f205d.sum_sum_va_cst_dtl16 + p_f205d.sum_sum_va_cst_dtl17 +
      p_f205d.sum_sum_va_cst_dtl18 + p_f205d.sum_sum_va_cst_dtl19 +
      p_f205d.sum_sum_va_cst_dtl20 + p_f205d.sum_sum_va_cst_dtl21 +
      p_f205d.sum_sum_va_cst_dtl22 + p_f205d.sum_sum_va_cst_dtl23 +
      p_f205d.sum_sum_va_cst_dtl24 + p_f205d.sum_sum_va_cst_dtl25 +
      p_f205d.sum_sum_va_cst_dtl26 + p_f205d.sum_sum_va_cst_dtl27 +
      p_f205d.sum_sum_va_cst_dtl28 + p_f205d.sum_sum_va_cst_dtl29;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_sumup_f205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報] 追加
  概要   : 処理対象年月の [実績原価積上情報] を１レコード追加する。
  名前   : pr_add_f204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f204d : IN  [実績原価積上情報]作業用レコード
*******************************************************************************/
PROCEDURE pr_add_f204d(p_f204d IN c_f204d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f204d';

  -- [実績原価積上情報] に１レコード追加
  INSERT
    INTO c_f204d (
         ccn,
         item,
         revision,
         mas_loc,
         year_month,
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
         p_f204d.ccn,
         p_f204d.item,
         p_f204d.revision,
         p_f204d.mas_loc,
         p_f204d.year_month,
         p_f204d.self_va_cost1,
         p_f204d.self_va_cost2,
         p_f204d.self_va_cost3,
         p_f204d.self_va_cost4,
         p_f204d.self_va_cost5,
         p_f204d.self_va_cost6,
         p_f204d.self_va_cost7,
         p_f204d.self_va_cost8,
         p_f204d.self_va_cost9,
         p_f204d.self_va_cost10,
         p_f204d.self_va_cost11,
         p_f204d.self_va_cost12,
         p_f204d.self_va_cost13,
         p_f204d.self_va_cost14,
         p_f204d.self_va_cost15,
         p_f204d.self_va_cost16,
         p_f204d.self_va_cost17,
         p_f204d.self_va_cost18,
         p_f204d.self_va_cost19,
         p_f204d.self_va_cost20,
         p_f204d.comp_va_cost1,
         p_f204d.comp_va_cost2,
         p_f204d.comp_va_cost3,
         p_f204d.comp_va_cost4,
         p_f204d.comp_va_cost5,
         p_f204d.comp_va_cost6,
         p_f204d.comp_va_cost7,
         p_f204d.comp_va_cost8,
         p_f204d.comp_va_cost9,
         p_f204d.comp_va_cost10,
         p_f204d.comp_va_cost11,
         p_f204d.comp_va_cost12,
         p_f204d.comp_va_cost13,
         p_f204d.comp_va_cost14,
         p_f204d.comp_va_cost15,
         p_f204d.comp_va_cost16,
         p_f204d.comp_va_cost17,
         p_f204d.comp_va_cost18,
         p_f204d.comp_va_cost19,
         p_f204d.comp_va_cost20,
         p_f204d.sum_va_cost1,
         p_f204d.sum_va_cost2,
         p_f204d.sum_va_cost3,
         p_f204d.sum_va_cost4,
         p_f204d.sum_va_cost5,
         p_f204d.sum_va_cost6,
         p_f204d.sum_va_cost7,
         p_f204d.sum_va_cost8,
         p_f204d.sum_va_cost9,
         p_f204d.sum_va_cost10,
         p_f204d.sum_va_cost11,
         p_f204d.sum_va_cost12,
         p_f204d.sum_va_cost13,
         p_f204d.sum_va_cost14,
         p_f204d.sum_va_cost15,
         p_f204d.sum_va_cost16,
         p_f204d.sum_va_cost17,
         p_f204d.sum_va_cost18,
         p_f204d.sum_va_cost19,
         p_f204d.sum_va_cost20,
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

END pr_add_f204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [実績原価積上情報（内訳）] 追加
  概要   : 処理対象年月の [実績原価積上情報（内訳）] を１レコード追加する。
  名前   : pr_add_f205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f205d : IN  [実績原価積上情報（内訳）]作業用レコード
*******************************************************************************/
PROCEDURE pr_add_f205d(p_f205d IN c_f205d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f205d';

  -- [実績原価積上情報（内訳）] に１レコード追加
  INSERT
    INTO c_f205d (
         ccn,
         item,
         revision,
         mas_loc,
         year_month,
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
         p_f205d.ccn,
         p_f205d.item,
         p_f205d.revision,
         p_f205d.mas_loc,
         p_f205d.year_month,
         p_f205d.mkt_slf_va_cst_dtl1,
         p_f205d.mkt_slf_va_cst_dtl2,
         p_f205d.mkt_slf_va_cst_dtl3,
         p_f205d.mkt_slf_va_cst_dtl4,
         p_f205d.mkt_slf_va_cst_dtl5,
         p_f205d.mkt_slf_va_cst_dtl6,
         p_f205d.mkt_slf_va_cst_dtl7,
         p_f205d.mkt_slf_va_cst_dtl8,
         p_f205d.mkt_slf_va_cst_dtl9,
         p_f205d.mkt_slf_va_cst_dtl10,
         p_f205d.mkt_slf_va_cst_dtl11,
         p_f205d.mkt_slf_va_cst_dtl12,
         p_f205d.mkt_slf_va_cst_dtl13,
         p_f205d.mkt_slf_va_cst_dtl14,
         p_f205d.mkt_slf_va_cst_dtl15,
         p_f205d.mkt_slf_va_cst_dtl16,
         p_f205d.mkt_slf_va_cst_dtl17,
         p_f205d.mkt_slf_va_cst_dtl18,
         p_f205d.mkt_slf_va_cst_dtl19,
         p_f205d.mkt_slf_va_cst_dtl20,
         p_f205d.mkt_slf_va_cst_dtl21,
         p_f205d.mkt_slf_va_cst_dtl22,
         p_f205d.mkt_slf_va_cst_dtl23,
         p_f205d.mkt_slf_va_cst_dtl24,
         p_f205d.mkt_slf_va_cst_dtl25,
         p_f205d.mkt_slf_va_cst_dtl26,
         p_f205d.mkt_slf_va_cst_dtl27,
         p_f205d.mkt_slf_va_cst_dtl28,
         p_f205d.mkt_slf_va_cst_dtl29,
         p_f205d.mkt_slf_va_cst_dtl30,
         p_f205d.mkt_cmp_va_cst_dtl1,
         p_f205d.mkt_cmp_va_cst_dtl2,
         p_f205d.mkt_cmp_va_cst_dtl3,
         p_f205d.mkt_cmp_va_cst_dtl4,
         p_f205d.mkt_cmp_va_cst_dtl5,
         p_f205d.mkt_cmp_va_cst_dtl6,
         p_f205d.mkt_cmp_va_cst_dtl7,
         p_f205d.mkt_cmp_va_cst_dtl8,
         p_f205d.mkt_cmp_va_cst_dtl9,
         p_f205d.mkt_cmp_va_cst_dtl10,
         p_f205d.mkt_cmp_va_cst_dtl11,
         p_f205d.mkt_cmp_va_cst_dtl12,
         p_f205d.mkt_cmp_va_cst_dtl13,
         p_f205d.mkt_cmp_va_cst_dtl14,
         p_f205d.mkt_cmp_va_cst_dtl15,
         p_f205d.mkt_cmp_va_cst_dtl16,
         p_f205d.mkt_cmp_va_cst_dtl17,
         p_f205d.mkt_cmp_va_cst_dtl18,
         p_f205d.mkt_cmp_va_cst_dtl19,
         p_f205d.mkt_cmp_va_cst_dtl20,
         p_f205d.mkt_cmp_va_cst_dtl21,
         p_f205d.mkt_cmp_va_cst_dtl22,
         p_f205d.mkt_cmp_va_cst_dtl23,
         p_f205d.mkt_cmp_va_cst_dtl24,
         p_f205d.mkt_cmp_va_cst_dtl25,
         p_f205d.mkt_cmp_va_cst_dtl26,
         p_f205d.mkt_cmp_va_cst_dtl27,
         p_f205d.mkt_cmp_va_cst_dtl28,
         p_f205d.mkt_cmp_va_cst_dtl29,
         p_f205d.mkt_cmp_va_cst_dtl30,
         p_f205d.mkt_sum_va_cst_dtl1,
         p_f205d.mkt_sum_va_cst_dtl2,
         p_f205d.mkt_sum_va_cst_dtl3,
         p_f205d.mkt_sum_va_cst_dtl4,
         p_f205d.mkt_sum_va_cst_dtl5,
         p_f205d.mkt_sum_va_cst_dtl6,
         p_f205d.mkt_sum_va_cst_dtl7,
         p_f205d.mkt_sum_va_cst_dtl8,
         p_f205d.mkt_sum_va_cst_dtl9,
         p_f205d.mkt_sum_va_cst_dtl10,
         p_f205d.mkt_sum_va_cst_dtl11,
         p_f205d.mkt_sum_va_cst_dtl12,
         p_f205d.mkt_sum_va_cst_dtl13,
         p_f205d.mkt_sum_va_cst_dtl14,
         p_f205d.mkt_sum_va_cst_dtl15,
         p_f205d.mkt_sum_va_cst_dtl16,
         p_f205d.mkt_sum_va_cst_dtl17,
         p_f205d.mkt_sum_va_cst_dtl18,
         p_f205d.mkt_sum_va_cst_dtl19,
         p_f205d.mkt_sum_va_cst_dtl20,
         p_f205d.mkt_sum_va_cst_dtl21,
         p_f205d.mkt_sum_va_cst_dtl22,
         p_f205d.mkt_sum_va_cst_dtl23,
         p_f205d.mkt_sum_va_cst_dtl24,
         p_f205d.mkt_sum_va_cst_dtl25,
         p_f205d.mkt_sum_va_cst_dtl26,
         p_f205d.mkt_sum_va_cst_dtl27,
         p_f205d.mkt_sum_va_cst_dtl28,
         p_f205d.mkt_sum_va_cst_dtl29,
         p_f205d.mkt_sum_va_cst_dtl30,
         p_f205d.dsc_slf_va_cst_dtl1,
         p_f205d.dsc_slf_va_cst_dtl2,
         p_f205d.dsc_slf_va_cst_dtl3,
         p_f205d.dsc_slf_va_cst_dtl4,
         p_f205d.dsc_slf_va_cst_dtl5,
         p_f205d.dsc_slf_va_cst_dtl6,
         p_f205d.dsc_slf_va_cst_dtl7,
         p_f205d.dsc_slf_va_cst_dtl8,
         p_f205d.dsc_slf_va_cst_dtl9,
         p_f205d.dsc_slf_va_cst_dtl10,
         p_f205d.dsc_slf_va_cst_dtl11,
         p_f205d.dsc_slf_va_cst_dtl12,
         p_f205d.dsc_slf_va_cst_dtl13,
         p_f205d.dsc_slf_va_cst_dtl14,
         p_f205d.dsc_slf_va_cst_dtl15,
         p_f205d.dsc_slf_va_cst_dtl16,
         p_f205d.dsc_slf_va_cst_dtl17,
         p_f205d.dsc_slf_va_cst_dtl18,
         p_f205d.dsc_slf_va_cst_dtl19,
         p_f205d.dsc_slf_va_cst_dtl20,
         p_f205d.dsc_slf_va_cst_dtl21,
         p_f205d.dsc_slf_va_cst_dtl22,
         p_f205d.dsc_slf_va_cst_dtl23,
         p_f205d.dsc_slf_va_cst_dtl24,
         p_f205d.dsc_slf_va_cst_dtl25,
         p_f205d.dsc_slf_va_cst_dtl26,
         p_f205d.dsc_slf_va_cst_dtl27,
         p_f205d.dsc_slf_va_cst_dtl28,
         p_f205d.dsc_slf_va_cst_dtl29,
         p_f205d.dsc_slf_va_cst_dtl30,
         p_f205d.dsc_cmp_va_cst_dtl1,
         p_f205d.dsc_cmp_va_cst_dtl2,
         p_f205d.dsc_cmp_va_cst_dtl3,
         p_f205d.dsc_cmp_va_cst_dtl4,
         p_f205d.dsc_cmp_va_cst_dtl5,
         p_f205d.dsc_cmp_va_cst_dtl6,
         p_f205d.dsc_cmp_va_cst_dtl7,
         p_f205d.dsc_cmp_va_cst_dtl8,
         p_f205d.dsc_cmp_va_cst_dtl9,
         p_f205d.dsc_cmp_va_cst_dtl10,
         p_f205d.dsc_cmp_va_cst_dtl11,
         p_f205d.dsc_cmp_va_cst_dtl12,
         p_f205d.dsc_cmp_va_cst_dtl13,
         p_f205d.dsc_cmp_va_cst_dtl14,
         p_f205d.dsc_cmp_va_cst_dtl15,
         p_f205d.dsc_cmp_va_cst_dtl16,
         p_f205d.dsc_cmp_va_cst_dtl17,
         p_f205d.dsc_cmp_va_cst_dtl18,
         p_f205d.dsc_cmp_va_cst_dtl19,
         p_f205d.dsc_cmp_va_cst_dtl20,
         p_f205d.dsc_cmp_va_cst_dtl21,
         p_f205d.dsc_cmp_va_cst_dtl22,
         p_f205d.dsc_cmp_va_cst_dtl23,
         p_f205d.dsc_cmp_va_cst_dtl24,
         p_f205d.dsc_cmp_va_cst_dtl25,
         p_f205d.dsc_cmp_va_cst_dtl26,
         p_f205d.dsc_cmp_va_cst_dtl27,
         p_f205d.dsc_cmp_va_cst_dtl28,
         p_f205d.dsc_cmp_va_cst_dtl29,
         p_f205d.dsc_cmp_va_cst_dtl30,
         p_f205d.dsc_sum_va_cst_dtl1,
         p_f205d.dsc_sum_va_cst_dtl2,
         p_f205d.dsc_sum_va_cst_dtl3,
         p_f205d.dsc_sum_va_cst_dtl4,
         p_f205d.dsc_sum_va_cst_dtl5,
         p_f205d.dsc_sum_va_cst_dtl6,
         p_f205d.dsc_sum_va_cst_dtl7,
         p_f205d.dsc_sum_va_cst_dtl8,
         p_f205d.dsc_sum_va_cst_dtl9,
         p_f205d.dsc_sum_va_cst_dtl10,
         p_f205d.dsc_sum_va_cst_dtl11,
         p_f205d.dsc_sum_va_cst_dtl12,
         p_f205d.dsc_sum_va_cst_dtl13,
         p_f205d.dsc_sum_va_cst_dtl14,
         p_f205d.dsc_sum_va_cst_dtl15,
         p_f205d.dsc_sum_va_cst_dtl16,
         p_f205d.dsc_sum_va_cst_dtl17,
         p_f205d.dsc_sum_va_cst_dtl18,
         p_f205d.dsc_sum_va_cst_dtl19,
         p_f205d.dsc_sum_va_cst_dtl20,
         p_f205d.dsc_sum_va_cst_dtl21,
         p_f205d.dsc_sum_va_cst_dtl22,
         p_f205d.dsc_sum_va_cst_dtl23,
         p_f205d.dsc_sum_va_cst_dtl24,
         p_f205d.dsc_sum_va_cst_dtl25,
         p_f205d.dsc_sum_va_cst_dtl26,
         p_f205d.dsc_sum_va_cst_dtl27,
         p_f205d.dsc_sum_va_cst_dtl28,
         p_f205d.dsc_sum_va_cst_dtl29,
         p_f205d.dsc_sum_va_cst_dtl30,
         p_f205d.sum_slf_va_cst_dtl1,
         p_f205d.sum_slf_va_cst_dtl2,
         p_f205d.sum_slf_va_cst_dtl3,
         p_f205d.sum_slf_va_cst_dtl4,
         p_f205d.sum_slf_va_cst_dtl5,
         p_f205d.sum_slf_va_cst_dtl6,
         p_f205d.sum_slf_va_cst_dtl7,
         p_f205d.sum_slf_va_cst_dtl8,
         p_f205d.sum_slf_va_cst_dtl9,
         p_f205d.sum_slf_va_cst_dtl10,
         p_f205d.sum_slf_va_cst_dtl11,
         p_f205d.sum_slf_va_cst_dtl12,
         p_f205d.sum_slf_va_cst_dtl13,
         p_f205d.sum_slf_va_cst_dtl14,
         p_f205d.sum_slf_va_cst_dtl15,
         p_f205d.sum_slf_va_cst_dtl16,
         p_f205d.sum_slf_va_cst_dtl17,
         p_f205d.sum_slf_va_cst_dtl18,
         p_f205d.sum_slf_va_cst_dtl19,
         p_f205d.sum_slf_va_cst_dtl20,
         p_f205d.sum_slf_va_cst_dtl21,
         p_f205d.sum_slf_va_cst_dtl22,
         p_f205d.sum_slf_va_cst_dtl23,
         p_f205d.sum_slf_va_cst_dtl24,
         p_f205d.sum_slf_va_cst_dtl25,
         p_f205d.sum_slf_va_cst_dtl26,
         p_f205d.sum_slf_va_cst_dtl27,
         p_f205d.sum_slf_va_cst_dtl28,
         p_f205d.sum_slf_va_cst_dtl29,
         p_f205d.sum_slf_va_cst_dtl30,
         p_f205d.sum_cmp_va_cst_dtl1,
         p_f205d.sum_cmp_va_cst_dtl2,
         p_f205d.sum_cmp_va_cst_dtl3,
         p_f205d.sum_cmp_va_cst_dtl4,
         p_f205d.sum_cmp_va_cst_dtl5,
         p_f205d.sum_cmp_va_cst_dtl6,
         p_f205d.sum_cmp_va_cst_dtl7,
         p_f205d.sum_cmp_va_cst_dtl8,
         p_f205d.sum_cmp_va_cst_dtl9,
         p_f205d.sum_cmp_va_cst_dtl10,
         p_f205d.sum_cmp_va_cst_dtl11,
         p_f205d.sum_cmp_va_cst_dtl12,
         p_f205d.sum_cmp_va_cst_dtl13,
         p_f205d.sum_cmp_va_cst_dtl14,
         p_f205d.sum_cmp_va_cst_dtl15,
         p_f205d.sum_cmp_va_cst_dtl16,
         p_f205d.sum_cmp_va_cst_dtl17,
         p_f205d.sum_cmp_va_cst_dtl18,
         p_f205d.sum_cmp_va_cst_dtl19,
         p_f205d.sum_cmp_va_cst_dtl20,
         p_f205d.sum_cmp_va_cst_dtl21,
         p_f205d.sum_cmp_va_cst_dtl22,
         p_f205d.sum_cmp_va_cst_dtl23,
         p_f205d.sum_cmp_va_cst_dtl24,
         p_f205d.sum_cmp_va_cst_dtl25,
         p_f205d.sum_cmp_va_cst_dtl26,
         p_f205d.sum_cmp_va_cst_dtl27,
         p_f205d.sum_cmp_va_cst_dtl28,
         p_f205d.sum_cmp_va_cst_dtl29,
         p_f205d.sum_cmp_va_cst_dtl30,
         p_f205d.sum_sum_va_cst_dtl1,
         p_f205d.sum_sum_va_cst_dtl2,
         p_f205d.sum_sum_va_cst_dtl3,
         p_f205d.sum_sum_va_cst_dtl4,
         p_f205d.sum_sum_va_cst_dtl5,
         p_f205d.sum_sum_va_cst_dtl6,
         p_f205d.sum_sum_va_cst_dtl7,
         p_f205d.sum_sum_va_cst_dtl8,
         p_f205d.sum_sum_va_cst_dtl9,
         p_f205d.sum_sum_va_cst_dtl10,
         p_f205d.sum_sum_va_cst_dtl11,
         p_f205d.sum_sum_va_cst_dtl12,
         p_f205d.sum_sum_va_cst_dtl13,
         p_f205d.sum_sum_va_cst_dtl14,
         p_f205d.sum_sum_va_cst_dtl15,
         p_f205d.sum_sum_va_cst_dtl16,
         p_f205d.sum_sum_va_cst_dtl17,
         p_f205d.sum_sum_va_cst_dtl18,
         p_f205d.sum_sum_va_cst_dtl19,
         p_f205d.sum_sum_va_cst_dtl20,
         p_f205d.sum_sum_va_cst_dtl21,
         p_f205d.sum_sum_va_cst_dtl22,
         p_f205d.sum_sum_va_cst_dtl23,
         p_f205d.sum_sum_va_cst_dtl24,
         p_f205d.sum_sum_va_cst_dtl25,
         p_f205d.sum_sum_va_cst_dtl26,
         p_f205d.sum_sum_va_cst_dtl27,
         p_f205d.sum_sum_va_cst_dtl28,
         p_f205d.sum_sum_va_cst_dtl29,
         p_f205d.sum_sum_va_cst_dtl30,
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

END pr_add_f205d;

END C_F0903Q;
/
