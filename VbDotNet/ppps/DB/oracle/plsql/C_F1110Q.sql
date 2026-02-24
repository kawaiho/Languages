CREATE OR REPLACE PACKAGE GLOVIA.C_F1110Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 不良・ロス計上仕訳（仕掛品）バッチ
  概要   : 不良・ロス計上仕訳（仕掛品）情報を作成する
  名前   : C_F1110Q
  履歴   :
    2014-03-11  FW)AKISADA  新規作成  V1.000
    2014-07-28  FW)AKISADA  変更      V1.001
           OT_040対応 単価マスタ未存在時は異常終了する
    2014-08-05  FW)AKISADA  変更      V1.002
           OT_045対応 中間テーブル出力を行う
    2014-11-28  FW)AKISADA  変更      V1.003
           ME-041対応 購買単位、在庫単位変換修正
    2015-04-23  FW)MAEDA    変更      V1.004
           二次ステップ・一次改修対応
*******************************************************************************/

  -- 不良・ロス計上仕訳（仕掛品）処理
  FUNCTION fn_f1110q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1110Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1110Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1110Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- 業務年月取得
  c_messageid_E0210         CONSTANT VARCHAR2(5) := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  -- 汎用マスタエラー
  c_messageid_E0225         CONSTANT VARCHAR2(5) := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  -- 会計連携仕訳情報削除エラー
  c_messageid_E0226         CONSTANT VARCHAR2(5) := 'E0226';
  c_message_E0226           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の削除でエラーが発生しました。';
  -- 原価連携仕掛品収支更新
  c_messageid_E0244         CONSTANT VARCHAR2(5) := 'E0244';
  c_message_E0244           CONSTANT VARCHAR2(100) := '原価連携仕掛品収支[C_E218D]の更新でエラーが発生しました。';
  -- マスタチェックエラー
  c_messageid_E0263         CONSTANT VARCHAR2(5) := 'E0263';
  c_message_E0263           CONSTANT VARCHAR2(100) := '会計連携処理で必要なマスタが存在しません。';
  -- 会計連携仕訳情報削除
  c_messageid_E0265         CONSTANT VARCHAR2(5) := 'E0265';
  c_message_E0265           CONSTANT VARCHAR2(100) := '会計連携中間ワーク[C_W502D]の削除でエラーが発生しました。';


  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_ret_code_master_err     CONSTANT NUMBER(3)   := 101;      -- 異常終了（マスタなし）

  c_debit                   CONSTANT VARCHAR2(1) := '0';      -- 借方
  c_credit                  CONSTANT VARCHAR2(1) := '1';      -- 貸方

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'
  c_x107d_code_key1         CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                             -- 汎用マスタ検索キー１
  c_x107d_code_key2_dr_mat  CONSTANT VARCHAR2(3) := '071';   -- 汎用マスタ検索キー２（借方－標準直接材料費（不良ロス））
  c_x107d_code_key2_dr_lab  CONSTANT VARCHAR2(3) := '072';   -- 汎用マスタ検索キー２（借方－標準直接労務費（不良ロス））
  c_x107d_code_key2_dr_ind  CONSTANT VARCHAR2(3) := '073';   -- 汎用マスタ検索キー２（借方－標準製造間接費（不良ロス））
  c_x107d_code_key2_cr_wip  CONSTANT VARCHAR2(3) := '074';   -- 汎用マスタ検索キー２（貸方－仕掛品(不良ロス)）

  c_data_type               CONSTANT VARCHAR2(10) := 'LOSS'; -- データ種別＝LOSS（不良ロス）
  c_make                    CONSTANT VARCHAR2(1) := 'Y';     -- 内作＝'Y' （仕掛品）

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- マスタ存在チェックカーソル
  CURSOR cur_master_check(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
  )
  IS
    SELECT zrec.ccn              AS ccn           -- 会社コード
         , zrec.ym               AS ym            -- 年月
         , zrec.budget_group     AS budget_group  -- 予算単位コード
         , zrec.item             AS item          -- 品目
         , zrec.revision         AS revision      -- 版数
      FROM ( SELECT e218.ccn              AS ccn          -- 会社コード
                  , e218.ym               AS ym           -- 年月
                  , e218.budget_group     AS budget_group -- 予算単位コード
                  , e218.item             AS item         -- 品目
                  , e218.revision         AS revision     -- 版数
                  , c_f1199q.fn_get_cost_f103( e218.ccn
                                             , e218.item
                                             , e218.revision
                                             , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                             , 1) AS f103_cost1  -- 標準原価（材料費）
               FROM c_e218d      e218                     -- <原価連携仕掛品収支>
                    INNER JOIN item_ccn         itcn      -- <品目マスタ>
                            ON e218.ccn       = itcn.ccn
                           AND e218.item      = itcn.item
                           AND e218.revision  = itcn.revision
                           AND itcn.make      = 'Y'       -- 内作＝'Y'（仕掛品）
              WHERE e218.ccn = x_ccn                      -- 会社コード
                AND e218.ym  = x_year_month               -- 年月
           ) zrec
     WHERE zrec.f103_cost1 IS NULL
  ;

  -- [原価連携仕掛品収支] から不良・ロス計上仕訳（仕掛品）を検索カーソル
  CURSOR cur_create_w502d(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
  )
  IS
    SELECT e218.ym           AS ym                -- 年月
         , c_data_type       AS data_type         -- データ種別
         , 'C_E218D'         AS source_table      -- 取得元
         , c_make            AS make              -- 内作
         , e218.ccn          AS ccn               -- 会社コード
         , a120.free_alpha1  AS area_budget_group -- 地区
         , e218.budget_group AS budget_group      -- 予算単位
         , ' '               AS xfer_budget_group -- 相手予算単位
         , e218.mas_loc      AS mas_loc           -- マスターロケーション
         , ' '               AS location          -- ロケーション
         , ' '               AS bin               -- 棚
         , e218.item         AS item              -- 品目
         , e218.revision     AS revision          -- 版数
         , ' '               AS reason            -- 理由
         , 0                 AS in_out_code       -- 入出庫コード
         , ' '               AS project_cd        -- プロジェクトコード
         , ' '               AS xfer_project_cd   -- 相手先プロジェクトコード
         , e218.function_    AS function_         -- 工程
         , ( CASE WHEN itcn.stock_um = itcn.buy_um
                  THEN  NVL( e218.quality_loss_qty, 0)         -- 品質確認ロス数
                        + NVL( e218.function_loss_qty, 0)      -- 工程ロス数
                        + NVL( e218.defect_qty, 0)             -- 不良数
                  ELSE ROUND( ( NVL( e218.quality_loss_qty, 0)    -- 品質確認ロス数
                                + NVL( e218.function_loss_qty, 0) -- 工程ロス数
                                + NVL( e218.defect_qty, 0) )      -- 不良数
                              * NVL( NVL( ( SELECT um_itm_scalar AS um_scalar
                                            FROM um_itm_s
                                           WHERE item       = itcn.item
                                             AND revision   = itcn.revision
                                             AND um_itm_in  = itcn.buy_um
                                             AND um_itm_out = itcn.stock_um
                                          ),
                                          ( SELECT um_scalar
                                              FROM um_gen_s
                                             WHERE um_in      = itcn.buy_um
                                               AND um_out     = itcn.stock_um
                                          )
                              ), 0), 4)
                  END )      AS quantity          -- 数量
         , NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 1), 0) AS cost1  -- 標準原価（材料費）
         , NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 4), 0) AS cost2  -- 標準原価（労務費）
         , NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 12), 0) AS cost3  -- 標準原価（間接費）
         , ROUND(( CASE WHEN itcn.stock_um = itcn.buy_um
                       THEN  NVL( e218.quality_loss_qty, 0)      -- 品質ロス数
                             + NVL( e218.function_loss_qty, 0)   -- 工程ロス数
                             + NVL( e218.defect_qty, 0)          -- 不良数
                       ELSE ROUND( ( NVL( e218.quality_loss_qty, 0)     -- 品質ロス数
                                     + NVL( e218.function_loss_qty, 0)  -- 工程ロス数
                                     + NVL( e218.defect_qty, 0))        -- 不良数
                                   * NVL( NVL( ( SELECT um_itm_scalar AS um_scalar
                                                 FROM um_itm_s
                                                 WHERE item       = itcn.item
                                                 AND revision   = itcn.revision
                                                 AND um_itm_in  = itcn.buy_um
                                                 AND um_itm_out = itcn.stock_um
                                               ),
                                               ( SELECT um_scalar
                                                   FROM um_gen_s
                                                  WHERE um_in      = itcn.buy_um
                                                  AND um_out     = itcn.stock_um
                                               )
                                         ), 0), 4)
                   END )
                 * NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 1), 0))
                             AS currency1         -- 金額
         , ROUND(( CASE WHEN itcn.stock_um = itcn.buy_um
                       THEN  NVL( e218.quality_loss_qty, 0)      -- 品質ロス数
                             + NVL( e218.function_loss_qty, 0)   -- 工程ロス数
                             + NVL( e218.defect_qty, 0)          -- 不良数
                       ELSE ROUND( ( NVL( e218.quality_loss_qty, 0)     -- 品質ロス数
                                     + NVL( e218.function_loss_qty, 0)  -- 工程ロス数
                                     + NVL( e218.defect_qty, 0))        -- 不良数
                                   * NVL( NVL( ( SELECT um_itm_scalar AS um_scalar
                                                 FROM um_itm_s
                                                 WHERE item       = itcn.item
                                                 AND revision   = itcn.revision
                                                 AND um_itm_in  = itcn.buy_um
                                                 AND um_itm_out = itcn.stock_um
                                               ),
                                               ( SELECT um_scalar
                                                   FROM um_gen_s
                                                  WHERE um_in      = itcn.buy_um
                                                  AND um_out     = itcn.stock_um
                                               )
                                         ), 0), 4)
                   END )
                 * NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 4), 0))
                             AS currency2         -- 金額（労務費）
         , ROUND(( CASE WHEN itcn.stock_um = itcn.buy_um
                       THEN  NVL( e218.quality_loss_qty, 0)      -- 品質ロス数
                             + NVL( e218.function_loss_qty, 0)   -- 工程ロス数
                             + NVL( e218.defect_qty, 0)          -- 不良数
                       ELSE ROUND( ( NVL( e218.quality_loss_qty, 0)     -- 品質ロス数
                                     + NVL( e218.function_loss_qty, 0)  -- 工程ロス数
                                     + NVL( e218.defect_qty, 0))      -- 不良数
                                   * NVL( NVL( ( SELECT um_itm_scalar AS um_scalar
                                                 FROM um_itm_s
                                                 WHERE item       = itcn.item
                                                 AND revision   = itcn.revision
                                                 AND um_itm_in  = itcn.buy_um
                                                 AND um_itm_out = itcn.stock_um
                                               ),
                                               ( SELECT um_scalar
                                                   FROM um_gen_s
                                                  WHERE um_in      = itcn.buy_um
                                                  AND um_out     = itcn.stock_um
                                               )
                                         ), 0), 4)
                   END )
                 * NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 12), 0))
                             AS currency3         -- 金額（間接費）
      FROM c_e218d      e218                      -- <原価連携仕掛品収支>
           INNER JOIN item_ccn         itcn       -- <品目マスタ>
                   ON e218.ccn       = itcn.ccn
                  AND e218.item      = itcn.item
                  AND e218.revision  = itcn.revision
                  AND itcn.make      = 'Y'       -- 内作＝'Y'（仕掛品）
           LEFT OUTER JOIN c_a120d       a120             -- <区分明細マスタ>
                   ON e218.ccn         = a120.ccn         -- 会社コード
                  AND SUBSTR( e218.budget_group, 1, 2) = SUBSTR( a120.div_dtl_no, 1, 2)
                                                          -- 予算単位 頭３桁で集約
                  AND a120.div_no      = 'W01001'
     WHERE e218.ccn = x_ccn                      -- 会社コード
       AND e218.ym  = x_year_month               -- 年月
  ;


  -- [会計連携中間ワーク] から不良・ロス計上仕訳（仕掛品）を検索カーソル
  CURSOR cur_bad_pr_good(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
    )
  IS
    SELECT zsum.ccn                          -- 会社コード
         , zsum.ym                           -- 年月
         , zsum.area_budget_group
                            AS sum_vendor    -- 集約部門
         , zsum.budget_group                 -- 予算単位
         , NVL( useg.segment_code, ' ')
                            AS segment_code
                                             -- セグメントコード
         , zsum.sum_amt_mat   -- 直接材料費（自品番付加価値原価（1））
         , zsum.sum_amt_lab   -- 直接労務費（自品番付加価値原価（4））
         , zsum.sum_amt_ind   -- 製造間接費（自品番付加価値原価（12））
      FROM ( SELECT w502.ccn                     -- 会社コード
                  , w502.ym                      -- 年月
                  , w502.budget_group            -- 予算単位
                  , w502.area_budget_group       -- 集約部門
                  , SUM( w502.currency1 )  AS sum_amt_mat -- 直接材料費
                  , SUM( w502.currency2 )  AS sum_amt_lab -- 直接労務費
                  , SUM( w502.currency3 )  AS sum_amt_ind -- 製造間接費
               FROM c_w502d w502
              WHERE w502.ccn       = x_ccn
                AND w502.ym        = x_year_month
                AND w502.data_type = c_data_type
                AND w502.make      = c_make
              GROUP BY
                    w502.ccn
                  , w502.ym
                  , w502.budget_group
                  , w502.area_budget_group
           ) zsum
           LEFT OUTER JOIN use_mst_segment_mapping_a  useg  -- <賦課部門セグメント対応マスタ>
                   ON zsum.area_budget_group = useg.charge_code   -- 集約部門で結合
     WHERE (  zsum.sum_amt_mat <> 0
             OR zsum.sum_amt_lab <> 0
             OR zsum.sum_amt_ind <> 0 )  -- 不良ロス金額合計0円の場合、仕訳出力対象外する対応
     ORDER BY
           ccn
         , ym
         , sum_vendor
         , budget_group
         , segment_code
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_x107d_dr_mat    c_x107d%ROWTYPE;              -- 汎用マスタ（借方－標準直接材料費（不良ロス））
  g_x107d_dr_lab    c_x107d%ROWTYPE;              -- 汎用マスタ（借方－標準直接労務費（不良ロス））
  g_x107d_dr_ind    c_x107d%ROWTYPE;              -- 汎用マスタ（借方－標準製造間接費（不良ロス））
  g_x107d_cr_wip    c_x107d%ROWTYPE;              -- 汎用マスタ（貸方－仕掛品（不良ロス））

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    ) RETURN NUMBER;

  -- マスタ存在チェック処理
  FUNCTION fn_master_check(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    ) RETURN NUMBER;

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    );

  -- 会計連携中間ワーク削除
  PROCEDURE pr_del_w502d(
      p_year_month  IN  VARCHAR2
    );

  -- 会計連携仕訳情報削除
  PROCEDURE pr_delete_w501d(
      p_year_month  IN  VARCHAR2
    );

  -- [不良・ロス計上仕訳（仕掛品）情報]を検索して、[会計連携中間ワーク]に追加
  PROCEDURE pr_create_w502d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [会計連携中間ワーク]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_bad_loss_pr_good(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [原価連携材料収支]更新
  PROCEDURE pr_upd_e218d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 不良・ロス計上仕訳（仕掛品）処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1110q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1110q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_peve_date         DATE;                     -- peve業務日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1110q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  v_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn, p_year_month );

  IF v_ret_code = c_ret_code_ok THEN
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

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_f1110q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して不良・ロス計上仕訳（仕掛品）を作成する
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

  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret               NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理年月を設定
  IF p_year_month IS NULL THEN
    -- システム日付の前月
    v_year_month := TO_CHAR(ADD_MONTHS( SYSDATE, -1), 'YYYYMM');
  ELSE
    -- 処理年月を設定
    v_year_month := p_year_month;
  END IF;

  -- 処理年月をログ出力
  g_buffer := '【処理年月】' || v_year_month;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 汎用マスタを取得する
  pr_get_x107d( p_ccn);

  -- マスタの存在チェックを行い、未存在データが存在すれば警告終了する
  v_ret := fn_master_check( p_ccn, v_year_month);
  IF v_ret = c_ret_code_master_err THEN
    g_active_proc := v_save_active_proc;
    RETURN v_ret;
  END IF;

  -- [会計連携中間ワーク]を削除
  pr_del_w502d( v_year_month);

  -- [会計連携仕訳情報]を削除
  pr_delete_w501d( v_year_month);

  -- [不良・ロス計上仕訳（仕掛品）情報]を検索して、[会計連携中間ワーク]に追加
  pr_create_w502d( p_ccn, v_year_month);

  -- [会計連携中間ワーク]を検索して、[会計連携仕訳情報]に追加
  pr_bad_loss_pr_good( p_ccn, v_year_month);

  -- [原価連携仕掛品収支]を更新
  pr_upd_e218d( p_ccn, v_year_month);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : マスタ存在チェック
  概要   : 標準原価積上情報マスタに存在しているかチェックを行う
  名前   : fn_master_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月
*******************************************************************************/
FUNCTION fn_master_check(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_err_count           NUMBER(10) := 0;       -- 出力件数
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_master_check';

  -- マスタ存在チェックを行う
  FOR rec IN cur_master_check(
      p_ccn
    , p_year_month
  )
  LOOP

    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0263, c_message_E0263);
    g_buffer := '品目：' || rec.item || ' 版数：' || rec.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- エラー件数
    v_err_count := v_err_count + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := 'マスタチェックエラー件数：' || TO_CHAR( v_err_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  -- エラー件数で戻り値を決定
  IF v_err_count > 0 THEN
    RETURN c_ret_code_master_err;
  ELSE
    RETURN c_ret_code_ok;
  END IF;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := 'マスタ存在チェックエラー';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_master_check;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 汎用マスタ取得
  概要   : 汎用マスタを取得する
  名前   : pr_get_x107d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_x107d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_key2           VARCHAR2(3) := '';        -- 汎用マスタ検索キー２
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_x107d';


  -- 汎用マスタを検索（借方－標準直接材料費（不良ロス））
  v_code_key2 := c_x107d_code_key2_dr_mat;
  SELECT *            INTO g_x107d_dr_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－標準直接労務費（不良ロス））
  v_code_key2 := c_x107d_code_key2_dr_lab;
  SELECT *            INTO g_x107d_dr_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－標準製造間接費（不良ロス））
  v_code_key2 := c_x107d_code_key2_dr_ind;
  SELECT *            INTO g_x107d_dr_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕掛品(不良ロス)）
  v_code_key2 := c_x107d_code_key2_cr_wip;
  SELECT *            INTO g_x107d_cr_wip
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
     AND code_key2 = v_code_key2
  ;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 汎用マスタ検索エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || c_mas_loc_all;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'コードキー１：' || c_x107d_code_key1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'コードキー２：' || v_code_key2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_get_x107d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 会計連携中間ワーク削除
  概要   : 作成する処理月度の[会計連携中間ワーク]が既にあれば削除する
  名前   : pr_del_w502d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理対象年月
*******************************************************************************/
PROCEDURE pr_del_w502d(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
  v_last_year           VARCHAR2(6);                  -- 前年
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_w502d';

  -- 作成する処理月度の[会計連携中間ワーク]が既にあれば削除する
  v_last_year := TO_CHAR(ADD_MONTHS(TO_DATE( p_year_month || '01', 'YYYYMMDD'), -12), 'YYYYMM');

  DELETE
    FROM c_w502d
   WHERE (  ym         = p_year_month              -- 年月
         OR ym         < v_last_year )             -- １年前以前
     AND data_type     = c_data_type               -- データ種別
     AND make          = c_make                    -- 内作
  ;

  -- 処理結果ログ出力
  g_buffer := '会計連携仕訳情報 削除件数：' || TO_CHAR( SQL%ROWCOUNT);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 会計連携中間ワーク 削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0265, c_message_E0265);
    g_buffer := '年月：' || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_w502d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 会計連係情報削除
  概要   : 会計連携情報テーブルを削除する
  名前   : pr_delete_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理年月
*******************************************************************************/
PROCEDURE pr_delete_w501d(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ap_ccn              c_w501d.ccn%type;         -- 会社コード
  v_del_count           NUMBER;                   -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_w501d';

  -- 汎用マスタに設定されている会社コード（２桁）で削除を行う。
  v_ap_ccn := g_x107d_dr_mat.characters_short4;

  -- [会計連携仕訳情報]を削除
  DELETE
    FROM c_w501d
   WHERE output_type    = g_x107d_dr_mat.characters_short1    -- ファイル出力単位区分
     AND journal_type   IN ( g_x107d_dr_mat.characters_short2
                           , g_x107d_dr_lab.characters_short2
                           , g_x107d_dr_ind.characters_short2
                           )                                  -- 仕訳パターン区分
     AND ccn            = v_ap_ccn                            -- 会社コード
     AND SUBSTR( journal_date, 1, 6) = p_year_month           -- 伝票日付
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '会計連携情報 削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 会計連携仕訳情報削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0226, c_message_E0226);
    g_buffer := 'ファイル出力単位区分：' || g_x107d_dr_mat.characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕訳パターン区分：' || g_x107d_dr_mat.characters_short2
                              || ',' || g_x107d_dr_lab.characters_short2
                              || ',' || g_x107d_dr_ind.characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '伝票日付（年月）：' || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_w501d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕掛品棚卸計上仕訳作成
  概要   : [原価連携仕掛品収支]を読み、不良ロスを作成して[会計連携中間ワーク]に出力
  名前   : pr_create_w502d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月
*******************************************************************************/
PROCEDURE   pr_create_w502d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);              -- 退避実行中プロシージャ名
  v_w502d               c_w502d%ROWTYPE;       -- 会計連携中間ワーク
  v_sel_count           NUMBER(10) := 0;       -- 検索件数
  v_ins_count           NUMBER(10) := 0;       -- 出力件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_create_w502d';

  -- [原価連携仕掛品収支]を検索する
  FOR rec IN cur_create_w502d(
      p_ccn
    , p_year_month
  )
  LOOP
    -- 検索件数
    v_sel_count := v_sel_count + 1;

    v_w502d.ym                := rec.ym;                                   -- 年月
    v_w502d.data_type         := rec.data_type;                            -- データ種別
    v_w502d.source_table      := rec.source_table;                         -- 取得元
    v_w502d.make              := rec.make;                                 -- 内作
    v_w502d.ccn               := rec.ccn;                                  -- 会社コード
    v_w502d.area_budget_group := rec.area_budget_group;                    -- 地区
    v_w502d.budget_group      := rec.budget_group;                         -- 予算単位
    v_w502d.xfer_budget_group := rec.xfer_budget_group;                    -- 相手予算単位
    v_w502d.mas_loc           := rec.mas_loc;                              -- マスターロケーション
    v_w502d.location          := rec.location;                             -- ロケーション
    v_w502d.bin               := rec.bin;                                  -- 棚
    v_w502d.item              := rec.item;                                 -- 品目
    v_w502d.revision          := rec.revision;                             -- 版数
    v_w502d.reason            := rec.reason;                               -- 理由
    v_w502d.in_out_code       := rec.in_out_code;                          -- 入出庫コード
    v_w502d.project_cd        := rec.project_cd;                           -- プロジェクトコード
    v_w502d.xfer_project_cd   := rec.xfer_project_cd;                      -- 相手先プロジェクトコード
    v_w502d.rec_iss_no        := ' ';                                      -- 入出庫履歴
    v_w502d.move_tkt_num      := ' ';                                      -- 移動チケット番号
    v_w502d.function_         := rec.function_;                            -- 工程
    v_w502d.quantity          := rec.quantity;                             -- 数量
    v_w502d.cost1             := rec.cost1;                                -- 標準原価
    v_w502d.cost2             := rec.cost2;                                -- 標準原価（労務費）
    v_w502d.cost3             := rec.cost3;                                -- 標準原価（間接費）
    v_w502d.currency1         := rec.currency1;                            -- 金額
    v_w502d.currency2         := rec.currency2;                            -- 金額（労務費）
    v_w502d.currency3         := rec.currency3;                            -- 金額（間接費）
    v_w502d.user_alpha1       := ' ';                                      -- ユーザ英字１
    v_w502d.user_alpha2       := ' ';                                      -- ユーザ英字２
    v_w502d.user_alpha3       := ' ';                                      -- ユーザ英字３
    v_w502d.user_num1         := 0;                                        -- ユーザ数字１
    v_w502d.user_num2         := 0;                                        -- ユーザ数字２
    v_w502d.user_num3         := 0;                                        -- ユーザ数字３
    v_w502d.user_date         := NULL;                                     -- ユーザ日付
    v_w502d.user_time         := ' ';                                      -- ユーザ時間
    v_w502d.lock_date         := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w502d.lock_time         := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w502d.insert_dtm        := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w502d.insert_program    := c_program_name;                           -- データ登録元プログラム
    v_w502d.insert_id         := c_resource_id;                            -- データ登録元リソース
    v_w502d.update_dtm        := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w502d.update_program    := c_program_name;                           -- データ更新元プログラム
    v_w502d.update_id         := c_resource_id;                            -- データ更新元リソース

    -- 借方を追加
    c_f1199q.pr_add_w502d( c_program_name, v_w502d);

    -- 出力件数
    v_ins_count := v_ins_count + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '仕掛品棚卸計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携中間ワーク 出力件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '会計連携中間ワーク作成 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_create_w502d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス計上仕訳（仕掛品）を作成
  概要   : 対象の会社コード、年月で不良・ロス計上仕訳（仕掛品）を作成する
  名前   : pr_bad_loss_pr_good
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_bad_loss_pr_good(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;          -- 会計連携仕訳情報
  v_input_no            NUMBER(8) := 6200001;     -- 入力番号(連番)
  v_account_type_dr     CHAR(1);                  -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);                  -- 貸借区分（貸方）
  v_x107d_dr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（借方）
  v_x107d_cr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（貸方）
  v_sum_amt_mat         NUMBER(18,3) := 0;        -- 金額（借方－標準直接材料費（不良ロス））
  v_sum_amt_lab         NUMBER(18,3) := 0;        -- 金額（借方－標準直接労務費（不良ロス））
  v_sum_amt_ind         NUMBER(18,3) := 0;        -- 金額（借方－標準製造間接費（不良ロス））
  v_sum_amt_cr          NUMBER(18,3) := 0;        -- 金額（貸方－仕掛品（不良ロス））
  v_sel_count           NUMBER(10) := 0;          -- 検索件数
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_cr_date             DATE;                     -- 作成日
  v_before_sum_vendor   VARCHAR(10) := ' ';       -- 地区(前回)
  v_before_ym           VARCHAR(10) := ' ';       -- 年月(前回)
  v_before_segment_code VARCHAR(20) := ' ';       -- セグメントコード(前回)
  v_line_no_dr          NUMBER(10) := 1;          -- 行番号（借方）
  v_line_no_cr          NUMBER(10) := 1;          -- 行番号（貸方）
  v_budget_count        NUMBER(5) := 0;           -- 予算単位数
  v_new_input_no        BOOLEAN := FALSE;         -- 新伝票番号フラグ
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_bad_loss_pr_good';

  -- 作成日
  v_cr_date := sysdate;

  -- 貸方の汎用マスタ設定
  v_x107d_cr := g_x107d_cr_wip;

  -- 不良・ロス計上仕訳（仕掛品）を検索する
  FOR rec IN cur_bad_pr_good (
      p_ccn
    , p_year_month
    )
  LOOP

    -- １件目の場合、初期設定処理
    IF v_sel_count = 0 THEN
      v_before_sum_vendor   := rec.sum_vendor;    -- 地区
      v_before_ym           := rec.ym;            -- 年月
      v_before_segment_code := rec.segment_code;  -- セグメントコード
      v_budget_count        := 0;
      v_new_input_no        := FALSE;
    END IF;

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 予算単位数
    v_budget_count := v_budget_count + 1;

    -- 予算単位が333以上の場合、強制的に伝票を分ける
    IF v_budget_count > 333 THEN
        v_new_input_no := TRUE;
    END IF;

    -- 地区が変わったら、貸方を出力する
    IF v_before_sum_vendor <> rec.sum_vendor OR v_new_input_no = TRUE THEN

      -- 予算単位数
      v_budget_count        := 0;
      v_new_input_no        := FALSE;

      -- 貸借判定
      IF v_sum_amt_cr >= 0 THEN
          v_account_type_cr := c_credit;       -- 貸方(通常仕訳)
      ELSE
          v_account_type_cr := c_debit;        -- 貸方に借方(逆仕訳)
          v_sum_amt_cr := v_sum_amt_cr * -1;   -- 合計金額
      END IF;

      ----------------
      -- 貸方の編集
      ----------------
      v_w501d.create_date      := v_cr_date;                                -- 作成日
      v_w501d.output_type      := NVL( v_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( v_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( v_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( v_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( v_before_ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                            -- 伝票日付 : 処理対象月の末日
      v_w501d.journal_note     := NVL( v_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      IF v_account_type_cr = c_debit THEN
        v_w501d.line_no          := v_line_no_dr;                             -- 行番号 : 借方行番号を設定
        v_line_no_dr             := v_line_no_dr + 1;
      ELSE
        v_w501d.line_no          := v_line_no_cr;                             -- 行番号 : 貸方行番号を設定
        v_line_no_cr             := v_line_no_cr + 1;
      END IF;
      v_w501d.account_type     := v_account_type_cr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( v_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := v_before_sum_vendor;                      -- 会計部門コード : 集約部門
      v_w501d.detail           := NVL( v_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := NVL( v_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
      v_w501d.search_extend_1  := NVL( v_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
      v_w501d.search_extend_2  := NVL( v_x107d_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( v_x107d_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := v_before_segment_code;                    -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( v_x107d_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( v_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( v_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_sum_amt_cr;                             -- 機能通貨発生金額 : 受入合計金額＋消費税額
      v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
      v_w501d.tax_type         := NVL( v_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := NVL( v_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
      v_w501d.contract_no      := NVL( v_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
      v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
      v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
      v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
      v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
      v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
      v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
      v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
      v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
      v_w501d.user_num1        := 0;                                        -- ユーザ数字１
      v_w501d.user_num2        := 0;                                        -- ユーザ数字２
      v_w501d.user_num3        := 0;                                        -- ユーザ数字３
      v_w501d.user_date        := NULL;                                     -- ユーザ日付
      v_w501d.user_time        := ' ';                                      -- ユーザ時間
      v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
      v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
      v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
      v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
      v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
      v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
      v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
      v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース

      -- 貸方を追加
      c_f1199q.pr_add_w501d( c_program_name, v_w501d);

      -- 追加件数
      v_ins_count := v_ins_count + 1;


      -- 合計金額をリセット
      v_sum_amt_cr  := 0;

      -- 値の退避
      v_before_sum_vendor   := rec.sum_vendor;    -- 地区
      v_before_ym           := rec.ym;            -- 年月
      v_before_segment_code := rec.segment_code;  -- セグメントコード

      -- 入力番号（伝票番号）をカウントアップ、明細番号リセット
      v_input_no := v_input_no + 1;
      v_line_no_dr := 1;
      v_line_no_cr := 1;

    END IF;



    ----------------
    -- 借方の編集
    ----------------

    -- 貸借判定
    IF rec.sum_amt_mat >= 0 THEN
        v_account_type_dr := c_debit;        -- 借方(通常仕訳)
        v_sum_amt_mat := ROUND( rec.sum_amt_mat, 0);  -- 金額（借方－標準直接材料費（不良ロス））
        v_sum_amt_lab := ROUND( rec.sum_amt_lab, 0);  -- 金額（借方－標準直接労務費（不良ロス））
        v_sum_amt_ind := ROUND( rec.sum_amt_ind, 0);  -- 金額（借方－標準製造間接費（不良ロス））
        v_sum_amt_cr  := v_sum_amt_cr + ( v_sum_amt_mat + v_sum_amt_lab + v_sum_amt_ind );
                                             -- 貸方合計に足す
    ELSE
        v_account_type_dr := c_credit;       -- 借方に貸方(逆仕訳)
        v_sum_amt_mat :=  ROUND( rec.sum_amt_mat, 0) * -1;  -- 金額（借方－標準直接材料費（不良ロス））
        v_sum_amt_lab :=  ROUND( rec.sum_amt_lab, 0) * -1;  -- 金額（借方－標準直接労務費（不良ロス））
        v_sum_amt_ind :=  ROUND( rec.sum_amt_ind, 0) * -1;  -- 金額（借方－標準製造間接費（不良ロス））
        v_sum_amt_cr  := v_sum_amt_cr - ( v_sum_amt_mat + v_sum_amt_lab + v_sum_amt_ind );
                                             -- 貸方合計から引く
    END IF;

    -- ---------------------------------------
    -- 借方－標準直接材料費（不良ロス）
    -- ---------------------------------------

    v_x107d_dr := g_x107d_dr_mat;

    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    IF v_account_type_dr = c_debit THEN
      v_w501d.line_no          := v_line_no_dr;                             -- 行番号 : 借方行番号を設定
      v_line_no_dr             := v_line_no_dr + 1;
    ELSE
      v_w501d.line_no          := v_line_no_cr;                             -- 行番号 : 貸方行番号を設定
      v_line_no_cr             := v_line_no_cr + 1;
    END IF;
    v_w501d.account_type     := v_account_type_dr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                         -- 会計部門コード : 予算単位
    v_w501d.detail           := NVL( v_x107d_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := rec.segment_code;                         -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_dr.characters_short16, ' '); -- 消費税率区分 : 消費税レートマスタ．税率区分
    v_w501d.func_currency    := v_sum_amt_mat;                            -- 機能通貨発生金額 : 受入合計金額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_dr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
    v_w501d.user_num1        := 0;                                        -- ユーザ数字１
    v_w501d.user_num2        := 0;                                        -- ユーザ数字２
    v_w501d.user_num3        := 0;                                        -- ユーザ数字３
    v_w501d.user_date        := NULL;                                     -- ユーザ日付
    v_w501d.user_time        := ' ';                                      -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース


    -- 借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;


    -- ---------------------------------------
    -- 借方－標準直接労務費（不良ロス）
    -- ---------------------------------------

    v_x107d_dr := g_x107d_dr_lab;

    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    IF v_account_type_dr = c_debit THEN
      v_w501d.line_no          := v_line_no_dr;                             -- 行番号 : 借方行番号を設定
      v_line_no_dr             := v_line_no_dr + 1;
    ELSE
      v_w501d.line_no          := v_line_no_cr;                             -- 行番号 : 貸方行番号を設定
      v_line_no_cr             := v_line_no_cr + 1;
    END IF;
    v_w501d.account_type     := v_account_type_dr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                         -- 会計部門コード : 予算単位
    v_w501d.detail           := NVL( v_x107d_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := rec.segment_code;                         -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_dr.characters_short16, ' '); -- 消費税率区分 : 消費税レートマスタ．税率区分
    v_w501d.func_currency    := v_sum_amt_lab;                            -- 機能通貨発生金額 : 受入合計金額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_dr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
    v_w501d.user_num1        := 0;                                        -- ユーザ数字１
    v_w501d.user_num2        := 0;                                        -- ユーザ数字２
    v_w501d.user_num3        := 0;                                        -- ユーザ数字３
    v_w501d.user_date        := NULL;                                     -- ユーザ日付
    v_w501d.user_time        := ' ';                                      -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース


    -- 借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;


    -- ---------------------------------------
    -- 借方－標準製造間接費（不良ロス）
    -- ---------------------------------------

    v_x107d_dr := g_x107d_dr_ind;

    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    IF v_account_type_dr = c_debit THEN
      v_w501d.line_no          := v_line_no_dr;                             -- 行番号 : 借方行番号を設定
      v_line_no_dr             := v_line_no_dr + 1;
    ELSE
      v_w501d.line_no          := v_line_no_cr;                             -- 行番号 : 貸方行番号を設定
      v_line_no_cr             := v_line_no_cr + 1;
    END IF;
    v_w501d.account_type     := v_account_type_dr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                         -- 会計部門コード : 予算単位
    v_w501d.detail           := NVL( v_x107d_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := rec.segment_code;                         -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_dr.characters_short16, ' '); -- 消費税率区分 : 消費税レートマスタ．税率区分
    v_w501d.func_currency    := v_sum_amt_ind;                            -- 機能通貨発生金額 : 受入合計金額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_dr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
    v_w501d.user_num1        := 0;                                        -- ユーザ数字１
    v_w501d.user_num2        := 0;                                        -- ユーザ数字２
    v_w501d.user_num3        := 0;                                        -- ユーザ数字３
    v_w501d.user_date        := NULL;                                     -- ユーザ日付
    v_w501d.user_time        := ' ';                                      -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース

    -- 借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;


  END LOOP;

  -- １以上検索していたら、最後の貸方を出力する
  IF v_sel_count > 0 THEN

      -- 貸借判定
      IF v_sum_amt_cr >= 0 THEN
          v_account_type_cr := c_credit;       -- 貸方(通常仕訳)
      ELSE
          v_account_type_cr := c_debit;        -- 貸方に借方(逆仕訳)
          v_sum_amt_cr := v_sum_amt_cr * -1;   -- 合計金額
      END IF;

      ----------------
      -- 貸方の編集
      ----------------
      v_w501d.create_date      := v_cr_date;                                -- 作成日
      v_w501d.output_type      := NVL( v_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( v_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( v_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( v_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( v_before_ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                            -- 伝票日付 : 処理対象月の末日
      v_w501d.journal_note     := NVL( v_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      IF v_account_type_cr = c_debit THEN
        v_w501d.line_no          := v_line_no_dr;                             -- 行番号 : 借方行番号を設定
        v_line_no_dr             := v_line_no_dr + 1;
      ELSE
        v_w501d.line_no          := v_line_no_cr;                             -- 行番号 : 貸方行番号を設定
        v_line_no_cr             := v_line_no_cr + 1;
      END IF;
      v_w501d.account_type     := v_account_type_cr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( v_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := v_before_sum_vendor;                      -- 会計部門コード : 集約部門
      v_w501d.detail           := NVL( v_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := NVL( v_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
      v_w501d.search_extend_1  := NVL( v_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
      v_w501d.search_extend_2  := NVL( v_x107d_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( v_x107d_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := v_before_segment_code;                    -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( v_x107d_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( v_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( v_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_sum_amt_cr;                             -- 機能通貨発生金額 : 受入合計金額＋消費税額
      v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
      v_w501d.tax_type         := NVL( v_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := NVL( v_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
      v_w501d.contract_no      := NVL( v_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
      v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
      v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
      v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
      v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
      v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
      v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
      v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
      v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
      v_w501d.user_num1        := 0;                                        -- ユーザ数字１
      v_w501d.user_num2        := 0;                                        -- ユーザ数字２
      v_w501d.user_num3        := 0;                                        -- ユーザ数字３
      v_w501d.user_date        := NULL;                                     -- ユーザ日付
      v_w501d.user_time        := ' ';                                      -- ユーザ時間
      v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
      v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
      v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
      v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
      v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
      v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
      v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
      v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース

      -- 貸方を追加
      c_f1199q.pr_add_w501d( c_program_name, v_w501d);

      -- 追加件数
      v_ins_count := v_ins_count + 1;

  END IF;



  -- 処理結果ログ出力
  g_buffer := '不良・ロス計上仕訳（仕掛品） 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '不良・ロス計上仕訳（仕掛品） エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_bad_loss_pr_good;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : [原価連携仕掛品収支]更新
  概要   : [原価連携仕掛品収支]テーブルを更新する
  名前   : pr_upd_e218d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理年月
*******************************************************************************/
PROCEDURE pr_upd_e218d(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_del_count           NUMBER;                   -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_upd_e218d';


  -- 原価連携仕掛品収支 更新
  UPDATE ( SELECT e218.account_link_date
                , e218.lock_date
                , e218.lock_time
                , e218.update_dtm
                , e218.update_program
                , e218.update_id
             FROM c_e218d    e218
                  INNER JOIN item_ccn        itcn
                          ON e218.ccn      = itcn.ccn
                         AND e218.item     = itcn.item
                         AND e218.revision = itcn.revision
                         AND itcn.make     = 'Y'
            WHERE e218.ccn = p_ccn
              AND e218.ym  = p_year_month
         ) updt
     SET updt.account_link_date = SYSDATE                         -- 会計連携日時
       , updt.lock_date         = TRUNC( SYSDATE )                -- タイムスタンプ日付
       , updt.lock_time         = TO_CHAR( SYSDATE, 'HH24MISS' )  -- タイムスタンプ時刻
       , updt.update_dtm        = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
       , updt.update_program    = c_program_name                  -- データ更新元プログラム
       , updt.update_id         = c_resource_id                   -- データ更新元リソース
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '原価連携仕掛品収支 更新件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 原価連携仕掛品収支更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0244, c_message_E0244);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理年月：' || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_upd_e218d;

END C_F1110Q;
/
