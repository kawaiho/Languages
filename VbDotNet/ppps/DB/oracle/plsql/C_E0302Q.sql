CREATE OR REPLACE PACKAGE GLOVIA.C_E0302Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（源泉‐正極・練合）バッチ
  概要   : 
  名前   : C_E0302Q
  履歴   : 
    2014-03-05  FW)SAKAKURA  新規作成  V1.001
    2014-12-24  FW)YONEYAMA  更新      V1.002
         ・生産実績の良品生産数の取得を修正
         ・生産実績と不良ロス実績（仕掛品）の小数点入力対応（小数第５位を四捨五入）
    2015-02-16  FW)YONEYAMA  更新      V1.003
         ・送り数の計算式を修正
    2015-03-06  FW)YONEYAMA  更新      V1.004
         ・品番と版数を作業日報完成実績情報からの取得に変更
         ・送り数から振替数量（試験・試作）を減算
    2015-08-18  FW)YONEYAMA  更新      V1.005
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-08-31  FW)YONEYAMA  更新      V1.006
         ・DBS恒久対応（区分明細マスタからの取得を削除・作業日報出庫指示情報の作成処理を削除)
    2015-09-25  FW)YONEYAMA  更新      V1.007
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0302q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0302Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0302Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0302Q';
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
  c_messageid_E0180         CONSTANT VARCHAR2(10)  := 'E0180';  
  c_message_E0180           CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181         CONSTANT VARCHAR2(10)  := 'E0181';  
  c_message_E0181           CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
  --c_messageid_E0185         CONSTANT VARCHAR2(10)  := 'E0185';
  --c_message_E0185           CONSTANT VARCHAR2(100) := '作業日報出庫指示情報[C_U236D]の登録でエラーが発生しました。';
  /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */

  -- 定数
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1) := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1) := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1) := '2';      -- 反映処理中
  c_proc_st_true            CONSTANT VARCHAR2(1) := '1';      -- 承認済み

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';                       -- MAS_LOC = 'ALL'
  c_code_key1               CONSTANT VARCHAR2(24):= 'C_U206D_2_GOOD_OUT_CLASS';  -- 不良の良品外区分コード取得用のキー（仕掛品）
  c_code_key2               CONSTANT VARCHAR2(24):= 'C_U243D_2_GOOD_OUT_CLASS';  -- 不良の良品外区分コード取得用のキー（材料）
  c_code_key3               CONSTANT VARCHAR2(17):= 'ZONE_POS_KNEADING';         -- ゾーンコード = 正極練合を取得するためのキー
  /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
  c_code_key4               CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';      -- 日報承認コードを取得するためのキー
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */
  c_zone_num_change_code    CONSTANT VARCHAR2(6) := 'U01001';                    -- ゾーンコード→コード順序への変換
  
  /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
  /** 暫定対応 **/
  --c_batch_para_code         CONSTANT VARCHAR2(6) := 'U01027';                    -- バッチ処理で必要なデータ取得用のキー
  /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域 
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  --カーソル データを取得する。
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
    )
  IS
  SELECT    repo.budget_group
          , repo.ope_seq
    FROM  zv_c_u205d repo
    WHERE repo.ccn        = x_ccn
    AND  repo.link_flg    = c_edit_target
    GROUP BY
        budget_group
      , repo.ope_seq
    ORDER BY
      repo.ope_seq ASC;
  
  --収支再作成する予算単位コードを取得する。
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
                               AND code_key1 = c_code_key3            -- 源泉正極練合の予算単位コード
                          )
         GROUP BY
             budget_group
           , zone_cd
       ) zone_budget
      /** 締年月の前月～バッチ起動年月日の年月の棚卸在庫テーブルで予算単位毎に最も遅く更新された日付 **/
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
                              END DESC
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
       /** 締年月～バッチ起動年月日の年月のpeve入出庫理履歴テーブルで予算単位毎に最も遅く更新された日付 **/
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
       /** 締年月の前月～バッチ起動年月日の年月の仕掛品収支表・材料収支表テーブルで予算単位毎に最も早く更新された日付 **/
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
        zone_budget.zone_cd
      , zone_budget.budget_group
  ;

  -- 良品外区分取得用のカーソル データを取得する
  CURSOR cur_c_x107d_2ndkey(
      x_ccn         VARCHAR2,
      x_mas_loc     VARCHAR2,
      x_code_key1   VARCHAR2
    )
  IS
    SELECT 
        code_key2
      , characters_short1
      , characters_short2
      , characters_short3
      , characters_short4
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short3 <> c_glovia_null_string
    ORDER BY  code_key2
    ;

  /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認区分取得用のカーソル データを取得する
  CURSOR cur_c_x107d_2ndkey_2(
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
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */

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
      p_ccn         IN  VARCHAR2
    ) RETURN NUMBER;

  /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
      p_ccn         IN  VARCHAR2
    );

  -- 生産実績情報追加、更新処理
  PROCEDURE pr_regist_prod(
      p_ccn         IN  VARCHAR2
    );

  -- 不良ロス実績（仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );

  -- 不良ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
      p_ccn         IN  VARCHAR2
    );

  /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
  ---- 作業日報出庫指示情報削除処理
  --PROCEDURE pr_delete_u236d(
  --    p_ccn         IN  VARCHAR2
  --  );

  ---- 作業日報出庫指示情報追加処理
  --PROCEDURE pr_add_u236d(
  --    p_ccn         IN  VARCHAR2
  --  );
  /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */

  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn         IN  VARCHAR2
    );
    
  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
      p_ccn         IN  VARCHAR2
    );

  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn              IN  VARCHAR2
  ) RETURN VARCHAR2;

  -- peve入出庫・棚卸変更分の収支表再作成処理
  PROCEDURE pr_update_balance_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(源泉‐正極・練合）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0302q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0302q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名  
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_E0302q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.007 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.007 */
  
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

END fn_E0302q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグ：連携対象→反映処理中→（処理）→連携対象外              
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
  v_ret               NUMBER(10) := 0;          -- 戻り値

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN

    /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
    -- 日報承認追加、更新処理  
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */

    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );

    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );

    -- 不良ロス実績（仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );

    -- 不良ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn );

    /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
    ---- 作業日報出庫指示情報削除処理
    --pr_delete_u236d( p_ccn );

    ---- 作業日報出庫指示情報追加処理
    --pr_add_u236d( p_ccn );
    /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */

    -- 後続バッチ処理の呼び出し処理
    pr_budget_batchs( p_jobcode
                    , p_execute_datetime
                    , p_log_directory
                    , p_ccn );

    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  --  peve入出庫・棚卸変更分の収支表再作成処理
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
  タイプ : プロシジャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
  名前   : fn_regist_target12
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_rec_num             NUMBER(10);               -- 処理件数格納

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -- ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
  UPDATE zv_c_u205d SET
    link_flg       = c_edit_target,
    lock_date      = TRUNC(SYSDATE),
    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    update_program = c_program_name,
    update_id      = c_resource_id
  WHERE  link_flg  = c_link_target
    AND        ccn = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新=1　→　=2：' || TO_CHAR( v_rec_num) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   : ループ後処理  =2　→　=0 （c_edit_target →  c_No_link ）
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

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_target20';

  UPDATE zv_c_u205d SET
    link_flg       = c_no_link,
    lock_date      = TRUNC(SYSDATE),
    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    update_program = c_program_name,
    update_id      = c_resource_id
  WHERE  link_flg  = c_edit_target
    AND  ccn       = p_ccn
  ;

  g_buffer := '連携フラグ更新=2　→　=0：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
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


/* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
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
                   zv_c_u205d  b   -- [作業日報ヘッダ(源泉-練合)]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = c_glovia_null_string
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_code_key4 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , NVL( c.div_dtl_no, ''' || c_glovia_null_string || ''' )    AS daily_report_cd '  -- 日報コード
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u205d  b '          -- [作業日報ヘッダ(源泉-練合)]
          || '        LEFT OUTER JOIN '
          || '          c_a120d  c '        -- [区分明細マスタ]
          || '          ON '
          || '                c.ccn         = b.ccn '
          || '            AND c.div_no      = ''' || c_zone_num_change_code || ''''
          || '            AND c.free_alpha3 = b.function_ '
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.prod_date       = work.prod_date '         -- 生産日
          || '      AND  a.daily_report_cd = work.daily_report_cd '   -- 日報コード
          || '      AND  a.tightened_class = work.tightened_class '   -- 承認区分
          || '    )'
          || '  WHEN MATCHED THEN'
          || '    UPDATE SET'
          || '        a.appr_cd        = work.appr_cd '                                   -- 承認者
          || '      , a.lock_date      = '''|| TRUNC(SYSDATE) ||''''                      -- タイムスタンプ日付
          || '      , a.lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''       -- タイムスタンプ時刻
          || '      , a.update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
          || '      , a.update_program = '''|| c_program_name  ||''''                     -- データ更新元プログラム
          || '      , a.update_id      = '''|| c_resource_id ||'''';                      -- データ更新元リソース
   v_sql3 := '  WHEN NOT MATCHED THEN'
          || '    INSERT ( '
          || '        a.ccn '                     -- 会社コード
          || '      , a.budget_group '            -- 予算単位コード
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
      --    debug*/
      
      EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4;
      
      v_count:=  v_count + SQL%ROWCOUNT ;
      
    END LOOP;

  g_buffer := '日報承認[C_E202D]へ追加または更新：' || v_count || '件処理しました';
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
/* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報ヘッダ（正規）へ反映
  名前   : pr_regist_dailyrepo
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';


  -- 日報ヘッダ[C_E201D]へ追加または更新
  MERGE INTO c_e201d e201
    USING (
      SELECT
        repo.ccn,
        repo.budget_group,
        repo.prod_date
      FROM zv_c_u205d repo
      WHERE repo.ccn        = p_ccn
      AND  repo.link_flg    = c_edit_target
      ) u205
     ON(e201.ccn          = u205.ccn
    AND e201.budget_group = u205.budget_group
    AND e201.prod_date    = u205.prod_date
     )
  WHEN MATCHED THEN
    UPDATE SET            -- 更新項目がないが、システム項目だけ更新
      lock_date      = TRUNC(SYSDATE),
      lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
      update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      update_program = c_program_name,
      update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
      ccn,
      budget_group,
      line,
      prod_date,
      lock_date,
      lock_time,
      insert_dtm,
      insert_program,
      insert_id,
      update_dtm,
      update_program,
      update_id
      )
    VALUES (
      u205.ccn,
      u205.budget_group,
      c_glovia_null_string,
      u205.prod_date,
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );


  g_buffer := '日報ヘッダ[C_E201D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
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
  機能   : 生産実績[C_E205D]へ追加または更新
  概要   : 処理対象取得（生産実績）で取得したデータを、生産実績[C_E205D]へ反映
  名前   : pr_regist_prod
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_prod(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u205d
                   WHERE  zv_c_u205d.ccn          = c_e205d.ccn
                   AND    zv_c_u205d.budget_group = c_e205d.budget_group
                   AND    zv_c_u205d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u205d.ccn          = p_ccn
                   AND    zv_c_u205d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- 登録          --
  -------------------
  MERGE INTO c_e205d e205
    USING
      /* 2015-08-31  FW)YONEYAMA  update-start  V1.006 */
      (SELECT
           u206d_work.ccn                                 -- 会社コード
         , u206d_work.budget_group                        -- 予算単位コード
         , u206d_work.prod_date                           -- 生産日
         , u206d_work.line                                -- 号機番号
         , u206d_work.item                                -- 品目
         , u206d_work.revision                            -- 版数
         , SUM( u206d_work.act_qty )         AS act_qty   -- 良品生産数
         , NVL( u236d.qty, 0 )               AS qty       -- 送り数
         , SUM( u206d_work.trans_qty )       AS trans_qty -- 振替数
         , u206d_work.min_line                            -- 最小号機
       FROM
         ( SELECT zv_c_u206d.ccn          AS ccn
                , zv_c_u206d.budget_group AS budget_group
                , zv_c_u206d.prod_date    AS prod_date
                , zv_c_u206d.machine_num  AS line
                /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
                --, c_a120d.free_alpha1     AS item
                --, c_a120d.free_alpha2     AS revision
                , zv_c_u206d.item         AS item
                , zv_c_u206d.revision     AS revision
                /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
                --/* 2014-12-24  FW)YONEYAMA  update-start  V1.002 */
                ----,   (   zv_c_u206d.act_qty02
                ----      + zv_c_u206d.trans_qty01
                ----      + zv_c_u206d.defect_qty01
                ----    ) 
                ----    * NVL( c_a120d.free_num1, 0)
                ----  + (   zv_c_u206d.act_qty01
                ----      * NVL( c_a120d.free_num2, 0)
                ----     )                    AS act_qty
                --, ROUND( ( zv_c_u206d.act_qty02 - zv_c_u206d.loss_qty01 ) * NVL( c_a120d.free_num1, 0)
                --         + zv_c_u206d.act_qty01 * NVL( c_a120d.free_num2, 0), 4)  AS act_qty
                --/* 2014-12-24  FW)YONEYAMA  update-end    V1.002 */
                --/* 2015-03-06  FW)YONEYAMA  add-start     V1.004 */
                --, ROUND( ( zv_c_u206d.act_qty02 - zv_c_u206d.loss_qty01 - zv_c_u206d.trans_qty01 
                --           - zv_c_u206d.defect_qty01 ) * NVL( c_a120d.free_num1, 0)
                --         + zv_c_u206d.act_qty01 * NVL( c_a120d.free_num2, 0), 4)  AS qty
                --/* 2015-03-06  FW)YONEYAMA  add-end       V1.004 */
                --/* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
                --, ROUND( (   zv_c_u206d.trans_qty01
                --           + zv_c_u206d.trans_qty02
                --           + zv_c_u206d.trans_qty03
                --           + zv_c_u206d.trans_qty04
                --           + zv_c_u206d.trans_qty05
                --         ) * NVL( c_a120d.free_num1, 0), 4 )  AS trans_qty
                --/* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */
                , ROUND( ( zv_c_u206d.act_qty02 - zv_c_u206d.loss_qty01 + zv_c_u206d.act_qty01 )
                           * zv_c_u206d.convert_qty01, 4 )                AS act_qty   -- 良品生産数
                , ROUND( (   zv_c_u206d.trans_qty01        -- 振替数量01
                           + zv_c_u206d.trans_qty02        -- 振替数量02
                           + zv_c_u206d.trans_qty03        -- 振替数量03
                           + zv_c_u206d.trans_qty04        -- 振替数量04
                           + zv_c_u206d.trans_qty05        -- 振替数量05
                         ) * zv_c_u206d.convert_qty01, 4 )                AS trans_qty -- 振替数
                , u206d_work.min_line                           -- 最小号機
           FROM  zv_c_u205d 
             INNER JOIN  zv_c_u206d
             ON  zv_c_u205d.ccn          = zv_c_u206d.ccn
             AND zv_c_u205d.budget_group = zv_c_u206d.budget_group
             AND zv_c_u205d.prod_date    = zv_c_u206d.prod_date
             AND zv_c_u205d.ope_seq      = zv_c_u206d.ope_seq
             INNER JOIN
               ( SELECT
                     a.ccn                   -- 会社コード
                   , a.budget_group          -- 予算単位コード
                   , a.prod_date             -- 生産日
                   , MIN( a.machine_num ) AS min_line  -- 最小号機
                 FROM
                   zv_c_u206d  a
                   INNER JOIN  zv_c_u205d b     -- [作業日報ヘッダ(源泉-練合)]
                     ON  b.ccn          = a.ccn                -- 会社コード
                     AND b.budget_group = a.budget_group       -- 予算単位コード
                     AND b.prod_date    = a.prod_date          -- 生産日
                 WHERE b.ccn          = p_ccn
                 AND   b.link_flg     = c_edit_target
                 GROUP BY
                     a.ccn                   -- 会社コード
                   , a.budget_group          -- 予算単位コード
                   , a.prod_date             -- 生産日
              ) u206d_work
              ON
                     u206d_work.ccn          = zv_c_u206d.ccn              -- 会社コード
                AND  u206d_work.budget_group = zv_c_u206d.budget_group     -- 予算単位コード
                AND  u206d_work.prod_date    = zv_c_u206d.prod_date        -- 生産日
             /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
             --INNER JOIN c_a120d
             --ON  c_a120d.ccn             = zv_c_u206d.ccn
             --AND c_a120d.div_no          = c_batch_para_code
             --AND c_a120d.div_dtl_no      = zv_c_u206d.budget_group
             /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */
           WHERE zv_c_u205d.ccn          = p_ccn
           AND   zv_c_u205d.link_flg     = c_edit_target
        ) u206d_work
        LEFT OUTER JOIN
          ( SELECT
                 c.ccn                 -- 会社コード
               , c.ship_date           -- 出庫日
               , c.budget_group_from   -- 出庫元予算単位コード
               , c.item                -- 品目番号
               , c.revision            -- 版数
               , SUM( c.qty ) AS qty   -- 送り数
             FROM
               zv_c_u236d  c
               INNER JOIN  zv_c_u205d d     -- [作業日報ヘッダ(源泉-練合)]
                 ON  d.ccn          = c.ccn                -- 会社コード
                 AND d.budget_group = c.budget_group_from  -- 予算単位コード
                 AND d.prod_date    = c.ship_date          -- 生産日
             WHERE d.ccn          = p_ccn
             AND   d.link_flg     = c_edit_target
             GROUP BY
                 c.ccn                 -- 会社コード
               , c.ship_date           -- 出庫日
               , c.budget_group_from   -- 出庫元予算単位コード
               , c.item                -- 品目番号
               , c.revision            -- 版数
        ) u236d
          ON
                 u236d.ccn               = u206d_work.ccn              -- 会社コード
            AND  u236d.ship_date         = u206d_work.prod_date        -- 出庫日
            AND  u236d.budget_group_from = u206d_work.budget_group     -- 出庫元予算単位コード
            AND  u236d.item              = u206d_work.item             -- 品目番号
            AND  u236d.revision          = u206d_work.revision         -- 版数
      GROUP BY
          u206d_work.ccn                -- 会社コード
        , u206d_work.budget_group       -- 予算単位コード
        , u206d_work.prod_date          -- 生産日
        , u206d_work.line               -- 号機番号
        , u206d_work.item               -- 品目
        , u206d_work.revision           -- 版数
        , NVL( u236d.qty, 0 )           -- 送り数
        , u206d_work.min_line           -- 最小号機
      /* 2015-08-31  FW)YONEYAMA  update-end    V1.006 */
     ) u206d

    ON ( e205.ccn          = u206d.ccn
    AND  e205.budget_group = u206d.budget_group
    AND  e205.prod_date    = u206d.prod_date
    AND  e205.line         = u206d.line
    AND  e205.item         = u206d.item
    AND  e205.revision     = u206d.revision
       )
  WHEN MATCHED THEN
    UPDATE SET
        e205.good_qty       = u206d.act_qty                                -- 良品生産数
      /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
      --, e205.delivery_qty   = u206d.act_qty
      , e205.delivery_qty   = CASE WHEN u206d.line = u206d.min_line
                                THEN  u206d.qty
                                ELSE  0
                              END                                          -- 引渡し数
      /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
      /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
      , e205.trans_qty      = u206d.trans_qty                              -- 振替数
      /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */
      , e205.lock_date      = TRUNC( SYSDATE )                             -- タイムスタンプ日付
      , e205.lock_time      = TO_CHAR( SYSDATE , 'HH24MISS' )              -- タイムスタンプ時刻
      , e205.update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' ) -- データ登録日時
      , e205.update_program = c_program_name                               -- データ登録元プログラム
      , e205.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                           -- 会社コード
      , budget_group                                  -- 予算単位コード
      , line                                          -- ラインコード
      , prod_date                                     -- 生産日
      , item                                          -- 品目
      , revision                                      -- 版数
      , good_qty                                      -- 良品生産数
      , delivery_qty                                  -- 引渡し数
      /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
      , trans_qty                                     -- 振替数
      /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */
      , lock_date                                     -- タイムスタンプ日付
      , lock_time                                     -- タイムスタンプ時刻
      , insert_dtm                                    -- データ登録日時
      , insert_program                                -- データ登録元プログラム
      , insert_id                                     -- データ登録元リソース
      , update_dtm                                    -- データ更新日時
      , update_program                                -- データ更新元プログラム
      , update_id                                     -- データ更新元リソース
      ) VALUES (
        u206d.ccn                                     -- 会社コード
      , u206d.budget_group                            -- 予算単位コード
      , u206d.line                                    -- ラインコード
      , u206d.prod_date                               -- 生産日
      , u206d.item                                    -- 品目
      , u206d.revision                                -- 版数
      , u206d.act_qty                                 -- 良品生産数
      /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
      --, u206d.act_qty
      , CASE WHEN u206d.line = u206d.min_line
          THEN  u206d.qty
          ELSE  0
        END                                           -- 引渡し数
      /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
      /* 2015-08-18  FW)YONEYAMA  add-start     V1.005 */
      , u206d.trans_qty                               -- 振替数
      /* 2015-08-18  FW)YONEYAMA  add-end       V1.005 */
      , TRUNC( SYSDATE )                              -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS' )               -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ登録日時
      , c_program_name                                -- データ登録元プログラム
      , c_resource_id                                 -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ更新日時
      , c_program_name                                -- データ更新元プログラム
      , c_resource_id                                 -- データ更新元リソース
    )
  ;

  v_ins_count:= SQL%ROWCOUNT ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( v_ins_count) || '件処理しました';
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
  機能   : 不良ロス実績へ追加または更新(仕掛品）
  概要   : 処理対象取得（ヘッダ）で取得したデータと作業日報完成実績情報とリンクし、不良ロス実績へ反映
  名前   : pr_regist_bad_loss_proc_item
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント

  v_bind_ccn                c_u205d.ccn%type;
  v_bind_link_flg           c_u205d.link_flg%type;

  v_bind_lock_date          c_e206d.lock_date%type;
  v_bind_lock_time          c_e206d.lock_time%type;
  v_bind_insert_dtm         c_e206d.insert_dtm%type;
  v_bind_insert_program     c_e206d.insert_program%type;
  v_bind_insert_id          c_e206d.insert_id%type;
  v_bind_update_dtm         c_e206d.update_dtm%type;
  v_bind_update_program     c_e206d.update_program%type;
  v_bind_update_id          c_e206d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_proc_item');
  --   debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL           --       -- ここで仕掛、材料の不良をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u205d
                   WHERE  zv_c_u205d.ccn          = c_e206d.ccn
                   AND    zv_c_u205d.budget_group = c_e206d.budget_group
                   AND    zv_c_u205d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u205d.ccn          = p_ccn
                   AND    zv_c_u205d.link_flg     = c_edit_target
                 )
  ;
  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_code_key1 )
  LOOP

  -- 不良ロス実績[C_E206D]へ追加または更新
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
  --   debug*/

    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_lock_date      := TRUNC(SYSDATE);
    v_bind_lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');
    v_bind_insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_insert_program := c_program_name;
    v_bind_insert_id      := c_resource_id;
    v_bind_update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_update_program := c_program_name;
    v_bind_update_id      := c_resource_id;

    v_bind_characters_short3 := rec.characters_short3;
    v_bind_characters_short4 := rec.characters_short4;

    -- SQL --
    v_sql := ' MERGE INTO c_e206d e206'
           ||'   USING '
           ||'    (SELECT t1.ccn '
           ||'          , t1.budget_group '
           ||'          , t1.prod_date '
           ||'          , t1.machine_num '
           ||'          , t1.item '
           ||'          , t1.revision '
           ||'          , t1.small_value '
           ||'          , t1.large_value '
           ||'          , SUM(t1.out_value) as out_value_sum '
           ||'     FROM ( ';

    v_sql1 := '           SELECT res.ccn '
           ||'                 , res.budget_group '
           ||'                 , res.prod_date '
           ||'                 , res.machine_num '
           /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
           --||'                 , a120d.free_alpha1 AS item '
           --||'                 , a120d.free_alpha2 AS revision '
           ||'                 , res.item '
           ||'                 , res.revision '
           /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
           ||'                 , :v_bind_pos01001  AS small_value '
           ||'                 , :v_bind_pos01002  AS large_value '
           /* 2015-08-31  FW)YONEYAMA  update-start  V1.006 */
           --/* 2014-12-24  FW)YONEYAMA  update-start  V1.002 */
           ----||'                 ,  ' || rec.characters_short2 ||   ' * NVL( a120d.free_num1, 0) AS out_value '
           --||'                 , ROUND( ' || rec.characters_short2 ||   ' * NVL( a120d.free_num1, 0) , 4) AS out_value '
           --/* 2014-12-24  FW)YONEYAMA  update-end    V1.002 */
           ||'                 , ROUND( ' || rec.characters_short2 ||   ' * res.convert_qty01 , 4) AS out_value '
           /* 2015-08-31  FW)YONEYAMA  update-end    V1.006 */
           ||'            FROM zv_c_u205d u205d'
           ||'              INNER JOIN '||  rec.characters_short1 ||' res '
           ||'              ON  u205d.ccn          = res.ccn'
           ||'              AND u205d.budget_group = res.budget_group'
           ||'              AND u205d.prod_date    = res.prod_date'
           ||'              AND u205d.ope_seq      = res.ope_seq '
           /* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
           --||'              INNER JOIN c_a120d  a120d '
           --||'              ON  a120d.ccn          = res.ccn '
           --||'              AND a120d.div_no       = ''' || c_batch_para_code || ''''
           --||'              AND a120d.div_dtl_no   = res.budget_group '
           /* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */
           ||'            WHERE u205d.ccn          = :v_bind_pos01003 '
           ||'            AND   u205d.link_flg     = :v_bind_pos01004 '
             ;
    v_sql2 := '         )t1 GROUP BY t1.ccn '
           ||'                     , t1.budget_group '
           ||'                     , t1.prod_date '
           ||'                     , t1.machine_num '
           ||'                     , t1.item '
           ||'                     , t1.revision '
           ||'                     , t1.small_value '
           ||'                     , t1.large_value '
           ||'    ) u205res '
             ;
    v_sql3 := '  ON( e206.ccn                  = u205res.ccn'
           ||'   AND e206.budget_group         = u205res.budget_group'
           ||'   AND e206.line                 = u205res.machine_num'
           ||'   AND e206.prod_date            = u205res.prod_date'
           ||'   AND e206.item                 = u205res.item'
           ||'   AND e206.revision             = u205res.revision'
           ||'   AND e206.good_out_small_class = u205res.small_value' 
           ||'     )'
           ||' WHEN MATCHED THEN'
           ||'   UPDATE SET'
           ||'       e206.good_out_large_class = u205res.large_value '
           ||'     , e206.loss_defect_qty      = e206.loss_defect_qty + u205res.out_value_sum '
           ||'     , e206.lock_date            = :v_bind_pos02001 '
           ||'     , e206.lock_time            = :v_bind_pos02002 '
           ||'     , e206.update_dtm           = :v_bind_pos02003 '
           ||'     , e206.update_program       = :v_bind_pos02004 '
           ||'     , e206.update_id            = :v_bind_pos02005 '  
           ||'  WHERE u205res.out_value_sum IS NOT NULL '
             ;
    v_sql4 :='  WHEN NOT MATCHED THEN'
           ||'   INSERT '
           ||'     ( ccn'
           ||'     , budget_group'
           ||'     , line'
           ||'     , prod_date'
           ||'     , item'
           ||'     , revision'
           ||'     , good_out_small_class'
           ||'     , good_out_large_class'
           ||'     , loss_defect_qty'
           ||'     , lock_date'
           ||'     , lock_time'
           ||'     , insert_dtm'
           ||'     , insert_program'
           ||'     , insert_id'
           ||'     , update_dtm'
           ||'     , update_program'
           ||'     , update_id'
           ||'     ) VALUES ('
           ||'       u205res.ccn'
           ||'     , u205res.budget_group'
           ||'     , u205res.machine_num '    --machine_num >> line
           ||'     , u205res.prod_date'
           ||'     , u205res.item'
           ||'     , u205res.revision'
           ||'     , u205res.small_value'
           ||'     , u205res.large_value'
           ||'     , u205res.out_value_sum'
           ||'     , :v_bind_pos03001 '
           ||'     , :v_bind_pos03002 '
           ||'     , :v_bind_pos03003 '
           ||'     , :v_bind_pos03004 '
           ||'     , :v_bind_pos03005 '
           ||'     , :v_bind_pos03006 '
           ||'     , :v_bind_pos03007 '
           ||'     , :v_bind_pos03008 '
           ||'     ) '
           ||' WHERE u205res.out_value_sum IS NOT NULL ';

/*
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
*/

     -- 動的SQL実行
     execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3 || v_sql4
       using 
           -- 01XXXグループ
           v_bind_characters_short3
         , v_bind_characters_short4
         , v_bind_ccn
         , v_bind_link_flg

           -- 02XXXグループ
         , v_bind_lock_date
         , v_bind_lock_time
         , v_bind_update_dtm
         , v_bind_update_program
         , v_bind_update_id

           -- 03XXXグループ
         , v_bind_lock_date
         , v_bind_lock_time
         , v_bind_insert_dtm
         , v_bind_insert_program
         , v_bind_insert_id
         , v_bind_update_dtm
         , v_bind_update_program
         , v_bind_update_id
         ;

    v_count:=  v_count + SQL%ROWCOUNT ;

  END LOOP;


  g_buffer := '不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_bad_loss_proc_item;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 処理対象取得（不良・ロス実績_材料）とリンクし、不良ロス実績へ反映
  名前   : pr_regist_bad_loss_material
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_material(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用

  v_count               NUMBER(10);               -- 件数カウント

  v_bind_ccn                c_u205d.ccn%type;
  v_bind_link_flg           c_u205d.link_flg%type;

  v_bind_lock_date          c_e206d.lock_date%type;
  v_bind_lock_time          c_e206d.lock_time%type;
  v_bind_insert_dtm         c_e206d.insert_dtm%type;
  v_bind_insert_program     c_e206d.insert_program%type;
  v_bind_insert_id          c_e206d.insert_id%type;
  v_bind_update_dtm         c_e206d.update_dtm%type;
  v_bind_update_program     c_e206d.update_program%type;
  v_bind_update_id          c_e206d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

  -------------------
  -- SQL           --
  -------------------
  --DELETE
  --  FROM  c_e206d
  --  WHERE EXISTS ( SELECT *
  --                 FROM   zv_c_u205d
  --                 WHERE  zv_c_u205d.ccn          = c_e206d.ccn
  --                 AND    zv_c_u205d.budget_group = c_e206d.budget_group
--                 AND    c_u205d.machine_num  = c_e206d.line
  --                 AND    zv_c_u205d.prod_date    = c_e206d.prod_date
  --                 AND    zv_c_u205d.ccn          = p_ccn
  --                 AND    zv_c_u205d.link_flg     = c_edit_target
  --               )
  --;

  -- 処理結果ログ出力
  --g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 不良ロス実績[C_E206D]へ追加または更新
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_code_key2 )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_lock_date      := TRUNC(SYSDATE);
    v_bind_lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');
    v_bind_insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_insert_program := c_program_name;
    v_bind_insert_id      := c_resource_id;
    v_bind_update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_update_program := c_program_name;
    v_bind_update_id      := c_resource_id;

    v_bind_characters_short3 := rec2.characters_short3;
    v_bind_characters_short4 := rec2.characters_short4;

    -- SQL --
    v_sql := ' MERGE INTO c_e206d e206'
           ||'   USING '
           ||'    (SELECT t1.ccn '
           ||'          , t1.budget_group '
           ||'          , t1.prod_date '
           ||'          , t1.machine_num '
           ||'          , t1.item '
           ||'          , t1.revision '
           ||'          , t1.small_value '
           ||'          , t1.large_value '
           ||'          , SUM(t1.out_value) as out_value_sum '
           ||'     FROM ( ';

    v_sql1 := '           SELECT res.ccn '
           ||'                 , res.budget_group '
           ||'                 , res.prod_date '
           ||'                 , res.machine_num '
           ||'                 , res.item '
           ||'                 , res.revision '
           ||'                 , :v_bind_pos01001 AS small_value '
           ||'                 , :v_bind_pos01002 AS large_value '
           ||'                 ,  ' || rec2.characters_short2 ||   ' AS out_value '
           ||'            FROM zv_c_u205d u205d'
           ||'              INNER JOIN '||  rec2.characters_short1 ||' res '
           ||'              ON  u205d.ccn          = res.ccn'
           ||'              AND u205d.budget_group = res.budget_group'
--         ||'              AND u205d.machine_num  = res.machine_num'                         -- 練合の材料は全号機共通
           ||'              AND u205d.prod_date    = res.prod_date'
--           ||'              AND u205d.ope_seq      = res.zone_cd  '   
           ||'              AND  u205d.ope_seq     = ( SELECT free_num2 '                       -- ゾーンコードから工程順序に変換
           ||'                                          FROM c_a120d '
           ||'                                         WHERE ccn         = :v_bind_pos01003'
           ||'                                           AND div_no      = '''|| c_zone_num_change_code ||''''
           ||'                                           AND free_alpha2 = res.zone_cd )'
           ||'            WHERE u205d.ccn          = :v_bind_pos01004 '
           ||'            AND   u205d.link_flg     = :v_bind_pos01005 ';

    v_sql2 := '         )t1 GROUP BY t1.ccn '
           ||'                     , t1.budget_group '
           ||'                     , t1.prod_date '
           ||'                     , t1.machine_num '
           ||'                     , t1.item '
           ||'                     , t1.revision '
           ||'                     , t1.small_value '
           ||'                     , t1.large_value '
           ||'    ) u205res ';

    v_sql3 := '  ON( e206.ccn                  = u205res.ccn'
           ||'   AND e206.budget_group         = u205res.budget_group'
           ||'   AND e206.line                 = u205res.machine_num'
           ||'   AND e206.prod_date            = u205res.prod_date'
           ||'   AND e206.item                 = u205res.item'
           ||'   AND e206.revision             = u205res.revision'
           ||'   AND e206.good_out_small_class = u205res.small_value' 
           ||'     )'
           ||' WHEN MATCHED THEN'
           ||'   UPDATE SET'
           ||'       e206.good_out_large_class = u205res.large_value '
           ||'     , e206.loss_defect_qty      = e206.loss_defect_qty + u205res.out_value_sum '                   --不良数
           ||'     , e206.lock_date            = :v_bind_pos02001 '
           ||'     , e206.lock_time            = :v_bind_pos02002 '
           ||'     , e206.update_dtm           = :v_bind_pos02003 '
           ||'     , e206.update_program       = :v_bind_pos02004 '
           ||'     , e206.update_id            = :v_bind_pos02005 '  
           ||'  WHERE u205res.out_value_sum IS NOT NULL ';

    v_sql4 :='  WHEN NOT MATCHED THEN'
           ||'   INSERT '
           ||'     ( ccn'
           ||'     , budget_group'
           ||'     , line'
           ||'     , prod_date'
           ||'     , item'
           ||'     , revision'
           ||'     , good_out_small_class'
           ||'     , good_out_large_class'
           ||'     , loss_defect_qty'
           ||'     , lock_date'
           ||'     , lock_time'
           ||'     , insert_dtm'
           ||'     , insert_program'
           ||'     , insert_id'
           ||'     , update_dtm'
           ||'     , update_program'
           ||'     , update_id'
           ||'     ) VALUES ('
           ||'       u205res.ccn'
           ||'     , u205res.budget_group'
           ||'     , u205res.machine_num '    --machine_num >> line
           ||'     , u205res.prod_date'
           ||'     , u205res.item'
           ||'     , u205res.revision'
           ||'     , u205res.small_value'
           ||'     , u205res.large_value'
           ||'     , u205res.out_value_sum'
           ||'     , :v_bind_pos03001 '
           ||'     , :v_bind_pos03002 '
           ||'     , :v_bind_pos03003 '
           ||'     , :v_bind_pos03004 '
           ||'     , :v_bind_pos03005 '
           ||'     , :v_bind_pos03006 '
           ||'     , :v_bind_pos03007 '
           ||'     , :v_bind_pos03008 '
           ||'     ) '
           ||' WHERE u205res.out_value_sum IS NOT NULL ';

/*
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
     C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
*/

     -- 動的SQL実行
     execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3 || v_sql4
       using 
           -- 01XXXグループ
           v_bind_characters_short3
         , v_bind_characters_short4
         , v_bind_ccn
         , v_bind_ccn
         , v_bind_link_flg

           -- 02XXXグループ
         , v_bind_lock_date
         , v_bind_lock_time
         , v_bind_update_dtm
         , v_bind_update_program
         , v_bind_update_id

           -- 03XXXグループ
         , v_bind_lock_date
         , v_bind_lock_time
         , v_bind_insert_dtm
         , v_bind_insert_program
         , v_bind_insert_id
         , v_bind_update_dtm
         , v_bind_update_program
         , v_bind_update_id
         ;


/*
    g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
*/
    v_count:=  v_count + SQL%ROWCOUNT ;

  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_bad_loss_material;


/* 2015-08-31  FW)YONEYAMA  del-start     V1.006 */
--/*******************************************************************************
--  タイプ : プロシジャ
--  機能   : 作業日報出庫指示情報削除
--  概要   : 作業日報出庫指示情報を削除する
--  名前   : pr_delete_u236d
----------------------------------------------------------------------------------
--  パラメタ一覧
--    p_ccn        : IN  会社コード
--*******************************************************************************/
--PROCEDURE pr_delete_u236d(
--    p_ccn         IN  VARCHAR2
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
--BEGIN
--
--  -- 実行中プロシジャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_delete_u236d';
--
--  DELETE
--    FROM  c_u236d
--   WHERE 
--     (   c_u236d.ccn                -- 会社コード
--       , c_u236d.ship_date          -- 出庫日
--       , c_u236d.budget_group_from  -- 出庫元予算単位コード
--     ) IN
--     (
--       SELECT
--           zv_c_u205d.ccn          AS ccn
--         , zv_c_u205d.prod_date    AS ship_date
--         , zv_c_u205d.budget_group AS budget_group_from
--       FROM  zv_c_u205d 
--       WHERE  zv_c_u205d.ccn          = p_ccn
--         AND  zv_c_u205d.link_flg     = c_edit_target
--       
--     )
--  ;
--
--  g_buffer := '作業日報出庫指示情報[C_U236D]を削除：' || TO_CHAR( SQL%ROWCOUNT) || '件';
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--  -- 実行中プロシジャ名を復元
--  g_active_proc := v_save_active_proc;
--
--  RETURN;
--
--EXCEPTION
--
--  WHEN OTHERS THEN
--
--    RAISE;
--
--END pr_delete_u236d;
--
--
--/*******************************************************************************
--  タイプ : プロシジャ
--  機能   : 作業日報出庫指示情報追加
--  概要   : 作業日報出庫指示情報を追加する 
--  名前   : pr_add_u236d
----------------------------------------------------------------------------------
--  パラメタ一覧
--    p_ccn        : IN  会社コード
--*******************************************************************************/
--PROCEDURE pr_add_u236d(
--    p_ccn         IN  VARCHAR2
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
--BEGIN
--
--  -- 実行中プロシジャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_add_u236d';
--  
--   -------------------
--  -- 登録          --
--  -------------------
--  INSERT INTO c_u236d       -- [作業日報出庫指示情報]
--    (    ccn                            -- 会社コード
--       , ship_date                      -- 出庫日
--       , budget_group_from              -- 出庫元予算単位コード
--       , rtg_line_from                  -- 出庫元ラインコード
--       , operation_from                 -- 出庫元工程コード
--       , machine_num                    -- 出庫元号機番号
--       , item                           -- 品目番号
--       , revision                       -- 版数
--       , type_                          -- 品種タイプ
--       , car                            -- 車種
--       , budget_group_to                -- 出庫先予算単位コード
--       , qty                            -- 送り数
--       , zone_from                      -- 出庫元ゾーンコード
--       , hpl                            -- 電池区分コード
--       , user_alpha1                    -- ユーザ英字１
--       , user_alpha2                    -- ユーザ英字２
--       , user_alpha3                    -- ユーザ英字３
--       , user_num1                      -- ユーザ数字１
--       , user_num2                      -- ユーザ数字２
--       , user_num3                      -- ユーザ数字３
--       , user_date                      -- ユーザ日付
--       , user_time                      -- ユーザ時間
--       , lock_date                      -- タイムスタンプ日付
--       , lock_time                      -- タイムスタンプ時刻
--       , insert_dtm                     -- データ登録日時
--       , insert_program                 -- データ登録元プログラム
--       , insert_id                      -- データ登録元リソース
--       , update_dtm                     -- データ更新日時
--       , update_program                 -- データ更新元プログラム
--       , update_id                      -- データ更新元リソース
--    ) 
--    SELECT
--         zv_c_u206d.ccn                                -- 会社コード
--       , zv_c_u206d.prod_date                          -- 出庫日
--       , zv_c_u206d.budget_group                       -- 出庫元予算単位コード
--       , c_glovia_null_string                          -- 出庫元ラインコード
--       , zv_c_u206d.function_                          -- 出庫元工程コード
--       , zv_c_u206d.machine_num                        -- 出庫元号機番号
--       /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
--       --, c_a120d.free_alpha1
--       --, c_a120d.free_alpha2
--       , zv_c_u206d.item                               -- 品目番号
--       , zv_c_u206d.revision                           -- 版数
--       /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
--       , c_glovia_null_string                          -- 品種タイプ
--       , c_glovia_null_string                          -- 車種
--       , c_a120d.free_alpha3                           -- 出庫先予算単位コード
--       /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
--       --,   (   zv_c_u206d.act_qty02
--       --      + zv_c_u206d.trans_qty01
--       --      + zv_c_u206d.defect_qty01
--       --    ) 
--       --    * NVL( c_a120d.free_num1, 0)
--       --  + (   zv_c_u206d.act_qty01
--       --      * NVL( c_a120d.free_num2, 0)
--       --     )
--       /* 2015-03-06  FW)YONEYAMA  update-start  V1.004 */
--       --, ROUND( ( zv_c_u206d.act_qty02 - zv_c_u206d.loss_qty01 ) * NVL( c_a120d.free_num1, 0)
--       --           + zv_c_u206d.act_qty01 * NVL( c_a120d.free_num2, 0), 4) 
--       , ROUND( ( zv_c_u206d.act_qty02 - zv_c_u206d.loss_qty01 - zv_c_u206d.trans_qty01
--                  - zv_c_u206d.defect_qty01 ) * NVL( c_a120d.free_num1, 0)
--                  + zv_c_u206d.act_qty01 * NVL( c_a120d.free_num2, 0), 4)    -- 送り数
--       /* 2015-03-06  FW)YONEYAMA  update-end    V1.004 */
--       /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
--       , c_x107d.code_key2                             -- 出庫元ゾーンコード
--       , c_glovia_null_string                          -- 電池区分コード
--       , c_glovia_null_string                          -- ユーザ英字１
--       , c_glovia_null_string                          -- ユーザ英字２
--       , c_glovia_null_string                          -- ユーザ英字３
--       , 0                                             -- ユーザ数字１
--       , 0                                             -- ユーザ数字２
--       , 0                                             -- ユーザ数字３
--       , NULL                                          -- ユーザ日付
--       , c_glovia_null_string                          -- ユーザ時間
--       , TRUNC(SYSDATE)                                -- タイムスタンプ日付
--       , TO_CHAR(SYSDATE , 'HH24MISS')                 -- タイムスタンプ時刻
--       , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ登録日時
--       , c_program_name                                -- データ登録元プログラム
--       , c_resource_id                                 -- データ登録元リソース
--       , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
--       , c_program_name                                -- データ更新元プログラム
--       , c_resource_id                                 -- データ更新元リソース
--    FROM  zv_c_u205d 
--      INNER JOIN  zv_c_u206d
--        ON    zv_c_u205d.ccn          = zv_c_u206d.ccn
--          AND zv_c_u205d.budget_group = zv_c_u206d.budget_group
--          AND zv_c_u205d.prod_date    = zv_c_u206d.prod_date
--          AND zv_c_u205d.ope_seq      = zv_c_u206d.ope_seq
--      INNER JOIN  c_a120d
--        ON    c_a120d.ccn             = zv_c_u206d.ccn
--          AND c_a120d.div_no          = c_batch_para_code
--          AND c_a120d.div_dtl_no      = zv_c_u206d.budget_group
--      LEFT OUTER JOIN  c_x107d
--        ON
--              c_x107d.ccn          = p_ccn
--          AND c_x107d.mas_loc      = c_mas_loc_all
--          AND c_x107d.code_key1    = c_code_key3
--    WHERE  zv_c_u205d.ccn          = p_ccn
--      AND  zv_c_u205d.link_flg     = c_edit_target
--    ;
--
--  g_buffer := '作業日報出庫指示情報[C_U236D]を追加：' || TO_CHAR( SQL%ROWCOUNT) || '件';
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--  -- 実行中プロシジャ名を復元
--  g_active_proc := v_save_active_proc;
--
--  RETURN;
--
--EXCEPTION
--
--  WHEN OTHERS THEN
--
--    -- 作業日報出庫指示情報追加エラー
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0185, c_message_E0185);
--    g_buffer := '会社コード：' || p_ccn;
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--    RAISE;
--
--END pr_add_u236d;
/* 2015-08-31  FW)YONEYAMA  del-end       V1.006 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索して、後続バッチ呼び出し
  名前   : pr_budget_batchs
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_budget_batchs(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn         IN  VARCHAR2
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

    -- 材料消費を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示を呼ぶ 
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）を呼ぶ');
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


END C_E0302Q;
/
