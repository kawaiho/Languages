CREATE OR REPLACE PACKAGE C_S0702Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産計画PROFOURS取込処理
  概要   : PROFOURSの生産計画を取込する
  名前   : C_S0702Q
  履歴   :
    2018-02-07  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- 生産計画PROFOURS取込処理(コミットあり)
  PROCEDURE pr_s0702q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_target_yyyymm            IN  VARCHAR2      -- 取込年月
    , p_mas_loc                  IN  VARCHAR2      -- マスタロケーション
    , p_budget_group             IN  VARCHAR2      -- 予算単位コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

  -- 生産計画PROFOURS取込処理(コミットなし)
  PROCEDURE pr_s0702q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_target_yyyymm            IN  VARCHAR2      -- 取込年月
    , p_mas_loc                  IN  VARCHAR2      -- マスタロケーション
    , p_budget_group             IN  VARCHAR2      -- 予算単位コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );


END C_S0702Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0702Q AS

  ------------------------------------
  -- グローバル共通定数定義
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0702Q';             -- PG名称
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0702q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0702q_sub_main';   -- コミットなし
  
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
  c_kbn_target_zone           CONSTANT VARCHAR2(30)  := g_tbl_div_no('c_div_target_zone').val;      -- コードキー１(かんばん発注対象ゾーン)
  
  TYPE tbl_plan_if_type IS TABLE OF c_s502d%ROWTYPE INDEX BY BINARY_INTEGER;
  
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- 主処理
  PROCEDURE pr_main(
      p_user_id           IN   VARCHAR2           -- ユーザID
    , p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_mas_loc           IN   VARCHAR2           -- マスタロケーション
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  );
  
  -- PROFOURS生産計画IF初期化
  PROCEDURE pr_profours_if_init(
      p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_start_date        IN   DATE               -- 取込開始日
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );
  
  
  -- ラインコードから予算単位コードを取得する
  PROCEDURE pr_get_budget_group(
      p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymmdd          IN   DATE               -- 取込年月日
    , p_mas_loc           IN   VARCHAR2           -- マスタロケーション
    , p_line_cd           IN   VARCHAR2           -- ラインコード
    , p_out_budget_group  OUT  VARCHAR2           -- 予算単位コード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );
  
  -- 生産計画の取込
  PROCEDURE pr_get_profours_data(
      p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_start_date        IN   DATE               -- 取込開始日
    , p_mas_loc           IN   VARCHAR2           -- マスタロケーション
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    , p_line_cd           IN   VARCHAR2           -- ラインコード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );
  
  -- PROFOURS生産計画IFの空レコードを返す
  FUNCTION fn_get_new_plam_if_rec
  RETURN c_s502d%ROWTYPE;  
  
  -- PROFOURS生産計画IF登録(更新)
  PROCEDURE pr_insert_update_if_table(
      p_tbl_plan_if_work   IN   tbl_plan_if_type  -- PROFOURS生産計画IFテーブル
    , p_start_date         IN   DATE              -- 処理開始日
    , p_out_count          OUT  PLS_INTEGER       -- 登録・更新件数
    , p_out_message_cd     OUT  VARCHAR2          -- メッセージCD
    , p_out_result         OUT  VARCHAR2          -- 処理結果コード
    , p_out_exe_flg        OUT  BOOLEAN           -- 処理継続フラグ
  );
  
  -- PROFOURS生産計画IFの削除処理
  PROCEDURE pr_delete_if_data(
      p_ccn               IN   VARCHAR2           -- 会社コード
    , p_yyyymm            IN   VARCHAR2           -- 取込年月
    , p_budget_group      IN   VARCHAR2           -- 予算単位コード
    , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
    , p_out_result        OUT  VARCHAR2           -- 処理結果コード
    , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産計画PROFOURS取込処理
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0702q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code               : IN  ジョブコード
    p_batch_date             : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory          : IN  ログディレクトリ
    p_user_id                : IN  ユーザID
    p_ccn                    : IN  会社コード
    p_target_yyyymm          : IN  取込年月
    p_mas_loc                : IN  マスタロケーション
    p_budget_group           : IN  予算単位コード
    p_out_message_cd         : OUT メッセージコード
    p_out_result             : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0702q_main(
    p_job_code                 IN  VARCHAR2
  , p_batch_date               IN  VARCHAR2
  , p_log_directory            IN  VARCHAR2
  , p_user_id                  IN  VARCHAR2
  , p_ccn                      IN  VARCHAR2
  , p_target_yyyymm            IN  VARCHAR2
  , p_mas_loc                  IN  VARCHAR2
  , p_budget_group             IN  VARCHAR2
  , p_out_message_cd           OUT VARCHAR2
  , p_out_result               OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0702q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_target_yyyymm
                      , p_mas_loc
                      , p_budget_group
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
END pr_s0702q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産計画PROFOURS取込処理
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0702q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code               : IN  ジョブコード
    p_batch_date             : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory          : IN  ログディレクトリ
    p_user_id                : IN  ユーザID
    p_ccn                    : IN  会社コード
    p_target_yyyymm          : IN  取込年月
    p_mas_loc                : IN  マスタロケーション
    p_budget_group           : IN  予算単位コード
    p_out_message_cd         : OUT メッセージコード
    p_out_result             : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0702q_sub_main(
    p_job_code                 IN  VARCHAR2
  , p_batch_date               IN  VARCHAR2
  , p_log_directory            IN  VARCHAR2
  , p_user_id                  IN  VARCHAR2
  , p_ccn                      IN  VARCHAR2
  , p_target_yyyymm            IN  VARCHAR2
  , p_mas_loc                  IN  VARCHAR2
  , p_budget_group             IN  VARCHAR2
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
  
  g_tbl_input_param(4).key          := 'ユーザID[p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード[p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  g_tbl_input_param(6).key          := '処理対象年月[p_target_yyyymm]';
  g_tbl_input_param(6).value        := p_target_yyyymm;
  g_tbl_input_param(6).not_null_flg := TRUE;
  
  g_tbl_input_param(7).key          := 'マスタロケーション[p_mas_loc]';
  g_tbl_input_param(7).value        := p_mas_loc;
  g_tbl_input_param(7).not_null_flg := FALSE;
  
  g_tbl_input_param(8).key          := '予算単位コード[p_budget_group]';
  g_tbl_input_param(8).value        := p_budget_group;
  g_tbl_input_param(8).not_null_flg := FALSE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  
  IF v_is_true THEN
     -- 主処理
     pr_main(   p_user_id
              , p_ccn
              , p_target_yyyymm
              , p_mas_loc
              , p_budget_group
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
END pr_s0702q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : PROFOURSで作成した生産計画を取込する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_user_id         : IN  ユーザID
    p_ccn             : IN  会社コード
    p_yyyymm          : IN  取込年月
    p_mas_loc         : IN  マスタロケーション
    p_budget_group    : IN  予算単位コード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_user_id           IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_yyyymm            IN  VARCHAR2
  , p_mas_loc           IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2
  , p_out_message_cd    OUT VARCHAR2
  , p_out_result        OUT VARCHAR2
)
IS
  -- ラインコードを取得するカーソル
  CURSOR cur_get_line(
      p_ccn            VARCHAR2        -- 会社コード
    , p_mas_loc        VARCHAR2        -- マスタロケーション
    , p_budget_group   VARCHAR2        -- 予算単位コード
    , p_date           DATE            -- 対象日
  )
  IS
    SELECT
      mst.line
    FROM
      c_a116d mst
    WHERE
      (   mst.ccn
        , mst.zone_cd
        , mst.mas_loc
        , mst.line
        , mst.effbeg_date
      ) IN
      ( SELECT
          sub.ccn
        , sub.zone_cd
        , sub.mas_loc
        , sub.line
        , MAX( sub.effbeg_date )
        FROM
          c_a116d  sub
        WHERE
              sub.ccn           = p_ccn
          AND sub.mas_loc       = p_mas_loc
          AND sub.budget_group  = p_budget_group
          AND sub.effbeg_date  <= p_date
          AND EXISTS( SELECT *
                        FROM c_a120d kbn
                       WHERE kbn.ccn         = sub.ccn            -- 会社コード
                         AND kbn.div_no      = c_kbn_target_zone  -- 区分コード
                         AND kbn.free_alpha1 = sub.zone_cd        -- ゾーンコード
                     )
        GROUP BY
            sub.ccn
          , sub.zone_cd
          , sub.mas_loc
          , sub.line
      )
  ;
  v_exe_flg            BOOLEAN      := FALSE;
  v_inport_start_date  DATE         := NULL;
  v_line_cd            VARCHAR2(30) := NULL;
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
  
  g_debug_buffer := '■取込対象日付：' || TO_CHAR( v_inport_start_date, 'YYYY/MM/DD' );
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  v_budget_group := TRIM(p_budget_group);
  v_mas_loc      := TRIM(p_mas_loc);
  
  -- ■PROFOURS生産計画IF 初期化
  pr_profours_if_init(   p_ccn
                       , p_yyyymm
                       , v_inport_start_date
                       , v_budget_group
                       , p_out_message_cd
                       , p_out_result
                       , v_exe_flg
                     );
  
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- ■予算単位コードの指定有無で処理を分岐
  IF NVL(v_budget_group,c_null_string) = c_null_string THEN
    
    -- 予算単位コード指定なしでPROFOURS生産計画の取込
    v_budget_group := NULL;
    v_line_cd      := NULL;
    
    pr_get_profours_data(   p_ccn
                          , p_yyyymm
                          , v_inport_start_date
                          , v_mas_loc
                          , v_budget_group
                          , v_line_cd
                          , p_out_message_cd
                          , p_out_result
                          , v_exe_flg
                        );
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
  ELSE
    
     -- ■予算単位に紐づくラインコード分ループ
    FOR rec IN cur_get_line(   p_ccn                  -- 会社コード
                             , p_mas_loc              -- マスタロケーション
                             , v_budget_group         -- 予算単位コード
                             , v_inport_start_date    -- 対象日(処理開始日)
                            )
    LOOP
      
      v_line_cd      := rec.line;
      
      g_debug_buffer := '  ■ラインコード：' || v_line_cd;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      
      -- ■ラインコード毎にPROFOURS生産計画の取込
      pr_get_profours_data(  p_ccn
                           , p_yyyymm
                           , v_inport_start_date
                           , v_mas_loc
                           , v_budget_group
                           , v_line_cd
                           , p_out_message_cd
                           , p_out_result
                           , v_exe_flg
                          );
      IF NOT v_exe_flg THEN
        RETURN;
      END IF;
    END LOOP;
    
    IF v_line_cd IS NULL THEN
      g_debug_buffer := '  ■ラインコードが登録されていません';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      g_debug_buffer := '        工場：' || p_mas_loc;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      g_debug_buffer := '    予算単位：' || p_budget_group;
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      g_debug_buffer := '      有効日：' || TO_CHAR(v_inport_start_date,'YYYY/MM/DD');
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
      
      p_out_message_cd := g_msg_id('c_msg_id_E0397').val;
      p_out_result     := g_const_char('c_result_error').val;
      RETURN;
    END IF;
    
  END IF;
  
  -- ■IFテーブルの削除処理
  pr_delete_if_data(   p_ccn
                     , p_yyyymm
                     , v_budget_group
                     , p_out_message_cd
                     , p_out_result
                     , v_exe_flg
                   );
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- メッセージID設定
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
  機能   : PROFOURS生産計画IF初期化
  概要   : 前回取込したPROFOURS生産計画IFを初期化する。
  名前   : pr_profours_if_init
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_yyyymm          : IN  取込年月
    p_start_date      : IN  取込開始日
    p_budget_group    : IN  予算単位コード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_profours_if_init(
    p_ccn               IN   VARCHAR2
  , p_yyyymm            IN   VARCHAR2
  , p_start_date        IN   DATE
  , p_budget_group      IN   VARCHAR2
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  v_upd_cnt         PLS_INTEGER := 0;
  -- 処理開始日から日付のみ取出
  v_start_day  PLS_INTEGER := TO_NUMBER(TO_CHAR(p_start_date,'DD'));
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_profours_if_init', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  UPDATE c_s502d trn  SET
      -- 計画数（1日)
      trn.plan_day_num1  = CASE WHEN v_start_day <= 1
                             THEN  0
                             ELSE trn.plan_day_num1
                           END
      -- 計画数（2日)
    , trn.plan_day_num2  = CASE WHEN v_start_day <= 2
                             THEN  0
                             ELSE trn.plan_day_num2
                           END
      -- 計画数（3日)
    , trn.plan_day_num3  = CASE WHEN v_start_day <= 3
                             THEN  0
                             ELSE trn.plan_day_num3
                           END
      -- 計画数（4日)
    , trn.plan_day_num4  = CASE WHEN v_start_day <= 4
                             THEN  0
                             ELSE trn.plan_day_num4
                           END
      -- 計画数（5日)
    , trn.plan_day_num5  = CASE WHEN v_start_day <= 5
                             THEN  0
                             ELSE trn.plan_day_num5
                           END
      -- 計画数（6日)
    , trn.plan_day_num6  = CASE WHEN v_start_day <= 6
                             THEN  0
                             ELSE trn.plan_day_num6
                           END
      -- 計画数（7日)
    , trn.plan_day_num7  = CASE WHEN v_start_day <= 7
                             THEN  0
                             ELSE trn.plan_day_num7
                           END
      -- 計画数（8日)
    , trn.plan_day_num8  = CASE WHEN v_start_day <= 8
                             THEN  0
                             ELSE trn.plan_day_num8
                           END
      -- 計画数（9日)
    , trn.plan_day_num9  = CASE WHEN v_start_day <= 9
                             THEN  0
                             ELSE trn.plan_day_num9
                           END
      -- 計画数（10日)
    , trn.plan_day_num10 = CASE WHEN v_start_day <= 10
                             THEN  0
                             ELSE trn.plan_day_num10
                           END
      -- 計画数（11日)
    , trn.plan_day_num11 = CASE WHEN v_start_day <= 11
                             THEN  0
                             ELSE trn.plan_day_num11
                           END
      -- 計画数（12日)
    , trn.plan_day_num12 = CASE WHEN v_start_day <= 12
                             THEN  0
                             ELSE trn.plan_day_num12
                           END
      -- 計画数（13日)
    , trn.plan_day_num13 = CASE WHEN v_start_day <= 13
                             THEN  0
                             ELSE trn.plan_day_num13
                           END
      -- 計画数（14日)
    , trn.plan_day_num14 = CASE WHEN v_start_day <= 14
                             THEN  0
                             ELSE trn.plan_day_num14
                           END
      -- 計画数（15日)
    , trn.plan_day_num15 = CASE WHEN v_start_day <= 15
                             THEN  0
                             ELSE trn.plan_day_num15
                           END
      -- 計画数（16日)
    , trn.plan_day_num16 = CASE WHEN v_start_day <= 16
                             THEN  0
                             ELSE trn.plan_day_num16
                           END
      -- 計画数（17日)
    , trn.plan_day_num17 = CASE WHEN v_start_day <= 17
                             THEN  0
                             ELSE trn.plan_day_num17
                           END
      -- 計画数（18日)
    , trn.plan_day_num18 = CASE WHEN v_start_day <= 18
                             THEN  0
                             ELSE trn.plan_day_num18
                           END
      -- 計画数（19日)
    , trn.plan_day_num19 = CASE WHEN v_start_day <= 19
                             THEN  0
                             ELSE trn.plan_day_num19
                           END
      -- 計画数（20日)
    , trn.plan_day_num20 = CASE WHEN v_start_day <= 20
                             THEN  0
                             ELSE trn.plan_day_num20
                           END
      -- 計画数（21日)
    , trn.plan_day_num21 = CASE WHEN v_start_day <= 21
                             THEN  0
                             ELSE trn.plan_day_num21
                           END
      -- 計画数（22日)
    , trn.plan_day_num22 = CASE WHEN v_start_day <= 22
                             THEN  0
                             ELSE trn.plan_day_num22
                           END
      -- 計画数（23日)
    , trn.plan_day_num23 = CASE WHEN v_start_day <= 23
                             THEN  0
                             ELSE trn.plan_day_num23
                           END
      -- 計画数（24日)
    , trn.plan_day_num24 = CASE WHEN v_start_day <= 24
                             THEN  0
                             ELSE trn.plan_day_num24
                           END
      -- 計画数（25日)
    , trn.plan_day_num25 = CASE WHEN v_start_day <= 25
                             THEN  0
                             ELSE trn.plan_day_num25
                           END
      -- 計画数（26日)
    , trn.plan_day_num26 = CASE WHEN v_start_day <= 26
                             THEN  0
                             ELSE trn.plan_day_num26
                           END
      -- 計画数（27日)
    , trn.plan_day_num27 = CASE WHEN v_start_day <= 27
                             THEN  0
                             ELSE trn.plan_day_num27
                           END
      -- 計画数（28日)
    , trn.plan_day_num28 = CASE WHEN v_start_day <= 28
                             THEN  0
                             ELSE trn.plan_day_num28
                           END
      -- 計画数（29日)
    , trn.plan_day_num29 = CASE WHEN v_start_day <= 29
                             THEN  0
                             ELSE trn.plan_day_num29
                           END
      -- 計画数（30日)
    , trn.plan_day_num30 = CASE WHEN v_start_day <= 30
                             THEN  0
                             ELSE trn.plan_day_num30
                           END
      -- 計画数（31日)
    , trn.plan_day_num31 = CASE WHEN v_start_day <= 31
                             THEN  0
                             ELSE trn.plan_day_num31
                           END
    , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
    , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
    , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
    , trn.update_program = c_program_name                                 -- データ更新元プログラム
    , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
        trn. ccn            = p_ccn
    AND trn.plan_yyyymm     = p_yyyymm
    AND trn.budget_group LIKE p_budget_group || '%'
  ;
  
  v_upd_cnt := SQL%ROWCOUNT;
  
  g_debug_buffer := '  ■PROFOURS生産計画IF初期化(更新件数)：' || TO_CHAR(v_upd_cnt);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0348').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_profours_if_init;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : PROFOURS生産計画の取込
  概要   : PROFOURS生産計画をIFテーブルに取込む
  名前   : pr_get_profours_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_yyyymm          : IN  取込年月
    p_start_date      : IN  取込開始日
    p_mas_loc         : IN  マスタロケーション
    p_budget_group    : IN  予算単位コード
    p_line_cd         : IN  ラインコード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
    p_out_exe_flg     : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_profours_data(
    p_ccn               IN   VARCHAR2
  , p_yyyymm            IN   VARCHAR2
  , p_start_date        IN   DATE
  , p_mas_loc           IN   VARCHAR2
  , p_budget_group      IN   VARCHAR2
  , p_line_cd           IN   VARCHAR2
  , p_out_message_cd    OUT  VARCHAR2
  , p_out_result        OUT  VARCHAR2
  , p_out_exe_flg       OUT  BOOLEAN
)
IS
  -- 取込対象データ取得
  CURSOR cur_profours_plan(
      p_ccn            VARCHAR2    -- 会社コード
    , p_mas_loc        VARCHAR2    -- マスタロケーション
    , p_yyyymm         VARCHAR2    -- 年月
    , p_start_date     DATE        -- 取込開始日時
    , p_line_cd        VARCHAR2    -- ラインコード
  )
  IS
    SELECT
       company_code                      -- 会社コード
     , division_code                     -- 事業部コード
     , location_code                     -- 拠点コード
     , line_code                         -- ラインコード
     , item                              -- パック品番
     , revision                          -- パック版数
     , car                               -- 車種コード
     , shikibetsu                        -- 識別コード
     , item_code                         -- 品目コード
     , product_date                      -- 生産日
     , product_seq                       -- 生産順序
     , start_date                        -- 開始日時
     , end_date                          -- 終了日時
     , NVL( quantity, 0) AS quantity     -- 生産量
     , ins_sid                           -- 追加サブシステムID
     , ins_user                          -- 追加ユーザー
     , ins_date                          -- 追加日時
     , upd_sid                           -- 更新サブシステムID
     , upd_user                          -- 更新ユーザー
     , upd_date                          -- 更新日時
    FROM
      fut_schedule
    WHERE
          company_code  = p_ccn
      AND division_code = 'PLAN01'
      AND location_code LIKE p_mas_loc || '%'
      AND TO_CHAR(product_date,'YYYYMM') = p_yyyymm
      AND product_date  >= p_start_date
      AND line_code LIKE p_line_cd || '%'
    ORDER BY
        location_code ASC     -- 拠点コード
      , line_code     ASC     -- ラインコード
      , item          ASC     -- 品番
      , revision      ASC     -- 版数
      , product_date  ASC     -- 生産日
      , product_seq   ASC     -- 生産順序
  ;
  
  v_budget_group   VARCHAR2(30) := '-1';
  v_line_cd        VARCHAR2(30) := '-1';
  v_item           VARCHAR2(30) := '-1';
  v_revision       VARCHAR2(30) := '-1';

  v_plan_date      VARCHAR2(2)  := NULL;
  v_num            PLS_INTEGER  := 0;
  
  v_data_max_count PLS_INTEGER  := 30; -- 設定した回数に１回ＤＢへ書き込む
  v_wk_cnt         PLS_INTEGER  := 0;  -- ＤＢ処理件数(ワーク)
  v_count          PLS_INTEGER  := 0;  -- ＤＢ処理件数
  
  -- IFテーブル登録用のワーク
  v_new_rec           c_s502d%ROWTYPE;
  v_tbl_plan_if_work  tbl_plan_if_type;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_profours_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  v_tbl_plan_if_work.DELETE;
  
  -- ■取込対象データ取得
  FOR rec IN cur_profours_plan(  p_ccn           -- 会社コード
                               , p_mas_loc       -- マスタロケーション
                               , p_yyyymm        -- 年月
                               , p_start_date    -- 取込開始日時
                               , p_line_cd       -- ラインコード
                              )
  LOOP
    
    -- ■主キーが切り替わった場合
    IF    v_line_cd  != rec.line_code
       OR v_item     != rec.item
       OR v_revision != rec.revision THEN
      
      -- ①登録・更新処理
      IF v_tbl_plan_if_work.COUNT >= v_data_max_count THEN
        -- 登録・更新処理を実施
        pr_insert_update_if_table(  v_tbl_plan_if_work
                                  , p_start_date
                                  , v_wk_cnt
                                  , p_out_message_cd
                                  , p_out_result
                                  , p_out_exe_flg
                                  );
        IF NOT p_out_exe_flg THEN
          RETURN;
        END IF;
        
        -- 処理件数を加算
        v_count  := v_count + v_wk_cnt;
        v_wk_cnt := 0;
        
        -- ワークテーブルの初期化
        v_tbl_plan_if_work.DELETE;
        v_num := 0;
      END IF;
      
      -- ②予算単位コード指定なし
      IF p_budget_group IS NULL THEN
        
        -- ラインコードから予算単位コードを取得する
        pr_get_budget_group(  rec.company_code
                            , p_start_date
                            , rec.location_code
                            , rec.line_code
                            , v_budget_group
                            , p_out_message_cd
                            , p_out_result
                            , p_out_exe_flg
                           );
        IF p_out_exe_flg IS NULL THEN
          CONTINUE;
        ELSIF NOT p_out_exe_flg THEN
          RETURN;
        END IF;
        
        v_line_cd := rec.line_code;
        
      ELSE
         v_budget_group := p_budget_group;
      END IF;
      
      -- ③レコードを作成
      v_num := v_num + 1;
      v_tbl_plan_if_work(v_num) := fn_get_new_plam_if_rec;
      
      
      -- ④キー項目を退避
      v_line_cd      := rec.line_code;
      v_item         := rec.item;
      v_revision     := rec.revision;
      
      -- ⑤主キーの設定
      v_tbl_plan_if_work(v_num).ccn            := rec.company_code;
      v_tbl_plan_if_work(v_num).budget_group   := v_budget_group;
      v_tbl_plan_if_work(v_num).plan_yyyymm    := p_yyyymm;
      v_tbl_plan_if_work(v_num).item           := rec.item;
      v_tbl_plan_if_work(v_num).revision       := rec.revision;
    END IF;
    
    -- ◆IF登録データ作成
    v_plan_date :=TO_CHAR(rec.product_date, 'DD');   -- 生産日の日付のみ取得
    
    CASE v_plan_date
      -- 生産日に応じて計画数を加算していく
      WHEN '01' THEN v_tbl_plan_if_work(v_num).plan_day_num1  := v_tbl_plan_if_work(v_num).plan_day_num1  + rec.quantity;
      WHEN '02' THEN v_tbl_plan_if_work(v_num).plan_day_num2  := v_tbl_plan_if_work(v_num).plan_day_num2  + rec.quantity;
      WHEN '03' THEN v_tbl_plan_if_work(v_num).plan_day_num3  := v_tbl_plan_if_work(v_num).plan_day_num3  + rec.quantity;
      WHEN '04' THEN v_tbl_plan_if_work(v_num).plan_day_num4  := v_tbl_plan_if_work(v_num).plan_day_num4  + rec.quantity;
      WHEN '05' THEN v_tbl_plan_if_work(v_num).plan_day_num5  := v_tbl_plan_if_work(v_num).plan_day_num5  + rec.quantity;
      WHEN '06' THEN v_tbl_plan_if_work(v_num).plan_day_num6  := v_tbl_plan_if_work(v_num).plan_day_num6  + rec.quantity;
      WHEN '07' THEN v_tbl_plan_if_work(v_num).plan_day_num7  := v_tbl_plan_if_work(v_num).plan_day_num7  + rec.quantity;
      WHEN '08' THEN v_tbl_plan_if_work(v_num).plan_day_num8  := v_tbl_plan_if_work(v_num).plan_day_num8  + rec.quantity;
      WHEN '09' THEN v_tbl_plan_if_work(v_num).plan_day_num9  := v_tbl_plan_if_work(v_num).plan_day_num9  + rec.quantity;
      WHEN '10' THEN v_tbl_plan_if_work(v_num).plan_day_num10 := v_tbl_plan_if_work(v_num).plan_day_num10 + rec.quantity;
      WHEN '11' THEN v_tbl_plan_if_work(v_num).plan_day_num11 := v_tbl_plan_if_work(v_num).plan_day_num11 + rec.quantity;
      WHEN '12' THEN v_tbl_plan_if_work(v_num).plan_day_num12 := v_tbl_plan_if_work(v_num).plan_day_num12 + rec.quantity;
      WHEN '13' THEN v_tbl_plan_if_work(v_num).plan_day_num13 := v_tbl_plan_if_work(v_num).plan_day_num13 + rec.quantity;
      WHEN '14' THEN v_tbl_plan_if_work(v_num).plan_day_num14 := v_tbl_plan_if_work(v_num).plan_day_num14 + rec.quantity;
      WHEN '15' THEN v_tbl_plan_if_work(v_num).plan_day_num15 := v_tbl_plan_if_work(v_num).plan_day_num15 + rec.quantity;
      WHEN '16' THEN v_tbl_plan_if_work(v_num).plan_day_num16 := v_tbl_plan_if_work(v_num).plan_day_num16 + rec.quantity;
      WHEN '17' THEN v_tbl_plan_if_work(v_num).plan_day_num17 := v_tbl_plan_if_work(v_num).plan_day_num17 + rec.quantity;
      WHEN '18' THEN v_tbl_plan_if_work(v_num).plan_day_num18 := v_tbl_plan_if_work(v_num).plan_day_num18 + rec.quantity;
      WHEN '19' THEN v_tbl_plan_if_work(v_num).plan_day_num19 := v_tbl_plan_if_work(v_num).plan_day_num19 + rec.quantity;
      WHEN '20' THEN v_tbl_plan_if_work(v_num).plan_day_num20 := v_tbl_plan_if_work(v_num).plan_day_num20 + rec.quantity;
      WHEN '21' THEN v_tbl_plan_if_work(v_num).plan_day_num21 := v_tbl_plan_if_work(v_num).plan_day_num21 + rec.quantity;
      WHEN '22' THEN v_tbl_plan_if_work(v_num).plan_day_num22 := v_tbl_plan_if_work(v_num).plan_day_num22 + rec.quantity;
      WHEN '23' THEN v_tbl_plan_if_work(v_num).plan_day_num23 := v_tbl_plan_if_work(v_num).plan_day_num23 + rec.quantity;
      WHEN '24' THEN v_tbl_plan_if_work(v_num).plan_day_num24 := v_tbl_plan_if_work(v_num).plan_day_num24 + rec.quantity;
      WHEN '25' THEN v_tbl_plan_if_work(v_num).plan_day_num25 := v_tbl_plan_if_work(v_num).plan_day_num25 + rec.quantity;
      WHEN '26' THEN v_tbl_plan_if_work(v_num).plan_day_num26 := v_tbl_plan_if_work(v_num).plan_day_num26 + rec.quantity;
      WHEN '27' THEN v_tbl_plan_if_work(v_num).plan_day_num27 := v_tbl_plan_if_work(v_num).plan_day_num27 + rec.quantity;
      WHEN '28' THEN v_tbl_plan_if_work(v_num).plan_day_num28 := v_tbl_plan_if_work(v_num).plan_day_num28 + rec.quantity;
      WHEN '29' THEN v_tbl_plan_if_work(v_num).plan_day_num29 := v_tbl_plan_if_work(v_num).plan_day_num29 + rec.quantity;
      WHEN '30' THEN v_tbl_plan_if_work(v_num).plan_day_num30 := v_tbl_plan_if_work(v_num).plan_day_num30 + rec.quantity;
      WHEN '31' THEN v_tbl_plan_if_work(v_num).plan_day_num31 := v_tbl_plan_if_work(v_num).plan_day_num31 + rec.quantity;
    END CASE;
    
  END LOOP;
  
  -- ■登録・更新処理
  IF v_tbl_plan_if_work.COUNT > 0 THEN
    -- 登録・更新処理を実施
    pr_insert_update_if_table(  v_tbl_plan_if_work
                              , p_start_date
                              , v_wk_cnt
                              , p_out_message_cd
                              , p_out_result
                              , p_out_exe_flg
                              );
    IF NOT p_out_exe_flg THEN
      RETURN;
    END IF;
    
    -- 処理件数を加算
    v_count  := v_count + v_wk_cnt;
    v_wk_cnt := 0;
    
    -- ワークテーブルを削除
    v_tbl_plan_if_work.DELETE;
  END IF;
  
  g_debug_buffer := '  ■PROFOURS生産計画IF  登録・更新件数：' || TO_CHAR(v_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- システムエラー
    RAISE;
END pr_get_profours_data;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 予算単位コード取得
  概要   : ラインコードから予算単位コードを取得する
  名前   : pr_get_budget_group
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_yyyymmdd         : IN  取込年月日
    p_mas_loc          : IN  マスタロケーション
    p_line_cd          : IN  ラインコード
    p_out_budget_group : OUT 予算単位コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_budget_group(
    p_ccn                IN   VARCHAR2
  , p_yyyymmdd           IN   DATE
  , p_mas_loc            IN   VARCHAR2
  , p_line_cd            IN   VARCHAR2
  , p_out_budget_group   OUT  VARCHAR2
  , p_out_message_cd     OUT  VARCHAR2
  , p_out_result         OUT  VARCHAR2
  , p_out_exe_flg        OUT  BOOLEAN
)
IS
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_budget_group', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  SELECT
    mst.budget_group
  INTO
    p_out_budget_group
  FROM
    c_a116d  mst
  WHERE
    (   mst.ccn
      , mst.zone_cd
      , mst.mas_loc
      , mst.line
      , mst.effbeg_date
    ) =
    ( SELECT
        sub.ccn
      , sub.zone_cd
      , sub.mas_loc
      , sub.line
      , MAX( sub.effbeg_date )
      FROM
        c_a116d  sub
      WHERE
            sub.ccn           = p_ccn
        AND sub.mas_loc       = p_mas_loc
        AND sub.line          = p_line_cd
        AND sub.effbeg_date  <= p_yyyymmdd
        AND EXISTS( SELECT *
              FROM c_a120d kbn
             WHERE kbn.ccn         = sub.ccn            -- 会社コード
               AND kbn.div_no      = c_kbn_target_zone  -- 区分コード
               AND kbn.free_alpha1 = sub.zone_cd        -- ゾーンコード
            )
      GROUP BY
          sub.ccn
        , sub.zone_cd
        , sub.mas_loc
        , sub.line
    )
  ;
    
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 取得０件
    g_debug_buffer := '■予算単位コードの取得が取得不可【登録処理スキップ】';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '          工場：' || p_mas_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '  ラインコード：' || p_line_cd;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '        有効日：' || TO_CHAR(p_yyyymmdd,'YYYY/MM/DD');
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    /** 予算単位コードが取得できない場合に異常終了とする場合は、下「※」のコード２行をコメントアウトする **/
    p_out_exe_flg := NULL;                                                                         -- ※ --
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val); -- ※ --
    
    p_out_message_cd := g_msg_id('c_msg_id_E0396').val;
    p_out_result     := g_const_char('c_result_error').val;
    
    RETURN;
  WHEN OTHERS THEN
    -- システムエラー
    g_debug_buffer := '■予算単位コードの取得に失敗';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '          工場：' || p_mas_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '  ラインコード：' || p_line_cd;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    g_debug_buffer := '        有効日：' || TO_CHAR(p_yyyymmdd,'YYYY/MM/DD');
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    RAISE;
END pr_get_budget_group;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : PROFOURS生産計画IFテーブル追加(更新)処理
  概要   : PROFOURSの生産計画をIFテーブルに追加 または 更新する
  名前   : pr_insert_update_if_table
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_plan_if_work : IN  PROFOURS生産計画IFテーブル
    p_start_date       : IN  処理開始日
    p_out_count        : OUT 登録・更新件数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_update_if_table(
    p_tbl_plan_if_work   IN   tbl_plan_if_type
  , p_start_date         IN   DATE
  , p_out_count          OUT  PLS_INTEGER
  , p_out_message_cd     OUT  VARCHAR2
  , p_out_result         OUT  VARCHAR2
  , p_out_exe_flg        OUT  BOOLEAN
)
IS
  -- 処理開始日から日付のみ取出
  v_start_day  PLS_INTEGER := TO_NUMBER(TO_CHAR(p_start_date,'DD'));
BEGIN
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_update_if_table', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  g_debug_buffer := '取込開始日付：' || TO_CHAR(v_start_day);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  FORALL i IN 1..p_tbl_plan_if_work.COUNT
  MERGE INTO c_s502d  trn
    USING
    ( SELECT
         p_tbl_plan_if_work(i).ccn             AS ccn                -- 会社コード
       , p_tbl_plan_if_work(i).budget_group    AS budget_group       -- 予算単位コード
       , p_tbl_plan_if_work(i).plan_yyyymm     AS plan_yyyymm        -- 年月
       , p_tbl_plan_if_work(i).item            AS item               -- 品番
       , p_tbl_plan_if_work(i).revision        AS revision           -- 版数
       , p_tbl_plan_if_work(i).plan_day_num1   AS plan_day_num1      -- 計画数（1日)
       , p_tbl_plan_if_work(i).plan_day_num2   AS plan_day_num2      -- 計画数（2日)
       , p_tbl_plan_if_work(i).plan_day_num3   AS plan_day_num3      -- 計画数（3日)
       , p_tbl_plan_if_work(i).plan_day_num4   AS plan_day_num4      -- 計画数（4日)
       , p_tbl_plan_if_work(i).plan_day_num5   AS plan_day_num5      -- 計画数（5日)
       , p_tbl_plan_if_work(i).plan_day_num6   AS plan_day_num6      -- 計画数（6日)
       , p_tbl_plan_if_work(i).plan_day_num7   AS plan_day_num7      -- 計画数（7日)
       , p_tbl_plan_if_work(i).plan_day_num8   AS plan_day_num8      -- 計画数（8日)
       , p_tbl_plan_if_work(i).plan_day_num9   AS plan_day_num9      -- 計画数（9日)
       , p_tbl_plan_if_work(i).plan_day_num10  AS plan_day_num10     -- 計画数（10日)
       , p_tbl_plan_if_work(i).plan_day_num11  AS plan_day_num11     -- 計画数（11日)
       , p_tbl_plan_if_work(i).plan_day_num12  AS plan_day_num12     -- 計画数（12日)
       , p_tbl_plan_if_work(i).plan_day_num13  AS plan_day_num13     -- 計画数（13日)
       , p_tbl_plan_if_work(i).plan_day_num14  AS plan_day_num14     -- 計画数（14日)
       , p_tbl_plan_if_work(i).plan_day_num15  AS plan_day_num15     -- 計画数（15日)
       , p_tbl_plan_if_work(i).plan_day_num16  AS plan_day_num16     -- 計画数（16日)
       , p_tbl_plan_if_work(i).plan_day_num17  AS plan_day_num17     -- 計画数（17日)
       , p_tbl_plan_if_work(i).plan_day_num18  AS plan_day_num18     -- 計画数（18日)
       , p_tbl_plan_if_work(i).plan_day_num19  AS plan_day_num19     -- 計画数（19日)
       , p_tbl_plan_if_work(i).plan_day_num20  AS plan_day_num20     -- 計画数（20日)
       , p_tbl_plan_if_work(i).plan_day_num21  AS plan_day_num21     -- 計画数（21日)
       , p_tbl_plan_if_work(i).plan_day_num22  AS plan_day_num22     -- 計画数（22日)
       , p_tbl_plan_if_work(i).plan_day_num23  AS plan_day_num23     -- 計画数（23日)
       , p_tbl_plan_if_work(i).plan_day_num24  AS plan_day_num24     -- 計画数（24日)
       , p_tbl_plan_if_work(i).plan_day_num25  AS plan_day_num25     -- 計画数（25日)
       , p_tbl_plan_if_work(i).plan_day_num26  AS plan_day_num26     -- 計画数（26日)
       , p_tbl_plan_if_work(i).plan_day_num27  AS plan_day_num27     -- 計画数（27日)
       , p_tbl_plan_if_work(i).plan_day_num28  AS plan_day_num28     -- 計画数（28日)
       , p_tbl_plan_if_work(i).plan_day_num29  AS plan_day_num29     -- 計画数（29日)
       , p_tbl_plan_if_work(i).plan_day_num30  AS plan_day_num30     -- 計画数（30日)
       , p_tbl_plan_if_work(i).plan_day_num31  AS plan_day_num31     -- 計画数（31日)
     FROM
       DUAL
    ) wk
    ON (
          trn.ccn          = wk.ccn              -- 会社コード
      AND trn.budget_group = wk.budget_group     -- 予算単位コード
      AND trn.plan_yyyymm  = wk.plan_yyyymm      -- 年月
      AND trn.item         = wk.item             -- 品番
      AND trn.revision     = wk.revision         -- 版数
    )
  WHEN MATCHED THEN
    /** 計画数の更新：処理開始日以前の場合は更新しない **/
    UPDATE SET
        -- 計画数（1日)
        trn.plan_day_num1  = CASE WHEN v_start_day <= 1
                               THEN  wk.plan_day_num1
                               ELSE trn.plan_day_num1
                             END
        -- 計画数（2日)
      , trn.plan_day_num2  = CASE WHEN v_start_day <= 2
                               THEN  wk.plan_day_num2
                               ELSE trn.plan_day_num2
                             END
        -- 計画数（3日)
      , trn.plan_day_num3  = CASE WHEN v_start_day <= 3
                               THEN  wk.plan_day_num3
                               ELSE trn.plan_day_num3
                             END
        -- 計画数（4日)
      , trn.plan_day_num4  = CASE WHEN v_start_day <= 4
                               THEN  wk.plan_day_num4
                               ELSE trn.plan_day_num4
                             END
        -- 計画数（5日)
      , trn.plan_day_num5  = CASE WHEN v_start_day <= 5
                               THEN  wk.plan_day_num5
                               ELSE trn.plan_day_num5
                             END
        -- 計画数（6日)
      , trn.plan_day_num6  = CASE WHEN v_start_day <= 6
                               THEN  wk.plan_day_num6
                               ELSE trn.plan_day_num6
                             END
        -- 計画数（7日)
      , trn.plan_day_num7  = CASE WHEN v_start_day <= 7
                               THEN  wk.plan_day_num7
                               ELSE trn.plan_day_num7
                             END
        -- 計画数（8日)
      , trn.plan_day_num8  = CASE WHEN v_start_day <= 8
                               THEN  wk.plan_day_num8
                               ELSE trn.plan_day_num8
                             END
        -- 計画数（9日)
      , trn.plan_day_num9  = CASE WHEN v_start_day <= 9
                               THEN  wk.plan_day_num9
                               ELSE trn.plan_day_num9
                             END
        -- 計画数（10日)
      , trn.plan_day_num10 = CASE WHEN v_start_day <= 10
                               THEN  wk.plan_day_num10
                               ELSE trn.plan_day_num10
                             END
        -- 計画数（11日)
      , trn.plan_day_num11 = CASE WHEN v_start_day <= 11
                               THEN  wk.plan_day_num11
                               ELSE trn.plan_day_num11
                             END
        -- 計画数（12日)
      , trn.plan_day_num12 = CASE WHEN v_start_day <= 12
                               THEN  wk.plan_day_num12
                               ELSE trn.plan_day_num12
                             END
        -- 計画数（13日)
      , trn.plan_day_num13 = CASE WHEN v_start_day <= 13
                               THEN  wk.plan_day_num13
                               ELSE trn.plan_day_num13
                             END
        -- 計画数（14日)
      , trn.plan_day_num14 = CASE WHEN v_start_day <= 14
                               THEN  wk.plan_day_num14
                               ELSE trn.plan_day_num14
                             END
        -- 計画数（15日)
      , trn.plan_day_num15 = CASE WHEN v_start_day <= 15
                               THEN  wk.plan_day_num15
                               ELSE trn.plan_day_num15
                             END
        -- 計画数（16日)
      , trn.plan_day_num16 = CASE WHEN v_start_day <= 16
                               THEN  wk.plan_day_num16
                               ELSE trn.plan_day_num16
                             END
        -- 計画数（17日)
      , trn.plan_day_num17 = CASE WHEN v_start_day <= 17
                               THEN  wk.plan_day_num17
                               ELSE trn.plan_day_num17
                             END
        -- 計画数（18日)
      , trn.plan_day_num18 = CASE WHEN v_start_day <= 18
                               THEN  wk.plan_day_num18
                               ELSE trn.plan_day_num18
                             END
        -- 計画数（19日)
      , trn.plan_day_num19 = CASE WHEN v_start_day <= 19
                               THEN  wk.plan_day_num19
                               ELSE trn.plan_day_num19
                             END
        -- 計画数（20日)
      , trn.plan_day_num20 = CASE WHEN v_start_day <= 20
                               THEN  wk.plan_day_num20
                               ELSE trn.plan_day_num20
                             END
        -- 計画数（21日)
      , trn.plan_day_num21 = CASE WHEN v_start_day <= 21
                               THEN  wk.plan_day_num21
                               ELSE trn.plan_day_num21
                             END
        -- 計画数（22日)
      , trn.plan_day_num22 = CASE WHEN v_start_day <= 22
                               THEN  wk.plan_day_num22
                               ELSE trn.plan_day_num22
                             END
        -- 計画数（23日)
      , trn.plan_day_num23 = CASE WHEN v_start_day <= 23
                               THEN  wk.plan_day_num23
                               ELSE trn.plan_day_num23
                             END
        -- 計画数（24日)
      , trn.plan_day_num24 = CASE WHEN v_start_day <= 24
                               THEN  wk.plan_day_num24
                               ELSE trn.plan_day_num24
                             END
        -- 計画数（25日)
      , trn.plan_day_num25 = CASE WHEN v_start_day <= 25
                               THEN  wk.plan_day_num25
                               ELSE trn.plan_day_num25
                             END
        -- 計画数（26日)
      , trn.plan_day_num26 = CASE WHEN v_start_day <= 26
                               THEN  wk.plan_day_num26
                               ELSE trn.plan_day_num26
                             END
        -- 計画数（27日)
      , trn.plan_day_num27 = CASE WHEN v_start_day <= 27
                               THEN  wk.plan_day_num27
                               ELSE trn.plan_day_num27
                             END
        -- 計画数（28日)
      , trn.plan_day_num28 = CASE WHEN v_start_day <= 28
                               THEN  wk.plan_day_num28
                               ELSE trn.plan_day_num28
                             END
        -- 計画数（29日)
      , trn.plan_day_num29 = CASE WHEN v_start_day <= 29
                               THEN  wk.plan_day_num29
                               ELSE trn.plan_day_num29
                             END
        -- 計画数（30日)
      , trn.plan_day_num30 = CASE WHEN v_start_day <= 30
                               THEN  wk.plan_day_num30
                               ELSE trn.plan_day_num30
                             END
        -- 計画数（31日)
      , trn.plan_day_num31 = CASE WHEN v_start_day <= 31
                               THEN  wk.plan_day_num31
                               ELSE trn.plan_day_num31
                             END
      , trn.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
      , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
      , trn.update_program = c_program_name                             -- データ更新元プログラム
      , trn.update_id      = g_exe_user_id                              -- データ更新元リソース
    WHEN NOT MATCHED THEN
      INSERT (
          trn.ccn              -- 会社コード
        , trn.budget_group     -- 予算単位コード
        , trn.plan_yyyymm      -- 年月
        , trn.item             -- 品番
        , trn.revision         -- 版数
        , trn.plan_day_num1    -- 計画数（1日)
        , trn.plan_day_num2    -- 計画数（2日)
        , trn.plan_day_num3    -- 計画数（3日)
        , trn.plan_day_num4    -- 計画数（4日)
        , trn.plan_day_num5    -- 計画数（5日)
        , trn.plan_day_num6    -- 計画数（6日)
        , trn.plan_day_num7    -- 計画数（7日)
        , trn.plan_day_num8    -- 計画数（8日)
        , trn.plan_day_num9    -- 計画数（9日)
        , trn.plan_day_num10   -- 計画数（10日)
        , trn.plan_day_num11   -- 計画数（11日)
        , trn.plan_day_num12   -- 計画数（12日)
        , trn.plan_day_num13   -- 計画数（13日)
        , trn.plan_day_num14   -- 計画数（14日)
        , trn.plan_day_num15   -- 計画数（15日)
        , trn.plan_day_num16   -- 計画数（16日)
        , trn.plan_day_num17   -- 計画数（17日)
        , trn.plan_day_num18   -- 計画数（18日)
        , trn.plan_day_num19   -- 計画数（19日)
        , trn.plan_day_num20   -- 計画数（20日)
        , trn.plan_day_num21   -- 計画数（21日)
        , trn.plan_day_num22   -- 計画数（22日)
        , trn.plan_day_num23   -- 計画数（23日)
        , trn.plan_day_num24   -- 計画数（24日)
        , trn.plan_day_num25   -- 計画数（25日)
        , trn.plan_day_num26   -- 計画数（26日)
        , trn.plan_day_num27   -- 計画数（27日)
        , trn.plan_day_num28   -- 計画数（28日)
        , trn.plan_day_num29   -- 計画数（29日)
        , trn.plan_day_num30   -- 計画数（30日)
        , trn.plan_day_num31   -- 計画数（31日)
        , trn.lock_date        -- タイムスタンプ日付
        , trn.lock_time        -- タイムスタンプ時刻
        , trn.insert_dtm       -- データ登録日時
        , trn.insert_program   -- データ登録元プログラム
        , trn.insert_id        -- データ登録元リソース
        , trn.update_dtm       -- データ更新日時
        , trn.update_program   -- データ更新元プログラム
        , trn.update_id        -- データ更新元リソース
      ) 
      VALUES (
          wk.ccn              -- 会社コード
        , wk.budget_group     -- 予算単位コード
        , wk.plan_yyyymm      -- 年月
        , wk.item             -- 品番
        , wk.revision         -- 版数
        /** 計画数の登録：処理開始日以前の場合は0とする **/
          -- 計画数（1日)
        , CASE WHEN v_start_day <= 1
            THEN wk.plan_day_num1
            ELSE 0
          END
          -- 計画数（2日)
        , CASE WHEN v_start_day <= 2
            THEN wk.plan_day_num2
            ELSE 0
          END
          -- 計画数（3日)
        , CASE WHEN v_start_day <= 3
            THEN wk.plan_day_num3
            ELSE 0
          END
          -- 計画数（4日)
        , CASE WHEN v_start_day <= 4
            THEN wk.plan_day_num4
            ELSE 0
          END
          -- 計画数（5日)
        , CASE WHEN v_start_day <= 5
            THEN wk.plan_day_num5
            ELSE 0
          END
          -- 計画数（6日)
        , CASE WHEN v_start_day <= 6
            THEN wk.plan_day_num6
            ELSE 0
          END
          -- 計画数（7日)
        , CASE WHEN v_start_day <= 7
            THEN wk.plan_day_num7
            ELSE 0
          END
          -- 計画数（8日)
        , CASE WHEN v_start_day <= 8
            THEN wk.plan_day_num8
            ELSE 0
          END
          -- 計画数（9日)
        , CASE WHEN v_start_day <= 9
            THEN wk.plan_day_num9
            ELSE 0
          END
          -- 計画数（10日)
        , CASE WHEN v_start_day <= 10
            THEN wk.plan_day_num10
            ELSE 0
          END
          -- 計画数（11日)
        , CASE WHEN v_start_day <= 11
            THEN wk.plan_day_num11
            ELSE 0
          END
          -- 計画数（12日)
        , CASE WHEN v_start_day <= 12
            THEN wk.plan_day_num12
            ELSE 0
          END
          -- 計画数（13日)
        , CASE WHEN v_start_day <= 13
            THEN wk.plan_day_num13
            ELSE 0
          END
          -- 計画数（14日)
        , CASE WHEN v_start_day <= 14
            THEN wk.plan_day_num14
            ELSE 0
          END
          -- 計画数（15日)
        , CASE WHEN v_start_day <= 15
            THEN wk.plan_day_num15
            ELSE 0
          END
          -- 計画数（16日)
        , CASE WHEN v_start_day <= 16
            THEN wk.plan_day_num16
            ELSE 0
          END
          -- 計画数（17日)
        , CASE WHEN v_start_day <= 17
            THEN wk.plan_day_num17
            ELSE 0
          END
          -- 計画数（18日)
        , CASE WHEN v_start_day <= 18
            THEN wk.plan_day_num18
            ELSE 0
          END
          -- 計画数（19日)
        , CASE WHEN v_start_day <= 19
            THEN wk.plan_day_num19
            ELSE 0
          END
          -- 計画数（20日)
        , CASE WHEN v_start_day <= 20
            THEN wk.plan_day_num20
            ELSE 0
          END
          -- 計画数（21日)
        , CASE WHEN v_start_day <= 21
            THEN wk.plan_day_num21
            ELSE 0
          END
          -- 計画数（22日)
        , CASE WHEN v_start_day <= 22
            THEN wk.plan_day_num22
            ELSE 0
          END
          -- 計画数（23日)
        , CASE WHEN v_start_day <= 23
            THEN wk.plan_day_num23
            ELSE 0
          END
          -- 計画数（24日)
        , CASE WHEN v_start_day <= 24
            THEN wk.plan_day_num24
            ELSE 0
          END
          -- 計画数（25日)
        , CASE WHEN v_start_day <= 25
            THEN wk.plan_day_num25
            ELSE 0
          END
          -- 計画数（26日)
        , CASE WHEN v_start_day <= 26
            THEN wk.plan_day_num26
            ELSE 0
          END
          -- 計画数（27日)
        , CASE WHEN v_start_day <= 27
            THEN wk.plan_day_num27
            ELSE 0
          END
          -- 計画数（28日)
        , CASE WHEN v_start_day <= 28
            THEN wk.plan_day_num28
            ELSE 0
          END
          -- 計画数（29日)
        , CASE WHEN v_start_day <= 29
            THEN wk.plan_day_num29
            ELSE 0
          END
          -- 計画数（30日)
        , CASE WHEN v_start_day <= 30
            THEN wk.plan_day_num30
            ELSE 0
          END
          -- 計画数（31日)
        , CASE WHEN v_start_day <= 31
            THEN wk.plan_day_num31
            ELSE 0
          END 
        , TRUNC(SYSDATE)                             -- タイムスタンプ日付
        , TO_CHAR(SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ登録日時
        , c_program_name                             -- データ登録元プログラム
        , g_exe_user_id                              -- データ登録元リソース
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
        , c_program_name                             -- データ更新元プログラム
        , g_exe_user_id                              -- データ更新元リソース
    );
  
  -- 処理件数の設定
  p_out_count := SQL%ROWCOUNT;
  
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
    
    g_debug_buffer := 'PROFOURS生産計画IFテーブル登録・更新でエラー発生 ';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0348').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_insert_update_if_table;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : PROFOURS生産計画IFテーブルの空レコード取得
  概要   : 初期化したPROFOURSの生産計画をIFテーブルのレコードを返す
  名前   : fn_get_new_plam_if_rec
--------------------------------------------------------------------------------
  パラメタ一覧
      なし
--------------------------------------------------------------------------------
  戻り値
      PROFOURS生産計画IFテーブルのレコード(初期化済)
*******************************************************************************/
FUNCTION fn_get_new_plam_if_rec
RETURN c_s502d%ROWTYPE
IS
  v_wk  c_s502d%ROWTYPE;
BEGIN
  
  v_wk.ccn            := c_null_string;
  v_wk.budget_group   := c_null_string;
  v_wk.plan_yyyymm    := c_null_string;
  v_wk.item           := c_null_string;
  v_wk.revision       := c_null_string;
  v_wk.plan_day_num1  := 0;
  v_wk.plan_day_num2  := 0;
  v_wk.plan_day_num3  := 0;
  v_wk.plan_day_num4  := 0;
  v_wk.plan_day_num5  := 0;
  v_wk.plan_day_num6  := 0;
  v_wk.plan_day_num7  := 0;
  v_wk.plan_day_num8  := 0;
  v_wk.plan_day_num9  := 0;
  v_wk.plan_day_num10 := 0;
  v_wk.plan_day_num11 := 0;
  v_wk.plan_day_num12 := 0;
  v_wk.plan_day_num13 := 0;
  v_wk.plan_day_num14 := 0;
  v_wk.plan_day_num15 := 0;
  v_wk.plan_day_num16 := 0;
  v_wk.plan_day_num17 := 0;
  v_wk.plan_day_num18 := 0;
  v_wk.plan_day_num19 := 0;
  v_wk.plan_day_num20 := 0;
  v_wk.plan_day_num21 := 0;
  v_wk.plan_day_num22 := 0;
  v_wk.plan_day_num23 := 0;
  v_wk.plan_day_num24 := 0;
  v_wk.plan_day_num25 := 0;
  v_wk.plan_day_num26 := 0;
  v_wk.plan_day_num27 := 0;
  v_wk.plan_day_num28 := 0;
  v_wk.plan_day_num29 := 0;
  v_wk.plan_day_num30 := 0;
  v_wk.plan_day_num31 := 0;
  v_wk.user_alpha1    := c_null_string;
  v_wk.user_alpha2    := c_null_string;
  v_wk.user_alpha3    := c_null_string;
  v_wk.user_num1      := 0;
  v_wk.user_num2      := 0;
  v_wk.user_num3      := 0;
  v_wk.user_date      := NULL;
  v_wk.user_time      := c_null_string;
  v_wk.lock_date      := NULL;
  v_wk.lock_time      := c_null_string;
  v_wk.insert_dtm     := c_null_string;
  v_wk.insert_program := c_null_string;
  v_wk.insert_id      := c_null_string;
  v_wk.update_dtm     := c_null_string;
  v_wk.update_program := c_null_string;
  v_wk.update_id      := c_null_string;
  
  RETURN v_wk;
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END fn_get_new_plam_if_rec;



/*******************************************************************************
  タイプ : プロシジャ
  機能   : PROFOURS生産計画IFの削除
  概要   : PROFOURS生産計画IFから生産計画が１ヶ月間「0」のデータを削除する。
  名前   : pr_delete_if_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn               IN   VARCHAR2           -- 会社コード
  , p_yyyymm            IN   VARCHAR2           -- 取込年月
  , p_budget_group      IN   VARCHAR2           -- 予算単位コード
  , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
  , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_delete_if_data(
    p_ccn               IN   VARCHAR2           -- 会社コード
  , p_yyyymm            IN   VARCHAR2           -- 取込年月
  , p_budget_group      IN   VARCHAR2           -- 予算単位コード
  , p_out_message_cd    OUT  VARCHAR2           -- メッセージコード
  , p_out_result        OUT  VARCHAR2           -- 処理結果コード
  , p_out_exe_flg       OUT  BOOLEAN            -- 処理継続フラグ
)
IS
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_delete_if_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  DELETE
  FROM
    c_s502d trn
  WHERE
        trn.ccn             =  p_ccn         -- 会社コード
    AND trn.plan_yyyymm     =  p_yyyymm
    AND trn.budget_group LIKE  p_budget_group || '%'
    AND (   trn.plan_day_num1
          + trn.plan_day_num2
          + trn.plan_day_num3
          + trn.plan_day_num4
          + trn.plan_day_num5
          + trn.plan_day_num6
          + trn.plan_day_num7
          + trn.plan_day_num8
          + trn.plan_day_num9
          + trn.plan_day_num10
          + trn.plan_day_num11
          + trn.plan_day_num12
          + trn.plan_day_num13
          + trn.plan_day_num14
          + trn.plan_day_num15
          + trn.plan_day_num16
          + trn.plan_day_num17
          + trn.plan_day_num18
          + trn.plan_day_num19
          + trn.plan_day_num20
          + trn.plan_day_num21
          + trn.plan_day_num22
          + trn.plan_day_num23
          + trn.plan_day_num24
          + trn.plan_day_num25
          + trn.plan_day_num26
          + trn.plan_day_num27
          + trn.plan_day_num28
          + trn.plan_day_num29
          + trn.plan_day_num30
          + trn.plan_day_num31
        ) = 0
     AND NOT EXISTS ( SELECT * 
                        FROM item_ccn mst
                       WHERE mst.ccn      =  trn.ccn
                         AND mst.item     =  trn.item
                         AND mst.revision =  trn.revision
                    )
  ;
  
  g_debug_buffer := '  ■生産計画１ヶ月間「0」品目マスタなしレコード削除';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  g_debug_buffer := '      PROFOURS生産計画IF[C_S502D]削除件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  
  p_out_message_cd  := NULL;
  p_out_result      := g_const_char('c_result_normal').val;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    g_debug_buffer := 'PROFOURS生産計画IF[C_S502D]の削除に失敗しました。';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer);
    RAISE;
END pr_delete_if_data;


END C_S0702Q;
/

show error

