CREATE OR REPLACE PACKAGE C_S0501Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : かんばん設定枚数計算バッチ
  概要   : 生産計画から算出したかんばん発注品の部品必要数結果から
           かんばん設定枚数を計算し、計算結果をかんばん設定枚数計算結果に出力する。
  名前   : C_S0501Q
  履歴   :
    2017-10-12  FJ)M.HATTORI      新規作成  V1.000
    2018-04-16  FJ)M.HATTORI      更新      V1.001
        ・仕入先の納入サイクル、品番の収容数、安全係数が変化する日の設定枚数レコードを作成する
        ・計算対象の検索条件にマスタロケーション(任意)、予算単位(任意)、仕入先(任意)を追加する
*******************************************************************************/

  -- かんばん設定枚数計算バッチ(コミットあり)
  PROCEDURE pr_s0501q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_start_date               IN  c_s202d.start_date%TYPE    -- 計算期間(FROM)
    , p_end_date                 IN  c_s202d.end_date%TYPE      -- 計算期間(TO)
    , p_day_calc_div             IN  VARCHAR2                   -- 日当必要数計算区分
    , p_mas_loc                  IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
    , p_budget_group             IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
    , p_vendor                   IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
    , p_item                     IN  c_s202d.item%TYPE          -- 品目
    , p_revision                 IN  c_s202d.revision%TYPE      -- 版数
    , p_start_ins_flg            IN  VARCHAR2                   -- 計算期間(FROM)データ作成フラグ
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
  );

  -- かんばん設定枚数計算バッチ(コミットなし)
  PROCEDURE pr_s0501q_sub_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_start_date               IN  c_s202d.start_date%TYPE    -- 計算期間(FROM)
    , p_end_date                 IN  c_s202d.end_date%TYPE      -- 計算期間(TO)
    , p_day_calc_div             IN  VARCHAR2                   -- 日当必要数計算区分
    , p_mas_loc                  IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
    , p_budget_group             IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
    , p_vendor                   IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
    , p_item                     IN  c_s202d.item%TYPE          -- 品目
    , p_revision                 IN  c_s202d.revision%TYPE      -- 版数
    , p_start_ins_flg            IN  VARCHAR2                   -- 計算期間(FROM)データ作成フラグ
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
  );

END C_S0501Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0501Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0501Q';             -- PG名称
  c_bat_id                    CONSTANT VARCHAR2(6)   := 'S0501B';               -- バッチID
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0501q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0501q_sub_main';   -- コミットなし
 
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
  /**/ g_exe_user_id               c_s104d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/
  
  c_day_calc_div_ave           CONSTANT VARCHAR2(3)   := '1';                    -- 日当必要数計算区分(平均)
  c_day_calc_div_max           CONSTANT VARCHAR2(3)   := '2';                    -- 日当必要数計算区分(最大)
  c_yes_flg                    CONSTANT VARCHAR2(30)  := g_const_char('c_yes_flg').val;
  c_null_string                CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn                IN  VARCHAR2                     -- IN  会社コード
    , p_start_date         IN  c_s202d.start_date%TYPE      -- IN  計算期間(FROM)
    , p_end_date           IN  c_s202d.end_date%TYPE        -- IN  計算期間(TO)
    , p_day_calc_div       IN  VARCHAR2                     -- IN  日当必要数計算区分
    , p_mas_loc            IN  c_s201d.mas_loc%TYPE         -- マスタロケーション    V1.001
    , p_budget_group       IN  c_s201d.budget_group%TYPE    -- 予算単位              V1.001
    , p_vendor             IN  c_s201d.vendor%TYPE          -- 仕入先                V1.001
    , p_item               IN  c_s202d.item%TYPE            -- IN  品目
    , p_revision           IN  c_s202d.revision%TYPE        -- IN  版数
    , p_start_ins_flg      IN  VARCHAR2                     -- IN  計算期間(FROM)データ作成フラグ
    , p_out_message_cd     OUT VARCHAR2                     -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                     -- OUT 処理結果コード
  );
  
  -- バッチロック制御テーブルの確認処理
  FUNCTION fn_chk_bat_locktbl(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
  )RETURN BOOLEAN;
  
  -- バッチロック制御テーブル開始処理
  PROCEDURE pr_bat_lock_start(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- 計算初期処理
  PROCEDURE pr_init_proc(
      p_odr_start_date     IN     c_s202d.start_date%TYPE     -- IN     計算期間(FROM)
    , p_mas_loc            IN     c_s201d.mas_loc%TYPE        -- IN     マスタロケーション    V1.001
    , p_budget_group       IN     c_s201d.budget_group%TYPE   -- IN     予算単位              V1.001
    , p_vendor             IN     c_s201d.vendor%TYPE         -- IN     仕入先                V1.001
    , p_item               IN     c_s202d.item%TYPE           -- IN     品目
    , p_revision           IN     c_s202d.revision%TYPE       -- IN     版数
    , p_out_odr_end_date   IN OUT c_s202d.end_date%TYPE       -- IN OUT 計算範囲終了
    , p_out_calc_revision  OUT    c_s202d.calc_revision%TYPE  -- OUT    設定枚数計算版数
    , p_out_message_cd     OUT    VARCHAR2                    -- OUT    メッセージコード
    , p_out_result         OUT    VARCHAR2                    -- OUT    処理結果コード
    , p_out_exe_flg        OUT    BOOLEAN                     -- OUT    処理継続フラグ
  );
  
  -- 計算期間(TO)日の設定
  PROCEDURE pr_get_end_date(
      p_odr_start_date     IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_out_odr_end_date   OUT c_s202d.end_date%TYPE      -- OUT 計算期間(TO)
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 今回の計算版数の取得
  PROCEDURE pr_get_calc_revision(
      p_odr_start_date     IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_out_calc_revision  OUT c_s202d.calc_revision%TYPE -- OUT 設定枚数計算版数
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 計算期間の既存データ削除
  PROCEDURE pr_delete_c0202d(
      p_odr_start_date     IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_mas_loc            IN  c_s201d.mas_loc%TYPE       -- IN  マスタロケーション    V1.001
    , p_budget_group       IN  c_s201d.budget_group%TYPE  -- IN  予算単位              V1.001
    , p_vendor             IN  c_s201d.vendor%TYPE        -- IN  仕入先                V1.001
    , p_item               IN  c_s202d.item%TYPE          -- IN  品目
    , p_revision           IN  c_s202d.revision%TYPE      -- IN  版数
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 計算メイン処理
  PROCEDURE pr_main_proc(
      p_ccn                IN  VARCHAR2                   -- IN 会社コード
    , p_odr_start_date     IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_odr_end_date       IN  c_s202d.end_date%TYPE      -- IN  計算期間(TO)
    , p_calc_revision      IN  c_s202d.calc_revision%TYPE -- IN  設定枚数計算版数
    , p_day_calc_div       IN  VARCHAR2                   -- IN  日当必要数計算区分
    , p_mas_loc            IN  c_s201d.mas_loc%TYPE       -- IN  マスタロケーション    V1.001
    , p_budget_group       IN  c_s201d.budget_group%TYPE  -- IN  予算単位              V1.001
    , p_vendor             IN  c_s201d.vendor%TYPE        -- IN  仕入先                V1.001
    , p_item               IN  c_s202d.item%TYPE          -- IN  品目
    , p_revision           IN  c_s202d.revision%TYPE      -- IN  版数
    , p_start_ins_flg      IN  VARCHAR2                   -- IN  計算期間(FROM)データ作成フラグ
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 前回の設定枚数取得
  PROCEDURE pr_get_now_kanban_qty(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_odr_start_date     IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_out_kanban_qty     OUT c_s202d.kan_qty_bef%TYPE   -- OUT かんばん設定枚数(前回)
    , p_out_cycle_day      OUT c_s202d.cycle_day%TYPE     -- OUT サイクル(納入日間隔)(前回)
    , p_out_cycle_freq     OUT c_s202d.cycle_freq%TYPE    -- OUT サイクル(便数)(前回)E
    , p_out_cycle_aft      OUT c_s202d.cycle_aft%TYPE     -- OUT サイクル(遅れ便数)(前回)
    , p_out_acm_qty        OUT c_s202d.acm_qty%TYPE       -- OUT 収容数(前回)
    , p_out_safe_fact      OUT c_s202d.safe_fact%TYPE     -- OUT 安全係数(前回)
    , p_out_link_date      OUT c_s202d.link_date%TYPE     -- OUT 前回TOPICS連携日
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 計算範囲終了の設定
  PROCEDURE pr_set_end_date(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算範囲開始
    , p_odr_end_date       IN  c_s202d.end_date%TYPE      -- IN  計算期間(TO)
    , p_out_end_date       OUT c_s202d.end_date%TYPE      -- OUT 計算範囲終了
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 指定日付範囲にサイクルの変更があるか確認する
  PROCEDURE pr_get_cycle_chg_date(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算範囲開始
    , p_out_end_date       IN OUT c_s202d.end_date%TYPE   -- IN  計算範囲終了
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 指定日付範囲に収容数、安全係数の変更があるか確認する
  PROCEDURE pr_get_acm_qty_chg_date(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_out_end_date       IN OUT c_s202d.end_date%TYPE   -- IN  計算範囲終了
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 指定日付範囲に該当するサイクルを取得する
  PROCEDURE pr_get_cycle(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_end_date           IN  c_s202d.end_date%TYPE      -- IN  計算範囲終了
    , p_out_cycle_day      OUT c_s103d.cycle_day%TYPE     -- OUT サイクル(隔日)
    , p_out_cycle_freq     OUT c_s103d.cycle_freq%TYPE    -- OUT サイクル(1日便数)
    , p_out_cycle_aft      OUT c_s103d.cycle_aft%TYPE     -- OUT サイクル(遅れ便数)
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 指定日付範囲に該当する収容数、安全係数を取得する
  PROCEDURE pr_get_acm_qty(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算期間(FROM)
    , p_end_date           IN  c_s202d.end_date%TYPE      -- IN  計算範囲終了
    , p_out_acm_qty        OUT c_s101d.acm_qty%TYPE       -- OUT 収容数
    , p_out_safe_fact      OUT c_s101d.safe_fact%TYPE     -- OUT 安全係数
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 計算期間のかんばん必要数の取得
  PROCEDURE pr_get_c_s201d_ave(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算範囲開始
    , p_end_date           IN  c_s202d.end_date%TYPE      -- IN  計算範囲終了
    , p_out_sum_ord_qty    OUT c_s201d.ord_qty%TYPE       -- OUT 必要数(合計)
    , p_out_ope_days       OUT c_s202d.ope_days%TYPE      -- OUT データ件数
    , p_out_ord_day_qty    OUT c_s202d.ord_day_qty%TYPE   -- OUT 必要数(日当り)
    , p_out_mps_yymm       OUT c_s202d.mps_yymm%TYPE      -- OUT MAX(必要数計算年月)
    , p_out_mps_revision   OUT c_s202d.mps_revision%TYPE  -- OUT MAX(必要数計算版数)
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- 計算期間のかんばん必要数の取得
  PROCEDURE pr_get_c_s201d_max(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN かんばん設定枚数計算結果テーブル変数
    , p_start_date         IN  c_s202d.start_date%TYPE    -- IN  計算範囲開始
    , p_end_date           IN  c_s202d.end_date%TYPE      -- IN  計算範囲終了
    , p_out_sum_ord_qty    OUT c_s201d.ord_qty%TYPE       -- OUT 必要数(合計)
    , p_out_ope_days       OUT c_s202d.ope_days%TYPE      -- OUT データ件数
    , p_out_ord_day_qty    OUT c_s202d.ord_day_qty%TYPE   -- OUT 必要数(日当り)
    , p_out_mps_yymm       OUT c_s202d.mps_yymm%TYPE      -- OUT MAX(必要数計算年月)
    , p_out_mps_revision   OUT c_s202d.mps_revision%TYPE  -- OUT MAX(必要数計算版数)
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- かんばん設定枚数計算結果追加
  PROCEDURE pr_insert_c_s202d(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- かんばん設定枚数計算結果履歴追加
  PROCEDURE pr_insert_c_s206d(
      p_tbl_c_s202d        IN  c_s202d%ROWTYPE            -- IN  かんばん設定枚数計算結果テーブル変数
    , p_out_message_cd     OUT VARCHAR2                   -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2                   -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN                    -- OUT 処理継続フラグ
  );
  
  -- バッチロック制御テーブル終了処理
  PROCEDURE pr_bat_lock_end(
      p_ccn                IN     VARCHAR2    -- IN  会社コード
    , p_out_message_cd     IN OUT VARCHAR2    -- IN OUT メッセージコード
    , p_out_result         IN OUT VARCHAR2    -- IN OUT 処理結果コード
    , p_out_exe_flg        OUT    BOOLEAN     -- OUT 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん設定枚数計算
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0501q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : ジョブコード- 
    p_batch_date              : バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : ログディレクトリ
    p_user_id                 : ユーザID
    p_ccn                     : 会社コード
    p_start_date              : 計算期間(FROM)
    p_end_date                : 計算期間(TO)
    p_day_calc_div            : 日当必要数計算区分
    p_mas_loc                 : マスタロケーション    V1.001
    p_budget_group            : 予算単位              V1.001
    p_vendor                  : 仕入先                V1.001
    p_item                    : 品目
    p_revision                : 版数
    p_start_ins_flg           : 計算期間(FROM)データ作成フラグ
    p_out_message_cd          : メッセージコード
    p_out_result              : 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0501q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_start_date            IN  c_s202d.start_date%TYPE
  , p_end_date              IN  c_s202d.end_date%TYPE
  , p_day_calc_div          IN  VARCHAR2
  , p_mas_loc               IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group          IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor                IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item                  IN  c_s202d.item%TYPE
  , p_revision              IN  c_s202d.revision%TYPE
  , p_start_ins_flg         IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true    BOOLEAN := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0501q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_start_date
                      , p_end_date
                      , p_day_calc_div
                      , p_mas_loc         -- V1.001
                      , p_budget_group    -- V1.001
                      , p_vendor          -- V1.001
                      , p_item
                      , p_revision
                      , p_start_ins_flg
                      , p_out_message_cd
                      , p_out_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN  ROLLBACK;
                   ELSE  COMMIT;
  END IF;
  
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0501q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん設定枚数計算
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0501q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_start_date              : IN  計算期間(FROM)
    p_end_date                : IN  計算期間(TO)
    p_day_calc_div            : IN  日当必要数計算区分
    p_mas_loc                 : マスタロケーション    V1.001
    p_budget_group            : 予算単位              V1.001
    p_vendor                  : 仕入先                V1.001
    p_item                    : IN  品目
    p_revision                : IN  版数
    p_start_ins_flg           : IN  計算期間(FROM)データ作成フラグ
    p_out_message_cd          : OUT メッセージコード
    p_out_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0501q_sub_main(
    p_job_code                IN  VARCHAR2
  , p_batch_date              IN  VARCHAR2
  , p_log_directory           IN  VARCHAR2
  , p_user_id                 IN  VARCHAR2
  , p_ccn                     IN  VARCHAR2
  , p_start_date              IN  c_s202d.start_date%TYPE
  , p_end_date                IN  c_s202d.end_date%TYPE
  , p_day_calc_div            IN  VARCHAR2
  , p_mas_loc                 IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group            IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor                  IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item                    IN  c_s202d.item%TYPE
  , p_revision                IN  c_s202d.revision%TYPE
  , p_start_ins_flg           IN  VARCHAR2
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
  
  g_tbl_input_param(5).key          := '会社コード    [p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  g_tbl_input_param(6).key          := '計算期間(FROM)    [p_start_date]';
  g_tbl_input_param(6).value        := TO_CHAR(p_start_date,'YYYYMMDD');
  g_tbl_input_param(6).not_null_flg := TRUE;
  
  g_tbl_input_param(7).key          := '計算期間(TO)    [p_end_date]';
  g_tbl_input_param(7).value        := TO_CHAR(p_end_date,'YYYYMMDD');
  g_tbl_input_param(7).not_null_flg := FALSE;
  
  g_tbl_input_param(8).key          := '日当り必要数計算区分 [p_day_calc_div]';
  g_tbl_input_param(8).value        := p_day_calc_div;
  g_tbl_input_param(8).not_null_flg := TRUE;

  g_tbl_input_param(9).key          := 'マスタロケーション [p_mas_loc]';  -- V1.001
  g_tbl_input_param(9).value        := p_mas_loc;
  g_tbl_input_param(9).not_null_flg := FALSE;

  g_tbl_input_param(10).key          := '予算単位 [p_budget_group]';       -- V1.001
  g_tbl_input_param(10).value        := p_budget_group;
  g_tbl_input_param(10).not_null_flg := FALSE;

  g_tbl_input_param(11).key          := '仕入先 [p_vendor]';               -- V1.001
  g_tbl_input_param(11).value        := p_vendor;
  g_tbl_input_param(11).not_null_flg := FALSE;

  g_tbl_input_param(12).key          := '品目 [p_item]';
  g_tbl_input_param(12).value        := p_item;
  g_tbl_input_param(12).not_null_flg := FALSE;

  g_tbl_input_param(13).key          := '版数 [p_revision]';
  g_tbl_input_param(13).value        := p_revision;
  g_tbl_input_param(13).not_null_flg := FALSE;

  g_tbl_input_param(14).key          := '開始基準日データ作成フラグ [p_start_ins_flg]';
  g_tbl_input_param(14).value        := p_start_ins_flg;
  g_tbl_input_param(14).not_null_flg := FALSE;

  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  
  -- パラメタ必須チェックがOKならmain処理をする
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF  v_is_true THEN
    -- 主処理
    pr_main(  p_ccn              -- 会社コード
            , p_start_date       -- 計算期間(FROM)
            , p_end_date         -- 計算期間(TO)
            , p_day_calc_div     -- 日当必要数計算区分
            , p_mas_loc          -- マスタロケーション  V1.001
            , p_budget_group     -- 予算単位            V1.001
            , p_vendor           -- 仕入先              V1.001
            , p_item             -- 品目
            , p_revision         -- 版数
            , p_start_ins_flg    -- 計算期間(FROM)データ作成フラグ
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
END pr_s0501q_sub_main;


-- ここから↓を作成

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 生産計画から算出したかんばん発注品の部品必要数結果から
           かんばん設定枚数を計算し、計算結果をかんばん設定枚数計算結果に出力する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_start_date      : IN  計算期間(FROM)
    p_end_date        : IN  計算期間(TO)
    p_day_calc_div    : IN  日当必要数計算区分
    p_mas_loc                 : マスタロケーション    V1.001
    p_budget_group            : 予算単位              V1.001
    p_vendor                  : 仕入先                V1.001
    p_item            : IN  品目
    p_revision        : IN  版数
    p_start_ins_flg   : IN  計算期間(FROM)データ作成フラグ
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn              IN  VARCHAR2
  , p_start_date       IN  c_s202d.start_date%TYPE
  , p_end_date         IN  c_s202d.end_date%TYPE
  , p_day_calc_div     IN  VARCHAR2
  , p_mas_loc          IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group     IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor           IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item             IN  c_s202d.item%TYPE
  , p_revision         IN  c_s202d.revision%TYPE
  , p_start_ins_flg    IN  VARCHAR2
  , p_out_message_cd   OUT VARCHAR2
  , p_out_result       OUT VARCHAR2
)
IS
  v_exe_flg       BOOLEAN := FALSE;    -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_exception             EXCEPTION;   -- ユーザ定義のEXCEPTION
  v_odr_start_date    c_s202d.end_date%TYPE := NULL;   -- パラメータ計算期間(FROM)保持
  v_odr_end_date      c_s202d.end_date%TYPE := NULL;   -- パラメータ計算期間(TO)保持
  v_calc_revision c_s202d.calc_revision%TYPE  := 1;          -- 計算版数
BEGIN

  -- 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- □バッチロック制御チェック処理
  v_exe_flg := fn_chk_bat_locktbl(p_ccn);
  IF NOT v_exe_flg THEN 
    p_out_message_cd := g_msg_id('c_msg_id_W1256').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN; 
  END IF;
  
  -- □バッチロック制御テーブル更新処理(開始)
  pr_bat_lock_start(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN RETURN; 
  END IF;
  
  v_odr_start_date := p_start_date;
  v_odr_end_date   := p_end_date;
  
  FOR i IN 1..1
  LOOP
    -- ■計算初期処理
    pr_init_proc( v_odr_start_date, p_mas_loc, p_budget_group, p_vendor, p_item, p_revision, v_odr_end_date, v_calc_revision, p_out_message_cd , p_out_result, v_exe_flg);  -- V1.001 Upd
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■計算メイン処理
    pr_main_proc(p_ccn, v_odr_start_date, v_odr_end_date, v_calc_revision, p_day_calc_div
               , p_mas_loc          -- マスタロケーション  V1.001
               , p_budget_group     -- 予算単位            V1.001
               , p_vendor           -- 仕入先              V1.001
               , p_item, p_revision, p_start_ins_flg
               , p_out_message_cd, p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
  END LOOP;
  
  -- □バッチロック制御テーブル更新処理(終了)
  pr_bat_lock_end(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    RAISE v_exception;
  END IF;
  
  -- 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN v_exception THEN
    -- ロジックエラー
    RETURN;
  WHEN OTHERS THEN
    -- システムエラー
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : バッチロック制御チェック処理
  概要   : バッチロック制御テーブルを参照し、処理中でないか判定する。
  名前   : fn_chk_bat_locktbl
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  戻り値
    TRUE:処理中でない(実行可能)   FALSE:処理中(実行不可)
*******************************************************************************/
FUNCTION fn_chk_bat_locktbl(
    p_ccn                IN  VARCHAR2
)RETURN BOOLEAN
IS
  v_runflg       c_s105d.run_flg%TYPE  := NULL;             -- 実行中フラグ(取得値)
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_chk_bat_locktbl', g_exe_timestamp);
  
  -- バッチロック制御テーブルの確認
  SELECT 
    trn.run_flg
  INTO
    v_runflg
  FROM
    c_s105d  trn
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
    AND trn.run_flg = c_yes_flg
  ;
  
  /*** -- DEBUG -- ***/
  g_debug_buffer := '◆バッチ処理実行中◆';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  /*** -- DEBUG -- ***/
  
  -- 正常終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  -- 取得できた場合は、バッチ処理実行中なのでFALSEを返す
  RETURN FALSE;
  
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 取得件数が0件:バッチ処理を行っていない為、TRUEを返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
    RETURN TRUE;
  WHEN OTHERS THEN
    RAISE;
END fn_chk_bat_locktbl;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック開始処理
  概要   : バッチロック制御テーブルを実行中で更新する。
  名前   : pr_bat_lock_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_start(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_start', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  BEGIN
    -- ①バッチロック制御テーブルの更新
    UPDATE c_s105d trn
    SET   
        trn.run_flg        = c_yes_flg                                      -- 実行中フラグ(Y)
      , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
      , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
      , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
      , trn.update_program = c_program_name                                 -- データ更新元プログラム
      , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
    WHERE
          trn.ccn     = p_ccn
      AND trn.bat_id  = c_bat_id
    ;
  EXCEPTION
    WHEN OTHERS THEN
      p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
      p_out_result     := g_const_char('c_result_error').val;
      RETURN;
  END;
  
  v_is_true := (SQL%ROWCOUNT > 0);
  IF v_is_true THEN
     -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]更新(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  ELSE
    -- ②更新が空振りの場合はデータを追加
    BEGIN
       INSERT INTO c_s105d trn
       (   trn.ccn                  -- 会社コード
         , trn.bat_id               -- バッチID
         , trn.run_flg              -- 実行中フラグ
         , trn.lock_date            -- タイムスタンプ日付
         , trn.lock_time            -- タイムスタンプ時刻
         , trn.insert_dtm           -- データ登録日時
         , trn.insert_program       -- データ登録元プログラム
         , trn.insert_id            -- データ登録元リソース
         , trn.update_dtm           -- データ更新日時
         , trn.update_program       -- データ更新元プログラム
         , trn.update_id            -- データ更新元リソース
       )VALUES(
           p_ccn
         , c_bat_id
         , c_yes_flg
         , TRUNC(SYSDATE)
         , TO_CHAR(SYSDATE , 'HH24MISS')
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
       );
    EXCEPTION
      WHEN OTHERS THEN
        p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
        p_out_result     := g_const_char('c_result_error').val;
        RETURN;
    END;
    -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]追加(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  END IF;
 
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック終了処理
  概要   : バッチロック制御テーブルを処理終了で更新する。
  名前   : pr_bat_lock_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN     会社コード
    p_out_message_cd   : IN OUT メッセージコード
    p_out_result       : IN OUT 処理結果コード
    p_out_exe_flg      : OUT    処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_end(
    p_ccn                IN     VARCHAR2
  , p_out_message_cd     IN OUT VARCHAR2
  , p_out_result         IN OUT VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_end', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- バッチロック制御テーブルの更新
  UPDATE c_s105d trn
  SET
      trn.run_flg        = c_null_string                                  -- 処理終了(ブランク)
    , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
    , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
    , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
    , trn.update_program = c_program_name                                 -- データ更新元プログラム
    , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
  ;
  
  -- 処理件数を出力
  g_buffer := '      ■バッチロック制御[C_S105D]更新(終了)件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 前処理の結果に応じて戻り値を判定する
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    p_out_exe_flg    := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  ELSE
    -- メッセージコードと処理結果は、前処理で異常終了した結果をそのまま返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  END IF;
  
  -- 処理終了
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_end;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算初期処理
  概要   : 計算版数を取得する
  名前   : pr_init_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_odr_start_date   : IN     計算期間(FROM)
    p_mas_loc          : IN  マスタロケーション    V1.001
    p_budget_group     : IN  予算単位              V1.001
    p_vendor           : IN  仕入先                V1.001
    p_item             : IN     品目
    p_revision         : IN     版数
    p_out_odr_end_date : IN OUT 計算期間(TO)
    p_out_calc_revision: OUT    計算版数
    p_out_message_cd   : OUT    メッセージコード
    p_out_result       : OUT    処理結果コード
    p_out_exe_flg      : OUT    処理継続フラグ
*******************************************************************************/
PROCEDURE pr_init_proc(
    p_odr_start_date     IN     c_s202d.start_date%TYPE
  , p_mas_loc            IN     c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group       IN     c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor             IN     c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item               IN     c_s202d.item%TYPE          -- IN  品目
  , p_revision           IN     c_s202d.revision%TYPE      -- IN  版数
  , p_out_odr_end_date   IN OUT c_s202d.end_date%TYPE
  , p_out_calc_revision  OUT    c_s202d.calc_revision%TYPE
  , p_out_message_cd     OUT    VARCHAR2
  , p_out_result         OUT    VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_init_proc', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  
  -- ■パラメータ計算期間(TO)未設定時の設定
  IF p_out_odr_end_date IS NULL THEN
      -- パラメータ計算期間(TO)日が設定されていない場合、かんばん発注品部品必要数結果の最大日付を採用する
      pr_get_end_date( p_odr_start_date, p_out_odr_end_date, p_out_message_cd , p_out_result, v_exe_flg);
  END IF;
  
  -- ■今回の計算版数の取得
  pr_get_calc_revision( p_odr_start_date, p_out_calc_revision, p_out_message_cd , p_out_result, v_exe_flg);
  
  -- ■[かんばん設定枚数] 指定期間のデータ削除
  pr_delete_c0202d( p_odr_start_date, p_mas_loc, p_budget_group, p_vendor, p_item, p_revision, p_out_message_cd , p_out_result, v_exe_flg);  -- V1.001 Upd
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_init_proc;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算期間(TO)日の設定
  概要   :  パラメータの計算期間(TO)日が指定されていない場合
            かんばん発注品部品必要数の最大日付を計算期間(TO)日にする
            かんばん発注品部品必要数にデータがない場合は
            パラメータの計算期間(FROM)を計算期間(TO)日にする
  名前   : pr_get_end_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_odr_start_date   : IN  計算期間(FROM)
    p_out_odr_end_date : IN OUT 計算期間(TO)
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_end_date(
    p_odr_start_date     IN     c_s202d.start_date%TYPE
  , p_out_odr_end_date   OUT    c_s202d.end_date%TYPE
  , p_out_message_cd     OUT    VARCHAR2
  , p_out_result         OUT    VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_end_date', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- かんばん発注品部品必要数結果テーブルの一番大きい必要日
  SELECT MAX(start_date)
  INTO   p_out_odr_end_date
  FROM   c_s201d;
  
  -- 正常終了
  p_out_odr_end_date := NVL( p_out_odr_end_date, p_odr_start_date -1);
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_out_odr_end_date := p_odr_start_date -1;
    
    g_buffer := '  ■かんばん発注品部品必要数結果[C_S202D]最大必要日取得件数：0';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);
    
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_get_end_date;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 今回の計算版数の取得
  概要   :  [かんばん設定枚数計算結果履歴]から 今回の計算版数を取得
  名前   : pr_get_calc_revision
--------------------------------------------------------------------------------
  パラメタ一覧
    p_odr_start_date    : IN  計算期間(FROM)
    p_out_calc_revision : OUT 計算版数
    p_out_message_cd    : OUT メッセージコード
    p_out_result        : OUT 処理結果コード
    p_out_exe_flg       : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_calc_revision(
    p_odr_start_date     IN  c_s202d.start_date%TYPE
  , p_out_calc_revision  OUT c_s202d.calc_revision%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_calc_revision', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- [かんばん設定枚数計算結果履歴]今回の計算版数の取得
  SELECT MAX( calc_revision ) + 1
  INTO   p_out_calc_revision
  FROM   c_s206d
  WHERE  calc_yymm = TO_CHAR(p_odr_start_date,'YYYYMM');
  
  -- 正常終了
  p_out_calc_revision := NVL( p_out_calc_revision, 1);
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    
    p_out_calc_revision := 1;
    
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;

  WHEN OTHERS THEN
    RAISE;
END pr_get_calc_revision;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算期間の既存データ削除
  概要   :  [かんばん設定枚数計算結果]から 今回の計算版数を取得
  名前   : pr_delete_c0202d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_odr_start_date   : IN  計算期間(FROM)
    p_mas_loc          : IN  マスタロケーション    V1.001
    p_budget_group     : IN  予算単位              V1.001
    p_vendor           : IN  仕入先                V1.001
    p_item             : IN  品目
    p_revision         : IN  版数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_delete_c0202d(
    p_odr_start_date     IN  c_s202d.start_date%TYPE
  , p_mas_loc            IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group       IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor             IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item               IN  c_s202d.item%TYPE
  , p_revision           IN  c_s202d.revision%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_delete_count NUMBER(5) := 0;     -- 削除件数
BEGIN  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_delete_c0202d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- [かんばん設定枚数] 計算範囲の既存データ削除  --V1.001 Upd
  DELETE
  FROM    c_s202d
  WHERE  (
      c_s202d.ccn             -- 会社コード
    , c_s202d.vendor          -- 仕入先
    , c_s202d.ven_loc         -- 仕入先LOC
    , c_s202d.factory_div     -- 知れ先工区
    , c_s202d.recv            -- 受入
    , c_s202d.ship_loc        -- 出荷場
    , c_s202d.item            -- 品目
    , c_s202d.revision        -- 版数
    , c_s202d.calc_yymm       -- 計算年月
    , c_s202d.calc_revision   -- 計算版数
    , c_s202d.start_date      -- 計算期間開始日
  ) IN (
    SELECT
        c_s202d.ccn           -- 会社コード
      , c_s202d.vendor        -- 仕入先
      , c_s202d.ven_loc       -- 仕入先LOC
      , c_s202d.factory_div   -- 知れ先工区
      , c_s202d.recv          -- 受入
      , c_s202d.ship_loc      -- 出荷場
      , c_s202d.item          -- 品目
      , c_s202d.revision      -- 版数
      , c_s202d.calc_yymm     -- 計算年月
      , c_s202d.calc_revision -- 計算版数
      , c_s202d.start_date    -- 計算期間開始日
    FROM    c_s202d
    INNER JOIN c_s103d
       ON c_s103d.ccn         = c_s202d.ccn                -- 会社コード
      AND c_s103d.vendor      = c_s202d.vendor             -- 仕入先コード
      AND c_s103d.ven_loc     = c_s202d.ven_loc            -- 仕入先ロケーション
      AND c_s103d.factory_div = c_s202d.factory_div        -- 仕入先工区
      AND c_s103d.recv        = c_s202d.recv               -- 受入
      AND c_s103d.ship_loc    = c_s202d.ship_loc           -- 出荷場
      AND c_s202d.start_date  BETWEEN c_s103d.effbeg_date  -- 適用日
                                  AND c_s103d.effend_date

    INNER JOIN c_s101d
       ON c_s101d.ccn         = c_s202d.ccn                -- 会社コード
      AND c_s101d.vendor      = c_s202d.vendor             -- 仕入先コード
      AND c_s101d.ven_loc     = c_s202d.ven_loc            -- 仕入先ロケーション
      AND c_s101d.factory_div = c_s202d.factory_div        -- 仕入先工区
      AND c_s101d.recv        = c_s202d.recv               -- 受入
      AND c_s101d.ship_loc    = c_s202d.ship_loc           -- 出荷場
      AND c_s101d.item        = c_s202d.item               -- 出荷場
      AND c_s101d.revision    = c_s202d.revision           -- 出荷場
      AND c_s202d.start_date  BETWEEN c_s101d.effbeg_date  -- 適用日
                                  AND c_s101d.effend_date

    WHERE   c_s202d.start_date     >= p_odr_start_date
        AND c_s103d.mas_loc      LIKE TRIM(p_mas_loc) || '%'       -- マスタロケーション
        AND c_s101d.budget_group LIKE TRIM(p_budget_group) || '%'  -- 予算単位
        AND c_s202d.vendor       LIKE TRIM(p_vendor) || '%'        -- 仕入先
        -- 品目,版数が指定された場合の絞り込み
        AND c_s202d.item  LIKE   p_item || '%' 
        AND c_s202d.revision LIKE (CASE WHEN p_item IS NULL THEN c_s202d.revision
                                        ELSE                     p_revision || '%'
                                   END)
    )
  ;
  
  v_delete_count := SQL%ROWCOUNT;    -- 削除件数
  
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数計算結果[C_S202D]  削除件数：' || TO_CHAR(v_delete_count);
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
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0304').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_delete_c0202d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算メイン処理
  概要   : かんばん必要数を計算して保存する
  名前   : pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_odr_start_date   : IN  計算期間(FROM)
    p_odr_end_date     : IN  計算期間(TO)
    p_calc_revision    : IN  計算版数
    p_day_calc_div     : IN  日当必要数計算区分
    p_mas_loc          : IN  マスタロケーション    V1.001
    p_budget_group     : IN  予算単位              V1.001
    p_vendor           : IN  仕入先                V1.001
    p_item             : IN  品目
    p_revision         : IN  版数
    p_start_ins_flg    : IN  計算期間(FROM)データ作成フラグ
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_main_proc(
    p_ccn                IN  VARCHAR2
  , p_odr_start_date     IN  c_s202d.start_date%TYPE
  , p_odr_end_date       IN  c_s202d.end_date%TYPE
  , p_calc_revision      IN  c_s202d.calc_revision%TYPE
  , p_day_calc_div       IN  VARCHAR2
  , p_mas_loc            IN  c_s201d.mas_loc%TYPE       -- マスタロケーション    V1.001
  , p_budget_group       IN  c_s201d.budget_group%TYPE  -- 予算単位              V1.001
  , p_vendor             IN  c_s201d.vendor%TYPE        -- 仕入先                V1.001
  , p_item               IN  c_s202d.item%TYPE
  , p_revision           IN  c_s202d.revision%TYPE
  , p_start_ins_flg      IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- 変数
  v_tbl_c_s202d   c_s202d%ROWTYPE;                  -- かんばん設定枚数計算結果
  
  v_start_date    c_s202d.start_date%TYPE;          -- 計算範囲開始
  v_end_date      c_s202d.end_date%TYPE;            -- 計算範囲終了
  v_kanban_qty    c_s202d.kan_qty_bef%TYPE;         -- かんばん設定枚数(今回計算値)
  v_bef_kanban_qty c_s202d.kan_qty_bef%TYPE;        -- かんばん設定枚数(前回計算値)
  v_bef_link_date c_s202d.link_date%TYPE;           -- TOPICS連携日(前回)
  v_cycle_day     c_s103d.cycle_day%TYPE;           -- 計算範囲のサイクル(隔日)
  v_cycle_freq    c_s103d.cycle_freq%TYPE;          -- 計算範囲のサイクル(便数)
  v_cycle_aft     c_s103d.cycle_aft%TYPE;           -- 計算範囲のサイクル(遅れ便数)
  v_acm_qty       c_s101d.acm_qty%TYPE;             -- 計算範囲の収容数
  v_safe_fact     c_s101d.safe_fact%TYPE;           -- 計算範囲の安全係数
  
  v_bef_cycle_day c_s103d.cycle_day%TYPE   := 0;    -- 計算範囲のサイクル(隔日)(前回計算値)    V1.001
  v_bef_cycle_freq c_s103d.cycle_freq%TYPE := 0;    -- 計算範囲のサイクル(便数)(前回計算値)    V1.001
  v_bef_cycle_aft c_s103d.cycle_aft%TYPE   := 0;    -- 計算範囲のサイクル(遅れ便数)(前回計算値)V1.001
  v_bef_acm_qty   c_s101d.acm_qty%TYPE     := 0;    -- 計算範囲の収容数(前回計算値)            V1.001
  v_bef_safe_fact c_s101d.safe_fact%TYPE   := 0;    -- 計算範囲の安全係数(前回計算値)          V1.001
  
  v_sum_ord_qty   c_s201d.ord_qty%TYPE;             -- 必要数(合計)
  v_ope_days      c_s202d.ope_days%TYPE;            -- データ件数(稼働日数)
  v_ord_day_qty   c_s202d.ord_day_qty%TYPE;         -- 必要数(日当り)
  v_mps_yymm      c_s202d.mps_yymm%TYPE;            -- MAX(必要数計算年月)
  v_mps_revision  c_s202d.mps_revision%TYPE;        -- MAX(必要数計算版数)
  v_kan_qty       c_s202d.kan_qty%TYPE;             -- かんばん設定枚数(計算値)
  
  v_exe_flg       BOOLEAN   := FALSE;    -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_count         NUMBER(5) := 0;        -- 対象品番件数カウンタ
  -- カーソル
  -- 対象品番の取得処理
  CURSOR cur_item_data(
    p_ccn                IN  VARCHAR2
  , p_odr_start_date     IN  c_s202d.start_date%TYPE
  , p_odr_end_date       IN  c_s202d.end_date%TYPE
  )
  IS
    SELECT DISTINCT
        ccn          -- 会社コード
      , vendor       -- 仕入先
      , ven_loc      -- 仕入先LOC
      , factory_div  -- 仕入先工区
      , recv         -- 受入
      , ship_loc     -- 出荷場
      , item         -- 品目
      , revision     -- 版数
    FROM c_s201d
    WHERE
          ccn = p_ccn
      AND start_date BETWEEN p_odr_start_date AND p_odr_end_date
      AND mas_loc LIKE TRIM(p_mas_loc) || '%'            -- マスタロケーション    V1.001
      AND budget_group LIKE TRIM(p_budget_group) || '%'  -- 予算単位              V1.001
      AND vendor LIKE TRIM(p_vendor) || '%'              -- 仕入先                V1.001
      -- 品目,版数が指定された場合の絞り込み
      AND item  LIKE p_item || '%' 
      AND revision LIKE (CASE WHEN p_item IS NULL THEN revision
                ELSE                     p_revision || '%'
           END
          )
    ORDER BY
        ccn         ASC                  -- 会社コード
      , vendor      ASC                  -- 仕入先コード
      , ven_loc     ASC                  -- 仕入先LOC
      , factory_div ASC                  -- 仕入先工区
      , recv        ASC                  -- 受入
      , ship_loc    ASC                  -- 出荷場
      , item        ASC                  -- 品目
      , revision    ASC                  -- 版数
  ;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main_proc', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 取得品番毎にかんばん設定枚数の計算
  FOR rec IN cur_item_data(
       p_ccn               -- 会社コード（パラメタ）
     , p_odr_start_date    -- 計算期間(FROM)（パラメタ）
     , p_odr_end_date      -- 計算期間(TO)（パラメタ）
  )
  LOOP
    
    -- 計算範囲FROM 初期設定
    v_start_date := p_odr_start_date;
    
    -- 変数にキー項目を設定
    v_tbl_c_s202d.ccn           := rec.ccn;                            -- 会社コード
    v_tbl_c_s202d.vendor        := rec.vendor;                         -- 仕入先コード
    v_tbl_c_s202d.ven_loc       := rec.ven_loc;                        -- 仕入先LOC
    v_tbl_c_s202d.factory_div   := rec.factory_div;                    -- 仕入先工区
    v_tbl_c_s202d.recv          := rec.recv;                           -- 受入
    v_tbl_c_s202d.ship_loc      := rec.ship_loc;                       -- 出荷場
    v_tbl_c_s202d.item          := rec.item;                           -- 品目
    v_tbl_c_s202d.revision      := rec.revision;                       -- 版数
    v_tbl_c_s202d.calc_yymm     := TO_CHAR(p_odr_start_date,'YYYYMM'); -- 設定枚数計算年月(計算期間(FROM)
    v_tbl_c_s202d.calc_revision := p_calc_revision;                    -- 設定枚数計算版数
    

    g_debug_buffer := '  ■Deb 対象品番：ccn['         || v_tbl_c_s202d.ccn ||
                        ']vendor['      || v_tbl_c_s202d.vendor || 
                        ']ven_loc['     || v_tbl_c_s202d.ven_loc || 
                        ']factory_div[' || v_tbl_c_s202d.factory_div || 
                        ']recv['        || v_tbl_c_s202d.recv || 
                        ']ship_loc['    || v_tbl_c_s202d.ship_loc || 
                        ']item['        || v_tbl_c_s202d.item || 
                        ']revision['    || v_tbl_c_s202d.revision|| 
                        ']calc_ym['     || TO_CHAR(g_peve_date,'YYYYMM') ||
                        ']calc_rev['    || v_tbl_c_s202d.calc_revision ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    -- ■前回の設定枚数を取得  V1.001 Update
    pr_get_now_kanban_qty( v_tbl_c_s202d
                         , v_start_date
                         , v_kanban_qty
                         , v_cycle_day
                         , v_cycle_freq
                         , v_cycle_aft
                         , v_acm_qty
                         , v_safe_fact
                         , v_bef_link_date
                         , p_out_message_cd
                         , p_out_result
                         , v_exe_flg);
    IF NOT v_exe_flg THEN
      RETURN;
    END IF;
    
    v_bef_kanban_qty := v_kanban_qty;    -- 設定枚数を前回計算値として保持
    v_bef_cycle_day  := v_cycle_day;     -- 計算範囲のサイクル(隔日)    V1.001
    v_bef_cycle_freq := v_cycle_freq;    -- 計算範囲のサイクル(便数)    V1.001
    v_bef_cycle_aft  := v_cycle_aft;     -- 計算範囲のサイクル(遅れ便数)V1.001
    v_bef_acm_qty    := v_acm_qty;       -- 計算範囲の収容数            V1.001
    v_bef_safe_fact  := v_safe_fact;     -- 計算範囲の安全係数          V1.001
    
    
    LOOP
      -- ■計算範囲終了の設定
      pr_set_end_date( v_tbl_c_s202d, v_start_date, p_odr_end_date, v_end_date, p_out_message_cd, p_out_result, v_exe_flg);
      IF NOT v_exe_flg THEN
        RETURN;
      END IF;

      g_buffer := '  ■Deb：start['  || TO_CHAR(v_start_date,'YYYY/MM/DD') || 
                          ']end['    || TO_CHAR(v_end_date,'YYYY/MM/DD') || ']';
      C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);
      
      -- ■計算範囲に該当する サイクルの取得
      pr_get_cycle( v_tbl_c_s202d, v_start_date, v_end_date, v_cycle_day, v_cycle_freq, v_cycle_aft, p_out_message_cd , p_out_result, v_exe_flg);
      IF NOT v_exe_flg THEN
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        RETURN;
      END IF;
      
      -- ■計算範囲に該当する収容数、安全係数の取得
      pr_get_acm_qty( v_tbl_c_s202d, v_start_date, v_end_date, v_acm_qty, v_safe_fact, p_out_message_cd , p_out_result, v_exe_flg);
      IF NOT v_exe_flg THEN
        C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
        RETURN;
      END IF;
      
      -- ■計算範囲に該当する部品必要数を取得
      IF p_day_calc_div = c_day_calc_div_ave THEN
        -- 日当りを平均で求める場合
        pr_get_c_s201d_ave( v_tbl_c_s202d, v_start_date, v_end_date
                          , v_sum_ord_qty, v_ope_days, v_ord_day_qty, v_mps_yymm, v_mps_revision, p_out_message_cd , p_out_result, v_exe_flg);
      ELSE
        -- 日当りを最大で求める場合
        pr_get_c_s201d_max( v_tbl_c_s202d, v_start_date, v_end_date
                          , v_sum_ord_qty, v_ope_days, v_ord_day_qty, v_mps_yymm, v_mps_revision, p_out_message_cd , p_out_result, v_exe_flg);
      END IF;
      
      IF NOT v_exe_flg THEN
        RETURN;
      END IF;
      
      IF v_ope_days > 0 THEN

        g_buffer := '  ■Deb：' ||
                          ' v_ord_day_qty['  || TO_CHAR(v_ord_day_qty)         || ']' ||
                          ' v_cycle_day['    || TO_CHAR(v_cycle_day)           || ']' ||
                          ' v_cycle_freq['   || TO_CHAR(v_cycle_freq)          || ']' ||
                          ' v_cycle_aft['    || TO_CHAR(v_cycle_aft)           || ']' ||
                          ' v_acm_qty['      || TO_CHAR(v_acm_qty)             || ']'
                          ;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);

        
        -- かんばん枚数計算 必要数(日当り) × { (サイクル(納入日間隔)÷ サイクル(１日便数) × (サイクル(遅れ便数) + 1) + 安全係数 } ÷ 収容数
        v_kan_qty := CEIL(v_ord_day_qty * ( (v_cycle_day / v_cycle_freq) * (v_cycle_aft + 1) + v_safe_fact) / v_acm_qty);
        
        -- 登録データのセット(主キーは計算範囲ループの前でセット)
        v_tbl_c_s202d.start_date     := v_start_date;
        v_tbl_c_s202d.end_date       := v_end_date;
        v_tbl_c_s202d.ord_qty        := v_sum_ord_qty;
        v_tbl_c_s202d.ord_day_qty    := v_ord_day_qty;
        v_tbl_c_s202d.ope_days       := v_ope_days;
        v_tbl_c_s202d.kan_qty        := v_kan_qty;
        v_tbl_c_s202d.kan_qty_bef    := v_bef_kanban_qty;
        v_tbl_c_s202d.acm_qty        := v_acm_qty ;
        v_tbl_c_s202d.cycle_day      := v_cycle_day;
        v_tbl_c_s202d.cycle_freq     := v_cycle_freq;
        v_tbl_c_s202d.cycle_aft      := v_cycle_aft;
        v_tbl_c_s202d.safe_fact      := v_safe_fact;
        v_tbl_c_s202d.mps_yymm       := v_mps_yymm;
        v_tbl_c_s202d.mps_revision   := v_mps_revision;
        v_tbl_c_s202d.day_calc_div   := p_day_calc_div;

        g_buffer := '  ■Deb：' ||
                          ' v_kan_qty['        || TO_CHAR(v_kan_qty)                     || ']' ||
                          ' v_bef_kanban_qty[' || TO_CHAR(v_bef_kanban_qty)              || ']' ||
                          ' v_cycle['          || TO_CHAR(v_cycle_day)     || '-' || TO_CHAR(v_cycle_freq)     || '-' || TO_CHAR(v_cycle_aft)     || ']' ||
                          ' v_bef_cycle['      || TO_CHAR(v_bef_cycle_day) || '-' || TO_CHAR(v_bef_cycle_freq) || '-' || TO_CHAR(v_bef_cycle_aft) || ']' ||
                          ' v_acm_qty['        || TO_CHAR(v_acm_qty)                     || ']' ||
                          ' v_bef_acm_qty['    || TO_CHAR(v_bef_acm_qty)                 || ']' ||
                          ' v_safe_fact['      || TO_CHAR(v_safe_fact)                   || ']' ||
                          ' v_bef_safe_fact['  || TO_CHAR(v_bef_safe_fact)               || ']' ||
                          ' v_start_date['     || TO_CHAR(v_start_date,'YYYY/MM/DD')     || ']' ||
                          ' p_odr_start_date[' || TO_CHAR(p_odr_start_date,'YYYY/MM/DD') || ']' ||
                          ' p_start_ins_flg['  || p_start_ins_flg                        || ']' ||
                          ' v_bef_link_date['  || TO_CHAR(v_bef_link_date,'YYYY/MM/DD')  || ']'
                          ;
        C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);


        IF (v_kan_qty = v_bef_kanban_qty) AND (p_start_ins_flg = 'Y' AND (v_start_date = p_odr_start_date)) THEN
          -- 設定枚数が前回と同じで計算期間の先頭日の場合は、連携日を前回の連携日にする
          v_tbl_c_s202d.link_date      := v_bef_link_date;
        ELSE
          v_tbl_c_s202d.link_date      := NULL;
        END IF;
        v_tbl_c_s202d.lock_date      := TRUNC(SYSDATE);                                -- タイムスタンプ日付
        v_tbl_c_s202d.lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');                 -- タイムスタンプ時刻
        v_tbl_c_s202d.insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
        v_tbl_c_s202d.insert_program := c_program_name;                                -- データ登録元プログラム
        v_tbl_c_s202d.insert_id      := g_exe_user_id;                                 -- データ登録元リソース
        v_tbl_c_s202d.update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
        v_tbl_c_s202d.update_program := c_program_name;                                -- データ更新元プログラム
        v_tbl_c_s202d.update_id      := g_exe_user_id;                                 -- データ更新元リソース
        
        
        -- ■かんばん設定枚数計算結果に計算結果を追加
        -- 前回値と異なる場合は追加
        -- 計算期間の先頭日を作成するフラグがONの場合は追加
        IF (v_kan_qty != v_bef_kanban_qty)
        OR (p_start_ins_flg  = 'Y' AND (v_start_date = p_odr_start_date))
        OR (v_bef_cycle_day  != v_cycle_day)        -- V1.001
        OR (v_bef_cycle_freq != v_cycle_freq)       -- V1.001
        OR (v_bef_cycle_aft  != v_cycle_aft)        -- V1.001
        OR (v_bef_acm_qty    != v_acm_qty)          -- V1.001
        OR (v_bef_safe_fact  != v_safe_fact)        -- V1.001
        THEN
          pr_insert_c_s202d( v_tbl_c_s202d, p_out_message_cd , p_out_result, v_exe_flg);
          IF NOT v_exe_flg THEN
            RETURN;
          END IF;
        END IF;
        
        -- ■かんばん設定枚数計算結果履歴 に計算結果を追加
        pr_insert_c_s206d( v_tbl_c_s202d, p_out_message_cd , p_out_result, v_exe_flg);
        IF NOT v_exe_flg THEN
          RETURN;
        END IF;
        
      END IF;
      
      -- 計算範囲開始を更新
      v_start_date := v_end_date + 1;
      
      -- 前回計算値を更新
      v_bef_kanban_qty := v_kan_qty;       -- 設定枚数計算値
      v_bef_cycle_day  := v_cycle_day;     -- 計算範囲のサイクル(隔日)    V1.001
      v_bef_cycle_freq := v_cycle_freq;    -- 計算範囲のサイクル(便数)    V1.001
      v_bef_cycle_aft  := v_cycle_aft;     -- 計算範囲のサイクル(遅れ便数)V1.001
      v_bef_acm_qty    := v_acm_qty;       -- 計算範囲の収容数            V1.001
      v_bef_safe_fact  := v_safe_fact;     -- 計算範囲の安全係数          V1.001
      
      -- 繰返し終了判定
      IF v_start_date > p_odr_end_date THEN
        -- 計算範囲開始が計算期間(TO)を超えたので繰返しを終了
        EXIT;
      END IF;
      
    END LOOP;

    -- 対象品番件数カウント
    v_count := v_count + 1;

  END LOOP;
  
  -- 処理件数を出力
  g_buffer := '  ■かんばん発注品部品必要数結果[C_S201D] 対象品番件数：' || TO_CHAR(v_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  IF v_count > 0 THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  ELSE
    -- 警告終了
    p_out_message_cd := g_msg_id('c_msg_id_W1274').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main_proc;



/*******************************************************************************
  タイプ : プロシージャ
  機能   : 前回の設定枚数取得
  概要   : 手配かんばん設定枚数から 現在の設定枚数を取得する。
  名前   : pr_get_now_kanban_qty
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_odr_start_date   : IN  計算期間(FROM)
    p_out_kanban_qty   : OUT かんばん設定枚数(前回)
    p_out_cycle_day    : OUT サイクル(納入日間隔)(前回)
    p_out_cycle_freq   : OUT サイクル(便数)(前回)
    p_out_cycle_aft    : OUT サイクル(遅れ便数)(前回)
    p_out_acm_qty      : OUT 収容数(前回)
    p_out_safe_fact    : OUT 安全係数(前回)
    p_out_link_date    : OUT 前回TOPICS連携日
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_now_kanban_qty(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_odr_start_date     IN  c_s202d.start_date%TYPE
  , p_out_kanban_qty     OUT c_s202d.kan_qty_bef%TYPE
  , p_out_cycle_day      OUT c_s202d.cycle_day%TYPE
  , p_out_cycle_freq     OUT c_s202d.cycle_freq%TYPE
  , p_out_cycle_aft      OUT c_s202d.cycle_aft%TYPE
  , p_out_acm_qty        OUT c_s202d.acm_qty%TYPE
  , p_out_safe_fact      OUT c_s202d.safe_fact%TYPE
  , p_out_link_date      OUT c_s202d.link_date%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count NUMBER(5) := 0;     -- 更新件数

BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_now_kanban_qty', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  p_out_kanban_qty := 0;
  p_out_link_date := NULL;
  
  SELECT
      NVL(kan_qty, 0)          -- かんばん設定枚数
    , NVL(cycle_day, 0)        -- サイクル(納入日間隔)
    , NVL(cycle_freq, 0)       -- サイクル(便数)
    , NVL(cycle_aft, 0)        -- サイクル(遅れ便数)
    , NVL(acm_qty, 0)          -- 収容数
    , NVL(safe_fact, 0)        -- 安全係数
    , link_date
  INTO
      p_out_kanban_qty
    , p_out_cycle_day
    , p_out_cycle_freq
    , p_out_cycle_aft
    , p_out_acm_qty
    , p_out_safe_fact
    , p_out_link_date
  FROM
     c_s202d
  WHERE ccn         = p_tbl_c_s202d.ccn
    AND vendor      = p_tbl_c_s202d.vendor
    AND ven_loc     = p_tbl_c_s202d.ven_loc
    AND factory_div = p_tbl_c_s202d.factory_div
    AND recv        = p_tbl_c_s202d.recv
    AND ship_loc    = p_tbl_c_s202d.ship_loc
    AND item        = p_tbl_c_s202d.item
    AND revision    = p_tbl_c_s202d.revision
    AND start_date  = (
        SELECT
          MAX(start_date)
        FROM
          c_s202d
        WHERE ccn         = p_tbl_c_s202d.ccn
          AND vendor      = p_tbl_c_s202d.vendor
          AND ven_loc     = p_tbl_c_s202d.ven_loc
          AND factory_div = p_tbl_c_s202d.factory_div
          AND recv        = p_tbl_c_s202d.recv
          AND ship_loc    = p_tbl_c_s202d.ship_loc
          AND item        = p_tbl_c_s202d.item
          AND revision    = p_tbl_c_s202d.revision
          AND start_date  < p_odr_start_date 
    );

  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;

  WHEN OTHERS THEN
    RAISE;
END pr_get_now_kanban_qty;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算範囲終了の設定
  概要   : 計算範囲終了を設定する
  名前   : pr_set_end_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_odr_end_date     : IN  計算期間(TO)
    p_out_end_date     : OUT 計算範囲終了
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_set_end_date(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_odr_end_date       IN  c_s202d.end_date%TYPE
  , p_out_end_date       OUT c_s202d.end_date%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_set_end_date', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 計算範囲終了を計算範囲開始の月末日または計算期間(TO)の早い方とする
  IF LAST_DAY(p_start_date) < p_odr_end_date THEN
    p_out_end_date := LAST_DAY(p_start_date);
  ELSE
    p_out_end_date := p_odr_end_date;
  END IF;
  
  -- 計算範囲開始～計算範囲終了の間にサイクルの変更がある場合は変更日を計算範囲終了とする
  pr_get_cycle_chg_date( p_tbl_c_s202d, p_start_date, p_out_end_date, p_out_message_cd, p_out_result, p_out_exe_flg);
  
  -- 計算範囲開始～計算範囲終了の間に収容数、安全係数 の変更がある場合は変更日を計算範囲終了とする
  pr_get_acm_qty_chg_date( p_tbl_c_s202d, p_start_date, p_out_end_date, p_out_message_cd, p_out_result, p_out_exe_flg);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_set_end_date;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 指定日付範囲にサイクルの変更があるか確認する
  概要   : 指定日付範囲にサイクルの変更がある場合は変更する日を計算範囲終了にする
  名前   : pr_get_cycle_chg_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_out_end_date     : IN OUT 計算範囲終了
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_cycle_chg_date(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_out_end_date       IN OUT c_s202d.end_date%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_effbeg_date     DATE;               -- 適用開始日
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_cycle_chg_date', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 計算範囲開始～計算範囲終了の間にサイクルが変更される適用開始日を取得する
  SELECT
    sub.effbeg_date
  INTO
      v_effbeg_date
  FROM (
    SELECT
        RANK() OVER(order by MIN(c_s103d.effbeg_date)) as no
      , MIN(c_s103d.effbeg_date) AS effbeg_date
    FROM c_s103d
    WHERE
          c_s103d.ccn         = p_tbl_c_s202d.ccn
      AND c_s103d.vendor      = p_tbl_c_s202d.vendor
      AND c_s103d.ven_loc     = p_tbl_c_s202d.ven_loc
      AND c_s103d.factory_div = p_tbl_c_s202d.factory_div
      AND c_s103d.recv        = p_tbl_c_s202d.recv
      AND c_s103d.ship_loc    = p_tbl_c_s202d.ship_loc
      AND c_s103d.effend_date >= p_start_date
      AND c_s103d.effbeg_date <= p_out_end_date
    GROUP BY
        c_s103d.cycle_day
      , c_s103d.cycle_freq
      , c_s103d.cycle_aft
  ) sub
  WHERE
    sub.no = 2;
  
  IF v_effbeg_date IS NOT NULL then
    IF v_effbeg_date <= p_out_end_date THEN
      -- サイクル変更時の適用開始日が計算範囲終了より早い場合は計算範囲終了をサイクル変更の適用開始日-1にする
      p_out_end_date := v_effbeg_date - 1;

      g_buffer := '  ■計算範囲にサイクルの変更あり 仕入先[' || p_tbl_c_s202d.vendor || ']';
      C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);
    END IF;
  END IF;


    
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    
    g_buffer := '  ■計算範囲にサイクルの変更なし';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, FALSE);
    
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;
  
  WHEN OTHERS THEN
    RAISE;
END pr_get_cycle_chg_date;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 指定日付範囲に収容数/安全係数の変更があるか確認する
  概要   : 指定日付範囲に収容数/安全係数の変更がある場合は変更する日を計算範囲終了にする
  名前   : pr_get_acm_qty_chg_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_out_end_date     : IN OUT 計算範囲終了
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_acm_qty_chg_date(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_out_end_date       IN OUT c_s202d.end_date%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_effbeg_date     DATE;               -- 適用開始日
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_acm_qty_chg_date', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 計算範囲開始～計算範囲終了の間に収容数、安全係数が変更される適用開始日を取得する
  SELECT
    sub.effbeg_date
  INTO
      v_effbeg_date
  FROM (
    SELECT
        RANK() OVER(order by MIN(c_s101d.effbeg_date)) as no
      , MIN(c_s101d.effbeg_date) AS effbeg_date
    FROM c_s101d
    WHERE
          c_s101d.ccn         = p_tbl_c_s202d.ccn
      AND c_s101d.vendor      = p_tbl_c_s202d.vendor
      AND c_s101d.ven_loc     = p_tbl_c_s202d.ven_loc
      AND c_s101d.factory_div = p_tbl_c_s202d.factory_div
      AND c_s101d.recv        = p_tbl_c_s202d.recv
      AND c_s101d.ship_loc    = p_tbl_c_s202d.ship_loc
      AND c_s101d.item        = p_tbl_c_s202d.item
      AND c_s101d.revision    = p_tbl_c_s202d.revision
      AND c_s101d.effend_date >= p_start_date           -- 適用終了日
      AND c_s101d.effbeg_date <= p_out_end_date         -- 適用開始日開
    GROUP BY
        c_s101d.acm_qty        -- 収容数
      , c_s101d.safe_fact      -- 安全係数
  ) sub
  WHERE
    sub.no = 2;                -- 行番号
  
  
  IF v_effbeg_date IS NOT NULL then
    IF v_effbeg_date <= p_out_end_date THEN
      -- 収容数/安全係数変更時の適用開始日が計算範囲終了より早い場合は計算範囲終了を収容数/安全係数変更の適用開始日にする
      p_out_end_date := v_effbeg_date - 1;
      g_buffer := '  ■計算範囲に 収容数/安全係数の変更あり[' || p_tbl_c_s202d.item || ']';
      C_S9910Q.pr_write_free_message( g_sys_info, g_buffer, TRUE);
    END IF;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;

  WHEN OTHERS THEN
    RAISE;
END pr_get_acm_qty_chg_date;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 指定日付範囲に該当するサイクルを取得する
  概要   : 手配仕入先マスタから指定日付範囲に該当するサイクルを取得する
  名前   : pr_get_cycle
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_end_date         : IN  計算範囲終了
    p_out_cycle_day    : OUT サイクル(納入日間隔)
    p_out_cycle_freq   : OUT サイクル(便数)
    p_out_cycle_aft    : OUT サイクル(遅れ便数)
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_cycle(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_end_date           IN  c_s202d.end_date%TYPE
  , p_out_cycle_day      OUT c_s103d.cycle_day%TYPE
  , p_out_cycle_freq     OUT c_s103d.cycle_freq%TYPE
  , p_out_cycle_aft      OUT c_s103d.cycle_aft%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_effbeg_date     DATE;               -- 適用開始日
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_cycle', g_exe_timestamp);
  p_out_exe_flg := FALSE;

   -- サイクル初期化
   p_out_cycle_day := 0;
   p_out_cycle_freq := 0;
   p_out_cycle_aft := 0;
  
  -- 手配仕入先マスタから指定日付範囲に該当するサイクルを取得する
  SELECT 
     c_s103d.cycle_day
   , c_s103d.cycle_freq
   , c_s103d.cycle_aft
  INTO
     p_out_cycle_day
   , p_out_cycle_freq
   , p_out_cycle_aft
  FROM
    c_s103d
  WHERE
        c_s103d.ccn         = p_tbl_c_s202d.ccn
    AND c_s103d.vendor      = p_tbl_c_s202d.vendor
    AND c_s103d.ven_loc     = p_tbl_c_s202d.ven_loc
    AND c_s103d.factory_div = p_tbl_c_s202d.factory_div
    AND c_s103d.recv        = p_tbl_c_s202d.recv
    AND c_s103d.ship_loc    = p_tbl_c_s202d.ship_loc
    AND p_start_date BETWEEN c_s103d.effbeg_date AND c_s103d.effend_date;
  
  IF   (p_out_cycle_day IS NULL OR p_out_cycle_freq IS NULL OR p_out_cycle_aft IS NULL)
    OR (p_out_cycle_day = 0     OR p_out_cycle_freq = 0     OR p_out_cycle_aft = 0    )
  THEN
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0343').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  
  END IF;
    
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0305').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_get_cycle;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 指定日付範囲に該当する収容数、安全係数を取得する
  概要   : 手配マスタから指定日付範囲に該当する収容数、安全係数を取得する
  名前   : pr_get_acm_qty
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_end_date         : IN  計算範囲終了
    p_out_acm_qty      : OUT 収容数
    p_out_safe_fact    : OUT 安全係数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_acm_qty(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_end_date           IN  c_s202d.end_date%TYPE
  , p_out_acm_qty        OUT c_s101d.acm_qty%TYPE
  , p_out_safe_fact      OUT c_s101d.safe_fact%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_effbeg_date     DATE;               -- 適用開始日
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_acm_qty', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 収容数、安全係数 初期化
  p_out_acm_qty   := 0;
  p_out_safe_fact := 0;
  
  -- 指定日付範囲に該当する収容数、安全係数を取得
  SELECT 
     c_s101d.acm_qty
   , c_s101d.safe_fact
  INTO
     p_out_acm_qty
   , p_out_safe_fact
  FROM
    c_s101d
  WHERE
        c_s101d.ccn         = p_tbl_c_s202d.ccn
    AND c_s101d.vendor      = p_tbl_c_s202d.vendor
    AND c_s101d.ven_loc     = p_tbl_c_s202d.ven_loc
    AND c_s101d.factory_div = p_tbl_c_s202d.factory_div
    AND c_s101d.recv        = p_tbl_c_s202d.recv
    AND c_s101d.ship_loc    = p_tbl_c_s202d.ship_loc
    AND c_s101d.item        = p_tbl_c_s202d.item
    AND c_s101d.revision    = p_tbl_c_s202d.revision
    AND p_start_date BETWEEN c_s101d.effbeg_date AND c_s101d.effend_date
  ;
  
  g_is_err := (p_out_acm_qty IS NULL) OR (p_out_acm_qty = 0);
  IF g_is_err THEN
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0311').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  END IF;
    
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);

  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0306').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  WHEN TOO_MANY_ROWS THEN
    g_buffer := '手配マスタから複数件取得されました';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '  テーブルID: C_S101D';
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '         CCN: ' || p_tbl_c_s202d.ccn;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '      VENDOR: ' || p_tbl_c_s202d.vendor;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '     VEN_LOC: ' || p_tbl_c_s202d.ven_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := ' FACTORY_DIV: ' || p_tbl_c_s202d.factory_div;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        RECV: ' || p_tbl_c_s202d.recv;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '    SHIP_LOC: ' || p_tbl_c_s202d.ship_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '        ITEM: ' || p_tbl_c_s202d.item;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := '    REVISION: ' || p_tbl_c_s202d.revision;
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    g_buffer := 'DATE(適用日): ' || TO_CHAR(p_start_date,'YYYY/MM/DD');
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
    RAISE;
  WHEN OTHERS THEN
    RAISE;
END pr_get_acm_qty;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算期間のかんばん必要数の取得
  概要   : かんばん手配品部品必要数結果テーブルから計算期間に該当する必要数を取得する。
  名前   : pr_get_c_s201d_ave
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_end_date         : IN  計算範囲終了
    p_out_sum_ord_qty  : OUT 必要数(合計)
    p_out_ope_days     : OUT データ件数
    p_out_ord_day_qty  : OUT 必要数(日当り)
    p_out_mps_yymm     : OUT MAX(必要数計算年月)
    p_out_mps_revision : OUT MAX(必要数計算版数)
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_c_s201d_ave(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_end_date           IN  c_s202d.end_date%TYPE
  , p_out_sum_ord_qty    OUT c_s201d.ord_qty%TYPE
  , p_out_ope_days       OUT c_s202d.ope_days%TYPE
  , p_out_ord_day_qty    OUT c_s202d.ord_day_qty%TYPE
  , p_out_mps_yymm       OUT c_s202d.mps_yymm%TYPE
  , p_out_mps_revision   OUT c_s202d.mps_revision%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_sum_ord_qty     c_s201d.ord_qty%TYPE;               -- 必要数(合計)
  v_ope_days        c_s202d.ope_days%TYPE;              -- データ件数
  v_ord_day_qty     c_s202d.ord_day_qty%TYPE;           -- 必要数(日当り)
  v_mps_yymm        c_s202d.mps_yymm%TYPE;              -- MAX(必要数計算年月)
  v_mps_revision    c_s202d.mps_revision%TYPE;           -- MAX(必要数計算版数)
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_c_s201d_ave', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  /*
  -- パラメタ追加
  g_tbl_input_param(1).key          := 'ccn';
  g_tbl_input_param(1).value        := p_tbl_c_s202d.ccn;
  g_tbl_input_param(1).not_null_flg := FALSE;
  
  g_tbl_input_param(2).key          := 'vendor';
  g_tbl_input_param(2).value        := p_tbl_c_s202d.vendor;
  g_tbl_input_param(2).not_null_flg := FALSE;
  
  g_tbl_input_param(3).key          := 'ven_loc';
  g_tbl_input_param(3).value        := p_tbl_c_s202d.ven_loc;
  g_tbl_input_param(3).not_null_flg := FALSE;
  
  g_tbl_input_param(4).key          := 'factory_div';
  g_tbl_input_param(4).value        := p_tbl_c_s202d.factory_div;
  g_tbl_input_param(4).not_null_flg := FALSE;
  
  g_tbl_input_param(5).key          := 'recv';
  g_tbl_input_param(5).value        := p_tbl_c_s202d.recv;
  g_tbl_input_param(5).not_null_flg := FALSE;
  
  g_tbl_input_param(6).key          := 'ship_loc';
  g_tbl_input_param(6).value        := p_tbl_c_s202d.ship_loc;
  g_tbl_input_param(6).not_null_flg := FALSE;
  
  g_tbl_input_param(7).key          := 'item';
  g_tbl_input_param(7).value        :=  p_tbl_c_s202d.item;
  g_tbl_input_param(7).not_null_flg := FALSE;
  
  g_tbl_input_param(8).key          := 'revision';
  g_tbl_input_param(8).value        :=  p_tbl_c_s202d.revision;
  g_tbl_input_param(8).not_null_flg := FALSE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  */
  
  -- 初期化
  p_out_sum_ord_qty  := 0;
  p_out_ope_days     := 0;
  p_out_ord_day_qty  := 0;
  p_out_mps_yymm     := 0;
  p_out_mps_revision := 0;
  
  -- かんばん手配品部品必要数結果テーブルから計算期間に該当する
  --   ・合計必要数
  --   ・稼働日数(重複しない日付の数)
  --   ・必要数計算年月(最大の計算年月)
  --   ・必要数計算版数(最大の計算年月の中の最大の計算版数)
  -- を取得する。
  
  
  SELECT
      SUM( main1. ord_qty) AS ord_qty               -- 必要数(合計)
    , COUNT(DISTINCT main1.start_date) AS ope_days  -- 稼働日数(重複しない日付の数)
    , sub1.mps_yymm                                 -- 必要数計算年月(最大の計算年月)
    , sub1.mps_revision                             -- 必要数計算版数(最大の計算年月の中の最大の計算版数)
  INTO
     v_sum_ord_qty      -- 必要数(合計)
   , v_ope_days         -- 稼働日数
   , v_mps_yymm         -- 必要数計算年月
   , v_mps_revision     -- 必要数計算版数
  FROM
    c_s201d main1   -- < ②主キー毎に計算年月の範囲内で必要数の合計と日数の合計を取得 >
    INNER JOIN  -- < ①主キーで必要計算年月の最大と 版数を取得し、最新のデータで抽出  >
      (SELECT
           ccn
         , vendor
         , ven_loc
         , factory_div
         , recv
         , ship_loc
         , item
         , revision
         , MAX( mps_yymm) AS mps_yymm      -- 必要計算年月の最大
         , mps_revision AS mps_revision    -- 必要計算年月毎の版数
         , RANK() OVER (ORDER BY MAX( mps_yymm) DESC  -- 必要計算年月の降順
                               , mps_revision   DESC  -- 版数の降順 →最新データが「1」
                       ) AS mps_revision_ranking
       FROM
          c_s201d 
       WHERE
             ccn         = p_tbl_c_s202d.ccn
         AND vendor      = p_tbl_c_s202d.vendor
         AND ven_loc     = p_tbl_c_s202d.ven_loc
         AND factory_div = p_tbl_c_s202d.factory_div
         AND recv        = p_tbl_c_s202d.recv
         AND ship_loc    = p_tbl_c_s202d.ship_loc
         AND item        = p_tbl_c_s202d.item
         AND revision    = p_tbl_c_s202d.revision
         AND start_date  BETWEEN  p_start_date
                             AND  p_end_date
       GROUP BY
           ccn
         , vendor
         , ven_loc
         , factory_div
         , recv
         , ship_loc
         , item
         , revision
         , mps_revision
     ) sub1
        ON
              main1.ccn          = sub1.ccn
          AND main1.vendor       = sub1.vendor
          AND main1.ven_loc      = sub1.ven_loc
          AND main1.factory_div  = sub1.factory_div
          AND main1.recv         = sub1.recv
          AND main1.ship_loc     = sub1.ship_loc
          AND main1.item         = sub1.item
          AND main1.revision     = sub1.revision 
          AND sub1.mps_revision_ranking = 1                -- 版数のソート
  WHERE   -- < ③「①」の取得結果と「②」の取得結果を主キーで結合 >
                main1.ccn         = p_tbl_c_s202d.ccn
            AND main1.vendor      = p_tbl_c_s202d.vendor
            AND main1.ven_loc     = p_tbl_c_s202d.ven_loc
            AND main1.factory_div = p_tbl_c_s202d.factory_div
            AND main1.recv        = p_tbl_c_s202d.recv
            AND main1.ship_loc    = p_tbl_c_s202d.ship_loc
            AND main1.item        = p_tbl_c_s202d.item
            AND main1.revision    = p_tbl_c_s202d.revision
            AND main1.start_date  BETWEEN  p_start_date
                                      AND  p_end_date
  GROUP BY
      sub1.mps_yymm
    , sub1.mps_revision
  ;
  
  IF (v_ope_days IS NOT NULL) OR (v_ope_days != 0) THEN
    p_out_sum_ord_qty  := v_sum_ord_qty;                              -- 必要数(合計)
    p_out_ope_days     := v_ope_days;                                 -- 稼働日数
    p_out_ord_day_qty  := CEIL(v_sum_ord_qty / v_ope_days);           -- 必要数(日当り)
    p_out_mps_yymm     := v_mps_yymm;                                 -- MAX(必要数計算年月)
    p_out_mps_revision := v_mps_revision;                             -- MAX(必要数計算版数)
  ELSE
    p_out_sum_ord_qty  := 0;                                          -- 必要数(合計)
    p_out_ope_days     := 0;                                          -- 稼働日数
    p_out_ord_day_qty  := 0;                                          -- 必要数(日当り)
    p_out_mps_yymm     := ' ';                                        -- MAX(必要数計算年月)
    p_out_mps_revision := 0;                                          -- MAX(必要数計算版数)
  END IF;
  
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
    p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);

  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_get_c_s201d_ave;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計算期間のかんばん必要数の取得（日当りを日毎の最大とする)
  概要   : かんばん手配品部品必要数結果テーブルから計算期間に該当する必要数を取得する。
  名前   : pr_get_c_s201d_max
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_start_date       : IN  計算範囲開始
    p_end_date         : IN  計算範囲終了
    p_out_sum_ord_qty  : OUT 必要数(合計)
    p_out_ope_days     : OUT データ件数
    p_out_ord_day_qty  : OUT 必要数(日当り)
    p_out_mps_yymm     : OUT MAX(必要数計算年月)
    p_out_mps_revision : OUT MAX(必要数計算版数)
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_get_c_s201d_max(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_start_date         IN  c_s202d.start_date%TYPE
  , p_end_date           IN  c_s202d.end_date%TYPE
  , p_out_sum_ord_qty    OUT c_s201d.ord_qty%TYPE
  , p_out_ope_days       OUT c_s202d.ope_days%TYPE
  , p_out_ord_day_qty    OUT c_s202d.ord_day_qty%TYPE
  , p_out_mps_yymm       OUT c_s202d.mps_yymm%TYPE
  , p_out_mps_revision   OUT c_s202d.mps_revision%TYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_sum_ord_qty     c_s201d.ord_qty%TYPE;               -- 必要数(合計)
  v_max_ord_qty     c_s201d.ord_qty%TYPE;               -- 必要数(日毎の合計の最大)
  v_ope_days        c_s202d.ope_days%TYPE;              -- データ件数
  v_ord_day_qty     c_s202d.ord_day_qty%TYPE;           -- 必要数(日当り)
  v_mps_yymm        c_s202d.mps_yymm%TYPE;              -- MAX(必要数計算年月)
  v_mps_revision    c_s202d.mps_revision%TYPE;           -- MAX(必要数計算版数)
BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_get_c_s201d_max', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  

  -- 初期化
  p_out_sum_ord_qty  := 0;
  p_out_ope_days     := 0;
  p_out_ord_day_qty  := 0;
  p_out_mps_yymm     := 0;
  p_out_mps_revision := 0;
  
  -- かんばん手配品部品必要数結果テーブルから計算期間に該当する
  --   ・合計必要数
  --   ・稼働日数(重複しない日付の数)
  --   ・必要数計算年月(最大の計算年月)
  --   ・必要数計算版数(最大の計算年月の中の最大の計算版数)
  -- を取得する。
  -- 日当必要数計算区分 <<最大>> 
    SELECT
        SUM(main1.ord_qty)  AS sm_ord_qty
      , MAX(main1.ord_qty)  AS max_ord_qty
      , count(main1.ord_qty)  AS count_day
      , sub1.mps_yymm
      , sub1.mps_revision
    INTO
       v_sum_ord_qty      -- 必要数(合計)
     , v_max_ord_qty      -- 必要数(日毎の最大)
     , v_ope_days         -- 稼働日数
     , v_mps_yymm         -- 必要数計算年月
     , v_mps_revision     -- 必要数計算版数
    FROM         --  < 主キーを必要日で集計し 必要日毎の必要数の最大値を取得
         (SELECT
             ccn
           , vendor
           , ven_loc
           , factory_div
           , recv
           , ship_loc
           , item
           , revision
           ,   SUM(ord_qty) as ord_qty
          FROM
               C_S201D
             
          WHERE
                   ccn         = p_tbl_c_s202d.ccn
               AND vendor      = p_tbl_c_s202d.vendor
               AND ven_loc     = p_tbl_c_s202d.ven_loc
               AND factory_div = p_tbl_c_s202d.factory_div
               AND recv        = p_tbl_c_s202d.recv
               AND ship_loc    = p_tbl_c_s202d.ship_loc
               AND item        = p_tbl_c_s202d.item
               AND revision    = p_tbl_c_s202d.revision
               AND start_date  BETWEEN  p_start_date
                                   AND  p_end_date

          GROUP BY
                 ccn
               , vendor
               , ven_loc
               , factory_div
               , recv
               , ship_loc
               , item
               , revision
               , start_date
         ) main1
         INNER JOIN  -- < ①主キーで必要計算年月の最大と 版数を取得し、最新のデータで抽出  >
           (SELECT
                ccn
              , vendor
              , ven_loc
              , factory_div
              , recv
              , ship_loc
              , item
              , revision
              , MAX( mps_yymm) AS mps_yymm      -- 必要計算年月の最大
              , mps_revision AS mps_revision    -- 必要計算年月毎の版数
              , RANK() OVER (ORDER BY MAX( mps_yymm) DESC  -- 必要計算年月の降順
                                    , mps_revision   DESC  -- 版数の降順 →最新データが「1」
                            ) AS mps_revision_ranking
            FROM
               c_s201d 
            WHERE
                   ccn         = p_tbl_c_s202d.ccn
               AND vendor      = p_tbl_c_s202d.vendor
               AND ven_loc     = p_tbl_c_s202d.ven_loc
               AND factory_div = p_tbl_c_s202d.factory_div
               AND recv        = p_tbl_c_s202d.recv
               AND ship_loc    = p_tbl_c_s202d.ship_loc
               AND item        = p_tbl_c_s202d.item
               AND revision    = p_tbl_c_s202d.revision
               AND start_date  BETWEEN  p_start_date
                                   AND  p_end_date
            GROUP BY
                ccn
              , vendor
              , ven_loc
              , factory_div
              , recv
              , ship_loc
              , item
              , revision
              , mps_revision
          ) sub1
             ON
                   main1.ccn          = sub1.ccn
               AND main1.vendor       = sub1.vendor
               AND main1.ven_loc      = sub1.ven_loc
               AND main1.factory_div  = sub1.factory_div
               AND main1.recv         = sub1.recv
               AND main1.ship_loc     = sub1.ship_loc
               AND main1.item         = sub1.item
               AND main1.revision     = sub1.revision 
               AND sub1.mps_revision_ranking = 1                -- 版数のソート

        GROUP BY
            sub1.mps_yymm
          , sub1.mps_revision
    ;

    
    IF (v_ope_days IS NOT NULL) AND (v_ope_days != 0) THEN
      p_out_sum_ord_qty  := v_sum_ord_qty;               -- 必要数(合計)
      p_out_ope_days     := v_ope_days;                  -- 稼働日数
      p_out_ord_day_qty  := v_max_ord_qty;               -- 必要数(日当り)
      p_out_mps_yymm     := v_mps_yymm;                  -- MAX(必要数計算年月)
      p_out_mps_revision := v_mps_revision;              -- MAX(必要数計算版数)
    ELSE
      p_out_sum_ord_qty  := 0;                           -- 必要数(合計)
      p_out_ope_days     := 0;                           -- 稼働日数
      p_out_ord_day_qty  := 0;                           -- 必要数(日当り)
      p_out_mps_yymm     := ' ';                         -- MAX(必要数計算年月)
      p_out_mps_revision := 0;                           -- MAX(必要数計算版数)
    END IF;

  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);

  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    p_out_exe_flg := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_get_c_s201d_max;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん設定枚数計算結果追加
  概要   : かんばん設定枚数計算結果テーブルに計算結果を追加する。
  名前   : pr_insert_c_s202d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_c_s202d(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_insert_count NUMBER(5) := 0;     -- 挿入件数

BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_c_s202d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- かんばん手配品部品必要数結果テーブルから計算期間に該当する必要数を取得する。
  INSERT INTO c_s202d trn
  ( trn.ccn            -- 会社コード
  , trn.vendor         -- 仕入先コード
  , trn.ven_loc        -- 仕入先LOC
  , trn.factory_div    -- 仕入先工区
  , trn.recv           -- 受入
  , trn.ship_loc       -- 出荷場
  , trn.item           -- 品目
  , trn.revision       -- 版数
  , trn.calc_yymm      -- 設定枚数計算年月
  , trn.calc_revision  -- 設定枚数計算版数
  , trn.start_date
  , trn.end_date
  , trn.ord_qty
  , trn.ord_day_qty
  , trn.ope_days
  , trn.kan_qty
  , trn.kan_qty_bef
  , trn.acm_qty
  , trn.cycle_day
  , trn.cycle_freq
  , trn.cycle_aft
  , trn.safe_fact
  , trn.mps_yymm
  , trn.mps_revision
  , trn.day_calc_div
  , trn.link_date
  , trn.lock_date      -- タイムスタンプ日付
  , trn.lock_time      -- タイムスタンプ時刻
  , trn.insert_dtm     -- データ登録日時
  , trn.insert_program -- データ登録元プログラム
  , trn.insert_id      -- データ登録元リソース
  , trn.update_dtm     -- データ更新日時
  , trn.update_program -- データ更新元プログラム
  , trn.update_id      -- データ更新元リソース
  )
  VALUES
  ( p_tbl_c_s202d.ccn            -- 会社コード
  , p_tbl_c_s202d.vendor         -- 仕入先コード
  , p_tbl_c_s202d.ven_loc        -- 仕入先LOC
  , p_tbl_c_s202d.factory_div    -- 仕入先工区
  , p_tbl_c_s202d.recv           -- 受入
  , p_tbl_c_s202d.ship_loc       -- 出荷場
  , p_tbl_c_s202d.item           -- 品目
  , p_tbl_c_s202d.revision       -- 版数
  , p_tbl_c_s202d.calc_yymm      -- 設定枚数計算年月
  , p_tbl_c_s202d.calc_revision  -- 設定枚数計算版数
  , p_tbl_c_s202d.start_date
  , p_tbl_c_s202d.end_date
  , p_tbl_c_s202d.ord_qty
  , p_tbl_c_s202d.ord_day_qty
  , p_tbl_c_s202d.ope_days
  , p_tbl_c_s202d.kan_qty
  , p_tbl_c_s202d.kan_qty_bef
  , p_tbl_c_s202d.acm_qty
  , p_tbl_c_s202d.cycle_day
  , p_tbl_c_s202d.cycle_freq
  , p_tbl_c_s202d.cycle_aft
  , p_tbl_c_s202d.safe_fact
  , p_tbl_c_s202d.mps_yymm
  , p_tbl_c_s202d.mps_revision
  , p_tbl_c_s202d.day_calc_div
  , p_tbl_c_s202d.link_date
  , p_tbl_c_s202d.lock_date      -- タイムスタンプ日付
  , p_tbl_c_s202d.lock_time      -- タイムスタンプ時刻
  , p_tbl_c_s202d.insert_dtm     -- データ登録日時
  , p_tbl_c_s202d.insert_program -- データ登録元プログラム
  , p_tbl_c_s202d.insert_id      -- データ登録元リソース
  , p_tbl_c_s202d.update_dtm     -- データ更新日時
  , p_tbl_c_s202d.update_program -- データ更新元プログラム
  , p_tbl_c_s202d.update_id      -- データ更新元リソース
  );
  
  v_insert_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数計算結果[C_S202D]  登録件数：' || TO_CHAR(v_insert_count);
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
    -- 異常終了
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer,TRUE);
    p_out_message_cd := g_msg_id('c_msg_id_E0295').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_insert_c_s202d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん設定枚数計算結果追加
  概要   : かんばん設定枚数計算結果テーブルに計算結果を追加する。
  名前   : pr_insert_c_s206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_tbl_c_s202d      : IN  かんばん設定枚数計算結果テーブル変数
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_c_s206d(
    p_tbl_c_s202d        IN  c_s202d%ROWTYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_insert_count NUMBER(5) := 0;     -- 挿入件数

BEGIN

  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_c_s206d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- かんばん手配品部品必要数結果テーブルから計算期間に該当する必要数を取得する。
  INSERT INTO c_s206d trn
  ( trn.ccn            -- 会社コード
  , trn.vendor         -- 仕入先コード
  , trn.ven_loc        -- 仕入先LOC
  , trn.factory_div    -- 仕入先工区
  , trn.recv           -- 受入
  , trn.ship_loc       -- 出荷場
  , trn.item           -- 品目
  , trn.revision       -- 版数
  , trn.calc_yymm      -- 設定枚数計算年月
  , trn.calc_revision  -- 設定枚数計算版数
  , trn.start_date
  , trn.end_date
  , trn.ord_qty
  , trn.ord_day_qty
  , trn.ope_days
  , trn.kan_qty
  , trn.kan_qty_bef
  , trn.acm_qty
  , trn.cycle_day
  , trn.cycle_freq
  , trn.cycle_aft
  , trn.safe_fact
  , trn.mps_yymm
  , trn.mps_revision
  , trn.day_calc_div
  , trn.link_date
  , trn.lock_date      -- タイムスタンプ日付
  , trn.lock_time      -- タイムスタンプ時刻
  , trn.insert_dtm     -- データ登録日時
  , trn.insert_program -- データ登録元プログラム
  , trn.insert_id      -- データ登録元リソース
  , trn.update_dtm     -- データ更新日時
  , trn.update_program -- データ更新元プログラム
  , trn.update_id      -- データ更新元リソース
  )
  VALUES
  ( p_tbl_c_s202d.ccn            -- 会社コード
  , p_tbl_c_s202d.vendor         -- 仕入先コード
  , p_tbl_c_s202d.ven_loc        -- 仕入先LOC
  , p_tbl_c_s202d.factory_div    -- 仕入先工区
  , p_tbl_c_s202d.recv           -- 受入
  , p_tbl_c_s202d.ship_loc       -- 出荷場
  , p_tbl_c_s202d.item           -- 品目
  , p_tbl_c_s202d.revision       -- 版数
  , p_tbl_c_s202d.calc_yymm      -- 設定枚数計算年月
  , p_tbl_c_s202d.calc_revision  -- 設定枚数計算版数
  , p_tbl_c_s202d.start_date
  , p_tbl_c_s202d.end_date
  , p_tbl_c_s202d.ord_qty
  , p_tbl_c_s202d.ord_day_qty
  , p_tbl_c_s202d.ope_days
  , p_tbl_c_s202d.kan_qty
  , p_tbl_c_s202d.kan_qty_bef
  , p_tbl_c_s202d.acm_qty
  , p_tbl_c_s202d.cycle_day
  , p_tbl_c_s202d.cycle_freq
  , p_tbl_c_s202d.cycle_aft
  , p_tbl_c_s202d.safe_fact
  , p_tbl_c_s202d.mps_yymm
  , p_tbl_c_s202d.mps_revision
  , p_tbl_c_s202d.day_calc_div
  , p_tbl_c_s202d.link_date
  , p_tbl_c_s202d.lock_date      -- タイムスタンプ日付
  , p_tbl_c_s202d.lock_time      -- タイムスタンプ時刻
  , p_tbl_c_s202d.insert_dtm     -- データ登録日時
  , p_tbl_c_s202d.insert_program -- データ登録元プログラム
  , p_tbl_c_s202d.insert_id      -- データ登録元リソース
  , p_tbl_c_s202d.update_dtm     -- データ更新日時
  , p_tbl_c_s202d.update_program -- データ更新元プログラム
  , p_tbl_c_s202d.update_id      -- データ更新元リソース
  );
  
  
  v_insert_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数計算結果[C_S206D]  登録件数：' || TO_CHAR(v_insert_count);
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
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0296').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_insert_c_s206d;

END C_S0501Q;
/

show error
