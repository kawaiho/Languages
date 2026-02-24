CREATE OR REPLACE PACKAGE GLOVIA.C_E0320Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（充放電‐C‐2.2）バッチ
  概要   : 日報正規テーブルへの反映を行う。
  名前   : C_E0320Q
  履歴   :
    2014-03-25  FW)SAKAKURA  新規作成  V1.001
    2014-12-22  FW)YONEYAMA  更新      V1.002
         ・不良・生産実績（充放電）追加、更新処理：不良の取得SQLを修正
    2015-02-16  FW)YONEYAMA  更新      V1.003
         ・ﾓｼﾞｭｰﾙ端数管理対応(1番目の車種をモジュール端数管理用に変更・2番目に登録された車種を1番目に入力された車種として扱う)
    2015-03-04  FW)YONEYAMA  更新      V1.004
         ・コバルトのみ生産している工場でコバルト出庫をしなくても正しく反映される様に修正
    2015-03-25  FW)YONEYAMA  更新      V1.005
         ・コバルトのみ生産している工場の判定条件を変更（区分明細マスタからの取得を廃止）
    2015-04-01  FW)YONEYAMA  更新      V1.006
         ・パフォーマンス対応(充放電工程別生産実績)
    2015-08-21  FW)YONEYAMA  更新      V1.007
         ・日報承認テーブルの反映処理を追加
         ・充放電生産実績テーブルの反映処理にタクトを追加
    2015-09-25  FW)YONEYAMA  更新      V1.008
         ・ログの出力単位を１日単位に変更
    2015-10-21  FW)YONEYAMA  更新      V1.009
         ・不良ロス実績（モジュール）追加、更新処理と
           不良ロス実績（モジュール以外の材料）追加、更新処理のSQLチューニング
    2016-02-09  FW)YONEYAMA  更新      V1.010
         ・不良ロス実績（モジュール以外の材料）の登録を月単位から日単位に変更
    2016-07-08  FW)AGATA     更新      V1.011
         ・不良ロス実績（モジュール）の良品外大区分を区分明細マスタ(E03002)から取得する様に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0320q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0320Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0320Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0320Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_glovia_null_number      CONSTANT NUMBER      := 0;        -- 空数値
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
  c_messageid_E0184         CONSTANT VARCHAR2(10)  := 'E0184';
  c_message_E0184           CONSTANT VARCHAR2(100) := '充放電工程別生産実績[C_E225D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */

  --c_messageid_E0188         CONSTANT VARCHAR2(5)   := 'E0188';
  --c_message_E0188           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';
  --c_messageid_E0230         CONSTANT VARCHAR2(5)   := 'E0230';
  --c_message_E0230           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の削除でエラーが発生しました。';

  -- 初期値 --
  c_no_link                 CONSTANT VARCHAR2(1)  := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';      -- 反映処理中
  c_proc_st_true            CONSTANT VARCHAR2(1)  := '1';      -- 確定締月の承認済み
  c_stock_line              CONSTANT VARCHAR2(1)  := '*';      -- 常温のラインコード
  c_round_digit1            CONSTANT NUMBER(1)    := 4;        -- 小数点有効桁数
  c_nvl_default1            CONSTANT NUMBER(1)    := 0;        -- NVL関数初期値
  c_notget_seq_no           CONSTANT NUMBER(4)    := 999;      -- シーケンス番号が取得できない場合の数値

  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                           -- MAS_LOC = 'ALL'
--c_budget_div_no1          CONSTANT VARCHAR2(6)  := 'E03008';                        -- 区分明細マスタ用（区分コード：）
  c_budget_div_no2          CONSTANT VARCHAR2(6)  := 'E03009';                        -- 区分明細マスタ用（区分コード：実績計上対象外ライン）
  /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
  --/* 2015-03-04  FW)YONEYAMA  add-start     V1.004 */
  --c_budget_div_no3          CONSTANT VARCHAR2(6)  := 'E03011';
  --/* 2015-03-04  FW)YONEYAMA  add-end       V1.004 */
  c_kobaruto_only_flg       CONSTANT VARCHAR2(1)  := '1';                             -- コバルト生産しかしていない工場の日報フラグ
  /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
  c_type_div_no1            CONSTANT VARCHAR2(6)  := 'A03001';                        -- 区分明細マスタ用（品種記号）
  /* 2016-07-08  FW)AGATA  add-start    V1.011 */
  c_type_div_no2            CONSTANT VARCHAR2(6)  := 'E03002';                        -- 区分明細マスタ用（良品外小区分コード）
  /* 2016-07-08  FW)AGATA  add-end    V1.011 */
  c_codekey1_zone_b         CONSTANT VARCHAR2(30) := 'ZONE_B';                        -- 汎用マスタ用  コードキー１(Ｂゾーン)
  c_codekey1_zone_c         CONSTANT VARCHAR2(30) := 'ZONE_C';                        -- 汎用マスタ用  コードキー１(Ｃゾーン)
  /* 2015-02-16  FW)YONEYAMA  add-start     V1.003 */
  c_bind_kbn_no0            CONSTANT VARCHAR2(1)  := '0';                             -- 拘束種別(モジュール端数管理)
  /* 2015-02-16  FW)YONEYAMA  add-end       V1.003 */
  c_bind_kbn_no1            CONSTANT VARCHAR2(1)  := '2';                             -- 拘束種別(仮⇒本拘束)
  c_bind_kbn_no2            CONSTANT VARCHAR2(1)  := '3';                             -- 拘束種別(充放電予算単位内のみ仮拘束)
  c_add_code1               CONSTANT VARCHAR2(2)  := '30';                            -- 不具合コード(良品外小区分)に付加するコード

  c_kobaruto_function       CONSTANT VARCHAR2(4)  := 'CCHG';                          -- 工程コード = コバルト
  c_jouon_function          CONSTANT VARCHAR2(4)  := 'STOK';                          -- 工程コード = 常温
  c_agng_function           CONSTANT VARCHAR2(4)  := 'AGNG';                          -- 工程コード = エージング
  c_hantei_function         CONSTANT VARCHAR2(4)  := 'INSP';                          -- 工程コード = 判定

  c_stack                   CONSTANT VARCHAR2(5)  := 'STACK';                         -- 品番種別 = スタック品番
  c_module                  CONSTANT VARCHAR2(6)  := 'MODULE';                        -- 品番種別 = モジュール品番

  c_x107d_code_key1_line01  CONSTANT VARCHAR2(30) := 'C_U217D_D-2.2_TIME_CLASS_L01';  -- 時間小区分コード(ラインコード1用)
  c_x107d_code_key1_line02  CONSTANT VARCHAR2(30) := 'C_U217D_D-2.2_TIME_CLASS_L02';  -- 時間小区分コード(ラインコード2用)
  c_x107d_code_key1_line03  CONSTANT VARCHAR2(30) := 'C_U217D_D-2.2_TIME_CLASS_L03';  -- 時間小区分コード(ラインコード3用)

--c_x107d_code_key2         CONSTANT VARCHAR2(30) := 'C_U218D_D-2.2_GOOD_OUT_CLASS';  -- 不良・ロス実績(仕掛品） 良品外区分コード
  c_x107d_code_key3         CONSTANT VARCHAR2(30) := 'C_U237D_D-2.2_GOOD_OUT_CLASS';  -- 不良・ロス実績(材料） 良品外区分コード
  c_x107d_code_key4         CONSTANT VARCHAR2(30) := 'C_U217D_D-2.2_GOOD_OUT_CLASS';  -- 不良・ロス実績(モジュール） 良品外区分コード
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
  c_x107d_code_key5         CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '20';                            -- 充放電-Ｃ２．０系の日報コード
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
  
  c_num_type1               CONSTANT VARCHAR2(7)  := 'E_ISSUE';     -- 番号種別-品種振替(消費)（peve入出庫履歴No取得用)
  c_num_type2               CONSTANT VARCHAR2(9)  := 'E_RECEIPT';   -- 番号種別-品種振替(入庫)（peve入出庫履歴No取得用)

  -- 理由 --
  --c_reason_hfs              CONSTANT VARCHAR2(4) := 'I204';         -- 品種振替(消費)
  --c_reason_hfn              CONSTANT VARCHAR2(4) := 'I104';         -- 品種振替(入庫)

  -- 入出庫コード --
  --c_in_out_code_n           CONSTANT VARCHAR2(4) := '1';            -- 入庫
  --c_in_out_code_s           CONSTANT VARCHAR2(4) := '4';            -- 出庫

  -- 振替区分 --
  c_transfer_kbn_moto       CONSTANT VARCHAR2(1) := '1';            -- 振替元
  c_transfer_kbn_saki       CONSTANT VARCHAR2(1) := '2';            -- 振替先

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -----------------------
  -- 処理区分１
  -----------------------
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

  -- 対象となるcodekey2のカーソル
  CURSOR cur_c_x107d_2ndkey_type2(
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
         , characters_short5
         , characters_short6
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short6 <> c_glovia_null_string
    ORDER  BY code_key2
  ;

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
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
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */

  -----------------------
  -- 処理区分２
  -----------------------
  --カーソル データを取得する。
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
    )
  IS
    SELECT repo.budget_group
    FROM   zv_c_u217d repo
    WHERE  repo.ccn      = x_ccn
    AND    repo.link_flg = c_edit_target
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
                               AND code_key1 = c_codekey1_zone_c      -- Cゾーンの予算単位コード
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

  -- 作業日報振替情報（充放電）取得(入出庫兼用)
  /*CURSOR cur_u249d_to_c206d(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
    , x_transfer_kbn  VARCHAR2
  )
  IS
    SELECT DISTINCT
           u249.ccn
         , u249.budget_group
         , u249.delivery_date
         , u249.transfer_kbn
         , u249.seq
         , u249.car_model
         , u249.type
         , u249.item
         , u249.revision
         , u249.qty_from
         , c_x114d.mas_loc
         --, c_x114d.location
         , item_ccn.stock_um
         , item_ccn.buy_um
         , ROUND( NVL(
                        CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
                               u249.qty_from
                             ELSE  -- 換算値
                               CASE WHEN um_itm.um_itm_scalar IS NULL THEN
                                   u249.qty_from * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
                                 ELSE
                                   u249.qty_from * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
                               END
                        END
                       , c_nvl_default1
                     )
                 , c_round_digit1
                ) AS conversion_qty
    FROM 
      (
        SELECT s01.ccn
             , s01.budget_group
             , s01.delivery_date
             , s01.transfer_kbn
             , s01.seq
             , s01.car_model
             , s01.type
             , s01.item
             , s01.revision
             , s01.qty_from
        FROM (
                      SELECT ccn, budget_group, delivery_date, transfer_kbn, seq, car_model1 AS car_model, type1 AS type, item1 AS item, revision1 AS revision, qty_from1 AS qty_from FROM zv_c_u249d WHERE ccn = x_ccn AND budget_group = x_budget_group AND TO_CHAR(delivery_date, 'YYYYMM') = x_exe_ym
               UNION  SELECT ccn, budget_group, delivery_date, transfer_kbn, seq, car_model2 AS car_model, type2 AS type, item2 AS item, revision2 AS revision, qty_from2 AS qty_from FROM zv_c_u249d WHERE ccn = x_ccn AND budget_group = x_budget_group AND TO_CHAR(delivery_date, 'YYYYMM') = x_exe_ym
               UNION  SELECT ccn, budget_group, delivery_date, transfer_kbn, seq, car_model3 AS car_model, type3 AS type, item3 AS item, revision3 AS revision, qty_from3 AS qty_from FROM zv_c_u249d WHERE ccn = x_ccn AND budget_group = x_budget_group AND TO_CHAR(delivery_date, 'YYYYMM') = x_exe_ym
               UNION  SELECT ccn, budget_group, delivery_date, transfer_kbn, seq, car_model4 AS car_model, type4 AS type, item4 AS item, revision4 AS revision, qty_from4 AS qty_from FROM zv_c_u249d WHERE ccn = x_ccn AND budget_group = x_budget_group AND TO_CHAR(delivery_date, 'YYYYMM') = x_exe_ym
               UNION  SELECT ccn, budget_group, delivery_date, transfer_kbn, seq, car_model5 AS car_model, type5 AS type, item5 AS item, revision5 AS revision, qty_from5 AS qty_from FROM zv_c_u249d WHERE ccn = x_ccn AND budget_group = x_budget_group AND TO_CHAR(delivery_date, 'YYYYMM') = x_exe_ym
             ) s01                                            -- [作業日報振替情報（充放電）]
        WHERE car_model    <> c_glovia_null_string
        AND   transfer_kbn =  x_transfer_kbn
      ) u249
      LEFT JOIN item_ccn                                      -- [品目マスタ]
        ON   item_ccn.ccn      = u249.ccn
        AND  item_ccn.item     = u249.item
        AND  item_ccn.revision = u249.revision
      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
        ON   um_itm.item       = item_ccn.item
        AND  um_itm.revision   = item_ccn.revision
        AND  um_itm.um_itm_in  = item_ccn.buy_um
        AND  um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
        ON   um_gen.um_in      = item_ccn.buy_um
        AND  um_gen.um_out     = item_ccn.stock_um
      INNER JOIN c_x113d                                      -- [予算単位マスタ]
        ON   c_x113d.ccn          = u249.ccn
        AND  c_x113d.budget_group = u249.budget_group
      INNER JOIN c_x114d                                      -- [予算単位ロケーション紐付マスタ]
        ON   c_x114d.ccn          = c_x113d.ccn
        AND  c_x114d.mas_loc      = c_x113d.mas_loc
        AND  c_x114d.budget_group = c_x113d.budget_group
        AND  c_x114d.effbeg_date  = ( SELECT  MAX(s01.effbeg_date) 
                                        FROM  c_x114d s01
                                        WHERE s01.ccn          = c_x114d.ccn
                                        AND   s01.mas_loc      = c_x114d.mas_loc
                                        AND   s01.budget_group = c_x114d.budget_group
                                        AND   s01.effbeg_date <= g_peve_date
                                    )
    ;
    */

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -----------------------
  -- 処理区分１
  -----------------------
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

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_add_e201d(
      p_ccn         IN  VARCHAR2
    );

  -- 設備稼働実績追加、更新処理
  PROCEDURE pr_add_e203d(
      p_ccn         IN  VARCHAR2
    );

  -- 勤務時間実績追加、更新処理
  PROCEDURE pr_add_e204d(
      p_ccn         IN  VARCHAR2
    );

  -- 生産実績情報追加、更新処理
  PROCEDURE pr_add_e205d(
      p_ccn         IN  VARCHAR2
    );

  -- 品種振替の生産実績情報追加処理
  PROCEDURE pr_add_transfer_e205d(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・生産実績（充放電）追加、更新処理
  PROCEDURE pr_add_e225d(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績(モジュール)追加、更新処理
  PROCEDURE pr_add_e206d_type1(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績(モジュール以外の材料)追加、更新処理
  PROCEDURE pr_add_e206d_type2(
      p_ccn         IN  VARCHAR2
    );

  -- 後続バッチ処理、[peve入出庫履歴]追加・削除処理呼び出し処理
  PROCEDURE pr_call_process(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn         IN  VARCHAR2
    );
    
  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
      p_ccn         IN  VARCHAR2
    );

  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  PROCEDURE pr_update_balance_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    );

  -----------------------
  -- 処理区分２
  -----------------------
  -- 処理対象年月を取得
  FUNCTION fn_get_exeym(
      p_ccn            IN  VARCHAR2
    , p_bat_execute_ym IN  VARCHAR2
  ) RETURN VARCHAR2;

  -- [peve入出庫履歴]削除
  --PROCEDURE pr_delete_c206d(
  --    p_ccn            IN  VARCHAR2
  --  , p_exe_ym         IN  VARCHAR2
  --  , p_budget_group   IN  VARCHAR2
  --);

  -- [peve入出庫履歴](出庫情報)追加処理
  --FUNCTION fn_add_c206d_type1(
  --    p_ccn            IN  VARCHAR2
  --  , p_exe_ym         IN  VARCHAR2
  --  , p_budget_group   IN  VARCHAR2
  --) RETURN NUMBER;

  -- [peve入出庫履歴](入庫情報)追加処理
  --FUNCTION fn_add_c206d_type2(
  --    p_ccn            IN  VARCHAR2
  --  , p_exe_ym         IN  VARCHAR2
  --  , p_budget_group   IN  VARCHAR2
  --) RETURN NUMBER;
  
/*******************************************************************************
  タイプ : プロシージャ
  機能   : 日報正規テーブル反映（充放電‐C‐2.2）処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0320q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0320q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名  
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_e0320q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.008 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.008 */
  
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

END fn_e0320q_main;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : [日報ヘッダ][生産実績]へのデータ移送を行う。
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

    /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */

    -- 日報ヘッダ追加、更新処理  
    pr_add_e201d( p_ccn );

    -- 設備稼働実績追加、更新処理
    pr_add_e203d( p_ccn );

    -- 勤務時間実績追加、更新処理
    pr_add_e204d( p_ccn );

    -- 生産実績追加、更新処理
    pr_add_e205d( p_ccn );

    -- 品種振替の生産実績情報追加処理
    pr_add_transfer_e205d( p_ccn );

    -- 不良・生産実績（充放電）追加、更新処理
    pr_add_e225d( p_ccn );

    -- 不良・ロス実績(モジュール)追加、更新処理
    pr_add_e206d_type1( p_ccn );

    -- 不良・ロス実績(モジュール以外の材料)追加、更新処理
    pr_add_e206d_type2( p_ccn );

    -- 後続バッチ処理、[peve入出庫履歴]追加・削除処理呼び出し処理
    pr_call_process( p_jobcode 
                   , p_execute_datetime  
                   , p_log_directory
                   , p_ccn );

    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  -- peve入出庫履歴・棚卸在庫変更分の収支表再作成処理
  pr_update_balance_batchs( p_jobcode
                          , p_execute_datetime
                          , p_log_directory
                          , p_ccn );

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
  UPDATE zv_c_u217d SET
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

  UPDATE zv_c_u217d SET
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


/* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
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
                   zv_c_u217d  b     -- [作業日報ヘッダ(充放電)]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_3 ( p_ccn, c_mas_loc_all, c_x107d_code_key5 )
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
          || '        zv_c_u217d  b '        -- [作業日報ヘッダ(充放電)]
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = ''' || c_glovia_null_string || ''' '    -- ラインコード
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
/* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 日報ヘッダ追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[日報ヘッダ]に追加、更新する。
  名前   : pr_add_e201d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e201d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e201d';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e201d e201                              -- [日報ヘッダ]
    USING 
      ( SELECT zv_c_u217d.ccn
             , zv_c_u217d.budget_group
             , zv_c_u217d.prod_date
             , zv_c_u217d.rtg_line
             , zv_c_u217d.tact
        FROM (
                      SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, tact1 AS tact FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, tact2 AS tact FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, tact3 AS tact FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line, tact4 AS tact FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line, tact5 AS tact FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
             ) zv_c_u217d
        WHERE  zv_c_u217d.rtg_line <> c_glovia_null_string
      ) u217
      ON ( e201.ccn          = u217.ccn
      AND  e201.budget_group = u217.budget_group
      AND  e201.line         = u217.rtg_line
      AND  e201.prod_date    = u217.prod_date
         )
  WHEN MATCHED THEN
    UPDATE SET
        e201.mach_capa      = u217.tact                                    -- 設備能力（MCT)
      , e201.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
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
      , mach_capa                                   -- 設備能力（MCT)
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u217.ccn                                    -- 会社コード
      , u217.budget_group                           -- 予算単位コード
      , u217.rtg_line                               -- ラインコード
      , u217.prod_date                              -- 生産日
      , u217.tact                                   -- 設備能力（MCT)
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

END pr_add_e201d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 設備稼働実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[設備稼働実績]に追加、更新する。
  名前   : pr_add_e203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e203d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
  v_del_count           NUMBER(10) := 0;          -- 削除件数
  v_code_key_max        NUMBER(1)  := 3;          -- 配列の最大数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用

  TYPE v_type_code_key IS table  OF  VARCHAR2(30);
  v_x107d_code_key v_type_code_key := v_type_code_key();
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e203d';

  v_x107d_code_key.extend( v_code_key_max );
--v_x107d_code_key(0) := 未設定;
  v_x107d_code_key(1) := c_x107d_code_key1_line01;
  v_x107d_code_key(2) := c_x107d_code_key1_line02;
  v_x107d_code_key(3) := c_x107d_code_key1_line03;

  -------------------
  -- SQL           --
  -------------------
  FOR i IN 1 .. v_code_key_max LOOP
    -- 削除 --
    v_sql1 := '   DELETE '
           || '    FROM  c_e203d '
           || '    WHERE EXISTS ( SELECT * '
           || '                   FROM   zv_c_u217d '
           || '                   WHERE  zv_c_u217d.ccn                  = c_e203d.ccn '
           || '                   AND    zv_c_u217d.budget_group         = c_e203d.budget_group '
           || '                   AND    zv_c_u217d.rtg_line' || i || '  = c_e203d.line '
           || '                   AND    zv_c_u217d.prod_date            = c_e203d.prod_date '
           || '                   AND    zv_c_u217d.ccn                  = :v_bind_pos01001 '
           || '                   AND    zv_c_u217d.link_flg             = :v_bind_pos01002 '
           || '                   AND    zv_c_u217d.rtg_line' || i || ' <> :v_bind_pos01003 '
           || '                 ) '  ;

    EXECUTE IMMEDIATE v_sql1
      USING 
         -- 01XXXグループ
         p_ccn
       , c_edit_target
       , c_glovia_null_string
       ;

    v_del_count:=  v_del_count + SQL%ROWCOUNT;

    -- 登録 --
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, v_x107d_code_key(i) )
    LOOP
      -- SQL --
      v_sql1 := ' MERGE INTO c_e203d e203 '                              -- [設備稼働実績]
             || '   USING  '
             || '     ( SELECT c_u217d.ccn '
             || '            , c_u217d.budget_group '
             || '            , c_u217d.prod_date '
             || '            , c_u217d.rtg_line' || i || ' AS rtg_line '
             || '            , ''' || rec2.characters_short3 || ''' AS time_small_class '
             || '            , ' || rec2.characters_short2 || ' AS time '
             || '       FROM   ' || rec2.characters_short1 || ' c_u217d '
             || '       WHERE c_u217d.ccn      =  :v_bind_pos01001 '
             || '       AND   c_u217d.link_flg =  :v_bind_pos01002 '
             || '       AND   c_u217d.rtg_line' || i || ' <> :v_bind_pos01003 '
             || '     ) u217 ';

      v_sql2 := '   ON ( e203.ccn              = u217.ccn '
             || '   AND  e203.budget_group     = u217.budget_group '
             || '   AND  e203.line             = u217.rtg_line '
             || '   AND  e203.prod_date        = u217.prod_date '
             || '   AND  e203.time_small_class = u217.time_small_class ' 
             || '       ) '
             || '  WHEN MATCHED THEN '
             || '    UPDATE SET '
--           || '        e203.time_small_class = u217.time_small_class '   -- 時間小区分。主キーのため更新不要。
             || '        e203.time             = e203.time + u217.time '   -- 時間。加算する。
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
             || '        u217.ccn '                                    -- 会社コード
             || '      , u217.budget_group '                           -- 予算単位コード
             || '      , u217.rtg_line '                               -- ラインコード
             || '      , u217.prod_date '                              -- 生産日
             || '      , u217.time_small_class '                       -- 時間小区分
             || '      , u217.time '                                   -- 時間
             || '      , :v_bind_pos03001 '                            -- タイムスタンプ日付
             || '      , :v_bind_pos03002 '                            -- タイムスタンプ時刻
             || '      , :v_bind_pos03003 '                            -- データ登録日時
             || '      , :v_bind_pos03004 '                            -- データ登録元プログラム
             || '      , :v_bind_pos03005 '                            -- データ登録元リソース
             || '      , :v_bind_pos03006 '                            -- データ更新日時
             || '      , :v_bind_pos03007 '                            -- データ更新元プログラム
             || '      , :v_bind_pos03008 '                            -- データ更新元リソース
             || '    ) ';

      EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3
        USING 
           -- 01XXXグループ
           p_ccn
         , c_edit_target
         , c_glovia_null_string

           -- 02XXXグループ
         , TRUNC(SYSDATE)
         , TO_CHAR(SYSDATE , 'HH24MISS')
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , c_resource_id

           -- 03XXXグループ
         , TRUNC(SYSDATE)
         , TO_CHAR(SYSDATE , 'HH24MISS')
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , c_resource_id
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , c_resource_id
         ;

      v_add_count:=  v_add_count + SQL%ROWCOUNT;

    END LOOP;
  END LOOP;


  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( v_del_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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

END pr_add_e203d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 勤務時間実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[勤務時間実績]に追加、更新する。
  名前   : pr_add_e204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e204d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e204d';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e204d e204                              -- [勤務時間実績]
    USING 
      ( SELECT zv_c_u217d.ccn
             , zv_c_u217d.budget_group
             , zv_c_u217d.prod_date
             , zv_c_u217d.rtg_line
             , zv_c_u217d.ope_hrs
             + zv_c_u217d.over_hrs AS time
        FROM (
                      SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, ope_hrs1 AS ope_hrs, over_hrs1 AS over_hrs FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, ope_hrs2 AS ope_hrs, over_hrs2 AS over_hrs FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, ope_hrs3 AS ope_hrs, over_hrs3 AS over_hrs FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line, ope_hrs4 AS ope_hrs, over_hrs4 AS over_hrs FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line, ope_hrs5 AS ope_hrs, over_hrs5 AS over_hrs FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
             ) zv_c_u217d
        WHERE  zv_c_u217d.rtg_line <> c_glovia_null_string
      ) u217
      ON ( e204.ccn          = u217.ccn
      AND  e204.budget_group = u217.budget_group
      AND  e204.line         = u217.rtg_line
      AND  e204.prod_date    = u217.prod_date
         )
  WHEN MATCHED THEN
    UPDATE SET
        e204.time           = u217.time                                    -- 時間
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
        u217.ccn                                    -- 会社コード
      , u217.budget_group                           -- 予算単位コード
      , u217.rtg_line                               -- ラインコード
      , u217.prod_date                              -- 生産日
      , u217.time                                   -- 時間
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

END pr_add_e204d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[生産実績]に追加、更新する。
  名前   : pr_add_e205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e205d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e205d';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM (
                                 SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                          UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                          UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                          UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                          UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                        ) zv_c_u217d
                   WHERE  zv_c_u217d.ccn          = c_e205d.ccn
                   AND    zv_c_u217d.budget_group = c_e205d.budget_group
                   AND    zv_c_u217d.rtg_line     = c_e205d.line
                   AND    zv_c_u217d.prod_date    = c_e205d.prod_date
--                 AND    c_u217d.ccn          = p_ccn
--                 AND    c_u217d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e205d e205                                -- [生産実績]
    USING 
      ( --SELECT zv_c_u218d.ccn                               -- 会社コード
        --     , zv_c_u218d.budget_group                      -- 予算単位コード
        --     , zv_c_u218d.rtg_line                          -- ラインコード
        --     , zv_c_u218d.prod_date                         -- 生産日
        --     , zv_c_u218d.item_type                         -- 品目種別
        --     , zv_c_u218d.item                              -- 品目
        --     , zv_c_u218d.revision                          -- 版数
        --     --, c_u218d.act_qty01
        --     , SUM( NVL( zv_c_u218d.act_qty01, c_glovia_null_number) ) AS act_qty01     -- 実績数量01
        --     --, SUM( NVL( zv_c_u219d.move_qty01, c_glovia_null_number) ) AS move_qty01   -- ライン間移動数量01
        --     , NVL( u236d.qty, c_glovia_null_number) AS qty                             -- 送り数
        --     , MIN( TO_CHAR( zv_c_u218d.item ) || TO_CHAR( zv_c_u218d.revision ) )
        --       OVER ( PARTITION BY zv_c_u218d.ccn
        --                         , zv_c_u218d.budget_group
        --                         , zv_c_u218d.rtg_line
        --                         , zv_c_u218d.prod_date
        --                         , zv_c_u218d.item_type
        --                         , NVL( zv_c_u218d.car, c_glovia_null_string)
        --                         , NVL( zv_c_u218d.user_num1, c_glovia_null_number)
        --            ) AS min_hinban
        --     , MIN( zv_c_u218d.rtg_line )
        --       OVER ( PARTITION BY zv_c_u218d.ccn
        --                         , zv_c_u218d.budget_group
        --                         , zv_c_u218d.prod_date
        --                         , zv_c_u218d.item_type
        --                         , zv_c_u218d.item
        --                         , zv_c_u218d.revision
        --                         , NVL( zv_c_u218d.car, c_glovia_null_string)
        --                         , NVL( zv_c_u218d.user_num1, c_glovia_null_number)
        --            ) AS min_line
        --     , NVL( zv_c_u218d.car, c_glovia_null_string)       AS car        -- 車種
        --     , NVL( zv_c_u218d.user_num1, c_glovia_null_number) AS restraint  -- 拘束数
        --     --, zv_c_u217d_syasyu.restraint                  -- 拘束数
        SELECT data_key.ccn             -- 会社コード
             , data_key.budget_group    -- 予算単位コード
             , data_key.rtg_line        -- ラインコード
             , data_key.prod_date       -- 生産日
             , data_key.item_type       -- 品目種別
             , data_key.item            -- 品目
             , data_key.revision        -- 版数
             , NVL( c_u218d.act_qty01, c_glovia_null_number )  AS act_qty01     -- 実績数量01
             , SUM( NVL( c_u236d.qty, c_glovia_null_number ) ) AS qty           -- 送り数
             , MIN( data_key.rtg_line )
               OVER ( PARTITION BY data_key.ccn
                                 , data_key.budget_group
                                 , data_key.prod_date
                                 , data_key.item_type
                                 , data_key.item
                                 , data_key.revision
                                 , data_key.car
                                 , data_key.restraint
                    ) AS min_line       -- 最小のライン
             , data_key.car             -- 車種
             , data_key.restraint       -- 拘束数
        FROM (
                      SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
             ) zv_c_u217d               -- 作業日報ヘッダ（充放電）[C_U217D]

             /*** コバルトでの生産実績があるレコードと出庫指示の実績があるレコードをUNION（コバルトの生産実績と出庫指示のみのレコードを抽出） ***/
             INNER JOIN
               ( SELECT
                     key.ccn
                   , key.budget_group
                   , key.rtg_line
                   , key.prod_date
                   , key.item_type
                   , key.item
                   , key.revision
                   , key.car
                   , key.restraint
                 FROM
                   ( SELECT
                         u218d_key.ccn
                       , u218d_key.budget_group
                       , u218d_key.rtg_line
                       , u218d_key.prod_date
                       , u218d_key.item_type
                       , u218d_key.item
                       , u218d_key.revision
                       , u218d_key.car
                       , u218d_key.user_num1 AS restraint
                     FROM
                       zv_c_u218d  u218d_key      -- 作業日報完成実績情報（充放電）[C_U218D]
                       INNER JOIN
                         (
                                  SELECT ccn, budget_group, prod_date,  1 AS car_seq, car01 AS car, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  2 AS car_seq, car02 AS car, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  3 AS car_seq, car03 AS car, restraint03 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  4 AS car_seq, car04 AS car, restraint04 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  5 AS car_seq, car05 AS car, restraint05 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  6 AS car_seq, car06 AS car, restraint06 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  7 AS car_seq, car07 AS car, restraint07 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  8 AS car_seq, car08 AS car, restraint08 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date,  9 AS car_seq, car09 AS car, restraint09 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 10 AS car_seq, car10 AS car, restraint10 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 11 AS car_seq, car11 AS car, restraint11 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 12 AS car_seq, car12 AS car, restraint12 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 13 AS car_seq, car13 AS car, restraint13 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 14 AS car_seq, car14 AS car, restraint14 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 15 AS car_seq, car15 AS car, restraint15 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 16 AS car_seq, car16 AS car, restraint16 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 17 AS car_seq, car17 AS car, restraint17 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 18 AS car_seq, car18 AS car, restraint18 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 19 AS car_seq, car19 AS car, restraint19 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 20 AS car_seq, car20 AS car, restraint20 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 21 AS car_seq, car21 AS car, restraint21 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 22 AS car_seq, car22 AS car, restraint22 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 23 AS car_seq, car23 AS car, restraint23 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 24 AS car_seq, car24 AS car, restraint24 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, 25 AS car_seq, car25 AS car, restraint25 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                         ) zv_c_u217d
                         ON
                               zv_c_u217d.ccn          = u218d_key.ccn
                           AND zv_c_u217d.budget_group = u218d_key.budget_group
                           AND zv_c_u217d.prod_date    = u218d_key.prod_date
                           AND zv_c_u217d.car_seq      = u218d_key.car_seq
                     WHERE
                       u218d_key.function_ = c_kobaruto_function
                     
                     UNION
                     
                       SELECT
                         u236d_key.ccn
                       , u236d_key.budget_group_from  AS budget_group
                       , MIN( zv_c_u217d.rtg_line )   AS rtg_line
                       , u236d_key.ship_date          AS prod_date
                       , u236d_key.type_              AS item_type
                       , u236d_key.item
                       , u236d_key.revision
                       , u236d_key.car
                       , u236d_key.user_num1 AS restraint
                     FROM
                       zv_c_u236d  u236d_key      -- 作業日報出庫指示情報[C_U236D]
                       INNER JOIN
                         (
                                  SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                           UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                         ) zv_c_u217d
                         ON
                               zv_c_u217d.ccn          = u236d_key.ccn
                           AND zv_c_u217d.budget_group = u236d_key.budget_group_from
                           AND zv_c_u217d.prod_date    = u236d_key.ship_date
                     WHERE
                       NVL(zv_c_u217d.rtg_line, c_glovia_null_string ) <> c_glovia_null_string
                     GROUP BY
                         u236d_key.ccn
                       , u236d_key.budget_group_from
                       , u236d_key.ship_date
                       , u236d_key.type_
                       , u236d_key.item
                       , u236d_key.revision
                       , u236d_key.car
                       , u236d_key.user_num1
                   ) key
               ) data_key
               ON (
                     data_key.ccn          = zv_c_u217d.ccn
                 AND data_key.budget_group = zv_c_u217d.budget_group
                 AND data_key.prod_date    = zv_c_u217d.prod_date
                )

          INNER JOIN c_x113d
            ON ( zv_c_u217d.ccn          = c_x113d.ccn
            AND  zv_c_u217d.budget_group = c_x113d.budget_group
               )

          --INNER JOIN zv_c_u218d
          --  ON ( zv_c_u218d.ccn          = zv_c_u217d.ccn
          --  AND  zv_c_u218d.budget_group = zv_c_u217d.budget_group
          --  AND  zv_c_u218d.prod_date    = zv_c_u217d.prod_date
          --  AND  zv_c_u218d.rtg_line     = zv_c_u217d.rtg_line
          --  AND  zv_c_u218d.function_    = c_kobaruto_function
          --     )

          LEFT OUTER JOIN zv_c_u218d    c_u218d   -- 作業日報完成実績情報（充放電）[C_U218D]
            ON ( c_u218d.ccn          = data_key.ccn
            AND  c_u218d.budget_group = data_key.budget_group
            AND  c_u218d.prod_date    = data_key.prod_date
            AND  c_u218d.rtg_line     = data_key.rtg_line
            AND  c_u218d.item         = data_key.item
            AND  c_u218d.revision     = data_key.revision
            AND  c_u218d.item_type    = data_key.item_type
            AND  c_u218d.car          = data_key.car
            AND  c_u218d.user_num1    = data_key.restraint
            AND  c_u218d.function_    = c_kobaruto_function
             )

          LEFT OUTER JOIN zv_c_u236d    c_u236d   -- 作業日報出庫指示情報[C_U236D]
            ON(
                  c_u236d.ccn               = data_key.ccn                -- 会社コード
              AND c_u236d.ship_date         = data_key.prod_date          -- 出庫日
              AND c_u236d.budget_group_from = data_key.budget_group       -- 出庫元予算単位コード
              AND c_u236d.item              = data_key.item               -- 品目
              AND c_u236d.revision          = data_key.revision           -- 版数
              AND c_u236d.type_             = data_key.item_type          -- 品種タイプ
              AND c_u236d.car               = data_key.car                -- 車種
              AND c_u236d.user_num1         = data_key.restraint          -- 拘束数
           )
          
          --INNER JOIN 
          --   (
          --            SELECT ccn, budget_group, prod_date,  1 AS car_seq, car01 AS car, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  2 AS car_seq, car02 AS car, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  3 AS car_seq, car03 AS car, restraint03 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  4 AS car_seq, car04 AS car, restraint04 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  5 AS car_seq, car05 AS car, restraint05 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  6 AS car_seq, car06 AS car, restraint06 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  7 AS car_seq, car07 AS car, restraint07 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  8 AS car_seq, car08 AS car, restraint08 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date,  9 AS car_seq, car09 AS car, restraint09 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 10 AS car_seq, car10 AS car, restraint10 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 11 AS car_seq, car11 AS car, restraint11 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 12 AS car_seq, car12 AS car, restraint12 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 13 AS car_seq, car13 AS car, restraint13 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 14 AS car_seq, car14 AS car, restraint14 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 15 AS car_seq, car15 AS car, restraint15 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 16 AS car_seq, car16 AS car, restraint16 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 17 AS car_seq, car17 AS car, restraint17 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 18 AS car_seq, car18 AS car, restraint18 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 19 AS car_seq, car19 AS car, restraint19 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 20 AS car_seq, car20 AS car, restraint20 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 21 AS car_seq, car21 AS car, restraint21 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 22 AS car_seq, car22 AS car, restraint22 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 23 AS car_seq, car23 AS car, restraint23 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 24 AS car_seq, car24 AS car, restraint24 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --     UNION  SELECT ccn, budget_group, prod_date, 25 AS car_seq, car25 AS car, restraint25 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
          --   ) zv_c_u217d_syasyu
          --  ON ( zv_c_u217d_syasyu.ccn          = zv_c_u218d.ccn
          --  AND  zv_c_u217d_syasyu.budget_group = zv_c_u218d.budget_group
          --  AND  zv_c_u217d_syasyu.prod_date    = zv_c_u218d.prod_date
          --  AND  zv_c_u217d_syasyu.car_seq      = zv_c_u218d.car_seq
          --     )

          --LEFT JOIN zv_c_u219d                                         -- 作業日報入出庫情報（充放電）[zv_c_u219D]
          --  ON ( zv_c_u219d.ccn          = zv_c_u218d.ccn
          --  AND  zv_c_u219d.budget_group = zv_c_u218d.budget_group
          --  AND  zv_c_u219d.prod_date    = zv_c_u218d.prod_date
          --  AND  zv_c_u219d.rtg_line     = zv_c_u218d.rtg_line
          --  AND  zv_c_u219d.item_type    = zv_c_u218d.item_type
          --  AND  zv_c_u219d.function_    = c_kobaruto_function
          --     )

        WHERE  zv_c_u217d.rtg_line <> c_glovia_null_string
        AND NOT EXISTS                                              -- 仮拘束車種・モジュール端数管理用の車種は省く
             ( SELECT * 
               FROM   c_e107d                                       -- [仮拘束車種マスタ]
               WHERE  c_e107d.ccn             = data_key.ccn
               AND    c_e107d.car             = data_key.car
               AND    c_e107d.user_num1       = data_key.restraint
               /* 2015-02-16  FW)YONEYAMA  update-start */
               --AND    c_e107d.bind_kind      IN ( c_bind_kbn_no1, c_bind_kbn_no2 )
               AND    c_e107d.bind_kind      IN ( c_bind_kbn_no0, c_bind_kbn_no1, c_bind_kbn_no2 )
               /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
             )

        AND NOT EXISTS                                              -- 対象外ラインは省く
             ( SELECT * 
               FROM   ( SELECT r01.free_alpha1 AS ccn
                             , r01.free_alpha3 AS mas_loc
                             , r01.free_alpha4 AS line
                        FROM   c_a120d r01                          -- [区分明細マスタ]
                          INNER JOIN c_x107d r02
                            ON (  r02.ccn               = r01.free_alpha1       -- 会社コード
--                            AND r02.characters_short1 = r01.free_alpha2       -- ゾーンコード
                              AND r02.code_key2         = r01.free_alpha2       -- ゾーンコード
                              AND r02.mas_loc           = c_mas_loc_all         -- マスタロケーション
                              AND r02.code_key1         = c_codekey1_zone_c
                               )
                        WHERE r01.ccn    = p_ccn
                        AND   r01.div_no = c_budget_div_no2
                      ) s01
               --WHERE  zv_c_u217d.ccn      = s01.ccn
               --AND    zv_c_u217d.rtg_line = s01.line
               WHERE  data_key.ccn      = s01.ccn
               AND    data_key.rtg_line = s01.line
               AND    c_x113d.mas_loc   = s01.mas_loc
             )

        --GROUP BY  zv_c_u218d.ccn
        --        , zv_c_u218d.budget_group
        --        , zv_c_u218d.rtg_line
        --        , zv_c_u218d.prod_date
        --        , zv_c_u218d.item_type
        --        , zv_c_u218d.item
        --        , zv_c_u218d.revision
        --        , NVL( u236d.qty, c_glovia_null_number)
        --        --, c_u218d.act_qty01
        --        , NVL( zv_c_u218d.car, c_glovia_null_string)
        --        , NVL( zv_c_u218d.user_num1, c_glovia_null_number)
        --        --, zv_c_u217d_syasyu.restraint
        
        GROUP BY
            data_key.ccn
          , data_key.budget_group
          , data_key.rtg_line
          , data_key.prod_date
          , data_key.item_type
          , data_key.item 
          , data_key.revision
          , NVL( c_u218d.act_qty01, c_glovia_null_number )
          , data_key.car
          , data_key.restraint
      
      ) u217
      ON ( e205.ccn          = u217.ccn
      AND  e205.budget_group = u217.budget_group
      AND  e205.line         = u217.rtg_line
      AND  e205.prod_date    = u217.prod_date
      AND  e205.item         = u217.item
      AND  e205.revision     = u217.revision
      AND  e205.item_type    = u217.item_type
      AND  e205.car          = u217.car
      AND  e205.bind_qty     = u217.restraint
         )
  WHEN MATCHED THEN
    UPDATE SET
--        e205.type_memo      = u217.item_type                               -- 通称
--      , e205.good_qty       = u217.act_qty01                               -- 良品生産数
--        e205.good_qty       = e205.good_qty + u217.act_qty01               -- 良品生産数
        e205.good_qty       = CASE WHEN ( u217.restraint IS NULL ) OR ( u217.restraint = 0 )
                                THEN 0
                                ELSE TRUNC( (e205.good_qty + u217.act_qty01) / u217.restraint )    -- 良品生産数(拘束数で除算してスタック数に変換）
                              END
--    , e205.delivery_qty   = u217.move_qty01
      , e205.delivery_qty   =   e205.delivery_qty                            -- 引渡し数
                              + CASE WHEN u217.rtg_line = u217.min_line
                                  THEN u217.qty
                                  ELSE c_glovia_null_number
                                END
--      , e205.item_type      = u217.item_type                               -- 品種タイプ
      , e205.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e205.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e205.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e205.update_program = c_program_name                               -- データ登録元プログラム
      , e205.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , item_type                                   -- 品種タイプ
      , car                                         -- 車種
      , bind_qty                                    -- 拘束数
      , good_qty                                    -- 良品生産数
      , delivery_qty                                -- 引渡し数
      , type_memo                                   -- 通称
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u217.ccn                                    -- 会社コード
      , u217.budget_group                           -- 予算単位コード
      , u217.rtg_line                               -- ラインコード
      , u217.prod_date                              -- 生産日
      , u217.item                                   -- 品目
      , u217.revision                               -- 版数
      , u217.item_type                              -- 品種タイプ
      , u217.car                                    -- 車種
      , u217.restraint                              -- 拘束数
--      , u217.act_qty01                              -- 良品生産数
      , CASE WHEN ( u217.restraint IS NULL ) OR ( u217.restraint = 0 )
          THEN 0
          ELSE TRUNC( u217.act_qty01 / u217.restraint )    -- 良品生産数(拘束数で除算してスタック数に変換）
        END
--    , u217.move_qty01                             -- ライン間移動数量01
      , CASE WHEN u217.rtg_line = u217.min_line
          THEN u217.qty                             -- 送り数
          ELSE c_glovia_null_number
        END
      , u217.item_type                              -- 通称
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

END pr_add_e205d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 品種振替の生産実績追加処理
  概要   : 作業日報振替情報（充放電）のデータを検索して、[生産実績]に追加する。
  名前   : pr_add_transfer_e205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_transfer_e205d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_transfer_e205d';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d  e205d
   WHERE (   e205d.ccn
           , e205d.budget_group
           , e205d.prod_date
           , e205d.line
         ) IN
         (
           SELECT
               ccn
             , budget_group
             , prod_date
             , c_stock_line AS line
           FROM
             zv_c_u217d
           WHERE
                 ccn      = p_ccn
             AND link_flg = c_edit_target
         )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除(品種振替)：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  INSERT INTO c_e205d  e205                              -- [生産実績]
    (   ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , item_type                                   -- 品種タイプ
      , car                                         -- 車種
      , bind_qty                                    -- 拘束数
      , good_qty                                    -- 良品生産数
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
    )
    SELECT
        u249d_data.ccn                              -- 会社コード
      , u249d_data.budget_group                     -- 予算単位コード
      , c_stock_line                                -- ラインコード
      , u249d_data.delivery_date                    -- 生産日
      , u249d_data.item                             -- 品目
      , u249d_data.revision                         -- 版数
      , u249d_data.type_                            -- 品種タイプ
      , u249d_data.car_model                        -- 車種
      , u249d_data.bind_qty                         -- 拘束数
      , SUM( CASE WHEN u249d_data.transfer_kbn = c_transfer_kbn_moto
          THEN u249d_data.qty_from * -1             /* 振替元を分解(マイナス)し、振替先で組立(プラス)した生産実績 */
          ELSE u249d_data.qty_from
        END )                                       -- 良品生産数
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    FROM
      ( SELECT
            ccn
          , budget_group
          , delivery_date
          , transfer_kbn
          , car_model
          , bind_qty
          , type_
          , item
          , revision
          , qty_from
        FROM
          ( SELECT u249d.ccn, u249d.budget_group, u249d.delivery_date, u249d.transfer_kbn, u249d.car_model1 AS car_model, u249d.bind_qty1  AS bind_qty, u249d.type1 AS type_, u249d.item1 AS item , u249d.revision1 AS revision, u249d.qty_from1 AS qty_from
              FROM zv_c_u249d u249d
                   INNER JOIN
                     ( SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target ) u217d
                     ON
                           u217d.ccn          = u249d.ccn
                       AND u217d.budget_group = u249d.budget_group
                       AND u217d.prod_date    = u249d.delivery_date
             WHERE
                   u249d.ccn           = p_ccn
               AND u249d.transfer_kbn IN ( c_transfer_kbn_moto, c_transfer_kbn_saki)
          )
          
          UNION ALL
          
          ( SELECT u249d.ccn, u249d.budget_group, u249d.delivery_date, u249d.transfer_kbn, u249d.car_model2 AS car_model, u249d.bind_qty2  AS bind_qty, u249d.type2 AS type_, u249d.item2 AS item , u249d.revision2 AS revision, u249d.qty_from2 AS qty_from
              FROM zv_c_u249d u249d
                   INNER JOIN
                     ( SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target ) u217d
                     ON
                           u217d.ccn          = u249d.ccn
                       AND u217d.budget_group = u249d.budget_group
                       AND u217d.prod_date    = u249d.delivery_date
             WHERE
                   u249d.ccn           = p_ccn
               AND u249d.transfer_kbn IN ( c_transfer_kbn_moto, c_transfer_kbn_saki)
          )
          
          UNION ALL
          
          ( SELECT u249d.ccn, u249d.budget_group, u249d.delivery_date, u249d.transfer_kbn, u249d.car_model3 AS car_model, u249d.bind_qty3  AS bind_qty, u249d.type3 AS type_, u249d.item3 AS item , u249d.revision3 AS revision, u249d.qty_from3 AS qty_from
              FROM zv_c_u249d u249d
                   INNER JOIN
                     ( SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target ) u217d
                     ON
                           u217d.ccn          = u249d.ccn
                       AND u217d.budget_group = u249d.budget_group
                       AND u217d.prod_date    = u249d.delivery_date
             WHERE
                   u249d.ccn           = p_ccn
               AND u249d.transfer_kbn IN ( c_transfer_kbn_moto, c_transfer_kbn_saki)
          )
          
          UNION ALL
          
          ( SELECT u249d.ccn, u249d.budget_group, u249d.delivery_date, u249d.transfer_kbn, u249d.car_model4 AS car_model, u249d.bind_qty4  AS bind_qty, u249d.type4 AS type_, u249d.item4 AS item , u249d.revision4 AS revision, u249d.qty_from4 AS qty_from
              FROM zv_c_u249d u249d
                   INNER JOIN
                     ( SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target ) u217d
                     ON
                           u217d.ccn          = u249d.ccn
                       AND u217d.budget_group = u249d.budget_group
                       AND u217d.prod_date    = u249d.delivery_date
             WHERE
                   u249d.ccn           = p_ccn
               AND u249d.transfer_kbn IN ( c_transfer_kbn_moto, c_transfer_kbn_saki)
          )
          
          UNION ALL
          
          ( SELECT u249d.ccn, u249d.budget_group, u249d.delivery_date, u249d.transfer_kbn, u249d.car_model5 AS car_model, u249d.bind_qty5  AS bind_qty, u249d.type5 AS type_, u249d.item5 AS item , u249d.revision5 AS revision, u249d.qty_from5 AS qty_from
              FROM zv_c_u249d u249d
                   INNER JOIN
                     ( SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target ) u217d
                     ON
                           u217d.ccn          = u249d.ccn
                       AND u217d.budget_group = u249d.budget_group
                       AND u217d.prod_date    = u249d.delivery_date
             WHERE
                   u249d.ccn           = p_ccn
               AND u249d.transfer_kbn IN ( c_transfer_kbn_moto, c_transfer_kbn_saki)
          )
      )u249d_data
    WHERE 
          NVL( u249d_data.car_model, c_glovia_null_string) <> c_glovia_null_string
      AND NVL( u249d_data.bind_qty, c_glovia_null_number)  <> c_glovia_null_number
      AND NVL( u249d_data.type_, c_glovia_null_string)     <> c_glovia_null_string
      AND NVL( u249d_data.item, c_glovia_null_string)      <> c_glovia_null_string
      AND NVL( u249d_data.revision, c_glovia_null_string)  <> c_glovia_null_string
      AND u249d_data.car_model NOT IN ( SELECT DISTINCT e107d.car                                   -- 仮拘束車種・モジュール端数管理用車種は省く
                                          FROM  c_e107d  e107d        -- [仮拘束車種マスタ]
                                         WHERE  e107d.ccn             = u249d_data.ccn
                                           AND  e107d.car             = u249d_data.car_model
                                           AND  e107d.user_num1       = u249d_data.bind_qty
                                           /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
                                           --AND  e107d.bind_kind      IN ( c_bind_kbn_no1, c_bind_kbn_no2 )
                                           AND  e107d.bind_kind      IN ( c_bind_kbn_no0, c_bind_kbn_no1, c_bind_kbn_no2 )
                                           /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
                                      )
    GROUP BY
        u249d_data.ccn                              -- 会社コード
      , u249d_data.budget_group                     -- 予算単位コード
      , c_stock_line                                -- ラインコード
      , u249d_data.delivery_date                    -- 生産日
      , u249d_data.item                             -- 品目
      , u249d_data.revision                         -- 版数
      , u249d_data.type_                            -- 品種タイプ
      , u249d_data.car_model                        -- 車種
      , u249d_data.bind_qty                         -- 拘束数
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    ;

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]追加(品種振替)：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);

    RAISE;

END pr_add_transfer_e205d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・生産実績（充放電）追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[充放電工程別生産実績]に追加、更新する。
  名前   : pr_add_e225d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e225d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e225d';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e225d
    WHERE EXISTS ( SELECT *
                   FROM (
                                 SELECT ccn, budget_group, prod_date FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
--                                 SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line FROM c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
--                          UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line FROM c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
--                          UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line FROM c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
--                          UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line FROM c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
--                          UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line FROM c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
                        ) zv_c_u217d
                   WHERE  zv_c_u217d.ccn          = c_e225d.ccn
                   AND    zv_c_u217d.budget_group = c_e225d.budget_group
--                 AND    c_u217d.rtg_line     = c_e225d.line
                   AND    zv_c_u217d.prod_date    = c_e225d.prod_date
--                 AND    c_u217d.ccn          = p_ccn
--                 AND    c_u217d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '充放電工程別生産実績[C_E225D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e225d e225                                                                -- [充放電工程別生産実績]
    USING
      /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
      --( SELECT kansei_jisseki.ccn                                                                                  -- 会社コード
      --       , kansei_jisseki.budget_group                                                                         -- 予算単位コード
      --       , kansei_jisseki.prod_date                                                                            -- 生産日
      --       , kansei_jisseki.function_                                                                            -- 工程コード
      --       , kansei_jisseki.rtg_line                                                                             -- ラインコード
      --       , kansei_jisseki.item                                                                                 -- 品目
      --       , kansei_jisseki.revision                                                                             -- 版数
      --       , kansei_jisseki.car                                                                                  -- 車種コード
      --       , kansei_jisseki.item_type                                                                            -- 品目種別
      --       , kansei_jisseki.hinban_syubetu                                                                       -- 品番種別
      --       --, kousokusuu.restraint
      --       , kansei_jisseki.restraint                                                                            -- 拘束数
      --       , CASE WHEN kansei_jisseki.function_ = c_jouon_function
      --           THEN  NULL 
      --           ELSE  no_target_line.out_line 
      --         END                                                          AS out_line                            -- 出庫対象外ライン
      --       /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
      --       --/* 2015-03-04  FW)YONEYAMA  update-start  V1.004 */
      --       ----, NVL( COUNT( kobaruto_u236d.item), c_glovia_null_number)      AS kobaruto_u236d_recnum               -- コバルト出庫指示レコード数
      --       --, CASE WHEN kansei_jisseki.function_ = c_jouon_function
      --       --    THEN  NULL 
      --       --    ELSE  kobaruto_only_line.line 
      --       --  END                                                          AS kobaruto_only_line
      --       --/* 2015-03-04  FW)YONEYAMA  update-end    V1.004 */
      --       , target_line.line_flg                                                                                -- ラインフラグ
      --       /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
      --       , NVL( kansei_jisseki.act_qty01, c_glovia_null_number)         AS act_qty01                           -- 実績数量01
      --       , NVL( kansei_jisseki.act_qty02, c_glovia_null_number)         AS act_qty02                           -- 実績数量02
      --       , NVL( kansei_jisseki.act_qty03, c_glovia_null_number)         AS act_qty03                           -- 実績数量03
      --       /* 2014-12-22  FW)YONEYAMA  del-start     V1.002 */
      --       --, NVL( kobaruto_furyo.h_defect_qty, c_glovia_null_number)      AS h_defect_qty                        -- 不良数量（初充放電不良）
      --       --, NVL( hantei_furyo.jf_defect_qty, c_glovia_null_number)       AS jf_defect_qty                       -- 不良数量（判定不良）
      --       /* 2014-12-22  FW)YONEYAMA  del-end       V1.002 */
      --       , NVL( kobaruto_hantei.in_out_qty01, c_glovia_null_number)     AS kobaruto_hantei_in_out_qty01        -- 入出庫数01(コバルト・判定)
      --       , NVL( kobaruto_hantei.in_out_qty02, c_glovia_null_number)     AS kobaruto_hantei_in_out_qty02        -- 入出庫数02(コバルト・判定)
      --       , NVL( kobaruto_hantei.in_out_qty03, c_glovia_null_number)     AS kobaruto_hantei_in_out_qty03        -- 入出庫数03(コバルト・判定)
      --       , NVL( kobaruto_hantei.in_out_qty04, c_glovia_null_number)     AS kobaruto_hantei_in_out_qty04        -- 入出庫数04(コバルト・判定)
      --       /* 2014-12-22  FW)YONEYAMA  add-start     V1.002 */
      --       , NVL( kobaruto_hantei.in_out_qty10 , c_glovia_null_number)    AS kobaruto_hantei_in_out_qty10        -- 入出庫数10(コバルト・判定の不良)
      --       /* 2014-12-22  FW)YONEYAMA  add-end       V1.002 */
      --       , NVL( kobaruto_hantei.del_qty_per_um, c_glovia_null_number)   AS kobaruto_hantei_del_qty_per_um      -- 単位当り引渡し数量(コバルト・判定)
      --       , NVL( kobaruto_hantei.move_qty01, c_glovia_null_number)       AS kobaruto_hantei_move_qty01          -- ライン間移動数量01(コバルト・判定)
      --       , NVL( kobaruto_hantei.move_qty02, c_glovia_null_number)       AS kobaruto_hantei_move_qty02          -- ライン間移動数量02(コバルト・判定)
      --       , NVL( kobaruto_hantei.move_qty03, c_glovia_null_number)       AS kobaruto_hantei_move_qty03          -- ライン間移動数量03(コバルト・判定)
      --       , NVL( kobaruto_hantei.move_qty04, c_glovia_null_number)       AS kobaruto_hantei_move_qty04          -- ライン間移動数量04(コバルト・判定)
      --       , NVL( agng_jouon.in_out_qty02, c_glovia_null_number)          AS agng_jouon_in_out_qty02             -- 入出庫数02(エージング・常温)
      --       , NVL( agng_jouon.in_out_qty03, c_glovia_null_number)          AS agng_jouon_in_out_qty03             -- 入出庫数03(エージング・常温)
      --       , NVL( agng_jouon.in_out_qty04 , c_glovia_null_number)         AS agng_jouon_in_out_qty04             -- 入出庫数04(エージング・常温)
      --       , NVL( kobaruto_toridashi.act_qty01, c_glovia_null_number)     AS kobaruto_toridashi_act_qty01        -- 実績数量01(コバルト工程取出数)
      --       , NVL( agng_toridashi.act_qty01, c_glovia_null_number)         AS agng_toridashi_act_qty01            -- 実績数量01(エージング工程取出数)
      --       --, SUM( NVL( agng_toridashi.act_qty01, c_glovia_null_number) )  AS agng_toridashi_act_qty01            -- 実績数量01(エージング工程取出数)
      --       , MIN( kansei_jisseki.car )
      --         OVER ( PARTITION BY kansei_jisseki.ccn
      --                           , kansei_jisseki.budget_group
      --                           , kansei_jisseki.prod_date
      --                           , kansei_jisseki.function_
      --                           , kansei_jisseki.rtg_line
--    --                           , kansei_jisseki.item
--    --                           , kansei_jisseki.revision
--    --                           , kansei_jisseki.car
      --                           , kansei_jisseki.item_type
--    --                           , kousokusuu.restraint
      --              ) AS min_car          -- 最小の車種コード
      --       --, kousokusuu.first_car
      --       , second_car.second_car                -- ２番目に設定されている車種
      --       , NVL( karikousoku_107d.car, c_glovia_null_string)         AS karikousoku_car                         -- 仮拘束車種
      --
      --  FROM
      --    -- 対象ライン --
      --    (
      --      SELECT s01.ccn
      --           , s01.budget_group
      --           , s01.prod_date
      --           , s01.rtg_line
      --           /* 2015-03-25  FW)YONEYAMA  add-start     V1.005 */
      --           , s01.line_flg
      --           /* 2015-03-25  FW)YONEYAMA  add-end       V1.005 */
      --      FROM (
      --             /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
      --             --       SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --             --UNION  SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --             --UNION  SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --             --UNION  SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --             --UNION  SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, SUBSTR(user_alpha1, 1, 1) AS line_flg FROM zv_c_u217d WHERE ccn = p_ccn AND NVL(rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --             UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, SUBSTR(user_alpha1, 1, 1) AS line_flg FROM zv_c_u217d WHERE ccn = p_ccn AND NVL(rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --             UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, SUBSTR(user_alpha1, 1, 1) AS line_flg FROM zv_c_u217d WHERE ccn = p_ccn AND NVL(rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --             UNION ALL SELECT ccn, budget_group, prod_date, rtg_line4 AS rtg_line, SUBSTR(user_alpha1, 1, 1) AS line_flg FROM zv_c_u217d WHERE ccn = p_ccn AND NVL(rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --             UNION ALL SELECT ccn, budget_group, prod_date, rtg_line5 AS rtg_line, SUBSTR(user_alpha1, 1, 1) AS line_flg FROM zv_c_u217d WHERE ccn = p_ccn AND NVL(rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --             /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
      --           ) s01
      --    ) target_line
      --
      --    -- 予算単位 --
      --    INNER JOIN c_x113d
      --      ON (
      --            target_line.ccn          = c_x113d.ccn
      --        AND target_line.budget_group = c_x113d.budget_group
      --      )
      --
      --    -- 対象外ライン --
      --    LEFT OUTER JOIN
      --      ( SELECT   r01.free_alpha1 AS ccn
      --               , r01.free_alpha3 AS mas_loc
      --               , r01.free_alpha4 AS out_line
      --        FROM   c_a120d r01                          -- [区分明細マスタ]
      --          INNER JOIN c_x107d r02
      --            ON (  r02.ccn               = r01.free_alpha1       -- 会社コード
      --              AND r02.code_key2         = r01.free_alpha2       -- ゾーンコード
      --              AND r02.mas_loc           = c_mas_loc_all         -- マスタロケーション
      --              AND r02.code_key1         = c_codekey1_zone_c
      --            )
      --        WHERE r01.ccn    = p_ccn
      --        AND   r01.div_no = c_budget_div_no2
      --      ) no_target_line
      --      ON
      --            no_target_line.ccn      = target_line.ccn
      --        AND no_target_line.mas_loc  = c_x113d.mas_loc
      --        AND no_target_line.out_line = target_line.rtg_line
      --    
      --    /* 2015-03-25  FW)YONEYAMA  del-start     V1.005 */
      --    --/* 2015-03-04  FW)YONEYAMA  add-start     V1.004 */
      --    --LEFT OUTER JOIN
      --    --  ( SELECT DISTINCT
      --    --        r01.free_alpha2 AS mas_loc
      --    --      , r01.free_alpha3 AS line
      --    --    FROM
      --    --      c_a120d r01                          -- [区分明細マスタ]
      --    --      INNER JOIN c_x107d r02
      --    --        ON (  r02.ccn               = r01.ccn               -- 会社コード
      --    --          AND r02.mas_loc           = c_mas_loc_all         -- マスタロケーション
      --    --          AND r02.code_key1         = c_codekey1_zone_c     -- コードキー１
      --    --          AND r02.code_key2         = r01.free_alpha1       -- コードキー２（ゾーンコード）
      --    --        )
      --    --    WHERE
      --    --           r01.ccn    = p_ccn
      --    --      AND  r01.div_no = c_budget_div_no3
      --    --  ) kobaruto_only_line
      --    --  ON
      --    --        kobaruto_only_line.mas_loc  = c_x113d.mas_loc
      --    --    AND kobaruto_only_line.line = target_line.rtg_line
      --    /* 2015-03-04  FW)YONEYAMA  add-end       V1.004 */
      --    /* 2015-03-25  FW)YONEYAMA  del-end       V1.005 */
      --    
      --    -- 完成実績 --
      --    INNER JOIN
      --      (
      --        SELECT ccn
      --             , budget_group
      --             , prod_date
      --             , function_
      --             , rtg_line_seq
      --             , item_type_seq
      --             , car_seq
      --             , rtg_line
      --             , item_type
      --             , car
      --             , item
      --             , revision
      --             , act_qty01
      --             , act_qty02
      --             , act_qty03
      --             , restraint
      --             , hinban_syubetu
      --        FROM (
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.function_
      --                       , s01.rtg_line_seq
      --                       , s01.item_type_seq
      --                       , s01.car_seq
      --                       , s01.rtg_line
      --                       , s01.item_type
      --                       , s01.car
      --                       , s01.item
      --                       , s01.revision
      --                       , s01.act_qty01
      --                       , s01.act_qty02
      --                       , s01.act_qty03
      --                       , s01.user_num1 AS restraint
      --                       , c_stack AS hinban_syubetu
      --                  FROM zv_c_u218d s01
      --                    INNER JOIN zv_c_u217d s02
      --                      ON ( s01.ccn          = s02.ccn
      --                      AND  s01.budget_group = s02.budget_group
      --                      AND  s01.prod_date    = s02.prod_date
      --                         )
      --                  WHERE s02.ccn       = p_ccn
      --                  AND   s02.link_flg  = c_edit_target
      --                  AND   s01.function_ = c_jouon_function
      --               )
      --            UNION
      --               (
      --                 /** モジュール品 **/
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.function_
      --                       , s01.rtg_line_seq
      --                       , s01.item_type_seq
      --                       , s01.car_seq
      --                       , s01.rtg_line
      --                       --, s03.type_                     -- itemより
      --                       , s01.item_type
      --                       , s01.car
      --                       , s03.item                      -- itemより
      --                       , s03.revision                  -- itemより
      --                       , s01.act_qty01
      --                       , s01.act_qty02
      --                       , s01.act_qty03
      --                       , s01.user_num1 AS restraint
      --                       , c_module AS hinban_syubetu
      --                  FROM zv_c_u218d s01
      --                    INNER JOIN zv_c_u217d s02
      --                      ON ( s01.ccn          = s02.ccn
      --                      AND  s01.budget_group = s02.budget_group
      --                      AND  s01.prod_date    = s02.prod_date
      --                         )
      --                    INNER JOIN c_a120d r01   -- [区分明細マスタ]
      --                      ON ( r01.ccn          = s01.ccn
      --                      AND  r01.div_no       = c_type_div_no1    -- 区分名：品種記号
      --                      AND  r01.div_dtl_no   = s01.item_type
      --                         )
      --                    INNER JOIN                                -- 消費用の品種記号からモジュール品番を取得
      --                      ( SELECT
      --                            item.item
      --                          , item.revision
      --                          , item.type_
      --                        FROM
      --                          item
      --                          INNER JOIN c_a105d  a105d
      --                             ON  a105d.ccn      = p_ccn       -- 会社コード
      --                             AND a105d.item     = item.item        -- 品目
      --                             AND a105d.revision = item.revision    -- 版数
      --                        WHERE
      --                             SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
      --                                                                     FROM c_x107d
      --                                                                    WHERE ccn           = p_ccn
      --                                                                      AND mas_loc       = c_mas_loc_all
      --                                                                      AND code_key1     = c_codekey1_zone_b
      --                                                                 ) -- Ｂゾーンの品目
      --                         AND item.type_ <> c_glovia_null_string
      --                      ) s03
      --                      ON
      --                        s03.type_ = r01.free_alpha1
      --                  WHERE s02.ccn       = p_ccn
      --                  AND   s02.link_flg  = c_edit_target
      --               )
      --            UNION
      --               (
      --                  /** エージングと判定のモジュール品(エージング・判定に完成実績がなくても作成する） **/
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.function_
      --                       , s01.rtg_line_seq
      --                       , s01.item_type_seq
      --                       , s01.car_seq
      --                       , s01.rtg_line
      --                       , s01.item_type
      --                       , s01.car
      --                       , s03.item                      -- itemより
      --                       , s03.revision                  -- itemより
      --                       , NVL( s04.act_qty01, 0) AS act_qty01
      --                       , NVL( s04.act_qty02, 0) AS act_qty02
      --                       , NVL( s04.act_qty03, 0) AS act_qty03
      --                       , s01.restraint
      --                       , c_module AS hinban_syubetu
      --                  FROM 
      --                    ( SELECT a.ccn
      --                           , a.budget_group
      --                           , a.prod_date
      --                           , CASE WHEN a.function_ = c_kobaruto_function    -- コバルトの実績分エージングのレコードを作成し、エージングの実績分判定のレコードを作成する
      --                               THEN c_agng_function
      --                               ELSE c_hantei_function
      --                             END AS function_
      --                           , a.rtg_line_seq
      --                           , a.item_type_seq
      --                           , a.car_seq
      --                           , a.rtg_line
      --                           , a.item_type
      --                           , a.car
      --                           , a.user_num1 AS restraint
      --                      FROM zv_c_u218d a
      --                        INNER JOIN zv_c_u217d b
      --                          ON ( a.ccn          = b.ccn
      --                          AND  a.budget_group = b.budget_group
      --                          AND  a.prod_date    = b.prod_date
      --                             )
      --                      WHERE b.ccn       = p_ccn
      --                      AND   b.link_flg  = c_edit_target
      --                      AND   a.function_ IN ( c_kobaruto_function, c_agng_function)
      --                    ) s01
      --                    LEFT OUTER JOIN zv_c_u218d s04
      --                      ON ( s01.ccn           = s04.ccn
      --                      AND  s01.budget_group  = s04.budget_group
      --                      AND  s01.prod_date     = s04.prod_date
      --                      AND  s01.function_     = s04.function_
      --                      AND  s01.rtg_line_seq  = s04.rtg_line_seq
      --                      AND  s01.item_type_seq = s04.item_type_seq
      --                      AND  s01.car_seq       = s04.car_seq
      --                         )
      --                    INNER JOIN c_a120d r01   -- [区分明細マスタ]
      --                      ON ( r01.ccn          = s01.ccn
      --                      AND  r01.div_no       = c_type_div_no1    -- 区分名：品種記号
      --                      AND  r01.div_dtl_no   = s01.item_type
      --                         )
      --                    INNER JOIN                                -- 消費用の品種記号からモジュール品番を取得
      --                      ( SELECT
      --                            item.item
      --                          , item.revision
      --                          , item.type_
      --                        FROM
      --                          item
      --                          INNER JOIN c_a105d  a105d
      --                             ON  a105d.ccn      = p_ccn       -- 会社コード
      --                             AND a105d.item     = item.item        -- 品目
      --                             AND a105d.revision = item.revision    -- 版数
      --                        WHERE
      --                             SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
      --                                                                     FROM c_x107d
      --                                                                    WHERE ccn           = p_ccn
      --                                                                      AND mas_loc       = c_mas_loc_all
      --                                                                      AND code_key1     = c_codekey1_zone_b
      --                                                                 ) -- Ｂゾーンの品目
      --                         AND item.type_ <> c_glovia_null_string
      --                      ) s03
      --                      ON
      --                        s03.type_ = r01.free_alpha1
      --                )
      --            UNION
      --                -- ２番目に設定されている車種のレコード作成（スタック品）
      --                (
      --                   SELECT  u217_second_car.ccn
      --                         , u217_second_car.budget_group
      --                         , u217_second_car.prod_date
      --                         , c_jouon_function                        AS function_      -- 工程コード（常温固定）
      --                         , 0 AS rtg_line_seq
      --                         , u217_second_car.item_type_seq
      --                         /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --                         --, 1 AS car_seq
      --                         , 2 AS car_seq
      --                         /* 2015-02-16  FW)YONEYAMA  update-end  V1.003 */
      --                         , u217_second_car.rtg_line                 AS rtg_line       -- ライン（常温のライン「*」固定）
      --                         , u217_second_car.item_type
      --                         , u217_second_car.car
      --                         , u217_second_car.item
      --                         , u217_second_car.revision
      --                         , NVL( s03.act_qty01, 0) AS act_qty01
      --                         , NVL( s03.act_qty02, 0) AS act_qty02
      --                         , NVL( s03.act_qty03, 0) AS act_qty03
      --                         , u217_second_car.restraint
      --                         , c_stack AS hinban_syubetu
      --                  FROM 
      --                    (
      --                       /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --                       --       SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       
      --                       ------ 2番目に記入されている車種を1番目に記入された車種とする(1番目は端数管理で使用） ------
      --                              SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, c_stock_line AS rtg_line, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
      --                    ) u217_second_car
      --                    INNER JOIN      -- 作業日報完成実績情報（充放電）または作業日報入出庫情報（充放電）に実績として登録されている品種タイプで絞込み
      --                      ( SELECT
      --                            ccn
      --                          , budget_group
      --                          , prod_date
      --                          , item_type
      --                        FROM
      --                          ( SELECT DISTINCT
      --                                u218d.ccn
      --                              , u218d.budget_group
      --                              , u218d.prod_date
      --                              , u218d.item_type
      --                            FROM
      --                              c_u218d  u218d
      --                              INNER JOIN
      --                              (        SELECT  ccn, budget_group, prod_date, item_type01 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type02 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type03 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type04 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type05 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type06 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type07 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type08 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type09 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type10 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                              ) u217d 
      --                              ON
      --                                    u217d.ccn          = u218d.ccn
      --                                AND u217d.budget_group = u218d.budget_group
      --                                AND u217d.prod_date    = u218d.prod_date
      --                                AND u217d.item_type    = u218d.item_type
      --                          )
      --                          
      --                          UNION
      --                          
      --                          ( SELECT DISTINCT
      --                                u219d.ccn
      --                              , u219d.budget_group
      --                              , u219d.prod_date
      --                              , u219d.item_type
      --                            FROM
      --                              c_u219d  u219d
      --                              INNER JOIN
      --                              (        SELECT  ccn, budget_group, prod_date, item_type01 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type02 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type03 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type04 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type05 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type06 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type07 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type08 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type09 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                UNION  SELECT  ccn, budget_group, prod_date, item_type10 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                              ) u217d 
      --                              ON
      --                                    u217d.ccn          = u219d.ccn
      --                                AND u217d.budget_group = u219d.budget_group
      --                                AND u217d.prod_date    = u219d.prod_date
      --                                AND u217d.item_type    = u219d.item_type
      --                          )
      --                       ) exists_type
      --                       ON
      --                             exists_type.ccn          = u217_second_car.ccn
      --                         AND exists_type.budget_group = u217_second_car.budget_group
      --                         AND exists_type.prod_date    = u217_second_car.prod_date
      --                         AND exists_type.item_type    = u217_second_car.item_type
      --                    LEFT OUTER JOIN zv_c_u218d s03       -- 作業日報完成実績情報（充放電）
      --                      ON 
      --                          s03.ccn          = u217_second_car.ccn
      --                     AND  s03.budget_group = u217_second_car.budget_group
      --                     AND  s03.prod_date    = u217_second_car.prod_date
      --                     AND  s03.function_    = c_jouon_function
      --                     AND  s03.rtg_line     = u217_second_car.rtg_line
      --                     AND  s03.item_type    = u217_second_car.item_type
      --                     AND  s03.car          = u217_second_car.car
      --               )
      --            UNION
      --                -- ２番目に設定されている車種のレコード作成（モジュール品）
      --                (
      --                   SELECT DISTINCT
      --                           u217_second_car.ccn
      --                         , u217_second_car.budget_group
      --                         , u217_second_car.prod_date
      --                         , fnc.function_                 -- 工程コード
      --                         , CASE WHEN fnc.function_ = c_jouon_function
      --                             THEN 0
      --                             ELSE u217_second_car.rtg_line_seq
      --                           END  AS rtg_line_seq
      --                         , u217_second_car.item_type_seq
      --                         /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --                         --, 1 AS car_seq
      --                         , 2 AS car_seq
      --                         /* 2015-02-16  FW)YONEYAMA  update-end  V1.003 */
      --                         , CASE WHEN fnc.function_ = c_jouon_function
      --                             THEN c_stock_line
      --                             ELSE u217_second_car.rtg_line
      --                           END                                     AS rtg_line       -- ライン（工程が常温の場合は「*」を設定）
      --                         , u217_second_car.item_type
      --                         , u217_second_car.car
      --                         , s03.item                      -- itemより
      --                         , s03.revision                  -- itemより
      --                         , NVL( s04.act_qty01, 0) AS act_qty01
      --                         , NVL( s04.act_qty02, 0) AS act_qty02
      --                         , NVL( s04.act_qty03, 0) AS act_qty03
      --                         , u217_second_car.restraint
      --                         , c_module AS hinban_syubetu
      --                  FROM 
      --                    (
      --                       /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --                       --       SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       --UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car01 AS car, item01 AS item, revision01 AS revision, restraint01 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                    
      --                       ------ 作業日報ヘッダ（充放電）の２番目に設定された車種のレコードを取得（日報で登録されていなくても２番目に設定されている車種は必ず作成する）------
      --                       ------ ※２番目に設定された車種を１番目に記入された車種とする（１番目は端数管理用）
      --                              SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                       UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                    ) u217_second_car
      --                    INNER JOIN function fnc              -- Ｃ2.2で使用する工程コード
      --                      ON 
      --                         fnc.ccn        =   u217_second_car.ccn
      --                     AND fnc.function_ IN ( c_kobaruto_function, c_jouon_function, c_agng_function, c_hantei_function )
      --                    INNER JOIN   -- 作業日報完成実績情報（充放電）または作業日報入出庫情報（充放電）に実績として登録されている品種タイプで絞込み
      --                       ( SELECT
      --                             ccn
      --                           , budget_group
      --                           , prod_date
      --                           , item_type
      --                         FROM
      --                           ( SELECT DISTINCT
      --                                 u218d.ccn
      --                               , u218d.budget_group
      --                               , u218d.prod_date
      --                               , u218d.item_type
      --                             FROM
      --                               c_u218d  u218d
      --                               INNER JOIN
      --                                 (        SELECT  ccn, budget_group, prod_date, item_type01 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type02 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type03 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type04 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type05 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type06 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type07 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type08 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type09 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type10 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                 ) u217d 
      --                                 ON
      --                                       u217d.ccn          = u218d.ccn
      --                                   AND u217d.budget_group = u218d.budget_group
      --                                   AND u217d.prod_date    = u218d.prod_date
      --                                   AND u217d.item_type    = u218d.item_type
      --                           )
      --                           
      --                           UNION
      --                           
      --                           ( SELECT DISTINCT
      --                                 u219d.ccn
      --                               , u219d.budget_group
      --                               , u219d.prod_date
      --                               , u219d.item_type
      --                             FROM
      --                               c_u219d  u219d
      --                               INNER JOIN
      --                                 (        SELECT  ccn, budget_group, prod_date, item_type01 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type02 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type03 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type04 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type05 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type06 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type07 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type08 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type09 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                   UNION  SELECT  ccn, budget_group, prod_date, item_type10 AS item_type FROM zv_c_u217d WHERE ccn = p_ccn AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
      --                                 ) u217d 
      --                                 ON
      --                                       u217d.ccn          = u219d.ccn
      --                                   AND u217d.budget_group = u219d.budget_group
      --                                   AND u217d.prod_date    = u219d.prod_date
      --                                   AND u217d.item_type    = u219d.item_type
      --                                )
      --                       ) exists_type
      --                       ON
      --                             exists_type.ccn          = u217_second_car.ccn
      --                         AND exists_type.budget_group = u217_second_car.budget_group
      --                         AND exists_type.prod_date    = u217_second_car.prod_date
      --                         AND exists_type.item_type    = u217_second_car.item_type
      --                    INNER JOIN c_a120d r01               -- [区分明細マスタ]
      --                      ON ( r01.ccn          = u217_second_car.ccn
      --                      AND  r01.div_no       = c_type_div_no1          -- 区分名：品種記号
      --                      AND  r01.div_dtl_no   = u217_second_car.item_type
      --                         )     
      --                    INNER JOIN                             -- 消費用の品種記号からモジュール品番を取得
      --                      ( SELECT
      --                            item.item
      --                          , item.revision
      --                          , item.type_
      --                        FROM
      --                          item
      --                          INNER JOIN c_a105d  a105d
      --                             ON  a105d.ccn      = p_ccn       -- 会社コード
      --                             AND a105d.item     = item.item        -- 品目
      --                             AND a105d.revision = item.revision    -- 版数
      --                        WHERE
      --                             SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
      --                                                                     FROM c_x107d
      --                                                                    WHERE ccn           = p_ccn
      --                                                                      AND mas_loc       = c_mas_loc_all
      --                                                                      AND code_key1     = c_codekey1_zone_b
      --                                                                 ) -- Ｂゾーンの品目
      --                         AND item.type_ <> c_glovia_null_string
      --                      ) s03
      --                      ON
      --                        s03.type_ = r01.free_alpha1
      --                    LEFT OUTER JOIN zv_c_u218d s04       -- 作業日報完成実績情報（充放電）
      --                      ON 
      --                          s04.ccn          = u217_second_car.ccn
      --                     AND  s04.budget_group = u217_second_car.budget_group
      --                     AND  s04.prod_date    = u217_second_car.prod_date
      --                     AND  s04.function_    = fnc.function_
      --                     AND  s04.rtg_line     = CASE WHEN fnc.function_ = c_jouon_function
      --                                               THEN c_stock_line
      --                                               ELSE u217_second_car.rtg_line
      --                                             END
      --                     AND  s04.item_type    = u217_second_car.item_type
      --                     AND  s04.car          = u217_second_car.car
      --              )
      --            )
      --      ) kansei_jisseki
      --      ON ( target_line.ccn          = kansei_jisseki.ccn
      --      AND  target_line.budget_group = kansei_jisseki.budget_group
      --      AND  target_line.prod_date    = kansei_jisseki.prod_date
      --      AND  (     target_line.rtg_line     = kansei_jisseki.rtg_line    -- 日報ヘッダのラインコードまたは常温のラインコード
      --              OR c_stock_line             = kansei_jisseki.rtg_line
      --           )
      --      )
      --    
      --    /* 2015-03-04  FW)YONEYAMA  del-start     V1.004 */
      --    -- コバルトの出庫指示 --
      --    --LEFT OUTER JOIN  zv_c_u236d  kobaruto_u236d
      --    --  ON (
      --    --        kobaruto_u236d.ccn               = kansei_jisseki.ccn              -- 会社コード
      --    --    AND kobaruto_u236d.ship_date         = kansei_jisseki.prod_date        -- 出庫日
      --    --    AND kobaruto_u236d.budget_group_from = kansei_jisseki.budget_group     -- 出庫元予算単位コード
      --    --    AND kobaruto_u236d.rtg_line_from     = kansei_jisseki.rtg_line         -- 出庫元ラインコード
      --    --    AND kobaruto_u236d.operation_from    = c_kobaruto_function             -- 出庫元工程コード
      --    --  )
      --    /* 2015-03-04  FW)YONEYAMA  del-end       V1.004 */
      --    
      --    -- 入出庫(コバルト・判定) --
      --    LEFT JOIN
      --      ( SELECT s01.ccn
      --             , s01.budget_group
      --             , s01.prod_date
      --             , s01.function_
      --             , s01.rtg_line
      --             , s01.item_type
      --             , SUM( NVL( s01.in_out_qty01, c_glovia_null_number))   AS in_out_qty01
      --             , SUM( NVL( s01.in_out_qty02, c_glovia_null_number))   AS in_out_qty02
      --             , SUM( NVL( s01.in_out_qty03, c_glovia_null_number))   AS in_out_qty03
      --             , SUM( NVL( s01.in_out_qty04, c_glovia_null_number))   AS in_out_qty04
      --             /* 2014-12-22  FW)YONEYAMA  add-start     V1.002 */
      --             , SUM( NVL( s01.in_out_qty10, c_glovia_null_number))   AS in_out_qty10
      --             /* 2014-12-22  FW)YONEYAMA  add-end       V1.002 */
      --             , SUM( NVL( s01.del_qty_per_um, c_glovia_null_number)) AS del_qty_per_um
      --             , SUM( NVL( s01.move_qty01, c_glovia_null_number))     AS move_qty01
      --             , SUM( NVL( s01.move_qty02, c_glovia_null_number))     AS move_qty02
      --             , SUM( NVL( s01.move_qty03, c_glovia_null_number))     AS move_qty03
      --             , SUM( NVL( s01.move_qty04, c_glovia_null_number))     AS move_qty04
      --        FROM zv_c_u219d s01
      --          INNER JOIN zv_c_u217d s02
      --            ON ( s01.ccn          = s02.ccn
      --            AND  s01.budget_group = s02.budget_group
      --            AND  s01.prod_date    = s02.prod_date
      --               )
      --        WHERE s02.ccn      = p_ccn
      --        AND   s02.link_flg = c_edit_target
      --        AND   s01.function_ IN ( c_kobaruto_function, c_hantei_function )
      --        GROUP BY s01.ccn
      --               , s01.budget_group
      --               , s01.prod_date
      --               , s01.function_
      --               , s01.rtg_line
      --               , s01.item_type
      --      ) kobaruto_hantei
      --      ON ( kansei_jisseki.ccn          = kobaruto_hantei.ccn
      --      AND  kansei_jisseki.budget_group = kobaruto_hantei.budget_group
      --      AND  kansei_jisseki.prod_date    = kobaruto_hantei.prod_date
      --      AND  kansei_jisseki.function_    = kobaruto_hantei.function_
      --      AND  kansei_jisseki.rtg_line     = kobaruto_hantei.rtg_line
      --      AND  kansei_jisseki.item_type    = kobaruto_hantei.item_type
      --         )
      --
      --    -- 入出庫(エージング・常温) --
      --    LEFT JOIN
      --      ( SELECT s01.ccn
      --             , s01.budget_group
      --             , s01.prod_date
      --             , s01.function_
      --             , s01.car_seq
      --             , s01.rtg_line
      --             , s01.item_type
--    --             , s01.in_out_qty01
      --             , s01.in_out_qty02
      --             , s01.in_out_qty03
      --             , s01.in_out_qty04
--    --             , s01.move_qty01
--    --             , s01.move_qty02
--    --             , s01.move_qty03
--    --             , s01.move_qty04
      --        FROM zv_c_u219d s01
      --          INNER JOIN zv_c_u217d s02
      --            ON ( s01.ccn          = s02.ccn
      --            AND  s01.budget_group = s02.budget_group
      --            AND  s01.prod_date    = s02.prod_date
      --               )
      --        WHERE s02.ccn      = p_ccn
      --        AND   s02.link_flg = c_edit_target
      --        AND   s01.function_ IN ( c_agng_function, c_jouon_function )
      --      ) agng_jouon
      --      ON ( kansei_jisseki.ccn          = agng_jouon.ccn
      --      AND  kansei_jisseki.budget_group = agng_jouon.budget_group
      --      AND  kansei_jisseki.prod_date    = agng_jouon.prod_date
      --      AND  kansei_jisseki.function_    = agng_jouon.function_
      --      AND  kansei_jisseki.rtg_line     = agng_jouon.rtg_line
      --      AND  kansei_jisseki.item_type    = agng_jouon.item_type
      --      AND  kansei_jisseki.car_seq      = agng_jouon.car_seq
      --         )
      --
      --    /* 2014-12-22  FW)YONEYAMA  del-start     V1.002 */
      --      /* コバルト不良と判定不良は、作業日報入出庫情報(充放電)の入出庫数10から取得に変更 */
      --    -- コバルト不良 --
      --    /*LEFT JOIN
      --      ( SELECT ccn
      --             , budget_group
      --             , prod_date
      --             , rtg_line
      --             , h_item_type
      --             , SUM( NVL( h_defect_qty, c_glovia_null_number)) AS h_defect_qty
      --        FROM (
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.h_item_type
      --                       , s01.h_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type01 AS h_item_type, h_defect_qty01 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type02 AS h_item_type, h_defect_qty02 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type03 AS h_item_type, h_defect_qty03 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type04 AS h_item_type, h_defect_qty04 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type05 AS h_item_type, h_defect_qty05 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type06 AS h_item_type, h_defect_qty06 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type07 AS h_item_type, h_defect_qty07 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type08 AS h_item_type, h_defect_qty08 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type09 AS h_item_type, h_defect_qty09 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, h_item_type10 AS h_item_type, h_defect_qty10 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --               ) 
      --
      --            UNION ALL
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.h_item_type
      --                       , s01.h_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type11 AS h_item_type, h_defect_qty11 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type12 AS h_item_type, h_defect_qty12 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type13 AS h_item_type, h_defect_qty13 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type14 AS h_item_type, h_defect_qty14 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type15 AS h_item_type, h_defect_qty15 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type16 AS h_item_type, h_defect_qty16 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type17 AS h_item_type, h_defect_qty17 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type18 AS h_item_type, h_defect_qty18 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type19 AS h_item_type, h_defect_qty19 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, h_item_type20 AS h_item_type, h_defect_qty20 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --                ) 
      --
      --            UNION ALL
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.h_item_type
      --                       , s01.h_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type21 AS h_item_type, h_defect_qty21 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type22 AS h_item_type, h_defect_qty22 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type23 AS h_item_type, h_defect_qty23 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type24 AS h_item_type, h_defect_qty24 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type25 AS h_item_type, h_defect_qty25 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type26 AS h_item_type, h_defect_qty26 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type27 AS h_item_type, h_defect_qty27 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type28 AS h_item_type, h_defect_qty28 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type29 AS h_item_type, h_defect_qty29 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, h_item_type30 AS h_item_type, h_defect_qty30 AS h_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --               ) 
      --             )
      --        GROUP BY ccn
      --               , budget_group
      --               , prod_date
      --               , rtg_line
      --               , h_item_type
      --      ) kobaruto_furyo
      --      ON ( kansei_jisseki.ccn          = kobaruto_furyo.ccn
      --      AND  kansei_jisseki.budget_group = kobaruto_furyo.budget_group
      --      AND  kansei_jisseki.prod_date    = kobaruto_furyo.prod_date
      --      AND  kansei_jisseki.rtg_line     = kobaruto_furyo.rtg_line
      --      AND  kansei_jisseki.item_type    = kobaruto_furyo.h_item_type
      --         )
      --
      --    -- 判定不良 --
      --    LEFT JOIN
      --      ( SELECT ccn
      --             , budget_group
      --             , prod_date
      --             , rtg_line
      --             , jf_item_type
      --             , SUM( NVL( jf_defect_qty , c_glovia_null_number) ) AS jf_defect_qty
      --        FROM (
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.jf_item_type
      --                       , s01.jf_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type01 AS jf_item_type, jf_defect_qty01 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type02 AS jf_item_type, jf_defect_qty02 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type03 AS jf_item_type, jf_defect_qty03 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type04 AS jf_item_type, jf_defect_qty04 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type05 AS jf_item_type, jf_defect_qty05 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type06 AS jf_item_type, jf_defect_qty06 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type07 AS jf_item_type, jf_defect_qty07 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type08 AS jf_item_type, jf_defect_qty08 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type09 AS jf_item_type, jf_defect_qty09 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line1 AS rtg_line, jf_item_type10 AS jf_item_type, jf_defect_qty10 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --               ) 
      --
      --            UNION ALL
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.jf_item_type
      --                       , s01.jf_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type11 AS jf_item_type, jf_defect_qty11 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type12 AS jf_item_type, jf_defect_qty12 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type13 AS jf_item_type, jf_defect_qty13 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type14 AS jf_item_type, jf_defect_qty14 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type15 AS jf_item_type, jf_defect_qty15 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type16 AS jf_item_type, jf_defect_qty16 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type17 AS jf_item_type, jf_defect_qty17 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type18 AS jf_item_type, jf_defect_qty18 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type19 AS jf_item_type, jf_defect_qty19 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line2 AS rtg_line, jf_item_type20 AS jf_item_type, jf_defect_qty20 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --                ) 
      --
      --            UNION ALL
      --               (
      --                  SELECT s01.ccn
      --                       , s01.budget_group
      --                       , s01.prod_date
      --                       , s01.rtg_line
      --                       , s01.jf_item_type
      --                       , s01.jf_defect_qty
      --                  FROM (
      --                                   SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type21 AS jf_item_type, jf_defect_qty21 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type22 AS jf_item_type, jf_defect_qty22 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type23 AS jf_item_type, jf_defect_qty23 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type24 AS jf_item_type, jf_defect_qty24 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type25 AS jf_item_type, jf_defect_qty25 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type26 AS jf_item_type, jf_defect_qty26 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type27 AS jf_item_type, jf_defect_qty27 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type28 AS jf_item_type, jf_defect_qty28 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type29 AS jf_item_type, jf_defect_qty29 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                         UNION ALL SELECT ccn, budget_group, prod_date, rtg_line3 AS rtg_line, jf_item_type30 AS jf_item_type, jf_defect_qty30 AS jf_defect_qty FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --                       ) s01
      --               ) 
      --             )
      --        GROUP BY ccn
      --               , budget_group
      --               , prod_date
      --               , rtg_line
      --               , jf_item_type
      --      ) hantei_furyo
      --      ON ( kansei_jisseki.ccn          = hantei_furyo.ccn
      --      AND  kansei_jisseki.budget_group = hantei_furyo.budget_group
      --      AND  kansei_jisseki.prod_date    = hantei_furyo.prod_date
      --      AND  kansei_jisseki.rtg_line     = hantei_furyo.rtg_line
      --      AND  kansei_jisseki.item_type    = hantei_furyo.jf_item_type
      --         )*/
      --    /* 2014-12-22  FW)YONEYAMA  del-end       V1.002 */
      --
      --    -- ２番目に設定されている車種 --
      --    LEFT JOIN
      --      (
      --        SELECT s01.ccn
      --             , s01.budget_group
      --             , s01.prod_date
      --             , s01.second_car
      --        FROM (
      --               SELECT ccn
      --                    , budget_group
      --                    , prod_date
      --                    /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --                    --, car01 AS first_car
      --                    , car02 AS second_car
      --                    /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
      --                 FROM zv_c_u217d 
      --                WHERE ccn = p_ccn 
      --                  AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car02 AS car, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car03 AS car, restraint03 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car04 AS car, restraint04 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car05 AS car, restraint05 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car06 AS car, restraint06 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car07 AS car, restraint07 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car08 AS car, restraint08 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car09 AS car, restraint09 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car10 AS car, restraint10 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car11 AS car, restraint11 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car12 AS car, restraint12 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car13 AS car, restraint13 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car14 AS car, restraint14 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car15 AS car, restraint15 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car16 AS car, restraint16 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car17 AS car, restraint17 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car18 AS car, restraint18 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car19 AS car, restraint19 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car20 AS car, restraint20 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car21 AS car, restraint21 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car22 AS car, restraint22 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car23 AS car, restraint23 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car24 AS car, restraint24 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --               --UNION  SELECT ccn, budget_group, prod_date, car01 AS first_car, car25 AS car, restraint25 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn AND link_flg = c_edit_target
      --             ) s01
      --      --) kousokusuu
      --      --ON ( kansei_jisseki.ccn          = kousokusuu.ccn
      --      --AND  kansei_jisseki.budget_group = kousokusuu.budget_group
      --      --AND  kansei_jisseki.prod_date    = kousokusuu.prod_date
      --      --AND  kansei_jisseki.car          = kousokusuu.car
      --      ) second_car
      --      ON ( kansei_jisseki.ccn          = second_car.ccn
      --      AND  kansei_jisseki.budget_group = second_car.budget_group
      --      AND  kansei_jisseki.prod_date    = second_car.prod_date
      --         )
      --
      --    -- コバルト工程取出数 --
      --    LEFT JOIN
      --      zv_c_u218d kobaruto_toridashi
      --      ON ( kansei_jisseki.ccn           = kobaruto_toridashi.ccn
      --      AND  kansei_jisseki.budget_group  = kobaruto_toridashi.budget_group
      --      AND  kansei_jisseki.prod_date     = kobaruto_toridashi.prod_date
      --      AND  kansei_jisseki.rtg_line      = kobaruto_toridashi.rtg_line
      --      AND  kansei_jisseki.item_type     = kobaruto_toridashi.item_type
      --      AND  kansei_jisseki.car_seq       = kobaruto_toridashi.car_seq
      --      AND  kobaruto_toridashi.function_ = c_kobaruto_function
      --         )
      --
      --    -- エージング工程取出数 --
      --    LEFT JOIN
      --      zv_c_u218d agng_toridashi
      --      ON ( kansei_jisseki.ccn           = agng_toridashi.ccn
      --      AND  kansei_jisseki.budget_group  = agng_toridashi.budget_group
      --      AND  kansei_jisseki.prod_date     = agng_toridashi.prod_date
      --      AND  kansei_jisseki.rtg_line      = agng_toridashi.rtg_line
      --      AND  kansei_jisseki.item_type     = agng_toridashi.item_type
      --      AND  kansei_jisseki.car_seq       = agng_toridashi.car_seq
      --      AND  agng_toridashi.function_     = c_agng_function
      --         )
      --
      --    -- 仮拘束マスタ --
      --    LEFT JOIN
      --      c_e107d karikousoku_107d
      --      ON ( karikousoku_107d.ccn             = kansei_jisseki.ccn
      --      AND  karikousoku_107d.car             = kansei_jisseki.car           -- 車種
      --      AND  karikousoku_107d.user_num1       = kansei_jisseki.restraint     -- 拘束数
      --      /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --      --AND  karikousoku_107d.bind_kind      IN ( c_bind_kbn_no1 , c_bind_kbn_no2 )
      --      AND  karikousoku_107d.bind_kind      IN ( c_bind_kbn_no0, c_bind_kbn_no1 , c_bind_kbn_no2 )    -- 拘束区分
      --      /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
      --         )
      --  WHERE
      --    NOT EXISTS            -- スタック品番かつ仮拘束車種は省く
      --      (  SELECT * 
      --         FROM   c_e107d    -- [仮拘束車種マスタ]
      --         WHERE  c_e107d.ccn             = kansei_jisseki.ccn
      --         AND    c_e107d.car             = kansei_jisseki.car
      --         AND    c_e107d.user_num1       = kansei_jisseki.restraint
      --         /* 2015-02-16  FW)YONEYAMA  update-start  V1.003 */
      --         --AND    c_e107d.bind_kind      IN ( c_bind_kbn_no1 , c_bind_kbn_no2 )    -- 拘束区分
      --         AND  karikousoku_107d.bind_kind      IN ( c_bind_kbn_no0, c_bind_kbn_no1 , c_bind_kbn_no2 )    -- 拘束区分
      --         /* 2015-02-16  FW)YONEYAMA  update-end    V1.003 */
      --         AND    kansei_jisseki.hinban_syubetu = c_stack
      --      )
      --  GROUP BY kansei_jisseki.ccn
      --         , kansei_jisseki.budget_group
      --         , kansei_jisseki.prod_date
      --         , kansei_jisseki.function_
      --         , kansei_jisseki.rtg_line
      --         , kansei_jisseki.item
      --         , kansei_jisseki.revision
      --         , kansei_jisseki.car
      --         , kansei_jisseki.item_type
      --         , kansei_jisseki.hinban_syubetu
      --         --, kousokusuu.restraint
      --         , kansei_jisseki.restraint
      --         , CASE WHEN kansei_jisseki.function_ = c_jouon_function 
      --             THEN  NULL 
      --             ELSE  no_target_line.out_line 
      --           END
      --         /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
      --         --/* 2015-03-04  FW)YONEYAMA  add-start     V1.004 */
      --         --, CASE WHEN kansei_jisseki.function_ = c_jouon_function
      --         --    THEN  NULL 
      --         --    ELSE  kobaruto_only_line.line 
      --         --  END 
      --         --/* 2015-03-04  FW)YONEYAMA  add-end       V1.004 */
      --         , target_line.line_flg
      --         /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
      --         , kansei_jisseki.act_qty01
      --         , kansei_jisseki.act_qty02
      --         , kansei_jisseki.act_qty03
      --         /* 2014-12-22  FW)YONEYAMA  del-start     V1.002 */
      --         --, kobaruto_furyo.h_defect_qty
      --         --, hantei_furyo.jf_defect_qty
      --         /* 2014-12-22  FW)YONEYAMA  del-end       V1.002 */
      --         , kobaruto_hantei.in_out_qty01
      --         , kobaruto_hantei.in_out_qty02
      --         , kobaruto_hantei.in_out_qty03
      --         , kobaruto_hantei.in_out_qty04
      --         /* 2014-12-22  FW)YONEYAMA  add-start     V1.002 */
      --         , kobaruto_hantei.in_out_qty10
      --         /* 2014-12-22  FW)YONEYAMA  add-end       V1.002 */
      --         , kobaruto_hantei.del_qty_per_um
      --         , kobaruto_hantei.move_qty01
      --         , kobaruto_hantei.move_qty02
      --         , kobaruto_hantei.move_qty03
      --         , kobaruto_hantei.move_qty04
      --         , agng_jouon.in_out_qty02
      --         , agng_jouon.in_out_qty03
      --         , agng_jouon.in_out_qty04
      --         , kobaruto_toridashi.act_qty01
      --         , agng_toridashi.act_qty01
      --         --, kousokusuu.first_car
      --         , second_car.second_car
      --         , karikousoku_107d.car
      ( SELECT
            output_item.ccn                                                                            -- 会社コード
          , output_item.budget_group                                                                   -- 予算単位コード
          , output_item.prod_date                                                                      -- 生産日
          , output_item.function_                                                                      -- 工程コード
          , output_item.rtg_line                                                                       -- ラインコード
          , output_item.item                                                                           -- 品目
          , output_item.revision                                                                       -- 版数
          , output_item.car                                                                            -- 車種コード
          , output_item.item_type                                                                      -- 品目種別
          , output_item.hinban_syubetu                                                                 -- 品番種別
          , output_item.restraint                                                                      -- 拘束数
          , CASE WHEN output_item.function_ = c_jouon_function
              THEN  NULL 
              ELSE  no_target_line.out_line 
            END                                                 AS out_line                            -- 出庫対象外ライン
          , target_line.line_flg                                                                       -- ラインフラグ
          , NVL( kansei_jisseki.act_qty01, 0)                   AS act_qty01                           -- 実績数量01
          , NVL( kansei_jisseki.act_qty02, 0)                   AS act_qty02                           -- 実績数量02
          , NVL( kansei_jisseki.act_qty03, 0)                   AS act_qty03                           -- 実績数量03
          , NVL( kobaruto_hantei.in_out_qty01, 0)               AS kobaruto_hantei_in_out_qty01        -- 入出庫数01(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty02, 0)               AS kobaruto_hantei_in_out_qty02        -- 入出庫数02(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty03, 0)               AS kobaruto_hantei_in_out_qty03        -- 入出庫数03(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty04, 0)               AS kobaruto_hantei_in_out_qty04        -- 入出庫数04(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty07, 0)               AS kobaruto_hantei_in_out_qty07        -- 入出庫数07(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty10, 0)               AS kobaruto_hantei_in_out_qty10        -- 入出庫数10(コバルト・判定)
          , NVL( kobaruto_hantei.in_out_qty11, 0)               AS kobaruto_hantei_in_out_qty11        -- 入出庫数11(コバルト・判定)-- 2016-07-08  FW)AGATA  add V1.011
          , NVL( kobaruto_hantei.in_out_qty12, 0)               AS kobaruto_hantei_in_out_qty12        -- 入出庫数12(コバルト・判定)-- 2016-07-08  FW)AGATA  add V1.011
          , NVL( kobaruto_hantei.in_out_qty13, 0)               AS kobaruto_hantei_in_out_qty13        -- 入出庫数13(コバルト・判定)-- 2016-07-08  FW)AGATA  add V1.011
          , NVL( kobaruto_hantei.del_qty_per_um, 0)             AS kobaruto_hantei_del_qty_per_um      -- 単位当り引渡し数量(コバルト・判定)
          , NVL( kobaruto_hantei.move_qty01, 0)                 AS kobaruto_hantei_move_qty01          -- ライン間移動数量01(コバルト・判定)
          , NVL( kobaruto_hantei.move_qty02, 0)                 AS kobaruto_hantei_move_qty02          -- ライン間移動数量02(コバルト・判定)
          , NVL( kobaruto_hantei.move_qty03, 0)                 AS kobaruto_hantei_move_qty03          -- ライン間移動数量03(コバルト・判定)
          , NVL( kobaruto_hantei.move_qty04, 0)                 AS kobaruto_hantei_move_qty04          -- ライン間移動数量04(コバルト・判定)
          , NVL( agng_jouon.in_out_qty02, 0)                    AS agng_jouon_in_out_qty02             -- 入出庫数02(エージング・常温)
          , NVL( agng_jouon.in_out_qty03, 0)                    AS agng_jouon_in_out_qty03             -- 入出庫数03(エージング・常温)
          , NVL( agng_jouon.in_out_qty04, 0)                    AS agng_jouon_in_out_qty04             -- 入出庫数04(エージング・常温)
          , NVL( agng_jouon.in_out_qty07, 0)                    AS agng_jouon_in_out_qty07             -- 入出庫数07(エージング・常温)
          , second_car.second_car                                                                      -- ２番目に設定されている車種
          , NVL( karikousoku_107d.car, c_glovia_null_string)    AS karikousoku_car                     -- 仮拘束車種
          /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
          , target_line.tact                                                                           -- タクト
          /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
        FROM
          -- 対象ライン --
          ( SELECT s01.ccn
                 , s01.budget_group
                 , s01.prod_date
                 , s01.rtg_line
                 , s01.line_flg
                 , s01.mas_loc
                 /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
                 , s01.tact           -- 設備能力
                 /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
              FROM (
                               /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                               --SELECT a.ccn, a.budget_group, a.prod_date, a.rtg_line1 AS rtg_line, SUBSTR(a.user_alpha1, 1, 1) AS line_flg, x113d_1.mas_loc
                               SELECT a.ccn, a.budget_group, a.prod_date, a.rtg_line1 AS rtg_line, SUBSTR(a.user_alpha1, 1, 1) AS line_flg, x113d_1.mas_loc, a.tact1 AS tact
                               /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d a
                                      INNER JOIN  c_x113d  x113d_1
                                        ON  a.ccn          = x113d_1.ccn
                                        AND a.budget_group = x113d_1.budget_group
                                 WHERE a.ccn = p_ccn AND NVL(a.rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND a.link_flg = c_edit_target
                     /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                     --UNION ALL SELECT b.ccn, b.budget_group, b.prod_date, b.rtg_line2 AS rtg_line, SUBSTR(b.user_alpha1, 1, 1) AS line_flg, x113d_2.mas_loc
                     UNION ALL SELECT b.ccn, b.budget_group, b.prod_date, b.rtg_line2 AS rtg_line, SUBSTR(b.user_alpha1, 1, 1) AS line_flg, x113d_2.mas_loc, b.tact2 AS tact
                     /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d b
                                      INNER JOIN  c_x113d  x113d_2
                                        ON  b.ccn          = x113d_2.ccn
                                        AND b.budget_group = x113d_2.budget_group
                                WHERE b.ccn = p_ccn AND NVL(b.rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND b.link_flg = c_edit_target
                     /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                     --UNION ALL SELECT c.ccn, c.budget_group, c.prod_date, c.rtg_line3 AS rtg_line, SUBSTR(c.user_alpha1, 1, 1) AS line_flg, x113d_3.mas_loc
                     UNION ALL SELECT c.ccn, c.budget_group, c.prod_date, c.rtg_line3 AS rtg_line, SUBSTR(c.user_alpha1, 1, 1) AS line_flg, x113d_3.mas_loc, c.tact3 AS tact
                     /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d c
                                      INNER JOIN  c_x113d  x113d_3
                                        ON  c.ccn          = x113d_3.ccn
                                        AND c.budget_group = x113d_3.budget_group
                                WHERE c.ccn = p_ccn AND NVL(c.rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND c.link_flg = c_edit_target
                     /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                     --UNION ALL SELECT d.ccn, d.budget_group, d.prod_date, d.rtg_line4 AS rtg_line, SUBSTR(d.user_alpha1, 1, 1) AS line_flg , x113d_4.mas_loc
                     UNION ALL SELECT d.ccn, d.budget_group, d.prod_date, d.rtg_line4 AS rtg_line, SUBSTR(d.user_alpha1, 1, 1) AS line_flg , x113d_4.mas_loc, d.tact4 AS tact
                     /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d d
                                      INNER JOIN  c_x113d  x113d_4
                                        ON  d.ccn          = x113d_4.ccn
                                        AND d.budget_group = x113d_4.budget_group
                                WHERE d.ccn = p_ccn AND NVL(d.rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND d.link_flg = c_edit_target
                     /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                     --UNION ALL SELECT e.ccn, e.budget_group, e.prod_date, e.rtg_line5 AS rtg_line, SUBSTR(e.user_alpha1, 1, 1) AS line_flg, x113d_5.mas_loc
                     UNION ALL SELECT e.ccn, e.budget_group, e.prod_date, e.rtg_line5 AS rtg_line, SUBSTR(e.user_alpha1, 1, 1) AS line_flg, x113d_5.mas_loc, e.tact5 AS tact
                     /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d e
                                      INNER JOIN  c_x113d  x113d_5
                                        ON  e.ccn          = x113d_5.ccn
                                        AND e.budget_group = x113d_5.budget_group
                                WHERE e.ccn = p_ccn AND NVL(e.rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND e.link_flg = c_edit_target
                     /* 2015-08-21  FW)YONEYAMA  update-start  V1.007 */
                     --UNION ALL SELECT f.ccn, f.budget_group, f.prod_date, c_stock_line AS rtg_line, SUBSTR(f.user_alpha1, 1, 1) AS line_flg , x113d_6.mas_loc
                     UNION ALL SELECT f.ccn, f.budget_group, f.prod_date, c_stock_line AS rtg_line, SUBSTR(f.user_alpha1, 1, 1) AS line_flg , x113d_6.mas_loc, 0 AS tact
                     /* 2015-08-21  FW)YONEYAMA  update-end    V1.007 */
                                 FROM zv_c_u217d f
                                      INNER JOIN  c_x113d  x113d_6
                                        ON  f.ccn          = x113d_6.ccn
                                        AND f.budget_group = x113d_6.budget_group
                                WHERE f.ccn = p_ccn AND f.link_flg = c_edit_target
                   ) s01
          ) target_line

          -- 対象外ライン --
          LEFT OUTER JOIN
            ( SELECT
                  r01.free_alpha1 AS ccn
                , r01.free_alpha3 AS mas_loc
                , r01.free_alpha4 AS out_line
              FROM
                c_a120d r01        -- [区分明細マスタ]
                INNER JOIN
                  c_x107d  r02
                  ON   r02.ccn       = r01.free_alpha1      -- 会社コード
                  AND  r02.code_key2 = r01.free_alpha2      -- ゾーンコード
                  AND  r02.mas_loc   = c_mas_loc_all        -- マスタロケーション
                  AND  r02.code_key1 = c_codekey1_zone_c    -- ゾーンコード取得のコードキー(Cゾーン)
              WHERE r01.ccn    = p_ccn
              AND   r01.div_no = c_budget_div_no2
            ) no_target_line
            ON   no_target_line.ccn      = target_line.ccn
            AND  no_target_line.mas_loc  = target_line.mas_loc
            AND  no_target_line.out_line = target_line.rtg_line

          -- 出力対象の品番(車種毎) --
          INNER JOIN
            ( SELECT DISTINCT
                  ccn                   -- 会社コード
                , budget_group          -- 予算単位コード
                , prod_date             -- 生産日
                , function_             -- 工程コード
                , rtg_line_seq          -- ラインコード順序
                , item_type_seq         -- 品目種別順序
                , car_seq               -- 車種順序
                , rtg_line              -- ラインコード
                , item_type             -- 品目種別
                , car                   -- 車種
                , restraint             -- 拘束数
                , item                  -- 品目
                , revision              -- 版数
                , hinban_syubetu        -- 品番の種類(モジュール品番 OR スタック品番)
              FROM
                (
                  (
                    /** 完成実績のレコード(スタック品番の取得) **/
                    SELECT
                        u01.ccn
                      , u01.budget_group
                      , u01.prod_date
                      , u01.function_
                      , u01.rtg_line_seq
                      , u01.item_type_seq
                      , u01.car_seq
                      , u01.rtg_line
                      , u01.item_type
                      , u01.car
                      , u01.user_num1 AS restraint
                      , u01.item
                      , u01.revision
                      , c_stack        AS hinban_syubetu
                    FROM
                      zv_c_u218d  u01     -- [作業日報完成実績情報(充放電)]
                      INNER JOIN zv_c_u217d  u02     -- [作業日報ヘッダ(充放電)]
                        ON   u01.ccn          = u02.ccn
                        AND  u01.budget_group = u02.budget_group
                        AND  u01.prod_date    = u02.prod_date
                    WHERE u02.ccn       = p_ccn
                      AND u02.link_flg  = c_edit_target
                      AND u01.function_ = c_jouon_function
                  )
                  
                  UNION ALL
                  
                  (
                    /** 完成実績のレコード(モジュール品番の取得) **/
                    SELECT
                        u03.ccn
                      , u03.budget_group
                      , u03.prod_date
                      , u03.function_
                      , u03.rtg_line_seq
                      , u03.item_type_seq
                      , u03.car_seq
                      , u03.rtg_line
                      , u03.item_type
                      , u03.car
                      , u03.user_num1 AS restraint
                      , ot01.item
                      , ot01.revision
                      , c_module      AS hinban_syubetu
                    FROM
                      zv_c_u218d  u03     -- [作業日報完成実績情報(充放電)]
                      INNER JOIN  zv_c_u217d  u04     -- [作業日報ヘッダ(充放電)]
                        ON   u04.ccn          = u03.ccn
                        AND  u04.budget_group = u03.budget_group
                        AND  u04.prod_date    = u03.prod_date
                      INNER JOIN  c_a120d  a01        -- [区分明細マスタ(実際に使用する品番の品種を取得]
                        ON   a01.ccn         = u03.ccn
                        AND  a01.div_no      = c_type_div_no1    -- 区分名：品種記号
                        AND  a01.div_dtl_no  = u03.item_type
                      INNER JOIN  c_a105d  a02        -- [外付品目マスタ(Bゾーンの品目を取得)]
                        ON   a02.ccn      = p_ccn 
                        AND  SUBSTR( a02.user_alpha1 , 1, 4) = ( SELECT code_key2
                                                                   FROM c_x107d
                                                                  WHERE ccn           = p_ccn
                                                                    AND mas_loc       = c_mas_loc_all
                                                                    AND code_key1     = c_codekey1_zone_b
                                                               )
                      INNER JOIN  item  ot01         -- [品目カタログ(品種記号からモジュール品番を取得)]
                        ON   ot01.item     = a02.item
                        AND  ot01.revision = a02.revision
                        AND  ot01.type_    = a01.free_alpha1   -- 品種タイプ
                    WHERE  u04.ccn      = p_ccn
                      AND  u04.link_flg = c_edit_target
                  )
                  
                  UNION ALL
                  
                  (
                    /** 入出庫情報のレコード(エージングと常温のモジュール品番)    ***
                    *** コバルトと判定は、車種毎のレコードではない為、取得しない  **/
                    SELECT
                        u05.ccn
                      , u05.budget_group
                      , u05.prod_date
                      , u05.function_
                      , u05.rtg_line_seq
                      , u05.item_type_seq
                      , u05.car_seq
                      , u05.rtg_line
                      , u05.item_type
                      , u05.user_alpha1 AS car
                      , u05.user_num1   AS restraint
                      , ot02.item
                      , ot02.revision
                      , c_module        AS hinban_syubetu
                    FROM
                      zv_c_u219d  u05     -- [作業日報入出庫情報(充放電)]
                      INNER JOIN  zv_c_u217d  u06     -- [作業日報ヘッダ(充放電)]
                        ON   u05.ccn          = u06.ccn
                        AND  u05.budget_group = u06.budget_group
                        AND  u05.prod_date    = u06.prod_date
                      INNER JOIN  c_a120d  a03        -- [区分明細マスタ(実際に使用する品番の品種を取得]
                        ON   a03.ccn          = u05.ccn
                        AND  a03.div_no       = c_type_div_no1    -- 区分名：品種記号
                        AND  a03.div_dtl_no   = u05.item_type
                      INNER JOIN  c_a105d  a04        -- [外付品目マスタ(Bゾーンの品目を取得)]
                        ON   a04.ccn = p_ccn
                        AND  SUBSTR( a04.user_alpha1 , 1, 4) = ( SELECT code_key2
                                                                   FROM c_x107d
                                                                  WHERE ccn           = p_ccn
                                                                    AND mas_loc       = c_mas_loc_all
                                                                    AND code_key1     = c_codekey1_zone_b
                                                               )
                      INNER JOIN  item  ot02         -- [品目カタログ(品種記号からモジュール品番を取得)]
                        ON   ot02.item     = a04.item
                        AND  ot02.revision = a04.revision
                        AND  ot02.type_    = a03.free_alpha1  -- 品種タイプ
                    WHERE  u06.ccn        = p_ccn
                      AND  u06.link_flg   = c_edit_target
                      AND  u05.function_ IN ( c_agng_function, c_jouon_function)
                  )
                  
                  UNION ALL
                  
                  (
                    /** 入出庫情報のレコード(常温のスタック品番)    **/
                    SELECT
                        u07.ccn
                      , u07.budget_group
                      , u07.prod_date
                      , u07.function_
                      , u07.rtg_line_seq
                      , u07.item_type_seq
                      , u07.car_seq
                      , u07.rtg_line
                      , u07.item_type
                      , u07.user_alpha1 AS car
                      , u07.user_num1   AS restraint
                      , u07.item
                      , u07.revision
                      , c_stack         AS hinban_syubetu
                    FROM
                      zv_c_u219d  u07     -- [作業日報入出庫情報(充放電)]
                      INNER JOIN  zv_c_u217d  u08     -- [作業日報ヘッダ(充放電)]
                        ON   u07.ccn          = u08.ccn
                        AND  u07.budget_group = u08.budget_group
                        AND  u07.prod_date    = u08.prod_date
                    
                    WHERE  u08.ccn        = p_ccn
                      AND  u08.link_flg   = c_edit_target
                      AND  u07.function_ IN ( c_jouon_function)
                  )
                  
                  UNION ALL
                  
                  (
                    /** ２番目に設定されている車種のレコード作成（スタック品番）**/
                    SELECT
                        second_car1.ccn
                      , second_car1.budget_group
                      , second_car1.prod_date
                      , c_jouon_function             AS function_      -- 工程コード（固定値）
                      , 0                            AS rtg_line_seq   -- ラインコード順序（固定値）
                      , second_car1.item_type_seq
                      , 2                            AS car_seq        -- 車種順序(固定値)
                      , c_stock_line                 AS rtg_line       -- ラインコード（固定値）
                      , second_car1.item_type
                      , second_car1.car
                      , second_car1.restraint
                      , second_car1.item
                      , second_car1.revision
                      , c_stack                      AS hinban_syubetu
                    FROM 
                      (
                        ------ 2番目に記入されている車種を取得(1番目は端数管理で使用する車種） ------
                                SELECT  ccn, budget_group, prod_date, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                      ) second_car1
                      INNER JOIN      -- 作業日報完成実績情報（充放電）または作業日報入出庫情報（充放電）に実績として登録されている品種タイプで絞込み
                        ( SELECT DISTINCT
                              ccn
                            , budget_group
                            , prod_date
                            , item_type
                          FROM
                            ( SELECT
                                  u07.ccn
                                , u07.budget_group
                                , u07.prod_date
                                , u07.item_type
                              FROM
                                zv_c_u218d  u07     -- [作業日報完成実績情報(充放電)]
                                INNER JOIN zv_c_u217d  u08     -- [作業日報ヘッダ(充放電)]
                                  ON   u08.ccn          = u07.ccn
                                  AND  u08.budget_group = u07.budget_group
                                  AND  u08.prod_date    = u07.prod_date
                              WHERE  u08.ccn = p_ccn 
                                AND  u08.link_flg = c_edit_target
                            )
                            
                            UNION ALL
                            
                            ( SELECT
                                  u09.ccn
                                , u09.budget_group
                                , u09.prod_date
                                , u09.item_type
                              FROM
                                zv_c_u219d  u09     -- [作業日報入出庫情報(充放電)]
                                INNER JOIN  zv_c_u217d  u10     -- [作業日報ヘッダ(充放電)]
                                  ON   u10.ccn          = u09.ccn
                                  AND  u10.budget_group = u09.budget_group
                                  AND  u10.prod_date    = u09.prod_date
                              WHERE  u10.ccn = p_ccn 
                                AND  u10.link_flg = c_edit_target
                            )
                         ) exists_type
                         ON
                               exists_type.ccn          = second_car1.ccn
                           AND exists_type.budget_group = second_car1.budget_group
                           AND exists_type.prod_date    = second_car1.prod_date
                           AND exists_type.item_type    = second_car1.item_type
                  )
                  
                  UNION ALL
                  
                  (
                    /** ２番目に設定されている車種のレコード作成（モジュール品番）**/
                    SELECT
                        second_car2.ccn
                      , second_car2.budget_group
                      , second_car2.prod_date
                      , fnc.function_
                      , CASE WHEN fnc.function_ = c_jouon_function
                          THEN 0
                          ELSE second_car2.rtg_line_seq
                        END                            AS rtg_line_seq
                      , second_car2.item_type_seq
                      , 2    AS car_seq
                      , CASE WHEN fnc.function_ = c_jouon_function
                          THEN c_stock_line
                          ELSE second_car2.rtg_line
                        END                            AS rtg_line
                      , second_car2.item_type
                      , second_car2.car
                      , second_car2.restraint
                      , ot03.item
                      , ot03.revision
                      , c_module                       AS hinban_syubetu
                    FROM
                      (
                        ------ 2番目に記入されている車種を取得(1番目は端数管理で使用する車種） ------
                                SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line1 AS rtg_line, 1 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line1, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line2 AS rtg_line, 2 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line2, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line3 AS rtg_line, 3 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line3, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line4 AS rtg_line, 4 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line4, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type01 AS item_type,  1 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type01, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type02 AS item_type,  2 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type02, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type03 AS item_type,  3 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type03, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type04 AS item_type,  4 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type04, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type05 AS item_type,  5 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type05, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type06 AS item_type,  6 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type06, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type07 AS item_type,  7 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type07, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type08 AS item_type,  8 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type08, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type09 AS item_type,  9 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type09, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                         UNION  SELECT  ccn, budget_group, prod_date, rtg_line5 AS rtg_line, 5 AS rtg_line_seq, item_type10 AS item_type, 10 AS item_type_seq, car02 AS car, item02 AS item, revision02 AS revision, restraint02 AS restraint FROM zv_c_u217d WHERE ccn = p_ccn  AND NVL( rtg_line5, c_glovia_null_string) <> c_glovia_null_string AND NVL( item_type10, c_glovia_null_string) <> c_glovia_null_string AND NVL( car02, c_glovia_null_string) <> c_glovia_null_string AND link_flg = c_edit_target
                      ) second_car2
                      INNER JOIN  function  fnc     -- [工程マスタ]
                        ON   fnc.ccn        =   second_car2.ccn
                        AND  fnc.function_ IN ( c_kobaruto_function, c_jouon_function, c_agng_function, c_hantei_function )
                      INNER JOIN      -- 作業日報完成実績情報（充放電）または作業日報入出庫情報（充放電）に実績として登録されている品種タイプで絞込み
                        ( SELECT DISTINCT
                              ccn
                            , budget_group
                            , prod_date
                            , item_type
                          FROM
                            ( SELECT
                                  u11.ccn
                                , u11.budget_group
                                , u11.prod_date
                                , u11.item_type
                              FROM
                                zv_c_u218d  u11     -- [作業日報完成実績情報(充放電)]
                                INNER JOIN  zv_c_u217d  u12     -- [作業日報ヘッダ(充放電)]
                                  ON   u12.ccn          = u11.ccn
                                  AND  u12.budget_group = u11.budget_group
                                  AND  u12.prod_date    = u11.prod_date
                              WHERE  u12.ccn = p_ccn 
                                AND  u12.link_flg = c_edit_target
                            )
                            
                            UNION ALL
                            
                            ( SELECT
                                  u12.ccn
                                , u12.budget_group
                                , u12.prod_date
                                , u12.item_type
                              FROM
                                zv_c_u219d  u12     -- [作業日報入出庫情報(充放電)]
                                INNER JOIN  zv_c_u217d  u13     -- [作業日報ヘッダ(充放電)]
                                  ON   u13.ccn          = u12.ccn
                                  AND  u13.budget_group = u12.budget_group
                                  AND  u13.prod_date    = u12.prod_date
                              WHERE  u13.ccn = p_ccn 
                                AND  u13.link_flg = c_edit_target
                            )
                        ) exists_type
                        ON   exists_type.ccn          = second_car2.ccn
                        AND  exists_type.budget_group = second_car2.budget_group
                        AND  exists_type.prod_date    = second_car2.prod_date
                        AND  exists_type.item_type    = second_car2.item_type
                      INNER JOIN  c_a120d  a05     -- [区分明細マスタ(実際に使用する品番の品種を取得]
                        ON   a05.ccn        = p_ccn
                        AND  a05.div_no     = c_type_div_no1          -- 区分名：品種記号
                        AND  a05.div_dtl_no = second_car2.item_type
                      INNER JOIN  c_a105d  a06     -- [外付品目マスタ(Bゾーンの品目を取得)]
                        ON   a06.ccn      = p_ccn
                        AND  SUBSTR( a06.user_alpha1 , 1, 4) = ( SELECT code_key2
                                                                   FROM c_x107d
                                                                  WHERE ccn           = p_ccn
                                                                    AND mas_loc       = c_mas_loc_all
                                                                    AND code_key1     = c_codekey1_zone_b
                                                               )
                      INNER JOIN  item  ot03       -- [品目カタログ(品種記号からモジュール品番を取得)]
                        ON   ot03.item      = a06.item
                        AND  ot03.revision  = a06.revision
                        AND  ot03.type_     = a05.free_alpha1  -- 品種タイプ
                  )
                )
            ) output_item
            ON   target_line.ccn          = output_item.ccn
            AND  target_line.budget_group = output_item.budget_group
            AND  target_line.prod_date    = output_item.prod_date
            AND  target_line.rtg_line     = output_item.rtg_line
          
          -- 完成実績 --
          LEFT OUTER JOIN  zv_c_u218d  kansei_jisseki       -- [作業日報完成実績情報（充放電）]
            ON   kansei_jisseki.ccn           = output_item.ccn
            AND  kansei_jisseki.budget_group  = output_item.budget_group
            AND  kansei_jisseki.prod_date     = output_item.prod_date
            AND  kansei_jisseki.function_     = output_item.function_
            AND  kansei_jisseki.rtg_line_seq  = output_item.rtg_line_seq
            AND  kansei_jisseki.item_type_seq = output_item.item_type_seq
            AND  kansei_jisseki.car_seq       = output_item.car_seq
          
          -- 作業日報入出庫情報(コバルト・判定) --
          LEFT OUTER JOIN
            ( SELECT
                  u219d_1.ccn
                , u219d_1.budget_group
                , u219d_1.prod_date
                , u219d_1.function_
                , u219d_1.rtg_line_seq
                , u219d_1.item_type_seq
                , u219d_1.rtg_line
                , u219d_1.item_type
                , SUM( NVL( u219d_1.in_out_qty01, 0))   AS in_out_qty01
                , SUM( NVL( u219d_1.in_out_qty02, 0))   AS in_out_qty02
                , SUM( NVL( u219d_1.in_out_qty03, 0))   AS in_out_qty03
                , SUM( NVL( u219d_1.in_out_qty04, 0))   AS in_out_qty04
                , SUM( NVL( u219d_1.in_out_qty07, 0))   AS in_out_qty07
                , SUM( NVL( u219d_1.in_out_qty10, 0))   AS in_out_qty10
                , SUM( NVL( u219d_1.in_out_qty11, 0))   AS in_out_qty11 -- 2016-07-08  FW)AGATA  add V1.011
                , SUM( NVL( u219d_1.in_out_qty12, 0))   AS in_out_qty12 -- 2016-07-08  FW)AGATA  add V1.011
                , SUM( NVL( u219d_1.in_out_qty13, 0))   AS in_out_qty13 -- 2016-07-08  FW)AGATA  add V1.011
                , SUM( NVL( u219d_1.del_qty_per_um, 0)) AS del_qty_per_um
                , SUM( NVL( u219d_1.move_qty01, 0))     AS move_qty01
                , SUM( NVL( u219d_1.move_qty02, 0))     AS move_qty02
                , SUM( NVL( u219d_1.move_qty03, 0))     AS move_qty03
                , SUM( NVL( u219d_1.move_qty04, 0))     AS move_qty04
              FROM 
                zv_c_u219d  u219d_1     -- [作業日報入出庫情報(充放電)]
                INNER JOIN  zv_c_u217d  u217d_1     -- [作業日報ヘッダ(充放電)]
                  ON   u217d_1.ccn          = u219d_1.ccn
                  AND  u217d_1.budget_group = u219d_1.budget_group
                  AND  u217d_1.prod_date    = u219d_1.prod_date
              WHERE  u217d_1.ccn        = p_ccn
                AND  u217d_1.link_flg   = c_edit_target
                AND  u219d_1.function_ IN ( c_kobaruto_function, c_hantei_function )
              GROUP BY
                  u219d_1.ccn
                , u219d_1.budget_group
                , u219d_1.prod_date
                , u219d_1.function_
                , u219d_1.rtg_line_seq
                , u219d_1.item_type_seq
                , u219d_1.rtg_line
                , u219d_1.item_type
            ) kobaruto_hantei
            ON   output_item.ccn           = kobaruto_hantei.ccn
            AND  output_item.budget_group  = kobaruto_hantei.budget_group
            AND  output_item.prod_date     = kobaruto_hantei.prod_date
            AND  output_item.function_     = kobaruto_hantei.function_
            AND  output_item.rtg_line_seq  = kobaruto_hantei.rtg_line_seq
            AND  output_item.item_type_seq = kobaruto_hantei.item_type_seq

          -- 作業日報入出庫情報(エージング・常温) --
          LEFT OUTER JOIN
            ( SELECT
                  u219d_2.ccn
                , u219d_2.budget_group
                , u219d_2.prod_date
                , u219d_2.function_
                , u219d_2.rtg_line_seq
                , u219d_2.item_type_seq
                , u219d_2.car_seq
                , u219d_2.rtg_line
                , u219d_2.item_type
                , u219d_2.in_out_qty02
                , u219d_2.in_out_qty03
                , u219d_2.in_out_qty04
                , u219d_2.in_out_qty07
              FROM
                zv_c_u219d  u219d_2     -- [作業日報入出庫情報(充放電)]
                INNER JOIN  zv_c_u217d  u217d_1     -- [作業日報ヘッダ(充放電)]
                  ON   u217d_1.ccn          = u219d_2.ccn
                  AND  u217d_1.budget_group = u219d_2.budget_group
                  AND  u217d_1.prod_date    = u219d_2.prod_date
              WHERE  u217d_1.ccn        = p_ccn
                AND  u217d_1.link_flg   = c_edit_target
                AND  u219d_2.function_ IN ( c_agng_function, c_jouon_function )
            ) agng_jouon
            ON   output_item.ccn           = agng_jouon.ccn
            AND  output_item.budget_group  = agng_jouon.budget_group
            AND  output_item.prod_date     = agng_jouon.prod_date
            AND  output_item.function_     = agng_jouon.function_
            AND  output_item.rtg_line_seq  = agng_jouon.rtg_line_seq
            AND  output_item.item_type_seq = agng_jouon.item_type_seq
            AND  output_item.car_seq       = agng_jouon.car_seq

          -- ２番目に設定されている車種 --
          LEFT OUTER JOIN
            ( SELECT
                  scond_car_work.ccn
                , scond_car_work.budget_group
                , scond_car_work.prod_date
                , scond_car_work.second_car
                , scond_car_work.second_restraint
              FROM
                ( SELECT
                      ccn
                    , budget_group
                    , prod_date
                    , car02       AS second_car
                    , restraint02 AS second_restraint
                  FROM
                    zv_c_u217d
                  WHERE  ccn = p_ccn
                    AND  link_flg = c_edit_target
                ) scond_car_work
            ) second_car
            ON   output_item.ccn          = second_car.ccn
            AND  output_item.budget_group = second_car.budget_group
            AND  output_item.prod_date    = second_car.prod_date
            AND  output_item.car          = second_car.second_car
            AND  output_item.restraint    = second_car.second_restraint

          -- 仮拘束マスタ --
          LEFT OUTER JOIN
            ( SELECT DISTINCT
                  ccn
                , car
                , user_num1
              FROM
                c_e107d  e107d
              WHERE
                 e107d.bind_kind IN ( c_bind_kbn_no0, c_bind_kbn_no1 , c_bind_kbn_no2 )    -- 拘束区分
            ) karikousoku_107d
            ON   karikousoku_107d.ccn        = output_item.ccn
            AND  karikousoku_107d.car        = output_item.car           -- 車種
            AND  karikousoku_107d.user_num1  = output_item.restraint     -- 拘束数

        WHERE
          NOT EXISTS            -- スタック品番かつ仮拘束車種は省く
          (  SELECT *  FROM   c_e107d    -- [仮拘束車種マスタ]
              WHERE  c_e107d.ccn             = output_item.ccn
                AND  c_e107d.car             = output_item.car
                AND  c_e107d.user_num1       = output_item.restraint
                AND  c_e107d.bind_kind      IN ( c_bind_kbn_no0, c_bind_kbn_no1 , c_bind_kbn_no2 )    -- 拘束区分
                AND  output_item.hinban_syubetu = c_stack
          )
      /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
      ) main
      ON (
             e225.ccn          = main.ccn
        AND  e225.budget_group = main.budget_group
        AND  e225.line         = main.rtg_line
        AND  e225.function_    = main.function_
        AND  e225.prod_date    = main.prod_date
        AND  e225.item         = main.item
        AND  e225.revision     = main.revision
        AND  e225.car          = main.car
        AND  e225.bind_qty     = main.restraint
        AND  e225.item_type    = main.item_type
     )
  WHEN MATCHED THEN
    UPDATE SET
        e225.good_qty          = CASE WHEN main.out_line IS NULL                                      -- 良品生産数
                                   THEN CASE main.function_
                                     WHEN c_kobaruto_function THEN
                                       --CASE
                                       --  WHEN main.car = main.min_car THEN
                                       --    NVL(main.act_qty01, 0) + NVL(main.kobaruto_hantei_del_qty_per_um, 0)
                                       --  ELSE
                                       --    NVL(main.act_qty01, 0)
                                       --END
                                       NVL( main.act_qty01, 0)
                                     WHEN c_jouon_function THEN
                                         CASE main.hinban_syubetu
                                           WHEN c_stack THEN
                                             --main.act_qty03
                                             --NVL(main.act_qty01, 0) + NVL(main.act_qty02, 0)
                                             NVL( main.act_qty03, 0)
                                           ELSE
                                             c_glovia_null_number
                                         END
                                     ELSE
                                       NVL( main.act_qty01, 0)
                                     END
                                   ELSE
                                     0     -- 出庫対象外ラインの良品生産数は0
                                 END
      /* 2016-07-08  FW)AGATA  add-start    V1.011 */
      , e225.quality_loss_qty  = CASE                                                                  -- 品質確認ロス数
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty11, 0)
                                   WHEN ( main.function_ = c_hantei_function )   AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty11, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.function_loss_qty = CASE                                                                  -- 工程ロス数
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty12, 0)
                                   WHEN ( main.function_ = c_hantei_function )   AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty12, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      /* 2016-07-08  FW)AGATA  add-end      V1.011 */
      , e225.loss_defect_qty   = CASE                                                                  -- 不良ロス数
                                   --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                   
                                     /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                                     --NVL(main.h_defect_qty, 0)
                                     --NVL( main.kobaruto_hantei_in_out_qty10, 0) -- 2016-07-08  FW)AGATA  del V1.011
                                     NVL( main.kobaruto_hantei_in_out_qty13, 0)   -- 2016-07-08  FW)AGATA  add V1.011
                                     /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                                   
                                   --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
                                   
                                     /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                                     --NVL(main.jf_defect_qty, 0)
                                     --NVL( main.kobaruto_hantei_in_out_qty10, 0) -- 2016-07-08  FW)AGATA  del V1.011
                                     NVL( main.kobaruto_hantei_in_out_qty13, 0)   -- 2016-07-08  FW)AGATA  add V1.011
                                     /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                                   
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.trans_receipt_qty = CASE                                                                  -- 振替入庫数
                                   --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty04, 0)
                                   --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty04, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.trans_issue_qty   = CASE                                                                  -- 振替出庫数
                                   WHEN main.function_ = c_jouon_function THEN
                                     CASE main.hinban_syubetu
                                       WHEN c_stack THEN
                                         NVL( main.agng_jouon_in_out_qty03, 0)
                                       ELSE
                                         CASE WHEN main.karikousoku_car = c_glovia_null_string
                                           THEN  c_glovia_null_number                                  -- 仮拘束車種以外
                                           ELSE  NVL( main.agng_jouon_in_out_qty03, 0) * main.restraint -- 仮拘束車種
                                         END
                                     END
                                   --WHEN ( main.function_  = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_  = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty03, 0)
                                   --WHEN ( main.function_  = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_  = c_hantei_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty03, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.acceptance_qty    = CASE                                                                  -- 引受数
                                   --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_in_out_qty01, 0)
                                   WHEN main.function_ = c_agng_function THEN
                                     --NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
                                     CASE WHEN main.out_line IS NULL THEN
                                         /* 2015-03-04  FW)YONEYAMA  update-start  V1.004 */
                                         --CASE WHEN kobaruto_u236d_recnum > 0    -- コバルトの出庫指示がある場合は0
                                         --  THEN
                                         --    c_glovia_null_number
                                         --  ELSE
                                         --    NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
                                         --END
                                         
                                         /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
                                         --CASE WHEN main.kobaruto_only_line IS NULL
                                         --  THEN
                                         --    NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
                                         --  ELSE
                                         --    c_glovia_null_number
                                         --END
                                         --/* 2015-03-04  FW)YONEYAMA  update-end    V1.004 */
                                         
                                         CASE WHEN main.line_flg = c_kobaruto_only_flg   
                                           THEN
                                             c_glovia_null_number               -- コバルトのみラインの場合
                                           ELSE
                                             /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
                                             NVL( main.agng_jouon_in_out_qty02, 0) + NVL( main.agng_jouon_in_out_qty07, 0)
                                             /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
                                         END
                                         /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
                                     ELSE
                                       c_glovia_null_number                     -- 実績計上対象外ラインの場合
                                     END
                                   WHEN ( main.function_ = c_hantei_function ) THEN
                                     --CASE WHEN  main.car = main.min_car THEN
                                     /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
                                     --CASE WHEN  main.car = main.second_car THEN
                                     --  NVL( main.kobaruto_hantei_in_out_qty02, 0) + NVL( main.agng_toridashi_act_qty01, 0)
                                     --ELSE
                                     --  NVL( main.agng_toridashi_act_qty01, 0)
                                     --END
                                     CASE WHEN  main.car = main.second_car THEN
                                       NVL( main.kobaruto_hantei_in_out_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty02, 0)
                                     ELSE
                                       c_glovia_null_number
                                     END
                                     /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
                                   --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   --  NVL(kobaruto_hantei_in_out_qty02, 0) + NVL(agng_toridashi_act_qty01, 0)
                                   WHEN main.function_ = c_jouon_function THEN
                                     CASE main.hinban_syubetu
                                       WHEN c_stack THEN
                                         --NVL(main.agng_jouon_in_out_qty02, 0) + NVL(main.agng_jouon_in_out_qty04, 0)
                                         NVL( main.agng_jouon_in_out_qty02, 0) - NVL( main.agng_jouon_in_out_qty04, 0)
                                       ELSE
                                         CASE WHEN main.karikousoku_car = c_glovia_null_string
                                           THEN  NVL(main.act_qty03, 0) * main.restraint    -- 仮拘束車種以外
                                           ELSE (   NVL( main.agng_jouon_in_out_qty02, 0)
                                                  --+ NVL(main.agng_jouon_in_out_qty04, 0) 
                                                  - NVL( main.agng_jouon_in_out_qty04, 0) 
                                                  + NVL( main.act_qty03, 0)
                                                ) * main.restraint                          -- 仮拘束車種
                                         END
                                     END
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.move_receipt_qty  = CASE                                                                  -- 移動入庫数
                                   --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_move_qty02, 0)
                                   --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_move_qty02, 0) + NVL( main.kobaruto_hantei_move_qty04, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.move_issue_qty    = CASE                                                                  -- 移動出庫数
                                   --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_move_qty01, 0)
                                   --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
                                   WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
                                     NVL( main.kobaruto_hantei_move_qty01, 0) + NVL( main.kobaruto_hantei_move_qty03, 0)
                                   ELSE
                                     c_glovia_null_number
                                 END
      , e225.delivery_qty      = CASE main.function_                                                   -- 引渡し数
                                   WHEN c_kobaruto_function THEN
                                     CASE WHEN main.out_line IS NULL
                                       THEN
                                         /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
                                         --/* 2015-03-04  FW)YONEYAMA  update-start  V1.004 */
                                         ----NVL(act_qty01, 0)
                                         --CASE WHEN main.kobaruto_only_line IS NULL
                                         --  THEN
                                         --    NVL(act_qty01, 0)
                                         --  ELSE
                                         --    --** コバルトのみラインの場合 **--
                                         --    CASE WHEN main.car = main.second_car
                                         --      THEN
                                         --        NVL(kobaruto_hantei_del_qty_per_um, 0)
                                         --      ELSE
                                         --        c_glovia_null_number
                                         --    END
                                         --END
                                         --/* 2015-03-04  FW)YONEYAMA  update-end    V1.004 */
                                         
                                         CASE WHEN main.line_flg = c_kobaruto_only_flg
                                           THEN
                                             --** コバルトのみラインの場合 **--
                                             CASE WHEN main.car = main.second_car
                                               THEN
                                                 NVL( main.kobaruto_hantei_del_qty_per_um, 0)
                                               ELSE
                                                 c_glovia_null_number
                                             END
                                           ELSE
                                             NVL( main.act_qty01, 0)
                                         END
                                         /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
                                       ELSE
                                         --** 実績計上対象外ラインの場合 **--
                                         CASE WHEN main.car = main.second_car
                                           THEN
                                             NVL( main.kobaruto_hantei_del_qty_per_um, 0)
                                           ELSE
                                             c_glovia_null_number
                                         END
                                     END
                                       --CASE
                                       --  WHEN main.car = main.min_car THEN
                                       --    NVL(act_qty01, 0) + NVL(kobaruto_hantei_del_qty_per_um, 0)
                                       --  ELSE
                                       --    NVL(act_qty01, 0)
                                       --END
                                   WHEN c_jouon_function THEN
                                     CASE main.hinban_syubetu
                                       WHEN c_stack THEN
                                         NVL( main.act_qty01, 0) + NVL( main.act_qty02, 0)
                                       ELSE
                                       --  c_glovia_null_number
                                         CASE WHEN main.karikousoku_car = c_glovia_null_string
                                           THEN  c_glovia_null_number                      -- 仮拘束車種以外
                                           ELSE  ( NVL( main.act_qty01, 0) + NVL( main.act_qty02, 0) ) * main.restraint   -- 仮拘束車種
                                         END
                                     END
                                   ELSE
                                     NVL(act_qty01, 0)
                                 END
      , e225.consumption       = CASE WHEN main.out_line IS NULL                                       -- 消費
                                   THEN
                                     CASE main.function_
                                       WHEN c_kobaruto_function THEN
                                         --CASE
                                         --  WHEN main.car = main.min_car THEN
                                         --    NVL(act_qty01, 0) + NVL(kobaruto_hantei_del_qty_per_um, 0)
                                         --  ELSE
                                         --    NVL(act_qty01, 0)
                                         --END
                                         --NVL(act_qty01, 0)
                                         CASE WHEN main.car = main.second_car
                                           THEN
                                             /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                                             --NVL(act_qty01, 0) + NVL(main.h_defect_qty, 0)
                                             NVL( main.act_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty10, 0)  -- コバルトの不良を消費に含める
                                             /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                                           ELSE
                                             NVL( main.act_qty01, 0)
                                         END
                                       WHEN c_hantei_function THEN
                                         CASE WHEN main.car = main.second_car
                                           THEN
                                             /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                                             --NVL(act_qty01, 0) + NVL(main.jf_defect_qty, 0)  -- 判定の不良を消費に含める
                                             NVL( main.act_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty10, 0)  -- 判定の不良を消費に含める
                                             /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                                           ELSE
                                             NVL( main.act_qty01, 0)
                                         END
                                       WHEN c_jouon_function THEN
                                         CASE main.hinban_syubetu
                                           WHEN c_module THEN
                                             --NVL(main.agng_jouon_in_out_qty03, 0)
                                             --( NVL(main.act_qty01, 0) + NVL(main.act_qty02, 0) ) * main.restraint
                                             --NVL(main.act_qty03, 0) * main.restraint
                                             CASE WHEN main.karikousoku_car = c_glovia_null_string
                                               THEN  NVL( main.act_qty03, 0) * main.restraint   -- 仮拘束車種以外
                                               ELSE  c_glovia_null_number                      -- 仮拘束車種
                                             END
                                           ELSE
                                             c_glovia_null_number -- スタック場合は未設定
                                         END
                                       ELSE
                                         NVL( main.act_qty01, 0)
                                     END
                                   ELSE
                                     c_glovia_null_number         -- 出庫対象外ラインの消費は0
                                 END
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
      , e225.tact              = CASE main.function_
                                   WHEN c_kobaruto_function THEN  -- コバルト工程のみタクトを設定
                                     main.tact
                                   ELSE
                                     c_glovia_null_number
                                 END                                          -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
      , e225.lock_date         = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e225.lock_time         = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e225.update_dtm        = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e225.update_program    = c_program_name                               -- データ登録元プログラム
      , e225.update_id         = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , function_                                   -- 工程コード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , car                                         -- 車種コード
      , bind_qty                                    -- 拘束数
      , item_type                                   -- 品種タイプ
      , good_qty                                    -- 良品生産数
      , quality_loss_qty                            -- 品質確認ロス数 -- 2016-07-08  FW)AGATA  del V1.011
      , function_loss_qty                           -- 工程ロス数     -- 2016-07-08  FW)AGATA  del V1.011
      , loss_defect_qty                             -- 不良ロス数
      , trans_receipt_qty                           -- 振替入庫数
      , trans_issue_qty                             -- 振替出庫数
      , acceptance_qty                              -- 引受数
      , move_receipt_qty                            -- 移動入庫数
      , move_issue_qty                              -- 移動出庫数
      , delivery_qty                                -- 引渡し数
      , consumption                                 -- 消費
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
      , tact                                        -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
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
      , main.function_                              -- 工程コード
      , main.prod_date                              -- 生産日
      , main.item                                   -- 品目
      , main.revision                               -- 版数
      , main.car                                    -- 車種コード
      , main.restraint                              -- 拘束数
      , main.item_type                              -- 品種タイプ
      , CASE WHEN main.out_line IS NULL                  -- 良品生産数
          THEN CASE main.function_
            WHEN c_kobaruto_function THEN
              --CASE
              --  WHEN main.car = main.min_car THEN
              --    NVL(act_qty01, 0) + NVL(kobaruto_hantei_del_qty_per_um, 0)
              --  ELSE
              --    NVL(act_qty01, 0)
              --END
              NVL( main.act_qty01, 0)
            WHEN c_jouon_function THEN
              CASE main.hinban_syubetu
                WHEN c_stack THEN
                  --main.act_qty03
                  --NVL(main.act_qty01, 0) + NVL(main.act_qty02, 0)
                  NVL( main.act_qty03, 0)
                ELSE
                  c_glovia_null_number
              END
            ELSE
              NVL( main.act_qty01, 0)
            END
          ELSE
            0     -- 出庫対象外ラインの良品生産数は0
        END
      /* 2016-07-08  FW)AGATA  del-start    V1.011 */
      --, CASE                                             -- 不良ロス数
          --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
      --    WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            
            /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
            --NVL(main.h_defect_qty, 0)
      --      NVL( main.kobaruto_hantei_in_out_qty10, 0)
            /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
          
          --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
      --    WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
          
            /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
            --NVL(main.jf_defect_qty, 0)
      --      NVL( main.kobaruto_hantei_in_out_qty10, 0)
            /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
            
      --    ELSE
      --      c_glovia_null_number
      --  END
      /* 2016-07-08  FW)AGATA  del-end    V1.011 */
      /* 2016-07-08  FW)AGATA  add-start    V1.011 */
      , CASE                                             -- 品質確認ロス数
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty11, 0)
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty11, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 工程ロス数
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty12, 0)
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty12, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 不良ロス数
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty13, 0)
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty13, 0)
          ELSE
            c_glovia_null_number
        END
      /* 2016-07-08  FW)AGATA  add-end    V1.011 */
      , CASE                                             -- 振替入庫数
          --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty04, 0)
          --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty04, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 振替出庫数
          WHEN main.function_  = c_jouon_function THEN
            CASE main.hinban_syubetu
              WHEN c_stack THEN
                NVL( main.agng_jouon_in_out_qty03, 0)
              ELSE
                CASE WHEN main.karikousoku_car = c_glovia_null_string
                  THEN  c_glovia_null_number                                  -- 仮拘束車種以外
                  ELSE  NVL( main.agng_jouon_in_out_qty03, 0) * main.restraint -- 仮拘束車種
                END
            END
          --WHEN ( main.function_  = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_  = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty03, 0)
          --WHEN ( main.function_  = c_hantei_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_  = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty03, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 引受数
          --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_in_out_qty01, 0)
          WHEN main.function_ = c_agng_function THEN
            --NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
            CASE WHEN main.out_line IS NULL THEN
              /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
              --/* 2015-03-04  FW)YONEYAMA  update-start  V1.004 */
              ----CASE WHEN kobaruto_u236d_recnum > 0    -- コバルトの出庫指示がある場合は0
              ----  THEN
              ----    c_glovia_null_number
              ----  ELSE
              ----    NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
              ----END
              --CASE WHEN main.kobaruto_only_line IS NULL
              --  THEN
              --    NVL(agng_jouon_in_out_qty02, 0) + NVL(kobaruto_toridashi_act_qty01, 0)
              --  ELSE
              --    c_glovia_null_number
              --END
              --/* 2015-03-04  FW)YONEYAMA  update-end    V1.004 */
              CASE WHEN main.line_flg = c_kobaruto_only_flg   
                THEN
                  c_glovia_null_number                 -- コバルトのみラインの場合
                ELSE
                  /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
                  --NVL( main.agng_jouon_in_out_qty02, 0) + NVL( main.kobaruto_toridashi_act_qty01, 0)
                  NVL( main.agng_jouon_in_out_qty02, 0) + NVL( main.agng_jouon_in_out_qty07, 0)
                  /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
              END
              /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
            ELSE
              c_glovia_null_number                     -- 実績計上対象外ラインの場合
            END
          WHEN main.function_ = c_hantei_function THEN
            --CASE WHEN  main.car = main.min_car THEN
            /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
            --CASE WHEN  main.car = main.second_car THEN
            --  NVL( main.kobaruto_hantei_in_out_qty02, 0) + NVL( main.agng_toridashi_act_qty01, 0)
            --ELSE
            --  NVL( main.agng_toridashi_act_qty01, 0)
            --END
            CASE WHEN  main.car = main.second_car THEN
              NVL( main.kobaruto_hantei_in_out_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty02, 0)
            ELSE
              c_glovia_null_number
            END
            /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
          --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
          --  NVL(kobaruto_hantei_in_out_qty02, 0) + NVL(agng_toridashi_act_qty01, 0)
          WHEN main.function_ = c_jouon_function THEN
            CASE main.hinban_syubetu
              WHEN c_stack THEN
                --NVL(main.agng_jouon_in_out_qty02, 0) + NVL(main.agng_jouon_in_out_qty04, 0)
                NVL( main.agng_jouon_in_out_qty02, 0) - NVL( main.agng_jouon_in_out_qty04, 0)
              ELSE
                CASE WHEN main.karikousoku_car = c_glovia_null_string
                  THEN  NVL( main.act_qty03, 0) * main.restraint    -- 仮拘束車種以外
                  ELSE (   NVL( main.agng_jouon_in_out_qty02, 0)
                         --+ NVL(main.agng_jouon_in_out_qty04, 0) 
                         - NVL( main.agng_jouon_in_out_qty04, 0) 
                         + NVL( main.act_qty03, 0)
                       ) * main.restraint                          -- 仮拘束車種
                END
            END
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 移動入庫数
          --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_move_qty02, 0)
          --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_move_qty02, 0) + NVL( main.kobaruto_hantei_move_qty04, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE                                             -- 移動出庫数
          --WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_kobaruto_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_move_qty01, 0)
          --WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.min_car ) THEN
          WHEN ( main.function_ = c_hantei_function ) AND ( main.car = main.second_car ) THEN
            NVL( main.kobaruto_hantei_move_qty01, 0) + NVL( main.kobaruto_hantei_move_qty03, 0)
          ELSE
            c_glovia_null_number
        END
      , CASE main.function_                              -- 引渡し数
          WHEN c_kobaruto_function THEN
            CASE WHEN main.out_line IS NULL
              THEN
                /* 2015-03-25  FW)YONEYAMA  update-start  V1.005 */
                --/* 2015-03-04  FW)YONEYAMA  update-start  V1.004 */
                ----NVL(act_qty01, 0)
                --CASE WHEN main.kobaruto_only_line IS NULL
                --  THEN
                --    NVL(act_qty01, 0)
                --  ELSE
                --    --** コバルトのみラインの場合 **--
                --    CASE WHEN main.car = main.second_car
                --      THEN
                --        NVL(kobaruto_hantei_del_qty_per_um, 0)
                --      ELSE
                --        c_glovia_null_number
                --    END
                --END
                --/* 2015-03-04  FW)YONEYAMA  update-end    V1.004 */
                CASE WHEN main.line_flg = c_kobaruto_only_flg
                  THEN
                    --** コバルトのみラインの場合 **--
                    CASE WHEN main.car = main.second_car
                      THEN
                        NVL( main.kobaruto_hantei_del_qty_per_um, 0)
                      ELSE
                        c_glovia_null_number
                    END
                  ELSE
                    NVL( main.act_qty01, 0)
                END
                /* 2015-03-25  FW)YONEYAMA  update-end    V1.005 */
              ELSE 
                --CASE WHEN main.car = main.min_car
                --** 実績計上対象外ラインの場合 **--
                CASE WHEN main.car = main.second_car
                  THEN
                    NVL( main.kobaruto_hantei_del_qty_per_um, 0)
                  ELSE
                    c_glovia_null_number
                END
            END
            --CASE
            --  WHEN main.car = main.min_car THEN
            --    NVL(act_qty01, 0) + NVL(kobaruto_hantei_del_qty_per_um, 0)
            --  ELSE
            --    NVL(act_qty01, 0)
             --END
          WHEN c_jouon_function THEN
            CASE main.hinban_syubetu
              WHEN c_stack THEN
                --main.act_qty03
                NVL( main.act_qty01, 0) + NVL( main.act_qty02, 0)
              ELSE
                --c_glovia_null_number
                CASE WHEN main.karikousoku_car = c_glovia_null_string
                  THEN  c_glovia_null_number                      -- 仮拘束車種以外
                  ELSE  ( NVL( main.act_qty01, 0) + NVL( main.act_qty02, 0) ) * main.restraint   -- 仮拘束車種
                END
            END
          ELSE
            NVL( main.act_qty01, 0)
        END
      , CASE WHEN main.out_line IS NULL                  -- 消費
          THEN
            CASE main.function_
              WHEN c_kobaruto_function THEN
                --CASE
                --  WHEN main.car = main.min_car THEN
                --    NVL(act_qty01, 0) + NVL(kobaruto_hantei_del_qty_per_um, 0)
                --  ELSE
                --    NVL(act_qty01, 0)
                --END
                --NVL(act_qty01, 0)
                CASE WHEN main.car = main.second_car
                  THEN
                    /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                    --NVL(act_qty01, 0) + NVL(main.h_defect_qty, 0)
                    NVL( main.act_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty10, 0)  -- コバルトの不良を消費に含める
                    /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                  ELSE
                    NVL( main.act_qty01, 0)
                END
              WHEN c_hantei_function THEN
                CASE WHEN main.car = main.second_car
                  THEN
                    /* 2014-12-22  FW)YONEYAMA  update-start  V1.002 */
                    --NVL(act_qty01, 0) + NVL(main.jf_defect_qty, 0)
                    NVL( main.act_qty01, 0) + NVL( main.kobaruto_hantei_in_out_qty10, 0)  -- 判定の不良を消費に含める
                    /* 2014-12-22  FW)YONEYAMA  update-end    V1.002 */
                  ELSE
                    NVL( main.act_qty01, 0)
                END
              WHEN c_jouon_function THEN
                CASE main.hinban_syubetu
                  WHEN c_module THEN
                    --NVL(main.agng_jouon_in_out_qty03, 0)
                    --( NVL(main.act_qty01, 0) + NVL(main.act_qty02, 0) ) * main.restraint
                    --NVL(main.act_qty03, 0) * main.restraint
                    CASE WHEN main.karikousoku_car = c_glovia_null_string
                      THEN  NVL( main.act_qty03, 0) * main.restraint   -- 仮拘束車種以外
                      ELSE  c_glovia_null_number                      -- 仮拘束車種
                    END
                  ELSE
                    c_glovia_null_number -- スタックの場合は未設定
                END
              ELSE
                NVL( main.act_qty01, 0)
            END
          ELSE
            0     -- 出庫対象外ラインの消費は0
        END
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.007 */
      , CASE main.function_
          WHEN c_kobaruto_function THEN  -- コバルト工程のみタクトを設定
            main.tact
          ELSE
            c_glovia_null_number
        END                                         -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.007 */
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
  g_buffer := '充放電工程別生産実績[C_E225D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 充放電工程別生産実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0184, c_message_E0184);

    RAISE;

END pr_add_e225d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績（モジュール）追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_add_e206d_type1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e206d_type1(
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
  v_sql7                VARCHAR2(2000);           -- 動的SQL使用


BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e206d_type1';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e206d
    /* 2015-10-21  FW)YONEYAMA  update-start  V1.009 */
    --WHERE EXISTS ( SELECT *
    --               FROM   zv_c_u217d
    --               WHERE  zv_c_u217d.ccn          = c_e206d.ccn
    --               AND    zv_c_u217d.budget_group = c_e206d.budget_group
--  --               AND    c_u217d.rtg_line     = c_e206d.line
    --               AND    zv_c_u217d.prod_date    = c_e206d.prod_date
    --               AND    zv_c_u217d.ccn          = p_ccn
    --               AND    zv_c_u217d.link_flg     = c_edit_target
    --               AND    c_e206d.line        <> c_glovia_null_string
    --             )
    WHERE
      (   ccn
        , budget_group
        , prod_date
      ) IN
      ( SELECT
          ccn
        , budget_group
        , prod_date
        FROM
          zv_c_u217d
        WHERE
               ccn      = p_ccn
          AND  link_flg = c_edit_target
      )
      AND line NOT IN ( c_glovia_null_string )
    /* 2015-10-21  FW)YONEYAMA  update-end    V1.009 */
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey_type2 (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key4
  )
  LOOP
    -- 初期設定 --

    -- SQL --
    v_sql1 := ' MERGE INTO c_e206d e206 '                              -- [不良・ロス実績]
           || '   USING  '
           || '     ( SELECT u217d.ccn '
           || '            , u217d.budget_group '
           || '            , u217d.prod_date '
           || '            , u217d.rtg_line '
           || '            , u217d.out_value_qty '
           || '            , itm.item '
           || '            , itm.revision '
           --|| '            , :v_bind_pos01001 AS large_value '                                            -- 2016-07-08  FW)AGATA  del V1.011
           || '            , r02.free_alpha1 AS large_value '                                               -- 2016-07-08  FW)AGATA  add V1.011
           --|| '            , TO_CHAR(:v_bind_pos01002) || TO_CHAR(u217d.out_value_div) AS out_value_div ' -- 2016-07-08  FW)AGATA  del V1.011
           || '            , TO_CHAR(:v_bind_pos01001) || TO_CHAR(u217d.out_value_div) AS out_value_div '   -- 2016-07-08  FW)AGATA  add V1.011
           || '       FROM ';
    v_sql2 := '            ( SELECT ccn '
           || '                   , budget_group '
           || '                   , prod_date '
           || '                   , ' || rec2.characters_short2 || ' AS rtg_line '
           || '                   , ' || rec2.characters_short3 || ' AS out_value_div '
           || '                   , ' || rec2.characters_short4 || ' AS out_value_type '
           || '                   , SUM( ' || rec2.characters_short5 || ' ) AS out_value_qty '
           || '              FROM ' || rec2.characters_short1
           || '              WHERE  ccn      = :v_bind_pos02001 '
           || '                AND  link_flg = :v_bind_pos02002 '
           || '                AND  ' || rec2.characters_short4 || ' <> :v_bind_pos02003 '   -- 品種タイプが入っているものを抽出
           || '              GROUP BY ccn '
           || '                     , budget_group '
           || '                     , prod_date '
           || '                     , ' || rec2.characters_short2
           || '                     , ' || rec2.characters_short3
           || '                     , ' || rec2.characters_short4
           || '            ) u217d ';
    v_sql3 := '         INNER JOIN c_a120d r01 '              -- [区分明細マスタ]
           || '             ON ( r01.ccn          = u217d.ccn                 '
           || '             AND  r01.div_no       = :v_bind_pos03001          ' -- 区分名：品種記号
           || '             AND  r01.div_dtl_no   = u217d.out_value_type)     '
		   /* 2016-07-08  FW)AGATA  add-start    V1.011 */
           || '         INNER JOIN c_a120d r02 '              -- [区分明細マスタ]
           || '             ON ( r02.ccn          = u217d.ccn                 '
           || '             AND  r02.div_no       = :v_bind_pos03002          ' -- 区分名：良品外小区分
           || '             AND  r02.div_dtl_no   = TO_CHAR(:v_bind_pos03003) || TO_CHAR(u217d.out_value_div) )     '
		   /* 2016-07-08  FW)AGATA  add-end      V1.011 */
           || '         INNER JOIN item itm '
           --|| '           ON  itm.type_ = u217d.out_value_type '
           || '           ON  itm.type_ = r01.free_alpha1 '
           || '         INNER JOIN c_a105d  a105d '
           || '           ON  a105d.ccn      = u217d.ccn '
           || '           AND  a105d.item    = itm.item '
           || '           AND a105d.revision = itm.revision '
           || '         INNER JOIN c_x107d x107d '
           || '           ON  x107d.ccn       = u217d.ccn '
           --|| '           AND x107d.mas_loc   = :v_bind_pos03001 '
           --|| '           AND x107d.code_key1 = :v_bind_pos03002 '
           --|| '           AND x107d.mas_loc   = :v_bind_pos03002 '  -- 2016-07-08  FW)AGATA  del V1.011
           --|| '           AND x107d.code_key1 = :v_bind_pos03003 '  -- 2016-07-08  FW)AGATA  del V1.011
           || '           AND x107d.mas_loc   = :v_bind_pos03004 '    -- 2016-07-08  FW)AGATA  add V1.011
           || '           AND x107d.code_key1 = :v_bind_pos03005 '    -- 2016-07-08  FW)AGATA  add V1.011
           || '           AND x107d.code_key2 = SUBSTR( a105d.user_alpha1 , 1, 4) ';
    v_sql4 := '     ) main '

           || '      ON ( e206.ccn                  = main.ccn '
           || '      AND  e206.budget_group         = main.budget_group '
           || '      AND  e206.line                 = main.rtg_line '
           || '      AND  e206.prod_date            = main.prod_date '
           || '      AND  e206.item                 = main.item '
           || '      AND  e206.revision             = main.revision '
           || '      AND  e206.good_out_small_class = main.out_value_div ' 
           || '         ) ';
    v_sql5 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e206.good_out_small_class = main.small_value '        -- 良品外小区分。主キーのため更新不要。
           || '        e206.good_out_large_class = main.large_value '        -- 良品外大区分
           || '      , e206.loss_defect_qty      = e206.loss_defect_qty + main.out_value_qty '          -- 不良ロス数
           || '      , e206.lock_date            = :v_bind_pos05001 '        -- タイムスタンプ日付
           || '      , e206.lock_time            = :v_bind_pos05002 '        -- タイムスタンプ時刻
           || '      , e206.update_dtm           = :v_bind_pos05003 '        -- データ登録日時
           || '      , e206.update_program       = :v_bind_pos05004 '        -- データ登録元プログラム
           || '      , e206.update_id            = :v_bind_pos05005 ';       -- データ登録元リソース

    v_sql6 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                          -- 会社コード
           || '      , budget_group '                 -- 予算単位コード
           || '      , line '                         -- ラインコード
           || '      , prod_date '                    -- 生産日
           || '      , item '                         -- 品目
           || '      , revision '                     -- 版数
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
    v_sql7 := '      ) VALUES ( '
           || '        main.ccn '                     -- 会社コード
           || '      , main.budget_group '            -- 予算単位コード
           || '      , main.rtg_line '                -- ラインコード
           || '      , main.prod_date '               -- 生産日
           || '      , main.item '                    -- 品目
           || '      , main.revision '                -- 版数
           || '      , main.out_value_div '           -- 良品外小区分
           || '      , main.large_value '             -- 良品外大区分
           || '      , main.out_value_qty '           -- 不良ロス数
           || '      , :v_bind_pos07001 '             -- タイムスタンプ日付
           || '      , :v_bind_pos07002 '             -- タイムスタンプ時刻
           || '      , :v_bind_pos07003 '             -- データ登録日時
           || '      , :v_bind_pos07004 '             -- データ登録元プログラム
           || '      , :v_bind_pos07005 '             -- データ登録元リソース
           || '      , :v_bind_pos07006 '             -- データ更新日時
           || '      , :v_bind_pos07007 '             -- データ更新元プログラム
           || '      , :v_bind_pos07008 '             -- データ更新元リソース
           || '      ) ';

/*
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql3);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql4);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql5);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql6);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql7);
*/


    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6 || v_sql7
      USING 
         -- 01XXXグループ
    --     rec2.characters_short6 -- 2016-07-08  FW)AGATA  del V1.011
    --   , c_add_code1            -- 2016-07-08  FW)AGATA  del V1.011
         c_add_code1              -- 2016-07-08  FW)AGATA  add V1.011

         -- 02XXXグループ
       , p_ccn
       , c_edit_target
       , c_glovia_null_string

         -- 03XXXグループ
       , c_type_div_no1
       , c_type_div_no2           -- 2016-07-08  FW)AGATA  add V1.011
       , c_add_code1              -- 2016-07-08  FW)AGATA  add V1.011
       , c_mas_loc_all
       , c_codekey1_zone_b

         -- 05XXXグループ
       , TRUNC(SYSDATE)
       , TO_CHAR(SYSDATE , 'HH24MISS')
       , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
       , c_program_name
       , c_resource_id

         -- 07XXXグループ
       , TRUNC(SYSDATE)
       , TO_CHAR(SYSDATE , 'HH24MISS')
       , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
       , c_program_name
       , c_resource_id
       , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
       , c_program_name
       , c_resource_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(モジュール)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_add_e206d_type1;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績（モジュール以外の材料）追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_add_e206d_type2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e206d_type2(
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
  v_sql7                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u217d.ccn%type;
  v_bind_link_flg           c_u217d.link_flg%type;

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
  g_active_proc := 'pr_add_e206d_type2';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e206d
    /* 2015-10-21  FW)YONEYAMA  update-start  V1.009 */
    --WHERE EXISTS ( SELECT *
    --               FROM   zv_c_u217d
    --               WHERE  zv_c_u217d.ccn          = c_e206d.ccn
    --               AND    zv_c_u217d.budget_group = c_e206d.budget_group
--  --               AND    c_u217d.rtg_line     = c_e206d.line
    --               AND    TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM') = TO_CHAR( c_e206d.prod_date, 'YYYYMM')
    --               AND    zv_c_u217d.ccn          = p_ccn
    --               AND    zv_c_u217d.link_flg     = c_edit_target
    --               AND    c_e206d.line         = c_glovia_null_string
    --             )
    WHERE
      (   ccn
        , budget_group
        /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
        --, TO_CHAR( prod_date, 'YYYYMM')
        , prod_date
        /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
        , line
      ) IN
      ( SELECT
          ccn
        , budget_group
        /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
        --, TO_CHAR( prod_date, 'YYYYMM')
        , prod_date
        /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
        , c_glovia_null_string
        FROM
          zv_c_u217d
        WHERE
               ccn      = p_ccn
          AND  link_flg = c_edit_target
      )
    /* 2015-10-21  FW)YONEYAMA  update-end    V1.009 */
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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
           || '            , t01.item '
           || '            , t01.revision '
           || '            , t01.out_value '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '            , TO_DATE( t01.def_ym || ''01'' , ''YYYYMMDD'') AS prod_date '
           || '            , t01.prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '            , :v_bind_pos01001 AS small_value '
           || '            , :v_bind_pos01002 AS large_value '
           || '       FROM ';
    v_sql2 := '           ( SELECT ccn '
           || '                  , budget_group '
           || '                  , link_flg '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '                  , TO_CHAR( zv_c_u217d.prod_date, ''YYYYMM'') AS prod_ym '
           || '                  , prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '             FROM zv_c_u217d '
           || '             GROUP BY ccn '
           || '                    , budget_group '
           || '                    , link_flg '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '                    , TO_CHAR( zv_c_u217d.prod_date, ''YYYYMM'') '
           || '                    , prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '           ) zv_c_u217d ';
    v_sql3 := '         INNER JOIN '
           || '           ( SELECT ccn '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '                  , def_ym '
           || '                  , prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '                  , budget_group '
           || '                  , item '
           || '                  , revision '
           || '                  , SUM( ' || rec2.characters_short2 || ' ) AS out_value '
           || '             FROM ' || rec2.characters_short1
           || '             GROUP BY ccn '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '                    , def_ym '
           || '                    , prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '                    , budget_group '
           || '                    , item '
           || '                    , revision '
           || '           ) t01               ';
    v_sql4 := '           ON ( zv_c_u217d.ccn          = t01.ccn '
           || '           AND  zv_c_u217d.budget_group = t01.budget_group '
           /* 2016-02-09  FW)YONEYAMA  update-start  V1.010 */
           --|| '           AND  zv_c_u217d.prod_ym      = t01.def_ym '
           || '           AND  zv_c_u217d.prod_date    = t01.prod_date '
           /* 2016-02-09  FW)YONEYAMA  update-end    V1.010 */
           || '              ) '
           || '        WHERE  zv_c_u217d.ccn      = :v_bind_pos04001 '
           || '        AND    zv_c_u217d.link_flg = :v_bind_pos04002 '
           || '     ) u217 '
           || '      ON ( e206.ccn                  = u217.ccn '
           || '      AND  e206.budget_group         = u217.budget_group '
           || '      AND  e206.prod_date            = u217.prod_date '
           || '      AND  e206.item                 = u217.item '
           || '      AND  e206.revision             = u217.revision '
           || '      AND  e206.good_out_small_class = u217.small_value ' 
           || '         ) ';

    v_sql5 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e206.good_out_small_class = u217.small_value '        -- 良品外小区分。主キーのため更新不要。
           || '        e206.good_out_large_class = u217.large_value '        -- 良品外大区分
           || '      , e206.loss_defect_qty      = e206.loss_defect_qty + u217.out_value '          -- 不良ロス数
           || '      , e206.lock_date            = :v_bind_pos05001 '        -- タイムスタンプ日付
           || '      , e206.lock_time            = :v_bind_pos05002 '        -- タイムスタンプ時刻
           || '      , e206.update_dtm           = :v_bind_pos05003 '        -- データ登録日時
           || '      , e206.update_program       = :v_bind_pos05004 '        -- データ登録元プログラム
           || '      , e206.update_id            = :v_bind_pos05005 ';       -- データ登録元リソース

    v_sql6 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                          -- 会社コード
           || '      , budget_group '                 -- 予算単位コード
           || '      , line '                         -- ラインコード
           || '      , prod_date '                    -- 生産日
           || '      , item '                         -- 品目
           || '      , revision '                     -- 版数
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
    v_sql7 := '      ) VALUES ( '
           || '        u217.ccn '                     -- 会社コード
           || '      , u217.budget_group '            -- 予算単位コード
           || '      , :v_bind_pos07001 '             -- ラインコード
           || '      , u217.prod_date '               -- 生産日
           || '      , u217.item '                    -- 品目
           || '      , u217.revision '                -- 版数
           || '      , u217.small_value '             -- 良品外小区分
           || '      , u217.large_value '             -- 良品外大区分
           || '      , u217.out_value '               -- 不良ロス数
           || '      , :v_bind_pos07002 '             -- タイムスタンプ日付
           || '      , :v_bind_pos07003 '             -- タイムスタンプ時刻
           || '      , :v_bind_pos07004 '             -- データ登録日時
           || '      , :v_bind_pos07005 '             -- データ登録元プログラム
           || '      , :v_bind_pos07006 '             -- データ登録元リソース
           || '      , :v_bind_pos07007 '             -- データ更新日時
           || '      , :v_bind_pos07008 '             -- データ更新元プログラム
           || '      , :v_bind_pos07009 '             -- データ更新元リソース
           || '      ) ';

/*
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql3);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql4);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql5);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql6);
*/

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6 || v_sql7
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
       , v_bind_characters_short4

         -- 04XXXグループ
       , v_bind_ccn
       , v_bind_link_flg

         -- 05XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 07XXXグループ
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
  g_buffer := '不良・ロス実績(モジュール以外の材料)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_add_e206d_type2;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 後続バッチ処理、[peve入出庫履歴]追加・削除処理呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードをパラメタとして、
           後続バッチ処理の呼び出し処理、入出庫履歴データの追加、削除の処理を呼び出す。
  名前   : pr_call_process
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_call_process(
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

  v_bat_execute_ym    VARCHAR2(6);              -- バッチ起動年月日の年月
  v_execute_ym        VARCHAR2(6);              -- 処理対象年月
  v_default_ym        VARCHAR2(6);              -- 処理対象年月(初期値)
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_call_process';


  -- バッチ起動年月日の年月を取得
  v_bat_execute_ym := SUBSTR( p_execute_datetime, 1, 6 );

  -- 処理対象年月を取得
  v_default_ym := fn_get_exeym( p_ccn, v_bat_execute_ym );

  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group ( p_ccn )
  LOOP
  
    -- 処理件数
    v_sel_count  := v_sel_count + 1;
    v_execute_ym := v_default_ym;

    -- 材料消費
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_execute_datetime, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（材料）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品-充放電）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品-充放電）を呼ぶ');
    v_ret:= C_E0515Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 処理対象年月からバッチ起動年月日の年月まで処理を行う。
    --WHILE ( v_execute_ym <= v_bat_execute_ym) LOOP
    --  -- ログ --
    --  g_buffer := '処理対象年月：' || v_execute_ym;
    --  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    --  -- [peve入出庫履歴]削除
    --  pr_delete_c206d( p_ccn, v_execute_ym, rec.budget_group );

    --  -- [peve入出庫履歴](出庫情報)追加処理
    --  IF fn_add_c206d_type1( p_ccn, v_execute_ym, rec.budget_group ) <> c_ret_code_ok THEN
    --    RAISE bat_ret_ng;
    --  END IF;

    --  -- [peve入出庫履歴](入庫情報)追加処理
    --  IF fn_add_c206d_type2( p_ccn, v_execute_ym, rec.budget_group ) <> c_ret_code_ok THEN
    --    RAISE bat_ret_ng;
    --  END IF;

    --  -- 処理対象年月の翌月を取得する
    --  v_execute_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_execute_ym, 'YYYYMM'), 1), 'YYYYMM');
    --END LOOP;

  END LOOP;
  
    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- バッチ呼び出しエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
 --   g_buffer := '会社コード：' || rec.budget_group;
 --   C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_call_process;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 処理対象年月の取得
  概要   : パラメタの会社コードを元に処理対象年月を取得する。
  名前   : fn_get_exeym
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_bat_execute_ym : IN  バッチ起動年月
*******************************************************************************/
FUNCTION fn_get_exeym(
    p_ccn            IN  VARCHAR2
  , p_bat_execute_ym IN  VARCHAR2
  )RETURN VARCHAR2
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_e214d_sime_ym       c_e214d.sime_ym%TYPE;     -- 確定締月（承認済みの最大締年月）
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_exeym';
  
  -- 確定締月テーブルを検索（承認済みの最大締年月を取得）
  SELECT MAX( sime_ym) INTO v_e214d_sime_ym
    FROM c_e214d
   WHERE ccn     = p_ccn
     AND proc_st = c_proc_st_true
  ;

  -- 処理対象年月を設定する
  IF v_e214d_sime_ym IS NULL THEN
    -- バッチ起動年月日の年月を処理対象年月に設定する
    v_e214d_sime_ym := p_bat_execute_ym;
  ELSE
    -- 承認済みの最大締年月の翌月を処理対象年月に設定する
    v_e214d_sime_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_e214d_sime_ym, 'YYYYMM'), 1), 'YYYYMM');
  END IF;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  -- 取得した年月の翌月を返す
  RETURN v_e214d_sime_ym;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_get_exeym;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : [peve入出庫履歴]削除処理
  概要   : [peve入出庫履歴]を削除する。
  名前   : pr_delete_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
/*PROCEDURE pr_delete_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  )
IS
  v_del_count               NUMBER(10) := 0;                     -- 削除件数
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_c206d';
  
  -- [peve入出庫履歴]を削除
  DELETE
    FROM c_c206d
    WHERE ccn                              = p_ccn
    AND   TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym
    AND   budget_group                     = p_budget_group
    AND   reason in ( c_reason_hfs, c_reason_hfn )              -- 理由
  ;
  
  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '[peve入出庫履歴] 削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN

    --  [peve入出庫履歴]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0230, c_message_E0230);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_c206d;
*/

/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴](出庫情報)追加処理
  概要   : [作業日報振替情報（充放電）]を検索し、 [peve入出庫履歴]にデータを追加する。
  名前   : fn_add_c206d_type1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
/*FUNCTION fn_add_c206d_type1(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
  v_ins_count               NUMBER(10) := 0;                     -- 追加件数
  v_ret_code                NUMBER(3);                           -- 処理結果の戻り値
  v_rec_iss_no              c_c206d.rec_iss_no%TYPE;             -- 入出庫履歴No
BEGIN
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_c206d_type1';

  -- [作業日報振替情報（充放電）]から処理対象データを検索
  FOR rec IN cur_u249d_to_c206d (
      p_ccn
    , p_exe_ym
    , p_budget_group
    , c_transfer_kbn_moto
  )
  LOOP
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                               , rec.mas_loc
                               , c_num_type1
                               , rec.delivery_date
                               , v_ret_code
                               , v_rec_iss_no
                              );
    IF v_ret_code <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;

    -------------------
    -- SQL           --
    -------------------
    INSERT INTO c_c206d                              -- [peve入出庫履歴]
      ( ccn                                          -- 会社コード
      , mas_loc                                      -- マスタLOC
      , rec_iss_no                                   -- 入出庫履歴No
      , item                                         -- 品目
      , revision                                     -- 版数
      , location                                     -- ロケーション
      , budget_group                                 -- 予算単位コード
      , posting_date                                 -- 入出庫日付
      , reason                                       -- 理由
      , in_out_code                                  -- 入出庫コード
      , stock_um                                     -- 在庫単位
      , stock_qty                                    -- 入出庫数
      , buy_um                                       -- 購買単位
      , buy_qty                                      -- 購買単位入出庫数
      , lock_date                                    -- タイムスタンプ日付
      , lock_time                                    -- タイムスタンプ時刻
      , insert_dtm                                   -- データ登録日時
      , insert_program                               -- データ登録元プログラム
      , insert_id                                    -- データ登録元リソース
      , update_dtm                                   -- データ更新日時
      , update_program                               -- データ更新元プログラム
      , update_id                                    -- データ更新元リソース

      ) VALUES (
        rec.ccn                                      -- 会社コード
      , rec.mas_loc                                  -- マスタLOC
      , v_rec_iss_no                                 -- 入出庫履歴No
      , rec.item                                     -- 品目
      , rec.revision                                 -- 版数
      --, rec.location                                 -- ロケーション
      , c_glovia_null_string                         -- ロケーション
      , rec.budget_group                             -- 予算単位コード
      , rec.delivery_date                            -- 受渡日
      , c_reason_hfs                                 -- 理由
      , c_in_out_code_s                              -- 入出庫コード
      , rec.stock_um                                 -- 在庫単位
      , rec.conversion_qty                           -- 入出庫数
      , rec.buy_um                                   -- 購買単位
      , rec.qty_from                                 -- 購買単位入出庫数
      , TRUNC( SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                               -- データ登録元プログラム
      , c_resource_id                                -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                               -- データ更新元プログラム
      , c_resource_id                                -- データ更新元リソース
      )
    ;

    -- 処理件数カウントアップ
    v_ins_count := v_ins_count + 1;
    
  END LOOP;
  
  g_buffer := '[peve入出庫履歴](出庫情報) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0188, c_message_E0188);

    RAISE;

END fn_add_c206d_type1;
*/

/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴](入庫情報)追加処理
  概要   : [作業日報振替情報（充放電）]を検索し、 [peve入出庫履歴]にデータを追加する。
  名前   : fn_add_c206d_type2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
/*FUNCTION fn_add_c206d_type2(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
  v_ins_count               NUMBER(10) := 0;                     -- 追加件数
  v_ret_code                NUMBER(3);                           -- 処理結果の戻り値
  v_rec_iss_no              c_c206d.rec_iss_no%TYPE;             -- 入出庫履歴No
BEGIN
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_c206d_type2';

  -- [作業日報振替情報（充放電）]から処理対象データを検索
  FOR rec IN cur_u249d_to_c206d (
      p_ccn
    , p_exe_ym
    , p_budget_group
    , c_transfer_kbn_saki
  )
  LOOP
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                               , rec.mas_loc
                               , c_num_type2
                               , rec.delivery_date
                               , v_ret_code
                               , v_rec_iss_no
                              );
    IF v_ret_code <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;

    -------------------
    -- SQL           --
    -------------------
    INSERT INTO c_c206d                              -- [peve入出庫履歴]
      ( ccn                                          -- 会社コード
      , mas_loc                                      -- マスタLOC
      , rec_iss_no                                   -- 入出庫履歴No
      , item                                         -- 品目
      , revision                                     -- 版数
      , location                                     -- ロケーション
      , budget_group                                 -- 予算単位コード
      , posting_date                                 -- 入出庫日付
      , reason                                       -- 理由
      , in_out_code                                  -- 入出庫コード
      , stock_um                                     -- 在庫単位
      , stock_qty                                    -- 入出庫数
      , buy_um                                       -- 購買単位
      , buy_qty                                      -- 購買単位入出庫数
      , lock_date                                    -- タイムスタンプ日付
      , lock_time                                    -- タイムスタンプ時刻
      , insert_dtm                                   -- データ登録日時
      , insert_program                               -- データ登録元プログラム
      , insert_id                                    -- データ登録元リソース
      , update_dtm                                   -- データ更新日時
      , update_program                               -- データ更新元プログラム
      , update_id                                    -- データ更新元リソース

      ) VALUES (
        rec.ccn                                      -- 会社コード
      , rec.mas_loc                                  -- マスタLOC
      , v_rec_iss_no                                 -- 入出庫履歴No
      , rec.item                                     -- 品目
      , rec.revision                                 -- 版数
      --, rec.location                                 -- ロケーション
      , c_glovia_null_string                         -- ロケーション
      , rec.budget_group                             -- 予算単位コード
      , rec.delivery_date                            -- 受渡日
      , c_reason_hfn                                 -- 理由
      , c_in_out_code_n                              -- 入出庫コード
      , rec.stock_um                                 -- 在庫単位
      , rec.conversion_qty                           -- 入出庫数
      , rec.buy_um                                   -- 購買単位
      , rec.qty_from                                 -- 購買単位入出庫数
      , TRUNC( SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                               -- データ登録元プログラム
      , c_resource_id                                -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                               -- データ更新元プログラム
      , c_resource_id                                -- データ更新元リソース
      )
    ;

    -- 処理件数カウントアップ
    v_ins_count := v_ins_count + 1;
    
  END LOOP;
  
  g_buffer := '[peve入出庫履歴](入庫情報) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0188, c_message_E0188);

    RAISE;

END fn_add_c206d_type2;
*/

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

  -- バッチ起動年月日の年月を取得
  v_exe_ym := SUBSTR( p_execute_datetime, 1, 6);

  -- 承認済みの最大締年月の翌月を取得
  v_sime_ym := fn_get_exeym( p_ccn, v_exe_ym);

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

    -- 収支表テーブル作成（仕掛品-充放電）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品-充放電）【peve入出庫履歴・棚卸在庫更新のみ】');
    v_ret:= C_E0515Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

  END LOOP;
  
    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count)  || '件';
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


END C_E0320Q;
/
