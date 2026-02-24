CREATE OR REPLACE PACKAGE GLOVIA.C_E0314Q AS 
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（組立‐B‐2.2）バッチ
  概要   : 
  名前   : C_E0314Q
  履歴   :
    2014-03-07  FW)SAKUMA     新規作成 V1.001
    2014-12-02  FW)YONEYAMA   更新     V1.002
         ・安全弁の生産実績の良品生産数の登録値を安全弁-組立機の良品生産数に変更
    2015-01-08  FW)YONEYAMA   更新     V1.003
         ・安全弁の品目をヘッダから取得する処理に修正
    2015-07-02  FW)YONEYAMA   更新     V1.004
         ・安全弁の複数品番で入力する処理に修正
    2015-08-20  FW)YONEYAMA  更新      V1.005
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
         ・生産実績テーブルの反映処理（安全弁）にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.004
         ・ログの出力単位を１日単位に変更
    2016-10-12  FW)AGATA     更新      V1.006
         ・安全弁の良品生産数から検査機の不良数を除外
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0314q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0314Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0314Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0314Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';
  
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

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
  --c_messageid_E0182        CONSTANT VARCHAR2(10)  := 'E0182';
  --c_message_E0182          CONSTANT VARCHAR2(100) := '生産計画[C_E207D]の登録でエラーが発生しました。';
  c_messageid_E0185         CONSTANT VARCHAR2(10)  := 'E0185';
  c_message_E0185           CONSTANT VARCHAR2(100) := '作業日報出庫指示情報[C_U236D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';
  c_message_E0209           CONSTANT VARCHAR2(150) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1)   := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)   := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)   := '2';      -- 反映処理中
  c_round_digit             CONSTANT NUMBER(1)     := 4;        -- 小数点四捨五入桁数
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';    -- MAS_LOC = 'ALL'
  c_codekey1_zone_safety    CONSTANT VARCHAR2(30)  := 'ZONE_SAFETY_VALVE';      -- 汎用マスタ用  コードキー１(安全弁ゾーン)
  c_codekey2                CONSTANT VARCHAR2(25)  := 'ZONE_B'; -- Bゾーンのゾーンコードを取得するためのキー
  /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
  c_codekey1_tightened      CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '16';                            -- 組立B2.2の日報コード
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
  /* 2015-01-08  FW)YONEYAMA  del-start     V1.003 */
  --c_bcr_type                CONSTANT VARCHAR2(3)   := 'CUR';    -- 'CUR'固定
  --c_flg_y                   CONSTANT VARCHAR2(1)   := 'Y';      -- フラグ：'Y'
  /* 2015-01-08  FW)YONEYAMA  del-end       V1.003 */
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';      -- 確定締月の承認済み

  -- 良品外小区分 --
  c_good_out_small_class_k_f1    CONSTANT VARCHAR2(4) := '9000';    -- 工程_不良
  c_good_out_small_class_k_f2    CONSTANT VARCHAR2(4) := '9100';    -- 工程_不良
  c_good_out_small_class_k_f3    CONSTANT VARCHAR2(4) := '9050';    -- 工程_品質確認ロス
  c_good_out_small_class_k_f4    CONSTANT VARCHAR2(4) := '9150';    -- 工程_品質確認ロス

  -- 良品外大区分 --
  c_good_out_large_class_z_f     CONSTANT VARCHAR2(2) := '03';      -- 材料_不良
  c_good_out_large_class_s_f     CONSTANT VARCHAR2(2) := '06';      -- 仕掛_不良
  c_good_out_large_class_z_l     CONSTANT VARCHAR2(2) := '01';      -- 材料_工程抜取ロス
  c_good_out_large_class_s_l     CONSTANT VARCHAR2(2) := '04';      -- 仕掛_品質確認ロス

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
  SELECT repo.budget_group
    FROM zv_c_u213d repo
    WHERE repo.ccn        = x_ccn
    AND  repo.link_flg    = c_edit_target
    GROUP BY budget_group;
  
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
                               AND code_key1 = c_codekey2             -- Bゾーンの予算単位コード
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

  CURSOR cur_c_x107d_2ndkey(                      -- 対象となるcodekey2のカーソル
      x_ccn         VARCHAR2,
      x_mas_loc     VARCHAR2,
      x_code_key1   VARCHAR2
    )
  IS
    SELECT 
      code_key2,
      characters_short1,
      characters_short2,
      characters_short3,
      characters_short4
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short3 <> c_glovia_null_string
    ORDER  BY code_key2
    ;

  /* 2015-07-02  FW)YONEYAMA  add-start     V1.004 */
  -- 汎用マスタの取得カーソル(安全弁-不良ロス数)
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
      , characters_short3
      , characters_short4
      , characters_short5
      , characters_short6
    FROM
      c_x107d
    WHERE
          c_x107d.ccn       = x_ccn
      AND c_x107d.mas_loc   = x_mas_loc
      AND c_x107d.code_key1 = x_code_key1
      AND c_x107d.characters_short5 <> c_glovia_null_string
    ORDER BY
      code_key2
  ;
  /* 2015-07-02  FW)YONEYAMA  add-end       V1.004 */

  /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認区分の取得カーソル
  CURSOR cur_c_x107d_2ndkey_3(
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
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */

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

  /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */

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

  -- 不良・ロス実績(仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（工程材料品番紐付けあり・なし/品質確認ロス）追加、更新処理
  PROCEDURE pr_regist_bad_loss_truefalse(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（工程材料品番紐付けあり・なし/不良）追加、更新処理
  PROCEDURE pr_regist_bad_defect_truefalse(
      p_ccn         IN  VARCHAR2
    );

  -- 生産実績テーブル（安全弁）追加、更新処理
  PROCEDURE pr_regist_prod_s_valve(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績テーブル（安全弁）追加、更新処理
  PROCEDURE pr_regist_bad_loss_s_valve(
      p_ccn         IN  VARCHAR2
    );

  -- 安全弁ゾーン作業日報出庫指示情報削除処理
  PROCEDURE pr_delete_u236d(
      p_ccn         IN  VARCHAR2
    );

  -- 安全弁作業日報出庫指示情報追加処理
  PROCEDURE pr_add_u236d(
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
    p_ccn           IN  VARCHAR2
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
  機能   : 日報正規テーブル反映(組立‐B‐2.2）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0314q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0314q_main(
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
  g_active_proc := 'fn_E0314q_main';
  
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

END fn_E0314q_main;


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

    /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */

    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );

    -- 設備稼働実績追加、更新処理  
    pr_regist_equipwork( p_ccn );

    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );

    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );

    -- 不良・ロス実績(仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );

    -- 不良・ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn );

    -- 不良・ロス実績（工程材料品番紐付けあり・なし/品質確認ロス）追加、更新処理
    pr_regist_bad_loss_truefalse( p_ccn );

    -- 不良・ロス実績（工程材料品番紐付けあり・なし/不良）追加、更新処理
    pr_regist_bad_defect_truefalse( p_ccn );

    /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
    ---- 生産実績テーブル（安全弁）追加、更新処理
    --pr_regist_prod_s_valve( p_ccn );

    ---- 安全弁ゾーン用作業日報出庫指示情報削除処理
    --pr_delete_u236d( p_ccn );

    -- 安全弁ゾーン用作業日報出庫指示情報追加、更新処理
    --pr_add_u236d( p_ccn );

    -- 不良・ロス実績テーブル（安全弁）追加、更新処理
    --pr_regist_bad_loss_s_valve( p_ccn );

    -- 安全弁ゾーン用作業日報出庫指示情報削除処理
    pr_delete_u236d( p_ccn );

    -- 安全弁ゾーン用作業日報出庫指示情報追加、更新処理
    pr_add_u236d( p_ccn );

    -- 生産実績テーブル（安全弁）追加、更新処理
    pr_regist_prod_s_valve( p_ccn );

    -- 不良・ロス実績テーブル（安全弁）追加、更新処理
    pr_regist_bad_loss_s_valve( p_ccn );
    /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */

    -- 後続バッチ処理の呼び出し処理
    pr_budget_batchs( p_jobcode
                    , p_execute_datetime
                    , p_log_directory
                    , p_ccn );

    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  --  peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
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
  v_rec_num             NUMBER(10);               -- 処理件数格納

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -- ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
  UPDATE zv_c_u213d SET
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

  UPDATE zv_c_u213d SET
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


/* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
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
                   zv_c_u213d  b     -- [作業日報ヘッダ(組立・B・2.2)]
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

  FOR rec IN cur_c_x107d_2ndkey_3 ( p_ccn, c_mas_loc_all, c_codekey1_tightened )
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
          || '        zv_c_u213d  b '        -- [作業日報ヘッダ(組立・B・2.2)]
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
/* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */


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
        repo.rtg_line,
        repo.prod_date,
        repo.mach_capa
      FROM zv_c_u213d repo
      WHERE repo.ccn        = p_ccn
      AND  repo.link_flg    = c_edit_target
      ) u213
     ON(e201.ccn          = u213.ccn
    AND e201.budget_group = u213.budget_group
    AND e201.line         = u213.rtg_line
    AND e201.prod_date    = u213.prod_date
     )
  WHEN MATCHED THEN
    UPDATE SET
      e201.mach_capa = u213.mach_capa,  --設備能力（MCT)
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
      u213.ccn,
      u213.budget_group,
      u213.rtg_line,    
      u213.prod_date,
      u213.mach_capa,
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

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_equipwork');
  --   debug*/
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
                   FROM   zv_c_u213d
                   WHERE  zv_c_u213d.ccn          = c_e203d.ccn
                   AND    zv_c_u213d.budget_group = c_e203d.budget_group
                   AND    zv_c_u213d.rtg_line     = c_e203d.line
                   AND    zv_c_u213d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u213d.ccn          = p_ccn
                   AND    zv_c_u213d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  v_mas_loc := 'ALL'; 
  v_code_key1  := 'C_U213D_B-2.2_TIME_CLASS'; --C_U213D_' || rec.ope_seq || '_TIME_CLASS';
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
    'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
  --    debug*/
  
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  LOOP
  
  -- 設備稼働実績[C_E203D]へ追加または更新
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'equipwork INNER LOOP');
  --    debug*/
  

    v_sql := 'MERGE INTO c_e203d e203'
           ||'  USING (SELECT repo.ccn,'
           ||'    repo.budget_group,'
           ||'    repo.prod_date,'
           ||'    repo.rtg_line,'
           ||     rec2.characters_short2 || ' as time_value' 
           ||'  FROM '||  rec2.characters_short1 ||' repo'
           ||'  WHERE repo.ccn          = '''|| p_ccn ||''''
           ||'  AND  repo.link_flg      = '''|| c_edit_target ||''''
           ||'  ) u213'
           ||'  ON(e203.ccn               = u213.ccn'
           ||'  AND e203.budget_group     = u213.budget_group'
           ||'  AND e203.line             = u213.rtg_line'
           ||'  AND e203.prod_date        = u213.prod_date'
           ||'  AND e203.time_small_class = '''|| rec2.characters_short3 ||'''' 
           ||'  )'
           ||'  WHEN MATCHED THEN'
           ||'    UPDATE SET'
           ||'      e203.time      = e203.time + u213.time_value, '                   --時間（分)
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
           ||'      u213.ccn,'
           ||'      u213.budget_group,'
           ||'      u213.rtg_line, '    
           ||'      u213.prod_date,'
           ||'      '''|| rec2.characters_short3 ||''','
           ||'      u213.time_value,'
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
    --    debug*/
    execute immediate v_sql || v_sql2;
  
    v_count:=  v_count+SQL%ROWCOUNT ;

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
      repo.rtg_line,   
      repo.prod_date,
      repo.office_min01,
      repo.office_min02,
      repo.office_min03
    FROM zv_c_u213d repo
    WHERE repo.ccn        = p_ccn
    AND  repo.link_flg    = c_edit_target
    ) u213
     ON(e204.ccn          = u213.ccn
    AND e204.budget_group = u213.budget_group
    AND e204.line         = u213.rtg_line
    AND e204.prod_date    = u213.prod_date
    )
  WHEN MATCHED THEN
    UPDATE SET
      e204.time      = u213.office_min01 + u213.office_min02 + u213.office_min03,  --勤務時間合計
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
      u213.ccn,
      u213.budget_group,
      u213.rtg_line,     
      u213.prod_date,
      u213.office_min01 + u213.office_min02 + u213.office_min03,                   --勤務時間合計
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
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント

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
                   FROM   zv_c_u213d
                   WHERE  zv_c_u213d.ccn          = c_e205d.ccn
                   AND    zv_c_u213d.budget_group = c_e205d.budget_group
                   AND    zv_c_u213d.rtg_line     = c_e205d.line
                   AND    zv_c_u213d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u213d.ccn          = p_ccn
                   AND    zv_c_u213d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  -- 動的SQL作成

    v_sql := 'MERGE INTO c_e205d e205 '
           ||'  USING (SELECT repores.ccn, '
           ||'  repores.budget_group, '
           ||'  repores.prod_date, '
           ||'  repores.rtg_line, '
           ||'  repores.item, '
           ||'  repores.revision,  '
           ||'  repores.type_memo, '
           ||'  repores.act_qty01, '
           --||'  ostsum.out_value            '
           ||'  NVL( ostsum.out_value, 0) AS out_value, '
           /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
           ||'  repores.trans_qty01, '       -- 振替数量01
           ||'  repores.trans_qty02, '       -- 振替数量02
           ||'  repores.trans_qty03, '       -- 振替数量03
           ||'  repores.trans_qty04, '       -- 振替数量04
           ||'  repores.trans_qty05, '       -- 振替数量05
           ||'  repores.mach_capa '          -- タクト
           /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
           ||'FROM ('
           ||'  SELECT'
           ||'    res.ccn,'
           ||'    res.budget_group,'
           ||'    res.prod_date,'
           ||'    res.rtg_line,'
           ||'    res.item,'
           ||'    res.revision,'
           ||'    res.type_memo,'
           ||'    res.act_qty01, '
           /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
           ||'    res.trans_qty01, '       -- 振替数量01
           ||'    res.trans_qty02, '       -- 振替数量02
           ||'    res.trans_qty03, '       -- 振替数量03
           ||'    res.trans_qty04, '       -- 振替数量04
           ||'    res.trans_qty05, '       -- 振替数量05
           ||'    repo.mach_capa '          -- タクト
           /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
           ||'  FROM zv_c_u213d repo'
           ||'  INNER JOIN zv_c_u214d res'
           ||'  ON  repo.ccn          = res.ccn'
           ||'  AND repo.budget_group = res.budget_group'
           ||'  AND repo.zone_cd      = res.zone_cd'
           ||'  AND repo.rtg_line     = res.rtg_line'
           ||'  AND repo.hpl          = res.hpl'
           ||'  AND repo.prod_date    = res.prod_date'
           ||'  WHERE repo.ccn        = '''|| p_ccn ||''''
           ||'  AND repo.link_flg     = '''|| c_edit_target ||''''
           ||'   ) repores'
           --||'  INNER JOIN (' --c_u236d
           ||'  LEFT OUTER JOIN (' --c_u236d
           ||'    SELECT '
           ||'      ost.ccn, '
           ||'      ost.ship_date,'
           ||'      ost.budget_group_from,'
           ||'      ost.rtg_line_from,'
           ||'      ost.item,'
           ||'      ost.revision,'
           ||'      SUM(ost.qty) as out_value'
           ||'    FROM zv_c_u236d ost' --ost; out store 「出庫」
           ;
  v_sql2 :=  '    GROUP BY ost.ccn,'
           ||'      ost.ship_date,'
           ||'      ost.budget_group_from,'
           ||'      ost.rtg_line_from,'
           ||'      ost.item,'
           ||'      ost.revision'
           ||'  ) ostsum' 
           ||'  ON  repores.ccn           = ostsum.ccn'
           ||'  AND repores.budget_group  = ostsum.budget_group_from'
           ||'  AND repores.rtg_line      = ostsum.rtg_line_from'
           ||'  AND repores.prod_date     = ostsum.ship_date'
           ||'  AND repores.item          = ostsum.item'
           ||'  AND repores.revision      = ostsum.revision'
           ;             
  v_sql3 :=  ') resostsum'
           ||' ON(e205.ccn            = resostsum.ccn'
           ||'  AND e205.budget_group = resostsum.budget_group'
           ||'  AND e205.line         = resostsum.rtg_line'
           ||'  AND e205.prod_date    = resostsum.prod_date'
           ||'  AND e205.item         = resostsum.item'
           ||'  AND e205.revision     = resostsum.revision'
           ||'   )'
           ;             
  v_sql4 :=  ' WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'    e205.type_memo = resostsum.type_memo, '
           ||'    e205.good_qty  = resostsum.act_qty01, ' 
           ||'    e205.delivery_qty  = resostsum.out_value, '
           /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
           ||'    e205.trans_qty     =   resostsum.trans_qty01 '
           ||'                         + resostsum.trans_qty02 '
           ||'                         + resostsum.trans_qty03 '
           ||'                         + resostsum.trans_qty04 '
           ||'                         + resostsum.trans_qty05, '     -- 振替数
           ||'    e205.tact          =   resostsum.mach_capa, '       -- タクト
           /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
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
           /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
           ||'    trans_qty, '                      -- 振替数
           ||'    tact, '                           -- タクト
           /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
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
           ||'    resostsum.ccn,'
           ||'    resostsum.budget_group,'
           ||'    resostsum.rtg_line, '    
           ||'    resostsum.prod_date,'
           ||'    resostsum.item,'
           ||'    resostsum.revision,'
           ||'    resostsum.type_memo,'         
           ||'    resostsum.act_qty01,'
           ||'    resostsum.out_value,'
           /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
           ||'       resostsum.trans_qty01 '
           ||'     + resostsum.trans_qty02 '
           ||'     + resostsum.trans_qty03 '
           ||'     + resostsum.trans_qty04 '
           ||'     + resostsum.trans_qty05, '     -- 振替数
           ||'    resostsum.mach_capa, '          -- タクト
           /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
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
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql2 );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql3 );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql4 );
  --    debug*/
  
  -- 動的SQL実行
  execute immediate v_sql || v_sql2 || v_sql3 || v_sql4;
 
  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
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

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_proc_item');
  --   debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  v_mas_loc := 'ALL'; 
  v_code_key1  := 'C_U214D_B-2.2_GOOD_OUT_CLASS';
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
    'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
  --    debug*/

  -------------------
  -- SQL           --       -- ここで仕掛、材料、工程材料品番紐付け分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u213d
                   WHERE  zv_c_u213d.ccn          = c_e206d.ccn
                   AND    zv_c_u213d.budget_group = c_e206d.budget_group
                   AND    zv_c_u213d.rtg_line     = c_e206d.line
                   AND    zv_c_u213d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u213d.ccn          = p_ccn
                   AND    zv_c_u213d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  LOOP

  -- 不良ロス実績[C_E206D]へ追加または更新
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
  --   debug*/


    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (SELECT t1.ccn, '
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.rtg_line,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    SUM(t1.out_value) as out_value_sum,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  FROM (';
    v_sql1 := '  SELECT res.ccn,'
           ||'    res.budget_group,'
           ||'    res.prod_date,'
           ||'    res.rtg_line,'
           ||'    res.item,'
           ||'    res.revision,'
           ||'    ' || rec2.characters_short2 || ' as out_value,'          
           ||'   '''|| rec2.characters_short3 || ''' as small_value,'          
           ||'   '''|| rec2.characters_short4 || ''' as large_value'          
           ||'  FROM zv_c_u213d repo'
           ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
           ||'   ON repo.ccn           = res.ccn'
           ||'  AND repo.budget_group  = res.budget_group'
           ||'  AND repo.zone_cd       = res.zone_cd'
           ||'  AND repo.rtg_line      = res.rtg_line'
           ||'  AND repo.hpl           = res.hpl'
           ||'  AND repo.prod_date     = res.prod_date'
           ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
           ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
           
   v_sql2 := ' )t1 GROUP BY t1.ccn,'
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.rtg_line,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  ) u213214 '
           ||'   ON(e206.ccn                  = u213214.ccn'
           ||'  AND e206.budget_group         = u213214.budget_group'
           ||'  AND e206.line                 = u213214.rtg_line'
           ||'  AND e206.prod_date            = u213214.prod_date'
           ||'  AND e206.item                 = u213214.item'
           ||'  AND e206.revision             = u213214.revision'
           ||'  AND e206.good_out_small_class = u213214.small_value' 
           ||'   )'
           ||'      WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'     e206.good_out_large_class  = u213214.large_value,'
           ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u213214.out_value_sum, '                   --不良数
           ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
           ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    update_program = '''|| c_program_name  ||''','
           ||'    update_id      = '''|| c_resource_id ||''''  
           ||'  WHERE u213214.out_value_sum IS NOT NULL ';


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
           ||'    u213214.ccn,'
           ||'    u213214.budget_group,'
           ||'    u213214.rtg_line, '    
           ||'    u213214.prod_date,'
           ||'    u213214.item,'
           ||'    u213214.revision,'
           ||'    u213214.small_value,'
           ||'    u213214.large_value,'
           ||'    u213214.out_value_sum,'
           ||'    '''|| TRUNC(SYSDATE) ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''''
           ||'  ) WHERE u213214.out_value_sum IS NOT NULL';
           
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    --    debug*/

    
    -- 動的SQL実行
    execute immediate v_sql  || v_sql1 || v_sql2 || v_sql3;
    /*debug 
    g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --    debug*/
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
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_material');
  --   debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';
 
  v_mas_loc := 'ALL'; 
  v_code_key1  := 'C_U244D_B-2.2_GOOD_OUT_CLASS';
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
    'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
  --    debug*/
    
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  LOOP
  
  -- 不良ロス実績[C_E206D]へ追加または更新
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
    --    debug*/

    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (SELECT t1.ccn, '
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.rtg_line,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    SUM(t1.out_value) as out_value_sum,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  FROM (';
    v_sql1 := '  SELECT res.ccn,'
           ||'    res.budget_group,'
           ||'    res.prod_date,'
           ||'    res.rtg_line,'
           ||'    res.item,'
           ||'    res.revision,'
           ||'    ' || rec2.characters_short2 || ' as out_value,'          
           ||'   '''|| rec2.characters_short3 || ''' as small_value,'          
           ||'   '''|| rec2.characters_short4 || ''' as large_value'          
           ||'  FROM zv_c_u213d repo'
           ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
           ||'   ON repo.ccn           = res.ccn'
           ||'  AND repo.budget_group  = res.budget_group'
           ||'  AND repo.rtg_line      = res.rtg_line'
           ||'  AND repo.prod_date     = res.prod_date'
           ||'  AND repo.zone_cd       = res.zone_cd  '   
           ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
           ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
           
   v_sql2 := ' )t1 GROUP BY t1.ccn,'
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.rtg_line,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  ) u213244 '
           ||'   ON(e206.ccn                  = u213244.ccn'
           ||'  AND e206.budget_group         = u213244.budget_group'
           ||'  AND e206.line                 = u213244.rtg_line'
           ||'  AND e206.prod_date            = u213244.prod_date'
           ||'  AND e206.item                 = u213244.item'
           ||'  AND e206.revision             = u213244.revision'
           ||'  AND e206.good_out_small_class = u213244.small_value' 
           ||'   )'
           ||'      WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'     e206.good_out_large_class  = u213244.large_value,'
           ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u213244.out_value_sum, '                   --不良数
           ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
           ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    update_program = '''|| c_program_name  ||''','
           ||'    update_id      = '''|| c_resource_id ||''''  
           ||'  WHERE u213244.out_value_sum IS NOT NULL ';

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
           ||'    u213244.ccn,'
           ||'    u213244.budget_group,'
           ||'    u213244.rtg_line, '   
           ||'    u213244.prod_date,'
           ||'    u213244.item,'
           ||'    u213244.revision,'
           ||'    u213244.small_value,'
           ||'    u213244.large_value,'
           ||'    u213244.out_value_sum,'
           ||'    '''|| TRUNC(SYSDATE) ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''''
           ||'  )'
           ||'  WHERE u213244.out_value_sum IS NOT NULL ';

           
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    --    debug*/
    
    -- 動的SQL実行
    execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3;
    /*debug 
    g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --    debug*/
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

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良・ロス実績追加、更新（工程材料品番紐付けあり・なし/品質確認ロス）処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_truefalse
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_truefalse(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_truefalse';
 
  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e206d e206                               -- [不良・ロス実績]
    USING  
      ( SELECT t01.ccn           -- 会社コード
             , t01.budget_group  -- 予算単位コード
             , t01.rtg_line      -- ラインコード
             , t01.prod_date     -- 生産日
             , MIN( t01.item_type_seq ) -- 品種順序（品種毎の合計は行わない / 工程材料品番紐付け情報と結合して取得する為に取得）
             , t01.function_            -- 工程コード
             , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END ) AS item      -- 品目（工程材料品番紐付け情報に登録されている材料品番 または 作業日報完成実績情報の品目）
             , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END ) AS revision  -- 版数（工程材料品番紐付け情報に登録されている材料版数 または 作業日報完成実績情報の版数）
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f4 ELSE c_good_out_small_class_k_f3 END ) AS small_value
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_l  ELSE c_good_out_large_class_z_l  END ) AS large_value
             , ROUND( SUM( CASE WHEN e211.ccn IS NULL THEN t01.function_loss_qty ELSE t01.function_loss_qty * e211.comp_qty END ), c_round_digit) AS function_loss_qty
             , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um          -- 在庫単位→購買単位の換算値
                   THEN
                     NULL
                   ELSE
                     CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                       THEN    -- [品目単位換算マスタ]が取得できなかった
                         NVL( to_buy_um_gen.um_scalar, 0 )
                       ELSE    -- [品目単位換算マスタ]が取得できた
                         to_buy_um_itm.um_itm_scalar
                     END
                 END
               ) AS to_buy_scalar
        FROM ( 
                -- C_U214D 作業日報完成実績情報(組立・AA・2.2)のロス数量01?15 と C_U213D 作業日報ヘッダ(組立・AA・2.2)の工程コード01?15 を UNION して取得（工程コードごとの不良数量）
                SELECT  u214d_01.ccn, u214d_01.budget_group, u214d_01.zone_cd, u214d_01.rtg_line, u214d_01.hpl, u214d_01.prod_date, u213d_01.function_, u214d_01.item_type_seq, u214d_01.item, u214d_01.revision, u214d_01.loss_qty01 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_01
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function01 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function01, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_01
                    ON
                           u213d_01.ccn          = u214d_01.ccn
                      AND  u213d_01.budget_group = u214d_01.budget_group
                      AND  u213d_01.zone_cd      = u214d_01.zone_cd
                      AND  u213d_01.rtg_line     = u214d_01.rtg_line
                      AND  u213d_01.hpl          = u214d_01.hpl
                      AND  u213d_01.prod_date    = u214d_01.prod_date
                
                UNION
                
                SELECT  u214d_02.ccn, u214d_02.budget_group, u214d_02.zone_cd, u214d_02.rtg_line, u214d_02.hpl, u214d_02.prod_date, u213d_02.function_, u214d_02.item_type_seq, u214d_02.item, u214d_02.revision, u214d_02.loss_qty02 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_02
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function02 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function02, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_02
                    ON
                           u213d_02.ccn          = u214d_02.ccn
                      AND  u213d_02.budget_group = u214d_02.budget_group
                      AND  u213d_02.zone_cd      = u214d_02.zone_cd
                      AND  u213d_02.rtg_line     = u214d_02.rtg_line
                      AND  u213d_02.hpl          = u214d_02.hpl
                      AND  u213d_02.prod_date    = u214d_02.prod_date
                
                UNION
                
                SELECT  u214d_03.ccn, u214d_03.budget_group, u214d_03.zone_cd, u214d_03.rtg_line, u214d_03.hpl, u214d_03.prod_date, u213d_03.function_, u214d_03.item_type_seq, u214d_03.item, u214d_03.revision, u214d_03.loss_qty03 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_03
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function03 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function03, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_03
                    ON
                           u213d_03.ccn          = u214d_03.ccn
                      AND  u213d_03.budget_group = u214d_03.budget_group
                      AND  u213d_03.zone_cd      = u214d_03.zone_cd
                      AND  u213d_03.rtg_line     = u214d_03.rtg_line
                      AND  u213d_03.hpl          = u214d_03.hpl
                      AND  u213d_03.prod_date    = u214d_03.prod_date
                
                UNION
                
                SELECT  u214d_04.ccn, u214d_04.budget_group, u214d_04.zone_cd, u214d_04.rtg_line, u214d_04.hpl, u214d_04.prod_date, u213d_04.function_, u214d_04.item_type_seq, u214d_04.item, u214d_04.revision, u214d_04.loss_qty04 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_04
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function04 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function04, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_04
                    ON
                           u213d_04.ccn          = u214d_04.ccn
                      AND  u213d_04.budget_group = u214d_04.budget_group
                      AND  u213d_04.zone_cd      = u214d_04.zone_cd
                      AND  u213d_04.rtg_line     = u214d_04.rtg_line
                      AND  u213d_04.hpl          = u214d_04.hpl
                      AND  u213d_04.prod_date    = u214d_04.prod_date
                
                UNION
                
                SELECT  u214d_05.ccn, u214d_05.budget_group, u214d_05.zone_cd, u214d_05.rtg_line, u214d_05.hpl, u214d_05.prod_date, u213d_05.function_, u214d_05.item_type_seq, u214d_05.item, u214d_05.revision, u214d_05.loss_qty05 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_05
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function05 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function05, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_05
                    ON
                           u213d_05.ccn          = u214d_05.ccn
                      AND  u213d_05.budget_group = u214d_05.budget_group
                      AND  u213d_05.zone_cd      = u214d_05.zone_cd
                      AND  u213d_05.rtg_line     = u214d_05.rtg_line
                      AND  u213d_05.hpl          = u214d_05.hpl
                      AND  u213d_05.prod_date    = u214d_05.prod_date
                
                UNION
                
                SELECT  u214d_06.ccn, u214d_06.budget_group, u214d_06.zone_cd, u214d_06.rtg_line, u214d_06.hpl, u214d_06.prod_date, u213d_06.function_, u214d_06.item_type_seq, u214d_06.item, u214d_06.revision, u214d_06.loss_qty06 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_06
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function06 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function06, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_06
                    ON
                           u213d_06.ccn          = u214d_06.ccn
                      AND  u213d_06.budget_group = u214d_06.budget_group
                      AND  u213d_06.zone_cd      = u214d_06.zone_cd
                      AND  u213d_06.rtg_line     = u214d_06.rtg_line
                      AND  u213d_06.hpl          = u214d_06.hpl
                      AND  u213d_06.prod_date    = u214d_06.prod_date
                
                UNION
                
                SELECT  u214d_07.ccn, u214d_07.budget_group, u214d_07.zone_cd, u214d_07.rtg_line, u214d_07.hpl, u214d_07.prod_date, u213d_07.function_, u214d_07.item_type_seq, u214d_07.item, u214d_07.revision, u214d_07.loss_qty07 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_07
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function07 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function07, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_07
                    ON
                           u213d_07.ccn          = u214d_07.ccn
                      AND  u213d_07.budget_group = u214d_07.budget_group
                      AND  u213d_07.zone_cd      = u214d_07.zone_cd
                      AND  u213d_07.rtg_line     = u214d_07.rtg_line
                      AND  u213d_07.hpl          = u214d_07.hpl
                      AND  u213d_07.prod_date    = u214d_07.prod_date
                
                UNION
                
                SELECT  u214d_08.ccn, u214d_08.budget_group, u214d_08.zone_cd, u214d_08.rtg_line, u214d_08.hpl, u214d_08.prod_date, u213d_08.function_, u214d_08.item_type_seq, u214d_08.item, u214d_08.revision, u214d_08.loss_qty08 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_08
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function08 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function08, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_08
                    ON
                           u213d_08.ccn          = u214d_08.ccn
                      AND  u213d_08.budget_group = u214d_08.budget_group
                      AND  u213d_08.zone_cd      = u214d_08.zone_cd
                      AND  u213d_08.rtg_line     = u214d_08.rtg_line
                      AND  u213d_08.hpl          = u214d_08.hpl
                      AND  u213d_08.prod_date    = u214d_08.prod_date
                
                UNION
                
                SELECT  u214d_09.ccn, u214d_09.budget_group, u214d_09.zone_cd, u214d_09.rtg_line, u214d_09.hpl, u214d_09.prod_date, u213d_09.function_, u214d_09.item_type_seq, u214d_09.item, u214d_09.revision, u214d_09.loss_qty09 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_09
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function09 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function09, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_09
                    ON
                           u213d_09.ccn          = u214d_09.ccn
                      AND  u213d_09.budget_group = u214d_09.budget_group
                      AND  u213d_09.zone_cd      = u214d_09.zone_cd
                      AND  u213d_09.rtg_line     = u214d_09.rtg_line
                      AND  u213d_09.hpl          = u214d_09.hpl
                      AND  u213d_09.prod_date    = u214d_09.prod_date
                
                UNION
                
                SELECT  u214d_10.ccn, u214d_10.budget_group, u214d_10.zone_cd, u214d_10.rtg_line, u214d_10.hpl, u214d_10.prod_date, u213d_10.function_, u214d_10.item_type_seq, u214d_10.item, u214d_10.revision, u214d_10.loss_qty10 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_10
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function10 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function10, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_10
                    ON
                           u213d_10.ccn          = u214d_10.ccn
                      AND  u213d_10.budget_group = u214d_10.budget_group
                      AND  u213d_10.zone_cd      = u214d_10.zone_cd
                      AND  u213d_10.rtg_line     = u214d_10.rtg_line
                      AND  u213d_10.hpl          = u214d_10.hpl
                      AND  u213d_10.prod_date    = u214d_10.prod_date
                
                UNION
                
                SELECT  u214d_11.ccn, u214d_11.budget_group, u214d_11.zone_cd, u214d_11.rtg_line, u214d_11.hpl, u214d_11.prod_date, u213d_11.function_, u214d_11.item_type_seq, u214d_11.item, u214d_11.revision, u214d_11.loss_qty11 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_11
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function11 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function11, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_11
                    ON
                           u213d_11.ccn          = u214d_11.ccn
                      AND  u213d_11.budget_group = u214d_11.budget_group
                      AND  u213d_11.zone_cd      = u214d_11.zone_cd
                      AND  u213d_11.rtg_line     = u214d_11.rtg_line
                      AND  u213d_11.hpl          = u214d_11.hpl
                      AND  u213d_11.prod_date    = u214d_11.prod_date
                
                UNION
                
                SELECT  u214d_12.ccn, u214d_12.budget_group, u214d_12.zone_cd, u214d_12.rtg_line, u214d_12.hpl, u214d_12.prod_date, u213d_12.function_, u214d_12.item_type_seq, u214d_12.item, u214d_12.revision, u214d_12.loss_qty12 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_12
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function12 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function12, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_12
                    ON
                           u213d_12.ccn          = u214d_12.ccn
                      AND  u213d_12.budget_group = u214d_12.budget_group
                      AND  u213d_12.zone_cd      = u214d_12.zone_cd
                      AND  u213d_12.rtg_line     = u214d_12.rtg_line
                      AND  u213d_12.hpl          = u214d_12.hpl
                      AND  u213d_12.prod_date    = u214d_12.prod_date
                
                UNION
                
                SELECT  u214d_13.ccn, u214d_13.budget_group, u214d_13.zone_cd, u214d_13.rtg_line, u214d_13.hpl, u214d_13.prod_date, u213d_13.function_, u214d_13.item_type_seq, u214d_13.item, u214d_13.revision, u214d_13.loss_qty13 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_13
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function13 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function13, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_13
                    ON
                           u213d_13.ccn          = u214d_13.ccn
                      AND  u213d_13.budget_group = u214d_13.budget_group
                      AND  u213d_13.zone_cd      = u214d_13.zone_cd
                      AND  u213d_13.rtg_line     = u214d_13.rtg_line
                      AND  u213d_13.hpl          = u214d_13.hpl
                      AND  u213d_13.prod_date    = u214d_13.prod_date
                
                UNION
                
                SELECT  u214d_14.ccn, u214d_14.budget_group, u214d_14.zone_cd, u214d_14.rtg_line, u214d_14.hpl, u214d_14.prod_date, u213d_14.function_, u214d_14.item_type_seq, u214d_14.item, u214d_14.revision, u214d_14.loss_qty14 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_14
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function14 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function14, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_14
                    ON
                           u213d_14.ccn          = u214d_14.ccn
                      AND  u213d_14.budget_group = u214d_14.budget_group
                      AND  u213d_14.zone_cd      = u214d_14.zone_cd
                      AND  u213d_14.rtg_line     = u214d_14.rtg_line
                      AND  u213d_14.hpl          = u214d_14.hpl
                      AND  u213d_14.prod_date    = u214d_14.prod_date
                
                UNION
                
                SELECT  u214d_15.ccn, u214d_15.budget_group, u214d_15.zone_cd, u214d_15.rtg_line, u214d_15.hpl, u214d_15.prod_date, u213d_15.function_, u214d_15.item_type_seq, u214d_15.item, u214d_15.revision, u214d_15.loss_qty15 AS function_loss_qty
                  FROM  zv_c_u214d  u214d_15
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function15 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function15, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_15
                    ON
                           u213d_15.ccn          = u214d_15.ccn
                      AND  u213d_15.budget_group = u214d_15.budget_group
                      AND  u213d_15.zone_cd      = u214d_15.zone_cd
                      AND  u213d_15.rtg_line     = u214d_15.rtg_line
                      AND  u213d_15.hpl          = u214d_15.hpl
                      AND  u213d_15.prod_date    = u214d_15.prod_date
             ) t01    -- 工程コード別品質確認ロス数量の取得結果
             LEFT OUTER JOIN ( SELECT
                                   ccn
                                 , budget_group
                                 , zone_cd
                                 , hpl
                                 , function_
                                 , proc_item
                                 , proc_revision
                                 , item
                                 , revision
                                 , SUM(comp_qty) AS comp_qty
                               FROM
                                 c_e211d
                               GROUP BY
                                   ccn
                                 , budget_group
                                 , zone_cd
                                 , hpl
                                 , function_
                                 , proc_item
                                 , proc_revision
                                 , item
                                 , revision
             ) e211    -- 工程材料品番紐付け情報
             ON (
                    t01.ccn          = e211.ccn
               AND  t01.budget_group = e211.budget_group
               AND  t01.zone_cd      = e211.zone_cd
               --AND  t01.hpl          = e211.hpl
               --AND  TO_CHAR( t01.item_type_seq ) = e211.hpl    -- 品種順序（工程材料品番紐付け情報はHPLに品種順序が入る）
               AND  t01.function_    = e211.function_
               AND  t01.item         = e211.proc_item          -- 仕掛品番
               AND  t01.revision     = e211.proc_revision      -- 仕掛版数
             )
             LEFT OUTER JOIN item_ccn                                -- [品目マスタ]
               ON (
                      item_ccn.ccn             = e211.ccn
                 AND  item_ccn.item            = e211.item
                 AND  item_ccn.revision        = e211.revision
             )
             LEFT OUTER JOIN um_itm_s  to_buy_um_itm                 -- [品目単位換算マスタ](購買単位変換）
               ON (
                      to_buy_um_itm.item       = item_ccn.item
                 AND  to_buy_um_itm.revision   = item_ccn.revision
                 AND  to_buy_um_itm.um_itm_in  = item_ccn.stock_um
                 AND  to_buy_um_itm.um_itm_out = item_ccn.buy_um
             )
             LEFT OUTER JOIN um_gen_s  to_buy_um_gen                 -- [一般単位換算マスタ](購買単位変換）
               ON (
                      to_buy_um_gen.um_in      = item_ccn.stock_um
                 AND  to_buy_um_gen.um_out     = item_ccn.buy_um
             )
        GROUP BY
            t01.ccn
          , t01.budget_group
          , t01.rtg_line
          , t01.prod_date
          , t01.function_
          , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END )
          , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f4 ELSE c_good_out_small_class_k_f3 END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_l  ELSE c_good_out_large_class_z_l  END )
          , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um
                THEN
                  NULL
                ELSE
                  CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                    THEN
                      NVL( to_buy_um_gen.um_scalar, 0 )
                    ELSE
                      to_buy_um_itm.um_itm_scalar
                  END
              END
            )
     ) main
     ON (
            e206.ccn                  = main.ccn
       AND  e206.budget_group         = main.budget_group
       AND  e206.line                 = main.rtg_line
       AND  e206.prod_date            = main.prod_date
       AND  e206.item                 = main.item
       AND  e206.revision             = main.revision
       AND  e206.total_key01          = main.function_     -- 集計キー01（工程コード）
       AND  e206.good_out_small_class = main.small_value
     ) 

  WHEN MATCHED THEN
    UPDATE SET
        e206.good_out_large_class = main.large_value                                 -- 良品外大区分
      --, e206.loss_defect_qty      = e206.loss_defect_qty + main.function_loss_qty    -- 不良ロス数
      , e206.loss_defect_qty      =  CASE WHEN main.to_buy_scalar IS NULL            -- 不良ロス数
                                       THEN
                                         e206.loss_defect_qty + main.function_loss_qty
                                       ELSE
                                         e206.loss_defect_qty + ( main.function_loss_qty * main.to_buy_scalar )
                                     END
      , e206.lock_date            = TRUNC(SYSDATE)                                   -- タイムスタンプ日付
      , e206.lock_time            = TO_CHAR(SYSDATE , 'HH24MISS')                    -- タイムスタンプ時刻
      , e206.update_dtm           = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')       -- データ登録日時
      , e206.update_program       = c_program_name                                   -- データ登録元プログラム
      , e206.update_id            = c_resource_id                                    -- データ登録元リソース

  WHEN NOT MATCHED THEN 
    INSERT 
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , total_key01                                 -- 集計区分01
      , total_key02                                 -- 集計区分02
      , total_key03                                 -- 集計区分03
      , good_out_small_class                        -- 良品外小区分
      , good_out_large_class                        -- 良品外大区分
      , loss_defect_qty                             -- 不良ロス数
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES ( 
        main.ccn                                    -- 会社コード
      , main.budget_group                           -- 予算単位コード
      , main.rtg_line                               -- ラインコード
      , main.prod_date                              -- 生産日
      , main.item                                   -- 品目
      , main.revision                               -- 版数
      , main.function_                              -- 集計区分01(工程コード)
      , c_glovia_null_string                        -- 集計区分02(未設定)
      , c_glovia_null_string                        -- 集計区分03(未設定)
      , main.small_value                            -- 良品外小区分
      , main.large_value                            -- 良品外大区分
      --, main.function_loss_qty                      -- 不良ロス数
      , CASE WHEN main.to_buy_scalar IS NULL        -- 不良ロス数
          THEN
            main.function_loss_qty
          ELSE
            main.function_loss_qty * main.to_buy_scalar
        END
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
      )
  ;

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(工程材料品番紐付けあり・なし)[C_E206D]追加・更新【品質確認ロス】：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_truefalse;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良・ロス実績追加、更新（工程材料品番紐付けあり・なし/不良）処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_defect_truefalse
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_defect_truefalse(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_defect_truefalse';
 
  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e206d e206                               -- [不良・ロス実績]
    USING  
      ( SELECT t01.ccn           -- 会社コード
             , t01.budget_group  -- 予算単位コード
             , t01.rtg_line      -- ラインコード
             , t01.prod_date     -- 生産日
             , MIN( t01.item_type_seq ) -- 品種順序（品種毎の合計は行わない / 工程材料品番紐付け情報と結合して取得する為に取得）
             , t01.function_            -- 工程コード
             , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END ) AS item      -- 品目（工程材料品番紐付け情報に登録されている材料品番 または 作業日報完成実績情報の品目）
             , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END ) AS revision  -- 版数（工程材料品番紐付け情報に登録されている材料版数 または 作業日報完成実績情報の版数）
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f2 ELSE c_good_out_small_class_k_f1 END ) AS small_value
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_f  ELSE c_good_out_large_class_z_f  END ) AS large_value
             , ROUND( SUM( CASE WHEN e211.ccn IS NULL THEN t01.function_defect_qty ELSE t01.function_defect_qty * e211.comp_qty END ), c_round_digit) AS function_defect_qty
             , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um          -- 在庫単位→購買単位の換算値
                   THEN
                     NULL
                   ELSE
                     CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                       THEN    -- [品目単位換算マスタ]が取得できなかった
                         NVL( to_buy_um_gen.um_scalar, 0 )
                       ELSE    -- [品目単位換算マスタ]が取得できた
                         to_buy_um_itm.um_itm_scalar
                     END
                 END
               ) AS to_buy_scalar
        FROM ( 
                -- C_U214D 作業日報完成実績情報(組立・B・2.2)の不良数量01?15 と C_U213D 作業日報ヘッダ(組立・B・2.2)の工程コード01?15 を UNION して取得（工程コードごとの不良数量）
                SELECT  u214d_01.ccn, u214d_01.budget_group, u214d_01.zone_cd, u214d_01.rtg_line, u214d_01.hpl, u214d_01.prod_date, u213d_01.function_, u214d_01.item_type_seq, u214d_01.item, u214d_01.revision, u214d_01.defect_qty01 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_01
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function01 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function01, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_01
                    ON
                           u213d_01.ccn          = u214d_01.ccn
                      AND  u213d_01.budget_group = u214d_01.budget_group
                      AND  u213d_01.zone_cd      = u214d_01.zone_cd
                      AND  u213d_01.rtg_line     = u214d_01.rtg_line
                      AND  u213d_01.hpl          = u214d_01.hpl
                      AND  u213d_01.prod_date    = u214d_01.prod_date
                
                UNION
                
                SELECT  u214d_02.ccn, u214d_02.budget_group, u214d_02.zone_cd, u214d_02.rtg_line, u214d_02.hpl, u214d_02.prod_date, u213d_02.function_, u214d_02.item_type_seq, u214d_02.item, u214d_02.revision, u214d_02.defect_qty02 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_02
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function02 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function02, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_02
                    ON
                           u213d_02.ccn          = u214d_02.ccn
                      AND  u213d_02.budget_group = u214d_02.budget_group
                      AND  u213d_02.zone_cd      = u214d_02.zone_cd
                      AND  u213d_02.rtg_line     = u214d_02.rtg_line
                      AND  u213d_02.hpl          = u214d_02.hpl
                      AND  u213d_02.prod_date    = u214d_02.prod_date
                
                UNION
                
                SELECT  u214d_03.ccn, u214d_03.budget_group, u214d_03.zone_cd, u214d_03.rtg_line, u214d_03.hpl, u214d_03.prod_date, u213d_03.function_, u214d_03.item_type_seq, u214d_03.item, u214d_03.revision, u214d_03.defect_qty03 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_03
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function03 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function03, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_03
                    ON
                           u213d_03.ccn          = u214d_03.ccn
                      AND  u213d_03.budget_group = u214d_03.budget_group
                      AND  u213d_03.zone_cd      = u214d_03.zone_cd
                      AND  u213d_03.rtg_line     = u214d_03.rtg_line
                      AND  u213d_03.hpl          = u214d_03.hpl
                      AND  u213d_03.prod_date    = u214d_03.prod_date
                
                UNION
                
                SELECT  u214d_04.ccn, u214d_04.budget_group, u214d_04.zone_cd, u214d_04.rtg_line, u214d_04.hpl, u214d_04.prod_date, u213d_04.function_, u214d_04.item_type_seq, u214d_04.item, u214d_04.revision, u214d_04.defect_qty04 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_04
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function04 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function04, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_04
                    ON
                           u213d_04.ccn          = u214d_04.ccn
                      AND  u213d_04.budget_group = u214d_04.budget_group
                      AND  u213d_04.zone_cd      = u214d_04.zone_cd
                      AND  u213d_04.rtg_line     = u214d_04.rtg_line
                      AND  u213d_04.hpl          = u214d_04.hpl
                      AND  u213d_04.prod_date    = u214d_04.prod_date
                
                UNION
                
                SELECT  u214d_05.ccn, u214d_05.budget_group, u214d_05.zone_cd, u214d_05.rtg_line, u214d_05.hpl, u214d_05.prod_date, u213d_05.function_, u214d_05.item_type_seq, u214d_05.item, u214d_05.revision, u214d_05.defect_qty05 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_05
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function05 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function05, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_05
                    ON
                           u213d_05.ccn          = u214d_05.ccn
                      AND  u213d_05.budget_group = u214d_05.budget_group
                      AND  u213d_05.zone_cd      = u214d_05.zone_cd
                      AND  u213d_05.rtg_line     = u214d_05.rtg_line
                      AND  u213d_05.hpl          = u214d_05.hpl
                      AND  u213d_05.prod_date    = u214d_05.prod_date
                
                UNION
                
                SELECT  u214d_06.ccn, u214d_06.budget_group, u214d_06.zone_cd, u214d_06.rtg_line, u214d_06.hpl, u214d_06.prod_date, u213d_06.function_, u214d_06.item_type_seq, u214d_06.item, u214d_06.revision, u214d_06.defect_qty06 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_06
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function06 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function06, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_06
                    ON
                           u213d_06.ccn          = u214d_06.ccn
                      AND  u213d_06.budget_group = u214d_06.budget_group
                      AND  u213d_06.zone_cd      = u214d_06.zone_cd
                      AND  u213d_06.rtg_line     = u214d_06.rtg_line
                      AND  u213d_06.hpl          = u214d_06.hpl
                      AND  u213d_06.prod_date    = u214d_06.prod_date
                
                UNION
                
                SELECT  u214d_07.ccn, u214d_07.budget_group, u214d_07.zone_cd, u214d_07.rtg_line, u214d_07.hpl, u214d_07.prod_date, u213d_07.function_, u214d_07.item_type_seq, u214d_07.item, u214d_07.revision, u214d_07.defect_qty07 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_07
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function07 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function07, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_07
                    ON
                           u213d_07.ccn          = u214d_07.ccn
                      AND  u213d_07.budget_group = u214d_07.budget_group
                      AND  u213d_07.zone_cd      = u214d_07.zone_cd
                      AND  u213d_07.rtg_line     = u214d_07.rtg_line
                      AND  u213d_07.hpl          = u214d_07.hpl
                      AND  u213d_07.prod_date    = u214d_07.prod_date
                
                UNION
                
                SELECT  u214d_08.ccn, u214d_08.budget_group, u214d_08.zone_cd, u214d_08.rtg_line, u214d_08.hpl, u214d_08.prod_date, u213d_08.function_, u214d_08.item_type_seq, u214d_08.item, u214d_08.revision, u214d_08.defect_qty08 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_08
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function08 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function08, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_08
                    ON
                           u213d_08.ccn          = u214d_08.ccn
                      AND  u213d_08.budget_group = u214d_08.budget_group
                      AND  u213d_08.zone_cd      = u214d_08.zone_cd
                      AND  u213d_08.rtg_line     = u214d_08.rtg_line
                      AND  u213d_08.hpl          = u214d_08.hpl
                      AND  u213d_08.prod_date    = u214d_08.prod_date
                
                UNION
                
                SELECT  u214d_09.ccn, u214d_09.budget_group, u214d_09.zone_cd, u214d_09.rtg_line, u214d_09.hpl, u214d_09.prod_date, u213d_09.function_, u214d_09.item_type_seq, u214d_09.item, u214d_09.revision, u214d_09.defect_qty09 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_09
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function09 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function09, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_09
                    ON
                           u213d_09.ccn          = u214d_09.ccn
                      AND  u213d_09.budget_group = u214d_09.budget_group
                      AND  u213d_09.zone_cd      = u214d_09.zone_cd
                      AND  u213d_09.rtg_line     = u214d_09.rtg_line
                      AND  u213d_09.hpl          = u214d_09.hpl
                      AND  u213d_09.prod_date    = u214d_09.prod_date
                
                UNION
                
                SELECT  u214d_10.ccn, u214d_10.budget_group, u214d_10.zone_cd, u214d_10.rtg_line, u214d_10.hpl, u214d_10.prod_date, u213d_10.function_, u214d_10.item_type_seq, u214d_10.item, u214d_10.revision, u214d_10.defect_qty10 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_10
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function10 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function10, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_10
                    ON
                           u213d_10.ccn          = u214d_10.ccn
                      AND  u213d_10.budget_group = u214d_10.budget_group
                      AND  u213d_10.zone_cd      = u214d_10.zone_cd
                      AND  u213d_10.rtg_line     = u214d_10.rtg_line
                      AND  u213d_10.hpl          = u214d_10.hpl
                      AND  u213d_10.prod_date    = u214d_10.prod_date
                
                UNION
                
                SELECT  u214d_11.ccn, u214d_11.budget_group, u214d_11.zone_cd, u214d_11.rtg_line, u214d_11.hpl, u214d_11.prod_date, u213d_11.function_, u214d_11.item_type_seq, u214d_11.item, u214d_11.revision, u214d_11.defect_qty11 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_11
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function11 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function11, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_11
                    ON
                           u213d_11.ccn          = u214d_11.ccn
                      AND  u213d_11.budget_group = u214d_11.budget_group
                      AND  u213d_11.zone_cd      = u214d_11.zone_cd
                      AND  u213d_11.rtg_line     = u214d_11.rtg_line
                      AND  u213d_11.hpl          = u214d_11.hpl
                      AND  u213d_11.prod_date    = u214d_11.prod_date
                
                UNION
                
                SELECT  u214d_12.ccn, u214d_12.budget_group, u214d_12.zone_cd, u214d_12.rtg_line, u214d_12.hpl, u214d_12.prod_date, u213d_12.function_, u214d_12.item_type_seq, u214d_12.item, u214d_12.revision, u214d_12.defect_qty12 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_12
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function12 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function12, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_12
                    ON
                           u213d_12.ccn          = u214d_12.ccn
                      AND  u213d_12.budget_group = u214d_12.budget_group
                      AND  u213d_12.zone_cd      = u214d_12.zone_cd
                      AND  u213d_12.rtg_line     = u214d_12.rtg_line
                      AND  u213d_12.hpl          = u214d_12.hpl
                      AND  u213d_12.prod_date    = u214d_12.prod_date
                
                UNION
                
                SELECT  u214d_13.ccn, u214d_13.budget_group, u214d_13.zone_cd, u214d_13.rtg_line, u214d_13.hpl, u214d_13.prod_date, u213d_13.function_, u214d_13.item_type_seq, u214d_13.item, u214d_13.revision, u214d_13.defect_qty13 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_13
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function13 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function13, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_13
                    ON
                           u213d_13.ccn          = u214d_13.ccn
                      AND  u213d_13.budget_group = u214d_13.budget_group
                      AND  u213d_13.zone_cd      = u214d_13.zone_cd
                      AND  u213d_13.rtg_line     = u214d_13.rtg_line
                      AND  u213d_13.hpl          = u214d_13.hpl
                      AND  u213d_13.prod_date    = u214d_13.prod_date
                
                UNION
                
                SELECT  u214d_14.ccn, u214d_14.budget_group, u214d_14.zone_cd, u214d_14.rtg_line, u214d_14.hpl, u214d_14.prod_date, u213d_14.function_, u214d_14.item_type_seq, u214d_14.item, u214d_14.revision, u214d_14.defect_qty14 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_14
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function14 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function14, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_14
                    ON
                           u213d_14.ccn          = u214d_14.ccn
                      AND  u213d_14.budget_group = u214d_14.budget_group
                      AND  u213d_14.zone_cd      = u214d_14.zone_cd
                      AND  u213d_14.rtg_line     = u214d_14.rtg_line
                      AND  u213d_14.hpl          = u214d_14.hpl
                      AND  u213d_14.prod_date    = u214d_14.prod_date
                
                UNION
                
                SELECT  u214d_15.ccn, u214d_15.budget_group, u214d_15.zone_cd, u214d_15.rtg_line, u214d_15.hpl, u214d_15.prod_date, u213d_15.function_, u214d_15.item_type_seq, u214d_15.item, u214d_15.revision, u214d_15.defect_qty15 AS function_defect_qty
                  FROM  zv_c_u214d  u214d_15
                    INNER JOIN ( 
                      SELECT  ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function15 AS function_
                        FROM  zv_c_u213d
                       WHERE  zv_c_u213d.ccn         = p_ccn
                         AND  NVL( zv_c_u213d.function15, c_glovia_null_string) <> c_glovia_null_string
                         AND  zv_c_u213d.link_flg    = c_edit_target
                    ) u213d_15
                    ON
                           u213d_15.ccn          = u214d_15.ccn
                      AND  u213d_15.budget_group = u214d_15.budget_group
                      AND  u213d_15.zone_cd      = u214d_15.zone_cd
                      AND  u213d_15.rtg_line     = u214d_15.rtg_line
                      AND  u213d_15.hpl          = u214d_15.hpl
                      AND  u213d_15.prod_date    = u214d_15.prod_date
             ) t01    -- 工程コード別不良数量の取得結果
             LEFT OUTER JOIN ( SELECT
                                   ccn
                                 , budget_group
                                 , zone_cd
                                 , hpl
                                 , function_
                                 , proc_item
                                 , proc_revision
                                 , item
                                 , revision
                                 , SUM(comp_qty) AS comp_qty
                               FROM
                                 c_e211d
                               GROUP BY
                                   ccn
                                 , budget_group
                                 , zone_cd
                                 , hpl
                                 , function_
                                 , proc_item
                                 , proc_revision
                                 , item
                                 , revision
             ) e211    -- 工程材料品番紐付け情報
             ON (
                    t01.ccn          = e211.ccn
               AND  t01.budget_group = e211.budget_group
               AND  t01.zone_cd      = e211.zone_cd
               --AND  t01.hpl          = e211.hpl
               --AND  TO_CHAR( t01.item_type_seq ) = e211.hpl     -- 品種順序（工程材料品番紐付け情報はHPLに品種順序が入る)
               AND  t01.function_    = e211.function_
               AND  t01.item         = e211.proc_item           -- 仕掛品番
               AND  t01.revision     = e211.proc_revision       -- 仕掛版数
             )
             LEFT OUTER JOIN item_ccn                                -- [品目マスタ]
               ON (
                      item_ccn.ccn             = e211.ccn
                 AND  item_ccn.item            = e211.item
                 AND  item_ccn.revision        = e211.revision
             )
             LEFT OUTER JOIN um_itm_s  to_buy_um_itm                 -- [品目単位換算マスタ](購買単位変換）
               ON (
                      to_buy_um_itm.item       = item_ccn.item
                 AND  to_buy_um_itm.revision   = item_ccn.revision
                 AND  to_buy_um_itm.um_itm_in  = item_ccn.stock_um
                 AND  to_buy_um_itm.um_itm_out = item_ccn.buy_um
             )
             LEFT OUTER JOIN um_gen_s  to_buy_um_gen                 -- [一般単位換算マスタ](購買単位変換）
               ON (
                      to_buy_um_gen.um_in      = item_ccn.stock_um
                 AND  to_buy_um_gen.um_out     = item_ccn.buy_um
             )
        GROUP BY
            t01.ccn
          , t01.budget_group
          , t01.rtg_line
          , t01.prod_date
          , t01.function_
          , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END )
          , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f2 ELSE c_good_out_small_class_k_f1 END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_f  ELSE c_good_out_large_class_z_f  END )
          , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um
                THEN
                  NULL
                ELSE
                  CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                    THEN    -- [品目単位換算マスタ]が取得できなかった
                      NVL( to_buy_um_gen.um_scalar, 0 )
                    ELSE    -- [品目単位換算マスタ]が取得できた
                      to_buy_um_itm.um_itm_scalar
                  END
              END
            )
     ) main
     ON (
            e206.ccn                  = main.ccn
       AND  e206.budget_group         = main.budget_group
       AND  e206.line                 = main.rtg_line
       AND  e206.prod_date            = main.prod_date
       AND  e206.item                 = main.item
       AND  e206.revision             = main.revision
       AND  e206.total_key01          = main.function_     -- 集計キー01（工程コード）
       AND  e206.good_out_small_class = main.small_value
     ) 

  WHEN MATCHED THEN
    UPDATE SET
        e206.good_out_large_class = main.large_value                                 -- 良品外大区分
      --, e206.loss_defect_qty      = e206.loss_defect_qty + main.function_defect_qty  -- 不良ロス数
      , e206.loss_defect_qty      = CASE WHEN main.to_buy_scalar IS NULL             -- 不良ロス数
                                      THEN
                                        e206.loss_defect_qty + main.function_defect_qty
                                      ELSE
                                        e206.loss_defect_qty + ( main.function_defect_qty * main.to_buy_scalar )
                                    END
      , e206.lock_date            = TRUNC(SYSDATE)                                   -- タイムスタンプ日付
      , e206.lock_time            = TO_CHAR(SYSDATE , 'HH24MISS')                    -- タイムスタンプ時刻
      , e206.update_dtm           = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')       -- データ登録日時
      , e206.update_program       = c_program_name                                   -- データ登録元プログラム
      , e206.update_id            = c_resource_id                                    -- データ登録元リソース

  WHEN NOT MATCHED THEN 
    INSERT 
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , total_key01                                 -- 集計区分01
      , total_key02                                 -- 集計区分02
      , total_key03                                 -- 集計区分03
      , good_out_small_class                        -- 良品外小区分
      , good_out_large_class                        -- 良品外大区分
      , loss_defect_qty                             -- 不良ロス数
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES ( 
        main.ccn                                    -- 会社コード
      , main.budget_group                           -- 予算単位コード
      , main.rtg_line                               -- ラインコード
      , main.prod_date                              -- 生産日
      , main.item                                   -- 品目
      , main.revision                               -- 版数
      , main.function_                              -- 集計区分01(工程コード)
      , c_glovia_null_string                        -- 集計区分02(未設定)
      , c_glovia_null_string                        -- 集計区分03(未設定)
      , main.small_value                            -- 良品外小区分
      , main.large_value                            -- 良品外大区分
      --, main.function_defect_qty                    -- 不良ロス数
      , CASE WHEN main.to_buy_scalar IS NULL        -- 不良ロス数
          THEN
            main.function_defect_qty
          ELSE
            main.function_defect_qty * main.to_buy_scalar
        END
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
      )
  ;

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(工程材料品番紐付けあり・なし)[C_E206D]追加・更新【不良】：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_defect_truefalse;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産実績テーブル[C_E205D]へ追加または更新(安全弁）
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[生産実績]に追加、更新する。   
  名前   : pr_regist_prod_s_valve
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_prod_s_valve(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod_s_valve';


  -- 生産実績テーブル[C_E205D]へ追加または更新(安全弁）
  MERGE INTO c_e205d e205
    USING (
      /* 2015-01-08  FW)YONEYAMA  update-start  V1.003 */
      --SELECT
      --repo.ccn,
      --repo.budget_group,
      --repo.rtg_line,
      --repo.hpl,
      --repo.prod_date,
      --bom.comp_item AS item,
      --bom.comp_rev  AS revision,
      --repo.other_qty03,
      --/* >> 2014-12-02  FW)YONEYAMA  add-start     V1.002 */
      --repo.other_qty01             -- 組立機の良品生産数
      --/* << 2014-12-02  FW)YONEYAMA  add-end       V1.002 */
      --FROM (((((zv_c_u213d repo 
      --INNER JOIN zv_c_u214d res 
      --ON  repo.ccn = res.ccn
      --AND repo.budget_group = res.budget_group
      --AND repo.zone_cd = res.zone_cd
      --AND repo.rtg_line = res.rtg_line
      --AND repo.hpl = res.hpl
      --AND repo.prod_date = res.prod_date
      --AND res.item_type_seq = ( SELECT                          -- 品種タイプの最小
      --                            MIN(zv_c_u214d.item_type_seq)
      --                          FROM
      --                            zv_c_u214d
      --                          INNER JOIN
      --                            zv_c_u214d zv_c_u214d_2
      --                            ON
      --                                  zv_c_u214d_2.ccn          = zv_c_u214d.ccn
      --                              AND zv_c_u214d_2.budget_group = zv_c_u214d.budget_group
      --                              AND zv_c_u214d_2.zone_cd      = zv_c_u214d.zone_cd
      --                              AND zv_c_u214d_2.rtg_line     = zv_c_u214d.rtg_line
      --                              AND zv_c_u214d_2.hpl          = zv_c_u214d.hpl
      --                              AND zv_c_u214d_2.prod_date    = zv_c_u214d.prod_date
      --                        )
      --  )
      --  INNER JOIN bom 
      --  ON  res.ccn = bom.ccn
      --  AND res.item = bom.item
      --  AND res.revision = bom.revision)
      --  INNER JOIN item_ccn 
      --  ON  res.ccn = item_ccn.ccn
      --  AND res.item = item_ccn.item
      --  AND res.revision = item_ccn.revision)
      --  INNER JOIN c_a105d
      --  ON  bom.ccn = c_a105d.ccn
      --  AND bom.comp_item = c_a105d.item
      --  AND bom.comp_rev  = c_a105d.revision)
      --  INNER JOIN c_x107d
      --  ON  res.ccn = c_x107d.ccn)
      --WHERE repo.ccn        = p_ccn
      --AND  repo.link_flg    = c_edit_target
      --AND  bom.bcr_type     = 'CUR'
      --AND  item_ccn.make    = 'Y'
      --AND  c_x107d.mas_loc  = 'ALL'
      --AND  c_x107d.code_key1 = 'ZONE_SAFETY_VALVE'
      --AND  bom.bcr_type     = c_bcr_type
      --AND  item_ccn.make    = c_flg_y
      --AND  c_x107d.mas_loc  = c_mas_loc_all
      --AND  c_x107d.code_key1 = c_codekey1_zone_safety
      --AND  SUBSTR(c_a105d.user_alpha1 , 0 , 4 ) = c_x107d.code_key2
      --) u213_214
      -- ON(e205.ccn          = u213_214.ccn
      --AND e205.budget_group = u213_214.budget_group
      --AND e205.line         = u213_214.rtg_line
      --AND e205.prod_date    = u213_214.prod_date
      --AND e205.item         = u213_214.item
      --AND e205.revision     = u213_214.revision
      --)
    /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
    --SELECT
    --    repo.ccn
    --  , repo.budget_group
    --  , repo.rtg_line
    --  , repo.hpl
    --  , repo.prod_date
    --  , repo.safety_valve_item      AS item
    --  , repo.safety_valve_revision  AS revision
    --  , repo.other_qty03
    --  , repo.other_qty01             -- 組立機の良品生産数
    --FROM   zv_c_u213d  repo 
    --WHERE  repo.ccn        = p_ccn
    --  AND  repo.link_flg   = c_edit_target
    SELECT
        d.ccn                   -- 会社コード
      , d.budget_group          -- 予算単位コード
      , d.rtg_line              -- ラインコード
      , d.prod_date             -- 生産日
      , d.item                  -- 品目
      , d.revision              -- 版数
      , d.good_qty              -- 良品生産数
      , SUM( NVL( e.qty, 0 ) )  AS qty      -- 送り数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
      , d.trans_qty1            -- 組立機の振替数
      , d.trans_qty2            -- 検査機の振替数
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
    FROM
      ( SELECT
            c.ccn                   -- 会社コード
          , c.budget_group          -- 予算単位コード
          , c.rtg_line              -- ラインコード
          , c.prod_date             -- 生産日
          , c.item                  -- 品目
          , c.revision              -- 版数
          , SUM( c.good_qty )      AS good_qty     -- 良品生産数
          /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
          , SUM( c.trans_qty1 )    AS trans_qty1   -- 組立機の振替数
          , SUM( c.trans_qty2 )    AS trans_qty2   -- 検査機の振替数
          /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
        FROM
          ( SELECT
                a.ccn                     -- 会社コード
              , a.budget_group            -- 予算単位コード
              , a.rtg_line                -- ラインコード
              , a.prod_date               -- 生産日
              , a.safety_valve_item     AS item       -- 安全弁品目(1番目の品番)
              , a.safety_valve_revision AS revision   -- 安全弁版数(1番目の版数)
              /* 2016-10-12  FW)AGATA  update-start     V1.006 */
              --, a.other_qty01           AS good_qty   -- その他数量01(組立機の良品生産数)
              , a.other_qty01  -- 組立機_良品生産数
			  - a.other_qty07  -- 検査機_不良数
			  - a.other_qty08  -- 検査機_品質確認
                                        AS good_qty   -- 良品生産数
              /* 2016-10-12  FW)AGATA  update-end       V1.006 */
              /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
              , a.other_qty04           AS trans_qty1 -- その他数量04(組立機の振替数)
              , a.other_qty09           AS trans_qty2 -- その他数量09(検査機の振替数)
              /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
            FROM
              zv_c_u213d  a     -- [作業日報ヘッダ(組立・B・2.2)]
            WHERE
                   a.ccn        = p_ccn
              AND  a.link_flg   = c_edit_target
              AND  NVL( a.safety_valve_item, c_glovia_null_string ) <> c_glovia_null_string        -- 安全弁の品番が設定されていない場合は取得しない

            UNION ALL

            SELECT
                b.ccn                     -- 会社コード
              , b.budget_group            -- 予算単位コード
              , b.rtg_line                -- ラインコード
              , b.prod_date               -- 生産日
              , b.safety_valve_item02     AS item       -- 安全弁品目(2番目の品番)
              , b.safety_valve_revision02 AS revision   -- 安全弁版数(2番目の版数)
              /* 2016-10-12  FW)AGATA  update-start     V1.006 */
              --, b.other_qty11             AS good_qty   -- その他数量11(組立機の良品生産数)
              , b.other_qty11  -- 組立機_良品生産数
			  - b.other_qty17  -- 検査機_不良数
			  - b.other_qty18  -- 検査機_品質確認
                                          AS good_qty   -- 良品生産数
              /* 2016-10-12  FW)AGATA  update-end       V1.006 */
              /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
              , b.other_qty14             AS trans_qty1 -- その他数量14(組立機の振替数)
              , b.other_qty19             AS trans_qty2 -- その他数量19(検査機の振替数)
              /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
            FROM
              zv_c_u213d  b    -- [作業日報ヘッダ(組立・B・2.2)]
            WHERE
                   b.ccn        = p_ccn
              AND  b.link_flg   = c_edit_target
              AND  NVL( b.safety_valve_revision02, c_glovia_null_string ) <> c_glovia_null_string  -- 安全弁の品番が設定されていない場合は取得しない
          ) c
        GROUP BY
            c.ccn                   -- 会社コード
          , c.budget_group          -- 予算単位コード
          , c.rtg_line              -- ラインコード
          , c.prod_date             -- 生産日
          , c.item                  -- 品目
          , c.revision              -- 版数
      ) d
      LEFT OUTER JOIN
        zv_c_u236d  e
        ON
              e.ccn               = d.ccn           -- 会社コード
         AND  e.budget_group_from = d.budget_group  -- 出庫元予算単位コード
         AND  e.rtg_line_from     = d.rtg_line      -- 出庫元ラインコード
         AND  e.ship_date         = d.prod_date     -- 出庫日
         AND  e.item              = d.item          -- 品目
         AND  e.revision          = d.revision      -- 版数
    GROUP BY
        d.ccn                   -- 会社コード
      , d.budget_group          -- 予算単位コード
      , d.rtg_line              -- ラインコード
      , d.prod_date             -- 生産日
      , d.item                  -- 品目
      , d.revision              -- 版数
      , d.good_qty              -- 良品生産数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
      , d.trans_qty1            -- 組立機の振替数
      , d.trans_qty2            -- 検査機の振替数
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
    /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
  ) u213
    ON ( e205.ccn          = u213.ccn
    AND  e205.budget_group = u213.budget_group
    AND  e205.line         = u213.rtg_line
    AND  e205.prod_date    = u213.prod_date
    AND  e205.item         = u213.item
    AND  e205.revision     = u213.revision
  )
    /* 2015-01-08  FW)YONEYAMA  update-end    V1.003 */
  WHEN MATCHED THEN
    UPDATE SET
      /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
      --/* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
      ---- e205.good_qty  = u213.other_qty03
      -- , e205.good_qty     = u213.other_qty01
      --/* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
      -- , e205.delivery_qty = u213.other_qty03
        e205.good_qty       = u213.good_qty       -- 良品生産数
      , e205.delivery_qty   = u213.qty            -- 送り数
      /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
      , e205.trans_qty      =   u213.trans_qty1
                              + u213.trans_qty2   -- 振替数
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
      , e205.lock_date      = TRUNC(SYSDATE)
      , e205.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
      , e205.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , e205.update_program = c_program_name
      , e205.update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                   -- 会社コード
      , budget_group          -- 予算単位コード
      , line                  -- ラインコード
      , prod_date             -- 生産日
      , item                  -- 品目
      , revision              -- 版数
      , good_qty              -- 良品生産数
      , delivery_qty          -- 送り数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
      , trans_qty             -- 振替数
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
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
        u213.ccn              -- 会社コード
      , u213.budget_group     -- 予算単位コード
      , u213.rtg_line         -- ラインコード
      , u213.prod_date        -- 生産日
      , u213.item             -- 品目
      , u213.revision         -- 版数
      /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
      --/* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
      ---- , u213.other_qty03
      --, u213.other_qty01
      --/* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
      --, u213.other_qty03
      , u213.good_qty         -- 良品生産数
      , u213.qty              -- 送り数
      /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.005 */
      ,   u213.trans_qty1
        + u213.trans_qty2     -- 振替数
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.005 */
      , TRUNC(SYSDATE)                                  -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                   -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')      -- データ登録日時
      , c_program_name                                  -- データ登録元プログラム
      , c_resource_id                                   -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')      -- データ更新日時
      , c_program_name                                  -- データ更新元プログラム
      , c_resource_id                                   -- データ更新元リソース
    );



  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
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

END pr_regist_prod_s_valve;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績テーブル[C_E206D]へ追加または更新(安全弁）
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_s_valve
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_s_valve(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  /* 2015-07-02  FW)YONEYAMA  del-start     V1.004 */
  --v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  /* 2015-07-02  FW)YONEYAMA  del-end       V1.004 */
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント  

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_s_valve';

  v_count:= 0;
  v_mas_loc := 'ALL'; 
  v_code_key1  := 'C_U213D_B-2.2SV_GOOD_OUT_CLASS';
  
  /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
  --FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  FOR rec2 IN cur_c_x107d_2ndkey_2 ( p_ccn, v_mas_loc, v_code_key1 )
  /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
  LOOP

  -- 不良ロス実績テーブル[C_E206D]へ追加または更新(安全弁）
  /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
  --v_sql := 'MERGE INTO c_e206d e206'
  --      || '  USING (SELECT'
  --      || '      repo.ccn,'
  --      || '      repo.budget_group,'
  --      || '      repo.rtg_line,'
  --      || '      repo.hpl,'
  --      || '      repo.prod_date,'
  --      /* 2015-01-08  FW)YONEYAMA  update-start  V1.003 */
  --      --|| '      bom.comp_item AS item,'
  --      --|| '      bom.comp_rev  AS revision,'
  --      || '      repo.safety_valve_item      AS item,'
  --      || '      repo.safety_valve_revision  AS revision,'
  --      /* 2015-01-08  FW)YONEYAMA  update-end    V1.003 */
  --      || '      repo.' ||   rec2.characters_short2 || ' as out_value' ;
  --/* 2015-01-08  FW)YONEYAMA  update-start  V1.003 */
  ----v_sql1 := '  FROM ((((('||  rec2.characters_short1 ||' repo ' 
  ----      || '    INNER JOIN zv_c_u214d res '
  ----      || '    ON  repo.ccn =  res.ccn'
  ----      || '    AND repo.budget_group = res.budget_group'
  ----      || '    AND repo.zone_cd = res.zone_cd'
  ----      || '    AND repo.rtg_line = res.rtg_line'
  ----      || '    AND repo.hpl = res.hpl'
  ----      || '    AND repo.prod_date = res.prod_date'
  ----      || '    AND res.item_type_seq = ( SELECT                 '         -- 品種タイプの最小
  ----      || '                                MIN(zv_c_u214d.item_type_seq)       '
  ----      || '                              FROM                               '
  ----      || '                                zv_c_u214d                          '
  ----      || '                                INNER JOIN                       '
  ----      || '                                  zv_c_u214d zv_c_u214d_2              '
  ----      || '                                  ON                             '
  ----      || '                                        zv_c_u214d_2.ccn          = zv_c_u214d.ccn               '
  ----      || '                                    AND zv_c_u214d_2.budget_group = zv_c_u214d.budget_group      '
  ----      || '                                    AND zv_c_u214d_2.zone_cd      = zv_c_u214d.zone_cd           '
  ----      || '                                    AND zv_c_u214d_2.rtg_line     = zv_c_u214d.rtg_line          '
  ----      || '                                    AND zv_c_u214d_2.hpl          = zv_c_u214d.hpl               '
  ----      || '                                    AND zv_c_u214d_2.prod_date    = zv_c_u214d.prod_date         '
  ----      || '                )    '
  ----      || '    )                '
  ----      || '      INNER JOIN bom '
  ----      || '      ON  res.ccn = bom.ccn'
  ----      || '      AND res.item = bom.item'
  ----      || '      AND res.revision = bom.revision)'
  ----      || '      INNER JOIN item_ccn '
  ----      || '      ON  res.ccn = item_ccn.ccn'
  ----      || '      AND res.item = item_ccn.item'
  ----      || '      AND res.revision = item_ccn.revision)'
  ----      || '      INNER JOIN c_a105d'
  ----      || '      ON  bom.ccn = c_a105d.ccn'
  ----      || '      AND bom.comp_item = c_a105d.item'
  ----      || '      AND bom.comp_rev  = c_a105d.revision)'
  ----      || '      INNER JOIN c_x107d'
  ----      || '      ON  res.ccn = c_x107d.ccn)';
  --v_sql1 := '  FROM '||  rec2.characters_short1 ||' repo ';
  --/* 2015-01-08  FW)YONEYAMA  update-end    V1.003 */
  --v_sql2 := '    WHERE repo.ccn        = '''|| p_ccn ||''''
  --      || '    AND  repo.link_flg    = '''|| c_edit_target ||''''
  --      --|| '    AND  bom.bcr_type     = ''CUR'''
  --      --|| '    AND  item_ccn.make    = ''Y'''
  --      --|| '    AND  c_x107d.mas_loc  = ''ALL'''
  --      --|| '    AND  c_x107d.code_key1 = ''ZONE_SAFETY_VALVE'''
  --      /* 2015-01-08  FW)YONEYAMA  update-start  V1.003 */
  --      --|| '    AND  bom.bcr_type     = '''|| c_bcr_type ||''''
  --      --|| '    AND  item_ccn.make    = '''|| c_flg_y ||''''
  --      --|| '    AND  c_x107d.mas_loc  = '''|| c_mas_loc_all ||''''
  --      --|| '    AND  c_x107d.code_key1 = '''|| c_codekey1_zone_safety ||''''
  --      --|| '    AND  SUBSTR(c_a105d.user_alpha1 , 0 , 4 ) = c_x107d.code_key2'
  --      --|| '    ) u213_214'
  --      --|| '    ON(e206.ccn          = u213_214.ccn'
  --      --|| '    AND e206.budget_group = u213_214.budget_group'
  --      --|| '    AND e206.line         = u213_214.rtg_line'
  --      --|| '    AND e206.prod_date    = u213_214.prod_date'
  --      --|| '    AND e206.item         = u213_214.item'
  --      --|| '    AND e206.revision     = u213_214.revision'
  --      --|| '    AND e206.good_out_small_class = '''|| rec2.characters_short3 ||''''
  --      --|| '    )';
  --      || '    ) u213 '
  --      || '    ON( e206.ccn          = u213.ccn'
  --      || '    AND e206.budget_group = u213.budget_group'
  --      || '    AND e206.line         = u213.rtg_line'
  --      || '    AND e206.prod_date    = u213.prod_date'
  --      || '    AND e206.item         = u213.item'
  --      || '    AND e206.revision     = u213.revision'
  --      || '    AND e206.good_out_small_class = '''|| rec2.characters_short3 ||''''
  --      || '    )';
  --      /* 2015-01-08  FW)YONEYAMA  update-end    V1.003 */
  --v_sql3 := '  WHEN MATCHED THEN'
  --      || '    UPDATE SET'
  --      || '      e206.good_out_large_class  = '''|| rec2.characters_short4 ||''','
  --      || '      e206.loss_defect_qty  = e206.loss_defect_qty + u213.out_value,'
  --      || '      lock_date      = '''|| TRUNC(SYSDATE) ||''','
  --      || '      lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
  --      || '      update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
  --      || '      update_program = '''|| c_program_name  ||''','
  --      || '      update_id      = '''|| c_resource_id ||'''';
  --
  --v_sql4 := '  WHEN NOT MATCHED THEN'
  --      || '    INSERT ('
  --      || '      ccn,'
  --      || '      budget_group,'
  --      || '      line,'
  --      || '      prod_date,'
  --      || '      item,'
  --      || '      revision,'
  --      || '      good_out_small_class,'
  --      || '      good_out_large_class,'
  --      || '      loss_defect_qty,'
  --      || '      lock_date,'
  --      || '      lock_time,'
  --      || '      update_dtm,'     
  --      || '      update_program,'
  --      || '      update_id,'     
  --      || '      insert_dtm,'
  --      || '      insert_program,'
  --      || '      insert_id'
  --      || '      )'
  --      || '    VALUES ('
  --      || '      u213.ccn,'
  --      || '      u213.budget_group,'
  --      || '      u213.rtg_line,'     
  --      || '      u213.prod_date,'
  --      || '      u213.item,'
  --      || '      u213.revision,'
  --      || '      '''|| rec2.characters_short3 ||''','
  --      || '      '''|| rec2.characters_short4 ||''','
  --      || '      u213.out_value,'
  --      || '      '''|| TRUNC(SYSDATE) ||''','
  --      || '      '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
  --      || '      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
  --      || '      '''|| c_program_name ||''','
  --      || '      '''|| c_resource_id ||''','
  --      || '      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
  --      || '      '''|| c_program_name ||''','
  --      || '      '''|| c_resource_id ||''''
  --      || '    )';

  v_sql1:= 'MERGE INTO c_e206d e206'
        || '  USING '
        || '    ( SELECT '
        || '          repo.ccn '                  -- 会社コード
        || '        , repo.budget_group '         -- 予算単位コード
        || '        , repo.rtg_line '             -- ラインコード
        || '        , repo.prod_date '            -- 生産日
        || '        , repo.' || rec2.characters_short2 || ' AS item '         -- 品目
        || '        , repo.' || rec2.characters_short3 || ' AS revision '     -- 版数
        || '        , repo.' || rec2.characters_short4 || ' AS out_value'     -- 不良ロス数
        || '        , ''' || rec2.characters_short5 ||  ''' AS good_out_small_class '  -- 良品外小区分
        || '        , ''' || rec2.characters_short6 ||  ''' AS good_out_large_class '  -- 良品外大区分
        || '      FROM '
        || '   '    || rec2.characters_short1 ||' repo ';                     -- 取得テーブル名
  v_sql2 := '     WHERE '
        || '             repo.ccn      = '''|| p_ccn ||''''
        || '        AND  repo.link_flg = '''|| c_edit_target ||''''
        || '        AND  NVL( repo.' || rec2.characters_short2 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 品目が空白のレコードは取得しない
        || '    ) u213 '
        || '    ON (     e206.ccn          = u213.ccn '            -- 会社コード
        || '         AND e206.budget_group = u213.budget_group '   -- 予算単位コード
        || '         AND e206.line         = u213.rtg_line '       -- ラインコード
        || '         AND e206.prod_date    = u213.prod_date '      -- 生産日
        || '         AND e206.item         = u213.item '           -- 品目
        || '         AND e206.revision     = u213.revision '       -- 版数
        || '         AND e206.good_out_small_class = u213.good_out_small_class '  -- 良品外小区分
        || '       )';
  v_sql3 := '  WHEN MATCHED THEN'
        || '    UPDATE SET'
        || '        e206.good_out_large_class  = u213.good_out_large_class '          -- 良品外大区分
        || '      , e206.loss_defect_qty  = e206.loss_defect_qty + u213.out_value '   -- 不良ロス数
        || '      , lock_date      = '''|| TRUNC(SYSDATE) ||''''                      -- タイムスタンプ日付
        || '      , lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''       -- タイムスタンプ時刻
        || '      , update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
        || '      , update_program = '''|| c_program_name  ||''''                     -- データ更新元プログラム
        || '      , update_id      = '''|| c_resource_id ||'''';                      -- データ更新元リソース
  v_sql4 := '  WHEN NOT MATCHED THEN'
        || '    INSERT ('
        || '        ccn '                         -- 会社コード
        || '      , budget_group '                -- 予算単位コード
        || '      , line '                        -- ラインコード
        || '      , prod_date '                   -- 生産日
        || '      , item '                        -- 品目
        || '      , revision '                    -- 版数
        || '      , good_out_small_class '        -- 良品外小区分
        || '      , good_out_large_class '        -- 良品外大区分
        || '      , loss_defect_qty '             -- 不良ロス数
        || '      , lock_date '                   -- タイムスタンプ日付
        || '      , lock_time '                   -- タイムスタンプ時刻
        || '      , insert_dtm '                  -- データ登録日時
        || '      , insert_program '              -- データ登録元プログラム
        || '      , insert_id '                   -- データ登録元リソース
        || '      , update_dtm '                  -- データ更新日時
        || '      , update_program '              -- データ更新元プログラム
        || '      , update_id '                   -- データ更新元リソース
        || '    ) '
        || '    VALUES ( '
        || '        u213.ccn '                    -- 会社コード
        || '      , u213.budget_group '           -- 予算単位コード
        || '      , u213.rtg_line '               -- ラインコード
        || '      , u213.prod_date '              -- 生産日
        || '      , u213.item '                   -- 品目
        || '      , u213.revision '               -- 版数
        || '      , u213.good_out_small_class '   -- 良品外小区分
        || '      , u213.good_out_large_class '   -- 良品外大区分
        || '      , u213.out_value '              -- 不良ロス数
        || '      , '''|| TRUNC(SYSDATE) ||''''   -- タイムスタンプ日付
        || '      , '''|| TO_CHAR(SYSDATE , 'HH24MISS') || ''''                 -- タイムスタンプ時刻
        || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''    -- データ登録日時
        || '      , '''|| c_program_name || ''''  -- データ登録元プログラム
        || '      , '''|| c_resource_id || ''''   -- データ登録元リソース
        || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''    -- データ更新日時
        || '      , '''|| c_program_name || ''''  -- データ更新元プログラム
        || '      , '''|| c_resource_id || ''''   -- データ更新元リソース
        || '    ) ';
      
      /*--debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
      --    debug*/
      
      /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
      --execute immediate v_sql ||v_sql1 ||v_sql2 ||v_sql3 ||v_sql4 ; 
      execute immediate v_sql1 || v_sql2 || v_sql3 || v_sql4 ; 
      /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
      
      v_count:=  v_count + SQL%ROWCOUNT ;
      
    END LOOP;


  g_buffer := '不良ロス実績テーブル[C_E206D]へ追加または更新：' || TO_CHAR( v_count ) || '件処理しました';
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

END pr_regist_bad_loss_s_valve;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報出庫指示情報削除（安全弁ゾーン）
  概要   : 安全弁ゾーンの作業日報出庫指示情報を削除する
  名前   : pr_delete_u236d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_delete_u236d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_u236d';

  DELETE
    FROM  c_u236d
   WHERE 
     (   c_u236d.ccn                -- 会社コード
       , c_u236d.ship_date          -- 出庫日
       , c_u236d.budget_group_from  -- 出庫元予算単位コード
       , c_u236d.rtg_line_from      -- 出庫元ラインコード
       , c_u236d.budget_group_to    -- 出庫先予算単位コード
       , c_u236d.zone_from          -- 出庫元ゾーンコード
     ) IN
     (
       SELECT
           zv_c_u213d.ccn
         , zv_c_u213d.prod_date
         , zv_c_u213d.budget_group
         , zv_c_u213d.rtg_line
         , zv_c_u213d.budget_group
         , c_x107d.code_key2     -- 安全弁のゾーンコード
       FROM
         zv_c_u213d
         /* 2015-07-02  FW)YONEYAMA  del-start     V1.004 */
         --INNER JOIN
         --  zv_c_u214d
         --ON
         --      zv_c_u214d.ccn          = zv_c_u213d.ccn
         --  AND zv_c_u214d.budget_group = zv_c_u213d.budget_group
         --  AND zv_c_u214d.zone_cd      = zv_c_u213d.zone_cd
         --  AND zv_c_u214d.rtg_line     = zv_c_u213d.rtg_line
         --  AND zv_c_u214d.hpl          = zv_c_u213d.hpl
         --  AND zv_c_u214d.prod_date    = zv_c_u213d.prod_date
         /* 2015-07-02  FW)YONEYAMA  del-end       V1.004 */
         LEFT OUTER JOIN
           c_x107d
         ON
               c_x107d.ccn          = p_ccn
           AND c_x107d.mas_loc      = c_mas_loc_all
           AND c_x107d.code_key1    = c_codekey1_zone_safety
       WHERE
             zv_c_u213d.ccn            = p_ccn
         AND zv_c_u213d.link_flg       = c_edit_target
     )
  ;

  g_buffer := '安全弁ゾーン作業日報出庫指示情報[U236D]を削除：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    RAISE;

END pr_delete_u236d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報出庫指示情報追加（安全弁ゾーン）
  概要   : 安全弁ゾーン用の作業日報出庫指示情報を追加する 
  名前   : pr_add_u236d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_u236d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_u236d';

  INSERT INTO c_u236d               -- [作業日報出庫指示情報]
    (   ccn                -- 会社コード
      , ship_date          -- 出庫日
      , budget_group_from  -- 出庫元予算単位コード
      , rtg_line_from      -- 出庫元ラインコード
      , operation_from     -- 出庫元工程コード
      , machine_num        -- 出庫元号機番号
      , item               -- 品目番号
      , revision           -- 版数
      , type_              -- 品種タイプ
      , car                -- 車種
      , budget_group_to    -- 出庫先予算単位コード
      , qty                -- 送り数
      , zone_from          -- 出庫元ゾーンコード
      , hpl                -- 電池区分コード
      , user_alpha1        -- ユーザ英字１
      , user_alpha2        -- ユーザ英字２
      , user_alpha3        -- ユーザ英字３
      , user_num1          -- ユーザ数字１
      , user_num2          -- ユーザ数字２
      , user_num3          -- ユーザ数字３
      , user_date          -- ユーザ日付
      , user_time          -- ユーザ時間
      , lock_date          -- タイムスタンプ日付
      , lock_time          -- タイムスタンプ時刻
      , insert_dtm         -- データ登録日時
      , insert_program     -- データ登録元プログラム
      , insert_id          -- データ登録元リソース
      , update_dtm         -- データ更新日時
      , update_program     -- データ更新元プログラム
      , update_id          -- データ更新元リソース
    ) 
    /* 2015-07-02  FW)YONEYAMA  update-start  V1.004 */
    --SELECT
    --    a.ccn               -- 会社コード
    --  , a.prod_date         -- 出庫日
    --  , a.budget_group      -- 出庫元予算単位コード
    --  , a.rtg_line          -- 出庫元ラインコード
    --  , c_glovia_null_string         -- 出庫元工程コード
    --  , c_glovia_null_string         -- 出庫元号機番号
    --  /* 2015-01-08  FW)YONEYAMA  update-start  V1.003 */
    --  --, bom.comp_item
    --  --, bom.comp_rev
    --  , a.safety_valve_item         -- 品目番号
    --  , a.safety_valve_revision     -- 版数
    --  /* 2015-01-08  FW)YONEYAMA  update-end    V1.003 */
    --  , c_glovia_null_string         -- 品種タイプ
    --  , c_glovia_null_string         -- 車種
    --  , a.budget_group      -- 出庫先予算単位コード(出庫元と同じ）
    --  , a.other_qty03       -- 送り数
    --  , c_x107d.code_key2            -- 出庫元ゾーンコード
    --  , c_glovia_null_string         -- 電池区分コード
    --  , c_glovia_null_string         -- ユーザ英字１
    --  , c_glovia_null_string         -- ユーザ英字２
    --  , c_glovia_null_string         -- ユーザ英字３
    --  , 0                            -- ユーザ数字１
    --  , 0                            -- ユーザ数字２
    --  , 0                            -- ユーザ数字３
    --  , NULL                         -- ユーザ日付
    --  , c_glovia_null_string         -- ユーザ時間
    --  , TRUNC(SYSDATE)                                -- タイムスタンプ日付
    --  , TO_CHAR(SYSDATE , 'HH24MISS')                 -- タイムスタンプ時刻
    --  , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ登録日時
    --  , c_program_name                                -- データ登録元プログラム
    --  , c_resource_id                                 -- データ登録元リソース
    --  , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
    --  , c_program_name                                -- データ更新元プログラム
    --  , c_resource_id                                 -- データ更新元リソース
    --FROM
    --  zv_c_u213d  a
    --  /* 2015-01-08  FW)YONEYAMA  del-start     V1.003 */
    --  --INNER JOIN
    --  --  zv_c_u214d 
    --  --  ON
    --  --        zv_c_u214d.ccn          = zv_c_u213d.ccn
    --  --    AND zv_c_u214d.budget_group = zv_c_u213d.budget_group
    --  --    AND zv_c_u214d.zone_cd      = zv_c_u213d.zone_cd
    --  --    AND zv_c_u214d.rtg_line     = zv_c_u213d.rtg_line
    --  --    AND zv_c_u214d.hpl          = zv_c_u213d.hpl
    --  --    AND zv_c_u214d.prod_date    = zv_c_u213d.prod_date
    --  --    AND zv_c_u214d.item_type_seq = ( SELECT                          -- 品種タイプの最小
    --  --                                    MIN(zv_c_u214d.item_type_seq)
    --  --                                  FROM
    --  --                                    zv_c_u214d
    --  --                                  INNER JOIN
    --  --                                    zv_c_u214d zv_c_u214d_2
    --  --                                  ON
    --  --                                        zv_c_u214d_2.ccn          = zv_c_u214d.ccn
    --  --                                    AND zv_c_u214d_2.budget_group = zv_c_u214d.budget_group
    --  --                                    AND zv_c_u214d_2.zone_cd      = zv_c_u214d.zone_cd
    --  --                                    AND zv_c_u214d_2.rtg_line     = zv_c_u214d.rtg_line
    --  --                                    AND zv_c_u214d_2.hpl          = zv_c_u214d.hpl
    --  --                                    AND zv_c_u214d_2.prod_date    = zv_c_u214d.prod_date
    --  --                                 )
    --  --INNER JOIN
    --  --  bom 
    --  --  ON
    --  --        bom.ccn      = zv_c_u214d.ccn
    --  --    AND bom.item     = zv_c_u214d.item
    --  --    AND bom.revision = zv_c_u214d.revision
    --  --INNER JOIN
    --  --  item_ccn 
    --  --  ON
    --  --        item_ccn.ccn       = zv_c_u214d.ccn
    --  --    AND item_ccn.item      = zv_c_u214d.item
    --  --    AND item_ccn.revision  = zv_c_u214d.revision
    --  --INNER JOIN
    --  --  c_a105d
    --  --  ON    c_a105d.ccn        = bom.ccn
    --  --    AND c_a105d.item       = bom.comp_item
    --  --    AND c_a105d.revision   = bom.comp_rev
    --  /* 2015-01-08  FW)YONEYAMA  del-end       V1.003 */
    --  LEFT OUTER JOIN
    --    c_x107d
    --    ON
    --          c_x107d.ccn        = a.ccn
    --      AND c_x107d.mas_loc    = c_mas_loc_all
    --      AND c_x107d.code_key1  = c_codekey1_zone_safety
    --WHERE
    --       a.ccn      = p_ccn
    --  AND  a.link_flg = c_edit_target
    --  /* 2015-01-08  FW)YONEYAMA  del-start     V1.003 */
    --  --AND  bom.bcr_type     = c_bcr_type
    --  --AND  item_ccn.make    = c_flg_y
    --  --AND  SUBSTR(c_a105d.user_alpha1 , 0 , 4 ) = c_x107d.code_key2
    --  /* 2015-01-08  FW)YONEYAMA  del-end       V1.003 */
    --  AND  a.other_qty03 > 0
    SELECT
        e.ccn                        -- 会社コード
      , e.prod_date                  -- 出庫日
      , e.budget_group               -- 出庫元予算単位コード
      , e.rtg_line                   -- 出庫元ラインコード
      , c_glovia_null_string         -- 出庫元工程コード
      , c_glovia_null_string         -- 出庫元号機番号
      , e.item                       -- 品目番号
      , e.revision                   -- 版数
      , c_glovia_null_string         -- 品種タイプ
      , c_glovia_null_string         -- 車種
      , e.budget_group               -- 出庫先予算単位コード(出庫元と同じ）
      , e.qty                        -- 送り数
      , e.code_key2                  -- 出庫元ゾーンコード
      , c_glovia_null_string         -- 電池区分コード
      , c_glovia_null_string         -- ユーザ英字１
      , c_glovia_null_string         -- ユーザ英字２
      , c_glovia_null_string         -- ユーザ英字３
      , 0                            -- ユーザ数字１
      , 0                            -- ユーザ数字２
      , 0                            -- ユーザ数字３
      , NULL                         -- ユーザ日付
      , c_glovia_null_string         -- ユーザ時間
      , TRUNC(SYSDATE)                                -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                 -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ登録日時
      , c_program_name                                -- データ登録元プログラム
      , c_resource_id                                 -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')    -- データ更新日時
      , c_program_name                                -- データ更新元プログラム
      , c_resource_id                                 -- データ更新元リソース
    FROM
      ( SELECT
            c.ccn                         -- 会社コード
          , c.budget_group                -- 予算単位コード
          , c.rtg_line                    -- ラインコード
          , c.prod_date                   -- 生産日
          , c.item                        -- 品目
          , c.revision                    -- 版数
          , SUM( NVL( c.qty, 0 ) ) AS qty -- 送り数
          , d.code_key2                   -- 出庫元ゾーンコード
        FROM
          ( SELECT
                a.ccn                     -- 会社コード
              , a.budget_group            -- 予算単位コード
              , a.rtg_line                -- ラインコード
              , a.prod_date               -- 生産日
              , a.safety_valve_item     AS item        -- 安全弁品目(1番目の品番)
              , a.safety_valve_revision AS revision    -- 安全弁版数(1番目の版数)
              , a.other_qty06           AS qty         -- その他数量06(検査機の良品生産数)
            FROM
              zv_c_u213d  a     -- [作業日報ヘッダ(組立・B・2.2)]
            WHERE
                   a.ccn        = p_ccn
              AND  a.link_flg   = c_edit_target
              AND  NVL( a.safety_valve_item, c_glovia_null_string ) <> c_glovia_null_string     -- 安全弁の品番が設定されていない場合は取得しない
              AND  a.other_qty06 <> 0
              
            UNION ALL

            SELECT
                b.ccn                     -- 会社コード
              , b.budget_group            -- 予算単位コード
              , b.rtg_line                -- ラインコード
              , b.prod_date               -- 生産日
              , b.safety_valve_item02     AS item      -- 安全弁品目(2番目の品番)
              , b.safety_valve_revision02 AS revision  -- 安全弁版数(2番目の版数)
              , b.other_qty16             AS qty       -- その他数量16(検査機の良品生産数)
            FROM
              zv_c_u213d  b    -- [作業日報ヘッダ(組立・B・2.2)]
            WHERE
                   b.ccn        = p_ccn
              AND  b.link_flg   = c_edit_target
              AND  NVL( b.safety_valve_item02, c_glovia_null_string ) <> c_glovia_null_string  -- 安全弁の品番が設定されていない場合は取得しない
              AND  b.other_qty16 <> 0
          ) c
          LEFT OUTER JOIN
            c_x107d  d
            ON
                  d.ccn        = c.ccn
              AND d.mas_loc    = c_mas_loc_all
              AND d.code_key1  = c_codekey1_zone_safety
        GROUP BY
            c.ccn                         -- 会社コード
          , c.budget_group                -- 予算単位コード
          , c.rtg_line                    -- ラインコード
          , c.prod_date                   -- 生産日
          , c.item                        -- 品目
          , c.revision                    -- 版数
          , d.code_key2                   -- 出庫元ゾーンコード
      ) e
    /* 2015-07-02  FW)YONEYAMA  update-end    V1.004 */
    ;

  g_buffer := '安全弁ゾーン作業日報出庫指示情報[U236D]を追加：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 作業日報出庫指示情報実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0185, c_message_E0185);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_u236d;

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


END C_E0314Q;
/
