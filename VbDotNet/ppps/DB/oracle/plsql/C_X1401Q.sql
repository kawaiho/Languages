CREATE OR REPLACE PACKAGE C_X1401Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : Mビュー更新
  概要   : マテリアライズドビューを更新する。
  名前   : C_X1401Q
  履歴   :
    2017-10-29  FW)ITO  新規作成  V1.000
*******************************************************************************/

  -- マテビュー更新
  PROCEDURE pr_x1401q_main(
      p_job_code        IN   VARCHAR2
    , p_batch_date      IN   VARCHAR2
    , p_log_directory   IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_mview_id        IN   VARCHAR2
  );

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_X1401Q;
/

CREATE OR REPLACE PACKAGE BODY C_X1401Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_X1401Q';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- エラーメッセージ定義
  c_messageid_E0339         CONSTANT VARCHAR2(5)   := 'E0339';
  c_message_E0339           CONSTANT VARCHAR2(200) := '必須パラメタが設定されていません。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

 ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_execute_datetime       VARCHAR2(14);
  g_buffer                 VARCHAR2(1024);             -- 作業領域

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  PROCEDURE pr_main(
      p_mview_id      IN   VARCHAR2
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : マテビュー処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_x1401q_main
  戻り値 : なし
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code         : IN   ジョブコード
    p_batch_date       : IN   バッチ実行日時
    p_log_directory    : IN   ログディレクトリ
    p_ccn              : IN   会社コード
    p_mview_id         : IN   マテビューID
*******************************************************************************/
PROCEDURE pr_x1401q_main(
      p_job_code        IN   VARCHAR2
    , p_batch_date      IN   VARCHAR2
    , p_log_directory   IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_mview_id        IN   VARCHAR2
)
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード

  v_input_param_err_flg     NUMBER(1) := 0;     -- パラメタチェック用フラグ
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_X1401Q_main';
  g_execute_datetime := TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
  
  -- 開始ログを出力
  v_log_file_name := p_batch_date || '_' || c_program_name || '_' || p_job_code || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  g_buffer := '【処理開始】マテビュー更新';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer);

  -- 起動日次ログを出力
  g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】ジョブコード[' || p_job_code || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】バッチ起動年月日[' || p_batch_date || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】ログディレクトリ[' || p_log_directory || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】会社コード[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】マテビューID[' || p_mview_id || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- パラメタ必須チェック
  IF p_job_code         IS NULL THEN  -- ジョブコード
    v_input_param_err_flg := 1;
  ELSIF p_batch_date    IS NULL THEN  -- バッチ起動年月日
    v_input_param_err_flg := 1;
  ELSIF p_log_directory IS NULL THEN  -- ログディレクトリ
    v_input_param_err_flg := 1;
  ELSIF p_ccn IS NULL THEN            -- 会社コード
    v_input_param_err_flg := 1;
  ELSIF p_mview_id IS NULL THEN       -- マテビューID
    v_input_param_err_flg := 1;
  END IF;

  -- パラメタ必須チェックエラー時
  IF v_input_param_err_flg = 1 THEN
    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0339, c_message_E0339);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    RETURN;
  END IF;

  -- 主処理
  pr_main( 
    p_mview_id
  );
  
  -- 主処理
  pr_main( 
    p_mview_id
  );
  
  -- 正常終了ログを出力
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);

    RETURN;

END pr_X1401Q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : マテビューを更新する
  名前   : pr_main
  戻り値 : なし
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mview_id     : IN  マテビューID
*******************************************************************************/
PROCEDURE pr_main(
    p_mview_id        IN   VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_bef_count         NUMBER := 0;
  v_aft_count         NUMBER := 0;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  g_buffer := 'マテリアライズドビューを更新します(ID:' || p_mview_id || ')';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- マテビューを更新する
  dbms_mview.refresh(p_mview_id, 'c');

  g_buffer := 'マテリアライズドビューを更新しました(ID:' || p_mview_id || ')';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_main;

END C_X1401Q;
/
