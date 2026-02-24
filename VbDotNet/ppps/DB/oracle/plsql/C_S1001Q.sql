CREATE OR REPLACE PACKAGE C_S1001Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICS後工程発注実績受信
  概要   : TOPICSから送信されたファイルを読込み、DBへ登録する
  名前   : C_S1001Q
  履歴   :
    2018-02-20  FJ)Hasako          新規作成  V1.000
    2018-04-13  FJ)Hattori         更新      V1.001
        ・TOPICS受信ファイルのIF項目(前工程発行区分)追加対応
*******************************************************************************/
  
  -- TOPICS後工程発注実績受信バッチ(コミットあり)
  PROCEDURE pr_s1001q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_mas_loc_id               IN  VARCHAR2      -- TOPICS環境識別番号(MAS_LOC)
    , p_file_type                IN  VARCHAR2      -- ファイルタイプ
    , p_recv_path                IN  VARCHAR2      -- パス
    , p_recv_file_name           IN  VARCHAR2      -- ファイル名
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );
  
  -- TOPICS後工程発注実績受信バッチ(コミットなし)
  PROCEDURE pr_s1001q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_mas_loc_id               IN  VARCHAR2      -- TOPICS環境識別番号(MAS_LOC)
    , p_file_type                IN  VARCHAR2      -- ファイルタイプ
    , p_recv_path                IN  VARCHAR2      -- パス
    , p_recv_file_name           IN  VARCHAR2      -- ファイル名
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );


END C_S1001Q;
/


CREATE OR REPLACE PACKAGE BODY C_S1001Q AS

  ------------------------------------
  -- グローバル共通定数定義
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S1001Q';             -- PG名称
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s1001q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s1001q_sub_main';   -- コミットなし
  
  c_const_read_max        CONSTANT NUMBER(5)     := 30000;          -- １行読込みサイズ  -- 30000;
  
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
  /**/ g_debug_buffer              VARCHAR2(30000):= NULL;         -- デバッグ情報
  /**/ g_peve_date                 DATE           := NULL;         -- peve業務日付
  /**/ g_exe_user_id               c_s104d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  
  
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_null_string               CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;
  
  TYPE tbl_nouhin_if_type IS TABLE OF c_s503d%ROWTYPE INDEX BY BINARY_INTEGER;
  TYPE tbl_kanban_if_type IS TABLE OF c_s504d%ROWTYPE INDEX BY BINARY_INTEGER;
  
  -- 【納品書明細テーブル】
  TYPE tbl_nou_dtl_type IS TABLE OF C_S9910Q.rec_nou_dtl_type INDEX BY BINARY_INTEGER;
  
  -- 【納品書レコードサイズ】
  c_nouhin_length CONSTANT NUMBER(4) := 2400;
  
  -- 【かんばんレコードサイズ】
  c_kanban_length CONSTANT NUMBER(3) := 800;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- 主処理
  PROCEDURE pr_main(
      p_user_id            IN  VARCHAR2      -- ユーザID
    , p_ccn                IN  VARCHAR2      -- 会社コード
    , p_mas_loc_id         IN  VARCHAR2      -- TOPICS環境識別番号(MAS_LOC)
    , p_file_type          IN  VARCHAR2      -- ファイルタイプ
    , p_recv_path          IN  VARCHAR2      -- パス
    , p_recv_file_name     IN  VARCHAR2      -- ファイル名
    , p_out_message_cd     OUT VARCHAR2      -- メッセージコード
    , p_out_result         OUT VARCHAR2      -- 処理結果コード
  );
  
  -- 納品書受信ファイルの読込
  PROCEDURE pr_read_nouhin_file(
      p_ccn                IN  VARCHAR2      -- 会社コード
    , p_job_no             IN  VARCHAR2      -- TOPICS送受信履歴No
    , p_recv_dir           IN  VARCHAR2      -- 受信フォルダ名
    , p_file_name          IN  VARCHAR2      -- ファイル名
    , p_total_count        OUT PLS_INTEGER   -- 総件数
    , p_ok_count           OUT PLS_INTEGER   -- OK件数
    , p_out_message_cd     OUT VARCHAR2      -- メッセージコード
    , p_out_result         OUT VARCHAR2      -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN       -- 処理継続フラグ
  );
  
  -- TOPICS後工程納品書発行IFレコード登録処理
  PROCEDURE pr_insert_nouhin_if_table(
      p_ccn                IN  VARCHAR2      -- 会社コード
    , p_tbl_if_work        IN   tbl_nouhin_if_type   -- TOPICS後工程納品書発行IFレコード
    , p_out_count          OUT  PLS_INTEGER          -- 登録件数
    , p_out_message_cd     OUT  VARCHAR2             -- メッセージコード
    , p_out_result         OUT  VARCHAR2             -- 処理結果コード
    , p_out_exe_flg        OUT  BOOLEAN              -- 処理継続フラグ
  );
  
  -- かんばん受信ファイルの読込
  PROCEDURE pr_read_kanban_file(
      p_ccn                IN  VARCHAR2              -- 会社コード
    , p_job_no             IN  VARCHAR2              -- TOPICS送受信管理NO
    , p_recv_dir           IN  VARCHAR2              -- 受信フォルダ名
    , p_file_name          IN  VARCHAR2              -- ファイル名
    , p_total_count        OUT PLS_INTEGER           -- 総件数
    , p_ok_count           OUT PLS_INTEGER           -- OK件数
    , p_out_message_cd     OUT VARCHAR2              -- メッセージコード
    , p_out_result         OUT VARCHAR2              -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN               -- 処理継続フラグ
  );
  
  -- TOPICS後工程かんばん発行IFレコード登録処理
  PROCEDURE pr_insert_kanban_if_table(
      p_ccn                IN  VARCHAR2      -- 会社コード
    , p_tbl_if_work        IN   tbl_kanban_if_type   -- TOPIC後工程かんばん発行IFレコード
    , p_out_count          OUT  PLS_INTEGER          -- 登録件数
    , p_out_message_cd     OUT  VARCHAR2             -- メッセージコード
    , p_out_result         OUT  VARCHAR2             -- 処理結果コード
    , p_out_exe_flg        OUT  BOOLEAN              -- 処理継続フラグ
  );
  
  -- TOPICS連携実行ログテーブル出力
  PROCEDURE pr_write_file_operation_log(
      p_ccn                IN  VARCHAR2
    , p_result             IN  VARCHAR2
    , p_file_name          IN  VARCHAR2
    , p_job_no             IN  VARCHAR2
    , p_total_count        IN  PLS_INTEGER
    , p_ok_count           IN  PLS_INTEGER
    , p_out_message_cd     IN OUT VARCHAR2
    , p_out_result         IN OUT VARCHAR2
    , p_out_exe_flg        OUT BOOLEAN
  );
  
  PROCEDURE pr_get_topics_job_no(
      p_ccn               IN  VARCHAR2
    , p_out_job_no        OUT VARCHAR2
    , p_out_message_cd    OUT VARCHAR2
    , p_out_result        OUT VARCHAR2
    , p_out_exe_flg       OUT BOOLEAN
  );

  FUNCTION pf_exists_file(
      p_import_directory      IN  VARCHAR2
    , p_import_file_name      IN  VARCHAR2
  ) RETURN BOOLEAN;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS後工程発注実績受信
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s1001q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code             : IN  ジョブコード
    p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory        : IN  ログディレクトリ
    p_user_id              : IN  ユーザID
    p_ccn                  : IN  会社コード
    p_mas_loc_id           : IN  TOPICS環境識別番号(MAS_LOC)
    p_file_type            : IN  ファイルタイプ
    p_recv_path            : IN  パス
    p_recv_file_name       : IN  ファイル名
    p_out_message_cd       : OUT メッセージコード
    p_out_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s1001q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_mas_loc_id            IN  VARCHAR2
  , p_file_type             IN  VARCHAR2
  , p_recv_path             IN  VARCHAR2
  , p_recv_file_name        IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s1001q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_mas_loc_id
                      , p_file_type
                      , p_recv_path
                      , p_recv_file_name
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
END pr_s1001q_main;


  /*******************************************************************************
    タイプ : プロシージャ
    機能   : TOPICS後工程発注実績受信
    概要   : 主処理の呼出しを行う。
    名前   : pr_s1001q_sub_main
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_job_code             : IN  ジョブコード
      p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
      p_log_directory        : IN  ログディレクトリ
      p_user_id              : IN  ユーザID
      p_ccn                  : IN  会社コード
      p_mas_loc_id           : IN  TOPICS環境識別番号(MAS_LOC)
      p_file_type            : IN  ファイルタイプ
      p_recv_path            : IN  パス
      p_recv_file_name       : IN  ファイル名
      p_out_message_cd       : OUT メッセージコード
      p_out_result           : OUT 処理結果コード
  *******************************************************************************/
  PROCEDURE pr_s1001q_sub_main(
      p_job_code              IN  VARCHAR2
    , p_batch_date            IN  VARCHAR2
    , p_log_directory         IN  VARCHAR2
    , p_user_id               IN  VARCHAR2
    , p_ccn                   IN  VARCHAR2
    , p_mas_loc_id            IN  VARCHAR2
    , p_file_type             IN  VARCHAR2
    , p_recv_path             IN  VARCHAR2
    , p_recv_file_name        IN  VARCHAR2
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
    g_tbl_input_param(4).not_null_flg := FALSE;
    
    g_tbl_input_param(5).key          := '会社コード[p_ccn]';
    g_tbl_input_param(5).value        := p_ccn;
    g_tbl_input_param(5).not_null_flg := TRUE;
    
    g_tbl_input_param(6).key          := 'TOPICS環境識別番号(MAS_LOC)[p_mas_loc_id]';
    g_tbl_input_param(6).value        := p_mas_loc_id;
    g_tbl_input_param(6).not_null_flg := TRUE;
    
    g_tbl_input_param(7).key          := 'ファイルタイプ[p_file_type]';
    g_tbl_input_param(7).value        := p_file_type;
    g_tbl_input_param(7).not_null_flg := TRUE;
    
    g_tbl_input_param(8).key          := 'パス[p_recv_path]';
    g_tbl_input_param(8).value        := p_recv_path;
    g_tbl_input_param(8).not_null_flg := TRUE;
    
    g_tbl_input_param(9).key          := 'ファイル名[p_recv_file_name]';
    g_tbl_input_param(9).value        := p_recv_file_name;
    g_tbl_input_param(9).not_null_flg := TRUE;
    
    -- パラメタ必須チェック
    C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
    v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
    
    IF v_is_true THEN
       -- 主処理
       pr_main(
                p_user_id          -- ユーザID
                , p_ccn              -- 会社コード
               , p_mas_loc_id       -- TOPICS環境識別番号(MAS_LOC)
               , p_file_type        -- ファイルタイプ
               , p_recv_path        -- パス
               , p_recv_file_name   -- ファイル名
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
  END pr_s1001q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : TOPICSから送信されたファイルを読込み、DBへ登録する
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_user_id          : IN  ユーザID
    p_ccn              : IN  会社コード
    p_mas_loc_id       : IN  TOPICS環境識別番号(MAS_LOC)
    p_file_type        : IN  ファイルタイプ
    p_recv_path        : IN  パス
    p_recv_file_name   : IN  ファイル名
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_user_id            IN  VARCHAR2
  , p_ccn                IN  VARCHAR2
  , p_mas_loc_id         IN  VARCHAR2
  , p_file_type          IN  VARCHAR2
  , p_recv_path          IN  VARCHAR2
  , p_recv_file_name     IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
)
IS
  v_exe_flg         BOOLEAN       := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_job_no          c_s204d.job_no%TYPE;     -- TOPICS送受信管理NO
  v_log_write_flg   BOOLEAN := FALSE;        -- TOPICS送受信履歴の登録済フラグ
  v_total_count     PLS_INTEGER;
  v_ok_count        PLS_INTEGER;
  v_message_cd      VARCHAR2(5) := NULL;             -- メッセージコード
  v_result          VARCHAR2(5) := NULL;             -- 処理結果コード
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  FOR i IN 1..1
  LOOP
    -- ■TOPICS送受信管理No取得処理
    pr_get_topics_job_no(   p_ccn                   -- 会社コード
                          , v_job_no                -- TOPICS送受信管理NO
                          , p_out_message_cd        -- メッセージコード
                          , p_out_result            -- 処理結果
                          , v_exe_flg               -- 継続フラグ
                        );
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■受信ファイルからIFに書き込む
    IF p_file_type = '1' THEN
      -- 納品書
      pr_read_nouhin_file(   p_ccn                -- 会社コード
                           , v_job_no             -- TOPICS送受信管理NO
                           , p_recv_path          -- 受信フォルダ名
                           , p_recv_file_name     -- ファイル名
                           , v_total_count        -- 総件数
                           , v_ok_count           -- OK件数
                           , p_out_message_cd     -- メッセージコード
                           , p_out_result         -- 処理結果コード
                           , v_exe_flg            -- 処理継続フラグ
                         );
    ELSIF p_file_type = '2' THEN
      -- かんばん
      pr_read_kanban_file(   p_ccn                -- 会社コード
                           , v_job_no             -- TOPICS送受信管理NO
                           , p_recv_path          -- 受信フォルダ名
                           , p_recv_file_name     -- ファイル名
                           , v_total_count        -- 総件数
                           , v_ok_count           -- OK件数
                           , p_out_message_cd     -- メッセージコード
                           , p_out_result         -- 処理結果コード
                           , v_exe_flg            -- 処理継続フラグ
                         );
   END IF;
   
   --C_S9910Q.pr_write_free_message(g_sys_info, 'pr_main: 1 p_out_message_cd[' || p_out_message_cd || '] p_out_result[' || p_out_result || '] v_exe_flg[' || CASE v_exe_flg WHEN TRUE THEN 'TRUE' ELSE 'FALSE' END || ']');
   --C_S9910Q.pr_write_free_message(g_sys_info, 'pr_main: 1 v_total_count[' || TO_CHAR(v_total_count) || '] v_ok_count[' || TO_CHAR(v_ok_count) || ']');
   
   EXIT WHEN NOT(v_exe_flg);
   
  END LOOP;
  
  v_message_cd := p_out_message_cd;
  v_result     := p_out_result;
  
  -- ■TOPICS送受信結果の追加
  pr_write_file_operation_log( p_ccn, v_result, p_recv_file_name, v_job_no, v_total_count, v_ok_count, p_out_message_cd, p_out_result, v_exe_flg);
  v_log_write_flg := TRUE;
  
  IF v_result = g_const_char('c_result_error').val THEN
    -- 本処理の結果がエラーの場合は本処理の結果を採用する
    p_out_message_cd := v_message_cd;
    p_out_result     := v_result;
    RETURN;
  END IF;
  
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
   WHEN OTHERS THEN
     -- TOPICS送受信履歴の登録前にエラーが発生した場合
     IF NOT v_log_write_flg THEN
       -- ■TOPICS送受信結果の追加
        pr_write_file_operation_log( p_ccn, g_const_char('c_result_error').val, p_recv_file_name, v_job_no, v_total_count, v_ok_count, p_out_message_cd, p_out_result, v_exe_flg);
     END IF;
     
     RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS送受信管理No取得処理
  概要   : TOPICS送受信管理Noを取得する
  名前   : pr_get_topics_job_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_out_job_no      : OUT TOPICS送受信管理NO
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果区分
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_topics_job_no(
    p_ccn               IN  VARCHAR2
  , p_out_job_no        OUT VARCHAR2
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
  , p_out_exe_flg       OUT BOOLEAN
)
IS
  /**** 【自立型トランザクション】( 当処理のみ別のトランザクションで制御される )**/
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_max_try_num   NUMBER(1) := 1;          -- 初回失敗時のみ再登録を試す
  v_result        NUMBER(1) := 0;          -- 採番処理の結果
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_topics_job_no', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- セーブポイント
  SAVEPOINT RE_START;
  
  -- TOPICS送受信管理NOを取得
  C_X9130Q.pr_get_topics_xfer_job_no(   p_ccn           -- IN  会社コード
                                      , g_exe_user_id   -- IN  ユーザID
                                      , c_program_name  -- IN  プログラム名
                                      , v_result        -- OUT 処理結果
                                      , p_out_job_no    -- OUT TOPICS送受信管理NO
                                    );
  
  IF v_result = 0 THEN
    -- 正常終了
    COMMIT;
    
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  ELSE
    g_debug_buffer := 'TOPICS送受信管理No取得に失敗';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    IF v_max_try_num > 0 THEN
      -- 最大試行回数まで中間ポイントから再開
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    ELSE
      ROLLBACK;
    END IF;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'TOPICS送受信管理No取得に失敗';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    IF v_max_try_num > 0 THEN
      -- 最大試行回数まで中間ポイントから再開
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    ELSE
      ROLLBACK;
      RAISE;
    END IF;
END pr_get_topics_job_no;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 納品書受信ファイルの読込
  概要   : 納品書受信ファイルを読込、IFテーブルに登録する
  名前   : pr_read_nouhin_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_job_no          : IN  TOPICS送受信履歴No
    p_recv_dir        : IN  受信フォルダ名
    p_file_name       : IN  ファイル名
    p_total_count     : OUT 総件数
    p_ok_count        : OUT OK件数
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_read_nouhin_file(
    p_ccn               IN  VARCHAR2
  , p_job_no            IN  VARCHAR2
  , p_recv_dir          IN  VARCHAR2
  , p_file_name         IN  VARCHAR2
  , p_total_count       OUT PLS_INTEGER
  , p_ok_count          OUT PLS_INTEGER
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
  , p_out_exe_flg       OUT BOOLEAN
)
IS
  v_dmy_result     NUMBER(1) := 0;               -- 採番処理の結果(ダミー）
  
  -- ファイル存在確認結果
  v_file_chk       BOOLEAN;
  
  -- ファイルの読み取り関連
  v_file_handle    UTL_FILE.FILE_TYPE;
  v_line           VARCHAR2(30000);
  v_rec_count      PLS_INTEGER := 0;
  
  -- テキストファイルのフォーマット
  v_format_tbl     C_S9911Q.tbl_recv_format_type;
  
  -- IF登録用レコード
  v_if_work_tbl    tbl_nouhin_if_type;
  
  -- DB書き込み設定
  v_data_max_count PLS_INTEGER  := 30;  -- 設定した回数に１回ＤＢへ書き込む
  v_wk_cnt         PLS_INTEGER  := 0;  -- ＤＢ処理件数(ワーク)
  v_count          PLS_INTEGER  := 0;  -- ＤＢ処理件数
  v_ok_count       PLS_INTEGER  := 0;  -- チェックOK件数
  i                PLS_INTEGER  := 0;  -- 添え字
  
  -- 納品書明細部格納テーブル
  v_nou_dtl_wk    tbl_nou_dtl_type;
  
  -- エラーフラグ
  v_record_err_flg BOOLEAN := FALSE;    -- レコード毎のフラグ
  v_nohin_err_flg BOOLEAN := FALSE;     -- 全体のフラグ
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_read_nouhin_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 処理件数、成功件数の初期化
  p_total_count := 0;
  p_ok_count    := 0;
  
  -- フォーマットテーブルの初期化
  v_format_tbl.DELETE;
  v_format_tbl := C_S9911Q.fn_get_recv_file_format(g_const_char('c_type_nouhin').val);
  
  BEGIN
    -- ファイルの存在確認
    v_file_chk := pf_exists_file ( p_recv_dir, p_file_name );
    IF (NOT v_file_chk) THEN
      p_out_message_cd := g_msg_id('c_msg_id_E0352').val;
      p_out_result     := g_const_char('c_result_error').val;
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
      RETURN;
    END IF;
  
    -- IF登録用レコードの初期化
    v_if_work_tbl.DELETE;
    
    BEGIN
      -- ■ファイルオープン
      v_file_handle := UTL_FILE.FOPEN( p_recv_dir, p_file_name, 'r', c_const_read_max);
    EXCEPTION
      WHEN OTHERS THEN
      
      p_out_message_cd := g_msg_id('c_msg_id_E0352').val;
      p_out_result     := g_const_char('c_result_error').val;
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
      RETURN;
    END;
    LOOP
        
      BEGIN
        -- 1行取り出し
        UTL_FILE.GET_LINE(v_file_handle, v_line);
        
        -- 改行コード取出
        v_line := TRANSLATE (v_line , '#' || CHR(13) || CHR(10), '#');

        --g_debug_buffer := '  バイト数：' || TO_CHAR(LENGTHB(v_line));
        --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer,TRUE);
        
        -- 1レコードバイトサイズチェック
        IF LENGTHB(v_line) != c_nouhin_length THEN
          
          -- ファイルを開いていたら閉じる
          IF UTL_FILE.IS_OPEN(v_file_handle) THEN
            UTL_FILE.FCLOSE(v_file_handle);
          END IF;
          
          g_debug_buffer := '  バイト数：' || TO_CHAR(LENGTHB(v_line));
          C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer,TRUE);
          
          -- 異常終了をセット
          p_out_message_cd := g_msg_id('c_msg_id_E0355').val;
          C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);

          p_out_result     := g_const_char('c_result_error').val;
          C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
          RETURN;

        END IF;
        
        v_wk_cnt := v_wk_cnt + 1;
        
        -- エラーフラグの初期化
        v_record_err_flg     := FALSE;    -- エラーフラグ
        
        
        -- 主キー設定
        v_if_work_tbl(v_wk_cnt).job_no                      := p_job_no;           -- TOPICS送受信管理NO
        v_if_work_tbl(v_wk_cnt).file_name                   := p_file_name;        -- ファイル名
        v_if_work_tbl(v_wk_cnt).record_seq                  := i;                  -- 明細番号
        
        -- 項目毎に振分
        v_if_work_tbl(v_wk_cnt).ven_office                  := SUBSTRB(v_line, v_format_tbl(1).pos, v_format_tbl(1).len);       -- 工場コード
        v_if_work_tbl(v_wk_cnt).vendor                      := SUBSTRB(v_line, v_format_tbl(2).pos, v_format_tbl(2).len);       -- 仕入先
        v_if_work_tbl(v_wk_cnt).factory_div                 := SUBSTRB(v_line, v_format_tbl(3).pos, v_format_tbl(3).len);       -- 仕入先工区
        v_if_work_tbl(v_wk_cnt).recv                        := SUBSTRB(v_line, v_format_tbl(4).pos, v_format_tbl(4).len);       -- 受入
        v_if_work_tbl(v_wk_cnt).ship_loc                    := SUBSTRB(v_line, v_format_tbl(5).pos, v_format_tbl(5).len);       -- 出荷場
        v_if_work_tbl(v_wk_cnt).delv_date                   := SUBSTRB(v_line, v_format_tbl(6).pos, v_format_tbl(6).len);       -- 納入日
        v_if_work_tbl(v_wk_cnt).delv_num                    := SUBSTRB(v_line, v_format_tbl(7).pos, v_format_tbl(7).len);       -- 納入便
        v_if_work_tbl(v_wk_cnt).order_delv_no               := SUBSTRB(v_line, v_format_tbl(8).pos, v_format_tbl(8).len);       -- 発注納番
        v_if_work_tbl(v_wk_cnt).delv                        := SUBSTRB(v_line, v_format_tbl(9).pos, v_format_tbl(9).len);       -- 納入先
        v_if_work_tbl(v_wk_cnt).delv_ven_office             := SUBSTRB(v_line, v_format_tbl(10).pos, v_format_tbl(10).len);     -- 納入先工区
        v_if_work_tbl(v_wk_cnt).order_date                  := SUBSTRB(v_line, v_format_tbl(11).pos, v_format_tbl(11).len);     -- 発注日
        v_if_work_tbl(v_wk_cnt).kanban_issue_flg            := SUBSTRB(v_line, v_format_tbl(12).pos, v_format_tbl(12).len);     -- かんばん発行フラグ
        v_if_work_tbl(v_wk_cnt).org_company                 := SUBSTRB(v_line, v_format_tbl(13).pos, v_format_tbl(13).len);     -- EDI発注元企業コード
        v_if_work_tbl(v_wk_cnt).org_ven_office              := SUBSTRB(v_line, v_format_tbl(14).pos, v_format_tbl(14).len);     -- EDI発注元工区コード
        v_if_work_tbl(v_wk_cnt).dest_company                := SUBSTRB(v_line, v_format_tbl(15).pos, v_format_tbl(15).len);     -- EDI納入先企業コード
        v_if_work_tbl(v_wk_cnt).dest_ven_office             := SUBSTRB(v_line, v_format_tbl(16).pos, v_format_tbl(16).len);     -- EDI納入先工区コード
        v_if_work_tbl(v_wk_cnt).dest_delv_loc               := SUBSTRB(v_line, v_format_tbl(17).pos, v_format_tbl(17).len);     -- EDI納入場所
        v_if_work_tbl(v_wk_cnt).src_company                 := SUBSTRB(v_line, v_format_tbl(18).pos, v_format_tbl(18).len);     -- EDI出荷元企業コード
        v_if_work_tbl(v_wk_cnt).src_ven_office              := SUBSTRB(v_line, v_format_tbl(19).pos, v_format_tbl(19).len);     -- EDI出荷元工区コード
        v_if_work_tbl(v_wk_cnt).src_ship_loc                := SUBSTRB(v_line, v_format_tbl(20).pos, v_format_tbl(20).len);     -- EDI出荷場所
        v_if_work_tbl(v_wk_cnt).org_company_name            := SUBSTRB(v_line, v_format_tbl(21).pos, v_format_tbl(21).len);     -- EDI発注元企業名称
        v_if_work_tbl(v_wk_cnt).org_ven_office_name         := SUBSTRB(v_line, v_format_tbl(22).pos, v_format_tbl(22).len);     -- EDI発注元工場名称
        v_if_work_tbl(v_wk_cnt).dest_company_name           := SUBSTRB(v_line, v_format_tbl(23).pos, v_format_tbl(23).len);     -- EDI納入先企業名称
        v_if_work_tbl(v_wk_cnt).dest_ven_office_name        := SUBSTRB(v_line, v_format_tbl(24).pos, v_format_tbl(24).len);     -- EDI納入先工場名称
        v_if_work_tbl(v_wk_cnt).src_company_name            := SUBSTRB(v_line, v_format_tbl(25).pos, v_format_tbl(25).len);     -- EDI出荷元企業名称
        v_if_work_tbl(v_wk_cnt).src_ven_office_name         := SUBSTRB(v_line, v_format_tbl(26).pos, v_format_tbl(26).len);     -- EDI出荷元工場名称
        v_if_work_tbl(v_wk_cnt).src_ship_loc_name           := SUBSTRB(v_line, v_format_tbl(27).pos, v_format_tbl(27).len);     -- EDI出荷場所名称
        v_if_work_tbl(v_wk_cnt).buyer                       := SUBSTRB(v_line, v_format_tbl(28).pos, v_format_tbl(28).len);     -- EDI手配担当
        v_if_work_tbl(v_wk_cnt).regular_div_name            := SUBSTRB(v_line, v_format_tbl(29).pos, v_format_tbl(29).len);     -- EDI定期不定期区分名
        v_if_work_tbl(v_wk_cnt).edi_delv_date               := SUBSTRB(v_line, v_format_tbl(30).pos, v_format_tbl(30).len);     -- EDI納入日
        v_if_work_tbl(v_wk_cnt).edi_delv_num                := SUBSTRB(v_line, v_format_tbl(31).pos, v_format_tbl(31).len);     -- EDI納入便
        v_if_work_tbl(v_wk_cnt).delv_no                     := SUBSTRB(v_line, v_format_tbl(32).pos, v_format_tbl(32).len);     -- 納品書番号
        v_if_work_tbl(v_wk_cnt).car_maker1                  := SUBSTRB(v_line, v_format_tbl(33).pos, v_format_tbl(33).len);     -- 納品書カーメーカエリアヘッダー１
        v_if_work_tbl(v_wk_cnt).car_maker2                  := SUBSTRB(v_line, v_format_tbl(34).pos, v_format_tbl(34).len);     -- 納品書カーメーカエリアヘッダー２
        v_if_work_tbl(v_wk_cnt).car_maker3                  := SUBSTRB(v_line, v_format_tbl(35).pos, v_format_tbl(35).len);     -- 納品書カーメーカエリアヘッダー３
        v_if_work_tbl(v_wk_cnt).car_maker4                  := SUBSTRB(v_line, v_format_tbl(36).pos, v_format_tbl(36).len);     -- 納品書カーメーカエリアヘッダー４
        v_if_work_tbl(v_wk_cnt).slip_div                    := SUBSTRB(v_line, v_format_tbl(37).pos, v_format_tbl(37).len);     -- EDI帳票区分
        v_if_work_tbl(v_wk_cnt).appl_div                    := SUBSTRB(v_line, v_format_tbl(38).pos, v_format_tbl(38).len);     -- EDI適用業務区分
        v_if_work_tbl(v_wk_cnt).regular_div                 := SUBSTRB(v_line, v_format_tbl(39).pos, v_format_tbl(39).len);     -- EDI定期不定期区分
        v_if_work_tbl(v_wk_cnt).issue_date                  := SUBSTRB(v_line, v_format_tbl(40).pos, v_format_tbl(40).len);     -- EDI発行日
        v_if_work_tbl(v_wk_cnt).total_box_qty               := SUBSTRB(v_line, v_format_tbl(41).pos, v_format_tbl(41).len);     -- 総箱数
        v_if_work_tbl(v_wk_cnt).page_no                     := SUBSTRB(v_line, v_format_tbl(42).pos, v_format_tbl(42).len);     -- 頁No
        v_if_work_tbl(v_wk_cnt).total_page_no               := SUBSTRB(v_line, v_format_tbl(43).pos, v_format_tbl(43).len);     -- 総頁No
        v_if_work_tbl(v_wk_cnt).end_comment                 := SUBSTRB(v_line, v_format_tbl(44).pos, v_format_tbl(44).len);     -- ENDコメント
        v_if_work_tbl(v_wk_cnt).d01_dtl_no                  := SUBSTRB(v_line, v_format_tbl(45).pos, v_format_tbl(45).len);     -- 明細01明細行No
        v_if_work_tbl(v_wk_cnt).d01_item                    := SUBSTRB(v_line, v_format_tbl(46).pos, v_format_tbl(46).len);     -- 明細01EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d01_unif_num                := SUBSTRB(v_line, v_format_tbl(47).pos, v_format_tbl(47).len);     -- 明細01EDI背番号
        v_if_work_tbl(v_wk_cnt).d01_delv_req_no             := SUBSTRB(v_line, v_format_tbl(48).pos, v_format_tbl(48).len);     -- 明細01EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d01_acm_qty                 := SUBSTRB(v_line, v_format_tbl(49).pos, v_format_tbl(49).len);     -- 明細01EDI収容数
        v_if_work_tbl(v_wk_cnt).d01_box_qty                 := SUBSTRB(v_line, v_format_tbl(50).pos, v_format_tbl(50).len);     -- 明細01箱数
        v_if_work_tbl(v_wk_cnt).d01_delv_qty                := SUBSTRB(v_line, v_format_tbl(51).pos, v_format_tbl(51).len);     -- 明細01EDI納入数
        v_if_work_tbl(v_wk_cnt).d01_item_name               := SUBSTRB(v_line, v_format_tbl(52).pos, v_format_tbl(52).len);     -- 明細01EDI品名
        v_if_work_tbl(v_wk_cnt).d01_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(53).pos, v_format_tbl(53).len);     -- 明細01EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d01_cut_div                 := SUBSTRB(v_line, v_format_tbl(54).pos, v_format_tbl(54).len);     -- 明細01EDI打切区分
        v_if_work_tbl(v_wk_cnt).d01_budget_group            := SUBSTRB(v_line, v_format_tbl(55).pos, v_format_tbl(55).len);     -- 明細01予算単位コード
        v_if_work_tbl(v_wk_cnt).d01_budget_group_name       := SUBSTRB(v_line, v_format_tbl(56).pos, v_format_tbl(56).len);     -- 明細01予算単位名称
        v_if_work_tbl(v_wk_cnt).d02_dtl_no                  := SUBSTRB(v_line, v_format_tbl(57).pos, v_format_tbl(57).len);     -- 明細02明細行No
        v_if_work_tbl(v_wk_cnt).d02_item                    := SUBSTRB(v_line, v_format_tbl(58).pos, v_format_tbl(58).len);     -- 明細02EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d02_unif_num                := SUBSTRB(v_line, v_format_tbl(59).pos, v_format_tbl(59).len);     -- 明細02EDI背番号
        v_if_work_tbl(v_wk_cnt).d02_delv_req_no             := SUBSTRB(v_line, v_format_tbl(60).pos, v_format_tbl(60).len);     -- 明細02EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d02_acm_qty                 := SUBSTRB(v_line, v_format_tbl(61).pos, v_format_tbl(61).len);     -- 明細02EDI収容数
        v_if_work_tbl(v_wk_cnt).d02_box_qty                 := SUBSTRB(v_line, v_format_tbl(62).pos, v_format_tbl(62).len);     -- 明細02箱数
        v_if_work_tbl(v_wk_cnt).d02_delv_qty                := SUBSTRB(v_line, v_format_tbl(63).pos, v_format_tbl(63).len);     -- 明細02EDI納入数
        v_if_work_tbl(v_wk_cnt).d02_item_name               := SUBSTRB(v_line, v_format_tbl(64).pos, v_format_tbl(64).len);     -- 明細02EDI品名
        v_if_work_tbl(v_wk_cnt).d02_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(65).pos, v_format_tbl(65).len);     -- 明細02EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d02_cut_div                 := SUBSTRB(v_line, v_format_tbl(66).pos, v_format_tbl(66).len);     -- 明細02EDI打切区分
        v_if_work_tbl(v_wk_cnt).d02_budget_group            := SUBSTRB(v_line, v_format_tbl(67).pos, v_format_tbl(67).len);     -- 明細02予算単位コード
        v_if_work_tbl(v_wk_cnt).d02_budget_group_name       := SUBSTRB(v_line, v_format_tbl(68).pos, v_format_tbl(68).len);     -- 明細02予算単位名称
        v_if_work_tbl(v_wk_cnt).d03_dtl_no                  := SUBSTRB(v_line, v_format_tbl(69).pos, v_format_tbl(69).len);     -- 明細03明細行No
        v_if_work_tbl(v_wk_cnt).d03_item                    := SUBSTRB(v_line, v_format_tbl(70).pos, v_format_tbl(70).len);     -- 明細03EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d03_unif_num                := SUBSTRB(v_line, v_format_tbl(71).pos, v_format_tbl(71).len);     -- 明細03EDI背番号
        v_if_work_tbl(v_wk_cnt).d03_delv_req_no             := SUBSTRB(v_line, v_format_tbl(72).pos, v_format_tbl(72).len);     -- 明細03EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d03_acm_qty                 := SUBSTRB(v_line, v_format_tbl(73).pos, v_format_tbl(73).len);     -- 明細03EDI収容数
        v_if_work_tbl(v_wk_cnt).d03_box_qty                 := SUBSTRB(v_line, v_format_tbl(74).pos, v_format_tbl(74).len);     -- 明細03箱数
        v_if_work_tbl(v_wk_cnt).d03_delv_qty                := SUBSTRB(v_line, v_format_tbl(75).pos, v_format_tbl(75).len);     -- 明細03EDI納入数
        v_if_work_tbl(v_wk_cnt).d03_item_name               := SUBSTRB(v_line, v_format_tbl(76).pos, v_format_tbl(76).len);     -- 明細03EDI品名
        v_if_work_tbl(v_wk_cnt).d03_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(77).pos, v_format_tbl(77).len);     -- 明細03EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d03_cut_div                 := SUBSTRB(v_line, v_format_tbl(78).pos, v_format_tbl(78).len);     -- 明細03EDI打切区分
        v_if_work_tbl(v_wk_cnt).d03_budget_group            := SUBSTRB(v_line, v_format_tbl(79).pos, v_format_tbl(79).len);     -- 明細03予算単位コード
        v_if_work_tbl(v_wk_cnt).d03_budget_group_name       := SUBSTRB(v_line, v_format_tbl(80).pos, v_format_tbl(80).len);     -- 明細03予算単位名称
        v_if_work_tbl(v_wk_cnt).d04_dtl_no                  := SUBSTRB(v_line, v_format_tbl(81).pos, v_format_tbl(81).len);     -- 明細04明細行No
        v_if_work_tbl(v_wk_cnt).d04_item                    := SUBSTRB(v_line, v_format_tbl(82).pos, v_format_tbl(82).len);     -- 明細04EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d04_unif_num                := SUBSTRB(v_line, v_format_tbl(83).pos, v_format_tbl(83).len);     -- 明細04EDI背番号
        v_if_work_tbl(v_wk_cnt).d04_delv_req_no             := SUBSTRB(v_line, v_format_tbl(84).pos, v_format_tbl(84).len);     -- 明細04EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d04_acm_qty                 := SUBSTRB(v_line, v_format_tbl(85).pos, v_format_tbl(85).len);     -- 明細04EDI収容数
        v_if_work_tbl(v_wk_cnt).d04_box_qty                 := SUBSTRB(v_line, v_format_tbl(86).pos, v_format_tbl(86).len);     -- 明細04箱数
        v_if_work_tbl(v_wk_cnt).d04_delv_qty                := SUBSTRB(v_line, v_format_tbl(87).pos, v_format_tbl(87).len);     -- 明細04EDI納入数
        v_if_work_tbl(v_wk_cnt).d04_item_name               := SUBSTRB(v_line, v_format_tbl(88).pos, v_format_tbl(88).len);     -- 明細04EDI品名
        v_if_work_tbl(v_wk_cnt).d04_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(89).pos, v_format_tbl(89).len);     -- 明細04EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d04_cut_div                 := SUBSTRB(v_line, v_format_tbl(90).pos, v_format_tbl(90).len);     -- 明細04EDI打切区分
        v_if_work_tbl(v_wk_cnt).d04_budget_group            := SUBSTRB(v_line, v_format_tbl(91).pos, v_format_tbl(91).len);     -- 明細04予算単位コード
        v_if_work_tbl(v_wk_cnt).d04_budget_group_name       := SUBSTRB(v_line, v_format_tbl(92).pos, v_format_tbl(92).len);     -- 明細04予算単位名称
        v_if_work_tbl(v_wk_cnt).d05_dtl_no                  := SUBSTRB(v_line, v_format_tbl(93).pos, v_format_tbl(93).len);     -- 明細05明細行No
        v_if_work_tbl(v_wk_cnt).d05_item                    := SUBSTRB(v_line, v_format_tbl(94).pos, v_format_tbl(94).len);     -- 明細05EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d05_unif_num                := SUBSTRB(v_line, v_format_tbl(95).pos, v_format_tbl(95).len);     -- 明細05EDI背番号
        v_if_work_tbl(v_wk_cnt).d05_delv_req_no             := SUBSTRB(v_line, v_format_tbl(96).pos, v_format_tbl(96).len);     -- 明細05EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d05_acm_qty                 := SUBSTRB(v_line, v_format_tbl(97).pos, v_format_tbl(97).len);     -- 明細05EDI収容数
        v_if_work_tbl(v_wk_cnt).d05_box_qty                 := SUBSTRB(v_line, v_format_tbl(98).pos, v_format_tbl(98).len);     -- 明細05箱数
        v_if_work_tbl(v_wk_cnt).d05_delv_qty                := SUBSTRB(v_line, v_format_tbl(99).pos, v_format_tbl(99).len);     -- 明細05EDI納入数
        v_if_work_tbl(v_wk_cnt).d05_item_name               := SUBSTRB(v_line, v_format_tbl(100).pos, v_format_tbl(100).len);   -- 明細05EDI品名
        v_if_work_tbl(v_wk_cnt).d05_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(101).pos, v_format_tbl(101).len);   -- 明細05EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d05_cut_div                 := SUBSTRB(v_line, v_format_tbl(102).pos, v_format_tbl(102).len);   -- 明細05EDI打切区分
        v_if_work_tbl(v_wk_cnt).d05_budget_group            := SUBSTRB(v_line, v_format_tbl(103).pos, v_format_tbl(103).len);   -- 明細05予算単位コード
        v_if_work_tbl(v_wk_cnt).d05_budget_group_name       := SUBSTRB(v_line, v_format_tbl(104).pos, v_format_tbl(104).len);   -- 明細05予算単位名称
        v_if_work_tbl(v_wk_cnt).d06_dtl_no                  := SUBSTRB(v_line, v_format_tbl(105).pos, v_format_tbl(105).len);   -- 明細06明細行No
        v_if_work_tbl(v_wk_cnt).d06_item                    := SUBSTRB(v_line, v_format_tbl(106).pos, v_format_tbl(106).len);   -- 明細06EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d06_unif_num                := SUBSTRB(v_line, v_format_tbl(107).pos, v_format_tbl(107).len);   -- 明細06EDI背番号
        v_if_work_tbl(v_wk_cnt).d06_delv_req_no             := SUBSTRB(v_line, v_format_tbl(108).pos, v_format_tbl(108).len);   -- 明細06EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d06_acm_qty                 := SUBSTRB(v_line, v_format_tbl(109).pos, v_format_tbl(109).len);   -- 明細06EDI収容数
        v_if_work_tbl(v_wk_cnt).d06_box_qty                 := SUBSTRB(v_line, v_format_tbl(110).pos, v_format_tbl(110).len);   -- 明細06箱数
        v_if_work_tbl(v_wk_cnt).d06_delv_qty                := SUBSTRB(v_line, v_format_tbl(111).pos, v_format_tbl(111).len);   -- 明細06EDI納入数
        v_if_work_tbl(v_wk_cnt).d06_item_name               := SUBSTRB(v_line, v_format_tbl(112).pos, v_format_tbl(112).len);   -- 明細06EDI品名
        v_if_work_tbl(v_wk_cnt).d06_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(113).pos, v_format_tbl(113).len);   -- 明細06EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d06_cut_div                 := SUBSTRB(v_line, v_format_tbl(114).pos, v_format_tbl(114).len);   -- 明細06EDI打切区分
        v_if_work_tbl(v_wk_cnt).d06_budget_group            := SUBSTRB(v_line, v_format_tbl(115).pos, v_format_tbl(115).len);   -- 明細06予算単位コード
        v_if_work_tbl(v_wk_cnt).d06_budget_group_name       := SUBSTRB(v_line, v_format_tbl(116).pos, v_format_tbl(116).len);   -- 明細06予算単位名称
        v_if_work_tbl(v_wk_cnt).d07_dtl_no                  := SUBSTRB(v_line, v_format_tbl(117).pos, v_format_tbl(117).len);   -- 明細07明細行No
        v_if_work_tbl(v_wk_cnt).d07_item                    := SUBSTRB(v_line, v_format_tbl(118).pos, v_format_tbl(118).len);   -- 明細07EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d07_unif_num                := SUBSTRB(v_line, v_format_tbl(119).pos, v_format_tbl(119).len);   -- 明細07EDI背番号
        v_if_work_tbl(v_wk_cnt).d07_delv_req_no             := SUBSTRB(v_line, v_format_tbl(120).pos, v_format_tbl(120).len);   -- 明細07EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d07_acm_qty                 := SUBSTRB(v_line, v_format_tbl(121).pos, v_format_tbl(121).len);   -- 明細07EDI収容数
        v_if_work_tbl(v_wk_cnt).d07_box_qty                 := SUBSTRB(v_line, v_format_tbl(122).pos, v_format_tbl(122).len);   -- 明細07箱数
        v_if_work_tbl(v_wk_cnt).d07_delv_qty                := SUBSTRB(v_line, v_format_tbl(123).pos, v_format_tbl(123).len);   -- 明細07EDI納入数
        v_if_work_tbl(v_wk_cnt).d07_item_name               := SUBSTRB(v_line, v_format_tbl(124).pos, v_format_tbl(124).len);   -- 明細07EDI品名
        v_if_work_tbl(v_wk_cnt).d07_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(125).pos, v_format_tbl(125).len);   -- 明細07EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d07_cut_div                 := SUBSTRB(v_line, v_format_tbl(126).pos, v_format_tbl(126).len);   -- 明細07EDI打切区分
        v_if_work_tbl(v_wk_cnt).d07_budget_group            := SUBSTRB(v_line, v_format_tbl(127).pos, v_format_tbl(127).len);   -- 明細07予算単位コード
        v_if_work_tbl(v_wk_cnt).d07_budget_group_name       := SUBSTRB(v_line, v_format_tbl(128).pos, v_format_tbl(128).len);   -- 明細07予算単位名称
        v_if_work_tbl(v_wk_cnt).d08_dtl_no                  := SUBSTRB(v_line, v_format_tbl(129).pos, v_format_tbl(129).len);   -- 明細08明細行No
        v_if_work_tbl(v_wk_cnt).d08_item                    := SUBSTRB(v_line, v_format_tbl(130).pos, v_format_tbl(130).len);   -- 明細08EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d08_unif_num                := SUBSTRB(v_line, v_format_tbl(131).pos, v_format_tbl(131).len);   -- 明細08EDI背番号
        v_if_work_tbl(v_wk_cnt).d08_delv_req_no             := SUBSTRB(v_line, v_format_tbl(132).pos, v_format_tbl(132).len);   -- 明細08EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d08_acm_qty                 := SUBSTRB(v_line, v_format_tbl(133).pos, v_format_tbl(133).len);   -- 明細08EDI収容数
        v_if_work_tbl(v_wk_cnt).d08_box_qty                 := SUBSTRB(v_line, v_format_tbl(134).pos, v_format_tbl(134).len);   -- 明細08箱数
        v_if_work_tbl(v_wk_cnt).d08_delv_qty                := SUBSTRB(v_line, v_format_tbl(135).pos, v_format_tbl(135).len);   -- 明細08EDI納入数
        v_if_work_tbl(v_wk_cnt).d08_item_name               := SUBSTRB(v_line, v_format_tbl(136).pos, v_format_tbl(136).len);   -- 明細08EDI品名
        v_if_work_tbl(v_wk_cnt).d08_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(137).pos, v_format_tbl(137).len);   -- 明細08EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d08_cut_div                 := SUBSTRB(v_line, v_format_tbl(138).pos, v_format_tbl(138).len);   -- 明細08EDI打切区分
        v_if_work_tbl(v_wk_cnt).d08_budget_group            := SUBSTRB(v_line, v_format_tbl(139).pos, v_format_tbl(139).len);   -- 明細08予算単位コード
        v_if_work_tbl(v_wk_cnt).d08_budget_group_name       := SUBSTRB(v_line, v_format_tbl(140).pos, v_format_tbl(140).len);   -- 明細08予算単位名称
        v_if_work_tbl(v_wk_cnt).d09_dtl_no                  := SUBSTRB(v_line, v_format_tbl(141).pos, v_format_tbl(141).len);   -- 明細09明細行No
        v_if_work_tbl(v_wk_cnt).d09_item                    := SUBSTRB(v_line, v_format_tbl(142).pos, v_format_tbl(142).len);   -- 明細09EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d09_unif_num                := SUBSTRB(v_line, v_format_tbl(143).pos, v_format_tbl(143).len);   -- 明細09EDI背番号
        v_if_work_tbl(v_wk_cnt).d09_delv_req_no             := SUBSTRB(v_line, v_format_tbl(144).pos, v_format_tbl(144).len);   -- 明細09EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d09_acm_qty                 := SUBSTRB(v_line, v_format_tbl(145).pos, v_format_tbl(145).len);   -- 明細09EDI収容数
        v_if_work_tbl(v_wk_cnt).d09_box_qty                 := SUBSTRB(v_line, v_format_tbl(146).pos, v_format_tbl(146).len);   -- 明細09箱数
        v_if_work_tbl(v_wk_cnt).d09_delv_qty                := SUBSTRB(v_line, v_format_tbl(147).pos, v_format_tbl(147).len);   -- 明細09EDI納入数
        v_if_work_tbl(v_wk_cnt).d09_item_name               := SUBSTRB(v_line, v_format_tbl(148).pos, v_format_tbl(148).len);   -- 明細09EDI品名
        v_if_work_tbl(v_wk_cnt).d09_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(149).pos, v_format_tbl(149).len);   -- 明細09EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d09_cut_div                 := SUBSTRB(v_line, v_format_tbl(150).pos, v_format_tbl(150).len);   -- 明細09EDI打切区分
        v_if_work_tbl(v_wk_cnt).d09_budget_group            := SUBSTRB(v_line, v_format_tbl(151).pos, v_format_tbl(151).len);   -- 明細09予算単位コード
        v_if_work_tbl(v_wk_cnt).d09_budget_group_name       := SUBSTRB(v_line, v_format_tbl(152).pos, v_format_tbl(152).len);   -- 明細09予算単位名称
        v_if_work_tbl(v_wk_cnt).d10_dtl_no                  := SUBSTRB(v_line, v_format_tbl(153).pos, v_format_tbl(153).len);   -- 明細10明細行No
        v_if_work_tbl(v_wk_cnt).d10_item                    := SUBSTRB(v_line, v_format_tbl(154).pos, v_format_tbl(154).len);   -- 明細10EDI表示用品番
        v_if_work_tbl(v_wk_cnt).d10_unif_num                := SUBSTRB(v_line, v_format_tbl(155).pos, v_format_tbl(155).len);   -- 明細10EDI背番号
        v_if_work_tbl(v_wk_cnt).d10_delv_req_no             := SUBSTRB(v_line, v_format_tbl(156).pos, v_format_tbl(156).len);   -- 明細10EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).d10_acm_qty                 := SUBSTRB(v_line, v_format_tbl(157).pos, v_format_tbl(157).len);   -- 明細10EDI収容数
        v_if_work_tbl(v_wk_cnt).d10_box_qty                 := SUBSTRB(v_line, v_format_tbl(158).pos, v_format_tbl(158).len);   -- 明細10箱数
        v_if_work_tbl(v_wk_cnt).d10_delv_qty                := SUBSTRB(v_line, v_format_tbl(159).pos, v_format_tbl(159).len);   -- 明細10EDI納入数
        v_if_work_tbl(v_wk_cnt).d10_item_name               := SUBSTRB(v_line, v_format_tbl(160).pos, v_format_tbl(160).len);   -- 明細10EDI品名
        v_if_work_tbl(v_wk_cnt).d10_delv_dtl_area           := SUBSTRB(v_line, v_format_tbl(161).pos, v_format_tbl(161).len);   -- 明細10EDI納品明細ｴﾘｱ
        v_if_work_tbl(v_wk_cnt).d10_cut_div                 := SUBSTRB(v_line, v_format_tbl(162).pos, v_format_tbl(162).len);   -- 明細10EDI打切区分
        v_if_work_tbl(v_wk_cnt).d10_budget_group            := SUBSTRB(v_line, v_format_tbl(163).pos, v_format_tbl(163).len);   -- 明細10予算単位コード
        v_if_work_tbl(v_wk_cnt).d10_budget_group_name       := SUBSTRB(v_line, v_format_tbl(164).pos, v_format_tbl(164).len);   -- 明細10予算単位名称
        v_if_work_tbl(v_wk_cnt).bef_issue_div               := SUBSTRB(v_line, v_format_tbl(165).pos, v_format_tbl(165).len);   -- 前工程発行区分     V1.001 Add
        v_if_work_tbl(v_wk_cnt).free_space                  := SUBSTRB(v_line, v_format_tbl(166).pos, v_format_tbl(166).len);   -- あき
        
        
        -- ■項目毎の必須入力チェック
        -- 発注納番
        IF TRIM(v_if_work_tbl(v_wk_cnt).order_delv_no) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0356').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 工場コード
        IF TRIM(v_if_work_tbl(v_wk_cnt).ven_office) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0357').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 納入日
        IF TRIM(v_if_work_tbl(v_wk_cnt).delv_date) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0358').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 納入便
        IF TRIM(v_if_work_tbl(v_wk_cnt).delv_num) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0359').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 頁No
        IF TRIM(v_if_work_tbl(v_wk_cnt).page_no) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0360').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        
        -- ■項目毎の属性チェック
        -- 納入日
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).delv_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0361').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 納入便
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).delv_num) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0378').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 総箱数
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).total_box_qty) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0370').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 頁No
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).page_no) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0371').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 総頁No
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).total_page_no) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0372').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;

        -- 発注日
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).order_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0362').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- EDI納入指示日
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).edi_delv_date, 'YYYYMMDD') = 0  THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0363').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- EDI発行日 = 0 
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).issue_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0364').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        -- 前工程発行区分
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).bef_issue_div) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info,  g_msg_id('c_msg_id_E0402').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;

        
        -- 明細部をレコード型に設定する
        v_nou_dtl_wk.DELETE;
        
        -- EDI表示用品番(01～10)
        v_nou_dtl_wk(1).item := v_if_work_tbl(v_wk_cnt).d01_item;
        v_nou_dtl_wk(2).item := v_if_work_tbl(v_wk_cnt).d02_item;
        v_nou_dtl_wk(3).item := v_if_work_tbl(v_wk_cnt).d03_item;
        v_nou_dtl_wk(4).item := v_if_work_tbl(v_wk_cnt).d04_item;
        v_nou_dtl_wk(5).item := v_if_work_tbl(v_wk_cnt).d05_item;
        v_nou_dtl_wk(6).item := v_if_work_tbl(v_wk_cnt).d06_item;
        v_nou_dtl_wk(7).item := v_if_work_tbl(v_wk_cnt).d07_item;
        v_nou_dtl_wk(8).item := v_if_work_tbl(v_wk_cnt).d08_item;
        v_nou_dtl_wk(9).item := v_if_work_tbl(v_wk_cnt).d09_item;
        v_nou_dtl_wk(10).item:= v_if_work_tbl(v_wk_cnt).d10_item;
        
        -- 明細行No(01～10)
        v_nou_dtl_wk(1).dtl_no := v_if_work_tbl(v_wk_cnt).d01_dtl_no;
        v_nou_dtl_wk(2).dtl_no := v_if_work_tbl(v_wk_cnt).d02_dtl_no;
        v_nou_dtl_wk(3).dtl_no := v_if_work_tbl(v_wk_cnt).d03_dtl_no;
        v_nou_dtl_wk(4).dtl_no := v_if_work_tbl(v_wk_cnt).d04_dtl_no;
        v_nou_dtl_wk(5).dtl_no := v_if_work_tbl(v_wk_cnt).d05_dtl_no;
        v_nou_dtl_wk(6).dtl_no := v_if_work_tbl(v_wk_cnt).d06_dtl_no;
        v_nou_dtl_wk(7).dtl_no := v_if_work_tbl(v_wk_cnt).d07_dtl_no;
        v_nou_dtl_wk(8).dtl_no := v_if_work_tbl(v_wk_cnt).d08_dtl_no;
        v_nou_dtl_wk(9).dtl_no := v_if_work_tbl(v_wk_cnt).d09_dtl_no;
        v_nou_dtl_wk(10).dtl_no:= v_if_work_tbl(v_wk_cnt).d10_dtl_no;
        
        -- EDI収容数
        v_nou_dtl_wk(1).acm_qty := v_if_work_tbl(v_wk_cnt).d01_acm_qty;
        v_nou_dtl_wk(2).acm_qty := v_if_work_tbl(v_wk_cnt).d02_acm_qty;
        v_nou_dtl_wk(3).acm_qty := v_if_work_tbl(v_wk_cnt).d03_acm_qty;
        v_nou_dtl_wk(4).acm_qty := v_if_work_tbl(v_wk_cnt).d04_acm_qty;
        v_nou_dtl_wk(5).acm_qty := v_if_work_tbl(v_wk_cnt).d05_acm_qty;
        v_nou_dtl_wk(6).acm_qty := v_if_work_tbl(v_wk_cnt).d06_acm_qty;
        v_nou_dtl_wk(7).acm_qty := v_if_work_tbl(v_wk_cnt).d07_acm_qty;
        v_nou_dtl_wk(8).acm_qty := v_if_work_tbl(v_wk_cnt).d08_acm_qty;
        v_nou_dtl_wk(9).acm_qty := v_if_work_tbl(v_wk_cnt).d09_acm_qty;
        v_nou_dtl_wk(10).acm_qty:= v_if_work_tbl(v_wk_cnt).d10_acm_qty;
        
        -- 箱数
        v_nou_dtl_wk(1).box_qty := v_if_work_tbl(v_wk_cnt).d01_box_qty;
        v_nou_dtl_wk(2).box_qty := v_if_work_tbl(v_wk_cnt).d02_box_qty;
        v_nou_dtl_wk(3).box_qty := v_if_work_tbl(v_wk_cnt).d03_box_qty;
        v_nou_dtl_wk(4).box_qty := v_if_work_tbl(v_wk_cnt).d04_box_qty;
        v_nou_dtl_wk(5).box_qty := v_if_work_tbl(v_wk_cnt).d05_box_qty;
        v_nou_dtl_wk(6).box_qty := v_if_work_tbl(v_wk_cnt).d06_box_qty;
        v_nou_dtl_wk(7).box_qty := v_if_work_tbl(v_wk_cnt).d07_box_qty;
        v_nou_dtl_wk(8).box_qty := v_if_work_tbl(v_wk_cnt).d08_box_qty;
        v_nou_dtl_wk(9).box_qty := v_if_work_tbl(v_wk_cnt).d09_box_qty;
        v_nou_dtl_wk(10).box_qty:= v_if_work_tbl(v_wk_cnt).d10_box_qty;
        
        -- EDI納入数
        v_nou_dtl_wk(1).delv_qty := v_if_work_tbl(v_wk_cnt).d01_delv_qty;
        v_nou_dtl_wk(2).delv_qty := v_if_work_tbl(v_wk_cnt).d02_delv_qty;
        v_nou_dtl_wk(3).delv_qty := v_if_work_tbl(v_wk_cnt).d03_delv_qty;
        v_nou_dtl_wk(4).delv_qty := v_if_work_tbl(v_wk_cnt).d04_delv_qty;
        v_nou_dtl_wk(5).delv_qty := v_if_work_tbl(v_wk_cnt).d05_delv_qty;
        v_nou_dtl_wk(6).delv_qty := v_if_work_tbl(v_wk_cnt).d06_delv_qty;
        v_nou_dtl_wk(7).delv_qty := v_if_work_tbl(v_wk_cnt).d07_delv_qty;
        v_nou_dtl_wk(8).delv_qty := v_if_work_tbl(v_wk_cnt).d08_delv_qty;
        v_nou_dtl_wk(9).delv_qty := v_if_work_tbl(v_wk_cnt).d09_delv_qty;
        v_nou_dtl_wk(10).delv_qty:= v_if_work_tbl(v_wk_cnt).d10_delv_qty;
        
        -- 品番毎の繰返し処理
        FOR i IN 1..10
        LOOP
          IF v_nou_dtl_wk(i).dtl_no != '00' THEN
            
            -- EDI表示用品番が空白
            IF TRIM(v_nou_dtl_wk(i).item) IS NULL THEN
              C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0373').val, TO_CHAR(v_wk_cnt) || '行目 明細' || TO_CHAR(i) || '番目');
              v_record_err_flg := TRUE;
            END IF;
            --明細行Noが数値変換できない
            IF C_S9001Q(1, v_nou_dtl_wk(i).dtl_no) = 0 THEN
              C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0374').val, TO_CHAR(v_wk_cnt) || '行目 明細' || TO_CHAR(i) || '番目');
              v_record_err_flg := TRUE;
            END IF;
            --EDI収容数が数値変換できない
            IF C_S9001Q(1, v_nou_dtl_wk(i).acm_qty) = 0 THEN
              C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0375').val, TO_CHAR(v_wk_cnt) || '行目 明細' || TO_CHAR(i) || '番目');
              v_record_err_flg := TRUE;
            END IF;
            --箱数が数値変換できない
            IF C_S9001Q(1, v_nou_dtl_wk(i).box_qty) = 0 THEN
              C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0376').val, TO_CHAR(v_wk_cnt) || '行目 明細' || TO_CHAR(i) || '番目');
              v_record_err_flg := TRUE;
            END IF;
            --EDI納入数が数値変換できない
            IF C_S9001Q(1, v_nou_dtl_wk(i).delv_qty) = 0 THEN
              C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0377').val, TO_CHAR(v_wk_cnt) || '行目 明細' || TO_CHAR(i) || '番目');
              v_record_err_flg := TRUE;
            END IF;
          END IF;
        END LOOP;

        IF v_record_err_flg THEN
          -- 行チェックでエラーがあった場合
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0379').val, TO_CHAR(v_wk_cnt) || '行目');
          v_nohin_err_flg := TRUE;
        ELSE
          -- 行チェックOKの場合 正常件数をカウントする
          v_ok_count := v_ok_count + 1;
        END IF;
        
        -- ■登録・更新処理
        --     規定件数までメモリに溜め込む
        IF v_if_work_tbl.COUNT >= v_data_max_count THEN
          
          
          -- 登録・更新処理を実施
          pr_insert_nouhin_if_table(  p_ccn
                                    , v_if_work_tbl
                                    , v_wk_cnt
                                    , p_out_message_cd
                                    , p_out_result
                                    , p_out_exe_flg
                                   );
          
          IF NOT p_out_exe_flg THEN
            C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
            RETURN;
          END IF;
          
          -- 処理件数を加算
          v_count  := v_count + v_wk_cnt;
          v_wk_cnt := 0;
          
          -- ワークテーブルの初期化
          v_if_work_tbl.DELETE;
        END IF;
        
        i := i + 1;
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          -- ファイルの終端
          EXIT;
        WHEN UTL_FILE.READ_ERROR THEN
          -- ファイルを開いていたら閉じる
          IF UTL_FILE.IS_OPEN(v_file_handle) THEN
            UTL_FILE.FCLOSE(v_file_handle);
          END IF;
          
          p_out_message_cd := g_msg_id('c_msg_id_E0353').val;
          p_out_result     := g_const_char('c_result_error').val;
          C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
          RETURN;
      END;
      
    END LOOP;
    
    -- ファイルを閉じる
    UTL_FILE.FCLOSE(v_file_handle);
    
    -- 登録・更新処理を実施(ワークに残っている場合のみ）
    IF v_wk_cnt > 0 THEN
      
      -- 登録・更新処理を実施
      pr_insert_nouhin_if_table(  p_ccn
                                , v_if_work_tbl
                                , v_wk_cnt
                                , p_out_message_cd
                                , p_out_result
                                , p_out_exe_flg
                               );
      
          IF NOT p_out_exe_flg THEN
            C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
            RETURN;
          END IF;

      -- 処理件数を加算
      v_count  := v_count + v_wk_cnt;
      v_wk_cnt := 0;
      
      -- ワークテーブルの初期化
      v_if_work_tbl.DELETE;
    END IF;
    
  EXCEPTION
    WHEN OTHERS THEN
      -- ファイルを開いていたら閉じる
      IF UTL_FILE.IS_OPEN(v_file_handle) THEN
        UTL_FILE.FCLOSE(v_file_handle);
      END IF;
      
      g_debug_buffer := 'ファイル読み込み中にエラーが発生しました。';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      g_debug_buffer := '  ファイル：' || p_recv_dir || p_file_name;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      RAISE;
  END;
  
  
  p_total_count    := i;
  p_ok_count       := v_ok_count;

  IF v_nohin_err_flg = FALSE THEN
    -- 正常終了
    g_debug_buffer := '  ■TOPICS後工程納品書発行IF[C_S503D]  登録件数：' || TO_CHAR(v_count);
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
  ELSE
    -- 異常終了
    p_out_exe_flg := FALSE;
    p_out_message_cd := g_msg_id('c_msg_id_E0379').val;
    p_out_result     := g_const_char('c_result_error').val;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);

    RETURN;
  END IF;
  
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
    
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_read_nouhin_file;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : TOPICS後工程納品書発行IFテーブル追加処理
  概要   : TOPICS後工程納品書発行IFテーブルに追加する
  名前   : pr_insert_nouhin_if_table
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_tbl_if_work      : IN  TOPICS後工程納品書発行IFレコード
    p_out_count        : OUT 登録・更新件数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_nouhin_if_table(
    p_ccn                IN   VARCHAR2
  , p_tbl_if_work        IN   tbl_nouhin_if_type
  , p_out_count          OUT  PLS_INTEGER
  , p_out_message_cd     OUT  VARCHAR2
  , p_out_result         OUT  VARCHAR2
  , p_out_exe_flg        OUT  BOOLEAN
)
IS
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_nouhin_if_table', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  FORALL i in 1 .. p_tbl_if_work.COUNT
  INSERT INTO  c_s503d  trn
  (    trn.ccn                    -- 会社コード
     , trn.job_no                 -- TOPICS送受信管理NO
     , trn.file_name              -- ファイル名
     , trn.record_seq             -- 明細番号
     , trn.ven_office             -- 工場コード
     , trn.vendor                 -- 仕入先
     , trn.factory_div            -- 仕入先工区
     , trn.recv                   -- 受入
     , trn.ship_loc               -- 出荷場
     , trn.delv_date              -- 納入日
     , trn.delv_num               -- 納入便
     , trn.order_delv_no          -- 発注納番
     , trn.delv                   -- 納入先
     , trn.delv_ven_office        -- 納入先工区
     , trn.order_date             -- 発注日
     , trn.kanban_issue_flg       -- かんばん発行フラグ
     , trn.org_company            -- EDI発注元企業コード
     , trn.org_ven_office         -- EDI発注元工区コード
     , trn.dest_company           -- EDI納入先企業コード
     , trn.dest_ven_office        -- EDI納入先工区コード
     , trn.dest_delv_loc          -- EDI納入場所
     , trn.src_company            -- EDI出荷元企業コード
     , trn.src_ven_office         -- EDI出荷元工区コード
     , trn.src_ship_loc           -- EDI出荷場所
     , trn.org_company_name       -- EDI発注元企業名称
     , trn.org_ven_office_name    -- EDI発注元工場名称
     , trn.dest_company_name      -- EDI納入先企業名称
     , trn.dest_ven_office_name   -- EDI納入先工場名称
     , trn.src_company_name       -- EDI出荷元企業名称
     , trn.src_ven_office_name    -- EDI出荷元工場名称
     , trn.src_ship_loc_name      -- EDI出荷場所名称
     , trn.buyer                  -- EDI手配担当
     , trn.regular_div_name       -- EDI定期不定期区分名
     , trn.edi_delv_date          -- EDI納入日
     , trn.edi_delv_num           -- EDI納入便
     , trn.delv_no                -- 納品書番号
     , trn.car_maker1             -- 納品書カーメーカエリアヘッダー１
     , trn.car_maker2             -- 納品書カーメーカエリアヘッダー２
     , trn.car_maker3             -- 納品書カーメーカエリアヘッダー３
     , trn.car_maker4             -- 納品書カーメーカエリアヘッダー４
     , trn.slip_div               -- EDI帳票区分
     , trn.appl_div               -- EDI適用業務区分
     , trn.regular_div            -- EDI定期不定期区分
     , trn.issue_date             -- EDI発行日
     , trn.total_box_qty          -- 総箱数
     , trn.page_no                -- 頁No
     , trn.total_page_no          -- 総頁No
     , trn.end_comment            -- ENDコメント
     , trn.d01_dtl_no             -- 明細01明細行No
     , trn.d01_item               -- 明細01EDI表示用品番
     , trn.d01_unif_num           -- 明細01EDI背番号
     , trn.d01_delv_req_no        -- 明細01EDI納入指示明細
     , trn.d01_acm_qty            -- 明細01EDI収容数
     , trn.d01_box_qty            -- 明細01箱数
     , trn.d01_delv_qty           -- 明細01EDI納入数
     , trn.d01_item_name          -- 明細01EDI品名
     , trn.d01_delv_dtl_area      -- 明細01EDI納品明細ｴﾘｱ
     , trn.d01_cut_div            -- 明細01EDI打切区分
     , trn.d01_budget_group       -- 明細01予算単位コード
     , trn.d01_budget_group_name  -- 明細01予算単位名称
     , trn.d02_dtl_no             -- 明細02明細行No
     , trn.d02_item               -- 明細02EDI表示用品番
     , trn.d02_unif_num           -- 明細02EDI背番号
     , trn.d02_delv_req_no        -- 明細02EDI納入指示明細
     , trn.d02_acm_qty            -- 明細02EDI収容数
     , trn.d02_box_qty            -- 明細02箱数
     , trn.d02_delv_qty           -- 明細02EDI納入数
     , trn.d02_item_name          -- 明細02EDI品名
     , trn.d02_delv_dtl_area      -- 明細02EDI納品明細ｴﾘｱ
     , trn.d02_cut_div            -- 明細02EDI打切区分
     , trn.d02_budget_group       -- 明細02予算単位コード
     , trn.d02_budget_group_name  -- 明細02予算単位名称
     , trn.d03_dtl_no             -- 明細03明細行No
     , trn.d03_item               -- 明細03EDI表示用品番
     , trn.d03_unif_num           -- 明細03EDI背番号
     , trn.d03_delv_req_no        -- 明細03EDI納入指示明細
     , trn.d03_acm_qty            -- 明細03EDI収容数
     , trn.d03_box_qty            -- 明細03箱数
     , trn.d03_delv_qty           -- 明細03EDI納入数
     , trn.d03_item_name          -- 明細03EDI品名
     , trn.d03_delv_dtl_area      -- 明細03EDI納品明細ｴﾘｱ
     , trn.d03_cut_div            -- 明細03EDI打切区分
     , trn.d03_budget_group       -- 明細03予算単位コード
     , trn.d03_budget_group_name  -- 明細03予算単位名称
     , trn.d04_dtl_no             -- 明細04明細行No
     , trn.d04_item               -- 明細04EDI表示用品番
     , trn.d04_unif_num           -- 明細04EDI背番号
     , trn.d04_delv_req_no        -- 明細04EDI納入指示明細
     , trn.d04_acm_qty            -- 明細04EDI収容数
     , trn.d04_box_qty            -- 明細04箱数
     , trn.d04_delv_qty           -- 明細04EDI納入数
     , trn.d04_item_name          -- 明細04EDI品名
     , trn.d04_delv_dtl_area      -- 明細04EDI納品明細ｴﾘｱ
     , trn.d04_cut_div            -- 明細04EDI打切区分
     , trn.d04_budget_group       -- 明細04予算単位コード
     , trn.d04_budget_group_name  -- 明細04予算単位名称
     , trn.d05_dtl_no             -- 明細05明細行No
     , trn.d05_item               -- 明細05EDI表示用品番
     , trn.d05_unif_num           -- 明細05EDI背番号
     , trn.d05_delv_req_no        -- 明細05EDI納入指示明細
     , trn.d05_acm_qty            -- 明細05EDI収容数
     , trn.d05_box_qty            -- 明細05箱数
     , trn.d05_delv_qty           -- 明細05EDI納入数
     , trn.d05_item_name          -- 明細05EDI品名
     , trn.d05_delv_dtl_area      -- 明細05EDI納品明細ｴﾘｱ
     , trn.d05_cut_div            -- 明細05EDI打切区分
     , trn.d05_budget_group       -- 明細05予算単位コード
     , trn.d05_budget_group_name  -- 明細05予算単位名称
     , trn.d06_dtl_no             -- 明細06明細行No
     , trn.d06_item               -- 明細06EDI表示用品番
     , trn.d06_unif_num           -- 明細06EDI背番号
     , trn.d06_delv_req_no        -- 明細06EDI納入指示明細
     , trn.d06_acm_qty            -- 明細06EDI収容数
     , trn.d06_box_qty            -- 明細06箱数
     , trn.d06_delv_qty           -- 明細06EDI納入数
     , trn.d06_item_name          -- 明細06EDI品名
     , trn.d06_delv_dtl_area      -- 明細06EDI納品明細ｴﾘｱ
     , trn.d06_cut_div            -- 明細06EDI打切区分
     , trn.d06_budget_group       -- 明細06予算単位コード
     , trn.d06_budget_group_name  -- 明細06予算単位名称
     , trn.d07_dtl_no             -- 明細07明細行No
     , trn.d07_item               -- 明細07EDI表示用品番
     , trn.d07_unif_num           -- 明細07EDI背番号
     , trn.d07_delv_req_no        -- 明細07EDI納入指示明細
     , trn.d07_acm_qty            -- 明細07EDI収容数
     , trn.d07_box_qty            -- 明細07箱数
     , trn.d07_delv_qty           -- 明細07EDI納入数
     , trn.d07_item_name          -- 明細07EDI品名
     , trn.d07_delv_dtl_area      -- 明細07EDI納品明細ｴﾘｱ
     , trn.d07_cut_div            -- 明細07EDI打切区分
     , trn.d07_budget_group       -- 明細07予算単位コード
     , trn.d07_budget_group_name  -- 明細07予算単位名称
     , trn.d08_dtl_no             -- 明細08明細行No
     , trn.d08_item               -- 明細08EDI表示用品番
     , trn.d08_unif_num           -- 明細08EDI背番号
     , trn.d08_delv_req_no        -- 明細08EDI納入指示明細
     , trn.d08_acm_qty            -- 明細08EDI収容数
     , trn.d08_box_qty            -- 明細08箱数
     , trn.d08_delv_qty           -- 明細08EDI納入数
     , trn.d08_item_name          -- 明細08EDI品名
     , trn.d08_delv_dtl_area      -- 明細08EDI納品明細ｴﾘｱ
     , trn.d08_cut_div            -- 明細08EDI打切区分
     , trn.d08_budget_group       -- 明細08予算単位コード
     , trn.d08_budget_group_name  -- 明細08予算単位名称
     , trn.d09_dtl_no             -- 明細09明細行No
     , trn.d09_item               -- 明細09EDI表示用品番
     , trn.d09_unif_num           -- 明細09EDI背番号
     , trn.d09_delv_req_no        -- 明細09EDI納入指示明細
     , trn.d09_acm_qty            -- 明細09EDI収容数
     , trn.d09_box_qty            -- 明細09箱数
     , trn.d09_delv_qty           -- 明細09EDI納入数
     , trn.d09_item_name          -- 明細09EDI品名
     , trn.d09_delv_dtl_area      -- 明細09EDI納品明細ｴﾘｱ
     , trn.d09_cut_div            -- 明細09EDI打切区分
     , trn.d09_budget_group       -- 明細09予算単位コード
     , trn.d09_budget_group_name  -- 明細09予算単位名称
     , trn.d10_dtl_no             -- 明細10明細行No
     , trn.d10_item               -- 明細10EDI表示用品番
     , trn.d10_unif_num           -- 明細10EDI背番号
     , trn.d10_delv_req_no        -- 明細10EDI納入指示明細
     , trn.d10_acm_qty            -- 明細10EDI収容数
     , trn.d10_box_qty            -- 明細10箱数
     , trn.d10_delv_qty           -- 明細10EDI納入数
     , trn.d10_item_name          -- 明細10EDI品名
     , trn.d10_delv_dtl_area      -- 明細10EDI納品明細ｴﾘｱ
     , trn.d10_cut_div            -- 明細10EDI打切区分
     , trn.d10_budget_group       -- 明細10予算単位コード
     , trn.d10_budget_group_name  -- 明細10予算単位名称
     , trn.bef_issue_div          -- 前工程発行区分          V1.001 Add
     , trn.free_space             -- あき
     , trn.lock_date              -- タイムスタンプ日付
     , trn.lock_time              -- タイムスタンプ時刻
     , trn.insert_dtm             -- データ登録日時
     , trn.insert_program         -- データ登録元プログラム
     , trn.insert_id              -- データ登録元リソース
     , trn.update_dtm             -- データ更新日時
     , trn.update_program         -- データ更新元プログラム
     , trn.update_id              -- データ更新元リソース
  )
  VALUES(
       p_ccn                                   -- 会社コード
     , p_tbl_if_work(i).job_no                 -- TOPICS送受信管理NO
     , p_tbl_if_work(i).file_name              -- ファイル名
     , p_tbl_if_work(i).record_seq             -- 明細番号
     , p_tbl_if_work(i).ven_office             -- 工場コード
     , p_tbl_if_work(i).vendor                 -- 仕入先
     , p_tbl_if_work(i).factory_div            -- 仕入先工区
     , p_tbl_if_work(i).recv                   -- 受入
     , p_tbl_if_work(i).ship_loc               -- 出荷場
     , p_tbl_if_work(i).delv_date              -- 納入日
     , p_tbl_if_work(i).delv_num               -- 納入便
     , p_tbl_if_work(i).order_delv_no          -- 発注納番
     , p_tbl_if_work(i).delv                   -- 納入先
     , p_tbl_if_work(i).delv_ven_office        -- 納入先工区
     , p_tbl_if_work(i).order_date             -- 発注日
     , p_tbl_if_work(i).kanban_issue_flg       -- かんばん発行フラグ
     , p_tbl_if_work(i).org_company            -- EDI発注元企業コード
     , p_tbl_if_work(i).org_ven_office         -- EDI発注元工区コード
     , p_tbl_if_work(i).dest_company           -- EDI納入先企業コード
     , p_tbl_if_work(i).dest_ven_office        -- EDI納入先工区コード
     , p_tbl_if_work(i).dest_delv_loc          -- EDI納入場所
     , p_tbl_if_work(i).src_company            -- EDI出荷元企業コード
     , p_tbl_if_work(i).src_ven_office         -- EDI出荷元工区コード
     , p_tbl_if_work(i).src_ship_loc           -- EDI出荷場所
     , p_tbl_if_work(i).org_company_name       -- EDI発注元企業名称
     , p_tbl_if_work(i).org_ven_office_name    -- EDI発注元工場名称
     , p_tbl_if_work(i).dest_company_name      -- EDI納入先企業名称
     , p_tbl_if_work(i).dest_ven_office_name   -- EDI納入先工場名称
     , p_tbl_if_work(i).src_company_name       -- EDI出荷元企業名称
     , p_tbl_if_work(i).src_ven_office_name    -- EDI出荷元工場名称
     , p_tbl_if_work(i).src_ship_loc_name      -- EDI出荷場所名称
     , p_tbl_if_work(i).buyer                  -- EDI手配担当
     , p_tbl_if_work(i).regular_div_name       -- EDI定期不定期区分名
     , p_tbl_if_work(i).edi_delv_date          -- EDI納入日
     , p_tbl_if_work(i).edi_delv_num           -- EDI納入便
     , p_tbl_if_work(i).delv_no                -- 納品書番号
     , p_tbl_if_work(i).car_maker1             -- 納品書カーメーカエリアヘッダー１
     , p_tbl_if_work(i).car_maker2             -- 納品書カーメーカエリアヘッダー２
     , p_tbl_if_work(i).car_maker3             -- 納品書カーメーカエリアヘッダー３
     , p_tbl_if_work(i).car_maker4             -- 納品書カーメーカエリアヘッダー４
     , p_tbl_if_work(i).slip_div               -- EDI帳票区分
     , p_tbl_if_work(i).appl_div               -- EDI適用業務区分
     , p_tbl_if_work(i).regular_div            -- EDI定期不定期区分
     , p_tbl_if_work(i).issue_date             -- EDI発行日
     , p_tbl_if_work(i).total_box_qty          -- 総箱数
     , p_tbl_if_work(i).page_no                -- 頁No
     , p_tbl_if_work(i).total_page_no          -- 総頁No
     , p_tbl_if_work(i).end_comment            -- ENDコメント
     , p_tbl_if_work(i).d01_dtl_no             -- 明細01明細行No
     , p_tbl_if_work(i).d01_item               -- 明細01EDI表示用品番
     , p_tbl_if_work(i).d01_unif_num           -- 明細01EDI背番号
     , p_tbl_if_work(i).d01_delv_req_no        -- 明細01EDI納入指示明細
     , p_tbl_if_work(i).d01_acm_qty            -- 明細01EDI収容数
     , p_tbl_if_work(i).d01_box_qty            -- 明細01箱数
     , p_tbl_if_work(i).d01_delv_qty           -- 明細01EDI納入数
     , p_tbl_if_work(i).d01_item_name          -- 明細01EDI品名
     , p_tbl_if_work(i).d01_delv_dtl_area      -- 明細01EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d01_cut_div            -- 明細01EDI打切区分
     , p_tbl_if_work(i).d01_budget_group       -- 明細01予算単位コード
     , p_tbl_if_work(i).d01_budget_group_name  -- 明細01予算単位名称
     , p_tbl_if_work(i).d02_dtl_no             -- 明細02明細行No
     , p_tbl_if_work(i).d02_item               -- 明細02EDI表示用品番
     , p_tbl_if_work(i).d02_unif_num           -- 明細02EDI背番号
     , p_tbl_if_work(i).d02_delv_req_no        -- 明細02EDI納入指示明細
     , p_tbl_if_work(i).d02_acm_qty            -- 明細02EDI収容数
     , p_tbl_if_work(i).d02_box_qty            -- 明細02箱数
     , p_tbl_if_work(i).d02_delv_qty           -- 明細02EDI納入数
     , p_tbl_if_work(i).d02_item_name          -- 明細02EDI品名
     , p_tbl_if_work(i).d02_delv_dtl_area      -- 明細02EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d02_cut_div            -- 明細02EDI打切区分
     , p_tbl_if_work(i).d02_budget_group       -- 明細02予算単位コード
     , p_tbl_if_work(i).d02_budget_group_name  -- 明細02予算単位名称
     , p_tbl_if_work(i).d03_dtl_no             -- 明細03明細行No
     , p_tbl_if_work(i).d03_item               -- 明細03EDI表示用品番
     , p_tbl_if_work(i).d03_unif_num           -- 明細03EDI背番号
     , p_tbl_if_work(i).d03_delv_req_no        -- 明細03EDI納入指示明細
     , p_tbl_if_work(i).d03_acm_qty            -- 明細03EDI収容数
     , p_tbl_if_work(i).d03_box_qty            -- 明細03箱数
     , p_tbl_if_work(i).d03_delv_qty           -- 明細03EDI納入数
     , p_tbl_if_work(i).d03_item_name          -- 明細03EDI品名
     , p_tbl_if_work(i).d03_delv_dtl_area      -- 明細03EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d03_cut_div            -- 明細03EDI打切区分
     , p_tbl_if_work(i).d03_budget_group       -- 明細03予算単位コード
     , p_tbl_if_work(i).d03_budget_group_name  -- 明細03予算単位名称
     , p_tbl_if_work(i).d04_dtl_no             -- 明細04明細行No
     , p_tbl_if_work(i).d04_item               -- 明細04EDI表示用品番
     , p_tbl_if_work(i).d04_unif_num           -- 明細04EDI背番号
     , p_tbl_if_work(i).d04_delv_req_no        -- 明細04EDI納入指示明細
     , p_tbl_if_work(i).d04_acm_qty            -- 明細04EDI収容数
     , p_tbl_if_work(i).d04_box_qty            -- 明細04箱数
     , p_tbl_if_work(i).d04_delv_qty           -- 明細04EDI納入数
     , p_tbl_if_work(i).d04_item_name          -- 明細04EDI品名
     , p_tbl_if_work(i).d04_delv_dtl_area      -- 明細04EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d04_cut_div            -- 明細04EDI打切区分
     , p_tbl_if_work(i).d04_budget_group       -- 明細04予算単位コード
     , p_tbl_if_work(i).d04_budget_group_name  -- 明細04予算単位名称
     , p_tbl_if_work(i).d05_dtl_no             -- 明細05明細行No
     , p_tbl_if_work(i).d05_item               -- 明細05EDI表示用品番
     , p_tbl_if_work(i).d05_unif_num           -- 明細05EDI背番号
     , p_tbl_if_work(i).d05_delv_req_no        -- 明細05EDI納入指示明細
     , p_tbl_if_work(i).d05_acm_qty            -- 明細05EDI収容数
     , p_tbl_if_work(i).d05_box_qty            -- 明細05箱数
     , p_tbl_if_work(i).d05_delv_qty           -- 明細05EDI納入数
     , p_tbl_if_work(i).d05_item_name          -- 明細05EDI品名
     , p_tbl_if_work(i).d05_delv_dtl_area      -- 明細05EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d05_cut_div            -- 明細05EDI打切区分
     , p_tbl_if_work(i).d05_budget_group       -- 明細05予算単位コード
     , p_tbl_if_work(i).d05_budget_group_name  -- 明細05予算単位名称
     , p_tbl_if_work(i).d06_dtl_no             -- 明細06明細行No
     , p_tbl_if_work(i).d06_item               -- 明細06EDI表示用品番
     , p_tbl_if_work(i).d06_unif_num           -- 明細06EDI背番号
     , p_tbl_if_work(i).d06_delv_req_no        -- 明細06EDI納入指示明細
     , p_tbl_if_work(i).d06_acm_qty            -- 明細06EDI収容数
     , p_tbl_if_work(i).d06_box_qty            -- 明細06箱数
     , p_tbl_if_work(i).d06_delv_qty           -- 明細06EDI納入数
     , p_tbl_if_work(i).d06_item_name          -- 明細06EDI品名
     , p_tbl_if_work(i).d06_delv_dtl_area      -- 明細06EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d06_cut_div            -- 明細06EDI打切区分
     , p_tbl_if_work(i).d06_budget_group       -- 明細06予算単位コード
     , p_tbl_if_work(i).d06_budget_group_name  -- 明細06予算単位名称
     , p_tbl_if_work(i).d07_dtl_no             -- 明細07明細行No
     , p_tbl_if_work(i).d07_item               -- 明細07EDI表示用品番
     , p_tbl_if_work(i).d07_unif_num           -- 明細07EDI背番号
     , p_tbl_if_work(i).d07_delv_req_no        -- 明細07EDI納入指示明細
     , p_tbl_if_work(i).d07_acm_qty            -- 明細07EDI収容数
     , p_tbl_if_work(i).d07_box_qty            -- 明細07箱数
     , p_tbl_if_work(i).d07_delv_qty           -- 明細07EDI納入数
     , p_tbl_if_work(i).d07_item_name          -- 明細07EDI品名
     , p_tbl_if_work(i).d07_delv_dtl_area      -- 明細07EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d07_cut_div            -- 明細07EDI打切区分
     , p_tbl_if_work(i).d07_budget_group       -- 明細07予算単位コード
     , p_tbl_if_work(i).d07_budget_group_name  -- 明細07予算単位名称
     , p_tbl_if_work(i).d08_dtl_no             -- 明細08明細行No
     , p_tbl_if_work(i).d08_item               -- 明細08EDI表示用品番
     , p_tbl_if_work(i).d08_unif_num           -- 明細08EDI背番号
     , p_tbl_if_work(i).d08_delv_req_no        -- 明細08EDI納入指示明細
     , p_tbl_if_work(i).d08_acm_qty            -- 明細08EDI収容数
     , p_tbl_if_work(i).d08_box_qty            -- 明細08箱数
     , p_tbl_if_work(i).d08_delv_qty           -- 明細08EDI納入数
     , p_tbl_if_work(i).d08_item_name          -- 明細08EDI品名
     , p_tbl_if_work(i).d08_delv_dtl_area      -- 明細08EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d08_cut_div            -- 明細08EDI打切区分
     , p_tbl_if_work(i).d08_budget_group       -- 明細08予算単位コード
     , p_tbl_if_work(i).d08_budget_group_name  -- 明細08予算単位名称
     , p_tbl_if_work(i).d09_dtl_no             -- 明細09明細行No
     , p_tbl_if_work(i).d09_item               -- 明細09EDI表示用品番
     , p_tbl_if_work(i).d09_unif_num           -- 明細09EDI背番号
     , p_tbl_if_work(i).d09_delv_req_no        -- 明細09EDI納入指示明細
     , p_tbl_if_work(i).d09_acm_qty            -- 明細09EDI収容数
     , p_tbl_if_work(i).d09_box_qty            -- 明細09箱数
     , p_tbl_if_work(i).d09_delv_qty           -- 明細09EDI納入数
     , p_tbl_if_work(i).d09_item_name          -- 明細09EDI品名
     , p_tbl_if_work(i).d09_delv_dtl_area      -- 明細09EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d09_cut_div            -- 明細09EDI打切区分
     , p_tbl_if_work(i).d09_budget_group       -- 明細09予算単位コード
     , p_tbl_if_work(i).d09_budget_group_name  -- 明細09予算単位名称
     , p_tbl_if_work(i).d10_dtl_no             -- 明細10明細行No
     , p_tbl_if_work(i).d10_item               -- 明細10EDI表示用品番
     , p_tbl_if_work(i).d10_unif_num           -- 明細10EDI背番号
     , p_tbl_if_work(i).d10_delv_req_no        -- 明細10EDI納入指示明細
     , p_tbl_if_work(i).d10_acm_qty            -- 明細10EDI収容数
     , p_tbl_if_work(i).d10_box_qty            -- 明細10箱数
     , p_tbl_if_work(i).d10_delv_qty           -- 明細10EDI納入数
     , p_tbl_if_work(i).d10_item_name          -- 明細10EDI品名
     , p_tbl_if_work(i).d10_delv_dtl_area      -- 明細10EDI納品明細ｴﾘｱ
     , p_tbl_if_work(i).d10_cut_div            -- 明細10EDI打切区分
     , p_tbl_if_work(i).d10_budget_group       -- 明細10予算単位コード
     , p_tbl_if_work(i).d10_budget_group_name  -- 明細10予算単位名称
     , p_tbl_if_work(i).bef_issue_div          -- 前工程発行区分          V1.001 Add
     , p_tbl_if_work(i).free_space             -- あき
     , TRUNC(SYSDATE)                               -- タイムスタンプ日付
     , TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
     , c_program_name                               -- データ登録元プログラム
     , g_exe_user_id                                -- データ登録元リソース
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ更新日時
     , c_program_name                               -- データ更新元プログラム
     , g_exe_user_id                                -- データ更新元リソース
  );
  
  -- 処理件数の設定
  p_out_count := p_tbl_if_work.COUNT;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0380').val;
    p_out_result     := g_const_char('c_result_error').val;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    RETURN;
END pr_insert_nouhin_if_table;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん受信ファイルの読込
  概要   : かんばん受信ファイルを読込、IFテーブルに登録する
  名前   : pr_read_kanban_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_job_no          : IN  TOPICS送受信履歴No
    p_recv_dir        : IN  受信フォルダ名
    p_file_name       : IN  ファイル名
    p_total_count     : OUT 総件数
    p_ok_count        : OUT OK件数
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_read_kanban_file(
    p_ccn               IN  VARCHAR2
  , p_job_no            IN  VARCHAR2
  , p_recv_dir          IN  VARCHAR2
  , p_file_name         IN  VARCHAR2
  , p_total_count       OUT PLS_INTEGER
  , p_ok_count          OUT PLS_INTEGER
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
  , p_out_exe_flg       OUT BOOLEAN
)
IS
  v_dmy_result     NUMBER(1) := 0;               -- 採番処理の結果(ダミー）
  -- ファイル存在確認結果
  v_file_chk       BOOLEAN;
  
  -- ファイルの読み取り関連
  v_file_handle    UTL_FILE.FILE_TYPE;
  v_line           VARCHAR2(30000);
  v_rec_count      PLS_INTEGER := 0;
  -- テキストファイルのフォーマット
  v_format_tbl     C_S9911Q.tbl_recv_format_type;  
  -- IF登録用レコード
  v_if_work_tbl    tbl_kanban_if_type;
  
  -- DB書き込み設定
  v_data_max_count PLS_INTEGER  := 30;  -- 設定した回数に１回ＤＢへ書き込む
  v_wk_cnt         PLS_INTEGER  := 0;  -- ＤＢ処理件数(ワーク)
  v_count          PLS_INTEGER  := 0;  -- ＤＢ処理件数
  i                PLS_INTEGER  := 0;  -- 添え字
  
  --エラーチェック
  v_record_err_flg BOOLEAN := FALSE;
  v_kanban_err_flg BOOLEAN := FALSE;
  
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_read_kanban_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- フォーマットテーブルの初期化
  v_format_tbl.DELETE;
  v_format_tbl := C_S9911Q.fn_get_recv_file_format(g_const_char('c_type_kanban').val);
  
  -- 処理件数、成功件数の初期化
  p_total_count := 0;
  p_ok_count    := 0;
  
  -- IF登録用レコードの初期化
  v_if_work_tbl.DELETE;
  
  BEGIN

    -- ファイルの存在確認
    v_file_chk := pf_exists_file ( p_recv_dir, p_file_name );
    IF (NOT v_file_chk) THEN
      p_out_message_cd := g_msg_id('c_msg_id_E0381').val;
      p_out_result     := g_const_char('c_result_error').val;
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
      RETURN;
    END IF;

    BEGIN
      -- ■ファイルオープン
      v_file_handle := UTL_FILE.FOPEN( p_recv_dir, p_file_name, 'R', c_const_read_max);
    EXCEPTION
      WHEN OTHERS THEN
        p_out_message_cd := g_msg_id('c_msg_id_E0381').val;
        p_out_result     := g_const_char('c_result_error').val;
        C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
        RETURN;
    END;
    
    
    LOOP
      v_record_err_flg := FALSE;
      
      BEGIN
        -- 1行取り出し
        UTL_FILE.GET_LINE(v_file_handle, v_line);
        
        -- 改行コード取出
        v_line := TRANSLATE (v_line , '#' || CHR(13) || CHR(10), '#');
        
        --g_debug_buffer := '  バイト数：' || TO_CHAR(LENGTHB(v_line));
        --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        
        -- 1レコードバイトサイズチェック
        IF LENGTHB(v_line) != c_kanban_length THEN
          -- ファイルを開いていたら閉じる
          IF UTL_FILE.IS_OPEN(v_file_handle) THEN
            UTL_FILE.FCLOSE(v_file_handle);
          END IF;
          
          g_debug_buffer := '  バイト数：' || TO_CHAR(LENGTHB(v_line));
          C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
          
          -- 異常終了をセット
          p_out_message_cd := g_msg_id('c_msg_id_E0384').val;
          C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
          
          p_out_result     := g_const_char('c_result_error').val;
          C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
          
          RETURN;
        END IF;
        
        v_wk_cnt := v_wk_cnt + 1;

        -- 主キー設定
        v_if_work_tbl(v_wk_cnt).job_no                      := p_job_no;           -- TOPICS送受信管理NO
        v_if_work_tbl(v_wk_cnt).file_name                   := p_file_name;        -- ファイル名
        v_if_work_tbl(v_wk_cnt).record_seq                  := i;                  -- 明細番号
        
        -- 項目毎に振分
        v_if_work_tbl(v_wk_cnt).kan_self                    := SUBSTRB(v_line, v_format_tbl(1).pos, v_format_tbl(1).len);         -- かんSELF
        v_if_work_tbl(v_wk_cnt).kan_revision                := SUBSTRB(v_line, v_format_tbl(2).pos, v_format_tbl(2).len);         -- かん改訂
        v_if_work_tbl(v_wk_cnt).ven_office                  := SUBSTRB(v_line, v_format_tbl(3).pos, v_format_tbl(3).len);         -- 工場コード
        v_if_work_tbl(v_wk_cnt).vendor                      := SUBSTRB(v_line, v_format_tbl(4).pos, v_format_tbl(4).len);         -- 仕入先
        v_if_work_tbl(v_wk_cnt).factory_div                 := SUBSTRB(v_line, v_format_tbl(5).pos, v_format_tbl(5).len);         -- 仕入先工区
        v_if_work_tbl(v_wk_cnt).recv                        := SUBSTRB(v_line, v_format_tbl(6).pos, v_format_tbl(6).len);         -- 受入
        v_if_work_tbl(v_wk_cnt).ship_loc                    := SUBSTRB(v_line, v_format_tbl(7).pos, v_format_tbl(7).len);         -- 出荷場
        v_if_work_tbl(v_wk_cnt).unif_num                    := SUBSTRB(v_line, v_format_tbl(8).pos, v_format_tbl(8).len);         -- 背番号
        v_if_work_tbl(v_wk_cnt).item                        := SUBSTRB(v_line, v_format_tbl(9).pos, v_format_tbl(9).len);         -- 品番
        v_if_work_tbl(v_wk_cnt).delv_date                   := SUBSTRB(v_line, v_format_tbl(10).pos, v_format_tbl(10).len);       -- 納入日
        v_if_work_tbl(v_wk_cnt).delv_num                    := SUBSTRB(v_line, v_format_tbl(11).pos, v_format_tbl(11).len);       -- 納入便
        v_if_work_tbl(v_wk_cnt).order_delv_no               := SUBSTRB(v_line, v_format_tbl(12).pos, v_format_tbl(12).len);       -- 発注納番
        v_if_work_tbl(v_wk_cnt).delv                        := SUBSTRB(v_line, v_format_tbl(13).pos, v_format_tbl(13).len);       -- 納入先
        v_if_work_tbl(v_wk_cnt).delv_ven_office             := SUBSTRB(v_line, v_format_tbl(14).pos, v_format_tbl(14).len);       -- 納入先工区
        v_if_work_tbl(v_wk_cnt).budget_group                := SUBSTRB(v_line, v_format_tbl(15).pos, v_format_tbl(15).len);       -- 予算単位
        v_if_work_tbl(v_wk_cnt).budget_group_name           := SUBSTRB(v_line, v_format_tbl(16).pos, v_format_tbl(16).len);       -- ライン名
        v_if_work_tbl(v_wk_cnt).issue_date                  := SUBSTRB(v_line, v_format_tbl(17).pos, v_format_tbl(17).len);       -- EDI発行日
        v_if_work_tbl(v_wk_cnt).order_date                  := SUBSTRB(v_line, v_format_tbl(18).pos, v_format_tbl(18).len);       -- 発注日
        v_if_work_tbl(v_wk_cnt).orderer_company             := SUBSTRB(v_line, v_format_tbl(19).pos, v_format_tbl(19).len);       -- EDI発注者企業コード
        v_if_work_tbl(v_wk_cnt).orderer_ven_office          := SUBSTRB(v_line, v_format_tbl(20).pos, v_format_tbl(20).len);       -- EDI発注者事業所コード
        v_if_work_tbl(v_wk_cnt).seller_company              := SUBSTRB(v_line, v_format_tbl(21).pos, v_format_tbl(21).len);       -- EDI受注者企業コード
        v_if_work_tbl(v_wk_cnt).seller_ven_office           := SUBSTRB(v_line, v_format_tbl(22).pos, v_format_tbl(22).len);       -- EDI受注者事業所コード
        v_if_work_tbl(v_wk_cnt).org_company                 := SUBSTRB(v_line, v_format_tbl(23).pos, v_format_tbl(23).len);       -- EDI発注元企業コード
        v_if_work_tbl(v_wk_cnt).org_ven_office              := SUBSTRB(v_line, v_format_tbl(24).pos, v_format_tbl(24).len);       -- EDI発注元工区コード
        v_if_work_tbl(v_wk_cnt).dest_company                := SUBSTRB(v_line, v_format_tbl(25).pos, v_format_tbl(25).len);       -- EDI納入先企業コード
        v_if_work_tbl(v_wk_cnt).dest_ven_office             := SUBSTRB(v_line, v_format_tbl(26).pos, v_format_tbl(26).len);       -- EDI納入先工区コード
        v_if_work_tbl(v_wk_cnt).dest_delv_loc               := SUBSTRB(v_line, v_format_tbl(27).pos, v_format_tbl(27).len);       -- EDI納入場所
        v_if_work_tbl(v_wk_cnt).src_company                 := SUBSTRB(v_line, v_format_tbl(28).pos, v_format_tbl(28).len);       -- EDI出荷元企業コード
        v_if_work_tbl(v_wk_cnt).src_ven_office              := SUBSTRB(v_line, v_format_tbl(29).pos, v_format_tbl(29).len);       -- EDI出荷元工区コード
        v_if_work_tbl(v_wk_cnt).src_ship_loc                := SUBSTRB(v_line, v_format_tbl(30).pos, v_format_tbl(30).len);       -- EDI出荷場所
        v_if_work_tbl(v_wk_cnt).org_company_name            := SUBSTRB(v_line, v_format_tbl(31).pos, v_format_tbl(31).len);       -- EDI発注元企業名称
        v_if_work_tbl(v_wk_cnt).org_ven_office_name         := SUBSTRB(v_line, v_format_tbl(32).pos, v_format_tbl(32).len);       -- EDI発注元工場名称
        v_if_work_tbl(v_wk_cnt).dest_company_name           := SUBSTRB(v_line, v_format_tbl(33).pos, v_format_tbl(33).len);       -- EDI納入先企業名称
        v_if_work_tbl(v_wk_cnt).dest_ven_office_name        := SUBSTRB(v_line, v_format_tbl(34).pos, v_format_tbl(34).len);       -- EDI納入先工場名称
        v_if_work_tbl(v_wk_cnt).src_company_name            := SUBSTRB(v_line, v_format_tbl(35).pos, v_format_tbl(35).len);       -- EDI出荷元企業名称
        v_if_work_tbl(v_wk_cnt).src_ven_office_name         := SUBSTRB(v_line, v_format_tbl(36).pos, v_format_tbl(36).len);       -- EDI出荷元工場名称
        v_if_work_tbl(v_wk_cnt).src_ship_loc_name           := SUBSTRB(v_line, v_format_tbl(37).pos, v_format_tbl(37).len);       -- EDI出荷場所名称
        v_if_work_tbl(v_wk_cnt).edi_item                    := SUBSTRB(v_line, v_format_tbl(38).pos, v_format_tbl(38).len);       -- EDI表示用品番
        v_if_work_tbl(v_wk_cnt).edi_unif_num                := SUBSTRB(v_line, v_format_tbl(39).pos, v_format_tbl(39).len);       -- EDI背番号
        v_if_work_tbl(v_wk_cnt).acm_qty                     := SUBSTRB(v_line, v_format_tbl(40).pos, v_format_tbl(40).len);       -- EDI収容数
        v_if_work_tbl(v_wk_cnt).item_name                   := SUBSTRB(v_line, v_format_tbl(41).pos, v_format_tbl(41).len);       -- EDI品名
        v_if_work_tbl(v_wk_cnt).supply_process              := SUBSTRB(v_line, v_format_tbl(42).pos, v_format_tbl(42).len);       -- EDI供給工程
        v_if_work_tbl(v_wk_cnt).slip_div                    := SUBSTRB(v_line, v_format_tbl(43).pos, v_format_tbl(43).len);       -- EDI帳票区分
        v_if_work_tbl(v_wk_cnt).appl_div                    := SUBSTRB(v_line, v_format_tbl(44).pos, v_format_tbl(44).len);       -- EDI適用業務区分
        v_if_work_tbl(v_wk_cnt).regular_div                 := SUBSTRB(v_line, v_format_tbl(45).pos, v_format_tbl(45).len);       -- EDI定期不定期区分
        v_if_work_tbl(v_wk_cnt).regular_div_name            := SUBSTRB(v_line, v_format_tbl(46).pos, v_format_tbl(46).len);       -- EDI定期不定期区分名
        v_if_work_tbl(v_wk_cnt).edi_delv_date               := SUBSTRB(v_line, v_format_tbl(47).pos, v_format_tbl(47).len);       -- EDI納入日
        v_if_work_tbl(v_wk_cnt).edi_delv_time               := SUBSTRB(v_line, v_format_tbl(48).pos, v_format_tbl(48).len);       -- EDI納入指示時刻
        v_if_work_tbl(v_wk_cnt).edi_delv_num                := SUBSTRB(v_line, v_format_tbl(49).pos, v_format_tbl(49).len);       -- EDI納入便
        v_if_work_tbl(v_wk_cnt).tran_id                     := SUBSTRB(v_line, v_format_tbl(50).pos, v_format_tbl(50).len);       -- EDI輸送識別
        v_if_work_tbl(v_wk_cnt).delv_req_no                 := SUBSTRB(v_line, v_format_tbl(51).pos, v_format_tbl(51).len);       -- EDI納入指示明細
        v_if_work_tbl(v_wk_cnt).fraction_comment            := SUBSTRB(v_line, v_format_tbl(52).pos, v_format_tbl(52).len);       -- EDI端数コメント
        v_if_work_tbl(v_wk_cnt).kan_bno                     := SUBSTRB(v_line, v_format_tbl(53).pos, v_format_tbl(53).len);       -- EDIかん枝番
        v_if_work_tbl(v_wk_cnt).cut_div                     := SUBSTRB(v_line, v_format_tbl(54).pos, v_format_tbl(54).len);       -- EDI打切区分
        v_if_work_tbl(v_wk_cnt).cut_div_comment             := SUBSTRB(v_line, v_format_tbl(55).pos, v_format_tbl(55).len);       -- EDI打切コメント
        v_if_work_tbl(v_wk_cnt).edi_after_area4             := SUBSTRB(v_line, v_format_tbl(56).pos, v_format_tbl(56).len);       -- EDI後工程エリア４
        v_if_work_tbl(v_wk_cnt).item_seq                    := SUBSTRB(v_line, v_format_tbl(57).pos, v_format_tbl(57).len);       -- EDI品番単位連番
        v_if_work_tbl(v_wk_cnt).item_total_qty              := SUBSTRB(v_line, v_format_tbl(58).pos, v_format_tbl(58).len);       -- EDI品番単位総枚数
        v_if_work_tbl(v_wk_cnt).delv_seq                    := SUBSTRB(v_line, v_format_tbl(59).pos, v_format_tbl(59).len);       -- EDI納番単位連番
        v_if_work_tbl(v_wk_cnt).delv_total_qty              := SUBSTRB(v_line, v_format_tbl(60).pos, v_format_tbl(60).len);       -- EDI納番単位総枚数
        v_if_work_tbl(v_wk_cnt).after_process_11            := SUBSTRB(v_line, v_format_tbl(61).pos, v_format_tbl(61).len);       -- 後工程エリア１－１
        v_if_work_tbl(v_wk_cnt).after_process_21            := SUBSTRB(v_line, v_format_tbl(62).pos, v_format_tbl(62).len);       -- 後工程エリア２－１
        v_if_work_tbl(v_wk_cnt).after_process_22            := SUBSTRB(v_line, v_format_tbl(63).pos, v_format_tbl(63).len);       -- 後工程エリア２－２
        v_if_work_tbl(v_wk_cnt).after_process_23            := SUBSTRB(v_line, v_format_tbl(64).pos, v_format_tbl(64).len);       -- 後工程エリア２－３
        v_if_work_tbl(v_wk_cnt).after_process_31            := SUBSTRB(v_line, v_format_tbl(65).pos, v_format_tbl(65).len);       -- 後工程エリア３－１
        v_if_work_tbl(v_wk_cnt).after_process_32            := SUBSTRB(v_line, v_format_tbl(66).pos, v_format_tbl(66).len);       -- 後工程エリア３－２
        v_if_work_tbl(v_wk_cnt).after_process_33            := SUBSTRB(v_line, v_format_tbl(67).pos, v_format_tbl(67).len);       -- 後工程エリア３－３
        v_if_work_tbl(v_wk_cnt).after_process_34            := SUBSTRB(v_line, v_format_tbl(68).pos, v_format_tbl(68).len);       -- 後工程エリア３－４
        v_if_work_tbl(v_wk_cnt).after_process_35            := SUBSTRB(v_line, v_format_tbl(69).pos, v_format_tbl(69).len);       -- 後工程エリア３－５
        v_if_work_tbl(v_wk_cnt).after_process_36            := SUBSTRB(v_line, v_format_tbl(70).pos, v_format_tbl(70).len);       -- 後工程エリア３－６
        v_if_work_tbl(v_wk_cnt).free_space                  := SUBSTRB(v_line, v_format_tbl(71).pos, v_format_tbl(71).len);       -- あき
        
        --項目毎の必須チェック
        --発注納番
        IF TRIM(v_if_work_tbl(v_wk_cnt).order_delv_no) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0385').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --工場コード
        IF TRIM(v_if_work_tbl(v_wk_cnt).ven_office) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0386').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --納入日
        IF TRIM(v_if_work_tbl(v_wk_cnt).delv_date) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0387').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --納入便
        IF TRIM(v_if_work_tbl(v_wk_cnt).delv_num) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0388').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --かんSELF
        IF TRIM(v_if_work_tbl(v_wk_cnt).kan_self) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0389').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --かん改訂
        IF TRIM(v_if_work_tbl(v_wk_cnt).kan_revision) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0390').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI納入指示明細
        IF TRIM(v_if_work_tbl(v_wk_cnt).delv_req_no) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0391').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDIかん枝番
        IF TRIM(v_if_work_tbl(v_wk_cnt).kan_bno) IS NULL THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0392').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;

        --項目毎の属性チェック
        --EDI品番単位連番が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).item_seq) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0408').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI品番単位総枚数が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).item_total_qty) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0409').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI納番単位連番が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).delv_seq) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0410').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI納番単位総枚数が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).delv_total_qty) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0411').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --納入日が日付書式でない場合
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).delv_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0365').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI発行日が日付書式でない場合
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).issue_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0366').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --発注日が日付書式でない場合
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).order_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0367').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI納入指示日が日付書式でない場合
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).edi_delv_date, 'YYYYMMDD') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0368').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --EDI納入指示時刻が日付書式でない場合
        IF C_S9001Q(2, v_if_work_tbl(v_wk_cnt).edi_delv_time, 'HH24MI') = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0369').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --納入便が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).delv_num) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0399').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --かんSELFが数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).kan_self) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0400').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
        --かん改訂が数値変換できない場合
        IF C_S9001Q(1, v_if_work_tbl(v_wk_cnt).kan_revision) = 0 THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0401').val, TO_CHAR(v_wk_cnt) || '行目');
          v_record_err_flg := TRUE;
        END IF;
            --チェックでエラーがあった場合
        IF v_record_err_flg THEN
          C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_E0393').val, TO_CHAR(v_wk_cnt) || '行目');
          v_kanban_err_flg := TRUE;
        END IF;

        -- ■登録・更新処理
        --     規定件数までメモリに溜め込む
        IF v_if_work_tbl.COUNT >= v_data_max_count THEN
          
          -- 登録・更新処理を実施
          pr_insert_kanban_if_table(  p_ccn
                                    , v_if_work_tbl
                                    , v_wk_cnt
                                    , p_out_message_cd
                                    , p_out_result
                                    , p_out_exe_flg
                                   );
          
          IF NOT p_out_exe_flg THEN
            C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
            RETURN;
          END IF;

          -- 処理件数を加算
          v_count   := v_count + v_wk_cnt;
          v_wk_cnt  := 0;
          
          -- ワークテーブルの初期化
          v_if_work_tbl.DELETE;
        END IF;
        
        i := i + 1;
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          -- ファイルの終端
          EXIT;
        WHEN UTL_FILE.READ_ERROR THEN
          -- ファイルを開いていたら閉じる
          IF UTL_FILE.IS_OPEN(v_file_handle) THEN
            UTL_FILE.FCLOSE(v_file_handle);
          END IF;
          
          p_out_message_cd := g_msg_id('c_msg_id_E0382').val;
          p_out_result     := g_const_char('c_result_error').val;
          C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
          RETURN;
      END;
      
    END LOOP;
    
    -- ファイルを閉じる
    UTL_FILE.FCLOSE(v_file_handle);
    
    -- 登録・更新処理を実施(ワークに残っている場合のみ）
    IF v_if_work_tbl.COUNT > 0 THEN
      
      -- 登録・更新処理を実施
      pr_insert_kanban_if_table(  p_ccn
                                , v_if_work_tbl
                                , v_wk_cnt
                                , p_out_message_cd
                                , p_out_result
                                , p_out_exe_flg
                               );
      IF NOT p_out_exe_flg THEN
        C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
        RETURN;
      END IF;
      
      -- 処理件数を加算
      v_count  := v_count + v_wk_cnt;
      v_wk_cnt := 0;
      
      -- ワークテーブルの初期化
      v_if_work_tbl.DELETE;
    END IF;
    
  EXCEPTION
    WHEN OTHERS THEN
      -- ファイルを開いていたら閉じる
      IF UTL_FILE.IS_OPEN(v_file_handle) THEN
        UTL_FILE.FCLOSE(v_file_handle);
      END IF;
      
      g_debug_buffer := 'ファイル読み込み中にエラーが発生しました。';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      g_debug_buffer := '  ファイル：' || p_recv_dir || p_file_name;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      RAISE;
  END;
  
  p_total_count    := i;

  IF v_kanban_err_flg = FALSE THEN
    -- 正常終了
    g_debug_buffer := '  ■TOPICS後工程かんばん発行IF[C_S504D]  登録件数：' || TO_CHAR(v_count);
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    p_ok_count       := v_count;
  ELSE
    -- 異常終了
    p_out_exe_flg := FALSE;
    p_out_message_cd := g_msg_id('c_msg_id_E0393').val;
    p_out_result     := g_const_char('c_result_error').val;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, g_const_char('c_result_normal').val);
    p_ok_count       := 0;
    RETURN;
  END IF;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_read_kanban_file;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : TOPICS後工程かんばん発行IFテーブル追加処理
  概要   : TOPICS後工程かんばん発行IFテーブルに追加する
  名前   : pr_insert_kanban_if_table
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_tbl_if_work      : IN  TOPICS後工程かんばん発行IFレコード
    p_out_count        : OUT 登録・更新件数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_kanban_if_table(
    p_ccn                IN   VARCHAR2
  , p_tbl_if_work        IN   tbl_kanban_if_type
  , p_out_count          OUT  PLS_INTEGER
  , p_out_message_cd     OUT  VARCHAR2
  , p_out_result         OUT  VARCHAR2
  , p_out_exe_flg        OUT  BOOLEAN
)
IS
BEGIN
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_kanban_if_table', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  FORALL i in 1 .. p_tbl_if_work.COUNT
  INSERT INTO  c_s504d  trn
  (    trn.ccn                                       --会社コード
     , trn.job_no                                    --TOPICS送受信管理NO
     , trn.file_name                                 --ファイル名
     , trn.record_seq                                --明細番号
     , trn.kan_self                                  --かんSELF
     , trn.kan_revision                              --かん改訂
     , trn.ven_office                                --工場コード
     , trn.vendor                                    --仕入先
     , trn.factory_div                               --仕入先工区
     , trn.recv                                      --受入
     , trn.ship_loc                                  --出荷場
     , trn.unif_num                                  --背番号
     , trn.item                                      --品番
     , trn.delv_date                                 --納入日
     , trn.delv_num                                  --納入便
     , trn.order_delv_no                             --発注納番
     , trn.delv                                      --納入先
     , trn.delv_ven_office                           --納入先工区
     , trn.budget_group                              --予算単位
     , trn.budget_group_name                         --ライン名
     , trn.issue_date                                --EDI発行日
     , trn.order_date                                --発注日
     , trn.orderer_company                           --EDI発注者企業コード
     , trn.orderer_ven_office                        --EDI発注者事業所コード
     , trn.seller_company                            --EDI受注者企業コード
     , trn.seller_ven_office                         --EDI受注者事業所コード
     , trn.org_company                               --EDI発注元企業コード
     , trn.org_ven_office                            --EDI発注元工区コード
     , trn.dest_company                              --EDI納入先企業コード
     , trn.dest_ven_office                           --EDI納入先工区コード
     , trn.dest_delv_loc                             --EDI納入場所
     , trn.src_company                               --EDI出荷元企業コード
     , trn.src_ven_office                            --EDI出荷元工区コード
     , trn.src_ship_loc                              --EDI出荷場所
     , trn.org_company_name                          --EDI発注元企業名称
     , trn.org_ven_office_name                       --EDI発注元工場名称
     , trn.dest_company_name                         --EDI納入先企業名称
     , trn.dest_ven_office_name                      --EDI納入先工場名称
     , trn.src_company_name                          --EDI出荷元企業名称
     , trn.src_ven_office_name                       --EDI出荷元工場名称
     , trn.src_ship_loc_name                         --EDI出荷場所名称
     , trn.edi_item                                  --EDI表示用品番
     , trn.edi_unif_num                              --EDI背番号
     , trn.acm_qty                                   --EDI収容数
     , trn.item_name                                 --EDI品名
     , trn.supply_process                            --EDI供給工程
     , trn.slip_div                                  --EDI帳票区分
     , trn.appl_div                                  --EDI適用業務区分
     , trn.regular_div                               --EDI定期不定期区分
     , trn.regular_div_name                          --EDI定期不定期区分名
     , trn.edi_delv_date                             --EDI納入日
     , trn.edi_delv_time                             --EDI納入指示時刻
     , trn.edi_delv_num                              --EDI納入便
     , trn.tran_id                                   --EDI輸送識別
     , trn.delv_req_no                               --EDI納入指示明細
     , trn.fraction_comment                          --EDI端数コメント
     , trn.kan_bno                                   --EDIかん枝番
     , trn.cut_div                                   --EDI打切区分
     , trn.cut_div_comment                           --EDI打切コメント
     , trn.edi_after_area4                           --EDI後工程エリア４
     , trn.item_seq                                  --EDI品番単位連番
     , trn.item_total_qty                            --EDI品番単位総枚数
     , trn.delv_seq                                  --EDI納番単位連番
     , trn.delv_total_qty                            --EDI納番単位総枚数
     , trn.after_process_11                          --後工程エリア１－１
     , trn.after_process_21                          --後工程エリア２－１
     , trn.after_process_22                          --後工程エリア２－２
     , trn.after_process_23                          --後工程エリア２－３
     , trn.after_process_31                          --後工程エリア３－１
     , trn.after_process_32                          --後工程エリア３－２
     , trn.after_process_33                          --後工程エリア３－３
     , trn.after_process_34                          --後工程エリア３－４
     , trn.after_process_35                          --後工程エリア３－５
     , trn.after_process_36                          --後工程エリア３－６
     , trn.free_space                                -- あき
     , trn.lock_date                                 -- タイムスタンプ日付
     , trn.lock_time                                 -- タイムスタンプ時刻
     , trn.insert_dtm                                -- データ登録日時
     , trn.insert_program                            -- データ登録元プログラム
     , trn.insert_id                                 -- データ登録元リソース
     , trn.update_dtm                                -- データ更新日時
     , trn.update_program                            -- データ更新元プログラム
     , trn.update_id                                 -- データ更新元リソース
  )
  VALUES(
       p_ccn                                                       --会社コード
     , p_tbl_if_work(i).job_no                                     --TOPICS送受信管理NO
     , p_tbl_if_work(i).file_name                                  --ファイル名
     , p_tbl_if_work(i).record_seq                                 --明細番号
     , p_tbl_if_work(i).kan_self                                   --かんSELF
     , p_tbl_if_work(i).kan_revision                               --かん改訂
     , p_tbl_if_work(i).ven_office                                 --工場コード
     , p_tbl_if_work(i).vendor                                     --仕入先
     , p_tbl_if_work(i).factory_div                                --仕入先工区
     , p_tbl_if_work(i).recv                                       --受入
     , p_tbl_if_work(i).ship_loc                                   --出荷場
     , p_tbl_if_work(i).unif_num                                   --背番号
     , p_tbl_if_work(i).item                                       --品番
     , p_tbl_if_work(i).delv_date                                  --納入日
     , p_tbl_if_work(i).delv_num                                   --納入便
     , p_tbl_if_work(i).order_delv_no                              --発注納番
     , p_tbl_if_work(i).delv                                       --納入先
     , p_tbl_if_work(i).delv_ven_office                            --納入先工区
     , p_tbl_if_work(i).budget_group                               --予算単位
     , p_tbl_if_work(i).budget_group_name                          --ライン名
     , p_tbl_if_work(i).issue_date                                 --EDI発行日
     , p_tbl_if_work(i).order_date                                 --発注日
     , p_tbl_if_work(i).orderer_company                            --EDI発注者企業コード
     , p_tbl_if_work(i).orderer_ven_office                         --EDI発注者事業所コード
     , p_tbl_if_work(i).seller_company                             --EDI受注者企業コード
     , p_tbl_if_work(i).seller_ven_office                          --EDI受注者事業所コード
     , p_tbl_if_work(i).org_company                                --EDI発注元企業コード
     , p_tbl_if_work(i).org_ven_office                             --EDI発注元工区コード
     , p_tbl_if_work(i).dest_company                               --EDI納入先企業コード
     , p_tbl_if_work(i).dest_ven_office                            --EDI納入先工区コード
     , p_tbl_if_work(i).dest_delv_loc                              --EDI納入場所
     , p_tbl_if_work(i).src_company                                --EDI出荷元企業コード
     , p_tbl_if_work(i).src_ven_office                             --EDI出荷元工区コード
     , p_tbl_if_work(i).src_ship_loc                               --EDI出荷場所
     , p_tbl_if_work(i).org_company_name                           --EDI発注元企業名称
     , p_tbl_if_work(i).org_ven_office_name                        --EDI発注元工場名称
     , p_tbl_if_work(i).dest_company_name                          --EDI納入先企業名称
     , p_tbl_if_work(i).dest_ven_office_name                       --EDI納入先工場名称
     , p_tbl_if_work(i).src_company_name                           --EDI出荷元企業名称
     , p_tbl_if_work(i).src_ven_office_name                        --EDI出荷元工場名称
     , p_tbl_if_work(i).src_ship_loc_name                          --EDI出荷場所名称
     , p_tbl_if_work(i).edi_item                                   --EDI表示用品番
     , p_tbl_if_work(i).edi_unif_num                               --EDI背番号
     , p_tbl_if_work(i).acm_qty                                    --EDI収容数
     , p_tbl_if_work(i).item_name                                  --EDI品名
     , p_tbl_if_work(i).supply_process                             --EDI供給工程
     , p_tbl_if_work(i).slip_div                                   --EDI帳票区分
     , p_tbl_if_work(i).appl_div                                   --EDI適用業務区分
     , p_tbl_if_work(i).regular_div                                --EDI定期不定期区分
     , p_tbl_if_work(i).regular_div_name                           --EDI定期不定期区分名
     , p_tbl_if_work(i).edi_delv_date                              --EDI納入日
     , p_tbl_if_work(i).edi_delv_time                              --EDI納入指示時刻
     , p_tbl_if_work(i).edi_delv_num                               --EDI納入便
     , p_tbl_if_work(i).tran_id                                    --EDI輸送識別
     , p_tbl_if_work(i).delv_req_no                                --EDI納入指示明細
     , p_tbl_if_work(i).fraction_comment                           --EDI端数コメント
     , p_tbl_if_work(i).kan_bno                                    --EDIかん枝番
     , p_tbl_if_work(i).cut_div                                    --EDI打切区分
     , p_tbl_if_work(i).cut_div_comment                            --EDI打切コメント
     , p_tbl_if_work(i).edi_after_area4                            --EDI後工程エリア４
     , p_tbl_if_work(i).item_seq                                   --EDI品番単位連番
     , p_tbl_if_work(i).item_total_qty                             --EDI品番単位総枚数
     , p_tbl_if_work(i).delv_seq                                   --EDI納番単位連番
     , p_tbl_if_work(i).delv_total_qty                             --EDI納番単位総枚数
     , p_tbl_if_work(i).after_process_11                           --後工程エリア１－１
     , p_tbl_if_work(i).after_process_21                           --後工程エリア２－１
     , p_tbl_if_work(i).after_process_22                           --後工程エリア２－２
     , p_tbl_if_work(i).after_process_23                           --後工程エリア２－３
     , p_tbl_if_work(i).after_process_31                           --後工程エリア３－１
     , p_tbl_if_work(i).after_process_32                           --後工程エリア３－２
     , p_tbl_if_work(i).after_process_33                           --後工程エリア３－３
     , p_tbl_if_work(i).after_process_34                           --後工程エリア３－４
     , p_tbl_if_work(i).after_process_35                           --後工程エリア３－５
     , p_tbl_if_work(i).after_process_36                           --後工程エリア３－６
     , p_tbl_if_work(i).free_space                                 -- あき
     , TRUNC(SYSDATE)                                -- タイムスタンプ日付
     , TO_CHAR(SYSDATE , 'HH24MISS')                 -- タイムスタンプ時刻RAISE
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ登録日時
     , c_program_name                                -- データ登録元プログラム
     , g_exe_user_id                                 -- データ登録元リソース
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
     , c_program_name                                -- データ更新元プログラム
     , g_exe_user_id                                 -- データ更新元リソース
  );
  
  -- 処理件数の設定
  p_out_count := p_tbl_if_work.COUNT;
  
  -- 正常終了
  --p_out_message_cd := NULL;
  --p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0394').val;
    p_out_result     := g_const_char('c_result_error').val;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    RETURN;
END pr_insert_kanban_if_table;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携実行ログテーブル出力
  概要   : TOPICS連携実行ログテーブルに処理結果を出力する
  名前   : pr_write_file_operation_log
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_result_ok_flg    : IN  連携ファイル送信結果(TRUE:OK)
    p_file_name        : IN  バックアップファイル名
    p_job_no           : IN  JOBコード
    p_total_count      : IN  処理件数
    p_ok_count         : IN  処理OK件数
    p_out_message_cd   : IN OUT メッセージコード
    p_out_result       : IN OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_write_file_operation_log(
    p_ccn                IN  VARCHAR2
  , p_result             IN  VARCHAR2
  , p_file_name          IN  VARCHAR2
  , p_job_no             IN  VARCHAR2
  , p_total_count        IN  PLS_INTEGER
  , p_ok_count           IN  PLS_INTEGER
  , p_out_message_cd     IN OUT VARCHAR2
  , p_out_result         IN OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_max_try_num   NUMBER(1) := 1;          -- 初回失敗時のみ再登録を試
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_write_file_operation_log', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  g_is_err      := FALSE;
  
  -- 登録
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
       p_job_no                                       -- TOPICS送受信管理NO
     , g_const_char('c_recv_job_name').val            -- 処理名
     , p_file_name                                    -- ファイル名
     , g_const_char('c_transfer_receive').val         -- 送受信区分
     , CASE p_result WHEN g_const_char('c_result_normal').val  THEN C_S9902Q.g_tbl_const_char('c_job_result_ok').val
                     WHEN g_const_char('c_result_warning').val THEN C_S9902Q.g_tbl_const_char('c_job_result_warning').val
                     ELSE C_S9902Q.g_tbl_const_char('c_job_result_error').val
       END                                 -- 処理結果
     , p_total_count                                  -- 総件数
     , p_ok_count                                     -- 成功件数
     , p_total_count - p_ok_count                     -- 失敗件数
     , TRUNC(SYSDATE)                                 -- タイムスタンプ日付
     , TO_CHAR(SYSDATE , 'HH24MISS')                 -- タイムスタンプ時刻
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ登録日時
     , c_program_name                                -- データ登録元プログラム
     , g_exe_user_id                                 -- データ登録元リソース
     , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
     , c_program_name                                -- データ更新元プログラム
     , g_exe_user_id                                 -- データ更新元リソース
  );
  
  -- 処理件数を出力
  g_buffer := '  ■TOPICS送受信JOB実行履歴[C_S204D]登録件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了(メッセージコードは変更しない）
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  -- 自立トランザクションをコミット
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 戻り値設定
    p_out_message_cd := g_msg_id('c_msg_id_E0413').val;
    p_out_result     := g_const_char('c_result_error').val;
    --自立トランザクションをロールバック
    ROLLBACK;
    RETURN;
END pr_write_file_operation_log;

/*******************************************************************************
  タイプ : ファンクション
  機能   : ファイルがあるか
  概要   : ファイルが存在するかどうか
  名前   : pf_read_ukejis
  ------------------------------------------------------------------------------
  パラメタ一覧
    p_import_directory : IN  ディレクトリ
    p_import_file_name : IN  ファイル名
  戻り値
    BOOLEAN TRUE:ファイルが存在する/FALSE: ファイルが存在しない
*******************************************************************************/

FUNCTION pf_exists_file(
    p_import_directory      IN  VARCHAR2
  , p_import_file_name      IN  VARCHAR2
) RETURN BOOLEAN
  IS
    v_save_active_proc        CHAR(30);   -- 退避実行中プロシージャ名
    v_file_chk                boolean;
    v_file_size               number;
    v_block_size              number;
  BEGIN
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pf_exists_file', g_exe_timestamp);
    -- 実行中プロシージャ名を退避、設定
    -- ファイル属性の取得
    UTL_FILE.FGETATTR( p_import_directory, p_import_file_name, v_file_chk , v_file_size , v_block_size);

  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);

    RETURN v_file_chk;
EXCEPTION
  WHEN OTHERS THEN
    -- 戻り値設定
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN FALSE;
END pf_exists_file;

END C_S1001Q;
/



show error