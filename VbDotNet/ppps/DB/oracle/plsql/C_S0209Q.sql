CREATE OR REPLACE PACKAGE C_S0209Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 手配マスタ未設定データ作成バッチ
  概要   : 生産計画の生産品番を正展開し、展開した部材の手配マスタの未設定データを
           手配マスタ累積ワークに出力する。
  名前   : C_S0209Q
  履歴   :
    2017-12-18  FJ)M.HATTORI      新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- 手配マスタ未設定データ作成バッチ(コミットあり)
  PROCEDURE pr_s0209q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_mas_loc                  IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group             IN  VARCHAR2                   -- 予算単位
    , p_process_id               IN  VARCHAR2                   -- プロセスID
    , p_message_cd               OUT VARCHAR2                   -- メッセージコード
    , p_result                   OUT VARCHAR2                   -- 処理結果コード
  );


  -- 手配マスタ未設定データ作成バッチ(コミットなし)
  PROCEDURE pr_s0209q_sub_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_mas_loc                  IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group             IN  VARCHAR2                   -- 予算単位
    , p_process_id               IN  VARCHAR2                   -- プロセスID
    , p_message_cd               OUT VARCHAR2                   -- メッセージコード
    , p_result                   OUT VARCHAR2                   -- 処理結果コード
  );


END C_S0209Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0209Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0209Q';             -- PG名称

  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0209q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0209q_sub_main';   -- コミットなし
 
 
  ----------------------------
  -- グローバル変数定義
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
  /**/ g_exe_user_id               c_s304d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/

  ------------------------------------
  -- グローバル定数定義 （個別)
  -----------------------------------
  -- その他固定値
  c_rc_code_r                 CONSTANT VARCHAR2(1)   := g_const_char('c_rc_code_r').val;           -- RCコード(R)
  
  -- 区分マスタ
  c_kbn_target_zone           CONSTANT VARCHAR2(30)  := g_tbl_div_no('c_div_target_zone').val;     -- コードキー１(かんばん発注対象ゾーン)
  c_kbn_budget_recv           CONSTANT VARCHAR2(30)  := g_tbl_div_no('c_div_budget_recv').val;     -- 予算単位-受入紐付け
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_job_code         IN  VARCHAR2                   -- ジョブコード
    , p_batch_date       IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory    IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id          IN  VARCHAR2                   -- ユーザID
    , p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_mas_loc          IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group     IN  VARCHAR2                   -- 予算単位
    , p_process_id       IN  VARCHAR2                   -- プロセスID
    , p_message_cd       OUT VARCHAR2                   -- メッセージコード
    , p_result           OUT VARCHAR2                   -- 処理結果コード
  );
  
  -- 手配マスタ未設定データ作成メイン処理
  PROCEDURE pr_main_proc(
      p_job_code         IN  VARCHAR2                   -- ジョブコード
    , p_batch_date       IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory    IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id          IN  VARCHAR2                   -- ユーザID
    , p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_mas_loc          IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group     IN  VARCHAR2                   -- 予算単位
    , p_process_id       IN  VARCHAR2                   -- プロセスID
    , p_target_date      IN  DATE                       -- 生産日(FROM)
    , p_message_cd       OUT VARCHAR2                   -- メッセージコード
    , p_result           OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN
  );
  
  -- 手配マスタ累積ワーク登録
  PROCEDURE pr_insert_c_s304d(
      p_process_id         IN  VARCHAR2                 -- プロセスID
    , p_parent_item        IN  VARCHAR2                 -- 親品目
    , p_parent_revision    IN  VARCHAR2                 -- 親版数
    , p_mas_loc            IN  VARCHAR2                 -- マスタロケーション
    , p_message_cd         OUT VARCHAR2                 -- メッセージコード
    , p_result             OUT VARCHAR2                 -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                  -- 処理継続フラグ
  );
  
  -- 手配マスタワーク削除
  PROCEDURE pr_delete_c0301d(
      p_process_id         IN     c_s301d.process_id%TYPE    -- IN  プロセスID
    , p_message_cd         OUT VARCHAR2                      -- メッセージコード
    , p_result             OUT VARCHAR2                      -- 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                       -- 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ未設定データ作成
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0209q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_mas_loc                 : IN  マスタロケーション
    p_budget_group            : IN  予算単位
    p_process_id              : IN  プロセスID
    p_message_cd          : OUT メッセージコード
    p_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0209q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_mas_loc                  IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group             IN  VARCHAR2                   -- 予算単位
    , p_process_id               IN  VARCHAR2                   -- プロセスID
    , p_message_cd               OUT VARCHAR2                   -- メッセージコード
    , p_result                   OUT VARCHAR2                   -- 処理結果コード
) 
IS
  v_is_true    BOOLEAN := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0209q_sub_main(    p_job_code
                       , p_batch_date
                       , p_log_directory
                       , p_user_id
                       , p_ccn
                       , p_mas_loc
                       , p_budget_group
                       , p_process_id
                       , p_message_cd
                       , p_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_result);
  IF NOT v_is_true THEN  ROLLBACK;
                   ELSE  COMMIT;
  END IF;
  
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0209q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ未設定データ作成
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0209q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_mas_loc                 : IN  マスタロケーション
    p_budget_group            : IN  予算単位
    p_process_id              : IN  プロセスID
    p_message_cd          : OUT メッセージコード
    p_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0209q_sub_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_mas_loc                  IN  VARCHAR2                   -- マスタロケーション
    , p_budget_group             IN  VARCHAR2                   -- 予算単位
    , p_process_id               IN  VARCHAR2                   -- プロセスID
    , p_message_cd               OUT VARCHAR2                   -- メッセージコード
    , p_result                   OUT VARCHAR2                   -- 処理結果コード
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
  /**/  C_S9910Q.pr_call_init( g_sys_info, p_ccn, p_batch_date, p_log_directory, c_program_name, p_job_code, g_sub_program_name, g_const_char('c_log_type_date').val);
  /**/  C_S9910Q.pr_call_start( g_sys_info, c_call_procedure_sub_name, g_exe_timestamp, g_peve_date);
  /********************************************/
  

  -- パラメタ追加
  g_tbl_input_param(1).key          := 'ジョブコード  [p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日 [p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ [p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;
  
  g_tbl_input_param(4).key          := 'ユーザID  [p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード [p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  g_tbl_input_param(6).key          := 'マスタロケーション[p_mas_loc]';
  g_tbl_input_param(6).value        := p_mas_loc;
  g_tbl_input_param(6).not_null_flg := FALSE;
  
  g_tbl_input_param(7).key          := '予算単位   [p_budget_group]';
  g_tbl_input_param(7).value        := p_budget_group;
  g_tbl_input_param(7).not_null_flg := FALSE;
  
  g_tbl_input_param(8).key          := 'プロセスID    [p_process_id]';
  g_tbl_input_param(8).value        := p_process_id;
  g_tbl_input_param(8).not_null_flg := TRUE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_message_cd, p_result);
  
  -- パラメタ必須チェックがOKならmain処理をする
  v_is_true := C_S9910Q.fn_is_result_ok(p_result);
  IF  v_is_true THEN
    -- 主処理
    pr_main(
              p_job_code           -- ジョブコード
            , p_batch_date         -- バッチ起動年月日(YYYYMMMDDHH24MISS)
            , p_log_directory      -- ログディレクトリ
            , p_user_id            -- ユーザID
            , p_ccn                -- 会社コード
            , TRIM(p_mas_loc)      -- マスタロケーション
            , TRIM(p_budget_group) -- 予算単位
            , p_process_id         -- プロセスID
            , p_message_cd         -- メッセージコード
            , p_result             -- 処理結果コード
           );
  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result, g_peve_date);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_message_cd, p_result);
    RETURN;
END pr_s0209q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 生産計画から指定した予算単位の親品番を取得し、
           手配マスタWORK作成を実施し、結果を手配マスタ累積ワークに登録する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_mas_loc                 : IN  マスタロケーション
    p_budget_group            : IN  予算単位
    p_process_id              : IN  プロセスID
    p_message_cd          : OUT メッセージコード
    p_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_job_code         IN  VARCHAR2                   -- ジョブコード
  , p_batch_date       IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
  , p_log_directory    IN  VARCHAR2                   -- ログディレクトリ
  , p_user_id          IN  VARCHAR2                   -- ユーザID
  , p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_mas_loc          IN  VARCHAR2                   -- マスタロケーション
  , p_budget_group     IN  VARCHAR2                   -- 予算単位
  , p_process_id       IN  VARCHAR2                   -- プロセスID
  , p_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_result       OUT VARCHAR2                   -- 処理結果コード
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_rp_date       rp_sched.rp_date%TYPE := NULL;   -- 生産計画取得対象日付
BEGIN

  -- 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- ■作成初期処理
  -- 生産計画取得対象日付 = 業務日付の１日
  v_rp_date := trunc(g_peve_date,'MM');
  --TODO 
  --v_rp_date := to_date(20170801,'YYYYMMDD');
  
  -- ■作成メイン処理
  pr_main_proc(
                p_job_code         -- ジョブコード
              , p_batch_date       -- バッチ起動年月日(YYYYMMMDDHH24MISS)
              , p_log_directory    -- ログディレクトリ
              , p_user_id          -- ユーザID
              , p_ccn              -- 会社コード
              , p_mas_loc          -- マスタロケーション
              , p_budget_group     -- 予算単位
              , p_process_id       -- プロセスID
              , v_rp_date          -- 生産日(FROM)
              , p_message_cd       -- OUT メッセージコード
              , p_result           -- OUT 処理結果コード
              , v_exe_flg          -- 処理実行フラグ
              );
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ未設定データ作成メイン処理
  概要   : 手配マスタ累積ワークを作成して保存する
  名前   : pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_budget_group            : IN  予算単位
    p_mas_loc                 : IN  マスタロケーション
    p_process_id              : IN  プロセスID
    p_message_cd          : OUT メッセージコード
    p_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main_proc(
    p_job_code         IN  VARCHAR2                   -- ジョブコード
  , p_batch_date       IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
  , p_log_directory    IN  VARCHAR2                   -- ログディレクトリ
  , p_user_id          IN  VARCHAR2                   -- ユーザID
  , p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_mas_loc          IN  VARCHAR2                   -- マスタロケーション
  , p_budget_group     IN  VARCHAR2                   -- 予算単位
  , p_process_id       IN  VARCHAR2                   -- プロセスID
  , p_target_date      IN  DATE                       -- 生産日(FROM)
  , p_message_cd       OUT VARCHAR2                   -- メッセージコード
  , p_result           OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN
)
IS
  -- 変数
  
  v_exe_flg       BOOLEAN   := FALSE;    -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_count         NUMBER(5) := 0;        -- 対象品番件数カウンタ
  
  --------------
  -- カーソル --
  --------------
  -- かんばん発注品対象となる品目を取得するカーソル
  CURSOR cur_kanban_item(
      p_ccn            c_a105d.ccn%TYPE           -- 会社コード
    , p_mas_loc        rp_sched.mas_loc%TYPE      -- マスタロケーション
    , p_budget_group   c_x113d.budget_group%TYPE  -- 予算単位コード
    , p_target_date    rp_sched.rp_date%TYPE      -- 生産日(FROM)
  )
  IS
    SELECT DISTINCT
        rp.item                           -- 品目
      , rp.revision                       -- 版数
      , rp.mas_loc                        -- マスタロケーション
      , rp.user_alpha1   AS budget_group  -- 予算単位
      , kbn2.free_alpha3 AS recv          -- 受入
    FROM
      rp_sched  rp                -- [生産計画]
      INNER JOIN  c_a105d  mst1   -- [外付品目マスタ]
       ON  mst1.ccn             = rp.ccn                             -- 会社コード
      AND  mst1.item            = rp.item                            -- 品目
      AND  mst1.revision        = rp.revision                        -- 版数
      INNER JOIN  c_a120d  kbn1   -- [区分明細マスタ]対象ゾーンの絞り込み
        ON  kbn1.ccn            = mst1.ccn                           -- 会社コード
       AND  kbn1.div_no         = c_kbn_target_zone                  -- 区分コード
       AND  kbn1.free_alpha1    = SUBSTR( mst1.user_alpha1, 1, 4 )   -- ゾーンコード
      INNER JOIN  c_a120d  kbn2   -- [区分明細マスタ]受入の特定
        ON  kbn2.ccn            = mst1.ccn                           -- 会社コード
       AND  kbn2.div_no         = c_kbn_budget_recv                  -- 区分コード
       AND  kbn2.free_alpha2    =  rp.user_alpha1                    -- 予算単位
     WHERE  rp.ccn              = p_ccn                              -- 会社コード
       AND  rp.mas_loc      LIKE p_mas_loc      || '%'               -- マスタロケーション
       AND  rp.user_alpha1  LIKE p_budget_group || '%'               -- 予算単位コード
       AND  rp.rp_date        >= p_target_date                       -- 計画日
       AND  rp.rp_rc_code      = c_rc_code_r                         -- RCコード(R固定)
     ORDER BY
         rp.mas_loc
       , rp.user_alpha1
       , kbn2.free_alpha3
       , rp.item
       , rp.revision
 ;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main_proc', g_exe_timestamp);
  p_out_exe_flg := FALSE;

    g_debug_buffer := '  ■Deb：' || 
                        'p_ccn['              || p_ccn             || ']' ||
                        'mas_loc['            || p_mas_loc         || ']' ||
                        'budget_group['       || p_budget_group    || ']' ||
                        'p_target_date['      || to_char(p_target_date,'YYYYMMDD') || ']' ||
                        'c_rc_code_r['        || c_rc_code_r       || ']' ||
                        'c_kbn_target_zone['  || c_kbn_target_zone || ']' ||
                        'c_kbn_budget_recv['  || c_kbn_budget_recv || ']'
                        ;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  
  -- ■ 生産計画から指定された予算単位に該当する品番を取得する
  FOR rec IN cur_kanban_item(
      p_ccn                  -- 会社コード
    , p_mas_loc              -- マスタロケーション
    , p_budget_group         -- 予算単位コード
    , p_target_date          -- 生産日(FROM)
    )
  LOOP
    
    g_debug_buffer := '  ■Deb：p_process_id[' || p_process_id     ||
                              ']p_ccn['        || p_ccn            ||
                              ']item['         || rec.item         ||
                              ']revision['     || rec.revision     ||
                              ']g_peve_date['  || TO_CHAR(g_peve_date, 'YYYY/MM/DD')      ||
                              ']mas_loc['      || rec.mas_loc      ||
                              ']budget_group[' || rec.budget_group ||
                              ']recv['         || rec.recv         ||
                              ']p_user_id['    || p_user_id        ||
                              ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    BEGIN
      -- ■ 手配マスタワーク作成(コミットなし)を実行する
      C_S0101Q.pr_sub_main(
                             p_process_id
                           , p_ccn
                           , rec.item           -- 品目
                           , rec.revision       -- 版数
                           , g_peve_date        -- 業務日付
                           , rec.mas_loc        -- マスタロケーション
                           , rec.budget_group   -- 予算単位
                           , rec.recv           -- 受入
                           , p_user_id
                         );
    EXCEPTION
      WHEN OTHERS THEN
        -- 戻り値を設定して処理を終了
        p_message_cd := g_msg_id('c_msg_id_E0301').val;
        p_result     := g_const_char('c_result_error').val;
        RETURN;
    END;
    
    -- ■手配マスタワーク読み出し～手配マスタ累積ワーク書き出し(マージ追加)
    pr_insert_c_s304d( p_process_id, rec.item, rec.revision, rec.mas_loc, p_message_cd, p_result, v_exe_flg);
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
    
    -- 対象品番件数カウント
    v_count := v_count + 1;
    
  END LOOP;
  
  -- 処理件数を出力
  g_buffer := '  ■生産計画[RP_SCHED] 対象親品番件数：' || TO_CHAR(v_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  IF v_count > 0 THEN
    -- ■ 手配マスタワーク削除
    pr_delete_c0301d(p_process_id, p_message_cd, p_result, v_exe_flg);
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
  
    -- 正常終了
    p_message_cd := NULL;
    p_result     := g_const_char('c_result_normal').val;
    
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
    p_out_exe_flg := TRUE;

  ELSE
    -- 警告終了
    p_message_cd := g_msg_id('c_msg_id_W0003').val;
    p_result     := g_const_char('c_result_warning').val;
    RETURN;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main_proc;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ累積ワーク追加
  概要   : 手配マスタワークを手配マスタ累積ワークに追加する。
  名前   : pr_insert_c_s304d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id       : IN  プロセスID
    p_parent_item      : IN  親品目
    p_parent_revision  : IN  親版数
    p_mas_loc          : IN  マスタロケーション
    p_message_cd       : OUT メッセージコード
    p_result           : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_c_s304d(
    p_process_id         IN  VARCHAR2    -- プロセスID
  , p_parent_item        IN  VARCHAR2    -- 親品目
  , p_parent_revision    IN  VARCHAR2    -- 親版数
  , p_mas_loc            IN  VARCHAR2    -- マスタロケーション
  , p_message_cd         OUT VARCHAR2    -- メッセージコード
  , p_result             OUT VARCHAR2    -- 処理結果コード
  , p_out_exe_flg        OUT BOOLEAN     -- 処理継続フラグ
)
IS
  v_insert_count NUMBER(5) := 0;     -- 挿入件数

BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_c_s304d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- かんばん手配品部品必要数結果テーブルから計算期間に該当する必要数を取得する。
  INSERT INTO c_s304d
  (
      c_s304d.process_id
    , c_s304d.ccn 
    , c_s304d.vendor 
    , c_s304d.ven_loc
    , c_s304d.factory_div
    , c_s304d.recv
    , c_s304d.ship_loc
    , c_s304d.parent_item
    , c_s304d.parent_revision
    , c_s304d.item
    , c_s304d.revision
    , c_s304d.effbeg_date
    , c_s304d.effend_date
    , c_s304d.order_type
    , c_s304d.safe_fact
    , c_s304d.ruibetsu
    , c_s304d.tmc_unif_num
    , c_s304d.unif_num
    , c_s304d.item_name
    , c_s304d.acm_qty
    , c_s304d.box_type
    , c_s304d.box_capacity
    , c_s304d.payee
    , c_s304d.payee_factory_div
    , c_s304d.delv
    , c_s304d.delv_factory_div
    , c_s304d.address
    , c_s304d.deliv_course
    , c_s304d.topics_cust_supplied
    , c_s304d.delv_type
    , c_s304d.kan_adj_div
    , c_s304d.cut_flg
    , c_s304d.budget_group
    , c_s304d.ment_div
    , c_s304d.link_date
    , c_s304d.mas_loc
    , c_s304d.bom_key
    , c_s304d.ref_budget_grup
    , c_s304d.notset_flg
    , c_s304d.user_alpha1
    , c_s304d.user_alpha2
    , c_s304d.user_alpha3
    , c_s304d.user_num1
    , c_s304d.user_num2
    , c_s304d.user_num3
    , c_s304d.user_date
    , c_s304d.user_time
    , c_s304d.lock_date
    , c_s304d.lock_time
    , c_s304d.insert_dtm
    , c_s304d.insert_program
    , c_s304d.insert_id
    , c_s304d.update_dtm
    , c_s304d.update_program
    , c_s304d.update_id
  )
    SELECT
      c_s301d.process_id
    , c_s301d.ccn 
    , c_s301d.vendor 
    , c_s301d.ven_loc
    , c_s301d.factory_div
    , c_s301d.recv
    , c_s301d.ship_loc
    , p_parent_item
    , p_parent_revision
    , c_s301d.item
    , c_s301d.revision
    , c_s301d.effbeg_date
    , c_s301d.effend_date
    , c_s301d.order_type
    , c_s301d.safe_fact
    , c_s301d.ruibetsu
    , c_s301d.tmc_unif_num
    , c_s301d.unif_num
    , c_s301d.item_name
    , c_s301d.acm_qty
    , c_s301d.box_type
    , c_s301d.box_capacity
    , c_s301d.payee
    , c_s301d.payee_factory_div
    , c_s301d.delv
    , c_s301d.delv_factory_div
    , c_s301d.address
    , c_s301d.deliv_course
    , c_s301d.topics_cust_supplied
    , c_s301d.delv_type
    , c_s301d.kan_adj_div
    , c_s301d.cut_flg
    , c_s301d.budget_group
    , c_s301d.ment_div
    , c_s301d.link_date
    , p_mas_loc
    , c_s301d.bom_key
    , c_s301d.ref_budget_grup
    , c_s301d.notset_flg
    , c_s301d.user_alpha1
    , c_s301d.user_alpha2
    , c_s301d.user_alpha3
    , c_s301d.user_num1
    , c_s301d.user_num2
    , c_s301d.user_num3
    , c_s301d.user_date
    , c_s301d.user_time
    , TRUNC(SYSDATE)
    , TO_CHAR(SYSDATE , 'HH24MISS') 
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , c_program_name
    , g_exe_user_id
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , c_program_name
    , g_exe_user_id
    FROM c_s301d
    WHERE PROCESS_ID = p_process_id
  ;
  
  v_insert_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■手配マスタ累積ワーク[C_S304D]  登録件数：' || TO_CHAR(v_insert_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_message_cd := NULL;
  p_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
  
  RETURN;

EXCEPTION
   WHEN NO_DATA_FOUND THEN
      -- 対象データなしの場合 正常終了を返す
      g_buffer := '  ■手配マスタ累積ワーク[C_S304D]  登録件数：0';
      C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
      p_out_exe_flg := TRUE;
      C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
      RETURN;
  WHEN OTHERS THEN
    -- ログ出力
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    -- 異常終了
    p_message_cd := g_msg_id('c_msg_id_E0347').val;
    p_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_insert_c_s304d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタワーク削除
  概要   :  [手配マスタワーク]から 今回のワーク作成結果を削除
  名前   : pr_delete_c0301d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_process_id       : IN  プロセスID
    p_message_cd       : OUT メッセージコード
    p_result           : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_delete_c0301d(
    p_process_id         IN  c_s301d.process_id%TYPE    -- IN  プロセスID
  , p_message_cd         OUT VARCHAR2                -- メッセージコード
  , p_result             OUT VARCHAR2                -- 処理結果コード
  , p_out_exe_flg        OUT BOOLEAN                 -- 処理継続フラグ
)
IS
  v_delete_count NUMBER(5) := 0;     -- 削除件数
BEGIN  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_delete_c0301d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- [かんばん設定枚数] 計算範囲の既存データ削除
  DELETE
  FROM    c_s301d
  WHERE   process_id = p_process_id  -- プロセスID
  ;
  
  v_delete_count := SQL%ROWCOUNT;    -- 削除件数
  
  -- 処理件数を出力
  g_buffer := '  ■手配マスタワーク[C_S301D]  削除件数：' || TO_CHAR(v_delete_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);

  
  -- 正常終了
  p_message_cd := NULL;
  p_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
  
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 削除対象データなしの場合 正常終了を返す
    g_buffer := '  ■手配マスタワーク[C_S301D]  削除件数：0';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_message_cd, p_result);
    RETURN;
  WHEN OTHERS THEN
    -- 異常終了
    -- ORACLEエラーログ出力
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);

    p_message_cd := g_msg_id('c_msg_id_E0395').val;
    p_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_delete_c0301d;



END C_S0209Q;
/

show error
