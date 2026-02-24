CREATE OR REPLACE PACKAGE C_S9912Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : FTP送信処理
  概要   : 汎用マスタの設定の設定に応じてFTP送信を行う
  名前   : C_S9912Q
  履歴   :
    2017-12-05  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  FJ)*.********     更新      V1.001
            ・更新内容
*******************************************************************************/
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn               IN   VARCHAR2
    , p_mas_loc           IN   VARCHAR2
    , p_user_id           IN   VARCHAR2
    , p_get_flg           IN   BOOLEAN
    , p_put_flg           IN   BOOLEAN
    , p_from_file_name    IN   VARCHAR2
    , p_to_file_name      IN   VARCHAR2
    , p_out_message_cd    OUT  VARCHAR2
    , p_out_result        OUT  VARCHAR2
    , p_out_exe_flg       OUT  BOOLEAN
  );
  
  -- リネーム用の処理
  PROCEDURE pr_rename_main(
      p_ccn               IN   VARCHAR2
    , p_mas_loc           IN   VARCHAR2
    , p_user_id           IN   VARCHAR2
    , p_bef_file_name     IN   VARCHAR2
    , p_after_file_name   IN   VARCHAR2
    , p_out_message_cd    OUT  VARCHAR2
    , p_out_result        OUT  VARCHAR2
    , p_out_exe_flg       OUT  BOOLEAN
  );
  
  -- サーバ設定情報取得
  PROCEDURE pr_get_server_info(
      p_ccn         IN   VARCHAR2
    , p_mas_loc     IN   VARCHAR2
    , p_code_key    IN   VARCHAR2
    , p_adress      OUT  VARCHAR2
    , p_port        OUT  VARCHAR2
    , p_user        OUT  VARCHAR2
    , p_pass        OUT  VARCHAR2
    , p_from_dir    OUT  VARCHAR2
    , p_to_dir      OUT  VARCHAR2
    , p_from_path   OUT  VARCHAR2
    , p_to_path     OUT  VARCHAR2
    , p_user_id     IN   VARCHAR2 DEFAULT NULL
  );
  
  -- ファイル存在チェック処理
  FUNCTION fn_chk_file_data(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_to_path     IN   VARCHAR2
    , p_file_name   IN   VARCHAR2
    , p_ccn         IN   VARCHAR2 DEFAULT NULL
    , p_user_id     IN   VARCHAR2 DEFAULT NULL
  )RETURN BOOLEAN;
  
  -- サーバログイン処理
  FUNCTION fn_login(
      p_host        IN  VARCHAR2
    , p_port        IN  VARCHAR2
    , p_user        IN  VARCHAR2
    , p_pass        IN  VARCHAR2
    , p_timeout     IN  NUMBER DEFAULT 120
    , p_ccn         IN  VARCHAR2 DEFAULT NULL
    , p_user_id     IN  VARCHAR2 DEFAULT NULL
  ) RETURN UTL_TCP.connection;
  
  -- パスチェック処理
  FUNCTION fn_path_chk(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_to_path     IN  VARCHAR2
    , p_ccn         IN  VARCHAR2 DEFAULT NULL
    , p_user_id     IN  VARCHAR2 DEFAULT NULL
  ) RETURN BOOLEAN;
  
  -- サーバログアウト処理
  PROCEDURE pr_logout(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_reply       IN             BOOLEAN DEFAULT TRUE
    , p_ccn         IN             VARCHAR2 DEFAULT NULL
    , p_user_id     IN             VARCHAR2 DEFAULT NULL
  );

END C_S9912Q;
/


CREATE OR REPLACE PACKAGE BODY C_S9912Q AS

  ----------------------------
  -- グローバル共通変数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S9912Q';             -- PG名称
  c_bat_id                    CONSTANT VARCHAR2(6)   := 'S9912B';               -- バッチID
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_main';       -- コミットなし
  
  ----------------------------
  -- 共通グローバル変数定義
  ----------------------------
  /*******共通定義(変更禁止）****************************************************************************************/
  /**/ --【共通定数のコピー】
  /**/ g_msg_id         CONSTANT C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID
  /**/ g_const_char     CONSTANT C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数(30)
  /**/ --g_const_num      CONSTANT C_S9902Q.tbl_const_num  := C_S9902Q.g_tbl_const_num;    -- 数値型の定数(12,4)
  /**/ --g_tbl_div_no     CONSTANT C_S9903Q.tbl_div_no     := C_S9903Q.g_tbl_div_no;       -- 区分コード
  /**/ --g_tbl_div_dtl_no CONSTANT C_S9903Q.tbl_div_dtl_no := C_S9903Q.g_tbl_div_dtl_no;   -- 区分明細コード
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
  -- グローバル定数定義(個別)
  ----------------------------
  c_code_key1_server_info     CONSTANT VARCHAR2(30)   := g_tbl_code_key1('c_server_login').val;    -- サーバログイン情報取得のコードキー1
  c_mas_loc_all               CONSTANT VARCHAR2(3)    := g_const_char('c_all').val;                -- MAS_LOC
  
  c_get_code_key2             CONSTANT VARCHAR2(30)   := g_tbl_code_key2('c_file_get').val;        -- サーバログイン情報取得のコードキー2（Get）
  c_put_code_key2             CONSTANT VARCHAR2(30)   := g_tbl_code_key2('c_file_put').val;        -- サーバログイン情報取得のコードキー2（Put)
  
  
  ----------------------------
  -- グローバル変数定義(個別)
  ----------------------------
  TYPE g_string_tbl_type IS TABLE OF VARCHAR2(32767);
  g_reply         g_string_tbl_type := g_string_tbl_type();
  
  g_binary        BOOLEAN := TRUE;
  g_debug         BOOLEAN := TRUE;
  g_convert_crlf  BOOLEAN := TRUE;
  
  --------------------------------------
  -- ファンクション / プロシージャ定義
  --------------------------------------
  -- パッシブ
  FUNCTION fn_get_passive(
     p_conn         IN OUT NOCOPY  UTL_TCP.connection
  ) RETURN UTL_TCP.connection;
  
  -- コマンド送信処理
  PROCEDURE pr_send_command(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_command     IN             VARCHAR2
    , p_reply       IN             BOOLEAN DEFAULT TRUE
  );
  
  -- 応答取得
  PROCEDURE pr_get_reply(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
  );
  
  -- 送信元(ローカル)のデータ取得(アスキー）
  FUNCTION fn_get_local_ascii_data(
      p_dir         IN     VARCHAR2
    , p_file        IN     VARCHAR2
  ) RETURN CLOB;
  
  -- 送信元(ローカル)のデータ取得(バイナリ）
  FUNCTION fn_get_local_binary_data(
      p_dir         IN     VARCHAR2
    , p_file        IN     VARCHAR2
  ) RETURN BLOB;
  
  -- 送信先(相手)のデータ取得(アスキー）
  FUNCTION fn_get_remote_ascii_data(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_file        IN     VARCHAR2
  ) RETURN CLOB;
  
  -- 送信先(相手)のデータ取得(バイナリ）
  FUNCTION fn_get_remote_binary_data(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_file        IN     VARCHAR2
  ) RETURN BLOB;
  
  -- 送信元(ローカル)にデータを配置(アスキー）
  PROCEDURE pr_put_local_ascii_data(
      p_data        IN     CLOB
    , p_dir         IN     VARCHAR2
    , p_file        IN     VARCHAR2
  );
  
  -- 送信元(ローカル)にデータを配置(バイナリ）
  PROCEDURE pr_put_local_binary_data(
      p_data        IN     BLOB
    , p_dir         IN     VARCHAR2
    , p_file        IN     VARCHAR2
  );
  
  -- 送信先(相手)にデータを配置(アスキー）
  PROCEDURE pr_put_remote_ascii_data(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_file        IN             VARCHAR2
    , p_data        IN             CLOB
  );
  
  -- 送信先(相手)にデータを配置(バイナリ）
  PROCEDURE pr_put_remote_binary_data(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_file        IN             VARCHAR2
    , p_data        IN             BLOB
  );
  
  -- ファイル取得処理
  PROCEDURE pr_get(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_from_file   IN             VARCHAR2
    , p_to_dir      IN             VARCHAR2
    , p_to_file     IN             VARCHAR2
  );
  
  -- ファイル配置処理
  PROCEDURE pr_put(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_from_dir    IN             VARCHAR2 
    , p_from_file   IN             VARCHAR2
    , p_to_file     IN             VARCHAR2
  );
  
  -- ファイル名変更処理
  PROCEDURE pr_rename(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_from        IN             VARCHAR2
    , p_to          IN             VARCHAR2
  );
  
  -- ファイル削除処理
  PROCEDURE pr_delete (
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
    , p_file        IN             VARCHAR2
  );
  
  -- アスキーモード設定
  PROCEDURE pr_ascii(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
  );
  
  -- バイナリモード設定
  PROCEDURE pr_binary(
      p_conn        IN OUT NOCOPY  UTL_TCP.connection
  );
  
  -- 改行コード変換の有無
  PROCEDURE pr_convert_crlf(
      p_status      IN  BOOLEAN
  );
  
  /*****  その他便利機能   *****/
  -- コンソール出力処理(デバッグメッセージ出力 / ログには吐き出さない）
  PROCEDURE pr_debug (p_text  IN  VARCHAR2);
  
  
/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 追加/変更された手配仕入先マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_mas_loc         : IN  マスタロケーション(※先頭２文字）
    p_user_id         : IN  ユーザID
    p_get_flg         : IN  ファイル取得フラグ
    p_put_flg         : IN  ファイル送信フラグ
    p_from_file_name  : IN  送信元ファイル名
    p_to_file_name    : IN  送信先ファイル名
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn               IN   VARCHAR2
  , p_mas_loc           IN   VARCHAR2
  , p_user_id           IN   VARCHAR2
  , p_get_flg           IN   BOOLEAN
  , p_put_flg           IN   BOOLEAN
  , p_from_file_name    IN   VARCHAR2
  , p_to_file_name      IN   VARCHAR2
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  v_conn         UTL_TCP.connection;
  v_adress       VARCHAR2(13) := NULL;
  v_port         VARCHAR2(3)  := NULL;
  v_login_id     VARCHAR2(30) := NULL;
  v_login_pass   VARCHAR2(30) := NULL;
  v_from_dir     VARCHAR2(30) := NULL;
  v_to_dir       VARCHAR2(30) := NULL;
  v_from_path    VARCHAR2(256):= NULL;
  v_to_path      VARCHAR2(256):= NULL;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
   
  -- 処理開始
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
  p_out_exe_flg := FALSE;
  
  IF p_get_flg THEN
    pr_get_server_info(   p_ccn
                        , p_mas_loc
                        , c_get_code_key2
                        , v_adress
                        , v_port
                        , v_login_id
                        , v_login_pass
                        , v_from_dir
                        , v_to_dir
                        , v_from_path
                        , v_to_path
                      );
                      
    g_debug_buffer := 'サーバアドレス    ：' || v_adress;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動元ディレクトリ：' || v_from_path;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動元ファイル名  ：' || p_from_file_name;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動先ディレクトリ：' || v_to_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動先ファイル名  ：' || p_to_file_name;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    v_conn := fn_login(v_adress, v_port, v_login_id, v_login_pass);
    --pr_ascii(v_conn); アスキーモードは化けるのでバイナリで送ること！！！
    pr_binary(v_conn);
    pr_get(   p_conn      => v_conn
            , p_from_file => v_from_path || p_from_file_name
            , p_to_dir    => v_to_dir
            , p_to_file   => p_to_file_name
          );
    pr_logout(v_conn);
  END IF;
  
  IF p_put_flg THEN
    pr_get_server_info(   p_ccn
                        , p_mas_loc
                        , c_put_code_key2
                        , v_adress
                        , v_port
                        , v_login_id
                        , v_login_pass
                        , v_from_dir
                        , v_to_dir
                        , v_from_path
                        , v_to_path
                      );
    
    g_debug_buffer := 'サーバアドレス    ：' || v_adress;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動元ディレクトリ：' || v_from_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動元ファイル名  ：' || p_from_file_name;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動先ディレクトリ：' || v_to_path;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '移動先ファイル名  ：' || p_to_file_name;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    v_conn := fn_login(v_adress, v_port, v_login_id, v_login_pass);
    --pr_ascii(v_conn); アスキーモードは化けるのでバイナリで送ること！！！
    pr_binary(v_conn);
    pr_put(   p_conn      => v_conn
            , p_from_dir  => v_from_dir
            , p_from_file => p_from_file_name
            , p_to_file   => v_to_path || p_to_file_name
          );
    pr_logout(v_conn);
  END IF;
  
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
    -- システムエラー対応
    p_out_message_cd := g_const_char('c_messageid_syserr').val;
    p_out_result     := g_const_char('c_result_error').val;
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : リネーム主処理
  概要   : TOPICS側のサーバのファイル名を変更する。
  名前   : pr_rename_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_mas_loc         : IN  マスタロケーション(※先頭２文字）
    p_user_id         : IN  ユーザID
    p_bef_file_name   : IN  リネーム前のファイル名
    p_after_file_name : IN  リネーム後のファイル名
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_rename_main(
    p_ccn               IN   VARCHAR2
  , p_mas_loc           IN   VARCHAR2
  , p_user_id           IN   VARCHAR2
  , p_bef_file_name     IN   VARCHAR2
  , p_after_file_name   IN   VARCHAR2
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  v_conn           UTL_TCP.connection;
  v_adress         VARCHAR2(13) := NULL;
  v_port           VARCHAR2(3)  := NULL;
  v_login_id       VARCHAR2(30) := NULL;
  v_login_pass     VARCHAR2(30) := NULL;
  v_from_dir_dmy   VARCHAR2(30) := NULL;
  v_to_dir         VARCHAR2(30) := NULL;
  v_from_path_dmy  VARCHAR2(256):= NULL;
  v_to_path        VARCHAR2(256):= NULL;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := 'pr_rename_main';
  
  -- 処理開始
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
  C_S9910Q.pr_call_start( g_sys_info,'pr_rename_main', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  pr_get_server_info(   p_ccn
                      , p_mas_loc
                      , c_put_code_key2
                      , v_adress
                      , v_port
                      , v_login_id
                      , v_login_pass
                      , v_from_dir_dmy   -- リネーム後なので送信先(TOPICSサーバ)のディレクトリとパスを取得
                      , v_to_dir
                      , v_from_path_dmy
                      , v_to_path
                    );
  
  g_debug_buffer := 'サーバアドレス    ：' || v_adress;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  g_debug_buffer := 'パス              ：' || v_to_path;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  g_debug_buffer := 'リネーム前のファイル名  ：' || p_bef_file_name;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  g_debug_buffer := 'リネーム後のファイル名  ：' || p_after_file_name;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  
  -- サーバログイン
  v_conn := fn_login(v_adress, v_port, v_login_id, v_login_pass);
  
  -- リネーム処理
  pr_rename(   p_conn => v_conn
             , p_from => v_to_path  || p_bef_file_name
             , p_to   => v_to_path  || p_after_file_name
           );
  
  -- ログアウト
  pr_logout(v_conn);
  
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
    -- システムエラー対応
    p_out_message_cd := g_const_char('c_messageid_syserr').val;
    p_out_result     := g_const_char('c_result_error').val;
    RAISE;
END pr_rename_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : サーバ情報取得
  概要   : パラメタの情報を元にサーバログイン情報を取得する
  名前   : pr_get_server_info
--------------------------------------------------------------------------------
    p_ccn       : IN   会社コード
    p_mas_loc   : IN   マスタロケーション(※先頭２文字）
    p_code_key  : IN   コードキー
    p_adress    : OUT  サーバアドレス
    p_port      : OUT  ポート
    p_user      : OUT  ユーザID
    p_pass      : OUT  パスワード
    p_from_dir  : OUT  転送元ディレクトリ
    p_to_dir    : OUT  転送先ディレクトリ
    p_from_path : OUT  転送元パス
    p_to_path   : OUT  転送先パス
    p_user_id   : IN   ユーザID(標準：未設定）
*******************************************************************************/
PROCEDURE pr_get_server_info(
    p_ccn         IN   VARCHAR2
  , p_mas_loc     IN   VARCHAR2
  , p_code_key    IN   VARCHAR2
  , p_adress      OUT  VARCHAR2
  , p_port        OUT  VARCHAR2
  , p_user        OUT  VARCHAR2
  , p_pass        OUT  VARCHAR2
  , p_from_dir    OUT  VARCHAR2
  , p_to_dir      OUT  VARCHAR2
  , p_from_path   OUT  VARCHAR2
  , p_to_path     OUT  VARCHAR2
  , p_user_id     IN   VARCHAR2 DEFAULT NULL
)
AS
  v_mas_loc  c_x107d.mas_loc%TYPE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := 'pr_get_server_info';
  
  IF g_sys_info.pg_name IS NULL THEN
    -- 各共通情報初期化(他のPGから呼ばれた場合）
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
  END IF;
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_server_info', g_exe_timestamp);
  
  -- 汎用マスタから転送情報を取得する
  SELECT
      mst.characters_short1   -- サーバアドレス
    , mst.characters_short2   -- ポート
    , mst.characters_short3   -- ユーザID
    , mst.characters_short4   -- パスワード
    , mst.characters_short5   -- 転送元ディレィトリ
    , mst.characters_short6   -- 転送先ディレクトリ
    , mst.characters_long1    -- 転送元パス
    , mst.characters_long2    -- 転送先パス
  INTO
      p_adress
    , p_port
    , p_user
    , p_pass
    , p_from_dir
    , p_to_dir
    , p_from_path
    , p_to_path
  FROM
    c_x107d  mst
  WHERE
        mst.ccn       = p_ccn
    AND mst.mas_loc   = p_mas_loc
    AND mst.code_key1 = c_code_key1_server_info
    AND mst.code_key2 = p_code_key
  ;
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    BEGIN
      g_debug_buffer := '■工場指定のサーバIPアドレス取得0件(全工場共通のサーバIPを取得)';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
      -- 全工場を対象に検索
      SELECT
          mst.characters_short1   -- サーバアドレス
        , mst.characters_short2   -- ポート
        , mst.characters_short3   -- ユーザID
        , mst.characters_short4   -- パスワード
        , mst.characters_short5   -- 転送元ディレィトリ
        , mst.characters_short6   -- 転送先ディレクトリ
        , mst.characters_long1    -- 転送元パス
        , mst.characters_long2    -- 転送先パス
      INTO
          p_adress
        , p_port
        , p_user
        , p_pass
        , p_from_dir
        , p_to_dir
        , p_from_path
        , p_to_path
      FROM
        c_x107d  mst
      WHERE
            mst.ccn       = p_ccn
        AND mst.mas_loc   = c_mas_loc_all
        AND mst.code_key1 = c_code_key1_server_info
        AND mst.code_key2 = p_code_key
      ;
      -- 処理終了
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
      RETURN;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        g_debug_buffer := '汎用マスタ[C_X107D]から送信先サーバのIPアドレスが取得できませんでした。';
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        g_debug_buffer := '会社コード' || p_ccn;
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        g_debug_buffer := 'マスタロケーション' || p_mas_loc;
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        g_debug_buffer := 'コードキー１' || c_code_key1_server_info;
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        g_debug_buffer := 'コードキー２' || p_code_key;
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        RAISE;
      WHEN OTHERS THEN
        RAISE;
    END;
  WHEN OTHERS THEN
    RAISE;
END pr_get_server_info;

/*******************************************************************************
  タイプ : ファンクション
  機能   : パスチェック処理
  概要   : 引数の情報を元にTOPICSサーバのパスが存在するかチェックする
  名前   : fn_path_chk
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT  TCPコネクション情報
    p_to_path         : IN      パス
    p_ccn             : IN      会社コード(標準：未設定）
    p_user_id         : IN      ユーザID(標準：未設定）
--------------------------------------------------------------------------------
  戻り値
    TRUE:パスが存在する  FALSE:パスが存在しない
*******************************************************************************/
FUNCTION fn_path_chk(
    p_conn        IN OUT NOCOPY  UTL_TCP.connection
  , p_to_path     IN     VARCHAR2
  , p_ccn         IN     VARCHAR2 DEFAULT NULL
  , p_user_id     IN     VARCHAR2 DEFAULT NULL
)RETURN BOOLEAN
AS
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := 'fn_path_chk';
  
  IF g_sys_info.pg_name IS NULL THEN
    -- 各共通情報初期化(他のPGから呼ばれた場合）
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
  END IF;
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_path_chk', g_exe_timestamp);
  
  -- アスキーモードにする
  pr_ascii(p_conn);
  
  -- ファイルの転送を試す(テキストファイルで実施：アスキーモード）
  pr_put_remote_ascii_data(   p_conn
                            , p_to_path || 'test.txt'
                            , 'AAAA'
                          );
  
  -- 配置したファイルを削除
  pr_delete(p_conn, p_to_path || 'test.txt');
  
  DBMS_OUTPUT.put_line('パスの存在チェックOK');
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN TRUE;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := '設定されているパスが見つかりませんでした。 ';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    DBMS_OUTPUT.put_line(SUBSTR( SQLCODE, 1, 255 ));
    RAISE;
END fn_path_chk;


/*******************************************************************************
  タイプ : ファンクション
  機能   : ファイルチェック処理
  概要   : 引数の情報を元にTOPICSサーバにファイルが存在するかチェックする
  名前   : fn_chk_file_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT  TCPコネクション情報
    p_to_path         : IN      パス
    p_file_name       : IN      ファイル名
    p_ccn             : IN      会社コード(標準：未設定）
    p_user_id         : IN      ユーザID(標準：未設定）
--------------------------------------------------------------------------------
  戻り値
    TRUE:ファイルが存在する  FALSE:ファイルが存在しない
*******************************************************************************/
FUNCTION fn_chk_file_data(
    p_conn        IN OUT NOCOPY  UTL_TCP.connection
  , p_to_path     IN     VARCHAR2
  , p_file_name   IN     VARCHAR2
  , p_ccn         IN     VARCHAR2 DEFAULT NULL
  , p_user_id     IN     VARCHAR2 DEFAULT NULL
)RETURN BOOLEAN  
AS
  v_data          BLOB;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := 'fn_chk_file_data';
  
  IF g_sys_info.pg_name IS NULL THEN
    -- 各共通情報初期化(他のPGから呼ばれた場合）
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
  END IF;
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_chk_file_data', g_exe_timestamp);
  
  pr_binary(p_conn);
  DBMS_OUTPUT.put_line('フルパス：' || p_to_path || p_file_name);
  
  -- ファイルを取得する
  v_data := fn_get_remote_binary_data(p_conn, p_to_path || p_file_name);
  
  IF v_data IS NULL THEN
    DBMS_OUTPUT.put_line('ファイルは存在しない');
    RETURN FALSE;
  END IF;
  
  DBMS_OUTPUT.put_line('ファイルは存在する');
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN TRUE;
  
EXCEPTION
  WHEN OTHERS THEN
    IF SUBSTR(g_reply(g_reply.last),1,3) = '550' THEN
      DBMS_OUTPUT.put_line('ファイルは存在しない');
      -- ファイルなし
      -- 処理終了
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
      RETURN FALSE;
    ELSE
      -- その他エラー
      DBMS_OUTPUT.put_line(SUBSTR( SQLCODE, 1, 255 ));
      RAISE;
    END IF;
END fn_chk_file_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル取得処理
  概要   : 送信先(相手)からファイルを受け取る
  名前   : pr_get
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
    p_from_file      : IN             相手先のファイル名
    p_to_dir         : IN             ディレクトリ名
    p_to_file        : IN             相手先のファイル名
*******************************************************************************/
PROCEDURE pr_get(
    p_conn             IN OUT NOCOPY  UTL_TCP.connection
  , p_from_file        IN             VARCHAR2
  , p_to_dir           IN             VARCHAR2
  , p_to_file          IN             VARCHAR2
)
AS
BEGIN

  IF g_binary THEN
    pr_put_local_binary_data(   p_data  => fn_get_remote_binary_data(p_conn, p_from_file)
                              , p_dir   => p_to_dir
                              , p_file  => p_to_file
                            );
  ELSE
    pr_put_local_ascii_data(    p_data  => fn_get_remote_ascii_data(p_conn, p_from_file)
                              , p_dir   => p_to_dir
                              , p_file  => p_to_file
                           );
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_get;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル取得処理
  概要   : 送信先(相手)にファイルを置く
  名前   : pr_put
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
    p_from_dir       : IN             ディレクトリ
    p_from_file      : IN             ファイル名
    p_to_file        : IN             ファイル名(相手先のフルパス）
*******************************************************************************/
PROCEDURE pr_put(
    p_conn             IN OUT NOCOPY  UTL_TCP.connection
  , p_from_dir         IN             VARCHAR2
  , p_from_file        IN             VARCHAR2
  , p_to_file          IN             VARCHAR2
)
AS
BEGIN
  IF g_binary THEN
    pr_put_remote_binary_data(   p_conn => p_conn
                               , p_file => p_to_file
                               , p_data => fn_get_local_binary_data(p_from_dir, p_from_file)
                             );
  ELSE
    pr_put_remote_ascii_data(    p_conn => p_conn
                               , p_file => p_to_file
                               , p_data => fn_get_local_ascii_data(p_from_dir, p_from_file)
                            );
  END IF;
  pr_get_reply(p_conn);
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_put;


/*******************************************************************************
  タイプ : ファンクション
  機能   : サーバログイン処理
  概要   : 引数の情報を元にサーバにログインする
  名前   : fn_login
--------------------------------------------------------------------------------
  パラメタ一覧
    p_host            : IN  ホスト
    p_port            : IN  ポート
    p_user            : IN  ログインユーザ
    p_pass            : IN  ログインパスワード
    p_timeout         : IN  接続タイムアウト時間(標準：120秒）
    p_ccn             : IN  会社コード(標準：未設定）
    p_user_id         : IN  ユーザID(標準：未設定）
--------------------------------------------------------------------------------
  戻り値
    TCPコネクション情報
*******************************************************************************/
FUNCTION fn_login (
    p_host              IN  VARCHAR2
  , p_port              IN  VARCHAR2
  , p_user              IN  VARCHAR2
  , p_pass              IN  VARCHAR2
  , p_timeout           IN  NUMBER DEFAULT 120
  , p_ccn               IN  VARCHAR2 DEFAULT NULL
  , p_user_id           IN  VARCHAR2 DEFAULT NULL
) RETURN UTL_TCP.connection
IS
  v_conn  UTL_TCP.connection;
BEGIN
  
  IF g_sys_info.pg_name IS NULL THEN
    -- 各共通情報初期化(他のPGから呼ばれた場合）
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
  END IF;
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_login', g_exe_timestamp);

  g_reply.delete;
  
  v_conn := UTL_TCP.open_connection(p_host, p_port, tx_timeout => p_timeout);
  pr_get_reply (v_conn);
  
  /*** ↓DBのユーザ情報出力 本番環境では出力しないこと！ ***/
  --g_debug_buffer := '   ユーザID:' || p_user;
  --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  --g_debug_buffer := '   ユーザPW:' || p_pass;
  --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  /*********************************************************/
  
    -- ログインID、パスワードを送信
  pr_send_command(v_conn, 'USER ' || p_user);
  pr_send_command(v_conn, 'PASS ' || p_pass);
  
  g_debug_buffer := 'サーバログイン：OK';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  RETURN v_conn;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'サーバログイン：NG';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    RAISE;
END fn_login;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : サーバログアウト処理
  概要   : 引数の情報を元にサーバからログアウトする
  名前   : pr_logout
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN  TCPコネクション情報
    p_reply           : IN  リプライ
*******************************************************************************/
PROCEDURE pr_logout(
    p_conn    IN OUT NOCOPY  UTL_TCP.connection
  , p_reply   IN             BOOLEAN DEFAULT TRUE
  , p_ccn     IN             VARCHAR2 DEFAULT NULL
  , p_user_id IN             VARCHAR2 DEFAULT NULL
)
AS
  l_conn  UTL_TCP.connection;
BEGIN
  
  IF g_sys_info.pg_name IS NULL THEN
    -- 各共通情報初期化(他のPGから呼ばれた場合）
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
  END IF;
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_logout', g_exe_timestamp);
  
  -- ログアウトコマンドを送信して、TCPコネクションを切断
  pr_send_command(p_conn, 'QUIT', p_reply);
  UTL_TCP.close_connection(p_conn);
  
  g_debug_buffer := 'サーバログアウト：OK';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN;
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_logout;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : コマンド送信処理
  概要   : 引数の情報を元にコマンドを送信する
  名前   : pr_send_command
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT TCPコネクション情報
    p_command         : IN     コマンド
    p_reply           : IN     リプライ
--------------------------------------------------------------------------------
  戻り値
    TCPコネクション情報
*******************************************************************************/
PROCEDURE pr_send_command(
    p_conn              IN OUT NOCOPY  UTL_TCP.connection
  , p_command           IN     VARCHAR2
  , p_reply             IN     BOOLEAN DEFAULT TRUE
) IS
-- --------------------------------------------------------------------------
  v_result  PLS_INTEGER;
BEGIN
  
  v_result := UTL_TCP.WRITE_LINE(p_conn, p_command);
  
  IF p_reply THEN
    pr_get_reply(p_conn);
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'SEND失敗';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    -- システムエラー
    g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RAISE;
END pr_send_command;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : リプライ取得処理
  概要   : 引数の情報を元にリプライを取得
  名前   : pr_get_reply
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT TCPコネクション情報
*******************************************************************************/
PROCEDURE pr_get_reply(
    p_conn  IN OUT NOCOPY  UTL_TCP.connection
)
IS
  v_reply_code  VARCHAR2(3) := NULL;
BEGIN
  
  LOOP
    g_reply.extend;
    g_reply(g_reply.last) := UTL_TCP.get_line(p_conn, TRUE);
    
    pr_debug(g_reply(g_reply.last));
    
    IF v_reply_code IS NULL THEN
      v_reply_code := SUBSTR(g_reply(g_reply.last), 1, 3);
    END IF;
    IF SUBSTR(v_reply_code, 1, 1) IN ('4', '5') THEN
      RAISE_APPLICATION_ERROR(-20000, g_reply(g_reply.last));
    ELSIF (SUBSTR(g_reply(g_reply.last), 1, 3) = v_reply_code
           AND
           SUBSTR(g_reply(g_reply.last), 4, 1) = ' ') THEN
      EXIT;
    END IF;
  END LOOP;
EXCEPTION
  WHEN UTL_TCP.END_OF_INPUT THEN
    g_debug_buffer := 'END_OF_INPUT??';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_get_reply;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 送信元(ローカル)のデータ取得(アスキー）
  概要   : 送信元(ローカル)のデータをアスキーで取得する
  名前   : fn_get_local_ascii_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_dir               IN  送信元ディレクトリ
    p_file              IN  ファイル名
--------------------------------------------------------------------------------
  戻り値
    CLOB
*******************************************************************************/
FUNCTION fn_get_local_ascii_data(
    p_dir               IN  VARCHAR2
  , p_file              IN  VARCHAR2
) RETURN CLOB
IS
  v_bfile   BFILE;
  v_data    CLOB;
BEGIN
  
  DBMS_LOB.createtemporary (   lob_loc => v_data
                             , cache   => TRUE
                             , dur     => DBMS_LOB.call);
  
  v_bfile := BFILENAME(p_dir, p_file);
  
  DBMS_LOB.fileopen(v_bfile, DBMS_LOB.file_readonly);
  
  IF DBMS_LOB.getlength(v_bfile) > 0 THEN
    DBMS_LOB.loadfromfile(v_data, v_bfile, DBMS_LOB.getlength(v_bfile));
  END IF;
  
  DBMS_LOB.fileclose(v_bfile);
  
  RETURN v_data;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END fn_get_local_ascii_data;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 送信元(ローカル)のデータ取得(バイナリ）
  概要   : 送信元(ローカル)のデータをバイナリで取得する
  名前   : fn_get_local_binary_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_dir               IN  送信元ディレクトリ
    p_file              IN  ファイル名
--------------------------------------------------------------------------------
  戻り値
    BLOB
*******************************************************************************/
FUNCTION fn_get_local_binary_data(
    p_dir               IN  VARCHAR2
  , p_file              IN  VARCHAR2
) RETURN BLOB
IS
  v_bfile   BFILE;
  v_data    BLOB;
BEGIN
  
  DBMS_LOB.createtemporary (lob_loc => v_data,
                            cache   => TRUE,
                            dur     => DBMS_LOB.call);
  
  v_bfile := BFILENAME(p_dir, p_file);
  DBMS_LOB.fileopen(v_bfile, DBMS_LOB.file_readonly);
  IF DBMS_LOB.getlength(v_bfile) > 0 THEN
    DBMS_LOB.loadfromfile(v_data, v_bfile, DBMS_LOB.getlength(v_bfile));
  END IF;
  DBMS_LOB.fileclose(v_bfile);

  RETURN v_data;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END fn_get_local_binary_data;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 送信先(相手)のデータ取得(アスキー）
  概要   : 送信先(相手)のデータをアスキーで取得する
  名前   : fn_get_remote_ascii_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN TCPコネクション情報
    p_file            : IN ファイル名（フルパス）
--------------------------------------------------------------------------------
  戻り値
    CLOB
*******************************************************************************/
FUNCTION fn_get_remote_ascii_data(
    p_conn              IN OUT NOCOPY  UTL_TCP.connection
  , p_file              IN             VARCHAR2
) RETURN CLOB
IS
  v_conn    UTL_TCP.connection;
  v_amount  PLS_INTEGER;
  v_buffer  VARCHAR2(32766);
  v_data    CLOB;
BEGIN
  
  DBMS_LOB.createtemporary (lob_loc => v_data,
                            cache   => TRUE,
                            dur     => DBMS_LOB.call);
  
  v_conn := fn_get_passive(p_conn);
  pr_send_command(v_conn, 'RETR ' || p_file);
  
  BEGIN
    LOOP
      v_amount := UTL_TCP.read_text (v_conn, v_buffer, 32766);
      DBMS_LOB.writeappend(v_data, v_amount, v_buffer);
    END LOOP;
  EXCEPTION
    WHEN UTL_TCP.END_OF_INPUT THEN
      NULL;
    WHEN OTHERS THEN
      NULL;
  END;
  
  UTL_TCP.close_connection(v_conn);
  pr_get_reply(p_conn);
  
  RETURN v_data;
  
EXCEPTION
  WHEN OTHERS THEN
    UTL_TCP.close_connection(v_conn);
    RAISE;
END fn_get_remote_ascii_data;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 送信先(相手)のデータ取得(バイナリ）
  概要   : 送信先(相手)のデータをバイナリで取得する
  名前   : fn_get_remote_binary_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN TCPコネクション情報
    p_file            : IN ファイル名（フルパス）
--------------------------------------------------------------------------------
  戻り値
    BLOB
*******************************************************************************/
FUNCTION fn_get_remote_binary_data(
    p_conn              IN OUT NOCOPY  UTL_TCP.connection
  , p_file              IN             VARCHAR2
) RETURN BLOB
IS
  v_conn    UTL_TCP.connection;
  v_amount  PLS_INTEGER;
  v_buffer  RAW(32766);
  v_data    BLOB;
BEGIN
  
  DBMS_LOB.createtemporary (lob_loc => v_data,
                            cache   => TRUE,
                            dur     => DBMS_LOB.call);
  
  v_conn := fn_get_passive(p_conn);
  
  pr_send_command(p_conn, 'RETR ' || p_file, TRUE);
  
  BEGIN
    LOOP
      v_amount := UTL_TCP.read_raw (v_conn, v_buffer, 32766);
      DBMS_LOB.writeappend(v_data, v_amount, v_buffer);
    END LOOP;
  EXCEPTION
    WHEN UTL_TCP.END_OF_INPUT THEN
      NULL;
    WHEN OTHERS THEN
      NULL;
  END;
  
  UTL_TCP.close_connection(v_conn);
  pr_get_reply(p_conn);

  RETURN v_data;

EXCEPTION
  WHEN OTHERS THEN
    UTL_TCP.close_connection(v_conn);
    RAISE;
END fn_get_remote_binary_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信元(ローカル)にデータを配置(アスキー）
  概要   : 送信元(ローカル)にデータをアスキーで配置
  名前   : pr_put_local_ascii_data
--------------------------------------------------------------------------------
    p_data            : IN     CLOB(配置データ)
    p_dir             : IN     配置先のディレクトリ
    p_file            : IN     ファイル名
*******************************************************************************/
PROCEDURE pr_put_local_ascii_data(
    p_data              IN     CLOB
  , p_dir               IN     VARCHAR2
  , p_file              IN     VARCHAR2
)
IS
  v_out_file  UTL_FILE.file_type;
  v_buffer    VARCHAR2(32766);
  v_amount    BINARY_INTEGER := 32766;
  v_pos       INTEGER := 1;
  v_clob_len  INTEGER;
BEGIN
  v_clob_len := DBMS_LOB.getlength(p_data);
  
  v_out_file := UTL_FILE.fopen(p_dir, p_file, 'w', 32766);
  
  WHILE v_pos <= v_clob_len LOOP
    DBMS_LOB.read (p_data, v_amount, v_pos, v_buffer);
    IF g_convert_crlf THEN
      v_buffer := REPLACE(v_buffer, CHR(13), NULL);
    END IF;
  
    UTL_FILE.put(v_out_file, v_buffer);
    UTL_FILE.fflush(v_out_file);
    v_pos := v_pos + v_amount;
  END LOOP;
  
  UTL_FILE.fclose(v_out_file);
EXCEPTION
  WHEN OTHERS THEN
    IF UTL_FILE.is_open(v_out_file) THEN
      UTL_FILE.fclose(v_out_file);
    END IF;
    RAISE;
END pr_put_local_ascii_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信元(ローカル)にデータを配置(バイナリ）
  概要   : 送信元(ローカル)にデータをバイナリで配置
  名前   : pr_put_local_binary_data
--------------------------------------------------------------------------------
    p_data           : IN     BLOB(配置データ)
    p_dir            : IN     配置先のディレクトリ
    p_file           : IN     ファイル名
*******************************************************************************/
PROCEDURE pr_put_local_binary_data(
    p_data             IN     BLOB
  , p_dir              IN     VARCHAR2
  , p_file             IN     VARCHAR2
)
IS
  v_out_file  UTL_FILE.file_type;
  v_buffer    RAW(32766);
  v_amount    BINARY_INTEGER := 32766;
  v_pos       INTEGER := 1;
  v_blob_len  INTEGER;
BEGIN
  v_blob_len := DBMS_LOB.getlength(p_data);
  
  v_out_file := UTL_FILE.fopen(p_dir, p_file, 'wb', 32766);
  
  WHILE v_pos <= v_blob_len LOOP
    DBMS_LOB.read (p_data, v_amount, v_pos, v_buffer);
    UTL_FILE.put_raw(v_out_file, v_buffer, TRUE);
    UTL_FILE.fflush(v_out_file);
    v_pos := v_pos + v_amount;
  END LOOP;
  
  UTL_FILE.fclose(v_out_file);
EXCEPTION
  WHEN OTHERS THEN
    IF UTL_FILE.is_open(v_out_file) THEN
      UTL_FILE.fclose(v_out_file);
    END IF;
    RAISE;
END pr_put_local_binary_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信先(相手)にデータを配置(アスキー）
  概要   : 送信先(相手)にデータをアスキーで配置
  名前   : pr_put_remote_ascii_data
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
    p_file           : IN             ファイル名(フルパス）
    p_data           : IN             CLOB(配置データ)
*******************************************************************************/
PROCEDURE pr_put_remote_ascii_data(
    p_conn             IN OUT NOCOPY  UTL_TCP.connection
  , p_file             IN             VARCHAR2
  , p_data             IN             CLOB
)
IS
  v_conn      UTL_TCP.connection;
  v_result    PLS_INTEGER;
  v_buffer    VARCHAR2(32766);
  v_amount    BINARY_INTEGER := 32766;
  v_pos       INTEGER := 1;
  v_clob_len  INTEGER;
BEGIN
  v_conn := fn_get_passive(p_conn);
  pr_send_command(p_conn, 'STOR ' || p_file, TRUE);
  
  v_clob_len := DBMS_LOB.getlength(p_data);
  
  WHILE v_pos <= v_clob_len LOOP
    DBMS_LOB.READ (p_data, v_amount, v_pos, v_buffer);
    IF g_convert_crlf THEN
      v_buffer := REPLACE(v_buffer, CHR(13), NULL);
    END IF;
    v_result := UTL_TCP.write_text(v_conn, v_buffer, LENGTH(v_buffer));
    UTL_TCP.flush(v_conn);
    v_pos := v_pos + v_amount;
  END LOOP;
  
  UTL_TCP.close_connection(v_conn);
  
EXCEPTION
  WHEN OTHERS THEN
    UTL_TCP.close_connection(v_conn);
    RAISE;
END pr_put_remote_ascii_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信先(相手)にデータを配置(バイナリ）
  概要   : 送信先(相手)にデータをバイナリで配置
  名前   : pr_put_remote_ascii_data
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
    p_file           : IN             ファイル名(フルパス）
    p_data           : IN             BLOB(配置データ)
*******************************************************************************/
PROCEDURE pr_put_remote_binary_data(
    p_conn        IN OUT NOCOPY  UTL_TCP.connection
  , p_file        IN             VARCHAR2
  , p_data        IN             BLOB
)
IS
  v_conn      UTL_TCP.connection;
  v_result    PLS_INTEGER;
  v_buffer    RAW(32766);
  v_amount    BINARY_INTEGER := 32766;
  v_pos       INTEGER := 1;
  v_blob_len  INTEGER;
BEGIN
  v_conn := fn_get_passive(p_conn);
  pr_send_command(p_conn, 'STOR ' || p_file, TRUE);

  v_blob_len := DBMS_LOB.getlength(p_data);

  WHILE v_pos <= v_blob_len LOOP
    DBMS_LOB.READ (p_data, v_amount, v_pos, v_buffer);
    v_result := UTL_TCP.write_raw(v_conn, v_buffer, v_amount);
    UTL_TCP.flush(v_conn);
    v_pos := v_pos + v_amount;
  END LOOP;

  UTL_TCP.close_connection(v_conn);
EXCEPTION
  WHEN OTHERS THEN
    UTL_TCP.close_connection(v_conn);
    RAISE;
END pr_put_remote_binary_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : リネーム処理
  概要   : 指定した名称にファイル名をリネームする
  名前   : pr_rename
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT TCPコネクション情報
    p_from            : IN     リネーム前のファイル名
    p_to              : IN     リネーム後のファイル名
*******************************************************************************/
PROCEDURE pr_rename(
    p_conn  IN OUT NOCOPY  UTL_TCP.connection
  , p_from  IN             VARCHAR2
  , p_to    IN             VARCHAR2
) AS
BEGIN
  pr_send_command(p_conn, 'RNFR ' || p_from, TRUE);
  pr_send_command(p_conn, 'RNTO ' || p_to, TRUE);
  g_debug_buffer := 'リネーム処理：OK';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_rename;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 削除処理
  概要   : 指定したファイルを削除する
  名前   : pr_delete
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT TCPコネクション情報
    p_file            : IN     ファイル名
*******************************************************************************/
PROCEDURE pr_delete(
    p_conn  IN OUT NOCOPY  UTL_TCP.connection
  , p_file  IN             VARCHAR2
) AS
BEGIN
  pr_send_command(p_conn, 'DELE ' || p_file, TRUE);
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_delete;


/*******************************************************************************
  タイプ : ファンクション
  機能   : パッシブ処理
  概要   : 
  名前   : fn_get_passive
--------------------------------------------------------------------------------
  パラメタ一覧
    p_conn            : IN OUT TCPコネクション情報
--------------------------------------------------------------------------------
  戻り値
    TCPコネクション情報
*******************************************************************************/
FUNCTION fn_get_passive(
    p_conn              IN OUT NOCOPY UTL_TCP.connection
) RETURN UTL_TCP.connection
IS
  v_conn    UTL_TCP.connection;
  v_reply   VARCHAR2(32766);
  v_port1   NUMBER(10);
  v_port2   NUMBER(10);
BEGIN
  pr_send_command(p_conn, 'PASV');
  v_reply := g_reply(g_reply.last);
  
  v_reply := REPLACE(SUBSTR(v_reply, INSTR(v_reply, '(') + 1, (INSTR(v_reply, ')')) - (INSTR(v_reply, '('))-1), ',', '.');
  
  v_port1 := TO_NUMBER(SUBSTR(v_reply, INSTR(v_reply, '.', 1, 4) + 1, (INSTR(v_reply, '.', 1, 5) -1 ) - (INSTR(v_reply, '.', 1, 4))));
  v_port2 := TO_NUMBER(SUBSTR(v_reply, INSTR(v_reply, '.', 1, 5) + 1 ));
  
  v_conn := utl_tcp.open_connection(p_conn.remote_host, 256 * v_port1 + v_port2);
  return v_conn;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END fn_get_passive;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : アスキーモードの設定
  概要   : TCPコネクション情報にアスキーモードをセット
  名前   : pr_ascii
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
*******************************************************************************/
PROCEDURE pr_ascii(
    p_conn  IN OUT NOCOPY  UTL_TCP.connection
)
AS
BEGIN
  g_debug_buffer := 'アスキーモード設定';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  pr_send_command(p_conn, 'TYPE A', TRUE);
  g_binary := FALSE;
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'アスキーモード設定に失敗';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RAISE;
END pr_ascii;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バイナリモードの設定
  概要   : TCPコネクション情報にバイナリモードをセット
  名前   : pr_binary
--------------------------------------------------------------------------------
    p_conn           : IN OUT NOCOPY  TCPコネクション情報
*******************************************************************************/
PROCEDURE pr_binary(
    p_conn  IN OUT NOCOPY  UTL_TCP.connection
)
AS
BEGIN
  pr_send_command(p_conn, 'TYPE I', TRUE);
  g_binary := TRUE;
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_binary;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 改行コードの変換有無を設定
  概要   : 改行コードの変換有無を設定する
  名前   : pr_convert_crlf
--------------------------------------------------------------------------------
    p_status     : IN  フラグ(BOOLEAN型)
*******************************************************************************/
PROCEDURE pr_convert_crlf(
    p_status  IN  BOOLEAN
)
AS
BEGIN
  g_convert_crlf := p_status;
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_convert_crlf;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : デバッグ情報の出力
  概要   : デバッグ出力のフラグがTRUEの場合のみログ出力する
  名前   : pr_debug
--------------------------------------------------------------------------------
    p_text     : DBログに出力する文字列
*******************************************************************************/
PROCEDURE pr_debug(
    p_text  IN  VARCHAR2
)
IS
BEGIN
  IF g_debug THEN
    DBMS_OUTPUT.put_line(SUBSTR(p_text, 1, 255));
  END IF;
END pr_debug;


END C_S9912Q;
/

show error