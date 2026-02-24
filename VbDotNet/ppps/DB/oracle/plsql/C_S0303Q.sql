CREATE OR REPLACE PACKAGE C_S0303Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICS送信共通バッチ
  概要   : 追加/変更された手配仕入先マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
           【パス指定の方法】
              PeveMacs側：***_dir  (ディレクトリ)を使う
              TOPICS側  ：***_path (パス)を使う
              ※dirとpathの指定に注意！
  名前   : C_S0303Q
  履歴   :
    2017-10-18  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- TOPICS送信共通バッチ(コミットあり)
  PROCEDURE pr_s0303q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_topics_file_id           IN  VARCHAR2      -- 送信ファイルID
    , p_mas_loc_id               IN  VARCHAR2      -- TOPICS環境識別番号
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

  -- TOPICS送信共通バッチ(コミットなし)
  PROCEDURE pr_s0303q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_topics_file_id           IN  VARCHAR2      -- 送信ファイルID
    , p_mas_loc_id               IN  VARCHAR2      -- TOPICS環境識別番号
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );
  
  -- 主処理(バッチから呼出する時の入口）
  PROCEDURE pr_main(
      p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_topics_file_id           IN  VARCHAR2      -- 送信ファイルID
    , p_mas_loc_id               IN  VARCHAR2      -- TOPICS環境識別番号
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );


END C_S0303Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0303Q AS

  ------------------------------------
  -- グローバル共通定数定義
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0303Q';             -- PG名称
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0303q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0303q_sub_main';   -- コミットなし
  
  ----------------------------
  -- グローバル共通変数定義
  ----------------------------
  /*******共通定義(変更禁止）****************************************************************************************/
  /**/ --【共通定数のコピー】
  /**/ g_msg_id         CONSTANT C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID
  /**/ g_const_char     CONSTANT C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数(30)
  /**/ g_const_num      CONSTANT C_S9902Q.tbl_const_num  := C_S9902Q.g_tbl_const_num;    -- 数値型の定数(12,4)
  /**/ g_tbl_div_no     CONSTANT C_S9903Q.tbl_div_no     := C_S9903Q.g_tbl_div_no;       -- 区分コード
  /**/ g_tbl_div_dtl_no CONSTANT C_S9903Q.tbl_div_dtl_no := C_S9903Q.g_tbl_div_dtl_no;   -- 区分明細コード
  /**/ g_tbl_code_key1  CONSTANT C_S9903Q.tbl_code_key1  := C_S9903Q.g_tbl_code_key1;    -- コードキー1
  /**/ g_tbl_code_key2  CONSTANT C_S9903Q.tbl_code_key2  := C_S9903Q.g_tbl_code_key2;    -- コードキー2
  /**/
  /**/ --【共通情報】
  /**/ g_sub_program_name          CHAR(30)       := NULL;         -- 実行中サブプログラム名
  /**/ g_sys_info                  C_S9910Q.rec_sys_info;          -- システム共通情報
  /**/ g_exe_timestamp             TIMESTAMP      := NULL;         -- 実行時間記録用の変数
  /**/ 
  /**/ --【各プロシージャで使用する変数】
  /**/ g_buffer                    VARCHAR2(1024) := NULL;         -- 作業領域
  /**/ g_debug_buffer              VARCHAR2(2048) := NULL;         -- デバッグ情報
  /**/ g_peve_date                 DATE           := NULL;         -- peve業務日付
  /**/ g_exe_user_id               c_s104d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_yes_flg                   CONSTANT VARCHAR2(30)  := g_const_char('c_yes_flg').val;
  
    -- TOPICS連携のファイル操作パターン
  c_ptn_from_name             CONSTANT NUMBER(1)     := 1;      -- 送信元ファイル名
  c_ptn_re_name               CONSTANT NUMBER(1)     := 2;      -- リネーム後の送信元ファイル名
  c_ptn_send_topics           CONSTANT NUMBER(1)     := 3;      -- TOPICSサーバにコピー時
  c_ptn_rename_topics         CONSTANT NUMBER(1)     := 4;      -- リネーム後のTOPICSサーバのファイル名
  c_ptn_send_ftp_topics       CONSTANT NUMBER(1)     := 5;      -- FTPで直接TOPICSサーバに送信するファイル名
  c_ptn_rename_ftp_topics     CONSTANT NUMBER(1)     := 6;      -- FTPでTOPICSサーバに送信した後にリネームするファイル名
  c_ptn_backup                CONSTANT NUMBER(1)     := 8;      -- バックアップのファイル名(正常時)
  c_ptn_err                   CONSTANT NUMBER(1)     := 9;      -- バックアップのファイル名(異常時)
  
  -- TOPICS連携の送信フォルダ・バックアップフォルダの取得
  c_mas_loc_all               CONSTANT VARCHAR2(3)            := g_const_char('c_all').val;                             -- MAS_LOC
  c_code_key1                 CONSTANT c_x107d.code_key1%TYPE := g_tbl_code_key1('c_topics_link_dir_key1').val;         -- 汎用マスタ    ：コードキー１
  c_div_no                    CONSTANT c_a120d.div_no%TYPE    := g_tbl_div_no('c_div_topics_kankyo_no').val;            -- 区分明細マスタ：区分コード
  c_code_key1_err_bk          CONSTANT c_x107d.code_key1%TYPE := g_tbl_code_key1('c_topics_link_dir_errbk__key1').val;  -- 汎用マスタ    ：コードキー１(エラーバックアップ用)
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- TOPICS連携対象のファイルフォルダ取得
  CURSOR cur_topics_link(
      x_ccn            c_x107d.ccn%TYPE        -- 会社コード
  )
  IS
    SELECT
        div_dtl.free_alpha1         AS topics_mas_loc     -- TOPICS連携用マスタロケーション
      , code_mst.code_key2          AS kankyo_no          -- TOPICS環境識別番号
      , code_mst.characters_long1   AS send_dir           -- 送信フォルダ名
      , code_mst.characters_long3   AS bkup_dir           -- バックアップフォルダ名
      , code_mst.characters_long5   AS topics_dir         -- TOPICS共有フォルダ名
      , code_mst2.characters_long1  AS err_bk_dir         -- エラーバックアップフォルダ名
      , div_dtl.free_alpha2         AS send_ftp_flg       -- TOPICSサーバにFTPで送信するか？
    FROM
      c_x107d code_mst            /** [汎用マスタ] **/
      INNER JOIN  c_a120d div_dtl              /** [区分明細マスタ] **/
        ON  code_mst.ccn        = div_dtl.ccn
       AND  code_mst.code_key2  = div_dtl.div_dtl_no
      INNER JOIN  c_x107d code_mst2            /** [汎用マスタ](エラーバックアップ) **/
        ON  code_mst2.ccn       = div_dtl.ccn
       AND  code_mst2.code_key2 = div_dtl.div_dtl_no
    WHERE
           code_mst.ccn         = x_ccn               -- 会社コード
      AND  code_mst.mas_loc     = c_mas_loc_all       -- マスタロケーション
      AND  code_mst.code_key1   = c_code_key1         -- コードキー１
      AND  div_dtl.div_no       = c_div_no            -- 区分コード
      AND  code_mst2.code_key1  = c_code_key1_err_bk  -- コードキー１(エラーバックアップフォルダ)
    ORDER BY
        div_dtl.free_alpha1  ASC
  ;
  
  -- カーソルの取得結果を格納するテーブル（TOPICS連携対象の送信ファイルフォルダ一覧の取得結果）
  TYPE tbl_cur_link_type IS TABLE OF cur_topics_link%ROWTYPE INDEX BY PLS_INTEGER;
  g_tbl_topics_link_result  tbl_cur_link_type;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- TOPICS連携初期処理
  PROCEDURE pr_topics_link_init(
      p_ccn                IN  VARCHAR2                 -- 会社コード
    , p_out_message_cd     OUT VARCHAR2                 -- メッセージコード
    , p_out_result         OUT VARCHAR2                 -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );
  
  --TOPICS連携一時ファイルの存在確認
  PROCEDURE pr_chk_topics_link_file(
      p_send_dir           IN  VARCHAR2                 -- 送信先フォルダ
    , p_file_name          IN  VARCHAR2                 -- ファイル名
    , p_out_message_cd     OUT VARCHAR2                 -- メッセージコード
    , p_out_result         OUT VARCHAR2                 -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );
  
  -- TOPICS連携ファイル名作成
  PROCEDURE pr_create_file_name(
      p_operation_ptn      IN  NUMBER                   -- ファイル操作のパターン番号
    , p_topics_file_id     IN  VARCHAR2                 -- 送信ファイルID
    , p_rec_topics_info    IN  cur_topics_link%ROWTYPE  -- カーソルの取得結果
    , p_send_date_time     IN  VARCHAR2                 -- 送信日時
    , p_out_file_name      OUT VARCHAR2                 -- ファイル名
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );
  
  -- TOPICS連携ファイル操作
  PROCEDURE pr_file_operation(
      p_operation_ptn      IN  NUMBER                   -- ファイル操作のパターン番号
    , p_rec_topics_info    IN  cur_topics_link%ROWTYPE  -- カーソルの取得結果
    , p_from_file_name     IN  VARCHAR2                 -- 対象ファイル名
    , p_to_file_name       IN  VARCHAR2                 -- 送信先ファイル名
    , p_out_message_cd     OUT VARCHAR2                 -- メッセージコード
    , p_out_result         OUT VARCHAR2                 -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );
  
  -- TOPICS連携実行ログテーブル出力
  PROCEDURE pr_write_file_operation_log(
      p_ccn                IN  VARCHAR2                 -- 会社コード
    , p_reslut_ok_flg      IN  BOOLEAN                  -- 連携ファイル送信結果(TRUE:OK)
    , p_file_name          IN  VARCHAR2                 -- ファイル名
    , p_rec_topics_info    IN  cur_topics_link%ROWTYPE  -- カーソルの取得結果
    , p_out_message_cd     OUT VARCHAR2                 -- メッセージコード
    , p_out_result         OUT VARCHAR2                 -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS仕入先マスタ連携
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0303q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code             : IN  ジョブコード- 
    p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory        : IN  ログディレクトリ
    p_user_id              : IN  ユーザID
    p_ccn                  : IN  会社コード
    p_topics_file_id       : IN  送信ファイルID
    p_mas_loc_id           : IN  TOPICS環境識別番号
    p_out_message_cd       : OUT メッセージコード
    p_out_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0303q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_topics_file_id        IN  VARCHAR2
  , p_mas_loc_id            IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0303q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_topics_file_id
                      , p_mas_loc_id
                      , p_out_message_cd
                      , p_out_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN  COMMIT;
               ELSE  ROLLBACK;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0303q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS仕入先マスタ連携
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0303q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code             : IN  ジョブコード
    p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory        : IN  ログディレクトリ
    p_user_id              : IN  ユーザID
    p_ccn                  : IN  会社コード
    p_topics_file_id       : IN  送信ファイルID
    p_mas_loc_id           : IN  TOPICS環境識別番号
    p_out_message_cd       : OUT メッセージコード
    p_out_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0303q_sub_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_topics_file_id        IN  VARCHAR2
  , p_mas_loc_id            IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
)
IS
  v_is_true    BOOLEAN := FALSE;
BEGIN
  /*******共通定義(変更禁止）*******************/
  /**/  -- グローバル変数(入力パラメタ)初期化
  /**/  g_tbl_input_param.DELETE;
  /**/  g_exe_user_id := NULL;
  /**/  -- peve業務日付の取得とユーザIDの設定
  /**/  g_peve_date   := C_S9910Q.fn_get_peve_date(p_ccn);
  /**/  g_exe_user_id := p_user_id;
  /**/  -- 共通初期化処理と処理開始呼出
  /**/  C_S9910Q.pr_call_init ( g_sys_info, p_ccn, p_batch_date, p_log_directory, c_program_name, p_job_code, g_sub_program_name, g_const_char('c_log_type_date').val);
  /**/  C_S9910Q.pr_call_start( g_sys_info, c_call_procedure_sub_name, g_exe_timestamp, g_peve_date);
  /********************************************/
  
  -- パラメタ追加
  g_tbl_input_param(1).key          := 'ジョブコード[p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日[p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ[p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;
  
  g_tbl_input_param(4).key          := 'ユーザID[p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード[p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  g_tbl_input_param(6).key          := '送信ファイルID[p_topics_file_id]';
  g_tbl_input_param(6).value        := p_topics_file_id;
  g_tbl_input_param(6).not_null_flg := TRUE;
  
  g_tbl_input_param(7).key          := 'TOPICS環境識別番号[p_mas_loc_id]';
  g_tbl_input_param(7).value        := p_mas_loc_id;
  g_tbl_input_param(7).not_null_flg := FALSE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  
  IF v_is_true THEN
     -- 主処理
     pr_main(  p_ccn              -- 会社コード
             , NULL               -- ユーザID
             , p_topics_file_id   -- 送信ファイルID
             , p_mas_loc_id       -- TOPICS環境識別番号
             , p_out_message_cd   -- メッセージコード
             , p_out_result       -- 処理結果コード
            );
  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result, g_peve_date);
  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_out_message_cd, p_out_result);
    RETURN;
END pr_s0303q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 追加/変更された手配仕入先マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_user_id         : IN  ユーザID
    p_topics_file_id  : IN  送信ファイルID
    p_mas_loc_id      : IN  TOPICS環境識別番号
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn               IN  VARCHAR2
  , p_user_id           IN  VARCHAR2
  , p_topics_file_id    IN  VARCHAR2
  , p_mas_loc_id        IN  VARCHAR2
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
)
IS
  v_exe_flg            BOOLEAN       := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_is_true            BOOLEAN       := FALSE;
  v_is_skip            BOOLEAN       := FALSE;
  v_send_datetime      VARCHAR2(20)  := NULL;   -- 送信日時
  v_before_file_name   VARCHAR2(100) := NULL;   -- 変更前のファイル名
  v_after_file_name    VARCHAR2(100) := NULL;   -- 変更後のファイル名
  v_bk_file_name       VARCHAR2(100) := NULL;   -- バックアップファイル名
  v_log_file_name      VARCHAR2(100) := NULL;   -- ログに出力するファイル名
  v_exception          EXCEPTION;               -- ユーザ定義のEXCEPTION
  v_send_err_flg       BOOLEAN       := FALSE;  -- TOPICS送信エラーフラグ
BEGIN
  
  -- 他のバッチから呼ばれた場合の初期処理
  IF p_user_id IS NOT NULL THEN
     -- 各共通情報初期化
     /*******************************************************************/
     /**/ g_tbl_input_param.DELETE;
     /**/ g_exe_user_id := NULL;
     /**/ 
     /**/ -- peve業務日付、ユーザID、プログラムIDの設定
     /**/ g_peve_date   := C_S9910Q.fn_get_peve_date(p_ccn);
     /**/ g_exe_user_id := p_user_id;
     /**/ 
     /**/ -- システム共通情報の初期化
     /**/ g_sys_info.pg_name := c_program_name;
     /*******************************************************************/
     
     -- 処理開始
     C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
     
     -- パラメタチェック
     g_tbl_input_param(1).key          := '会社コード[p_ccn]';
     g_tbl_input_param(1).value        := p_ccn;
     g_tbl_input_param(1).not_null_flg := TRUE;
     
     g_tbl_input_param(2).key          := 'ユーザID[p_user_id]';
     g_tbl_input_param(2).value        := p_user_id;
     g_tbl_input_param(2).not_null_flg := TRUE;
     
     g_tbl_input_param(3).key          := '送信ファイルID[p_topics_file_id]';
     g_tbl_input_param(3).value        := p_topics_file_id;
     g_tbl_input_param(3).not_null_flg := TRUE;
     
     g_tbl_input_param(4).key          := 'TOPICS環境識別番号[p_mas_loc_id]';
     g_tbl_input_param(4).value        := p_mas_loc_id;
     g_tbl_input_param(4).not_null_flg := FALSE;
     
     -- パラメタ必須チェック
     C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
     v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
     
     IF NOT v_is_true THEN
       -- パラメタ必須チェックエラー
       RETURN;
     END IF;
  ELSE
    -- 処理開始
    C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  END IF;
  
  -- ■TOPICS連携初期処理(TOPICSサーバ送信対象取得)
  pr_topics_link_init(p_ccn, p_out_message_cd, p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN RETURN;
  END IF;
  
  -- ■TOPICS連携処理開始
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    /** DEBUG Memo
    /** [g_tbl_topics_link_result]の取得項目
      topics_mas_loc   [TOPICS連携用マスタロケーション]
      kankyo_no        [TOPICS環境識別番号]
      send_dir         [送信元フォルダ名]
      bkup_dir        [バックアップフォルダ名]
      topics_dir       [TOPICS共有フォルダ名]
    **/
    
    v_is_true := (    p_mas_loc_id = g_const_char('c_topics_blank_string').val
                   OR p_mas_loc_id IS NULL);
    -- 環境識別番号指定ありの場合
    IF ( NOT v_is_true ) THEN
      -- 指定された環境識別番号が一致しない場合は次のレコードを処理
      v_is_skip := NOT (p_mas_loc_id = g_tbl_topics_link_result(i).kankyo_no );
      CONTINUE  WHEN v_is_skip;
    END IF;
    
    -- ■送信元ファイル名取得  [IN ファイル名取得パターン], [IN 送信ファイルID], [IN TOPICSサーバ送信対象レコード], [IN 送信日時], [OUT ファイル名], [OUT 処理継続フラグ]
    pr_create_file_name(   c_ptn_from_name , p_topics_file_id, g_tbl_topics_link_result(i), NULL, v_before_file_name, v_exe_flg);
    
    -- 現在の時刻を取得
    v_send_datetime := TO_CHAR( SYSDATE, g_const_char('c_topics_senddate_format').val);
    
    -- ■TOPICS連携ファイルの存在確認
    pr_chk_topics_link_file(   g_tbl_topics_link_result(i).send_dir  -- IN 送信元ディレクトリ
                             , v_before_file_name                    -- IN 連携ファイル名(送信元ファイル名)
                             , p_out_message_cd
                             , p_out_result
                             , v_exe_flg
                           );
    
    -- 連携ファイルがない場合は送信処理をしない
    IF NOT (v_exe_flg) THEN
      g_buffer := ' 連携ファイルなし[TOPICS連携用MAS_LOC] : ' || g_tbl_topics_link_result(i).topics_mas_loc;
      C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
      CONTINUE;
    END IF;
    
    /***** TOPICSサーバ転送処理開始 ******/
    FOR j IN 1..1
    LOOP
       /** ■DBサーバの送信一時ファイルをリネーム **/
       -- 【ファイル名取得】
       pr_create_file_name( c_ptn_re_name, p_topics_file_id, g_tbl_topics_link_result(i), v_send_datetime, v_after_file_name, v_exe_flg);
       
       -- リネーム後のファイル名がバックアップファイル名として使われる
       v_bk_file_name := v_after_file_name;
       
       -- 【ファイル操作】  [IN ファイル名取得パターン], [IN TOPICSサーバ送信対象レコード], [IN 送信元ファイル名], [IN 送信先ファイル名], [IN 送信日時], [OUT 共通項目]
       pr_file_operation( c_ptn_re_name, g_tbl_topics_link_result(i), v_before_file_name, v_after_file_name, p_out_message_cd, p_out_result, v_exe_flg);
       IF NOT( v_exe_flg ) THEN EXIT;
       END IF;
       
       IF g_tbl_topics_link_result(i).send_ftp_flg = c_yes_flg THEN
         -- 【FTP送信する場合の処理】
         --  ①ファイル名取得
         v_before_file_name := v_after_file_name;
         
         pr_create_file_name( c_ptn_send_ftp_topics, p_topics_file_id, g_tbl_topics_link_result(i), v_send_datetime, v_after_file_name, v_exe_flg);
         
         /*** debug ***/
         g_debug_buffer := '種別:TOPICSサーバへFTPで送信';
         C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
         /*** debug ***/
         
         -- FTPエラー発生時にログ出力したいので、キャッチできるようにしている
         BEGIN
           --  ②FTP送信処理
           v_exe_flg := FALSE;
           C_S9912Q.pr_main(  p_ccn
                            , g_tbl_topics_link_result(i).topics_mas_loc     -- TOPICS連携用のマスタロケーション
                            , p_user_id
                            , FALSE              -- FTP受信
                            , TRUE               -- FTP送信
                            , v_before_file_name -- 送信元ファイル名
                            , v_after_file_name  -- 送信先ファイル名
                            , p_out_message_cd
                            , p_out_result
                            , v_exe_flg
                           );
           IF NOT( v_exe_flg ) THEN
             g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
             C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
             -- システムエラー対応
             g_debug_buffer := 'TOPICSサーバへFTP送信する処理で失敗しました。';
             C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
             p_out_message_cd := g_const_char('c_messageid_syserr').val;
             p_out_result     := g_const_char('c_result_error').val;
             EXIT;
           ELSE
             --  ③ファイル名取得（リネーム後の名称)
             v_before_file_name := v_after_file_name;
             pr_create_file_name( c_ptn_rename_topics, p_topics_file_id, g_tbl_topics_link_result(i), v_send_datetime, v_after_file_name, v_exe_flg);
             
             ------ TOPICS送受信実行履歴に出力するファイル名
             v_log_file_name    := v_after_file_name;
             
             --  ④リネーム処理
             C_S9912Q.pr_rename_main(  p_ccn
                                     , g_tbl_topics_link_result(i).topics_mas_loc     -- TOPICS連携用のマスタロケーション
                                     , p_user_id
                                     , v_before_file_name -- リネーム前のファイル名
                                     , v_after_file_name  -- リネーム後のファイル名
                                     , p_out_message_cd
                                     , p_out_result
                                     , v_exe_flg
                                    );
             
             IF NOT( v_exe_flg ) THEN
               g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
               C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
               -- システムエラー対応
               g_debug_buffer := 'TOPICSサーバのファイル名変更処理で失敗しました。';
               C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
               p_out_message_cd := g_const_char('c_messageid_syserr').val;
               p_out_result     := g_const_char('c_result_error').val;
               --2018.05.24 FTPエラー時もファイル名セットを追加 Start
               ------ TOPICS送受信実行履歴に出力するファイル名
               v_log_file_name    := v_after_file_name;
               --2018.05.24 FTPエラー時もファイル名セットを追加 End
               EXIT;
             END IF;
           END IF;
           
           -- ③処理結果確認(正常でない場合は処理終了）
           v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
           IF NOT( v_is_true ) THEN EXIT;
           END IF;
         EXCEPTION
           WHEN OTHERS THEN
             g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
             C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
             -- システムエラー対応
             g_debug_buffer := 'TOPICSサーバへFTP送信する処理で失敗しました。';
             C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
             p_out_message_cd := g_const_char('c_messageid_syserr').val;
             p_out_result     := g_const_char('c_result_error').val;
             v_exe_flg := FALSE;
               --2018.05.24 FTPエラー時もファイル名セットを追加 Start
               ------ TOPICS送受信実行履歴に出力するファイル名
               v_log_file_name    := v_after_file_name;
               --2018.05.24 FTPエラー時もファイル名セットを追加 End
             EXIT;
         END;
         
       ELSE
         -- ■DBサーバ→TOPICSフォルダにコピー
         -- 【ファイル名取得】
         v_before_file_name := v_after_file_name;
         pr_create_file_name( c_ptn_send_topics, p_topics_file_id, g_tbl_topics_link_result(i), v_send_datetime, v_after_file_name, v_exe_flg);
         
         -- 【ファイル操作】
         pr_file_operation( c_ptn_send_topics, g_tbl_topics_link_result(i), v_before_file_name, v_after_file_name, p_out_message_cd, p_out_result, v_exe_flg);
         IF NOT( v_exe_flg ) THEN EXIT;
         END IF;
         
         -- ■TOPICSフォルダのファイル名をリネーム
         -- 【ファイル名取得】
         v_before_file_name := v_after_file_name;
         pr_create_file_name( c_ptn_rename_topics, p_topics_file_id, g_tbl_topics_link_result(i), v_send_datetime, v_after_file_name, v_exe_flg);
         
         ------ TOPICS送受信実行履歴に出力するファイル名
         v_log_file_name    := v_after_file_name;
         
         -- 【ファイル操作】
         pr_file_operation( c_ptn_rename_topics, g_tbl_topics_link_result(i), v_before_file_name, v_after_file_name, p_out_message_cd, p_out_result, v_exe_flg);
         IF NOT( v_exe_flg ) THEN EXIT;
         END IF;
       END IF;
    END LOOP;
    /***** TOPICSサーバ転送処理終了 ******/
    
    -- ■TOPICS連携後の処理
    --    □【ファイル操作 OK】 正常終了用のフォルダへバックアップ
    --    □【ファイル操作 NG】 異常終了用のフォルダへバックアップ
    v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
    IF v_is_true THEN
      pr_file_operation( c_ptn_backup, g_tbl_topics_link_result(i), v_bk_file_name, v_bk_file_name, p_out_message_cd, p_out_result, v_exe_flg);
      
      -- ■戻り値を設定
      v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
      IF v_is_true THEN
        p_out_message_cd := NULL;
        p_out_result     := g_const_char('c_result_normal').val;
      END IF;
    ELSE
      pr_file_operation( c_ptn_err, g_tbl_topics_link_result(i), v_bk_file_name, v_bk_file_name, p_out_message_cd, p_out_result, v_exe_flg);
      -- 異常終了
      v_send_err_flg := TRUE;
    END IF;
    
    -- ■TOPICS連携実行ログテーブル出力
    pr_write_file_operation_log( p_ccn, v_is_true, v_log_file_name, g_tbl_topics_link_result(i), p_out_message_cd, p_out_result, v_exe_flg);
    
    --2018.05.24 FTPエラー時もファイル名セットを修正 Start
    -- ■戻り値を設定
    --    □【継続NG】TOPICS送信の結果をそのまま返す
    --    □【継続OK】TOPICS連携後の結果をセット
    IF v_send_err_flg THEN
      -- TOPIC送信で異常終了時
      RAISE v_exception;
    ELSIF v_exe_flg THEN
      p_out_message_cd := NULL;
      p_out_result     := g_const_char('c_result_normal').val;
    ELSE
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
      RETURN;
    END IF;
    --2018.05.24 FTPエラー時もファイル名セットを修正 End

  END LOOP;
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN v_exception THEN
    g_debug_buffer := '連携ファイルをTOPICSサーバに送信できませんでした。';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    p_out_message_cd := g_const_char('c_messageid_syserr').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携初期処理
  概要   : 汎用マスタからTOPICS連携対象フォルダのパスを取得する。
  名前   : pr_topics_link_init
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_topics_link_init(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- カーソルの結果を格納するレコード
  v_cur_rec      cur_topics_link%ROWTYPE;
  -- 固定文字(空白)
  v_null_string  VARCHAR2(1) := g_const_char('c_glovia_null_string').val;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_topics_link_init', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  g_is_err      := FALSE;
  
  -- TOPICS連携対象のファイルフォルダ取得
  OPEN cur_topics_link(p_ccn);
  LOOP
    -- カーソルから１行取り出す(取り出せなかったら処理を終了する）
    FETCH cur_topics_link INTO v_cur_rec; 
    EXIT WHEN  cur_topics_link%NOTFOUND;
    
    -- レコードチェック
    g_is_err := (    ( NVL(v_cur_rec.topics_mas_loc, v_null_string) =  v_null_string )
                  OR ( NVL(v_cur_rec.kankyo_no,      v_null_string) =  v_null_string )
                  OR ( NVL(v_cur_rec.send_dir,       v_null_string) =  v_null_string  )
                  OR ( NVL(v_cur_rec.bkup_dir,       v_null_string) =  v_null_string  )
                  OR ( NVL(v_cur_rec.topics_dir,     v_null_string) =  v_null_string  )
                  OR ( NVL(v_cur_rec.err_bk_dir,     v_null_string) =  v_null_string  )
                );
    IF g_is_err THEN
       -- エラーメッセージ出力
       g_buffer := '■エラー■ マスタに未設定項目があります。';
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := ' TOPICS連携用MAS_LOC(自由項目英字１) : ' || v_cur_rec.topics_mas_loc;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := ' 送信ファイルフォルダ名              : ' || v_cur_rec.send_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := ' バックアップフォルダ名              : ' || v_cur_rec.bkup_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := ' TOPICS共有フォルダ名                : ' || v_cur_rec.topics_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := ' エラーバックアップフォルダ名        : ' || v_cur_rec.err_bk_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       EXIT;
    END IF;
    
    /*** -- DEBUG -- ***/
    g_debug_buffer := '連携用マスタロケーション    : ' || v_cur_rec.topics_mas_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '環境識別番号                : ' || v_cur_rec.kankyo_no;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '送信ファイルフォルダ名      : ' || v_cur_rec.send_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := 'バックアップフォルダ名      : ' || v_cur_rec.bkup_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := 'TOPICS共有フォルダ名        : ' || v_cur_rec.topics_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := 'エラーバックアップフォルダ名: ' || v_cur_rec.err_bk_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    /*** -- DEBUG -- ***/
    
    -- カーソル取得結果を格納
    g_tbl_topics_link_result(cur_topics_link%ROWCOUNT) := v_cur_rec;
  END LOOP;
  
  -- 取得件数の確認
  IF NOT g_is_err THEN
    g_is_err := ( g_tbl_topics_link_result.COUNT = 0 );
  END IF;
  CLOSE cur_topics_link;
  
  /** 処理結果判定 **/
  -- マスタに未設定項目がある または カーソル取得結果が0件
  IF g_is_err THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0316').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  END IF;
  
  /*** -- DEBUG -- ***/
  g_debug_buffer := '■TOPICS連携対象の工場：' || TO_CHAR(g_tbl_topics_link_result.COUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  /*** -- DEBUG -- ***/
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF (cur_topics_link%ISOPEN) THEN
       CLOSE cur_topics_link;
    END IF; 
    RAISE;
END pr_topics_link_init;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携一時ファイルの存在確認
  概要   : TOPICS連携対象フォルダを参照し、連携前のファイルが存在しているかチェックする。
  名前   : pr_chk_topics_link_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_send_dir         : IN  送信先フォルダ
    p_file_name        : IN  ファイル名
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_chk_topics_link_file(
    p_send_dir           IN  VARCHAR2
  , p_file_name          IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_exist_flg    BOOLEAN := FALSE;         -- 連携ファイル存在フラグ
  v_file_size    NUMBER(5)  := 0;
  v_block_size   NUMBER(5)  := 0;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_chk_topics_link_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- ファイル存在チェック
  UTL_FILE.FGETATTR( p_send_dir, p_file_name, v_exist_flg ,v_file_size , v_block_size);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- ファイルが存在する場合のみ次の処理をする
  p_out_exe_flg    := v_exist_flg;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_chk_topics_link_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル名取得処理
  概要   : TOPICSサーバに送信する際のファイル名を取得する
  名前   : pr_create_file_name
--------------------------------------------------------------------------------
  パラメタ一覧
    p_operation_ptn    : IN  ファイル操作のパターン番号
    p_topics_file_id   : IN  送信ファイルID
    p_rec_topics_info  : IN  TOPICSサーバ送信対象レコード
    p_send_date_time   : IN  送信日時
    p_out_file_name    : OUT ファイル名
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_create_file_name(
    p_operation_ptn      IN  NUMBER
  , p_topics_file_id     IN  VARCHAR2
  , p_rec_topics_info    IN  cur_topics_link%ROWTYPE
  , p_send_date_time     IN  VARCHAR2
  , p_out_file_name      OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_wk_name          VARCHAR2(2)   := 'T_';   -- 作業中のファイル名に付与する文字
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_create_file_name', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  /**  処理パターン一覧
  /**  c_ptn_from_name        「1」  送信元ファイル名
  /**  c_ptn_re_name          「2」  リネーム後の送信元ファイル名
  /**  c_ptn_send_topics      「3」  TOPICSサーバにコピー時
  /**  c_ptn_rename_topics    「4」  リネーム後のTOPICSサーバのファイル名
  /**  c_ptn_send_ftp_topics  「5」  FTPでTOPICSサーバに送る時のファイル名
  /**  c_ptn_rename_ftp_topics「5」  FTPでTOPICSサーバに送信した後のファイル名(リネーム後のファイル名
  **/
  
  CASE p_operation_ptn
    WHEN  c_ptn_from_name  THEN
       -- 送信元ファイル名
       p_out_file_name :=    p_topics_file_id                                       --   送信ファイルID
                          || p_rec_topics_info.kankyo_no                            -- + 環境識別番号
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
      
    WHEN  c_ptn_re_name THEN
       -- リネーム後の送信元ファイル名
       p_out_file_name :=    v_wk_name                                              --   作業中の文字
                          || p_topics_file_id || p_rec_topics_info.kankyo_no        -- + 送信ファイルID + 環境識別番号
                          || '_' || p_send_date_time                                -- + _送信日時
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
                             
    WHEN  c_ptn_send_topics THEN
       /** TOPICSサーバにコピーする時のファイル名 **/
       p_out_file_name :=    v_wk_name                                              --   作業中の文字
                          || p_topics_file_id || p_rec_topics_info.kankyo_no        -- + 送信ファイルID + 環境識別番号
                          || '_' || p_send_date_time                                -- + _送信日時
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
       
    WHEN  c_ptn_rename_topics THEN
       /** リネーム後のTOPICSサーバのファイル名 **/
       p_out_file_name :=    p_topics_file_id || p_rec_topics_info.kankyo_no        --   送信ファイルID + 環境識別番号
                          ||  '_' || p_send_date_time                               -- + _送信日時
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
    
    WHEN  c_ptn_send_ftp_topics THEN
       /** 直接FTPでTOPICSサーバに送る場合のファイル名 **/
       p_out_file_name :=    v_wk_name                                              --   作業中の文字
                          || p_topics_file_id || p_rec_topics_info.kankyo_no        -- + 送信ファイルID + 環境識別番号
                          || '_' || p_send_date_time                                -- + _送信日時
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
    WHEN  c_ptn_rename_ftp_topics THEN
       /** FTPでTOPICSサーバに送った後にリネームする場合 **/
       p_out_file_name :=    p_topics_file_id || p_rec_topics_info.kankyo_no        --   送信ファイルID + 環境識別番号
                          ||  '_' || p_send_date_time                               -- + _送信日時
                          || g_const_char('c_topics_file_ext').val;                 -- + 拡張子
    
  END CASE;
    
  -- 処理終了  ※メッセージコードと処理結果コードは前回の処理結果を引継する為、設定しない(エラーは発生しない想定)
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, g_const_char('c_messageid_freemsg').val, g_const_char('c_result_normal').val);
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_create_file_name;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル操作処理
  概要   : 指定した操作パターンに応じて、ファイルのコピー、移動、リネームの
           いずれかを行う
           【パターン一覧】
              c_ptn_re_name       : [1] 一時ファイルをリネームするパターン
              c_ptn_send_topics   : [2] TOPICSサーバにコピーする時パターン
              c_ptn_rename_topics : [3] TOPICSサーバにファイルをリネームするパターン
              c_ptn_backup        : [0] 一時ファイルをバックアップするパターン
              c_ptn_err           : [9] エラーが発生した場合に一時ファイルを移動させるパターン
              ※当PGの定数で定義している
  名前   : pr_file_operation
--------------------------------------------------------------------------------
  パラメタ一覧
    p_operation_ptn    : IN  ファイル操作のパターン番号
    p_rec_topics_info  : IN  カーソルの取得結果
    p_from_file_name   : IN  対象ファイル名
    p_to_file_name     : IN  送信先ファイル名
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_file_operation(
    p_operation_ptn      IN  NUMBER
  , p_rec_topics_info    IN  cur_topics_link%ROWTYPE
  , p_from_file_name     IN  VARCHAR2
  , p_to_file_name       IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_file_accsess         UTL_FILE.FILE_TYPE;                -- ファイルアクセスのハンドル定義
  v_from_dir             VARCHAR2(100) := NULL;             -- 移動元ディレクトリ
  v_to_dir               VARCHAR2(100) := NULL;             -- 移動先ディレクトリ
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_file_operation', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 指定した操作パターンに応じて処理する
  CASE p_operation_ptn
    WHEN c_ptn_re_name       THEN  -- ディレクトリの設定
                                   v_from_dir := p_rec_topics_info.send_dir;
                                   v_to_dir   := v_from_dir;
                                   
                                   /*** debug ***/
                                   g_debug_buffer := '種別:DBサーバのリネーム';
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ファイル名：' || p_from_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ファイル名：' || p_to_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   /*** debug ***/
                                   
                                   -- 一時ファイルをリネーム
                                   UTL_FILE.FRENAME( v_from_dir, p_from_file_name, v_to_dir, p_to_file_name);
                                   
    WHEN c_ptn_send_topics   THEN  -- ディレクトリの設定
                                   v_from_dir := p_rec_topics_info.send_dir;
                                   v_to_dir   := p_rec_topics_info.topics_dir;
                                   
                                   /*** debug ***/
                                   g_debug_buffer := '種別:TOPICSサーバにコピー';
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ファイル名：' || p_from_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ファイル名：' || p_to_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   /*** debug ***/
                                   
                                   -- TOPICSサーバにコピー
                                   UTL_FILE.FCOPY( v_from_dir, p_from_file_name, v_to_dir, p_to_file_name);
                                   
    WHEN c_ptn_rename_topics THEN  -- ディレクトリの設定
                                   v_from_dir := p_rec_topics_info.topics_dir;
                                   v_to_dir   := v_from_dir;
                                   
                                   /*** debug ***/
                                   g_debug_buffer := '種別:TOPICSサーバのリネーム';
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ファイル名：' || p_from_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ファイル名：' || p_to_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   /*** debug ***/
                                   
                                   -- TOPICSサーバのファイルをリネーム
                                   UTL_FILE.FRENAME( v_from_dir, p_from_file_name, v_to_dir, p_to_file_name);
                                   
    WHEN c_ptn_backup        THEN  -- ディレクトリの設定
                                   v_from_dir := p_rec_topics_info.send_dir;
                                   v_to_dir   := p_rec_topics_info.bkup_dir;
                                   
                                   /*** debug ***/
                                   g_debug_buffer := '種別:バックアップフォルダ（完了）に移動';
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ファイル名  ：' || p_from_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ファイル名  ：' || p_to_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   /*** debug ***/
                                   
                                   -- バックアップフォルダ（完了）に移動
                                   UTL_FILE.FRENAME( v_from_dir, p_from_file_name, v_to_dir, p_to_file_name);
                                   
    WHEN c_ptn_err           THEN  -- ディレクトリの設定
                                   v_from_dir := p_rec_topics_info.send_dir;
                                   v_to_dir   := p_rec_topics_info.err_bk_dir;
                                   
                                   /*** debug ***/
                                   g_debug_buffer := '種別:バックアップフォルダ（エラー）に移動';
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動元ファイル名：' || p_from_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   g_debug_buffer := '移動先ファイル名：' || p_to_file_name;
                                   C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
                                   /*** debug ***/
                                   
                                   -- バックアップフォルダ（エラー）にコピー
                                   UTL_FILE.FRENAME( v_from_dir, p_from_file_name, v_to_dir, p_to_file_name);
  END CASE;
  
  IF p_operation_ptn = c_ptn_err THEN
    -- 処理終了(異常終了時はメッセージコードを変更しない）
    p_out_exe_flg := TRUE;

  ELSE
    -- 処理終了
    p_out_exe_flg := TRUE;
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
  END IF;
  
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 原因のエラーログを出力
    g_buffer := '◆オラクルエラー';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    -- 戻り値設定
    p_out_message_cd := CASE p_operation_ptn
                          WHEN  c_ptn_re_name       THEN  g_msg_id('c_msg_id_E0328').val
                          WHEN  c_ptn_send_topics   THEN  g_msg_id('c_msg_id_E0330').val
                          WHEN  c_ptn_rename_topics THEN  g_msg_id('c_msg_id_E0331').val
                          ELSE  g_msg_id('c_msg_id_E0332').val   -- バックアップでエラー
                        END;
    p_out_result     := g_const_char('c_result_error').val;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    RETURN;
END pr_file_operation;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携実行ログテーブル出力
  概要   : TOPICS連携実行ログテーブルに処理結果を出力する
  名前   : pr_write_file_operation_log
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_reslut_ok_flg    : IN  連携ファイル送信結果(TRUE:OK)
    p_file_name        : IN  ファイル名
    p_rec_topics_info  : IN  カーソルの取得結果
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_write_file_operation_log(
    p_ccn                IN  VARCHAR2
  , p_reslut_ok_flg      IN  BOOLEAN
  , p_file_name          IN  VARCHAR2
  , p_rec_topics_info    IN  cur_topics_link%ROWTYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  /**** 【自立型トランザクション】( 当処理のみ別のトランザクションで制御される )**/
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_max_try_num   NUMBER(1) := 1;          -- 初回失敗時のみ再登録を試す
  v_insert_data   c_s204d%ROWTYPE;         -- TOPICS送受信JOB実行履歴の空データ
  v_job_no        c_s204d.job_no%TYPE;     -- TOPICS送受信管理NOのワーク変数
  v_wk_result     NUMBER(1) := 0;          -- 採番処理の結果
  v_null_string   CHAR(1)   := g_const_char('c_glovia_null_string').val;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_write_file_operation_log', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  g_is_err      := FALSE;
  
  -- セーブポイント
  SAVEPOINT RE_START;
  
  -- TOPICS送受信管理NOの取得
  C_X9130Q.pr_get_topics_xfer_job_no(   p_ccn           -- IN  会社コード
                                      , g_exe_user_id   -- IN  ユーザID
                                      , c_program_name  -- IN  プログラム名
                                      , v_wk_result     -- OUT 処理結果
                                      , v_job_no        -- OUT TOPICS送受信管理NO
                                    );
  
  -- TOPICS送受信管理NOの取得に失敗した場合は最大試行回数まで取り直す
  g_is_err := NOT ( v_wk_result= 0 );
  IF g_is_err THEN
    -- 最大試行回数までセーブポイントから再開
    IF v_max_try_num > 0 THEN
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    ELSE
      -- 戻り値設定(異常終了）
      p_out_message_cd := g_msg_id('c_msg_id_E0320').val;
      p_out_result     := g_const_char('c_result_error').val;
      RETURN;
    END IF;
  ELSE
    -- 最大試行回数を初期化
    v_max_try_num := 1;
  END IF;
  
  -- 登録データ設定
  v_insert_data.job_no         := v_job_no;                                      -- TOPICS送受信管理NO
  v_insert_data.proc_name      := g_const_char('c_topics_job_name').val;         -- 処理名
  v_insert_data.file_name      := p_file_name;                                   -- ファイル名
  v_insert_data.transfer_div   := g_const_char('c_transfer_send').val;           -- 送受信区分
  v_insert_data.result_code    := CASE WHEN p_reslut_ok_flg                      -- 処理結果
                                    THEN  g_const_char('c_job_result_ok').val
                                    ELSE  g_const_char('c_job_result_error').val
                                  END;
  v_insert_data.total_count    := 1;                                             -- 総件数
  v_insert_data.success_count  := CASE WHEN p_reslut_ok_flg                      -- 成功件数
                                    THEN  1
                                    ELSE  0
                                  END;
  v_insert_data.error_count    := CASE WHEN p_reslut_ok_flg                      -- 失敗件数
                                    THEN  0
                                    ELSE  1
                                  END;
  v_insert_data.lock_date      := TRUNC(SYSDATE);                                -- タイムスタンプ日付
  v_insert_data.lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');                 -- タイムスタンプ時刻
  v_insert_data.insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
  v_insert_data.insert_program := c_program_name;                                -- データ登録元プログラム
  v_insert_data.insert_id      := g_exe_user_id;                                 -- データ登録元リソース
  v_insert_data.update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
  v_insert_data.update_program := c_program_name;                                -- データ更新元プログラム
  v_insert_data.update_id      := g_exe_user_id;                                 -- データ更新元リソース
  
   -- 一括登録
  INSERT INTO c_s204d(
      job_no             -- TOPICS送受信管理NO
    , proc_name          -- 処理名
    , file_name          -- ファイル名
    , transfer_div       -- 送受信区分
    , result_code        -- 処理結果
    , total_count        -- 総件数
    , success_count      -- 成功件数
    , error_count        -- 失敗件数
    , lock_date          -- タイムスタンプ日付
    , lock_time          -- タイムスタンプ時刻
    , insert_dtm         -- データ登録日時
    , insert_program     -- データ登録元プログラム
    , insert_id          -- データ登録元リソース
    , update_dtm         -- データ更新日時
    , update_program     -- データ更新元プログラム
    , update_id          -- データ更新元リソース
  )
  VALUES(
      v_insert_data.job_no          -- TOPICS送受信管理NO
    , v_insert_data.proc_name       -- 処理名
    , v_insert_data.file_name       -- ファイル名
    , v_insert_data.transfer_div    -- 送受信区分
    , v_insert_data.result_code     -- 処理結果
    , v_insert_data.total_count     -- 総件数
    , v_insert_data.success_count   -- 成功件数
    , v_insert_data.error_count     -- 失敗件数
    , v_insert_data.lock_date       -- タイムスタンプ日付
    , v_insert_data.lock_time       -- タイムスタンプ時刻
    , v_insert_data.insert_dtm      -- データ登録日時
    , v_insert_data.insert_program  -- データ登録元プログラム
    , v_insert_data.insert_id       -- データ登録元リソース
    , v_insert_data.update_dtm      -- データ更新日時
    , v_insert_data.update_program  -- データ更新元プログラム
    , v_insert_data.update_id       -- データ更新元リソース
  );
  
  -- 処理件数を出力
  g_buffer := '  ■TOPICS送受信JOB実行履歴[C_S204D]登録件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了(メッセージコードは変更しない）
  --p_out_message_cd := NULL;
  --p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  COMMIT;  -- 当処理のみコミットする
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF v_max_try_num > 0 THEN
      -- 最大試行回数まで中間ポイントから再開
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    END IF;
    
    ROLLBACK;
    -- 戻り値設定
    p_out_message_cd := g_msg_id('c_msg_id_E0345').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_write_file_operation_log;


END C_S0303Q;
/

show error