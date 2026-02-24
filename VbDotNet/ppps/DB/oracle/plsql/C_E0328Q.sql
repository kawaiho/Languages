CREATE OR REPLACE PACKAGE GLOVIA.C_E0328Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（組立-６個弁）バッチ
  概要   : 
  名前   : C_E0328Q
  履歴   :
    2015-05-11  FW)YONEYAMA  新規作成  V1.001
    2015-08-25  FW)YONEYAMA  更新      V1.002
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.003
         ・ログの出力単位を１日単位に変更
    2017-06-06  FW)AGATA     更新      V1.004
         ・生産実績の良品生産数を組付-良品生産数から検査-良品生産数に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0328q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0328Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0328Q AS

  ----------------------------
  -- グローバル定数定義
  ---------------------------- 

  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0328Q';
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
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */

  -- 他の定数
  c_glovia_null_string      CONSTANT VARCHAR2(1)  := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1)  := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';      -- 反映処理中

  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                               -- 汎用マスタのマスタロケーションの設定値
  c_x107d_code_key1         CONSTANT VARCHAR2(30) := 'C_U277D_SV-2.2_TIME_CLASS';         -- 時間小区分コード
  c_x107d_code_key2         CONSTANT VARCHAR2(30) := 'C_U278D_SV-2.2_GOOD_OUT_CLASS';     -- 不良ロス実績(仕掛品） 良品外区分コード
  c_x107d_code_key3         CONSTANT VARCHAR2(30) := 'C_U244D_SV-2.2_GOOD_OUT_CLASS';     -- 不良ロス実績(材料） 良品外区分コード
  c_x107d_code_key4         CONSTANT VARCHAR2(25) := 'ZONE_SPEECH_SIX';                   -- ６個弁ゾーンのゾーンコードを取得するためのキー
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  c_x107d_code_key5         CONSTANT VARCHAR2(30)  := 'DAILY_REPORT_TIGHTENED_CLASS';     -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)   := '29';                               -- 組立-６個弁の日報コード
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
  c_proc_st_true            CONSTANT VARCHAR2(1)  := '1';                                 -- 確定締月の承認済みステータス

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 後続バッチに渡す予算単位コードの取得カーソル
  CURSOR cur_budget_group(
    x_ccn           VARCHAR2
  )
  IS
    SELECT DISTINCT
      a.budget_group
    FROM
      zv_c_u277d  a      -- 作業日報ヘッダ(組立・６個弁)
    WHERE 
           a.ccn      = x_ccn
      AND  a.link_flg = c_edit_target
    ;

  -- テーブル取得項目の設定値(汎用マスタ)取得カーソル
  CURSOR cur_c_x107d_2ndkey(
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
           ccn       = x_ccn
      AND  mas_loc   = x_mas_loc
      AND  code_key1 = x_code_key1
      AND  characters_short3 <> c_glovia_null_string
    ORDER BY
      code_key2
  ;

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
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
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */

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
                               AND code_key1 = c_x107d_code_key4      -- 6個弁ゾーンの予算単位コード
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

  -- 作業日報ヘッダ反映開始更新処理( 連携フラグを1 → 2にする ）
  FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER;

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
    p_ccn         IN  VARCHAR2
    );
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */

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

  -- 不良ロス実績(仕掛品)追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn         IN  VARCHAR2
  );

  -- 不良ロス実績(材料)追加、更新処理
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

  -- 作業日報ヘッダ反映終了更新処理( 連携フラグを2 → 0にする ）
  PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  );

  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn         IN  VARCHAR2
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
  機能   : 日報正規テーブル反映(組立‐６個弁）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0328q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0328q_main(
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
  g_active_proc := 'fn_e0328q_main';

  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.003 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.003 */

  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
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

END fn_e0328q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグが連携対象になっている日報データを正規テーブルに反映する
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
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_ret               NUMBER(10) := 0;          -- 戻り値
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN
    
    /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
    
    -- 日報ヘッダ追加、更新処理
    pr_regist_dailyrepo( p_ccn );
    
    -- 設備稼働実績追加、更新処理
    pr_regist_equipwork( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    -- 不良ロス実績(仕掛品)追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );
    
    -- 不良ロス実績(材料)追加、更新処理
    pr_regist_bad_loss_material( p_ccn );
    
    -- 後続バッチ処理の呼び出し処理
    pr_budget_batchs(   p_jobcode
                      , p_execute_datetime
                      , p_log_directory
                      , p_ccn );
    
    -- 作業日報ヘッダ反映終了更新処理
    pr_regist_target20( p_ccn );
    
  END IF;

  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  pr_update_balance_batchs(   p_jobcode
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
  概要   : 連携フラグを"1"(反映対象)から"2"(反映処理中)に更新する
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

  -- 作業日報ヘッダ(組立・６個弁)の連携フラグ更新
  UPDATE zv_c_u277d SET
      link_flg       = c_edit_target                             -- 連携フラグ
    , lock_date      = TRUNC(SYSDATE)                            -- タイムスタンプ日付
    , lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                            -- データ更新元プログラム
    , update_id      = c_resource_id                             -- データ更新元リソース
  WHERE
         link_flg = c_link_target  -- 連携フラグ
    AND  ccn      = p_ccn          -- 会社コード
  ;

  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新(1→2)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグの更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_target12;


/* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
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
                   zv_c_u277d  b     /* [作業日報ヘッダ（組立・6個弁）] */
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = b.rtg_line
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key5 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.rtg_line '             -- ラインコード
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u277d  b '        /* [作業日報ヘッダ（組立・6個弁）]*/
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = work.rtg_line '          -- ラインコード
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
          || '      , work.rtg_line '             -- ラインコード
          || '      , work.prod_date '            -- 生産日
          || '      , work.daily_report_cd '      -- 日報コード
          || '      , work.tightened_class '      -- 承認区分
          || '      , work.appr_cd '              -- 担当者コード
          || '      , '''|| TRUNC(SYSDATE) || ''''                               -- タイムスタンプ日付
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
/* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ追加、更新処理
  概要   : 日報データを日報ヘッダ[C_E201D](正規テーブル)へ反映する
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
  MERGE INTO c_e201d  a
    USING ( 
      SELECT
          b.ccn               -- 会社コード
        , b.budget_group      -- 予算単位コード
        , b.rtg_line          -- ラインコード
        , b.prod_date         -- 生産日
        , b.mach_capa         -- 設備能力
      FROM
        zv_c_u277d  b    /* [作業日報ヘッダ(組立・６個弁)] */
      WHERE
             b.ccn      = p_ccn                -- 会社コード
        AND  b.link_flg = c_edit_target        -- 連携フラグ
    ) target
    ON ( a.ccn          = target.ccn           -- 会社コード
    AND  a.budget_group = target.budget_group  -- 予算単位コード
    AND  a.line         = target.rtg_line      -- ラインコード
    AND  a.prod_date    = target.prod_date     -- 生産日
    )
  WHEN MATCHED THEN
    UPDATE SET
        a.mach_capa      = target.mach_capa                           -- 設備能力
      , a.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , a.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , a.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , a.update_program = c_program_name                             -- データ更新元プログラム
      , a.update_id      = c_resource_id                              -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        a.ccn                                      -- 会社コード
      , a.budget_group                             -- 予算単位コード
      , a.line                                     -- ラインコード
      , a.prod_date                                -- 生産日
      , a.mach_capa                                -- 設備能力
      , a.lock_date                                -- タイムスタンプ日付
      , a.lock_time                                -- タイムスタンプ時刻
      , a.insert_dtm                               -- データ登録日時
      , a.insert_program                           -- データ登録元プログラム
      , a.insert_id                                -- データ登録元リソース
      , a.update_dtm                               -- データ更新日時
      , a.update_program                           -- データ更新元プログラム
      , a.update_id                                -- データ更新元リソース
    )
    VALUES (
        target.ccn                                 -- 会社コード
      , target.budget_group                        -- 予算単位コード
      , target.rtg_line                            -- ラインコード
      , target.prod_date                           -- 生産日
      , target.mach_capa                           -- 設備能力
      , TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                             -- データ登録元プログラム
      , c_resource_id                              -- データ登録元リソース
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                             -- データ更新元プログラム
      , c_resource_id                              -- データ更新元リソース
    );

  g_buffer := '日報ヘッダ[C_E201D]へ追加(更新)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報ヘッダの更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_dailyrepo;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 設備稼働実績追加、更新処理
  概要   : 日報データを設備稼働実績[C_E203D](正規テーブル)へ反映する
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
                   FROM   zv_c_u277d     /* [作業日報ヘッダ(組立・６個弁)] */
                   WHERE  zv_c_u277d.ccn          = c_e203d.ccn
                   AND    zv_c_u277d.budget_group = c_e203d.budget_group
                   AND    zv_c_u277d.rtg_line     = c_e203d.line
                   AND    zv_c_u277d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u277d.ccn          = p_ccn
                   AND    zv_c_u277d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key1
  )
  LOOP
    -- SQL --
    v_sql1 := ' MERGE INTO c_e203d e203 '         -- [設備稼働実績]
           || '   USING  '
           || '     ( SELECT '
           || '           a.ccn '                      -- 会社コード
           || '         , a.budget_group '             -- 予算単位コード
           || '         , a.rtg_line '                 -- ラインコード
           || '         , a.prod_date '                -- 生産日
           || '         , ''' || rec.characters_short3 || ''' AS time_small_class '  -- 時間小区分
           || '         , ' || rec.characters_short2 || '     AS time '              -- 時間
           || '       FROM '
           || '         ' || rec.characters_short1 || ' a '
           || '       WHERE '
           || '              a.ccn      = ''' || p_ccn || ''''
           || '         AND  a.link_flg = ''' || c_edit_target || ''''
           || '     ) work '
           || '   ON ( e203.ccn              = work.ccn '
           || '   AND  e203.budget_group     = work.budget_group '
           || '   AND  e203.line             = work.rtg_line ' 
           || '   AND  e203.prod_date        = work.prod_date '
           || '   AND  e203.time_small_class = work.time_small_class ' 
           || '       ) '
           || '  WHEN MATCHED THEN '
           || '    UPDATE SET '
           || '        e203.time             = e203.time + work.time '              -- 時間(加算する)
           || '      , e203.lock_date        = ''' || TRUNC(SYSDATE) || ''''                     -- タイムスタンプ日付
           || '      , e203.lock_time        = ''' || TO_CHAR(SYSDATE , 'HH24MISS') || ''''      -- タイムスタンプ時刻
           || '      , e203.update_dtm       = ''' || TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''        -- データ更新日時
           || '      , e203.update_program   = ''' || c_program_name || ''''        -- データ更新元プログラム
           || '      , e203.update_id        = ''' || c_resource_id  || '''';       -- データ更新元リソース
    v_sql2 := '  WHEN NOT MATCHED THEN '
           || '    INSERT ( '
           || '        ccn '                                           -- 会社コード
           || '      , budget_group '                                  -- 予算単位コード
           || '      , line '                                          -- ラインコード
           || '      , prod_date '                                     -- 生産日
           || '      , time_small_class '                              -- 時間小区分
           || '      , time '                                          -- 時間
           || '      , lock_date '                                     -- タイムスタンプ日付
           || '      , lock_time '                                     -- タイムスタンプ時刻
           || '      , insert_dtm '                                    -- データ登録日時
           || '      , insert_program '                                -- データ登録元プログラム
           || '      , insert_id '                                     -- データ登録元リソース
           || '      , update_dtm '                                    -- データ更新日時
           || '      , update_program '                                -- データ更新元プログラム
           || '      , update_id '                                     -- データ更新元リソース
           || '    ) '
           || '    VALUES ( '
           || '        work.ccn '                                      -- 会社コード
           || '      , work.budget_group '                             -- 予算単位コード
           || '      , work.rtg_line '                                 -- ラインコード
           || '      , work.prod_date '                                -- 生産日
           || '      , work.time_small_class '                         -- 時間小区分
           || '      , work.time '                                     -- 時間
           || '      , ''' || TRUNC(SYSDATE) || ''''                   -- タイムスタンプ日付
           || '      , ''' || TO_CHAR(SYSDATE , 'HH24MISS') || ''''    -- タイムスタンプ時刻
           || '      , ''' || TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''      -- データ登録日時
           || '      , ''' || c_program_name || ''''                   -- データ登録元プログラム
           || '      , ''' || c_resource_id  || ''''                   -- データ登録元リソース
           || '      , ''' || TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''      -- データ更新日時
           || '      , ''' || c_program_name || ''''                   -- データ更新元プログラム
           || '      , ''' || c_resource_id  || ''''                   -- データ更新元リソース
           || '    ) ';

    EXECUTE IMMEDIATE v_sql1 || v_sql2;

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
  概要   : 日報データを勤務時間実績[C_E204D](正規テーブル)へ反映する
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
  MERGE INTO c_e204d e204                         -- [勤務時間実績]
    USING 
      ( SELECT
            a.ccn             -- 会社コード
          , a.budget_group    -- 予算単位コード
          , a.rtg_line        -- ラインコード
          , a.prod_date       -- 生産日
          ,   a.office_min01
            + a.office_min02
            + a.office_min03   AS office_min      -- 勤務時間01（分）?勤務時間03（分）の合計
        FROM   zv_c_u277d  a     /* [作業日報ヘッダ(組立・６個弁)] */
        WHERE  a.ccn      = p_ccn
        AND    a.link_flg = c_edit_target
      ) work
      ON ( e204.ccn          = work.ccn
      AND  e204.budget_group = work.budget_group
      AND  e204.line         = work.rtg_line
      AND  e204.prod_date    = work.prod_date
         )
  WHEN MATCHED THEN
    UPDATE SET
        e204.time           = work.office_min                              -- 時間
      , e204.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e204.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e204.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e204.update_program = c_program_name                               -- データ登録元プログラム
      , e204.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                                         -- 会社コード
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
        work.ccn                                    -- 会社コード
      , work.budget_group                           -- 予算単位コード
      , work.rtg_line                               -- ラインコード
      , work.prod_date                              -- 生産日
      , work.office_min                             -- 時間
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
  タイプ : プロシジャ
  機能   : 生産実績追加、更新処理
  概要   : 日報データを生産実績[C_E205D](正規テーブル)へ反映する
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
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d  a    /* [生産実績] */
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u277d  b    /* [作業日報ヘッダ(組立・６個弁)] */
                   WHERE  b.ccn          = a.ccn           -- 会社コード
                   AND    b.budget_group = a.budget_group  -- 予算単位コード
                   AND    b.rtg_line     = a.line          -- ラインコード
                   AND    b.prod_date    = a.prod_date     -- 生産日
                   AND    b.ccn          = p_ccn           -- 会社コード(パラメタ)
                   AND    b.link_flg     = c_edit_target   -- 反映フラグ
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  -- 生産実績[C_E205D]へ追加または更新
  MERGE INTO c_e205d  c
    USING (
      SELECT
          d.ccn                              -- 会社コード
        , d.budget_group                     -- 予算単位コード
        , d.rtg_line                         -- ラインコード
        , d.prod_date                        -- 生産日
        , d.item_type                        -- 品種タイプ
        , d.item                             -- 品目
        , d.revision                         -- 版数
        /* 2017-06-06  FW)AGATA  mod-start     V1.004 */
        --, SUM( d.act_qty02 ) AS act_qty    -- 実績数量02(組付-良品生産数)
        , SUM( d.act_qty13 ) AS act_qty      -- 実績数量13(検査-良品生産数)
        /* 2017-06-06  FW)AGATA  mod-end       V1.004 */
        , NVL( f.qty , 0 )   AS issue_qty    -- 出庫数量01(送り数)
        /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
        , SUM( trans_qty06 ) AS trans_qty06  -- 振替数量06
        , SUM( trans_qty07 ) AS trans_qty07  -- 振替数量07
        , SUM( trans_qty08 ) AS trans_qty08  -- 振替数量08
        , SUM( trans_qty09 ) AS trans_qty09  -- 振替数量09
        , SUM( trans_qty10 ) AS trans_qty10  -- 振替数量10
        , SUM( trans_qty11 ) AS trans_qty11  -- 振替数量11
        , SUM( trans_qty12 ) AS trans_qty12  -- 振替数量12
        , SUM( trans_qty13 ) AS trans_qty13  -- 振替数量13
        , SUM( trans_qty14 ) AS trans_qty14  -- 振替数量14
        , SUM( trans_qty15 ) AS trans_qty15  -- 振替数量15
        , e.mach_capa                        -- タクト
        /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
      FROM
        zv_c_u278d  d    /* [作業日報完成実績情報(組立・６個弁)] */
        INNER JOIN  zv_c_u277d  e    /* [作業日報ヘッダ(組立・６個弁)] */
          ON   e.ccn          = d.ccn           -- 会社コード
          AND  e.budget_group = d.budget_group  -- 予算単位コード
          AND  e.rtg_line     = d.rtg_line      -- ラインコード
          AND  e.zone_cd      = d.zone_cd       -- ゾーンコード
          AND  e.prod_date    = d.prod_date     -- 生産日
        LEFT OUTER JOIN
          ( SELECT
                u236d.ccn                 -- 会社コード
              , u236d.ship_date           -- 出庫日
              , u236d.budget_group_from   -- 出庫元予算単位コード
              , u236d.rtg_line_from       -- 出庫元ラインコード
              , u236d.type_               -- 品種タイプ
              , u236d.item                -- 品目
              , u236d.revision            -- 版数
              , SUM( u236d.qty ) AS qty   -- 送り数
            FROM 
              zv_c_u236d  u236d    /* [作業日報出庫指示情報] */
              INNER JOIN  zv_c_u277d  head    /* [作業日報ヘッダ(組立・６個弁)] */
                ON   head.ccn          = u236d.ccn                -- 会社コード
                AND  head.budget_group = u236d.budget_group_from  -- 予算単位コード
                AND  head.rtg_line     = u236d.rtg_line_from      -- ラインコード
                AND  head.prod_date    = u236d.ship_date          -- 生産日
            WHERE
                   head.ccn      = p_ccn                 -- 会社コード
              AND  head.link_flg = c_edit_target         -- 反映フラグ
          GROUP BY
              u236d.ccn
            , u236d.ship_date
            , u236d.budget_group_from
            , u236d.rtg_line_from
            , u236d.type_
            , u236d.item
            , u236d.revision
        ) f
          ON   f.ccn               = d.ccn             -- 会社コード
          AND  f.budget_group_from = d.budget_group    -- 出庫元予算単位コード
          AND  f.rtg_line_from     = d.rtg_line        -- 出庫元ラインコード
          AND  f.ship_date         = d.prod_date       -- 出庫日
          AND  f.type_             = d.item_type       -- 品種タイプ
          AND  f.item              = d.item            -- 品目
          AND  f.revision          = d.revision        -- 版数
      WHERE
             e.ccn      = p_ccn         -- 会社コード
        AND  e.link_flg = c_edit_target -- 反映フラグ
      GROUP BY
          d.ccn                              -- 会社コード
        , d.budget_group                     -- 予算単位コード
        , d.rtg_line                         -- ラインコード
        , d.prod_date                        -- 生産日
        , d.item_type                        -- 品種タイプ
        , d.item                             -- 品目
        , d.revision                         -- 版数
        , f.qty                              -- 出庫数量01(送り数)
        /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
        , e.mach_capa                        -- タクト
        /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
    ) target
    ON ( c.ccn          = target.ccn            -- 会社コード
    AND  c.budget_group = target.budget_group   -- 予算単位コード
    AND  c.line         = target.rtg_line       -- ラインコード
    AND  c.prod_date    = target.prod_date      -- 生産日
    AND  c.item_type    = target.item_type      -- 品種タイプ
    AND  c.item         = target.item           -- 品目
    AND  c.revision     = target.revision       -- 版数
    )
  WHEN MATCHED THEN
    UPDATE SET
        c.good_qty       = target.act_qty                             -- 良品生産数(組付-良品生産数)
      , c.delivery_qty   = target.issue_qty                           -- 送り数
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
      , c.trans_qty      =   target.trans_qty06                       -- 振替数(振替数量06?15の合計)
                           + target.trans_qty07
                           + target.trans_qty08
                           + target.trans_qty09
                           + target.trans_qty10
                           + target.trans_qty11
                           + target.trans_qty12
                           + target.trans_qty13
                           + target.trans_qty14
                           + target.trans_qty15
      , c.tact           = target.mach_capa                           -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
      , c.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c.update_program = c_program_name                             -- データ更新元プログラム
      , c.update_id      = c_resource_id                              -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        c.ccn                      -- 会社コード
      , c.budget_group             -- 予算単位コード
      , c.line                     -- ラインコード
      , c.prod_date                -- 生産日
      , c.item_type                -- 品種タイプ
      , c.item                     -- 品目
      , c.revision                 -- 版数
      , c.good_qty                 -- 良品生産数
      , c.delivery_qty             -- 引渡し数
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
      , c.trans_qty                -- 振替数
      , c.tact                     -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
      , c.lock_date                -- タイムスタンプ日付
      , c.lock_time                -- タイムスタンプ時刻
      , c.insert_dtm               -- データ登録日時
      , c.insert_program           -- データ登録元プログラム
      , c.insert_id                -- データ登録元リソース
      , c.update_dtm               -- データ更新日時
      , c.update_program           -- データ更新元プログラム
      , c.update_id                -- データ更新元リソース
      )
    VALUES (
        target.ccn                                -- 会社コード
      , target.budget_group                       -- 予算単位コード
      , target.rtg_line                           -- ラインコード
      , target.prod_date                          -- 生産日
      , target.item_type                          -- 品種タイプ
      , target.item                               -- 品目
      , target.revision                           -- 版数
      , target.act_qty                            -- 良品生産数(組付-良品生産数)
      , target.issue_qty                          -- 引渡し数
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
      ,    target.trans_qty06                     -- 振替数(振替数量06?15の合計)
         + target.trans_qty07
         + target.trans_qty08
         + target.trans_qty09
         + target.trans_qty10
         + target.trans_qty11
         + target.trans_qty12
         + target.trans_qty13
         + target.trans_qty14
         + target.trans_qty15
      , target.mach_capa                          -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
      , TRUNC(SYSDATE)                            -- タイムスタンプ日付
      , TO_CHAR(SYSDATE, 'HH24MISS')              -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ登録日時
      , c_program_name                            -- データ登録元プログラム
      , c_resource_id                             -- データ登録元リソース
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
      , c_program_name                            -- データ更新元プログラム
      , c_resource_id                             -- データ更新元リソース
    );

  g_buffer := '生産実績[C_E205D]へ追加(更新)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績の登録(更新)エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_prod;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良ロス実績(仕掛品）追加、更新処理
  概要   : 日報データを不良ロス実績[C_E206D](正規テーブル)へ反映する
  名前   : pr_regist_bad_loss_proc_item
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
  v_sql1                VARCHAR2(2000);           -- 動的SQL用の変数1
  v_sql2                VARCHAR2(2000);           -- 動的SQL用の変数2
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL           --
  -------------------
  -- 仕掛品不良・材料不良のレコード削除
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT  *
                     FROM  zv_c_u277d    /* [作業日報ヘッダ(組立・６個弁)] */
                    WHERE  zv_c_u277d.ccn          = c_e206d.ccn
                      AND  zv_c_u277d.budget_group = c_e206d.budget_group
                      AND  zv_c_u277d.rtg_line     = c_e206d.line
                      AND  zv_c_u277d.prod_date    = c_e206d.prod_date
                      AND  zv_c_u277d.ccn          = p_ccn
                      AND  zv_c_u277d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key2
  )
  LOOP

    v_sql1 := '  MERGE INTO c_e206d  c '    /* [不良・ロス実績] */
           || '    USING  '
           || '      ( SELECT '
           || '            b.ccn '                                                    -- 会社コード
           || '          , b.budget_group '                                           -- 予算単位コード
           || '          , b.rtg_line '                                               -- ラインコード
           || '          , b.prod_date '                                              -- 生産日
           || '          , b.item '                                                   -- 品目
           || '          , b.revision '                                               -- 版数
           || '          , ''' || rec.characters_short3 || ''' AS small_value '       -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''' AS large_value '       -- 良品外大区分
           || '          , SUM( b.' || rec.characters_short2 || ') AS out_value '     -- 不良ロス数
           || '        FROM '
           || '          zv_c_u277d  a '    /* [作業日報ヘッダ(組立・６個弁)] */
           || '          INNER JOIN ' || rec.characters_short1 || ' b '
           || '            ON ( a.ccn          = b.ccn '           -- 会社コード
           || '            AND  a.budget_group = b.budget_group '  -- 予算単位コード
           || '            AND  a.rtg_line     = b.rtg_line '      -- ラインコード
           || '            AND  a.zone_cd      = b.zone_cd '       -- ゾーンコード
           || '            AND  a.prod_date    = b.prod_date '     -- 生産日
           || '          ) '
           || '        WHERE  a.ccn      = ''' || p_ccn || ''''            -- 会社コード
           || '        AND    a.link_flg = ''' || c_edit_target || ''''    -- 連携フラグ
           || '        GROUP BY '
           || '            b.ccn '                                 -- 会社コード
           || '          , b.budget_group '                        -- 予算単位コード
           || '          , b.rtg_line '                            -- ラインコード
           || '          , b.prod_date '                           -- 生産日
           || '          , b.item '                                -- 品目
           || '          , b.revision '                            -- 版数
           || '          , ''' || rec.characters_short3 || ''''    -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''''    -- 良品外大区分
           || '      ) target '
           || '      ON ( c.ccn                  = target.ccn '
           || '      AND  c.budget_group         = target.budget_group '
           || '      AND  c.line                 = target.rtg_line '
           || '      AND  c.prod_date            = target.prod_date '
           || '      AND  c.item                 = target.item '
           || '      AND  c.revision             = target.revision '
           || '      AND  c.good_out_small_class = target.small_value ' 
           || '      ) ';
    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
           || '        c.good_out_large_class = target.large_value '                                      -- 良品外大区分
           || '      , c.loss_defect_qty      = c.loss_defect_qty + target.out_value '                    -- 不良ロス数
           || '      , c.lock_date            = ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '      , c.lock_time            = ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '      , c.update_dtm           = ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '      , c.update_program       = ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '      , c.update_id            = ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      (   c.ccn '                          -- 会社コード
           || '        , c.budget_group '                 -- 予算単位コード
           || '        , c.line '                         -- ラインコード
           || '        , c.prod_date '                    -- 生産日
           || '        , c.item '                         -- 品目
           || '        , c.revision '                     -- 版数
           || '        , c.good_out_small_class '         -- 良品外小区分
           || '        , c.good_out_large_class '         -- 良品外大区分
           || '        , c.loss_defect_qty '              -- 不良ロス数
           || '        , c.lock_date '                    -- タイムスタンプ日付
           || '        , c.lock_time '                    -- タイムスタンプ時刻
           || '        , c.insert_dtm '                   -- データ登録日時
           || '        , c.insert_program '               -- データ登録元プログラム
           || '        , c.insert_id '                    -- データ登録元リソース
           || '        , c.update_dtm '                   -- データ更新日時
           || '        , c.update_program '               -- データ更新元プログラム
           || '        , c.update_id '                    -- データ更新元リソース
           || '      ) VALUES '
           || '      (   target.ccn '                                            -- 会社コード
           || '        , target.budget_group '                                   -- 予算単位コード
           || '        , target.rtg_line '                                       -- ラインコード
           || '        , target.prod_date '                                      -- 生産日
           || '        , target.item '                                           -- 品目
           || '        , target.revision '                                       -- 版数
           || '        , target.small_value '                                    -- 良品外小区分
           || '        , target.large_value '                                    -- 良品外大区分
           || '        , target.out_value '                                      -- 不良ロス数
           || '        , ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '        , ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ登録日時
           || '        , ''' || c_program_name || ''''                             -- データ登録元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ登録元リソース
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '        , ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '      )  ';

    /* SQLデバッグ用
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
    */

    EXECUTE IMMEDIATE v_sql1 || v_sql2;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良ロス実績[C_E206D]_仕掛品_追加(更新)：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_proc_item;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績(材料）追加、更新処理
  概要   : 日報データを[不良ロス実績]に追加、更新する。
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
  v_sql1                VARCHAR2(2000);           -- 動的SQL用の変数1
  v_sql2                VARCHAR2(2000);           -- 動的SQL用の変数2
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key3
  )
  LOOP

    v_sql1 := '  MERGE INTO c_e206d  c '    /* [不良・ロス実績] */
           || '    USING  '
           || '      ( SELECT '
           || '            b.ccn '                                                    -- 会社コード
           || '          , b.budget_group '                                           -- 予算単位コード
           || '          , b.rtg_line '                                               -- ラインコード
           || '          , b.prod_date '                                              -- 生産日
           || '          , b.item '                                                   -- 品目
           || '          , b.revision '                                               -- 版数
           || '          , ''' || rec.characters_short3 || ''' AS small_value '       -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''' AS large_value '       -- 良品外大区分
           || '          , SUM( b.' || rec.characters_short2 || ') AS out_value '     -- 不良ロス数
           || '        FROM '
           || '          zv_c_u277d  a '    /* [作業日報ヘッダ(組立・６個弁)] */
           || '          INNER JOIN ' || rec.characters_short1 || ' b '
           || '            ON ( a.ccn          = b.ccn '           -- 会社コード
           || '            AND  a.budget_group = b.budget_group '  -- 予算単位コード
           || '            AND  a.rtg_line     = b.rtg_line '      -- ラインコード
           || '            AND  a.prod_date    = b.prod_date '     -- 生産日
           || '          ) '
           || '        WHERE  a.ccn      = ''' || p_ccn || ''''            -- 会社コード
           || '        AND    a.link_flg = ''' || c_edit_target || ''''    -- 連携フラグ
           || '        GROUP BY '
           || '            b.ccn '                                 -- 会社コード
           || '          , b.budget_group '                        -- 予算単位コード
           || '          , b.rtg_line '                            -- ラインコード
           || '          , b.prod_date '                           -- 生産日
           || '          , b.item '                                -- 品目
           || '          , b.revision '                            -- 版数
           || '          , ''' || rec.characters_short3 || ''''    -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''''    -- 良品外大区分
           || '      ) target '
           || '      ON ( c.ccn                  = target.ccn '
           || '      AND  c.budget_group         = target.budget_group '
           || '      AND  c.line                 = target.rtg_line '
           || '      AND  c.prod_date            = target.prod_date '
           || '      AND  c.item                 = target.item '
           || '      AND  c.revision             = target.revision '
           || '      AND  c.good_out_small_class = target.small_value ' 
           || '      ) ';
    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
           || '        c.good_out_large_class = target.large_value '                                      -- 良品外大区分
           || '      , c.loss_defect_qty      = c.loss_defect_qty + target.out_value '                    -- 不良ロス数
           || '      , c.lock_date            = ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '      , c.lock_time            = ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '      , c.update_dtm           = ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '      , c.update_program       = ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '      , c.update_id            = ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      (   c.ccn '                          -- 会社コード
           || '        , c.budget_group '                 -- 予算単位コード
           || '        , c.line '                         -- ラインコード
           || '        , c.prod_date '                    -- 生産日
           || '        , c.item '                         -- 品目
           || '        , c.revision '                     -- 版数
           || '        , c.good_out_small_class '         -- 良品外小区分
           || '        , c.good_out_large_class '         -- 良品外大区分
           || '        , c.loss_defect_qty '              -- 不良ロス数
           || '        , c.lock_date '                    -- タイムスタンプ日付
           || '        , c.lock_time '                    -- タイムスタンプ時刻
           || '        , c.insert_dtm '                   -- データ登録日時
           || '        , c.insert_program '               -- データ登録元プログラム
           || '        , c.insert_id '                    -- データ登録元リソース
           || '        , c.update_dtm '                   -- データ更新日時
           || '        , c.update_program '               -- データ更新元プログラム
           || '        , c.update_id '                    -- データ更新元リソース
           || '      ) VALUES '
           || '      (   target.ccn '                                            -- 会社コード
           || '        , target.budget_group '                                   -- 予算単位コード
           || '        , target.rtg_line '                                       -- ラインコード
           || '        , target.prod_date '                                      -- 生産日
           || '        , target.item '                                           -- 品目
           || '        , target.revision '                                       -- 版数
           || '        , target.small_value '                                    -- 良品外小区分
           || '        , target.large_value '                                    -- 良品外大区分
           || '        , target.out_value '                                      -- 不良ロス数
           || '        , ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '        , ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ登録日時
           || '        , ''' || c_program_name || ''''                             -- データ登録元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ登録元リソース
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '        , ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '      )  ';

    /* SQLデバッグ用
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
    */

    EXECUTE IMMEDIATE v_sql1 || v_sql2;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良ロス実績[C_E206D]_材料_追加(更新)：' || TO_CHAR( v_add_count ) || '件';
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
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得し、後続バッチを実行する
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
    
    -- 材料消費を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0332Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 出庫指示を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0331Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（材料）を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0506Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（仕掛品）を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0507Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group); 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
  END LOOP;

    g_buffer := '予算単位コード処理件数：' || TO_CHAR( v_sel_count) || '件';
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
  機能   : 作業日報ヘッダ反映終了更新処理
  概要   : 連携フラグを"2"(反映処理中)から"0"(反映対象外)に更新する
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

  -- 作業日報ヘッダ(組立・６個弁)の連携フラグ更新
  UPDATE zv_c_u277d SET
      link_flg       = c_no_link                                  -- 連携フラグ
    , lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
    , update_program = c_program_name                             -- データ更新元プログラム
    , update_id      = c_resource_id                              -- データ更新元リソース
  WHERE
         ccn      = p_ccn            -- 会社コード
    AND  link_flg = c_edit_target    -- 連携フラグ
    
  ;

  g_buffer := '連携フラグ更新(2→0)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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
  FOR rec IN cur_budget_group_2 (
      p_ccn
    , v_sime_ym
    , v_exe_ym 
  )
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
  
    g_buffer := '予算単位コード処理件数：' || TO_CHAR( v_sel_count) || '件';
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


END C_E0328Q;
/
