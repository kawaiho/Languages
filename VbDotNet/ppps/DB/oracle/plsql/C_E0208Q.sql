CREATE OR REPLACE PACKAGE GLOVIA.C_E0208Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 収支表データ作成(仕掛品)
  概要   : 収支表データ(仕掛品)を作成する
           画面から呼び出す場合は・・・・「pr_e0208q_main」 を使用（コミット処理なし）
           バッチ単独で起動する場合は・・「pr_e0208q_main2」を使用（コミット処理あり）
  名前   : C_E0208Q
  履歴   :
    2014-02-13  FW)SAKAKURA  新規作成  V1.001
    2014-12-05  FW)YONEYAMA  更新      V1.002
            [原価連携仕掛品収支]追加(充放電以外）・・・Dゾーンの特殊処理の条件を削除
            [原価連携仕掛品収支]追加(充放電）・・・・・原価連携仕掛品収支に工程コードを追加し、
                                                       集約条件を変更
*******************************************************************************/

  -- 原価連携収支表データ作成(仕掛品)処理
  PROCEDURE pr_e0208q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
    , p_ret_code          OUT NUMBER
  ) ;

  -- 原価連携収支表データ作成(仕掛品)処理（デバッグ用）
  PROCEDURE pr_e0208q_main2(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
    , p_ret_code          OUT NUMBER
  ) ;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0208Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0208Q AS
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0208Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_messageid_E0001         CONSTANT VARCHAR2(5)   := 'E0001';
  c_message_E0001           CONSTANT VARCHAR2(100) := '異常終了しました。';

  c_messageid_E0195         CONSTANT VARCHAR2(5)   := 'E0195';
  c_message_E0195           CONSTANT VARCHAR2(100) := '原価連携仕掛品収支[C_E218D]の登録でエラーが発生しました。';

  c_messageid_E0225         CONSTANT VARCHAR2(5)   := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';

  c_messageid_E0234         CONSTANT VARCHAR2(5)   := 'E0234';
  c_message_E0234           CONSTANT VARCHAR2(100) := '原価連携仕掛品収支[C_E218D]の削除でエラーが発生しました。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';           -- 汎用マスタ用  MAS_LOC(ALL)
  c_codekey1_zone_c         CONSTANT VARCHAR2(30):= 'ZONE_C'; -- 汎用マスタ用  コードキー１(Ｃゾーン)
  /* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
  --c_codekey1_zone_d         CONSTANT VARCHAR2(30):= 'ZONE_D'; -- 汎用マスタ用  コードキー１(Ｄゾーン)
  --c_jouon_function          CONSTANT VARCHAR2(4) := 'STOK';   -- 常温の工程コード
  --c_kobaruto_function       CONSTANT VARCHAR2(4) := 'CCHG';   -- コバルトの工程コード
  --c_type_div_no1            CONSTANT VARCHAR2(6) := 'A03001'; -- 区分明細マスタ用（品種記号）
  /* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_zone_c          c_x107d.code_key2%TYPE;       -- Ｃゾーン（充放電）のゾーンコード
  /* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
  --g_zone_d          c_x107d.code_key2%TYPE;       -- Ｄゾーン（パック）のゾーンコード
  /* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    ) RETURN NUMBER;
    
  -- Ｃゾーン（充放電）のゾーンコード取得
  PROCEDURE pr_get_zonecode_c(
    p_ccn            IN  VARCHAR2
  );
  
  /* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
  -- Ｄゾーン（パック）のゾーンコード取得
  --PROCEDURE pr_get_zonecode_d(
  --  p_ccn            IN  VARCHAR2
  --);
  /* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */
  
  -- [原価連携仕掛品収支]削除
  PROCEDURE pr_delete_e218d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [原価連携仕掛品収支]追加(充放電以外）
  PROCEDURE pr_insert_e218d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [原価連携仕掛品収支]追加（充放電）
  PROCEDURE pr_insert_e218d_czone(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 原価連携収支表データ作成(仕掛品)処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_e0208q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_e0208q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
  , p_ret_code          OUT NUMBER
) 
IS

  -- 変数 --
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_peve_date         DATE;                     -- peve業務日付

BEGIN
  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_e0208q_main';


  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  v_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(v_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】YEAR_MONTH[' || p_year_month || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  p_ret_code := fn_main( p_ccn, p_year_month );


  IF p_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット(画面でコミット処理をする）
    --COMMIT;
  ELSE
    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;
    
    p_ret_code := c_ret_code_error;

END pr_e0208q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 原価連携収支表データ作成(仕掛品)処理（デバッグ用）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_e0208q_main2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_e0208q_main2(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
  , p_ret_code          OUT NUMBER
) 
IS

  -- 変数 --
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_peve_date         DATE;                     -- peve業務日付

BEGIN
  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_e0208q_main2';


  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  v_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(v_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】YEAR_MONTH[' || p_year_month || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  p_ret_code := fn_main( p_ccn, p_year_month );


  IF p_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;
    
    p_ret_code := c_ret_code_error;

END pr_e0208q_main2;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : [原価連携仕掛品収支]へのデータ移送を行う。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  ) RETURN NUMBER
IS

  -- 変数 --
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名


BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';


  -- パラメータチェック
  IF TRIM(p_year_month) IS NULL THEN
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0001, c_message_E0001);

    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;

    -- 異常復帰
    RETURN c_ret_code_error;
  END IF;

  -- Ｃゾーンのゾーンコード取得
  pr_get_zonecode_c( p_ccn);

  /* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
  -- Ｄゾーンのゾーンコード取得
  --pr_get_zonecode_d( p_ccn);
  /* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */

  -- [原価連携仕掛品収支]を削除
  pr_delete_e218d( p_ccn, p_year_month );

  -- [原価連携仕掛品収支]を追加（Ｃゾーンを除く）
  pr_insert_e218d( p_ccn, p_year_month );
  
  -- [原価連携仕掛品収支]を追加（Ｃゾーン）
  pr_insert_e218d_czone( p_ccn, p_year_month );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : Ｃゾーン（充放電）のゾーンコード取得
  概要   : 汎用マスタからＣゾーン（充放電）のゾーンコード取得する。
  名前   : pr_get_zonecode_c
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_zonecode_c(
    p_ccn            IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_zonecode_c';
  
  -- Ｃゾーン（充放電）のゾーンコードを取得
  SELECT code_key2 INTO g_zone_c
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_codekey1_zone_c
  ;
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN
    --  汎用マスタ取得エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_get_zonecode_c;


/* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : Ｄゾーン（パック）のゾーンコード取得
  概要   : 汎用マスタからＤゾーン（パック）のゾーンコード取得する。
  名前   : pr_get_zonecode_d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
*******************************************************************************/
/*PROCEDURE pr_get_zonecode_d(
    p_ccn            IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_zonecode_d';
  
  -- Ｄゾーン（パック）のゾーンコードを取得
  SELECT code_key2 INTO g_zone_d
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_codekey1_zone_d
  ;
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN
    --  汎用マスタ取得エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_get_zonecode_d;*/
/* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [原価連携仕掛品収支]削除
  概要   : [原価連携仕掛品収支]を削除する
  名前   : pr_delete_e218d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_delete_e218d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS

  -- 変数 --
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_e218d';

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM c_e218d
    WHERE ccn = p_ccn
    AND   ym  = p_year_month
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[原価連携仕掛品収支] 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [原価連携仕掛品収支]削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0234, c_message_E0234);

    RAISE;

END pr_delete_e218d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [原価連携仕掛品収支]追加
  概要   : 充放電（Ｃゾーン）を除く仕掛品収支を[原価連携仕掛品収支]に追加する
  名前   : pr_insert_e218d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_insert_e218d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS

  -- 変数 --
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_insert_e218d';

  -------------------
  -- 登録          --
  -------------------
  INSERT INTO c_e218d
    (   ccn                           -- 会社コード
      , ym                            -- 年月
      , budget_group                  -- 予算単位コード
      , item                          -- 品目
      , revision                      -- 版数
      , fiscal_year                   -- 年度
      , budget_group_name             -- 予算単位名
      , mas_loc                       -- マスタロケーション
      , mas_loc_description           -- 工場名
      , zone_cd                       -- ゾーンコード
      , zone_name                     -- ゾーン名
      , item_description              -- 品名
      , popular_name                  -- 通称
      , buy_um                        -- 購買単位
      , lastmon_stock_qty             -- 前月在庫数
      , good_prod_qty                 -- 良品生産数
      , total_prod_qty                -- 総生産数
      , acceptance_qty                -- 引受数
      , quality_loss_qty              -- 品質確認ロス数
      , function_loss_qty             -- 工程ロス数
      , defect_qty                    -- 不良数
      , trans_issue_qty               -- 振替出庫数
      , move_issue_qty                -- 移動出庫数
      , delivery_qty                  -- 引渡し数
      , consumption                   -- 消費
      , theory_stock_qty              -- 理論在庫数
      , reserve_stock_qty             -- 保留在庫数
      , good_stock_qty                -- 良品在庫数
      , disp_order                    -- 表示順
      , lock_date                     -- タイムスタンプ日付
      , lock_time                     -- タイムスタンプ時刻
      , insert_dtm                    -- データ登録日時
      , insert_program                -- データ登録元プログラム
      , insert_id                     -- データ登録元リソース
      , update_dtm                    -- データ更新日時
      , update_program                -- データ更新元プログラム
      , update_id                     -- データ更新元リソース
    )
    SELECT 
        e216d.ccn                                               -- 会社コード
      , e216d.ym                                                -- 年月
      , e216d.budget_group                                      -- 予算単位コード
      , e216d.item                                              -- 品目
      , e216d.revision                                          -- 版数
      , e216d.fiscal_year                                       -- 年度
      , e216d.budget_group_name                                 -- 予算単位名
      , e216d.mas_loc                                           -- マスタロケーション
      , e216d.mas_loc_description                               -- 工場名
      , e216d.zone_cd                                           -- ゾーンコード
      , e216d.zone_name                                         -- ゾーン名
      --, e216d.item_description
      --, e216d.popular_name     
      /* >> 2014-12-05  FW)YONEYAMA  update-start  V1.002 */
      --, CASE WHEN e216d.zone_cd = g_zone_d
      --    THEN NVL( e216d_item.item_description, c_glovia_null_string )
      --    ELSE e216d.item_description
      --  END AS item_description
      --, CASE WHEN e216d.zone_cd = g_zone_d
      --    THEN NVL( e216d_item.popular_name, c_glovia_null_string )
      --    ELSE e216d.popular_name
      --  END AS popular_name
      , NVL( e216d_item.item_description, c_glovia_null_string )  AS item_description   -- 品名
      , NVL( e216d_item.popular_name, c_glovia_null_string )      AS popular_name       -- 通称
      /* << 2014-12-05  FW)YONEYAMA  update-end    V1.002 */
      , e216d. buy_um                                           -- 購買単位
      , SUM( e216d.lastmon_stock_qty ) AS lastmon_stock_qty     -- 前月在庫数
      , SUM( e216d.good_prod_qty )     AS good_prod_qty         -- 良品生産数
      , SUM( e216d.total_prod_qty )    AS total_prod_qty        -- 総生産数
      , SUM( e216d.acceptance_qty )    AS acceptance_qty        -- 引受数
      , SUM( e216d.quality_loss_qty )  AS quality_loss_qty      -- 品質確認ロス数
      , SUM( e216d.function_loss_qty ) AS function_loss_qty     -- 工程ロス数
      , SUM( e216d.defect_qty )        AS defect_qty            -- 不良数
      , SUM( e216d.trans_issue_qty )   AS trans_issue_qty       -- 振替出庫数
      , SUM( e216d.move_issue_qty )    AS move_issue_qty        -- 移動出庫数
      , SUM( e216d.delivery_qty )      AS delivery_qty          -- 引渡し数
      , SUM( e216d.consumption )       AS consumption           -- 消費
      , SUM( e216d.theory_stock_qty )  AS theory_stock_qty      -- 理論在庫数
      , SUM( e216d.reserve_stock_qty ) AS reserve_stock_qty     -- 保留在庫数
      , SUM( e216d.good_stock_qty )    AS good_stock_qty        -- 良品在庫数
      , MIN( e216d.disp_order )        AS disp_order            -- 表示順
      , TRUNC(SYSDATE)                                          -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                           -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')              -- データ登録日時
      , c_program_name                                          -- データ登録元プログラム
      , c_resource_id                                           -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')              -- データ更新日時
      , c_program_name                                          -- データ更新元プログラム
      , c_resource_id                                           -- データ更新元リソース
    FROM
      c_e216d  e216d
    LEFT OUTER JOIN
      ( SELECT 
            e216d_1.ccn                                           -- 会社コード
          , e216d_1.ym                                            -- 年月
          , e216d_1.budget_group                                  -- 予算単位コード
          , e216d_1.item                                          -- 品目
          , e216d_1.revision                                      -- 版数
          , e216d_1.item_description                              -- 品名
          , e216d_1.popular_name                                  -- 通称
          , RANK()
            OVER ( PARTITION BY 
                       e216d_1.ccn               -- 会社コード
                     , e216d_1.ym                -- 年月
                     , e216d_1.budget_group      -- 予算単位コード
                     , e216d_1.item              -- 品目
                     , e216d_1.revision          -- 版数
                   ORDER BY 
                       e216d_1.item_description DESC
                     , e216d_1.popular_name     DESC
                 ) AS row_num  -- 表示順 ( 品目毎に品名の降順、通称の降順で並び替えた順位：先頭のみ代表で表示する )
        FROM
          c_e216d e216d_1
        WHERE
              e216d_1.ccn     = p_ccn
          AND e216d_1.ym      = p_year_month
          /* >> 2014-12-05  FW)YONEYAMA  del-start     V1.002 */
          --AND e216d_1.zone_cd = g_zone_d
          /* << 2014-12-05  FW)YONEYAMA  del-end       V1.002 */
        GROUP BY
            e216d_1.ccn                                           -- 会社コード
          , e216d_1.ym                                            -- 年月
          , e216d_1.budget_group                                  -- 予算単位コード
          , e216d_1.item                                          -- 品目
          , e216d_1.revision                                      -- 版数
          , e216d_1.item_description                              -- 品名
          , e216d_1.popular_name                                  -- 通称
      ) e216d_item
       ON
            e216d_item.ccn          = e216d.ccn
        AND e216d_item.ym           = e216d.ym
        AND e216d_item.budget_group = e216d.budget_group
        AND e216d_item.item         = e216d.item
        AND e216d_item.revision     = e216d.revision
        AND e216d_item.row_num      = 1                           -- 表示順の１番目を表示
    WHERE
          e216d.ccn      = p_ccn
      AND e216d.ym       = p_year_month
      AND e216d.zone_cd <> g_zone_c
    GROUP BY
        e216d.ccn                                               -- 会社コード
      , e216d.ym                                                -- 年月
      , e216d.budget_group                                      -- 予算単位コード
      , e216d.item                                              -- 品目
      , e216d.revision                                          -- 版数
      , e216d.fiscal_year                                       -- 年度
      , e216d.budget_group_name                                 -- 予算単位名
      , e216d.mas_loc                                           -- マスタロケーション
      , e216d.mas_loc_description                               -- 工場名
      , e216d.zone_cd                                           -- ゾーンコード
      , e216d.zone_name                                         -- ゾーン名
      --, e216d.item_description                                  -- 品名
      --, e216d.popular_name                                      -- 通称
      /* >> 2014-12-05  FW)YONEYAMA  update-start  V1.002 */
      --, CASE WHEN e216d.zone_cd = g_zone_d
      --    THEN NVL( e216d_item.item_description, c_glovia_null_string )
      --    ELSE e216d.item_description
      --  END
      --, CASE WHEN e216d.zone_cd = g_zone_d
      --    THEN NVL( e216d_item.popular_name, c_glovia_null_string )
      --    ELSE e216d.popular_name
      --  END
      , NVL( e216d_item.item_description, c_glovia_null_string )-- 品名
      , NVL( e216d_item.popular_name, c_glovia_null_string )    -- 通称
      /* << 2014-12-05  FW)YONEYAMA  update-end    V1.002 */
      , e216d.buy_um                                            -- 購買単位
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[原価連携仕掛品収支]（Ｃゾーン以外） 追加件数：' || TO_CHAR( v_ins_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [原価連携仕掛品収支]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0195, c_message_E0195);

    RAISE;

END pr_insert_e218d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [原価連携仕掛品収支]追加
  概要   : 充放電（Ｃゾーン）の仕掛品収支を[原価連携仕掛品収支]に追加する
  名前   : pr_insert_e218d_czone
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_insert_e218d_czone(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS

  -- 変数 --
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_insert_e218d_czone';

  -------------------
  -- 登録          --
  -------------------
  /* >> 2014-12-05  FW)YONEYAMA  update-start  V1.002 */
  /*INSERT INTO c_e218d
    ( ccn                               -- 会社コード
    , ym                                -- 年月
    , budget_group                      -- 予算単位コード
    , item                              -- 品目
    , revision                          -- 版数
    , fiscal_year                       -- 年度
    , budget_group_name                 -- 予算単位名
    , mas_loc                           -- マスタロケーション
    , mas_loc_description               -- 工場名
    , zone_cd                           -- ゾーンコード
    , zone_name                         -- ゾーン名
    , item_description                  -- 品名
    , popular_name                      -- 通称
    , buy_um                            -- 購買単位
    , lastmon_stock_qty                 -- 前月在庫数
    , good_prod_qty                     -- 良品生産数
    , total_prod_qty                    -- 総生産数
    , acceptance_qty                    -- 引受数
    , quality_loss_qty                  -- 品質確認ロス数
    , function_loss_qty                 -- 工程ロス数
    , defect_qty                        -- 不良数
    , trans_issue_qty                   -- 振替出庫数
    , move_issue_qty                    -- 移動出庫数
    , delivery_qty                      -- 引渡し数
    , consumption                       -- 消費
    , theory_stock_qty                  -- 理論在庫数
    , reserve_stock_qty                 -- 保留在庫数
    , good_stock_qty                    -- 良品在庫数
    , disp_order                        -- 表示順
    , lock_date                         -- タイムスタンプ日付
    , lock_time                         -- タイムスタンプ時刻
    , insert_dtm                        -- データ登録日時
    , insert_program                    -- データ登録元プログラム
    , insert_id                         -- データ登録元リソース
    , update_dtm                        -- データ更新日時
    , update_program                    -- データ更新元プログラム
    , update_id                         -- データ更新元リソース
    )
    SELECT
        e216.ccn                                                   -- 会社コード
      , e216.ym                                                    -- 年月
      , e216.budget_group                                          -- 予算単位コード
      , e216.item                                                  -- 品目
      , e216.revision                                              -- 版数
      , e216.fiscal_year                                           -- 年度
      , e216.budget_group_name                                     -- 予算単位名
      , e216.mas_loc                                               -- マスタロケーション
      , e216.mas_loc_description                                   -- 工場名
      , e216.zone_cd                                               -- ゾーンコード
      , a114d.zone_name                                            -- ゾーン名
      , itm.description                                            -- 品名
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN c_glovia_null_string
          --ELSE e216.popular_name
          ELSE a120.div_dtl_no_name
        END AS popular_name                                        -- 通称
      , e216.buy_um                                                  -- 購買単位
      --, SUM( NVL( e216.lastmon_stock_qty, 0) ) AS lastmon_stock_qty
      ,   NVL( sum_data_stok.lastmon_stock_qty, 0)
        + NVL( sum_data.lastmon_stock_qty, 0)  AS lastmon_stock_qty  -- 前月在庫数（全工程分）
      --, SUM( NVL( e216.good_prod_qty, 0) )     AS good_prod_qty      -- 良品生産数（常温のみ）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_e205d.good_prod_qty, 0)
          ELSE  NVL( sum_data_cchg.good_prod_qty, 0)
        END AS good_prod_qty       -- 良品生産数
      --, SUM( NVL( e216.total_prod_qty, 0) )    AS total_prod_qty
      --, SUM( NVL( e216.good_prod_qty, 0) )
      --  + SUM( NVL( e216.quality_loss_qty, 0) )
      --  + NVL( sum_data.quality_loss_qty, 0)
      --  + SUM( NVL( e216.function_loss_qty, 0) )
      --  + NVL( sum_data.function_loss_qty, 0)
      --  + SUM( NVL( e216.defect_qty, 0) )
      --  + NVL( sum_data.defect_qty, 0)         AS total_prod_qty     -- 総生産数（常温の良品生産数＋全工程の品質確認ロス数 + 工程ロス数 + 不良数）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_e205d.good_prod_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              + NVL( sum_data.defect_qty, 0)
          ELSE  NVL( sum_data_cchg.good_prod_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              + NVL( sum_data.defect_qty, 0)
        END AS total_prod_qty     -- 総生産数（良品生産数＋全工程の品質確認ロス数 + 工程ロス数 + 不良数）
      --, SUM( NVL( e216.acceptance_qty, 0) )    AS acceptance_qty
      --, SUM( NVL( e216.quality_loss_qty, 0) )  AS quality_loss_qty
      --, SUM( NVL( e216.function_loss_qty, 0) ) AS function_loss_qty
      --, SUM( NVL( e216.defect_qty, 0) )        AS defect_qty
      --, SUM( NVL( e216.trans_issue_qty, 0) )   AS trans_issue_qty
      --, SUM( NVL( e216.move_issue_qty, 0) )    AS move_issue_qty
      --, SUM( NVL( e216.delivery_qty, 0) )      AS delivery_qty
      --, SUM( NVL( e216.consumption, 0) )       AS consumption
      --, SUM( NVL( e216.acceptance_qty, 0) )
      --  + NVL( sum_data.acceptance_qty, 0)     AS acceptance_qty     -- 引受数（全工程分）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_stok.acceptance_qty, 0)
          ELSE  NVL( sum_data_cchg.acceptance_qty, 0)
        END AS acceptance_qty                                        -- 引受数
      ,   NVL( sum_data_stok.quality_loss_qty, 0)
        + NVL( sum_data.quality_loss_qty, 0)   AS quality_loss_qty   -- 品質確認ロス数（全工程分）
      ,   NVL( sum_data_stok.function_loss_qty, 0)
        + NVL( sum_data.function_loss_qty, 0)  AS function_loss_qty  -- 工程ロス数（全工程分）
      ,   NVL( sum_data_stok.defect_qty, 0)
        + NVL( sum_data.defect_qty, 0)         AS defect_qty         -- 不良数（全工程分）
      ,   NVL( sum_data_stok.trans_issue_qty, 0)
        + NVL( sum_data.trans_issue_qty, 0)    AS trans_issue_qty    -- 振替出庫数（全工程分）
      ,   NVL( sum_data_stok.move_issue_qty, 0)
        + NVL( sum_data.move_issue_qty, 0)     AS move_issue_qty     -- 振替移動数（全工程分）
      --, SUM( NVL( e216.delivery_qty, 0) )
      --  + NVL( sum_data.delivery_qty, 0)       AS delivery_qty       -- 引渡数（全工程分）
      --, CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
      --    THEN  NVL( sum_data_stok.delivery_qty, 0)
      --    ELSE  0
      --  END AS delivery_qty       -- 引渡数（常温）
      , NVL( sum_data_stok.delivery_qty, 0)     AS delivery_qty        -- 引渡数（常温）
      --, SUM( NVL( e216.consumption, 0) )
      --  + NVL( sum_data.quality_loss_qty, 0)
      --  + NVL( sum_data.function_loss_qty, 0)
      --  + NVL( sum_data.defect_qty, 0)         AS consumption        -- 消費数（常温の合計＋常温以外の品質確認ロス数 + 工程ロス数 + 不良数）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  0
          ELSE  NVL( sum_data_cchg.consumption, 0)                     -- （コバルトの消費＋全工程の品質確認ロス数 + 工程ロス数 + 不良数 - コバルトの品質確認ロス数 - 工程ロス数 - 不良数）
              + NVL( sum_data.quality_loss_qty, 0)                     --   - 常温の引渡し数（仮拘束は消費されない為）
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data.defect_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              - NVL( sum_data_cchg.quality_loss_qty, 0)
              - NVL( sum_data_cchg.function_loss_qty, 0)
              - NVL( sum_data_cchg.defect_qty, 0)
              - NVL( sum_data_stok.delivery_qty, 0)
        END AS consumption        -- 消費数
        /* 旧理論在庫数の計算式 */
      --,     sum_data.lastmon_stock_qty
      --  + ( SUM( NVL( e216.good_prod_qty, 0) ) + sum_data.quality_loss_qty + sum_data.function_loss_qty + sum_data.defect_qty )
      --  + SUM( NVL( e216.acceptance_qty, 0) )
      --  - ( SUM( NVL( e216.delivery_qty, 0) ) + SUM( NVL( e216.consumption, 0) ) + sum_data.trans_issue_qty + sum_data.move_issue_qty )
      --  - (  sum_data.quality_loss_qty + sum_data.function_loss_qty + sum_data.defect_qty )
      --,   SUM( NVL( e216.lastmon_stock_qty, 0) )
      --  + ( SUM( NVL( e216.good_prod_qty, 0) ) + SUM( NVL( e216.quality_loss_qty, 0) ) + SUM( NVL( e216.function_loss_qty, 0) ) + SUM( NVL( e216.defect_qty, 0) ) )
      --  + SUM( NVL( e216.acceptance_qty, 0) ) 
      --  - ( SUM( NVL( e216.delivery_qty, 0) ) + SUM( NVL( e216.consumption, 0) ) + SUM( NVL( e216.trans_issue_qty, 0) ) + SUM( NVL( e216.move_issue_qty, 0) ) )
      --  - ( SUM( NVL( e216.quality_loss_qty, 0) ) + SUM( NVL( e216.function_loss_qty, 0) ) + SUM( NVL( e216.defect_qty, 0) ) )
      --,   SUM( NVL( e216.lastmon_stock_qty, 0) ) 
      --  + NVL( sum_data.lastmon_stock_qty, 0)  -- 前月在庫数（全工程）
      --  + (
      --        SUM( NVL( e216.good_prod_qty, 0) )
      --      + SUM( NVL( e216.quality_loss_qty, 0) )
      --      + NVL( sum_data.quality_loss_qty, 0)
      --      + SUM( NVL( e216.function_loss_qty, 0) )
      --      + NVL( sum_data.function_loss_qty, 0)
      --      + SUM( NVL( e216.defect_qty, 0) )
      --      + NVL( sum_data.defect_qty, 0) 
      --    )                                   -- 常温の良品数 + 全工程の品質ロス + 工程ロス + 不良数
      --  + (
      --        SUM( NVL( e216.acceptance_qty, 0) )
      --      + NVL( sum_data.acceptance_qty, 0)
      --    )                                   -- 引受数(全工程) 
      --  - (   SUM( NVL( e216.delivery_qty, 0) )
      --      + NVL( sum_data.delivery_qty, 0)
      --      + SUM( NVL( e216.consumption, 0) )
      --      + NVL( sum_data.quality_loss_qty, 0)
      --      + NVL( sum_data.function_loss_qty, 0)
      --      + NVL( sum_data.defect_qty, 0)
      --      + SUM( NVL( e216.trans_issue_qty, 0) )
      --      + NVL( sum_data.trans_issue_qty, 0)
      --      + SUM( NVL( e216.move_issue_qty, 0) )
      --      + NVL( sum_data.move_issue_qty, 0)
      --    )                                  --  引渡し数(全工程) + 常温の消費＋常温以外の品質確認ロス数 + 常温以外の工程ロス数 + 常温以外の不良数 + 振替出庫数(全工程)＋移動出庫数(全工程)
      --  - (   SUM( NVL( e216.quality_loss_qty, 0) )
      --      + NVL( sum_data.quality_loss_qty, 0)
      --      + SUM( NVL( e216.function_loss_qty, 0) )
      --      + NVL( sum_data.function_loss_qty, 0)
      --      + SUM( NVL( e216.defect_qty, 0) )
      --      + NVL( sum_data.defect_qty, 0)  --  全工程の品質ロス＋工程ロス＋不良数
      --    )  AS theory_stock_qty                                     -- 理論在庫数 */
      
        /* 理論在庫数の計算式：   前月在庫数                                                        */
        /*                      + （ 常温の良品数 + 全工程の品質ロス + 工程ロス + 不良数 ）         */
        /*                      + 引受数                                                            */
        /*                      －（   引渡し数                                                     */
        /*                           + 常温の消費＋常温以外の品質確認ロス数 + 工程ロス数 + 不良数   */
        /*                           + 振替出庫数＋移動出庫数                                       */
        /*                         )                                                                */
        /*                      －（品質ロス＋工程ロス＋不良数）                                    */
      /*, CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN    NVL( sum_data_stok.lastmon_stock_qty, 0) 
                + NVL( sum_data.lastmon_stock_qty, 0)              -- 前月在庫数（全工程）
                + NVL( sum_data_e205d.good_prod_qty, 0)            -- 良品生産数
                + (   NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0) 
                  )                                                -- 全工程の品質ロス + 工程ロス + 不良数
                +  NVL( sum_data_stok.acceptance_qty, 0)           -- 引受数
                - (   NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数(常温)
                    + 0                                            -- 消費(0)
                    + NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                    + NVL( sum_data_stok.trans_issue_qty, 0)
                    + NVL( sum_data.trans_issue_qty, 0)            -- 振替出庫数(全工程)
                    + NVL( sum_data_stok.move_issue_qty, 0)
                    + NVL( sum_data.move_issue_qty, 0)             -- 移動出庫数(全工程)
                  )
          ELSE    NVL( sum_data_stok.lastmon_stock_qty, 0)
                + NVL( sum_data.lastmon_stock_qty, 0)              -- 前月在庫数（全工程）
                + NVL( sum_data_cchg.good_prod_qty, 0)             -- 良品生産数
                + (   NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                  )
                + NVL( sum_data_cchg.acceptance_qty, 0)            -- 引受数
                - (   NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数(常温)
                    + NVL( sum_data_cchg.consumption, 0)           -- 消費
                    + NVL( sum_data.quality_loss_qty, 0)           -- 常温以外の品質確認ロス数
                    + NVL( sum_data.function_loss_qty, 0)          -- 常温以外の工程ロス数
                    + NVL( sum_data.defect_qty, 0)                 -- 常温以外の不良数
                    + NVL( sum_data_stok.quality_loss_qty, 0)      -- 常温の品質確認ロス数
                    + NVL( sum_data_stok.function_loss_qty, 0)     -- 常温の工程ロス数
                    + NVL( sum_data_stok.defect_qty, 0)            -- 常温の不良数
                    - NVL( sum_data_cchg.quality_loss_qty, 0)      -- コバルトの品質確認ロス数
                    - NVL( sum_data_cchg.function_loss_qty, 0)     -- コバルトの工程ロス数
                    - NVL( sum_data_cchg.defect_qty, 0)            -- コバルトの不良数
                    - NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数( 消費合計計算 )
                    + NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                    + NVL( sum_data_stok.trans_issue_qty, 0)
                    + NVL( sum_data.trans_issue_qty, 0)            -- 振替出庫数(全工程)
                    + NVL( sum_data_stok.move_issue_qty, 0)
                    + NVL( sum_data.move_issue_qty, 0)             -- 移動出庫数(全工程)
                  )
        END AS theory_stock_qty                                     -- 理論在庫数
      --, SUM( NVL( e216.reserve_stock_qty, 0) ) AS reserve_stock_qty
      --, SUM( NVL( e216.good_stock_qty, 0) )    AS good_stock_qty
      ,   NVL( sum_data_stok.reserve_stock_qty, 0)
        + NVL( sum_data.reserve_stock_qty, 0)  AS reserve_stock_qty  -- 保留在庫数（全工程分）
      ,   NVL( sum_data_stok.good_stock_qty, 0)
        + NVL( sum_data.good_stock_qty, 0)     AS good_stock_qty     -- 良品在庫数（全工程分）
      , MIN( e216.disp_order )                 AS disp_order         -- 表示順
      , TRUNC(SYSDATE)                                               -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                                -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                   -- データ登録日時
      , c_program_name                                               -- データ登録元プログラム
      , c_resource_id                                                -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                   -- データ更新日時
      , c_program_name                                               -- データ更新元プログラム
      , c_resource_id                                                -- データ更新元リソース
    FROM
      c_e216d  e216
      LEFT OUTER JOIN      -- 常温以外の工程の合計値
        ( SELECT
              e216d.ccn                                              -- 会社コード
            , e216d.ym                                               -- 年月
            , e216d.budget_group                                     -- 予算単位
            , e216d.item                                             -- 品目
            , e216d.revision                                         -- 版数
            , SUM( NVL( e216d.lastmon_stock_qty, 0) ) AS lastmon_stock_qty    -- 前月在庫数
            , SUM( NVL( e216d.quality_loss_qty, 0) )  AS quality_loss_qty     -- 品質確認ロス数
            , SUM( NVL( e216d.function_loss_qty, 0) ) AS function_loss_qty    -- 工程ロス数
            --, SUM( NVL( e216d.acceptance_qty, 0) )    AS acceptance_qty       -- 引受数
            --, SUM( NVL( e216d.delivery_qty, 0) )      AS delivery_qty         -- 引渡数
            , SUM( NVL( e216d.defect_qty, 0) )        AS defect_qty           -- 不良数
            , SUM( NVL( e216d.reserve_stock_qty, 0) ) AS reserve_stock_qty    -- 保留在庫数
            , SUM( NVL( e216d.good_stock_qty, 0) )    AS good_stock_qty       -- 良品在庫数
            , SUM( NVL( e216d.trans_issue_qty, 0) )   AS trans_issue_qty      -- 振替出庫数
            , SUM( NVL( e216d.move_issue_qty, 0) )    AS move_issue_qty       -- 振替移動数
          FROM
            c_e216d  e216d             -- <仕掛品収支>
          WHERE
            e216d.function_ <> c_jouon_function
          GROUP BY
              e216d.ccn
            , e216d.ym
            , e216d.budget_group
            , e216d.item
            , e216d.revision
        ) sum_data
        ON
              sum_data.ccn          = e216.ccn
          AND sum_data.ym           = e216.ym
          AND sum_data.budget_group = e216.budget_group
          AND sum_data.item         = e216.item
          AND sum_data.revision     = e216.revision
      LEFT OUTER JOIN      -- 常温の工程の合計値
        ( SELECT
              e216d.ccn                                              -- 会社コード
            , e216d.ym                                               -- 年月
            , e216d.budget_group                                     -- 予算単位
            , e216d.item                                             -- 品目
            , e216d.revision                                         -- 版数
            , SUM( NVL( e216d.lastmon_stock_qty, 0) ) AS lastmon_stock_qty    -- 前月在庫数
            , SUM( NVL( e216d.quality_loss_qty, 0) )  AS quality_loss_qty     -- 品質確認ロス数
            , SUM( NVL( e216d.function_loss_qty, 0) ) AS function_loss_qty    -- 工程ロス数
            , SUM( NVL( e216d.defect_qty, 0) )        AS defect_qty           -- 不良数
            , SUM( NVL( e216d.acceptance_qty, 0) )    AS acceptance_qty       -- 引受数
            , SUM( NVL( e216d.delivery_qty, 0) )      AS delivery_qty         -- 引渡数
            , SUM( NVL( e216d.reserve_stock_qty, 0) ) AS reserve_stock_qty    -- 保留在庫数
            , SUM( NVL( e216d.good_stock_qty, 0) )    AS good_stock_qty       -- 良品在庫数
            , SUM( NVL( e216d.trans_issue_qty, 0) )   AS trans_issue_qty      -- 振替出庫数
            , SUM( NVL( e216d.move_issue_qty, 0) )    AS move_issue_qty       -- 振替移動数
          FROM
            c_e216d  e216d             -- <仕掛品収支>
          WHERE
            e216d.function_ = c_jouon_function
          GROUP BY
              e216d.ccn
            , e216d.ym
            , e216d.budget_group
            , e216d.item
            , e216d.revision
        ) sum_data_stok
        ON
              sum_data_stok.ccn          = e216.ccn
          AND sum_data_stok.ym           = e216.ym
          AND sum_data_stok.budget_group = e216.budget_group
          AND sum_data_stok.item         = e216.item
          AND sum_data_stok.revision     = e216.revision
       LEFT OUTER JOIN      -- コバルト工程の合計値
        ( SELECT
              e216d.ccn                                              -- 会社コード
            , e216d.ym                                               -- 年月
            , e216d.budget_group                                     -- 予算単位
            , e216d.item                                             -- 品目
            , e216d.revision                                         -- 版数
            , SUM( NVL( e216d.good_prod_qty, 0) )  AS good_prod_qty  -- 良品生産数
            , SUM( NVL( e216d.quality_loss_qty, 0) )  AS quality_loss_qty     -- 品質確認ロス数
            , SUM( NVL( e216d.function_loss_qty, 0) ) AS function_loss_qty    -- 工程ロス数
            , SUM( NVL( e216d.defect_qty, 0) )        AS defect_qty           -- 不良数
            , SUM( NVL( e216d.acceptance_qty, 0) ) AS acceptance_qty -- 引受数
            , SUM( NVL( e216d.consumption, 0) )    AS consumption    -- 消費数
          FROM
            c_e216d  e216d             -- <仕掛品収支>
          WHERE
            e216d.function_ = c_kobaruto_function
          GROUP BY
              e216d.ccn
            , e216d.ym
            , e216d.budget_group
            , e216d.item
            , e216d.revision
        ) sum_data_cchg
        ON
              sum_data_cchg.ccn          = e216.ccn
          AND sum_data_cchg.ym           = e216.ym
          AND sum_data_cchg.budget_group = e216.budget_group
          AND sum_data_cchg.item         = e216.item
          AND sum_data_cchg.revision     = e216.revision
       LEFT OUTER JOIN      -- 生産実績
        ( SELECT
              e205d.ccn                                              -- 会社コード
            , e205d.budget_group                                     -- 予算単位
            , e205d.item                                             -- 品目
            , e205d.revision                                         -- 版数
            , SUM( NVL( e205d.good_qty, 0) )  AS good_prod_qty       -- 良品生産数
          FROM
            c_e205d  e205d
          WHERE
            TO_CHAR( e205d.prod_date, 'YYYYMM') = p_year_month       -- 生産日
          GROUP BY
              e205d.ccn
            , e205d.budget_group
            , e205d.item
            , e205d.revision
        ) sum_data_e205d
        ON
              sum_data_e205d.ccn          = e216.ccn
          AND sum_data_e205d.budget_group = e216.budget_group
          AND sum_data_e205d.item         = e216.item
          AND sum_data_e205d.revision     = e216.revision
      INNER JOIN  
        item  itm                   -- <品目カタログ>
        ON
              itm.item            = e216.item       -- 品目
          AND itm.revision        = e216.revision   -- 版数
       LEFT OUTER JOIN  
        c_a120d  a120               -- <区分明細マスタ>
        ON
              a120.ccn            = e216.ccn        -- 会社コード
          AND a120.div_no         = c_type_div_no1  -- 区分コード
          AND a120.div_dtl_no     = itm.type_       -- 区分明細コード
      INNER JOIN
        c_a105d  a105d              -- <外付品目マスタ>
        ON
              a105d.ccn           = e216.ccn        -- 会社コード
          AND a105d.item          = e216.item       -- 品目
          AND a105d.revision      = e216.revision   -- 版数
      INNER JOIN
        c_a114d  a114d              -- <ゾーンマスタ>
        ON
              a114d.ccn           = e216.ccn        -- 会社コード
          AND a114d.zone_cd       = e216.zone_cd    -- ゾーンコード
    WHERE
          e216.ccn                = p_ccn
      AND e216.ym                 = p_year_month
      AND e216.zone_cd            = g_zone_c
      AND e216.function_          = c_jouon_function
    GROUP BY
        e216.ccn                                      -- 会社コード
      , e216.ym                                       -- 年月
      , e216.budget_group                             -- 予算単位コード
      , e216.item                                     -- 品目
      , e216.revision                                 -- 版数
      , e216.fiscal_year                              -- 年度
      , e216.budget_group_name                        -- 予算単位名
      , e216.mas_loc                                  -- マスタロケーション
      , e216.mas_loc_description                      -- マスタロケーション名(工場名)
      , e216.zone_cd                                  -- ゾーンコード
      , a114d.zone_name                               -- ゾーン名
      , itm.description                               -- 品名
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN c_glovia_null_string
          --ELSE e216.popular_name
          ELSE a120.div_dtl_no_name
        END                                           -- 通称
      , e216.buy_um                                   -- 購買単位
      --, sum_data.lastmon_stock_qty                    -- 前月在庫数
      --, sum_data.quality_loss_qty                     -- 品質確認ロス数
      --, sum_data.function_loss_qty                    -- 工程ロス数
      --, sum_data.defect_qty                           -- 不良数
      --, sum_data.acceptance_qty                       -- 引受数
      --, sum_data.delivery_qty                         -- 引渡数
      --, sum_data.trans_issue_qty                      -- 振替出庫数
      --, sum_data.move_issue_qty                       -- 振替移動数
      --, sum_data.reserve_stock_qty                    -- 保留在庫数
      --, sum_data.good_stock_qty                       -- 良品在庫数
      ,   NVL( sum_data_stok.lastmon_stock_qty, 0)
        + NVL( sum_data.lastmon_stock_qty, 0)        -- 前月在庫数（全工程分）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_e205d.good_prod_qty, 0)
          ELSE  NVL( sum_data_cchg.good_prod_qty, 0)
        END                                          -- 良品生産数
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_e205d.good_prod_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              + NVL( sum_data.defect_qty, 0)
          ELSE  NVL( sum_data_cchg.good_prod_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              + NVL( sum_data.defect_qty, 0)
        END                                          -- 総生産数（良品生産数＋全工程の品質確認ロス数 + 工程ロス数 + 不良数）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  NVL( sum_data_stok.acceptance_qty, 0)
          ELSE  NVL( sum_data_cchg.acceptance_qty, 0)
        END                                          -- 引受数
      ,   NVL( sum_data_stok.quality_loss_qty, 0)
        + NVL( sum_data.quality_loss_qty, 0)         -- 品質確認ロス数（全工程分）
      ,   NVL( sum_data_stok.function_loss_qty, 0)
        + NVL( sum_data.function_loss_qty, 0)        -- 工程ロス数（全工程分）
      ,   NVL( sum_data_stok.defect_qty, 0)
        + NVL( sum_data.defect_qty, 0)               -- 不良数（全工程分）
      ,   NVL( sum_data_stok.trans_issue_qty, 0)
        + NVL( sum_data.trans_issue_qty, 0)          -- 振替出庫数（全工程分）
      ,   NVL( sum_data_stok.move_issue_qty, 0)
        + NVL( sum_data.move_issue_qty, 0)           -- 振替移動数（全工程分）
      --, CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
      --    THEN  NVL( sum_data_stok.delivery_qty, 0)
      --    ELSE  0
      --  END
      , NVL( sum_data_stok.delivery_qty, 0)           -- 引渡数（常温）
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN  0
          ELSE  NVL( sum_data_cchg.consumption, 0)    -- （コバルトの合計＋全工程の品質確認ロス数 + 工程ロス数 + 不良数）
              + NVL( sum_data.quality_loss_qty, 0)    --  - 常温の引渡し数（仮拘束数で引き渡した数は消費されない）
              + NVL( sum_data.function_loss_qty, 0)
              + NVL( sum_data.defect_qty, 0)
              + NVL( sum_data_stok.quality_loss_qty, 0)
              + NVL( sum_data_stok.function_loss_qty, 0)
              + NVL( sum_data_stok.defect_qty, 0)
              - NVL( sum_data_cchg.quality_loss_qty, 0)
              - NVL( sum_data_cchg.function_loss_qty, 0)
              - NVL( sum_data_cchg.defect_qty, 0)
              - NVL( sum_data_stok.delivery_qty, 0)
        END                                          -- 消費数
      , CASE WHEN SUBSTR( a105d.user_alpha1 , 1, 4) = e216.zone_cd 
          THEN    NVL( sum_data_stok.lastmon_stock_qty, 0) 
                + NVL( sum_data.lastmon_stock_qty, 0)              -- 前月在庫数（全工程）
                + NVL( sum_data_e205d.good_prod_qty, 0)            -- 良品生産数
                + (   NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0) 
                  )                                                -- 全工程の品質ロス + 工程ロス + 不良数
                + NVL( sum_data_stok.acceptance_qty, 0)            -- 引受数
                - (   NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数(常温)
                    + 0                                            -- 消費(0)
                    + NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                    + NVL( sum_data_stok.trans_issue_qty, 0)
                    + NVL( sum_data.trans_issue_qty, 0)            -- 振替出庫数(全工程)
                    + NVL( sum_data_stok.move_issue_qty, 0)
                    + NVL( sum_data.move_issue_qty, 0)             -- 移動出庫数(全工程)
                  )
          ELSE    NVL( sum_data_stok.lastmon_stock_qty, 0)
                + NVL( sum_data.lastmon_stock_qty, 0)              -- 前月在庫数（全工程）
                + NVL( sum_data_cchg.good_prod_qty, 0)             -- 良品生産数
                + (   NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                  )
                + NVL( sum_data_cchg.acceptance_qty, 0)            -- 引受数
                - (   NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数(常温)
                    + NVL( sum_data_cchg.consumption, 0)           -- 消費
                    + NVL( sum_data.quality_loss_qty, 0)           -- 常温以外の品質確認ロス数
                    + NVL( sum_data.function_loss_qty, 0)          -- 常温以外の工程ロス数
                    + NVL( sum_data.defect_qty, 0)                 -- 常温以外の不良数
                    + NVL( sum_data_stok.quality_loss_qty, 0)      -- 常温の品質確認ロス数
                    + NVL( sum_data_stok.function_loss_qty, 0)     -- 常温の工程ロス数
                    + NVL( sum_data_stok.defect_qty, 0)            -- 常温の不良
                    - NVL( sum_data_cchg.quality_loss_qty, 0)      -- コバルトの品質確認ロス数
                    - NVL( sum_data_cchg.function_loss_qty, 0)     -- コバルトの工程ロス数
                    - NVL( sum_data_cchg.defect_qty, 0)            -- コバルトの不良数
                    - NVL( sum_data_stok.delivery_qty, 0)          -- 引渡し数( 消費合計計算 )
                    + NVL( sum_data_stok.quality_loss_qty, 0)
                    + NVL( sum_data.quality_loss_qty, 0)           -- 全工程の品質ロス
                    + NVL( sum_data_stok.function_loss_qty, 0)
                    + NVL( sum_data.function_loss_qty, 0)          -- 全工程の工程ロス
                    + NVL( sum_data_stok.defect_qty, 0)
                    + NVL( sum_data.defect_qty, 0)                 -- 全工程の不良数
                    + NVL( sum_data_stok.trans_issue_qty, 0)
                    + NVL( sum_data.trans_issue_qty, 0)            -- 振替出庫数(全工程)
                    + NVL( sum_data_stok.move_issue_qty, 0)
                    + NVL( sum_data.move_issue_qty, 0)             -- 移動出庫数(全工程)
                  )
        END                                                        -- 理論在庫数
      ,   NVL( sum_data_stok.reserve_stock_qty, 0)
        + NVL( sum_data.reserve_stock_qty, 0)                      -- 保留在庫数（全工程分）
      ,   NVL( sum_data_stok.good_stock_qty, 0)
        + NVL( sum_data.good_stock_qty, 0)                         -- 良品在庫数（全工程分）
  ;*/
  INSERT INTO c_e218d
    ( ccn                               -- 会社コード
    , ym                                -- 年月
    , budget_group                      -- 予算単位コード
    , function_                         -- 工程コード
    , item                              -- 品目
    , revision                          -- 版数
    , fiscal_year                       -- 年度
    , budget_group_name                 -- 予算単位名
    , mas_loc                           -- マスタロケーション
    , mas_loc_description               -- 工場名
    , zone_cd                           -- ゾーンコード
    , zone_name                         -- ゾーン名
    , item_description                  -- 品名
    , buy_um                            -- 購買単位
    , lastmon_stock_qty                 -- 前月在庫数
    , good_prod_qty                     -- 良品生産数
    , total_prod_qty                    -- 総生産数
    , acceptance_qty                    -- 引受数
    , quality_loss_qty                  -- 品質確認ロス数
    , function_loss_qty                 -- 工程ロス数
    , defect_qty                        -- 不良数
    , trans_issue_qty                   -- 振替出庫数
    , move_issue_qty                    -- 移動出庫数
    , delivery_qty                      -- 引渡し数
    , consumption                       -- 消費
    , theory_stock_qty                  -- 理論在庫数
    , reserve_stock_qty                 -- 保留在庫数
    , good_stock_qty                    -- 良品在庫数
    , disp_order                        -- 表示順
    , lock_date                         -- タイムスタンプ日付
    , lock_time                         -- タイムスタンプ時刻
    , insert_dtm                        -- データ登録日時
    , insert_program                    -- データ登録元プログラム
    , insert_id                         -- データ登録元リソース
    , update_dtm                        -- データ更新日時
    , update_program                    -- データ更新元プログラム
    , update_id                         -- データ更新元リソース
    )
    SELECT
        e216.ccn                        -- 会社コード
      , e216.ym                         -- 年月
      , e216.budget_group               -- 予算単位コード
      , e216.function_                  -- 工程コード
      , e216.item                       -- 品目
      , e216.revision                   -- 版数
      , e216.fiscal_year                -- 年度
      , e216.budget_group_name          -- 予算単位名
      , e216.mas_loc                    -- マスタロケーション
      , e216.mas_loc_description        -- 工場名
      , e216.zone_cd                    -- ゾーンコード
      , e216.zone_name                  -- ゾーン名
      , itm.description                 -- 品名
      , e216.buy_um                     -- 購買単位
      , SUM ( e216.lastmon_stock_qty )  AS lastmon_stock_qty          -- 前月在庫数
      , SUM ( e216.good_prod_qty )      AS good_prod_qty              -- 良品生産数
      , SUM ( e216.total_prod_qty )     AS total_prod_qty             -- 総生産数
      , SUM ( e216.acceptance_qty )     AS acceptance_qty             -- 引受数
      , SUM ( e216.quality_loss_qty )   AS quality_loss_qty           -- 品質確認ロス数
      , SUM ( e216.function_loss_qty )  AS function_loss_qty          -- 工程ロス数
      , SUM ( e216.defect_qty )         AS defect_qty                 -- 不良数
      , SUM ( e216.trans_issue_qty )    AS trans_issue_qty            -- 振替出庫数
      , SUM ( e216.move_issue_qty )     AS move_issue_qty             -- 振替移動数
      , SUM ( e216.delivery_qty )       AS delivery_qty               -- 引渡数
      , SUM ( e216.consumption )        AS consumption                -- 消費数
      , SUM ( e216.theory_stock_qty )   AS theory_stock_qty           -- 理論在庫数
      , SUM ( e216.reserve_stock_qty )  AS reserve_stock_qty          -- 保留在庫数
      , SUM ( e216.good_stock_qty )     AS good_stock_qty             -- 良品在庫数
      , MIN( e216.disp_order )          AS disp_order                 -- 表示順
      , TRUNC(SYSDATE)                                                -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                                 -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                    -- データ登録日時
      , c_program_name                                                -- データ登録元プログラム
      , c_resource_id                                                 -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                    -- データ更新日時
      , c_program_name                                                -- データ更新元プログラム
      , c_resource_id                                                 -- データ更新元リソース
    FROM
      c_e216d  e216
      INNER JOIN  
        item  itm                   -- <品目カタログ>
        ON
              itm.item            = e216.item       -- 品目
          AND itm.revision        = e216.revision   -- 版数
    WHERE
          e216.ccn                = p_ccn
      AND e216.ym                 = p_year_month
      AND e216.zone_cd            = g_zone_c
    GROUP BY
        e216.ccn                        -- 会社コード
      , e216.ym                         -- 年月
      , e216.budget_group               -- 予算単位コード
      , e216.function_                  -- 工程コード
      , e216.item                       -- 品目
      , e216.revision                   -- 版数
      , e216.fiscal_year                -- 年度
      , e216.budget_group_name          -- 予算単位名
      , e216.mas_loc                    -- マスタロケーション
      , e216.mas_loc_description        -- 工場名
      , e216.zone_cd                    -- ゾーンコード
      , e216.zone_name                  -- ゾーン名
      , itm.description                 -- 品名
      , e216.buy_um                     -- 購買単位
  ;
  /* << 2014-12-05  FW)YONEYAMA  update-end    V1.002 */

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[原価連携仕掛品収支]（Ｃゾーン） 追加件数：' || TO_CHAR( v_ins_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [原価連携仕掛品収支]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0195, c_message_E0195);

    RAISE;

END pr_insert_e218d_czone;


END C_E0208Q;
/
