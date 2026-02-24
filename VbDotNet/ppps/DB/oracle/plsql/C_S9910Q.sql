CREATE OR REPLACE PACKAGE C_S9910Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 共通処理関数(新調達)
  概要   : 新調達の共通で使用する関数の集合
  名前   : C_S9910Q
  履歴   :
    2017-10-10  FJ)K.YONEYAMA   新規作成
*******************************************************************************/
  
  --------------------------------------
  -- 共通定義
  --------------------------------------
    -- システム共通情報
  TYPE rec_sys_info IS RECORD (   pg_name             VARCHAR2(30)   -- プログラム名
                                , pg_start_timestamp  TIMESTAMP      -- 実行開始時のタイムスタンプ
                                , run_name            CHAR(30)       -- 実行中のサブプログラム名
                              );
  
  -- 入力パラメタレコード/テーブル( key:項目名, value:値, not_null_flg:必須フラグ )
  TYPE rec_input_param IS RECORD ( key VARCHAR2(50), value VARCHAR2(512), not_null_flg BOOLEAN DEFAULT NULL);
  TYPE tbl_input_param IS TABLE OF rec_input_param INDEX BY BINARY_INTEGER;
  
  -- テキストファイルの可変長レコード
  TYPE array_bufer_type  IS VARRAY(200) OF VARCHAR2(256);
  
  -- TOPICS納品書発行明細レコード
  TYPE rec_nou_dtl_type IS RECORD (
      dtl_no             c_s503d.d01_dtl_no%TYPE             -- 明細01明細行No
    , item               c_s503d.d01_item%TYPE               -- 明細01EDI表示用品番
    , unif_num           c_s503d.d01_unif_num%TYPE           -- 明細01EDI背番号
    , delv_req_no        c_s503d.d01_delv_req_no%TYPE        -- 明細01EDI納入指示明細
    , acm_qty            c_s503d.d01_acm_qty%TYPE            -- 明細01EDI収容数
    , box_qty            c_s503d.d01_box_qty%TYPE            -- 明細01箱数
    , delv_qty           c_s503d.d01_delv_qty%TYPE           -- 明細01EDI納入数
    , item_name          c_s503d.d01_item_name%TYPE          -- 明細01EDI品名
    , delv_dtl_area      c_s503d.d01_delv_dtl_area%TYPE      -- 明細01EDI納品明細ｴﾘｱ
    , cut_div            c_s503d.d01_cut_div%TYPE            -- 明細01EDI打切区分
    , budget_group       c_s503d.d01_budget_group%TYPE       -- 明細01予算単位コード
    , budget_group_name  c_s503d.d01_budget_group_name%TYPE  -- 明細01予算単位名称
    , unit_price         c_s208d.d01_unit_price%TYPE         -- 明細01単価
    , delv_amt           c_s208d.d01_delv_amt%TYPE           -- 明細01納入便金額
  );
  
  --------------------------------------
  -- ファンクション / プロシージャ定義
  --------------------------------------
  
  -- 処理結果確認
  FUNCTION fn_is_result_ok(
      p_result           IN VARCHAR2                -- 処理結果
    , p_warning_ok_flg   IN BOOLEAN DEFAULT FALSE   -- ワーニングを正常扱いするか？
  ) RETURN BOOLEAN;
  
  -- 業務日付取得
  FUNCTION  fn_get_peve_date(
    p_ccn IN VARCHAR2
  ) RETURN DATE;
  
  -- 固定長変換処理
  FUNCTION  fn_text_to_format(
      p_text             IN VARCHAR2                    -- 対象文字
    , p_len              IN NUMBER                      -- 桁数
    , p_dummy            IN CHAR                        -- ダミー文字
  ) RETURN VARCHAR2;
  
  -- 正展開処理用PROCESS_ID取得
  FUNCTION fn_get_seq_nextval
  RETURN VARCHAR2;
  
  -- 共通初期処理
  PROCEDURE pr_call_init(
      p_rec_sys_info     IN OUT rec_sys_info            -- システム共通情報
    , p_ccn              IN     VARCHAR2                -- 会社コード
    , p_batch_date       IN     VARCHAR2                -- バッチ起動年月日
    , p_log_directory    IN     VARCHAR2                -- ログ出力先フォルダ
    , p_program_name     IN     VARCHAR2                -- プログラム名
    , p_job_code         IN     VARCHAR2                -- ジョブコード
    , p_sub_program_name IN     CHAR                    -- 実行中のサブプログラム名
    , p_log_type         IN     VARCHAR2                -- ログ出力タイプ
  );
  
  -- 処理開始ログ出力
  PROCEDURE pr_call_start(
      p_rec_sys_info          IN OUT rec_sys_info       -- システム共通情報
    , p_sub_program_name      IN     VARCHAR2           -- 開始するサブプログラム名
    , p_exe_timestamp         IN OUT TIMESTAMP          -- タイムスタンプ
    , p_peve_date             IN     DATE DEFAULT NULL  -- 業務日付(設定あり：PG開始   設定なし：サブPG開始）
  );
  
  -- 処理終了ログ出力
  PROCEDURE pr_call_end(
      p_rec_sys_info       IN OUT rec_sys_info          -- システム共通情報
    , p_exe_timestamp      IN OUT TIMESTAMP             -- タイムスタンプ
    , p_message_cd         IN     VARCHAR2              -- メッセージコード
    , p_result             IN     VARCHAR2              -- 処理結果
    , p_peve_date          IN     DATE DEFAULT NULL     -- 業務日付(設定あり：PG終了   設定なし：サブPG終了）
    , p_time_output_flg    IN     VARCHAR2 DEFAULT NULL -- 処理時間出力フラグ(Y:処理時間出力 NULL:出力しない)
  );
  
  --  システムエラー処理
  PROCEDURE pr_call_syserr(
      p_rec_sys_info       IN     rec_sys_info          -- システム共通情報
    , p_out_message_cd     OUT    VARCHAR2              -- メッセージコード
    , p_out_result         OUT    VARCHAR2              -- 処理結果
  );
  
  -- パラメタログ出力
  PROCEDURE pr_write_paramlog(
      p_rec_sys_info       IN rec_sys_info              -- システム共通情報
    , p_tbl_input_param    IN tbl_input_param           -- パラメタテーブル
  );
  
  -- パラメタ必須チェック処理
  PROCEDURE pr_chk_param(
      p_rec_sys_info       IN     rec_sys_info          -- システム共通情報
    , p_tbl_input_param    IN OUT tbl_input_param       -- 入力パラメタテーブル
    , p_out_message_cd     OUT    VARCHAR2              -- メッセージコード
    , p_out_result         OUT    VARCHAR2              -- 処理結果
  );
  
  -- メッセージID出力処理
  PROCEDURE pr_write_message(
      p_rec_sys_info      IN   rec_sys_info             -- システム共通情報
    , p_message_cd        IN   VARCHAR2                 -- メッセージID
    , p_add_message       IN   VARCHAR2 DEFAULT NULL    -- メッセージの後に出力する内容
  );
  
  -- フリーメッセージ出力
  PROCEDURE pr_write_free_message(
      p_rec_sys_info      IN   rec_sys_info             -- システム共通情報
    , p_buffer            IN   VARCHAR2                 -- 出力メッセージ
    , p_debug_flg         IN   BOOLEAN DEFAULT NULL     -- デバッグフラグ(省略時は通常のフリーメッセージ)
  );
  
  -- TOPICS連携ファイル出力処理
  PROCEDURE pr_output_text_file(
      p_dir               IN   VARCHAR2                 -- ディレクトリ
    , p_file_name         IN   VARCHAR2                 -- ファイル名
    , p_rec_value         IN   array_bufer_type         -- ファイル出力する1レコード分のテキストデータ
    , p_separator_char    IN   VARCHAR2                 -- 囲い文字(""など) なしの場合はNULL
    , p_break_char        IN   VARCHAR2                 -- 区切り文字
    , p_out_message_cd    OUT  VARCHAR2                 -- メッセージコード
    , p_out_result        OUT  VARCHAR2                 -- 処理結果コード
  );
  
  -- TOPICS連携ファイル削除処理
  PROCEDURE pr_del_text_file(
      p_dir               IN  VARCHAR2                  -- ディレクトリ
    , p_file_name         IN  VARCHAR2                  -- 削除するファイル名
  );
  
  
END C_S9910Q;
/


CREATE OR REPLACE PACKAGE BODY C_S9910Q AS
  
  -- 共通取込
  g_const_char     C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数(30)
  g_const_num      C_S9902Q.tbl_const_num  := C_S9902Q.g_tbl_const_num;    -- 数値型の定数(12,4)
  g_msg_id         C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID
  g_tbl_div_no     C_S9903Q.tbl_div_no     := C_S9903Q.g_tbl_div_no;       -- 区分コード
  g_tbl_div_dtl_no C_S9903Q.tbl_div_dtl_no := C_S9903Q.g_tbl_div_dtl_no;   -- 区分明細コード
  g_tbl_code_key1  C_S9903Q.tbl_code_key1  := C_S9903Q.g_tbl_code_key1;    -- コードキー1
  g_tbl_code_key2  C_S9903Q.tbl_code_key2  := C_S9903Q.g_tbl_code_key2;    -- コードキー2
  
  -- サブプログラム[履歴]
  TYPE tbl_before_run_name IS TABLE OF CHAR(30) INDEX BY PLS_INTEGER;
  g_tbl_before_run_name  tbl_before_run_name;   -- 退避実行中プロシージャ名
  
  -- ログ出力処理
  PROCEDURE pr_write_log(
      p_rec_sys_info       IN   rec_sys_info  -- システム共通情報
    , p_msg_type           IN   VARCHAR2               -- メッセージタイプ
    , p_log_txt            IN   VARCHAR2               -- 出力内容
  );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 処理結果確認
  概要   : 処理結果が正常であるかチェックする
  名前   : fn_is_result_ok
--------------------------------------------------------------------------------
  パラメタ一覧
    p_result         : IN  処理結果
    p_warning_ok_flg : IN  ワーニングを正常扱いするか？
--------------------------------------------------------------------------------
  返り値
    BOOLEAN : TURE:正常  FALSE:正常以外
*******************************************************************************/
FUNCTION fn_is_result_ok(
    p_result          IN VARCHAR2
  , p_warning_ok_flg  IN BOOLEAN DEFAULT FALSE
) RETURN BOOLEAN
IS
  v_is_reslt_bool  BOOLEAN := FALSE;
  v_is_true        BOOLEAN := FALSE;
BEGIN
   
   -- ワーニングの場合は正常扱いの設定結果を返す(指定なしの場合は、FALSE)
  v_is_true := ( p_result = g_const_char('c_result_warning').val );
  IF v_is_true THEN
    RETURN p_warning_ok_flg;
  END IF;
  
  -- 正常であるか比較結果を返す
  RETURN ( p_result = g_const_char('c_result_normal').val );

END fn_is_result_ok;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 業務日付取得
  概要   : 業務日付を取得して返す。
  名前   : fn_get_peve_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
--------------------------------------------------------------------------------
  返り値
    DATE : 業務日付
*******************************************************************************/
FUNCTION fn_get_peve_date(p_ccn IN VARCHAR2) RETURN DATE IS
  v_peve_date           DATE;                       -- 作業用業務日付
  v_change_date_time    VARCHAR2(4);                -- 作業用業務日付切替時刻
  v_dummy_date          DATE;                       -- 日付変数テスト用
BEGIN
  BEGIN
    -- 汎用マスタから業務日付切替時刻を取得（同時に日付変換チェック）
    SELECT x.characters_short1,
      CASE WHEN NVL( x.characters_short2, ' ') = ' '
             THEN  SYSDATE
             ELSE  TO_DATE( x.characters_short2, 'YYYYMMDD')
           END
      INTO v_change_date_time,
           v_dummy_date
      FROM C_X107D x
     WHERE x.ccn       = p_ccn
       AND x.mas_loc   = g_const_char('c_all').val
       AND x.code_key1 = g_tbl_code_key1('c_get_peve_date_key1').val
       AND x.code_key2 = g_tbl_code_key2('c_get_peve_date_key2').val;
    EXCEPTION
      WHEN OTHERS THEN
        -- 業務日付切替時刻が設定されていなかった場合
        -- （存在しなかった場合、または、日付変換で失敗した場合）
        -- デフォルトの業務日付切替時刻を設定
        v_change_date_time := v_peve_date;
  END;
  
  v_peve_date := v_dummy_date;
  
  -- 取得できなかった場合は、システム日付とする(ポカよけ）
  IF v_peve_date IS NULL THEN
    v_peve_date := TRUNC(SYSDATE);
  END IF;
  
  IF TO_CHAR( SYSDATE, 'HH24MI') < v_change_date_time THEN
    -- 業務日付切替時刻前の場合
    -- 業務日付を前日に補正
    v_peve_date := v_peve_date - 1;
  END IF;
  
  -- 時刻を00:00:00に補正
  v_peve_date := TRUNC(v_peve_date);
  
  RETURN v_peve_date;

END fn_get_peve_date;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 固定長変換処理
  概要   : 取得した値を指定した固定長に変換して返す。
  名前   : fn_text_to_format
--------------------------------------------------------------------------------
  パラメタ一覧
    p_text           : IN 対象文字
    p_len            : IN 桁数
    p_dummy          : IN ダミー文字
--------------------------------------------------------------------------------
  返り値
    VARCHAR2 : 固定長に変換した文字列
*******************************************************************************/
FUNCTION fn_text_to_format(
    p_text             IN VARCHAR2
  , p_len              IN NUMBER
  , p_dummy            IN CHAR
) RETURN VARCHAR2
IS
  v_is_over  BOOLEAN        := FALSE;  -- 桁数オーバーフラグ
  v_is_null  BOOLEAN        := FALSE;
  v_buffer   VARCHAR2(1024) := NULL;
BEGIN
  
  -- ■空文字の場合はダミー文字を入れる
  v_is_null := ( p_text IS NULL OR p_text = '' );
  IF v_is_null THEN
    v_buffer := p_dummy;
  ELSE
    v_buffer := p_text;
  END IF;
  
  -- ■桁数チェック
  v_is_over := LENGTHB( v_buffer ) > p_len;
  IF v_is_over THEN
    -- 先頭から桁数分のみ格納
    v_buffer := SUBSTR( v_buffer, 1, p_len);
  END IF;
  
  -- ■指定した文字で桁数分埋める
  IF p_dummy = g_const_char('c_topics_num_blank_string').val THEN
    -- 数値のみ左詰め
    v_buffer := LPAD( v_buffer, p_len, p_dummy);
  ELSE
    -- 数値以外は右詰め
    v_buffer := RPAD( v_buffer, p_len, p_dummy);
  END IF;
  
  RETURN v_buffer;

END fn_text_to_format;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 正展開処理用PROCESS_ID取得
  概要   : 正展開処理用のPROCESS_IDを取得する
  名前   : fn_get_seq_nextval
  戻り値 : S_MLBOMのPROCESS_ID
--------------------------------------------------------------------------------
  パラメタ一覧
     なし
--------------------------------------------------------------------------------
  戻り値
     PROCESS_ID
*******************************************************************************/
FUNCTION fn_get_seq_nextval RETURN VARCHAR2
IS
  v_seq_prefix1 CONSTANT VARCHAR2(1) := 'S';  -- PROCESS_ID接頭語
  v_nextval     VARCHAR2(8) := NULL;
BEGIN

  SELECT  v_seq_prefix1 || TO_CHAR(C_SEQ_S001.nextval, 'FM0000000') INTO v_nextval FROM DUAL;

  RETURN v_nextval;

END fn_get_seq_nextval;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : PG実行時の初期化処理
  概要   : システム共通変数の設定とログファイルが作成されていない場合は、ログファイルを作成する。
  名前   : pr_call_init
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN OUT システム共通情報
    p_ccn              : IN     会社コード
    p_batch_date       : IN     バッチ起動年月日
    p_log_directory    : IN     ログ出力先フォルダ
    p_program_name     : IN     プログラム名
    p_job_code         : IN     ジョブコード
    p_sub_program_name : IN     実行中のサブプログラム名
    p_log_type         : IN     ログ出力タイプ
*******************************************************************************/
PROCEDURE pr_call_init(
    p_rec_sys_info     IN OUT rec_sys_info
  , p_ccn              IN     VARCHAR2
  , p_batch_date       IN     VARCHAR2
  , p_log_directory    IN     VARCHAR2
  , p_program_name     IN     VARCHAR2
  , p_job_code         IN     VARCHAR2
  , p_sub_program_name IN     CHAR
  , p_log_type         IN     VARCHAR2
)IS
BEGIN
    
    -- グローバル変数(退避エリア)の初期化
    g_tbl_before_run_name.DELETE;
    
    -- システム共通情報の設定
    p_rec_sys_info.pg_name            := p_program_name;       -- PG名称
    p_rec_sys_info.pg_start_timestamp := SYSTIMESTAMP;         -- PG開始タイムスタンプ
    p_rec_sys_info.run_name           := p_sub_program_name;   -- 実行中のサブプログラム名
    
    /*********************************************/
    /*  ログ作成パターン                         */
    /*      ①PG起動毎に作成                     */
    /*      ②１日単位で作成                     */
    /*      ③指定がない場合はPG起動毎に作成     */
    /*********************************************/
  CASE  p_log_type
    WHEN g_const_char('c_log_type_pg').val THEN
      C_X9141Q.pr_createlog(   p_ccn
                             , p_log_directory
                             , p_batch_date || '_' || p_program_name || '_' || p_job_code || g_const_char('c_log_ext').val
                             , 'A'
                            );
    WHEN g_const_char('c_log_type_date').val THEN
      C_X9141Q.pr_createlog(   p_ccn
                             , p_log_directory
                             , SUBSTR(p_batch_date, 1, 8) || '_' || p_program_name || '_' || p_job_code || g_const_char('c_log_ext').val
                             , 'A'
                            );
    ELSE
      C_X9141Q.pr_createlog(   p_ccn
                             , p_log_directory
                             , p_batch_date || '_' || p_program_name || '_' || p_job_code || g_const_char('c_log_ext').val
                             , 'A'
                            );
  END CASE;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_init;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 処理開始ログ出力処理
  概要   : 処理開始ログを出力する共通関数
  名前   : pr_call_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info            : IN OUT システム共通情報
    p_sub_program_name        : IN     実行中のサブプログラム名
    p_exe_timestamp           : IN OUT タイムスタンプ
    p_peve_date               : IN     業務日付(設定あり：PG開始   設定なし：サブPG開始）
*******************************************************************************/
PROCEDURE pr_call_start(
    p_rec_sys_info            IN OUT rec_sys_info
  , p_sub_program_name        IN     VARCHAR2
  , p_exe_timestamp           IN OUT TIMESTAMP
  , p_peve_date               IN     DATE DEFAULT NULL
)IS
  v_buffer            VARCHAR2(1024) := NULL;   -- 作業領域
  v_true_flg          BOOLEAN        := FALSE;
BEGIN
  
  g_tbl_before_run_name(g_tbl_before_run_name.COUNT + 1) := p_rec_sys_info.run_name; -- サブPG名を退避
  p_rec_sys_info.run_name  := p_sub_program_name;      -- 現在実行中のサブPG名
  
  -- タイムスタンプの取得
  p_exe_timestamp := SYSTIMESTAMP;
  
  -- PEVE業務日付設定有無の判定
  IF p_peve_date IS NOT NULL THEN
    -- ①PG全体の開始ログ
    pr_write_log( p_rec_sys_info, g_const_char('c_messageid_start').val   , NULL);
    -- ②処理日(PEVE業務日付)
    v_buffer := '【処理日】' || TO_CHAR(p_peve_date, 'YYYY/MM/DD');
    pr_write_log( p_rec_sys_info, g_const_char('c_messageid_freemsg' ).val, v_buffer);
  ELSE
    --サブプログラム開始ログ
    v_buffer :=  ' 【START】' || TRIM(p_sub_program_name);
    v_buffer :=  LPAD(v_buffer, ( LENGTH(v_buffer) + g_tbl_before_run_name.COUNT), '#' );
    pr_write_log( p_rec_sys_info, g_const_char('c_messageid_freemsg' ).val, v_buffer);
  END IF;
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 処理終了ログ出力処理
  概要   : 処理結果の判定、メッセージの出力、終了ログを出力する共通関数
  名前   : pr_call_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN OUT システム共通情報
    p_exe_timestamp    : IN OUT タイムスタンプ
    p_message_cd       : IN     メッセージコード
    p_result           : IN     処理結果
    p_peve_date        : IN     業務日付(設定あり：PG終了   設定なし：サブPG終了）
    p_time_output_flg  : IN     処理時間出力フラグ(Y:処理時間出力 NULL:出力しない)
*******************************************************************************/
PROCEDURE pr_call_end(
    p_rec_sys_info       IN OUT rec_sys_info
  , p_exe_timestamp      IN OUT TIMESTAMP
  , p_message_cd         IN     VARCHAR2
  , p_result             IN     VARCHAR2
  , p_peve_date          IN     DATE DEFAULT NULL
  , p_time_output_flg    IN     VARCHAR2 DEFAULT NULL
)IS
  v_buffer              VARCHAR2(1024) := NULL;       -- 作業領域
  v_timestamp           TIMESTAMP      := NULL;       -- タイムスタンプ
  v_is_true             BOOLEAN        := FALSE;
  v_sys_msg_id          VARCHAR2(5)    := NULL;       -- 最終処理で出力するメッセージID
  -- メインプログラム終了判定（業務日付設定でメインプログラム終了)
  v_is_main_end         BOOLEAN        := ( p_peve_date IS NOT NULL );  
BEGIN
  
  -- ①システムエラー時は、終了ログを出さない。
  v_is_true := ( p_message_cd = g_const_char('c_messageid_syserr').val );
  IF v_is_true THEN 
   RETURN;
  END IF;
  
  -- ②異常終了時
  v_is_true := ( p_result = g_const_char('c_result_error').val );
  IF v_is_true THEN
    -- オラクルのエラーログ
    IF SQLCODE = '0000' THEN
      -- 業務エラーロジックの場合はオラクルのエラーは出さない
      NULL;
    ELSE
      -- システムエラーメッセージ
      /**トレース情報「FALSE」→「TRUE」でPGが実行されたルートか確認できる**/
      /**但し、行数はコメント抜きで表示されるので注意                   **/
      pr_write_free_message(p_rec_sys_info, DBMS_UTILITY.FORMAT_ERROR_BACKTRACE, FALSE);
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, SUBSTR( SQLERRM, 1, 255 ));
    END IF;
    
    -- 異常終了最終処理
    pr_write_message(p_rec_sys_info , p_message_cd);
    pr_write_log(p_rec_sys_info, g_const_char('c_messageid_abort_end').val, NULL);
    RETURN;
  END IF;
  
  -- ③正常 OR ワーニング
  
  -- ■タイムスタンプを取得
  v_timestamp := SYSTIMESTAMP;
  
  --【メインプログラム終了】
  IF v_is_main_end THEN
  
    -- ■PG全体の処理時間出力
    v_buffer  := '【処理時間】' || TO_CHAR( ( SYSTIMESTAMP - p_rec_sys_info.pg_start_timestamp) , 'YYYY-MM-DD HH24:MI:SS.FF6');
    pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
   
    -- ■終了メッセージの出力
    CASE  p_result
      --【正常】
      WHEN  g_const_char('c_result_normal').val THEN
        v_sys_msg_id := g_const_char('c_messageid_normal_end').val;
      --【ワーニング】
      WHEN  g_const_char('c_result_warning').val THEN
        pr_write_message(p_rec_sys_info , p_message_cd);
        v_sys_msg_id := g_const_char('c_messageid_warning_end').val;
      --【その他】  ※ポカよけ（システムエラー扱いとする）
      ELSE  v_sys_msg_id := g_const_char('c_messageid_syserr').val;
    END CASE;
    
    pr_write_log(p_rec_sys_info, v_sys_msg_id, NULL);
    
    -- ■サブプログラム履歴を初期化して終了
    g_tbl_before_run_name.DELETE;
    RETURN;
  END IF;
  
  --【サブプログラム終了】
  -- ■実行時間のログ出力（オプション）
  v_is_true := (  p_time_output_flg = g_const_char('c_out_runtime').val );
  IF v_is_true THEN
     v_buffer := '◆' ||  p_rec_sys_info.run_name || 'の処理時間';
     pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
     v_buffer := '    ' || TO_CHAR( SYSTIMESTAMP - v_timestamp , 'YYYY-MM-DD HH24:MI:SS.FF6');
     pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
  END IF;
  
  -- ■サブプログラム終了ログ
  v_buffer := '   【END】' || TRIM(p_rec_sys_info.run_name);
  v_buffer := LPAD(v_buffer, LENGTH(v_buffer) + g_tbl_before_run_name.COUNT, '#' );
  pr_write_log( p_rec_sys_info, g_const_char('c_messageid_freemsg' ).val, v_buffer);
  
  -- ■退避したサブPG名を戻して終了(最後に退避したサブPG名を戻して履歴から削除)
  p_rec_sys_info.run_name := g_tbl_before_run_name(g_tbl_before_run_name.COUNT);
  g_tbl_before_run_name.DELETE(g_tbl_before_run_name.COUNT);
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_end;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : システムエラー処理
  概要   : システムエラー時に行う共通処理
  名前   : pr_call_syserr
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN     システム共通情報
    p_out_message_cd   : OUT    メッセージコード
    p_out_result       : OUT    処理結果
*******************************************************************************/
PROCEDURE pr_call_syserr(
    p_rec_sys_info       IN     rec_sys_info
  , p_out_message_cd     OUT    VARCHAR2
  , p_out_result         OUT    VARCHAR2
)IS
BEGIN
  
  -- システムエラー情報の設定
  p_out_message_cd := g_const_char( 'c_messageid_syserr' ).val;
  p_out_result     := g_const_char( 'c_result_error' ).val;
  
  -- システムエラーメッセージ
  /**トレース情報「FALSE」→「TRUE」でPGが実行されたルートか確認できる**/
  /**但し、行数はコメント抜きで表示されるので注意                   **/
  pr_write_free_message(p_rec_sys_info, DBMS_UTILITY.FORMAT_ERROR_BACKTRACE, FALSE);
  pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, SUBSTR( SQLERRM, 1, 255 ));
  pr_write_log(p_rec_sys_info, p_out_message_cd, NULL);
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_syserr;


/*******************************************************************************
  タイプ : パラメタ出力
  機能   : パラメタ出力処理
  概要   : パラメタ用のテーブルに書き込まれた内容を出力( 項目名, 値 )
  名前   : pr_write_paramlog
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN システム共通情報
    p_tbl_input_param  : IN パラメタ格納テーブル
*******************************************************************************/
PROCEDURE pr_write_paramlog(
    p_rec_sys_info       IN rec_sys_info
  , p_tbl_input_param    IN tbl_input_param
)IS
  v_buffer            VARCHAR2(1024) := NULL;   -- 作業領域
BEGIN
   
  v_buffer := '*******************【入力パラメタ】*******************';
  pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
  
  FOR i IN p_tbl_input_param.FIRST .. p_tbl_input_param.LAST
  LOOP
    v_buffer := '【' || TO_CHAR(i) || '】' || p_tbl_input_param(i).key || ' : ' || p_tbl_input_param(i).value;
    pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
  END LOOP;
  
  v_buffer := '******************************************************';
  pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_write_paramlog;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : パラメタ必須チェック処理
  概要   : パラメタ用のテーブルに書き込まれた項目に対して、値が設定されているか
           チェックする。
  名前   : pr_chk_param
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN     システム共通情報
    p_tbl_input_param  : IN OUT 入力パラメタテーブル
    p_out_message_cd   : OUT    メッセージコード
    p_out_result       : OUT    処理結果
*******************************************************************************/
PROCEDURE pr_chk_param(
    p_rec_sys_info       IN     rec_sys_info
  , p_tbl_input_param    IN OUT tbl_input_param
  , p_out_message_cd     OUT    VARCHAR2
  , p_out_result         OUT    VARCHAR2
)IS
  v_buffer            VARCHAR2(1024) := NULL;
  v_is_true           BOOLEAN        := FALSE;
  v_is_err            BOOLEAN        := FALSE;
BEGIN
  
  -- ■戻り値の初期値設定
  p_out_message_cd := NULL;
  p_out_result :=  g_const_char('c_result_normal').val;
  
  -- ■パラメタ情報出力
  pr_write_paramlog(p_rec_sys_info, p_tbl_input_param);
  
  -- ■必須項目のブランクチェック
  FOR i IN p_tbl_input_param.FIRST .. p_tbl_input_param.LAST
  LOOP
    IF    ( p_tbl_input_param(i).not_null_flg ) THEN
      v_is_err := ( NVL( p_tbl_input_param(i).value, g_const_char( 'c_glovia_null_string' ).val) = g_const_char( 'c_glovia_null_string' ).val );
      IF v_is_err THEN
         v_buffer := '【必須エラー項目】' || p_tbl_input_param(i).key || ' : ' || p_tbl_input_param(i).value;
         pr_write_log(p_rec_sys_info, g_const_char( 'c_messageid_freemsg' ).val, v_buffer);
         -- エラーの戻り値設定
         p_out_message_cd := g_msg_id('c_msg_id_E0339').val;
         p_out_result     := g_const_char('c_result_error').val;
      END IF;
    END IF;
  END LOOP;
  
  -- ■パラメタ情報を初期化して終了
  p_tbl_input_param.DELETE;
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_chk_param;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : メッセージ出力処理
  概要   : メッセージテーブルに書き込まれたIDを検索してログ出力する。
           ※メッセージがDBから取得できなかった場合でも処理は継続する。
  名前   : pr_write_message
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN システム共通情報
    p_message_cd       : IN メッセージID
    p_add_message      : IN メッセージの後に出力したい文字(指定時のみ出力）
                            表示例：「＊＊＊」が不正です 【 p_add_message 】
*******************************************************************************/
PROCEDURE pr_write_message(
    p_rec_sys_info      IN  rec_sys_info
  , p_message_cd        IN  VARCHAR2
  , p_add_message       IN  VARCHAR2 DEFAULT NULL             -- メッセージの後に出力する内容
)IS
  v_buffer            VARCHAR2(1024);         -- 作業領域
BEGIN
  
  -- 設定されたメッセージIDを検索し、ログ出力する。
  BEGIN
    SELECT mst1.message INTO v_buffer
      FROM c_x108d mst1
     WHERE mst1.message_cd = p_message_cd;
  EXCEPTION
    -- エラーが発生しても処理は中断しない(処理優先)
    WHEN NO_DATA_FOUND THEN
      v_buffer := '■共通処理エラー■ : [ pr_write_message ]';
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, v_buffer);
      v_buffer := '【メッセージ取得エラー】 : メッセージID「' || p_message_cd || '」は、メッセージマスタ[C_X108D]に登録されていません。';
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, v_buffer);
      RETURN;
    WHEN OTHERS THEN
      v_buffer := '■共通処理エラー■ : [ pr_write_message ]';
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, v_buffer);
      v_buffer := '【メッセージ取得エラー】 : メッセージID「' || p_message_cd || '」の取得に失敗しました。';
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, v_buffer);
      pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, SUBSTR( SQLERRM, 1, 255 ));
      RETURN;
  END;
  
  IF p_add_message IS NOT NULL THEN
    v_buffer := v_buffer || ' 【' || p_add_message || '】';
  END IF;
  
  pr_write_log(p_rec_sys_info, p_message_cd, v_buffer);
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_write_message;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : フリーメッセージ出力処理
  概要   : 設定したフリーメッセージを出力する。
  名前   : pr_write_free_message
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN システム共通情報
    p_buffer           : IN フリーメッセージ
    p_debug_flg        : IN デバッグフラグ  TRUE:デバッグ表示 FALSE:表示なし 
                                            省略:フリーメッセージとして表示
*******************************************************************************/
PROCEDURE pr_write_free_message(
    p_rec_sys_info      IN     rec_sys_info
  , p_buffer            IN     VARCHAR2
  , p_debug_flg         IN     BOOLEAN DEFAULT NULL
)IS
BEGIN
  
  IF p_debug_flg THEN
    pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, '** DEBUG ** ' || p_buffer );
  ELSIF p_debug_flg IS NULL THEN
    pr_write_log(p_rec_sys_info, g_const_char('c_messageid_freemsg').val, p_buffer);
  END IF;
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_write_free_message;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ログ出力
  概要   : ログを出力する共通関数
  名前   : pr_write_log
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec_sys_info     : IN     システム共通情報
    p_msg_type         : IN     メッセージタイプ
    p_log_txt          : IN     ログテキスト
*******************************************************************************/
PROCEDURE pr_write_log(
    p_rec_sys_info       IN   rec_sys_info
  , p_msg_type           IN   VARCHAR2
  , p_log_txt            IN   VARCHAR2
)IS
BEGIN
  
  C_X9141Q.pr_writelog( p_rec_sys_info.pg_name, p_rec_sys_info.run_name, p_msg_type, p_log_txt);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_write_log;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイル出力処理
  概要   : 指定した区切り文字で連結し、1レコード分のテキストファイルを追記していく
  名前   : pr_output_text_file
--------------------------------------------------------------------------------
  パラメタ一覧 :
    p_dir             : IN     ディレクトリ
    p_file_name       : IN     ファイル名
    p_rec_value       : IN     テキストファイルに出力するレコード
    p_separator_char  : IN     囲い文字(""など) ※なしの場合はNULL
    p_break_char      : IN     区切り文字       ※なしの場合はNULL
    p_out_message_cd  : OUT    メッセージコード
    p_out_result      : OUT    処理結果コード (正常：0／ワーニング：1／異常：100)
*******************************************************************************/
PROCEDURE pr_output_text_file(
    p_dir                IN  VARCHAR2
  , p_file_name          IN  VARCHAR2
  , p_rec_value          IN  array_bufer_type
  , p_separator_char     IN  VARCHAR2
  , p_break_char         IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
)
IS
  v_file_accsess         UTL_FILE.FILE_TYPE;        -- ファイルアクセスのハンドル定義
  v_buffer               VARCHAR2(30000)  := '';
BEGIN
  
  -- ■ファイルオープン
  v_file_accsess := UTL_FILE.FOPEN( p_dir, p_file_name , 'A');
  
  -- ■連結して１レコード分のデータを作成
  FOR i IN 1 .. p_rec_value.COUNT
  LOOP
                            /**   囲い文字 + 【出力文字】 +  囲い文字 **/
    v_buffer := v_buffer || p_separator_char || p_rec_value(i) || p_separator_char;
    IF i < p_rec_value.COUNT THEN
      -- 区切り文字を追加
      v_buffer :=  v_buffer || p_break_char;
    END IF;
  END LOOP;
  
  -- ■テキストファイル出力
  UTL_FILE.PUT_LINE( v_file_accsess, v_buffer);
  -- ■ファイルクローズ
  UTL_FILE.FCLOSE(v_file_accsess);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
EXCEPTION
  WHEN OTHERS THEN
    -- ファイルを閉じる
    UTL_FILE.FCLOSE(v_file_accsess);
    
    -- 戻り値設定
    p_out_message_cd := g_msg_id('c_msg_id_E0300').val;
    p_out_result     := g_const_char('c_result_error').val;
    
    RETURN;
    
END pr_output_text_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイル削除処理
  概要   : 指定したファイルを削除する(存在しない場合は削除しない）
  名前   : pr_del_text_file
--------------------------------------------------------------------------------
  パラメタ一覧 :
    p_dir             : IN   ディレクトリ
    p_file_name       : IN   削除するファイル名
*******************************************************************************/
PROCEDURE pr_del_text_file(
    p_dir                IN  VARCHAR2
  , p_file_name          IN  VARCHAR2
)
IS
  v_buffer               VARCHAR2(1024) := NULL;
  v_sub_pg_name          CHAR(30)  := 'pr_del_text_file';
  v_exist_flg            BOOLEAN   := FALSE;
  v_file_size            NUMBER(4) := 0;
  v_block_size           NUMBER(4) := 0;
BEGIN
  
  -- ■指定したファイルの存在チェック
  v_buffer := ' 削除条件： ' || p_dir || '/'  || p_file_name;
  C_X9141Q.pr_writelog( 'C_S9910Q', v_sub_pg_name , g_const_char('c_messageid_freemsg' ).val, v_buffer);
  
  UTL_FILE.FGETATTR( p_dir, p_file_name, v_exist_flg ,v_file_size , v_block_size);
  
  -- ■ファイルが存在していたら削除
  IF v_exist_flg THEN
    UTL_FILE.FREMOVE(p_dir, p_file_name); 
    v_buffer := '   削除しました。';
    C_X9141Q.pr_writelog( 'C_S9910Q', v_sub_pg_name , g_const_char('c_messageid_freemsg' ).val, v_buffer);
  ELSE
    v_buffer := '   削除対象ファイルはありませんでした。';
    C_X9141Q.pr_writelog( 'C_S9910Q', v_sub_pg_name , g_const_char('c_messageid_freemsg' ).val, v_buffer);
  END IF;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 原因のエラーログを出力
    v_buffer := '◆ファイル削除に失敗しました◆';
    C_X9141Q.pr_writelog( 'C_S9910Q', v_sub_pg_name , g_const_char('c_messageid_freemsg' ).val, v_buffer);
    v_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_X9141Q.pr_writelog( 'C_S9910Q', v_sub_pg_name , g_const_char('c_messageid_freemsg' ).val, v_buffer);
    
    -- ファイル削除時のエラーは無視させる(処理続行)
    RETURN;
END pr_del_text_file;


END C_S9910Q;
/
show error