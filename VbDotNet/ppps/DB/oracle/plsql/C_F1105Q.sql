CREATE OR REPLACE PACKAGE GLOVIA.C_F1105Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 他勘定振替仕訳バッチ
  概要   : 他勘定振替仕訳情報を作成する。
  名前   : C_F1105Q
  履歴   :
    2014-03-19  FW)AKISADA  新規作成  V1.000
    2014-06-09  FW)AKISADA  変更      V1.001
           ME-009対応 仮払金は会計部門を経理部固定とする
    2014-07-28  FW)AKISADA  変更      V1.002
           OT_040対応 単価マスタ未存在時は異常終了する
    2014-08-05  FW)AKISADA  変更      V1.003
           OT_045対応 中間テーブル出力を行う
    2014-11-28  FW)AKISADA  変更      V1.004
           ME-041対応 購買単位、在庫単位変換修正
*******************************************************************************/

  -- 他勘定振替仕訳処理
  FUNCTION fn_f1105q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1105Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1105Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1105Q';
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
  -- 会計連携仕訳情報追加エラー
  c_messageid_E0199         CONSTANT VARCHAR2(5) := 'E0199';
  c_message_E0199           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の登録でエラーが発生しました。';
  -- マスタチェックエラー
  c_messageid_E0263         CONSTANT VARCHAR2(5) := 'E0263';
  c_message_E0263           CONSTANT VARCHAR2(100) := '会計連携処理で必要なマスタが存在しません。';
  -- 会計連携仕訳情報登録
  c_messageid_E0264         CONSTANT VARCHAR2(5) := 'E0264';
  c_message_E0264           CONSTANT VARCHAR2(100) := '会計連携中間ワーク[C_W502D]の登録でエラーが発生しました。';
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

  c_x107d_key1               CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                                   -- 汎用マスタ検索キー１

  c_x107d_key2_dr_res_pr CONSTANT VARCHAR2(3) := '039';   -- 汎用マスタ検索キー２（借方－研究費（生産））
  c_x107d_key2_dr_res_ge CONSTANT VARCHAR2(3) := '040';   -- 汎用マスタ検索キー２（借方－研究費（一般））
  c_x107d_key2_dr_rep_pr CONSTANT VARCHAR2(3) := '041';   -- 汎用マスタ検索キー２（借方－修繕費（生産））
  c_x107d_key2_dr_rep_ge CONSTANT VARCHAR2(3) := '042';   -- 汎用マスタ検索キー２（借方－修繕費（一般））
  c_x107d_key2_dr_met    CONSTANT VARCHAR2(3) := '043';   -- 汎用マスタ検索キー２（借方－建設仮勘定）
  c_x107d_key2_dr_sup_pr CONSTANT VARCHAR2(3) := '044';   -- 汎用マスタ検索キー２（借方－消耗品費(生産)）
  c_x107d_key2_dr_sup_ge CONSTANT VARCHAR2(3) := '045';   -- 汎用マスタ検索キー２（借方－消耗品費(一般)）
  c_x107d_key2_dr_exp    CONSTANT VARCHAR2(3) := '046';   -- 汎用マスタ検索キー２（借方－間接材料費）
  c_x107d_key2_dr_etc    CONSTANT VARCHAR2(3) := '047';   -- 汎用マスタ検索キー２（借方－仮払金）
  c_x107d_key2_cr        CONSTANT VARCHAR2(3) := '048';   -- 汎用マスタ検索キー２（貸方－他勘定振替高）


  c_reason_res           CONSTANT VARCHAR2(1) := '1';   -- 理由コード（研究費）
  c_reason_rep           CONSTANT VARCHAR2(1) := '2';   -- 理由コード（修繕費）
  c_reason_met           CONSTANT VARCHAR2(1) := '3';   -- 理由コード（建設仮勘定）
  c_reason_sup           CONSTANT VARCHAR2(1) := '4';   -- 理由コード（消耗品費）
  c_reason_exp           CONSTANT VARCHAR2(1) := '5';   -- 理由コード（間接材料費）
  c_reason_etc           CONSTANT VARCHAR2(1) := '6';   -- 理由コード（仮払金）

  c_product_dep          CONSTANT VARCHAR2(1) := '1';     -- 生産関連部門

  c_data_type            CONSTANT VARCHAR2(10) := 'ISSU'; -- データ種別＝ISSU（他勘定振替）

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- マスタ存在チェックカーソル
  CURSOR cur_master_check(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
  )
  IS
    SELECT zrec.ccn        -- 会社コード
         , zrec.ym         -- 年月
         , zrec.item       -- 品番
         , zrec.revision   -- 版数
      FROM ( SELECT c206.ccn                                      -- 会社コード
                  , TO_CHAR( c206.posting_date, 'YYYYMM' ) AS ym  -- 年月
                  , c206.item                                     -- 品番
                  , c206.revision                                 -- 版数
                  , NVL( f103.sum_va_cost20, 0) AS cost
               FROM c_c206d      c206                      -- <peve入出庫履歴>
                    LEFT OUTER JOIN c_f103d         f103           -- <標準原価積上情報>
                            ON c206.ccn      = f103.ccn
                           AND f103.bcr_type = 'STD'               -- 'STD'を指定
                           AND c206.item     = f103.item
                           AND c206.revision = f103.revision
                           AND f103.bcr_alt  = ' '                 -- ブランクを指定
              WHERE c206.ccn     = x_ccn
                AND c206.reason  IN ('S101','S102','S103','S104','S105','S106'
                                    ,'S201','S202','S203','S204','S205','S206')
                AND TRUNC( c206.posting_date) >= TO_DATE( x_year_month || '01', 'YYYYMMDD')
                AND TRUNC( c206.posting_date) <= LAST_DAY(TO_DATE( x_year_month || '01', 'YYYYMMDD'))
           ) zrec
     WHERE zrec.cost = 0
  ;

  -- [peve入出庫履歴] から他勘定振替を検索するカーソル
  CURSOR cur_create_w502d(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
  )
  IS
    SELECT TO_CHAR( c206.posting_date, 'YYYYMM' )
                             AS ym                -- 年月
         , c_data_type       AS data_type         -- データ種別
         , 'C_C206D'         AS source_table      -- 取得元
         , itcn.make         AS make              -- 内作
         , c206.ccn          AS ccn               -- 会社コード
         , a120.free_alpha1  AS area_budget_group -- 地区
         , c206.budget_group AS budget_group      -- 予算単位
         , c206.xfer_budget_group
                             AS xfer_budget_group -- 相手予算単位
         , c206.mas_loc      AS mas_loc           -- マスターロケーション
         , c206.location     AS location          -- ロケーション
         , c206.bin          AS bin               -- 棚
         , c206.item         AS item              -- 品目
         , c206.revision     AS revision          -- 版数
         , c206.reason       AS reason            -- 理由
         , c206.in_out_code  AS in_out_code       -- 入出庫コード
         , c206.project_cd   AS project_cd        -- プロジェクトコード
         , c206.xfer_project_cd
                             AS xfer_project_cd   -- 相手先プロジェクトコード
         , c206.rec_iss_no   AS rec_iss_no        -- 入出庫履歴
         , c206.move_tkt_num AS move_tkt_num      -- 移動チケット番号
         , c206.stock_qty    AS quantity          -- 数量
         , NVL( f103.sum_va_cost20, 0)
                             AS cost1             -- 標準原価
         , 0                 AS cost2             -- 標準原価（労務費）
         , 0                 AS cost3             -- 標準原価（間接費）
         , ROUND( ( NVL( f103.sum_va_cost20, 0) * c206.stock_qty ), 0)
                             AS currency1         -- 金額
         , 0                 AS currency2         -- 金額（労務費）
         , 0                 AS currency3         -- 金額（間接費）
      FROM c_c206d      c206            -- <peve入出庫履歴>
           LEFT OUTER JOIN c_a120d      a120      -- <区分明細マスタ>（集約部門）
                   ON a120.ccn        = c206.ccn
                  AND a120.div_no     = 'W01001'
                  AND SUBSTR(a120.div_dtl_no, 1, 2) = SUBSTR( c206.budget_group, 1, 2)
           LEFT OUTER JOIN c_f103d      f103          -- <標準原価積上情報>
                   ON c206.ccn        = f103.ccn
                  AND f103.bcr_type   = 'STD'         -- 'STD'を指定
                  AND c206.item       = f103.item
                  AND c206.revision   = f103.revision
                  AND f103.bcr_alt    = ' '           -- ブランクを指定
           LEFT OUTER JOIN item_ccn     itcn          -- <品目マスタ>
                   ON c206.ccn        = itcn.ccn
                  AND c206.item       = itcn.item
                  AND c206.revision   = itcn.revision
     WHERE c206.ccn     = x_ccn
       AND c206.reason  IN ('S101','S102','S103','S104','S105','S106'
                            ,'S201','S202','S203','S204','S205','S206')
       AND TRUNC( c206.posting_date) >= TO_DATE( x_year_month || '01', 'YYYYMMDD')
       AND TRUNC( c206.posting_date) <= LAST_DAY(TO_DATE( x_year_month || '01', 'YYYYMMDD'))
  ;


  -- [peve入出庫履歴] から他勘定振替を検索するカーソル
  CURSOR cur_material_cost(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
    )
  IS
    SELECT zsum.ym                                           -- 年月
         , zsum.sum_budget_group                             -- 予算単位
         , zsum.xfer_budget_group                            -- 相手予算単位
         , CASE NVL( x107.ap_project_cd, ' ')
             WHEN ' ' THEN zsum.project_cd
                      ELSE x107.ap_project_cd
           END AS project_cd                                 -- プロジェクトコード
         , zsum.reason_acc                                   -- 理由（勘定科目）
         , zsum.buy_amt                                      -- 実際金額計
         , NVL(uchg.attribute1, ' ')   AS dep                -- 属性1（部門種別）
         , NVL(usgs.segment_code, ' ') AS sum_segment_code   -- セグメントコード
         , NVL(usgx.segment_code, ' ') AS xfer_segment_code  -- 相手セグメントコード
      FROM ( SELECT z206.ccn                                 -- 会社コード
                  , z206.ym                                  -- 年月
                  , z206.area_budget_group
                                      AS sum_budget_group    -- 集計予算単位
                  , z206.xfer_budget_group                   -- 相手予算単位
                  , z206.reason_acc                          -- 理由（勘定科目）
                  , z206.project_cd                          -- プロジェクトコード
                  , SUM( z206.currency1
                      * CASE z206.in_out_code
                          WHEN  3 THEN  1
                          WHEN  4 THEN  1
                                  ELSE -1
                        END )           AS buy_amt           -- 受入金額(標準金額)（合計するため＋－を逆に設定）
               FROM ( SELECT w502.ccn                            -- 会社コード
                           , w502.ym                             -- 入出庫日
                           , w502.area_budget_group                                  -- マスタロケーション
                           , NVL( w502.xfer_budget_group, ' ')
                                            AS xfer_budget_group -- 相手予算単位
                           , NVL( w502.project_cd, ' ')
                                            AS project_cd        -- プロジェクトコード
                           , CASE w502.reason
                               WHEN 'S101' THEN '1'   -- 研究費
                               WHEN 'S201' THEN '1'   -- 研究費
                               WHEN 'S102' THEN '2'   -- 修繕費
                               WHEN 'S202' THEN '2'   -- 修繕費
                               WHEN 'S103' THEN '5'   -- 間接材料費
                               WHEN 'S203' THEN '5'   -- 間接材料費
                               WHEN 'S104' THEN '3'   -- 固定資産（建設仮勘定）
                               WHEN 'S204' THEN '3'   -- 固定資産（建設仮勘定）
                               WHEN 'S105' THEN '4'   -- 消耗品費
                               WHEN 'S205' THEN '4'   -- 消耗品費
                               WHEN 'S106' THEN '6'   -- その他（仮払金）
                               WHEN 'S206' THEN '6'   -- その他（仮払金）
                             END AS reason_acc                   -- 理由
                           , w502.in_out_code                    -- 入出庫コード
                           , w502.currency1                      -- 金額
                        FROM c_w502d w502
                       WHERE w502.ccn       = x_ccn
                         AND w502.ym        = x_year_month
                         AND w502.data_type = 'ISSU'
                    ) z206
              GROUP BY
                    z206.ccn
                  , z206.ym
                  , z206.area_budget_group
                  , z206.xfer_budget_group
                  , z206.reason_acc
                  , z206.project_cd
           ) zsum
           LEFT OUTER JOIN use_mst_charge_01_a        uchg          -- <賦課部門マスタ>（相手予算単位）
                   ON zsum.xfer_budget_group = uchg.code
           LEFT OUTER JOIN use_mst_segment_mapping_a  usgs          -- <賦課部門セグメント対応マスタ>（集計予算単位）
                   ON zsum.sum_budget_group = usgs.charge_code
           LEFT OUTER JOIN use_mst_segment_mapping_a  usgx          -- <賦課部門セグメント対応マスタ>（相手予算単位）
                   ON zsum.xfer_budget_group = usgx.charge_code
           LEFT OUTER JOIN ( SELECT SUBSTR( code_key2, 1, 5)
                                                      AS project_cd
                                  , characters_short1 AS ap_project_cd -- <会計プロジェクトコード>
                               FROM c_x107d
                              WHERE ccn       = x_ccn
                                AND mas_loc   = 'ALL'
                                AND code_key1 = 'PEVE_PROJECT'
                           ) x107                                   -- <汎用マスタ>
                   ON zsum.project_cd = x107.project_cd
     ORDER BY
           zsum.ym
         , zsum.sum_budget_group
         , zsum.xfer_budget_group
         , zsum.project_cd
         , zsum.reason_acc
    ;


  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer              VARCHAR2(1024);           -- 作業領域
  g_x107d_dr_res_pr     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－研究費（生産））
  g_x107d_dr_res_ge     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－研究費（一般））
  g_x107d_dr_rep_pr     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費（生産））
  g_x107d_dr_rep_ge     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費（一般））
  g_x107d_dr_met        c_x107d%ROWTYPE;          -- 汎用マスタ（借方－建設仮勘定）
  g_x107d_dr_sup_pr     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－消耗品費(生産)）
  g_x107d_dr_sup_ge     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－消耗品費(一般)）
  g_x107d_dr_exp        c_x107d%ROWTYPE;          -- 汎用マスタ（借方－間接材料費）
  g_x107d_dr_etc        c_x107d%ROWTYPE;          -- 汎用マスタ（借方－仮払金）
  g_x107d_cr            c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－他勘定振替高）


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

  -- [他勘定振替仕訳情報]を検索して、[会計連携中間ワーク]に追加
  PROCEDURE pr_create_w502d(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [会計連携中間ワーク]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_other_accounts(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

  -- [会計連携仕訳情報]追加
  PROCEDURE pr_add_w501d(
      p_w501d IN c_w501d%ROWTYPE
    );

  -- [会計連携中間ワーク]追加
  PROCEDURE pr_add_w502d(
      p_w502d IN c_w502d%ROWTYPE
    );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 材料費計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1105q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1105q_main(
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
  g_active_proc := 'fn_f1105q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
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

END fn_f1105q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して材料仕訳計上情報を作成する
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

  v_peve_month          VARCHAR2(6);              -- peve業務年月
  v_year_month          VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret                 NUMBER(3);                -- 処理結果コード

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

  -- [他勘定振替情報]を検索して、[会計連携中間ワーク]に追加
  pr_create_w502d( p_ccn, v_year_month);

  -- [会計連携中間ワーク]を検索して、[会計連携仕訳情報]に追加
  pr_other_accounts( p_ccn, v_year_month);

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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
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


  -- 汎用マスタを検索（借方－研究費（生産））
  v_code_key2 := c_x107d_key2_dr_res_pr;
  SELECT *       INTO g_x107d_dr_res_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－研究費（一般））
  v_code_key2 := c_x107d_key2_dr_res_ge;
  SELECT *       INTO g_x107d_dr_res_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費（生産））
  v_code_key2 := c_x107d_key2_dr_rep_pr;
  SELECT *       INTO g_x107d_dr_rep_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費（一般））
  v_code_key2 := c_x107d_key2_dr_rep_ge;
  SELECT *       INTO g_x107d_dr_rep_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建設仮勘定）
  v_code_key2 := c_x107d_key2_dr_met;
  SELECT *       INTO g_x107d_dr_met
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（生産））
  v_code_key2 := c_x107d_key2_dr_sup_pr;
  SELECT *       INTO g_x107d_dr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（一般））
  v_code_key2 := c_x107d_key2_dr_sup_ge;
  SELECT *       INTO g_x107d_dr_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－間接材料費）
  v_code_key2 := c_x107d_key2_dr_exp;
  SELECT *       INTO g_x107d_dr_exp
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－仮払金）
  v_code_key2 := c_x107d_key2_dr_etc;
  SELECT *       INTO g_x107d_dr_etc
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方）
  v_code_key2 := c_x107d_key2_cr;
  SELECT *       INTO g_x107d_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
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
    g_buffer := 'コードキー１：' || c_x107d_key1;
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
  v_del_count           NUMBER;                   -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_w501d';

  -- [会計連携仕訳情報]を削除
  DELETE
    FROM c_w501d
   WHERE output_type    = g_x107d_dr_res_pr.characters_short1  -- ファイル出力単位区分
     AND journal_type   = g_x107d_dr_res_pr.characters_short2  -- 仕訳パターン区分
     AND ccn            = g_x107d_dr_res_pr.characters_short4  -- 会社コード
     AND SUBSTR( journal_date, 1, 6) = p_year_month             -- 伝票日付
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
    g_buffer := 'ファイル出力単位区分：' || g_x107d_cr.characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕訳パターン区分：' || g_x107d_cr.characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '伝票日付（年月）：' || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_w501d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 他勘定仕訳作成
  概要   : [peve入出庫履歴]を読み、仕掛品他勘定振替を作成して[会計連携中間ワーク]に出力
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
    v_w502d.rec_iss_no        := rec.rec_iss_no;                           -- 入出庫履歴
    v_w502d.move_tkt_num      := rec.move_tkt_num;                         -- 移動チケット番号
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
    pr_add_w502d( v_w502d);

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
  機能   : 材料費計上仕訳作成
  概要   : 対象の会社コード、年月で材料費計上仕訳を作成する
  名前   : pr_other_accounts
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_other_accounts(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;      -- 会計連携仕訳情報
  v_input_no            NUMBER(8) := 5000001; -- 入力番号(連番)
  v_line_no             NUMBER(2);            -- 行番号
  v_line_no_dr          NUMBER(2) := 0;       -- 行番号（借方）
  v_line_no_cr          NUMBER(2) := 0;       -- 行番号（貸方）
  v_account_type        CHAR(1);              -- 貸借区分
  v_amt                 NUMBER(18,3);         -- 金額
  v_sum_amt             NUMBER(18,3) := 0;    -- 合計金額
  v_sum_budget_group    VARCHAR2(12) := NULL; -- 集計予算単位
  v_xfer_budget_group   VARCHAR2(12) := NULL; -- 相手予算単位
  v_project_cd          VARCHAR2(12) := NULL; -- プロジェクトコード
  v_sum_segment_code    VARCHAR2(12) := NULL; -- 集計セグメントコード
  v_x107d_wk            c_x107d%ROWTYPE;      -- 汎用マスタワーク
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  v_ins_count           NUMBER(10) := 0;      -- 追加件数
  v_ref_vat_amt         NUMBER(18,3);         -- 参考消費税
  v_cr_date             DATE;                 -- 作成日
  v_keiri_flg           BOOLEAN;              -- 経理部固定フラグ
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_other_accounts';

  -- 作成日
  v_cr_date := sysdate;

  -- 材料費計上仕訳を検索する
  FOR rec IN cur_material_cost (
      p_ccn
    , p_year_month
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- ループ用初期設定
    IF v_sum_budget_group IS NULL THEN
      v_sum_budget_group  := rec.sum_budget_group;
      v_xfer_budget_group := rec.xfer_budget_group;
      v_project_cd        := rec.project_cd;
      v_sum_segment_code  := rec.sum_segment_code;
    END IF;

    ----------------
    -- 貸方の編集
    ----------------
    IF   v_sum_budget_group  <> rec.sum_budget_group
      OR v_xfer_budget_group <> rec.xfer_budget_group
      OR v_project_cd        <> rec.project_cd   THEN

      -- ※ループ処理後に同じ処理の記述があるので注意すること

      -- 貸方の貸借判定
      IF v_sum_amt >= 0 THEN
        -- 貸借区分（貸方）
        v_account_type := c_credit;
        -- 貸方行番号設定
        v_line_no_cr := v_line_no_cr + 1;
        v_line_no := v_line_no_cr;
        -- 金額
        v_amt := ROUND( v_sum_amt, 0);
      ELSE
        -- 貸借区分（借方 逆仕訳）
        v_account_type := c_debit;
        -- 借方行番号設定
        v_line_no_dr := v_line_no_dr + 1;
        v_line_no := v_line_no_dr;
        -- 金額
        v_amt := ROUND( v_sum_amt, 0) * -1;
      END IF;

      -- レコードを編集
      v_w501d.create_date      := v_cr_date;                                -- 作成日
      v_w501d.output_type      := NVL( g_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( g_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( g_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( g_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                            -- 伝票日付 : 処理対象月の末日
      v_w501d.journal_note     := NVL( g_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      v_w501d.line_no          := v_line_no;                                -- 行番号 : 固定値
      v_w501d.account_type     := v_account_type;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( g_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := v_sum_budget_group;                       -- 会計部門コード : 集計予算単位
      v_w501d.detail           := NVL( g_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := NVL( g_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
      v_w501d.search_extend_1  := NVL( g_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
      v_w501d.search_extend_2  := NVL( g_x107d_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( g_x107d_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := v_sum_segment_code;                       -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( g_x107d_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( g_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( g_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_amt;                                    -- 機能通貨発生金額 : 合計金額
      v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 0固定
      v_w501d.tax_type         := NVL( g_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := NVL( g_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
      v_w501d.contract_no      := NVL( g_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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
      pr_add_w501d( v_w501d);
      -- 追加件数
      v_ins_count := v_ins_count + 1;

      -- 入力番号をカウントアップ
      v_input_no := v_input_no + 1;
      -- 行番号クリア
      v_line_no_dr := 0;
      v_line_no_cr := 0;
      -- 合計金額クリア
      v_sum_amt := 0;
      -- グルーピング情報設定
      v_sum_budget_group  := rec.sum_budget_group;
      v_xfer_budget_group := rec.xfer_budget_group;
      v_project_cd        := rec.project_cd;
      v_sum_segment_code  := rec.sum_segment_code;
    END IF;

    ----------------
    -- 借方の編集
    ----------------

    -- フラグ初期化
    v_keiri_flg := FALSE;

    -- 使用する汎用マスタを判定

    IF rec.reason_acc = c_reason_res THEN            -- 研究費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk := g_x107d_dr_res_pr;
      ELSE                                           -- 2（管理・販売・開発部門）
        v_x107d_wk := g_x107d_dr_res_ge;
      END IF;
    ELSIF rec.reason_acc = c_reason_rep THEN         -- 修繕費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk := g_x107d_dr_rep_pr;
      ELSE                                           -- 2（管理・販売・開発部門）
        v_x107d_wk := g_x107d_dr_rep_ge;
      END IF;
    ELSIF    rec.reason_acc = c_reason_met THEN      -- 建設仮勘定
      v_x107d_wk := g_x107d_dr_met;
    ELSIF rec.reason_acc = c_reason_sup THEN         -- 消耗品費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk := g_x107d_dr_sup_pr;
      ELSE                                           -- 2（管理・販売・開発部門）
        v_x107d_wk := g_x107d_dr_sup_ge;
      END IF;
    ELSIF rec.reason_acc = c_reason_exp THEN         -- 間接材料費
      v_x107d_wk := g_x107d_dr_exp;
    ELSE                                             -- 上記以外、仮払金
      v_x107d_wk := g_x107d_dr_etc;
      v_keiri_flg := TRUE;
    END IF;

    -- 借方の貸借判定
    IF rec.buy_amt >= 0 THEN
      -- 貸借区分（借方）
      v_account_type := c_debit;
      -- 借方行番号設定
      v_line_no_dr := v_line_no_dr + 1;
      v_line_no := v_line_no_dr;
      -- 金額
      v_amt := ROUND( rec.buy_amt, 0);
    ELSE
      -- 貸借区分（貸方 逆仕訳）
      v_account_type := c_credit;
      -- 貸方行番号設定
      v_line_no_cr := v_line_no_cr + 1;
      v_line_no := v_line_no_cr;
      -- 金額
      v_amt := ROUND( rec.buy_amt, 0) * -1;
    END IF;

    -- 貸方金額を加算
    v_sum_amt := v_sum_amt + rec.buy_amt;

    -- レコードを編集
    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_wk.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := v_line_no;                                -- 行番号 : 借方で連番
    v_w501d.account_type     := v_account_type;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    IF v_keiri_flg = TRUE THEN
      v_w501d.department       := NVL( v_x107d_wk.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（予算単位コード）
    ELSE
      v_w501d.department       := rec.xfer_budget_group;                    -- 会計部門コード : 相手予算単位コード
    END IF;
    v_w501d.detail           := NVL( v_x107d_wk.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    IF v_keiri_flg = TRUE THEN
      v_w501d.summary_extend_1 := NVL( v_x107d_wk.characters_short9, ' ');  -- 集計拡張コード１ : 文字９（プロジェクトコード）
      v_w501d.search_extend_1  := NVL( v_x107d_wk.characters_short10, ' '); -- 検索拡張コード１ : 文字１０（決済番号）
    ELSE
      v_w501d.summary_extend_1 := rec.project_cd;                           -- 集計拡張コード１ : プロジェクトコード
      v_w501d.search_extend_1  := NVL( v_x107d_wk.characters_short10, ' '); -- 検索拡張コード１ : ■■決済番号■■
    END IF;
    v_w501d.search_extend_2  := NVL( v_x107d_wk.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）

    v_w501d.vendor           := NVL( v_x107d_wk.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）

    IF v_keiri_flg = TRUE THEN
      v_w501d.segment_code     := NVL( v_x107d_wk.characters_short13, ' '); -- セグメントコード : 文字１３（セグメントコード）
    ELSE
      v_w501d.segment_code     := rec.xfer_segment_code;                    -- セグメントコード : 相手セグメントコード
    END IF;
    v_w501d.payee_vendor     := NVL( v_x107d_wk.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt;                                    -- 機能通貨発生金額 : 受入合計金額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_wk.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_wk.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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

    -- 間接材料の借方を追加
    pr_add_w501d( v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

  END LOOP;

  ----------------------
  -- 最後の貸方を追加
  ----------------------
  IF v_sel_count > 0 THEN

      -- 貸方の貸借判定
      IF v_sum_amt >= 0 THEN
        -- 貸借区分（貸方）
        v_account_type := c_credit;
        -- 貸方行番号設定
        v_line_no_cr := v_line_no_cr + 1;
        v_line_no := v_line_no_cr;
        -- 金額
        v_amt := ROUND( v_sum_amt, 0);
      ELSE
        -- 貸借区分（借方 逆仕訳）
        v_account_type := c_debit;
        -- 借方行番号設定
        v_line_no_dr := v_line_no_dr + 1;
        v_line_no := v_line_no_dr;
        -- 金額
        v_amt := ROUND( v_sum_amt, 0) * -1;
      END IF;

      -- レコードを編集
      v_w501d.create_date      := v_cr_date;                                -- 作成日
      v_w501d.output_type      := NVL( g_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( g_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( g_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( g_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                            -- 伝票日付 : 処理対象月の末日
      v_w501d.journal_note     := NVL( g_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      v_w501d.line_no          := v_line_no;                                -- 行番号 : 固定値
      v_w501d.account_type     := v_account_type;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( g_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := v_sum_budget_group;                       -- 会計部門コード : 集計予算単位
      v_w501d.detail           := NVL( g_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := NVL( g_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
      v_w501d.search_extend_1  := NVL( g_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
      v_w501d.search_extend_2  := NVL( g_x107d_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( g_x107d_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := v_sum_segment_code;                       -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( g_x107d_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( g_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( g_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_amt;                                    -- 機能通貨発生金額 : 合計金額
      v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 0固定
      v_w501d.tax_type         := NVL( g_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := NVL( g_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
      v_w501d.contract_no      := NVL( g_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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
      pr_add_w501d( v_w501d);
      -- 追加件数
      v_ins_count := v_ins_count + 1;

  END IF;

  -- 処理結果ログ出力
  g_buffer := '材料費計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '材料費計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_other_accounts;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [会計連携仕訳情報] を追加
  概要   : [会計連携仕訳情報] を１レコード追加する。
  名前   : pr_add_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_w501d : IN  [会計連携仕訳情報] レコード
*******************************************************************************/
PROCEDURE pr_add_w501d(
    p_w501d IN c_w501d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
  v_buffer              VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_w501d';

  -- [会計連携仕訳情報] に１レコード追加
  INSERT INTO c_w501d
    ( create_date                         -- 作成日
    , output_type                         -- ファイル出力単位区分
    , journal_type                        -- 仕訳パターン区分
    , input_no                            -- 入力番号
    , input_sys_type                      -- 入力システム区分
    , ccn                                 -- 会社コード
    , journal_date                        -- 伝票日付
    , journal_note                        -- 伝票備考
    , line_no                             -- 行番号
    , account_type                        -- 伝票明細貸借区分
    , account_code                        -- 勘定科目コード
    , department                          -- 会計部門コード
    , detail                              -- 細目コード
    , summary_extend_1                    -- 集計拡張コード１
    , search_extend_1                     -- 検索拡張コード１
    , search_extend_2                     -- 検索拡張コード２
    , search_extend_3                     -- 検索拡張コード３
    , search_extend_4                     -- 検索拡張コード４
    , search_extend_5                     -- 検索拡張コード５
    , vendor                              -- 取引先コード
    , segment_code                        -- セグメントコード
    , payee_vendor                        -- 請求支払先コード
    , currency_type                       -- 取引通貨コード
    , currency_rate                       -- 取引通貨レート
    , vat_type                            -- 消費税区分コード
    , vat_rate_type                       -- 消費税率区分
    , func_currency                       -- 機能通貨発生金額
    , tran_currency                       -- 取引通貨発生金額
    , ref_vat_amt                         -- 参考消費税金額
    , tax_type                            -- 課税区分
    , remark                              -- 文字摘要
    , contract_no                         -- 契約番号
    , output_flag                         -- ファイル出力フラグ
    , output_date                         -- ファイル出力日時
    , user_alpha1                         -- ユーザ英字１
    , user_alpha2                         -- ユーザ英字２
    , user_alpha3                         -- ユーザ英字３
    , user_num1                           -- ユーザ数字１
    , user_num2                           -- ユーザ数字２
    , user_num3                           -- ユーザ数字３
    , user_date                           -- ユーザ日付
    , user_time                           -- ユーザ時間
    , lock_date                           -- タイムスタンプ日付
    , lock_time                           -- タイムスタンプ時刻
    , insert_dtm                          -- データ登録日時
    , insert_program                      -- データ登録元プログラム
    , insert_id                           -- データ登録元リソース
    , update_dtm                          -- データ更新日時
    , update_program                      -- データ更新元プログラム
    , update_id                           -- データ更新元リソース
    )
  VALUES
    ( p_w501d.create_date                 -- 作成日
    , p_w501d.output_type                 -- ファイル出力単位区分
    , p_w501d.journal_type                -- 仕訳パターン区分
    , p_w501d.input_no                    -- 入力番号
    , p_w501d.input_sys_type              -- 入力システム区分
    , p_w501d.ccn                         -- 会社コード
    , p_w501d.journal_date                -- 伝票日付
    , p_w501d.journal_note                -- 伝票備考
    , p_w501d.line_no                     -- 行番号
    , p_w501d.account_type                -- 伝票明細貸借区分
    , p_w501d.account_code                -- 勘定科目コード
    , p_w501d.department                  -- 会計部門コード
    , p_w501d.detail                      -- 細目コード
    , p_w501d.summary_extend_1            -- 集計拡張コード１
    , NVL(p_w501d.search_extend_1, ' ')   -- 検索拡張コード１
    , NVL(p_w501d.search_extend_2, ' ')   -- 検索拡張コード２
    , NVL(p_w501d.search_extend_3, ' ')   -- 検索拡張コード３
    , NVL(p_w501d.search_extend_4, ' ')   -- 検索拡張コード４
    , NVL(p_w501d.search_extend_5, ' ')   -- 検索拡張コード５
    , p_w501d.vendor                      -- 取引先コード
    , p_w501d.segment_code                -- セグメントコード
    , p_w501d.payee_vendor                -- 請求支払先コード
    , p_w501d.currency_type               -- 取引通貨コード
    , p_w501d.currency_rate               -- 取引通貨レート
    , p_w501d.vat_type                    -- 消費税区分コード
    , p_w501d.vat_rate_type               -- 消費税率区分
    , p_w501d.func_currency               -- 機能通貨発生金額
    , p_w501d.tran_currency               -- 取引通貨発生金額
    , p_w501d.ref_vat_amt                 -- 参考消費税金額
    , p_w501d.tax_type                    -- 課税区分
    , p_w501d.remark                      -- 文字摘要
    , p_w501d.contract_no                 -- 契約番号
    , p_w501d.output_flag                 -- ファイル出力フラグ
    , p_w501d.output_date                 -- ファイル出力日時
    , p_w501d.user_alpha1                 -- ユーザ英字１
    , p_w501d.user_alpha2                 -- ユーザ英字２
    , p_w501d.user_alpha3                 -- ユーザ英字３
    , p_w501d.user_num1                   -- ユーザ数字１
    , p_w501d.user_num2                   -- ユーザ数字２
    , p_w501d.user_num3                   -- ユーザ数字３
    , p_w501d.user_date                   -- ユーザ日付
    , p_w501d.user_time                   -- ユーザ時間
    , p_w501d.lock_date                   -- タイムスタンプ日付
    , p_w501d.lock_time                   -- タイムスタンプ時刻
    , p_w501d.insert_dtm                  -- データ登録日時
    , p_w501d.insert_program              -- データ登録元プログラム
    , p_w501d.insert_id                   -- データ登録元リソース
    , p_w501d.update_dtm                  -- データ更新日時
    , p_w501d.update_program              -- データ更新元プログラム
    , p_w501d.update_id                   -- データ更新元リソース
  );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0199, c_message_E0199);
    v_buffer := 'ファイル出力単位区分：' || p_w501d.output_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '仕訳パターン区分：' || p_w501d.journal_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入力番号：' || p_w501d.input_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票日付：' || p_w501d.journal_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '行番号：' || TO_CHAR( p_w501d.line_no);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票明細貸借区分：' || p_w501d.account_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_add_w501d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [会計連携中間ワーク] を追加
  概要   : [会計連携中間ワーク] を１レコード追加する。
  名前   : pr_add_w502d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_w502d : IN  [会計連携中間ワーク] レコード
*******************************************************************************/
PROCEDURE pr_add_w502d(
    p_w502d IN c_w502d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
  v_buffer              VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_w502d';

  -- [会計連携中間ワーク] に１レコード追加
  INSERT INTO c_w502d
    ( ym                                  -- 年月
    , data_type                           -- データ種別
    , source_table                        -- 取得元
    , make                                -- 内作
    , ccn                                 -- 会社コード
    , area_budget_group                   -- 地区
    , budget_group                        -- 予算単位
    , xfer_budget_group                   -- 相手予算単位
    , mas_loc                             -- マスターロケーション
    , location                            -- ロケーション
    , bin                                 -- 棚
    , item                                -- 品目
    , revision                            -- 版数
    , reason                              -- 理由
    , in_out_code                         -- 入出庫コード
    , project_cd                          -- プロジェクトコード
    , xfer_project_cd                     -- 相手先プロジェクトコード
    , rec_iss_no                          -- 入出庫履歴
    , move_tkt_num                        -- 移動チケット番号
    , quantity                            -- 数量
    , cost1                               -- 標準原価
    , cost2                               -- 標準原価（労務費）
    , cost3                               -- 標準原価（間接費）
    , currency1                           -- 金額
    , currency2                           -- 金額（労務費）
    , currency3                           -- 金額（間接費）
    , user_alpha1                         -- ユーザ英字１
    , user_alpha2                         -- ユーザ英字２
    , user_alpha3                         -- ユーザ英字３
    , user_num1                           -- ユーザ数字１
    , user_num2                           -- ユーザ数字２
    , user_num3                           -- ユーザ数字３
    , user_date                           -- ユーザ日付
    , user_time                           -- ユーザ時間
    , lock_date                           -- タイムスタンプ日付
    , lock_time                           -- タイムスタンプ時刻
    , insert_dtm                          -- データ登録日時
    , insert_program                      -- データ登録元プログラム
    , insert_id                           -- データ登録元リソース
    , update_dtm                          -- データ更新日時
    , update_program                      -- データ更新元プログラム
    , update_id                           -- データ更新元リソース
    )
  VALUES
    ( p_w502d.ym                          -- 年月
    , p_w502d.data_type                   -- データ種別
    , p_w502d.source_table                -- 取得元
    , p_w502d.make                        -- 内作
    , p_w502d.ccn                         -- 会社コード
    , p_w502d.area_budget_group           -- 地区
    , p_w502d.budget_group                -- 予算単位
    , p_w502d.xfer_budget_group           -- 相手予算単位
    , p_w502d.mas_loc                     -- マスターロケーション
    , p_w502d.location                    -- ロケーション
    , p_w502d.bin                         -- 棚
    , p_w502d.item                        -- 品目
    , p_w502d.revision                    -- 版数
    , p_w502d.reason                      -- 理由
    , p_w502d.in_out_code                 -- 入出庫コード
    , p_w502d.project_cd                  -- プロジェクトコード
    , p_w502d.xfer_project_cd             -- 相手先プロジェクトコード
    , p_w502d.rec_iss_no                  -- 入出庫履歴
    , p_w502d.move_tkt_num                -- 移動チケット番号
    , p_w502d.quantity                    -- 数量
    , p_w502d.cost1                       -- 標準原価
    , p_w502d.cost2                       -- 標準原価（労務費）
    , p_w502d.cost3                       -- 標準原価（間接費）
    , p_w502d.currency1                   -- 金額
    , p_w502d.currency2                   -- 金額（労務費）
    , p_w502d.currency3                   -- 金額（間接費）
    , p_w502d.user_alpha1                 -- ユーザ英字１
    , p_w502d.user_alpha2                 -- ユーザ英字２
    , p_w502d.user_alpha3                 -- ユーザ英字３
    , p_w502d.user_num1                   -- ユーザ数字１
    , p_w502d.user_num2                   -- ユーザ数字２
    , p_w502d.user_num3                   -- ユーザ数字３
    , p_w502d.user_date                   -- ユーザ日付
    , p_w502d.user_time                   -- ユーザ時間
    , p_w502d.lock_date                   -- タイムスタンプ日付
    , p_w502d.lock_time                   -- タイムスタンプ時刻
    , p_w502d.insert_dtm                  -- データ登録日時
    , p_w502d.insert_program              -- データ登録元プログラム
    , p_w502d.insert_id                   -- データ登録元リソース
    , p_w502d.update_dtm                  -- データ更新日時
    , p_w502d.update_program              -- データ更新元プログラム
    , p_w502d.update_id                   -- データ更新元リソース
  );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0264, c_message_E0264);

    v_buffer := '年月：' || p_w502d.ym;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'データ種別：' || p_w502d.data_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '取得元：' || p_w502d.source_table;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '内作：' || p_w502d.make;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '会社コード：' || p_w502d.ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '地区：' || p_w502d.area_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '予算単位：' || p_w502d.budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '相手予算単位：' || p_w502d.xfer_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'マスターロケーション：' || p_w502d.mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'ロケーション：' || p_w502d.location;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '棚：' || p_w502d.bin;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '品目：' || p_w502d.item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '版数：' || p_w502d.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '理由：' || p_w502d.reason;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入出庫コード：' || TO_CHAR(p_w502d.in_out_code);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'プロジェクトコード：' || p_w502d.project_cd;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '相手先プロジェクトコード：' || p_w502d.xfer_project_cd;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入出庫履歴：' || p_w502d.rec_iss_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '移動チケット番号：' || p_w502d.move_tkt_num;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_add_w502d;

END C_F1105Q;
/
