CREATE OR REPLACE PACKAGE C_B0501Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : ＭＰＳ／ＭＲＰ起動メイン処理
  概要   : ＭＰＳ／ＭＲＰをバッチ実行する
  名前   : C_B0501Q
  履歴   :
    2009-12-10  CR)TAKEUCHI  新規作成
*******************************************************************************/
  PROCEDURE pr_b0501Q_Main(
    p_jobcode               IN VARCHAR2,
    p_execute_datetime      IN VARCHAR2,
    p_detail_log_dir        IN VARCHAR2,
    p_ccn                   IN mrp_job.ccn%TYPE,
    p_mrp_cycle             IN mrp_job.mrp_cycle_id%TYPE,
    p_mps_type              IN mrp_job.mps_type%TYPE DEFAULT ' ',
    p_execute_kbn           IN VARCHAR2 DEFAULT ' '
    );

  PROCEDURE pr_b0501Q_OnlineMain(
    p_jobcode               IN VARCHAR2,
    p_execute_datetime      IN VARCHAR2,
    p_detail_log_dir        IN VARCHAR2,
    p_ccn                   IN mrp_job.ccn%TYPE,
    p_mrp_cycle             IN mrp_job.mrp_cycle_id%TYPE,
    p_mps_type              IN mrp_job.mps_type%TYPE DEFAULT ' '
    );

END C_B0501Q;
/
CREATE OR REPLACE PACKAGE BODY C_B0501Q IS

  ----------------------------------------------------------<< 共通設定項目 >>

  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5) := 'X003I';  -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)

  -- ログファイル関連
  c_log_ext                 CONSTANT  VARCHAR2(4) := '.log';
  g_file_name                         VARCHAR2(100);

  -- システム日付
  g_sysdate                           VARCHAR2(14);

  -- 運用日付
  g_userdate                          DATE;

  -- 運用月
  g_usermonth                         NUMBER(6);

  -- MRP基準日
  g_basedate                          DATE;

  -- 実行中プロシジャ名
  g_active_proc                       VARCHAR2(30);

  ----------------------------------------------------------<<ＰＧ別変更項目 >
  -- ローカルファンクション戻り値
  ex_return_no_data             EXCEPTION;                        -- データなし
  ex_return_error               EXCEPTION;                        -- 異常終了

  -- プログラム名
  c_program_name             CONSTANT VARCHAR2(8) := 'C_B0501Q';

  -- プログラム名
  c_execute_kbn              CONSTANT VARCHAR2(8) := 'ONLINE';

  -- MPSのMPS_TYPE文字列
  c_mps_mps_type             CONSTANT VARCHAR2(3) := 'CUR';

  -- 作業領域
  g_buffer                    VARCHAR2(1024);

  --関数名

  --メイン関数
  PROCEDURE pr_main_proc(
    p_jobcode         IN VARCHAR2,
    p_ccn             IN mrp_job.ccn%TYPE,
    p_mrp_cycle       IN mrp_job.mrp_cycle_id%TYPE,
    p_mps_type        IN mrp_job.mps_type%TYPE
    );

/*******************************************************************************
  タイプ ： プロシジャ
  機能   ： ＭＲＰ起動メイン
  概要   ： ＭＲＰをバッチ処理で起動する。
  名前   ： pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
  p_jobcode               ：ジョブコード
  p_execute_datetime      ：実行日時(YYYYMMDDHH24MISS)
  p_ccn                   ：会社コード
  p_mrp_cycle             ：MRPサイクル
  p_mps_type              ：MPSタイプ
*******************************************************************************/
PROCEDURE pr_b0501Q_OnlineMain(
  p_jobcode               IN VARCHAR2,
  p_execute_datetime      IN VARCHAR2,
  p_detail_log_dir        IN VARCHAR2,
  p_ccn                   IN mrp_job.ccn%TYPE,
  p_mrp_cycle             IN mrp_job.mrp_cycle_id%TYPE,
  p_mps_type              IN mrp_job.mps_type%TYPE DEFAULT ' '
  )
IS

  -- ファンクション名
  c_function_name             CONSTANT CHAR(30) := 'pr_b0501Q_OnlineMain';
  v_save_active_proc          VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  ------------------------------------------
  -- 実行プロシジャ情報設定
  ------------------------------------------
  -- 実行中プロシジャ名を設定
  g_active_proc := c_function_name;

  ------------------------------------------
  -- MRPの起動
  ------------------------------------------
  pr_b0501Q_Main(
    p_jobcode,
    p_execute_datetime,
    p_detail_log_dir,
    p_ccn,
    p_mrp_cycle,
    p_mps_type,
    c_execute_kbn
    );

END pr_b0501Q_OnlineMain;

/*******************************************************************************
  タイプ ： プロシジャ
  機能   ： ＭＲＰ起動メイン
  概要   ： ＭＲＰをバッチ処理で起動する。
  名前   ： pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
  p_jobcode               ：ジョブコード
  p_execute_datetime      ：実行日時(YYYYMMDDHH24MISS)
  p_ccn                   ：会社コード
  p_mrp_cycle             ：MRPサイクル
  p_mps_type              ：MPSタイプ
*******************************************************************************/
PROCEDURE pr_b0501Q_Main(
  p_jobcode               IN VARCHAR2,
  p_execute_datetime      IN VARCHAR2,
  p_detail_log_dir        IN VARCHAR2,
  p_ccn                   IN mrp_job.ccn%TYPE,
  p_mrp_cycle             IN mrp_job.mrp_cycle_id%TYPE,
  p_mps_type              IN mrp_job.mps_type%TYPE default ' ',
  p_execute_kbn           IN VARCHAR2 DEFAULT ' '
  )
IS
  -- ファンクション名
  c_function_name             CONSTANT CHAR(30) := 'pr_b0501Q_Main';
  v_save_active_proc          VARCHAR2(30);             -- 退避実行中プロシジャ名

  -- オンライン起動待機状態解除
  PROCEDURE pr_ResetMrpStatus
  IS
  BEGIN
    UPDATE mrp_cyc
    SET cyc_user_alpha2 = NVL(RTRIM(NVL(SUBSTR(cyc_user_alpha2,1,1),' ') || ' ' || SUBSTR(cyc_user_alpha2,3)),' ')
    WHERE ccn = p_ccn
      AND mps_type = p_mps_type
      AND mrp_cycle_id = p_mrp_cycle;
  END pr_ResetMrpStatus;

BEGIN

  ------------------------------------------
  -- 実行プロシジャ情報設定
  ------------------------------------------
  -- 実行中プロシジャ名を設定
  g_active_proc := c_function_name;

  ------------------------------------------
  -- システムセッティング
  ------------------------------------------
  glovia.system('BAT','');

  ------------------------------------------
  -- 共通初期処理
  ------------------------------------------
  -- 開始ログ出力
  g_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.PR_CREATELOG( p_ccn, p_detail_log_dir, g_file_name);
  C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 業務日付取得
  g_userdate := C_X9101Q.FN_GET_PEVE_DATE( p_ccn );

  -- 業務日付ログ出力
  g_buffer := '処理日 = ' || to_char(g_userdate, 'YYYY-MM-DD');
  C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 会社コードログ出力
  g_buffer := 'CCN = ' || p_ccn;
  C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- MRP_CYCLEログ出力
  g_buffer := 'MRP_CYCLE = ' || NVL(p_mrp_cycle,' ');
  C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- MPS_TYPEログ出力
  g_buffer := 'MPS_TYPE = ' || NVL(p_mps_type,' ');
  C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  ------------------------------------------
  -- メイン処理
  ------------------------------------------
  BEGIN
    IF p_mps_type = c_mps_mps_type THEN
      UPDATE MRP_CYC
        SET as_of_date = g_userdate
        WHERE ccn          = p_ccn
          AND mps_type     = p_mps_type
          AND mrp_cycle_id = p_mrp_cycle;
    END IF;

    PR_MAIN_PROC(p_jobcode, p_ccn, p_mrp_cycle, p_mps_type);

    -- MRP待機状態解除
    IF p_execute_kbn = c_execute_kbn THEN
      pr_ResetMrpStatus;
    END IF;

    -- コミット
    COMMIT;

    -- 終了ログ
    C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  EXCEPTION
    WHEN ex_return_error THEN

      -- ロールバック
      ROLLBACK;

      -- 異常終了ログの出力
      C_X9141Q.PR_WRITELOG(c_program_name,g_active_proc,c_messageid_abort_end, NULL);
  END;

EXCEPTION
  WHEN OTHERS THEN
    -- ロールバック
    ROLLBACK;
    -- 例外異常終了ログの出力
    C_X9141Q.PR_WRITELOG( c_program_name ,g_active_proc, c_messageid_sqlerr, NULL);

END pr_b0501Q_Main;

/*******************************************************************************
  タイプ ： プロシジャ
  機能   ： ＭＲＰ主処理
  概要   ： ＭＲＰを実行し、ＭＲＰがｶ完了するまで待つ
  名前   ： pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
  p_jobcode       ： ジョブコード
  p_ccn           ： 会社コード
  p_mrp_cycle     ： MRPサイクル
  p_mps_type      ： MPSタイプ
*******************************************************************************/
PROCEDURE pr_main_proc(
  p_jobcode       IN VARCHAR2,
  p_ccn           IN mrp_job.ccn%TYPE,
  p_mrp_cycle     IN mrp_job.mrp_cycle_id%TYPE,
  p_mps_type      IN mrp_job.mps_type%TYPE
  )
IS
  --共通設定処理

  --ファンクション名
  c_function_name           CONSTANT CHAR(30) := 'pr_main_proc';
  v_save_active_proc        VARCHAR2(30);             -- 退避実行中プロシジャ名

  ---------------------
  -- MRPのステータス検索
  CURSOR  cur_mrp_jpb (
    x_ccn           mrp_job.ccn%TYPE,
    x_mrp_cycle     mrp_job.mrp_cycle_id%TYPE,
    x_mps_type      mrp_job.mps_type%TYPE)
  IS
    SELECT
      abort_flag,
      netting_completed_flag,
      err_mesg_text
    FROM   mrp_job
    WHERE ccn          = x_ccn
      AND mps_type     = x_mps_type
      AND mrp_cycle_id = x_mrp_cycle;

  v_mrp_job                       cur_mrp_jpb%ROWTYPE;
  v_item_count                    NUMBER;
  v_flag                          NUMBER(1)    := 0;
  v_sysdate_start                 DATE;
  v_sysdate_lapsed                DATE;

  c_flag_execute            CONSTANT NUMBER := 1;
  c_flag_exit_error         CONSTANT NUMBER := 2;
  c_flag_exit_end           CONSTANT NUMBER := 0;

  c_sleep_time              CONSTANT NUMBER := 5;
BEGIN

  ------------------------------------------
  -- 実行プロシジャ情報設定
  ------------------------------------------
  -- 実行中プロシジャ名を設定
  v_save_active_proc  := g_active_proc;
  g_active_proc := c_function_name;

  ------------------------------------------
  -- MRP処理
  ------------------------------------------
  /* 対象データ品目が存在するかチェック */
  IF p_mps_type = ' ' THEN
    SELECT COUNT(ccn)
     INTO  v_item_count
    FROM  p_mpitem
    WHERE ccn        = p_ccn
      AND mrp_or_mps = 'R';
  ELSE
    SELECT COUNT(ccn)
      INTO  v_item_count
    FROM  p_mpitem
    WHERE ccn        = p_ccn
      AND mrp_or_mps = 'S';
  END IF;

  IF v_item_count > 0 THEN

    -- MRP実行
    C_B0502Q.MRP_MPS(p_ccn, p_mps_type, p_mrp_cycle, p_jobcode, '1');

    -- MRP完了待ち
    WHILE v_flag = c_flag_exit_end LOOP

      sys.dbms_lock.sleep (c_sleep_time);
      v_flag := c_flag_execute;

      FOR v_mrp_job IN cur_mrp_jpb (p_ccn, p_mrp_cycle, p_mps_type) LOOP

        IF v_mrp_job.abort_flag = 'Y' THEN
          v_flag := c_flag_exit_error;

          C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_freemsg, v_mrp_job.err_mesg_text);

          RAISE ex_return_error;

        END IF;

        IF (v_mrp_job.abort_flag             != 'Y') AND
           (v_mrp_job.netting_completed_flag != 'Y') THEN
           v_flag := c_flag_exit_end;
        END IF;
      END LOOP;

      v_sysdate_lapsed  := SYSDATE;

      IF v_sysdate_lapsed >= (v_sysdate_start + 12/24) THEN
        v_flag := c_flag_exit_error;
        C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_freemsg, 'Passes for 2 hours');

        RAISE ex_return_error;

      END IF;

    END LOOP;
  ELSE
    g_buffer := '計算対象品目なし';
    C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc , c_messageid_freemsg ,g_buffer );
  END IF;

  ------------------------------------------
  -- 実行プロシジャ情報復元
  ------------------------------------------
  -- 実行中プロシジャ名を設定
  g_active_proc := v_save_active_proc;

EXCEPTION
  WHEN ex_return_error THEN

    -- 実行中プロシジャ名を設定
    g_active_proc := v_save_active_proc;

    RAISE ex_return_error;
END pr_main_proc;

END C_B0501Q;
/
