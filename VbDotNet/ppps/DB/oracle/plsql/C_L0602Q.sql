CREATE OR REPLACE PACKAGE GLOVIA.C_L0602Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 投資予算繰越バッチ
  概要   : 事業計画、稟議決裁の次期準備処理を行う。
           4月への次期準備の前には、年度繰越処理を行う。
  名前   : C_L0602Q
  履歴   :
    2016-04-15  FW)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 外部呼出し口
  PROCEDURE pr_l0602q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_user_id           IN  VARCHAR2,
    p_ret_code          OUT NUMBER);

END C_L0602Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_L0602Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_L0602Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_warnend1      CONSTANT VARCHAR2(5) := 'W1132';  -- 警告終了（排他制御開始警告）
  c_messageid_warnend2      CONSTANT VARCHAR2(5) := 'W1133';  -- 警告終了（経理承認チェック警告）
  c_messageid_warnend3      CONSTANT VARCHAR2(5) := 'W1134';  -- 警告終了（事前チェック警告）
  c_messageid_error         CONSTANT VARCHAR2(5) := 'E0291';  -- 異常終了（例外）
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_warn           CONSTANT NUMBER(3) := 1;          -- 警告終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_glovia_no               CONSTANT VARCHAR2(1) := ' ';      -- NO（Glovia.com仕様）
  c_result_ok               CONSTANT VARCHAR2(1) := '1';      -- 正常終了
  c_result_warn             CONSTANT VARCHAR2(1) := '2';      -- 警告終了
  c_result_ng               CONSTANT VARCHAR2(1) := '9';      -- 異常終了
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC：全社
  c_ibm_flag_yes            CONSTANT VARCHAR2(1) := '1';      -- YES（投資予算仕様）
  c_ibm_flag_no             CONSTANT VARCHAR2(1) := '0';      -- NO（投資予算仕様）
  c_bat_type_prepare_next   CONSTANT VARCHAR2(1) := 'N';      -- バッチ種別：次期準備
  c_comp_flag_open          CONSTANT VARCHAR2(1) := 'O';      -- 完了フラグ：オープン
  c_comp_flag_close         CONSTANT VARCHAR2(1) := 'C';      -- 完了フラグ：クローズ
  c_status_dev_fixing       CONSTANT VARCHAR2(2) := '01';     -- C_L201D状態：部門修正中
  c_status_acct_ordered     CONSTANT VARCHAR2(2) := '04';     -- C_L201D状態：経理承認済
  c_budget_type_out         CONSTANT VARCHAR2(1) := '2';      -- 予算種別：予算外
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  -- グローバル変数定義
  g_ccn                     VARCHAR2(6);                -- CCN
  g_user_id                 VARCHAR2(20);               -- ユーザID
  g_approval_close_count    NUMBER(6);                  -- 稟議決裁クローズ件数
  g_bus_plan_close_count    NUMBER(6);                  -- 事業計画クローズ件数
  g_bto_bspln_close_count   NUMBER(6);                  -- 予算外事業計画クローズ件数
  g_bto_aprvl_close_count   NUMBER(6);                  -- 予算外稟議決裁クローズ件数
  g_bspln_hdr_update_count  NUMBER(6);                  -- 事業計画ヘッダ更新件数
  g_bspln_line_add_count    NUMBER(6);                  -- 事業計画実績明細登録件数
  g_bspln_order_add_count   NUMBER(6);                  -- 事業計画発注実績登録件数
  g_bspln_check_add_count   NUMBER(6);                  -- 事業計画検収実績登録件数
  g_next_cycle              CHAR(1);                    -- 次期（設定）周期
  g_curr_ym                 CHAR(6);                    -- 当年月
  g_next_ym                 CHAR(6);                    -- 翌年月（開始月）
  g_next_ym_end             CHAR(6);                    -- 翌年月（終了月）
  g_next_ymd                CHAR(8);                    -- 翌年月日
  g_year_rollover           BOOLEAN;                    -- 年度繰越フラグ
  g_log_file_name           VARCHAR2(256);              -- ログファイル名（環境変数）
  g_buffer                  VARCHAR2(1024);             -- 作業領域
  g_active_proc             CHAR(30);                   -- 実行中プロシジャ名
  g_active_info             VARCHAR2(256);              -- 処理中情報

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（事業計画、稟議決裁の次期準備、年度繰越）
  PROCEDURE pr_main(
    p_ccn       IN  VARCHAR2,
    p_user_id   IN  VARCHAR2,
    p_ret_code  OUT NUMBER);

  -- 排他制御開始処理
  FUNCTION fn_lock_start RETURN BOOLEAN;

  -- 排他制御終了処理
  PROCEDURE pr_lock_end(p_message_cd IN VARCHAR2 DEFAULT NULL);

  -- 経理承認済チェック処理
  FUNCTION fn_check_acct_ordered RETURN BOOLEAN;

  -- 実行前準備処理
  FUNCTION fn_pre_process RETURN BOOLEAN;

  -- 稟議決裁のクローズ処理
  PROCEDURE pr_close_l205d;

  -- 年度繰越の更新処理
  PROCEDURE pr_year_update;

  -- 次期準備処理 --
  PROCEDURE pr_prepare_for_next;

  -- 年度繰越処理
  PROCEDURE pr_year_rollover;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_l0602q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_user_id          : IN  ユーザID
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_l0602q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_user_id           IN  VARCHAR2,
  p_ret_code          OUT NUMBER)
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_l0602q_main';
  g_active_info := NULL;

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、ユーザID）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || '] ユーザID[' || p_user_id || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（事業計画、稟議決裁の次期準備、年度繰越）
  pr_main(p_ccn, p_user_id, v_ret_code);

  IF v_ret_code IN ( c_ret_code_ok, c_ret_code_warn ) THEN
  -- 正常終了または警告終了の場合

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE
  -- 異常終了の場合

    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  p_ret_code := v_ret_code;
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
      IF g_active_info IS NOT NULL THEN
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_active_info);
      END IF;
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    -- 排他制御異常終了処理
    pr_lock_end(c_messageid_error);

    COMMIT;

    p_ret_code := c_ret_code_error;
    RETURN;

END pr_l0602q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 事業計画、稟議決裁の次期準備処理を行う。
           4月への次期準備の前には、年度繰越処理を行う。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_user_id  : IN  ユーザID
    p_ret_code : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_ccn       IN  VARCHAR2,
  p_user_id   IN  VARCHAR2,
  p_ret_code  OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  ------------
  -- 前処理 --
  ------------

  -- 件数を初期設定
  g_approval_close_count := 0;
  g_bus_plan_close_count := 0;
  g_bto_bspln_close_count := 0;
  g_bto_aprvl_close_count := 0;
  g_bspln_hdr_update_count := 0;
  g_bspln_line_add_count := 0;
  g_bspln_order_add_count := 0;
  g_bspln_check_add_count := 0;

  -- 環境変数設定
  g_ccn := p_ccn;
  g_user_id := p_user_id;

  ----------------------
  -- 排他制御開始処理 --
  ----------------------

  -- 排他制御開始処理
  IF fn_lock_start = FALSE THEN
  -- 更新件数がゼロの場合

    -- ☆警告終了を設定
    p_ret_code := c_ret_code_warn;

    -- ☆警告終了出口へ
    GOTO lb_warn_exit;

  END IF;

  COMMIT;

  ----------------------
  -- 事前チェック処理 --
  ----------------------

  -- 経理承認済チェック処理
  IF fn_check_acct_ordered = FALSE THEN

    -- 排他制御警告終了処理
    pr_lock_end(c_messageid_warnend2);

    -- ☆警告終了を設定
    p_ret_code := c_ret_code_warn;

    -- ☆警告終了出口へ
    GOTO lb_warn_exit;

  END IF;

  --------------------
  -- 実行前準備処理 --
  --------------------

  -- 実行前準備処理
  IF fn_pre_process = FALSE THEN

    -- 排他制御警告終了処理
    pr_lock_end(c_messageid_warnend3);

    -- ☆警告終了を設定
    p_ret_code := c_ret_code_warn;

    -- ☆警告終了出口へ
    GOTO lb_warn_exit;

  END IF;

  ----------------------------
  -- 稟議決裁のクローズ処理 --
  ----------------------------

  pr_close_l205d;

  ------------------
  -- 年度繰越処理 --
  ------------------

  IF g_year_rollover = TRUE THEN
  -- 年度繰越ありの場合

    pr_year_update;

  END IF;

  ------------------
  -- 次期準備処理 --
  ------------------

  pr_prepare_for_next;

  ------------------
  -- 年度繰越処理 --
  ------------------

  IF g_year_rollover = TRUE THEN
  -- 年度繰越ありの場合

    pr_year_rollover;

  END IF;

  ------------
  -- 後処理 --
  ------------

  -- 排他制御終了処理
  pr_lock_end;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【稟議決裁クローズ件数】' || TO_CHAR(g_approval_close_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【事業計画クローズ件数】' || TO_CHAR(g_bus_plan_close_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【予算外事業計画クローズ件数】' || TO_CHAR(g_bto_bspln_close_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【予算外稟議決裁クローズ件数】' || TO_CHAR(g_bto_aprvl_close_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【事業計画ヘッダ更新件数】' || TO_CHAR(g_bspln_hdr_update_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【事業計画実績明細登録件数】' || TO_CHAR(g_bspln_line_add_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【事業計画発注実績登録件数】' || TO_CHAR(g_bspln_order_add_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【事業計画検収実績登録件数】' || TO_CHAR(g_bspln_check_add_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

<<lb_warn_exit>>
  COMMIT;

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
  機能   : 排他制御開始処理
  概要   : 排他制御の開始処理を行う。
  名前   : fn_lock_start
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
--------------------------------------------------------------------------------
  返値
    BOOLEAN : TRUE: 更新件数が1以上、FALSE: 更新件数がゼロ
*******************************************************************************/
FUNCTION fn_lock_start RETURN BOOLEAN IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_lock_start';

  -- [投資予算バッチ情報]に排他制御の開始を設定
  UPDATE c_l211d l211
     SET running_flag   = c_glovia_yes,
         running_user   = g_user_id,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l211.ccn = g_ccn
     AND l211.bat_type = c_bat_type_prepare_next
     AND l211.running_flag = c_glovia_no;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN SQL%ROWCOUNT >= 1;

END fn_lock_start;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 排他制御終了処理
  概要   : 排他制御の終了処理を行う。
  名前   : pr_lock_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_cd : IN  エラーメッセージCD（デフォールト値：NULL（正常終了））
*******************************************************************************/
PROCEDURE pr_lock_end(p_message_cd IN VARCHAR2 DEFAULT NULL) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_lock_end';

  CASE

    WHEN p_message_cd IS NULL THEN
    -- 正常終了時

      g_active_info := '正常終了時';

      -- [投資予算バッチ情報]に排他制御の正常終了を設定
      UPDATE c_l211d l211
         SET current_value  = g_next_ym,
             effend_date    = SYSDATE,
             result         = c_result_ok,
             message_cd     = c_glovia_null_string,
             run_user       = g_user_id,
             running_flag   = c_glovia_no,
             running_user   = c_glovia_null_string,
             cycle          = g_next_cycle,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = c_program_name,
             update_id      = g_user_id
       WHERE l211.ccn = g_ccn
         AND l211.bat_type = c_bat_type_prepare_next;

    WHEN p_message_cd LIKE 'W%' THEN
    -- 警告終了時

      g_active_info := '警告終了時';

      -- [投資予算バッチ情報]に排他制御の異常終了を設定
      UPDATE c_l211d l211
         SET effend_date    = SYSDATE,
             result         = c_result_warn,
             message_cd     = p_message_cd,
             run_user       = g_user_id,
             running_flag   = c_glovia_no,
             running_user   = c_glovia_null_string,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = c_program_name,
             update_id      = g_user_id
       WHERE l211.ccn = g_ccn
         AND l211.bat_type = c_bat_type_prepare_next;

    ELSE
    -- 異常終了時

      g_active_info := '異常終了時';

      -- [投資予算バッチ情報]に排他制御の異常終了を設定
      UPDATE c_l211d l211
         SET effend_date    = SYSDATE,
             result         = c_result_ng,
             message_cd     = p_message_cd,
             run_user       = g_user_id,
             running_flag   = c_glovia_no,
             running_user   = c_glovia_null_string,
             lock_date      = TRUNC(SYSDATE),
             lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             update_program = c_program_name,
             update_id      = g_user_id
       WHERE l211.ccn = g_ccn
         AND l211.bat_type = c_bat_type_prepare_next;

  END CASE;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_lock_end;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 経理承認済チェック処理
  概要   : 経理承認済でないものが残っていないことを確認し、返す。
  名前   : fn_check_acct_ordered
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
--------------------------------------------------------------------------------
  返値
    BOOLEAN : TRUE: 抽出件数がゼロ、FALSE: 抽出件数が1以上
*******************************************************************************/
FUNCTION fn_check_acct_ordered RETURN BOOLEAN IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_count             NUMBER(6);                -- 作業用カウント

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_check_acct_ordered';

  SELECT COUNT(*)
    INTO v_count
    FROM c_l201d l201
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open
     AND l201.status != c_status_acct_ordered;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN v_count = 0;

END fn_check_acct_ordered;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 実行前準備処理
  概要   : 次期準備、年度繰越の準備を行う。
  名前   : fn_pre_process
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
--------------------------------------------------------------------------------
  返値
    BOOLEAN : TRUE: 抽出件数がゼロ、FALSE: 抽出件数が1以上
*******************************************************************************/
FUNCTION fn_pre_process RETURN BOOLEAN IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_l211d_cycle       CHAR(1);                  -- 作業用実行時（現在）周期
  v_curr_year         CHAR(4);                  -- 作業用当年
  v_next_year         CHAR(4);                  -- 作業用翌年
  v_curr_month        CHAR(2);                  -- 作業用当月
  v_result            BOOLEAN;                  -- 処理結果

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_pre_process';

  v_result := FALSE;

  g_active_info := '設定周期を取得';

  -- 設定（次期）周期を取得
  SELECT SUBSTR(x107.characters_short1, 1, 1)
    INTO g_next_cycle
    FROM c_x107d x107
   WHERE x107.ccn = g_ccn
     AND x107.mas_loc = c_mas_loc_all
     AND x107.code_key1 = 'IBM_CURRENT_CYCLE';

  g_active_info := '当年月、実行時周期を取得';

  -- 当年月、実行時（現在）周期を取得
  SELECT SUBSTR(current_value, 1, 6),
         l211.cycle
    INTO g_curr_ym,
         v_l211d_cycle
    FROM c_l211d l211
   WHERE l211.ccn = g_ccn
     AND l211.bat_type = c_bat_type_prepare_next;

  g_active_info := '当年月、翌年月、年度繰越フラグ等を設定 cycle=' || v_l211d_cycle;

  -- 当年月、翌年月、年度繰越フラグ等を設定
  v_curr_year := SUBSTR(g_curr_ym, 1, 4);
  v_curr_month := SUBSTR(g_curr_ym, 5, 2);
  g_year_rollover := FALSE;

  CASE v_l211d_cycle
    WHEN 'Q' THEN   -- 実行時周期が四半期の場合
      CASE v_curr_month
        WHEN '01' THEN
          g_next_ym := v_curr_year || '04';
          g_next_ym_end := v_curr_year || '06';
          g_year_rollover := TRUE;
        WHEN '04' THEN
          g_next_ym := v_curr_year || '07';
          g_next_ym_end := v_curr_year || '09';
        WHEN '07' THEN
          g_next_ym := v_curr_year || '10';
          g_next_ym_end := v_curr_year || '12';
        WHEN '10' THEN
          v_next_year := TO_CHAR(TO_NUMBER(v_curr_year) + 1, 'FM0000');
          g_next_ym := v_next_year || '01';
          g_next_ym_end := v_next_year || '03';
        ELSE
          RAISE_APPLICATION_ERROR(-20001, '実行時周期と当年月が整合していません。');
      END CASE;
    WHEN 'H' THEN   -- 実行時周期が半期の場合
      CASE v_curr_month
        WHEN '04' THEN
          g_next_ym := v_curr_year || '10';
          v_next_year := TO_CHAR(TO_NUMBER(v_curr_year) + 1, 'FM0000');
          g_next_ym_end := v_next_year || '03';
        WHEN '10' THEN
          v_next_year := TO_CHAR(TO_NUMBER(v_curr_year) + 1, 'FM0000');
          g_next_ym := v_next_year || '04';
          g_next_ym_end := v_next_year || '09';
          g_year_rollover := TRUE;
        ELSE
          RAISE_APPLICATION_ERROR(-20001, '実行時周期と当年月が整合していません。');
      END CASE;
    WHEN 'M' THEN   -- 実行時周期が月の場合
      CASE v_curr_month
        WHEN '01' THEN
          g_next_ym := v_curr_year || '02';
          g_next_ym_end := v_curr_year || '02';
        WHEN '02' THEN
          g_next_ym := v_curr_year || '03';
          g_next_ym_end := v_curr_year || '03';
        WHEN '03' THEN
          g_next_ym := v_curr_year || '04';
          g_next_ym_end := v_curr_year || '04';
          g_year_rollover := TRUE;
        WHEN '04' THEN
          g_next_ym := v_curr_year || '05';
          g_next_ym_end := v_curr_year || '05';
        WHEN '05' THEN
          g_next_ym := v_curr_year || '06';
          g_next_ym_end := v_curr_year || '06';
        WHEN '06' THEN
          g_next_ym := v_curr_year || '07';
          g_next_ym_end := v_curr_year || '07';
        WHEN '07' THEN
          g_next_ym := v_curr_year || '08';
          g_next_ym_end := v_curr_year || '08';
        WHEN '08' THEN
          g_next_ym := v_curr_year || '09';
          g_next_ym_end := v_curr_year || '09';
        WHEN '09' THEN
          g_next_ym := v_curr_year || '10';
          g_next_ym_end := v_curr_year || '10';
        WHEN '10' THEN
          g_next_ym := v_curr_year || '11';
          g_next_ym_end := v_curr_year || '11';
        WHEN '11' THEN
          g_next_ym := v_curr_year || '12';
          g_next_ym_end := v_curr_year || '12';
        WHEN '12' THEN
          v_next_year := TO_CHAR(TO_NUMBER(v_curr_year) + 1, 'FM0000');
          g_next_ym := v_next_year || '01';
          g_next_ym_end := v_next_year || '01';
--      ELSE
--        RAISE_APPLICATION_ERROR(-20001, '実行時周期と当年月が整合していません。');
      END CASE;
    ELSE
      RAISE_APPLICATION_ERROR(-20002, '想定外の周期が設定されています。');
  END CASE;

  IF g_year_rollover = TRUE AND g_next_cycle != v_l211d_cycle THEN
  -- 年度繰越があり、周期が変更されている場合

    -- 翌年月（終了月）を設定（次期）周期に従って再設定
    CASE g_next_cycle
      WHEN 'Q' THEN   -- 設定周期が四半期の場合
        g_next_ym_end := SUBSTR(g_next_ym, 1, 4) || '06';
      WHEN 'H' THEN   -- 設定周期が半期の場合
        g_next_ym_end := SUBSTR(g_next_ym, 1, 4) || '09';
      WHEN 'M' THEN   -- 設定周期が月の場合
        g_next_ym_end := g_next_ym;
      ELSE
        RAISE_APPLICATION_ERROR(-20003, '設定周期が想定外です。');
    END CASE;

  END IF;

  g_next_ymd := g_next_ym || '01';

  g_buffer := '【事前準備結果】' ||
      '周期(実行/設定)[' || v_l211d_cycle || '/' || g_next_cycle || '] ' ||
      '当年月[' || g_curr_ym || '] ' ||
      '翌年月(開始/終了)[' || g_next_ym || '-' || g_next_ym_end || '] ';
  IF g_year_rollover = TRUE THEN
    g_buffer := g_buffer || '年度繰越[あり]';
  ELSE
    g_buffer := g_buffer || '年度繰越[なし]';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  IF g_year_rollover = TRUE OR g_next_cycle = v_l211d_cycle THEN
  -- 年度繰越があるか、または、設定（次期）周期と実行時（現在）周期が一致している場合

    v_result := TRUE;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN v_result;

END fn_pre_process;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 稟議決裁のクローズ処理
  概要   : 稟議の期間が終了してかつ稟議金額<＝発注金額<＝検収金額の稟議をクローズする。
           データをクローズする。
  名前   : pr_close_l205d;
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_close_l205d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_close_l205d ';

  UPDATE c_l205d l205
     SET comp_flag      = c_comp_flag_close,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l205.ccn = g_ccn
     AND l205.comp_flag = c_comp_flag_open
     AND TRUNC(l205.period_end) < TO_DATE(g_next_ymd, 'YYYYMMDD')
     AND l205.approved_amt <= l205.ordered_amt
     AND l205.ordered_amt <= l205.checked_amt;

  g_approval_close_count := SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_close_l205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 年度繰越処理
  概要   : 4月への次期準備の前には、年度繰越処理として、以下を行う。
            1) 期間終了事業計画のクローズ
            2) 予算外事業計画のクローズ
            3) 予算外稟議決裁のクローズ
            4) 計画外事業計画の更新
            5) 期間延長フラグの更新
  名前   : pr_year_update
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_year_update IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_year_update ';

  g_active_info := '期間終了事業計画のクローズ';

  -- 期間終了事業計画のクローズ
  UPDATE c_l201d l201
     SET comp_flag      = c_comp_flag_close,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open
     AND l201.period_end < g_next_ym
     AND NOT EXISTS (
           SELECT *
             FROM c_l205d l205
            WHERE l205.ccn = l201.ccn
              AND l205.business_plan_no = l201.business_plan_no
              AND l205.comp_flag = c_comp_flag_open );

  g_bus_plan_close_count := SQL%ROWCOUNT;

  g_active_info := '予算外稟議決裁のクローズ';

  -- 予算外稟議決裁のクローズ
  UPDATE c_l205d l205
     SET comp_flag      = c_comp_flag_close,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l205.ccn           = g_ccn
     AND l205.approval_type = c_budget_type_out
     AND l205.comp_flag     = c_comp_flag_open
     AND l205.business_plan_no
      IN(
         SELECT l201.business_plan_no
           FROM c_l201d l201
          WHERE l201.ccn = g_ccn
            AND l201.comp_flag = c_comp_flag_open
            AND l201.first_ym < l201.current_ym
            AND l201.budget_type = c_budget_type_out
         );

  g_bto_aprvl_close_count := SQL%ROWCOUNT;

  g_active_info := '予算外事業計画のクローズ';

  -- 予算外事業計画のクローズ
  UPDATE c_l201d l201
     SET comp_flag      = c_comp_flag_close,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open
     AND l201.first_ym < l201.current_ym
     AND l201.budget_type = c_budget_type_out;

  g_bto_bspln_close_count := SQL%ROWCOUNT;

  g_active_info := '計画外事業計画の更新';

  -- 計画外事業計画の更新
  UPDATE c_l201d l201
     SET extra_flag     = c_ibm_flag_no,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open
     AND l201.extra_flag = c_ibm_flag_yes;

  g_active_info := '期間延長フラグの更新';

  -- 期間延長フラグの更新
  UPDATE c_l201d l201
     SET extend_flag    = c_ibm_flag_no,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = g_user_id
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open
     AND l201.extend_flag = c_ibm_flag_yes;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_year_update;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 次期準備処理
  概要   : 次期の準備処理として、以下を行う。
            1) 事業計画ヘッダ情報更新
            2) 事業計画明細情報登録
            3) 事業計画実績明細情報登録
            4) 事業計画発注実績情報登録（OT-57）
            5) 事業計画検収実績情報登録（OT-57）
  名前   : pr_prepare_for_next
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_prepare_for_next IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_prepare_for_next';

  g_active_info := '事業計画ヘッダ情報更新';

  -- 事業計画ヘッダ情報更新
  UPDATE c_l201d l201
     SET apply_date      = NULL,
         apply_user      = c_glovia_null_string,
         bumon_appr_date = NULL,
         bumon_appr_user = c_glovia_null_string,
         keiri_appr_date = NULL,
         keiri_appr_user = c_glovia_null_string,
         status          = c_status_dev_fixing,
         current_ym      = g_next_ym,
         lock_date       = TRUNC(SYSDATE),
         lock_time       = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm      = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program  = c_program_name,
         update_id       = g_user_id
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open;

  g_bspln_hdr_update_count := SQL%ROWCOUNT;

  g_active_info := '事業計画明細情報登録';

  -- 事業計画明細情報登録
  INSERT
    INTO c_l202d (
         ccn,
         business_plan_no,
         plan_ym,
         plan_end_ym,
         business_plan_sum,
         internal_expenses,
         past_plan_sum,
         prev_plan_sum,
         curr_plan_sum,
         next_plan_sum,
         nex2_plan_sum,
         prev_plan_04m,
         prev_plan_05m,
         prev_plan_06m,
         prev_plan_07m,
         prev_plan_08m,
         prev_plan_09m,
         prev_plan_10m,
         prev_plan_11m,
         prev_plan_12m,
         prev_plan_13m,
         prev_plan_14m,
         prev_plan_15m,
         curr_plan_04m,
         curr_plan_05m,
         curr_plan_06m,
         curr_plan_07m,
         curr_plan_08m,
         curr_plan_09m,
         curr_plan_10m,
         curr_plan_11m,
         curr_plan_12m,
         curr_plan_13m,
         curr_plan_14m,
         curr_plan_15m,
         next_plan_04m,
         next_plan_05m,
         next_plan_06m,
         next_plan_07m,
         next_plan_08m,
         next_plan_09m,
         next_plan_10m,
         next_plan_11m,
         next_plan_12m,
         next_plan_13m,
         next_plan_14m,
         next_plan_15m,
         nex2_plan_04m,
         nex2_plan_05m,
         nex2_plan_06m,
         nex2_plan_07m,
         nex2_plan_08m,
         nex2_plan_09m,
         nex2_plan_10m,
         nex2_plan_11m,
         nex2_plan_12m,
         nex2_plan_13m,
         nex2_plan_14m,
         nex2_plan_15m,
         file_name,
         file_contents,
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
         update_id)
  SELECT l202.ccn,
         l202.business_plan_no,
         g_next_ym AS plan_ym,
         g_next_ym_end AS plan_end_ym,
         l202.business_plan_sum,
         l202.internal_expenses,
         l202.past_plan_sum,
         l202.prev_plan_sum,
         l202.curr_plan_sum,
         l202.next_plan_sum,
         l202.nex2_plan_sum,
         l202.prev_plan_04m,
         l202.prev_plan_05m,
         l202.prev_plan_06m,
         l202.prev_plan_07m,
         l202.prev_plan_08m,
         l202.prev_plan_09m,
         l202.prev_plan_10m,
         l202.prev_plan_11m,
         l202.prev_plan_12m,
         l202.prev_plan_13m,
         l202.prev_plan_14m,
         l202.prev_plan_15m,
         l202.curr_plan_04m,
         l202.curr_plan_05m,
         l202.curr_plan_06m,
         l202.curr_plan_07m,
         l202.curr_plan_08m,
         l202.curr_plan_09m,
         l202.curr_plan_10m,
         l202.curr_plan_11m,
         l202.curr_plan_12m,
         l202.curr_plan_13m,
         l202.curr_plan_14m,
         l202.curr_plan_15m,
         l202.next_plan_04m,
         l202.next_plan_05m,
         l202.next_plan_06m,
         l202.next_plan_07m,
         l202.next_plan_08m,
         l202.next_plan_09m,
         l202.next_plan_10m,
         l202.next_plan_11m,
         l202.next_plan_12m,
         l202.next_plan_13m,
         l202.next_plan_14m,
         l202.next_plan_15m,
         l202.nex2_plan_04m,
         l202.nex2_plan_05m,
         l202.nex2_plan_06m,
         l202.nex2_plan_07m,
         l202.nex2_plan_08m,
         l202.nex2_plan_09m,
         l202.nex2_plan_10m,
         l202.nex2_plan_11m,
         l202.nex2_plan_12m,
         l202.nex2_plan_13m,
         l202.nex2_plan_14m,
         l202.nex2_plan_15m,
         l202.file_name,
         l202.file_contents,
         l202.user_alpha1,
         l202.user_alpha2,
         l202.user_alpha3,
         l202.user_num1,
         l202.user_num2,
         l202.user_num3,
         l202.user_date,
         l202.user_time,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         c_program_name AS insert_program,
         c_opr_bat AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         c_program_name AS update_program,
         c_opr_bat AS update_id
    FROM c_l202d l202
   WHERE l202.ccn = g_ccn
     AND l202.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l202.plan_ym = g_curr_ym;

  g_bspln_line_add_count := SQL%ROWCOUNT;

  g_active_info := '事業計画実績明細情報登録';

  -- 事業計画実績明細情報登録
  INSERT
    INTO c_l203d (
         ccn,
         business_plan_no,
         plan_ym,
         plan_end_ym,
         approved_sum,
         past_approved_sum,
         prev_approved_sum,
         curr_approved_sum,
         next_approved_sum,
         nex2_approved_sum,
         prev_approved_04m,
         prev_approved_05m,
         prev_approved_06m,
         prev_approved_07m,
         prev_approved_08m,
         prev_approved_09m,
         prev_approved_10m,
         prev_approved_11m,
         prev_approved_12m,
         prev_approved_13m,
         prev_approved_14m,
         prev_approved_15m,
         curr_approved_04m,
         curr_approved_05m,
         curr_approved_06m,
         curr_approved_07m,
         curr_approved_08m,
         curr_approved_09m,
         curr_approved_10m,
         curr_approved_11m,
         curr_approved_12m,
         curr_approved_13m,
         curr_approved_14m,
         curr_approved_15m,
         next_approved_04m,
         next_approved_05m,
         next_approved_06m,
         next_approved_07m,
         next_approved_08m,
         next_approved_09m,
         next_approved_10m,
         next_approved_11m,
         next_approved_12m,
         next_approved_13m,
         next_approved_14m,
         next_approved_15m,
         nex2_approved_04m,
         nex2_approved_05m,
         nex2_approved_06m,
         nex2_approved_07m,
         nex2_approved_08m,
         nex2_approved_09m,
         nex2_approved_10m,
         nex2_approved_11m,
         nex2_approved_12m,
         nex2_approved_13m,
         nex2_approved_14m,
         nex2_approved_15m,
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
         update_id)
  SELECT l203.ccn,
         l203.business_plan_no,
         g_next_ym AS plan_ym,
         g_next_ym_end AS plan_end_ym,
         l203.approved_sum,
         l203.past_approved_sum,
         l203.prev_approved_sum,
         l203.curr_approved_sum,
         l203.next_approved_sum,
         l203.nex2_approved_sum,
         l203.prev_approved_04m,
         l203.prev_approved_05m,
         l203.prev_approved_06m,
         l203.prev_approved_07m,
         l203.prev_approved_08m,
         l203.prev_approved_09m,
         l203.prev_approved_10m,
         l203.prev_approved_11m,
         l203.prev_approved_12m,
         l203.prev_approved_13m,
         l203.prev_approved_14m,
         l203.prev_approved_15m,
         l203.curr_approved_04m,
         l203.curr_approved_05m,
         l203.curr_approved_06m,
         l203.curr_approved_07m,
         l203.curr_approved_08m,
         l203.curr_approved_09m,
         l203.curr_approved_10m,
         l203.curr_approved_11m,
         l203.curr_approved_12m,
         l203.curr_approved_13m,
         l203.curr_approved_14m,
         l203.curr_approved_15m,
         l203.next_approved_04m,
         l203.next_approved_05m,
         l203.next_approved_06m,
         l203.next_approved_07m,
         l203.next_approved_08m,
         l203.next_approved_09m,
         l203.next_approved_10m,
         l203.next_approved_11m,
         l203.next_approved_12m,
         l203.next_approved_13m,
         l203.next_approved_14m,
         l203.next_approved_15m,
         l203.nex2_approved_04m,
         l203.nex2_approved_05m,
         l203.nex2_approved_06m,
         l203.nex2_approved_07m,
         l203.nex2_approved_08m,
         l203.nex2_approved_09m,
         l203.nex2_approved_10m,
         l203.nex2_approved_11m,
         l203.nex2_approved_12m,
         l203.nex2_approved_13m,
         l203.nex2_approved_14m,
         l203.nex2_approved_15m,
         l203.user_alpha1,
         l203.user_alpha2,
         l203.user_alpha3,
         l203.user_num1,
         l203.user_num2,
         l203.user_num3,
         l203.user_date,
         l203.user_time,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         c_program_name AS insert_program,
         c_opr_bat AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         c_program_name AS update_program,
         c_opr_bat AS update_id
    FROM c_l203d l203
   WHERE l203.ccn = g_ccn
     AND l203.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l203.plan_ym = g_curr_ym;

  g_bspln_line_add_count := SQL%ROWCOUNT;

  g_active_info := '事業計画発注実績情報登録';

  -- 事業計画発注実績情報登録
  INSERT
    INTO c_l204d (
         ccn,
         business_plan_no,
         plan_ym,
         plan_end_ym,
         ordered_sum,
         past_ordered_sum,
         prev_ordered_sum,
         curr_ordered_sum,
         next_ordered_sum,
         nex2_ordered_sum,
         prev_ordered_04m,
         prev_ordered_05m,
         prev_ordered_06m,
         prev_ordered_07m,
         prev_ordered_08m,
         prev_ordered_09m,
         prev_ordered_10m,
         prev_ordered_11m,
         prev_ordered_12m,
         prev_ordered_13m,
         prev_ordered_14m,
         prev_ordered_15m,
         curr_ordered_04m,
         curr_ordered_05m,
         curr_ordered_06m,
         curr_ordered_07m,
         curr_ordered_08m,
         curr_ordered_09m,
         curr_ordered_10m,
         curr_ordered_11m,
         curr_ordered_12m,
         curr_ordered_13m,
         curr_ordered_14m,
         curr_ordered_15m,
         next_ordered_04m,
         next_ordered_05m,
         next_ordered_06m,
         next_ordered_07m,
         next_ordered_08m,
         next_ordered_09m,
         next_ordered_10m,
         next_ordered_11m,
         next_ordered_12m,
         next_ordered_13m,
         next_ordered_14m,
         next_ordered_15m,
         nex2_ordered_04m,
         nex2_ordered_05m,
         nex2_ordered_06m,
         nex2_ordered_07m,
         nex2_ordered_08m,
         nex2_ordered_09m,
         nex2_ordered_10m,
         nex2_ordered_11m,
         nex2_ordered_12m,
         nex2_ordered_13m,
         nex2_ordered_14m,
         nex2_ordered_15m,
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
         update_id)
  SELECT l204.ccn,
         l204.business_plan_no,
         g_next_ym AS plan_ym,
         g_next_ym_end AS plan_end_ym,
         l204.ordered_sum,
         l204.past_ordered_sum,
         l204.prev_ordered_sum,
         l204.curr_ordered_sum,
         l204.next_ordered_sum,
         l204.nex2_ordered_sum,
         l204.prev_ordered_04m,
         l204.prev_ordered_05m,
         l204.prev_ordered_06m,
         l204.prev_ordered_07m,
         l204.prev_ordered_08m,
         l204.prev_ordered_09m,
         l204.prev_ordered_10m,
         l204.prev_ordered_11m,
         l204.prev_ordered_12m,
         l204.prev_ordered_13m,
         l204.prev_ordered_14m,
         l204.prev_ordered_15m,
         l204.curr_ordered_04m,
         l204.curr_ordered_05m,
         l204.curr_ordered_06m,
         l204.curr_ordered_07m,
         l204.curr_ordered_08m,
         l204.curr_ordered_09m,
         l204.curr_ordered_10m,
         l204.curr_ordered_11m,
         l204.curr_ordered_12m,
         l204.curr_ordered_13m,
         l204.curr_ordered_14m,
         l204.curr_ordered_15m,
         l204.next_ordered_04m,
         l204.next_ordered_05m,
         l204.next_ordered_06m,
         l204.next_ordered_07m,
         l204.next_ordered_08m,
         l204.next_ordered_09m,
         l204.next_ordered_10m,
         l204.next_ordered_11m,
         l204.next_ordered_12m,
         l204.next_ordered_13m,
         l204.next_ordered_14m,
         l204.next_ordered_15m,
         l204.nex2_ordered_04m,
         l204.nex2_ordered_05m,
         l204.nex2_ordered_06m,
         l204.nex2_ordered_07m,
         l204.nex2_ordered_08m,
         l204.nex2_ordered_09m,
         l204.nex2_ordered_10m,
         l204.nex2_ordered_11m,
         l204.nex2_ordered_12m,
         l204.nex2_ordered_13m,
         l204.nex2_ordered_14m,
         l204.nex2_ordered_15m,
         l204.user_alpha1,
         l204.user_alpha2,
         l204.user_alpha3,
         l204.user_num1,
         l204.user_num2,
         l204.user_num3,
         l204.user_date,
         l204.user_time,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         c_program_name AS insert_program,
         c_opr_bat AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         c_program_name AS update_program,
         c_opr_bat AS update_id
    FROM c_l204d l204
   WHERE l204.ccn = g_ccn
     AND l204.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l204.plan_ym = g_curr_ym;

  g_bspln_order_add_count := SQL%ROWCOUNT;


  g_active_info := '事業計画検収実績情報登録';

  -- 事業計画検収実績情報登録
  INSERT
    INTO c_l207d (
         ccn,
         business_plan_no,
         plan_ym,
         plan_end_ym,
         checked_sum,
         past_checked_sum,
         prev_checked_sum,
         curr_checked_sum,
         next_checked_sum,
         nex2_checked_sum,
         prev_checked_04m,
         prev_checked_05m,
         prev_checked_06m,
         prev_checked_07m,
         prev_checked_08m,
         prev_checked_09m,
         prev_checked_10m,
         prev_checked_11m,
         prev_checked_12m,
         prev_checked_13m,
         prev_checked_14m,
         prev_checked_15m,
         curr_checked_04m,
         curr_checked_05m,
         curr_checked_06m,
         curr_checked_07m,
         curr_checked_08m,
         curr_checked_09m,
         curr_checked_10m,
         curr_checked_11m,
         curr_checked_12m,
         curr_checked_13m,
         curr_checked_14m,
         curr_checked_15m,
         next_checked_04m,
         next_checked_05m,
         next_checked_06m,
         next_checked_07m,
         next_checked_08m,
         next_checked_09m,
         next_checked_10m,
         next_checked_11m,
         next_checked_12m,
         next_checked_13m,
         next_checked_14m,
         next_checked_15m,
         nex2_checked_04m,
         nex2_checked_05m,
         nex2_checked_06m,
         nex2_checked_07m,
         nex2_checked_08m,
         nex2_checked_09m,
         nex2_checked_10m,
         nex2_checked_11m,
         nex2_checked_12m,
         nex2_checked_13m,
         nex2_checked_14m,
         nex2_checked_15m,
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
         update_id)
  SELECT l207.ccn,
         l207.business_plan_no,
         g_next_ym AS plan_ym,
         g_next_ym_end AS plan_end_ym,
         l207.checked_sum,
         l207.past_checked_sum,
         l207.prev_checked_sum,
         l207.curr_checked_sum,
         l207.next_checked_sum,
         l207.nex2_checked_sum,
         l207.prev_checked_04m,
         l207.prev_checked_05m,
         l207.prev_checked_06m,
         l207.prev_checked_07m,
         l207.prev_checked_08m,
         l207.prev_checked_09m,
         l207.prev_checked_10m,
         l207.prev_checked_11m,
         l207.prev_checked_12m,
         l207.prev_checked_13m,
         l207.prev_checked_14m,
         l207.prev_checked_15m,
         l207.curr_checked_04m,
         l207.curr_checked_05m,
         l207.curr_checked_06m,
         l207.curr_checked_07m,
         l207.curr_checked_08m,
         l207.curr_checked_09m,
         l207.curr_checked_10m,
         l207.curr_checked_11m,
         l207.curr_checked_12m,
         l207.curr_checked_13m,
         l207.curr_checked_14m,
         l207.curr_checked_15m,
         l207.next_checked_04m,
         l207.next_checked_05m,
         l207.next_checked_06m,
         l207.next_checked_07m,
         l207.next_checked_08m,
         l207.next_checked_09m,
         l207.next_checked_10m,
         l207.next_checked_11m,
         l207.next_checked_12m,
         l207.next_checked_13m,
         l207.next_checked_14m,
         l207.next_checked_15m,
         l207.nex2_checked_04m,
         l207.nex2_checked_05m,
         l207.nex2_checked_06m,
         l207.nex2_checked_07m,
         l207.nex2_checked_08m,
         l207.nex2_checked_09m,
         l207.nex2_checked_10m,
         l207.nex2_checked_11m,
         l207.nex2_checked_12m,
         l207.nex2_checked_13m,
         l207.nex2_checked_14m,
         l207.nex2_checked_15m,
         l207.user_alpha1,
         l207.user_alpha2,
         l207.user_alpha3,
         l207.user_num1,
         l207.user_num2,
         l207.user_num3,
         l207.user_date,
         l207.user_time,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         c_program_name AS insert_program,
         c_opr_bat AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         c_program_name AS update_program,
         c_opr_bat AS update_id
    FROM c_l207d l207
   WHERE l207.ccn = g_ccn
     AND l207.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l207.plan_ym = g_curr_ym;

  g_bspln_check_add_count := SQL%ROWCOUNT;


  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_prepare_for_next;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 年度繰越処理
  概要   : 4月への次期準備の前には、年度繰越処理として、以下を行う。
            1) 事業計画明細情報の金額更新
            2) 事業計画実績明細情報の金額更新
            3) 事業計画発注実績情報の金額更新（OT-57）
            4) 事業計画検収実績情報の金額更新（OT-57）
            5) 稟議決裁明細情報の金額更新
  名前   : pr_year_rollover
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_year_rollover IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_year_rollover ';

  g_active_info := '事業計画明細情報の金額更新';

  -- 事業計画明細情報の金額更新
  UPDATE c_l202d l202
     SET past_plan_sum  = past_plan_sum + prev_plan_sum,
         prev_plan_sum  = curr_plan_sum,
         curr_plan_sum  = next_plan_sum,
         next_plan_sum  = nex2_plan_sum,
         nex2_plan_sum  = 0,
         prev_plan_04m  = curr_plan_04m,
         prev_plan_05m  = curr_plan_05m,
         prev_plan_06m  = curr_plan_06m,
         prev_plan_07m  = curr_plan_07m,
         prev_plan_08m  = curr_plan_08m,
         prev_plan_09m  = curr_plan_09m,
         prev_plan_10m  = curr_plan_10m,
         prev_plan_11m  = curr_plan_11m,
         prev_plan_12m  = curr_plan_12m,
         prev_plan_13m  = curr_plan_13m,
         prev_plan_14m  = curr_plan_14m,
         prev_plan_15m  = curr_plan_15m,
         curr_plan_04m  = next_plan_04m,
         curr_plan_05m  = next_plan_05m,
         curr_plan_06m  = next_plan_06m,
         curr_plan_07m  = next_plan_07m,
         curr_plan_08m  = next_plan_08m,
         curr_plan_09m  = next_plan_09m,
         curr_plan_10m  = next_plan_10m,
         curr_plan_11m  = next_plan_11m,
         curr_plan_12m  = next_plan_12m,
         curr_plan_13m  = next_plan_13m,
         curr_plan_14m  = next_plan_14m,
         curr_plan_15m  = next_plan_15m,
         next_plan_04m  = nex2_plan_04m,
         next_plan_05m  = nex2_plan_05m,
         next_plan_06m  = nex2_plan_06m,
         next_plan_07m  = nex2_plan_07m,
         next_plan_08m  = nex2_plan_08m,
         next_plan_09m  = nex2_plan_09m,
         next_plan_10m  = nex2_plan_10m,
         next_plan_11m  = nex2_plan_11m,
         next_plan_12m  = nex2_plan_12m,
         next_plan_13m  = nex2_plan_13m,
         next_plan_14m  = nex2_plan_14m,
         next_plan_15m  = nex2_plan_15m,
         nex2_plan_04m  = 0,
         nex2_plan_05m  = 0,
         nex2_plan_06m  = 0,
         nex2_plan_07m  = 0,
         nex2_plan_08m  = 0,
         nex2_plan_09m  = 0,
         nex2_plan_10m  = 0,
         nex2_plan_11m  = 0,
         nex2_plan_12m  = 0,
         nex2_plan_13m  = 0,
         nex2_plan_14m  = 0,
         nex2_plan_15m  = 0,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE l202.ccn = g_ccn
     AND l202.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l202.plan_ym = g_next_ym;

  g_active_info := '事業計画実績明細情報の金額更新';

  -- 事業計画実績明細情報の金額更新
  UPDATE c_l203d l203
     SET past_approved_sum = past_approved_sum + prev_approved_sum,
         prev_approved_sum = curr_approved_sum,
         curr_approved_sum = next_approved_sum,
         next_approved_sum = nex2_approved_sum,
         nex2_approved_sum = 0,
         prev_approved_04m = curr_approved_04m,
         prev_approved_05m = curr_approved_05m,
         prev_approved_06m = curr_approved_06m,
         prev_approved_07m = curr_approved_07m,
         prev_approved_08m = curr_approved_08m,
         prev_approved_09m = curr_approved_09m,
         prev_approved_10m = curr_approved_10m,
         prev_approved_11m = curr_approved_11m,
         prev_approved_12m = curr_approved_12m,
         prev_approved_13m = curr_approved_13m,
         prev_approved_14m = curr_approved_14m,
         prev_approved_15m = curr_approved_15m,
         curr_approved_04m = next_approved_04m,
         curr_approved_05m = next_approved_05m,
         curr_approved_06m = next_approved_06m,
         curr_approved_07m = next_approved_07m,
         curr_approved_08m = next_approved_08m,
         curr_approved_09m = next_approved_09m,
         curr_approved_10m = next_approved_10m,
         curr_approved_11m = next_approved_11m,
         curr_approved_12m = next_approved_12m,
         curr_approved_13m = next_approved_13m,
         curr_approved_14m = next_approved_14m,
         curr_approved_15m = next_approved_15m,
         next_approved_04m = nex2_approved_04m,
         next_approved_05m = nex2_approved_05m,
         next_approved_06m = nex2_approved_06m,
         next_approved_07m = nex2_approved_07m,
         next_approved_08m = nex2_approved_08m,
         next_approved_09m = nex2_approved_09m,
         next_approved_10m = nex2_approved_10m,
         next_approved_11m = nex2_approved_11m,
         next_approved_12m = nex2_approved_12m,
         next_approved_13m = nex2_approved_13m,
         next_approved_14m = nex2_approved_14m,
         next_approved_15m = nex2_approved_15m,
         nex2_approved_04m = 0,
         nex2_approved_05m = 0,
         nex2_approved_06m = 0,
         nex2_approved_07m = 0,
         nex2_approved_08m = 0,
         nex2_approved_09m = 0,
         nex2_approved_10m = 0,
         nex2_approved_11m = 0,
         nex2_approved_12m = 0,
         nex2_approved_13m = 0,
         nex2_approved_14m = 0,
         nex2_approved_15m = 0,
         lock_date         = TRUNC(SYSDATE),
         lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program    = c_program_name,
         update_id         = c_opr_bat
   WHERE l203.ccn = g_ccn
     AND l203.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l203.plan_ym = g_next_ym;

  g_active_info := '事業計画発注実績情報の金額更新';

  -- 事業計画発注実績情報の金額更新
  UPDATE c_l204d l204
     SET past_ordered_sum = past_ordered_sum + prev_ordered_sum,
         prev_ordered_sum = curr_ordered_sum,
         curr_ordered_sum = next_ordered_sum,
         next_ordered_sum = nex2_ordered_sum,
         nex2_ordered_sum = 0,
         prev_ordered_04m = curr_ordered_04m,
         prev_ordered_05m = curr_ordered_05m,
         prev_ordered_06m = curr_ordered_06m,
         prev_ordered_07m = curr_ordered_07m,
         prev_ordered_08m = curr_ordered_08m,
         prev_ordered_09m = curr_ordered_09m,
         prev_ordered_10m = curr_ordered_10m,
         prev_ordered_11m = curr_ordered_11m,
         prev_ordered_12m = curr_ordered_12m,
         prev_ordered_13m = curr_ordered_13m,
         prev_ordered_14m = curr_ordered_14m,
         prev_ordered_15m = curr_ordered_15m,
         curr_ordered_04m = next_ordered_04m,
         curr_ordered_05m = next_ordered_05m,
         curr_ordered_06m = next_ordered_06m,
         curr_ordered_07m = next_ordered_07m,
         curr_ordered_08m = next_ordered_08m,
         curr_ordered_09m = next_ordered_09m,
         curr_ordered_10m = next_ordered_10m,
         curr_ordered_11m = next_ordered_11m,
         curr_ordered_12m = next_ordered_12m,
         curr_ordered_13m = next_ordered_13m,
         curr_ordered_14m = next_ordered_14m,
         curr_ordered_15m = next_ordered_15m,
         next_ordered_04m = nex2_ordered_04m,
         next_ordered_05m = nex2_ordered_05m,
         next_ordered_06m = nex2_ordered_06m,
         next_ordered_07m = nex2_ordered_07m,
         next_ordered_08m = nex2_ordered_08m,
         next_ordered_09m = nex2_ordered_09m,
         next_ordered_10m = nex2_ordered_10m,
         next_ordered_11m = nex2_ordered_11m,
         next_ordered_12m = nex2_ordered_12m,
         next_ordered_13m = nex2_ordered_13m,
         next_ordered_14m = nex2_ordered_14m,
         next_ordered_15m = nex2_ordered_15m,
         nex2_ordered_04m = 0,
         nex2_ordered_05m = 0,
         nex2_ordered_06m = 0,
         nex2_ordered_07m = 0,
         nex2_ordered_08m = 0,
         nex2_ordered_09m = 0,
         nex2_ordered_10m = 0,
         nex2_ordered_11m = 0,
         nex2_ordered_12m = 0,
         nex2_ordered_13m = 0,
         nex2_ordered_14m = 0,
         nex2_ordered_15m = 0,
         lock_date         = TRUNC(SYSDATE),
         lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program    = c_program_name,
         update_id         = c_opr_bat
   WHERE l204.ccn = g_ccn
     AND l204.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l204.plan_ym = g_next_ym;

  g_active_info := '事業計画検収実績情報の金額更新';

  -- 事業計画検収実績情報の金額更新
  UPDATE c_l207d l207
     SET past_checked_sum = past_checked_sum + prev_checked_sum,
         prev_checked_sum = curr_checked_sum,
         curr_checked_sum = next_checked_sum,
         next_checked_sum = nex2_checked_sum,
         nex2_checked_sum = 0,
         prev_checked_04m = curr_checked_04m,
         prev_checked_05m = curr_checked_05m,
         prev_checked_06m = curr_checked_06m,
         prev_checked_07m = curr_checked_07m,
         prev_checked_08m = curr_checked_08m,
         prev_checked_09m = curr_checked_09m,
         prev_checked_10m = curr_checked_10m,
         prev_checked_11m = curr_checked_11m,
         prev_checked_12m = curr_checked_12m,
         prev_checked_13m = curr_checked_13m,
         prev_checked_14m = curr_checked_14m,
         prev_checked_15m = curr_checked_15m,
         curr_checked_04m = next_checked_04m,
         curr_checked_05m = next_checked_05m,
         curr_checked_06m = next_checked_06m,
         curr_checked_07m = next_checked_07m,
         curr_checked_08m = next_checked_08m,
         curr_checked_09m = next_checked_09m,
         curr_checked_10m = next_checked_10m,
         curr_checked_11m = next_checked_11m,
         curr_checked_12m = next_checked_12m,
         curr_checked_13m = next_checked_13m,
         curr_checked_14m = next_checked_14m,
         curr_checked_15m = next_checked_15m,
         next_checked_04m = nex2_checked_04m,
         next_checked_05m = nex2_checked_05m,
         next_checked_06m = nex2_checked_06m,
         next_checked_07m = nex2_checked_07m,
         next_checked_08m = nex2_checked_08m,
         next_checked_09m = nex2_checked_09m,
         next_checked_10m = nex2_checked_10m,
         next_checked_11m = nex2_checked_11m,
         next_checked_12m = nex2_checked_12m,
         next_checked_13m = nex2_checked_13m,
         next_checked_14m = nex2_checked_14m,
         next_checked_15m = nex2_checked_15m,
         nex2_checked_04m = 0,
         nex2_checked_05m = 0,
         nex2_checked_06m = 0,
         nex2_checked_07m = 0,
         nex2_checked_08m = 0,
         nex2_checked_09m = 0,
         nex2_checked_10m = 0,
         nex2_checked_11m = 0,
         nex2_checked_12m = 0,
         nex2_checked_13m = 0,
         nex2_checked_14m = 0,
         nex2_checked_15m = 0,
         lock_date         = TRUNC(SYSDATE),
         lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program    = c_program_name,
         update_id         = c_opr_bat
   WHERE l207.ccn = g_ccn
     AND l207.business_plan_no IN (
           SELECT l201.business_plan_no
             FROM c_l201d l201
            WHERE l201.ccn = g_ccn
              AND l201.comp_flag = c_comp_flag_open )
     AND l207.plan_ym = g_next_ym;

  g_active_info := '稟議決裁明細情報の金額更新';

  -- 稟議決裁明細情報の金額更新
  UPDATE c_l206d l206
     SET past_ordered_sum   = past_ordered_sum + prev_ordered_sum,
         prev_ordered_sum   = curr_ordered_sum,
         curr_ordered_sum   = next_ordered_sum,
         next_ordered_sum   = 0,
         future_ordered_sum = 0,
         past_checked_sum   = past_checked_sum + prev_checked_sum,
         prev_checked_sum   = curr_checked_sum,
         curr_checked_sum   = 0,
         prev_ordered_04m   = curr_ordered_04m,
         prev_ordered_05m   = curr_ordered_05m,
         prev_ordered_06m   = curr_ordered_06m,
         prev_ordered_07m   = curr_ordered_07m,
         prev_ordered_08m   = curr_ordered_08m,
         prev_ordered_09m   = curr_ordered_09m,
         prev_ordered_10m   = curr_ordered_10m,
         prev_ordered_11m   = curr_ordered_11m,
         prev_ordered_12m   = curr_ordered_12m,
         prev_ordered_13m   = curr_ordered_13m,
         prev_ordered_14m   = curr_ordered_14m,
         prev_ordered_15m   = curr_ordered_15m,
         curr_ordered_04m   = next_ordered_04m,
         curr_ordered_05m   = next_ordered_05m,
         curr_ordered_06m   = next_ordered_06m,
         curr_ordered_07m   = next_ordered_07m,
         curr_ordered_08m   = next_ordered_08m,
         curr_ordered_09m   = next_ordered_09m,
         curr_ordered_10m   = next_ordered_10m,
         curr_ordered_11m   = next_ordered_11m,
         curr_ordered_12m   = next_ordered_12m,
         curr_ordered_13m   = next_ordered_13m,
         curr_ordered_14m   = next_ordered_14m,
         curr_ordered_15m   = next_ordered_15m,
         next_ordered_04m   = 0,
         next_ordered_05m   = 0,
         next_ordered_06m   = 0,
         next_ordered_07m   = 0,
         next_ordered_08m   = 0,
         next_ordered_09m   = 0,
         next_ordered_10m   = 0,
         next_ordered_11m   = 0,
         next_ordered_12m   = 0,
         next_ordered_13m   = 0,
         next_ordered_14m   = 0,
         next_ordered_15m   = 0,
         lock_date          = TRUNC(SYSDATE),
         lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program     = c_program_name,
         update_id          = c_opr_bat
   WHERE l206.ccn = g_ccn
     AND l206.approval_no IN (
           SELECT l205.approval_no
             FROM c_l205d l205
            WHERE l205.ccn = g_ccn
              AND l205.comp_flag = c_comp_flag_open );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_year_rollover;

END C_L0602Q;
/
