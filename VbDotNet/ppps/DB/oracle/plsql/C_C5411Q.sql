CREATE OR REPLACE PACKAGE GLOVIA.C_C5411Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 自動単価変更バッチ
  概要   : [汎用マスタ]に指定された品目毎に、[peve受入履歴]から、処理対象月の
           購入金額の合計を取得し、値差（減）（赤伝）を発行し、その時点の
           [品目仕入先相互参照-単価・数量]に指定されている単価で値差（増）
           （黒伝）を発行する。
  名前   : C_C5411Q
  履歴   :
    2014-03-25  FW)ISHIGURO  新規作成  V1.001
    2014-03-31  FW)ISHIGURO  修正      V1.002
     － 外部呼出し口をFUNCTIONとし、正常時にゼロを、異常時に100を返すように変更
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_c5411q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_year_month        IN  VARCHAR2 DEFAULT NULL,
    p_mas_loc           IN  VARCHAR2 DEFAULT NULL)
    RETURN NUMBER;

END C_C5411Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C5411Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_C5411Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';    -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';    -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;            -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;          -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';        -- 文字型空値（Glovia.com仕様）
  c_glovia_null_number      CONSTANT NUMBER := 0;               -- 数値型空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';      -- マスタLOC: 全社
  c_ck1_auto_unit_price_change
                            CONSTANT VARCHAR2(30) := 'AUTO_UNIT_PRICE_CHANGE';
                                                                -- 汎用マスタC/K1：自動単価変更
  c_reason_po_rec           CONSTANT VARCHAR2(4) := 'C101';     -- 理由CD: PO受入
  c_reason_hand_direct_div  CONSTANT VARCHAR2(4) := 'A101';     -- 理由CD: 手書受入（直材）
  c_reason_return           CONSTANT VARCHAR2(4) := 'A208';     -- 理由CD: 返品
  c_reason_price_dif_inc    CONSTANT VARCHAR2(4) := 'F001';     -- 理由CD: 値差（増）
  c_reason_price_dif_dec    CONSTANT VARCHAR2(4) := 'F002';     -- 理由CD: 値差（減）
  c_iocd_price_dif_inc      CONSTANT VARCHAR2(2) := '21';       -- 入出庫CD: 値差（増）
  c_iocd_price_dif_dec      CONSTANT VARCHAR2(2) := '22';       -- 入出庫CD: 値差（減）
  c_num_type_nesa_no        CONSTANT VARCHAR2(30) := 'NESA_NO'; -- 採番種別: 値差No.
  c_num_type_peve_order_no  CONSTANT VARCHAR2(30) := 'PEVE_ORDER_NUM';
                                                                -- 採番種別: peve伝票No.
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';      -- オペレータID：バッチ処理

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 自動単価変更対象[peve受入履歴]検索カーソル
  CURSOR cu_c205d(
    x_ccn           c_c205d.ccn%TYPE,
    x_mas_loc       c_c205d.mas_loc%TYPE,
    x_year_month    VARCHAR2,
    x_posting_date  DATE)
  IS
    SELECT q.ccn,
           q.mas_loc,
           q.item,
           q.revision,
           q.vendor,
           q.pur_loc,
           q.buy_um,
           q.sum_buy_qty,
           q.sum_buy_amt,
           q.stock_um,
           q.sum_stock_qty,
           q.budget_group,
           x_posting_date AS posting_date,
           ROUND(q.sum_buy_amt / q.sum_buy_qty + 0.0004, 3) AS old_buy_unit_price,
           i.unit_price AS new_buy_unit_price,
           CEIL(i.unit_price * q.sum_buy_qty) AS new_sum_buy_amt
      FROM (
             SELECT c.ccn,
                    c.mas_loc,
                    c.item,
                    c.revision,
                    c.vendor,
                    c.pur_loc,
                    c.buy_um,
                    SUM(
                      CASE
                        WHEN c.reason IN (c_reason_return, c_reason_price_dif_dec) THEN
                          c.buy_qty * -1
                        ELSE
                          c.buy_qty
                      END
                    ) AS sum_buy_qty,
                    SUM(
                      CASE
                        WHEN c.reason IN (c_reason_return, c_reason_price_dif_dec) THEN
                          c.buy_amt * -1
                        ELSE
                          c.buy_amt
                      END
                    ) AS sum_buy_amt,
                    c.stock_um,
                    SUM(
                      CASE
                        WHEN c.reason IN (c_reason_return, c_reason_price_dif_dec) THEN
                          c.stock_qty * -1
                        ELSE
                          c.stock_qty
                      END
                    ) AS sum_stock_qty,
                    c.budget_group
               FROM c_c205d c
              WHERE (
                      c.ccn,
                      c.mas_loc,
                      c.item,
                      c.revision,
                      c.vendor,
                      c.pur_loc
                    ) IN (
                      SELECT x.ccn,
                             x.mas_loc,
                             x.characters_short1 AS item,
                             x.characters_short2 AS revision,
                             x.characters_short3 AS vendor,
                             x.characters_short4 AS pur_loc
                        FROM c_x107d x
                       WHERE x.ccn = x_ccn
                         AND ( c.mas_loc = x_mas_loc OR x_mas_loc = c_mas_loc_all )
                         AND x.code_key1 = c_ck1_auto_unit_price_change)
                AND TO_CHAR(c.rec_date, 'YYYYMM') = x_year_month
                AND c.reason IN (
                      c_reason_po_rec,
                      c_reason_hand_direct_div,
                      c_reason_return,
                      c_reason_price_dif_inc,
                      c_reason_price_dif_dec)
              GROUP BY c.ccn,
                       c.mas_loc,
                       c.item,
                       c.revision,
                       c.vendor,
                       c.pur_loc,
                       c.buy_um,
                       c.stock_um,
                       c.budget_group
           ) q
     INNER JOIN iven_pq i
        ON i.ccn      = q.ccn
       AND i.item     = q.item
       AND i.revision = q.revision
       AND i.vendor   = q.vendor
       AND i.pur_loc  = q.pur_loc
       AND i.iven_pd_date = (
             SELECT MIN(j.iven_pd_date)
               FROM iven_pd j
              WHERE j.ccn           = i.ccn
                AND j.item          = i.item
                AND j.revision      = i.revision
                AND j.vendor        = i.vendor
                AND j.pur_loc       = i.pur_loc
                AND j.iven_pd_date >= x_posting_date
           )
       AND i.iven_pq_qty = 0
     WHERE q.sum_buy_qty > 0
     ORDER BY q.mas_loc ASC,
              q.item ASC,
              q.revision ASC,
              q.vendor ASC,
              q.pur_loc ASC,
              q.budget_group ASC;

  -- グローバル変数定義
  g_log_file_name   VARCHAR2(256);            -- ログファイル名
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_active_proc     CHAR(30);

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（単価変更値差（減・増）レコード追加）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_year_month  IN  VARCHAR2,
    p_mas_loc     IN  VARCHAR2,
    p_ret_code    OUT NUMBER);

  -- [peve受入履歴]値差（減）および値差（増）レコード追加
  PROCEDURE pr_add_c205d(
    p_c205d       IN  cu_c205d%ROWTYPE,
    p_ret_code    OUT NUMBER);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_c5411q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM)（オプション。デフォールト値: NULL）
    p_mas_loc          : IN  マスタLOC（オプション。デフォールト値: NULL）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_c5411q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_year_month        IN  VARCHAR2 DEFAULT NULL,
  p_mas_loc           IN  VARCHAR2 DEFAULT NULL)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_c5411q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  IF p_year_month IS NOT NULL THEN
    g_buffer := g_buffer || ', 処理対象年月[' || p_year_month || ']';
  END IF;
  IF p_mas_loc IS NOT NULL THEN
    g_buffer := g_buffer || ', マスタLOC[' || p_mas_loc || ']';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（単価変更値差（減・増）レコード追加）
  pr_main(p_jobcode, p_ccn, p_year_month, p_mas_loc, v_ret_code);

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

END fn_c5411q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 処理対象年月を決定し、[汎用マスタ]から自動単価変更の品目、仕入先を
           取得し、[peve受入履歴]に単価変更の値差（減）、値差（増）レコードを
           追加する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_mas_loc    : IN  マスタLOC
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_year_month  IN  VARCHAR2,
  p_mas_loc     IN  VARCHAR2,
  p_ret_code    OUT NUMBER)
IS

  v_year_month        VARCHAR2(6);              -- 作業用処理対象年月 (YYYYMM)
  v_posting_date      DATE;                     -- 作業用処理日
  v_mas_loc           c_c205d.mas_loc%TYPE;     -- 作業用マスタLOC
  v_add_count         NUMBER(6);                -- 追加件数
  v_ret_code          NUMBER(3);                -- 処理結果コード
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

  -- 処理日を算出
  v_posting_date := LEAST(TRUNC(SYSDATE), LAST_DAY(TO_DATE(v_year_month, 'YYYYMM')));

  -- マスタLOCを正規化（NULLのとき'ALL'に変換）
  v_mas_loc := NVL(p_mas_loc, c_mas_loc_all);

  -- 自動単価変更対象[peve受入履歴]検索
  v_add_count := 0;
  FOR rec IN cu_c205d(p_ccn, v_mas_loc, v_year_month, v_posting_date) LOOP

    -- [peve受入履歴] に値差（減）および値差（増）レコードを追加
    pr_add_c205d(rec, v_ret_code);

    IF v_ret_code != c_ret_code_ok THEN
    -- 正常終了でなかった場合

      GOTO lb_error_exit;

    END IF;

    v_add_count := v_add_count + 2;

  END LOOP;

  COMMIT;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[peve受入履歴] ' || TO_CHAR(v_add_count) || '件';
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
  機能   : [peve受入履歴] に値差（減）および値差（増）レコードを追加
  概要   : 処理対象年月の自動単価変更対象[peve受入履歴]に対して、現行金額合計で
           値差（減）を、および、新単価で値差（増）を各１レコード追加する。
  名前   : pr_add_c205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c205d    : IN  自動単価変更対象[peve受入履歴]レコード
    p_ret_code : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_add_c205d(
  p_c205d     IN  cu_c205d%ROWTYPE,
  p_ret_code  OUT NUMBER)
IS

  v_ret_code              NUMBER;                       -- 処理結果コード
  v_recv_no_price_dif_dec c_c205d.recv_no%TYPE;         -- 値差（減）受入No.
  v_recv_no_price_dif_inc c_c205d.recv_no%TYPE;         -- 値差（増）受入No.
  v_peve_order_num        c_c205d.peve_order_num%TYPE;  -- 伝票番号
  v_save_active_proc      CHAR(30);                     -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_c205d';

  -- 処理結果コードにデフォールト値（異常終了）を設定
  p_ret_code := c_ret_code_error;

  -- 伝票番号を採番
  C_X9124Q.pr_get_peve_order_num(
    p_ccn            => p_c205d.ccn,
    p_mas_loc        => p_c205d.mas_loc,
    p_num_type       => c_num_type_peve_order_no,
    p_ret_code       => v_ret_code,
    p_peve_order_num => v_peve_order_num,
    p_user_id        => c_opr_bat,
    p_program_id     => c_program_name);

  IF v_ret_code != C_X9122Q.c_ret_code_ok THEN
  -- 処理結果コードが正常でなかった場合

    -- 伝票番号採番エラーログを出力
    g_buffer := '【エラー情報】[E0120] 伝票番号の採番に失敗しました。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- ★異常終了
    return;

  END IF;

  -- 値差（減）の受入No.を採番
  C_X9122Q.pr_get_recv_no(
    p_ccn             => p_c205d.ccn,
    p_mas_loc         => p_c205d.mas_loc,
    p_num_type        => c_num_type_nesa_no,
    p_peve_order_date => p_c205d.posting_date,
    p_ret_code        => v_ret_code,
    p_recv_no         => v_recv_no_price_dif_dec,
    p_user_id         => c_opr_bat,
    p_program_id      => c_program_name);

  IF v_ret_code != C_X9122Q.c_ret_code_ok THEN
  -- 処理結果コードが正常でなかった場合

    -- 受入番号採番エラーログを出力
    g_buffer := '【エラー情報】[E0085] 受入番号の採番に失敗しました。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- ★異常終了
    return;

  END IF;

  -- 値差（増）の受入No.を採番
  C_X9122Q.pr_get_recv_no(
    p_ccn             => p_c205d.ccn,
    p_mas_loc         => p_c205d.mas_loc,
    p_num_type        => c_num_type_nesa_no,
    p_peve_order_date => p_c205d.posting_date,
    p_ret_code        => v_ret_code,
    p_recv_no         => v_recv_no_price_dif_inc,
    p_user_id         => c_opr_bat,
    p_program_id      => c_program_name);

  IF v_ret_code != C_X9122Q.c_ret_code_ok THEN
  -- 処理結果コードが正常でなかった場合

    -- 受入番号採番エラーログを出力
    g_buffer := '【エラー情報】[E0085] 受入番号の採番に失敗しました。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- ★異常終了
    return;

  END IF;

  -- [peve受入履歴]に値差（減）レコード追加
  INSERT
    INTO c_c205d (
         ccn,
         mas_loc,
         recv_no,
         item,
         revision,
         location,
         bin,
         rec_date,
         reason,
         in_out_code,
         vendor,
         pur_loc,
         buy_um,
         buy_unit_price,
         buy_qty,
         buy_amt,
         stock_um,
         stock_qty,
         operator,
         budget_group,
         order_num,
         order_line,
         order_del_num,
         delv_num,
         delv_issue_no,
         delv_issue_det_no,
         reqd_date,
         ord_qty,
         box_qty,
         delv_qty,
         delv_amt,
         peve_order_num,
         note,
         ref_type,
         ref,
         ref_line,
         cussup_prc_setup_date,
         project_cd,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_c205d.ccn,
         p_c205d.mas_loc,
         v_recv_no_price_dif_dec,     -- recv_no
         p_c205d.item,
         p_c205d.revision,
         c_glovia_null_string,        -- location
         c_glovia_null_string,        -- bin
         p_c205d.posting_date,        -- rec_date
         c_reason_price_dif_dec,      -- reason
         c_iocd_price_dif_dec,        -- in_out_code
         p_c205d.vendor,
         p_c205d.pur_loc,
         p_c205d.buy_um,
         p_c205d.old_buy_unit_price,  -- buy_unit_price
         p_c205d.sum_buy_qty,         -- buy_qty
         p_c205d.sum_buy_amt,         -- buy_amt
         p_c205d.stock_um,
         p_c205d.sum_stock_qty,       -- stock_qty
         c_opr_bat,                   -- operator
         p_c205d.budget_group,
         c_glovia_null_string,        -- order_num
         c_glovia_null_string,        -- order_line
         c_glovia_null_string,        -- order_del_num
         c_glovia_null_string,        -- delv_num
         c_glovia_null_string,        -- delv_issue_no
         c_glovia_null_number,        -- delv_issue_det_no
         NULL,                        -- reqd_date
         c_glovia_null_number,        -- ord_qty
         c_glovia_null_number,        -- box_qty
         c_glovia_null_number,        -- delv_qty
         c_glovia_null_number,        -- delv_amt
         v_peve_order_num,
         c_glovia_null_string,        -- note
         c_glovia_null_string,        -- ref_type
         c_glovia_null_string,        -- ref
         c_glovia_null_string,        -- ref_line
         NULL,                        -- cussup_prc_setup_date
         c_glovia_null_string,        -- project_cd
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  -- [peve受入履歴]に値差（増）レコード追加
  INSERT
    INTO c_c205d (
         ccn,
         mas_loc,
         recv_no,
         item,
         revision,
         location,
         bin,
         rec_date,
         reason,
         in_out_code,
         vendor,
         pur_loc,
         buy_um,
         buy_unit_price,
         buy_qty,
         buy_amt,
         stock_um,
         stock_qty,
         operator,
         budget_group,
         order_num,
         order_line,
         order_del_num,
         delv_num,
         delv_issue_no,
         delv_issue_det_no,
         reqd_date,
         ord_qty,
         box_qty,
         delv_qty,
         delv_amt,
         peve_order_num,
         note,
         ref_type,
         ref,
         ref_line,
         cussup_prc_setup_date,
         project_cd,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_c205d.ccn,
         p_c205d.mas_loc,
         v_recv_no_price_dif_inc,     -- recv_no
         p_c205d.item,
         p_c205d.revision,
         c_glovia_null_string,        -- location
         c_glovia_null_string,        -- bin
         p_c205d.posting_date,        -- rec_date
         c_reason_price_dif_inc,      -- reason
         c_iocd_price_dif_inc,        -- in_out_code
         p_c205d.vendor,
         p_c205d.pur_loc,
         p_c205d.buy_um,
         p_c205d.new_buy_unit_price,  -- buy_unit_price
         p_c205d.sum_buy_qty,         -- buy_qty
         p_c205d.new_sum_buy_amt,     -- buy_amt
         p_c205d.stock_um,
         p_c205d.sum_stock_qty,       -- stock_qty
         c_opr_bat,                   -- operator
         p_c205d.budget_group,
         c_glovia_null_string,        -- order_num
         c_glovia_null_string,        -- order_line
         c_glovia_null_string,        -- order_del_num
         c_glovia_null_string,        -- delv_num
         c_glovia_null_string,        -- delv_issue_no
         c_glovia_null_number,        -- delv_issue_det_no
         NULL,                        -- reqd_date
         c_glovia_null_number,        -- ord_qty
         c_glovia_null_number,        -- box_qty
         c_glovia_null_number,        -- delv_qty
         c_glovia_null_number,        -- delv_amt
         v_peve_order_num,
         c_glovia_null_string,        -- note
         c_glovia_null_string,        -- ref_type
         c_glovia_null_string,        -- ref
         c_glovia_null_string,        -- ref_line
         NULL,                        -- cussup_prc_setup_date
         c_glovia_null_string,        -- project_cd
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  -- 処理結果コードに正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_c205d;

END C_C5411Q;
/
