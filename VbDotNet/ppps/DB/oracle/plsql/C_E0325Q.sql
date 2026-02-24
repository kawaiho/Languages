CREATE OR REPLACE PACKAGE GLOVIA.C_E0325Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（ECU）バッチ
  概要   : 日報正規テーブルへの反映を行う。
  名前   : C_E0325Q
  履歴   :
    2014-03-24  FW)SAKAKURA  新規作成  V1.001
    2014-12-11  FW)YONEYAMA  更新      V1.002
         ・仕様確定に伴う修正(生産実績の修正と仕掛品の不良ロス実績の追加)
    2014-01-29  FW)YONEYAMA  更新      V1.003
         ・生産実績の良品生産数の取得元を修正
    2015-06-12  FW)YONEYAMA  更新      V1.004
         ・生産実績の取得方法を修正
    2015-08-24  FW)YONEYAMA  更新      V1.005
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.006
         ・ログの出力単位を１日単位に変更
    2016-11-08  FW)AGATA     更新      V1.007
         ・正規テーブル洗換えの条件にラインを追加
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0325q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0325Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0325Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0325Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  -- エラーメッセージ
  c_messageid_E0001         CONSTANT VARCHAR2(5)   := 'E0001';
  c_message_E0001           CONSTANT VARCHAR2(100) := '異常終了しました。';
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
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */

  -- 初期値 --
  c_no_link                 CONSTANT VARCHAR2(1)  := '0';             -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';             -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';             -- 反映処理中

  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                           -- MAS_LOC = 'ALL'
  c_x107d_code_key1         CONSTANT VARCHAR2(30) := 'C_U231D_ECU_TIME_CLASS';        -- 時間小区分コード
  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
  c_x107d_code_key2         CONSTANT VARCHAR2(30) := 'C_U255D_ECU_GOOD_OUT_CLASS';    -- 良品外小区分コード(仕掛品)
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */
  c_x107d_code_key3         CONSTANT VARCHAR2(30) := 'C_U263D_ECU_GOOD_OUT_CLASS';    -- 良品外小区分コード(材料)
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
  c_x107d_code_key4         CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '28';                            -- ECUの日報コード
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
  
  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
  c_codekey1_zone_ecu       CONSTANT VARCHAR2(30) := 'ZONE_ECU';      -- 汎用マスタ用      コードキー１(ECUゾーン)
  c_proc_st_true            CONSTANT VARCHAR2(1)  := '1';             -- 確定締月の承認済み
  c_div_no_fncnum           CONSTANT VARCHAR2(8)  := 'U01023';        -- 区分明細マスタ用  区分コード(工程順序)
  /* 2015-06-12  FW)YONEYAMA  del-start     V1.004 */
  --c_flg_1                   CONSTANT VARCHAR2(1)  := '1';             -- 固定値："1" （ 区分明細マスタの結合条件で使用 )
  /* 2015-06-12  FW)YONEYAMA  del-end       V1.004 */
  c_fnc_group01             CONSTANT VARCHAR2(2)  := '01';            -- 工程グループ01
  c_fnc_group02             CONSTANT VARCHAR2(2)  := '02';            -- 工程グループ02
  c_fnc_group03             CONSTANT VARCHAR2(2)  := '03';            -- 工程グループ03
  c_fnc_group04             CONSTANT VARCHAR2(2)  := '04';            -- 工程グループ04
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */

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
    SELECT
      repo.budget_group
    FROM
      zv_c_u231d repo
    WHERE
          repo.ccn      = x_ccn
      AND repo.link_flg = c_edit_target
    GROUP BY
      budget_group
    ;

  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
  --収支再作成する予算単位コードを検索するカーソル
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
                               AND code_key1 = c_codekey1_zone_ecu      -- ECUゾーンの予算単位コードで絞る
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
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */

  -- 対象となるcodekey2のカーソル
  CURSOR cur_c_x107d_2ndkey(
      x_ccn         VARCHAR2
    , x_mas_loc     VARCHAR2
    , x_code_key1   VARCHAR2
    )
  IS
    SELECT code_key2
         , characters_short1
         , characters_short2
         , characters_short3
         , characters_short4
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short3 <> c_glovia_null_string
    ORDER  BY code_key2
  ;

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認区分の取得カーソル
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
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */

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

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */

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

  -- 生産実績情報追加、更新処理
  PROCEDURE pr_regist_prod(
      p_ccn         IN  VARCHAR2
    );

  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
  -- 不良・ロス実績(仕掛品)追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */

  -- 不良・ロス実績(材料)追加、更新処理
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

  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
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
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 日報正規テーブル反映（ECU）処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0325q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0325q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_e0325q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.006 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.006 */
  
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

END fn_e0325q_main;

/*******************************************************************************
  タイプ : プロシージャ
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
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret               NUMBER(10) := 0;          -- 戻り値
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );

  IF (v_ret > 0) THEN
    
    /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
    
    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );
    
    -- 設備稼働実績追加、更新処理
    pr_regist_equipwork( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
    -- 不良・ロス実績(仕掛品)追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );
    /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */
    
    -- 不良・ロス実績(材料)追加、更新処理
    pr_regist_bad_loss_material( p_ccn );
    
    -- 後続バッチ処理の呼び出し処理  
    pr_budget_batchs( p_jobcode 
                    , p_execute_datetime
                    , p_log_directory
                    , p_ccn );
    
    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  /* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  pr_update_balance_batchs( p_jobcode
                          , p_execute_datetime
                          , p_log_directory
                          , p_ccn );
  /* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : 連携フラグ=1 を　=2　に変更
  名前   : fn_regist_target12
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_rec_num             NUMBER(10) := 0;          -- 更新件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -------------------
  -- 更新          --
  -------------------
  UPDATE zv_c_u231d SET
      link_flg       = c_edit_target
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE link_flg = c_link_target
  AND   ccn      = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;

  g_buffer := '連携フラグ更新(1→2)：' || TO_CHAR( v_rec_num ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);

    RAISE;

END fn_regist_target12;


/* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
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
                   zv_c_u231d  b     -- [作業日報ヘッダ(ECU)]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  /* 2016-11-08  FW)AGATA  add-start  V1.007 */
  AND  a.line  = c_glovia_null_string
  /* 2016-11-08  FW)AGATA  add-end    V1.007 */
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key4 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u231d  b '        -- [作業日報ヘッダ(ECU)
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = ''' || c_glovia_null_string || ''''      -- ラインコード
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
/* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 日報ヘッダ追加、更新処理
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e201d e201                              -- [日報ヘッダ]
    USING 
      ( SELECT zv_c_u231d.ccn
             , zv_c_u231d.budget_group
             , zv_c_u231d.prod_date
        FROM   zv_c_u231d                                 -- [作業日報ヘッダ（ECU）]
        WHERE  zv_c_u231d.ccn      = p_ccn
        AND    zv_c_u231d.link_flg = c_edit_target
      ) u231
      ON ( e201.ccn          = u231.ccn
      AND  e201.budget_group = u231.budget_group
      AND  e201.prod_date    = u231.prod_date
      /* 2016-11-08  FW)AGATA  add-start  V1.007 */
      AND  e201.line         = c_glovia_null_string
      /* 2016-11-08  FW)AGATA  add-end    V1.007 */
         )
  WHEN MATCHED THEN
    UPDATE SET
        e201.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e201.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e201.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e201.update_program = c_program_name                               -- データ登録元プログラム
      , e201.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u231.ccn                                    -- 会社コード
      , u231.budget_group                           -- 予算単位コード
      , c_glovia_null_string                        -- ラインコード
      , u231.prod_date                              -- 生産日
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    );

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '日報ヘッダ[C_E201D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報ヘッダ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);

    RAISE;

END pr_regist_dailyrepo;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 設備稼働実績追加、更新処理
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u231d.ccn%type;
  v_bind_link_flg           c_u231d.link_flg%type;

  v_bind_line               c_e203d.line%type;
  v_bind_lock_date          c_e203d.lock_date%type;
  v_bind_lock_time          c_e203d.lock_time%type;
  v_bind_insert_dtm         c_e203d.insert_dtm%type;
  v_bind_insert_program     c_e203d.insert_program%type;
  v_bind_insert_id          c_e203d.insert_id%type;
  v_bind_update_dtm         c_e203d.update_dtm%type;
  v_bind_update_program     c_e203d.update_program%type;
  v_bind_update_id          c_e203d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';


  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u231d
                   WHERE  zv_c_u231d.ccn          = c_e203d.ccn
                   AND    zv_c_u231d.budget_group = c_e203d.budget_group
                   AND    zv_c_u231d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u231d.ccn          = p_ccn
                   AND    zv_c_u231d.link_flg     = c_edit_target
                 )
  /* 2016-11-08  FW)AGATA  add-start  V1.007 */
  AND  c_e203d.line  = c_glovia_null_string
  /* 2016-11-08  FW)AGATA  add-end    V1.007 */
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_x107d_code_key1 )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_line           := c_glovia_null_string;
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
    v_sql1 := ' MERGE INTO c_e203d e203 '                              -- [設備稼働実績]
           || '   USING  '
           || '     ( SELECT c_u231d.ccn '
           || '            , c_u231d.budget_group '
           || '            , c_u231d.prod_date '
           || '            , :v_bind_pos01001 AS time_small_class '
           || '            , ' || rec2.characters_short2 || ' AS time '
           || '       FROM   ' || rec2.characters_short1 || ' c_u231d '
           || '       WHERE c_u231d.ccn      = :v_bind_pos01002 '
           || '       AND   c_u231d.link_flg = :v_bind_pos01003 '
           || '     ) u231 '
           || '   ON ( e203.ccn              = u231.ccn '
           || '   AND  e203.budget_group     = u231.budget_group '
           || '   AND  e203.prod_date        = u231.prod_date '
           || '   AND  e203.time_small_class = u231.time_small_class ' 
           /* 2016-11-08  FW)AGATA  add-start  V1.007 */
           || '   AND  e203.line             = ''' || c_glovia_null_string || ''''  -- ラインコード 
           /* 2016-11-08  FW)AGATA  add-end    V1.007 */
           || '       ) ';
    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e203.time_small_class = u231.time_small_class '   -- 時間小区分。主キーのため更新不要。
           || '        e203.time             = e203.time + u231.time '   -- 時間。加算する。
           || '      , e203.lock_date        = :v_bind_pos02001 '        -- タイムスタンプ日付
           || '      , e203.lock_time        = :v_bind_pos02002 '        -- タイムスタンプ時刻
           || '      , e203.update_dtm       = :v_bind_pos02003 '        -- データ登録日時
           || '      , e203.update_program   = :v_bind_pos02004 '        -- データ登録元プログラム
           || '      , e203.update_id        = :v_bind_pos02005 ';       -- データ登録元リソース

    v_sql3 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                                         -- 会社コード
           || '      , budget_group '                                -- 予算単位コード
           || '      , line '                                        -- ラインコード
           || '      , prod_date '                                   -- 生産日
           || '      , time_small_class '                            -- 時間小区分
           || '      , time '                                        -- 時間
           || '      , lock_date '                                   -- タイムスタンプ日付
           || '      , lock_time '                                   -- タイムスタンプ時刻
           || '      , insert_dtm '                                  -- データ登録日時
           || '      , insert_program '                              -- データ登録元プログラム
           || '      , insert_id '                                   -- データ登録元リソース
           || '      , update_dtm '                                  -- データ更新日時
           || '      , update_program '                              -- データ更新元プログラム
           || '      , update_id '                                   -- データ更新元リソース
           || '      ) VALUES ( '
           || '        u231.ccn '                                    -- 会社コード
           || '      , u231.budget_group '                           -- 予算単位コード
           || '      , :v_bind_pos03001 '                            -- ラインコード
           || '      , u231.prod_date '                              -- 生産日
           || '      , u231.time_small_class '                       -- 時間小区分
           || '      , u231.time '                                   -- 時間
           || '      , :v_bind_pos03002 '                            -- タイムスタンプ日付
           || '      , :v_bind_pos03003 '                            -- タイムスタンプ時刻
           || '      , :v_bind_pos03004 '                            -- データ登録日時
           || '      , :v_bind_pos03005 '                            -- データ登録元プログラム
           || '      , :v_bind_pos03006 '                            -- データ登録元リソース
           || '      , :v_bind_pos03007 '                            -- データ更新日時
           || '      , :v_bind_pos03008 '                            -- データ更新元プログラム
           || '      , :v_bind_pos03009 '                            -- データ更新元リソース
           || '    ) ';

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
--     , v_bind_characters_short4
       , v_bind_ccn
       , v_bind_link_flg

         -- 02XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 03XXXグループ
       , v_bind_line
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_insert_dtm
       , v_bind_insert_program
       , v_bind_insert_id
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);

    RAISE;

END pr_regist_equipwork;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 勤務時間実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[勤務時間実績]に追加、更新する。
  名前   : pr_regist_officework
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_officework(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_officework';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e204d e204                              -- [勤務時間実績]
    USING 
      ( SELECT zv_c_u231d.ccn
             , zv_c_u231d.budget_group
             , zv_c_u231d.prod_date
             , zv_c_u231d.wrk_time_min01
             + zv_c_u231d.wrk_time_min02
             + zv_c_u231d.over_time_min01
             + zv_c_u231d.over_time_min02 AS office_min
        FROM   zv_c_u231d                                 -- [作業日報ヘッダ（ECU）]
        WHERE  zv_c_u231d.ccn      = p_ccn
        AND    zv_c_u231d.link_flg = c_edit_target
      ) u231
      ON ( e204.ccn          = u231.ccn
      AND  e204.budget_group = u231.budget_group
      AND  e204.prod_date    = u231.prod_date
      /* 2016-11-08  FW)AGATA  add-start  V1.007 */
      AND  e204.line         = c_glovia_null_string
      /* 2016-11-08  FW)AGATA  add-end    V1.007 */
         )
  WHEN MATCHED THEN
    UPDATE SET
        e204.time           = u231.office_min                              -- 時間
      , e204.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e204.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e204.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e204.update_program = c_program_name                               -- データ登録元プログラム
      , e204.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , time                                        -- 時間
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u231.ccn                                    -- 会社コード
      , u231.budget_group                           -- 予算単位コード
      , c_glovia_null_string                        -- ラインコード
      , u231.prod_date                              -- 生産日
      , u231.office_min                             -- 時間
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    );

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '勤務時間実績[C_E204D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 勤務時間実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0179, c_message_E0179);

    RAISE;

END pr_regist_officework;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産実績追加、更新処理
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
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
                   FROM   zv_c_u231d
                   WHERE  zv_c_u231d.ccn          = c_e205d.ccn
                   AND    zv_c_u231d.budget_group = c_e205d.budget_group
                   AND    zv_c_u231d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u231d.ccn          = p_ccn
                   AND    zv_c_u231d.link_flg     = c_edit_target
                 )
  /* 2016-11-08  FW)AGATA  add-start  V1.007 */
  AND  c_e205d.line  = c_glovia_null_string
  /* 2016-11-08  FW)AGATA  add-end    V1.007 */
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL 追加・更新--
  -------------------
  /* 2014-12-11  FW)YONEYAMA  update-start  V1.002 */
  --MERGE INTO c_e205d e205                              -- [生産実績]
  --  USING 
  --    ( SELECT zv_c_u255d.ccn
  --           , zv_c_u255d.budget_group
  --           , zv_c_u255d.prod_date
  --           , zv_c_u255d.item
  --           , zv_c_u255d.revision
  --           , zv_c_u255d.qty
  --           , item.description
  --      FROM   zv_c_u231d                                  -- [作業日報ヘッダ（ECU）]
  --        INNER JOIN 
  --          ( SELECT ccn
  --                 , budget_group
  --                , prod_date
  --                 , item
  --                 , revision
  --                 , SUM(qty) AS qty
  --            FROM zv_c_u255d                             -- [作業日報完成実績情報（ECU）]
  --            GROUP BY ccn
  --                   , budget_group
  --                   , prod_date
  --                   , item
  --                   , revision
  --          ) zv_c_u255d
  --          ON ( zv_c_u231d.ccn          = zv_c_u255d.ccn
  --          AND  zv_c_u231d.budget_group = zv_c_u255d.budget_group
  --          AND  zv_c_u231d.prod_date    = zv_c_u255d.prod_date
  --             )
  --        INNER JOIN
  --          ( SELECT item
  --                 , revision
  --                 , description
  --           FROM item                            -- [品目カタログ]
  --          ) item
  --          ON ( zv_c_u255d.item         = item.item
  --          AND  zv_c_u255d.revision     = item.revision
  --             )
  --      WHERE  zv_c_u231d.ccn      = p_ccn
  --      AND    zv_c_u231d.link_flg = c_edit_target
  --      GROUP BY  zv_c_u255d.ccn
  --              , zv_c_u255d.budget_group
  --              , zv_c_u255d.prod_date
  --              , zv_c_u255d.item
  --              , zv_c_u255d.revision
  --              , zv_c_u255d.qty
  --              , item.description
  --    ) u231
  --    ON ( e205.ccn          = u231.ccn
  --    AND  e205.budget_group = u231.budget_group
  --    AND  e205.prod_date    = u231.prod_date
  --    AND  e205.item         = u231.item
  --    AND  e205.revision     = u231.revision
  --       )
  --WHEN MATCHED THEN
  --  UPDATE SET
  --      e205.type_memo      = u231.description                             -- 通称
  --    , e205.good_qty       = u231.qty                                     -- 良品生産数
  --    , e205.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
  --    , e205.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
  --    , e205.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
  --    , e205.update_program = c_program_name                               -- データ登録元プログラム
  --    , e205.update_id      = c_resource_id                                -- データ登録元リソース
  --WHEN NOT MATCHED THEN
  --  INSERT
  --    ( ccn                                         -- 会社コード
  --    , budget_group                                -- 予算単位コード
  --    , line                                        -- ラインコード
  --    , prod_date                                   -- 生産日
  --    , item                                        -- 品目
  --    , revision                                    -- 版数
  --    , type_memo                                   -- 通称
  --    , good_qty                                    -- 良品生産数
  --   , lock_date                                   -- タイムスタンプ日付
  --    , lock_time                                   -- タイムスタンプ時刻
  --    , insert_dtm                                  -- データ登録日時
  --    , insert_program                              -- データ登録元プログラム
  --    , insert_id                                   -- データ登録元リソース
  --    , update_dtm                                  -- データ更新日時
  --    , update_program                              -- データ更新元プログラム
  --    , update_id                                   -- データ更新元リソース
  --    ) VALUES (
  --      u231.ccn                                    -- 会社コード
  --    , u231.budget_group                           -- 予算単位コード
  --    , c_glovia_null_string                        -- ラインコード
  --    , u231.prod_date                              -- 生産日
  --    , u231.item                                   -- 品目
  --    , u231.revision                               -- 版数
  --    , u231.description                            -- 通称
  --    , u231.qty                                    -- 良品生産数
  --    , TRUNC(SYSDATE)                              -- タイムスタンプ日付
  --    , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
  --    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
  --    , c_program_name                              -- データ登録元プログラム
  --    , c_resource_id                               -- データ登録元リソース
  --    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
  --    , c_program_name                              -- データ更新元プログラム
  --    , c_resource_id                               -- データ更新元リソース
  --  );
  MERGE INTO c_e205d  e205d
    USING(
      /* 2015-06-12  FW)YONEYAMA  update-start  V1.004 */
      --SELECT
      --    act_work.ccn                  -- 会社コード
      --  , act_work.budget_group         -- 予算単位コード
      --  , act_work.model                -- 機種
      --  , act_work.prod_date            -- 生産日
      --  , act_work.function_            -- 工程コード
      --  , act_work.item                 -- 品目
      --  , act_work.revision             -- 版数
      --  , act_work.fnc_group            -- 工程グループ
      --  , SUM( NVL( act.injection, 0 ) ) AS injection  -- 投入
      --  , NVL( act_sum.failure, 0 )      AS failure    -- 仕損
      --  , NVL( deli.qty, 0 )             AS qty        -- 送り数
      --FROM
      --  ( SELECT
      --        act.ccn                       -- 会社コード
      --      , act.budget_group              -- 予算単位コード
      --      , act.model                     -- 機種
      --      , act.prod_date                 -- 生産日
      --      , act.function_                 -- 工程コード
      --      , item_data.item                -- 品目
      --      , item_data.revision            -- 版数
      --      , item_data.fnc_group           -- 工程グループ
      --    FROM
      --      zv_c_u255d  act          -- <作業日報完成実績情報（ECU）>
      --      INNER JOIN
      --        zv_c_u231d  head       -- <作業日報ヘッダ(ECU)>
      --        ON
      --              head.ccn          = act.ccn
      --          AND head.budget_group = act.budget_group
      --          AND head.prod_date    = act.prod_date
      --      INNER JOIN
      --        c_a120d  a120d      -- <区分明細マスタ>
      --        ON
      --              a120d.ccn         = act.ccn
      --          AND a120d.div_no      = c_div_no_fncnum      -- 区分コード
      --          AND a120d.div_dtl_no  = act.function_        -- 区分明細コード(工程コード)
      --          AND a120d.free_alpha3 = c_flg_1              -- 自由英字３(生産実績計上フラグ)
      --      INNER JOIN
      --        ( SELECT
      --             ccn                    -- 会社コード
      --           , budget_group           -- 予算単位コード
      --           , cycle_start_date       -- サイクル開始日
      --           , model                  -- 機種
      --           , item                   -- 品番
      --           , revision               -- 版数
      --           , fnc_group              -- 工程グループ
      --          FROM
      --            ( SELECT
      --                  model_item.ccn                           -- 会社コード
      --                , model_item.budget_group                  -- 予算単位コード
      --                , model_item.cycle_start_date              -- サイクル開始日
      --                , model_item.model                         -- 機種
      --                , model_item.item01     AS item            -- 品番01
      --                , model_item.revision01 AS revision        -- 版数01
      --                , c_fnc_group01         AS fnc_group       -- 工程グループ
      --               FROM
      --                 zv_c_u269d  model_item       -- <作業日報機種情報（ECU）>
      --                 INNER JOIN
      --                   ( SELECT DISTINCT
      --                         act.ccn                           -- 会社コード
      --                       , act.budget_group                  -- 予算単位コード
      --                       , act.cycle_start_date              -- サイクル開始日
      --                       , act.model                         -- 機種
      --                     FROM
      --                       zv_c_u255d  act        -- <作業日報完成実績情報（ECU）>
      --                       INNER JOIN
      --                         zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --                         ON
      --                               head.ccn          = act.ccn
      --                           AND head.budget_group = act.budget_group
      --                           AND head.prod_date    = act.prod_date
      --                     WHERE
      --                           head.ccn      = p_ccn
      --                       AND head.link_flg = c_edit_target
      --                  ) model_info
      --                    ON
      --                          model_info.ccn              = model_item.ccn                -- 会社コード
      --                      AND model_info.budget_group     = model_item.budget_group       -- 予算単位コード
      --                      AND model_info.cycle_start_date = model_item.cycle_start_date   -- サイクル開始日
      --                      AND model_info.model            = model_item.model              -- 機種
      --            )
      --            
      --            UNION
      --            
      --            ( SELECT
      --                  model_item.ccn                           -- 会社コード
      --                , model_item.budget_group                  -- 予算単位コード
      --                , model_item.cycle_start_date              -- サイクル開始日
      --                , model_item.model                         -- 機種
      --                , model_item.item02     AS item            -- 品番02
      --                , model_item.revision02 AS revision        -- 版数02
      --                , c_fnc_group02         AS fnc_group       -- 工程グループ
      --               FROM
      --                 zv_c_u269d  model_item       -- <作業日報機種情報（ECU）>
      --                 INNER JOIN
      --                   ( SELECT DISTINCT
      --                         act.ccn                           -- 会社コード
      --                       , act.budget_group                  -- 予算単位コード
      --                       , act.cycle_start_date              -- サイクル開始日
      --                       , act.model                         -- 機種
      --                     FROM
      --                       zv_c_u255d  act        -- <作業日報完成実績情報（ECU）>
      --                       INNER JOIN
      --                         zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --                         ON
      --                               head.ccn          = act.ccn
      --                           AND head.budget_group = act.budget_group
      --                           AND head.prod_date    = act.prod_date
      --                     WHERE
      --                           head.ccn      = p_ccn
      --                       AND head.link_flg = c_edit_target
      --                  ) model_info
      --                    ON
      --                          model_info.ccn              = model_item.ccn                -- 会社コード
      --                      AND model_info.budget_group     = model_item.budget_group       -- 予算単位コード
      --                      AND model_info.cycle_start_date = model_item.cycle_start_date   -- サイクル開始日
      --                      AND model_info.model            = model_item.model              -- 機種
      --            )
      --            
      --            UNION
      --            
      --            ( SELECT
      --                  model_item.ccn                           -- 会社コード
      --                , model_item.budget_group                  -- 予算単位コード
      --                , model_item.cycle_start_date              -- サイクル開始日
      --                , model_item.model                         -- 機種
      --                , model_item.item03     AS item            -- 品番03
      --                , model_item.revision03 AS revision        -- 版数03
      --                , c_fnc_group03         AS fnc_group       -- 工程グループ
      --               FROM
      --                 zv_c_u269d  model_item       -- <作業日報機種情報（ECU）>
      --                 INNER JOIN
      --                   ( SELECT DISTINCT
      --                         act.ccn                           -- 会社コード
      --                       , act.budget_group                  -- 予算単位コード
      --                       , act.cycle_start_date              -- サイクル開始日
      --                       , act.model                         -- 機種
      --                     FROM
      --                       zv_c_u255d  act        -- <作業日報完成実績情報（ECU）>
      --                       INNER JOIN
      --                         zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --                         ON
      --                               head.ccn          = act.ccn
      --                           AND head.budget_group = act.budget_group
      --                           AND head.prod_date    = act.prod_date
      --                     WHERE
      --                           head.ccn      = p_ccn
      --                       AND head.link_flg = c_edit_target
      --                  ) model_info
      --                    ON
      --                          model_info.ccn              = model_item.ccn                -- 会社コード
      --                      AND model_info.budget_group     = model_item.budget_group       -- 予算単位コード
      --                      AND model_info.cycle_start_date = model_item.cycle_start_date   -- サイクル開始日
      --                      AND model_info.model            = model_item.model              -- 機種
      --            )
      --            
      --            UNION
      --            
      --            ( SELECT
      --                  model_item.ccn                           -- 会社コード
      --                , model_item.budget_group                  -- 予算単位コード
      --                , model_item.cycle_start_date              -- サイクル開始日
      --                , model_item.model                         -- 機種
      --                , model_item.item04     AS item            -- 品番04
      --                , model_item.revision04 AS revision        -- 版数04
      --                , c_fnc_group04         AS fnc_group       -- 工程グループ
      --               FROM
      --                 zv_c_u269d  model_item       -- <作業日報機種情報（ECU）>
      --                 INNER JOIN
      --                   ( SELECT DISTINCT
      --                         act.ccn                           -- 会社コード
      --                       , act.budget_group                  -- 予算単位コード
      --                       , act.cycle_start_date              -- サイクル開始日
      --                       , act.model                         -- 機種
      --                     FROM
      --                       zv_c_u255d  act        -- <作業日報完成実績情報（ECU）>
      --                       INNER JOIN
      --                         zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --                         ON
      --                               head.ccn          = act.ccn
      --                           AND head.budget_group = act.budget_group
      --                           AND head.prod_date    = act.prod_date
      --                     WHERE
      --                           head.ccn      = p_ccn
      --                       AND head.link_flg = c_edit_target
      --                  ) model_info
      --                    ON
      --                          model_info.ccn              = model_item.ccn                -- 会社コード
      --                      AND model_info.budget_group     = model_item.budget_group       -- 予算単位コード
      --                      AND model_info.cycle_start_date = model_item.cycle_start_date   -- サイクル開始日
      --                      AND model_info.model            = model_item.model              -- 機種
      --            )
      --      ) item_data
      --        ON
      --              item_data.ccn              = act.ccn                -- 会社コード
      --          AND item_data.budget_group     = act.budget_group       -- 予算単位コード
      --          AND item_data.cycle_start_date = act.cycle_start_date   -- サイクル開始日
      --          AND item_data.model            = act.model              -- 機種
      --          AND item_data.fnc_group        = a120d.free_alpha1      -- 工程グループ
      --    
      --    UNION
      --    
      --      SELECT
      --          u236d.ccn               -- 会社コード
      --        , u236d.budget_group_from AS budget_group     -- 予算単位コード
      --        , u236d.car               AS model            -- 機種
      --        , u236d.ship_date         AS prod_date        -- 生産日
      --        , u236d.operation_from    AS function_        -- 工程コード
      --        , u236d.item              -- 品目
      --        , u236d.revision          -- 版数
      --        , a120d.free_alpha1       AS fnc_group        -- 工程グループ
      --      FROM
      --         zv_c_u236d  u236d     -- <作業日報出庫指示情報>
      --        INNER JOIN
      --          zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --          ON
      --                head.ccn          = u236d.ccn
      --            AND head.budget_group = u236d.budget_group_from
      --            AND head.prod_date    = u236d.ship_date
      --        INNER JOIN
      --        c_a120d  a120d      -- <区分明細マスタ>
      --        ON
      --              a120d.ccn         = u236d.ccn
      --          AND a120d.div_no      = c_div_no_fncnum      -- 区分コード
      --          AND a120d.div_dtl_no  = u236d.operation_from -- 区分明細コード(工程コード)
      --      WHERE
      --            head.ccn      = p_ccn
      --        AND head.link_flg = c_edit_target
      --  ) act_work
      --  LEFT OUTER JOIN
      --    zv_c_u255d  act
      --    ON
      --          act.ccn          = act_work.ccn             -- 会社コード
      --      AND act.budget_group = act_work.budget_group    -- 予算単位コード
      --      AND act.model        = act_work.model           -- 機種
      --      AND act.prod_date    = act_work.prod_date       -- 生産日
      --      AND act.function_    = act_work.function_       -- 工程コード
      --  LEFT OUTER JOIN
      --    ( SELECT
      --          u236d.ccn
      --        , u236d.ship_date
      --        , u236d.budget_group_from
      --        , u236d.operation_from
      --        , u236d.item
      --        , u236d.revision
      --        , u236d.car
      --        , SUM( u236d.qty ) AS qty
      --      FROM
      --         zv_c_u236d  u236d     -- <作業日報出庫指示情報>
      --        INNER JOIN
      --          zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
      --          ON
      --                head.ccn          = u236d.ccn
      --            AND head.budget_group = u236d.budget_group_from
      --            AND head.prod_date    = u236d.ship_date
      --      WHERE
      --            head.ccn      = p_ccn
      --        AND head.link_flg = c_edit_target
      --      GROUP BY
      --          u236d.ccn
      --        , u236d.ship_date
      --        , u236d.budget_group_from
      --        , u236d.operation_from
      --        , u236d.item
      --        , u236d.revision
      --        , u236d.car
      --  ) deli
      --  ON
      --        deli.ccn       = act_work.ccn                       -- 会社コード
      --    AND deli.ship_date = act_work.prod_date                 -- 出庫日
      --    AND deli.budget_group_from = act_work.budget_group      -- 出庫元予算単位コード
      --    AND deli.operation_from    = act_work.function_         -- 出庫元工程コード
      --    AND deli.item      = act_work.item                      -- 品目
      --    AND deli.revision  = act_work.revision                  -- 版数
      --    AND deli.car       = act_work.model                     -- 車種(機種)
      --LEFT OUTER JOIN
      --  ( SELECT
      --        act.ccn                       -- 会社コード
      --      , act.budget_group              -- 予算単位コード
      --      , act.model                     -- 機種
      --      , act.cycle_start_date          -- サイクル開始日
      --      , a120d.free_alpha1  AS fnc_group     -- 工程グループ
      --      , SUM( act.failure ) AS failure       -- 仕損
      --    FROM
      --      zv_c_u255d  act          -- <作業日報完成実績情報（ECU）>
      --      INNER JOIN
      --        zv_c_u231d  head       -- <作業日報ヘッダ(ECU)>
      --        ON
      --              head.ccn          = act.ccn
      --          AND head.budget_group = act.budget_group
      --          AND head.prod_date    = act.prod_date
      --      INNER JOIN
      --        c_a120d  a120d      -- <区分明細マスタ>
      --        ON
      --              a120d.ccn         = act.ccn
      --          AND a120d.div_no      = c_div_no_fncnum      -- 区分コード
      --          AND a120d.div_dtl_no  = act.function_        -- 区分明細コード(工程コード)
      --    WHERE
      --          head.ccn      = p_ccn
      --      AND head.link_flg = c_edit_target
      --    GROUP BY
      --        act.ccn                   -- 会社コード
      --      , act.budget_group          -- 予算単位コード
      --      , act.model                 -- 機種
      --      , act.cycle_start_date      -- サイクル開始日
      --      , a120d.free_alpha1         -- 工程グループ
      --  ) act_sum
      --  ON
      --        act_sum.ccn              = act.ccn                  -- 会社コード
      --    AND act_sum.budget_group     = act.budget_group         -- 予算単位コード
      --    AND act_sum.model            = act.model                -- 機種
      --    AND act_sum.cycle_start_date = act.cycle_start_date     -- 生産日
      --    AND act_sum.fnc_group        = act_work.fnc_group       -- 工程グループ
      --GROUP BY
      --    act_work.ccn                  -- 会社コード
      --  , act_work.budget_group         -- 予算単位コード
      --  , act_work.model                -- 機種
      --  , act_work.prod_date            -- 生産日
      --  , act_work.function_            -- 工程コード
      --  , act_work.item                 -- 品目
      --  , act_work.revision             -- 版数
      --  , act_work.fnc_group            -- 工程グループ
      --  , NVL( act_sum.failure, 0 )     -- 仕損
      --  , NVL( deli.qty, 0 )            -- 送り数
      SELECT
          act_data.ccn
        , act_data.budget_group                  -- 予算単位コード
        , act_data.model                         -- 機種
        , act_data.prod_date                     -- 生産日
        , act_data.main_function    AS function_ -- 工程コード(生産実績で計上する工程コード)
        , act_data.item                          -- 品目
        , act_data.revision                      -- 版数
        , act_data.fnc_group                     -- 工程グループ
        , SUM( act_data.injection ) AS injection -- 投入
        , SUM( act_data.failure )   AS failure   -- 仕損
        , NVL( deli.qty, 0 )    AS qty           -- 送り数
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
        , SUM( act_data.change )    AS change    -- 振替
        , act_data.mach_capa                     -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
      FROM
        ( SELECT
              act_work.ccn                        -- 会社コード
            , act_work.budget_group               -- 予算単位コード
            , act_work.cycle_start_date           -- サイクル開始日
            , act_work.model                      -- 機種
            , act_work.prod_date                  -- 生産日
            , act_work.main_function              -- 生産実績で計上する工程コード
            , act_work.item                       -- 品目
            , act_work.revision                   -- 版数
            , act_work.fnc_group                  -- 工程グループ
            , CASE WHEN  act_work.main_function = act.function_
                THEN  NVL( act.injection, 0 )
                ELSE  0
              END                   AS injection  -- 投入
            , NVL( act.failure, 0 ) AS failure    -- 仕損
            /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
            , NVL( act.change, 0 )  AS change     -- 振替
            , act_work.mach_capa                  -- タクト
            /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
          FROM
            ( SELECT
                  act.ccn                                 -- 会社コード
                , act.budget_group                        -- 予算単位コード
                , act.cycle_start_date                    -- サイクル開始日
                , act.model                               -- 機種
                , act.prod_date                           -- 生産日
                , a120d.free_alpha4   AS  main_function   -- 生産実績で計上する工程コード
                , act.function_       AS  sub_function    -- 日報の工程コード
                , item_data.item
                , item_data.revision
                /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
                , head.mach_capa                          -- タクト
                /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
                , a120d.free_alpha1   AS fnc_group        -- 工程グループ
              FROM
                zv_c_u255d  act          -- <作業日報完成実績情報（ECU）>
                INNER JOIN
                  zv_c_u231d  head       -- <作業日報ヘッダ(ECU)>
                  ON
                        head.ccn          = act.ccn
                    AND head.budget_group = act.budget_group
                    AND head.prod_date    = act.prod_date
                INNER JOIN
                  c_a120d  a120d      -- <区分明細マスタ>
                  ON
                        a120d.ccn         = act.ccn          -- 会社コード
                    AND a120d.div_no      = c_div_no_fncnum  -- 区分コード
                    AND a120d.div_dtl_no  = act.function_    -- 工程コード
                INNER JOIN
                  ( SELECT
                        ccn                    -- 会社コード
                      , budget_group           -- 予算単位コード
                      , cycle_start_date       -- サイクル開始日
                      , model                  -- 機種
                      , item                   -- 品番
                      , revision               -- 版数
                      , fnc_group              -- 工程グループ
                    FROM
                      ( SELECT
                            model_item01.ccn                          -- 会社コード
                          , model_item01.budget_group                 -- 予算単位コード
                          , model_item01.cycle_start_date             -- サイクル開始日
                          , model_item01.model                        -- 機種
                          , model_item01.item01     AS item           -- 品番01
                          , model_item01.revision01 AS revision       -- 版数01
                          , c_fnc_group01           AS fnc_group      -- 工程グループ
                        FROM
                          zv_c_u269d  model_item01     -- <作業日報機種情報（ECU）>
                          INNER JOIN
                            ( SELECT DISTINCT
                                  act01.ccn                          -- 会社コード
                                , act01.budget_group                 -- 予算単位コード
                                , act01.cycle_start_date             -- サイクル開始日
                                , act01.model                        -- 機種
                              FROM
                                zv_c_u255d  act01      -- <作業日報完成実績情報（ECU）>
                                INNER JOIN
                                  zv_c_u231d  head01   -- <作業日報ヘッダ(ECU)>
                                  ON
                                        head01.ccn          = act01.ccn
                                    AND head01.budget_group = act01.budget_group
                                    AND head01.prod_date    = act01.prod_date
                              WHERE
                                    head01.ccn      = p_ccn
                                AND head01.link_flg = c_edit_target
                          ) model_info01
                            ON
                                  model_info01.ccn              = model_item01.ccn                -- 会社コード
                              AND model_info01.budget_group     = model_item01.budget_group       -- 予算単位コード
                              AND model_info01.cycle_start_date = model_item01.cycle_start_date   -- サイクル開始日
                              AND model_info01.model            = model_item01.model              -- 機種
                      )
                      
                      UNION ALL
                      
                      ( SELECT
                            model_item02.ccn                          -- 会社コード
                          , model_item02.budget_group                 -- 予算単位コード
                          , model_item02.cycle_start_date             -- サイクル開始日
                          , model_item02.model                        -- 機種
                          , model_item02.item02     AS item           -- 品番02
                          , model_item02.revision02 AS revision       -- 版数02
                          , c_fnc_group02           AS fnc_group       -- 工程グループ
                        FROM
                          zv_c_u269d  model_item02     -- <作業日報機種情報（ECU）>
                          INNER JOIN
                            ( SELECT DISTINCT
                                  act02.ccn                         -- 会社コード
                                , act02.budget_group                -- 予算単位コード
                                , act02.cycle_start_date            -- サイクル開始日
                                , act02.model                       -- 機種
                              FROM
                                zv_c_u255d  act02      -- <作業日報完成実績情報（ECU）>
                                INNER JOIN
                                  zv_c_u231d  head02   -- <作業日報ヘッダ(ECU)>
                                  ON
                                        head02.ccn          = act02.ccn
                                    AND head02.budget_group = act02.budget_group
                                    AND head02.prod_date    = act02.prod_date
                              WHERE
                                    head02.ccn      = p_ccn
                                AND head02.link_flg = c_edit_target
                          ) model_info02
                            ON
                                  model_info02.ccn              = model_item02.ccn                -- 会社コード
                              AND model_info02.budget_group     = model_item02.budget_group       -- 予算単位コード
                              AND model_info02.cycle_start_date = model_item02.cycle_start_date   -- サイクル開始日
                              AND model_info02.model            = model_item02.model              -- 機種
                      )
                      
                      UNION ALL
                      
                      ( SELECT
                            model_item03.ccn                          -- 会社コード
                          , model_item03.budget_group                 -- 予算単位コード
                          , model_item03.cycle_start_date             -- サイクル開始日
                          , model_item03.model                        -- 機種
                          , model_item03.item03     AS item           -- 品番03
                          , model_item03.revision03 AS revision       -- 版数03
                          , c_fnc_group03           AS fnc_group       -- 工程グループ
                        FROM
                          zv_c_u269d  model_item03     -- <作業日報機種情報（ECU）>
                          INNER JOIN
                            ( SELECT DISTINCT
                                  act03.ccn                           -- 会社コード
                                , act03.budget_group                  -- 予算単位コード
                                , act03.cycle_start_date              -- サイクル開始日
                                , act03.model                         -- 機種
                              FROM
                                zv_c_u255d  act03      -- <作業日報完成実績情報（ECU）>
                                INNER JOIN
                                  zv_c_u231d  head03   -- <作業日報ヘッダ(ECU)>
                                  ON
                                        head03.ccn          = act03.ccn
                                    AND head03.budget_group = act03.budget_group
                                    AND head03.prod_date    = act03.prod_date
                              WHERE
                                    head03.ccn      = p_ccn
                                AND head03.link_flg = c_edit_target
                          ) model_info03
                            ON
                                  model_info03.ccn              = model_item03.ccn                -- 会社コード
                              AND model_info03.budget_group     = model_item03.budget_group       -- 予算単位コード
                              AND model_info03.cycle_start_date = model_item03.cycle_start_date   -- サイクル開始日
                              AND model_info03.model            = model_item03.model              -- 機種
                      )
                      
                      UNION ALL
                      
                      ( SELECT
                            model_item04.ccn                          -- 会社コード
                          , model_item04.budget_group                 -- 予算単位コード
                          , model_item04.cycle_start_date             -- サイクル開始日
                          , model_item04.model                        -- 機種
                          , model_item04.item04     AS item           -- 品番04
                          , model_item04.revision04 AS revision       -- 版数04
                          , c_fnc_group04           AS fnc_group       -- 工程グループ
                        FROM
                          zv_c_u269d  model_item04     -- <作業日報機種情報（ECU）>
                          INNER JOIN
                            ( SELECT DISTINCT
                                  act04.ccn                           -- 会社コード
                                , act04.budget_group                  -- 予算単位コード
                                , act04.cycle_start_date              -- サイクル開始日
                                , act04.model                         -- 機種
                              FROM
                                zv_c_u255d  act04      -- <作業日報完成実績情報（ECU）>
                                INNER JOIN
                                  zv_c_u231d  head04   -- <作業日報ヘッダ(ECU)>
                                  ON
                                        head04.ccn          = act04.ccn
                                    AND head04.budget_group = act04.budget_group
                                    AND head04.prod_date    = act04.prod_date
                              WHERE
                                    head04.ccn      = p_ccn
                                AND head04.link_flg = c_edit_target
                          ) model_info04
                            ON
                                  model_info04.ccn              = model_item04.ccn                -- 会社コード
                              AND model_info04.budget_group     = model_item04.budget_group       -- 予算単位コード
                              AND model_info04.cycle_start_date = model_item04.cycle_start_date   -- サイクル開始日
                              AND model_info04.model            = model_item04.model              -- 機種
                      )
                ) item_data
                ON
                            item_data.ccn              = act.ccn                -- 会社コード
                  AND item_data.budget_group     = act.budget_group       -- 予算単位コード
                  AND item_data.cycle_start_date = act.cycle_start_date   -- サイクル開始日
                  AND item_data.model            = act.model              -- 機種
                  AND item_data.fnc_group        = a120d.free_alpha1      -- 工程グループ
              WHERE
                    head.ccn      = p_ccn
                AND head.link_flg = c_edit_target
              
              UNION ALL
              
              SELECT
                  u236d.ccn                                   -- 会社コード
                , u236d.budget_group_from AS budget_group     -- 予算単位コード
                , u236d.ship_date         AS cycle_start_date -- サイクル開始日
                , u236d.car               AS model            -- 機種
                , u236d.ship_date         AS prod_date        -- 生産日
                , u236d.operation_from    AS main_function    -- 生産実績で計上する工程コード
                , u236d.operation_from    AS sub_function     -- 日報の工程コード
                , u236d.item                                  -- 品目
                , u236d.revision                              -- 版数
                /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
                , head.mach_capa                          -- タクト
                /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
                , a120d.free_alpha1       AS fnc_group        -- 工程グループ
              FROM
                zv_c_u236d  u236d     -- <作業日報出庫指示情報>
                INNER JOIN
                  zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
                  ON
                        head.ccn          = u236d.ccn
                    AND head.budget_group = u236d.budget_group_from
                    AND head.prod_date    = u236d.ship_date
                INNER JOIN
                  c_a120d  a120d      -- <区分明細マスタ>
                  ON
                        a120d.ccn         = u236d.ccn
                    AND a120d.div_no      = c_div_no_fncnum      -- 区分コード
                    AND a120d.div_dtl_no  = u236d.operation_from -- 区分明細コード(工程コード)
              WHERE
                    head.ccn      = p_ccn
                AND head.link_flg = c_edit_target
                AND (   u236d.ccn
                      , u236d.budget_group_from
                      , u236d.ship_date
                      , u236d.operation_from
                      , u236d.car
                    )
                    NOT IN
                    ( SELECT
                          act.ccn                       -- 会社コード
                        , act.budget_group              -- 予算単位コード
                        , act.prod_date                 -- 生産日
                        , act.function_                 -- 日報の工程コード
                        , act.model                     -- 機種
                      FROM
                        zv_c_u255d  act          -- <作業日報完成実績情報（ECU）>
                        INNER JOIN
                          zv_c_u231d  head       -- <作業日報ヘッダ(ECU)>
                          ON
                                head.ccn          = act.ccn
                            AND head.budget_group = act.budget_group
                            AND head.prod_date    = act.prod_date
                     WHERE
                           head.ccn      = p_ccn
                       AND head.link_flg = c_edit_target
                    )
            ) act_work
              LEFT OUTER JOIN
                zv_c_u255d  act
                ON
                      act.ccn          = act_work.ccn                   -- 会社コード
                  AND act.budget_group = act_work.budget_group          -- 予算単位コード
                  AND act.cycle_start_date = act_work.cycle_start_date  -- サイクル開始日
                  AND act.model        = act_work.model                 -- 機種
                  AND act.prod_date    = act_work.prod_date             -- 生産日
                  AND act.function_    = act_work.sub_function          -- 工程コード
          ) act_data
            LEFT OUTER JOIN
              ( SELECT
                    u236d.ccn
                  , u236d.ship_date
                  , u236d.budget_group_from
                  , u236d.operation_from
                  , u236d.item
                  , u236d.revision
                  , u236d.car
                  , SUM( u236d.qty ) AS qty
                FROM
                  zv_c_u236d  u236d     -- <作業日報出庫指示情報>
                  INNER JOIN
                    zv_c_u231d  head     -- <作業日報ヘッダ(ECU)>
                    ON
                          head.ccn          = u236d.ccn
                      AND head.budget_group = u236d.budget_group_from
                      AND head.prod_date    = u236d.ship_date
                WHERE
                      head.ccn      = p_ccn
                  AND head.link_flg = c_edit_target
                GROUP BY
                    u236d.ccn
                  , u236d.ship_date
                  , u236d.budget_group_from
                  , u236d.operation_from
                  , u236d.item
                  , u236d.revision
                  , u236d.car
            ) deli
              ON
                    deli.ccn       = act_data.ccn                       -- 会社コード
                AND deli.ship_date = act_data.prod_date                 -- 出庫日
                AND deli.budget_group_from = act_data.budget_group      -- 出庫元予算単位コード
                AND deli.operation_from    = act_data.main_function     -- 出庫元工程コード
                AND deli.item      = act_data.item                      -- 品目
                AND deli.revision  = act_data.revision                  -- 版数
                AND deli.car       = act_data.model                     -- 車種(機種)
        GROUP BY
            act_data.ccn
          , act_data.budget_group
          , act_data.model
          , act_data.prod_date
          , act_data.main_function
          , act_data.item
          , act_data.revision
          , act_data.fnc_group
          , NVL( deli.qty, 0 )
          /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
          , act_data.mach_capa                     -- タクト
          /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
      /* 2015-06-12  FW)YONEYAMA  update-end    V1.004 */
    ) result_data
      ON (
          e205d.ccn          = result_data.ccn
      AND e205d.budget_group = result_data.budget_group
      AND e205d.prod_date    = result_data.prod_date
      AND e205d.item         = result_data.item
      AND e205d.revision     = result_data.revision
      AND e205d.car          = result_data.model
      /* 2016-11-08  FW)AGATA  add-start  V1.007 */
      AND e205d.line         = c_glovia_null_string
      /* 2016-11-08  FW)AGATA  add-end    V1.007 */
    )
    WHEN MATCHED THEN
      UPDATE SET
          e205d.type_memo      = result_data.model
        /* 2015-01-29  FW)YONEYAMA  update-start  V1.003 */
        --, e205d.good_qty       = CASE WHEN result_data.fnc_group = c_fnc_group04
        --                           THEN  result_data.num
        --                           ELSE  result_data.track
        --                         END
        --, e205d.delivery_qty   = CASE WHEN result_data.fnc_group = c_fnc_group04 
        --                           THEN  result_data.qty     -- 工程グループ04(仕上げ) ：送り数
        --                           ELSE  0                   -- 工程グループ04(仕上げ)以外 ：0
        --                         END
        , e205d.good_qty       = result_data.injection - result_data.failure  -- 良品生産数( 投入 - 仕損 )
        , e205d.delivery_qty   = result_data.qty                              -- 引渡し数
        /* 2015-01-29  FW)YONEYAMA  update-end    V1.003 */
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
        , e205d.trans_qty      = result_data.change                           -- 振替数
        , e205d.tact           =  CASE WHEN result_data.fnc_group = c_fnc_group04  -- 工程グループ04(仕上げ)
                                    THEN  result_data.mach_capa 
                                    ELSE  0
                                  END                                         -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
        , e205d.user_alpha1    = result_data.function_                        -- ユーザ英字１(工程コード)
        , e205d.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
        , e205d.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
        , e205d.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ更新日時
        , e205d.update_program = c_program_name                               -- データ更新元プログラム
        , e205d.update_id      = c_resource_id                                -- データ更新元リソース
    WHEN NOT MATCHED THEN
      INSERT (
          ccn                   -- 会社コード
        , budget_group          -- 予算単位コード
        , line                  -- ラインコード
        , prod_date             -- 生産日
        , item                  -- 品目
        , revision              -- 版数
        , item_type             -- 品種タイプ
        , cus_buy_loc           -- 顧客品目番号
        , cus_rev               -- 顧客品目版数
        , car                   -- 車種コード
        , bind_qty              -- 拘束数
        , type_memo             -- 通称
        , good_qty              -- 良品生産数
        , delivery_qty          -- 引渡し数
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
        , trans_qty             -- 振替数
        , tact                  -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
        , user_alpha1           -- ユーザ英字１
        , user_alpha2           -- ユーザ英字２
        , user_alpha3           -- ユーザ英字３
        , user_num1             -- ユーザ数字１
        , user_num2             -- ユーザ数字２
        , user_num3             -- ユーザ数字３
        , user_date             -- ユーザ日付
        , user_time             -- ユーザ時間
        , lock_date             -- タイムスタンプ日付
        , lock_time             -- タイムスタンプ時刻
        , insert_dtm            -- データ登録日時
        , insert_program        -- データ登録元プログラム
        , insert_id             -- データ登録元リソース
        , update_dtm            -- データ更新日時
        , update_program        -- データ更新元プログラム
        , update_id             -- データ更新元リソース
      )
      VALUES (
          result_data.ccn               -- 会社コード
        , result_data.budget_group      -- 予算単位コード
        , c_glovia_null_string          -- ラインコード
        , result_data.prod_date         -- 生産日
        , result_data.item              -- 品目
        , result_data.revision          -- 版数
        , c_glovia_null_string          -- 品種タイプ
        , c_glovia_null_string          -- 顧客品目番号
        , c_glovia_null_string          -- 顧客品目版数
        , result_data.model             -- 車種コード
        , 0                             -- 拘束数
        , result_data.model             -- 通称
        /* 2015-01-29  FW)YONEYAMA  update-start  V1.003 */
        --, CASE WHEN result_data.fnc_group = c_fnc_group04
        --    THEN  result_data.num 
        --    ELSE  result_data.track
        --  END
        --, CASE WHEN result_data.fnc_group = c_fnc_group04 
        --    THEN  result_data.qty                      -- 工程グループ04(仕上げ) ：送り数
        --    ELSE  0                                    -- 工程グループ04(仕上げ)以外 ：0
        --  END 
        , result_data.injection - result_data.failure  -- 良品生産数( 投入 - 仕損 )
        , result_data.qty                              -- 引渡し数
        /* 2015-01-29  FW)YONEYAMA  update-end    V1.003 */
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.005 */
        , result_data.change            -- 振替数
        , CASE WHEN result_data.fnc_group = c_fnc_group04  -- 工程グループ04(仕上げ)
            THEN  result_data.mach_capa 
            ELSE  0
          END                           -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.005 */
        , result_data.function_         -- ユーザ英字１(工程コード)
        , c_glovia_null_string          -- ユーザ英字２
        , c_glovia_null_string          -- ユーザ英字３
        , 0                             -- ユーザ数字１
        , 0                             -- ユーザ数字２
        , 0                             -- ユーザ数字３
        , NULL                          -- ユーザ日付
        , c_glovia_null_string          -- ユーザ時間
        , TRUNC(SYSDATE)                -- タイムスタンプ日付
        , TO_CHAR(SYSDATE , 'HH24MISS') -- タイムスタンプ時刻
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
        , c_program_name                               -- データ登録元プログラム
        , c_resource_id                                -- データ登録元リソース
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ更新日時
        , c_program_name                               -- データ更新元プログラム
        , c_resource_id                                -- データ更新元リソース
      )
    ;
  /* 2014-12-11  FW)YONEYAMA  update-end    V1.002 */

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);

    RAISE;

END pr_regist_prod;


/* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_sql5                VARCHAR2(2000);           -- 動的SQL使用
  v_sql6                VARCHAR2(2000);           -- 動的SQL使用
  v_sql7                VARCHAR2(2000);           -- 動的SQL使用
  v_sql8                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL 削除      --       -- 仕掛、材料分をまとめて削除
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u231d
                   WHERE  zv_c_u231d.ccn          = c_e206d.ccn
                   AND    zv_c_u231d.budget_group = c_e206d.budget_group
                   AND    zv_c_u231d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u231d.ccn          = p_ccn
                   AND    zv_c_u231d.link_flg     = c_edit_target
                 )
    /* 2016-11-08  FW)AGATA  add-start  V1.007 */
    AND  c_e206d.line  = c_glovia_null_string
    /* 2016-11-08  FW)AGATA  add-end    V1.007 */
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL 追加・更新--
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_x107d_code_key2 )
  LOOP
    v_sql1 :='MERGE INTO c_e206d e206'
           ||'  USING (  '
           ||'    SELECT '
           ||'        result_work.ccn '                     -- 会社コード
           ||'      , result_work.budget_group '            -- 予算単位コード
           ||'      , result_work.model '                   -- 機種
           ||'      , result_work.prod_date '               -- 生産日
           ||'      , result_work.item '                    -- 品目
           ||'      , result_work.revision '                -- 版数
           ||'      , result_work.function_ '               -- 工程コード
           ||'      , SUM( result_work.out_value ) AS out_value_sum '     -- 不良ロス数
           ||'      , result_work.small_value '                           -- 良品外小区分
           ||'      , result_work.large_value '                           -- 良品外大区分
           ||'    FROM ( '
           ||'      SELECT '
           ||'          act.ccn '                           -- 会社コード
           ||'        , act.budget_group '                  -- 予算単位コード
           ||'        , act.model '                         -- 機種
           ||'        , act.prod_date '                     -- 生産日
           ||'        , item_data.item '                    -- 品目
           ||'        , item_data.revision '                -- 版数
           ||'        , act.function_ '                     -- 工程コード
           ||'        , act.' || rec2.characters_short2 || ' AS out_value '          -- 不良ロス数
           ||'        , '''|| rec2.characters_short3 || '''  AS small_value '        -- 良品外小区分
           ||'        , '''|| rec2.characters_short4 || '''  AS large_value '        -- 良品外大区分
           ||'      FROM '
           ||'        zv_c_u231d  repo '              -- <作業日報ヘッダ(ECU)>
           ||'        INNER JOIN '||  rec2.characters_short1 ||' act '
           ||'          ON    repo.ccn           = act.ccn '
           ||'            AND repo.budget_group  = act.budget_group '
           ||'            AND repo.prod_date     = act.prod_date '
           ||'        INNER JOIN  c_a120d  a120d '    -- <区分明細マスタ>
           ||'          ON    a120d.ccn          = act.ccn '
           ||'            AND a120d.div_no       = '''|| c_div_no_fncnum ||''''     -- 区分コード
           ||'            AND a120d.div_dtl_no   = act.function_ '                  -- 区分明細コード(工程コード)
           ||'        INNER JOIN '
           ||'          ( SELECT '
           ||'                ccn '                         -- 会社コード
           ||'              , budget_group '                -- 予算単位コード
           ||'              , cycle_start_date '            -- サイクル開始日
           ||'              , model '                       -- 機種
           ||'              , item '                        -- 品番
           ||'              , revision '                    -- 版数
           ||'              , fnc_group '                   -- 工程グループ
           ||'            FROM ';
    v_sql2 :='              ( SELECT '
           ||'                    model_item.ccn '                        -- 会社コード
           ||'                  , model_item.budget_group '               -- 予算単位コード
           ||'                  , model_item.cycle_start_date '           -- サイクル開始日
           ||'                  , model_item.model '                      -- 機種
           ||'                  , model_item.item01          AS item '              -- 品番01
           ||'                  , model_item.revision01      AS revision '          -- 版数01
           ||'                  , '''|| c_fnc_group01 ||'''  AS fnc_group '         -- 工程グループ
           ||'                FROM '
           ||'                  zv_c_u269d  model_item '      -- <作業日報機種情報（ECU）>
           ||'                  INNER JOIN '
           ||'                    ( SELECT DISTINCT '
           ||'                          act.ccn '                         -- 会社コード
           ||'                        , act.budget_group '                -- 予算単位コード
           ||'                        , act.cycle_start_date '            -- サイクル開始日
           ||'                        , act.model '                       -- 機種
           ||'                      FROM '
           ||'                        zv_c_u255d  act '        -- <作業日報完成実績情報（ECU）>
           ||'                        INNER JOIN '
           ||'                          zv_c_u231d  head '     -- <作業日報ヘッダ(ECU)>
           ||'                          ON '
           ||'                                head.ccn          = act.ccn '
           ||'                            AND head.budget_group = act.budget_group '
           ||'                            AND head.prod_date    = act.prod_date '
           ||'                      WHERE '
           ||'                            head.ccn      = '''|| p_ccn ||''''
           ||'                        AND head.link_flg = '''|| c_edit_target ||''''
           ||'                   ) model_info '
           ||'                     ON '
           ||'                           model_info.ccn              = model_item.ccn '                 -- 会社コード
           ||'                       AND model_info.budget_group     = model_item.budget_group '        -- 予算単位コード
           ||'                       AND model_info.cycle_start_date = model_item.cycle_start_date '    -- サイクル開始日
           ||'                       AND model_info.model            = model_item.model '               -- 機種
           ||'              ) '
           ||'              UNION ';
    v_sql3 :='              ( SELECT '
           ||'                    model_item.ccn '                        -- 会社コード
           ||'                  , model_item.budget_group '               -- 予算単位コード
           ||'                  , model_item.cycle_start_date '           -- サイクル開始日
           ||'                  , model_item.model '                      -- 機種
           ||'                  , model_item.item02          AS item '              -- 品番02
           ||'                  , model_item.revision02      AS revision '          -- 版数02
           ||'                  , '''|| c_fnc_group02 ||'''  AS fnc_group '         -- 工程グループ
           ||'                FROM '
           ||'                  zv_c_u269d  model_item '      -- <作業日報機種情報（ECU）>
           ||'                  INNER JOIN '
           ||'                    ( SELECT DISTINCT '
           ||'                          act.ccn '                         -- 会社コード
           ||'                        , act.budget_group '                -- 予算単位コード
           ||'                        , act.cycle_start_date '            -- サイクル開始日
           ||'                        , act.model '                       -- 機種
           ||'                      FROM '
           ||'                        zv_c_u255d  act '        -- <作業日報完成実績情報（ECU）>
           ||'                        INNER JOIN '
           ||'                          zv_c_u231d  head '     -- <作業日報ヘッダ(ECU)>
           ||'                          ON '
           ||'                                head.ccn          = act.ccn '
           ||'                            AND head.budget_group = act.budget_group '
           ||'                            AND head.prod_date    = act.prod_date '
           ||'                      WHERE '
           ||'                            head.ccn      = '''|| p_ccn ||''''
           ||'                        AND head.link_flg = '''|| c_edit_target ||''''
           ||'                   ) model_info '
           ||'                     ON '
           ||'                           model_info.ccn              = model_item.ccn '                 -- 会社コード
           ||'                       AND model_info.budget_group     = model_item.budget_group '        -- 予算単位コード
           ||'                       AND model_info.cycle_start_date = model_item.cycle_start_date '    -- サイクル開始日
           ||'                       AND model_info.model            = model_item.model '               -- 機種
           ||'              ) '
           ||'              UNION ';
    v_sql4 :='              ( SELECT '
           ||'                    model_item.ccn '                        -- 会社コード
           ||'                  , model_item.budget_group '               -- 予算単位コード
           ||'                  , model_item.cycle_start_date '           -- サイクル開始日
           ||'                  , model_item.model '                      -- 機種
           ||'                  , model_item.item03          AS item '              -- 品番03
           ||'                  , model_item.revision03      AS revision '          -- 版数03
           ||'                  , '''|| c_fnc_group03 ||'''  AS fnc_group '         -- 工程グループ
           ||'                FROM '
           ||'                  zv_c_u269d  model_item '      -- <作業日報機種情報（ECU）>
           ||'                  INNER JOIN '
           ||'                    ( SELECT DISTINCT '
           ||'                          act.ccn '                         -- 会社コード
           ||'                        , act.budget_group '                -- 予算単位コード
           ||'                        , act.cycle_start_date '            -- サイクル開始日
           ||'                        , act.model '                       -- 機種
           ||'                      FROM '
           ||'                        zv_c_u255d  act '        -- <作業日報完成実績情報（ECU）>
           ||'                        INNER JOIN '
           ||'                          zv_c_u231d  head '     -- <作業日報ヘッダ(ECU)>
           ||'                          ON '
           ||'                                head.ccn          = act.ccn '
           ||'                            AND head.budget_group = act.budget_group '
           ||'                            AND head.prod_date    = act.prod_date '
           ||'                      WHERE '
           ||'                            head.ccn      = '''|| p_ccn ||''''
           ||'                        AND head.link_flg = '''|| c_edit_target ||''''
           ||'                   ) model_info '
           ||'                     ON '
           ||'                           model_info.ccn              = model_item.ccn '                 -- 会社コード
           ||'                       AND model_info.budget_group     = model_item.budget_group '        -- 予算単位コード
           ||'                       AND model_info.cycle_start_date = model_item.cycle_start_date '    -- サイクル開始日
           ||'                       AND model_info.model            = model_item.model '               -- 機種
           ||'              ) '
           ||'              UNION ';
    v_sql5 :='              ( SELECT '
           ||'                    model_item.ccn '                        -- 会社コード
           ||'                  , model_item.budget_group '               -- 予算単位コード
           ||'                  , model_item.cycle_start_date '           -- サイクル開始日
           ||'                  , model_item.model '                      -- 機種
           ||'                  , model_item.item04          AS item '              -- 品番04
           ||'                  , model_item.revision04      AS revision '          -- 版数04
           ||'                  , '''|| c_fnc_group04 ||'''  AS fnc_group '         -- 工程グループ
           ||'                FROM '
           ||'                  zv_c_u269d  model_item '      -- <作業日報機種情報（ECU）>
           ||'                  INNER JOIN '
           ||'                    ( SELECT DISTINCT '
           ||'                          act.ccn '                         -- 会社コード
           ||'                        , act.budget_group '                -- 予算単位コード
           ||'                        , act.cycle_start_date '            -- サイクル開始日
           ||'                        , act.model '                       -- 機種
           ||'                      FROM '
           ||'                        zv_c_u255d  act '        -- <作業日報完成実績情報（ECU）>
           ||'                        INNER JOIN '
           ||'                          zv_c_u231d  head '     -- <作業日報ヘッダ(ECU)>
           ||'                          ON '
           ||'                                head.ccn          = act.ccn '
           ||'                            AND head.budget_group = act.budget_group '
           ||'                            AND head.prod_date    = act.prod_date '
           ||'                      WHERE '
           ||'                            head.ccn      = '''|| p_ccn ||''''
           ||'                        AND head.link_flg = '''|| c_edit_target ||''''
           ||'                   ) model_info '
           ||'                     ON '
           ||'                           model_info.ccn              = model_item.ccn '                 -- 会社コード
           ||'                       AND model_info.budget_group     = model_item.budget_group '        -- 予算単位コード
           ||'                       AND model_info.cycle_start_date = model_item.cycle_start_date '    -- サイクル開始日
           ||'                       AND model_info.model            = model_item.model '               -- 機種
           ||'              ) '
           ||'        ) item_data '
           ||'          ON '
           ||'                item_data.ccn              = act.ccn '                -- 会社コード
           ||'            AND item_data.budget_group     = act.budget_group '       -- 予算単位コード
           ||'            AND item_data.cycle_start_date = act.cycle_start_date '   -- サイクル開始日
           ||'            AND item_data.model            = act.model '              -- 機種
           ||'            AND item_data.fnc_group        = a120d.free_alpha1 ';     -- 工程グループ
    v_sql6 :='      WHERE '
           ||'            repo.ccn      = '''|| p_ccn ||''''
           ||'        AND repo.link_flg = '''|| c_edit_target ||''''
           ||'    ) result_work '
           ||'    GROUP BY '
           ||'        result_work.ccn '                     -- 会社コード
           ||'      , result_work.budget_group '            -- 予算単位コード
           ||'      , result_work.model '                   -- 機種
           ||'      , result_work.prod_date '               -- 生産日
           ||'      , result_work.item '                    -- 品目
           ||'      , result_work.revision '                -- 版数
           ||'      , result_work.function_ '               -- 工程コード
           ||'      , result_work.small_value '                           -- 良品外小区分
           ||'      , result_work.large_value '                           -- 良品外大区分
           ||'  ) result_data '
           ||'    ON ( '
           ||'          e206.ccn                  = result_data.ccn '           -- 会社コード
           ||'      AND e206.budget_group         = result_data.budget_group '  -- 予算単位コード
           ||'      AND e206.prod_date            = result_data.prod_date '     -- 生産日
           ||'      AND e206.item                 = result_data.item '          -- 品目
           ||'      AND e206.revision             = result_data.revision '      -- 版数
           ||'      AND e206.car                  = result_data.model '         -- 車種コード
           ||'      AND e206.total_key01          = result_data.function_ '     -- 集計キー01(工程コード)
           ||'      AND e206.good_out_small_class = result_data.small_value '   -- 良品外小区分
           /* 2016-11-08  FW)AGATA  add-start  V1.007 */
           ||'      AND e206.line                 = ''' || c_glovia_null_string || ''''  -- ラインコード 
           /* 2016-11-08  FW)AGATA  add-end    V1.007 */
           ||'  )'
           ||'WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'      e206.good_out_large_class = result_data.large_value '                           -- 良品外大区分
           ||'    , e206.loss_defect_qty      = e206.loss_defect_qty + result_data.out_value_sum '  -- 不良数
           ||'    , e206.lock_date      = '''|| TRUNC(SYSDATE) ||''''                               -- タイムスタンプ日付
           ||'    , e206.lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''                -- タイムスタンプ時刻
           ||'    , e206.update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''   -- データ更新日時
           ||'    , e206.update_program = '''|| c_program_name  ||''''                              -- データ更新元プログラム
           ||'    , e206.update_id      = '''|| c_resource_id ||'''';                               -- データ更新元リソース
    v_sql7 :='WHEN NOT MATCHED THEN'
           ||'  INSERT ('
           ||'      ccn '                    -- 会社コード
           ||'    , budget_group '           -- 予算単位コード
           ||'    , line '                   -- ラインコード
           ||'    , prod_date '              -- 生産日
           ||'    , item '                   -- 品目
           ||'    , revision '               -- 版数
           ||'    , cus_buy_loc '            -- 顧客品目番号
           ||'    , cus_rev '                -- 顧客品目版数
           ||'    , car '                    -- 車種コード
           ||'    , bind_qty '               -- 拘束数
           ||'    , total_key01 '            -- 集計キー01
           ||'    , total_key02 '            -- 集計キー02
           ||'    , total_key03 '            -- 集計キー03
           ||'    , good_out_small_class '   -- 良品外小区分
           ||'    , good_out_large_class '   -- 良品外大区分
           ||'    , loss_defect_qty '        -- 不良ロス数
           ||'    , total_class01 '          -- 集計区分01
           ||'    , total_class02 '          -- 集計区分02
           ||'    , total_class03 '          -- 集計区分03
           ||'    , user_alpha1 '            -- ユーザ英字１
           ||'    , user_alpha2 '            -- ユーザ英字２
           ||'    , user_alpha3 '            -- ユーザ英字３
           ||'    , user_num1 '              -- ユーザ数字１
           ||'    , user_num2 '              -- ユーザ数字２
           ||'    , user_num3 '              -- ユーザ数字３
           ||'    , user_date '              -- ユーザ日付
           ||'    , user_time '              -- ユーザ時間
           ||'    , lock_date '              -- タイムスタンプ日付
           ||'    , lock_time '              -- タイムスタンプ時刻
           ||'    , insert_dtm '             -- データ登録日時
           ||'    , insert_program '         -- データ登録元プログラム
           ||'    , insert_id '              -- データ登録元リソース
           ||'    , update_dtm '             -- データ更新日時
           ||'    , update_program '         -- データ更新元プログラム
           ||'    , update_id '              -- データ更新元リソース
           ||'  )';
    v_sql8 :='  VALUES ('
           ||'      result_data.ccn '                  -- 会社コード
           ||'    , result_data.budget_group '         -- 予算単位コード
           ||'    , '''|| c_glovia_null_string ||''''  -- ラインコード
           ||'    , result_data.prod_date '            -- 生産日
           ||'    , result_data.item '                 -- 品目
           ||'    , result_data.revision '             -- 版数
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目番号
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目版数
           ||'    , result_data.model '                -- 車種コード
           ||'    , '  || 0                            -- 拘束数
           ||'    , result_data.function_ '            -- 集計キー01(工程コード)
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー03
           ||'    , result_data.small_value '          -- 良品外小区分
           ||'    , result_data.large_value '          -- 良品外大区分
           ||'    , result_data.out_value_sum '        -- 不良ロス数
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分01
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分03
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字１
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字２
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字３
           ||'    , '  || 0                            -- ユーザ数字１
           ||'    , '  || 0                            -- ユーザ数字２
           ||'    , '  || 0                            -- ユーザ数字３
           ||'    , NULL '                             -- ユーザ日付
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ時間
           ||'    , '''|| TRUNC(SYSDATE) ||''''                                 -- タイムスタンプ日付
           ||'    , '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''                  -- タイムスタンプ時刻
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ登録日時
           ||'    , '''|| c_program_name ||''''                                 -- データ登録元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ登録元リソース
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ更新日時
           ||'    , '''|| c_program_name ||''''                                 -- データ更新元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ更新元リソース
           ||'  ) ';
           
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql6 : ' || v_sql6 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql7 : ' || v_sql7 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql8 : ' || v_sql8 );
    -- debug*/
    
    -- 動的SQL実行
    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6 || v_sql7 || v_sql8;
    v_count:=  v_count + SQL%ROWCOUNT ;
    
  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新(仕掛品)：' || TO_CHAR( v_count) || '件';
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
/* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績（材料）追加、更新処理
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_sql5                VARCHAR2(2000);           -- 動的SQL使用
  v_sql6                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u231d.ccn%type;
  v_bind_link_flg           c_u231d.link_flg%type;

  v_bind_line               c_e206d.line%type;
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

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key3
  )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_line           := c_glovia_null_string;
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
    v_sql1 := ' MERGE INTO c_e206d e206 '                              -- [不良・ロス実績]
           || '   USING  '
           || '     ( SELECT t01.ccn '
           || '            , t01.budget_group '
           || '            , t01.model '
           || '            , t01.prod_date '
           || '            , t01.item '
           || '            , t01.revision '
           || '            , :v_bind_pos01001 AS small_value '
           || '            , :v_bind_pos01002 AS large_value '
           || '            , SUM( ' || rec2.characters_short2 || ' ) AS out_value '
           || '       FROM   zv_c_u231d '                                  -- [作業日報ヘッダ（ECU）]
           || '         INNER JOIN ' || rec2.characters_short1 || ' t01 '
           || '           ON ( zv_c_u231d.ccn          = t01.ccn '
           || '           AND  zv_c_u231d.budget_group = t01.budget_group '
           || '           AND  zv_c_u231d.prod_date    = t01.prod_date '
           || '              ) '
           || '        WHERE  zv_c_u231d.ccn      = :v_bind_pos01003 '
           || '        AND    zv_c_u231d.link_flg = :v_bind_pos01004 ';
    v_sql2 := '        GROUP BY t01.ccn '
           || '               , t01.budget_group '
           || '               , t01.model '
           || '               , t01.prod_date '
           || '               , t01.item '
           || '               , t01.revision '
           || '               , :v_bind_pos02001 '
           || '               , :v_bind_pos02002 '
           || '     ) u231 ';
    v_sql3 := '      ON ( e206.ccn                  = u231.ccn '
           || '      AND  e206.budget_group         = u231.budget_group '
           || '      AND  e206.prod_date            = u231.prod_date '
           || '      AND  e206.item                 = u231.item '
           || '      AND  e206.revision             = u231.revision '
           || '      AND  e206.car                  = u231.model '
           || '      AND  e206.good_out_small_class = u231.small_value ' 
           /* 2016-11-08  FW)AGATA  add-start  V1.007 */
           || '      AND  e206.line                 = ''' || c_glovia_null_string || ''''  -- ラインコード 
           /* 2016-11-08  FW)AGATA  add-end    V1.007 */
           || '         ) ';

    v_sql4 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
           || '        e206.good_out_large_class = u231.large_value '        -- 良品外大区分
           || '      , e206.loss_defect_qty      = e206.loss_defect_qty + u231.out_value '          -- 不良ロス数
           || '      , e206.lock_date            = :v_bind_pos03001 '        -- タイムスタンプ日付
           || '      , e206.lock_time            = :v_bind_pos03002 '        -- タイムスタンプ時刻
           || '      , e206.update_dtm           = :v_bind_pos03003 '        -- データ登録日時
           || '      , e206.update_program       = :v_bind_pos03004 '        -- データ登録元プログラム
           || '      , e206.update_id            = :v_bind_pos03005 ';       -- データ登録元リソース

    v_sql5 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                          -- 会社コード
           || '      , budget_group '                 -- 予算単位コード
           || '      , line '                         -- ラインコード
           || '      , prod_date '                    -- 生産日
           || '      , item '                         -- 品目
           || '      , revision '                     -- 版数
           || '      , car '                          -- 車種コード
           || '      , good_out_small_class '         -- 良品外小区分
           || '      , good_out_large_class '         -- 良品外大区分
           || '      , loss_defect_qty '              -- 不良ロス数
           || '      , lock_date '                    -- タイムスタンプ日付
           || '      , lock_time '                    -- タイムスタンプ時刻
           || '      , insert_dtm '                   -- データ登録日時
           || '      , insert_program '               -- データ登録元プログラム
           || '      , insert_id '                    -- データ登録元リソース
           || '      , update_dtm '                   -- データ更新日時
           || '      , update_program '               -- データ更新元プログラム
           || '      , update_id ';                   -- データ更新元リソース
    v_sql6 := '      ) VALUES ( '
           || '        u231.ccn '                     -- 会社コード
           || '      , u231.budget_group '            -- 予算単位コード
           || '      , :v_bind_pos06001 '             -- ラインコード
           || '      , u231.prod_date '               -- 生産日
           || '      , u231.item '                    -- 品目
           || '      , u231.revision '                -- 版数
           || '      , u231.model '                   -- 車種コード
           || '      , u231.small_value '             -- 良品外小区分
           || '      , u231.large_value '             -- 良品外大区分
           || '      , u231.out_value '               -- 不良ロス数
           || '      , :v_bind_pos06002 '             -- タイムスタンプ日付
           || '      , :v_bind_pos06003 '             -- タイムスタンプ時刻
           || '      , :v_bind_pos06004 '             -- データ登録日時
           || '      , :v_bind_pos06005 '             -- データ登録元プログラム
           || '      , :v_bind_pos06006 '             -- データ登録元リソース
           || '      , :v_bind_pos06007 '             -- データ更新日時
           || '      , :v_bind_pos06008 '             -- データ更新元プログラム
           || '      , :v_bind_pos06009 '             -- データ更新元リソース
           || '      ) ';

/*
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql3);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql4);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql5);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql6);
*/

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
       , v_bind_characters_short4
       , v_bind_ccn
       , v_bind_link_flg

         -- 02XXXグループ
       , v_bind_characters_short3
       , v_bind_characters_short4

         -- 03XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 06XXXグループ
       , v_bind_line
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_insert_dtm
       , v_bind_insert_program
       , v_bind_insert_id
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(材料)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_material;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードをパラメタとして、後続バッチを呼び出す。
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
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_sel_count         NUMBER(10) := 0;          -- 処理件数
  v_ret               NUMBER(3);                -- 処理結果コード
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budget_batchs';


  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group ( p_ccn )
  LOOP
  
    -- 処理件数
    v_sel_count := v_sel_count + 1;

    -- 材料消費
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（材料）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）を呼ぶ');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

  END LOOP;
  
    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 実行中プロシージャ名を復元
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
  タイプ : プロシージャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   : 連携フラグを"2"（反映処理中）から"0"（連携対象外）に更新する。
  名前   : pr_regist_target20
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_rec_num             NUMBER(10) := 0;          -- 更新件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_target20';

  UPDATE zv_c_u231d SET
      link_flg       = c_no_link
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE  link_flg = c_edit_target
    AND  ccn      = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;

  g_buffer := '連携フラグ更新(2→0)：' || TO_CHAR( v_rec_num ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);

    RAISE;

END pr_regist_target20;


/* 2014-12-11  FW)YONEYAMA  add-start     V1.002 */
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
/* 2014-12-11  FW)YONEYAMA  add-end       V1.002 */


END C_E0325Q;
/
