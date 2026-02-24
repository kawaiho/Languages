CREATE OR REPLACE PACKAGE GLOVIA.C_E0209Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 原価連携収支表データ作成(材料)
  概要   : 原価連携収支表データ(材料)を作成する
           画面から呼び出す場合は・・・・「pr_e0209q_main」 を使用（コミット処理なし）
           バッチ単独で起動する場合は・・「pr_e0209q_main2」を使用（コミット処理あり）
  名前   : C_E0209Q
  履歴   :
    2014-02-14  CR)平山           新規作成  V1.001
    2014-12-04  FW)YONEYAMA       更新      V1.002
            理論在庫消費量・基準単量・単量比率の計算式を変更
*******************************************************************************/

  -- 原価連携収支表データ作成(材料)
  PROCEDURE pr_e0209q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
    , p_ret_code          OUT NUMBER
  ) ;

  -- 原価連携収支表データ作成(材料)
  PROCEDURE pr_e0209q_main2(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
    , p_ret_code          OUT NUMBER
  ) ;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0209Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0209Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0209Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_messageid_E0001         CONSTANT VARCHAR2(5)   := 'E0001';
  c_message_E0001           CONSTANT VARCHAR2(100) := '異常終了しました。';

  c_messageid_E0210         CONSTANT VARCHAR2(5)   := 'E0210';  -- 業務年月取得
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';

  -- 原価連携材料収支削除エラー
  c_messageid_E0229         CONSTANT VARCHAR2(5)   := 'E0229';
  c_message_E0229           CONSTANT VARCHAR2(100) := '原価連携材料収支[C_E219D]の削除でエラーが発生しました。';

  -- 原価連携材料収支追加エラー
  c_messageid_E0196         CONSTANT VARCHAR2(5)   := 'E0196';
  c_message_E0196           CONSTANT VARCHAR2(100) := '原価連携材料収支[C_E219D]の登録でエラーが発生しました。';

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;      -- 異常終了

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    ) RETURN NUMBER;

  -- [原価連携材料収支]削除
  PROCEDURE pr_delete_e219d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [材料収支]を検索して、[原価連携材料収支]に追加
  PROCEDURE pr_insert_e219d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 原価連携収支表データ作成(材料)
  概要   : 原価連携収支表データ作成(材料)を作成する
  名前   : pr_e0209q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_e0209q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
  , p_ret_code          OUT NUMBER
) 
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_peve_date         DATE;                     -- peve業務日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_e0209q_main';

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

END pr_e0209q_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 原価連携収支表データ作成(材料)
  概要   : 原価連携収支表データ作成(材料)を作成する
  名前   : pr_e0209q_main2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_e0209q_main2(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
  , p_ret_code          OUT NUMBER
) 
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_peve_date         DATE;                     -- peve業務日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_e0209q_main2';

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

END pr_e0209q_main2;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 原価連携収支表データ作成(材料)を作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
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


  -- [原価連携材料収支]削除
  pr_delete_e219d( p_ccn, p_year_month );


  -- [材料収支]を検索して、[原価連携材料収支]に追加
  pr_insert_e219d( p_ccn, p_year_month );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 原価連携材料収支削除
  概要   : 原価連携材料収支テーブルを削除する
  名前   : pr_delete_e219d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理年月
*******************************************************************************/
PROCEDURE pr_delete_e219d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_e219d';

  DELETE
    FROM c_e219d
    WHERE ccn = p_ccn         -- 会社コード
    AND   ym  = p_year_month  -- 年月
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[原価連携材料収支] 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 原価連携材料収支削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0229, c_message_E0229);

    RAISE;

END pr_delete_e219d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 原価連携材料収支追加
  概要   : [材料収支]を検索して、[原価連携材料収支]に追加
  名前   : pr_insert_e219d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理年月
*******************************************************************************/
PROCEDURE pr_insert_e219d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_insert_e219d';

  INSERT INTO c_e219d
    ( ccn                       -- 会社コード
    , ym                        -- 年月
    , budget_group              -- 予算単位コード
    , item                      -- 品目
    , revision                  -- 版数
    , fiscal_year               -- 年度
    , budget_group_name         -- 予算単位名
    , mas_loc                   -- マスタロケーション
    , mas_loc_description       -- 工場名
    , zone_cd                   -- ゾーンコード
    , zone_name                 -- ゾーン名
    , item_description          -- 品名
    , popular_name              -- 通称
    , buy_um                    -- 購買単位
    , lastmon_stock_qty         -- 前月在庫数
    , total_prod_qty            -- 総生産数
    , acceptance_qty            -- 引受数
    , quality_loss_qty          -- 品質確認ロス数
    , function_loss_qty         -- 工程ロス数
    , defect_qty                -- 不良数
    , trans_issue_qty           -- 振替出庫数
    , move_issue_qty            -- 移動出庫数
    , delivery_qty              -- 引渡し数
    , consumption               -- 消費
    , theory_stock_qty          -- 理論在庫数
    , reserve_stock_qty         -- 保留在庫数
    , good_stock_qty            -- 良品在庫数
    --, proc_item                 -- 仕掛品目
    --, proc_revision             -- 仕掛版数
    , proc_total_qty            -- 仕掛品総生産数
    , comp_qty                  -- 員数
    , real_consumption_qty      -- 実消費数
    , real_consumption_mnmr     -- 実際消費単量
    , theory_consumption_qty    -- 理論消費数
    , standard_monomer          -- 基準単量
    , monomer_ratio             -- 単量比率
    , disp_order                -- 表示順
    , cost_link_date            -- 原価連携日時
    , account_link_date         -- 会計連携日時
    , user_alpha1               -- ユーザ英字１
    , user_alpha2               -- ユーザ英字２
    , user_alpha3               -- ユーザ英字３
    , user_num1                 -- ユーザ数字１
    , user_num2                 -- ユーザ数字２
    , user_num3                 -- ユーザ数字３
    , user_date                 -- ユーザ日付
    , user_time                 -- ユーザ時間
    , lock_date                 -- タイムスタンプ日付
    , lock_time                 -- タイムスタンプ時刻
    , insert_dtm                -- データ登録日時
    , insert_program            -- データ登録元プログラム
    , insert_id                 -- データ登録元リソース
    , update_dtm                -- データ更新日時
    , update_program            -- データ更新元プログラム
    , update_id                 -- データ更新元リソース
    )
  SELECT
      ccn                       -- 会社コード
    , ym                        -- 年月
    , cost_link_budget_group    -- 原価連携予算単位コード
    , item                      -- 品目
    , revision                  -- 版数
    , fiscal_year               -- 年度
    , budget_group_name         -- 予算単位名
    , mas_loc                   -- マスタロケーション
    , mas_loc_description       -- 工場名
    , zone_cd                   -- ゾーンコード
    , zone_name                 -- ゾーン名
    , item_description          -- 品名
    , popular_name              -- 通称
    , buy_um                    -- 購買単位
    , lastmon_stock_qty         -- 前月在庫数
    , total_prod_qty            -- 総生産数
    , acceptance_qty            -- 引受数
    , quality_loss_qty          -- 品質確認ロス数
    , function_loss_qty         -- 工程ロス数
    , defect_qty                -- 不良数
    , trans_issue_qty           -- 振替出庫数
    , move_issue_qty            -- 移動出庫数
    , delivery_qty              -- 引渡し数
    , consumption               -- 消費
    , theory_stock_qty          -- 理論在庫数
    , reserve_stock_qty         -- 保留在庫数
    , good_stock_qty            -- 良品在庫数
    --, proc_item                 -- 仕掛品目
    --, proc_revision             -- 仕掛版数
    , proc_total_qty            -- 仕掛総生産数
    , comp_qty                  -- 員数
    , lastmon_stock_qty + acceptance_qty - trans_issue_qty - move_issue_qty
      - (quality_loss_qty + function_loss_qty + defect_qty) - (reserve_stock_qty + good_stock_qty) AS real_consumption_qty
                                -- 実消費数：先月在庫数＋引受数－振替出庫数－移動出庫数
                                --           －(品質ロス数＋工程ロス数＋不良数)－(保留在庫数＋良品在庫数)
    , DECODE(proc_total_qty, 0, 0, ROUND( (lastmon_stock_qty + acceptance_qty - trans_issue_qty - move_issue_qty
      - (quality_loss_qty + function_loss_qty + defect_qty) - (reserve_stock_qty + good_stock_qty)) / proc_total_qty, 7 ) ) AS real_consumption_mnmr
                                -- 実際消費単量：(先月在庫数＋引受数－振替出庫数－移動出庫数
                                --               －(品質ロス数＋工程ロス数＋不良数)－(保留在庫数＋良品在庫数))÷仕掛総生産数
    
    /* >> 2014-12-04  FW)YONEYAMA  update-start  V1.002 */
    --, proc_total_qty * standard_monomer / 1000 AS theory_consumption_qty
    --, standard_monomer
    --, DECODE(proc_total_qty, 0, 0, DECODE(standard_monomer, 0, 0, ROUND(((lastmon_stock_qty + acceptance_qty
    --  - trans_issue_qty - move_issue_qty - (quality_loss_qty + function_loss_qty + defect_qty) - (reserve_stock_qty + good_stock_qty))
    --  / proc_total_qty) / standard_monomer, 2)))
    --                            -- 単量比率：((先月在庫数＋引受数
    --                            --           －振替出庫数－移動出庫数－(品質ロス数＋工程ロス数＋不良数)－(保留在庫数＋良品在庫数))
    --                            --           ÷仕掛総生産数)÷基準単量
    , consumption               -- 理論消費数：消費
    , DECODE(proc_total_qty, 0, 0, ROUND( consumption / proc_total_qty, 7 ) ) AS standard_monomer 
                                -- 基準単量
    , DECODE(proc_total_qty, 0, 0, DECODE( ROUND( consumption / proc_total_qty, 7 ), 0, 0, ROUND( ROUND( ( (lastmon_stock_qty + acceptance_qty
      - trans_issue_qty - move_issue_qty - (quality_loss_qty + function_loss_qty + defect_qty) - (reserve_stock_qty + good_stock_qty))
      / proc_total_qty), 7 ) / ROUND( consumption / proc_total_qty, 7 ), 2)))
                                -- 単量比率：((先月在庫数＋引受数
                                --           －振替出庫数－移動出庫数－(品質ロス数＋工程ロス数＋不良数)－(保留在庫数＋良品在庫数))
                                --           ÷仕掛総生産数)÷基準単量
    /* << 2014-12-04  FW)YONEYAMA  update-end    V1.002 */
    , disp_order                -- 表示順
    , NULL                      -- 原価連携日時
    , NULL                      -- 会計連携日時
    , ' '                       -- ユーザ英字１
    , ' '                       -- ユーザ英字２
    , ' '                       -- ユーザ英字３
    , 0                         -- ユーザ数字１
    , 0                         -- ユーザ数字２
    , 0                         -- ユーザ数字３
    , NULL                      -- ユーザ日付
    , ' '                       -- ユーザ時間
    , TRUNC(SYSDATE)            -- タイムスタンプ日付
    , TO_CHAR(SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
    , TO_CHAR(sysdate, 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
    , c_program_name            -- データ登録元プログラム
    , c_resource_id             -- データ登録元リソース
    , TO_CHAR(sysdate, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
    , c_program_name            -- データ更新元プログラム
    , c_resource_id             -- データ更新元リソース
    FROM c_e217d
    WHERE ccn = p_ccn           -- 会社コード
    AND   ym  = p_year_month    -- 年月
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[原価連携材料収支] 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 原価連携材料収支追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0196, c_message_E0196);

    RAISE;

END pr_insert_e219d;


END C_E0209Q;
/
