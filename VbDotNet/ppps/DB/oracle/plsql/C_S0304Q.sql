CREATE OR REPLACE PACKAGE C_S0304Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICS送信監視バッチ(共通)
  概要   : TOPICS側のサーバに連携ファイルが存在しているかチェックする。
  名前   : C_S0304Q
  履歴   :
    2018-02-02  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- TOPICS送信監視バッチ(コミットあり)
  PROCEDURE pr_s0304q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

  -- TOPICS送信監視バッチ(コミットなし)
  PROCEDURE pr_s0304q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );


END C_S0304Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0304Q AS

  ------------------------------------
  -- グローバル共通定数定義
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0304Q';             -- PG名称
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0304q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0304q_sub_main';   -- コミットなし
  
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
  c_null_string               CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;                       -- 空文字
  c_yes_flg                   CONSTANT VARCHAR2(30)  := g_const_char('c_yes_flg').val;
  c_transfer_send             CONSTANT VARCHAR2(30)  := g_const_char('c_transfer_send').val;                            -- 送信フラグ(送信）
  c_job_result_ok             CONSTANT VARCHAR2(30)  := g_const_char('c_job_result_ok').val;                        -- 正常 （TOPICS送受信JOB実行履歴の処理結果）
  
  -- TOPICS連携の送信フォルダの取得
  c_mas_loc_all               CONSTANT VARCHAR2(3)            := g_const_char('c_all').val;                             -- MAS_LOC
  c_code_key1                 CONSTANT c_x107d.code_key1%TYPE := g_tbl_code_key1('c_topics_link_dir_key1').val;         -- 汎用マスタ    ：コードキー１
  c_div_no                    CONSTANT c_a120d.div_no%TYPE    := g_tbl_div_no('c_div_topics_kankyo_no').val;            -- 区分明細マスタ：区分コード
  
  ----------------------------
  -- グローバル変数定義
  ----------------------------
  -- TOPICS送受信No更新リスト
  TYPE rec_job_no_list IS RECORD ( job_no VARCHAR2(512));
  TYPE tbl_job_no IS TABLE OF rec_job_no_list INDEX BY BINARY_INTEGER;
  g_tbl_job_no    tbl_job_no;
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- TOPICS連携ファイルのフォルダ(TOPICSサーバ側のパス)の取得
  CURSOR cur_topics_link(
      x_ccn            c_x107d.ccn%TYPE        -- 会社コード
  )
  IS
    SELECT
        div_dtl.free_alpha1         AS topics_mas_loc     -- TOPICS連携用マスタロケーション
      , div_dtl.free_num1           AS file_get_limit     -- 連携フィイルの受信期限(日)
      , code_mst.code_key2          AS kankyo_no          -- TOPICS環境識別番号
      , code_mst.characters_long5   AS topics_get_dir     -- TOPICSサーバ側の受信ディレクトリ
    FROM
      c_x107d code_mst            /** [汎用マスタ] **/
      INNER JOIN  c_a120d div_dtl              /** [区分明細マスタ] **/
        ON  code_mst.ccn        = div_dtl.ccn
       AND  code_mst.code_key2  = div_dtl.div_dtl_no
    WHERE
           code_mst.ccn         = x_ccn               -- 会社コード
      AND  code_mst.mas_loc     = c_mas_loc_all       -- マスタロケーション
      AND  code_mst.code_key1   = c_code_key1         -- コードキー１
      AND  div_dtl.div_no       = c_div_no            -- 区分コード
      AND  div_dtl.free_alpha2  = c_yes_flg           -- FTP送信フラグ
    ORDER BY
        code_mst.code_key2  ASC
  ;
  
  -- チェック対象のファイル名
  CURSOR cur_ck_file_name(
      x_mas_loc       VARCHAR2
  )
  IS
    SELECT
       job_no              -- TOPICS送受信管理NO
     , proc_name           -- 処理名
     , file_name           -- ファイル名
     , transfer_div        -- 送受信区分
     , result_code         -- 処理結果
     , total_count         -- 総件数
     , success_count       -- 成功件数
     , error_count         -- 失敗件数
     , user_alpha1         -- ユーザ英字１
     , user_alpha2         -- ユーザ英字２
     , user_alpha3         -- ユーザ英字３
     , user_num1           -- ユーザ数字１
     , user_num2           -- ユーザ数字２
     , user_num3           -- ユーザ数字３
     , user_date           -- ユーザ日付
     , user_time           -- ユーザ時間
     , lock_date           -- タイムスタンプ日付
     , lock_time           -- タイムスタンプ時刻
     , insert_dtm          -- データ登録日時
     , insert_program      -- データ登録元プログラム
     , insert_id           -- データ登録元リソース
     , update_dtm          -- データ更新日時
     , update_program      -- データ更新元プログラム
     , update_id           -- データ更新元リソース
    FROM
      c_s204d
    WHERE
          transfer_div = c_transfer_send     -- 送受信区分
      AND SUBSTR( NVL( user_alpha1,c_null_string ),1,1)   = c_null_string           -- TOPICS受信フラグ(未受信)
      AND file_name    LIKE  '%' || x_mas_loc || '%'   -- ファイル名
      AND result_code  = c_job_result_ok               -- 処理結果OK
    ORDER BY
      insert_dtm  ASC
  ;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- 主処理
  PROCEDURE pr_main(
      p_user_id           IN   VARCHAR2
    , p_ccn               IN   VARCHAR2
    , p_out_message_cd    OUT  VARCHAR2
    , p_out_result        OUT  VARCHAR2
  );
  
  -- ファイルチェック処理
  PROCEDURE pr_check_file_data(
      p_ccn               IN   VARCHAR2
    , p_mas_loc_id        IN   VARCHAR2
    , p_file_get_limit    IN   PLS_INTEGER
    , p_kankyo_no         IN   VARCHAR2
    , p_out_warning_flg   OUT  BOOLEAN
    , p_out_message_cd    OUT  VARCHAR2
    , p_out_result        OUT  VARCHAR2
    , p_out_exe_flg       OUT  BOOLEAN
  );
  
  -- TOPICS送受信JOB実行履歴テーブル更新処理
  PROCEDURE pr_update_file_operation_log(
      p_ccn               IN   VARCHAR2
    , p_job_no_list       IN   tbl_job_no
    , p_update_cnt        OUT  PLS_INTEGER
    , p_out_message_cd    OUT  VARCHAR2
    , p_out_result        OUT  VARCHAR2
    , p_out_exe_flg       OUT  BOOLEAN
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS送信監視バッチ(共通)
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0304q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code             : IN  ジョブコード
    p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory        : IN  ログディレクトリ
    p_user_id              : IN  ユーザID
    p_ccn                  : IN  会社コード
    p_out_message_cd       : OUT メッセージコード
    p_out_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0304q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0304q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_out_message_cd
                      , p_out_result
                    );
  
  -- 処理結果のチェック(パラメタ２番目：TRUE・・・ワーニングも正常扱いにする)
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result, TRUE);
  IF v_is_true THEN  COMMIT;
               ELSE  ROLLBACK;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0304q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS送信監視バッチ(共通)
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0304q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code             : IN  ジョブコード
    p_batch_date           : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory        : IN  ログディレクトリ
    p_user_id              : IN  ユーザID
    p_ccn                  : IN  会社コード
    p_out_message_cd       : OUT メッセージコード
    p_out_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0304q_sub_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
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
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  
  IF v_is_true THEN
     -- 主処理
     pr_main(  p_user_id          -- ユーザID
             , p_ccn              -- 会社コード
             , p_out_message_cd   -- メッセージコード
             , p_out_result       -- 処理結果コード
            );
  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result, g_peve_date);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_out_message_cd, p_out_result);
    RETURN;
END pr_s0304q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : TOPICS側のフォルダに送信したファイルが残っているかチェックする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_user_id         : IN  ユーザID
    p_ccn             : IN  会社コード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_user_id           IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
)
IS
  v_exe_flg            BOOLEAN       := NULL;
  v_warning_flg        BOOLEAN       := FALSE;
  v_result_message_cd  VARCHAR2(30)  := NULL;
  v_result             VARCHAR2(30)  := NULL;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- ■TOPICS連携ファイル存在チェック処理開始
  FOR rec IN cur_topics_link(
    p_ccn
  )
  LOOP
    -- レコードチェック
    g_is_err := (    ( c_null_string = NVL(rec.topics_mas_loc, c_null_string ) )
                  OR ( c_null_string = NVL(rec.kankyo_no,      c_null_string ) )
                  OR ( c_null_string = NVL(rec.topics_get_dir, c_null_string ) )
                );
    
    IF g_is_err THEN
       -- エラーメッセージ出力
       g_buffer := '■エラー マスタに未設定項目があります。';
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    汎用マスタ   (自由項目英字１) : ' || rec.topics_mas_loc;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    区分明細マスタ(コードキー２)  : ' || rec.kankyo_no;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    区分明細マスタ(長文字５)      : ' || rec.topics_get_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       EXIT;
    END IF;
    
    
    g_debug_buffer := ' ********** 工場【' || rec.topics_mas_loc || '】 ********** ';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    -- ■ファイル存在チェック
    pr_check_file_data(  p_ccn                  -- 会社コード
                       , rec.topics_mas_loc     -- TOPICS連携用マスタロケーション
                       , rec.file_get_limit     -- 連携フィイルの受信期限(日)
                       , rec.kankyo_no          -- TOPICS環境識別番号
                       , v_warning_flg          -- ワーニング発生フラグ
                       , p_out_message_cd
                       , p_out_result
                       , v_exe_flg
                      );
    
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
    
    -- ワーニング発生時
    IF v_warning_flg THEN
      v_result_message_cd := p_out_message_cd;
      v_result            := p_out_result;
    END IF;
    
    g_debug_buffer := ' ********************************************************** ';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
  END LOOP;
  
  
  IF v_exe_flg IS NULL THEN
    -- TOPICS連携対象工場 0件
    p_out_message_cd  := NULL;
    p_out_result      := g_const_char('c_result_normal').val;
  ELSE
    -- メッセージID未設定 = 正常終了
    IF v_result_message_cd IS NULL THEN
      p_out_message_cd  := NULL;
      p_out_result      := g_const_char('c_result_normal').val;
    ELSE
      p_out_message_cd  := v_result_message_cd;
      p_out_result      := v_result;
    END IF;
  END IF;
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : ファイルの存在チェック
  概要   : TOPICS連携ファイルが指定した日数以上残っているかチェックする
  名前   : pr_check_file_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_mas_loc_id      : IN  TOPICS連携用マスタロケーション
    p_file_get_limit  : IN  連携ファイルの受信期限(日)
    p_kankyo_no       : IN  TOPICS環境識別番号
    p_out_warning_flg : OUT ワーニング発生フラグ
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_check_file_data(
    p_ccn               IN   VARCHAR2
  , p_mas_loc_id        IN   VARCHAR2
  , p_file_get_limit    IN   PLS_INTEGER
  , p_kankyo_no         IN   VARCHAR2
  , p_out_warning_flg   OUT  BOOLEAN
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  -- TOPICSサーバ情報の取得で必要
  v_conn            UTL_TCP.connection;
  v_adress          VARCHAR2(13) := NULL;
  v_port            VARCHAR2(3)  := NULL;
  v_login_id        VARCHAR2(30) := NULL;
  v_login_pass      VARCHAR2(30) := NULL;
  v_from_dir_dmy    VARCHAR2(30) := NULL;
  v_to_dir_dmy      VARCHAR2(30) := NULL;
  v_from_path_dmy   VARCHAR2(256):= NULL;
  v_to_path         VARCHAR2(256):= NULL;
  
  v_put_date            DATE := NULL;
  v_dir_ok_fig          BOOLEAN := NULL;
  v_is_true             BOOLEAN := NULL;
  v_err_flg             BOOLEAN := NULL;
  v_result_warning_flg  BOOLEAN := NULL;     -- ワーニング発生フラグ
  v_is_login            BOOLEAN := NULL;     -- TOPICSサーバログインフラグ
  v_file_all_cnt    PLS_INTEGER := 0;    -- チェック件数
  v_file_ok_cnt     PLS_INTEGER := 0;    -- TOPICS受信済件数
  v_file_ng_cnt     PLS_INTEGER := 0;    -- 期限切れ件数
  v_upd_cnt         PLS_INTEGER := 0;
  v_add_limit_day   PLS_INTEGER := 0;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_check_file_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  v_err_flg     := FALSE;
  v_is_login    := FALSE;
  g_tbl_job_no.DELETE;
  
  -- ファイル受信期限日の設定
  IF p_file_get_limit < 0 THEN
    v_add_limit_day := 0;
  ELSE
    v_add_limit_day := p_file_get_limit;
  END IF;
  
  -- サーバ情報の取得(TOPICSサーバにFTP送信するときの情報を取得する)
  C_S9912Q.pr_get_server_info(  p_ccn
                              , p_mas_loc_id
                              , g_tbl_code_key2('c_file_put').val
                              , v_adress
                              , v_port
                              , v_login_id
                              , v_login_pass
                              , v_from_dir_dmy
                              , v_to_dir_dmy
                              , v_from_path_dmy
                              , v_to_path
                            );
  
  g_debug_buffer := 'サーバアドレス：' || v_adress;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  g_debug_buffer := 'パス          ：' || v_to_path;
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  g_debug_buffer := '受信期限      ：作成日 + ' || TO_CHAR(v_add_limit_day) || '日まで ';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  
  -- フォルダ存在チェック
  -- ■サーバログイン
  v_conn := C_S9912Q.fn_login(v_adress, v_port, v_login_id, v_login_pass, 360);
  v_is_login := TRUE;
  
  -- ■パスチェック
  v_dir_ok_fig := C_S9912Q.fn_path_chk(v_conn, v_to_path || '/', p_ccn);
  IF NOT v_dir_ok_fig THEN
    p_out_message_cd := g_msg_id('c_messageid_abort_end').val;
    p_out_result     := g_const_char('c_result_error').val;
  END IF;
  
  -- ■ログアウト
  C_S9912Q.pr_logout(v_conn);
  v_is_login := FALSE;
  -- 【コネクションが切れる為、一旦ログアウト】
  
  -- サーバログイン
  v_conn := C_S9912Q.fn_login(v_adress, v_port, v_login_id, v_login_pass, 360);
  v_is_login := TRUE;
  
  -- TOPICSサーバで取込が確認できていない連携ファイルを順番にチェックしていく
  FOR rec IN cur_ck_file_name(
    p_kankyo_no
  )
  LOOP
    
    -- ファイルの存在チェック
    v_file_all_cnt := v_file_all_cnt + 1;
    v_is_true := C_S9912Q.fn_chk_file_data(   v_conn
                                            , v_to_path
                                            , rec.file_name
                                          );
    IF v_is_true THEN
      -- 取込していない（ファイルが残っている）
      g_debug_buffer := 'TOPICS取込前：' || rec.file_name;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
      
      -- 受信期限日の確認
      v_put_date := TRUNC(TO_DATE(rec.insert_dtm,'YYYY/MM/DD HH24:MI:SS'));
      IF v_add_limit_day > 0 THEN
        v_put_date := v_put_date + v_add_limit_day;
      END IF;
      
      g_debug_buffer := '期限：' || TO_CHAR(v_put_date,'YYYY/MM/DD');
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
      
      -- 受信期限切れチェック
      IF v_put_date < g_peve_date  THEN
        -- 受信期限切れ
        p_out_warning_flg    := TRUE;
        v_result_warning_flg := TRUE;
        v_file_ng_cnt := v_file_ng_cnt + 1;
      END IF;
    
    ELSE
      -- 取込済（ファイルが無くなっている）
      g_debug_buffer := 'TOPICS取込済：' || rec.file_name;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
      
      -- 更新キーを格納
      v_file_ok_cnt := v_file_ok_cnt + 1;
      g_tbl_job_no(v_file_ok_cnt).job_no := rec.job_no;
      
    END IF;
  END LOOP;
  
  -- ログアウト
  C_S9912Q.pr_logout(v_conn);
  v_is_login := FALSE;
  
  -- TOPICS送受信実行履歴の更新
  pr_update_file_operation_log(   p_ccn
                                , g_tbl_job_no
                                , v_upd_cnt
                                , p_out_message_cd
                                , p_out_result
                                , p_out_exe_flg
                              );
  
  IF NOT p_out_exe_flg THEN
    RETURN;
  END IF;
  
  g_debug_buffer := '              チェック対象件数：' || TO_CHAR(v_file_all_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '                  TOPICS取込済：' || TO_CHAR(v_file_ok_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '          TOPICS取込前(期限内)：' || TO_CHAR(v_file_all_cnt - v_file_ok_cnt - v_file_ng_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '        TOPICS取込前(期限切れ)：' || TO_CHAR(v_file_ng_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '  TOPICS送受信実行履歴更新件数：' || TO_CHAR(v_upd_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  IF v_result_warning_flg  THEN
    -- ワーニング発生（期限切れのファイルあり）
    p_out_message_cd  := g_msg_id('c_msg_id_W1267').val;
    p_out_result      := g_const_char('c_result_warning').val;
  ELSIF p_out_message_cd IS  NULL THEN
    -- メッセージID未設定 = 正常終了
    p_out_result      := g_const_char('c_result_normal').val;
    p_out_warning_flg := FALSE;
  END IF;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF v_is_login THEN
      g_debug_buffer := 'ログイン中にファイルの存在チェックで異常終了';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      -- 強制ログアウト
      C_S9912Q.pr_logout(v_conn);
    END IF;
    -- システムエラー
    RAISE;
END pr_check_file_data;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : TOPICS送受信JOB実行履歴テーブル更新処理
  概要   : TOPICS送受信JOB実行履歴のTOPICS受信フラグを更新する
  名前   : pr_update_file_operation_log
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_job_no_list     : IN  TOPICS送受信管理NOの更新リスト
    p_update_cnt      : OUT 更新件数
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_update_file_operation_log(
    p_ccn               IN   VARCHAR2
  , p_job_no_list       IN   tbl_job_no
  , p_update_cnt        OUT  PLS_INTEGER
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
BEGIN
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_update_file_operation_log', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  FORALL i in 1 .. p_job_no_list.COUNT
     UPDATE c_s204d
     SET
         user_alpha1     = c_yes_flg || SUBSTRB(user_alpha1,2, 9)         -- TOPICS受信フラグ
       , user_date       = SYSDATE                                        -- TOPICS受信確認日
       , lock_date       = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
       , lock_time       = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
       , update_dtm      = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
       , update_program  = c_program_name                                 -- データ更新元プログラム
       , update_id       = g_exe_user_id                                  -- データ更新元リソース
     WHERE
       job_no  = p_job_no_list(i).job_no
     ;
  
  p_update_cnt :=  p_job_no_list.COUNT;
  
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
    
    p_out_message_cd := g_msg_id('c_msg_id_E0351').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_update_file_operation_log;


END C_S0304Q;
/

show error

