CREATE OR REPLACE PACKAGE GLOVIA.C_E0326Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（円筒‐ホルダーパック）バッチ
  概要   : 
  名前   : C_E0326Q
  履歴   :
    2014-03-19  FW)SAKUMA     新規作成  V1.001
    2014-12-04  FW)YONEYAMA   修正      V1.002
         ・日報フォーマット変更(パックと同じ書式)に伴う修正(全体)
    2015-05-25  FW)YONEYAMA   更新      V1.003
         ・生産実績の引渡し数の設定値を[作業日報生産出荷実績情報（パック）]．出荷に修正
    2015-08-24  FW)YONEYAMA   更新      V1.004
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新       V1.005
         ・ログの出力単位を１日単位に変更
    2017-03-23  FW)AGATA     更新       V1.006
         ・材料不良の抽出時に、仕掛不良を併せて抽出する様に修正
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0326q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0326Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0326Q AS

  --------------------------
  -- グローバル定数定義
  --------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0326Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了


  -- メッセージ一覧のID番号と内容を定義
  c_messageid_E0176         CONSTANT VARCHAR2(10)  := 'E0176';  
  c_message_E0176           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0178         CONSTANT VARCHAR2(10)  := 'E0178';  
  c_message_E0178           CONSTANT VARCHAR2(100) := '設備稼働実績[C_E203D]の登録でエラーが発生しました。';
  c_messageid_E0179         CONSTANT VARCHAR2(10)  := 'E0179';  
  c_message_E0179           CONSTANT VARCHAR2(100) := '勤務時間実績[C_E204D]の登録でエラーが発生しました。';
  c_messageid_E0180         CONSTANT VARCHAR2(10)  := 'E0180';  
  c_message_E0180           CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181         CONSTANT VARCHAR2(10)  := 'E0181';  
  c_message_E0181           CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
  -- 定数

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';      -- 空値
  c_no_link                 CONSTANT VARCHAR2(1)   := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)   := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)   := '2';      -- 反映処理中
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';                          -- 汎用マスタMAS_LOC(ALL)
  c_time_code_key1          CONSTANT VARCHAR2(30)  := 'C_U272D_CY-HP_TIME_CLASS';     -- 汎用マスタ取得キー（時間小区分コード）
  c_good_code_key1          CONSTANT VARCHAR2(30)  := 'C_U273D_CY-HP_GOOD_OUT_CLASS'; -- 汎用マスタ取得キー（良品外区分コード_仕掛品）
  c_good2_code_key1         CONSTANT VARCHAR2(30)  := 'C_U257D_CY-HP_GOOD_OUT_CLASS'; -- 汎用マスタ取得キー（良品外区分コード_材料）
  c_codekey1_zone_ento      CONSTANT VARCHAR2(30)  := 'ZONE_CYLINDER';                -- 汎用マスタ取得キー（円筒）
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
  c_codekey1_tightened      CONSTANT VARCHAR2(30)  := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)   := '25';                            -- 円筒-組立-稼動実績の日報コード
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';      -- 確定締月の承認済み

  --------------------------
  -- グローバル変数定義
  --------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date                 DATE;               -- peve業務日付

  --------------------------
  -- グローバルカーソル定義
  --------------------------

  -- [作業日報ヘッダ(円筒・組立・生産、稼働）]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn             VARCHAR2
  )
  IS
    SELECT main.budget_group
    FROM (
                  SELECT budget_group FROM zv_c_u229d WHERE ccn = x_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（円筒・組立・生産）>
           UNION  SELECT budget_group FROM zv_c_u271d WHERE ccn = x_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（円筒・組立・稼働）>
         ) main
    ;
  
  -- 収支再作成する予算単位コードを検索するカーソル
  CURSOR cur_budget_group_2(
        x_ccn          VARCHAR2
      , target_min_ym  VARCHAR2
      , x_exe_ym       VARCHAR2
    )
  IS
    SELECT                              -- 収支表作成後にpeve入出庫履歴・棚卸在庫が更新された予算単位コード
        zone_budget.budget_group
      , zone_budget.zone_cd
      /* デバック用項目 */
      --, NVL( balance_data.lock_date, TO_DATE( '1901/01/01 00:00:00', 'YYYY/MM/DD HH24:MI:SS' ) ) AS balance_lock_date
      --, NVL( balance_data.lock_time, '000000') AS balance_lock_time
      --, peve_data.lock_date AS peve_lock_date
      --, peve_data.lock_time AS peve_lock_time
      --, stock_data.lock_date AS stock_lock_date
      --, stock_data.lock_time AS stock_lock_time
    FROM
      ( SELECT
            budget_group                -- 予算単位コード
          , zone_cd                     -- ゾーンコード
        FROM
          ( SELECT
                a116d.budget_group                                    -- 予算単位コード
              , a116d.zone_cd                                         -- ゾーンコード
              , a116d.effbeg_date                                     -- 有効開始日
              , MAX( a116d.effbeg_date )
                OVER ( PARTITION BY   a116d.ccn
                                    , a116d.budget_group
                                    , a116d.zone_cd
                     ) AS MAX_DATE                                    -- 有効開始日の最大
             FROM
               c_a116d  a116d          -- <ゾーン予算単位紐付マスタ>
             WHERE
                   a116d.effbeg_date         <= g_peve_date           -- 有効開始日
               AND a116d.ccn                  = x_ccn                 -- 会社コード
            )
         WHERE 
               effbeg_date = max_date
           AND zone_cd IN ( SELECT code_key2
                              FROM c_x107d
                             WHERE ccn       = x_ccn
                               AND mas_loc   = c_mas_loc_all
                               AND code_key1 = c_codekey1_zone_ento   -- 円筒ゾーンのコード
                          )
         GROUP BY
             budget_group
           , zone_cd
       ) zone_budget
      /** 締年月の前月?バッチ起動年月日の年月の棚卸在庫テーブルで予算単位毎に最も遅く更新された日付 **/
       LEFT OUTER JOIN
         (
           SELECT
               budget_group
             , lock_date
             , lock_time
           FROM
             (
               SELECT DISTINCT
                   budget_group
                 , NVL( lock_date, TO_DATE('1901/01/01','yyyy/mm/dd') ) AS lock_date
                 , CASE WHEN NVL( lock_time, c_glovia_null_string) = c_glovia_null_string
                     THEN  '000000'
                     ELSE  lock_time
                   END AS lock_time
                 , RANK()
                   OVER ( PARTITION BY
                              budget_group
                          ORDER BY
                              NVL( lock_date, TO_DATE('1901/01/01','yyyy/mm/dd') ) DESC
                            , CASE WHEN NVL( lock_time, c_glovia_null_string) = c_glovia_null_string
                                THEN  '000000'
                                ELSE  lock_time
                              END  DESC
                        ) AS num
               FROM
                 c_e212d
               WHERE
                     ccn     = x_ccn
                 AND inv_ym >= TO_CHAR( ADD_MONTHS( TO_DATE( target_min_ym, 'YYYYMM') , -1 ), 'YYYYMM' )
                 AND inv_ym <= x_exe_ym
             )
           WHERE
             num = 1
         ) stock_data
         ON
            stock_data.budget_group IN ( zone_budget. budget_group )
       /** 締年月?バッチ起動年月日の年月のpeve入出庫理履歴テーブルで予算単位毎に最も遅く更新された日付 **/
       LEFT OUTER JOIN
          (
            SELECT
                c_206d.budget_group
              , c_206d.lock_date
              , c_206d.lock_time
            FROM
              ( 
                 SELECT
                     a.budget_group
                   , a.lock_date
                   , a.lock_time
                   , RANK()
                         OVER ( PARTITION BY
                                    a.budget_group
                                ORDER BY
                                    a.lock_date DESC
                                  , a.lock_time DESC
                              ) AS num
                 FROM
                   (
                     SELECT
                         budget_group
                       , lock_date
                       , lock_time
                     FROM
                       (
                         (
                           SELECT DISTINCT
                               c206d_a.budget_group
                             , c206d_a.lock_date
                             , c206d_a.lock_time
                           FROM
                             (
                               SELECT 
                                   budget_group
                                 , NVL( lock_date, TO_DATE('1901/01/01','yyyy/mm/dd') ) AS lock_date
                                 , CASE WHEN NVL( lock_time, c_glovia_null_string) = c_glovia_null_string
                                     THEN  '000000'
                                     ELSE  lock_time
                                   END AS lock_time
                               FROM
                                 c_c206d
                               WHERE
                                     ccn = x_ccn
                                 AND posting_date >= TRUNC( TO_DATE( target_min_ym, 'YYYYMM' ) )
                                 AND posting_date  < TRUNC( ADD_MONTHS( TO_DATE( x_exe_ym, 'YYYYMM'), +1 ) )
                             ) c206d_a
                         )
                         UNION
                         (
                           SELECT DISTINCT
                               c206d_b.budget_group
                             , c206d_b.lock_date
                             , c206d_b.lock_time
                           FROM
                             (
                               SELECT
                                   xfer_budget_group AS budget_group
                                 , NVL( lock_date, TO_DATE('1901/01/01','yyyy/mm/dd') ) AS lock_date
                                 , CASE WHEN NVL( lock_time, c_glovia_null_string) = c_glovia_null_string
                                     THEN  '000000'
                                     ELSE  lock_time
                                   END AS lock_time
                               FROM
                                 c_c206d
                               WHERE
                                     xfer_ccn = x_ccn
                                 AND posting_date >= TRUNC( TO_DATE( target_min_ym, 'YYYYMM' ) )
                                 AND posting_date  < TRUNC( ADD_MONTHS( TO_DATE( x_exe_ym, 'YYYYMM'), +1 ) )
                             ) c206d_b
                         )
                       )
                   ) a
                ) c_206d
            WHERE
              c_206d.num = 1
          ) peve_data
          ON
             peve_data.budget_group IN ( zone_budget.budget_group )
       /** 締年月?バッチ起動年月日の年月の仕掛品収支表・材料収支表テーブルで予算単位毎に最も早く更新された日付 **/
       LEFT OUTER JOIN
         (
           SELECT
               target.budget_group
             , target.lock_date
             , target.lock_time
           FROM
             (
               SELECT
                   a.budget_group
                 , a.lock_date
                 , a.lock_time
                 , RANK()
                   OVER ( PARTITION BY
                              a.budget_group
                          ORDER BY
                              a.lock_date ASC
                            , a.lock_time ASC
                        ) AS num
                FROM
                  (
                    SELECT
                        budget_group
                      , user_date AS lock_date
                      , user_time AS lock_time
                    FROM
                      /** 仕掛品収支の予算単位毎で作成された日時 **/
                      (
                         SELECT DISTINCT
                             e216d.budget_group
                           , e216d.user_date
                           , e216d.user_time
                         FROM
                           c_e216d  e216d
                         WHERE
                               e216d.ccn = x_ccn
                           AND e216d.ym >= target_min_ym
                           AND e216d.ym <= x_exe_ym
                      ) 
                    
                      UNION
                    
                      /** 材料収支の予算単位毎で作成された日時 **/
                      (
                         SELECT DISTINCT
                             e217d.budget_group
                           , e217d.user_date
                           , e217d.user_time
                         FROM
                           c_e217d  e217d
                         WHERE
                               e217d.ccn = x_ccn
                           AND e217d.ym >= target_min_ym
                           AND e217d.ym <= x_exe_ym
                     )
                  ) a
              ) target
          WHERE
            target.num = 1
        ) balance_data
        ON
           balance_data.budget_group IN ( zone_budget. budget_group )
    WHERE
         /* 収支表に存在しない予算単位コードは'1901/01/01 00:00:00'として比較を行う */
         NVL( balance_data.lock_date, TO_DATE( '1901/01/01 00:00:00', 'YYYY/MM/DD HH24:MI:SS' ) ) < peve_data.lock_date
      OR NVL( balance_data.lock_date, TO_DATE( '1901/01/01 00:00:00', 'YYYY/MM/DD HH24:MI:SS' ) ) < stock_data.lock_date
      OR (
           NVL( balance_data.lock_date, TO_DATE( '1901/01/01 00:00:00', 'YYYY/MM/DD HH24:MI:SS' ) ) = peve_data.lock_date
           AND
           NVL( balance_data.lock_time, '000000') < peve_data.lock_time
         )
      OR (
           NVL( balance_data.lock_date, TO_DATE( '1901/01/01 00:00:00', 'YYYY/MM/DD HH24:MI:SS' ) ) = stock_data.lock_date
           AND
           NVL( balance_data.lock_time, '000000') < stock_data.lock_time
         )
    ORDER BY
      zone_budget.budget_group
  ;
  
  -- [汎用マスタ]から各区分コードを検索するカーソル
  CURSOR cur_c_x107d_class(
      x_ccn           VARCHAR2
    , x_mas_loc       VARCHAR2
    , x_code_key1     VARCHAR2
  )
  IS
    SELECT
        code_key2                                      -- コードキー２
      , characters_short1                              -- 文字１（転送元のテーブルID）
      , characters_short2                              -- 文字２（転送元の項目名）
      , characters_short3                              -- 文字３（小区分コード）
      , characters_short4                              -- 文字４（大区分コード）
    FROM
      c_x107d    -- <汎用マスタ>
    WHERE
           ccn                = x_ccn                  -- 会社コード
      AND  mas_loc            = x_mas_loc              -- マスタロケーション
      AND  code_key1          = x_code_key1            -- コードキー１
      AND  characters_short3 <> c_glovia_null_string   -- 文字３（小区分コード）
    ORDER BY
      code_key2 ASC
    ;

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
  -- 日報承認区分の取得カーソル
  CURSOR cur_c_x107d_class_2(
      x_ccn         VARCHAR2
    , x_mas_loc     VARCHAR2
    , x_code_key1   VARCHAR2
  )
  IS
    SELECT
        code_key2
      , characters_short1
      , characters_short2
    FROM
      c_x107d 
    WHERE
          c_x107d.ccn       = x_ccn
      AND c_x107d.mas_loc   = x_mas_loc
      AND c_x107d.code_key1 = x_code_key1
      AND NVL( c_x107d.characters_short1, c_glovia_null_string ) <> c_glovia_null_string
    ORDER BY
      code_key2
  ;
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 作業日報ヘッダ反映開始更新処理
  FUNCTION fn_regist_target12(
    p_ccn                 IN  VARCHAR2
  ) RETURN NUMBER;

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
    p_ccn                 IN  VARCHAR2
  );

  -- 設備稼働実績追加、更新処理
  PROCEDURE pr_regist_equipwork(
    p_ccn                 IN  VARCHAR2
  );

  -- 勤務時間実績追加、更新処理
  PROCEDURE pr_regist_officework(
    p_ccn                 IN  VARCHAR2
  );

  -- 生産実績追加、更新処理
  PROCEDURE pr_regist_prod(
    p_ccn                 IN  VARCHAR2
  );

  -- 不良・ロス実績（仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn                 IN  VARCHAR2
  );

  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
    p_ccn                 IN  VARCHAR2
  );

  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  );

  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
    p_ccn                 IN  VARCHAR2
  );

  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn           IN  VARCHAR2
  ) RETURN VARCHAR2;

  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  PROCEDURE pr_update_balance_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(円筒‐ホルダーパック）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0326q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0326q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名  
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN
  
  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_E0326q_main';
  
  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.005 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.005 */

  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);
  
  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 入力引数ログを出力    
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';  
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 主処理
  v_ret_code := fn_main( p_jobcode, p_execute_datetime, p_log_directory, p_ccn );
  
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

END fn_E0326q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 各作業日報テーブルを各日報正規テーブルに反映する。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN
  
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理（処理対象データが1件以上ある場合のみ後続処理を実行）
  IF( fn_regist_target12( p_ccn) > 0) THEN
    
    /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
    
    -- 日報ヘッダ追加、更新処理
    pr_regist_dailyrepo( p_ccn);
    
    -- 設備稼働実績追加、更新処理
    pr_regist_equipwork( p_ccn);
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn);
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn);
    
    -- 不良・ロス実績（仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn);
    
    -- 不良・ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn);
    
    -- 後続バッチ処理の呼び出し処理
    pr_budget_batchs( p_jobcode, p_execute_datetime, p_log_directory, p_ccn);
    
    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn);
    
  END IF;

  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  pr_update_balance_batchs( p_jobcode
                          , p_execute_datetime
                          , p_log_directory
                          , p_ccn );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

  EXCEPTION
  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : 連携フラグ = 1(連携対象)のレコードを連携フラグ = 2(反映処理中)に更新する。
  名前   : fn_regist_target12
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_regist_target12(
    p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_rec_num             NUMBER(10) := 0;          -- 処理件数
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -- 連携フラグが連携対象になっているレコードを反映処理中に更新
  UPDATE
    zv_c_u229d    -- <作業日報ヘッダ(円筒・組立・生産)>
  SET
      link_flg       = c_edit_target                               -- 連携フラグ
    , lock_date      = TRUNC( SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR( SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                              -- データ更新元プログラム
    , update_id      = c_resource_id                               -- データ更新元リソース
  WHERE
        ccn          = p_ccn                                       -- 会社コード
    AND link_flg     = c_link_target                               -- 連携フラグ
  ;

  -- ログ出力（処理件数）
  v_rec_num := v_rec_num + SQL%ROWCOUNT;
  g_buffer  := '連携フラグ更新件数(生産)　1(連携)→2(反映処理中)：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  UPDATE
    zv_c_u271d    -- <作業日報ヘッダ(円筒・組立・稼働)>
  SET
      link_flg       = c_edit_target                               -- 連携フラグ
    , lock_date      = TRUNC( SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR( SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                              -- データ更新元プログラム
    , update_id      = c_resource_id                               -- データ更新元リソース
  WHERE
        ccn          = p_ccn                                       -- 会社コード
    AND link_flg     = c_link_target                               -- 連携フラグ
  ;
  
  -- ログ出力（処理件数）
  v_rec_num := v_rec_num + SQL%ROWCOUNT;
  g_buffer  := '連携フラグ更新件数(稼働)　1(連携)→2(反映処理中)：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

  EXCEPTION
  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_target12;


/* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報承認へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報承認テーブルへ反映
  名前   : pr_regist_daily_tightened
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_daily_tightened(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql1                VARCHAR2(1000);           -- 動的SQL使用
  v_sql2                VARCHAR2(1000);           -- 動的SQL使用
  v_sql3                VARCHAR2(1000);           -- 動的SQL使用
  v_sql4                VARCHAR2(1000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_daily_tightened';
  
  v_count:= 0;
  
  DELETE
  FROM
    c_e202d  a
  WHERE EXISTS ( SELECT *
                 FROM
                   zv_c_u271d  b     -- [作業日報ヘッダ（円筒・組立・稼働）]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = b.line
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_class_2 ( p_ccn, c_mas_loc_all, c_codekey1_tightened )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.line '                 -- ラインコード
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u271d  b '        -- [作業日報ヘッダ（円筒・組立・稼働）]
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = work.line '              -- ラインコード
          || '      AND  a.prod_date       = work.prod_date '         -- 生産日
          || '      AND  a.daily_report_cd = work.daily_report_cd '   -- 日報コード
          || '      AND  a.tightened_class = work.tightened_class '   -- 承認区分
          || '    )'
          || '  WHEN MATCHED THEN'
          || '    UPDATE SET'
          || '        a.appr_cd        = work.appr_cd '                                   -- 承認者
          || '      , a.lock_date      = ''' || TRUNC(SYSDATE) || ''''                    -- タイムスタンプ日付
          || '      , a.lock_time      = ''' || TO_CHAR(SYSDATE , 'HH24MISS') || ''''     -- タイムスタンプ時刻
          || '      , a.update_dtm     = ''' || TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
          || '      , a.update_program = ''' || c_program_name  || ''''                   -- データ更新元プログラム
          || '      , a.update_id      = ''' || c_resource_id || '''';                    -- データ更新元リソース
   v_sql3 := '  WHEN NOT MATCHED THEN'
          || '    INSERT ( '
          || '        a.ccn '                     -- 会社コード
          || '      , a.budget_group '            -- 予算単位コード
          || '      , a.line '                    -- ラインコード
          || '      , a.prod_date '               -- 生産日
          || '      , a.daily_report_cd '         -- 日報コード
          || '      , a.tightened_class '         -- 承認区分
          || '      , a.appr_cd '                 -- 担当者コード
          || '      , a.lock_date '               -- タイムスタンプ日付
          || '      , a.lock_time '               -- タイムスタンプ時刻
          || '      , a.insert_dtm '              -- データ登録日時
          || '      , a.insert_program '          -- データ登録元プログラム
          || '      , a.insert_id '               -- データ登録元リソース
          || '      , a.update_dtm '              -- データ更新日時
          || '      , a.update_program '          -- データ更新元プログラム
          || '      , a.update_id '               -- データ更新元リソース
          || '    ) ';
   v_sql4 := '    VALUES ( '
          || '        work.ccn '                  -- 会社コード
          || '      , work.budget_group '         -- 予算単位コード
          || '      , work.line '                 -- ラインコード
          || '      , work.prod_date '            -- 生産日
          || '      , work.daily_report_cd '      -- 日報コード
          || '      , work.tightened_class '      -- 承認区分
          || '      , work.appr_cd '              -- 担当者コード
          || '      , '''|| TRUNC(SYSDATE) ||''''                                -- タイムスタンプ日付
          || '      , '''|| TO_CHAR(SYSDATE , 'HH24MISS') || ''''                -- タイムスタンプ時刻
          || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ登録日時
          || '      , '''|| c_program_name || ''''                               -- データ登録元プログラム
          || '      , '''|| c_resource_id || ''''                                -- データ登録元リソース
          || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
          || '      , '''|| c_program_name || ''''                               -- データ更新元プログラム
          || '      , '''|| c_resource_id || ''''                                -- データ更新元リソース
          || '    ) ';
      
      /*--debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
      --debug*/
      
      EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4;
      
      v_count:=  v_count + SQL%ROWCOUNT ;
      
    END LOOP;

  g_buffer := '日報承認[C_E202D]へ追加・更新：' || v_count || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報承認更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0282, c_message_E0282);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql4 : ' || v_sql4 );

    RAISE;

END pr_regist_daily_tightened;
/* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[日報ヘッダ]に追加、更新する。
  名前   : pr_regist_dailyrepo
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                    -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';

  -- 日報ヘッダ[C_E201D]へ追加または更新
  MERGE INTO c_e201d e201d
    USING (
      SELECT
          u229d.ccn                                      -- 会社コード
        , u229d.budget_group                             -- 予算単位コード
        , u229d.line                                     -- ラインコード
        , u229d.prod_date                                -- 生産日
        , ROUND( AVG( NVL( u274d.tact, 0) ), 2) AS tact  -- タクト(平均値）
      FROM
        zv_c_u229d  u229d      -- <作業日報ヘッダ（円筒・組立・生産）>
        INNER JOIN
          zv_c_u274d  u274d    -- <作業日報車種別生産実績情報（円筒・組立）>
          ON
                u274d.ccn          = u229d.ccn           -- 会社コード
            AND u274d.budget_group = u229d.budget_group  -- 予算単位コード
            AND u274d.line         = u229d.line          -- ラインコード
            AND u274d.prod_date    = u229d.prod_date     -- 生産日
      WHERE
             u229d.ccn       = p_ccn                     -- 会社コード
        AND  u229d.link_flg  = c_edit_target             -- 連携フラグ
      GROUP BY
          u229d.ccn                                      -- 会社コード
        , u229d.budget_group                             -- 予算単位コード
        , u229d.line                                     -- ラインコード
        , u229d.prod_date                                -- 生産日
    ) data
    ON(
          e201d.ccn          = data.ccn                  -- 会社コード
      AND e201d.budget_group = data.budget_group         -- 予算単位コード
      AND e201d.line         = data.line                 -- ラインコード
      AND e201d.prod_date    = data.prod_date            -- 生産日
    )
  WHEN MATCHED THEN
    UPDATE SET
        mach_capa      = data.tact                                    -- 設備能力
      , lock_date      = TRUNC( SYSDATE)                              -- タイムスタンプ日付
      , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS')                -- タイムスタンプ時刻
      , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')   -- データ更新日時
      , update_program = c_program_name                               -- データ更新元プログラム
      , update_id      = c_resource_id                                -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                                              -- 会社コード
      , budget_group                                     -- 予算単位コード
      , line                                             -- ラインコード
      , prod_date                                        -- 生産日
      , mach_capa                                        -- 設備能力
      , user_alpha1                                      -- ユーザ英字１
      , user_alpha2                                      -- ユーザ英字２
      , user_alpha3                                      -- ユーザ英字３
      , user_num1                                        -- ユーザ数字１
      , user_num2                                        -- ユーザ数字２
      , user_num3                                        -- ユーザ数字３
      , user_date                                        -- ユーザ日付
      , user_time                                        -- ユーザ時刻
      , lock_date                                        -- タイムスタンプ日付
      , lock_time                                        -- タイムスタンプ時刻
      , insert_dtm                                       -- データ登録日時
      , insert_program                                   -- データ登録元プログラム
      , insert_id                                        -- データ登録元リソース
      , update_dtm                                       -- データ更新日時
      , update_program                                   -- データ更新元プログラム
      , update_id                                        -- データ更新元リソース
    )
    VALUES (
        data.ccn                                         -- 会社コード
      , data.budget_group                                -- 予算単位コード
      , data.line                                        -- ラインコード
      , data.prod_date                                   -- 生産日
      , data.tact                                        -- 設備能力
      , c_glovia_null_string                             -- ユーザ英字１
      , c_glovia_null_string                             -- ユーザ英字２
      , c_glovia_null_string                             -- ユーザ英字３
      , 0                                                -- ユーザ数字１
      , 0                                                -- ユーザ数字２
      , 0                                                -- ユーザ数字３
      , NULL                                             -- ユーザ日付
      , c_glovia_null_string                             -- ユーザ時刻
      , TRUNC( SYSDATE)                                  -- タイムスタンプ日付
      , TO_CHAR( SYSDATE, 'HH24MISS')                    -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')       -- データ登録日時
      , c_program_name                                   -- データ登録元プログラム
      , c_resource_id                                    -- データ登録元リソース
      , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')       -- データ更新日時
      , c_program_name                                   -- データ更新元プログラム
      , c_resource_id                                    -- データ更新元リソース
    );
  
  -- ログ出力（処理件数）
  g_buffer  := '日報ヘッダ[C_E201D]　追加件数(更新件数)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報ヘッダ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_dailyrepo;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 設備稼働実績へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[設備稼働実績]に追加、更新する。
  名前   : pr_regist_equipwork
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_equipwork(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                           -- 退避実行中プロシジャ名
  v_sql1                    VARCHAR2(3000);                     -- 動的SQL用変数１
  v_sql2                    VARCHAR2(3000);                     -- 動的SQL用変数２
  v_sql3                    VARCHAR2(3000);                     -- 動的SQL用変数３
  v_sql4                    VARCHAR2(3000);                     -- 動的SQL用変数４
  v_sql5                    VARCHAR2(3000);                     -- 動的SQL用変数５
  v_sql6                    VARCHAR2(3000);                     -- 動的SQL用変数６
  v_rec_num                 NUMBER(10) := 0;                    -- 追加・更新件数

  v_bind_ccn                c_u271d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u271d.link_flg%type;              -- バインド変数（連携フラグ）
  v_bind_lock_date          c_e203d.lock_date%type;             -- バインド変数（タイムスタンプ日付）
  v_bind_lock_time          c_e203d.lock_time%type;             -- バインド変数（タイムスタンプ時刻）
  v_bind_insert_dtm         c_e203d.insert_dtm%type;            -- バインド変数（データ登録日時）
  v_bind_insert_program     c_e203d.insert_program%type;        -- バインド変数（データ登録元プログラム）
  v_bind_insert_id          c_e203d.insert_id%type;             -- バインド変数（データ登録元リソース）
  v_bind_update_dtm         c_e203d.update_dtm%type;            -- バインド変数（データ更新日時）
  v_bind_update_program     c_e203d.update_program%type;        -- バインド変数（データ更新元プログラム）
  v_bind_update_id          c_e203d.update_id%type;             -- バインド変数（データ更新元リソース）
  v_bind_characters_short1  c_x107d.characters_short1%type;     -- バインド変数（文字１）
  v_bind_characters_short2  c_x107d.characters_short2%type;     -- バインド変数（文字２）
  v_bind_characters_short3  c_x107d.characters_short3%type;     -- バインド変数（文字３）
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';

  -------------------
  -- SQL 削除      --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u271d
                   WHERE  zv_c_u271d.ccn          = c_e203d.ccn
                   AND    zv_c_u271d.budget_group = c_e203d.budget_group
                   AND    zv_c_u271d.line         = c_e203d.line
                   AND    zv_c_u271d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u271d.ccn          = p_ccn
                   AND    zv_c_u271d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL 追加・更新--
  -------------------
  -- [設備稼働実績]へ追加または更新
  FOR rec IN cur_c_x107d_class(
      p_ccn
    , c_mas_loc_all
    , c_time_code_key1
  )
  LOOP
  
    -- バインド変数の初期設定 --
    v_bind_ccn               := p_ccn;                          -- 会社コード
    v_bind_link_flg          := c_edit_target;                  -- 連携フラグ
    
    v_bind_lock_date         := TRUNC(SYSDATE);                 -- タイムスタンプ日付
    v_bind_lock_time         := TO_CHAR(SYSDATE , 'HH24MISS');  -- タイムスタンプ時刻
    v_bind_insert_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
    v_bind_insert_program    := c_program_name;                 -- データ登録元プログラム
    v_bind_insert_id         := c_resource_id;                  -- データ登録元リソース
    v_bind_update_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
    v_bind_update_program    := c_program_name;                 -- データ更新元プログラム
    v_bind_update_id         := c_resource_id;                  -- データ更新元リソース
    
    v_bind_characters_short1 := rec.characters_short1;          -- 転送元テーブル名
    v_bind_characters_short2 := rec.characters_short2;          -- 転送元項目名
    v_bind_characters_short3 := rec.characters_short3;          -- 文字３(小区分コード)
    
    
    -- SQL --
    v_sql1 :=' MERGE INTO c_e203d  e203d '
           ||'   USING '
           ||'     ( SELECT '
           ||'           tbl_1.ccn '                                              -- 会社コード
           ||'         , tbl_1.budget_group '                                     -- 予算単位コード
           ||'         , tbl_1.line '                                             -- ラインコード
           ||'         , tbl_1.prod_date '                                        -- 生産日
           ||'         , tbl_1.time_small_class '                                 -- 時間小区分
           ||'         , SUM( tbl_1.time_value) AS time '                         -- 時間
           ||'       FROM ';
    v_sql2 := '        ( SELECT '
           ||'               get_tbl.ccn '                                                -- 会社コード
           ||'             , get_tbl.budget_group '                                       -- 予算単位コード
           ||'             , get_tbl.line '                                               -- ラインコード
           ||'             , get_tbl.prod_date '                                          -- 生産日
           ||'             , :v_bind_pos01 AS time_small_class '                          -- 時間小区分（バインド変数１)
           ||'             , get_tbl.' || v_bind_characters_short2 || ' AS time_value '   -- 時間
           ||'           FROM '
           ||'             zv_c_u271d  u271d '                         -- <作業日報ヘッダ（円筒・組立・稼働）>
           ||'             INNER JOIN '
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u271d.ccn '                     -- 会社コード
           ||'                 AND get_tbl.budget_group = u271d.budget_group '            -- 予算単位コード
           ||'                 AND get_tbl.line         = u271d.line '                    -- ラインコード
           ||'                 AND get_tbl.prod_date    = u271d.prod_date '               -- 生産日
           ||'           WHERE '
           ||'                 u271d.ccn                = :v_bind_pos02 '                 -- 会社コード（バインド変数２)
           ||'             AND u271d.link_flg           = :v_bind_pos03 '                 -- 連携フラグ（バインド変数３)
           ||'         ) tbl_1 ';
    v_sql3 :='       GROUP BY '
           ||'           tbl_1.ccn '                                                      -- 会社コード
           ||'         , tbl_1.budget_group '                                             -- 予算単位コード
           ||'         , tbl_1.line '                                                     -- ラインコード
           ||'         , tbl_1.prod_date '                                                -- 生産日
           ||'         , tbl_1.time_small_class '                                         -- 時間小区分
           ||'     ) data '
           ||'   ON( '
           ||'         e203d.ccn                        = data.ccn '                      -- 会社コード
           ||'     AND e203d.budget_group               = data.budget_group '             -- 予算単位コード
           ||'     AND e203d.line                       = data.line '                     -- ラインコード
           ||'     AND e203d.prod_date                  = data.prod_date '                -- 生産日
           ||'     AND e203d.time_small_class           = data.time_small_class '         -- 時間小区分
           ||'   ) ';
    v_sql4 :=' WHEN MATCHED THEN '
           ||'   UPDATE SET '
           ||'       e203d.time                         = e203d.time + data.time '        -- 時間(時間小区分毎に加算)
           ||'     , e203d.lock_date                    = :v_bind_pos04 '                 -- タイムスタンプ日付    （バインド変数４）
           ||'     , e203d.lock_time                    = :v_bind_pos05 '                 -- タイムスタンプ時刻    （バインド変数５）
           ||'     , e203d.update_dtm                   = :v_bind_pos06 '                 -- データ更新日時        （バインド変数６）
           ||'     , e203d.update_program               = :v_bind_pos07 '                 -- データ更新元プログラム（バインド変数７）
           ||'     , e203d.update_id                    = :v_bind_pos08 '                 -- データ更新元リソース  （バインド変数８）
           ||'    WHERE '
           ||'      data.time IS NOT NULL ';
    v_sql5 :=' WHEN NOT MATCHED THEN '
           ||'   INSERT( '
           ||'       ccn '                                       -- 会社コード
           ||'     , budget_group '                              -- 予算単位コード
           ||'     , line '                                      -- ラインコード
           ||'     , prod_date '                                 -- 生産日
           ||'     , time_small_class '                          -- 時間小区分
           ||'     , time '                                      -- 時間
           ||'     , user_alpha1 '                               -- ユーザ英字１
           ||'     , user_alpha2 '                               -- ユーザ英字２
           ||'     , user_alpha3 '                               -- ユーザ英字３
           ||'     , user_num1 '                                 -- ユーザ数字１
           ||'     , user_num2 '                                 -- ユーザ数字２
           ||'     , user_num3 '                                 -- ユーザ数字３
           ||'     , user_date '                                 -- ユーザ日付
           ||'     , user_time '                                 -- ユーザ時間
           ||'     , lock_date '                                 -- タイムスタンプ日付
           ||'     , lock_time '                                 -- タイムスタンプ時刻
           ||'     , insert_dtm '                                -- データ登録日時
           ||'     , insert_program '                            -- データ登録元プログラム
           ||'     , insert_id '                                 -- データ登録元リソース
           ||'     , update_dtm '                                -- データ更新日時
           ||'     , update_program '                            -- データ更新元プログラム
           ||'     , update_id '                                 -- データ更新元リソース
           ||'   ) ';
    v_sql6 :='   VALUES ( '
           ||'       data.ccn '                                  -- 会社コード
           ||'     , data.budget_group '                         -- 予算単位コード
           ||'     , data.line '                                 -- ラインコード
           ||'     , data.prod_date '                            -- 生産日
           ||'     , data.time_small_class '                     -- 時間小区分
           ||'     , data.time '                                 -- 時間
           ||'     , ''' || c_glovia_null_string || ''''         -- ユーザ英字１
           ||'     , ''' || c_glovia_null_string || ''''         -- ユーザ英字２
           ||'     , ''' || c_glovia_null_string || ''''         -- ユーザ英字３
           ||'     , ' || 0                                      -- ユーザ数字１
           ||'     , ' || 0                                      -- ユーザ数字２
           ||'     , ' || 0                                      -- ユーザ数字３
           ||'     , NULL '                                      -- ユーザ日付
           ||'     , ''' || c_glovia_null_string || ''''         -- ユーザ時間
           ||'     , :v_bind_pos09 '                             -- タイムスタンプ日付    （バインド変数９）
           ||'     , :v_bind_pos10 '                             -- タイムスタンプ時刻    （バインド変数１０）
           ||'     , :v_bind_pos11 '                             -- データ登録日時        （バインド変数１１）
           ||'     , :v_bind_pos12 '                             -- データ登録元プログラム（バインド変数１２）
           ||'     , :v_bind_pos13 '                             -- データ登録元リソース  （バインド変数１３）
           ||'     , :v_bind_pos14 '                             -- データ更新日時        （バインド変数１４）
           ||'     , :v_bind_pos15 '                             -- データ更新元プログラム（バインド変数１５）
           ||'     , :v_bind_pos16 '                             -- データ更新元リソース  （バインド変数１６）
           ||'   ) '
           ||'   WHERE '
           ||'     data.time IS NOT NULL ';
     
     -- ＳＱＬ確認用
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
--     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql6 : ' || v_sql6 );
     
     
     -- 動的SQL実行
     EXECUTE IMMEDIATE v_sql1 ||v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6
       USING 
         -- v_sql2で使用
           v_bind_characters_short3               -- 時間小区分            （バインド変数１）
         , v_bind_ccn                             -- 会社コード            （バインド変数２）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数３）
         
         -- v_sql4で使用
         , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数４）
         , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数５）
         , v_bind_update_dtm                      -- データ更新日時        （バインド変数６）
         , v_bind_update_program                  -- データ更新元プログラム（バインド変数７）
         , v_bind_update_id                       -- データ更新元リソース  （バインド変数８）
         
         -- v_sql6で使用
         , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数９）
         , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数１０）
         , v_bind_insert_dtm                      -- データ登録日時        （バインド変数１１）
         , v_bind_insert_program                  -- データ登録元プログラム（バインド変数１２）
         , v_bind_insert_id                       -- データ登録元リソース  （バインド変数１３）
         , v_bind_update_dtm                      -- データ更新日時        （バインド変数１４）
         , v_bind_update_program                  -- データ更新元プログラム（バインド変数１５）
         , v_bind_update_id                       -- データ更新元リソース  （バインド変数１６）
       ;
    
     -- 追加・更新件数をカウント
     v_rec_num := v_rec_num + SQL%ROWCOUNT;

  END LOOP;
  
  -- ログ出力（処理件数）
  g_buffer := '設備稼働実績[C_E203D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);
    g_buffer := 'エラーレコード：' || TO_CHAR( v_rec_num) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元テーブル名：' || v_bind_characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元項目名：' || v_bind_characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '小時間区分：' || v_bind_characters_short3;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    RAISE;

END pr_regist_equipwork;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 勤務時間実績[C_E204D]へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[勤務時間実績]に追加、更新する。
  名前   : pr_regist_officework
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_officework(
    p_ccn        IN  VARCHAR2
  )
IS
  v_save_active_proc       CHAR(30);                                -- 退避実行中プロシジャ名
  v_rec_num                NUMBER(10);                              -- 追加・更新件数
BEGIN
  
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_officework';
  
  -- 勤務時間実績[C_E204D]へ追加または更新
  MERGE INTO
    c_e204d  e204d
    USING (
      SELECT
          u272d.ccn                                                 -- 会社コード
        , u272d.budget_group                                        -- 予算単位コード
        , u272d.line                                                -- ラインコード
        , u272d.prod_date                                           -- 生産日
        , SUM( u272d.total_mov_time01) AS total_mov_time01          -- 総可動時間01（分）
        , SUM( u272d.total_mov_time02) AS total_mov_time02          -- 総可動時間02（分）
        , SUM( u272d.total_mov_time03) AS total_mov_time03          -- 総可動時間03（分）
        , SUM( u272d.total_mov_time04) AS total_mov_time04          -- 総可動時間04（分）
        , SUM( u272d.total_mov_time05) AS total_mov_time05          -- 総可動時間05（分）
      FROM
        zv_c_u271d  u271d        -- <作業日報ヘッダ（円筒・組立・稼働）>
          INNER JOIN
            zv_c_u272d  u272d    -- <作業日報勤務別実績情報(円筒・組立)>
          ON  
                u272d.ccn          = u271d.ccn                      -- 会社コード
            AND u272d.budget_group = u271d.budget_group             -- 予算単位コード
            AND u272d.line         = u271d.line                     -- ラインコード
            AND u272d.prod_date    = u271d.prod_date                -- 生産日
      WHERE
            u271d.ccn              = p_ccn                          -- 会社コード
        AND u271d.link_flg         = c_edit_target                  -- 連携フラグ
      GROUP BY
          u272d.ccn                                                 -- 会社コード
        , u272d.budget_group                                        -- 予算単位コード
        , u272d.line                                                -- ラインコード
        , u272d.prod_date                                           -- 生産日
    ) data
    ON (
          e204d.ccn          = data.ccn                             -- 会社コード
      AND e204d.budget_group = data.budget_group                    -- 予算単位コード
      AND e204d.line         = data.line                            -- ラインコード
      AND e204d.prod_date    = data.prod_date                       -- 生産日
    )
  WHEN MATCHED THEN
    UPDATE SET
        e204d.time           =   data.total_mov_time01              -- 勤務時間合計：総可動時間01（分）?総可動時間01（分）の合計
                               + data.total_mov_time02
                               + data.total_mov_time03
                               + data.total_mov_time04
                               + data.total_mov_time05
      , e204d.lock_date      = TRUNC( SYSDATE)                      -- タイムスタンプ日付
      , e204d.lock_time      = TO_CHAR( SYSDATE , 'HH24MISS')       -- タイムスタンプ時刻
      , e204d.update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
      , e204d.update_program = c_program_name                       -- データ更新元プログラム
      , e204d.update_id      = c_resource_id                        -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                                                         -- 会社コード
      , budget_group                                                -- 予算単位コード
      , line                                                        -- ラインコード
      , prod_date                                                   -- 生産日
      , time                                                        -- 時間
      , user_alpha1                                                 -- ユーザ英字１
      , user_alpha2                                                 -- ユーザ英字２
      , user_alpha3                                                 -- ユーザ英字３
      , user_num1                                                   -- ユーザ数字１
      , user_num2                                                   -- ユーザ数字２
      , user_num3                                                   -- ユーザ数字３
      , user_date                                                   -- ユーザ日付
      , user_time                                                   -- ユーザ時刻
      , lock_date                                                   -- タイムスタンプ日付
      , lock_time                                                   -- タイムスタンプ時刻
      , insert_dtm                                                  -- データ登録日時
      , insert_program                                              -- データ登録元プログラム
      , insert_id                                                   -- データ登録元リソース
      , update_dtm                                                  -- データ更新日時
      , update_program                                              -- データ更新元プログラム
      , update_id                                                   -- データ更新元リソース
    )
    VALUES (
        data.ccn                                                    -- 会社コード
      , data.budget_group                                           -- 予算単位コード
      , data.line                                                   -- ラインコード
      , data.prod_date                                              -- 生産日
      ,   data.total_mov_time01                                     -- 時間：総可動時間01（分）?総可動時間01（分）の合計
        + data.total_mov_time02
        + data.total_mov_time03
        + data.total_mov_time04
        + data.total_mov_time05
      , c_glovia_null_string                                        -- ユーザ英字１
      , c_glovia_null_string                                        -- ユーザ英字２
      , c_glovia_null_string                                        -- ユーザ英字３
      , 0                                                           -- ユーザ数字１
      , 0                                                           -- ユーザ数字２
      , 0                                                           -- ユーザ数字３
      , NULL                                                        -- ユーザ日付
      , c_glovia_null_string                                        -- ユーザ時刻
      , TRUNC( SYSDATE)                                             -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS')                              -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                 -- データ登録日時
      , c_program_name                                              -- データ登録元プログラム
      , c_resource_id                                               -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                 -- データ更新日時
      , c_program_name                                              -- データ更新元プログラム
      , c_resource_id                                               -- データ更新元リソース
    );
  
  -- ログ出力（処理件数）
  v_rec_num := SQL%ROWCOUNT;
  g_buffer  := '勤務時間実績[C_E204D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 勤務時間実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0179, c_message_E0179);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_officework;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産実績[C_E205D]へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[生産実績]に追加、更新する。
  名前   : pr_regist_prod
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_prod(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc       CHAR(30);                   -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL 削除      --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u271d
                   WHERE  zv_c_u271d.ccn          = c_e205d.ccn
                   AND    zv_c_u271d.budget_group = c_e205d.budget_group
                   AND    zv_c_u271d.line         = c_e205d.line
                   AND    zv_c_u271d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u271d.ccn          = p_ccn
                   AND    zv_c_u271d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL 追加・更新--
  -------------------
  -- [生産実績]の追加・更新処理
  MERGE INTO c_e205d  e205d
    USING(
      SELECT
          u273d.ccn                                                 -- 会社コード
        , u273d.budget_group                                        -- 予算単位コード
        , u273d.line                                                -- ラインコード
        , u273d.prod_date                                           -- 生産日
        , u273d.item                                                -- 品目
        , u273d.revision                                            -- 版数
        , NVL( u273d.cus_buy_loc, c_glovia_null_string) AS cus_buy_loc          -- 顧客品目番号
        , NVL( u273d.cus_rev, c_glovia_null_string)     AS cus_rev              -- 顧客品目版数
        , u273d.issue_num                     AS type_memo          -- 通称（号口品番）
        ,   SUM( NVL( u273d.discharge_test, 0) )
          - SUM( NVL( u273d.defective, 0) )   AS good_qty           -- 良品生産数（放電検査 - 不良）
        /* 2015-05-25  FW)YONEYAMA  update-start  V1.003 */
        --,   SUM( NVL( u273d.shipping, 0) )
        --  + SUM( NVL( u273d.captive_use, 0) ) AS delivery_qty
        ,   SUM( NVL( u273d.shipping, 0) )    AS delivery_qty       -- 引渡し数（出荷）
        /* 2015-05-25  FW)YONEYAMA  update-end    V1.003 */
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
        , SUM( NVL( u273d.captive_use, 0))    AS trans_qty          -- 振替数
        , NVL( tact_data.tact, 0)             AS tact               -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
      FROM
        zv_c_u271d  u271d      -- <作業日報ヘッダ（円筒・組立・稼働）>
        INNER JOIN
          zv_c_u273d  u273d    -- <作業日報生産出荷実績情報（円筒・組立）>
        ON  
              u273d.ccn          = u271d.ccn                        -- 会社コード
          AND u273d.budget_group = u271d.budget_group               -- 予算単位コード
          AND u273d.line         = u271d.line                       -- ラインコード
          AND u273d.prod_date    = u271d.prod_date                  -- 生産日
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
        LEFT OUTER JOIN
          ( SELECT DISTINCT
               u274d.ccn                                         -- 会社コード
             , u274d.budget_group                                -- 予算単位コード
             , u274d.line                                        -- ラインコード
             , u274d.prod_date                                   -- 生産日
             , u274d.car                                         -- 車種
             , u274d.item                                        -- 品番
             , u274d.revision                                    -- 版数
             , u274d.tact                                        -- タクト（秒/台）
            FROM
              zv_c_u274d  u274d      -- <作業日報車種別生産実績情報（円筒・組立）>
              INNER JOIN
                zv_c_u271d  head     -- <作業日報ヘッダ（円筒・組立・稼働）>
                ON
                     head.ccn          = u274d.ccn               -- 会社コード
                AND  head.budget_group = u274d.budget_group      -- 予算単位コード
                AND  head.line         = u274d.line              -- ラインコード
                AND  head.prod_date    = u274d.prod_date         -- 生産日
            WHERE
                  head.ccn      = p_ccn
              AND head.link_flg = c_edit_target
        ) tact_data
          ON
               tact_data.ccn          = u273d.ccn                -- 会社コード
          AND  tact_data.budget_group = u273d.budget_group       -- 予算単位コード
          AND  tact_data.line         = u273d.line               -- ラインコード
          AND  tact_data.prod_date    = u273d.prod_date          -- 生産日
          AND  tact_data.car          = u273d.issue_num          -- 車種
          AND  tact_data.item         = u273d.item               -- 品目
          AND  tact_data.revision     = u273d.revision           -- 版数
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
      WHERE
            u271d.ccn            = p_ccn                            -- 会社コード
        AND u271d.link_flg       = c_edit_target                    -- 連携フラグ
      GROUP BY
          u273d.ccn                                                 -- 会社コード
        , u273d.budget_group                                        -- 予算単位コード
        , u273d.line                                                -- ラインコード
        , u273d.prod_date                                           -- 生産日
        , u273d.item                                                -- 品目
        , u273d.revision                                            -- 版数
        , NVL( u273d.cus_buy_loc, c_glovia_null_string)             -- 顧客品目番号
        , NVL( u273d.cus_rev, c_glovia_null_string)                 -- 顧客品目版数
        , u273d.issue_num                                           -- 通称（号口品番）
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
        , NVL( tact_data.tact, 0)                                   -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
    ) data
    ON ( 
          e205d.ccn              = data.ccn                         -- 会社コード
      AND e205d.budget_group     = data.budget_group                -- 予算単位コード
      AND e205d.line             = data.line                        -- ラインコード
      AND e205d.prod_date        = data.prod_date                   -- 生産日
      AND e205d.item             = data.item                        -- 品目
      AND e205d.revision         = data.revision                    -- 版数
      AND e205d.cus_buy_loc      = data.cus_buy_loc                 -- 顧客品目番号
      AND e205d.cus_rev          = data.cus_rev                     -- 顧客品目版数
      AND e205d.car              = data.type_memo                   -- 車種（通称（号口品番））
    )
  WHEN MATCHED THEN
    UPDATE SET
        e205d.good_qty           = data.good_qty                    -- 良品生産数
      , e205d.delivery_qty       = data.delivery_qty                -- 引渡し数
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
      , e205d.trans_qty          = data.trans_qty                   -- 振替数
      , e205d.tact               = data.tact                        -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
      , e205d.lock_date          = TRUNC( SYSDATE )                 -- タイムスタンプ日付
      , e205d.lock_time          = TO_CHAR( SYSDATE , 'HH24MISS' )  -- タイムスタンプ時刻
      , e205d.update_dtm         = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ登録日時
      , e205d.update_program     = c_program_name                   -- データ登録元プログラム
      , e205d.update_id          = c_resource_id                    -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT(
        ccn                                            -- 会社コード
      , budget_group                                   -- 予算単位コード
      , line                                           -- ラインコード
      , prod_date                                      -- 生産日
      , item                                           -- 品目
      , revision                                       -- 版数
      , cus_buy_loc                                    -- 顧客品目番号
      , cus_rev                                        -- 顧客品目版数
      , car                                            -- 車種
      , bind_qty                                       -- 拘束数
      , type_memo                                      -- 通称
      , good_qty                                       -- 良品生産数
      , delivery_qty                                   -- 引渡し数
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
      , trans_qty                                      -- 振替数
      , tact                                           -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
      , user_alpha1                                    -- ユーザ英字１
      , user_alpha2                                    -- ユーザ英字２
      , user_alpha3                                    -- ユーザ英字３
      , user_num1                                      -- ユーザ数字１
      , user_num2                                      -- ユーザ数字２
      , user_num3                                      -- ユーザ数字３
      , user_date                                      -- ユーザ日付
      , user_time                                      -- ユーザ時間
      , lock_date                                      -- タイムスタンプ日付
      , lock_time                                      -- タイムスタンプ時刻
      , insert_dtm                                     -- データ登録日時
      , insert_program                                 -- データ登録元プログラム
      , insert_id                                      -- データ登録元リソース
      , update_dtm                                     -- データ更新日時
      , update_program                                 -- データ更新元プログラム
      , update_id                                      -- データ更新元リソース
    ) 
    VALUES (
        data.ccn                                       -- 会社コード
      , data.budget_group                              -- 予算単位コード
      , data.line                                      -- ラインコード
      , data.prod_date                                 -- 生産日
      , data.item                                      -- 品目
      , data.revision                                  -- 版数
      , data.cus_buy_loc                               -- 顧客品目番号
      , data.cus_rev                                   -- 顧客品目版数
      , data.type_memo                                 -- 車種（通称の号口品番）
      , 0                                              -- 拘束数
      , data.type_memo                                 -- 通称
      , data.good_qty                                  -- 良品生産数
      , data.delivery_qty                              -- 引渡し数
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.004 */
      , data.trans_qty                                 -- 振替数
      , data.tact                                      -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.004 */
      , c_glovia_null_string                           -- ユーザ英字１
      , c_glovia_null_string                           -- ユーザ英字２
      , c_glovia_null_string                           -- ユーザ英字３
      , 0                                              -- ユーザ数字１
      , 0                                              -- ユーザ数字２
      , 0                                              -- ユーザ数字３
      , NULL                                           -- ユーザ日付
      , c_glovia_null_string                           -- ユーザ時間
      , TRUNC( SYSDATE )                               -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS' )                -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ登録日時
      , c_program_name                                 -- データ登録元プログラム
      , c_resource_id                                  -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ更新日時
      , c_program_name                                 -- データ更新元プログラム
      , c_resource_id                                  -- データ更新元リソース
    )
  ;

  -- ログ出力（処理件数）
  g_buffer  := '生産実績[C_E205D]　追加件数(更新件数)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_prod;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新(仕掛品)
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_proc_item
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                           -- 退避実行中プロシジャ名
  v_sql1                    VARCHAR2(3000);                     -- 動的SQL用変数１
  v_sql2                    VARCHAR2(3000);                     -- 動的SQL用変数２
  v_sql3                    VARCHAR2(3000);                     -- 動的SQL用変数３
  v_sql4                    VARCHAR2(3000);                     -- 動的SQL用変数４
  v_sql5                    VARCHAR2(3000);                     -- 動的SQL用変数５
  v_sql6                    VARCHAR2(3000);                     -- 動的SQL用変数６
  v_rec_num                 NUMBER(10) := 0;                    -- 追加・更新件数

  v_bind_ccn                c_u271d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u271d.link_flg%type;              -- バインド変数（連携フラグ）
  v_bind_lock_date          c_e206d.lock_date%type;             -- バインド変数（タイムスタンプ日付）
  v_bind_lock_time          c_e206d.lock_time%type;             -- バインド変数（タイムスタンプ時刻）
  v_bind_insert_dtm         c_e206d.insert_dtm%type;            -- バインド変数（データ登録日時）
  v_bind_insert_program     c_e206d.insert_program%type;        -- バインド変数（データ登録元プログラム）
  v_bind_insert_id          c_e206d.insert_id%type;             -- バインド変数（データ登録元リソース）
  v_bind_update_dtm         c_e206d.update_dtm%type;            -- バインド変数（データ更新日時）
  v_bind_update_program     c_e206d.update_program%type;        -- バインド変数（データ更新元プログラム）
  v_bind_update_id          c_e206d.update_id%type;             -- バインド変数（データ更新元リソース）
  v_bind_characters_short1  c_x107d.characters_short1%type;     -- バインド変数（文字１）
  v_bind_characters_short2  c_x107d.characters_short2%type;     -- バインド変数（文字２）
  v_bind_characters_short3  c_x107d.characters_short3%type;     -- バインド変数（文字３）
  v_bind_characters_short4  c_x107d.characters_short4%type;     -- バインド変数（文字４）
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL 削除      --       -- ここで仕掛、材料分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM (
                                 SELECT ccn, budget_group, line, prod_date FROM zv_c_u229d WHERE ccn = p_ccn AND link_flg = c_edit_target  -- < 作業日報ヘッダ（円筒・組立・生産）>
                          UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u271d WHERE ccn = p_ccn AND link_flg = c_edit_target  -- < 作業日報ヘッダ（円筒・組立・稼働）>
                        ) main
                   WHERE  main.ccn          = c_e206d.ccn
                   AND    main.budget_group = c_e206d.budget_group
                   AND    main.line         = c_e206d.line
                   AND    main.prod_date    = c_e206d.prod_date
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL 追加・更新--
  -------------------
  -- [不良ロス実績]へ追加または更新
  FOR rec IN cur_c_x107d_class(
      p_ccn
    , c_mas_loc_all
    , c_good_code_key1
  )
  LOOP
    
    -- バインド変数の初期設定 --
    v_bind_ccn               := p_ccn;                          -- 会社コード
    v_bind_link_flg          := c_edit_target;                  -- 連携フラグ
    
    v_bind_lock_date         := TRUNC(SYSDATE);                 -- タイムスタンプ日付
    v_bind_lock_time         := TO_CHAR(SYSDATE , 'HH24MISS');  -- タイムスタンプ時刻
    v_bind_insert_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
    v_bind_insert_program    := c_program_name;                 -- データ登録元プログラム
    v_bind_insert_id         := c_resource_id;                  -- データ登録元リソース
    v_bind_update_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
    v_bind_update_program    := c_program_name;                 -- データ更新元プログラム
    v_bind_update_id         := c_resource_id;                  -- データ更新元リソース
    
    v_bind_characters_short1 := rec.characters_short1;          -- 転送元テーブル名
    v_bind_characters_short2 := rec.characters_short2;          -- 転送元項目名
    v_bind_characters_short3 := rec.characters_short3;          -- 文字３(小区分コード)
    v_bind_characters_short4 := rec.characters_short4;          -- 文字３(大区分コード)
    
    -- SQL --
    v_sql1 :=' MERGE INTO c_e206d  e206d '
           ||'   USING '
           ||'     ( SELECT '
           ||'           tbl_1.ccn '                                                       -- 会社コード
           ||'         , tbl_1.budget_group '                                              -- 予算単位コード
           ||'         , tbl_1.line '                                                      -- ラインコード
           ||'         , tbl_1.prod_date '                                                 -- 生産日
           ||'         , tbl_1.item '                                                      -- 品目
           ||'         , tbl_1.revision '                                                  -- 版数
           ||'         , tbl_1.cus_buy_loc '                                               -- 顧客品目番号
           ||'         , tbl_1.cus_rev '                                                   -- 顧客品目版数
           ||'         , tbl_1.issue_num '                                                 -- 車種（号口品番）
           ||'         , tbl_1.good_out_small_class '                                      -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                      -- 良品外大区分
           ||'         , SUM( NVL( tbl_1.loss_value, 0 ) ) AS loss_defect_qty '                       -- 不良ロス数
           ||'       FROM ';
    v_sql2 := '        ( SELECT '
           ||'               get_tbl.ccn '                                                 -- 会社コード
           ||'             , get_tbl.budget_group '                                        -- 予算単位コード
           ||'             , get_tbl.line '                                                -- ラインコード
           ||'             , get_tbl.prod_date '                                           -- 生産日
           ||'             , get_tbl.item '                                                -- 品目
           ||'             , get_tbl.revision '                                            -- 版数
           ||'             , NVL( get_tbl.cus_buy_loc,''' || c_glovia_null_string || ''') AS cus_buy_loc  '         -- 顧客品目番号
           ||'             , NVL( get_tbl.cus_rev,''' || c_glovia_null_string || ''')     AS cus_rev      '         -- 顧客品目版数
           ||'             , get_tbl.issue_num '                                           -- 車種（号口品番）
           ||'             , :v_bind_pos01 AS good_out_small_class '                       -- 良品外小区分（バインド変数１)
           ||'             , :v_bind_pos02 AS good_out_large_class '                       -- 良品外大区分（バインド変数２)
           ||'             , get_tbl.' || v_bind_characters_short2 || ' AS loss_value '    -- 不良ロス数
           ||'           FROM ( '
           ||'                         SELECT ccn, budget_group, line, prod_date FROM zv_c_u229d WHERE ccn = :v_bind_pos3_1 AND link_flg = :v_bind_pos3_2 '  -- <作業日報ヘッダ（円筒・組立・生産）>
           ||'                  UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u271d WHERE ccn = :v_bind_pos4_1 AND link_flg = :v_bind_pos4_2 '  -- <作業日報ヘッダ（円筒・組立・稼働）>
           ||'                ) u271d '
           ||'             INNER JOIN '
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u271d.ccn '                      -- 会社コード
           ||'                 AND get_tbl.budget_group = u271d.budget_group '             -- 予算単位コード
           ||'                 AND get_tbl.line         = u271d.line '                     -- ラインコード
           ||'                 AND get_tbl.prod_date    = u271d.prod_date '                -- 生産日
           ||'         ) tbl_1 ';
    v_sql3 :='       GROUP BY '
           ||'           tbl_1.ccn '                                                       -- 会社コード
           ||'         , tbl_1.budget_group '                                              -- 予算単位コード
           ||'         , tbl_1.line '                                                      -- ラインコード
           ||'         , tbl_1.prod_date '                                                 -- 生産日
           ||'         , tbl_1.item '                                                      -- 品目
           ||'         , tbl_1.revision '                                                  -- 版数
           ||'         , tbl_1.cus_buy_loc '                                               -- 顧客品目番号
           ||'         , tbl_1.cus_rev '                                                   -- 顧客品目版数
           ||'         , tbl_1.issue_num '                                                 -- 車種（号口品番）
           ||'         , tbl_1.good_out_small_class '                                      -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                      -- 良品外大区分
           ||'     ) data '
           ||'   ON( '
           ||'         e206d.ccn                        = data.ccn '                       -- 会社コード
           ||'     AND e206d.budget_group               = data.budget_group '              -- 予算単位コード
           ||'     AND e206d.line                       = data.line '                      -- ラインコード
           ||'     AND e206d.prod_date                  = data.prod_date '                 -- 生産日
           ||'     AND e206d.item                       = data.item '                      -- 品目
           ||'     AND e206d.revision                   = data.revision '                  -- 版数
           ||'     AND e206d.cus_buy_loc                = data.cus_buy_loc '               -- 顧客品目番号
           ||'     AND e206d.cus_rev                    = data.cus_rev '                   -- 顧客品目版数
           ||'     AND e206d.car                        = data.issue_num '                 -- 車種（号口品番）
           ||'     AND e206d.good_out_small_class       = data.good_out_small_class '      -- 良品外小区分
           ||'   ) ';
    v_sql4 :=' WHEN MATCHED THEN '
           ||'   UPDATE SET '
           ||'       e206d.loss_defect_qty              = e206d.loss_defect_qty + data.loss_defect_qty '           -- 不良ロス数
           ||'     , e206d.lock_date                    = :v_bind_pos05 '                  -- タイムスタンプ日付    （バインド変数５）
           ||'     , e206d.lock_time                    = :v_bind_pos06 '                  -- タイムスタンプ時刻    （バインド変数６）
           ||'     , e206d.update_dtm                   = :v_bind_pos07 '                  -- データ更新日時        （バインド変数７）
           ||'     , e206d.update_program               = :v_bind_pos08 '                  -- データ更新元プログラム（バインド変数８）
           ||'     , e206d.update_id                    = :v_bind_pos09 '                  -- データ更新元リソース  （バインド変数９）
             ;
    v_sql5 :=' WHEN NOT MATCHED THEN '
           ||'   INSERT( '
           ||'       ccn '                                -- 会社コード
           ||'     , budget_group '                       -- 予算単位コード
           ||'     , line '                               -- ラインコード
           ||'     , prod_date '                          -- 生産日
           ||'     , item '                               -- 品目
           ||'     , revision '                           -- 版数
           ||'     , cus_buy_loc '                        -- 顧客品目番号
           ||'     , cus_rev '                            -- 顧客品目版数
           ||'     , car '                                -- 車種
           ||'     , bind_qty '                           -- 拘束数
           ||'     , total_key01 '                        -- 集計キー01
           ||'     , total_key02 '                        -- 集計キー02
           ||'     , total_key03 '                        -- 集計キー03
           ||'     , good_out_small_class '               -- 良品外小区分
           ||'     , good_out_large_class '               -- 良品外大区分
           ||'     , loss_defect_qty '                    -- 不良ロス数
           ||'     , total_class01 '                      -- 集計区分01
           ||'     , total_class02 '                      -- 集計区分02
           ||'     , total_class03 '                      -- 集計区分03
           ||'     , user_alpha1 '                        -- ユーザ英字１
           ||'     , user_alpha2 '                        -- ユーザ英字２
           ||'     , user_alpha3 '                        -- ユーザ英字３
           ||'     , user_num1 '                          -- ユーザ数字１
           ||'     , user_num2 '                          -- ユーザ数字２
           ||'     , user_num3 '                          -- ユーザ数字３
           ||'     , user_date '                          -- ユーザ日付
           ||'     , user_time '                          -- ユーザ時間
           ||'     , lock_date '                          -- タイムスタンプ日付
           ||'     , lock_time '                          -- タイムスタンプ時刻
           ||'     , insert_dtm '                         -- データ登録日時
           ||'     , insert_program '                     -- データ登録元プログラム
           ||'     , insert_id '                          -- データ登録元リソース
           ||'     , update_dtm '                         -- データ更新日時
           ||'     , update_program '                     -- データ更新元プログラム
           ||'     , update_id '                          -- データ更新元リソース
           ||'   ) ';
    v_sql6 :='   VALUES ( '
           ||'       data.ccn '                           -- 会社コード
           ||'     , data.budget_group '                  -- 予算単位コード
           ||'     , data.line '                          -- ラインコード
           ||'     , data.prod_date '                     -- 生産日
           ||'     , data.item '                          -- 品目
           ||'     , data.revision '                      -- 版数
           ||'     , data.cus_buy_loc '                   -- 顧客品目番号
           ||'     , data.cus_rev '                       -- 顧客品目版数
           ||'     , data.issue_num '                     -- 車種（号口品番）
           ||'     , '   || 0                             -- 拘束数
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー01
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー02
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー03
           ||'     , data.good_out_small_class '          -- 良品外小区分
           ||'     , data.good_out_large_class '          -- 良品外大区分
           ||'     , data.loss_defect_qty '               -- 不良ロス数
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分01
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分02
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分03
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字１
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字２
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字３
           ||'     , '   || 0                             -- ユーザ数字１
           ||'     , '   || 0                             -- ユーザ数字２
           ||'     , '   || 0                             -- ユーザ数字３
           ||'     , NULL '                               -- ユーザ日付
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ時間
           ||'     , :v_bind_pos10 '                      -- タイムスタンプ日付    （バインド変数１０）
           ||'     , :v_bind_pos11 '                      -- タイムスタンプ時刻    （バインド変数１１）
           ||'     , :v_bind_pos12 '                      -- データ登録日時        （バインド変数１２）
           ||'     , :v_bind_pos13 '                      -- データ登録元プログラム（バインド変数１３）
           ||'     , :v_bind_pos14 '                      -- データ登録元リソース  （バインド変数１４）
           ||'     , :v_bind_pos15 '                      -- データ更新日時        （バインド変数１５）
           ||'     , :v_bind_pos16 '                      -- データ更新元プログラム（バインド変数１６）
           ||'     , :v_bind_pos17 '                      -- データ更新元リソース  （バインド変数１７）
           ||'   ) '
           ||'   WHERE '
           ||'     data.loss_defect_qty IS NOT NULL ';
    
    -- ＳＱＬ確認用
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql6 : ' || v_sql6 );
    
    -- 動的SQL実行
    EXECUTE IMMEDIATE v_sql1 ||v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6
      USING 
        -- v_sql2で使用
          v_bind_characters_short3               -- 良品外小区分          （バインド変数１）
        , v_bind_characters_short4               -- 良品外大区分          （バインド変数２）
        , v_bind_ccn                             -- 会社コード            （バインド変数３_１）
        , v_bind_link_flg                        -- 連携フラグ            （バインド変数３_２）
        , v_bind_ccn                             -- 会社コード            （バインド変数４_１）
        , v_bind_link_flg                        -- 連携フラグ            （バインド変数４_２）
        
        -- v_sql4で使用
        , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数５）
        , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数６）
        , v_bind_update_dtm                      -- データ更新日時        （バインド変数７）
        , v_bind_update_program                  -- データ更新元プログラム（バインド変数８）
        , v_bind_update_id                       -- データ更新元リソース  （バインド変数９）
        
        -- v_sql6で使用
        , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数１０）
        , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数１１）
        , v_bind_insert_dtm                      -- データ登録日時        （バインド変数１２）
        , v_bind_insert_program                  -- データ登録元プログラム（バインド変数１３）
        , v_bind_insert_id                       -- データ登録元リソース  （バインド変数１４）
        , v_bind_update_dtm                      -- データ更新日時        （バインド変数１５）
        , v_bind_update_program                  -- データ更新元プログラム（バインド変数１６）
        , v_bind_update_id                       -- データ更新元リソース  （バインド変数１７）
    ;
    
    -- 追加・更新件数をカウント
    v_rec_num := v_rec_num + SQL%ROWCOUNT;
  END LOOP;

  -- ログ出力（処理件数）
  g_buffer := '不良ロス実績[C_E206D](仕掛品)　追加件数(更新件数)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績追加、更新(仕掛品)エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := 'エラーレコード：' || TO_CHAR( v_rec_num) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元テーブル名：' || v_bind_characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元項目名：' || v_bind_characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '良品外小区分：' || v_bind_characters_short3;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '良品外大区分：' || v_bind_characters_short4;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_regist_bad_loss_proc_item;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新(材料)
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_material
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_material(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                           -- 退避実行中プロシジャ名
  v_sql1                    VARCHAR2(3000);                     -- 動的SQL用変数１
  v_sql2                    VARCHAR2(3000);                     -- 動的SQL用変数２
  v_sql3                    VARCHAR2(3000);                     -- 動的SQL用変数３
  v_sql4                    VARCHAR2(3000);                     -- 動的SQL用変数４
  v_sql5                    VARCHAR2(3000);                     -- 動的SQL用変数５
  v_sql6                    VARCHAR2(3000);                     -- 動的SQL用変数６
  v_rec_num                 NUMBER(10) := 0;                    -- 追加・更新件数

  v_bind_ccn                c_u229d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u229d.link_flg%type;              -- バインド変数（連携フラグ）
  v_bind_lock_date          c_e206d.lock_date%type;             -- バインド変数（タイムスタンプ日付）
  v_bind_lock_time          c_e206d.lock_time%type;             -- バインド変数（タイムスタンプ時刻）
  v_bind_insert_dtm         c_e206d.insert_dtm%type;            -- バインド変数（データ登録日時）
  v_bind_insert_program     c_e206d.insert_program%type;        -- バインド変数（データ登録元プログラム）
  v_bind_insert_id          c_e206d.insert_id%type;             -- バインド変数（データ登録元リソース）
  v_bind_update_dtm         c_e206d.update_dtm%type;            -- バインド変数（データ更新日時）
  v_bind_update_program     c_e206d.update_program%type;        -- バインド変数（データ更新元プログラム）
  v_bind_update_id          c_e206d.update_id%type;             -- バインド変数（データ更新元リソース）
  v_bind_characters_short1  c_x107d.characters_short1%type;     -- バインド変数（文字１）
  v_bind_characters_short2  c_x107d.characters_short2%type;     -- バインド変数（文字２）
  v_bind_characters_short3  c_x107d.characters_short3%type;     -- バインド変数（文字３）
  v_bind_characters_short4  c_x107d.characters_short4%type;     -- バインド変数（文字４）
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

  -------------------
  -- SQL 追加・更新--
  -------------------
  -- [不良ロス実績]へ追加または更新
  FOR rec IN cur_c_x107d_class(
      p_ccn
    , c_mas_loc_all
    , c_good2_code_key1
  )
  LOOP
    
    -- バインド変数の初期設定 --
    v_bind_ccn               := p_ccn;                          -- 会社コード
    v_bind_link_flg          := c_edit_target;                  -- 連携フラグ
    
    v_bind_lock_date         := TRUNC(SYSDATE);                 -- タイムスタンプ日付
    v_bind_lock_time         := TO_CHAR(SYSDATE , 'HH24MISS');  -- タイムスタンプ時刻
    v_bind_insert_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
    v_bind_insert_program    := c_program_name;                 -- データ登録元プログラム
    v_bind_insert_id         := c_resource_id;                  -- データ登録元リソース
    v_bind_update_dtm        := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
    v_bind_update_program    := c_program_name;                 -- データ更新元プログラム
    v_bind_update_id         := c_resource_id;                  -- データ更新元リソース
    
    v_bind_characters_short1 := rec.characters_short1;          -- 転送元テーブル名
    v_bind_characters_short2 := rec.characters_short2;          -- 転送元項目名
    v_bind_characters_short3 := rec.characters_short3;          -- 文字３(小区分コード)
    v_bind_characters_short4 := rec.characters_short4;          -- 文字３(大区分コード)
    
    -- SQL --
    v_sql1 :=' MERGE INTO c_e206d  e206d '
           ||'   USING '
           ||'     ( SELECT '
           ||'           tbl_1.ccn '                                                       -- 会社コード
           ||'         , tbl_1.budget_group '                                              -- 予算単位コード
           ||'         , tbl_1.line '                                                      -- ラインコード
           ||'         , tbl_1.prod_date '                                                 -- 生産日
           ||'         , tbl_1.item '                                                      -- 品目
           ||'         , tbl_1.revision '                                                  -- 版数
           ||'         , tbl_1.good_out_small_class '                                      -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                      -- 良品外大区分
           ||'         , SUM( NVL( tbl_1.loss_value, 0 ) ) AS loss_defect_qty '            -- 不良ロス数
           ||'       FROM ';
    v_sql2 := '        ( SELECT '
           ||'               get_tbl.ccn '                                                 -- 会社コード
           ||'             , get_tbl.budget_group '                                        -- 予算単位コード
           ||'             , get_tbl.line '                                                -- ラインコード
           ||'             , get_tbl.prod_date '                                           -- 生産日
           ||'             , get_tbl.item '                                                -- 品目
           ||'             , get_tbl.revision '                                            -- 版数
           ||'             , :v_bind_pos01 AS good_out_small_class '                       -- 良品外小区分（バインド変数１)
           ||'             , :v_bind_pos02 AS good_out_large_class '                       -- 良品外大区分（バインド変数２)
           ||'             , get_tbl.' || v_bind_characters_short2 || ' AS loss_value '    -- 不良ロス数
  /* 2017-03-23  FW)AGATA  update-start  V1.006 */
  --           ||'           FROM '
  --           ||'             c_u229d  u229d '                            -- <作業日報ヘッダ（パック）>
           ||'           FROM ( '
           ||'                         SELECT ccn, budget_group, line, prod_date FROM zv_c_u229d WHERE ccn = :v_bind_pos3_1 AND link_flg = :v_bind_pos3_2 '  -- <作業日報ヘッダ（円筒・組立・生産）>
           ||'                  UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u271d WHERE ccn = :v_bind_pos4_1 AND link_flg = :v_bind_pos4_2 '  -- <作業日報ヘッダ（円筒・組立・稼働）>
           ||'                ) u229d '
  /* 2017-03-23  FW)AGATA  update-end  V1.006 */
           ||'             INNER JOIN '
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u229d.ccn '                      -- 会社コード
           ||'                 AND get_tbl.budget_group = u229d.budget_group '             -- 予算単位コード
           ||'                 AND get_tbl.line         = u229d.line '                     -- ラインコード
           ||'                 AND get_tbl.prod_date    = u229d.prod_date '                -- 生産日
  /* 2017-03-23  FW)AGATA  update-start  V1.006 */
  --            ||'           WHERE '
  --            ||'                 u229d.ccn                = :v_bind_pos03 '                  -- 会社コード  （バインド変数３)
  --            ||'             AND u229d.link_flg           = :v_bind_pos04 '                  -- 連携フラグ  （バインド変数４)
  /* 2017-03-23  FW)AGATA  update-end  V1.006 */
           ||'         ) tbl_1 ';
    v_sql3 :='       GROUP BY '
           ||'           tbl_1.ccn '                                                       -- 会社コード
           ||'         , tbl_1.budget_group '                                              -- 予算単位コード
           ||'         , tbl_1.line '                                                      -- ラインコード
           ||'         , tbl_1.prod_date '                                                 -- 生産日
           ||'         , tbl_1.item '                                                      -- 品目
           ||'         , tbl_1.revision '                                                  -- 版数
           ||'         , tbl_1.good_out_small_class '                                      -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                      -- 良品外大区分
           ||'     ) data '
           ||'   ON( '
           ||'         e206d.ccn                        = data.ccn '                       -- 会社コード
           ||'     AND e206d.budget_group               = data.budget_group '              -- 予算単位コード
           ||'     AND e206d.line                       = data.line '                      -- ラインコード
           ||'     AND e206d.prod_date                  = data.prod_date '                 -- 生産日
           ||'     AND e206d.item                       = data.item '                      -- 品目
           ||'     AND e206d.revision                   = data.revision '                  -- 版数
           ||'     AND e206d.good_out_small_class       = data.good_out_small_class '      -- 良品外小区分
           ||'   ) ';
    v_sql4 :=' WHEN MATCHED THEN '
           ||'   UPDATE SET '
           ||'       e206d.loss_defect_qty              = e206d.loss_defect_qty + data.loss_defect_qty '           -- 不良ロス数
           ||'     , e206d.lock_date                    = :v_bind_pos05 '                  -- タイムスタンプ日付    （バインド変数５）
           ||'     , e206d.lock_time                    = :v_bind_pos06 '                  -- タイムスタンプ時刻    （バインド変数６）
           ||'     , e206d.update_dtm                   = :v_bind_pos07 '                  -- データ更新日時        （バインド変数７）
           ||'     , e206d.update_program               = :v_bind_pos08 '                  -- データ更新元プログラム（バインド変数８）
           ||'     , e206d.update_id                    = :v_bind_pos09 '                  -- データ更新元リソース  （バインド変数９）
             ;
    v_sql5 :=' WHEN NOT MATCHED THEN '
           ||'   INSERT( '
           ||'       ccn '                                -- 会社コード
           ||'     , budget_group '                       -- 予算単位コード
           ||'     , line '                               -- ラインコード
           ||'     , prod_date '                          -- 生産日
           ||'     , item '                               -- 品目
           ||'     , revision '                           -- 版数
           ||'     , cus_buy_loc '                        -- 顧客品目番号
           ||'     , cus_rev '                            -- 顧客品目版数
           ||'     , car '                                -- 車種
           ||'     , bind_qty '                           -- 拘束数
           ||'     , total_key01 '                        -- 集計キー01
           ||'     , total_key02 '                        -- 集計キー02
           ||'     , total_key03 '                        -- 集計キー03
           ||'     , good_out_small_class '               -- 良品外小区分
           ||'     , good_out_large_class '               -- 良品外大区分
           ||'     , loss_defect_qty '                    -- 不良ロス数
           ||'     , total_class01 '                      -- 集計区分01
           ||'     , total_class02 '                      -- 集計区分02
           ||'     , total_class03 '                      -- 集計区分03
           ||'     , user_alpha1 '                        -- ユーザ英字１
           ||'     , user_alpha2 '                        -- ユーザ英字２
           ||'     , user_alpha3 '                        -- ユーザ英字３
           ||'     , user_num1 '                          -- ユーザ数字１
           ||'     , user_num2 '                          -- ユーザ数字２
           ||'     , user_num3 '                          -- ユーザ数字３
           ||'     , user_date '                          -- ユーザ日付
           ||'     , user_time '                          -- ユーザ時間
           ||'     , lock_date '                          -- タイムスタンプ日付
           ||'     , lock_time '                          -- タイムスタンプ時刻
           ||'     , insert_dtm '                         -- データ登録日時
           ||'     , insert_program '                     -- データ登録元プログラム
           ||'     , insert_id '                          -- データ登録元リソース
           ||'     , update_dtm '                         -- データ更新日時
           ||'     , update_program '                     -- データ更新元プログラム
           ||'     , update_id '                          -- データ更新元リソース
           ||'   ) ';
    v_sql6 :='   VALUES ( '
           ||'       data.ccn '                           -- 会社コード
           ||'     , data.budget_group '                  -- 予算単位コード
           ||'     , data.line '                          -- ラインコード
           ||'     , data.prod_date '                     -- 生産日
           ||'     , data.item '                          -- 品目
           ||'     , data.revision '                      -- 版数
           ||'     , ''' || c_glovia_null_string || ''''  -- 顧客品目番号
           ||'     , ''' || c_glovia_null_string || ''''  -- 顧客品目版数
           ||'     , ''' || c_glovia_null_string || ''''  -- 車種
           ||'     , '   || 0                             -- 拘束数
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー01
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー02
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計キー03
           ||'     , data.good_out_small_class '          -- 良品外小区分
           ||'     , data.good_out_large_class '          -- 良品外大区分
           ||'     , data.loss_defect_qty '               -- 不良ロス数
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分01
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分02
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分03
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字１
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字２
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字３
           ||'     , '   || 0                             -- ユーザ数字１
           ||'     , '   || 0                             -- ユーザ数字２
           ||'     , '   || 0                             -- ユーザ数字３
           ||'     , NULL '                               -- ユーザ日付
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ時間
           ||'     , :v_bind_pos10 '                      -- タイムスタンプ日付    （バインド変数１０）
           ||'     , :v_bind_pos11 '                      -- タイムスタンプ時刻    （バインド変数１１）
           ||'     , :v_bind_pos12 '                      -- データ登録日時        （バインド変数１２）
           ||'     , :v_bind_pos13 '                      -- データ登録元プログラム（バインド変数１３）
           ||'     , :v_bind_pos14 '                      -- データ登録元リソース  （バインド変数１４）
           ||'     , :v_bind_pos15 '                      -- データ更新日時        （バインド変数１５）
           ||'     , :v_bind_pos16 '                      -- データ更新元プログラム（バインド変数１６）
           ||'     , :v_bind_pos17 '                      -- データ更新元リソース  （バインド変数１７）
           ||'   ) '
           ||'   WHERE '
           ||'     data.loss_defect_qty IS NOT NULL ';
     
     -- ＳＱＬ確認用
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
     --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql6 : ' || v_sql6 );
     
     -- 動的SQL実行
     EXECUTE IMMEDIATE v_sql1 ||v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6
       USING 
         -- v_sql2で使用
           v_bind_characters_short3               -- 良品外小区分          （バインド変数１）
         , v_bind_characters_short4               -- 良品外大区分          （バインド変数２）
         , v_bind_ccn                             -- 会社コード            （バインド変数３-１）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数３-２）
  /* 2017-03-23  FW)AGATA  add-start  V1.006 */
         , v_bind_ccn                             -- 会社コード            （バインド変数４-１）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数４-２）
  /* 2017-03-23  FW)AGATA  add-end  V1.006 */
         -- v_sql4で使用
         , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数５）
         , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数６）
         , v_bind_update_dtm                      -- データ更新日時        （バインド変数７）
         , v_bind_update_program                  -- データ更新元プログラム（バインド変数８）
         , v_bind_update_id                       -- データ更新元リソース  （バインド変数９）
         
         -- v_sql6で使用
         , v_bind_lock_date                       -- タイムスタンプ日付    （バインド変数１０）
         , v_bind_lock_time                       -- タイムスタンプ時刻    （バインド変数１１）
         , v_bind_insert_dtm                      -- データ登録日時        （バインド変数１２）
         , v_bind_insert_program                  -- データ登録元プログラム（バインド変数１３）
         , v_bind_insert_id                       -- データ登録元リソース  （バインド変数１４）
         , v_bind_update_dtm                      -- データ更新日時        （バインド変数１５）
         , v_bind_update_program                  -- データ更新元プログラム（バインド変数１６）
         , v_bind_update_id                       -- データ更新元リソース  （バインド変数１７）
       ;
     
     -- 追加・更新件数をカウント
     v_rec_num := v_rec_num + SQL%ROWCOUNT;
  END LOOP;
  
  -- ログ出力（処理件数）
  g_buffer := '不良ロス実績[C_E206D](材料)　追加件数(更新件数)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績追加、更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := 'エラーレコード：' || TO_CHAR( v_rec_num) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元テーブル名：' || v_bind_characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '転送元項目名：' || v_bind_characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '良品外小区分：' || v_bind_characters_short3;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '良品外大区分：' || v_bind_characters_short4;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_regist_bad_loss_material;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索して、後続バッチ呼び出し
  名前   : pr_budget_batchs
------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_budget_batchs(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_sel_count         NUMBER(10) := 0;          -- 処理件数
  v_ret               NUMBER(3);                -- 処理結果コード
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budget_batchs';

  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group ( p_ccn )
  LOOP
    
    -- 処理件数
    v_sel_count := v_sel_count + 1;
    
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '予算単位：' || rec.budget_group );
    
    -- 材料消費を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '後続処理バッチ実行：材料消費');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 出庫指示を呼ぶ 
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '後続処理バッチ実行：出庫指示');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '後続処理バッチ実行：収支表テーブル作成（材料）');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '後続処理バッチ実行：収支表テーブル作成（仕掛品）');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);  
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
  END LOOP;

    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

  EXCEPTION
  WHEN OTHERS THEN

    -- バッチ呼び出しエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_budget_batchs;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   : 連携フラグ = 2(反映処理中)のレコードを連携フラグ = 0(連携対象外)に更新する。
  名前   : pr_regist_target20
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_rec_num             NUMBER(10) := 0;          -- 処理件数
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_target20';

  -- 連携フラグが反映処理中になっているレコードを連携対象外に更新
  UPDATE
    zv_c_u229d    -- <作業日報ヘッダ(円筒・組立・生産)>
  SET
      link_flg       = c_no_link                                   -- 連携フラグ
    , lock_date      = TRUNC( SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR( SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                              -- データ更新元プログラム
    , update_id      = c_resource_id                               -- データ更新元リソース
  WHERE
        ccn          = p_ccn                                       -- 会社コード
    AND link_flg     = c_edit_target                               -- 連携フラグ
  ;
  
  -- ログ出力（処理件数）
  v_rec_num := v_rec_num + SQL%ROWCOUNT;
  g_buffer  := '連携フラグ更新件数(生産)　2(反映処理中)→0(連携対象外)：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 連携フラグが反映処理中になっているレコードを連携対象外に更新
  UPDATE
    zv_c_u271d    -- <作業日報ヘッダ(円筒・組立・稼働)>
  SET
      link_flg       = c_no_link                                   -- 連携フラグ
    , lock_date      = TRUNC( SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR( SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                              -- データ更新元プログラム
    , update_id      = c_resource_id                               -- データ更新元リソース
  WHERE
        ccn          = p_ccn                                       -- 会社コード
    AND link_flg     = c_edit_target                               -- 連携フラグ
  ;
  
  -- ログ出力（処理件数）
  v_rec_num := v_rec_num + SQL%ROWCOUNT;
  g_buffer  := '連携フラグ更新件数(稼働)　2(反映処理中)→0(連携対象外)：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_target20;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 最大締年月取得処理
  概要   : 確定締月テーブルから承認済みの最大締年月を返す。
  名前   : fn_get_simeym
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
*******************************************************************************/
FUNCTION fn_get_simeym(
  p_ccn         IN  VARCHAR2
  )RETURN VARCHAR2
IS
  v_e214d_sime_ym       c_e214d.sime_ym%TYPE;     -- 確定締月（承認済みの最大締年月）
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_simeym';
  
  -- 確定締月テーブルを検索（承認済みの最大締年月を取得）
  SELECT MAX( sime_ym) INTO v_e214d_sime_ym
    FROM c_e214d
   WHERE ccn = p_ccn
     AND proc_st = c_proc_st_true
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  -- 取得した年月を返す
  RETURN v_e214d_sime_ym;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_get_simeym;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴・棚卸在庫変更分の収支作成の呼び出し処理
  概要   : peve入出庫履歴または棚卸在庫のみ反映された予算単位コードを集約して、収支表を再作成する
  名前   : pr_update_balance_batchs
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_update_balance_batchs(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_sel_count         NUMBER(10) := 0;          -- 処理件数
  v_ret               NUMBER(3);                -- 処理結果コード
  v_sime_ym           VARCHAR2(6);              -- 承認済みの最大締年月
  v_exe_ym            VARCHAR2(6);              -- バッチ起動年月日の年月
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_balance_batchs';

  -- 承認済みの最大締年月を取得
  v_sime_ym := fn_get_simeym( p_ccn);
  
  -- バッチ起動年月日の年月を取得
  v_exe_ym := SUBSTR( p_execute_datetime, 1, 6);
  
  -- 承認済みの最大締年月が取得できない場合は、バッチ起動年月日の年月を設定
  IF v_sime_ym IS NULL THEN
    v_sime_ym := v_exe_ym;
  ELSE
    -- 承認済みの最大締年月の翌月を設定する
    v_sime_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_sime_ym, 'YYYYMM'), 1), 'YYYYMM');
  END IF;
  
  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group_2 ( p_ccn , v_sime_ym, v_exe_ym)
  LOOP
    -- 処理件数
    v_sel_count := v_sel_count + 1;
    
    -- ログ出力（実行予算単位）
    g_buffer := '予算単位コード：' || rec.budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    /* -- デバック用ログ(日付の比較確認用）
    g_buffer := '収支最終更新日　：' || rec.balance_lock_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '収支最終更新時刻：' || rec.balance_lock_time;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'peve最終更新日　：' || rec.peve_lock_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'peve最終更新時刻：' || rec.peve_lock_time;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '棚卸最終更新日　：' || rec.stock_lock_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '棚卸最終更新時刻：' || rec.stock_lock_time;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    */

    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）【peve入出庫履歴・棚卸在庫更新のみ】');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）【peve入出庫履歴・棚卸在庫更新のみ】');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

  END LOOP;
  
    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- バッチ呼び出しエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_update_balance_batchs;


END C_E0326Q;
/
