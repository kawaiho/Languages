CREATE OR REPLACE PACKAGE GLOVIA.C_E0329Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報正規テーブル反映(汎用)バッチ
  概要   : 
  名前   : C_E0329Q
  履歴   :
    2016-06-27  FW)YONEYAMA  新規作成  V1.001
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0329q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0329Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0329Q AS

  ----------------------------
  -- グローバル定数定義
  ---------------------------- 

  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0329Q';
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
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';

  -- 他の定数
  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1)   := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)   := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)   := '2';      -- 反映処理中

  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';                               -- 汎用マスタのマスタロケーションの設定値
  c_x107d_code_key1         CONSTANT VARCHAR2(30)  := 'DAILY_REPORT_TIGHTENED_CLASS';      -- 日報承認コードを取得するためのキー
  c_x107d_code_key2         CONSTANT VARCHAR2(30)  := 'C_U289D_GOOD_OUT_CLASS';            -- 不良ロス実績(仕掛品） 良品外区分コード
  c_x107d_code_key3         CONSTANT VARCHAR2(30)  := 'C_U290D_GOOD_OUT_CLASS';            -- 不良ロス実績(材料） 良品外区分コード
  c_a120d_div_no1           CONSTANT VARCHAR2(30)  := 'U01001';                            -- 日報選択条件(区分コード)
  c_purpose_code            CONSTANT VARCHAR2(1)   := '7';                                 -- 汎用の日報分類コード
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';                                 -- 確定締月の承認済みステータス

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
      zv_c_u288d  a      -- 作業日報ヘッダ(汎用)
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
           AND zone_cd IN ( SELECT DISTINCT free_alpha2    -- 自由項目英字２（ゾーンコード） ※汎用日報として登録されているゾーンコードの取得
                              FROM c_a120d
                             WHERE ccn         = x_ccn
                               AND div_no      = c_a120d_div_no1      -- 区分コード
                               AND free_alpha1 = c_purpose_code       -- 自由項目英字1(日報の分類)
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

  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
    p_ccn         IN  VARCHAR2
    );

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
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
  機能   : 日報正規テーブル反映(汎用）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0329q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0329q_main(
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
  g_active_proc := 'fn_e0329q_main';

  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');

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

END fn_e0329q_main;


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
    
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    
    -- 日報ヘッダ追加、更新処理
    pr_regist_dailyrepo( p_ccn );
    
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

  -- 作業日報ヘッダ(汎用)の連携フラグ更新
  UPDATE zv_c_u288d SET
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


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報承認へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを日報承認テーブルへ反映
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
                   zv_c_u288d  b     -- [作業日報ヘッダ（汎用）]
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

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key1 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.rtg_line '             -- ラインコード
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , b.daily_report_cd                    AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u288d  b '        -- [作業日報ヘッダ（汎用）]*/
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
      FROM
        zv_c_u288d  b    -- [作業日報ヘッダ(汎用)]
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
        a.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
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
                   FROM   zv_c_u288d  b    -- [作業日報ヘッダ(汎用)]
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
  MERGE INTO c_e205d  d
    USING (
      SELECT
          b.ccn                              -- 会社コード
        , b.budget_group                     -- 予算単位コード
        , b.rtg_line                         -- ラインコード
        , b.prod_date                        -- 生産日
        , b.item                             -- 品目
        , b.revision                         -- 版数
        , b.conv_qty                         -- 換算数量
        , SUM( b.prod_qty )  AS prod_qty     -- 良品生産数量
        , SUM( b.trans_qty ) AS trans_qty    -- 振替数量
        , NVL( c.qty , 0 )   AS issue_qty    -- 送り数
      FROM
        zv_c_u289d  b                   -- [作業日報完成実績情報(汎用)] */
        INNER JOIN  zv_c_u288d  a       -- [作業日報ヘッダ(汎用)] */
          ON   a.ccn          = b.ccn           -- 会社コード
          AND  a.budget_group = b.budget_group  -- 予算単位コード
          AND  a.rtg_line     = b.rtg_line      -- ラインコード
          AND  a.zone_cd      = b.zone_cd       -- ゾーンコード
          AND  a.prod_date    = b.prod_date     -- 生産日
        LEFT OUTER JOIN
          ( SELECT
                u236d.ccn                 -- 会社コード
              , u236d.ship_date           -- 出庫日
              , u236d.budget_group_from   -- 出庫元予算単位コード
              , u236d.rtg_line_from       -- 出庫元ラインコード
              , u236d.item                -- 品目
              , u236d.revision            -- 版数
              , SUM( u236d.qty ) AS qty   -- 送り数
            FROM 
              zv_c_u236d  u236d         -- [作業日報出庫指示情報] */
              INNER JOIN  zv_c_u288d  head        -- [作業日報ヘッダ(汎用)] */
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
            , u236d.item
            , u236d.revision
        ) c
          ON   c.ccn               = b.ccn             -- 会社コード
          AND  c.budget_group_from = b.budget_group    -- 出庫元予算単位コード
          AND  c.rtg_line_from     = b.rtg_line        -- 出庫元ラインコード
          AND  c.ship_date         = b.prod_date       -- 出庫日
          AND  c.item              = b.item            -- 品目
          AND  c.revision          = b.revision        -- 版数
      WHERE
             a.ccn      = p_ccn         -- 会社コード
        AND  a.link_flg = c_edit_target -- 反映フラグ
      GROUP BY
          b.ccn                              -- 会社コード
        , b.budget_group                     -- 予算単位コード
        , b.rtg_line                         -- ラインコード
        , b.prod_date                        -- 生産日
        , b.item                             -- 品目
        , b.revision                         -- 版数
        , b.conv_qty                         -- 換算数量
        , NVL( c.qty , 0 )                   -- 送り数
    ) target
    ON ( d.ccn          = target.ccn            -- 会社コード
    AND  d.budget_group = target.budget_group   -- 予算単位コード
    AND  d.line         = target.rtg_line       -- ラインコード
    AND  d.prod_date    = target.prod_date      -- 生産日
    AND  d.item         = target.item           -- 品目
    AND  d.revision     = target.revision       -- 版数
    )
  WHEN MATCHED THEN
    UPDATE SET
        d.good_qty       = ROUND( target.prod_qty  * target.conv_qty, 4 )  -- 良品生産数(換算数量を乗算する）
      , d.delivery_qty   = target.issue_qty                                -- 送り数    (換算しない）
      , d.trans_qty      = ROUND( target.trans_qty * target.conv_qty, 4 )  -- 振替数    (換算数量を乗算する）
      , d.lock_date      = TRUNC(SYSDATE)                                  -- タイムスタンプ日付
      , d.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')                    -- タイムスタンプ時刻
      , d.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')       -- データ更新日時
      , d.update_program = c_program_name                                  -- データ更新元プログラム
      , d.update_id      = c_resource_id                                   -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        d.ccn                      -- 会社コード
      , d.budget_group             -- 予算単位コード
      , d.line                     -- ラインコード
      , d.prod_date                -- 生産日
      , d.item                     -- 品目
      , d.revision                 -- 版数
      , d.good_qty                 -- 良品生産数
      , d.delivery_qty             -- 引渡し数
      , d.trans_qty                -- 振替数
      , d.lock_date                -- タイムスタンプ日付
      , d.lock_time                -- タイムスタンプ時刻
      , d.insert_dtm               -- データ登録日時
      , d.insert_program           -- データ登録元プログラム
      , d.insert_id                -- データ登録元リソース
      , d.update_dtm               -- データ更新日時
      , d.update_program           -- データ更新元プログラム
      , d.update_id                -- データ更新元リソース
      )
    VALUES (
        target.ccn                                -- 会社コード
      , target.budget_group                       -- 予算単位コード
      , target.rtg_line                           -- ラインコード
      , target.prod_date                          -- 生産日
      , target.item                               -- 品目
      , target.revision                           -- 版数
      , ROUND( target.prod_qty  * target.conv_qty, 4 )  -- 良品生産数(換算数量を乗算する）
      , target.issue_qty                                -- 送り数    (換算しない）
      , ROUND( target.trans_qty * target.conv_qty, 4 )  -- 振替数    (換算数量を乗算する）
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
                     FROM  zv_c_u288d        -- [作業日報ヘッダ(汎用)] */
                    WHERE  zv_c_u288d.ccn          = c_e206d.ccn
                      AND  zv_c_u288d.budget_group = c_e206d.budget_group
                      AND  zv_c_u288d.rtg_line     = c_e206d.line
                      AND  zv_c_u288d.prod_date    = c_e206d.prod_date
                      AND  zv_c_u288d.ccn          = p_ccn
                      AND  zv_c_u288d.link_flg     = c_edit_target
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

    v_sql1 := '  MERGE INTO c_e206d  c '          -- [不良ロス実績]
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
           || '          , b.conv_qty '                                               -- 換算数量
           || '          , SUM( b.' || rec.characters_short2 || ') AS out_value '     -- 不良ロス数
           || '        FROM '
           || '          zv_c_u288d  a '          -- [作業日報ヘッダ(汎用)]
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
           || '          , b.conv_qty '                            -- 換算数量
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
           || '      , c.loss_defect_qty      =   c.loss_defect_qty '
           || '                                 + ROUND( target.out_value * target.conv_qty, 4 ) '        -- 不良ロス数(換算数量を乗算する）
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
           || '        , ROUND( target.out_value * target.conv_qty, 4 ) '        -- 不良ロス数(換算数量を乗算する）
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
           || '          , ''' || rec.characters_short3 || '''     AS small_value '   -- 良品外小区分
           || '          , ''' || rec.characters_short4 || '''     AS large_value '   -- 良品外大区分
           || '          , SUM( b.' || rec.characters_short2 || ') AS out_value '     -- 不良ロス数
           || '        FROM '
           || '          zv_c_u288d  a '    /* [作業日報ヘッダ(汎用)] */
           || '          INNER JOIN ' || rec.characters_short1 || ' b '
           || '            ON ( a.ccn          = b.ccn '           -- 会社コード
           || '            AND  a.budget_group = b.budget_group '  -- 予算単位コード
           || '            AND  a.zone_cd      = b.zone_cd '       -- ゾーンコード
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

  -- 作業日報ヘッダ(汎用)の連携フラグ更新
  UPDATE zv_c_u288d SET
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
   WHERE ccn     = p_ccn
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


END C_E0329Q;
/
