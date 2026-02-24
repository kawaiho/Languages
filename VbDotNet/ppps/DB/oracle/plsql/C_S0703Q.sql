CREATE OR REPLACE PACKAGE C_S0703Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 繰返計画保守TKIF登録
  概要   : CSVレコードの作成と繰返計画保守TKIF登録処理の実行
  名前   : C_S0703Q
  履歴   :
    2018-02-23  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- 繰返計画保守TKIF登録(コミットあり)
  PROCEDURE pr_s0703q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_process_id               IN  VARCHAR2      -- プロセスID
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_target_yyyymm            IN  VARCHAR2      -- 取込年月
    , p_mas_loc                  IN  VARCHAR2      -- マスタロケーション
    , p_budget_group             IN  VARCHAR2      -- 予算単位コード
    --, p_out_file                 OUT CLOB          -- 生産計画テキストデータ
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

  -- 繰返計画保守TKIF登録(コミットなし)
  PROCEDURE pr_s0703q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_process_id               IN  VARCHAR2      -- プロセスID
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_target_yyyymm            IN  VARCHAR2      -- 取込年月
    , p_mas_loc                  IN  VARCHAR2      -- マスタロケーション
    , p_budget_group             IN  VARCHAR2      -- 予算単位コード
    --, p_out_file                 OUT CLOB          -- 生産計画テキストデータ
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );


END C_S0703Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0703Q AS

  ------------------------------------
  -- グローバル共通定数定義
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0703Q';             -- PG名称
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0703q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0703q_sub_main';   -- コミットなし
  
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
  c_null_string               CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;   -- 空文字
  c_csv_sprit                 CONSTANT VARCHAR2(30)  := g_const_char('c_csv_sprit_char').val;       -- CSVファイルの区切り文字
  c_csv_separator             CONSTANT VARCHAR2(30)  := g_const_char('c_csv_separator_char').val;   -- 囲い文字("" や '' 未設定の場合はなし)
  
  -- 改行コード
  c_crlf                      CONSTANT VARCHAR2(3)   :=  chr(13) || chr(10);
  
  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_csv_data                  CLOB;  -- CSVデータ
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- 主処理
  PROCEDURE pr_main(
      p_process_id        IN   VARCHAR2           -- プロセスID
    , p_user_id           IN   VARCHAR2           -- ユーザID
    , p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_mas_loc           IN   VARCHAR2           -- マスタロケーション
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    --, p_out_file          OUT  CLOB               -- 生産計画テキストデータ
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  );
  
  -- CSVレコードの作成
  PROCEDURE pr_create_if_data(
      p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );
  
  -- 繰返計画保守TKIF登録の呼出
  PROCEDURE pr_call_c_b101q(
      p_process_id        IN   VARCHAR2           -- プロセスID
    , p_user_id           IN   VARCHAR2           -- ユーザID
    , p_ccn               IN   VARCHAR2           -- 会社コード
    , p_start_date        IN   DATE               -- 処理開始日
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 繰返計画保守TKIF登録
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0703q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code               : IN  ジョブコード
    p_batch_date             : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory          : IN  ログディレクトリ
    p_process_id             : IN  プロセスID
    p_user_id                : IN  ユーザID
    p_ccn                    : IN  会社コード
    p_target_yyyymm          : IN  取込年月
    p_mas_loc                : IN  マスタロケーション
    p_budget_group           : IN  予算単位コード
    --p_out_file               : OUT 生産計画テキストデータ
    p_out_message_cd         : OUT メッセージコード
    p_out_result             : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0703q_main(
    p_job_code                 IN  VARCHAR2
  , p_batch_date               IN  VARCHAR2
  , p_log_directory            IN  VARCHAR2
  , p_process_id               IN  VARCHAR2
  , p_user_id                  IN  VARCHAR2
  , p_ccn                      IN  VARCHAR2
  , p_target_yyyymm            IN  VARCHAR2
  , p_mas_loc                  IN  VARCHAR2
  , p_budget_group             IN  VARCHAR2
  --, p_out_file                 OUT CLOB
  , p_out_message_cd           OUT VARCHAR2
  , p_out_result               OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0703q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_process_id
                      , p_user_id
                      , p_ccn
                      , p_target_yyyymm
                      , p_mas_loc
                      , p_budget_group
                      --, p_out_file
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
END pr_s0703q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 繰返計画保守TKIF登録
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0703q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code               : IN  ジョブコード
    p_batch_date             : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory          : IN  ログディレクトリ
    p_process_id             : IN  プロセスID
    p_user_id                : IN  ユーザID
    p_ccn                    : IN  会社コード
    p_target_yyyymm          : IN  取込年月
    p_mas_loc                : IN  マスタロケーション
    p_budget_group           : IN  予算単位コード
    --p_out_file               : OUT 生産計画テキストデータ
    p_out_message_cd         : OUT メッセージコード
    p_out_result             : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0703q_sub_main(
    p_job_code                 IN  VARCHAR2
  , p_batch_date               IN  VARCHAR2
  , p_log_directory            IN  VARCHAR2
  , p_process_id               IN  VARCHAR2
  , p_user_id                  IN  VARCHAR2
  , p_ccn                      IN  VARCHAR2
  , p_target_yyyymm            IN  VARCHAR2
  , p_mas_loc                  IN  VARCHAR2
  , p_budget_group             IN  VARCHAR2
  --, p_out_file                 OUT CLOB
  , p_out_message_cd           OUT VARCHAR2
  , p_out_result               OUT VARCHAR2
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
  
  g_tbl_input_param(4).key          := 'プロセスID[p_process_id]';
  g_tbl_input_param(4).value        := p_process_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := 'ユーザID[p_user_id]';
  g_tbl_input_param(5).value        := p_user_id;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  g_tbl_input_param(6).key          := '会社コード[p_ccn]';
  g_tbl_input_param(6).value        := p_ccn;
  g_tbl_input_param(6).not_null_flg := TRUE;
  
  g_tbl_input_param(7).key          := '取込年月[p_target_yyyymm]';
  g_tbl_input_param(7).value        := p_target_yyyymm;
  g_tbl_input_param(7).not_null_flg := TRUE;
  
  g_tbl_input_param(8).key          := 'マスタロケーション[p_mas_loc]';
  g_tbl_input_param(8).value        := p_mas_loc;
  g_tbl_input_param(8).not_null_flg := FALSE;
  
  g_tbl_input_param(9).key          := '予算単位コード[p_budget_group]';
  g_tbl_input_param(9).value        := p_budget_group;
  g_tbl_input_param(9).not_null_flg := FALSE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  
  IF v_is_true THEN
     -- 主処理
     pr_main(   p_process_id
              , p_user_id
              , p_ccn
              , p_target_yyyymm
              , p_mas_loc
              , p_budget_group
              --, p_out_file
              , p_out_message_cd
              , p_out_result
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
END pr_s0703q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 繰返計画保守TKIF登録で使用するレコードの作成と実行。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id      : IN  プロセスID
    p_user_id         : IN  ユーザID
    p_ccn             : IN  会社コード
    p_yyyymm          : IN  取込年月
    p_mas_loc         : IN  マスタロケーション
    p_budget_group    : IN  予算単位コード
    --p_out_file        : OUT 生産計画テキストデータ
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_process_id        IN  VARCHAR2
  , p_user_id           IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_yyyymm            IN  VARCHAR2
  , p_mas_loc           IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2
  --, p_out_file          OUT CLOB
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
)
IS
  v_exe_flg            BOOLEAN      := FALSE;
  v_inport_start_date  DATE         := NULL;
  v_budget_group       VARCHAR2(30) := NULL;
  v_mas_loc            VARCHAR2(30) := NULL;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- ■取込開始日の計算
  IF p_yyyymm = TO_CHAR(g_peve_date, 'YYYYMM') THEN
    v_inport_start_date := g_peve_date;
  ELSE
    v_inport_start_date := TO_DATE(p_yyyymm || '01', 'YYYYMMDD');
  END IF;
  
  g_debug_buffer := '【取込開始日】' || TO_CHAR(v_inport_start_date,'YYYY/MM/DD');
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  v_budget_group := TRIM(p_budget_group);
  v_mas_loc      := TRIM(p_mas_loc);
  
  -- ■CSVレコードの作成
  pr_create_if_data(   p_ccn
                     , p_yyyymm
                     , v_budget_group
                     , p_out_message_cd
                     , p_out_result
                     , v_exe_flg
                   );
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  IF DBMS_LOB.GETLENGTH(g_csv_data) > 0 THEN
    -- ■繰返計画保守TKIF登録の呼出
    pr_call_c_b101q(   p_process_id
                     , p_user_id
                     , p_ccn
                     , v_inport_start_date
                     , p_out_message_cd
                     , p_out_result
                     , v_exe_flg
    );
    
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
  END IF;
  
  -- 戻り値D設定
  --p_out_file        := g_csv_data;
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : CSVレコードの作成
  概要   : PROFOURS生産計画IFからCSVレコードを作成する。
  名前   : pr_create_if_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn               IN   VARCHAR2           -- 会社コード
  , p_yyyymm            IN   VARCHAR2           -- 取込年月
  , p_budget_group      IN   VARCHAR2           -- 予算単位コード
  , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
  , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_create_if_data(
    p_ccn               IN   VARCHAR2           -- 会社コード
  , p_yyyymm            IN   VARCHAR2           -- 取込年月
  , p_budget_group      IN   VARCHAR2           -- 予算単位コード
  , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
  , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
)
IS
  -- 取込対象データ取得
  CURSOR cur_profours_plan(
      p_ccn            VARCHAR2    -- 会社コード
    , p_plan_yyyymm    VARCHAR2    -- 年月
    , budget_group     VARCHAR2    -- 予算単位コード
  )
  IS
    SELECT
        ccn                   -- 会社コード
      , budget_group          -- 予算単位コード
      , plan_yyyymm           -- 年月
      , item                  -- 品番
      , revision              -- 版数
      , plan_day_num1         -- 計画数（1日)
      , plan_day_num2         -- 計画数（2日)
      , plan_day_num3         -- 計画数（3日)
      , plan_day_num4         -- 計画数（4日)
      , plan_day_num5         -- 計画数（5日)
      , plan_day_num6         -- 計画数（6日)
      , plan_day_num7         -- 計画数（7日)
      , plan_day_num8         -- 計画数（8日)
      , plan_day_num9         -- 計画数（9日)
      , plan_day_num10        -- 計画数（10日)
      , plan_day_num11        -- 計画数（11日)
      , plan_day_num12        -- 計画数（12日)
      , plan_day_num13        -- 計画数（13日)
      , plan_day_num14        -- 計画数（14日)
      , plan_day_num15        -- 計画数（15日)
      , plan_day_num16        -- 計画数（16日)
      , plan_day_num17        -- 計画数（17日)
      , plan_day_num18        -- 計画数（18日)
      , plan_day_num19        -- 計画数（19日)
      , plan_day_num20        -- 計画数（20日)
      , plan_day_num21        -- 計画数（21日)
      , plan_day_num22        -- 計画数（22日)
      , plan_day_num23        -- 計画数（23日)
      , plan_day_num24        -- 計画数（24日)
      , plan_day_num25        -- 計画数（25日)
      , plan_day_num26        -- 計画数（26日)
      , plan_day_num27        -- 計画数（27日)
      , plan_day_num28        -- 計画数（28日)
      , plan_day_num29        -- 計画数（29日)
      , plan_day_num30        -- 計画数（30日)
      , plan_day_num31        -- 計画数（31日)
      , user_alpha1           -- ユーザ英字１
      , user_alpha2           -- ユーザ英字２
      , user_alpha3           -- ユーザ英字３
      , user_num1             -- ユーザ数字１
      , user_num2             -- ユーザ数字２
      , user_num3             -- ユーザ数字３
      , user_date             -- ユーザ日付
      , user_time             -- ユーザ時間
      , lock_date             -- タイムスタンプ日付
      , lock_time             -- タイムスタンプ時刻
      , insert_dtm            -- データ登録日時
      , insert_program        -- データ登録元プログラム
      , insert_id             -- データ登録元リソース
      , update_dtm            -- データ更新日時
      , update_program        -- データ更新元プログラム
      , update_id             -- データ更新元リソース
    FROM
      c_s502d
    WHERE
          ccn             =  p_ccn         -- 会社コード
      AND plan_yyyymm     =  p_plan_yyyymm
      AND budget_group LIKE  p_budget_group || '%'
    ORDER BY
        budget_group  ASC     -- 予算単位コード
      , item          ASC     -- 品番
      , revision      ASC     -- 版数
  ;
  
  v_create_cnt   PLS_INTEGER     := 0;
  v_wk_buf       VARCHAR2(30000) := NULL;
  v_wk_data      C_B0101Q.csv_type;
  v_dmy_data     C_B0101Q.csv_type;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_create_if_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  g_csv_data := EMPTY_CLOB;
  g_csv_data := CONVERT(g_csv_data,'JA16SJIS');
  
  FOR rec IN cur_profours_plan(   p_ccn
                                , p_yyyymm
                                , p_budget_group
                              )
  LOOP

    
    -- 一度、 C_B0101Qで使用するレコードタイプに合わせて値を設定
    v_wk_data    := v_dmy_data;
    v_create_cnt := v_create_cnt + 1;
    
    -- M換算は数値型(行番号、予算単位コード、品番、版数、年月は文字型）
    v_wk_data.SrcRecNo        := v_create_cnt;             -- 行番号
    v_wk_data.BudgetGroup     := rec.budget_group;         -- 予算単位コード
    v_wk_data.Item            := rec.item;                 -- 品番
    v_wk_data.Revi            := rec.revision;             -- 版数
    v_wk_data.EquivalenModule := 0;                        -- M換算(0固定)
    v_wk_data.RpSched         := rec.plan_yyyymm;          -- 年月
    
    -- 計画数はすべて数値型
    v_wk_data.RpQty1          := rec.plan_day_num1;        -- 計画数（1日)
    v_wk_data.RpQty2          := rec.plan_day_num2;        -- 計画数（2日)
    v_wk_data.RpQty3          := rec.plan_day_num3;        -- 計画数（3日)
    v_wk_data.RpQty4          := rec.plan_day_num4;        -- 計画数（4日)
    v_wk_data.RpQty5          := rec.plan_day_num5;        -- 計画数（5日)
    v_wk_data.RpQty6          := rec.plan_day_num6;        -- 計画数（6日)
    v_wk_data.RpQty7          := rec.plan_day_num7;        -- 計画数（7日)
    v_wk_data.RpQty8          := rec.plan_day_num8;        -- 計画数（8日)
    v_wk_data.RpQty9          := rec.plan_day_num9;        -- 計画数（9日)
    v_wk_data.RpQty10         := rec.plan_day_num10;       -- 計画数（10日)
    v_wk_data.RpQty11         := rec.plan_day_num11;       -- 計画数（11日)
    v_wk_data.RpQty12         := rec.plan_day_num12;       -- 計画数（12日)
    v_wk_data.RpQty13         := rec.plan_day_num13;       -- 計画数（13日)
    v_wk_data.RpQty14         := rec.plan_day_num14;       -- 計画数（14日)
    v_wk_data.RpQty15         := rec.plan_day_num15;       -- 計画数（15日)
    v_wk_data.RpQty16         := rec.plan_day_num16;       -- 計画数（16日)
    v_wk_data.RpQty17         := rec.plan_day_num17;       -- 計画数（17日)
    v_wk_data.RpQty18         := rec.plan_day_num18;       -- 計画数（18日)
    v_wk_data.RpQty19         := rec.plan_day_num19;       -- 計画数（19日)
    v_wk_data.RpQty20         := rec.plan_day_num20;       -- 計画数（20日)
    v_wk_data.RpQty21         := rec.plan_day_num21;       -- 計画数（21日)
    v_wk_data.RpQty22         := rec.plan_day_num22;       -- 計画数（22日)
    v_wk_data.RpQty23         := rec.plan_day_num23;       -- 計画数（23日)
    v_wk_data.RpQty24         := rec.plan_day_num24;       -- 計画数（24日)
    v_wk_data.RpQty25         := rec.plan_day_num25;       -- 計画数（25日)
    v_wk_data.RpQty26         := rec.plan_day_num26;       -- 計画数（26日)
    v_wk_data.RpQty27         := rec.plan_day_num27;       -- 計画数（27日)
    v_wk_data.RpQty28         := rec.plan_day_num28;       -- 計画数（28日)
    v_wk_data.RpQty29         := rec.plan_day_num29;       -- 計画数（29日)
    v_wk_data.RpQty30         := rec.plan_day_num30;       -- 計画数（30日)
    v_wk_data.RpQty31         := rec.plan_day_num31;       -- 計画数（31日)
    v_wk_data.RpQtySum        :=   rec.plan_day_num1
                                 + rec.plan_day_num2
                                 + rec.plan_day_num3
                                 + rec.plan_day_num4
                                 + rec.plan_day_num5
                                 + rec.plan_day_num6
                                 + rec.plan_day_num7
                                 + rec.plan_day_num8
                                 + rec.plan_day_num9
                                 + rec.plan_day_num10
                                 + rec.plan_day_num11
                                 + rec.plan_day_num12
                                 + rec.plan_day_num13
                                 + rec.plan_day_num14
                                 + rec.plan_day_num15
                                 + rec.plan_day_num16
                                 + rec.plan_day_num17
                                 + rec.plan_day_num18
                                 + rec.plan_day_num19
                                 + rec.plan_day_num20
                                 + rec.plan_day_num21
                                 + rec.plan_day_num22
                                 + rec.plan_day_num23
                                 + rec.plan_day_num24
                                 + rec.plan_day_num25
                                 + rec.plan_day_num26
                                 + rec.plan_day_num27
                                 + rec.plan_day_num28
                                 + rec.plan_day_num29
                                 + rec.plan_day_num30
                                 + rec.plan_day_num31;
    
    -- 値を区切り文字で連結してCSVファイルを作成
    -- 囲い文字 + 値 + 囲い文字 + 区切り文字
    v_wk_buf :=    c_csv_separator || TRIM(v_wk_data.SrcRecNo)           || c_csv_separator || c_csv_sprit
                || c_csv_separator || TRIM(v_wk_data.BudgetGroup)        || c_csv_separator || c_csv_sprit
                || c_csv_separator || TRIM(v_wk_data.Item)               || c_csv_separator || c_csv_sprit
                || c_csv_separator || TRIM(v_wk_data.Revi)               || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.EquivalenModule) || c_csv_separator || c_csv_sprit
                || c_csv_separator || TRIM(v_wk_data.RpSched)            || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty1)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty2)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty3)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty4)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty5)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty6)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty7)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty8)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty9)          || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty10)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty11)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty12)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty13)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty14)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty15)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty16)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty17)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty18)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty19)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty20)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty21)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty22)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty23)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty24)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty25)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty26)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty27)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty28)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty29)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty30)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQty31)         || c_csv_separator || c_csv_sprit
                || c_csv_separator || TO_CHAR(v_wk_data.RpQtySum)        || c_csv_separator;
    
    DBMS_LOB.WRITEAPPEND( g_csv_data, LENGTH(v_wk_buf),v_wk_buf);
    DBMS_LOB.WRITEAPPEND( g_csv_data, LENGTH(c_crlf), c_crlf);
    v_wk_buf     := NULL;
    
  END LOOP;
  
  g_debug_buffer := '  ■CSVファイル作成件数：' || TO_CHAR(v_create_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '         ファイルサイズ：' || TO_CHAR(DBMS_LOB.GETLENGTH(g_csv_data));
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'かんばん生産計画のCSVデータ作成に失敗しました。';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RAISE;
END pr_create_if_data;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 繰返計画保守TKIF登録の呼出
  概要   : 繰返計画保守TKIF登録を呼出する
  名前   : pr_call_c_b101q
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id      : IN   プロセスID
    p_user_id         : IN   ユーザID
    p_ccn             : IN   会社コード
    p_start_date      : IN   処理開始日
    p_out_message_cd  : OUT  メッセージコード
    p_out_result      : OUT  処理結果コード
    p_out_exe_flg     : OUT  処理継続フラグ
*******************************************************************************/
PROCEDURE pr_call_c_b101q(
    p_process_id        IN   VARCHAR2
  , p_user_id           IN   VARCHAR2
  , p_ccn               IN   VARCHAR2
  , p_start_date        IN   DATE
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  -- 調整日
  v_switch_date  DATE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_call_c_b101q', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 調整日 = 取込開始日当月の１日
  v_switch_date := TO_DATE(TO_CHAR(p_start_date,'YYYYMM') || '01', 'YYYYMMDD');
  
  C_B0101Q.pr_set_v601d(   p_process_id
                         , p_ccn
                         , g_csv_data
                         , '0'
                         , v_switch_date -- 調整日
                         , p_start_date  -- 取込開始日
                         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
                         , c_program_name
                         , p_user_id
                       );
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- システムエラー
    g_debug_buffer := '■生産計画取込処理のバッチで異常終了しました';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '    プロセスID：' || p_process_id;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '      ユーザID：' || p_user_id;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '    会社コード：' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '    取込開始日：' || TO_CHAR(p_start_date,'YYYY/MM/DD');
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RAISE;
END pr_call_c_b101q;


END C_S0703Q;
/

show error

