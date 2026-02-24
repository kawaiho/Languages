CREATE OR REPLACE PACKAGE C_S0402Q AS 
/*******************************************************************************
  タイプ : パッケージ
  機能   : かんばん発注品部品必要数計算
  概要   : 号口部品表を使用して予算単位毎にかんばん発注品の必要数を計算し、
           かんばん必要数結果を出力する。
  名前   : C_S0402Q
  履歴   :
    2017-10-23  FJ)K.YONEYAMA     新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- かんばん発注品部品必要数計算バッチ(コミットあり)
  PROCEDURE pr_s0402q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2 DEFAULT NULL      -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
  );

  -- かんばん発注品部品必要数計算バッチ(コミットなし)
  PROCEDURE pr_s0402q_sub_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2  DEFAULT NULL     -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
  );
  
END C_S0402Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0402Q AS

  ------------------------------------
  -- グローバル定数定義 （共通)
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0402Q';             -- PG名称
  c_bat_id                    CONSTANT VARCHAR2(6)   := 'S0402B';               -- バッチID
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0402q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0402q_sub_main';   -- コミットなし
  
  ----------------------------
  -- グローバル変数定義(共通）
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
  
  ------------------------------------
  -- グローバル定数定義 （個別)
  -----------------------------------
  -- かんばん起動管理テーブルのステータス
  c_status_run                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_run').val;   -- 実行中
  c_status_err                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_err').val;   -- 異常終了
  c_status_end                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_end').val;   -- 完了(取消も含む）
  
  -- 正展開処理で使用する定数
  c_bom_bcr_type              CONSTANT VARCHAR2(3)   := g_const_char('c_bom_bcr_type').val;        -- BCRタイプ
  c_bom_sort                  CONSTANT VARCHAR2(1)   := g_const_char('c_bom_sort').val;            -- 部品展開結果の並び順
  c_bom_ml                    CONSTANT VARCHAR2(1)   := g_const_char('c_bom_ml').val;              -- 部品展開レベルの指定
  
  -- その他固定値
  c_null_string               CONSTANT VARCHAR2(1)   := g_const_char('c_glovia_null_string').val;  -- 空白文字
  c_rc_code_r                 CONSTANT VARCHAR2(1)   := g_const_char('c_rc_code_r').val;           -- RCコード(R)
  c_flg_y                     CONSTANT VARCHAR2(1)   := g_const_char('c_yes_flg').val;             -- フラグ「Y」
  c_flg_n                     CONSTANT VARCHAR2(1)   := g_const_char('c_no_flg').val;              -- フラグ「N」
  c_topics_item               CONSTANT VARCHAR2(1)   := g_const_char('c_const_atohojyu').val;      -- TOPICS発注品目(後補充)
  
  -- 区分マスタ
  c_kbn_target_zone           CONSTANT VARCHAR2(30)  := g_tbl_div_no('c_div_target_zone').val;     -- コードキー１(かんばん発注対象ゾーン)
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- 計算対象の予算単位取得
  CURSOR cur_mrp_cyc(
      x_ccn            c_x107d.ccn%TYPE        -- 会社コード
  )
  IS
    SELECT
        trn1.ccn                  -- 会社コード
      , trn1.budget_group         -- 予算単位コード
      , trn1.as_of_date           -- 基準日
    FROM
      c_s107d  trn1
    WHERE
          trn1.ccn     = x_ccn    -- 会社コード
      AND trn1.status  = c_flg_y  -- ステータス
    ORDER BY
      trn1.budget_group   ASC
  ;
 
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
  );
  
  -- 予算単位毎の実行開始(正常終了)処理
  PROCEDURE pr_mrp_update(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_budget_group       IN  VARCHAR2  -- IN  予算単位コード
    , p_update_status      IN  VARCHAR2  -- IN  ステータスの更新値
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- かんばん発注品部品必要数を計算する
  PROCEDURE pr_calc_main(
      p_ccn                IN  VARCHAR2      -- IN  会社コード
    , p_budget_group       IN  VARCHAR2      -- IN  予算単位コード
    , p_target_date        IN  DATE          -- IN  対象日付
    , p_out_message_cd     OUT VARCHAR2      -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2      -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN       -- OUT 処理継続フラグ
  );
  
  -- かんばん発注品部品必要数削除処理
  PROCEDURE pr_delte_bom_qty_tbl(
      p_ccn                IN  VARCHAR2      -- IN  会社コード
    , p_budget_group       IN  VARCHAR2      -- IN  予算単位コード
    , p_target_date        IN  DATE          -- IN  対象日付
    , p_out_message_cd     OUT VARCHAR2      -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2      -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN       -- OUT 処理継続フラグ
  );
  
  -- 必要数計算登録処理
  PROCEDURE pr_calc_bom_qty(
      p_ccn                IN  VARCHAR2     -- IN  会社コード
    , p_budget_group       IN  VARCHAR2     -- IN  予算単位コード
    , p_target_date        IN  DATE         -- IN  対象日付
    , p_out_message_cd     OUT VARCHAR2     -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2     -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN      -- OUT 処理継続フラグ
  );
  
  -- 必要数計算版数の取得処理
  FUNCTION fn_get_mps_revision RETURN c_s205d.mps_revision%TYPE;
  
  -- 異常終了登録処理
  PROCEDURE pr_mrp_error(
      p_ccn                IN     VARCHAR2 -- IN     会社コード
    , p_budget_group       IN     VARCHAR2 -- IN     予算単位コード
    , p_out_message_cd     IN OUT VARCHAR2 -- IN OUT メッセージコード
    , p_out_result         IN OUT VARCHAR2 -- IN OUT 処理結果コード
    , p_out_exe_flg        OUT    BOOLEAN  -- OUT    処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん発注品部品必要数計算
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0402q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code            : IN  ジョブコード- 
    p_batch_date          : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory       : IN  ログディレクトリ
    p_user_id             : IN  ユーザID
    p_ccn                 : IN  会社コード
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0402q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2 DEFAULT NULL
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
  pr_s0402q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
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
END pr_s0402q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん発注品部品必要数計算
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0402q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_out_message_cd          : OUT メッセージコード
    p_out_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0402q_sub_main(
    p_job_code                IN  VARCHAR2
  , p_batch_date              IN  VARCHAR2
  , p_log_directory           IN  VARCHAR2
  , p_user_id                 IN  VARCHAR2 DEFAULT NULL
  , p_ccn                     IN  VARCHAR2
  , p_out_message_cd          OUT VARCHAR2
  , p_out_result              OUT VARCHAR2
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
  
  -- ユーザID未設定時はバッチIDに変更
  IF g_exe_user_id IS NULL THEN
    g_exe_user_id := c_bat_id;
  END IF;
  
  -- パラメタ
  g_tbl_input_param(1).key          := 'ジョブコード [p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日 [p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ [p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;
  
  g_tbl_input_param(4).key          := 'ユーザID [p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード [p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  
  IF v_is_true THEN
     -- 主処理
     pr_main(  p_ccn              -- 会社コード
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
END pr_s0402q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 予算単位毎にかんばん発注品の部品必要数を計算する
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn              IN  VARCHAR2
  , p_out_message_cd   OUT VARCHAR2
  , p_out_result       OUT VARCHAR2
)
IS
  v_exe_flg         BOOLEAN := FALSE;      -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_is_true         BOOLEAN := FALSE;
  v_budget_group    c_s107d.budget_group%TYPE := NULL;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  FOR rec IN cur_mrp_cyc(p_ccn)    -- 途中でエラーが発生した場合は処理を終了する
  LOOP
    
    v_budget_group := rec.budget_group;      -- 予算単位コード
    
    -- ■予算単位毎の実行開始処理
    pr_mrp_update( rec.ccn, v_budget_group, c_status_run, p_out_message_cd, p_out_result, v_exe_flg);
    IF NOT v_exe_flg THEN EXIT;
    END IF;
    
    -- ■かんばん発注品部品必要数計算処理（計算結果削除～計算結果登録） ※別トランザクション
    pr_calc_main( rec.ccn, v_budget_group, rec.as_of_date, p_out_message_cd, p_out_result, v_exe_flg);
    IF NOT v_exe_flg THEN EXIT;
    END IF;
    
    -- ■予算単位毎の実行終了処理
    pr_mrp_update( rec.ccn, v_budget_group, c_status_end, p_out_message_cd , p_out_result, v_exe_flg);
    IF NOT v_exe_flg THEN EXIT;
    END IF;
    
  END LOOP;
  
  -- □処理結果の確認
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT ( v_is_true ) THEN
     -- □異常終了結果の登録   ※別トランザクション
     pr_mrp_error( p_ccn, v_budget_group, p_out_message_cd , p_out_result, v_exe_flg);
     RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- ■処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了結果を必ず登録   ※別トランザクション
     pr_mrp_error( p_ccn, v_budget_group, p_out_message_cd , p_out_result, v_exe_flg);
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 予算単位毎の実行開始(正常終了)処理
  概要   : 指定した予算単位を対象にかんばん起動管理テーブルのステータスを更新する。
           ※開始 または 正常終了時の更新
  名前   : pr_mrp_update
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
    p_update_status    : IN  ステータスの更新値
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_mrp_update(
    p_ccn                IN  VARCHAR2
  , p_budget_group       IN  VARCHAR2
  , p_update_status      IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count   BINARY_INTEGER := 0;    -- 更新件数
  v_exe_date_time  DATE := NULL;           -- 実行時間
  ex_no_update     EXCEPTION;              -- ユーザ定義例外(更新件数0件)
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_mrp_update', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 実行時間の計算
  v_exe_date_time := TO_DATE( (TO_CHAR(g_peve_date,'YYYY/MM/DD') || TO_CHAR(SYSDATE,' HH24:MI:SS')), 'YYYY/MM/DD HH24:MI:SS');
  
  -- かんばん起動管理の更新
  UPDATE  c_s107d  trn
     SET  trn.status         = p_update_status  -- ステータス
        , trn.cancel_status  = c_null_string    -- 取消可否ステータス
        , trn.exp_date       = CASE WHEN p_update_status = c_status_run      -- かんばん最終展開日付
                                 THEN v_exe_date_time
                                 ELSE trn.exp_date
                               END
        , trn.lock_date      = TRUNC(SYSDATE)                                -- タイムスタンプ日付
        , trn.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')                  -- タイムスタンプ時刻
        , trn.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , trn.update_program = c_program_name   -- データ更新元プログラム
        , trn.update_id      = g_exe_user_id    -- データ更新元リソース
   WHERE
         trn.ccn             = p_ccn            -- 会社コード
     AND trn.budget_group    = p_budget_group   -- 予算単位コード
  ;
  
  -- 取得件数確認
  v_update_count := SQL%ROWCOUNT;  
  g_buffer := '■かんばん起動管理[C_S107D] 更新件数: ' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  g_buffer := CASE WHEN p_update_status = c_status_run
                THEN '      予算単位: ' || p_budget_group || '「開始]'
                ELSE '      予算単位: ' || p_budget_group || '「終了]'
              END;
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 更新結果確認
  g_is_err := ( v_update_count = 0 );
  IF g_is_err THEN
    -- 更新結果0件はエラーとする
    RAISE ex_no_update;
  ELSE
    -- 処理結果を画面に即時反映する為、正常時はコミットする
    COMMIT;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN ex_no_update THEN  -- < 更新件数0件 > --
    -- エラーメッセージ出力と戻り値設定
    g_buffer := '■かんばん起動管理[C_S107D] の更新に失敗しました。(更新対象データなし)';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      会社コード: ' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        予算単位: ' || p_budget_group;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '  更新ステータス: ' || p_update_status;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0338').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
    
  WHEN OTHERS THEN
    -- エラーメッセージ出力と戻り値設定
    g_buffer := '■かんばん起動管理[C_S107D]の更新に失敗しました。(更新エラー)';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      会社コード: ' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        予算単位: ' || p_budget_group;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '  更新ステータス: ' || p_update_status;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0338').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;

END pr_mrp_update;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん発注品部品必要数計算処理
  概要   : かんばん発注品部品必要数を計算する
  名前   : pr_calc_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
    p_target_date      : IN  対象日付
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_calc_main(
    p_ccn                IN  VARCHAR2
  , p_budget_group       IN  VARCHAR2
  , p_target_date        IN  DATE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  /**** 【自立型トランザクション】( 当処理のみ別のトランザクションで制御される )**/
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_calc_main', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- ◇かんばん発注品部品必要数削除処理
  pr_delte_bom_qty_tbl( p_ccn, p_budget_group, p_target_date, p_out_message_cd, p_out_result, p_out_exe_flg);
  IF NOT p_out_exe_flg THEN
    ROLLBACK;
    RETURN;
  END IF;
  
  -- ◇必要数計算登録処理
  pr_calc_bom_qty( p_ccn, p_budget_group, p_target_date, p_out_message_cd, p_out_result, p_out_exe_flg);
  IF NOT p_out_exe_flg THEN
    ROLLBACK;
    RETURN;
  END IF;
  
  -- 別トランザクションの為、コミット
  COMMIT;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END pr_calc_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん発注品部品必要数削除処理
  概要   : 指定した予算単位と対象日付を対象にかんばん発注品部品必要数テーブルを
           削除する。
  名前   : pr_delte_bom_qty_tbl
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
    p_target_date      : IN  対象日付
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_delte_bom_qty_tbl(
    p_ccn                IN  VARCHAR2
  , p_budget_group       IN  VARCHAR2
  , p_target_date        IN  DATE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_delete_count   BINARY_INTEGER := 0;    -- 削除件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_delte_bom_qty_tbl', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- かんばん発注品部品必要数結果の削除
  DELETE FROM  c_s201d  trn
        WHERE  trn.ccn          = p_ccn           -- 会社コード
          AND  trn.budget_group = p_budget_group  -- 予算単位コード
          AND  trn.start_date  >= p_target_date   -- 必要日
  ;
  
  -- 取得件数確認
  v_delete_count := SQL%ROWCOUNT;
  
  g_buffer := '■かんばん発注品部品必要数結果[C_S201D] 削除件数：' || TO_CHAR(v_delete_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  g_buffer := '    予算単位: ' || p_budget_group;
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  g_buffer := '      基準日: ' || TO_CHAR( p_target_date, 'YYYY/MM/DD') || ' 以降';
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- エラーメッセージ出力と戻り値設定
    g_buffer := '■かんばん発注品部品必要数結果[C_S201D]の削除処理に失敗しました。';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '    会社コード: ' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      予算単位: ' || p_budget_group;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        基準日: ' || TO_CHAR( p_target_date, 'YYYY/MM/DD') || ' 以降';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0340').val;
    p_out_result     := g_const_char('c_result_error').val;
    
    RETURN;

END pr_delte_bom_qty_tbl;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 必要数計算登録処理
  概要   : かんばん発注品部品必要数を計算し、計算結果テーブルに登録する
  名前   : pr_calc_bom_qty
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
    p_target_date      : IN  対象日付
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_calc_bom_qty(
    p_ccn                IN  VARCHAR2
  , p_budget_group       IN  VARCHAR2
  , p_target_date        IN  DATE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  --------------
  -- カーソル --
  --------------
  -- かんばん発注品対象となる品目を取得するカーソル
  CURSOR cur_kanban_item(
      p_ccn            c_a105d.ccn%TYPE           -- 会社コード
    , p_budget_group   c_x113d.budget_group%TYPE  -- 予算単位コード
    , p_target_date    rp_sched.rp_date%TYPE      -- 計画基準日
  )
  IS
    SELECT
        mst1.ccn              -- 会社コード
      , mst2.budget_group     -- 予算単位コード
      , rp.item               -- 品目
      , rp.revision           -- 版数
      , rp.rp_date            -- 計画日付
      , rp.rp_qty             -- 計画数
    FROM
      RP_SCHED  rp
      INNER JOIN  c_a105d  mst1   -- [外付品目マスタ]
       ON  mst1.ccn             = rp.ccn                  -- 会社コード
      AND  mst1.item            = rp.item                 -- 品目
      AND  mst1.revision        = rp.revision             -- 版数
      INNER JOIN  c_a120d  kbn1   -- [区分明細マスタ]
        ON  kbn1.ccn            = mst1.ccn                  -- 会社コード
       AND  kbn1.div_no         = c_kbn_target_zone         -- 区分コード
       AND  kbn1.free_alpha1    = SUBSTR( mst1.user_alpha1, 1, 4 )       -- ゾーンコード
      INNER JOIN  c_x113d  mst2   -- [予算単位マスタ]
        ON  mst2.ccn            = rp.ccn                                 -- 会社コード
       AND  mst2.mas_loc        = rp.mas_loc                             -- マスタロケーション
       AND  mst2.budget_group   = TRIM( SUBSTR( rp.user_alpha1, 1,8 ) )  -- 予算単位コード
     WHERE  rp.ccn            = p_ccn                                    -- 会社コード
       AND  TRIM( SUBSTR( rp.user_alpha1, 1,8 ) ) = p_budget_group       -- 予算単位コード
       AND  rp.rp_date       >= p_target_date                            -- 計画日
       AND  rp.rp_rc_code     = c_rc_code_r                              -- RCコード(R固定)
     ORDER BY
         rp.rp_date   ASC
       , rp.item      ASC
       , rp.revision  ASC
  ;
  
  -- 正展開した結果(部品表)を取得するカーソル
  CURSOR cur_bom_item(
      p_ccn           c_s101d.ccn%TYPE            -- 会社コード
    , p_budget_group  c_s101d.budget_group%TYPE   -- 予算単位コード
    , p_process_id    s_mlbom.process_id%TYPE     -- プロセスID
    , p_rp_date       RP_SCHED.rp_date%TYPE       -- 計画基準日
  )
  IS
    SELECT
        mst1.ccn                                  -- 会社コード
      , mst1.vendor                               -- 仕入先コード
      , mst1.ven_loc                              -- 仕入先LOC
      , mst1.factory_div                          -- 仕入先工区
      , mst1.recv                                 -- 受入
      , mst1.ship_loc                             -- 出荷場
      , mst1.item      AS  bom_item               -- 部品表の品目
      , mst1.revision  AS  bom_revision           -- 部品表の版数
      , mst1.budget_group                         -- 予算単位コード
      , MIN( bom.sml_bom_key ) AS sml_bom_key     -- ワークキー
      , SUM( bom.qty ) AS qty                     -- 員数
      , mst3.stock_um                             -- 在庫単位
      , mst3.buy_um                               -- 購買単位
      , mst2.mas_loc                              -- マスタロケーション
    FROM
      c_s101d  mst1              /* 手配マスタ       */
      INNER JOIN c_s103d  mst2   /* 手配仕入先マスタ */
       ON  mst2.ccn         = mst1.ccn           -- 会社コード
      AND  mst2.vendor      = mst1.vendor        -- 仕入先コード
      AND  mst2.ven_loc     = mst1.ven_loc       -- 仕入先LOC
      AND  mst2.factory_div = mst1.factory_div   -- 出荷場
      AND  mst2.recv        = mst1.recv          -- 受入
      INNER JOIN s_mlbom  bom
       ON  bom.item        = mst1.item
      AND  bom.revision    = mst1.revision
      INNER JOIN item_ccn mst3
       ON  mst3.ccn        = mst1.ccn
      AND  mst3.item       = mst1.item
      AND  mst3.revision   = mst1.revision
    WHERE
           mst1.ccn          = p_ccn              -- 会社コード
      AND  mst1.budget_group = p_budget_group     -- 予算単位コード
      AND  mst1.delv_type    = c_topics_item      -- 納入区分(後補充)
      AND  p_rp_date BETWEEN mst1.effbeg_date AND mst1.effend_date
      AND  bom.process_id    = p_process_id
      AND  NOT ( mst3.make   = c_flg_y )
      AND  mst1.effbeg_date BETWEEN mst2.effbeg_date  -- 仕入先マスタの適用日
                                AND mst2.effend_date
    GROUP BY
        mst1.ccn                 -- 会社コード
      , mst1.vendor              -- 仕入先コード
      , mst1.ven_loc             -- 仕入先LOC
      , mst1.factory_div         -- 仕入先工区
      , mst1.recv                -- 受入
      , mst1.ship_loc            -- 出荷場
      , mst1.item                -- 部品表の品目
      , mst1.revision            -- 部品表の版数
      , mst1.budget_group        -- 予算単位コード
      , mst3.stock_um            -- 在庫単位
      , mst3.buy_um              -- 購買単位
      , mst2.mas_loc             -- マスタロケーション
    ORDER BY
      MIN( bom.sml_bom_key )  ASC
  ;
  ------------------
  -- コレクション --
  ------------------
  -- 部品必要数で必要な部品情報(正展開結果)を保持するコレクション
  TYPE tbl_rec_bom_type  IS TABLE OF cur_bom_item%ROWTYPE INDEX BY BINARY_INTEGER;
  v_tbl_bom           tbl_rec_bom_type;
  
  -- かんばん発注品部品必要数結果コレクション(履歴も同じ作りなので共用する）)
  TYPE tbl_rec_s201d_type  IS TABLE OF c_s201d%ROWTYPE INDEX BY BINARY_INTEGER;
  v_tbl_s201d  tbl_rec_s201d_type;
  
  --------------
  --   変数   --
  --------------
  v_process_id        VARCHAR2(8) := 0;           -- 正展開処理で使うプロセスID
  v_set_mps_revision  c_s201d.mps_revision%TYPE;  -- 登録する計算版数
  v_bulk_size         BINARY_INTEGER := 50;       -- 一度に処理する件数
  
  v_count_s201d       BINARY_INTEGER := 0;        -- かんばん発注品部品必要数結果テーブルの登録件数
  v_count_s205d       BINARY_INTEGER := 0;        -- かんばん発注品部品必要数結果履歴テーブルの登録件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_calc_bom_qty', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 計算版数の取得
  v_set_mps_revision := fn_get_mps_revision + 1;
  
  FOR rec IN cur_kanban_item( p_ccn, p_budget_group, p_target_date)
  LOOP
    
    -- プロセスIDの取得
    v_process_id := C_S9910Q.fn_get_seq_nextval;
    
    -- 部品表の正展開処理
    BEGIN
       C_X9105Q.MAIN(   v_process_id    -- プロセスID
                      , rec.ccn         -- 会社コード
                      , rec.item        -- 品目
                      , rec.revision    -- 版数
                      , c_bom_bcr_type  -- BCR種別
                      , c_null_string   -- BCR_ALT
                      , '1'             -- 構成数('1'で固定 )
                      , c_null_string   -- 未使用項目
                      , c_null_string   -- 未使用項目
                      , rec.rp_date     -- 有効日
                      , c_null_string   -- 未使用項目
                      , c_null_string   -- 未使用項目
                      , c_null_string   -- 未使用項目
                      , c_flg_y         -- ファントム品の透過有無(Y or N)
                      , c_null_string   -- 部品展開レベル(1段階 or 多段階)
                      , c_null_string   -- 未使用項目
                    );
    
    g_buffer := '【正展開処理完了】プロセスID: ' || v_process_id;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);
    
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        g_buffer := '■正展開処理が行われませんでした。(展開結果0件・有効データなし)';
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '        プロセスID: ' || v_process_id;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '        会社コード: ' || rec.ccn;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '              品目: ' || rec.item;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '              版数: ' || rec.revision;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '           BCR種別: ' || c_bom_bcr_type;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '            構成数: ' || '1';
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '            有効日: ' || TO_CHAR(rec.rp_date ,'YYYY/MM/DD');
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := 'ファントム品の透過: ' || c_flg_y;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        RAISE;
      WHEN OTHERS THEN
        g_buffer := '■正展開処理に失敗しました。';
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '        プロセスID: ' || v_process_id;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '        会社コード: ' || rec.ccn;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '              品目: ' || rec.item;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '              版数: ' || rec.revision;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '           BCR種別: ' || c_bom_bcr_type;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '            構成数: ' || '1';
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '            有効日: ' || TO_CHAR(rec.rp_date ,'YYYY/MM/DD');
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := 'ファントム品の透過: ' || c_flg_y;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        g_buffer := '    【未使用項目】: ' || c_null_string;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
        
        RAISE;
    END;
    
    -- 発注部品必要数を計算し、登録する
    OPEN cur_bom_item( rec.ccn, rec.budget_group, v_process_id, rec.rp_date);
    LOOP
      -- カーソルから１行取り出す(取り出した件数が0件で終了する）
      FETCH cur_bom_item  BULK COLLECT  INTO v_tbl_bom LIMIT v_bulk_size; 
      EXIT WHEN v_tbl_bom.COUNT = 0;
      
      -- 登録テーブルの初期化
      v_tbl_s201d.DELETE;
      
      -- バルクインサート処理
      FOR i in 1 .. v_tbl_bom.COUNT
      LOOP
         -- 登録データ作成
        /** かんばん発注品部品必要数結果 **/
       
        v_tbl_s201d(i).ccn             := v_tbl_bom(i).ccn;                            -- 会社コード
        v_tbl_s201d(i).vendor          := v_tbl_bom(i).vendor;                         -- 仕入先コード
        v_tbl_s201d(i).ven_loc         := v_tbl_bom(i).ven_loc;                        -- 仕入先LOC
        v_tbl_s201d(i).factory_div     := v_tbl_bom(i).factory_div;                    -- 仕入先工区
        v_tbl_s201d(i).recv            := v_tbl_bom(i).recv;                           -- 受入
        v_tbl_s201d(i).ship_loc        := CASE WHEN TRIM( v_tbl_bom(i).ship_loc ) = ''    -- 出荷場
                                                  THEN  LPAD(c_null_string, c_null_string, 3 )  --    未設定時は全て' 'で埋める
                                                  ELSE  v_tbl_bom(i).ship_loc                   --    上記以外は設定された値
                                                END;
        
        v_tbl_s201d(i).parent_item     := rec.item;                                    -- 親品目         := 計画の品目
        v_tbl_s201d(i).parent_revision := rec.revision;                                -- 親品目版数     :=       版数
        v_tbl_s201d(i).item            := v_tbl_bom(i).bom_item;                       -- 品目           := 部品表の品目
        v_tbl_s201d(i).revision        := v_tbl_bom(i).bom_revision;                   -- 版数           :=       版数
        
        v_tbl_s201d(i).mps_yymm        := TO_CHAR(g_peve_date, 'YYYYMM');              -- 必要数計算年月 := 業務日付の年月
        v_tbl_s201d(i).mps_revision    := v_set_mps_revision;                          -- 必要数計算版数 := 計算版数の取得結果(ファンクション)
        v_tbl_s201d(i).start_date      := rec.rp_date;                                 -- 必要日 := 計画日
        
        v_tbl_s201d(i).ord_qty         := rec.rp_qty * v_tbl_bom(i).qty;               -- 必要数 := 計画数 × 員数
                                                                                       -- 必要数 × 共通で取得した係数(在庫単位→購買単位)
        v_tbl_s201d(i).ord_qty         := v_tbl_s201d(i).ord_qty * C_X9110Q.fn_get_um_itm_scalar(   v_tbl_bom(i).bom_item        -- 品目
                                                                                                  , v_tbl_bom(i).bom_revision    -- 版数
                                                                                                  , v_tbl_bom(i).stock_um        -- 変換元単位(在庫単位)
                                                                                                  , v_tbl_bom(i).buy_um          -- 変換先単位(購買単位)
                                                                                                );
        
        v_tbl_s201d(i).budget_group    := v_tbl_bom(i).budget_group;                   -- 予算単位コード
        v_tbl_s201d(i).sml_bom_key     := v_tbl_bom(i).sml_bom_key;                    -- BOMワークキー
        v_tbl_s201d(i).mas_loc         := v_tbl_bom(i).mas_loc;                        -- マスタロケーション
        
        v_tbl_s201d(i).lock_date       := TRUNC(SYSDATE);                              -- タイムスタンプ日付
        v_tbl_s201d(i).lock_time       := TO_CHAR(SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
        v_tbl_s201d(i).insert_dtm      := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
        v_tbl_s201d(i).insert_program  := c_program_name;                              -- データ登録元プログラム
        v_tbl_s201d(i).insert_id       := g_exe_user_id;                               -- データ登録元リソース
        v_tbl_s201d(i).update_dtm      := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
        v_tbl_s201d(i).update_program  := c_program_name;                              -- データ更新元プログラム
        v_tbl_s201d(i).update_id       := g_exe_user_id;                               -- データ更新元リソース
        
     END LOOP;
     
     -- かんばん発注品部品必要数結果テーブルの登録
     BEGIN
       FORALL j in 1 .. v_tbl_s201d.COUNT
          INSERT INTO c_s201d(
               ccn                              -- 会社コード
             , vendor                           -- 仕入先コード
             , ven_loc                          -- 仕入先LOC
             , factory_div                      -- 仕入先工区
             , recv                             -- 受入
             , ship_loc                         -- 出荷場
             , parent_item                      -- 親品目
             , parent_revision                  -- 親品目版数
             , item                             -- 品目
             , revision                         -- 版数
             , mps_yymm                         -- 必要数計算年月
             , mps_revision                     -- 必要数計算版数
             , start_date                       -- 必要日
             , ord_qty                          -- 必要数
             , budget_group                     -- 予算単位コード
             , sml_bom_key                      -- BOMワークキー
             , mas_loc                          -- マスタロケーション
             , lock_date                        -- タイムスタンプ日付
             , lock_time                        -- タイムスタンプ時刻
             , insert_dtm                       -- データ登録日時
             , insert_program                   -- データ登録元プログラム
             , insert_id                        -- データ登録元リソース
             , update_dtm                       -- データ更新日時
             , update_program                   -- データ更新元プログラム
             , update_id                        -- データ更新元リソース
          ) VALUES
          (   v_tbl_s201d(j).ccn                -- 会社コード
            , v_tbl_s201d(j).vendor             -- 仕入先コード
            , v_tbl_s201d(j).ven_loc            -- 仕入先LOC
            , v_tbl_s201d(j).factory_div        -- 仕入先工区
            , v_tbl_s201d(j).recv               -- 受入
            , v_tbl_s201d(j).ship_loc           -- 出荷場
            , v_tbl_s201d(j).parent_item        -- 親品目
            , v_tbl_s201d(j).parent_revision    -- 親品目版数
            , v_tbl_s201d(j).item               -- 品目
            , v_tbl_s201d(j).revision           -- 版数
            , v_tbl_s201d(j).mps_yymm           -- 必要数計算年月
            , v_tbl_s201d(j).mps_revision       -- 必要数計算版数
            , v_tbl_s201d(j).start_date         -- 必要日
            , v_tbl_s201d(j).ord_qty            -- 必要数
            , v_tbl_s201d(j).budget_group       -- 予算単位コード
            , v_tbl_s201d(j).sml_bom_key        -- BOMワークキー
            , v_tbl_s201d(j).mas_loc            -- マスタロケーション
            , v_tbl_s201d(j).lock_date          -- タイムスタンプ日付
            , v_tbl_s201d(j).lock_time          -- タイムスタンプ時刻
            , v_tbl_s201d(j).insert_dtm         -- データ登録日時
            , v_tbl_s201d(j).insert_program     -- データ登録元プログラム
            , v_tbl_s201d(j).insert_id          -- データ登録元リソース
            , v_tbl_s201d(j).update_dtm         -- データ更新日時
            , v_tbl_s201d(j).update_program     -- データ更新元プログラム
            , v_tbl_s201d(j).update_id          -- データ更新元リソース
          );
     EXCEPTION
       WHEN OTHERS THEN
         -- 異常時の処理
         IF (cur_bom_item%ISOPEN) THEN
           CLOSE cur_bom_item;
         END IF;
         -- ログ出力
         g_buffer := SUBSTR( SQLERRM, 1, 255 );
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         
         g_buffer := '会社コード     : ' || p_ccn ;
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         g_buffer := '予算単位コード : ' || p_budget_group ;
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         g_buffer := '対象日付       : ' || TO_CHAR(p_target_date,'YYYY/MM/DD');
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         g_buffer := '計算版数       : ' || TO_CHAR(v_set_mps_revision);
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         
         -- 戻り値を設定して処理を終了
         p_out_message_cd := g_msg_id('c_msg_id_E0303').val;
         p_out_result     := g_const_char('c_result_error').val;
        RETURN;
     END;
     
     -- 処理件数カウントアップ
     v_count_s201d := v_count_s201d + v_tbl_s201d.COUNT;
     
     -- かんばん発注品部品必要数結果履歴テーブルの登録
     BEGIN
       FORALL j in 1 .. v_tbl_s201d.COUNT
          INSERT INTO c_s205d(
               ccn                                    -- 会社コード
             , vendor                                 -- 仕入先コード
             , ven_loc                                -- 仕入先LOC
             , factory_div                            -- 仕入先工区
             , recv                                   -- 受入
             , ship_loc                               -- 出荷場
             , parent_item                            -- 親品目
             , parent_revision                        -- 親品目版数
             , item                                   -- 品目
             , revision                               -- 版数
             , mps_yymm                               -- 必要数計算年月
             , mps_revision                           -- 必要数計算版数
             , start_date                             -- 必要日
             , ord_qty                                -- 必要数
             , budget_group                           -- 予算単位コード
             , sml_bom_key                            -- BOMワークキー
             , mas_loc                                -- マスタロケーション
             , lock_date                              -- タイムスタンプ日付
             , lock_time                              -- タイムスタンプ時刻
             , insert_dtm                             -- データ登録日時
             , insert_program                         -- データ登録元プログラム
             , insert_id                              -- データ登録元リソース
             , update_dtm                             -- データ更新日時
             , update_program                         -- データ更新元プログラム
             , update_id                              -- データ更新元リソース
          ) VALUES
          (   v_tbl_s201d(j).ccn                -- 会社コード
            , v_tbl_s201d(j).vendor             -- 仕入先コード
            , v_tbl_s201d(j).ven_loc            -- 仕入先LOC
            , v_tbl_s201d(j).factory_div        -- 仕入先工区
            , v_tbl_s201d(j).recv               -- 受入
            , v_tbl_s201d(j).ship_loc           -- 出荷場
            , v_tbl_s201d(j).parent_item        -- 親品目
            , v_tbl_s201d(j).parent_revision    -- 親品目版数
            , v_tbl_s201d(j).item               -- 品目
            , v_tbl_s201d(j).revision           -- 版数
            , v_tbl_s201d(j).mps_yymm           -- 必要数計算年月
            , v_tbl_s201d(j).mps_revision       -- 必要数計算版数
            , v_tbl_s201d(j).start_date         -- 必要日
            , v_tbl_s201d(j).ord_qty            -- 必要数
            , v_tbl_s201d(j).budget_group       -- 予算単位コード
            , v_tbl_s201d(j).sml_bom_key        -- BOMワークキー
            , v_tbl_s201d(j).mas_loc            -- マスタロケーション
            , v_tbl_s201d(j).lock_date          -- タイムスタンプ日付
            , v_tbl_s201d(j).lock_time          -- タイムスタンプ時刻
            , v_tbl_s201d(j).insert_dtm         -- データ登録日時
            , v_tbl_s201d(j).insert_program     -- データ登録元プログラム
            , v_tbl_s201d(j).insert_id          -- データ登録元リソース
            , v_tbl_s201d(j).update_dtm         -- データ更新日時
            , v_tbl_s201d(j).update_program     -- データ更新元プログラム
            , v_tbl_s201d(j).update_id          -- データ更新元リソース
          );
     EXCEPTION
       WHEN OTHERS THEN
         -- 異常時の処理
         IF (cur_bom_item%ISOPEN) THEN
           CLOSE cur_bom_item;
         END IF;
         -- ログ出力
         g_buffer := SUBSTR( SQLERRM, 1, 255 );
         C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
         
         -- 戻り値を設定して処理を終了
         p_out_message_cd := g_msg_id('c_msg_id_E0336').val;
         p_out_result     := g_const_char('c_result_error').val;
        RETURN;
      END;
      
       -- 処理件数カウントアップ
      v_count_s205d := v_count_s205d + v_tbl_s201d.COUNT;
      
    END LOOP;
    CLOSE cur_bom_item;
  END LOOP;
  
  g_buffer := '■かんばん発注品部品必要数結果[C_S201D] 登録件数    : ' || TO_CHAR(v_count_s201d);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  g_buffer := '  かんばん発注品部品必要数結果履歴[C_S205D] 登録件数: ' || TO_CHAR(v_count_s205d);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg    := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_calc_bom_qty;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 必要数計算版数の取得処理
  概要   : 業務日付から登録する必要数計算版数を取得する。
  名前   : fn_get_mps_revision
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
--------------------------------------------------------------------------------
  戻り値
    必要数計算版数(登録時に使用する値)
*******************************************************************************/
FUNCTION fn_get_mps_revision RETURN c_s205d.mps_revision%TYPE
IS
  v_return_value   c_s205d.mps_revision%TYPE;    -- 戻り値
BEGIN
  
  -- 必要数計算版数の取得
  SELECT  MAX( trn.mps_revision ) INTO  v_return_value
   FROM   c_s205d  trn
  WHERE   trn.mps_yymm = TO_CHAR( g_peve_date, 'YYYYMM');
  
  RETURN  NVL( v_return_value, 0);
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 0;
  WHEN OTHERS THEN
    g_buffer := '■必要数計算版数の取得に失敗しました。';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      対象年月: ' || TO_CHAR( g_peve_date , 'YYYYMM');
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    RAISE;
END fn_get_mps_revision;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 異常終了登録処理
  概要   : 指定した予算単位を対象にかんばん起動管理テーブルのステータスをエラーで更新する。
  名前   : pr_mrp_error
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN     会社コード
    p_budget_group     : IN     予算単位コード
    p_out_message_cd   : IN OUT メッセージコード
    p_out_result       : IN OUT 処理結果コード
    p_out_exe_flg      : OUT    処理継続フラグ
*******************************************************************************/
PROCEDURE pr_mrp_error(
    p_ccn                IN     VARCHAR2
  , p_budget_group       IN     VARCHAR2
  , p_out_message_cd     IN OUT VARCHAR2
  , p_out_result         IN OUT VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
  /**** 【自立型トランザクション】( 当処理のみ別のトランザクションで制御される )**/
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_update_count   BINARY_INTEGER := 0;    -- 更新件数
  ex_no_update     EXCEPTION;              -- ユーザ定義例外(更新件数0件)
  v_max_try_num    BINARY_INTEGER := 1;    -- 初回失敗時のみ再登録を試す
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_mrp_error', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  g_is_err      := FALSE;
  
  -- セーブポイント(異常終了の結果を登録しないといけない為、更新失敗時はリトライさせる）
  SAVEPOINT RE_START;
  
  -- かんばん起動管理の更新
  UPDATE  c_s107d  trn  SET
          trn.status         = c_status_err     -- ステータス
        , trn.cancel_status  = c_null_string    -- 取消可否ステータス
        , trn.lock_date      = TRUNC(SYSDATE)                  -- タイムスタンプ日付
        , trn.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')    -- タイムスタンプ時刻
        , trn.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')        -- データ更新日時
        , trn.update_program = c_program_name   -- データ更新元プログラム
        , trn.update_id      = g_exe_user_id    -- データ更新元リソース
   WHERE
         trn.ccn             = p_ccn            -- 会社コード
     AND trn.budget_group    = p_budget_group   -- 予算単位コード
  ;
  
  -- 取得件数確認
  v_update_count := SQL%ROWCOUNT;
  
  g_buffer := '■かんばん起動管理[C_S107D](異常終了)更新件数: ' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  g_buffer := '      予算単位: ' || p_budget_group;
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 更新件数 0件はエラーとする
  g_is_err := ( v_update_count = 0 );
  IF g_is_err THEN
    IF v_max_try_num > 0 THEN
      -- 再度、更新を試す
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    ELSE
      RAISE ex_no_update;
    END IF;
  END IF;
  
  -- 当処理のみコミット
  COMMIT;
  
  -- 更新処理は正常終了とログ出力するが
  -- メッセージコードと処理結果は、前処理で異常終了した結果をそのまま返す
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  RETURN;
  
EXCEPTION
  WHEN ex_no_update THEN  -- < 更新件数0件 > --
    -- エラーメッセージ出力と戻り値設定
    g_buffer := '■かんばん起動管理[C_S107D] の更新に失敗しました。(更新対象データなし)';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      会社コード: ' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        予算単位: ' || p_budget_group;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '  更新ステータス: ' || c_status_err;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0338').val;
    p_out_result     := g_const_char('c_result_error').val;
    ROLLBACK;
    
    RETURN;
    
  WHEN OTHERS THEN
    IF v_max_try_num > 0 THEN
      -- 設定した回数まで、更新を試す
      v_max_try_num := v_max_try_num - 1;
      ROLLBACK TO SAVEPOINT RE_START;
    END IF;
    
    -- エラーメッセージ出力と戻り値設定
    g_buffer := '■かんばん起動管理[C_S107D] の更新に失敗しました。(更新エラー)';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      会社コード: ' || p_ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        予算単位: ' || p_budget_group;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '  更新ステータス: ' || c_status_err;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    
    p_out_message_cd := g_msg_id('c_msg_id_E0338').val;
    p_out_result     := g_const_char('c_result_error').val;
    ROLLBACK;
    
    RETURN;

END pr_mrp_error;


END C_S0402Q;
/

show error
