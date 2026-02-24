CREATE OR REPLACE PACKAGE GLOVIA.C_F1602Q
IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 会計連携処理結果登録
  概要   : 会計連携バッチの処理結果を登録する。
  名前   : C_F1602Q
  履歴   :
    2015-05-11  H.SHIMIZU  新規作成  V1.001
*******************************************************************************/

  -- プロシージャ、関数宣言
  FUNCTION fn_F1602q_main(
    p_jobcode           IN  VARCHAR2,       -- ジョブコード
    p_execute_datetime  IN  VARCHAR2,       -- 実行日時
    p_log_directory     IN  VARCHAR2,       -- ログ出力ディレクトリ
    p_ccn               IN  ccn.ccn%TYPE,   -- 会社コード
    p_job_type          IN  VARCHAR2,       -- ジョブ種別
    p_proc_type         IN  VARCHAR2,       -- 処理種別
    p_result            IN  VARCHAR2        -- 処理結果
  ) RETURN NUMBER;

END C_F1602Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1602Q AS

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8) := 'C_F1602Q';
  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)
  c_log_ext               CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok           CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error        CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_flag_yes              CONSTANT VARCHAR2(1) := 'Y';      -- フラグ(真値)
  c_proc_crt              CONSTANT VARCHAR2(1) := 'C';      -- 処理種別：作成処理
  c_proc_reg              CONSTANT VARCHAR2(1) := 'R';      -- 処理種別：登録処理
  c_ym_format             CONSTANT VARCHAR2(6) := 'YYYYMM'; -- 処理対象年月書式
  c_lock_time_format      CONSTANT VARCHAR2(8) := 'HH24MISS'; -- タイムスタンプ時刻書式
  c_update_dtm_format     CONSTANT VARCHAR2(21) := 'YYYY/MM/DD HH24:MI:SS'; -- 更新日時書式
  c_opr_bat               CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理
  c_command_id            CONSTANT VARCHAR2(6) := 'F1602B'; -- コマンドID

  -- グローバル変数
  g_debug_log           VARCHAR2(1) := 'Y';           -- デバッグログ出力
  g_log_file_name       VARCHAR2(256);                -- ログファイル名
  g_peve_date           DATE;                         -- peve業務日付
  g_buffer              VARCHAR2(1024);               -- 作業領域
  g_active_proc         CHAR(30);                     -- 実行中プロシジャ名

  -- 主処理
  PROCEDURE pr_main(
    p_jobcode       IN  VARCHAR2,        -- ジョブコード
    p_ccn           IN  ccn.ccn%TYPE,    -- 会社コード
    p_job_type      IN  VARCHAR2,        -- ジョブ種別
    p_proc_type     IN  VARCHAR2,        -- 処理種別
    p_result        IN  VARCHAR2,        -- 処理結果
    p_ret_code      OUT NUMBER);         -- 処理結果コード


/*******************************************************************************
  タイプ : パッケージ
  機能   : 会計連携処理結果登録
  概要   : 会計連携バッチの処理結果を登録する。
  名前   : C_F1602Q
  履歴   :
    2015-05-11  FW)SHIMIZU    新規作成  V1.001
*******************************************************************************/
FUNCTION fn_F1602q_main(
  p_jobcode           IN  VARCHAR2,       -- ジョブコード
  p_execute_datetime  IN  VARCHAR2,       -- 実行日時
  p_log_directory     IN  VARCHAR2,       -- ログ出力ディレクトリ
  p_ccn               IN  ccn.ccn%TYPE,   -- 会社コード
  p_job_type          IN  VARCHAR2,       -- ジョブ種別
  p_proc_type         IN  VARCHAR2,       -- 処理種別
  p_result            IN  VARCHAR2        -- 処理結果
) RETURN NUMBER
IS

  v_ret_code          VARCHAR2(1);        -- 処理結果コード
  v_save_active_proc  CHAR(30);           -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_F1602q_main';

  -- 開始ログを出力
  g_log_file_name :=
    p_execute_datetime || '_' || c_program_name || '_' || p_jobcode
      || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログを出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】JOB_TYPE[' || p_job_type || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】PROC_TYPE[' || p_proc_type || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】RESULT[' || p_result || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  pr_main(p_jobcode, p_ccn, p_job_type, p_proc_type, p_result, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end,
      NULL);

  ELSE

    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, SQLERRM);

  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- 例外異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_sqlerr, NULL);

    RETURN c_ret_code_error;

END fn_F1602q_main;

PROCEDURE write_debug_log
IS
BEGIN
  IF g_debug_log = c_flag_yes THEN
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '[DEBUG]' || g_buffer);
  END IF;
END write_debug_log;

PROCEDURE pr_update_create_result(
  p_ccn      c_w201d.ccn%TYPE,
  p_ym       c_w201d.ym%TYPE,
  p_job_type c_w201d.job_type%TYPE,
  p_res_code c_w201d.journal_crt_res_code%TYPE)
IS
  v_save_active_proc  CHAR(30);        -- 実行中プロシジャ名退避領域
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_regist_result';

  UPDATE c_w201d
     SET journal_crt_comp_dtm = SYSDATE,
         journal_crt_res_code = p_res_code,
         lock_date            = TRUNC(SYSDATE),
         lock_time            = TO_CHAR(SYSDATE, c_lock_time_format),
         update_dtm           = TO_CHAR(SYSDATE, c_update_dtm_format),
         update_program       = c_program_name,
         update_id            = c_opr_bat
   WHERE ccn      = p_ccn
     AND ym       = p_ym
     AND job_type = p_job_type;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_update_create_result;

PROCEDURE pr_update_regist_result(
  p_ccn      c_w201d.ccn%TYPE,
  p_ym       c_w201d.ym%TYPE,
  p_job_type c_w201d.job_type%TYPE,
  p_res_code c_w201d.journal_reg_res_code%TYPE)
IS
  v_save_active_proc  CHAR(30);        -- 実行中プロシジャ名退避領域
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_regist_result';

  UPDATE c_w201d
     SET journal_reg_comp_dtm = SYSDATE,
         journal_reg_res_code = p_res_code,
         lock_date            = TRUNC(SYSDATE),
         lock_time            = TO_CHAR(SYSDATE, c_lock_time_format),
         update_dtm           = TO_CHAR(SYSDATE, c_update_dtm_format),
         update_program       = c_program_name,
         update_id            = c_opr_bat
   WHERE ccn      = p_ccn
     AND ym       = p_ym
     AND job_type = p_job_type;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_update_regist_result;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 引数のエラーチェックを行い、会計連携バッチの処理結果を登録する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode     : IN  ジョブコード
    p_ccn         : IN  会社コード
    p_job_type    : IN  ジョブ種別
    p_proc_type   : IN  処理種別
    p_result      : IN  処理結果
    p_ret_code    : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode       IN  VARCHAR2,        -- ジョブコード
  p_ccn           IN  ccn.ccn%TYPE,    -- 会社コード
  p_job_type      IN  VARCHAR2,        -- ジョブ種別
  p_proc_type     IN  VARCHAR2,        -- 処理種別
  p_result        IN  VARCHAR2,        -- 処理結果
  p_ret_code      OUT NUMBER           -- 処理結果コード
)
IS

  v_save_active_proc  CHAR(30);        -- 実行中プロシジャ名退避領域
  v_ym    VARCHAR2(6);                 -- 前月(YYYYMM)

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 入力引数ログを出力
  g_buffer := 'p_jobcode[' || p_jobcode || ']';
  write_debug_log();
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_job_type[' || p_job_type || ']';
  write_debug_log();
  g_buffer := 'p_proc_type[' || p_proc_type || ']';
  write_debug_log();
  g_buffer := 'p_result[' || p_result || ']';
  write_debug_log();

  -- 業務日付から処理対象年月(前月)を取得
  v_ym := TO_CHAR(ADD_MONTHS(g_peve_date, -1), c_ym_format);

  IF p_proc_type = c_proc_crt THEN
    -- 仕訳作成処理結果更新
    pr_update_create_result(p_ccn, v_ym, p_job_type, p_result);
  ELSIF p_proc_type = c_proc_reg THEN
    -- 仕訳登録処理結果更新
    pr_update_regist_result(p_ccn, v_ym, p_job_type, p_result);
  END IF;

  -- 正常終了を設定
  p_ret_code := c_ret_code_ok;
  -- コミット
  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- ロールバック
    ROLLBACK;
    -- 異常終了を設定
    p_ret_code := c_ret_code_error;
    RETURN;

END pr_main;

END C_F1602Q;
/
