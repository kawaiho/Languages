CREATE OR REPLACE PACKAGE GLOVIA.C_F1104Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 仕掛品棚卸仕訳作成バッチ
  概要   : 仕掛品棚卸の逆仕訳の作成、仕掛品棚卸計上仕訳の作成
  名前   : C_F1104Q
  履歴   :
    2014-03-04  FW)ASANO    新規作成  V1.000
    2014-07-28  FW)AKISADA  変更      V1.001
           OT_040対応 単価マスタ未存在時は異常終了する
    2014-08-05  FW)AKISADA  変更      V1.002
           OT_045対応 中間テーブル出力を行う
    2014-11-28  FW)AKISADA  変更      V1.003
           ME-041対応 購買単位、在庫単位変換修正
    2015-04-23  FW)MAEDA    変更      V1.004
           二次ステップ・一次改修対応
*******************************************************************************/

  -- 仕掛品棚卸仕訳作成処理
  FUNCTION fn_f1104q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1104Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1104Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1104Q';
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

  -- 会計連携仕訳情報削除
  c_messageid_E0226         CONSTANT VARCHAR2(5) := 'E0226';
  c_message_E0226           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の削除でエラーが発生しました。';

  -- 原価連携仕掛品収支更新
  c_messageid_E0244         CONSTANT VARCHAR2(5) := 'E0244';
  c_message_E0244           CONSTANT VARCHAR2(100) := '原価連携仕掛品収支[C_E218D]の更新でエラーが発生しました。';

  -- 汎用マスタ取得
  c_messageid_E0225         CONSTANT VARCHAR2(5) := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';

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
  c_x107d_code_key2_rev_mat_dr  CONSTANT VARCHAR2(3) := '051';   -- 汎用マスタ検索キー２（仕掛品棚卸振戻・借方）・・・仕掛品棚卸高（直材）
  c_x107d_code_key2_rev_lab_dr  CONSTANT VARCHAR2(3) := '052';   -- 汎用マスタ検索キー２（仕掛品棚卸振戻・借方）・・・仕掛品棚卸高（直労）
  c_x107d_code_key2_rev_ind_dr  CONSTANT VARCHAR2(3) := '053';   -- 汎用マスタ検索キー２（仕掛品棚卸振戻・借方）・・・仕掛品棚卸高（製造間接）
  c_x107d_code_key2_rev_cr      CONSTANT VARCHAR2(3) := '054';   -- 汎用マスタ検索キー２（仕掛品棚卸振戻・貸方）
  c_x107d_code_key2_stk_dr      CONSTANT VARCHAR2(3) := '055';   -- 汎用マスタ検索キー２（仕掛品棚卸計上・借方）
  c_x107d_code_key2_stk_mat_cr  CONSTANT VARCHAR2(3) := '056';   -- 汎用マスタ検索キー２（仕掛品棚卸計上・貸方）・・・仕掛品棚卸高（直材）
  c_x107d_code_key2_stk_lab_cr  CONSTANT VARCHAR2(3) := '057';   -- 汎用マスタ検索キー２（仕掛品棚卸計上・貸方）・・・仕掛品棚卸高（直労）
  c_x107d_code_key2_stk_ind_cr  CONSTANT VARCHAR2(3) := '058';   -- 汎用マスタ検索キー２（仕掛品棚卸計上・貸方）・・・仕掛品棚卸高（製造間接）

  c_data_type               CONSTANT VARCHAR2(10) := 'PI';   -- データ種別＝PI（棚卸）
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
    SELECT zrec.ccn                -- 会社コード
         , zrec.ym                 -- 年月
         , zrec.budget_group       -- 集約部門
         , zrec.item               -- 品目
         , zrec.revision           -- 版数
      FROM ( SELECT e218.ccn                                       -- 会社コード
                  , e218.ym                                        -- 年月
                  , e218.budget_group                              -- 予算単位
                  , e218.item                                      -- 品目
                  , e218.revision                                  -- 版数
                  ,c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 1)  AS sum_va_cost20
               FROM c_e218d e218                                   -- <原価連携仕掛品収支>
                    INNER JOIN item_ccn        itcn                -- <品目マスタ>
                            ON e218.ccn      = itcn.ccn
                           AND e218.item     = itcn.item
                           AND e218.revision = itcn.revision
                           AND itcn.make     = 'Y'                 -- 内作 = 'Y'(仕掛品)
              WHERE e218.ccn = x_ccn
                AND e218.ym  = x_year_month
           ) zrec
     WHERE zrec.sum_va_cost20 IS NULL
  ;


  -- [会計連携仕訳情報] を検索するカーソル
  CURSOR cur_process_reverse_entry(
      x_output_type  VARCHAR2
    , x_journal_type VARCHAR2
    , x_ccn2         VARCHAR2
    , x_year_month   VARCHAR2
  )
  IS
    SELECT *
      FROM c_w501d
     WHERE output_type  = x_output_type       -- ファイル出力単位区分
       AND journal_type = x_journal_type      -- 仕訳パターン区分
       AND ccn          = x_ccn2              -- 会社コード（２桁）
       AND SUBSTR(journal_date,1,6) = TO_CHAR(ADD_MONTHS(TO_DATE(x_year_month, 'YYYYMM'), -1), 'YYYYMM')
                                              -- 伝票日付の年月 = (処理月度 - 1)
     ORDER BY
           input_no
         , account_type
         , line_no
  ;

  -- [原価連携仕掛品収支] を検索するカーソル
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
         , bgrp.free_alpha1  AS area_budget_group -- 地区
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
         , e218.function_    AS function_         -- 工程コード
         , ( CASE WHEN itcn.stock_um = itcn.buy_um
                  THEN e218.reserve_stock_qty + e218.good_stock_qty     -- 在庫単位に変換
                  ELSE ROUND( ( e218.reserve_stock_qty + e218.good_stock_qty )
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
                                    , 1),0)  AS cost1  -- 標準原価
         , NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 4),0)  AS cost2  -- 標準原価（労務費）
         , NVL(c_f1199q.fn_get_cost_f103( e218.ccn
                                    , e218.item
                                    , e218.revision
                                    , LAST_DAY(TO_DATE( e218.ym || '01', 'YYYYMMDD'))
                                    , 12),0)  AS cost3  -- 標準原価（間接費）

         , ROUND( ( CASE WHEN itcn.stock_um = itcn.buy_um
                        THEN  e218.reserve_stock_qty + e218.good_stock_qty      -- 在庫単位に変換
                        ELSE ROUND( ( e218.reserve_stock_qty + e218.good_stock_qty )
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
                                    , 1), 0), 0) AS currency1         -- 金額
         , ROUND( ( CASE WHEN itcn.stock_um = itcn.buy_um
                        THEN  e218.reserve_stock_qty + e218.good_stock_qty      -- 在庫単位に変換
                        ELSE ROUND( ( e218.reserve_stock_qty + e218.good_stock_qty )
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
                                    , 4), 0), 0) AS currency2         -- 金額（労務費）
         , ROUND( ( CASE WHEN itcn.stock_um = itcn.buy_um
                        THEN  e218.reserve_stock_qty + e218.good_stock_qty      -- 在庫単位に変換
                        ELSE ROUND( ( e218.reserve_stock_qty + e218.good_stock_qty )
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
                                    , 12), 0), 0) AS currency3         -- 金額（間接費）
      FROM c_e218d e218                                   -- <原価連携仕掛品収支>
           INNER JOIN item_ccn        itcn                -- <品目マスタ>
                   ON e218.ccn      = itcn.ccn
                  AND e218.item     = itcn.item
                  AND e218.revision = itcn.revision
                  AND itcn.make     = 'Y'                 -- 内作 = 'Y'(仕掛品)
           LEFT OUTER JOIN c_a120d     bgrp                        -- <集約部門（区分明細マスタ)>
                   ON e218.ccn       = bgrp.ccn
                  AND SUBSTR( e218.budget_group, 1, 2) = SUBSTR( bgrp.div_dtl_no, 1, 2)
                  AND bgrp.div_no    = 'W01001'
     WHERE e218.ccn = x_ccn
       AND e218.ym  = x_year_month
  ;


  -- [原価連携仕掛品収支] を検索するカーソル
  CURSOR cur_process_entry(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
  )
  IS
    SELECT zsum.ccn                -- 会社コード
         , zsum.ym                 -- 年月
         , zsum.sum_dept           -- 集約部門
         , zsum.stock_sum_currency1 -- 在庫金額(直接材料費)
         , zsum.stock_sum_currency2 -- 在庫金額(直接労務費)
         , zsum.stock_sum_currency3 -- 在庫金額(製造間接費)
         , NVL( dtlt.free_alpha1, ' ')
                   AS detail_code  -- 細目コード
         , NVL( segm.segment_code, ' ')
                   AS segment_code -- セグメントコード
      FROM ( SELECT w502.ccn                     -- 会社コード
                  , w502.ym                      -- 年月
                  , w502.area_budget_group AS sum_dept           -- 集約部門
                  , SUM( w502.currency1 )  AS stock_sum_currency1 -- 在庫金額(直接材料費)
                  , SUM( w502.currency2 )  AS stock_sum_currency2 -- 在庫金額(直接労務費)
                  , SUM( w502.currency3 )  AS stock_sum_currency3 -- 在庫金額(製造間接費)
               FROM c_w502d w502
              WHERE w502.ccn       = x_ccn
                AND w502.ym        = x_year_month
                AND w502.data_type = c_data_type
                AND w502.make      = c_make
              GROUP BY
                    w502.ccn
                  , w502.ym
                  , w502.area_budget_group
           ) zsum
           LEFT OUTER JOIN c_a120d       dtlt                               -- <細目コード（区分明細マスタ）>
                   ON zsum.ccn         = dtlt.ccn
                  AND zsum.sum_dept    = dtlt.div_dtl_no
                  AND dtlt.div_no      = 'W01005'
           LEFT OUTER JOIN use_mst_segment_mapping_a segm                   -- <賦課部門セグメントマスタ>
                   ON zsum.sum_dept    = segm.charge_code
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_x107d_rev_mat_dr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（直材）
  g_x107d_rev_lab_dr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（直労）
  g_x107d_rev_ind_dr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（製造間接）
  g_x107d_rev_cr        c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸振戻の仕訳項目値・貸方)
  g_x107d_stk_dr        c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸計上の仕訳項目値・借方)
  g_x107d_stk_mat_cr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸計上の仕訳項目値・貸方)・・・仕掛品棚卸高（直材）
  g_x107d_stk_lab_cr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸計上の仕訳項目値・貸方)・・・仕掛品棚卸高（直労）
  g_x107d_stk_ind_cr    c_x107d%ROWTYPE;          -- 汎用マスタ(仕掛品棚卸計上の仕訳項目値・貸方)・・・仕掛品棚卸高（製造間接）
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

  -- 作成する処理月度の[会計連携中間ワーク]が既にあれば削除する
  PROCEDURE pr_del_w502d(
      p_year_month  IN  VARCHAR2
    );

  -- 作成する処理月度の[会計連携仕訳情報]が既にあれば削除する
  -- 仕掛品棚卸振戻、仕掛品棚卸計上の仕訳を削除
  PROCEDURE pr_process_entry_del(
      p_year_month  IN  VARCHAR2
    );

  -- [会計連携仕訳情報]を読み込み、仕掛品棚卸の逆仕訳を作成して[会計連携仕訳情報]に出力
  PROCEDURE pr_process_reverse_entry_ins(
      p_year_month  IN  VARCHAR2
    , p_cr_date     IN  DATE
    , p_input_no    IN OUT NUMBER
    );

  -- [原価連携仕掛品収支]を読み、[会計連携中間ワーク]に出力
  PROCEDURE pr_create_w502d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [会計連携中間ワーク]を読み込み、仕掛品棚卸計上仕訳を作成して[会計連携仕訳情報]に出力
  PROCEDURE pr_process_entry_ins(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    , p_cr_date     IN  DATE
    , p_input_no    IN OUT NUMBER
    );

  -- 仕掛品棚卸計上仕訳を作成した[原価連携仕掛品収支]の会計連携日時を更新
  PROCEDURE pr_process_entry_upd(
      p_year_month  IN  VARCHAR2
    );

  -- [汎用マスタ]から仕掛品棚卸振戻と仕掛品棚卸計上の仕訳項目値（固定値）を取得
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕掛品棚卸仕訳作成処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1104q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1104q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1104q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || '],' || '処理月度[' || p_year_month || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn , p_year_month );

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

END fn_f1104q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して会計連携仕訳情報を作成する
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
  v_cr_date           DATE := SYSDATE;          -- 作成日
  v_input_no          NUMBER(8) := 4000000;     -- 入力番号（通番）
  v_ret               NUMBER;                   -- 戻り値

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

  -- [汎用マスタ]を読み、仕掛品棚卸振戻と仕掛品棚卸計上の仕訳項目値（固定値）を取得
  pr_get_x107d(p_ccn);

  -- マスタの存在チェックを行い、未存在データが存在すれば警告終了する
  v_ret := fn_master_check( p_ccn, v_year_month);
  IF v_ret = c_ret_code_master_err THEN
    g_active_proc := v_save_active_proc;
    RETURN v_ret;
  END IF;

  -- 作成する処理月度の[会計連携中間ワーク]が既にあれば削除する
  pr_del_w502d( v_year_month);

  -- 作成する処理月度の[会計連携仕訳情報]が既にあれば削除する
  pr_process_entry_del( v_year_month);

  -- [会計連携仕訳情報]を読み、仕掛品棚卸の逆仕訳を作成して[会計連携仕訳情報]に出力
  pr_process_reverse_entry_ins( v_year_month, v_cr_date, v_input_no);

  -- [原価連携仕掛品収支]を読み、[会計連携中間ワーク]に出力
  pr_create_w502d( p_ccn, v_year_month);

  -- [会計連携中間ワーク]を読み、仕掛品棚卸計上仕訳を作成して[会計連携仕訳情報]に出力
  pr_process_entry_ins( p_ccn, v_year_month, v_cr_date, v_input_no);

  -- 仕掛品棚卸計上仕訳を作成した[原価連携仕掛品収支]の会計連携日時を更新
  pr_process_entry_upd(v_year_month);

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
  g_buffer := '会計連携中間ワーク 削除件数：' || TO_CHAR( SQL%ROWCOUNT);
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
  機能   : 仕掛品棚卸仕訳削除
  概要   : 作成する処理月度の[会計連携仕訳情報]が既にあれば削除する
  名前   : pr_process_entry_del
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理対象年月
*******************************************************************************/
PROCEDURE pr_process_entry_del(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_process_entry_del';

  -- 作成する処理月度の[会計連携仕訳情報]が既にあれば削除する
  -- 仕掛品棚卸振戻、仕掛品棚卸計上の仕訳を削除
  DELETE
    FROM c_w501d
   WHERE output_type   =  g_x107d_rev_cr.characters_short1    -- ファイル出力単位区分
     AND journal_type  IN ( g_x107d_rev_cr.characters_short2
                          , g_x107d_stk_dr.characters_short2
                          )                                   -- 仕訳パターン区分
     AND ccn           =  g_x107d_rev_cr.characters_short4    -- 会社コード（２桁）
     AND SUBSTR(journal_date,1,6) = p_year_month              -- 伝票日付
  ;

  -- 処理結果ログ出力
  g_buffer := '会計連携仕訳情報 削除件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 会計連携仕訳情報 削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0226, c_message_E0226);
    g_buffer := 'ファイル出力単位区分：' || g_x107d_rev_cr.characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕訳パターン区分：'     || g_x107d_rev_cr.characters_short2
                                  || ',' || g_x107d_stk_dr.characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：'           || g_x107d_rev_cr.characters_short4;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '伝票日付（年月）：'     || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_process_entry_del;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕掛品棚卸振戻仕訳作成
  概要   : [会計連携仕訳情報]を読み、仕掛品棚卸の逆仕訳を作成して[会計連携仕訳情報]に出力
  名前   : pr_process_reverse_entry_ins
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理対象年月
    p_cr_date    : IN  作成日
    p_input_no   : IN OUT 入力番号
*******************************************************************************/
PROCEDURE pr_process_reverse_entry_ins(
    p_year_month  IN  VARCHAR2
  , p_cr_date     IN  DATE
  , p_input_no    IN OUT NUMBER
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;      -- 会計連携仕訳情報
  v_ins_count           NUMBER := 0;          -- 出力件数
  v_account_type        VARCHAR2(1) := ' ';   -- 貸借区分
  v_x107d_wk            c_x107d%ROWTYPE;      -- 汎用マスタワーク
  v_bf_input_no         VARCHAR2(8) := ' ';   -- 入力番号
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_process_reverse_entry_ins';

  -- [会計連携仕訳情報]を検索する
  FOR rec IN cur_process_reverse_entry(
      g_x107d_stk_dr.characters_short1
    , g_x107d_stk_dr.characters_short2
    , g_x107d_stk_dr.characters_short4
    , p_year_month
  )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 入力番号が変わった場合
    IF rec.input_no <> v_bf_input_no THEN
      -- 登録する入力番号をカウントアップ
      p_input_no := p_input_no + 1;
      -- キーを設定
      v_bf_input_no :=  rec.input_no;
    END IF;

    -- 逆仕訳を作成する
    IF rec.account_type = c_debit THEN   -- 元が借方
      v_account_type  :=  c_credit;
    ELSE                                 -- 元が貸方
      v_account_type  :=  c_debit;
    END IF;


    IF rec.account_code    = g_x107d_rev_mat_dr.characters_short7
       AND rec.detail      = g_x107d_rev_mat_dr.characters_short19 THEN   -- 科目が同じ
      v_x107d_wk          := g_x107d_rev_mat_dr;
    ELSIF rec.account_code = g_x107d_rev_lab_dr.characters_short7
       AND rec.detail      = g_x107d_rev_lab_dr.characters_short19 THEN   -- 科目が同じ
      v_x107d_wk          := g_x107d_rev_lab_dr;
    ELSIF rec.account_code = g_x107d_rev_ind_dr.characters_short7
       AND rec.detail      = g_x107d_rev_ind_dr.characters_short19 THEN   -- 科目が同じ
      v_x107d_wk          := g_x107d_rev_ind_dr;
    ELSE
      v_x107d_wk          := g_x107d_rev_cr;
    END IF;

    v_w501d.create_date      := p_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk.characters_short1, ' ');  -- ファイル出力単位区分
    v_w501d.journal_type     := NVL( v_x107d_wk.characters_short2, ' ');  -- 仕訳パターン区分
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');       -- 入力番号 : 連番
    v_w501d.input_sys_type   := rec.input_sys_type;                       -- 入力システム区分
    v_w501d.ccn              := rec.ccn;                                  -- 会社コード
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_wk.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := rec.line_no;                              -- 行番号
    v_w501d.account_type     := v_account_type;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := rec.account_code;                         -- 勘定科目コード
    v_w501d.department       := rec.department;                           -- 会計部門コード
    v_w501d.detail           := rec.detail;                               -- 細目コード
    v_w501d.summary_extend_1 := rec.summary_extend_1;                     -- 集計拡張コード１
    v_w501d.search_extend_1  := rec.search_extend_1;                      -- 検索拡張コード１
    v_w501d.search_extend_2  := rec.search_extend_2;                      -- 検索拡張コード２
    v_w501d.search_extend_3  := rec.search_extend_3;                      -- 検索拡張コード３
    v_w501d.vendor           := rec.vendor;                               -- 取引先コード
    v_w501d.segment_code     := rec.segment_code;                         -- セグメントコード
    v_w501d.payee_vendor     := rec.payee_vendor;                         -- 請求支払先コード
    v_w501d.vat_type         := rec.vat_type;                             -- 消費税区分コード
    v_w501d.vat_rate_type    := rec.vat_rate_type;                        -- 消費税率区分
    v_w501d.func_currency    := rec.func_currency;                        -- 機能通貨発生金額
    v_w501d.ref_vat_amt      := rec.ref_vat_amt;                          -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := rec.tax_type;                             -- 課税区分
    v_w501d.remark           := NVL( v_x107d_wk.characters_long2, ' ');   -- 文字摘要
    v_w501d.contract_no      := rec.contract_no;                          -- 契約番号
    v_w501d.currency_type    := rec.currency_type;                        -- 取引通貨コード
    v_w501d.currency_rate    := rec.currency_rate;                        -- 取引通貨レート
    v_w501d.tran_currency    := rec.tran_currency;                        -- 取引通貨発生金額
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

    -- 追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 出力件数
    v_ins_count := v_ins_count + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '会計連携仕訳情報(仕掛品棚卸逆仕訳) 出力件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 会計連携仕訳情報登録エラー
    g_buffer := '材料棚卸振戻仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_process_reverse_entry_ins;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕掛品棚卸計上仕訳作成
  概要   : [原価連携仕掛品収支]を読み、仕掛品棚卸計上仕訳を作成して
           [会計連携仕訳情報]に出力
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

  -- [原価連携材料収支]、[月次確定在庫]を検索する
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
    v_w502d.function_         := rec.function_ ;                           -- 工程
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
  g_buffer := '材料棚卸計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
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
  機能   : 仕掛品棚卸計上仕訳作成
  概要   : [原価連携仕掛品収支]を読み、仕掛品棚卸計上仕訳を作成して
           [会計連携仕訳情報]に出力
  名前   : pr_process_entry_ins
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月
    p_cr_date    : IN  作成日
    p_input_no   : IN OUT 入力番号
*******************************************************************************/
PROCEDURE pr_process_entry_ins(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  , p_cr_date     IN  DATE
  , p_input_no    IN OUT NUMBER
  )
IS
  v_save_active_proc    CHAR(30);              -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;       -- 会計連携仕訳情報
  v_sum_amt             NUMBER(18,3);          -- 金額（借方）
  v_sum_amt_1           NUMBER(18,3);          -- 金額（貸方）仕掛品棚卸高（直材）
  v_sum_amt_2           NUMBER(18,3);          -- 金額（貸方）仕掛品棚卸高（直労）
  v_sum_amt_3           NUMBER(18,3);          -- 金額（貸方）仕掛品棚卸高（製造間接）
  v_account_type_dr     VARCHAR2(1)  := ' ';   -- 貸借区分（借方）
  v_account_type_cr     VARCHAR2(1)  := ' ';   -- 貸借区分（貸方）
  v_sel_count           NUMBER(10) := 0;       -- 検索件数
  v_ins_count           NUMBER(10) := 0;       -- 出力件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_process_entry_ins';

  -- [原価連携仕掛品収支]を検索する
  FOR rec IN cur_process_entry(
      p_ccn
    , p_year_month
  )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 入力番号カウントアップ
    p_input_no := p_input_no + 1;

    -- 貸借判定
    IF rec.stock_sum_currency1 >= 0 THEN
      v_account_type_dr := c_debit;     -- 借方(通常仕訳)
      v_account_type_cr := c_credit;    -- 貸方(通常仕訳)
      v_sum_amt_1 := ROUND( rec.stock_sum_currency1);
      v_sum_amt_2 := ROUND( rec.stock_sum_currency2);
      v_sum_amt_3 := ROUND( rec.stock_sum_currency3);
      v_sum_amt   := ROUND( rec.stock_sum_currency1) + ROUND( rec.stock_sum_currency2) + ROUND( rec.stock_sum_currency3);
    ELSE
      v_account_type_dr := c_credit;    -- 借方に貸方(逆仕訳)
      v_account_type_cr := c_debit;     -- 貸方に借方(逆仕訳)
      v_sum_amt := ROUND(v_sum_amt) * -1;
      v_sum_amt_1 := ROUND( rec.stock_sum_currency1) * -1;
      v_sum_amt_2 := ROUND( rec.stock_sum_currency2) * -1;
      v_sum_amt_3 := ROUND( rec.stock_sum_currency3) * -1;
      v_sum_amt   := (ROUND( rec.stock_sum_currency1) + ROUND( rec.stock_sum_currency2) + ROUND( rec.stock_sum_currency3)) * -1;
    END IF;

    ----------------
    -- 借方の編集
    ----------------
    v_w501d.create_date      := p_cr_date;                                    -- 作成日
    v_w501d.output_type      := NVL( g_x107d_stk_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_stk_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');           -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_stk_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_stk_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                              -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_stk_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                            -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_dr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_stk_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( g_x107d_stk_dr.characters_short8, ' ');  -- 会計部門コード : 経理部
    v_w501d.detail           := rec.detail_code;                              -- 細目コード : 集約部門の細目
    v_w501d.summary_extend_1 := NVL( g_x107d_stk_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_stk_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_stk_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( g_x107d_stk_dr.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor           := NVL( g_x107d_stk_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( g_x107d_stk_dr.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( g_x107d_stk_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_stk_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_stk_dr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_sum_amt;                                    -- 機能通貨発生金額 : 棚卸額
    v_w501d.ref_vat_amt      := 0;                                            -- 参考消費税金額 : 0
    v_w501d.tax_type         := NVL( g_x107d_stk_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_stk_dr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_stk_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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

    -- 出力件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集(仕掛品棚卸高（直材）)
    ----------------
    v_w501d.create_date      := p_cr_date;                                    -- 作成日
    v_w501d.output_type      := NVL( g_x107d_stk_mat_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_stk_mat_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');           -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_stk_mat_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_stk_mat_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                              -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_stk_mat_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                           -- 行番号 : 1
    v_w501d.account_type     := v_account_type_cr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_stk_mat_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.sum_dept;                                 -- 会計部門コード : 集約部門
    v_w501d.detail           := NVL( g_x107d_stk_mat_cr.characters_short19, ' ');   -- 細目コード : 集約部門の細目
    v_w501d.summary_extend_1 := NVL( g_x107d_stk_mat_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_stk_mat_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_stk_mat_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( g_x107d_stk_mat_cr.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor           := NVL( g_x107d_stk_mat_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（取引先コード）
    v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( g_x107d_stk_mat_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（請求支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_stk_mat_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_stk_mat_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_sum_amt_1;                                 -- 機能通貨発生金額 : 棚卸額
    v_w501d.ref_vat_amt      := 0;                                            -- 参考消費税金額 : 0
    v_w501d.tax_type         := NVL( g_x107d_stk_mat_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_stk_mat_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_stk_mat_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                          -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                            -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                            -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                          -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                          -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                          -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                          -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                          -- ユーザ英字３
    v_w501d.user_num1        := 0;                                            -- ユーザ数字１
    v_w501d.user_num2        := 0;                                            -- ユーザ数字２
    v_w501d.user_num3        := 0;                                            -- ユーザ数字３
    v_w501d.user_date        := NULL;                                         -- ユーザ日付
    v_w501d.user_time        := ' ';                                          -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_w501d.insert_program   := c_program_name;                               -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_w501d.update_program   := c_program_name;                               -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 出力件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集（仕掛品棚卸高（直労））
    ----------------
    v_w501d.create_date      := p_cr_date;                                    -- 作成日
    v_w501d.output_type      := NVL( g_x107d_stk_lab_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_stk_lab_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');           -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_stk_lab_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_stk_lab_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                              -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_stk_lab_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 2;                                           -- 行番号 : 1
    v_w501d.account_type     := v_account_type_cr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_stk_lab_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.sum_dept;                                 -- 会計部門コード : 集約部門
    v_w501d.detail           := NVL( g_x107d_stk_lab_cr.characters_short19, ' '); -- 細目コード : 集約部門の細目
    v_w501d.summary_extend_1 := NVL( g_x107d_stk_lab_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_stk_lab_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_stk_lab_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( g_x107d_stk_lab_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（取引先コード）
    v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( g_x107d_stk_lab_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（請求支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_stk_lab_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_stk_lab_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_sum_amt_2;                                 -- 機能通貨発生金額 : 棚卸額
    v_w501d.ref_vat_amt      := 0;                                            -- 参考消費税金額 : 0
    v_w501d.tax_type         := NVL( g_x107d_stk_lab_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_stk_lab_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_stk_lab_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                          -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                            -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                            -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                          -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                          -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                          -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                          -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                          -- ユーザ英字３
    v_w501d.user_num1        := 0;                                            -- ユーザ数字１
    v_w501d.user_num2        := 0;                                            -- ユーザ数字２
    v_w501d.user_num3        := 0;                                            -- ユーザ数字３
    v_w501d.user_date        := NULL;                                         -- ユーザ日付
    v_w501d.user_time        := ' ';                                          -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_w501d.insert_program   := c_program_name;                               -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_w501d.update_program   := c_program_name;                               -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 出力件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集（仕掛品棚卸高（製造間接））
    ----------------
    v_w501d.create_date      := p_cr_date;                                    -- 作成日
    v_w501d.output_type      := NVL( g_x107d_stk_ind_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_stk_ind_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');           -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_stk_ind_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_stk_ind_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                              -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_stk_ind_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 3;                                           -- 行番号 : 1
    v_w501d.account_type     := v_account_type_cr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_stk_ind_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.sum_dept;                                 -- 会計部門コード : 集約部門
    v_w501d.detail           := NVL( g_x107d_stk_ind_cr.characters_short19, ' '); -- 細目コード : 集約部門の細目
    v_w501d.summary_extend_1 := NVL( g_x107d_stk_ind_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_stk_ind_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_stk_ind_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( g_x107d_stk_ind_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（取引先コード）
    v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( g_x107d_stk_ind_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（請求支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_stk_ind_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_stk_ind_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_sum_amt_3;                                 -- 機能通貨発生金額 : 棚卸額
    v_w501d.ref_vat_amt      := 0;                                           -- 参考消費税金額 : 0
    v_w501d.tax_type         := NVL( g_x107d_stk_ind_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_stk_ind_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_stk_ind_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                          -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                            -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                            -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                          -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                          -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                          -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                          -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                          -- ユーザ英字３
    v_w501d.user_num1        := 0;                                            -- ユーザ数字１
    v_w501d.user_num2        := 0;                                            -- ユーザ数字２
    v_w501d.user_num3        := 0;                                            -- ユーザ数字３
    v_w501d.user_date        := NULL;                                         -- ユーザ日付
    v_w501d.user_time        := ' ';                                          -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_w501d.insert_program   := c_program_name;                               -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_w501d.update_program   := c_program_name;                               -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 出力件数
    v_ins_count := v_ins_count + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '仕掛品棚卸計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携仕訳情報(仕掛品棚卸計上仕訳) 出力件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '材料棚卸計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_process_entry_ins;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 原価連携仕掛品収支更新
  概要   : 仕掛品棚卸計上仕訳を作成した[原価連携仕掛品収支]の会計連携日時を更新
  名前   : pr_process_entry_upd
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理対象年月
*******************************************************************************/
PROCEDURE pr_process_entry_upd(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_process_entry_upd';

  -- [原価連携仕掛品収支]の会計連携日時を更新する
  UPDATE ( SELECT AA1.account_link_date
                , AA1.lock_date
                , AA1.lock_time
                , AA1.update_dtm
                , AA1.update_program
                , AA1.update_id
             FROM c_e218d AA1
                  INNER JOIN item_ccn BB1
                          ON AA1.ccn = BB1.ccn
                         AND AA1.item = BB1.item
                         AND AA1.revision = BB1.revision
            WHERE AA1.ym   = p_year_month
              AND BB1.make = 'Y'
         ) AA2
     SET AA2.account_link_date = SYSTIMESTAMP                   -- 会計連携日時
       , AA2.lock_date         = TRUNC( SYSDATE )               -- タイムスタンプ日付
       , AA2.lock_time         = TO_CHAR( SYSDATE, 'HH24MISS' ) -- タイムスタンプ時刻
       , AA2.update_dtm        = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                                -- データ更新日時
       , AA2.update_program    = c_program_name                 -- データ更新元プログラム
       , AA2.update_id         = c_resource_id                  -- データ更新元リソース
  ;

  -- 処理結果ログ出力
  g_buffer := '原価連携仕掛品収支 更新件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 原価連携仕掛品収支 更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0244, c_message_E0244);
    g_buffer := '処理月度：' || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_process_entry_upd;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル出力先取得
  概要   : 汎用マスタを検索して仕掛品棚卸振戻と仕掛品棚卸計上の仕訳項目値（固定値）を取得
  名前   : pr_get_x107d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn       : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_x107d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                       -- 退避実行中プロシージャ名
  v_code_key2           VARCHAR2(5);
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_x107d';

  -- 汎用マスタを検索（仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（直材）
  v_code_key2 := c_x107d_code_key2_rev_mat_dr;
  SELECT *            INTO g_x107d_rev_mat_dr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（直労）
  v_code_key2 := c_x107d_code_key2_rev_lab_dr;
  SELECT *            INTO g_x107d_rev_lab_dr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸振戻の仕訳項目値・借方）・・・仕掛品棚卸高（製造間接）
  v_code_key2 := c_x107d_code_key2_rev_ind_dr;
  SELECT *            INTO g_x107d_rev_ind_dr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタ(仕掛品棚卸振戻の仕訳項目値・貸方)
  v_code_key2 := c_x107d_code_key2_rev_cr;
  SELECT *            INTO g_x107d_rev_cr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸計上の仕訳項目値・借方）
  v_code_key2 := c_x107d_code_key2_stk_dr;
  SELECT *            INTO g_x107d_stk_dr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸計上の仕訳項目値・貸方）・・・仕掛品棚卸高（直材）
  v_code_key2 := c_x107d_code_key2_stk_mat_cr;
  SELECT *            INTO g_x107d_stk_mat_cr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸計上の仕訳項目値・貸方）・・・仕掛品棚卸高（直労）
  v_code_key2 := c_x107d_code_key2_stk_lab_cr;
  SELECT *            INTO g_x107d_stk_lab_cr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 汎用マスタを検索（仕掛品棚卸計上の仕訳項目値・貸方）・・・仕掛品棚卸高（製造間接）
  v_code_key2 := c_x107d_code_key2_stk_ind_cr;
  SELECT *            INTO g_x107d_stk_ind_cr
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = c_mas_loc_all
     AND code_key1  = c_x107d_code_key1
     AND code_key2  = v_code_key2
  ;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 汎用マスタ検索エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    g_buffer := '会社コード：'           || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスターロケーション：' || c_mas_loc_all;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'コードキー１：'         || c_x107d_code_key1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'コードキー２：'         || v_code_key2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_get_x107d;


END C_F1104Q;
/
