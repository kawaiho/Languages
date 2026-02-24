CREATE OR REPLACE PACKAGE GLOVIA.C_E0301Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（源泉‐正極）バッチ
  概要   : 
  名前   : C_E0301Q
  履歴   : 
    2014-02-18  FW)SAKUMA    新規作成  V1.001
    2015-01-06  FW)YONEYAMA  更新      V1.002
         ・生産計画・生産実績を品番毎にサマリーする処理に修正
    2015-08-18  FW)YONEYAMA  更新      V1.003
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.004
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0301q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0301Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0301Q AS
    
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0301Q';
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
  c_messageid_E0182         CONSTANT VARCHAR2(10)  := 'E0182';  
  c_message_E0182           CONSTANT VARCHAR2(100) := '生産計画[C_E207D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(150) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(150) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1) := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1) := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1) := '2';      -- 反映処理中

  c_plus_code               CONSTANT VARCHAR2(6) := 'A03003'; -- 正極活物質区分
  c_zone_num_change_code    CONSTANT VARCHAR2(6) := 'U01001'; -- ゾーンコード→コード順序への変換
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- 汎用マスタ用  MAS_LOC(ALL)
  c_proc_st_true            CONSTANT VARCHAR2(1) := '1';      -- 承認済み

  c_code_key1_a             CONSTANT VARCHAR2(30) := 'ZONE_POS_PLATE';         -- 正極基板のゾーンコードを取得するためのキー
  c_code_key1_b             CONSTANT VARCHAR2(30) := 'ZONE_POS_POURING';       -- 正極充填のゾーンコードを取得するためのキー
  c_code_key1_c             CONSTANT VARCHAR2(30) := 'ZONE_POS_SINGLE_PLATE';  -- 正極単板のゾーンコードを取得するためのキー
  c_code_key1_d             CONSTANT VARCHAR2(30) := 'ZONE_POS_SEPA';          -- 正極セパのゾーンコードを取得するためのキー
  /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
  c_code_key1_e             CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';      -- 日報承認コードを取得するためのキー
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  --カーソル データを取得する。
  CURSOR cur_edit_repo(
    x_ccn         VARCHAR2
    )
  IS
  SELECT   repo.ccn
         , repo.budget_group
         , repo.prod_date
    FROM  zv_c_u201d repo
    WHERE repo.ccn         = x_ccn
    AND   repo.link_flg    = c_link_target
    GROUP BY
        repo.ccn
      , repo.budget_group
      , repo.prod_date
  ;

  --カーソル データを取得する。
  CURSOR cur_budget_group(
    x_ccn         VARCHAR2
    )
  IS
  SELECT   repo.budget_group
         , repo.ope_seq
    FROM zv_c_u201d repo
    WHERE repo.ccn        = x_ccn
    AND  repo.link_flg    = c_edit_target
    GROUP BY
        budget_group
      , repo.ope_seq
    ORDER BY 
      repo.ope_seq ASC
  ;

   --カーソル データを取得する。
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
                             WHERE ccn        = x_ccn
                               AND mas_loc    = c_mas_loc_all
                               AND code_key1 IN (   c_code_key1_a
                                                  , c_code_key1_b
                                                  , c_code_key1_c
                                                  , c_code_key1_d
                                                )                     -- 源泉正極の予算単位コード(源泉正極練合は除く）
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
                                    a.budget_group ASC
                                  , a.lock_date DESC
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
                                 AND posting_date >= TRUNC( TO_DATE( target_min_ym , 'YYYYMM' ) )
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
       /** 締年月～バッチ起動年月日の年月の仕掛品収支表・材料収支表テーブルで予算単位毎に最も早く更新された日付 **/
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

  CURSOR cur_c_x107d_2ndkey(                      -- 対象となるcodekey2のカーソル
      x_ccn         VARCHAR2
    , x_mas_loc     VARCHAR2
    , x_code_key1   VARCHAR2
  )
  IS
    SELECT 
       code_key2
     , characters_short1
     , characters_short2
     , characters_short3
     , characters_short4
    FROM
      c_x107d
    WHERE
          c_x107d.ccn       = x_ccn
      AND c_x107d.mas_loc   = x_mas_loc
      AND c_x107d.code_key1 = x_code_key1
      AND c_x107d.characters_short3 <> c_glovia_null_string
    ORDER BY
      code_key2
  ;

  /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
  --カーソル データを取得する。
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
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------          -- 関数定義
  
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

  /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
      p_ccn         IN  VARCHAR2
    );

  -- 設備稼働実績追加、更新処理
  PROCEDURE pr_regist_equipwork(
      p_ccn         IN  VARCHAR2
    );

  -- 勤務時間実績追加、更新処理
  PROCEDURE pr_regist_officework(
      p_ccn         IN  VARCHAR2
    );
    
  -- 生産計画追加、更新処理
  PROCEDURE pr_regist_plan(
      p_ccn         IN  VARCHAR2
    );

  -- 生産実績情報追加、更新処理
  PROCEDURE pr_regist_prod(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績(仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );
    
  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
      p_ccn         IN  VARCHAR2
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
  機能   : 日報正規テーブル反映(源泉‐正極）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0301q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0301q_main(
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
  g_active_proc := 'fn_E0301q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.004 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.004 */
  
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力                                                --パラメータも示す
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';  
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_jobcode, p_execute_datetime, p_log_directory, p_ccn ); --引数追加

  IF v_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力  （必ず）  最後にend
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了ログを出力  （必ず）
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

END fn_E0301q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグ：連携対象→反映処理中→（処理）→連携対象外              
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名

  v_ret               NUMBER(10) := 0;          -- 戻り値      

BEGIN

  -- 実行中プロシジャ名を退避、設定      --Exception 起きたときに表示されるように
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN
    
    /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
    -- 日報承認追加、更新処理  
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
    
    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );
    
    -- 設備稼働実績追加、更新処理  
    pr_regist_equipwork( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );
    
    -- 生産計画追加、更新処理
    pr_regist_plan( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    -- 不良・ロス実績(仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );
    
    -- 不良・ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn );
    
    -- 後続バッチ処理の呼び出し処理  
    pr_budget_batchs( p_jobcode 
                    , p_execute_datetime  
                    , p_log_directory
                    , p_ccn );
    
    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  -- peve入出庫・棚卸変更分の収支表再作成処理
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
function fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_count               NUMBER(10) := 0;          -- 件数カウント
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -- ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
  FOR  rec IN cur_edit_repo(p_ccn)
  LOOP
    UPDATE zv_c_u201d SET
      link_flg       = c_edit_target,
      lock_date      = TRUNC(SYSDATE),
      lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
      update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      update_program = c_program_name,
      update_id      = c_resource_id
    --WHERE  link_flg  = c_link_target
    --  AND        ccn = p_ccn
      WHERE
            ccn          = rec.ccn
        AND budget_group = rec.budget_group
        AND prod_date    = rec.prod_date
    ;
    v_count := v_count + 1;
  END LOOP;

  g_buffer := '連携フラグ更新=1　→　=2：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_count;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'エラーレコード：' || v_count || '件目';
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

  UPDATE zv_c_u201d SET
    link_flg       = c_no_link,
    lock_date      = TRUNC(SYSDATE),
    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    update_program = c_program_name,
    update_id      = c_resource_id
  WHERE  LINK_FLG  = c_edit_target
    AND  CCN       = p_ccn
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


/* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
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
                   zv_c_u201d  b
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = b.machine_num
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_code_key1_e )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.machine_num '          -- 号機
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , NVL( c.div_dtl_no, ''' || c_glovia_null_string || ''' )    AS daily_report_cd '  -- 日報コード
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u201d  b '
          || '        LEFT OUTER JOIN '
          || '          c_a120d  c '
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
          || '      AND  a.line            = work.machine_num '       -- ラインコード(号機)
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
          || '      , work.machine_num '          -- ラインコード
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
/* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */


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
      repo.machine_num,
      repo.prod_date,
      repo.mach_capa01
    FROM zv_c_u201d repo
    WHERE repo.ccn        = p_ccn
    AND  repo.link_flg    = c_edit_target
    ) u201
   ON(e201.ccn          = u201.ccn
  AND e201.budget_group = u201.budget_group
  AND e201.line         = u201.machine_num
  AND e201.prod_date    = u201.prod_date
   )
WHEN MATCHED THEN
  UPDATE SET
    e201.mach_capa = u201.mach_capa01,  --設備能力（MCT)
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
    mach_capa,
    lock_date,
    lock_time,
    update_dtm,     
    update_program,
    update_id,     
    insert_dtm,
    insert_program,
    insert_id
    )
  VALUES (
    u201.ccn,
    u201.budget_group,
    u201.machine_num,     --machine_num >> line
    u201.prod_date,
    u201.mach_capa01,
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
  機能   : 設備稼働実績へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、設備稼働実績へ反映
  名前   : pr_regist_equipwork
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_equipwork(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                 VARCHAR2(2000);           -- 動的SQL使用
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
    repo.ccn,
--  repo.budget_group,
    repo.ope_seq
--  repo.prod_date,
--  repo.machine_num
  FROM zv_c_u201d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  GROUP BY
    repo.ccn,
    repo.ope_seq
  ;

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_equipwork');
  --debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';
 

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u201d
                   WHERE  zv_c_u201d.ccn          = c_e203d.ccn
                   AND    zv_c_u201d.budget_group = c_e203d.budget_group
                   AND    zv_c_u201d.machine_num  = c_e203d.line
                   AND    zv_c_u201d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u201d.ccn          = p_ccn
                   AND    zv_c_u201d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
  
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U201D_' || rec.ope_seq || '_TIME_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    --debug*/
      
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
  
    -- 設備稼働実績[C_E203D]へ追加または更新
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'equipwork INNER LOOP');
  --debug*/

      v_count:=  v_count+1 ;
  
      v_sql := 'MERGE INTO c_e203d e203'
             ||'  USING (SELECT repo.ccn,'
             ||'    repo.budget_group,'
             ||'    repo.prod_date,'
             ||'    repo.machine_num,'
             ||     rec2.characters_short2 || ' as time_value' 
             ||'  FROM '||  rec2.characters_short1 ||' repo'
             ||'  WHERE repo.ccn          = '''|| p_ccn ||''''
--           ||'  AND  repo.budget_group  = '''|| rec.budget_group ||''''
--           ||'  AND  repo.prod_date     = '''|| rec.prod_date ||''''
--           ||'  AND  repo.machine_num   = '''|| rec.machine_num ||''''
             ||'  AND  repo.ope_seq       = '''|| rec.ope_seq ||''''
             ||'  AND  repo.link_flg      = '''|| c_edit_target ||''''
             ||'  ) u201'
             ||'  ON(e203.ccn              = u201.ccn'
             ||'  AND e203.budget_group     = u201.budget_group'
             ||'  AND e203.line             = u201.machine_num'
             ||'  AND e203.prod_date        = u201.prod_date'
             ||'  AND e203.time_small_class = '''|| rec2.characters_short3 ||'''' 
             ||'  )'
             ||'  WHEN MATCHED THEN'
             ||'    UPDATE SET'
             ||'      e203.time      = e203.time + u201.time_value, '                   --時間（分)
             ||'      lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'      lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'      update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      update_program = '''|| c_program_name  ||''','
             ||'      update_id      = '''|| c_resource_id ||'''';
     v_sql2 :='   WHEN NOT MATCHED THEN'
             ||'    INSERT ('
             ||'      ccn,'
             ||'      budget_group,'
             ||'      line,'
             ||'      prod_date,'
             ||'      time_small_class,'
             ||'      time,'
             ||'      lock_date,'
             ||'      lock_time,'
             ||'      update_dtm,'
             ||'      update_program,'
             ||'      update_id,'
             ||'      insert_dtm,'
             ||'      insert_program,'
             ||'      insert_id'
             ||'     )'
             ||'    VALUES ('
             ||'      u201.ccn,'
             ||'      u201.budget_group,'
             ||'      u201.machine_num, '    --machine_num >> line
             ||'      u201.prod_date,'
             ||'      '''|| rec2.characters_short3 ||''','
             ||'      u201.time_value,'
             ||'      '''|| TRUNC(SYSDATE) ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      '''|| c_program_name ||''','
             ||'      '''|| c_resource_id ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      '''|| c_program_name ||''','
             ||'      '''|| c_resource_id ||''''
             ||'    )';
             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      --debug*/
      execute immediate v_sql || v_sql2;

    END LOOP;

  END LOOP;


  g_buffer := '設備稼働実績[C_E203D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_equipwork;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 勤務時間実績[C_E204D]へ追加または更新
  概要   : 処理対象取得（勤務時間実績）で取得したデータを、勤務時間実績[C_E204D]へ反映   
  名前   : pr_regist_officework
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_officework(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_officework';


  -- 勤務時間実績[C_E204D]へ追加または更新
MERGE INTO c_e204d e204
  USING (SELECT repo.ccn,
    repo.budget_group,
    repo.machine_num,   -- > ( line )
    repo.prod_date,
    repo.office_min01,
    repo.office_min02,
    repo.office_min03
  FROM zv_c_u201d repo
  WHERE repo.ccn        = p_ccn
  AND  repo.link_flg    = c_edit_target
  ) u201
   ON(e204.ccn          = u201.ccn
  AND e204.budget_group = u201.budget_group
  AND e204.line         = u201.machine_num
  AND e204.prod_date    = u201.prod_date
  )
WHEN MATCHED THEN
  UPDATE SET
    e204.time      = u201.office_min01 + u201.office_min02 + u201.office_min03,  --勤務時間合計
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
    time,
    lock_date,
    lock_time,
    update_dtm,     
    update_program,
    update_id,     
    insert_dtm,
    insert_program,
    insert_id
    )
  VALUES (
    u201.ccn,
    u201.budget_group,
    u201.machine_num,     --machine_num >> line
    u201.prod_date,
    u201.office_min01 + u201.office_min02 + u201.office_min03,                   --勤務時間合計
    TRUNC(SYSDATE),
    TO_CHAR(SYSDATE , 'HH24MISS'),
    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    c_program_name,
    c_resource_id,
    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    c_program_name,
    c_resource_id
  );
  g_buffer := '勤務時間実績[C_E204D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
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
  機能   : 生産計画[C_E207D]へ追加または更新
  概要   : 処理対象取得（生産計画）で取得したデータを、生産計画[C_E207D]へ反映
  名前   : pr_regist_plan
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_plan(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_plan';
 

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e207d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u201d
                   WHERE  zv_c_u201d.ccn          = c_e207d.ccn
                   AND    zv_c_u201d.budget_group = c_e207d.budget_group
                   AND    zv_c_u201d.machine_num  = c_e207d.line
                   AND    zv_c_u201d.prod_date    = c_e207d.prod_date
                   AND    zv_c_u201d.ccn          = p_ccn
                   AND    zv_c_u201d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産計画[C_E207D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  -- 生産計画[C_E207D]へ追加または更新
MERGE INTO c_e207d e207
  USING (SELECT res.ccn,
    res.budget_group,
    res.prod_date,
    res.machine_num,
    res.item,
    res.revision,
  /* 2015-01-06  FW)YONEYAMA  update-start  V1.002 */
    --res.prod_qty
    SUM( res.prod_qty) AS prod_qty
  /* 2015-01-06  FW)YONEYAMA  update-end    V1.002 */
  FROM zv_c_u201d repo
  INNER JOIN zv_c_u202d res   
  ON  repo.ccn          = res.ccn
  AND repo.budget_group = res.budget_group
  AND repo.ope_seq      = res.ope_seq
  AND repo.machine_num  = res.machine_num
  AND repo.prod_date    = res.prod_date
  WHERE repo.ccn        = p_ccn
  AND  repo.link_flg    = c_edit_target
  /* 2015-01-06  FW)YONEYAMA  add-start     V1.002 */
  GROUP BY
    res.ccn,
    res.budget_group,
    res.prod_date,
    res.machine_num,
    res.item,
    res.revision
  /* 2015-01-06  FW)YONEYAMA  add-end       V1.002 */
  ) u201202
   ON(e207.ccn          = u201202.ccn
  AND e207.budget_group = u201202.budget_group
  AND e207.line         = u201202.machine_num
  AND e207.prod_date    = u201202.prod_date
  AND e207.item         = u201202.item
  AND e207.revision     = u201202.revision
   )
WHEN MATCHED THEN
  UPDATE SET
    prod_qty       = u201202.prod_qty ,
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
    item,
    revision ,
    prod_qty,
    lock_date,
    lock_time,
    update_dtm,     
    update_program,
    update_id,     
    insert_dtm,
    insert_program,
    insert_id
    )
  VALUES (
    u201202.ccn,
    u201202.budget_group,
    u201202.machine_num,
    u201202.prod_date,
    u201202.item,
    u201202.revision ,
    u201202.prod_qty,
    TRUNC(SYSDATE),
    TO_CHAR(SYSDATE , 'HH24MISS'),
    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    c_program_name,
    c_resource_id,
    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    c_program_name,
    c_resource_id
  );


  g_buffer := '生産計画[C_E207D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産計画更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0182, c_message_E0182);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_plan;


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
  v_sql1                VARCHAR2(1000);           -- 動的SQL使用
  v_sql2                VARCHAR2(1000);           -- 動的SQL使用
  v_sql3                VARCHAR2(1000);           -- 動的SQL使用
  v_sql4                VARCHAR2(1000);           -- 動的SQL使用
  v_sql5                VARCHAR2(1000);           -- 動的SQL使用
  v_sql6                VARCHAR2(1000);           -- 動的SQL使用
  v_sql7                VARCHAR2(1000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
  v_plus_class          VARCHAR2(20);             -- 正極活物質区分
  v_type_memo           VARCHAR2(10);             -- 通称名

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT DISTINCT
    res.ccn,
    res.budget_group,
    res.prod_date,
    res.ope_seq,
    res.machine_num,
    res.item,
    res.revision,
    /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
    repo.mach_capa01    -- 設備能力01
    /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
  FROM zv_c_u201d repo
  INNER JOIN zv_c_u202d res
  ON  repo.ccn          = res.ccn
  AND repo.budget_group = res.budget_group
  AND repo.machine_num  = res.machine_num
  AND repo.prod_date    = res.prod_date
  AND repo.ope_seq      = res.ope_seq
  WHERE repo.ccn        = p_ccn
   AND  repo.link_flg    = c_edit_target
  ;

BEGIN
  v_count:=0;
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u201d
                   WHERE  zv_c_u201d.ccn          = c_e205d.ccn
                   AND    zv_c_u201d.budget_group = c_e205d.budget_group
                   AND    zv_c_u201d.machine_num  = c_e205d.line
                   AND    zv_c_u201d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u201d.ccn          = p_ccn
                   AND    zv_c_u201d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
  /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_prod INNER LOOP');
  --debug*/
    -- 通称を v_type_memo に得る
    v_plus_class := ' ';
   
    BEGIN
    SELECT user_alpha2 INTO v_plus_class
      FROM c_a105d 
      WHERE           ccn=rec.ccn
      AND            item=rec.item
      AND        revision=rec.revision 
      AND NOT user_alpha2=' ';            --(1) c_a105d 検索
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
       v_plus_class := ' ';
    END;
    
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'v_plus_class:'||v_plus_class);
    --debug*/

    IF v_plus_class IS NULL THEN
      v_type_memo := ' ';  --通称なし
    ELSE
      IF LENGTH(v_plus_class) < 2 THEN
        v_type_memo := ' ';  --通称なし
      ELSE                                --(2) c_a120d 検索
        BEGIN
        SELECT free_alpha1 INTO v_type_memo
          FROM c_a120d
          WHERE      ccn = rec.ccn
          AND     div_no = c_plus_code  --'A03003'
          AND div_dtl_no = SUBSTR(v_plus_class,1,2);   
        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            v_type_memo := ' ';        
        END;
        IF v_type_memo IS NULL THEN
          v_type_memo := ' ';  --通称なし
        END IF ;
      END IF ;
    END IF ;
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'v_type_memo:'||v_type_memo);
    --debug*/

    -- 動的SQL作成

      v_sql1:= 'MERGE INTO c_e205d e205'
             ||'  USING ( '
             ||'    SELECT '
             ||'      res.ccn, '
             ||'      res.budget_group, '
             ||'      res.prod_date, '
             ||'      res.machine_num, '
             ||'      res.item, '
             ||'      res.revision, '
             ||'      '''|| v_type_memo ||''','
             /* 2015-01-06  FW)YONEYAMA  update-start  V1.002 */
             --||'  res.act_qty01,'
             ||'      SUM( res.act_qty01 ) AS act_qty01, '
             /* 2015-01-06  FW)YONEYAMA  update-end    V1.002 */
             --||'  ostsum.out_value  '
             ||'      min_res.min_line, '                             -- 完成実績の最小ライン
             ||'      NVL( ostsum.out_value, 0) AS out_value,      '  -- 送り数
             /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
             ||'      SUM( res.trans_qty01 ) AS trans_qty01, '        -- 振替数量01
             ||'      SUM( res.trans_qty02 ) AS trans_qty02, '        -- 振替数量02
             ||'      SUM( res.trans_qty03 ) AS trans_qty03, '        -- 振替数量03
             ||'      SUM( res.trans_qty04 ) AS trans_qty04, '        -- 振替数量04
             ||'      SUM( res.trans_qty05 ) AS trans_qty05, '        -- 振替数量05
             ||'      ' || rec.mach_capa01 || ' AS mach_capa ';      -- タクト
             /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
      v_sql2 :='FROM zv_c_u202d res'
             ||'  LEFT OUTER JOIN (' --c_u236d
             ||'    SELECT '
             ||'      ost.ccn, '
             ||'      ost.ship_date,'
             ||'      ost.budget_group_from,'
             ||'      ost.item,'
             ||'      ost.revision,'
             ||'      ost.zone_from,'
             ||'      SUM(ost.qty) as out_value'
             ||'    FROM zv_c_u236d ost'
             ||'    WHERE  ost.ccn = '''|| p_ccn ||''''
             ||'      AND  ost.budget_group_from = '''|| rec.budget_group ||''''
             ||'      AND  ost.ship_date = '''|| rec.prod_date ||''''
             ||'      AND  ost.item = '''|| rec.item ||''''
             ||'      AND  ost.revision = '''|| rec.revision ||''''
             ||'    GROUP BY ost.ccn,'
             ||'      ost.ship_date,'
             ||'      ost.budget_group_from,'
             ||'      ost.item,'
             ||'      ost.revision,'
             ||'      ost.zone_from'
             ||'  ) ostsum' 
             ||'  ON res.ccn            = ostsum.ccn'
             ||'  AND res.budget_group  = ostsum.budget_group_from'
             ||'  AND res.prod_date     = ostsum.ship_date';
     v_sql3 := '  INNER JOIN '
             ||'    ( SELECT a.ccn,'
             ||'             a.budget_group,'
             ||'             a.prod_date,'
             ||'             a.item,'
             ||'             a.revision,'
             ||'             MIN( a.machine_num ) AS min_line,'
             ||'             a.ope_seq'
             ||'      FROM '
             ||'        zv_c_u202d a'
             ||'        INNER JOIN '
             ||'          zv_c_u201d b '
             ||'          ON '
             ||'                 b.ccn = a.ccn '
             ||'            AND  b.budget_group = a.budget_group '
             ||'            AND  b.machine_num  = a.machine_num '
             ||'            AND  b.prod_date    = a.prod_date '
             ||'            AND  b.ope_seq      = a.ope_seq '
             ||'      WHERE '
             ||'             b.ccn      = ''' || p_ccn || ''''
             ||'        AND  b.link_flg = ''' || c_edit_target|| ''''
             ||'      GROUP BY a.ccn,'
             ||'               a.budget_group,'
             ||'               a.prod_date,'
             ||'               a.item,'
             ||'               a.revision,'
             ||'               a.ope_seq';
    v_sql4 :=  '    ) min_res ' 
             ||'    ON min_res.ccn           = res.ccn'
             ||'   AND min_res.budget_group  = res.budget_group'
             ||'   AND min_res.prod_date     = res.prod_date'
             ||'   AND min_res.item          = res.item'
             ||'   AND min_res.revision      = res.revision'
             ||'   AND min_res.ope_seq       = res.ope_seq'
             ||'  WHERE res.ccn         = '''|| p_ccn ||''''
             ||'  AND  res.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  res.prod_date    = '''|| rec.prod_date ||''''
             ||'  AND  res.ope_seq      = '''|| rec.ope_seq ||'''' 
             ||'  AND  res.machine_num  = '''|| rec.machine_num ||''''
             ||'  AND  res.item         = '''|| rec.item ||''''
             ||'  AND  res.revision     = '''|| rec.revision ||''''
             /* 2015-01-06  FW)YONEYAMA  add-start     V1.002 */
             ||'  GROUP BY '
             ||'    res.ccn,'
             ||'    res.budget_group,'
             ||'    res.prod_date,'
             ||'    res.machine_num,'
             ||'    res.item,'
             ||'    res.revision,'
             ||'    '''|| v_type_memo ||''','
             ||'    min_res.min_line, '
             ||'    NVL( ostsum.out_value, 0), '
             /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
             ||'    ' || rec.mach_capa01 || '' ;
             /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
             /* 2015-01-06  FW)YONEYAMA  add-end       V1.002 */
     v_sql5 := ') resostsum'
             ||' ON(e205.ccn            = resostsum.ccn'
             ||'  AND e205.budget_group = resostsum.budget_group'
             ||'  AND e205.line         = resostsum.machine_num'
             ||'  AND e205.prod_date    = resostsum.prod_date'
             ||'  AND e205.item         = resostsum.item'
             ||'  AND e205.revision     = resostsum.revision'
             ||'   )'
             ||' WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'    e205.type_memo ='''||  v_type_memo ||''','
             ||'    e205.good_qty      = e205.good_qty     + resostsum.act_qty01, '
             ||'    e205.delivery_qty  = CASE WHEN resostsum.machine_num = resostsum.min_line  '
             ||'                           THEN  e205.delivery_qty + resostsum.out_value '
             ||'                           ELSE  e205.delivery_qty '
             ||'                         END, '
             /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
             ||'    e205.trans_qty     =   resostsum.trans_qty01  '
             ||'                         + resostsum.trans_qty02  '
             ||'                         + resostsum.trans_qty03  '
             ||'                         + resostsum.trans_qty04  '
             ||'                         + resostsum.trans_qty05, ';
     v_sql6 := '    e205.tact          =   resostsum.mach_capa,   '
             /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||'''' 
             ||' WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    type_memo,'
             ||'    good_qty,'
             ||'    delivery_qty,'
             /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
             ||'    trans_qty, '
             ||'    tact, '
             /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id'
             ||'   )';
     v_sql7 := '  VALUES ('
             ||'    resostsum.ccn,'
             ||'    resostsum.budget_group,'
             ||'    resostsum.machine_num, '    --machine_num >> line
             ||'    resostsum.prod_date,'
             ||'    resostsum.item,'
             ||'    resostsum.revision,'
             ||'    '''||  v_type_memo ||''','
             ||'    resostsum.act_qty01,'
             ||'    CASE WHEN resostsum.machine_num = resostsum.min_line  '
             ||'      THEN  resostsum.out_value  '
             ||'      ELSE  0 '
             ||'    END, '
             /* 2015-08-18  FW)YONEYAMA  add-start     V1.003 */
             ||'      resostsum.trans_qty01  '
             ||'    + resostsum.trans_qty02  '
             ||'    + resostsum.trans_qty03  '
             ||'    + resostsum.trans_qty04  '
             ||'    + resostsum.trans_qty05, '
             ||'    resostsum.mach_capa, '
             /* 2015-08-18  FW)YONEYAMA  add-end       V1.003 */
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  )'
             ;
             
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql6 : ' || v_sql6 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql7 : ' || v_sql7 );
    --debug*/
    
    -- 動的SQL実行
    execute immediate v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6 || v_sql7;

    v_count:=  v_count + SQL%ROWCOUNT ;

    /*debug 
    g_buffer := 'in_loop生産実績[C_E205D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --debug*/

  END LOOP;
  
  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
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
  機能   : 不良ロス実績へ追加または更新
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
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
   repo.ccn,
-- repo.budget_group,
   repo.ope_seq
-- repo.prod_date,
-- repo.machine_num
  FROM zv_c_u201d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  GROUP BY
   repo.ccn,
   repo.ope_seq
  ;


BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_proc_item');
  --debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';
 
  -------------------
  -- SQL           --       -- ここで仕掛、材料分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u201d
                   WHERE  zv_c_u201d.ccn          = c_e206d.ccn
                   AND    zv_c_u201d.budget_group = c_e206d.budget_group
                   AND    zv_c_u201d.machine_num  = c_e206d.line
                   AND    zv_c_u201d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u201d.ccn          = p_ccn
                   AND    zv_c_u201d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
  
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U202D_' || rec.ope_seq || '_GOOD_OUT_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    --debug*/
      
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
  
    -- 不良ロス実績[C_E206D]へ追加または更新
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
  --debug*/

  
      v_sql := 'MERGE INTO c_e206d e206'
             ||'  USING (SELECT t1.ccn, '
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.machine_num,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    SUM(t1.out_value) as out_value_sum,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  FROM (';
      v_sql1 := '  SELECT res.ccn,'
             ||'    res.budget_group,'
             ||'    res.prod_date,'
             ||'    res.machine_num,'
             ||'    res.item,'
             ||'    res.revision,'
             ||'    ' || rec2.characters_short2 || ' as out_value,'          
             ||'   '''|| rec2.characters_short3 || ''' as small_value,'          
             ||'   '''|| rec2.characters_short4 || ''' as large_value'          
             ||'  FROM zv_c_u201d repo'
             ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
             ||'   ON repo.ccn           = res.ccn'
             ||'  AND repo.budget_group  = res.budget_group'
             ||'  AND repo.machine_num   = res.machine_num'
             ||'  AND repo.prod_date     = res.prod_date'
             ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
--           ||'  AND  repo.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  repo.ope_seq      = '''|| rec.ope_seq || ''''
--           ||'  AND  repo.prod_date    = '''|| rec.prod_date ||''''
--           ||'  AND  repo.machine_num  = '''|| rec.machine_num ||''''
             ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
             
     v_sql2 := ' )t1 GROUP BY t1.ccn,'
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.machine_num,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  ) u201202 '
             ||'   ON(e206.ccn                  = u201202.ccn'
             ||'  AND e206.budget_group         = u201202.budget_group'
             ||'  AND e206.line                 = u201202.machine_num'
             ||'  AND e206.prod_date            = u201202.prod_date'
             ||'  AND e206.item                 = u201202.item'
             ||'  AND e206.revision             = u201202.revision'
             ||'  AND e206.good_out_small_class = u201202.small_value' 
 --            ||'  AND u201202.out_value_sum IS NOT NULL' 
             ||'   )'
             ||'      WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'     e206.good_out_large_class  = u201202.large_value,'
             ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u201202.out_value_sum, '                   --不良数
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||''''  
             ||'  WHERE u201202.out_value_sum IS NOT NULL ';


     v_sql3 := 'WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    good_out_small_class,'
             ||'    good_out_large_class,'
             ||'    loss_defect_qty,'
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id'
             ||'   )'
             ||'  VALUES ('
             ||'    u201202.ccn,'
             ||'    u201202.budget_group,'
             ||'    u201202.machine_num, '    --machine_num >> line
             ||'    u201202.prod_date,'
             ||'    u201202.item,'
             ||'    u201202.revision,'
             ||'    u201202.small_value,'
             ||'    u201202.large_value,'
             ||'    u201202.out_value_sum,'
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  ) WHERE u201202.out_value_sum IS NOT NULL';
             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      --debug*/

      
      -- 動的SQL実行
      execute immediate v_sql  || v_sql1 || v_sql2 || v_sql3;
      /*debug 
      g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      --debug*/
      v_count:=  v_count + SQL%ROWCOUNT ;
    
    END LOOP;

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
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
   repo.ccn,
-- repo.budget_group,
   repo.ope_seq
-- repo.prod_date,
-- repo.machine_num
   -- ,repo.function_                                 -- 工程コード
  FROM zv_c_u201d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  GROUP BY
   repo.ccn,
   repo.ope_seq
  ;
  

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_material');
  --debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';
 
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
  
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U243D_' || rec.ope_seq || '_GOOD_OUT_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    --debug*/
      
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
    
    -- 不良ロス実績[C_E206D]へ追加または更新
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
      --debug*/
  
      v_sql := 'MERGE INTO c_e206d e206'
             ||'  USING (SELECT t1.ccn, '
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.machine_num,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    SUM(t1.out_value) as out_value_sum,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  FROM (';
      v_sql1 := '  SELECT res.ccn,'
             ||'    res.budget_group,'
             ||'    res.prod_date,'
             ||'    res.machine_num,'
             ||'    res.item,'
             ||'    res.revision,'
             ||'    ' || rec2.characters_short2 || ' as out_value, '
             ||'   '''|| rec2.characters_short3 || ''' as small_value, '
             ||'   '''|| rec2.characters_short4 || ''' as large_value '
             ||'  FROM zv_c_u201d repo'
             ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
             ||'   ON repo.ccn           = res.ccn'
             ||'  AND repo.budget_group  = res.budget_group'
             ||'  AND repo.machine_num   = res.machine_num'
             ||'  AND repo.prod_date     = res.prod_date'
             --||'  AND repo.ope_seq       = res.zone_cd  '
             ||'  AND  repo.ope_seq      = ( SELECT free_num2 '                       -- ゾーンコードから工程順序に変換
             ||'                               FROM c_a120d '
             ||'                              WHERE ccn         = '''|| p_ccn ||''''
             ||'                                AND div_no      = '''|| c_zone_num_change_code ||''''
             ||'                                AND free_alpha2 = res.zone_cd ) '
             ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
--           ||'  AND  repo.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  repo.ope_seq      = '''|| rec.ope_seq || ''''
--           ||'  AND  repo.prod_date    = '''|| rec.prod_date ||''''
--           ||'  AND  repo.machine_num  = '''|| rec.machine_num ||''''
             ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
     v_sql2 := ' )t1 GROUP BY t1.ccn,'
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.machine_num,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  ) u201243 '
             ||'         ON(e206.ccn                  = u201243.ccn'
             ||'  AND e206.budget_group         = u201243.budget_group'
             ||'  AND e206.line                 = u201243.machine_num'
             ||'  AND e206.prod_date            = u201243.prod_date'
             ||'  AND e206.item                 = u201243.item'
             ||'  AND e206.revision             = u201243.revision'
             ||'  AND e206.good_out_small_class = u201243.small_value' 
             ||'   )'
             ||'      WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'     e206.good_out_large_class  = u201243.large_value,'
             ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u201243.out_value_sum, '                   --不良数
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||''''  
             ||'  WHERE u201243.out_value_sum IS NOT NULL ';

     v_sql3 :='      WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    good_out_small_class,'
             ||'    good_out_large_class,'
             ||'    loss_defect_qty,'
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id'
             ||'   )'
             ||'  VALUES ('
             ||'    u201243.ccn,'
             ||'    u201243.budget_group,'
             ||'    u201243.machine_num, '    --machine_num >> line
             ||'    u201243.prod_date,'
             ||'    u201243.item,'
             ||'    u201243.revision,'
             ||'    u201243.small_value,'
             ||'    u201243.large_value,'
             ||'    u201243.out_value_sum,'
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  )'
             ||'  WHERE u201243.out_value_sum IS NOT NULL ';

             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      --debug*/
      
      -- 動的SQL実行
      execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3;
      /*debug 
      g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      --debug*/
      v_count:=  v_count + SQL%ROWCOUNT ;

    END LOOP;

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


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索して、後続バッチ呼び出し
  名前   : pr_budget_batchs
--------------------------------------------------------------------------------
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

    -- 材料消費を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_execute_datetime, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示を呼ぶ 
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;
 
    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）を呼ぶ');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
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
  概要   : peve入出庫履歴または棚卸在庫のみ反映された予算単位コードを集約取得検索して、収支表を再作成する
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

  IF v_sime_ym IS NULL THEN
    -- 承認済みの最大締年月が取得できない場合は、バッチ起動年月日の年月を設定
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


END C_E0301Q;
/
