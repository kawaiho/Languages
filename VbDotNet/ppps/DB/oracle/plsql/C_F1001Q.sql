CREATE OR REPLACE PACKAGE GLOVIA.C_F1001Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 経理用収支集計バッチ
  概要   : 原価連携仕掛品収支および原価連携材料収支データから、処理対象月の
           各種生産数量、投入数量等々を取得し、品目単位に経理用仕掛品収支
           および経理用材料収支の金額を算出する。
  名前   : C_F1001Q
  履歴   :
    2014-03-05  FW)ISHIGURO  新規作成  V1.001
    2014-04-01  FW)ISHIGURO  修正      V1.002
     － 外部呼出し口をFUNCTIONとし、正常時にゼロを、異常時に100を返すように変更
    2014-04-15  FW)ISHIGURO  修正      V1.003
     － [標準原価積上情報]が存在しなかった場合は、原価をゼロとして処理する。
    2014-05-15  FW)ISHIGURO  修正      V1.004
     1) [経理用仕掛品収支]または[経理用材料収支]の追加で桁溢れの例外が発生した
        場合には、キー情報をログ出力する。
     2) 処理順序（検索カーソルのORDER BY句）を設定する。
    2014-05-27  FW)ISHIGURO  修正      V1.005
     － 処理順序（検索カーソルのORDER BY句）を製造が提示する仕様に変更する。
    2014-07-22  FW)ISHIGURO  修正      V1.006
     － オンライン呼出し口（fn_f1001q_online_main）を追加
    2014-07-24  FW)YONEYAMA  修正      V1.007
     － オンライン呼出し口（fn_f1001q_online_main）をプロシジャに変更
        （名称もfn_をpr_に変更する。2014-07-28再修正）
    2014-09-30  FW)ISHIGURO  修正      V1.008
     － 数量、単価を小数点以下4桁まで有効となるように修正する。
    2014-10-01  FW)ISHIGURO  修正      V1.009
     － ロス率を％からppmに変更する。
    2014-12-14  FW)MAKITA  修正      V1.010
     － キー項目に工程コード追加。
        単価を小数点以下7桁まで有効となるように修正する。
    2015-07-07 FW)SHIMIZU    修正      V1.011
     － 処理年月（末日）が原価設定日以上の場合はPRVの値を使うように修正する。

*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_f1001q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_year_month        IN  VARCHAR2 DEFAULT NULL,
    p_budget_group      IN  VARCHAR2 DEFAULT NULL)
    RETURN NUMBER;

  -- オンライン呼出し口（成功時のCOMMITなし。ただし、ログは出力）
  -- 2014-07-24 fw)yoneyama mod-start v1.007
--FUNCTION fn_f1001q_online_main(
--  p_jobcode           IN  VARCHAR2,
--  p_execute_datetime  IN  VARCHAR2,
--  p_log_directory     IN  VARCHAR2,
--  p_ccn               IN  VARCHAR2,
--  p_year_month        IN  VARCHAR2 DEFAULT NULL,
--  p_budget_group      IN  VARCHAR2 DEFAULT NULL)
--  RETURN NUMBER;
  PROCEDURE pr_f1001q_online_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_year_month        IN  VARCHAR2 DEFAULT NULL,
    p_budget_group      IN  VARCHAR2 DEFAULT NULL,
    p_ret_code          OUT NUMBER);
  -- 2014-07-24 fw)yoneyama mod-end

END C_F1001Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1001Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1001Q';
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
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC: 全社
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_prv            CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：前期
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  ---------------------------
  -- グローバルカーソル定義
  ---------------------------

  -- 原価連携仕掛品収支検索カーソル
  CURSOR cu_e218d_xa (
    x_ccn           c_f206d.ccn%TYPE,
    x_year_month    c_f206d.year_month%TYPE,
    x_budget_group  c_f206d.budget_group%TYPE,
    x_prev_month    c_f206d.year_month%TYPE)
  IS
    SELECT x_ccn AS ccn,
           e.ym AS year_month,
           e.budget_group,
           -- 2014-12-15 cr)makita add-start v1.010
           e.function_,
           -- 2014-12-15 cr)makita add-end v1.010
           e.item,
           e.revision,
           e.fiscal_year,
           e.budget_group_name,
           e.mas_loc,
           e.mas_loc_description AS mloc_desc,
           e.zone_cd,
           e.zone_name,
           e.item_description,
           e.popular_name,
           -- 2014-09-30 cr)ishiguro mod-start v1.008
--         ROUND(e.lastmon_stock_qty + 0.0004, 3) AS lastmon_stock_qty,
--         ROUND(e.total_prod_qty + 0.0004, 3) AS total_prod_qty,
--         ROUND(e.acceptance_qty + 0.0004, 3) AS acceptance_qty,
--         ROUND(e.quality_loss_qty + 0.0004, 3) AS quality_loss_qty,
--         ROUND(e.function_loss_qty + 0.0004, 3) AS function_loss_qty,
--         ROUND(e.defect_qty + 0.0004, 3) AS defect_qty,
--         ROUND(e.trans_issue_qty + 0.0004, 3) AS trans_issue_qty,
--         ROUND(e.move_issue_qty + 0.0004, 3) AS move_issue_qty,
--         ROUND(e.delivery_qty + 0.0004, 3) AS delivery_qty,
--         ROUND(e.consumption + 0.0004, 3) AS consumption,
--         ROUND(e.good_prod_qty + 0.0004, 3) AS good_prod_qty,
--         ROUND(e.theory_stock_qty + 0.0004, 3) AS theory_stock_qty,
--         ROUND(e.reserve_stock_qty + 0.0004, 3) AS reserve_stock_qty,
--         ROUND(e.good_stock_qty + 0.0004, 3) AS good_stock_qty,
           e.lastmon_stock_qty,
           e.total_prod_qty,
           e.acceptance_qty,
           e.quality_loss_qty,
           e.function_loss_qty,
           e.defect_qty,
           e.trans_issue_qty,
           e.move_issue_qty,
           e.delivery_qty,
           e.consumption,
           e.good_prod_qty,
           e.theory_stock_qty,
           e.reserve_stock_qty,
           e.good_stock_qty,
           -- 2014-09-30 cr)ishiguro mod-end
           e.disp_order,
           i.hpl AS battery_type,
           j.buy_um AS um,
           C_X9110Q.fn_get_inv_um_scalar(j.stock_um, j.buy_um, -1) AS um_scalar,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost1, 0)
           ELSE
             NVL(f.sum_va_cost1, 0)
           END AS std_direct_mat_cost,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost4, 0)
           ELSE
             NVL(f.sum_va_cost4, 0)
           END AS std_direct_lab_cost,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost20, 0)
           ELSE
             NVL(f.sum_va_cost20, 0)
           END AS std_cost,
           NVL(g.sum_va_cost1, 0) AS act_direct_mat_cost,
           NVL(g.sum_va_cost4, 0) AS act_direct_lab_cost,
           NVL(g.sum_va_cost20, 0) AS act_cost,
           h.std_cost AS prv_std_cost
      FROM c_e218d e
     INNER JOIN item i
        ON i.item     = e.item
       AND i.revision = e.revision
     INNER JOIN item_ccn j
        ON j.ccn      = e.ccn
       AND j.item     = e.item
       AND j.revision = e.revision
      LEFT JOIN c_f103d f
        ON f.ccn      = e.ccn
       AND f.bcr_type = c_bcr_type_std
       AND f.item     = e.item
       AND f.revision = e.revision
       AND f.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f103d fp
        ON fp.ccn      = e.ccn
       AND fp.bcr_type = c_bcr_type_prv
       AND fp.item     = e.item
       AND fp.revision = e.revision
       AND fp.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f204d g
        ON g.ccn        = e.ccn
       AND g.item       = e.item
       AND g.revision   = e.revision
       AND g.mas_loc    = c_mas_loc_all
       AND g.year_month = x_year_month
      LEFT JOIN c_f206d h
        ON h.ccn          = e.ccn
       AND h.year_month   = x_prev_month
       AND h.budget_group = e.budget_group
       AND h.function_    = e.function_
       AND h.item         = e.item
       AND h.revision     = e.revision
     WHERE e.ccn          = x_ccn
       AND e.ym           = x_year_month
       AND e.budget_group = NVL(x_budget_group, e.budget_group)
     ORDER BY e.budget_group ASC,
              -- 2014-05-27 fw)ishiguro mod-start v1.005
              e.disp_order ASC;
              -- 2014-05-27 fw)ishiguro mod-end

  -- 原価連携材料収支検索カーソル
  CURSOR cu_e219d_xa (
    x_ccn           c_f207d.ccn%TYPE,
    x_year_month    c_f207d.year_month%TYPE,
    x_budget_group  c_f207d.budget_group%TYPE,
    x_prev_month    c_f207d.year_month%TYPE)
  IS
    SELECT x_ccn AS ccn,
           e.ym AS year_month,
           e.budget_group,
           e.item,
           e.revision,
           e.fiscal_year,
           e.budget_group_name,
           e.mas_loc,
           e.mas_loc_description AS mloc_desc,
           e.zone_cd,
           e.zone_name,
           e.item_description,
           e.popular_name,
           -- 2014-09-30 cr)ishiguro mod-start v1.008
--         ROUND(e.lastmon_stock_qty + 0.0004, 3) AS lastmon_stock_qty,
--         ROUND(e.total_prod_qty + 0.0004, 3) AS total_prod_qty,
--         ROUND(e.acceptance_qty + 0.0004, 3) AS acceptance_qty,
--         ROUND(e.quality_loss_qty + 0.0004, 3) AS quality_loss_qty,
--         ROUND(e.function_loss_qty + 0.0004, 3) AS function_loss_qty,
--         ROUND(e.defect_qty + 0.0004, 3) AS defect_qty,
--         ROUND(e.trans_issue_qty + 0.0004, 3) AS trans_issue_qty,
--         ROUND(e.move_issue_qty + 0.0004, 3) AS move_issue_qty,
--         ROUND(e.delivery_qty + 0.0004, 3) AS delivery_qty,
--         ROUND(e.consumption + 0.0004, 3) AS consumption,
--         ROUND(e.theory_stock_qty + 0.0004, 3) AS theory_stock_qty,
--         ROUND(e.reserve_stock_qty + 0.0004, 3) AS reserve_stock_qty,
--         ROUND(e.good_stock_qty + 0.0004, 3) AS good_stock_qty,
           e.lastmon_stock_qty,
           e.total_prod_qty,
           e.acceptance_qty,
           e.quality_loss_qty,
           e.function_loss_qty,
           e.defect_qty,
           e.trans_issue_qty,
           e.move_issue_qty,
           e.delivery_qty,
           e.consumption,
           e.theory_stock_qty,
           e.reserve_stock_qty,
           e.good_stock_qty,
           -- 2014-09-30 cr)ishiguro mod-end
           e.disp_order,
           i.hpl AS battery_type,
           j.buy_um AS um,
           C_X9110Q.fn_get_inv_um_scalar(j.stock_um, j.buy_um, -1) AS um_scalar,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost1, 0)
           ELSE
             NVL(f.sum_va_cost1, 0)
           END AS std_direct_mat_cost,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost4, 0)
           ELSE
             NVL(f.sum_va_cost4, 0)
           END AS std_direct_lab_cost,
           CASE WHEN f.cost_asof IS NOT NULL AND LAST_DAY(TO_DATE(x_year_month, 'YYYYMM')) < f.cost_asof THEN
             NVL(fp.sum_va_cost20, 0)
           ELSE
             NVL(f.sum_va_cost20, 0)
           END AS std_cost,
           NVL(g.sum_va_cost1, 0) AS act_direct_mat_cost,
           NVL(g.sum_va_cost4, 0) AS act_direct_lab_cost,
           NVL(g.sum_va_cost20, 0) AS act_cost,
           h.std_cost AS prv_std_cost
      FROM c_e219d e
     INNER JOIN item i
        ON i.item     = e.item
       AND i.revision = e.revision
     INNER JOIN item_ccn j
        ON j.ccn      = e.ccn
       AND j.item     = e.item
       AND j.revision = e.revision
      LEFT JOIN c_f103d f
        ON f.ccn      = e.ccn
       AND f.bcr_type = c_bcr_type_std
       AND f.item     = e.item
       AND f.revision = e.revision
       AND f.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f103d fp
        ON fp.ccn      = e.ccn
       AND fp.bcr_type = c_bcr_type_prv
       AND fp.item     = e.item
       AND fp.revision = e.revision
       AND fp.bcr_alt  = c_glovia_null_string
      LEFT JOIN c_f204d g
        ON g.ccn        = e.ccn
       AND g.item       = e.item
       AND g.revision   = e.revision
       AND g.mas_loc    = c_mas_loc_all
       AND g.year_month = x_year_month
      LEFT JOIN c_f207d h
        ON h.ccn          = e.ccn
       AND h.year_month   = x_prev_month
       AND h.budget_group = e.budget_group
       AND h.item         = e.item
       AND h.revision     = e.revision
     WHERE e.ccn          = x_ccn
       AND e.ym           = x_year_month
       AND e.budget_group = NVL(x_budget_group, e.budget_group)
     ORDER BY e.budget_group ASC,
              e.item ASC,
              e.revision ASC;

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);              -- ログファイル名
  g_buffer            VARCHAR2(1024);             -- 作業領域
  g_active_proc       CHAR(30);                   -- 実行中プロシジャ名
  g_key_budget_group  VARCHAR2(8) := NULL;        -- 追加処理中予算単位
  -- 2014-12-15 cr)makita add-start v1.010
  g_key_function_     VARCHAR2(8) := NULL;        -- 追加処理中工程
  -- 2014-12-15 cr)makita add-end v1.010
  g_key_item          VARCHAR2(30) := NULL;       -- 追加処理中品目
  g_key_revision      VARCHAR2(6) := NULL;        -- 追加処理中版数
  g_commit_mode       VARCHAR2(1) := 'Y';         -- COMMITモード（'Y'はCOMMITあり）

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（経理用仕掛品収支および経理用材料収支の金額算出）
  PROCEDURE pr_main(
    p_ccn           IN  VARCHAR2,
    p_year_month    IN  VARCHAR2,
    p_budget_group  IN  VARCHAR2,
    p_ret_code      OUT NUMBER);

  -- [経理用仕掛品収支]削除
  PROCEDURE pr_delete_f206d(
    p_ccn           IN  c_f206d.ccn%TYPE,
    p_year_month    IN  c_f206d.year_month%TYPE,
    p_budget_group  IN  c_f206d.budget_group%TYPE);

  -- [経理用材料収支]削除
  PROCEDURE pr_delete_f207d(
    p_ccn           IN  c_f207d.ccn%TYPE,
    p_year_month    IN  c_f207d.year_month%TYPE,
    p_budget_group  IN  c_f207d.budget_group%TYPE);

  -- [経理用仕掛品収支]追加
  PROCEDURE pr_add_f206d(p_e218d_xa IN cu_e218d_xa%ROWTYPE);

  -- [原価連携仕掛品収支]更新
  PROCEDURE pr_upd_e218d(p_e218d_xa IN cu_e218d_xa%ROWTYPE);

  -- [経理用材料収支]追加
  PROCEDURE pr_add_f207d(p_e219d_xa IN cu_e219d_xa%ROWTYPE);

  -- [原価連携材料収支]更新
  PROCEDURE pr_upd_e219d(p_e219d_xa IN cu_e219d_xa%ROWTYPE);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1001q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM)（オプション。デフォールト値: NULL）
    p_budget_group     : IN  予算単位（オプション。デフォールト値: NULL）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_f1001q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_year_month        IN  VARCHAR2 DEFAULT NULL,
  p_budget_group      IN  VARCHAR2 DEFAULT NULL)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_f1001q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  IF p_year_month IS NOT NULL THEN
    g_buffer := g_buffer || ', 処理対象年月[' || p_year_month || ']';
  END IF;
  IF p_budget_group IS NOT NULL THEN
    g_buffer := g_buffer || ', 予算単位[' || p_budget_group || ']';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（経理用仕掛品収支および経理用材料収支の金額算出）
  pr_main(p_ccn, p_year_month, p_budget_group, v_ret_code);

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
      IF TRIM(g_key_budget_group) IS NOT NULL THEN
        -- 処理中キー情報が存在する場合、処理中キー情報ログを出力
        -- 2014-12-15 cr)makita mod-start v1.010
--      g_buffer := '【処理中キー情報】予算単位[' || g_key_budget_group || '], ' ||
        g_buffer := '【処理中キー情報】予算単位[' || g_key_budget_group || '], 工程コード[' || g_key_function_ || '], ' ||
        -- 2014-12-15 cr)makita mod-end v1.010
            '品番[' || g_key_item || '], 版数[' || g_key_revision || ']';
        c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      END IF;
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_f1001q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : オンライン呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。正常終了時にCOMMITしない。
  名前   : pr_f1001q_online_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM)（オプション。デフォールト値: NULL）
    p_budget_group     : IN  予算単位（オプション。デフォールト値: NULL）
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
-- 2014-07-24 fw)yoneyama mod-start v1.007
--FUNCTION fn_f1001q_online_main(
--  p_jobcode           IN  VARCHAR2,
--  p_execute_datetime  IN  VARCHAR2,
--  p_log_directory     IN  VARCHAR2,
--  p_ccn               IN  VARCHAR2,
--  p_year_month        IN  VARCHAR2 DEFAULT NULL,
--  p_budget_group      IN  VARCHAR2 DEFAULT NULL)
--  RETURN NUMBER
PROCEDURE pr_f1001q_online_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_year_month        IN  VARCHAR2 DEFAULT NULL,
  p_budget_group      IN  VARCHAR2 DEFAULT NULL,
  p_ret_code          OUT NUMBER)
-- 2014-07-24 fw)yoneyama mod-end
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_f1001q_online_main';

  -- COMMITモードをOFFに設定
  g_commit_mode := c_glovia_null_string;

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  IF p_year_month IS NOT NULL THEN
    g_buffer := g_buffer || ', 処理対象年月[' || p_year_month || ']';
  END IF;
  IF p_budget_group IS NOT NULL THEN
    g_buffer := g_buffer || ', 予算単位[' || p_budget_group || ']';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（経理用仕掛品収支および経理用材料収支の金額算出）
  pr_main(p_ccn, p_year_month, p_budget_group, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  -- 2014-07-24 fw)yoneyama mod-start v1.007
--RETURN v_ret_code;
  p_ret_code := v_ret_code;
  RETURN;
  -- 2014-07-24 fw)yoneyama mod-end

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      IF TRIM(g_key_budget_group) IS NOT NULL THEN
        -- 処理中キー情報が存在する場合、処理中キー情報ログを出力
        -- 2014-12-15 cr)makita mod-start v1.010
--      g_buffer := '【処理中キー情報】予算単位[' || g_key_budget_group || '], ' ||
        g_buffer := '【処理中キー情報】予算単位[' || g_key_budget_group || '], 工程コード[' || g_key_function_ || '], ' ||
        -- 2014-12-15 cr)makita mod-end v1.010
            '品番[' || g_key_item || '], 版数[' || g_key_revision || ']';
        c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      END IF;
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    -- 2014-07-24 fw)yoneyama mod-start v1.007
--  RETURN c_ret_code_error;
    p_ret_code := c_ret_code_error;
    RETURN;
    -- 2014-07-24 fw)yoneyama mod-end

END pr_f1001q_online_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 処理対象年月を決定し、原価連携仕掛品収支および原価連携材料収支から、
           処理対象年月の各種生産数量、投入数量等々を取得し、品目毎に
           経理用仕掛品収支および経理用材料収支の金額を算出する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_year_month   : IN  処理対象年月 (YYYYMM)
    p_budget_group : IN  予算単位
    p_ret_code     : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_ccn           IN  VARCHAR2,
  p_year_month    IN  VARCHAR2,
  p_budget_group  IN  VARCHAR2,
  p_ret_code      OUT NUMBER)
IS

  v_year_month        VARCHAR2(6);              -- 作業用処理対象年月 (YYYYMM)
  v_prev_month        VARCHAR2(6);              -- 作業用処理対象年月の前月 (YYYYMM)
  v_add_f206d_count   NUMBER(6);                -- [経理用仕掛品収支]追加件数
  v_add_f207d_count   NUMBER(6);                -- [経理用材料収支]追加件数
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

  -- 処理対象年月の前月を算出
  v_prev_month := TO_CHAR(ADD_MONTHS(TO_DATE(v_year_month, 'YYYYMM'), -1), 'YYYYMM');

  -- 処理対象年月の[経理用仕掛品収支]を削除
  pr_delete_f206d(p_ccn, v_year_month, p_budget_group);

  -- 処理対象年月の[経理用材料収支]を削除
  pr_delete_f207d(p_ccn, v_year_month, p_budget_group);

  -- 原価連携仕掛品収支を検索
  v_add_f206d_count := 0;
  FOR rec_e218d_xa IN cu_e218d_xa(p_ccn, v_year_month, p_budget_group, v_prev_month) LOOP

    g_key_budget_group := rec_e218d_xa.budget_group;
    -- 2014-12-15 cr)makita mod-start v1.010
    g_key_function_    := rec_e218d_xa.function_;
    -- 2014-12-15 cr)makita mod-end v1.010
    g_key_item         := rec_e218d_xa.item;
    g_key_revision     := rec_e218d_xa.revision;

    IF rec_e218d_xa.um_scalar = -1 THEN
      -- 単位換算係数エラーの場合

      -- 単位換算係数エラーログを出力
      g_buffer := '【エラー情報】[E0047] 単位変換が定義されていません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;

    END IF;

    -- [経理用仕掛品収支]を追加
    pr_add_f206d(rec_e218d_xa);

    -- [原価連携仕掛品収支]を更新
    pr_upd_e218d(rec_e218d_xa);

    g_key_budget_group := NULL;
    -- 2014-12-15 cr)makita mod-start v1.010
    g_key_function_    := NULL;
    -- 2014-12-15 cr)makita mod-end v1.010
    g_key_item         := NULL;
    g_key_revision     := NULL;
    v_add_f206d_count := v_add_f206d_count + 1;

  END LOOP;

  -- 原価連携材料収支を検索
  v_add_f207d_count := 0;
  FOR rec_e219d_xa IN cu_e219d_xa(p_ccn, v_year_month, p_budget_group, v_prev_month) LOOP

    g_key_budget_group := rec_e219d_xa.budget_group;
    -- 2014-12-15 cr)makita mod-start v1.010
    g_key_function_    := ' ';
    -- 2014-12-15 cr)makita mod-end v1.010
    g_key_item         := rec_e219d_xa.item;
    g_key_revision     := rec_e219d_xa.revision;

    IF rec_e219d_xa.um_scalar = -1 THEN
      -- 単位換算係数エラーの場合

      -- 単位換算係数エラーログを出力
      g_buffer := '【エラー情報】[E0047] 単位変換が定義されていません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;

    END IF;

    -- [経理用材料収支]を追加
    pr_add_f207d(rec_e219d_xa);

    -- [原価連携材料収支]を更新
    pr_upd_e219d(rec_e219d_xa);

    g_key_budget_group := NULL;
    -- 2014-12-15 cr)makita mod-start v1.010
    g_key_function_    := NULL;
    -- 2014-12-15 cr)makita mod-end v1.010
    g_key_item         := NULL;
    g_key_revision     := NULL;
    v_add_f207d_count  := v_add_f207d_count + 1;

  END LOOP;

  IF g_commit_mode = c_glovia_yes THEN
    -- COMMITありの場合

    COMMIT;

  END IF;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[経理用仕掛品収支] ' || TO_CHAR(v_add_f206d_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【更新件数】[原価連携仕掛品収支] ' || TO_CHAR(v_add_f206d_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【追加件数】[経理用材料収支] ' || TO_CHAR(v_add_f207d_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【更新件数】[原価連携材料収支] ' || TO_CHAR(v_add_f207d_count) || '件';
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
  機能   : [経理用仕掛品収支]削除
  概要   : 処理対象年月の[経理用仕掛品収支]を削除する。
  名前   : pr_delete_f206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_year_month   : IN  処理対象年月 (YYYYMM)
    p_budget_group : IN  予算単位
*******************************************************************************/
PROCEDURE pr_delete_f206d(
  p_ccn           IN  c_f206d.ccn%TYPE,
  p_year_month    IN  c_f206d.year_month%TYPE,
  p_budget_group  IN  c_f206d.budget_group%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f206d';

  -- 処理対象年月の[経理用仕掛品収支]を削除
  DELETE
    FROM c_f206d f
   WHERE f.ccn          = p_ccn
     AND f.year_month   = p_year_month
     AND f.budget_group = NVL(p_budget_group, f.budget_group);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [経理用材料収支]削除
  概要   : 処理対象年月の[経理用材料収支]を削除する。
  名前   : pr_delete_f207d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_year_month   : IN  処理対象年月 (YYYYMM)
    p_budget_group : IN  予算単位
*******************************************************************************/
PROCEDURE pr_delete_f207d(
  p_ccn           IN  c_f207d.ccn%TYPE,
  p_year_month    IN  c_f207d.year_month%TYPE,
  p_budget_group  IN  c_f207d.budget_group%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f207d';

  -- 処理対象年月の[経理用材料収支]を削除
  DELETE
    FROM c_f207d f
   WHERE f.ccn          = p_ccn
     AND f.year_month   = p_year_month
     AND f.budget_group = NVL(p_budget_group, f.budget_group);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f207d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [経理用仕掛品収支]追加
  概要   : 処理対象年月の[原価連携仕掛品収支]を読み込み、金額を算出し、
           [経理用仕掛品収支]を追加する。
  名前   : pr_add_f206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e218d_xa : IN  原価連携仕掛品収支＋αレコード
*******************************************************************************/
PROCEDURE pr_add_f206d(p_e218d_xa IN cu_e218d_xa%ROWTYPE) IS

  v_loss_defect_qty_sum c_f206d.loss_defect_qty_sum%TYPE; -- ロス不良計
  v_qty_diff            c_f206d.qty_diff%TYPE;            -- 差異
  v_loss_rate           c_f206d.loss_rate%TYPE;           -- ロス率 (%)
  v_defect_rate         c_f206d.defect_rate%TYPE;         -- 不良率 (ppm)
  v_std_direct_mat_cost c_f206d.std_direct_mat_cost%TYPE; -- 標準単価：直接材料費
  v_std_direct_lab_cost c_f206d.std_direct_lab_cost%TYPE; -- 標準単価：直接労務費
  v_std_mfg_oh_cost     c_f206d.std_mfg_oh_cost%TYPE;     -- 標準単価：製造間接費
  v_std_cost            c_f206d.std_cost%TYPE;            -- 標準単価
  v_act_direct_mat_cost c_f206d.act_direct_mat_cost%TYPE; -- 実績単価：直接労務費
  v_act_direct_lab_cost c_f206d.act_direct_lab_cost%TYPE; -- 実績単価：直接労務費
  v_act_mfg_oh_cost     c_f206d.act_mfg_oh_cost%TYPE;     -- 実績単価：製造間接費
  v_act_cost            c_f206d.act_cost%TYPE;            -- 実績単価
  v_std_cost_diff       c_f206d.std_cost%TYPE;            -- 標準単価差異
  v_save_active_proc    CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f206d';

  -- ロス不良計を算出
  v_loss_defect_qty_sum :=
      p_e218d_xa.quality_loss_qty + p_e218d_xa.function_loss_qty + p_e218d_xa.defect_qty;
  -- 差異を算出
  v_qty_diff :=
      p_e218d_xa.reserve_stock_qty + p_e218d_xa.good_stock_qty - p_e218d_xa.theory_stock_qty;
  -- ロス率(%)，不良率(ppm)を算出
  IF p_e218d_xa.total_prod_qty + p_e218d_xa.acceptance_qty = 0 THEN
    v_loss_rate := 0;
    v_defect_rate := 0;
  ELSE
    -- 2014-10-01 cr)ishiguro mod-start v1.009
--  v_loss_rate := ROUND(
--      (p_e218d_xa.quality_loss_qty + p_e218d_xa.function_loss_qty) /
--      (p_e218d_xa.total_prod_qty + p_e218d_xa.acceptance_qty) * 100, 2);
    v_loss_rate := ROUND(
        (p_e218d_xa.quality_loss_qty + p_e218d_xa.function_loss_qty) /
        (p_e218d_xa.total_prod_qty + p_e218d_xa.acceptance_qty) * 1000000, 0);
    -- 2014-10-01 cr)ishiguro mod-end
    v_defect_rate := ROUND(p_e218d_xa.defect_qty /
        (p_e218d_xa.total_prod_qty + p_e218d_xa.acceptance_qty) * 1000000, 0);
  END IF;
  -- 標準単価：直接材料費、直接労務費、製造間接費、標準単価を算出
  -- 2014-12-15 cr)makita mod-start v1.010
  -- 2014-09-30 cr)ishiguro mod-start v1.008
--v_std_direct_mat_cost :=
--    ROUND(p_e218d_xa.std_direct_mat_cost * p_e218d_xa.um_scalar + 0.00004, 4);
--v_std_direct_lab_cost :=
--    ROUND(p_e218d_xa.std_direct_lab_cost * p_e218d_xa.um_scalar + 0.00004, 4);
--v_std_cost := ROUND(p_e218d_xa.std_cost * p_e218d_xa.um_scalar + 0.00004, 4);
  -- 2014-09-30 cr)ishiguro mod-end
  v_std_direct_mat_cost :=
      p_e218d_xa.std_direct_mat_cost * p_e218d_xa.um_scalar;
  v_std_direct_lab_cost :=
      p_e218d_xa.std_direct_lab_cost * p_e218d_xa.um_scalar;
  v_std_cost := p_e218d_xa.std_cost * p_e218d_xa.um_scalar;
  -- 2014-12-15 cr)makita mod-end v1.010
  v_std_mfg_oh_cost := v_std_cost - v_std_direct_mat_cost - v_std_direct_lab_cost;
  -- 実績単価：直接材料費、直接労務費、製造間接費、実績単価を算出
  -- 2014-12-15 cr)makita mod-start v1.010
  -- 2014-09-30 cr)ishiguro mod-start v1.008
--v_act_direct_mat_cost :=
--    ROUND(p_e218d_xa.act_direct_mat_cost * p_e218d_xa.um_scalar + 0.00004, 4);
--v_act_direct_lab_cost :=
--    ROUND(p_e218d_xa.act_direct_lab_cost * p_e218d_xa.um_scalar + 0.00004, 4);
--v_act_cost := ROUND(p_e218d_xa.act_cost * p_e218d_xa.um_scalar + 0.00004, 4);
  -- 2014-09-30 cr)ishiguro mod-end
  v_act_direct_mat_cost :=
      p_e218d_xa.act_direct_mat_cost * p_e218d_xa.um_scalar;
  v_act_direct_lab_cost :=
      p_e218d_xa.act_direct_lab_cost * p_e218d_xa.um_scalar;
  v_act_cost := p_e218d_xa.act_cost * p_e218d_xa.um_scalar;
  -- 2014-12-15 cr)makita mod-end v1.010
  v_act_mfg_oh_cost := v_act_cost - v_act_direct_mat_cost - v_act_direct_lab_cost;
  -- 標準単価差異
  v_std_cost_diff := NVL(v_std_cost - p_e218d_xa.prv_std_cost, 0);

  -- [経理用仕掛品収支]追加
  INSERT
    INTO c_f206d (
         ccn,
         year_month,
         budget_group,
         -- 2014-12-15 cr)makita add-start v1.010
         function_,
         -- 2014-12-15 cr)makita add-end v1.010
         item,
         revision,
         fiscal_year,
         budget_group_name,
         mas_loc,
         mloc_desc,
         zone_cd,
         zone_name,
         item_description,
         popular_name,
         um,
         battery_type,
         std_direct_mat_cost,
         std_direct_lab_cost,
         std_mfg_oh_cost,
         std_cost,
         act_direct_mat_cost,
         act_direct_lab_cost,
         act_mfg_oh_cost,
         act_cost,
         lastmon_stock_qty,
         total_prod_qty,
         acceptance_qty,
         quality_loss_qty,
         function_loss_qty,
         defect_qty,
         loss_defect_qty_sum,
         trans_issue_qty,
         move_issue_qty,
         delivery_qty,
         consumption,
         good_prod_qty,
         theory_stock_qty,
         reserve_stock_qty,
         good_stock_qty,
         qty_diff,
         loss_rate,
         defect_rate,
         lastmon_stock_amt_diff,
         lastmon_stock_amt,
         total_prod_amt,
         acceptance_amt,
         quality_loss_amt,
         function_loss_amt,
         defect_amt,
         loss_defect_amt_sum,
         trans_issue_amt,
         move_issue_amt,
         delivery_amt,
         consumption_amt,
         good_prod_amt,
         theory_stock_amt,
         reserve_stock_amt,
         good_stock_amt,
         amt_diff,
         disp_order,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_e218d_xa.ccn,
         p_e218d_xa.year_month,
         p_e218d_xa.budget_group,
         -- 2014-12-15 cr)makita mod-start v1.010
         p_e218d_xa.function_,
         -- 2014-12-15 cr)makita mod-end v1.010
         p_e218d_xa.item,
         p_e218d_xa.revision,
         p_e218d_xa.fiscal_year,
         p_e218d_xa.budget_group_name,
         p_e218d_xa.mas_loc,
         p_e218d_xa.mloc_desc,
         p_e218d_xa.zone_cd,
         p_e218d_xa.zone_name,
         p_e218d_xa.item_description,
         p_e218d_xa.popular_name,
         p_e218d_xa.um,
         p_e218d_xa.battery_type,
         v_std_direct_mat_cost,
         v_std_direct_lab_cost,
         v_std_mfg_oh_cost,
         v_std_cost,
         v_act_direct_mat_cost,
         v_act_direct_lab_cost,
         v_act_mfg_oh_cost,
         v_act_cost,
         p_e218d_xa.lastmon_stock_qty,
         p_e218d_xa.total_prod_qty,
         p_e218d_xa.acceptance_qty,
         p_e218d_xa.quality_loss_qty,
         p_e218d_xa.function_loss_qty,
         p_e218d_xa.defect_qty,
         v_loss_defect_qty_sum,
         p_e218d_xa.trans_issue_qty,
         p_e218d_xa.move_issue_qty,
         p_e218d_xa.delivery_qty,
         p_e218d_xa.consumption,
         p_e218d_xa.good_prod_qty,
         p_e218d_xa.theory_stock_qty,
         p_e218d_xa.reserve_stock_qty,
         p_e218d_xa.good_stock_qty,
         v_qty_diff,
         v_loss_rate,
         v_defect_rate,
         ROUND(p_e218d_xa.lastmon_stock_qty * v_std_cost_diff + 0.4, 0),
         ROUND(p_e218d_xa.lastmon_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.total_prod_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.acceptance_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.quality_loss_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.function_loss_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.defect_qty * v_std_cost + 0.4, 0),
         ROUND(v_loss_defect_qty_sum * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.trans_issue_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.move_issue_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.delivery_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.consumption * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.good_prod_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.theory_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.reserve_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e218d_xa.good_stock_qty * v_std_cost + 0.4, 0),
         ROUND(v_qty_diff * v_std_cost + 0.4, 0),
         p_e218d_xa.disp_order,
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

END pr_add_f206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [原価連携仕掛品収支]更新
  概要   : [原価連携仕掛品収支]の原価連携日時を更新する。
  名前   : pr_upd_e218d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e218d_xa : IN  原価連携仕掛品収支＋αレコード
*******************************************************************************/
PROCEDURE pr_upd_e218d(p_e218d_xa IN cu_e218d_xa%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_upd_e218d';

  -- [原価連携仕掛品収支]の原価連携日時を更新
  UPDATE c_e218d e
     SET cost_link_date = SYSDATE,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE e.ccn          = p_e218d_xa.ccn
     AND e.ym           = p_e218d_xa.year_month
     AND e.budget_group = p_e218d_xa.budget_group
     -- 2014-12-15 cr)makita add-start v1.010
     AND e.function_    = p_e218d_xa.function_
     -- 2014-12-15 cr)makita add-end v1.010
     AND e.item         = p_e218d_xa.item
     AND e.revision     = p_e218d_xa.revision;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_upd_e218d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [経理用材料収支]追加
  概要   : 処理対象年月の[原価連携材料収支]を読み込み、金額を算出し、
           [経理用材料収支]を追加する。
  名前   : pr_add_f207d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e219d_xa : IN  原価連携材料収支＋αレコード
*******************************************************************************/
PROCEDURE pr_add_f207d(p_e219d_xa IN cu_e219d_xa%ROWTYPE) IS

  v_loss_defect_qty_sum c_f207d.loss_defect_qty_sum%TYPE; -- ロス不良計
  v_qty_diff            c_f207d.qty_diff%TYPE;            -- 差異
  v_loss_rate           c_f207d.loss_rate%TYPE;           -- ロス率(%)
  v_defect_rate         c_f207d.defect_rate%TYPE;         -- 不良率(ppm)
  v_std_direct_mat_cost c_f207d.std_direct_mat_cost%TYPE; -- 標準単価：直接材料費
  v_std_direct_lab_cost c_f207d.std_direct_lab_cost%TYPE; -- 標準単価：直接労務費
  v_std_mfg_oh_cost     c_f207d.std_mfg_oh_cost%TYPE;     -- 標準単価：製造間接費
  v_std_cost            c_f207d.std_cost%TYPE;            -- 標準単価
  v_act_direct_mat_cost c_f207d.act_direct_mat_cost%TYPE; -- 実績単価：直接労務費
  v_act_direct_lab_cost c_f207d.act_direct_lab_cost%TYPE; -- 実績単価：直接労務費
  v_act_mfg_oh_cost     c_f207d.act_mfg_oh_cost%TYPE;     -- 実績単価：製造間接費
  v_act_cost            c_f207d.act_cost%TYPE;            -- 実績単価
  v_std_cost_diff       c_f207d.std_cost%TYPE;            -- 標準単価差異
  v_save_active_proc    CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f207d';

  -- ロス不良計を算出
  v_loss_defect_qty_sum :=
      p_e219d_xa.quality_loss_qty + p_e219d_xa.function_loss_qty + p_e219d_xa.defect_qty;
  -- 差異を算出
  v_qty_diff :=
      p_e219d_xa.reserve_stock_qty + p_e219d_xa.good_stock_qty - p_e219d_xa.theory_stock_qty;
  -- ロス率(%)，不良率(ppm)を算出
  IF p_e219d_xa.total_prod_qty + p_e219d_xa.acceptance_qty = 0 THEN
    v_loss_rate := 0;
    v_defect_rate := 0;
  ELSE
    -- 2014-10-01 cr)ishiguro mod-start v1.009
--  v_loss_rate := ROUND(
--      (p_e219d_xa.quality_loss_qty + p_e219d_xa.function_loss_qty) /
--      (p_e219d_xa.total_prod_qty + p_e219d_xa.acceptance_qty) * 100, 2);
    v_loss_rate := ROUND(
        (p_e219d_xa.quality_loss_qty + p_e219d_xa.function_loss_qty) /
        (p_e219d_xa.total_prod_qty + p_e219d_xa.acceptance_qty) * 1000000, 0);
    -- 2014-10-01 cr)ishiguro mod-end
    v_defect_rate := ROUND(p_e219d_xa.defect_qty /
        (p_e219d_xa.total_prod_qty + p_e219d_xa.acceptance_qty) * 1000000, 0);
  END IF;
  -- 標準単価：直接材料費、直接労務費、製造間接費、標準単価を算出
  -- 2014-12-15 cr)makita mod-start v1.010
  -- 2014-09-30 cr)ishiguro mod-start v1.008
--v_std_direct_mat_cost :=
--    ROUND(p_e219d_xa.std_direct_mat_cost * p_e219d_xa.um_scalar + 0.00004, 4);
--v_std_direct_lab_cost :=
--    ROUND(p_e219d_xa.std_direct_lab_cost * p_e219d_xa.um_scalar + 0.00004, 4);
--v_std_cost := ROUND(p_e219d_xa.std_cost * p_e219d_xa.um_scalar + 0.00004, 4);
  -- 2014-09-30 cr)ishiguro mod-end
  v_std_direct_mat_cost :=
      p_e219d_xa.std_direct_mat_cost * p_e219d_xa.um_scalar;
  v_std_direct_lab_cost :=
      p_e219d_xa.std_direct_lab_cost * p_e219d_xa.um_scalar;
  v_std_cost := p_e219d_xa.std_cost * p_e219d_xa.um_scalar;
  -- 2014-12-15 cr)makita mod-end v1.010
  v_std_mfg_oh_cost := v_std_cost - v_std_direct_mat_cost - v_std_direct_lab_cost;
  -- 実績単価：直接材料費、直接労務費、製造間接費、実績単価を算出
  -- 2014-12-15 cr)makita mod-start v1.010
  -- 2014-09-30 cr)ishiguro mod-start v1.008
--v_act_direct_mat_cost :=
--    ROUND(p_e219d_xa.act_direct_mat_cost * p_e219d_xa.um_scalar + 0.00004, 4);
--v_act_direct_lab_cost :=
--    ROUND(p_e219d_xa.act_direct_lab_cost * p_e219d_xa.um_scalar + 0.00004, 4);
--v_act_cost := ROUND(p_e219d_xa.act_cost * p_e219d_xa.um_scalar + 0.00004, 4);
  -- 2014-09-30 cr)ishiguro mod-end
  v_act_direct_mat_cost :=
      p_e219d_xa.act_direct_mat_cost * p_e219d_xa.um_scalar;
  v_act_direct_lab_cost :=
      p_e219d_xa.act_direct_lab_cost * p_e219d_xa.um_scalar;
  v_act_cost := p_e219d_xa.act_cost * p_e219d_xa.um_scalar;
  -- 2014-12-15 cr)makita mod-start v1.010
  v_act_mfg_oh_cost := v_act_cost - v_act_direct_mat_cost - v_act_direct_lab_cost;
  -- 標準単価差異
  v_std_cost_diff := NVL(v_std_cost - p_e219d_xa.prv_std_cost, 0);

  -- [経理用材料収支]を追加
  INSERT
    INTO c_f207d (
         ccn,
         year_month,
         budget_group,
         item,
         revision,
         fiscal_year,
         budget_group_name,
         mas_loc,
         mloc_desc,
         zone_cd,
         zone_name,
         item_description,
         popular_name,
         um,
         battery_type,
         std_direct_mat_cost,
         std_direct_lab_cost,
         std_mfg_oh_cost,
         std_cost,
         act_direct_mat_cost,
         act_direct_lab_cost,
         act_mfg_oh_cost,
         act_cost,
         lastmon_stock_qty,
         total_prod_qty,
         acceptance_qty,
         quality_loss_qty,
         function_loss_qty,
         defect_qty,
         loss_defect_qty_sum,
         trans_issue_qty,
         move_issue_qty,
         delivery_qty,
         consumption,
         theory_stock_qty,
         reserve_stock_qty,
         good_stock_qty,
         qty_diff,
         loss_rate,
         defect_rate,
         lastmon_stock_amt_diff,
         lastmon_stock_amt,
         total_prod_amt,
         acceptance_amt,
         quality_loss_amt,
         function_loss_amt,
         defect_amt,
         loss_defect_amt_sum,
         trans_issue_amt,
         move_issue_amt,
         delivery_amt,
         consumption_amt,
         theory_stock_amt,
         reserve_stock_amt,
         good_stock_amt,
         amt_diff,
         disp_order,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_e219d_xa.ccn,
         p_e219d_xa.year_month,
         p_e219d_xa.budget_group,
         p_e219d_xa.item,
         p_e219d_xa.revision,
         p_e219d_xa.fiscal_year,
         p_e219d_xa.budget_group_name,
         p_e219d_xa.mas_loc,
         p_e219d_xa.mloc_desc,
         p_e219d_xa.zone_cd,
         p_e219d_xa.zone_name,
         p_e219d_xa.item_description,
         p_e219d_xa.popular_name,
         p_e219d_xa.um,
         p_e219d_xa.battery_type,
         v_std_direct_mat_cost,
         v_std_direct_lab_cost,
         v_std_mfg_oh_cost,
         v_std_cost,
         v_act_direct_mat_cost,
         v_act_direct_lab_cost,
         v_act_mfg_oh_cost,
         v_act_cost,
         p_e219d_xa.lastmon_stock_qty,
         p_e219d_xa.total_prod_qty,
         p_e219d_xa.acceptance_qty,
         p_e219d_xa.quality_loss_qty,
         p_e219d_xa.function_loss_qty,
         p_e219d_xa.defect_qty,
         v_loss_defect_qty_sum,
         p_e219d_xa.trans_issue_qty,
         p_e219d_xa.move_issue_qty,
         p_e219d_xa.delivery_qty,
         p_e219d_xa.consumption,
         p_e219d_xa.theory_stock_qty,
         p_e219d_xa.reserve_stock_qty,
         p_e219d_xa.good_stock_qty,
         v_qty_diff,
         v_loss_rate,
         v_defect_rate,
         ROUND(p_e219d_xa.lastmon_stock_qty * v_std_cost_diff + 0.4, 0),
         ROUND(p_e219d_xa.lastmon_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.total_prod_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.acceptance_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.quality_loss_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.function_loss_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.defect_qty * v_std_cost + 0.4, 0),
         ROUND(v_loss_defect_qty_sum * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.trans_issue_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.move_issue_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.delivery_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.consumption * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.theory_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.reserve_stock_qty * v_std_cost + 0.4, 0),
         ROUND(p_e219d_xa.good_stock_qty * v_std_cost + 0.4, 0),
         ROUND(v_qty_diff * v_std_cost + 0.4, 0),
         p_e219d_xa.disp_order,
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

END pr_add_f207d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [原価連携材料収支]更新
  概要   : [原価連携材料収支]の原価連携日時を更新する。
  名前   : pr_upd_e219d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e219d_xa : IN  原価連携材料収支＋αレコード
*******************************************************************************/
PROCEDURE pr_upd_e219d(p_e219d_xa IN cu_e219d_xa%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_upd_e219d';

  -- [原価連携材料収支]の原価連携日時を更新
  UPDATE c_e219d e
     SET cost_link_date = SYSDATE,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE e.ccn          = p_e219d_xa.ccn
     AND e.ym           = p_e219d_xa.year_month
     AND e.budget_group = p_e219d_xa.budget_group
     AND e.item         = p_e219d_xa.item
     AND e.revision     = p_e219d_xa.revision;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_upd_e219d;

END C_F1001Q;
/
