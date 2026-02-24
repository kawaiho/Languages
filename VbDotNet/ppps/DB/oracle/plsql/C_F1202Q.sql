CREATE OR REPLACE PACKAGE GLOVIA.C_F1202Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 購入品原価設定
  概要   : ■購入品原価の設定処理
            1) 指定月の単価取得機能  (翌年原価準備 :  毎年1月初旬に、前年12月で指定 )
                ① 指定月加重平均単価を、FTR(来年度原価)として一括登録する。 (全購入品の洗替)
                   ※購入単価無しの場合、直前の加重平均→標準原価→購入単価(設定単価)を取得
                       上記全て未設定の品番は、登録しない。 (来期標準は未登録状態)
                ② 当年度標準原価を、FTR(次期予定原価)として一括登録する。
                     ※年度内での標準原価の見直し準備作業にて利用する。

            2)最新標準原価取得機能  (12月取込後の新規品対応 : 日次バッチ or  画面起動)
              1)  FTR無し(標準未設定) or  \0で、COST_ITM(標準単価)登録済みの
                  購買品の原価を、FTRに登録。
                   ※FTR洗い替え後の登録品で、標準原価登録済みになった品番
  名前   : C_F1202Q
  履歴   :
    2015-03-10  FW)KAWAI    新規作成  V1.001
    2017-04-26  FJ)Shige    修正      V1.002 キー重複不具合対応
*******************************************************************************/

  -- 外部呼出し口
  PROCEDURE PR_F1202Q_main(
    p_jobcode           IN  VARCHAR2, -- ジョブコード
    p_execute_datetime  IN  VARCHAR2, -- 実行日 (YYYYMMDD)
    p_log_directory     IN  VARCHAR2, -- ログディレクトリ
    p_ccn               IN  VARCHAR2, -- 会社コード
    p_bcr_type          IN  VARCHAR2, -- 処理対象＝BCR種別（FTR、STD）
    p_runType           IN  VARCHAR2, -- 処理種別（ALL：一括洗替、PART：差分登録）
    p_year_month        IN  VARCHAR2, -- 基準年月
    p_cost_asof         IN  VARCHAR2 -- 原価設定日
    )
    ;

  -- 外部呼出し口
  FUNCTION fn_F1202Q_main(
    p_jobcode           IN  VARCHAR2, -- ジョブコード
    p_execute_datetime  IN  VARCHAR2, -- 実行日 (YYYYMMDD)
    p_log_directory     IN  VARCHAR2, -- ログディレクトリ
    p_ccn               IN  VARCHAR2, -- 会社コード
    p_bcr_type          IN  VARCHAR2, -- 処理対象＝BCR種別（FTR、STD）
    p_runType           IN  VARCHAR2, -- 処理種別（ALL：一括洗替、PART：差分登録）
    p_year_month        IN  VARCHAR2, -- 基準年月
    p_cost_asof         IN  VARCHAR2  -- 原価設定日
    )
    RETURN NUMBER;

END C_F1202Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1202Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1202Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_ret_code_argument_error CONSTANT NUMBER(3) := 101;        -- 異常終了（引数チェックエラー）
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_bcr_type_ftr            CONSTANT VARCHAR2(3) := 'FTR';    -- BCR種別：次期
  c_bcr_type_ftr_01         CONSTANT VARCHAR2(3) := 'F01';    -- BCR種別：次期-初期値
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_std_01         CONSTANT VARCHAR2(3) := 'S01';    -- BCR種別：標準-初期値
  c_bcr_type_prv            CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：前期（標準）
  c_run_type_all            CONSTANT VARCHAR2(3) := 'ALL';    -- 処理種別：一括洗替
  c_comp_irregular_yes      CONSTANT VARCHAR2(1) := 'Y';      -- 構成不正フラグ：構成に単価0の品目が存在した場合など
  c_comp_irregular_no       CONSTANT VARCHAR2(1) := ' ';      -- 構成不正フラグ：それ以外：" "
  c_sp                      CONSTANT VARCHAR2(1) := ' ';      -- 半角スペース：" "
  c_make_yes                CONSTANT VARCHAR2(1) := 'Y';      -- 仕掛品
  c_max_past                CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD'); -- 最大過去
  c_max_future              CONSTANT DATE := TO_DATE('20991231', 'YYYYMMDD'); -- 最大未来
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理
  c_doing                   CONSTANT VARCHAR2(3) := 'DOI';    -- C_X116Dのバッチ処理実行中
  c_command_id              CONSTANT VARCHAR2(6) := 'F1202B'; -- C_X116DのコマンドID
  c_debug                   CONSTANT VARCHAR2(1) := 'Y';      -- デバッグフラグ（Y：ログ出力）

  -- エラーメッセージ
  c_message_argument        CONSTANT VARCHAR2(100) := 'BCR種別がSTD（標準原価）の場合、差分登録しか処理できません。';
  c_message_lock            CONSTANT VARCHAR2(100) := '購入品原価設定処理が実行中のため、実行できません。'; -- 画面と同じメッセージ（W1060）

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);            -- ログファイル名
  g_buffer            VARCHAR2(1024);           -- 作業領域
  g_active_proc       CHAR(30);                 -- 実行中プロシジャ名

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理
  PROCEDURE pr_main(
    p_jobcode      IN  VARCHAR2,
    p_ccn          IN  VARCHAR2,
    p_bcr_type     IN  VARCHAR2,
    p_runType      IN  VARCHAR2,
    p_year_month   IN  VARCHAR2,
    p_cost_asof    IN  VARCHAR2,
    p_ret_code     OUT NUMBER
    );

  -- 排他制御開始
  FUNCTION fn_lockBegin(p_ccn IN c_f103d.ccn%TYPE) RETURN NUMBER;

  -- 排他制御解除
  PROCEDURE pn_lockEnd(p_ccn IN c_f103d.ccn%TYPE);

  -- [標準原価積上情報] 削除
  PROCEDURE pr_delete(
    p_ccn         IN c_f103d.ccn%TYPE,
    p_bcr_type    IN c_f103d.bcr_type%TYPE,
    p_bcr_type_01 IN c_f103d.bcr_type%TYPE,
    p_runType     IN VARCHAR2,
    p_del103_cnt OUT NUMBER,
    p_del104_cnt OUT NUMBER
    );

  -- [標準原価積上情報] 登録＿直前
  PROCEDURE pr_insert_recent(
    p_ccn        IN c_f103d.ccn%TYPE,
    p_bcr_type   IN c_f103d.bcr_type%TYPE,
    p_year_month IN c_f204d.year_month%TYPE,
    p_cost_asof  IN c_f103d.cost_asof%TYPE,
    p_ins103_cnt OUT NUMBER,
    p_ins104_cnt OUT NUMBER
    );

  -- [標準原価積上情報] 登録＿標準
  PROCEDURE pr_insert_standard(
    p_ccn        IN c_f103d.ccn%TYPE,
    p_bcr_type   IN c_f103d.bcr_type%TYPE,
    p_year_month IN c_f204d.year_month%TYPE,
    p_cost_asof  IN c_f103d.cost_asof%TYPE,
    p_ins103_cnt OUT NUMBER,
    p_ins104_cnt OUT NUMBER
    );

  -- [標準原価積上情報] 登録＿購入単価＿仕入先結合
  PROCEDURE pr_insert_unitPrice_vendor(
    p_ccn        IN c_f103d.ccn%TYPE,
    p_bcr_type   IN c_f103d.bcr_type%TYPE,
    p_year_month IN c_f204d.year_month%TYPE,
    p_cost_asof  IN c_f103d.cost_asof%TYPE,
    p_ins103_cnt OUT NUMBER,
    p_ins104_cnt OUT NUMBER
    );

  -- [標準原価積上情報] 登録＿購入単価＿単価最大値
  PROCEDURE pr_insert_unitPrice_max(
    p_ccn        IN c_f103d.ccn%TYPE,
    p_bcr_type   IN c_f103d.bcr_type%TYPE,
    p_year_month IN c_f204d.year_month%TYPE,
    p_cost_asof  IN c_f103d.cost_asof%TYPE,
    p_ins103_cnt OUT NUMBER,
    p_ins104_cnt OUT NUMBER
    );

  -- [標準原価積上情報]（材料費退避用） 登録
  PROCEDURE pr_insert_01(
    p_ccn         IN c_f103d.ccn%TYPE,
    p_bcr_type    IN c_f103d.bcr_type%TYPE,
    p_bcr_type_01 IN c_f103d.bcr_type%TYPE,
    p_ins103_cnt  OUT NUMBER,
    p_ins104_cnt  OUT NUMBER
    );

  -- [標準原価積上情報] 登録＿エラー
  PROCEDURE pr_insert_error(
    p_ccn        IN c_f103d.ccn%TYPE,
    p_bcr_type   IN c_f103d.bcr_type%TYPE,
    p_year_month IN c_f204d.year_month%TYPE,
    p_cost_asof  IN c_f103d.cost_asof%TYPE,
    p_ins103_cnt OUT NUMBER
    );

  -- [原価品目明細] 登録
  PROCEDURE pr_insert_cost_itm(
    p_ccn            IN  cost_itm.ccn%TYPE,
    p_bcr_type       IN  cost_itm.bcr_type%TYPE,
    p_insCostitm_cnt OUT NUMBER
    );

  -- [原価品目明細] 登録
  PROCEDURE pr_insert_cst_idet(
    p_ccn            IN  cst_idet.ccn%TYPE,
    p_bcr_type       IN  cst_idet.bcr_type%TYPE,
    p_insCstidet_cnt OUT NUMBER
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : 購入品原価設定処理（購入品原価設定指示画面から起動）
  名前   : pr_F1202Q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日 (YYYYMMDD)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_runType          : IN  処理種別（ALL：一括洗替、PART：差分登録）
    p_year_month       : IN  基準年月（任意項目、未指定の場合は半角スペース）
    p_cost_asof        : IN  原価設定日（任意項目、未指定の場合は半角スペース）
--------------------------------------------------------------------------------
  返値
*******************************************************************************/
PROCEDURE pr_F1202Q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_bcr_type          IN  VARCHAR2,
    p_runType           IN  VARCHAR2,
    p_year_month        IN  VARCHAR2,
    p_cost_asof         IN  VARCHAR2
    )
IS

  v_bcr_type          VARCHAR2(3);              -- BCR種別
  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_F1202Q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】会社コード[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】処理対象（BCR種別）[' || p_bcr_type || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】処理種別[' || p_runType || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】基準月[' || p_year_month || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】原価設定日[' || p_cost_asof || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := TO_DATE(p_execute_datetime, 'YYYYMMDDHH24MISS');
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  pr_main(p_jobcode, p_ccn, p_bcr_type, p_runType, p_year_month, p_cost_asof, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);

      -- 排他制御解除
      pn_lockEnd(p_ccn);

    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

END pr_F1202Q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : 購入品原価設定処理（システムウォーカーから起動）
  名前   : fn_F1202Q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日 (YYYYMMDD)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_runType          : IN  処理種別（ALL：一括洗替、PART：差分登録）
    p_year_month       : IN  基準年月（任意項目、未指定の場合は半角スペース）
    p_cost_asof        : IN  原価設定日（任意項目、未指定の場合は半角スペース）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_F1202Q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_bcr_type          IN  VARCHAR2,
    p_runType           IN  VARCHAR2,
    p_year_month        IN  VARCHAR2,
    p_cost_asof         IN  VARCHAR2
    )
  RETURN NUMBER
IS

  v_bcr_type          VARCHAR2(3);              -- BCR種別
  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_F1202Q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】会社コード[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】処理対象（BCR種別）[' || p_bcr_type || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】処理種別[' || p_runType || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】基準月[' || p_year_month || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】原価設定日[' || p_cost_asof || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := TO_DATE(p_execute_datetime, 'YYYYMMDDHH24MISS');
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  pr_main(p_jobcode, p_ccn, p_bcr_type, p_runType, p_year_month, p_cost_asof, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

    RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);

      -- 排他制御解除
      pn_lockEnd(p_ccn);

    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_F1202Q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 排他制御開始
  概要   :
  名前   : fn_lockBegin
--------------------------------------------------------------------------------
  パラメタ一覧
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（成功: 0、失敗: 100）
*******************************************************************************/
FUNCTION fn_lockBegin(p_ccn IN c_f103d.ccn%TYPE)
  RETURN NUMBER
IS
  v_save_active_proc  CHAR(30);         -- 実行中プロシジャ名退避領域
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_lockBegin';

  -- 排他制御のチェック
  UPDATE
      c_x116d
  SET
      user_alpha1 = c_doing
  WHERE
      command_id = c_command_id
  AND user_alpha1 != c_doing;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '排他制御開始：' || SQL%ROWCOUNT);
END IF;

  IF SQL%ROWCOUNT = 0 THEN
    -- ログ出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_lock);
    ROLLBACK;
    RETURN c_ret_code_error;
  END IF;

  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

END fn_lockBegin;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 排他制御解除
  概要   :
  名前   : fn_lockEnd
--------------------------------------------------------------------------------
  パラメタ一覧
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（成功: 0、失敗: 100）
*******************************************************************************/
PROCEDURE pn_lockEnd(p_ccn IN c_f103d.ccn%TYPE)
IS
  v_save_active_proc  CHAR(30);         -- 実行中プロシジャ名退避領域
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_lockEnd';

  -- 排他制御解除
  UPDATE
      c_x116d
  SET
      user_alpha1 = c_glovia_null_string
  WHERE
      command_id = c_command_id
  ;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '排他制御解除：' || SQL%ROWCOUNT);
END IF;

  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pn_lockEnd;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 購入品原価の設定主処理
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_runType          : IN  処理種別（ALL：一括洗替、PART：差分登録）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
    p_jobcode      IN  VARCHAR2,
    p_ccn          IN  VARCHAR2,
    p_bcr_type     IN  VARCHAR2,
    p_runType      IN  VARCHAR2,
    p_year_month   IN  VARCHAR2,
    p_cost_asof    IN  VARCHAR2,
    p_ret_code     OUT NUMBER
    )
    IS

  v_ret               NUMBER(3);        -- 処理結果コード
  v_year_month        CHAR(6);          -- 基準年月
  v_cost_asof         DATE := null;     -- 原価設定日
  v_add_count         NUMBER(6);        -- 追加件数
  v_save_active_proc  CHAR(30);         -- 実行中プロシジャ名退避領域
  v_del103_cnt        NUMBER := 0;
  v_del104_cnt        NUMBER := 0;
  v_ins103_cnt        NUMBER := 0;
  v_ins104_cnt        NUMBER := 0;
  v_ins103_totalCnt   NUMBER := 0;
  v_ins104_totalCnt   NUMBER := 0;
  v_insCostitm_cnt    NUMBER := 0;
  v_insCstidet_cnt    NUMBER := 0;
  v_bcr_type_01       CHAR(3);          -- 材料費退避用BCR種別

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 引数のチェック
  IF p_bcr_type = c_bcr_type_std AND p_runType = c_run_type_all THEN
    -- ログ出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, c_message_argument);
    return;
  END IF;

  -- 排他制御開始
  IF fn_lockBegin(p_ccn) != c_ret_code_ok THEN
    return;
  END IF;

  -- 基準年月を決定
  IF TRIM(p_year_month) IS NULL THEN
    SELECT TO_CHAR(SYSDATE, 'YYYYMM') INTO v_year_month FROM dual;
  ELSE
    v_year_month := p_year_month;
  END IF;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '基準年月：' || v_year_month);
END IF;

  -- 原価設定日を決定
  IF TRIM(p_cost_asof) IS NULL THEN
    SELECT TRUNC(SYSDATE) INTO v_cost_asof FROM dual;
  ELSE
    v_cost_asof := TO_DATE(p_cost_asof, 'YYYY/MM/DD');
  END IF;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '原価設定日：' || v_cost_asof);
END IF;

  -- 材料費退避用BCR種別の保管
  IF p_bcr_type = c_bcr_type_ftr THEN
    v_bcr_type_01 := c_bcr_type_ftr_01;
  ELSE
    v_bcr_type_01 := c_bcr_type_std_01;
  END IF;

  -- [標準原価積上情報] 削除
  pr_delete(p_ccn, p_bcr_type, v_bcr_type_01, p_runType, v_del103_cnt, v_del104_cnt);

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'v_del103_cnt：' || v_del103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'v_del104_cnt：' || v_del104_cnt);
END IF;

  -- [標準原価積上情報] 登録＿直前
  pr_insert_recent(p_ccn, p_bcr_type, p_year_month, v_cost_asof, v_ins103_cnt, v_ins104_cnt);
  v_ins103_totalCnt := v_ins103_totalCnt + v_ins103_cnt;
  v_ins104_totalCnt := v_ins104_totalCnt + v_ins104_cnt;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_recent v_ins103_cnt：' || v_ins103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_recent v_ins104_cnt：' || v_ins104_cnt);
END IF;

  -- [標準原価積上情報] 登録＿標準
  IF p_bcr_type = c_bcr_type_ftr THEN
    -- STDからFTRを作成する為、処理対象がFTRの場合のみ実行する
    pr_insert_standard(p_ccn, p_bcr_type, p_year_month, v_cost_asof, v_ins103_cnt, v_ins104_cnt);
    v_ins103_totalCnt := v_ins103_totalCnt + v_ins103_cnt;
    v_ins104_totalCnt := v_ins104_totalCnt + v_ins104_cnt;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_standard v_ins103_cnt：' || v_ins103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_standard v_ins104_cnt：' || v_ins104_cnt);
END IF;
  END IF;

  -- [標準原価積上情報] 登録＿購入単価＿仕入先結合
  pr_insert_unitPrice_vendor(p_ccn, p_bcr_type, p_year_month, v_cost_asof, v_ins103_cnt, v_ins104_cnt);
  v_ins103_totalCnt := v_ins103_totalCnt + v_ins103_cnt;
  v_ins104_totalCnt := v_ins104_totalCnt + v_ins104_cnt;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_unitPrice_vendor v_ins103_cnt：' || v_ins103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_unitPrice_vendor v_ins104_cnt：' || v_ins104_cnt);
END IF;

  -- [標準原価積上情報] 登録＿購入単価＿単価最大値
  pr_insert_unitPrice_max(p_ccn, p_bcr_type, p_year_month, v_cost_asof, v_ins103_cnt, v_ins104_cnt);
  v_ins103_totalCnt := v_ins103_totalCnt + v_ins103_cnt;
  v_ins104_totalCnt := v_ins104_totalCnt + v_ins104_cnt;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_unitPrice_max v_ins103_cnt：' || v_ins103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_unitPrice_max v_ins104_cnt：' || v_ins104_cnt);
END IF;

  -- [標準原価積上情報] 登録＿エラー
  pr_insert_error(p_ccn, p_bcr_type, p_year_month, v_cost_asof, v_ins103_cnt);
  v_ins103_totalCnt := v_ins103_totalCnt + v_ins103_cnt;
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_error v_ins103_cnt：' || v_ins103_cnt);
END IF;

  -- [標準原価積上情報]（材料費退避用） 登録
  pr_insert_01(p_ccn, p_bcr_type, v_bcr_type_01, v_ins103_cnt, v_ins104_cnt);
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_01 v_ins103_cnt：' || v_ins103_cnt);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_01 v_ins104_cnt：' || v_ins104_cnt);
END IF;

  -- [原価品目] 登録
  pr_insert_cost_itm(p_ccn, p_bcr_type, v_insCostitm_cnt);
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_cost_itm v_insCostitm_cnt：' || v_insCostitm_cnt);
END IF;

  -- [原価品目明細] 登録
  pr_insert_cst_idet(p_ccn, p_bcr_type, v_insCstidet_cnt);
IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'pr_insert_cst_idet v_insCstidet_cnt：' || v_insCstidet_cnt);
END IF;

  -- 会社情報の更新
  --   一括洗替の場合はFTR原価繰越可能を'Y'に更新する
  IF p_runType = c_run_type_all THEN
    UPDATE
        CCN
    SET
        FTR_ELIGIBLE_FOR_ROLL_OVER = c_glovia_yes
    WHERE
        CCN = p_ccn;

IF c_debug = c_glovia_yes THEN
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '会社情報の更新：' || SQL%ROWCOUNT);
END IF;

  END IF;

  COMMIT;

  -- 排他制御解除
  pn_lockEnd(p_ccn);

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[標準原価積上情報] ' || TO_CHAR(v_ins103_totalCnt) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【追加件数】[標準原価積上情報（内訳）] ' || TO_CHAR(v_ins104_totalCnt) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

<<lb_error_exit>>
  ROLLBACK;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 削除
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）] を削除する。
  名前   : pr_delete
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_bcr_type_01      : IN  処理対象＝BCR種別（FTR、STD）の材料費退避用
    p_runType          : IN  処理種別（ALL：一括洗替、PART：差分登録）
    p_del103_cnt       : OUT 標準原価積上情報の削除件数
    p_del104_cnt       : OUT 標準原価積上情報（内訳）の削除件数
*******************************************************************************/
PROCEDURE pr_delete(
  p_ccn         IN c_f103d.ccn%TYPE,
  p_bcr_type    IN c_f103d.bcr_type%TYPE,
  p_bcr_type_01 IN c_f103d.bcr_type%TYPE,
  p_runType     IN VARCHAR2,
  p_del103_cnt OUT NUMBER,
  p_del104_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_delete';

  -- 一括洗替
  IF p_runType = c_run_type_all THEN
    -- [原価品目] を削除
    DELETE
    FROM
        cost_itm
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type
    ;

    -- [原価品目明細] を削除
    DELETE
    FROM
        cst_idet
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type
    ;

    -- [標準原価積上情報] を削除
    DELETE
    FROM
        c_f103d
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type
    ;

    p_del103_cnt := SQL%ROWCOUNT;

    -- [標準原価積上情報]（材料費保管用） を削除
    DELETE
    FROM
        c_f103d
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type_01
    ;

    -- [標準原価積上情報（内訳）] を削除
    DELETE
    FROM
        c_f104d
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type
    ;
    p_del104_cnt := SQL%ROWCOUNT;

    -- [標準原価積上情報（内訳）]（材料費保管用） を削除
    DELETE
    FROM
        c_f104d
    WHERE
        ccn      = p_ccn
    AND bcr_type = p_bcr_type_01
    ;

  -- 差分登録
  ELSE

    -- [原価品目] を削除
    DELETE
    FROM
        cost_itm t2
    WHERE
        t2.ccn       = p_ccn
    AND t2.bcr_type  = p_bcr_type
    AND EXISTS (SELECT
                  'X'
                FROM
                  item_ccn ic
                WHERE
                      ic.ccn      = t2.ccn
                  AND ic.item     = t2.item
                  AND ic.revision = t2.revision
                  AND ic.make     = c_glovia_null_string
               )
    AND user_num3 = 0
    ;

    -- [原価品目明細] を削除
    DELETE
    FROM
        cst_idet t2
    WHERE
        t2.ccn      = p_ccn
    AND t2.bcr_type = p_bcr_type
    AND NOT EXISTS (SELECT
                      'X'
                    FROM
                      cost_itm t1
                    WHERE
                          t1.ccn      = t2.ccn
                      AND t1.bcr_type = t2.bcr_type
                      AND t1.item = t2.item
                      AND t1.revision = t2.revision
                      AND t1.bcr_alt = t2.bcr_alt
                      AND t1.user_num3 > 0
                   )
    ;

    -- [標準原価積上情報（内訳）] を削除
    DELETE
    FROM
        c_f104d t2
    WHERE
        t2.ccn = p_ccn
    AND t2.bcr_type = p_bcr_type
    AND NOT EXISTS (SELECT
                      'X'
                    FROM
                      cost_itm t1
                    WHERE
                          t1.ccn      = t2.ccn
                      AND t1.bcr_type = t2.bcr_type
                      AND t1.item = t2.item
                      AND t1.revision = t2.revision
                      AND t1.bcr_alt = t2.bcr_alt
                      AND t1.user_num3 > 0
                   )
    ;
    p_del104_cnt := SQL%ROWCOUNT;

    -- [標準原価積上情報（内訳）] （材料費保管用）を削除
    DELETE
    FROM
        c_f104d t2
    WHERE
        t2.ccn = p_ccn
    AND t2.bcr_type = p_bcr_type_01
    AND NOT EXISTS (SELECT
                      'X'
                    FROM
                      cost_itm t1
                    WHERE
                          t1.ccn      = t2.ccn
                      AND t1.bcr_type = t2.bcr_type
                      AND t1.item = t2.item
                      AND t1.revision = t2.revision
                      AND t1.bcr_alt = t2.bcr_alt
                      AND t1.user_num3 > 0
                   )
    ;

    -- [標準原価積上情報] を削除
    DELETE
    FROM
        c_f103d t2
    WHERE
        t2.ccn = p_ccn
    AND t2.bcr_type = p_bcr_type
    AND NOT EXISTS (SELECT
                      'X'
                    FROM
                      cost_itm t1
                    WHERE
                          t1.ccn      = t2.ccn
                      AND t1.bcr_type = t2.bcr_type
                      AND t1.item = t2.item
                      AND t1.revision = t2.revision
                      AND t1.bcr_alt = t2.bcr_alt
                      AND t1.user_num3 > 0
                   )
    ;
    p_del103_cnt := SQL%ROWCOUNT;

    -- [標準原価積上情報] （材料費保管用）を削除
    DELETE
    FROM
        c_f103d t2
    WHERE
        t2.ccn      = p_ccn
    AND t2.bcr_type = p_bcr_type_01
    AND NOT EXISTS (SELECT
                      'X'
                    FROM
                      cost_itm t1
                    WHERE
                          t1.ccn      = t2.ccn
                      AND t1.bcr_type = t2.bcr_type
                      AND t1.item = t2.item
                      AND t1.revision = t2.revision
                      AND t1.bcr_alt = t2.bcr_alt
                      AND t1.user_num3 > 0
                   )
    ;

  END IF;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_delete;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 登録＿直前
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）] を登録する（直前）
  名前   : pr_insert_recent
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
    p_ins104_cnt       : OUT 標準原価積上情報（内訳）の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_recent(
  p_ccn        IN c_f103d.ccn%TYPE,
  p_bcr_type   IN c_f103d.bcr_type%TYPE,
  p_year_month IN c_f204d.year_month%TYPE,
  p_cost_asof  IN c_f103d.cost_asof%TYPE,
  p_ins103_cnt OUT NUMBER,
  p_ins104_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN


  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_insert_recent';

  -------------------------------------------------------------------------------
  -- 更新パターン：INS1-1
  -- 処理条件　　：一括または差分、STDまたはFTR
  -- 処理概要　　：直前データから登録
  -- 処理詳細　　：C_F203D → C_F103D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t2.ccn
     ,p_bcr_type
     ,t2.item
     ,t2.revision
     ,c_sp
     ,p_cost_asof
     ,c_sp
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.sum_rec_untprc_dtl30, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.sum_rec_untprc_dtl30, 0) END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.sum_rec_untprc_dtl30, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.sum_rec_untprc_dtl30, 0) END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.sum_rec_untprc_dtl30, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.sum_rec_untprc_dtl30, 0) END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.sum_rec_untprc_dtl30, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.sum_rec_untprc_dtl30, 0) END
     ,c_sp
     ,c_sp
     ,'INS1-1;C_F203D;' || t2.year_month
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      c_f203d t2 ON
          t2.ccn = t1.ccn
      AND t2.item = t1.item
      AND t2.revision = t1.revision
      -- 基準月
      AND t2.year_month =
              (
              SELECT
                  MAX(year_month)
              FROM
                  c_f203d
              WHERE
                  ccn = t2.ccn
              AND item = t2.item
              AND revision = t2.revision
              AND year_month <= p_year_month
              )
      -- 合計が 0 以外
      AND t2.sum_rec_untprc_dtl30 != 0
      LEFT JOIN um_itm_s uis
       ON uis.item       = t1.item
      AND uis.revision   = t1.revision
      AND uis.um_itm_in  = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN um_gen_s ugs
       ON ugs.um_in      = t1.buy_um
      AND ugs.um_out     = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins103_cnt := SQL%ROWCOUNT;

  -------------------------------------------------------------------------------
  -- 更新パターン：INS1-2
  -- 処理条件　　：一括または差分、STDまたはFTR
  -- 処理概要　　：直前データから登録
  -- 処理詳細　　：C_F203D → C_F104D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f104d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,NVL(t2.mkt_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t2.mkt_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.mkt_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t2.dsc_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.dsc_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t2.sum_rec_untprc_dtl1 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl2 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl3 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl4 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl5 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl6 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl7 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl8 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl9 , 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl10, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl11, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl12, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl13, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl14, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl15, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl16, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl17, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl18, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl19, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl20, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl21, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl22, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl23, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl24, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl25, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl26, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl27, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl28, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl29, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,NVL(t2.sum_rec_untprc_dtl30, 0) / CASE WHEN t1.buy_um <> t1.stock_um THEN  NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE 1 END
     ,c_sp
     ,c_sp
     ,'INS1-2;C_F203D;' || t2.year_month
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      c_f203d t2 ON
          t2.ccn = t1.ccn
      AND t2.item = t1.item
      AND t2.revision = t1.revision
      -- 基準月
      AND t2.year_month =
              (
              SELECT
                  MAX(year_month)
              FROM
                  c_f203d
              WHERE
                  ccn = t2.ccn
              AND item = t2.item
              AND revision = t2.revision
              AND year_month <= p_year_month
              )
      -- 合計が 0 以外
      AND t2.sum_rec_untprc_dtl30 != 0
      LEFT JOIN um_itm_s uis
       ON uis.item       = t1.item
      AND uis.revision   = t1.revision
      AND uis.um_itm_in  = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN um_gen_s ugs
       ON ugs.um_in      = t1.buy_um
      AND ugs.um_out     = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f104d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins104_cnt := SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_recent;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 登録＿標準
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）] を登録する（標準）
  名前   : pr_insert_standard
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
    p_ins104_cnt       : OUT 標準原価積上情報（内訳）の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_standard(
  p_ccn        IN c_f103d.ccn%TYPE,
  p_bcr_type   IN c_f103d.bcr_type%TYPE,
  p_year_month IN c_f204d.year_month%TYPE,
  p_cost_asof  IN c_f103d.cost_asof%TYPE,
  p_ins103_cnt OUT NUMBER,
  p_ins104_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_insert_standard';

  -------------------------------------------------------------------------------
  -- 更新パターン：INS2-1
  -- 処理条件　　：差分（一括は引数エラー）、処理対象はFTRのみ
  -- 処理概要　　：標準データから登録
  -- 処理詳細　　：C_F103D（STD） → C_F103D（FTR）
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t2.item
     ,t2.revision
     ,c_sp
     ,p_cost_asof
     ,c_sp
     ,self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,SELF_VA_COST1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,self_va_cost1
     ,c_sp
     ,c_sp
     ,'INS2-1;C_F103D;STD'
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      c_f103d t2 ON
          t2.ccn      = t1.ccn
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
      AND t2.bcr_type = c_bcr_type_std_01 -- 固定
      AND t2.self_va_cost1 != 0
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;
  p_ins103_cnt := SQL%ROWCOUNT;

  -------------------------------------------------------------------------------
  -- 更新パターン：INS2-2
  -- 処理条件　　：差分（一括は引数エラー）、処理対象はFTRのみ
  -- 処理概要　　：標準データから登録
  -- 処理詳細　　：C_F104D（STD） → C_F104D（FTR）
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f104d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,NVL(t3.mkt_slf_va_cst_dtl1, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl2, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl3, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl4, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl5, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl6, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl7, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl8, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl9, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl10, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl11, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl12, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl13, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl14, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl15, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl16, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl17, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl18, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl19, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl20, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl21, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl22, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl23, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl24, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl25, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl26, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl27, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl28, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl29, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.mkt_slf_va_cst_dtl1, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl2, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl3, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl4, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl5, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl6, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl7, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl8, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl9, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl10, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl11, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl12, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl13, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl14, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl15, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl16, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl17, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl18, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl19, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl20, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl21, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl22, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl23, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl24, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl25, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl26, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl27, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl28, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl29, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl30, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl1, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl2, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl3, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl4, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl5, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl6, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl7, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl8, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl9, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl10, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl11, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl12, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl13, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl14, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl15, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl16, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl17, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl18, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl19, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl20, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl21, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl22, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl23, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl24, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl25, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl26, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl27, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl28, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl29, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.dsc_slf_va_cst_dtl1, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl2, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl3, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl4, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl5, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl6, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl7, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl8, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl9, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl10, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl11, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl12, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl13, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl14, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl15, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl16, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl17, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl18, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl19, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl20, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl21, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl22, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl23, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl24, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl25, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl26, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl27, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl28, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl29, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl30, 0)
     ,NVL(t3.sum_slf_va_cst_dtl1, 0)
     ,NVL(t3.sum_slf_va_cst_dtl2, 0)
     ,NVL(t3.sum_slf_va_cst_dtl3, 0)
     ,NVL(t3.sum_slf_va_cst_dtl4, 0)
     ,NVL(t3.sum_slf_va_cst_dtl5, 0)
     ,NVL(t3.sum_slf_va_cst_dtl6, 0)
     ,NVL(t3.sum_slf_va_cst_dtl7, 0)
     ,NVL(t3.sum_slf_va_cst_dtl8, 0)
     ,NVL(t3.sum_slf_va_cst_dtl9, 0)
     ,NVL(t3.sum_slf_va_cst_dtl10, 0)
     ,NVL(t3.sum_slf_va_cst_dtl11, 0)
     ,NVL(t3.sum_slf_va_cst_dtl12, 0)
     ,NVL(t3.sum_slf_va_cst_dtl13, 0)
     ,NVL(t3.sum_slf_va_cst_dtl14, 0)
     ,NVL(t3.sum_slf_va_cst_dtl15, 0)
     ,NVL(t3.sum_slf_va_cst_dtl16, 0)
     ,NVL(t3.sum_slf_va_cst_dtl17, 0)
     ,NVL(t3.sum_slf_va_cst_dtl18, 0)
     ,NVL(t3.sum_slf_va_cst_dtl19, 0)
     ,NVL(t3.sum_slf_va_cst_dtl20, 0)
     ,NVL(t3.sum_slf_va_cst_dtl21, 0)
     ,NVL(t3.sum_slf_va_cst_dtl22, 0)
     ,NVL(t3.sum_slf_va_cst_dtl23, 0)
     ,NVL(t3.sum_slf_va_cst_dtl24, 0)
     ,NVL(t3.sum_slf_va_cst_dtl25, 0)
     ,NVL(t3.sum_slf_va_cst_dtl26, 0)
     ,NVL(t3.sum_slf_va_cst_dtl27, 0)
     ,NVL(t3.sum_slf_va_cst_dtl28, 0)
     ,NVL(t3.sum_slf_va_cst_dtl29, 0)
     ,NVL(t3.sum_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.sum_slf_va_cst_dtl1, 0)
     ,NVL(t3.sum_slf_va_cst_dtl2, 0)
     ,NVL(t3.sum_slf_va_cst_dtl3, 0)
     ,NVL(t3.sum_slf_va_cst_dtl4, 0)
     ,NVL(t3.sum_slf_va_cst_dtl5, 0)
     ,NVL(t3.sum_slf_va_cst_dtl6, 0)
     ,NVL(t3.sum_slf_va_cst_dtl7, 0)
     ,NVL(t3.sum_slf_va_cst_dtl8, 0)
     ,NVL(t3.sum_slf_va_cst_dtl9, 0)
     ,NVL(t3.sum_slf_va_cst_dtl10, 0)
     ,NVL(t3.sum_slf_va_cst_dtl11, 0)
     ,NVL(t3.sum_slf_va_cst_dtl12, 0)
     ,NVL(t3.sum_slf_va_cst_dtl13, 0)
     ,NVL(t3.sum_slf_va_cst_dtl14, 0)
     ,NVL(t3.sum_slf_va_cst_dtl15, 0)
     ,NVL(t3.sum_slf_va_cst_dtl16, 0)
     ,NVL(t3.sum_slf_va_cst_dtl17, 0)
     ,NVL(t3.sum_slf_va_cst_dtl18, 0)
     ,NVL(t3.sum_slf_va_cst_dtl19, 0)
     ,NVL(t3.sum_slf_va_cst_dtl20, 0)
     ,NVL(t3.sum_slf_va_cst_dtl21, 0)
     ,NVL(t3.sum_slf_va_cst_dtl22, 0)
     ,NVL(t3.sum_slf_va_cst_dtl23, 0)
     ,NVL(t3.sum_slf_va_cst_dtl24, 0)
     ,NVL(t3.sum_slf_va_cst_dtl25, 0)
     ,NVL(t3.sum_slf_va_cst_dtl26, 0)
     ,NVL(t3.sum_slf_va_cst_dtl27, 0)
     ,NVL(t3.sum_slf_va_cst_dtl28, 0)
     ,NVL(t3.sum_slf_va_cst_dtl29, 0)
     ,NVL(t3.sum_slf_va_cst_dtl30, 0)
     ,c_sp
     ,c_sp
     ,'INS2-2;C_F104D;STD'
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      ITEM_CCN t1
      INNER JOIN
      c_f103d t2 ON
          t2.ccn      = t1.ccn
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
      AND t2.bcr_type = c_bcr_type_std_01 -- 固定
      AND t2.self_va_cost1 != 0
      INNER JOIN
      c_f104d t3 ON
          t2.ccn      = t3.ccn
      AND t2.item     = t3.item
      AND t2.revision = t3.revision
      AND t2.bcr_type = t3.bcr_type
      AND t2.bcr_alt  = t3.bcr_alt
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 仕掛品でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f104d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;


  p_ins104_cnt := SQL%ROWCOUNT;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_standard;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 登録＿購入単価＿仕入先結合
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）] を登録する（購入単価＿仕入先結合）
  名前   : pr_insert_unitPrice_vendor
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
    p_ins104_cnt       : OUT 標準原価積上情報（内訳）の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_unitPrice_vendor(
  p_ccn        IN c_f103d.ccn%TYPE,
  p_bcr_type   IN c_f103d.bcr_type%TYPE,
  p_year_month IN c_f204d.year_month%TYPE,
  p_cost_asof  IN c_f103d.cost_asof%TYPE,
  p_ins103_cnt OUT NUMBER,
  p_ins104_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_insert_unitPrice_vendor';

  -------------------------------------------------------------------------------
  -- 更新パターン：INS3-1
  -- 処理条件　　：一括または差分
  -- 処理概要　　：購入単価データから登録（仕入先で結合）
  -- 処理詳細　　：IVEN_PQ → C_F103D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,c_sp
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS sum_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS sum_va_cost20
     ,c_sp
     ,c_sp
     ,'INS3-1;IVEN_PQ;' || t2.vendor
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      iven_pq t2 ON
          t2.ccn = t1.ccn
      AND t2.item = t1.item
      AND t2.revision = t1.revision
      AND t2.vendor = t1.vendor
      AND t2.pur_loc = c_sp
      AND t2.iven_pq_qty = 0
      AND TO_DATE(p_year_month || '01') BETWEEN t2.user_date AND t2.iven_pd_date
      -- 購買単価が 0 以外
      AND NVL(t2.unit_price, 0) != 0
      LEFT JOIN um_itm_s uis
       ON uis.item       = t1.item
      AND uis.revision   = t1.revision
      AND uis.um_itm_in  = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN um_gen_s ugs
       ON ugs.um_in      = t1.buy_um
      AND ugs.um_out     = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins103_cnt := SQL%ROWCOUNT;

  -------------------------------------------------------------------------------
  -- 更新パターン：INS3-2
  -- 処理条件　　：一括または差分
  -- 処理概要　　：購入単価データから登録（仕入先で結合）
  -- 処理詳細　　：C_C111DまたはIVEN_PQ → C_F104D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f104d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,NVL(t3.mkt_untprc_dtl1, 0)
     ,NVL(t3.mkt_untprc_dtl2, 0)
     ,NVL(t3.mkt_untprc_dtl3, 0)
     ,NVL(t3.mkt_untprc_dtl4, 0)
     ,NVL(t3.mkt_untprc_dtl5, 0)
     ,NVL(t3.mkt_untprc_dtl6, 0)
     ,NVL(t3.mkt_untprc_dtl7, 0)
     ,NVL(t3.mkt_untprc_dtl8, 0)
     ,NVL(t3.mkt_untprc_dtl9, 0)
     ,NVL(t3.mkt_untprc_dtl10, 0)
     ,NVL(t3.mkt_untprc_dtl11, 0)
     ,NVL(t3.mkt_untprc_dtl12, 0)
     ,NVL(t3.mkt_untprc_dtl13, 0)
     ,NVL(t3.mkt_untprc_dtl14, 0)
     ,NVL(t3.mkt_untprc_dtl15, 0)
     ,NVL(t3.mkt_untprc_dtl16, 0)
     ,NVL(t3.mkt_untprc_dtl17, 0)
     ,NVL(t3.mkt_untprc_dtl18, 0)
     ,NVL(t3.mkt_untprc_dtl19, 0)
     ,NVL(t3.mkt_untprc_dtl20, 0)
     ,NVL(t3.mkt_untprc_dtl21, 0)
     ,NVL(t3.mkt_untprc_dtl22, 0)
     ,NVL(t3.mkt_untprc_dtl23, 0)
     ,NVL(t3.mkt_untprc_dtl24, 0)
     ,NVL(t3.mkt_untprc_dtl25, 0)
     ,NVL(t3.mkt_untprc_dtl26, 0)
     ,NVL(t3.mkt_untprc_dtl27, 0)
     ,NVL(t3.mkt_untprc_dtl28, 0)
     ,NVL(t3.mkt_untprc_dtl29, 0)
     ,NVL(t3.mkt_untprc_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.mkt_untprc_dtl1, 0)
     ,NVL(t3.mkt_untprc_dtl2, 0)
     ,NVL(t3.mkt_untprc_dtl3, 0)
     ,NVL(t3.mkt_untprc_dtl4, 0)
     ,NVL(t3.mkt_untprc_dtl5, 0)
     ,NVL(t3.mkt_untprc_dtl6, 0)
     ,NVL(t3.mkt_untprc_dtl7, 0)
     ,NVL(t3.mkt_untprc_dtl8, 0)
     ,NVL(t3.mkt_untprc_dtl9, 0)
     ,NVL(t3.mkt_untprc_dtl10, 0)
     ,NVL(t3.mkt_untprc_dtl11, 0)
     ,NVL(t3.mkt_untprc_dtl12, 0)
     ,NVL(t3.mkt_untprc_dtl13, 0)
     ,NVL(t3.mkt_untprc_dtl14, 0)
     ,NVL(t3.mkt_untprc_dtl15, 0)
     ,NVL(t3.mkt_untprc_dtl16, 0)
     ,NVL(t3.mkt_untprc_dtl17, 0)
     ,NVL(t3.mkt_untprc_dtl18, 0)
     ,NVL(t3.mkt_untprc_dtl19, 0)
     ,NVL(t3.mkt_untprc_dtl20, 0)
     ,NVL(t3.mkt_untprc_dtl21, 0)
     ,NVL(t3.mkt_untprc_dtl22, 0)
     ,NVL(t3.mkt_untprc_dtl23, 0)
     ,NVL(t3.mkt_untprc_dtl24, 0)
     ,NVL(t3.mkt_untprc_dtl25, 0)
     ,NVL(t3.mkt_untprc_dtl26, 0)
     ,NVL(t3.mkt_untprc_dtl27, 0)
     ,NVL(t3.mkt_untprc_dtl28, 0)
     ,NVL(t3.mkt_untprc_dtl29, 0)
     ,NVL(t3.mkt_untprc_dtl30, 0)
     ,NVL(t3.dsc_untprc_dtl1, 0)
     ,NVL(t3.dsc_untprc_dtl2, 0)
     ,NVL(t3.dsc_untprc_dtl3, 0)
     ,NVL(t3.dsc_untprc_dtl4, 0)
     ,NVL(t3.dsc_untprc_dtl5, 0)
     ,NVL(t3.dsc_untprc_dtl6, 0)
     ,NVL(t3.dsc_untprc_dtl7, 0)
     ,NVL(t3.dsc_untprc_dtl8, 0)
     ,NVL(t3.dsc_untprc_dtl9, 0)
     ,NVL(t3.dsc_untprc_dtl10, 0)
     ,NVL(t3.dsc_untprc_dtl11, 0)
     ,NVL(t3.dsc_untprc_dtl12, 0)
     ,NVL(t3.dsc_untprc_dtl13, 0)
     ,NVL(t3.dsc_untprc_dtl14, 0)
     ,NVL(t3.dsc_untprc_dtl15, 0)
     ,NVL(t3.dsc_untprc_dtl16, 0)
     ,NVL(t3.dsc_untprc_dtl17, 0)
     ,NVL(t3.dsc_untprc_dtl18, 0)
     ,NVL(t3.dsc_untprc_dtl19, 0)
     ,NVL(t3.dsc_untprc_dtl20, 0)
     ,NVL(t3.dsc_untprc_dtl21, 0)
     ,NVL(t3.dsc_untprc_dtl22, 0)
     ,NVL(t3.dsc_untprc_dtl23, 0)
     ,NVL(t3.dsc_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.dsc_untprc_dtl25, 0)
     ,NVL(t3.dsc_untprc_dtl26, 0)
     ,NVL(t3.dsc_untprc_dtl27, 0)
     ,NVL(t3.dsc_untprc_dtl28, 0)
     ,NVL(t3.dsc_untprc_dtl29, 0)
     ,NVL(t3.dsc_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.dsc_untprc_dtl1, 0)
     ,NVL(t3.dsc_untprc_dtl2, 0)
     ,NVL(t3.dsc_untprc_dtl3, 0)
     ,NVL(t3.dsc_untprc_dtl4, 0)
     ,NVL(t3.dsc_untprc_dtl5, 0)
     ,NVL(t3.dsc_untprc_dtl6, 0)
     ,NVL(t3.dsc_untprc_dtl7, 0)
     ,NVL(t3.dsc_untprc_dtl8, 0)
     ,NVL(t3.dsc_untprc_dtl9, 0)
     ,NVL(t3.dsc_untprc_dtl10, 0)
     ,NVL(t3.dsc_untprc_dtl11, 0)
     ,NVL(t3.dsc_untprc_dtl12, 0)
     ,NVL(t3.dsc_untprc_dtl13, 0)
     ,NVL(t3.dsc_untprc_dtl14, 0)
     ,NVL(t3.dsc_untprc_dtl15, 0)
     ,NVL(t3.dsc_untprc_dtl16, 0)
     ,NVL(t3.dsc_untprc_dtl17, 0)
     ,NVL(t3.dsc_untprc_dtl18, 0)
     ,NVL(t3.dsc_untprc_dtl19, 0)
     ,NVL(t3.dsc_untprc_dtl20, 0)
     ,NVL(t3.dsc_untprc_dtl21, 0)
     ,NVL(t3.dsc_untprc_dtl22, 0)
     ,NVL(t3.dsc_untprc_dtl23, 0)
     ,NVL(t3.dsc_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.dsc_untprc_dtl25, 0)
     ,NVL(t3.dsc_untprc_dtl26, 0)
     ,NVL(t3.dsc_untprc_dtl27, 0)
     ,NVL(t3.dsc_untprc_dtl28, 0)
     ,NVL(t3.dsc_untprc_dtl29, 0)
     ,NVL(t3.dsc_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl1, 0)
     ,NVL(t3.sum_untprc_dtl2, 0)
     ,NVL(t3.sum_untprc_dtl3, 0)
     ,NVL(t3.sum_untprc_dtl4, 0)
     ,NVL(t3.sum_untprc_dtl5, 0)
     ,NVL(t3.sum_untprc_dtl6, 0)
     ,NVL(t3.sum_untprc_dtl7, 0)
     ,NVL(t3.sum_untprc_dtl8, 0)
     ,NVL(t3.sum_untprc_dtl9, 0)
     ,NVL(t3.sum_untprc_dtl10, 0)
     ,NVL(t3.sum_untprc_dtl11, 0)
     ,NVL(t3.sum_untprc_dtl12, 0)
     ,NVL(t3.sum_untprc_dtl13, 0)
     ,NVL(t3.sum_untprc_dtl14, 0)
     ,NVL(t3.sum_untprc_dtl15, 0)
     ,NVL(t3.sum_untprc_dtl16, 0)
     ,NVL(t3.sum_untprc_dtl17, 0)
     ,NVL(t3.sum_untprc_dtl18, 0)
     ,NVL(t3.sum_untprc_dtl19, 0)
     ,NVL(t3.sum_untprc_dtl20, 0)
     ,NVL(t3.sum_untprc_dtl21, 0)
     ,NVL(t3.sum_untprc_dtl22, 0)
     ,NVL(t3.sum_untprc_dtl23, 0)
     ,NVL(t3.sum_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl25, 0)
     ,NVL(t3.sum_untprc_dtl26, 0)
     ,NVL(t3.sum_untprc_dtl27, 0)
     ,NVL(t3.sum_untprc_dtl28, 0)
     ,NVL(t3.sum_untprc_dtl29, 0)
     ,NVL(t3.sum_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.sum_untprc_dtl1, 0)
     ,NVL(t3.sum_untprc_dtl2, 0)
     ,NVL(t3.sum_untprc_dtl3, 0)
     ,NVL(t3.sum_untprc_dtl4, 0)
     ,NVL(t3.sum_untprc_dtl5, 0)
     ,NVL(t3.sum_untprc_dtl6, 0)
     ,NVL(t3.sum_untprc_dtl7, 0)
     ,NVL(t3.sum_untprc_dtl8, 0)
     ,NVL(t3.sum_untprc_dtl9, 0)
     ,NVL(t3.sum_untprc_dtl10, 0)
     ,NVL(t3.sum_untprc_dtl11, 0)
     ,NVL(t3.sum_untprc_dtl12, 0)
     ,NVL(t3.sum_untprc_dtl13, 0)
     ,NVL(t3.sum_untprc_dtl14, 0)
     ,NVL(t3.sum_untprc_dtl15, 0)
     ,NVL(t3.sum_untprc_dtl16, 0)
     ,NVL(t3.sum_untprc_dtl17, 0)
     ,NVL(t3.sum_untprc_dtl18, 0)
     ,NVL(t3.sum_untprc_dtl19, 0)
     ,NVL(t3.sum_untprc_dtl20, 0)
     ,NVL(t3.sum_untprc_dtl21, 0)
     ,NVL(t3.sum_untprc_dtl22, 0)
     ,NVL(t3.sum_untprc_dtl23, 0)
     ,NVL(t3.sum_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl25, 0)
     ,NVL(t3.sum_untprc_dtl26, 0)
     ,NVL(t3.sum_untprc_dtl27, 0)
     ,NVL(t3.sum_untprc_dtl28, 0)
     ,NVL(t3.sum_untprc_dtl29, 0)
     ,NVL(t3.sum_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,c_sp
     ,c_sp
     ,'INS3-2;' || CASE WHEN t3.ccn IS NULL THEN 'IVEN_PQ;' || t2.vendor  ELSE 'C_C111D;' || t3.vendor END
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      iven_pq t2 ON
          t2.ccn = t1.ccn
      AND t2.item = t1.item
      AND t2.revision = t1.revision
      AND t2.vendor = t1.vendor
      AND TO_DATE(p_year_month || '01') BETWEEN t2.user_date AND t2.iven_pd_date
      AND t2.iven_pq_qty = 0
      AND NVL(t2.unit_price, 0) != 0
      LEFT JOIN
      c_c111d t3
       ON t3.ccn      = t2.ccn
      AND t3.item     = t2.item
      AND t3.revision = t2.revision
      AND t3.vendor   = t2.vendor
      AND t3.pur_loc  = t2.pur_loc
      AND t3.effbeg_date  = t2.user_date
  --    AND t3.iven_pq_qty   = t2.iven_pq_qty
      LEFT JOIN um_itm_s uis
       ON uis.item       = t1.item
      AND uis.revision   = t1.revision
      AND uis.um_itm_in  = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN um_gen_s ugs
       ON ugs.um_in      = t1.buy_um
      AND ugs.um_out     = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f104d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins104_cnt := SQL%ROWCOUNT;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_unitPrice_vendor;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 登録＿購入単価＿単価最大値
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）] を登録する（購入単価＿単価最大値）
  名前   : pr_insert_unitPrice_max
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
    p_ins104_cnt       : OUT 標準原価積上情報（内訳）の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_unitPrice_max(
  p_ccn        IN c_f103d.ccn%TYPE,
  p_bcr_type   IN c_f103d.bcr_type%TYPE,
  p_year_month IN c_f204d.year_month%TYPE,
  p_cost_asof  IN c_f103d.cost_asof%TYPE,
  p_ins103_cnt OUT NUMBER,
  p_ins104_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_insert_unitPrice_max';

  -------------------------------------------------------------------------------
  -- 更新パターン：INS4-1
  -- 処理条件　　：一括または差分
  -- 処理概要　　：購入単価データから登録（仕入先で結合しない）
  -- 処理詳細　　：IVEN_PQ → C_F103D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,c_sp
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS self_va_cost20
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS sum_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END AS sum_va_cost20
     ,c_sp
     ,c_sp
     ,'INS4-1;IVEN_PQ;' || t2.vendor
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      (
-- 2017-04-26 MOD-S by FJ)Shige キー重複不具合対応
--          SELECT
--              ccn
--             ,item
--             ,revision
--             ,MIN(vendor) as vendor
--             ,pur_loc
--             ,iven_pd_date
--             ,iven_pq_qty
--             ,unit_price
--          FROM
--              (
--              SELECT
--                  iven_pq.ccn
--                 ,iven_pq.item
--                 ,iven_pq.revision
--                 ,iven_pq.unit_price
--                 ,iven_pq.pur_loc
--                 ,iven_pq.iven_pd_date
--                 ,iven_pq.iven_pq_qty
--                 ,iven_pq.vendor
--              FROM
--                  iven_pq
--                  INNER JOIN
--                  (
--                  SELECT
--                      ccn
--                     ,item
--                     ,revision
--                     ,pur_loc
--                     ,iven_pd_date
--                     ,iven_pq_qty
--                     ,MAX(unit_price) AS unit_price
--                  FROM
--                      iven_pq
--                  WHERE
--                      unit_price > 0
--                  AND TO_DATE(p_year_month || '01') BETWEEN user_date AND iven_pd_date
--                  AND NVL(unit_price, 0) != 0
--                  AND iven_pq_qty = 0
--                  AND pur_loc = c_sp
--                  GROUP BY
--                      ccn
--                     ,item
--                     ,revision
--                     ,pur_loc
--                     ,iven_pd_date
--                     ,iven_pq_qty
--                  ) maxtbl
--                  ON
--                  iven_pq.ccn = maxtbl.ccn
--              AND iven_pq.item = maxtbl.item
--              AND iven_pq.revision = maxtbl.revision
--              AND iven_pq.unit_price = maxtbl.unit_price
--              AND iven_pq.pur_loc = maxtbl.pur_loc
--              AND iven_pq.iven_pd_date = maxtbl.iven_pd_date
--              AND iven_pq.iven_pq_qty = maxtbl.iven_pq_qty
--              ) iven_pq
--          GROUP BY
--              iven_pq.ccn
--             ,iven_pq.item
--             ,iven_pq.revision
--             ,iven_pq.pur_loc
--             ,iven_pq.iven_pd_date
--             ,iven_pq.iven_pq_qty
--             ,iven_pq.unit_price
       SELECT CCN, ITEM, REVISION, MIN(VENDOR) VENDOR, PUR_LOC, IVEN_PD_DATE, IVEN_PQ_QTY, UNIT_PRICE
         FROM (
                SELECT b.CCN, b.ITEM, b.REVISION, b.VENDOR, b.PUR_LOC, b.IVEN_PD_DATE, b.IVEN_PQ_QTY, b.UNIT_PRICE
                  FROM IVEN_PQ b
                 INNER JOIN ( SELECT a.CCN, a.ITEM, a.REVISION, a.PUR_LOC, a.IVEN_PQ_QTY, MAX(a.UNIT_PRICE) UNIT_PRICE
                                FROM IVEN_PQ a
                               WHERE a.UNIT_PRICE > 0
                                 AND TO_DATE(p_year_month || '01') BETWEEN user_date AND iven_pd_date
                                 AND iven_pq_qty = 0
                                 AND pur_loc = c_sp
                               GROUP BY a.CCN, a.ITEM, a.REVISION, a.PUR_LOC, a.IVEN_PQ_QTY
                             ) c
                         ON c.CCN = b.CCN AND c.ITEM = b.ITEM AND c.REVISION = b.REVISION AND c.PUR_LOC = b.PUR_LOC AND
                            c.IVEN_PQ_QTY = b.IVEN_PQ_QTY AND c.UNIT_PRICE = b.UNIT_PRICE
               )
        GROUP BY CCN, ITEM, REVISION, PUR_LOC, IVEN_PD_DATE, IVEN_PQ_QTY, UNIT_PRICE
-- 2017-04-26 MOD-E
      ) t2
       ON t2.ccn      = t1.ccn
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
      AND t2.vendor  <> t1.vendor
      LEFT JOIN
      um_itm_s uis
       ON uis.item = t1.item
      AND uis.revision = t1.revision
      AND uis.um_itm_in = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN
      um_gen_s ugs
       ON ugs.um_in = t1.buy_um
      AND ugs.um_out = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins103_cnt := SQL%ROWCOUNT;

  -------------------------------------------------------------------------------
  -- 更新パターン：INS4-2
  -- 処理条件　　：一括または差分
  -- 処理概要　　：購入単価データから登録（仕入先で結合しない）
  -- 処理詳細　　：C_C111DまたはIVEN_PQ → C_F104D
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f104d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,NVL(t3.mkt_untprc_dtl1, 0)
     ,NVL(t3.mkt_untprc_dtl2, 0)
     ,NVL(t3.mkt_untprc_dtl3, 0)
     ,NVL(t3.mkt_untprc_dtl4, 0)
     ,NVL(t3.mkt_untprc_dtl5, 0)
     ,NVL(t3.mkt_untprc_dtl6, 0)
     ,NVL(t3.mkt_untprc_dtl7, 0)
     ,NVL(t3.mkt_untprc_dtl8, 0)
     ,NVL(t3.mkt_untprc_dtl9, 0)
     ,NVL(t3.mkt_untprc_dtl10, 0)
     ,NVL(t3.mkt_untprc_dtl11, 0)
     ,NVL(t3.mkt_untprc_dtl12, 0)
     ,NVL(t3.mkt_untprc_dtl13, 0)
     ,NVL(t3.mkt_untprc_dtl14, 0)
     ,NVL(t3.mkt_untprc_dtl15, 0)
     ,NVL(t3.mkt_untprc_dtl16, 0)
     ,NVL(t3.mkt_untprc_dtl17, 0)
     ,NVL(t3.mkt_untprc_dtl18, 0)
     ,NVL(t3.mkt_untprc_dtl19, 0)
     ,NVL(t3.mkt_untprc_dtl20, 0)
     ,NVL(t3.mkt_untprc_dtl21, 0)
     ,NVL(t3.mkt_untprc_dtl22, 0)
     ,NVL(t3.mkt_untprc_dtl23, 0)
     ,NVL(t3.mkt_untprc_dtl24, 0)
     ,NVL(t3.mkt_untprc_dtl25, 0)
     ,NVL(t3.mkt_untprc_dtl26, 0)
     ,NVL(t3.mkt_untprc_dtl27, 0)
     ,NVL(t3.mkt_untprc_dtl28, 0)
     ,NVL(t3.mkt_untprc_dtl29, 0)
     ,NVL(t3.mkt_untprc_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.mkt_untprc_dtl1, 0)
     ,NVL(t3.mkt_untprc_dtl2, 0)
     ,NVL(t3.mkt_untprc_dtl3, 0)
     ,NVL(t3.mkt_untprc_dtl4, 0)
     ,NVL(t3.mkt_untprc_dtl5, 0)
     ,NVL(t3.mkt_untprc_dtl6, 0)
     ,NVL(t3.mkt_untprc_dtl7, 0)
     ,NVL(t3.mkt_untprc_dtl8, 0)
     ,NVL(t3.mkt_untprc_dtl9, 0)
     ,NVL(t3.mkt_untprc_dtl10, 0)
     ,NVL(t3.mkt_untprc_dtl11, 0)
     ,NVL(t3.mkt_untprc_dtl12, 0)
     ,NVL(t3.mkt_untprc_dtl13, 0)
     ,NVL(t3.mkt_untprc_dtl14, 0)
     ,NVL(t3.mkt_untprc_dtl15, 0)
     ,NVL(t3.mkt_untprc_dtl16, 0)
     ,NVL(t3.mkt_untprc_dtl17, 0)
     ,NVL(t3.mkt_untprc_dtl18, 0)
     ,NVL(t3.mkt_untprc_dtl19, 0)
     ,NVL(t3.mkt_untprc_dtl20, 0)
     ,NVL(t3.mkt_untprc_dtl21, 0)
     ,NVL(t3.mkt_untprc_dtl22, 0)
     ,NVL(t3.mkt_untprc_dtl23, 0)
     ,NVL(t3.mkt_untprc_dtl24, 0)
     ,NVL(t3.mkt_untprc_dtl25, 0)
     ,NVL(t3.mkt_untprc_dtl26, 0)
     ,NVL(t3.mkt_untprc_dtl27, 0)
     ,NVL(t3.mkt_untprc_dtl28, 0)
     ,NVL(t3.mkt_untprc_dtl29, 0)
     ,NVL(t3.mkt_untprc_dtl30, 0)
     ,NVL(t3.dsc_untprc_dtl1, 0)
     ,NVL(t3.dsc_untprc_dtl2, 0)
     ,NVL(t3.dsc_untprc_dtl3, 0)
     ,NVL(t3.dsc_untprc_dtl4, 0)
     ,NVL(t3.dsc_untprc_dtl5, 0)
     ,NVL(t3.dsc_untprc_dtl6, 0)
     ,NVL(t3.dsc_untprc_dtl7, 0)
     ,NVL(t3.dsc_untprc_dtl8, 0)
     ,NVL(t3.dsc_untprc_dtl9, 0)
     ,NVL(t3.dsc_untprc_dtl10, 0)
     ,NVL(t3.dsc_untprc_dtl11, 0)
     ,NVL(t3.dsc_untprc_dtl12, 0)
     ,NVL(t3.dsc_untprc_dtl13, 0)
     ,NVL(t3.dsc_untprc_dtl14, 0)
     ,NVL(t3.dsc_untprc_dtl15, 0)
     ,NVL(t3.dsc_untprc_dtl16, 0)
     ,NVL(t3.dsc_untprc_dtl17, 0)
     ,NVL(t3.dsc_untprc_dtl18, 0)
     ,NVL(t3.dsc_untprc_dtl19, 0)
     ,NVL(t3.dsc_untprc_dtl20, 0)
     ,NVL(t3.dsc_untprc_dtl21, 0)
     ,NVL(t3.dsc_untprc_dtl22, 0)
     ,NVL(t3.dsc_untprc_dtl23, 0)
     ,NVL(t3.dsc_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.dsc_untprc_dtl25, 0)
     ,NVL(t3.dsc_untprc_dtl26, 0)
     ,NVL(t3.dsc_untprc_dtl27, 0)
     ,NVL(t3.dsc_untprc_dtl28, 0)
     ,NVL(t3.dsc_untprc_dtl29, 0)
     ,NVL(t3.dsc_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.dsc_untprc_dtl1, 0)
     ,NVL(t3.dsc_untprc_dtl2, 0)
     ,NVL(t3.dsc_untprc_dtl3, 0)
     ,NVL(t3.dsc_untprc_dtl4, 0)
     ,NVL(t3.dsc_untprc_dtl5, 0)
     ,NVL(t3.dsc_untprc_dtl6, 0)
     ,NVL(t3.dsc_untprc_dtl7, 0)
     ,NVL(t3.dsc_untprc_dtl8, 0)
     ,NVL(t3.dsc_untprc_dtl9, 0)
     ,NVL(t3.dsc_untprc_dtl10, 0)
     ,NVL(t3.dsc_untprc_dtl11, 0)
     ,NVL(t3.dsc_untprc_dtl12, 0)
     ,NVL(t3.dsc_untprc_dtl13, 0)
     ,NVL(t3.dsc_untprc_dtl14, 0)
     ,NVL(t3.dsc_untprc_dtl15, 0)
     ,NVL(t3.dsc_untprc_dtl16, 0)
     ,NVL(t3.dsc_untprc_dtl17, 0)
     ,NVL(t3.dsc_untprc_dtl18, 0)
     ,NVL(t3.dsc_untprc_dtl19, 0)
     ,NVL(t3.dsc_untprc_dtl20, 0)
     ,NVL(t3.dsc_untprc_dtl21, 0)
     ,NVL(t3.dsc_untprc_dtl22, 0)
     ,NVL(t3.dsc_untprc_dtl23, 0)
     ,NVL(t3.dsc_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.dsc_untprc_dtl25, 0)
     ,NVL(t3.dsc_untprc_dtl26, 0)
     ,NVL(t3.dsc_untprc_dtl27, 0)
     ,NVL(t3.dsc_untprc_dtl28, 0)
     ,NVL(t3.dsc_untprc_dtl29, 0)
     ,NVL(t3.dsc_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl1, 0)
     ,NVL(t3.sum_untprc_dtl2, 0)
     ,NVL(t3.sum_untprc_dtl3, 0)
     ,NVL(t3.sum_untprc_dtl4, 0)
     ,NVL(t3.sum_untprc_dtl5, 0)
     ,NVL(t3.sum_untprc_dtl6, 0)
     ,NVL(t3.sum_untprc_dtl7, 0)
     ,NVL(t3.sum_untprc_dtl8, 0)
     ,NVL(t3.sum_untprc_dtl9, 0)
     ,NVL(t3.sum_untprc_dtl10, 0)
     ,NVL(t3.sum_untprc_dtl11, 0)
     ,NVL(t3.sum_untprc_dtl12, 0)
     ,NVL(t3.sum_untprc_dtl13, 0)
     ,NVL(t3.sum_untprc_dtl14, 0)
     ,NVL(t3.sum_untprc_dtl15, 0)
     ,NVL(t3.sum_untprc_dtl16, 0)
     ,NVL(t3.sum_untprc_dtl17, 0)
     ,NVL(t3.sum_untprc_dtl18, 0)
     ,NVL(t3.sum_untprc_dtl19, 0)
     ,NVL(t3.sum_untprc_dtl20, 0)
     ,NVL(t3.sum_untprc_dtl21, 0)
     ,NVL(t3.sum_untprc_dtl22, 0)
     ,NVL(t3.sum_untprc_dtl23, 0)
     ,NVL(t3.sum_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_uM THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl25, 0)
     ,NVL(t3.sum_untprc_dtl26, 0)
     ,NVL(t3.sum_untprc_dtl27, 0)
     ,NVL(t3.sum_untprc_dtl28, 0)
     ,NVL(t3.sum_untprc_dtl29, 0)
     ,NVL(t3.sum_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.sum_untprc_dtl1, 0)
     ,NVL(t3.sum_untprc_dtl2, 0)
     ,NVL(t3.sum_untprc_dtl3, 0)
     ,NVL(t3.sum_untprc_dtl4, 0)
     ,NVL(t3.sum_untprc_dtl5, 0)
     ,NVL(t3.sum_untprc_dtl6, 0)
     ,NVL(t3.sum_untprc_dtl7, 0)
     ,NVL(t3.sum_untprc_dtl8, 0)
     ,NVL(t3.sum_untprc_dtl9, 0)
     ,NVL(t3.sum_untprc_dtl10, 0)
     ,NVL(t3.sum_untprc_dtl11, 0)
     ,NVL(t3.sum_untprc_dtl12, 0)
     ,NVL(t3.sum_untprc_dtl13, 0)
     ,NVL(t3.sum_untprc_dtl14, 0)
     ,NVL(t3.sum_untprc_dtl15, 0)
     ,NVL(t3.sum_untprc_dtl16, 0)
     ,NVL(t3.sum_untprc_dtl17, 0)
     ,NVL(t3.sum_untprc_dtl18, 0)
     ,NVL(t3.sum_untprc_dtl19, 0)
     ,NVL(t3.sum_untprc_dtl20, 0)
     ,NVL(t3.sum_untprc_dtl21, 0)
     ,NVL(t3.sum_untprc_dtl22, 0)
     ,NVL(t3.sum_untprc_dtl23, 0)
     ,NVL(t3.sum_untprc_dtl24, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,NVL(t3.sum_untprc_dtl25, 0)
     ,NVL(t3.sum_untprc_dtl26, 0)
     ,NVL(t3.sum_untprc_dtl27, 0)
     ,NVL(t3.sum_untprc_dtl28, 0)
     ,NVL(t3.sum_untprc_dtl29, 0)
     ,NVL(t3.sum_untprc_dtl30, CASE WHEN t1.buy_um != t1.stock_um THEN NVL(t2.unit_price, 0) / NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0) ELSE NVL(t2.unit_price, 0) END)
     ,c_sp
     ,c_sp
     ,'INS4-2;' || CASE WHEN t3.ccn IS NULL THEN 'IVEN_PQ;' || t2.vendor  ELSE 'C_C111D;' || t3.vendor END
     ,0
     ,0
     ,0
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      (
          SELECT
             iven_pq.ccn
            ,iven_pq.item
            ,iven_pq.revision
            ,iven_pq.vendor
            ,iven_pq.pur_loc
            ,iven_pq.iven_pd_date
            ,iven_pq.iven_pq_qty
            ,iven_pq.unit_price
            ,iven_pq.user_date
          FROM
            iven_pq
          INNER JOIN
          (
-- 2017-04-26 MOD-S by FJ)Shige キー重複不具合対応
--              SELECT
--                  ccn
--                 ,item
--                 ,revision
--                 ,MIN(vendor) as vendor
--                 ,pur_loc
--                 ,iven_pd_date
--                 ,iven_pq_qty
--                 ,unit_price
--              FROM
--                  (
--                  SELECT
--                      iven_pq.ccn
--                     ,iven_pq.item
--                     ,iven_pq.revision
--                     ,iven_pq.unit_price
--                     ,iven_pq.pur_loc
--                     ,iven_pq.iven_pd_date
--                     ,iven_pq.iven_pq_qty
--                     ,iven_pq.vendor
--                  FROM
--                      iven_pq
--                      INNER JOIN
--                      (
--                      SELECT
--                          ccn
--                         ,item
--                         ,revision
--                         ,pur_loc
--                         ,iven_pd_date
--                         ,iven_pq_qty
--                         ,MAX(unit_price) AS unit_price
--                      FROM
--                          iven_pq
--                      WHERE
--                          unit_price > 0
--                      AND TO_DATE(p_year_month || '01') BETWEEN user_date AND iven_pd_date
--                      AND NVL(unit_price, 0) != 0
--                      AND iven_pq_qty = 0
--                      AND pur_loc = c_sp
--                      GROUP BY
--                          ccn
--                         ,item
--                         ,revision
--                         ,pur_loc
--                         ,iven_pd_date
--                         ,iven_pq_qty
--                      ) maxtbl
--                      ON
--                      iven_pq.ccn = maxtbl.ccn
--                  AND iven_pq.item = maxtbl.item
--                  AND iven_pq.revision = maxtbl.revision
--                  AND iven_pq.unit_price = maxtbl.unit_price
--                  AND iven_pq.pur_loc = maxtbl.pur_loc
--                  AND iven_pq.iven_pd_date = maxtbl.iven_pd_date
--                  AND iven_pq.iven_pq_qty = maxtbl.iven_pq_qty
--                  ) iven_pq
--              GROUP BY
--                  iven_pq.ccn
--                 ,iven_pq.item
--                 ,iven_pq.revision
--                 ,iven_pq.pur_loc
--                 ,iven_pq.iven_pd_date
--                 ,iven_pq.iven_pq_qty
--                 ,iven_pq.unit_price
       SELECT CCN, ITEM, REVISION, MIN(VENDOR) VENDOR, PUR_LOC, IVEN_PD_DATE, IVEN_PQ_QTY, UNIT_PRICE
         FROM (
                SELECT b.CCN, b.ITEM, b.REVISION, b.VENDOR, b.PUR_LOC, b.IVEN_PD_DATE, b.IVEN_PQ_QTY, b.UNIT_PRICE
                  FROM IVEN_PQ b
                 INNER JOIN ( SELECT a.CCN, a.ITEM, a.REVISION, a.PUR_LOC, a.IVEN_PQ_QTY, MAX(a.UNIT_PRICE) UNIT_PRICE
                                FROM IVEN_PQ a
                               WHERE a.UNIT_PRICE > 0
                                 AND TO_DATE(p_year_month || '01') BETWEEN user_date AND iven_pd_date
                                 AND iven_pq_qty = 0
                                 AND pur_loc = c_sp
                               GROUP BY a.CCN, a.ITEM, a.REVISION, a.PUR_LOC, a.IVEN_PQ_QTY
                             ) c
                         ON c.CCN = b.CCN AND c.ITEM = b.ITEM AND c.REVISION = b.REVISION AND c.PUR_LOC = b.PUR_LOC AND
                            c.IVEN_PQ_QTY = b.IVEN_PQ_QTY AND c.UNIT_PRICE = b.UNIT_PRICE
               )
        GROUP BY CCN, ITEM, REVISION, PUR_LOC, IVEN_PD_DATE, IVEN_PQ_QTY, UNIT_PRICE
-- 2017-04-26 MOD-E
          ) tmp
           ON iven_pq.ccn = tmp.ccn
          AND iven_pq.item = tmp.item
          AND iven_pq.revision = tmp.revision
          AND iven_pq.vendor = tmp.vendor
          AND iven_pq.pur_loc = tmp.pur_loc
          AND iven_pq.iven_pd_date = tmp.iven_pd_date
          AND iven_pq.iven_pq_qty = tmp.iven_pq_qty
      ) t2
       ON t2.ccn      = t1.ccn
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
      AND t2.vendor  <> t1.vendor
      LEFT JOIN
      c_c111d t3
       ON t3.ccn      = t2.ccn
      AND t3.item     = t2.item
      AND t3.revision = t2.revision
      AND t3.vendor   = t2.vendor
      AND t3.pur_loc  = t2.pur_loc
      AND t3.effbeg_date  = t2.user_date
      LEFT JOIN
      um_itm_s uis
       ON uis.item = t1.item
      AND uis.revision = t1.revision
      AND uis.um_itm_in = t1.buy_um
      AND uis.um_itm_out = t1.stock_um
      LEFT JOIN
      um_gen_s ugs
       ON ugs.um_in = t1.buy_um
      AND ugs.um_out = t1.stock_um
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f104d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins104_cnt := SQL%ROWCOUNT;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_unitPrice_max;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報]（材料退避用） 登録
  概要   : [標準原価積上情報] [標準原価積上情報（内訳）]（材料退避用） を登録する
  名前   : pr_insert_01
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_bcr_type_01      : IN  処理対象＝BCR種別（F01、S01）
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
    p_ins104_cnt       : OUT 標準原価積上情報（内訳）の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_01(
  p_ccn         IN c_f103d.ccn%TYPE,
  p_bcr_type    IN c_f103d.bcr_type%TYPE,
  p_bcr_type_01 IN c_f103d.bcr_type%TYPE,
  p_ins103_cnt  OUT NUMBER,
  p_ins104_cnt  OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_insert_01';

  -------------------------------------------------------------------------------
  -- 更新パターン：INS0
  -- 処理条件　　：FTR,STDとの差分
  -- 処理概要　　：FTR,STDから登録
  -- 処理詳細　　：C_F103D（FTR,STD） → C_F103D（F001,S001）
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,self_va_cost1
     ,self_va_cost2
     ,self_va_cost3
     ,self_va_cost4
     ,self_va_cost5
     ,self_va_cost6
     ,self_va_cost7
     ,self_va_cost8
     ,self_va_cost9
     ,self_va_cost10
     ,self_va_cost11
     ,self_va_cost12
     ,self_va_cost13
     ,self_va_cost14
     ,self_va_cost15
     ,self_va_cost16
     ,self_va_cost17
     ,self_va_cost18
     ,self_va_cost19
     ,self_va_cost20
     ,comp_va_cost1
     ,comp_va_cost2
     ,comp_va_cost3
     ,comp_va_cost4
     ,comp_va_cost5
     ,comp_va_cost6
     ,comp_va_cost7
     ,comp_va_cost8
     ,comp_va_cost9
     ,comp_va_cost10
     ,comp_va_cost11
     ,comp_va_cost12
     ,comp_va_cost13
     ,comp_va_cost14
     ,comp_va_cost15
     ,comp_va_cost16
     ,comp_va_cost17
     ,comp_va_cost18
     ,comp_va_cost19
     ,comp_va_cost20
     ,sum_va_cost1
     ,sum_va_cost2
     ,sum_va_cost3
     ,sum_va_cost4
     ,sum_va_cost5
     ,sum_va_cost6
     ,sum_va_cost7
     ,sum_va_cost8
     ,sum_va_cost9
     ,sum_va_cost10
     ,sum_va_cost11
     ,sum_va_cost12
     ,sum_va_cost13
     ,sum_va_cost14
     ,sum_va_cost15
     ,sum_va_cost16
     ,sum_va_cost17
     ,sum_va_cost18
     ,sum_va_cost19
     ,sum_va_cost20
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t2.ccn
     ,p_bcr_type_01
     ,t2.item
     ,t2.revision
     ,t2.bcr_alt
     ,t2.cost_asof
     ,t2.comp_irregular
     ,t2.self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,t2.self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,t2.self_va_cost1
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,t2.self_va_cost1
     ,t2.user_alpha1
     ,t2.user_alpha2
     ,t2.user_alpha3
     ,t2.user_num1
     ,t2.user_num2
     ,t2.user_num3
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      c_f103d t2
       ON t2.ccn      = t1.ccn
      AND t2.bcr_type = p_bcr_type      -- 引数のbcr種別
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済は対象外
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type_01
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_glovia_null_string
  )
  ;
  p_ins103_cnt := SQL%ROWCOUNT;

  -------------------------------------------------------------------------------
  -- 更新パターン：INS0
  -- 処理条件　　：FTR,STDとの差分
  -- 処理概要　　：FTR,STDから登録
  -- 処理詳細　　：C_F104D（FTR,STD） → C_F103D（F001,S001）
  -------------------------------------------------------------------------------
  INSERT
  INTO
      c_f104d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,mkt_slf_va_cst_dtl1
     ,mkt_slf_va_cst_dtl2
     ,mkt_slf_va_cst_dtl3
     ,mkt_slf_va_cst_dtl4
     ,mkt_slf_va_cst_dtl5
     ,mkt_slf_va_cst_dtl6
     ,mkt_slf_va_cst_dtl7
     ,mkt_slf_va_cst_dtl8
     ,mkt_slf_va_cst_dtl9
     ,mkt_slf_va_cst_dtl10
     ,mkt_slf_va_cst_dtl11
     ,mkt_slf_va_cst_dtl12
     ,mkt_slf_va_cst_dtl13
     ,mkt_slf_va_cst_dtl14
     ,mkt_slf_va_cst_dtl15
     ,mkt_slf_va_cst_dtl16
     ,mkt_slf_va_cst_dtl17
     ,mkt_slf_va_cst_dtl18
     ,mkt_slf_va_cst_dtl19
     ,mkt_slf_va_cst_dtl20
     ,mkt_slf_va_cst_dtl21
     ,mkt_slf_va_cst_dtl22
     ,mkt_slf_va_cst_dtl23
     ,mkt_slf_va_cst_dtl24
     ,mkt_slf_va_cst_dtl25
     ,mkt_slf_va_cst_dtl26
     ,mkt_slf_va_cst_dtl27
     ,mkt_slf_va_cst_dtl28
     ,mkt_slf_va_cst_dtl29
     ,mkt_slf_va_cst_dtl30
     ,mkt_cmp_va_cst_dtl1
     ,mkt_cmp_va_cst_dtl2
     ,mkt_cmp_va_cst_dtl3
     ,mkt_cmp_va_cst_dtl4
     ,mkt_cmp_va_cst_dtl5
     ,mkt_cmp_va_cst_dtl6
     ,mkt_cmp_va_cst_dtl7
     ,mkt_cmp_va_cst_dtl8
     ,mkt_cmp_va_cst_dtl9
     ,mkt_cmp_va_cst_dtl10
     ,mkt_cmp_va_cst_dtl11
     ,mkt_cmp_va_cst_dtl12
     ,mkt_cmp_va_cst_dtl13
     ,mkt_cmp_va_cst_dtl14
     ,mkt_cmp_va_cst_dtl15
     ,mkt_cmp_va_cst_dtl16
     ,mkt_cmp_va_cst_dtl17
     ,mkt_cmp_va_cst_dtl18
     ,mkt_cmp_va_cst_dtl19
     ,mkt_cmp_va_cst_dtl20
     ,mkt_cmp_va_cst_dtl21
     ,mkt_cmp_va_cst_dtl22
     ,mkt_cmp_va_cst_dtl23
     ,mkt_cmp_va_cst_dtl24
     ,mkt_cmp_va_cst_dtl25
     ,mkt_cmp_va_cst_dtl26
     ,mkt_cmp_va_cst_dtl27
     ,mkt_cmp_va_cst_dtl28
     ,mkt_cmp_va_cst_dtl29
     ,mkt_cmp_va_cst_dtl30
     ,mkt_sum_va_cst_dtl1
     ,mkt_sum_va_cst_dtl2
     ,mkt_sum_va_cst_dtl3
     ,mkt_sum_va_cst_dtl4
     ,mkt_sum_va_cst_dtl5
     ,mkt_sum_va_cst_dtl6
     ,mkt_sum_va_cst_dtl7
     ,mkt_sum_va_cst_dtl8
     ,mkt_sum_va_cst_dtl9
     ,mkt_sum_va_cst_dtl10
     ,mkt_sum_va_cst_dtl11
     ,mkt_sum_va_cst_dtl12
     ,mkt_sum_va_cst_dtl13
     ,mkt_sum_va_cst_dtl14
     ,mkt_sum_va_cst_dtl15
     ,mkt_sum_va_cst_dtl16
     ,mkt_sum_va_cst_dtl17
     ,mkt_sum_va_cst_dtl18
     ,mkt_sum_va_cst_dtl19
     ,mkt_sum_va_cst_dtl20
     ,mkt_sum_va_cst_dtl21
     ,mkt_sum_va_cst_dtl22
     ,mkt_sum_va_cst_dtl23
     ,mkt_sum_va_cst_dtl24
     ,mkt_sum_va_cst_dtl25
     ,mkt_sum_va_cst_dtl26
     ,mkt_sum_va_cst_dtl27
     ,mkt_sum_va_cst_dtl28
     ,mkt_sum_va_cst_dtl29
     ,mkt_sum_va_cst_dtl30
     ,dsc_slf_va_cst_dtl1
     ,dsc_slf_va_cst_dtl2
     ,dsc_slf_va_cst_dtl3
     ,dsc_slf_va_cst_dtl4
     ,dsc_slf_va_cst_dtl5
     ,dsc_slf_va_cst_dtl6
     ,dsc_slf_va_cst_dtl7
     ,dsc_slf_va_cst_dtl8
     ,dsc_slf_va_cst_dtl9
     ,dsc_slf_va_cst_dtl10
     ,dsc_slf_va_cst_dtl11
     ,dsc_slf_va_cst_dtl12
     ,dsc_slf_va_cst_dtl13
     ,dsc_slf_va_cst_dtl14
     ,dsc_slf_va_cst_dtl15
     ,dsc_slf_va_cst_dtl16
     ,dsc_slf_va_cst_dtl17
     ,dsc_slf_va_cst_dtl18
     ,dsc_slf_va_cst_dtl19
     ,dsc_slf_va_cst_dtl20
     ,dsc_slf_va_cst_dtl21
     ,dsc_slf_va_cst_dtl22
     ,dsc_slf_va_cst_dtl23
     ,dsc_slf_va_cst_dtl24
     ,dsc_slf_va_cst_dtl25
     ,dsc_slf_va_cst_dtl26
     ,dsc_slf_va_cst_dtl27
     ,dsc_slf_va_cst_dtl28
     ,dsc_slf_va_cst_dtl29
     ,dsc_slf_va_cst_dtl30
     ,dsc_cmp_va_cst_dtl1
     ,dsc_cmp_va_cst_dtl2
     ,dsc_cmp_va_cst_dtl3
     ,dsc_cmp_va_cst_dtl4
     ,dsc_cmp_va_cst_dtl5
     ,dsc_cmp_va_cst_dtl6
     ,dsc_cmp_va_cst_dtl7
     ,dsc_cmp_va_cst_dtl8
     ,dsc_cmp_va_cst_dtl9
     ,dsc_cmp_va_cst_dtl10
     ,dsc_cmp_va_cst_dtl11
     ,dsc_cmp_va_cst_dtl12
     ,dsc_cmp_va_cst_dtl13
     ,dsc_cmp_va_cst_dtl14
     ,dsc_cmp_va_cst_dtl15
     ,dsc_cmp_va_cst_dtl16
     ,dsc_cmp_va_cst_dtl17
     ,dsc_cmp_va_cst_dtl18
     ,dsc_cmp_va_cst_dtl19
     ,dsc_cmp_va_cst_dtl20
     ,dsc_cmp_va_cst_dtl21
     ,dsc_cmp_va_cst_dtl22
     ,dsc_cmp_va_cst_dtl23
     ,dsc_cmp_va_cst_dtl24
     ,dsc_cmp_va_cst_dtl25
     ,dsc_cmp_va_cst_dtl26
     ,dsc_cmp_va_cst_dtl27
     ,dsc_cmp_va_cst_dtl28
     ,dsc_cmp_va_cst_dtl29
     ,dsc_cmp_va_cst_dtl30
     ,dsc_sum_va_cst_dtl1
     ,dsc_sum_va_cst_dtl2
     ,dsc_sum_va_cst_dtl3
     ,dsc_sum_va_cst_dtl4
     ,dsc_sum_va_cst_dtl5
     ,dsc_sum_va_cst_dtl6
     ,dsc_sum_va_cst_dtl7
     ,dsc_sum_va_cst_dtl8
     ,dsc_sum_va_cst_dtl9
     ,dsc_sum_va_cst_dtl10
     ,dsc_sum_va_cst_dtl11
     ,dsc_sum_va_cst_dtl12
     ,dsc_sum_va_cst_dtl13
     ,dsc_sum_va_cst_dtl14
     ,dsc_sum_va_cst_dtl15
     ,dsc_sum_va_cst_dtl16
     ,dsc_sum_va_cst_dtl17
     ,dsc_sum_va_cst_dtl18
     ,dsc_sum_va_cst_dtl19
     ,dsc_sum_va_cst_dtl20
     ,dsc_sum_va_cst_dtl21
     ,dsc_sum_va_cst_dtl22
     ,dsc_sum_va_cst_dtl23
     ,dsc_sum_va_cst_dtl24
     ,dsc_sum_va_cst_dtl25
     ,dsc_sum_va_cst_dtl26
     ,dsc_sum_va_cst_dtl27
     ,dsc_sum_va_cst_dtl28
     ,dsc_sum_va_cst_dtl29
     ,dsc_sum_va_cst_dtl30
     ,sum_slf_va_cst_dtl1
     ,sum_slf_va_cst_dtl2
     ,sum_slf_va_cst_dtl3
     ,sum_slf_va_cst_dtl4
     ,sum_slf_va_cst_dtl5
     ,sum_slf_va_cst_dtl6
     ,sum_slf_va_cst_dtl7
     ,sum_slf_va_cst_dtl8
     ,sum_slf_va_cst_dtl9
     ,sum_slf_va_cst_dtl10
     ,sum_slf_va_cst_dtl11
     ,sum_slf_va_cst_dtl12
     ,sum_slf_va_cst_dtl13
     ,sum_slf_va_cst_dtl14
     ,sum_slf_va_cst_dtl15
     ,sum_slf_va_cst_dtl16
     ,sum_slf_va_cst_dtl17
     ,sum_slf_va_cst_dtl18
     ,sum_slf_va_cst_dtl19
     ,sum_slf_va_cst_dtl20
     ,sum_slf_va_cst_dtl21
     ,sum_slf_va_cst_dtl22
     ,sum_slf_va_cst_dtl23
     ,sum_slf_va_cst_dtl24
     ,sum_slf_va_cst_dtl25
     ,sum_slf_va_cst_dtl26
     ,sum_slf_va_cst_dtl27
     ,sum_slf_va_cst_dtl28
     ,sum_slf_va_cst_dtl29
     ,sum_slf_va_cst_dtl30
     ,sum_cmp_va_cst_dtl1
     ,sum_cmp_va_cst_dtl2
     ,sum_cmp_va_cst_dtl3
     ,sum_cmp_va_cst_dtl4
     ,sum_cmp_va_cst_dtl5
     ,sum_cmp_va_cst_dtl6
     ,sum_cmp_va_cst_dtl7
     ,sum_cmp_va_cst_dtl8
     ,sum_cmp_va_cst_dtl9
     ,sum_cmp_va_cst_dtl10
     ,sum_cmp_va_cst_dtl11
     ,sum_cmp_va_cst_dtl12
     ,sum_cmp_va_cst_dtl13
     ,sum_cmp_va_cst_dtl14
     ,sum_cmp_va_cst_dtl15
     ,sum_cmp_va_cst_dtl16
     ,sum_cmp_va_cst_dtl17
     ,sum_cmp_va_cst_dtl18
     ,sum_cmp_va_cst_dtl19
     ,sum_cmp_va_cst_dtl20
     ,sum_cmp_va_cst_dtl21
     ,sum_cmp_va_cst_dtl22
     ,sum_cmp_va_cst_dtl23
     ,sum_cmp_va_cst_dtl24
     ,sum_cmp_va_cst_dtl25
     ,sum_cmp_va_cst_dtl26
     ,sum_cmp_va_cst_dtl27
     ,sum_cmp_va_cst_dtl28
     ,sum_cmp_va_cst_dtl29
     ,sum_cmp_va_cst_dtl30
     ,sum_sum_va_cst_dtl1
     ,sum_sum_va_cst_dtl2
     ,sum_sum_va_cst_dtl3
     ,sum_sum_va_cst_dtl4
     ,sum_sum_va_cst_dtl5
     ,sum_sum_va_cst_dtl6
     ,sum_sum_va_cst_dtl7
     ,sum_sum_va_cst_dtl8
     ,sum_sum_va_cst_dtl9
     ,sum_sum_va_cst_dtl10
     ,sum_sum_va_cst_dtl11
     ,sum_sum_va_cst_dtl12
     ,sum_sum_va_cst_dtl13
     ,sum_sum_va_cst_dtl14
     ,sum_sum_va_cst_dtl15
     ,sum_sum_va_cst_dtl16
     ,sum_sum_va_cst_dtl17
     ,sum_sum_va_cst_dtl18
     ,sum_sum_va_cst_dtl19
     ,sum_sum_va_cst_dtl20
     ,sum_sum_va_cst_dtl21
     ,sum_sum_va_cst_dtl22
     ,sum_sum_va_cst_dtl23
     ,sum_sum_va_cst_dtl24
     ,sum_sum_va_cst_dtl25
     ,sum_sum_va_cst_dtl26
     ,sum_sum_va_cst_dtl27
     ,sum_sum_va_cst_dtl28
     ,sum_sum_va_cst_dtl29
     ,sum_sum_va_cst_dtl30
     ,user_alpha1
     ,user_alpha2
     ,user_alpha3
     ,user_num1
     ,user_num2
     ,user_num3
     ,user_date
     ,user_time
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t3.ccn
     ,p_bcr_type_01
     ,t3.item
     ,t3.revision
     ,t3.bcr_alt
     ,t3.cost_asof
     ,NVL(t3.mkt_slf_va_cst_dtl1, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl2, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl3, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl4, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl5, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl6, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl7, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl8, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl9, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl10, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl11, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl12, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl13, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl14, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl15, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl16, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl17, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl18, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl19, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl20, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl21, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl22, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl23, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl24, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl25, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl26, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl27, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl28, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl29, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.mkt_slf_va_cst_dtl1, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl2, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl3, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl4, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl5, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl6, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl7, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl8, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl9, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl10, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl11, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl12, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl13, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl14, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl15, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl16, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl17, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl18, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl19, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl20, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl21, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl22, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl23, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl24, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl25, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl26, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl27, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl28, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl29, 0)
     ,NVL(t3.mkt_slf_va_cst_dtl30, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl1, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl2, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl3, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl4, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl5, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl6, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl7, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl8, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl9, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl10, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl11, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl12, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl13, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl14, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl15, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl16, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl17, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl18, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl19, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl20, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl21, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl22, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl23, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl24, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl25, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl26, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl27, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl28, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl29, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.dsc_slf_va_cst_dtl1, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl2, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl3, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl4, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl5, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl6, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl7, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl8, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl9, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl10, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl11, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl12, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl13, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl14, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl15, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl16, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl17, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl18, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl19, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl20, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl21, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl22, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl23, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl24, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl25, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl26, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl27, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl28, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl29, 0)
     ,NVL(t3.dsc_slf_va_cst_dtl30, 0)
     ,NVL(t3.sum_slf_va_cst_dtl1, 0)
     ,NVL(t3.sum_slf_va_cst_dtl2, 0)
     ,NVL(t3.sum_slf_va_cst_dtl3, 0)
     ,NVL(t3.sum_slf_va_cst_dtl4, 0)
     ,NVL(t3.sum_slf_va_cst_dtl5, 0)
     ,NVL(t3.sum_slf_va_cst_dtl6, 0)
     ,NVL(t3.sum_slf_va_cst_dtl7, 0)
     ,NVL(t3.sum_slf_va_cst_dtl8, 0)
     ,NVL(t3.sum_slf_va_cst_dtl9, 0)
     ,NVL(t3.sum_slf_va_cst_dtl10, 0)
     ,NVL(t3.sum_slf_va_cst_dtl11, 0)
     ,NVL(t3.sum_slf_va_cst_dtl12, 0)
     ,NVL(t3.sum_slf_va_cst_dtl13, 0)
     ,NVL(t3.sum_slf_va_cst_dtl14, 0)
     ,NVL(t3.sum_slf_va_cst_dtl15, 0)
     ,NVL(t3.sum_slf_va_cst_dtl16, 0)
     ,NVL(t3.sum_slf_va_cst_dtl17, 0)
     ,NVL(t3.sum_slf_va_cst_dtl18, 0)
     ,NVL(t3.sum_slf_va_cst_dtl19, 0)
     ,NVL(t3.sum_slf_va_cst_dtl20, 0)
     ,NVL(t3.sum_slf_va_cst_dtl21, 0)
     ,NVL(t3.sum_slf_va_cst_dtl22, 0)
     ,NVL(t3.sum_slf_va_cst_dtl23, 0)
     ,NVL(t3.sum_slf_va_cst_dtl24, 0)
     ,NVL(t3.sum_slf_va_cst_dtl25, 0)
     ,NVL(t3.sum_slf_va_cst_dtl26, 0)
     ,NVL(t3.sum_slf_va_cst_dtl27, 0)
     ,NVL(t3.sum_slf_va_cst_dtl28, 0)
     ,NVL(t3.sum_slf_va_cst_dtl29, 0)
     ,NVL(t3.sum_slf_va_cst_dtl30, 0)
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,0
     ,NVL(t3.sum_slf_va_cst_dtl1, 0)
     ,NVL(t3.sum_slf_va_cst_dtl2, 0)
     ,NVL(t3.sum_slf_va_cst_dtl3, 0)
     ,NVL(t3.sum_slf_va_cst_dtl4, 0)
     ,NVL(t3.sum_slf_va_cst_dtl5, 0)
     ,NVL(t3.sum_slf_va_cst_dtl6, 0)
     ,NVL(t3.sum_slf_va_cst_dtl7, 0)
     ,NVL(t3.sum_slf_va_cst_dtl8, 0)
     ,NVL(t3.sum_slf_va_cst_dtl9, 0)
     ,NVL(t3.sum_slf_va_cst_dtl10, 0)
     ,NVL(t3.sum_slf_va_cst_dtl11, 0)
     ,NVL(t3.sum_slf_va_cst_dtl12, 0)
     ,NVL(t3.sum_slf_va_cst_dtl13, 0)
     ,NVL(t3.sum_slf_va_cst_dtl14, 0)
     ,NVL(t3.sum_slf_va_cst_dtl15, 0)
     ,NVL(t3.sum_slf_va_cst_dtl16, 0)
     ,NVL(t3.sum_slf_va_cst_dtl17, 0)
     ,NVL(t3.sum_slf_va_cst_dtl18, 0)
     ,NVL(t3.sum_slf_va_cst_dtl19, 0)
     ,NVL(t3.sum_slf_va_cst_dtl20, 0)
     ,NVL(t3.sum_slf_va_cst_dtl21, 0)
     ,NVL(t3.sum_slf_va_cst_dtl22, 0)
     ,NVL(t3.sum_slf_va_cst_dtl23, 0)
     ,NVL(t3.sum_slf_va_cst_dtl24, 0)
     ,NVL(t3.sum_slf_va_cst_dtl25, 0)
     ,NVL(t3.sum_slf_va_cst_dtl26, 0)
     ,NVL(t3.sum_slf_va_cst_dtl27, 0)
     ,NVL(t3.sum_slf_va_cst_dtl28, 0)
     ,NVL(t3.sum_slf_va_cst_dtl29, 0)
     ,NVL(t3.sum_slf_va_cst_dtl30, 0)
     ,t3.user_alpha1
     ,t3.user_alpha2
     ,t3.user_alpha3
     ,t3.user_num1
     ,t3.user_num2
     ,t3.user_num3
     ,NULL
     ,c_sp
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
      INNER JOIN
      c_f103d t2
       ON t2.ccn      = t1.ccn
      AND t2.item     = t1.item
      AND t2.revision = t1.revision
      AND t2.bcr_type = p_bcr_type       -- 引数のbcr種別
      INNER JOIN
      c_f104d t3
       ON t2.ccn      = t3.ccn
      AND t2.item     = t3.item
      AND t2.revision = t3.revision
      AND t2.bcr_type = t3.bcr_type
      AND t2.bcr_alt  = t3.bcr_alt
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済は対象外
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f104d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type_01
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;


  p_ins104_cnt := SQL%ROWCOUNT;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_01;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [標準原価積上情報] 登録＿エラー
  概要   : [標準原価積上情報] を登録する（エラーレコード）
  名前   : pr_insert_error
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  処理対象＝BCR種別（FTR、STD）
    p_year_month       : IN  基準年月
    p_cost_asof        : IN  原価設定日
    p_ins103_cnt       : OUT 標準原価積上情報の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_error(
  p_ccn        IN c_f103d.ccn%TYPE,
  p_bcr_type   IN c_f103d.bcr_type%TYPE,
  p_year_month IN c_f204d.year_month%TYPE,
  p_cost_asof  IN c_f103d.cost_asof%TYPE,
  p_ins103_cnt OUT NUMBER
  ) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_insert_error';

  -------------------------------------------------------------------------------
  -- 処理条件　　：一括または差分
  -- 処理概要　　：アイテムマスタにしかないデータをエラーレコードとして登録
  -- 処理詳細　　：空のレコード → C_F103D
  -------------------------------------------------------------------------------
  -- 挿入①
  INSERT
  INTO
      c_f103d
  (
      ccn
     ,bcr_type
     ,item
     ,revision
     ,bcr_alt
     ,cost_asof
     ,comp_irregular
     ,lock_date
     ,lock_time
     ,insert_dtm
     ,insert_program
     ,insert_id
     ,update_dtm
     ,update_program
     ,update_id
  )
  SELECT
      t1.ccn
     ,p_bcr_type
     ,t1.item
     ,t1.revision
     ,c_sp
     ,p_cost_asof
     ,c_glovia_yes
     ,TRUNC(SYSDATE)
     ,TO_CHAR(SYSDATE,'HH24MISS')
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
     ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
     ,c_program_name
     ,c_opr_bat
  FROM
      item_ccn t1
  WHERE
      t1.ccn  =  p_ccn
  -- 仕掛品でない
  AND t1.make = c_glovia_null_string
  -- 削除済でない
  AND t1.deleted = c_glovia_null_string
  -- 作成済みは対象外
  AND NOT EXISTS
  (
      SELECT
          'X'
      FROM
          c_f103d
      WHERE
          ccn      = t1.ccn
      AND bcr_type = p_bcr_type
      AND item     = t1.item
      AND revision = t1.revision
      AND bcr_alt  = c_sp
  )
  ;

  p_ins103_cnt := SQL%ROWCOUNT;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

END pr_insert_error;

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_cost_itm
  機能   : 原価品目レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前       : 機能
--------------------------------------------------------------------------------
    p_ccn              : IN  会社コード
    p_bcr_type         : IN  BCRタイプ
    p_insCostitm_cnt   : OUT 原価品目の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_cost_itm(
  p_ccn            IN  cost_itm.ccn%TYPE,
  p_bcr_type       IN  cost_itm.bcr_type%TYPE,
  p_insCostitm_cnt OUT NUMBER)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cost_itm';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 原価品目レコードの追加
    INSERT
      INTO cost_itm(
           ccn,
           bcr_type,
           item,
           revision,
           bcr_alt,
           cost_asof,
           cost_manual,
           item_cost1,
           item_cost21,

           user_alpha3,

           user_num3)
     (
      SELECT
        ic.ccn                 AS ccn
       ,p_bcr_type             AS bcr_type
       ,ic.ITEM                AS item
       ,ic.revision            AS revision
       ,c_glovia_null_string   AS bcr_alt
       ,TRUNC(SYSDATE)         AS cost_asof
       ,c_glovia_yes           AS cost_manual
       ,NVL(f3.self_va_cost1, 0) AS item_cost1
       ,NVL(f3.self_va_cost1, 0) AS item_cost21

       ,to_char(sysdate,'yyyy/mm/dd hh24miss')

       ,CASE WHEN ic.buy_um != ic.stock_um THEN
          NVL(f3.self_va_cost1, 0) * NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0)
        ELSE
          NVL(f3.self_va_cost1, 0)
        END AS user_num3
      FROM item_ccn ic
      LEFT JOIN um_itm_s uis
       ON uis.item       = ic.item
      AND uis.revision   = ic.revision
      AND uis.um_itm_in  = ic.buy_um
      AND uis.um_itm_out = ic.stock_um
      LEFT JOIN um_gen_s ugs
       ON ugs.um_in      = ic.buy_um
      AND ugs.um_out     = ic.stock_um
      LEFT OUTER JOIN c_f103d f3
       ON f3.ccn = ic.ccn
      AND f3.bcr_type = p_bcr_type
      AND f3.item = ic.item
      AND f3.revision = ic.revision
      WHERE
          ic.ccn = p_ccn
      AND ic.deleted = c_glovia_null_string
      AND NOT EXISTS (SELECT 'X'
                      FROM cost_itm ci
                      WHERE ci.ccn = ic.ccn
                        AND ci.bcr_type = p_bcr_type
                        AND ci.item = ic.item
                        AND ci.revision = ic.revision
                     )
      );

      p_insCostitm_cnt := SQL%ROWCOUNT;

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cost_itm;

/*******************************************************************************
  タイプ ： 内部プロシジャ
  名前   ： pr_insert_cst_idet
  機能   ： 原価品目明細レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前 ： 機能
--------------------------------------------------------------------------------
    p_ccn            : IN  会社コード
    p_bcr_type       : IN  BCRタイプ
    p_insCostitm_cnt : OUT 原価品目明細の挿入件数
*******************************************************************************/
PROCEDURE pr_insert_cst_idet(
  p_ccn            IN  cst_idet.ccn%TYPE,
  p_bcr_type       IN  cst_idet.bcr_type%TYPE,
  p_insCstidet_cnt OUT NUMBER)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cst_idet';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 原価品目明細レコードの追加
    INSERT
      INTO cst_idet(
           ccn,
           bcr_type,
           item,
           revision,

           user_alpha3,

           bcr_alt)
     (SELECT
           ci.ccn,
           ci.bcr_type,
           ci.item,
           ci.revision,

           TO_CHAR(SYSDATE,'yyyy/mm/dd hh24miss'),

           ci.bcr_alt
      FROM
           cost_itm ci
      WHERE
           ci.ccn = p_ccn
       AND ci.bcr_type = p_bcr_type
       AND NOT EXISTS (SELECT 'X'
                       FROM cst_idet cid
                       WHERE cid.ccn = ci.ccn
                       AND cid.bcr_type = ci.bcr_type
                       AND cid.item = ci.item
                       AND cid.revision = ci.revision
                      )
     );

      p_insCstidet_cnt := SQL%ROWCOUNT;

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cst_idet;

END C_F1202Q;
/
