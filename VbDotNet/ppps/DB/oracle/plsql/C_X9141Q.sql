CREATE OR REPLACE PACKAGE C_X9141Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチログ出力関数郡
  概要   : バッチ処理時の実行ログファイルを扱う関数の集合
  名前   : C_X9141Q
  履歴   :
    2009-12-10  CR)TAKEUCHI   新規作成
    2017-10-01  CR)TATAMI     ログファイルのExistsチェックを追加
*******************************************************************************/

  PROCEDURE pr_createlog(
      p_ccn             IN  VARCHAR2
    , p_detail_log_dir  IN  VARCHAR2
    , p_filename        IN  VARCHAR2
    , p_mode            IN  VARCHAR2 DEFAULT 'W'
    );

  PROCEDURE pr_writelog(
      p_mainfunc        IN  VARCHAR2
    , p_function        IN  VARCHAR2
    , p_messageid       IN  VARCHAR2
    , p_message         IN  VARCHAR2  );

  PROCEDURE pr_existslog(
      p_ccn             IN  VARCHAR2
    , p_detail_log_dir  IN  VARCHAR2
    , p_filename        IN  VARCHAR2
    , p_result          OUT BOOLEAN
    );

END C_X9141Q;
/
CREATE OR REPLACE PACKAGE BODY C_X9141Q IS

  --<< 共通設定項目 >>

  -- バッチ制御用メッセージＩＤ
  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5) := 'X003I';  -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)

  -- ログファイル出力先
  c_dlmt      CONSTANT  CHAR(1) := '/';                             -- パス区切り文字

  --<<ＰＧ別変更項目 >
  -- プログラム名
  g_program_name           CONSTANT VARCHAR2(8) := 'C_X9141Q';

  -- ファイル名
  g_buffer                          VARCHAR2(1024);

  -- 作業領域
  g_filedir                             VARCHAR2(1024);
  g_filename                            VARCHAR2(1024);

  --<< 関数 >>

  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： ログファイル作成
    概要   ： 指定されたファイル名でログファイルを作成する
    名前   ： pr_createlog
    ------------------------------------------------------------------------------
    パラメタ一覧
    p_ccn             ： ccn
    p_detil_log_dir   ： ログファイル名
    p_filename        ： ファイル名
    p_mode            ： モード
  *******************************************************************************/
  PROCEDURE pr_createlog(
      p_ccn             IN  VARCHAR2
    , p_detail_log_dir  IN  VARCHAR2
    , p_filename        IN  VARCHAR2
    , p_mode            IN  VARCHAR2 DEFAULT 'W'
    )
  IS
    v_file  utl_file.file_type;
  BEGIN
    IF SUBSTR(p_detail_log_dir,LENGTH(p_detail_log_dir),1) = c_dlmt THEN
      g_filedir  := p_detail_log_dir || p_ccn ;
    ELSE
      g_filedir  := p_detail_log_dir || c_dlmt || p_ccn ;
    END IF;
    g_filename := p_filename;
    v_file := UTL_FILE.FOPEN( g_filedir, g_filename, p_mode );
    utl_file.fclose( v_file );
  END pr_createlog;

  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： ログ出力
    概要   ： ログファイルにログを出力する
    名前   ： PR_WRITELOG
    ------------------------------------------------------------------------------
    パラメタ一覧
    p_MainFunc    : 親プログラムID
    p_Function    : 自ファンクションID
    p_messageid   : メッセージコード
    p_Msg         : メッセージ
  *******************************************************************************/
  PROCEDURE pr_writelog(
      p_mainfunc        IN  VARCHAR2
    , p_function        IN  VARCHAR2
    , p_messageid       IN  VARCHAR2
    , p_message         IN  VARCHAR2
    )
  IS
    v_file            utl_file.file_type;
    v_sqlcode         NUMBER;
    v_errmsg          VARCHAR2(256);
    v_sysdate         VARCHAR2(50)          := TO_CHAR(SYSDATE,'YYYY.MM.DD HH24:MI:SS');
    v_dir             VARCHAR2(256)         := NULL;
    v_filename        VARCHAR2(256)         := NULL;
    v_cnt             NUMBER                := 0;
  BEGIN
    v_file := utl_file.fopen( g_filedir, g_filename, 'A' );
    IF p_messageid = c_messageid_freemsg THEN
      UTL_FILE.PUTF( v_file, '%s %s %s %s %s\n', p_mainfunc, p_function, v_sysdate, p_messageid, p_message );
      UTL_FILE.FCLOSE( v_file );
    ELSIF p_messageid = c_messageid_sqlerr THEN
      v_sqlcode := SQLCODE;
      v_errmsg  := SUBSTR( SQLERRM, 1, 255 );
      UTL_FILE.PUTF( v_file, '%s %s %s %s %s\n', p_mainfunc, p_function, v_sysdate, p_messageid, v_errmsg );
      UTL_FILE.FCLOSE( v_file );
    ELSE
      UTL_FILE.PUTF( v_file, '%s %s %s %s %s\n', p_mainfunc, p_function, v_sysdate, p_messageid, p_message );
      UTL_FILE.FCLOSE( v_file );
    END IF;
  END pr_writelog;

  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： ログファイルの確認
    概要   ： ログファイルにログを確認する
    名前   ： PR_EXISTSLOG
    ------------------------------------------------------------------------------
    パラメタ一覧
    p_ccn             ： ccn
    p_detil_log_dir   ： ログファイル名
    p_filename        ： ファイル名
    p_result          ： 結果（TRUE = ファイルあり / FALSE = ファイルなし）
  *******************************************************************************/
  PROCEDURE pr_existslog(
      p_ccn             IN  VARCHAR2
    , p_detail_log_dir  IN  VARCHAR2
    , p_filename        IN  VARCHAR2
    , p_result          OUT BOOLEAN
    )
    IS
      v_file_size   NUMBER;
      v_block_size  NUMBER;
  BEGIN
    IF SUBSTR(p_detail_log_dir,LENGTH(p_detail_log_dir),1) = c_dlmt THEN
      g_filedir  := p_detail_log_dir || p_ccn ;
    ELSE
      g_filedir  := p_detail_log_dir || c_dlmt || p_ccn ;
    END IF;
    g_filename := p_filename;
    utl_file.FGETATTR(g_filedir, g_filename, p_result, v_file_size, v_block_size);
  END pr_existslog;

END C_X9141Q;
/
