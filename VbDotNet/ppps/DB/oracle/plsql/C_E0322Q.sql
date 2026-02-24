create or replace PACKAGE "C_E0322Q" AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報正規テーブル反映（パック）処理
  概要   :
  名前   : C_E0322Q
  履歴   :
    2014-03-10  FW)YONEYAMA  新規作成  V1.001
    2014-11-28  FW)YONEYAMA  更新      V1.002
         ・スタック品の生産数を修正
    2014-12-15  FW)YONEYAMA  更新      V1.003
         ・2.7系対応(仮拘束取得(スタック)に2.7系の条件を追加・・・2.7系は全て仮拘束と同じ処理をする)
         ・生産実績・不良ロス実績に拘束数を設定、仮拘束マスタとの結合条件に拘束数を追加
    2015-01-23  FW)YONEYAMA  更新      V1.004
         ・スタック品の生産数を修正(EV品番の良品生産数→EV品番の総生産数に変更)
    2015-02-06  FW)YONEYAMA  更新      V1.005
         ・モジュールの理論在庫数取得のタイミングを変更
         ・モジュールの理論在庫数取得(前月在庫数)の処理を前月在庫数 + 受入 + 振替移動に修正
    2015-02-11  FW)YONEYAMA  更新      V1.006
         ・生産したスタック品を取得する条件を修正
          （外付品目マスタのゾーンコードがCゾーンまたはDゾーンの条件を追加)
         ・モジュール在庫がない場合のスタック品の生産実績の作成条件を修正
           ([S_MLBOM]．ALTの昇順で1番目に取得されたモジュールを元に作成)
    2015-02-19  FW)YONEYAMA  更新      V1.007
         ・スタック生産時に使用するモジュール品番を現在在庫数の最も多い品番のみに修正
           (使用するモジュール品番を１つに限定)
    2015-02-23  FW)YONEYAMA  更新      V1.008
         ・生産実績(スタック品)の削除条件を修正
         ・車種：J/Bの出庫指示を作成する処理を追加(暫定対応)
    2015-04-27  FW)YONEYAMA  更新      V1.009
         ・2.7系の電池区分か判定する条件を修正(汎用マスタを使用)
    2015-05-12  FW)YONEYAMA  更新      V1.010
         ・スタック品番を入力した場合、入力したスタック品番を材料としているEV品番はスタック品番の生産実績を作成しない対応（暫定対応）
    2015-05-25  FW)YONEYAMA  更新      V1.011
         ・生産実績の引渡し数の設定値を[作業日報生産出荷実績情報（パック）]．出荷に修正
    2015-06-10  FW)YONEYAMA  更新      V1.012
         ・J/Bの出庫指示を作成する処理 と 入力したスタック品番を材料としているEV品番はスタック品番の生産実績を作成しない処理
           (V1.008・V1.010で追加した暫定対応)の削除
         ・スタックの生産実績を自動作成するEV品番を取得する条件にDゾーンの品目の条件を追加
         ・自動作成したスタック品番を削除する条件を変更(Dゾーンの品目を追加）
         ・生産実績の送り数を作業日報出庫指示情報から取得する処理に変更
    2015-06-30  FW)YONEYAMA  更新      V1.013
         ・自動作成したスタック品番を削除する条件を変更(Cゾーン または Dゾーン または Dゾーン中間完成品/スタックの品目に変更）
         ・自動作成するスタック品番の条件を変更(Cゾーン または Dゾーン または Dゾーン中間完成品/スタックの品目に変更）
    2015-07-06  FW)YONEYAMA  更新      V1.014
         ・生産実績の送り数を取得する処理を変更
    2015-08-24  FW)YONEYAMA  更新      V1.015
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.016
         ・ログの出力単位を１日単位に変更
    2015-11-19  FW)YONEYAMA  更新      V1.017
         ・生産実績テーブルに登録するタクトの取得条件を変更（生産日当日の最後に設定されたタクトを登録する）
    2018-01-08  FJ)AGATA     更新      V1.018
         ・正展開モジュールをC_X9105QからC_R2B02Qに変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0322q_main(
      p_jobcode             IN  VARCHAR2
    , p_execute_datetime    IN  VARCHAR2
    , p_log_directory       IN  VARCHAR2
    , p_ccn                 IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc             CHAR(30);

END C_E0322Q;
/
create or replace
PACKAGE BODY "C_E0322Q" AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_E0322Q';
  c_resource_id             CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5)   := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5)   := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5)   := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5)   := 'X999E';    -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5)   := 'X000I';    -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;        -- 異常終了

  c_messageid_E0176         CONSTANT VARCHAR2(5)   := 'E0176';
  c_message_E0176           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0178         CONSTANT VARCHAR2(5)   := 'E0178';
  c_message_E0178           CONSTANT VARCHAR2(100) := '設備稼働実績[C_E203D]の登録でエラーが発生しました。';
  c_messageid_E0179         CONSTANT VARCHAR2(5)   := 'E0179';
  c_message_E0179           CONSTANT VARCHAR2(100) := '勤務時間実績[C_E204D]の登録でエラーが発生しました。';
  c_messageid_E0180         CONSTANT VARCHAR2(5)   := 'E0180';
  c_message_E0180           CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181         CONSTANT VARCHAR2(5)   := 'E0181';
  c_message_E0181           CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  --c_messageid_E0185         CONSTANT VARCHAR2(10)  := 'E0185';
  --c_message_E0185           CONSTANT VARCHAR2(100) := '作業日報出庫指示情報[C_U236D]の登録でエラーが発生しました。';
  c_messageid_E0188         CONSTANT VARCHAR2(5)   := 'E0188';
  c_message_E0188           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(5)   := 'E0209';
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  c_messageid_E0225         CONSTANT VARCHAR2(5)   := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  c_messageid_E0256         CONSTANT VARCHAR2(5)   := 'E0256';
  c_message_E0256           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の更新でエラーが発生しました。';
  --c_messageid_E0257         CONSTANT VARCHAR2(5)   := 'E0257';
  --c_message_E0257           CONSTANT VARCHAR2(100) := '作業日報出庫指示情報[C_U236D]の削除でエラーが発生しました。';
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';        -- 空値
  c_glovia_default_number   CONSTANT NUMBER(1)     := 0;          -- 数値型のデフォルト値

  c_not_link_target         CONSTANT VARCHAR2(1)   := '0';        -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)   := '1';        -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)   := '2';        -- 反映処理中
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';        -- 確定締月の承認済み

  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';                          -- 汎用マスタMAS_LOC(ALL)
  c_time_code_key1          CONSTANT VARCHAR2(30)  := 'C_U221D_PACK_TIME_CLASS';      -- 汎用マスタ取得キー（時間小区分コード）
  c_good_code_key1          CONSTANT VARCHAR2(30)  := 'C_U222D_PACK_GOOD_OUT_CLASS';  -- 汎用マスタ取得キー（良品外区分コード_仕掛品）
  c_good2_code_key1         CONSTANT VARCHAR2(30)  := 'C_U226D_PACK_GOOD_OUT_CLASS';  -- 汎用マスタ取得キー（良品外区分コード_材料）
  /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
  c_np27_code_key1          CONSTANT VARCHAR2(30)  := 'HPL2.7_GROUPING';              -- 汎用マスタ取得キー（NP2.7系の電池区分グループ）
  /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
  /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
  c_codekey1_tightened      CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '23';                            -- パック-稼動実績の日報コード
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

  c_bind_kind1              CONSTANT VARCHAR2(1)   := '1';           -- 本⇒再拘束
  c_bind_kind2              CONSTANT VARCHAR2(1)   := '2';           -- 仮⇒本拘束
  c_inv_st_true             CONSTANT VARCHAR2(2)   := '01';          -- 棚卸承認済み
  c_num_type1               CONSTANT VARCHAR2(7)   := 'E_ISSUE';     -- 番号種別-材料消費（peve入出庫履歴No取得用)
  c_num_type2               CONSTANT VARCHAR2(9)   := 'E_RECEIPT';   -- 番号種別-完成入庫（peve入出庫履歴No取得用)
  c_level_zero              CONSTANT NUMBER(1)     := 0;             -- S_MLBOMのLVL_比較用
  c_naisaku                 CONSTANT VARCHAR2(1)   := 'Y';           -- 内作
  c_codekey1_zone_b         CONSTANT VARCHAR2(30)  := 'ZONE_B';      -- 汎用マスタ用  コードキー１(Ｂゾーン)
  c_codekey1_zone_c         CONSTANT VARCHAR2(30)  := 'ZONE_C';      -- 汎用マスタ用  コードキー１(Ｃゾーン)
  c_codekey1_zone_d         CONSTANT VARCHAR2(30)  := 'ZONE_D';      -- 汎用マスタ用  コードキー１(Ｄゾーン)
  /* 2015-06-30  FW)YONEYAMA  add-start     V1.013 */
  c_codekey1_zone_d_stack   CONSTANT VARCHAR2(30)  := 'ZONE_D_MID_STACK';  -- 汎用マスタ用  コードキー１(Ｄゾーン中間完成品/スタック)
  /* 2015-06-30  FW)YONEYAMA  add-end       V1.013 */

  c_round_digit1            CONSTANT NUMBER(1)     := 4;             -- 小数点四捨五入桁数
  c_nvl_default1            CONSTANT NUMBER(1)     := 0;             -- NVL関数初期値
  c_flg_y                   CONSTANT VARCHAR2(1)   := 'Y';           -- フラグTRUE
  /* 2015-04-27  FW)YONEYAMA  del-start     V1.009 */
  --c_flg_n                   CONSTANT VARCHAR2(1)   := 'N';           -- フラグFALSE
  --/* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
  --c_hpl_27                  CONSTANT VARCHAR2(4)   := 'NP25';        -- NP25以降は2.7系
  --/* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
  /* 2015-04-27  FW)YONEYAMA  del-end       V1.009 */

  -- 理由 --
  --c_reason_kn                    CONSTANT VARCHAR2(4) := 'I101';    -- 完成入庫
  --c_reason_zs                    CONSTANT VARCHAR2(4) := 'I201';    -- 材料消費
  c_reason_kn                    CONSTANT VARCHAR2(4) := 'I205';    -- 仕掛完成取消
  c_reason_zs                    CONSTANT VARCHAR2(4) := 'I105';    -- 材料消費取消
  /* 2015-02-06  FW)YONEYAMA  add-start     V1.005 */
  c_reason_loc_in                CONSTANT VARCHAR2(4) := 'I102';    -- 理由：ロケ移動（入庫）
  c_reason_move_issue            CONSTANT VARCHAR2(2) := 'S4';      -- 理由：仕掛品の移動
  /* 2015-02-06  FW)YONEYAMA  add-end       V1.005 */

  -- 入出庫コード --
  c_in_out_code_n                CONSTANT VARCHAR2(4) := '1';       -- 入庫
  c_in_out_code_s                CONSTANT VARCHAR2(4) := '4';       -- 出庫

  -- C_X9105Q.MAINに渡す固定値 --
  c_bcr_type     CONSTANT VARCHAR2(3) := 'CUR';                     -- 'CUR'固定
  c_bcr_alt      CONSTANT VARCHAR2(1) := ' ';                       -- ' '固定
  c_assem_qty    CONSTANT VARCHAR2(1) := '1';                       -- 構成数(数量を文字で設定する)
  c_incl_cost    CONSTANT VARCHAR2(1) := 'N';                       -- 'N'固定 費用の計算をするか
  c_incl_alt     CONSTANT VARCHAR2(1) := 'Y';                       -- 'Y'固定 代替構成品も展開するか
  c_summary      CONSTANT VARCHAR2(1) := 'N';                       -- 'N'固定 Y：品目毎に合計して[S_SUMQAV]に出力する  N：合計しない
  c_sort         CONSTANT VARCHAR2(1) := 'C';                       -- 並び順 C:構成品目・版数順/U:USEQ順/B:バルーン順
  c_serial_trace CONSTANT VARCHAR2(1) := 'N';                       -- 'N'固定
  c_dmy_pass     CONSTANT VARCHAR2(1) := 'Y';                       -- 'Y'固定(ファントム品なし)
  c_ml           CONSTANT VARCHAR2(1) := 'S';                       -- 'S'(１段展開)、'M'(多段展開)

  /* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
  --/* 2015-05-12  FW)YONEYAMA  add-start     V1.010 */
  --c_stack_div_no                 CONSTANT VARCHAR2(6)  := 'U01015'; -- 暫定対応（日報登録で登録するスタック品番の取得）
  --/* 2015-05-12  FW)YONEYAMA  add-end       V1.010 */
  /* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                    VARCHAR2(1024);          -- 作業領域
  g_zone_d                    c_x107d.code_key2%TYPE;  -- Ｄゾーンのゾーンコード
  g_peve_date                 DATE;                    -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [作業日報ヘッダ（パック・生産、稼働）]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn             VARCHAR2
  )
  IS
    SELECT main.budget_group
    FROM (
                  SELECT budget_group FROM zv_c_u220d WHERE ccn = x_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（パック・生産）>
           UNION  SELECT budget_group FROM zv_c_u267d WHERE ccn = x_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（パック・稼働）>
         ) main
    ;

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
                               AND code_key1 = c_codekey1_zone_d      -- Dゾーンの予算単位コード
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

  -----------------------------------------------------------
  -- [汎用マスタ]から各区分コードを検索するカーソル
  -----------------------------------------------------------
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

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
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
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

  /* 2015-02-06  FW)YONEYAMA  add-start     V1.005 */
  -----------------------------------------------------------
  -- 仮拘束・再拘束車種のEV品番の取得カーソル
  -----------------------------------------------------------
  CURSOR cur_restraint_ev_item(
      x_ccn           VARCHAR2
  )
  IS
    SELECT DISTINCT
           zv_c_u222d.ccn               -- 会社コード
         , zv_c_u222d.budget_group      -- 予算単位コード
         , TO_CHAR( zv_c_u222d.prod_date, 'YYYYMM') AS ym             -- 年月
         , zv_c_u222d.item              -- EV品番
         , zv_c_u222d.revision          -- EV版数
         , item.hpl                     -- 電池区分(デバッグ用)
         /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
         , SUBSTR( hpl.user_alpha3,1, 4)            AS  hpl_group     -- 電池区分グループ(デバッグ用)
         , CASE WHEN c_x107d.code_key2 IS NOT NULL
             THEN  c_flg_y
             ELSE  NULL
           END  AS  np27_flg            -- NP2.7系フラグ
         /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
    FROM  zv_c_u267d                                   -- [作業日報ヘッダ（パック・稼働）]
      INNER JOIN zv_c_u222d                            -- [作業日報生産出荷実績情報（パック）]
        ON   zv_c_u222d.ccn          = zv_c_u267d.ccn
        AND  zv_c_u222d.budget_group = zv_c_u267d.budget_group
        AND  zv_c_u222d.line         = zv_c_u267d.line
        AND  zv_c_u222d.prod_date    = zv_c_u267d.prod_date
      LEFT OUTER JOIN c_e107d                          -- [仮拘束車種マスタ]
        ON   c_e107d.ccn          = zv_c_u222d.ccn
        AND  c_e107d.budget_group = zv_c_u222d.budget_group
        AND  c_e107d.car          = zv_c_u222d.issue_num
        AND  c_e107d.bind_qty     = zv_c_u222d.bind_qty
      INNER JOIN item                                  -- [品目カタログ]
        ON   item.item     = zv_c_u222d.item
        AND  item.revision = zv_c_u222d.revision
      /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
      LEFT OUTER JOIN hpl                              -- [HPL]
        ON   hpl.hpl   = item.hpl
      LEFT OUTER JOIN c_x107d                          -- [汎用マスタ(2.7系の電池区分取得)]
        ON   c_x107d.ccn       = zv_c_u222d.ccn                 -- 会社コード
        AND  c_x107d.mas_loc   = c_mas_loc_all                  -- マスタロケーション
        AND  c_x107d.code_key1 = c_np27_code_key1               -- コードキー1
        AND  c_x107d.code_key2 = SUBSTR( hpl.user_alpha3,1, 4)  -- コードキー2
      /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
      /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
      INNER JOIN c_a105d  a105d                        -- [外付品目マスタ]
        ON   a105d.ccn         = zv_c_u222d.ccn   -- 会社コード
        AND  a105d.item        = item.item        -- 品目
        AND  a105d.revision    = item.revision    -- 版数
      /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
    WHERE
      (    zv_c_u222d.ccn
         , zv_c_u222d.budget_group
         , TO_CHAR( zv_c_u222d.prod_date, 'YYYYMM')
      ) IN
      (  SELECT DISTINCT
             ccn
           , budget_group
           , TO_CHAR( zv_c_u267d.prod_date, 'YYYYMM')
         FROM
           zv_c_u267d
         WHERE
               ccn      = x_ccn
           AND link_flg = c_edit_target
      )
      AND  (
             c_e107d.bind_kind    IN ( c_bind_kind1, c_bind_kind2 )
             OR
             /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
             --item.hpl >= c_hpl_27
             c_x107d.code_key2 IS NOT NULL                    -- 仮拘束車種 または 2.7系の電池区分の品目
             /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
            )
      /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
      AND  SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT  code_key2
                                                    FROM  c_x107d
                                                   WHERE  ccn       = a105d.ccn
                                                     AND  mas_loc   = c_mas_loc_all
                                                     AND  code_key1 = c_codekey1_zone_d
                                                ) -- Dゾーンの品目
      /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */

      /* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
      --/* 2015-05-12  FW)YONEYAMA  add-start     V1.010 */
      ---- 暫定対応  区分明細マスタに登録されているスタック品番・EV品番は除く
      --AND   (
      --           zv_c_u222d.item              -- 品番
      --         , zv_c_u222d.revision          -- 版数
      --      ) NOT IN
      --      ( SELECT  DISTINCT
      --            free_alpha6    -- スタック品番
      --          , free_alpha2    -- スタック版数
      --        FROM
      --          c_a120d
      --        WHERE
      --              ccn    = x_ccn
      --          AND div_no = c_stack_div_no
      --      )
      --AND   (
      --           zv_c_u222d.item              -- 品番
      --         , zv_c_u222d.revision          -- 版数
      --      ) NOT IN
      --      ( SELECT  DISTINCT
      --            free_alpha8    -- EV品番
      --          , free_alpha9    -- EV版数
      --        FROM
      --          c_a120d
      --        WHERE
      --              ccn    = x_ccn
      --          AND div_no = c_stack_div_no
      --      )
      --/* 2015-05-12  FW)YONEYAMA  add-end       V1.010 */
      /* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */
    ORDER BY
        zv_c_u222d.ccn               -- 会社コード
      , zv_c_u222d.budget_group      -- 予算単位コード
      , TO_CHAR( zv_c_u222d.prod_date, 'YYYYMM')  -- 年月
    ;
/* 2015-02-06  FW)YONEYAMA  add-end       V1.005 */

  -----------------------------------------------------------
  -- 仮拘束の車種（再拘束の車種も含む）の取得カーソル
  -----------------------------------------------------------
  CURSOR cur_restraint(
      x_ccn           VARCHAR2
  )
  IS
    SELECT
           zv_c_u222d.ccn
         , zv_c_u222d.budget_group
         , zv_c_u222d.line
         , zv_c_u222d.prod_date
         , zv_c_u222d.item
         , zv_c_u222d.revision
         , NVL( zv_c_u222d.cus_buy_loc, c_glovia_null_string) AS cus_buy_loc
         , NVL( zv_c_u222d.cus_rev, c_glovia_null_string) AS cus_rev
         , zv_c_u222d.issue_num
         , c_e107d.item          AS bind_item
         , c_e107d.revision      AS bind_revision
         , c_e107d.bind_kind
         /* 2014-12-15  FW)YONEYAMA  update-start  V1.003 */
         --, c_e107d.bind_qty
         , zv_c_u222d.bind_qty
         /* 2014-12-15  FW)YONEYAMA  update-end    V1.003 */
         , c_e107d.bef_bind_qty
         --, c_e107d.budget_group_to
         , c_x113d.mas_loc
         , item_ccn.stock_um AS stock_um
         , item_ccn.buy_um   AS buy_um
         , SUM(zv_c_u222d.discharge_test) AS discharge_test
         , SUM(zv_c_u222d.defective)  AS defective
         , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
             THEN
               NULL
             ELSE
               CASE WHEN um_itm.um_itm_scalar IS NULL
                 THEN
                   NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
                 ELSE
                   um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
               END
           END AS scalar
         /* 2015-02-11  FW)YONEYAMA  del-start     V1.006 */
         --, MIN( zv_c_u222d.prod_date )
         --  OVER ( PARTITION BY
         --             zv_c_u222d.ccn
         --           , zv_c_u222d.budget_group
         --           , TO_CHAR( zv_c_u222d.prod_date, 'YYYYMM')
         --       ) AS date_number     -- 会社コード・予算単位・月ごとの生産日の最小
         /* 2015-02-11  FW)YONEYAMA  del-end       V1.006 */
         /* 2014-12-15  FW)YONEYAMA  add-start  V1.003 */
         , item.hpl                                                   -- 電池区分(デバッグ用)
         /* 2014-12-15  FW)YONEYAMA  add-end    V1.003 */
         /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
         , SUBSTR( hpl.user_alpha3,1, 4)            AS  hpl_group     -- 電池区分グループ(デバッグ用)
         , CASE WHEN c_x107d.code_key2 IS NOT NULL
             THEN  c_flg_y
             ELSE  NULL
           END  AS  np27_flg            -- NP2.7系フラグ
         /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
    FROM  zv_c_u267d                                             -- [作業日報ヘッダ（パック・稼働）]
      INNER JOIN zv_c_u222d                                      -- [作業日報生産出荷実績情報（パック）]
        ON   zv_c_u222d.ccn          = zv_c_u267d.ccn
        AND  zv_c_u222d.budget_group = zv_c_u267d.budget_group
        AND  zv_c_u222d.line         = zv_c_u267d.line
        AND  zv_c_u222d.prod_date    = zv_c_u267d.prod_date
      /* 2014-12-15  FW)YONEYAMA  update-start  V1.003 */
      --INNER JOIN c_e107d
      LEFT OUTER JOIN c_e107d                                 -- [仮拘束車種マスタ]
      /* 2014-12-15  FW)YONEYAMA  update-end    V1.003 */
        ON   c_e107d.ccn          = zv_c_u222d.ccn
        AND  c_e107d.budget_group = zv_c_u222d.budget_group
        AND  c_e107d.car          = zv_c_u222d.issue_num
        /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
        AND  c_e107d.bind_qty     = zv_c_u222d.bind_qty
        /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
        /* 2014-12-15  FW)YONEYAMA  del-start     V1.003 */
        --AND  c_e107d.bind_kind    IN ( c_bind_kind1, c_bind_kind2 )
        /* 2014-12-15  FW)YONEYAMA  del-end       V1.003 */
      INNER JOIN c_x113d                                      -- [予算単位マスタ]
        ON   c_x113d.ccn          = zv_c_u267d.ccn
        AND  c_x113d.budget_group = zv_c_u267d.budget_group

      /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      INNER JOIN item                                         -- [品目カタログ]
        ON   item.item     = zv_c_u222d.item
        AND  item.revision = zv_c_u222d.revision
      /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
      INNER JOIN c_a105d  a105d                        -- [外付品目マスタ]
        ON   a105d.ccn         = zv_c_u222d.ccn   -- 会社コード
        AND  a105d.item        = item.item        -- 品目
        AND  a105d.revision    = item.revision    -- 版数
      /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
      /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
      LEFT OUTER JOIN hpl                                     -- [HPL]
        ON   hpl.hpl   = item.hpl
      LEFT OUTER JOIN c_x107d                                 -- [汎用マスタ(2.7系の電池区分取得)]
        ON   c_x107d.ccn       = zv_c_u222d.ccn                 -- 会社コード
        AND  c_x107d.mas_loc   = c_mas_loc_all                  -- マスタロケーション
        AND  c_x107d.code_key1 = c_np27_code_key1               -- コードキー1
        AND  c_x107d.code_key2 = SUBSTR( hpl.user_alpha3,1, 4)  -- コードキー2
      /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
      /* 2014-12-15  FW)YONEYAMA  update-start  V1.003 */
      INNER JOIN item_ccn                                     -- [品目マスタ]
        --ON   item_ccn.ccn      = x_ccn
        --AND  item_ccn.item     = c_e107d.item
        --AND  item_ccn.revision = c_e107d.revision
        ON   item_ccn.ccn      = zv_c_u222d.ccn
        AND  item_ccn.item     = item.item
        AND  item_ccn.revision = item.revision
      /* 2014-12-15  FW)YONEYAMA  update-end    V1.003 */
      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
        ON   um_itm.item       = item_ccn.item
        AND  um_itm.revision   = item_ccn.revision
        AND  um_itm.um_itm_in  = item_ccn.buy_um
        AND  um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
        ON   um_gen.um_in      = item_ccn.buy_um
        AND  um_gen.um_out     = item_ccn.stock_um
    WHERE
      (    zv_c_u222d.ccn
         , zv_c_u222d.budget_group
         , TO_CHAR( zv_c_u222d.prod_date, 'YYYYMM')
      ) IN
      (  SELECT DISTINCT
             ccn
           , budget_group
           , TO_CHAR( zv_c_u267d.prod_date, 'YYYYMM')
         FROM
           zv_c_u267d
         WHERE
               ccn      = x_ccn
           AND link_flg = c_edit_target
      )
      /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      AND  (
             c_e107d.bind_kind    IN ( c_bind_kind1, c_bind_kind2 )
             OR
             /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
             --item.hpl >= c_hpl_27
             c_x107d.code_key2 IS NOT NULL                    -- 仮拘束車種 または 2.7系の電池区分の品目
             /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
            )
      /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
      AND  SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT  code_key2
                                                    FROM  c_x107d
                                                   WHERE  ccn       = a105d.ccn
                                                     AND  mas_loc   = c_mas_loc_all
                                                     AND  code_key1 = c_codekey1_zone_d    -- Dゾーンの品目
                                                )
      /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
      /* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
      --/* 2015-05-12  FW)YONEYAMA  add-start     V1.010 */
      ---- 暫定対応  区分明細マスタに登録されているスタック品番・EV品番は除く
      --AND   (
      --           zv_c_u222d.item              -- 品番
      --         , zv_c_u222d.revision          -- 版数
      --      ) NOT IN
      --      ( SELECT  DISTINCT
      --            free_alpha6    -- スタック品番
      --          , free_alpha2    -- スタック版数
      --        FROM
      --          c_a120d
      --        WHERE
      --              ccn    = x_ccn
      --          AND div_no = c_stack_div_no
      --      )
      --AND   (
      --           zv_c_u222d.item              -- 品番
      --         , zv_c_u222d.revision          -- 版数
      --      ) NOT IN
      --      ( SELECT  DISTINCT
      --            free_alpha8    -- EV品番
      --          , free_alpha9    -- EV版数
      --        FROM
      --          c_a120d
      --        WHERE
      --              ccn    = x_ccn
      --          AND div_no = c_stack_div_no
      --      )
      --/* 2015-05-12  FW)YONEYAMA  add-end       V1.010 */
      /* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */
    GROUP BY
           zv_c_u222d.ccn
         , zv_c_u222d.budget_group
         , zv_c_u222d.line
         , zv_c_u222d.prod_date
         , zv_c_u222d.item
         , zv_c_u222d.revision
         , NVL( zv_c_u222d.cus_buy_loc, c_glovia_null_string)
         , NVL( zv_c_u222d.cus_rev, c_glovia_null_string)
         , zv_c_u222d.issue_num
         , c_e107d.item
         , c_e107d.revision
         , c_e107d.bind_kind
         /* 2014-12-15  FW)YONEYAMA  update-start  V1.003 */
         --, c_e107d.bind_qty
         , zv_c_u222d.bind_qty
         /* 2014-12-15  FW)YONEYAMA  update-end    V1.003 */
         , c_e107d.bef_bind_qty
         --, c_e107d.budget_group_to
         , c_x113d.mas_loc
         , item_ccn.stock_um
         , item_ccn.buy_um
         , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
             THEN
               NULL
             ELSE
               CASE WHEN um_itm.um_itm_scalar IS NULL
                 THEN
                   NVL( um_gen.um_scalar, c_nvl_default1 )
                 ELSE
                   um_itm.um_itm_scalar
               END
           END
         /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
         , item.hpl
         /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
         /* 2015-04-27  FW)YONEYAMA  add-start     V1.009 */
         , SUBSTR( hpl.user_alpha3,1, 4)
         , CASE WHEN c_x107d.code_key2 IS NOT NULL
             THEN  c_flg_y
             ELSE  NULL
           END
         /* 2015-04-27  FW)YONEYAMA  add-end       V1.009 */
    ORDER BY
           zv_c_u222d.ccn
         , zv_c_u222d.budget_group
         , c_e107d.bind_kind DESC     -- 2(仮拘束)→1(再拘束)の順で処理をさせる
         , zv_c_u222d.prod_date
         , zv_c_u222d.issue_num
         , zv_c_u222d.item
         , zv_c_u222d.revision
    ;

  -----------------------------------------------------------
  -- 正展開されたTBL(スタック品番取得)
  -----------------------------------------------------------
  CURSOR cur_s_mlbom1(
      x_ccn         VARCHAR2
    , x_process_id  VARCHAR2
  )
  IS
    SELECT s_mlbom.item      AS item
         , s_mlbom.revision  AS revision
         , item.type_        AS type_
         , item_ccn.stock_um AS stock_um
         , item_ccn.buy_um   AS buy_um
         , SUM( s_mlbom.qty) AS qty
         , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
             THEN
               NULL
             ELSE
               CASE WHEN um_itm.um_itm_scalar IS NULL
                 THEN
                   NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
                 ELSE
                   um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
               END
           END AS scalar
      FROM s_mlbom
        INNER JOIN item_ccn                                     -- [品目マスタ]
          ON   item_ccn.ccn      = x_ccn
          AND  item_ccn.item     = s_mlbom.item
          AND  item_ccn.revision = s_mlbom.revision
        INNER JOIN item                                         -- [品目カタログ]
          ON   item.item     = item_ccn.item
          AND  item.revision = item_ccn.revision
        INNER JOIN c_a105d  a105d                               -- [外付品目マスタ]
          ON   a105d.ccn      = item_ccn.ccn
          AND  a105d.item     = item_ccn.item
          AND  a105d.revision = item_ccn.revision
        LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
          ON   um_itm.item       = item_ccn.item
          AND  um_itm.revision   = item_ccn.revision
          AND  um_itm.um_itm_in  = item_ccn.stock_um
          AND  um_itm.um_itm_out = item_ccn.buy_um
        LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
          ON   um_gen.um_in      = item_ccn.stock_um
          AND  um_gen.um_out     = item_ccn.buy_um
      WHERE s_mlbom.process_id = x_process_id
        AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
        AND item_ccn.make = c_naisaku
        AND SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT code_key2
                                                    FROM c_x107d
                                                   WHERE ccn       = a105d.ccn
                                                     AND mas_loc   = c_mas_loc_all
                                                     /* 2015-06-30  FW)YONEYAMA  update-start  V1.013 */
                                                     --/* 2015-02-11  FW)YONEYAMA  update-start  V1.006 */
                                                     ----AND code_key1 = c_codekey1_zone_c
                                                     --AND code_key1 IN ( c_codekey1_zone_c, c_codekey1_zone_d )
                                                     --/* 2015-02-11  FW)YONEYAMA  update-end    V1.006 */
                                                     AND code_key1 IN ( c_codekey1_zone_c, c_codekey1_zone_d, c_codekey1_zone_d_stack)
                                                     /* 2015-06-30  FW)YONEYAMA  update-end    V1.013 */
                                                )
      GROUP BY
          s_mlbom.item
        , s_mlbom.revision
        , item.type_
        , item_ccn.stock_um
        , item_ccn.buy_um
        , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
            THEN
              NULL
            ELSE
              CASE WHEN um_itm.um_itm_scalar IS NULL
                THEN
                  NVL( um_gen.um_scalar, c_nvl_default1 )
                ELSE
                  um_itm.um_itm_scalar
              END
          END
      ORDER BY
          s_mlbom.item
        , s_mlbom.revision
        , item.type_
    ;

  -----------------------------------------------------------
  -- 正展開されたTBL(モジュール品番取得)
  -----------------------------------------------------------
  CURSOR cur_s_mlbom2(
      x_ccn         VARCHAR2
    , x_process_id  VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
    --/* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
    --, x_hpl         VARCHAR2
    --/* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
    , x_np27_flg    VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
  )
  IS
    SELECT s_mlbom.item      AS item
         , s_mlbom.revision  AS revision
         , item.type_        AS type_
         , item_ccn.stock_um AS stock_um
         , item_ccn.buy_um   AS buy_um
         , SUM( s_mlbom.qty) AS qty
         , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
             THEN
               NULL
             ELSE
               CASE WHEN um_itm.um_itm_scalar IS NULL
                 THEN
                   NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
                 ELSE
                   um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
               END
           END AS scalar
      FROM s_mlbom
        INNER JOIN item_ccn                                     -- [品目マスタ]
          ON   item_ccn.ccn      = x_ccn
          AND  item_ccn.item     = s_mlbom.item
          AND  item_ccn.revision = s_mlbom.revision
        INNER JOIN item                                         -- [品目カタログ]
          ON   item.item     = item_ccn.item
          AND  item.revision = item_ccn.revision
        INNER JOIN c_a105d  a105d
          ON   a105d.ccn      = item_ccn.ccn         -- 会社コード
          AND  a105d.item     = item_ccn.item        -- 品目
          AND  a105d.revision = item_ccn.revision    -- 版数
        LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
          ON   um_itm.item       = item_ccn.item
          AND  um_itm.revision   = item_ccn.revision
          AND  um_itm.um_itm_in  = item_ccn.stock_um
          AND  um_itm.um_itm_out = item_ccn.buy_um
        LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
          ON   um_gen.um_in      = item_ccn.stock_um
          AND  um_gen.um_out     = item_ccn.buy_um
      WHERE s_mlbom.process_id = x_process_id
        AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
        AND item_ccn.make = c_naisaku
        /* 2014-12-15  FW)YONEYAMA  update-start  V1.003 */
        --AND SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
        --                                            FROM c_x107d
        --                                           WHERE ccn       = a105d.ccn
        --                                             AND mas_loc   = c_mas_loc_all
        --                                             AND code_key1 = c_codekey1_zone_b
        --                                        ) -- Ｂゾーンの品目
        AND  SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT code_key2
                                                       FROM c_x107d
                                                      WHERE ccn       = x_ccn
                                                        AND mas_loc   = c_mas_loc_all
                                                        /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
                                                        --AND code_key1 = CASE WHEN x_hpl >= c_hpl_27
                                                        AND code_key1 = CASE WHEN x_np27_flg = c_flg_y
                                                        /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
                                                                          THEN  c_codekey1_zone_c    -- 2.7系のモジュールはCゾーンで取得
                                                                          ELSE  c_codekey1_zone_b    -- 2.2系のモジュールはBゾーンで取得
                                                                        END
                                                  )
        /* 2014-12-15  FW)YONEYAMA  update-end    V1.003 */
      GROUP BY
          s_mlbom.item
        , s_mlbom.revision
        , item.type_
        , item_ccn.stock_um
        , item_ccn.buy_um
        , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
            THEN
              NULL
            ELSE
              CASE WHEN um_itm.um_itm_scalar IS NULL
                THEN
                  NVL( um_gen.um_scalar, c_nvl_default1 )
                ELSE
                  um_itm.um_itm_scalar
              END
          END
      ORDER BY
          s_mlbom.item
        , s_mlbom.revision
    ;

/* 2015-02-06  FW)YONEYAMA  add-start     V1.005 */
  -----------------------------------------------------------
  -- 正展開されたTBL(モジュール品番・理論在庫取得)
  -----------------------------------------------------------
  CURSOR cur_s_mlbom2_qty(
      x_ccn           VARCHAR2
    , x_budget_group  VARCHAR2
    , x_ym            VARCHAR2
    , x_process_id    VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
    --, x_hpl         VARCHAR2
    , x_np27_flg      VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
  )
  IS
    /* 2015-02-19  FW)YONEYAMA  update-start  V1.007 */
    --SELECT
    --    s_mlbom.item      AS item
    --  , s_mlbom.revision  AS revision
    --  /* 2015-02-11  FW)YONEYAMA  add-start     V1.006 */
    --  , s_mlbom.alt       AS alt
    --  /* 2015-02-11  FW)YONEYAMA  add-end       V1.006 */
    --  , item.type_        AS type_
    --  , item_ccn.stock_um AS stock_um
    --  , item_ccn.buy_um   AS buy_um
    --  , SUM( s_mlbom.qty) AS qty
    --  , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
    --      THEN
    --        NULL
    --      ELSE
    --        CASE WHEN um_itm.um_itm_scalar IS NULL
    --          THEN
    --            NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
    --          ELSE
    --            um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
    --        END
    --    END AS scalar
    --  , NVL( e215d.qty, 0 )        AS module_qty    -- モジュールの理論在庫数
    --  , RANK()
    --      OVER ( ORDER BY
    --             /* 2015-02-11  FW)YONEYAMA  update-start  V1.006 */
    --             --  s_mlbom.item
    --             --, s_mlbom.revision
    --                 s_mlbom.alt  ASC
    --               , s_mlbom.item ASC
    --               , s_mlbom.revision    DESC
    --             /* 2015-02-11  FW)YONEYAMA  update-end    V1.006 */
    --           ) AS num
    --FROM
    --  s_mlbom
    --    INNER JOIN  item_ccn                                     -- [品目マスタ]
    --      ON   item_ccn.ccn      = x_ccn
    --      AND  item_ccn.item     = s_mlbom.item
    --      AND  item_ccn.revision = s_mlbom.revision
    --    LEFT OUTER JOIN  item                                    -- [品目カタログ]
    --      ON   item.item     = item_ccn.item
    --      AND  item.revision = item_ccn.revision
    --    LEFT OUTER JOIN  c_a105d  a105d
    --      ON   a105d.ccn      = item_ccn.ccn
    --      AND  a105d.item     = item_ccn.item
    --     AND  a105d.revision = item_ccn.revision
    --    LEFT OUTER JOIN  um_itm_s  um_itm                        -- [品目単位換算マスタ]
    --      ON   um_itm.item       = item_ccn.item
    --      AND  um_itm.revision   = item_ccn.revision
    --      AND  um_itm.um_itm_in  = item_ccn.stock_um
    --      AND  um_itm.um_itm_out = item_ccn.buy_um
    --    LEFT OUTER JOIN  um_gen_s  um_gen                        -- [一般単位換算マスタ]
    --      ON   um_gen.um_in      = item_ccn.stock_um
    --      AND  um_gen.um_out     = item_ccn.buy_um
    --    LEFT OUTER JOIN  c_e215d  e215d                          -- [理論在庫]
    --      ON   e215d.ccn          = x_ccn
    --      AND  e215d.budget_group = x_budget_group
    --      AND  e215d.stock_ym     = x_ym
    --      AND  e215d.item         = s_mlbom.item
    --      AND  e215d.revision     = s_mlbom.revision
    --  WHERE s_mlbom.process_id = x_process_id
    --    AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
    --    AND item_ccn.make = c_naisaku
    --    AND  SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT code_key2
    --                                                   FROM c_x107d
    --                                                  WHERE ccn       = x_ccn
    --                                                    AND mas_loc   = c_mas_loc_all
    --                                                    AND code_key1 = CASE WHEN x_hpl >= c_hpl_27
    --                                                                      THEN  c_codekey1_zone_c    -- 2.7系のモジュールはCゾーンで取得
    --                                                                      ELSE  c_codekey1_zone_b    -- 2.2系のモジュールはBゾーンで取得
    --                                                                    END
    --                                              )
    --  GROUP BY
    --      s_mlbom.item
    --    , s_mlbom.revision
    --    /* 2015-02-11  FW)YONEYAMA  add-start     V1.006 */
    --    , s_mlbom.alt
    --    /* 2015-02-11  FW)YONEYAMA  add-end       V1.006 */
    --    , item.type_
    --    , item_ccn.stock_um
    --    , item_ccn.buy_um
    --    , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
    --        THEN
    --          NULL
    --        ELSE
    --          CASE WHEN um_itm.um_itm_scalar IS NULL
    --            THEN
    --              NVL( um_gen.um_scalar, c_nvl_default1 )
    --            ELSE
    --              um_itm.um_itm_scalar
    --          END
    --      END
    --    , NVL( e215d.qty, 0 )
    --  ORDER BY
    --    NVL( e215d.qty, 0 ) DESC
    SELECT
        s_mlbom_work.item       AS item
      , s_mlbom_work.revision   AS revision
      , s_mlbom_work.alt        AS alt
      , s_mlbom_work.type_      AS type_
      , s_mlbom_work.stock_um   AS stock_um
      , s_mlbom_work.buy_um     AS buy_um
      , s_mlbom_work.qty        AS qty
      , s_mlbom_work.scalar     AS scalar
      , s_mlbom_work.module_qty AS module_qty
      , s_mlbom_work.num        AS num
    FROM
      (
        SELECT
            s_mlbom.item      AS item
          , s_mlbom.revision  AS revision
          , s_mlbom.alt       AS alt
          , item.type_        AS type_
          , item_ccn.stock_um AS stock_um
          , item_ccn.buy_um   AS buy_um
          , SUM( s_mlbom.qty) AS qty
          , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
              THEN
                NULL
              ELSE
                CASE WHEN um_itm.um_itm_scalar IS NULL
                  THEN
                    NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
                  ELSE
                    um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
                END
            END AS scalar
          , NVL( e215d.qty, 0 )        AS module_qty    -- モジュールの理論在庫数
          , RANK()
              OVER ( ORDER BY
                         NVL( e215d.user_num1, 0 ) DESC
                       , s_mlbom.alt       ASC
                       , s_mlbom.item      DESC
                       , s_mlbom.revision  DESC
                   ) AS num
        FROM
          s_mlbom
            INNER JOIN  item_ccn                                     -- [品目マスタ]
              ON   item_ccn.ccn      = x_ccn
              AND  item_ccn.item     = s_mlbom.item
              AND  item_ccn.revision = s_mlbom.revision
            INNER JOIN  item                                         -- [品目カタログ]
              ON   item.item     = item_ccn.item
              AND  item.revision = item_ccn.revision
            INNER JOIN  c_a105d  a105d                               -- [外付品目マスタ]
              ON   a105d.ccn      = item_ccn.ccn
              AND  a105d.item     = item_ccn.item
              AND  a105d.revision = item_ccn.revision
            LEFT OUTER JOIN  um_itm_s  um_itm                        -- [品目単位換算マスタ]
              ON   um_itm.item       = item_ccn.item
              AND  um_itm.revision   = item_ccn.revision
              AND  um_itm.um_itm_in  = item_ccn.stock_um
              AND  um_itm.um_itm_out = item_ccn.buy_um
            LEFT OUTER JOIN  um_gen_s  um_gen                        -- [一般単位換算マスタ]
              ON   um_gen.um_in      = item_ccn.stock_um
              AND  um_gen.um_out     = item_ccn.buy_um
            LEFT OUTER JOIN                                          -- [理論在庫]
              ( SELECT
                    e215d.ccn
                  , e215d.budget_group
                  , e215d.stock_ym
                  , e215d.item
                  , e215d.revision
                  , e215d.qty
                  , e215d.user_num1
                FROM
                  c_e215d e215d
                WHERE
                       e215d.ccn          = x_ccn
                  AND  e215d.budget_group = x_budget_group
                  AND  e215d.stock_ym     = x_ym
              ) e215d
              ON
                    e215d.item     = s_mlbom.item
                AND e215d.revision = s_mlbom.revision
          WHERE s_mlbom.process_id = x_process_id
            AND  LVL_ > c_level_zero                                -- 正展開対象となった品目は除外する。
            AND  item_ccn.make = c_naisaku
            AND  SUBSTR( a105d.user_alpha1 , 1, 4) IN ( SELECT code_key2
                                                           FROM c_x107d
                                                          WHERE ccn       = x_ccn
                                                            AND mas_loc   = c_mas_loc_all
                                                            /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
                                                            --AND code_key1 = CASE WHEN x_hpl >= c_hpl_27
                                                            AND code_key1 = CASE WHEN x_np27_flg = c_flg_y
                                                            /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
                                                                              THEN  c_codekey1_zone_c    -- 2.7系のモジュールはCゾーンで取得
                                                                              ELSE  c_codekey1_zone_b    -- 2.2系のモジュールはBゾーンで取得
                                                                            END
                                                      )
          GROUP BY
              s_mlbom.item
            , s_mlbom.revision
            , s_mlbom.alt
            , item.type_
            , item_ccn.stock_um
            , item_ccn.buy_um
            , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
                THEN
                  NULL
                ELSE
                  CASE WHEN um_itm.um_itm_scalar IS NULL
                    THEN
                      NVL( um_gen.um_scalar, c_nvl_default1 )
                    ELSE
                      um_itm.um_itm_scalar
                  END
              END
            , NVL( e215d.qty, 0 )
            , NVL( e215d.user_num1, 0 )
      ) s_mlbom_work
    WHERE
      s_mlbom_work.num = 1
    ;
    /* 2015-02-19  FW)YONEYAMA  update-end   V1.007 */
/* 2015-02-06  FW)YONEYAMA  add-end       V1.005 */

/* 2015-02-06  FW)YONEYAMA  del-start     V1.005 */
  -----------------------------------------------------------
  -- 正展開されたTBL(拘束部材取得)
  -----------------------------------------------------------
  --CURSOR cur_s_mlbom3(
  --    x_ccn         VARCHAR2
  --  , x_process_id  VARCHAR2
  --)
  --IS
  --  SELECT s_mlbom.item      AS item
  --       , s_mlbom.revision  AS revision
  --       , item_ccn.stock_um AS stock_um
  --       , item_ccn.buy_um   AS buy_um
  --       , SUM( s_mlbom.qty) AS qty
  --       , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
  --           THEN
  --             NULL
  --           ELSE
  --             CASE WHEN um_itm.um_itm_scalar IS NULL
  --               THEN
  --                 NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
  --               ELSE
  --                 um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
  --             END
  --         END AS scalar
  --       --, CASE WHEN c_x107d.code_key1 = c_codekey1_zone_b
  --       --        AND item_ccn.make     = c_naisaku
  --       --       THEN c_flg_y
  --       --       ELSE c_flg_n
  --       --  END AS saikousoku
  --    FROM s_mlbom
  --      INNER JOIN item_ccn                                     -- [品目マスタ]
  --        ON   item_ccn.ccn      = x_ccn
  --        AND  item_ccn.item     = s_mlbom.item
  --        AND  item_ccn.revision = s_mlbom.revision
  --      LEFT OUTER JOIN c_a105d  a105d
  --        ON   a105d.ccn      = item_ccn.ccn         -- 会社コード
  --        AND  a105d.item     = item_ccn.item        -- 品目
  --        AND  a105d.revision = item_ccn.revision    -- 版数
  --      --LEFT OUTER JOIN c_x107d                      -- Ｂゾーンの品目
  --      --  ON  c_x107d.ccn       = a105d.ccn
  --      --  AND c_x107d.mas_loc   = c_mas_loc_all
  --      --  AND c_x107d.code_key1 = c_codekey1_zone_b
  --      --  AND c_x107d.code_key2 = SUBSTR( a105d.user_alpha1 , 1, 4)
  --      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
  --        ON   um_itm.item       = item_ccn.item
  --        AND  um_itm.revision   = item_ccn.revision
  --        AND  um_itm.um_itm_in  = item_ccn.stock_um
  --        AND  um_itm.um_itm_out = item_ccn.buy_um
  --      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
  --        ON   um_gen.um_in      = item_ccn.stock_um
  --        AND  um_gen.um_out     = item_ccn.buy_um
  --    WHERE s_mlbom.process_id = x_process_id
  --      AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
  --      AND item_ccn.make = c_naisaku
  --      AND item_ccn.make <> c_naisaku                          -- 材料のみ取得する
  --    GROUP BY
  --         s_mlbom.item
  --       , s_mlbom.revision
  --       , item_ccn.stock_um
  --       , item_ccn.buy_um
  --       , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
  --           THEN
  --             NULL
  --           ELSE
  --             CASE WHEN um_itm.um_itm_scalar IS NULL
  --               THEN
  --                 NVL( um_gen.um_scalar, c_nvl_default1 )
  --               ELSE
  --                 um_itm.um_itm_scalar
  --             END
  --         END
  --       --, CASE WHEN c_x107d.code_key1 = c_codekey1_zone_b
  --       --        AND item_ccn.make     = c_naisaku
  --       --       THEN c_flg_y
  --       --       ELSE c_flg_n
  --       --  END
  --    ORDER BY
  --        s_mlbom.item
  --      , s_mlbom.revision
  --  ;
/* 2015-02-06  FW)YONEYAMA  del-end       V1.005 */


  --TYPE type_x_ccn IS TABLE OF c_u222d.ccn%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_ccn IS TABLE OF type_x_ccn       INDEX BY VARCHAR2(99);
  --g_val_ccn  type_y_ccn;

  --TYPE type_x_budget_group IS TABLE OF c_u222d.budget_group%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_budget_group IS TABLE OF type_x_budget_group       INDEX BY VARCHAR2(99);
  --g_val_budget_group  type_y_budget_group;

  --TYPE type_x_line IS TABLE OF c_u222d.line%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_line IS TABLE OF type_x_line       INDEX BY VARCHAR2(99);
  --g_val_line  type_y_line;

  --TYPE type_x_prod_date IS TABLE OF c_u222d.prod_date%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_prod_date IS TABLE OF type_x_prod_date       INDEX BY VARCHAR2(99);
  --g_val_prod_date  type_y_prod_date;

  --TYPE type_x_bind_item IS TABLE OF c_e107d.item%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_bind_item IS TABLE OF type_x_bind_item  INDEX BY VARCHAR2(99);
  --g_val_bind_item  type_y_bind_item;

  --TYPE type_x_bind_revision IS TABLE OF c_e107d.revision%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_bind_revision IS TABLE OF type_x_bind_revision  INDEX BY VARCHAR2(99);
  --g_val_bind_revision  type_y_bind_revision;

  --TYPE type_x_mas_loc IS TABLE OF c_x113d.mas_loc%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_mas_loc IS TABLE OF type_x_mas_loc       INDEX BY VARCHAR2(99);
  --g_val_mas_loc  type_y_mas_loc;

  --TYPE type_x_stock_um IS TABLE OF item_ccn.stock_um%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_stock_um IS TABLE OF type_x_stock_um        INDEX BY VARCHAR2(99);
  --g_val_stock_um  type_y_stock_um;

  --TYPE type_x_buy_um IS TABLE OF item_ccn.buy_um%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_buy_um IS TABLE OF type_x_buy_um        INDEX BY VARCHAR2(99);
  --g_val_buy_um  type_y_buy_um;

  --TYPE type_x_stock_qty IS TABLE OF c_c206d.stock_qty%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_stock_qty IS TABLE OF type_x_stock_qty       INDEX BY VARCHAR2(99);
  --g_val_stock_qty  type_y_stock_qty;

  --TYPE type_x_bind_qty IS TABLE OF c_e107d.bind_qty%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_bind_qty IS TABLE OF type_x_bind_qty       INDEX BY VARCHAR2(99);
  --g_val_bind_qty  type_y_bind_qty;

  --TYPE type_x_bef_bind_qty IS TABLE OF c_e107d.bef_bind_qty%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_bef_bind_qty IS TABLE OF type_x_bef_bind_qty       INDEX BY VARCHAR2(99);
  --g_val_bef_bind_qty  type_y_bef_bind_qty;

  --TYPE type_x_budget_group_to IS TABLE OF c_e107d.budget_group_to%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_budget_group_to IS TABLE OF type_x_budget_group_to       INDEX BY VARCHAR2(99);
  --g_val_budget_group_to  type_y_budget_group_to;

  --TYPE type_x_issue_num IS TABLE OF c_u222d.issue_num%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_issue_num IS TABLE OF type_x_issue_num       INDEX BY VARCHAR2(99);
  --g_val_issue_num  type_y_issue_num;

  --TYPE type_x_scalar IS TABLE OF um_itm_s.um_itm_scalar%TYPE INDEX BY VARCHAR2(3);
  --TYPE type_y_scalar IS TABLE OF type_x_scalar               INDEX BY VARCHAR2(99);
  --g_val_scalar  type_y_scalar;

  --TYPE type_x_fst_module_item IS TABLE OF s_mlbom.item%TYPE       INDEX BY VARCHAR2(3);
  --TYPE type_y_fst_module_item IS TABLE OF type_x_fst_module_item  INDEX BY VARCHAR2(99);
  --g_val_fst_module_item  type_y_fst_module_item;

  --TYPE type_x_fst_module_revision IS TABLE OF s_mlbom.revision%TYPE       INDEX BY VARCHAR2(3);
  --TYPE type_y_fst_module_revision IS TABLE OF type_x_fst_module_revision  INDEX BY VARCHAR2(99);
  --g_val_fst_module_revision  type_y_fst_module_revision;

  --TYPE type_x_module_stack_cnt IS TABLE OF NUMBER(12)               INDEX BY VARCHAR2(3);
  --TYPE type_y_module_stack_cnt IS TABLE OF type_x_module_stack_cnt  INDEX BY VARCHAR2(99);
  --g_val_module_stack_cnt  type_y_module_stack_cnt;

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

  -- Ｄゾーンのゾーンコード取得
  PROCEDURE pr_get_zonecode_d(
    p_ccn            IN  VARCHAR2
  );

  /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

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

/*
  -- 仮拘束車種(再拘束含む)処理
  FUNCTION fn_proc_restraint(
    p_ccn                 IN  VARCHAR2
  ) RETURN NUMBER;
*/

  -- 仮拘束車種処理
  FUNCTION fn_proc_restraint1(
    p_ccn                 IN  VARCHAR2
  ) RETURN NUMBER;

  -- 作業日報出庫指示情報削除
  --PROCEDURE pr_delete_u236d(
  --  p_ccn                 IN  VARCHAR2
  --);

  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
    p_ccn                 IN  VARCHAR2
  );

  /* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
  --/* 2015-02-23  FW)YONEYAMA  add-start     V1.008 */
  ---- 作業日報出庫指示情報作成※暫定対応
  --PROCEDURE pr_add_u236d(
  --  p_ccn                 IN  VARCHAR2
  --);
  --/* 2015-02-23  FW)YONEYAMA  add-end       V1.008 */
  /* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */

  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  );

  -- 仮拘束車種(再拘束含む)処理
  --FUNCTION fn_proc_restraint2(
  --  p_ccn                 IN  VARCHAR2
  --, p_budget_group        IN  VARCHAR2
  --) RETURN NUMBER;

  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
    p_ccn                 IN  VARCHAR2
  );

  -- 生産実績（仮拘束・スタック）追加、更新処理
  PROCEDURE pr_regist_e205d(
    p_e205d     IN  c_e205d%ROWTYPE
  );

  -- 理論在庫更新処理
  PROCEDURE pr_regist_e215d(
    p_flg       IN  NUMBER
  , p_e215d     IN  c_e215d%ROWTYPE
  );

  -- PEVE入出庫履歴追加処理
  PROCEDURE pr_regist_c206d(
    p_c206d     IN  c_c206d%ROWTYPE
  );

  -- 作業日報出庫指示情報追加処理
  --PROCEDURE pr_regist_u236d(
  --  p_u236d     IN  c_u236d%ROWTYPE
  --);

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

  -- ROUNDUP(切り上げ)
  FUNCTION fn_roundup(
    p_num   IN NUMBER
  , p_place IN INTEGER
  ) RETURN NUMBER;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 日報正規テーブル反映（パック）処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0322q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0322q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_log_file_name       VARCHAR2(512);            -- ログファイル名
  v_ret_code            NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_e0322q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.016 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.016 */

  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date( p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_jobcode, p_execute_datetime, p_log_directory, p_ccn);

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

END fn_e0322q_main;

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
  v_save_active_proc  CHAR(30);                   -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理（処理対象データが1件以上ある場合のみ後続処理を実行）
  IF( fn_regist_target12( p_ccn) > 0) THEN

    -- Ｄゾーンのゾーンコード取得
    pr_get_zonecode_d( p_ccn);

    /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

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

/*
    -- 仮拘束車種(再拘束含む)処理
    IF fn_proc_restraint( p_ccn) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
*/

    -- 作業日報出庫指示情報削除
    --pr_delete_u236d( p_ccn);

    -- 仮拘束車種処理
    IF fn_proc_restraint1( p_ccn) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;

    -- 不良・ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn);

    /* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
    --/* 2015-02-23  FW)YONEYAMA  add-start     V1.008 */
    ----- 作業日報出庫指示情報追加  ※暫定処理
    --pr_add_u236d( p_ccn);
    --/* 2015-02-23  FW)YONEYAMA  add-end       V1.008 */
    /* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */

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
    zv_c_u220d    -- <作業日報ヘッダ（パック・生産）>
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
  g_buffer  := '連携フラグ更新件数(生産)　1(連携)→2(反映処理中)：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 連携フラグが連携対象になっているレコードを反映処理中に更新
  UPDATE
    zv_c_u267d    -- <作業日報ヘッダ（パック・稼働）>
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
  g_buffer  := '連携フラグ更新件数(稼働)　1(連携)→2(反映処理中)：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_target12;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : Ｄゾーンのゾーンコード取得
  概要   : 汎用マスタからＤゾーンのゾーンコード取得する。
  名前   : pr_get_zonecode_d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_zonecode_d(
    p_ccn            IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_zonecode_d';

  -- Ｄゾーンのゾーンコードを取得
  SELECT code_key2 INTO g_zone_d
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_codekey1_zone_d
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN
    --  汎用マスタ取得エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    RAISE;

END pr_get_zonecode_d;


/* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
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
                   zv_c_u267d  b     -- [作業日報ヘッダ(パック・稼働)]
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
          || '        zv_c_u267d  b '        -- [作業日報ヘッダ(パック・稼働)]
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
/* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを日報ヘッダ（正規）へ追加または更新する。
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
  v_rec_num                 NUMBER(10);                  -- 追加・更新件数
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';

  -- 日報ヘッダ[C_E201D]へ追加または更新
  MERGE INTO c_e201d e201d
    USING (
      SELECT
          u220d.ccn                                      -- 会社コード
        , u220d.budget_group                             -- 予算単位コード
        , u220d.line                                     -- ラインコード
        , u220d.prod_date                                -- 生産日
        , SUM( NVL( u225d.tact, 0)) AS tact              -- タクト
        , COUNT( u225d.tact) AS row_count                -- 取得件数
      FROM
        zv_c_u220d  u220d      -- <作業日報ヘッダ（パック・生産）>
        INNER JOIN
          zv_c_u225d  u225d    -- <作業日報車種別生産実績情報（パック）>
          ON
                u225d.ccn          = u220d.ccn           -- 会社コード
            AND u225d.budget_group = u220d.budget_group  -- 予算単位コード
            AND u225d.line         = u220d.line          -- ラインコード
            AND u225d.prod_date    = u220d.prod_date     -- 生産日
      WHERE
             u220d.ccn       = p_ccn                     -- 会社コード
        AND  u220d.link_flg  = c_edit_target             -- 連携フラグ
      GROUP BY
          u220d.ccn                                      -- 会社コード
        , u220d.budget_group                             -- 予算単位コード
        , u220d.line                                     -- ラインコード
        , u220d.prod_date                                -- 生産日
    ) data
    ON(
          e201d.ccn          = data.ccn                  -- 会社コード
      AND e201d.budget_group = data.budget_group         -- 予算単位コード
      AND e201d.line         = data.line                 -- ラインコード
      AND e201d.prod_date    = data.prod_date            -- 生産日
    )
  WHEN MATCHED THEN
    UPDATE SET
        mach_capa      = ROUND(data.tact / data.row_count, 2)         -- 設備能力【タクト(秒/台)の合計÷取得件数】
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
      , ROUND(data.tact / data.row_count, 2)             -- 設備能力【タクト(秒/台)の合計÷取得件数】
      , c_glovia_null_string                             -- ユーザ英字１
      , c_glovia_null_string                             -- ユーザ英字２
      , c_glovia_null_string                             -- ユーザ英字３
      , c_glovia_default_number                          -- ユーザ数字１
      , c_glovia_default_number                          -- ユーザ数字２
      , c_glovia_default_number                          -- ユーザ数字３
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
  v_rec_num := SQL%ROWCOUNT;
  g_buffer  := '日報ヘッダ[C_E201D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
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
  概要   : 処理対象取得（設備稼働実績/勤務時間）で取得したデータを
           設備稼働実績（正規）へ追加または更新する。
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

  v_bind_ccn                c_u267d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u267d.link_flg%type;              -- バインド変数（連携フラグ）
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
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u267d
                   WHERE  zv_c_u267d.ccn          = c_e203d.ccn
                   AND    zv_c_u267d.budget_group = c_e203d.budget_group
                   AND    zv_c_u267d.line         = c_e203d.line
                   AND    zv_c_u267d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u267d.ccn          = p_ccn
                   AND    zv_c_u267d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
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
           ||'             zv_c_u267d  u267d '                            -- <作業日報ヘッダ（パック・稼働）>
           ||'             INNER JOIN '
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u267d.ccn '                     -- 会社コード
           ||'                 AND get_tbl.budget_group = u267d.budget_group '            -- 予算単位コード
           ||'                 AND get_tbl.line         = u267d.line '                    -- ラインコード
           ||'                 AND get_tbl.prod_date    = u267d.prod_date '               -- 生産日
           ||'           WHERE '
           ||'                 u267d.ccn                = :v_bind_pos02 '                 -- 会社コード（バインド変数２)
           ||'             AND u267d.link_flg           = :v_bind_pos03 '                 -- 連携フラグ（バインド変数３)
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
           ||'       e203d.time                         = e203d.time + data.time '         -- 時間。加算する。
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
           ||'     , ' || c_glovia_default_number                -- ユーザ数字１
           ||'     , ' || c_glovia_default_number                -- ユーザ数字２
           ||'     , ' || c_glovia_default_number                -- ユーザ数字３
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
  g_buffer := '設備稼働実績[C_E203D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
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
  概要   : 処理対象取得（設備稼働実績/勤務時間）で取得したデータを
           勤務時間実績（正規）へ追加または更新する。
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
          u221d.ccn                                                 -- 会社コード
        , u221d.budget_group                                        -- 予算単位コード
        , u221d.line                                                -- ラインコード
        , u221d.prod_date                                           -- 生産日
        , SUM( u221d.total_mov_time01) AS total_mov_time01          -- 総可動時間01（分）
        , SUM( u221d.total_mov_time02) AS total_mov_time02          -- 総可動時間02（分）
        , SUM( u221d.total_mov_time03) AS total_mov_time03          -- 総可動時間03（分）
        , SUM( u221d.total_mov_time04) AS total_mov_time04          -- 総可動時間04（分）
        , SUM( u221d.total_mov_time05) AS total_mov_time05          -- 総可動時間05（分）
      FROM
        zv_c_u267d  u267d        -- <作業日報ヘッダ（パック・稼働）>
          INNER JOIN
            zv_c_u221d  u221d    -- <作業日報勤務別実績情報（パック）>
          ON
                u221d.ccn          = u267d.ccn                      -- 会社コード
            AND u221d.budget_group = u267d.budget_group             -- 予算単位コード
            AND u221d.line         = u267d.line                     -- ラインコード
            AND u221d.prod_date    = u267d.prod_date                -- 生産日
      WHERE
            u267d.ccn              = p_ccn                          -- 会社コード
        AND u267d.link_flg         = c_edit_target                  -- 連携フラグ
      GROUP BY
          u221d.ccn                                                 -- 会社コード
        , u221d.budget_group                                        -- 予算単位コード
        , u221d.line                                                -- ラインコード
        , u221d.prod_date                                           -- 生産日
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
      , c_glovia_default_number                                     -- ユーザ数字１
      , c_glovia_default_number                                     -- ユーザ数字２
      , c_glovia_default_number                                     -- ユーザ数字３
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
  g_buffer  := '勤務時間実績[C_E204D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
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
  v_save_active_proc       CHAR(30);                   -- 退避実行中プロシジャ名
  v_rec_num                NUMBER(10);                 -- 追加・更新件数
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
                   FROM   zv_c_u267d
                   WHERE  zv_c_u267d.ccn          = c_e205d.ccn
                   AND    zv_c_u267d.budget_group = c_e205d.budget_group
                   AND    zv_c_u267d.line         = c_e205d.line
                   AND    zv_c_u267d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u267d.ccn          = p_ccn
                   AND    zv_c_u267d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  ---------------------------
  -- peve入出庫履歴の削除
  ---------------------------
  DELETE
    FROM c_c206d
   WHERE (   ccn
           , budget_group
           , TO_CHAR( posting_date, 'YYYYMM')
         ) IN
         (
           SELECT DISTINCT
               ccn
             , budget_group
             , TO_CHAR( prod_date, 'YYYYMM')
            FROM
              zv_c_u267d
            WHERE
                  ccn      = p_ccn
              AND link_flg = c_edit_target
         )
     AND reason       IN ( c_reason_kn, c_reason_zs )
     ;

  -- 処理結果ログ出力
  g_buffer := '[peve入出庫履歴] 削除件数：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  ---------------------------
  -- 生産実績の削除(スタック実績)
  ---------------------------
   DELETE
     FROM  c_e205d
    WHERE (   c_e205d.ccn
            , c_e205d.budget_group
            /* 2015-06-10  FW)YONEYAMA  update-start  V1.012 */
            --, TO_CHAR( c_e205d.prod_date, 'YYYYMM')
            , c_e205d.prod_date
            , c_e205d.item
            , c_e205d.revision
          ) IN
          (
            SELECT
                a.ccn               -- 会社コード
              , a.budget_group      -- 予算単位コード
              , a.prod_date         -- 生産日
              , a.item              -- 品目
              , a.revision          -- 版数
            FROM
              c_e205d  a
              INNER JOIN c_a105d    -- [外付品目マスタ]
                ON   c_a105d.ccn         = a.ccn         -- 会社コード
                AND  c_a105d.item        = a.item        -- 品目
                AND  c_a105d.revision    = a.revision    -- 版数
            WHERE
              (   a.ccn
                , a.budget_group
                , TO_CHAR( a.prod_date, 'YYYYMM')
              ) IN
              (  SELECT DISTINCT
                     zv_c_u267d.ccn
                   , zv_c_u267d.budget_group
                   , TO_CHAR( zv_c_u267d.prod_date, 'YYYYMM')
                 FROM
                   zv_c_u267d
                 WHERE
                       zv_c_u267d.ccn      = p_ccn
                   AND zv_c_u267d.link_flg = c_edit_target
              )
              AND cus_buy_loc   = c_glovia_null_string     -- スタックの生産実績は 顧客品目番号が未設定のデータかつDゾーン中間完成品以外の品目
              AND SUBSTR( c_a105d.user_alpha1 , 1, 4) IN ( SELECT  code_key2
                                                             FROM  c_x107d
                                                            WHERE  ccn       = c_a105d.ccn
                                                              AND  mas_loc   = c_mas_loc_all
                                                              /* 2015-06-30  FW)YONEYAMA  update-start  V1.013 */
                                                              --/* 2015-02-11  FW)YONEYAMA  update-start  V1.006 */
                                                              ----AND code_key1 = c_codekey1_zone_c
                                                              --AND code_key1 IN ( c_codekey1_zone_c, c_codekey1_zone_d )
                                                              --/* 2015-02-11  FW)YONEYAMA  update-end    V1.006 */
                                                              AND code_key1 IN ( c_codekey1_zone_c, c_codekey1_zone_d, c_codekey1_zone_d_stack)
                                                              /* 2015-06-30  FW)YONEYAMA  update-end    V1.013 */
                                                         )
         )
         /* 2015-06-10  FW)YONEYAMA  update-end    V1.012 */
      /* 2015-02-23  FW)YONEYAMA  del-start     V1.008 */
      --AND item_type    <> c_glovia_null_string
      /* 2015-02-23  FW)YONEYAMA  del-end       V1.008 */
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D](スタック実績)削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL           --
  -------------------
  -- [生産実績]の追加・更新処理
  MERGE INTO c_e205d  e205d
    USING(
      SELECT
          u222d.ccn                                                 -- 会社コード
        , u222d.budget_group                                        -- 予算単位コード
        , u222d.line                                                -- ラインコード
        , u222d.prod_date                                           -- 生産日
        , u222d.item                                                -- 品目（品目番号）
        , u222d.revision                                            -- 版数（品目版数）
        , NVL( u222d.cus_buy_loc, c_glovia_null_string) AS cus_buy_loc          -- 顧客品目番号
        , NVL( u222d.cus_rev, c_glovia_null_string)     AS cus_rev              -- 顧客品目版数
        , u222d.issue_num                     AS type_memo          -- 通称（号口品番）

        /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
        , u222d.bind_qty                                            -- 拘束数
        /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */

        ,   SUM( NVL( u222d.discharge_test, 0) )
          - SUM( NVL( u222d.defective, 0) )   AS good_qty           -- 良品生産数（放電検査 - 不良）

        /* 2015-06-10  FW)YONEYAMA  update-start  V1.012 */
        --,   SUM( NVL( u222d.shipping, 0) )    AS delivery_qty       -- 引渡し数（出荷）
        , NVL( qty_data.qty, 0)               AS delivery_qty       -- 引渡し数（送り数）
        /* 2015-06-10  FW)YONEYAMA  update-end    V1.012 */

        /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
        , SUM( NVL( u222d.captive_use, 0)) AS trans_qty             -- 振替数
        , CASE WHEN tact_data.tact IS NULL
            THEN  NVL( tact_data_b.tact, 0)
            ELSE  tact_data.tact
          END                              AS tact                  -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

        /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
        , RANK()
          OVER ( PARTITION BY
                     u222d.ccn                    -- 会社コード
                   , u222d.budget_group           -- 予算単位コード
                   , u222d.line                   -- ラインコード
                   , u222d.prod_date              -- 生産日
                   , u222d.item                   -- 品目
                   , u222d.revision               -- 版数
                   /* 2015-07-06  FW)YONEYAMA  add-start     V1.014 */
                   , NVL( u222d.issue_num, c_glovia_null_string)   -- 車種コード
                   , NVL( u222d.bind_qty, 0)                       -- 拘束数
                   /* 2015-07-06  FW)YONEYAMA  add-end       V1.014 */
                 ORDER BY
                     NVL( u222d.cus_buy_loc, c_glovia_null_string) ASC                 -- 顧客品目番号
                   , NVL( u222d.cus_rev, c_glovia_null_string)     ASC                 -- 顧客品目版数
                   /* 2015-07-06  FW)YONEYAMA  del-start     V1.014 */
                   --, NVL( u222d.issue_num, c_glovia_null_string)   ASC
                   --, NVL( u222d.bind_qty, 0)                       ASC
                   /* 2015-07-06  FW)YONEYAMA  del-end       V1.014 */
               )                              AS item_number        -- 品目ごとの並び順
        /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
      FROM
        zv_c_u267d  u267d
        INNER JOIN
          zv_c_u222d  u222d    -- <作業日報生産出荷実績情報（パック）>
        ON
              u222d.ccn          = u267d.ccn                        -- 会社コード
          AND u222d.budget_group = u267d.budget_group               -- 予算単位コード
          AND u222d.line         = u267d.line                       -- ラインコード
          AND u222d.prod_date    = u267d.prod_date                  -- 生産日
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
        INNER JOIN
          c_a105d  a105d     -- <外付品目マスタ]>
          ON
               a105d.ccn      = u222d.ccn         -- 会社コード
          AND  a105d.item     = u222d.item        -- 品目
          AND  a105d.revision = u222d.revision    -- 版数
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */
        /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
        LEFT OUTER JOIN
           ( SELECT
                u236d.ccn                -- 会社コード
              , u236d.ship_date          -- 出庫日
              , u236d.budget_group_from  -- 出庫元予算単位
              , u236d.rtg_line_from      -- 出庫元ラインコード
              , u236d.item               -- 品目
              , u236d.revision           -- 版数
              /* 2015-07-06  FW)YONEYAMA  add-start     V1.014 */
              , u236d.car                -- 車種
              , u236d.user_num1          -- ユーザ数字１(拘束数)
              /* 2015-07-06  FW)YONEYAMA  add-end       V1.014 */
              , SUM( u236d.qty ) AS qty
            FROM
              zv_c_u236d  u236d     -- <作業日報出庫指示情報>
              INNER JOIN
                zv_c_u267d  head
                ON
                      head.ccn          = u236d.ccn
                  AND head.budget_group = u236d.budget_group_from
                  AND head.line         = u236d.rtg_line_from
                  AND head.prod_date    = u236d.ship_date
            WHERE
                  head.ccn      = p_ccn
              AND head.link_flg = c_edit_target
            GROUP BY
                u236d.ccn                -- 会社コード
              , u236d.ship_date          -- 出庫日
              , u236d.budget_group_from  -- 出庫元予算単位
              , u236d.rtg_line_from      -- 出庫元ラインコード
              , u236d.item               -- 品目
              , u236d.revision           -- 版数
              /* 2015-07-06  FW)YONEYAMA  add-start     V1.014 */
              , u236d.car                -- 車種
              , u236d.user_num1          -- ユーザ数字１(拘束数)
              /* 2015-07-06  FW)YONEYAMA  add-end       V1.014 */
        ) qty_data
          ON
                qty_data.ccn               = u222d.ccn           -- 会社コード
            AND qty_data.ship_date         = u222d.prod_date     -- 出庫日
            AND qty_data.budget_group_from = u222d.budget_group  -- 出庫元予算単位
            AND qty_data.rtg_line_from     = u222d.line          -- 出庫元ラインコード
            AND qty_data.item              = u222d.item          -- 品目
            AND qty_data.revision          = u222d.revision      -- 版数
            /* 2015-07-06  FW)YONEYAMA  add-start     V1.014 */
            AND qty_data.car               = NVL( u222d.issue_num, c_glovia_null_string)  -- 車種
            AND qty_data.user_num1         = NVL( u222d.bind_qty, 0)       -- ユーザ数字１(拘束数)
            /* 2015-07-06  FW)YONEYAMA  add-end       V1.014 */
        /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
        LEFT OUTER JOIN
          /* 2015-11-19  FW)YONEYAMA  update-start  V1.017 */
          --( SELECT DISTINCT
          --     u225d.ccn                                         -- 会社コード
          --   , u225d.budget_group                                -- 予算単位コード
          --   , u225d.line                                        -- ラインコード
          --   , u225d.prod_date                                   -- 生産日
          --   , u225d.car                                         -- 車種
          --   , u225d.bind_qty                                    -- 拘束数
          --   , NVL( SUBSTR( u225d.user_alpha1 , 1,1 ), c_glovia_null_string)  AS prod_cd     -- 号口補給区分
          --   , u225d.tact                                        -- タクト（秒/台）
          --  FROM
          --    zv_c_u225d  u225d      -- [作業日報車種別生産実績情報（パック）]
          --    INNER JOIN
          --      zv_c_u267d  head
          --      ON
          --           head.ccn          = u225d.ccn               -- 会社コード
          --      AND  head.budget_group = u225d.budget_group      -- 予算単位コード
          --      AND  head.line         = u225d.line              -- ラインコード
          --      AND  head.prod_date    = u225d.prod_date         -- 生産日
          --  WHERE
          --        head.ccn      = p_ccn
          --    AND head.link_flg = c_edit_target
          ( SELECT DISTINCT
               u225d.ccn                                         -- 会社コード
             , u225d.budget_group                                -- 予算単位コード
             , u225d.line                                        -- ラインコード
             , u225d.prod_date                                   -- 生産日
             , u225d.car                                         -- 車種
             , u225d.bind_qty                                    -- 拘束数
             , NVL( SUBSTR( u225d.user_alpha1 , 1,1 ), c_glovia_null_string)  AS prod_cd     -- 号口補給区分
             , u225d.tact                                        -- タクト（秒/台）
            FROM
              zv_c_u225d  u225d      -- [作業日報車種別生産実績情報（パック）]
            WHERE
              (   u225d.ccn                  -- 会社コード
                , u225d.budget_group         -- 予算単位コード
                , u225d.line                 -- ラインコード
                , u225d.prod_date            -- 生産日
                , u225d.car                  -- 車種
                , u225d.bind_qty             -- 拘束数
                , NVL( SUBSTR( u225d.user_alpha1 , 1,1 ), c_glovia_null_string) -- 号口補給区分
                , u225d.seq                  -- 順序
              ) IN
              (  SELECT
                   t1.ccn                    -- 会社コード
                 , t1.budget_group           -- 予算単位コード
                 , t1.line                   -- ラインコード
                 , t1.prod_date              -- 生産日
                 , t1.car                    -- 車種
                 , t1.bind_qty               -- 拘束数
                 , NVL( SUBSTR( t1.user_alpha1 , 1,1 ), c_glovia_null_string)   -- 号口補給区分
                 , MAX( t1.seq )  AS seq     -- 順序(最後に登録された順序を取得）
                FROM
                  zv_c_u225d  t1      -- [作業日報車種別生産実績情報（パック）]
                  INNER JOIN
                    zv_c_u267d  t2
                    ON
                         t2.ccn          = t1.ccn               -- 会社コード
                    AND  t2.budget_group = t1.budget_group      -- 予算単位コード
                    AND  t2.line         = t1.line              -- ラインコード
                    AND  t2.prod_date    = t1.prod_date         -- 生産日
                WHERE
                      t2.ccn      = p_ccn
                  AND t2.link_flg = c_edit_target
                GROUP BY
                   t1.ccn
                 , t1.budget_group
                 , t1.line
                 , t1.prod_date
                 , t1.car
                 , t1.bind_qty
                 , NVL( SUBSTR( t1.user_alpha1 , 1,1 ), c_glovia_null_string)
              )
          /* 2015-11-19  FW)YONEYAMA  update-end    V1.017 */
        ) tact_data
          ON
               tact_data.ccn          = u222d.ccn                -- 会社コード
          AND  tact_data.budget_group = u222d.budget_group       -- 予算単位コード
          AND  tact_data.line         = u222d.line               -- ラインコード
          AND  tact_data.prod_date    = u222d.prod_date          -- 生産日
          AND  tact_data.car          = u222d.issue_num          -- 車種
          AND  tact_data.bind_qty     = u222d.bind_qty           -- 拘束数
          AND  tact_data.prod_cd      = NVL( SUBSTR( a105d.user_alpha1 , 5,1 ), c_glovia_null_string)  -- 号口補給区分
        LEFT OUTER JOIN
          /* 2015-11-19  FW)YONEYAMA  update-start  V1.017 */
          --( SELECT DISTINCT
          --     u225d_2.ccn                                       -- 会社コード
          --   , u225d_2.budget_group                              -- 予算単位コード
          --   , u225d_2.line                                      -- ラインコード
          --   , u225d_2.prod_date                                 -- 生産日
          --   , u225d_2.car                                       -- 車種
          --   , u225d_2.bind_qty                                  -- 拘束数
          --   , NVL( SUBSTR( u225d_2.user_alpha1 , 1,1 ), c_glovia_null_string)  AS prod_cd     -- 号口補給区分
          --   , u225d_2.tact                                      -- タクト（秒/台）
          --  FROM
          --    zv_c_u225d  u225d_2      -- [作業日報車種別生産実績情報（パック）]
          --    INNER JOIN
          --      zv_c_u267d  head
          --      ON
          --           head.ccn          = u225d_2.ccn             -- 会社コード
          --      AND  head.budget_group = u225d_2.budget_group    -- 予算単位コード
          --      AND  head.line         = u225d_2.line            -- ラインコード
          --      AND  head.prod_date    = u225d_2.prod_date       -- 生産日
          --  WHERE
          --        head.ccn      = p_ccn
          --    AND head.link_flg = c_edit_target
          ( SELECT DISTINCT
               u225d_2.ccn                                       -- 会社コード
             , u225d_2.budget_group                              -- 予算単位コード
             , u225d_2.line                                      -- ラインコード
             , u225d_2.prod_date                                 -- 生産日
             , u225d_2.car                                       -- 車種
             , u225d_2.bind_qty                                  -- 拘束数
             , NVL( SUBSTR( u225d_2.user_alpha1 , 1,1 ), c_glovia_null_string)  AS prod_cd   -- 号口補給区分
             , u225d_2.tact                                      -- タクト（秒/台）
            FROM
              zv_c_u225d  u225d_2    -- [作業日報車種別生産実績情報（パック）]
            WHERE
              (   u225d_2.ccn                -- 会社コード
                , u225d_2.budget_group       -- 予算単位コード
                , u225d_2.line               -- ラインコード
                , u225d_2.prod_date          -- 生産日
                , u225d_2.car                -- 車種
                , u225d_2.bind_qty           -- 拘束数
                , NVL( SUBSTR( u225d_2.user_alpha1 , 1,1 ), c_glovia_null_string)    -- 号口補給区分
                , u225d_2.seq                -- 順序
              ) IN
              (  SELECT
                   t1.ccn                    -- 会社コード
                 , t1.budget_group           -- 予算単位コード
                 , t1.line                   -- ラインコード
                 , t1.prod_date              -- 生産日
                 , t1.car                    -- 車種
                 , t1.bind_qty               -- 拘束数
                 , NVL( SUBSTR( t1.user_alpha1 , 1,1 ), c_glovia_null_string)        -- 号口補給区分
                 , MAX( t1.seq )  AS seq     -- 順序(最後に登録された順序を取得）
                FROM
                  zv_c_u225d  t1      -- [作業日報車種別生産実績情報（パック）]
                  INNER JOIN
                    zv_c_u267d  t2
                    ON
                         t2.ccn          = t1.ccn               -- 会社コード
                    AND  t2.budget_group = t1.budget_group      -- 予算単位コード
                    AND  t2.line         = t1.line              -- ラインコード
                    AND  t2.prod_date    = t1.prod_date         -- 生産日
                WHERE
                      t2.ccn      = p_ccn
                  AND t2.link_flg = c_edit_target
                GROUP BY
                   t1.ccn
                 , t1.budget_group
                 , t1.line
                 , t1.prod_date
                 , t1.car
                 , t1.bind_qty
                 , NVL( SUBSTR( t1.user_alpha1 , 1,1 ), c_glovia_null_string)
              )
          /* 2015-11-19  FW)YONEYAMA  update-end    V1.017 */
        ) tact_data_b
          ON
               tact_data_b.ccn          = u222d.ccn              -- 会社コード
          AND  tact_data_b.budget_group = u222d.budget_group     -- 予算単位コード
          AND  tact_data_b.line         = u222d.line             -- ラインコード
          AND  tact_data_b.prod_date    = u222d.prod_date        -- 生産日
          AND  tact_data_b.car          = u222d.issue_num        -- 車種
          AND  tact_data_b.bind_qty     = u222d.bind_qty         -- 拘束数
          AND  tact_data_b.prod_cd      = c_glovia_null_string   -- 号口補給区分(未設定)
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */

      WHERE
            u267d.ccn            = p_ccn                            -- 会社コード
        AND u267d.link_flg       = c_edit_target                    -- 連携フラグ
      GROUP BY
          u222d.ccn                                                 -- 会社コード
        , u222d.budget_group                                        -- 予算単位コード
        , u222d.line                                                -- ラインコード
        , u222d.prod_date                                           -- 生産日
        , u222d.item                                                -- 品目（品目番号）
        , u222d.revision                                            -- 版数（品目版数）
        , NVL( u222d.cus_buy_loc, c_glovia_null_string)             -- 顧客品目番号
        , NVL( u222d.cus_rev, c_glovia_null_string)                 -- 顧客品目版数
        , u222d.issue_num                                           -- 通称（号口品番）
        /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
        , u222d.bind_qty                                            -- 拘束数
        /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
        /* 2015-06-10  FW)YONEYAMA  add-start     V1.012 */
        , NVL( qty_data.qty, 0)                                     -- 送り数
        /* 2015-06-10  FW)YONEYAMA  add-end       V1.012 */
        /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
        , tact_data.tact
        , NVL( tact_data_b.tact, 0)                                   -- タクト
        /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */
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
      /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      AND e205d.bind_qty         = data.bind_qty                    -- 拘束数
      /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
    )
  WHEN MATCHED THEN
    UPDATE SET
        e205d.good_qty           = data.good_qty                    -- 良品生産数
      /* 2015-06-10  FW)YONEYAMA  update-start  V1.012 */
      -- , e205d.delivery_qty       = data.delivery_qty
      , e205d.delivery_qty       = CASE WHEN item_number = 1
                                     THEN  data.delivery_qty
                                     ELSE  0
                                   END                              -- 引渡し数(１番目の品目のみに設定）
      /* 2015-06-10  FW)YONEYAMA  update-end    V1.012 */
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
      , e205d.trans_qty          = data.trans_qty                   -- 振替数
      , e205d.tact               = data.tact                        -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */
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
      /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      , bind_qty                                       -- 拘束数
      /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      , type_memo                                      -- 通称
      , good_qty                                       -- 良品生産数
      , delivery_qty                                   -- 引渡し数
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
      , trans_qty                                      -- 振替数
      , tact                                            -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */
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
      /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      , data.bind_qty                                  -- 拘束数
      /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      , data.type_memo                                 -- 通称
      , data.good_qty                                  -- 良品生産数
      /* 2015-06-10  FW)YONEYAMA  update-start  V1.012 */
      -- , data.delivery_qty
      , CASE WHEN item_number = 1
          THEN  data.delivery_qty
          ELSE  0
        END                                            -- 引渡し数(１番目の品目のみに設定）
      /* 2015-06-10  FW)YONEYAMA  update-end    V1.012 */
      /* 2015-08-24  FW)YONEYAMA  add-start     V1.015 */
      , data.trans_qty                                 -- 振替数
      , data.tact                                      -- タクト
      /* 2015-08-24  FW)YONEYAMA  add-end       V1.015 */
      , c_glovia_null_string                           -- ユーザ英字１
      , c_glovia_null_string                           -- ユーザ英字２
      , c_glovia_null_string                           -- ユーザ英字３
      , c_glovia_default_number                        -- ユーザ数字１
      , c_glovia_default_number                        -- ユーザ数字２
      , c_glovia_default_number                        -- ユーザ数字３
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
  v_rec_num := SQL%ROWCOUNT ;
  g_buffer  := '生産実績[C_E205D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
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
  概要   : 処理対象取得（生産実績/不良・ロス実績_仕掛品）で取得したデータを
           不良ロス実績（正規）へ反映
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

  v_bind_ccn                c_u267d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u267d.link_flg%type;              -- バインド変数（連携フラグ）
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
  -- SQL           --       -- ここで仕掛、材料分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM (
                                 SELECT ccn, budget_group, line, prod_date FROM zv_c_u220d WHERE ccn = p_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（パック・生産）>
                          UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u267d WHERE ccn = p_ccn AND link_flg = c_edit_target  -- <作業日報ヘッダ（パック・稼働）>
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
  -- SQL           --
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
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'         , tbl_1.bind_qty '                                                  -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
           ||'         , tbl_1.good_out_small_class '                                      -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                      -- 良品外大区分
           ||'         , SUM( tbl_1.loss_value) AS loss_defect_qty '                       -- 不良ロス数
           ||'       FROM ';
    v_sql2 := '        ( SELECT '
           ||'               get_tbl.ccn '                                                 -- 会社コード
           ||'             , get_tbl.budget_group '                                        -- 予算単位コード
           ||'             , get_tbl.line '                                                -- ラインコード
           ||'             , get_tbl.prod_date '                                           -- 生産日
           ||'             , get_tbl.item '                                                -- 品目
           ||'             , get_tbl.revision '                                            -- 版数
           ||'             , NVL( get_tbl.cus_buy_loc,''' || c_glovia_null_string || ''') AS cus_buy_loc  '         -- 顧客品目番号
           ||'             , NVL(  get_tbl.cus_rev,''' || c_glovia_null_string || ''') AS cus_rev         '         -- 顧客品目版数
           ||'             , get_tbl.issue_num '                                           -- 車種（号口品番）
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'             , get_tbl.bind_qty '                                            -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
           ||'             , :v_bind_pos01 AS good_out_small_class '                       -- 良品外小区分（バインド変数１)
           ||'             , :v_bind_pos02 AS good_out_large_class '                       -- 良品外大区分（バインド変数２)
           ||'             , get_tbl.' || v_bind_characters_short2 || ' AS loss_value '    -- 不良ロス数
--         ||'           FROM '
--         ||'             c_u267d  u267d '                            -- <作業日報ヘッダ（パック）>
           ||'           FROM ( '
           ||'                         SELECT ccn, budget_group, line, prod_date FROM zv_c_u220d WHERE ccn = :v_bind_posA AND link_flg = :v_bind_posB '  -- <作業日報ヘッダ（パック・生産）>
           ||'                  UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u267d WHERE ccn = :v_bind_posC AND link_flg = :v_bind_posD '  -- <作業日報ヘッダ（パック・稼働）>
           ||'                ) u267d '
           ||'             INNER JOIN '
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u267d.ccn '                      -- 会社コード
           ||'                 AND get_tbl.budget_group = u267d.budget_group '             -- 予算単位コード
           ||'                 AND get_tbl.line         = u267d.line '                     -- ラインコード
           ||'                 AND get_tbl.prod_date    = u267d.prod_date '                -- 生産日
--         ||'           WHERE '
--         ||'                 u267d.ccn                = :v_bind_pos03 '                  -- 会社コード  （バインド変数３)
--         ||'             AND u267d.link_flg           = :v_bind_pos04 '                  -- 連携フラグ  （バインド変数４)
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
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'         , tbl_1.bind_qty '                                                  -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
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
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'     AND e206d.bind_qty                   = data.bind_qty '                  -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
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
           ||'   WHERE '
           ||'     data.loss_defect_qty IS NOT NULL ';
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
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'     , bind_qty '                           -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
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
           /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
           ||'     , data.bind_qty '                      -- 拘束数
           /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
           ||'     , data.good_out_small_class '          -- 良品外小区分
           ||'     , data.good_out_large_class '          -- 良品外大区分
           ||'     , data.loss_defect_qty '               -- 不良ロス数
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分01
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分02
           ||'     , ''' || c_glovia_null_string || ''''  -- 集計区分03
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字１
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字２
           ||'     , ''' || c_glovia_null_string || ''''  -- ユーザ英字３
           ||'     , ' || c_glovia_default_number         -- ユーザ数字１
           ||'     , ' || c_glovia_default_number         -- ユーザ数字２
           ||'     , ' || c_glovia_default_number         -- ユーザ数字３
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
         , v_bind_ccn                             -- 会社コード            （バインド変数Ａ）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数Ｂ）
         , v_bind_ccn                             -- 会社コード            （バインド変数Ｃ）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数Ｄ）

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
  g_buffer := '不良ロス実績[C_E206D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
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
  タイプ : ファンクション
  機能   : 仮拘束車種処理
  概要   : 仮拘束車種のデータを検索して、[生産実績]、[理論在庫数]に追加、更新する。
  名前   : fn_proc_restraint1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_proc_restraint1(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_hit                 BOOLEAN := FALSE;
  v_array_name          VARCHAR2(99):= '';
  v_array_cnt           NUMBER(10)  := 1;
  v_regist              BOOLEAN := FALSE;

  v_process_id1         VARCHAR2(8) := 0;         -- C_X9105Q.MAINに渡すPROCESS_ID
  v_process_id2         VARCHAR2(8) := 0;         -- C_X9105Q.MAINに渡すPROCESS_ID
  v_process_id3         VARCHAR2(8) := 0;         -- C_X9105Q.MAINに渡すPROCESS_ID

  v_e212d_inv_qty       c_e212d.inv_qty%TYPE;     -- 棚卸在庫数
  v_e215d_qty           c_e215d.qty%TYPE;         -- 理論在庫数
  v_e215d               c_e215d%ROWTYPE;          -- 理論在庫
  v_c206d_stack         c_c206d%ROWTYPE;          -- peve入出庫履歴(スタック出庫情報)
  v_c206d_module        c_c206d%ROWTYPE;          -- peve入出庫履歴(モジュール入庫情報)
  v_u236d               c_u236d%ROWTYPE;          -- 作業日報出庫指示情報
  v_e205d               c_e205d%ROWTYPE;          -- 生産実績

  v_e205d_cnt           NUMBER(10) := 0;          -- 追加件数
  v_e215d_cnt           NUMBER(10) := 0;          -- 追加件数
  v_module_stack_cnt    NUMBER(12) := 0;          -- モジュール消費スタック残数
  v_c206d_stack_cnt     NUMBER(10) := 0;          -- 追加件数
  v_c206d_module_cnt    NUMBER(10) := 0;          -- 追加件数
  v_u236d_cnt           NUMBER(10) := 0;          -- 追加件数

  v_ret_code_stack      NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no_stack    c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
  v_ret_code_module     NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no_module   c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No

  -- 最初に処理したモジュール品
  v_fst_module_item     s_mlbom.item%TYPE;
  v_fst_module_revision s_mlbom.revision%TYPE;
  v_fst_module_qty      s_mlbom.qty%TYPE;
  v_fst_module_type     item.type_%TYPE;
  v_fst_module_stock_um item_ccn.stock_um%TYPE;
  v_fst_module_buy_um   item_ccn.buy_um%TYPE;
  v_fst_module_scalar   um_itm_s.um_itm_scalar%TYPE;

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_proc_restraint1';

  -- PROCESS_ID作成 --
  v_process_id1 := C_E0901Q.FN_GET_SEQ_NEXTVAL();     -- スタック品
  v_process_id2 := C_E0901Q.FN_GET_SEQ_NEXTVAL();     -- モジュール品
  v_process_id3 := C_E0901Q.FN_GET_SEQ_NEXTVAL();     -- モジュール品・理論在庫数取得

  -- 初期化 --
  v_e215d_qty := 0;

  ---------------------------
  -- メイン
  ---------------------------
  /* 2015-02-06  FW)YONEYAMA  add-start     V1.005 */

  -------------------------------------------------------------------------------------
  -- 実績データから会社コード・予算単位コード・月毎に生産しているEV品番を抽出し、
  -- 材料となるモジュール品番の在庫数を取得・更新する
  -------------------------------------------------------------------------------------
  FOR rec_restraint IN cur_restraint_ev_item (
      p_ccn
  )
  LOOP

    -- 正展開処理 --
    /* 2018-01-08  FJ)AGATA  mod-start     V1.018 */
    --C_X9105Q.MAIN(
    --  v_process_id1,
    --  rec_restraint.ccn,
    --  rec_restraint.item,
    --  rec_restraint.revision,
    --  c_bcr_type,
    --  c_bcr_alt,
    --  c_assem_qty,
    --  c_incl_cost,
    --  c_incl_alt,
    --  LAST_DAY ( TO_DATE( rec_restraint.ym, 'YYYYMM') ),
    --  c_summary,
    --  c_sort,
    --  c_serial_trace,
    --  c_dmy_pass,
    ---- 正展開されたTBLよりデータを取得(スタック品番を取得) --
    --  c_ml
    --);
    C_R2B02Q.MAIN(
      P_PROCESS_ID   => v_process_id1,
      P_CCN          => rec_restraint.ccn,
      P_ITEM         => rec_restraint.item,
      P_REVISION     => rec_restraint.revision,
      P_BCR_TYPE     => c_bcr_type,
      P_BCR_ALT      => c_bcr_alt,
      P_ASSEM_QTY    => c_assem_qty,
      P_INCL_COST    => c_incl_cost,
      P_INCL_ALT     => c_incl_alt,
      P_EFFDATE      => LAST_DAY ( TO_DATE( rec_restraint.ym, 'YYYYMM') ),
      P_SUMMARY      => c_summary,
      P_SORT         => c_sort,
      P_SERIAL_TRACE => c_serial_trace,
      P_DMY_PASS     => c_dmy_pass,
      P_ML           => c_ml
    );
    /* 2018-01-08  FJ)AGATA  mod-end       V1.018 */

    -- 正展開されたTBLよりデータを取得(スタック品番を取得) --
    FOR rec_s_mlbom1 IN cur_s_mlbom1 (
        p_ccn
      , v_process_id1
    )
    LOOP

      -- 正展開処理 --
      /* 2018-01-08  FJ)AGATA  mod-start     V1.018 */
      --C_X9105Q.MAIN(
      --  v_process_id2,
      --  rec_restraint.ccn,
      --  rec_s_mlbom1.item,
      --  rec_s_mlbom1.revision,
      --  c_bcr_type,
      --  c_bcr_alt,
      --  c_assem_qty,
      --  c_incl_cost,
      --  c_incl_alt,
      --  LAST_DAY ( TO_DATE( rec_restraint.ym, 'YYYYMM') ),
      --  c_summary,
      --  c_sort,
      --  c_serial_trace,
      --  c_dmy_pass,
      --  c_ml
      --);
      C_R2B02Q.MAIN(
        P_PROCESS_ID   => v_process_id2,
        P_CCN          => rec_restraint.ccn,
        P_ITEM         => rec_s_mlbom1.item,
        P_REVISION     => rec_s_mlbom1.revision,
        P_BCR_TYPE     => c_bcr_type,
        P_BCR_ALT      => c_bcr_alt,
        P_ASSEM_QTY    => c_assem_qty,
        P_INCL_COST    => c_incl_cost,
        P_INCL_ALT     => c_incl_alt,
        P_EFFDATE      => LAST_DAY ( TO_DATE( rec_restraint.ym, 'YYYYMM') ),
        P_SUMMARY      => c_summary,
        P_SORT         => c_sort,
        P_SERIAL_TRACE => c_serial_trace,
        P_DMY_PASS     => c_dmy_pass,
        P_ML           => c_ml
      );
      /* 2018-01-08  FJ)AGATA  mod-end       V1.018 */

      -- 正展開されたTBLよりデータを取得(モジュール在庫数の取得と更新) --
      FOR rec_s_mlbom2 IN cur_s_mlbom2 (
          p_ccn
        , v_process_id2
        /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
        --, rec_restraint.hpl
        , rec_restraint.np27_flg
        /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
      )
      LOOP
        -- 在庫数の取得
        BEGIN
          SELECT   NVL( e212d_1.inv_qty , 0)    --   前月在庫 + 引受 + 移動入庫 - 移動出庫
                 + NVL( c206d_a.buy_qty , 0)
                 + NVL( c206d_b.buy_qty , 0)
                 - NVL( c206d_c.buy_qty , 0)  INTO v_e212d_inv_qty
            FROM ( SELECT
                       rec_restraint.ccn                       -- 会社コード
                     , rec_restraint.budget_group              -- 予算単位コード
                     , rec_restraint.ym                        -- 年月
                     , rec_s_mlbom2.item                       -- 品目(モジュール品目)
                     , rec_s_mlbom2.revision                   -- 版数(モジュール版数)
                   FROM
                     DUAL
                 ) item_data
                 LEFT OUTER JOIN
                   ( SELECT

                         e212d.ccn                             -- 会社コード
                       , e212d.budget_group                    -- 予算単位コード
                       , e212d.inv_ym AS ym                    -- 入出庫日付の年月
                       , e212d.item                            -- 品目
                       , e212d.revision                        -- 版数
                       , e212d.inv_qty                         -- 棚卸在庫
                     FROM
                       c_e212d  e212d             -- <棚卸在庫(前月)>
                     WHERE
                           e212d.ccn            = rec_restraint.ccn
                       AND e212d.budget_group   = rec_restraint.budget_group
                       AND e212d.item           = rec_s_mlbom2.item
                       AND e212d.revision       = rec_s_mlbom2.revision
                       AND e212d.inv_ym         = TO_CHAR( ADD_MONTHS( TO_DATE( rec_restraint.ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の前月）
                       AND e212d.dec_flg        = c_inv_st_true          -- 承認ステータス
                   ) e212d_1
                   ON
                         e212d_1.ccn                 = item_data.ccn                    -- 会社コード
                     AND e212d_1.budget_group        = item_data.budget_group           -- 予算単位コード
                     AND e212d_1.ym                  = TO_CHAR( ADD_MONTHS( TO_DATE( item_data.ym, 'YYYYMM' ), -1), 'YYYYMM')   -- 年月
                     AND e212d_1.item                = item_data.item                   -- 品目
                     AND e212d_1.revision            = item_data.revision               -- 版数
                 LEFT OUTER JOIN
                   ( SELECT
                         c206d_1.ccn                                                    -- 会社コード
                       , c206d_1.budget_group                                           -- 予算単位コード
                       , TO_CHAR( c206d_1.posting_date, 'YYYYMM') AS ym                 -- 入出庫日付の年月
                       , c206d_1.item                                                   -- 品目
                       , c206d_1.revision                                               -- 版数
                       , SUM( c206d_1.buy_qty) AS buy_qty                               -- ロケ移動入庫数
                     FROM
                       c_c206d  c206d_1         -- <peve入出庫履歴（ロケ移動入庫数）>
                     WHERE
                           c206d_1.ccn               = rec_restraint.ccn
                       AND c206d_1.budget_group      = rec_restraint.budget_group
                       AND TO_CHAR( c206d_1.posting_date, 'YYYYMM') = rec_restraint.ym
                       AND c206d_1.item              = rec_s_mlbom2.item
                       AND c206d_1.revision          = rec_s_mlbom2.revision
                       AND c206d_1.reason            = c_reason_loc_in
                     GROUP BY
                         c206d_1.ccn                                                    -- 会社コード
                       , c206d_1.budget_group                                           -- 予算単位コード
                       , TO_CHAR( c206d_1.posting_date, 'YYYYMM')                       -- 入出庫日付の年月
                       , c206d_1.item                                                   -- 品目
                       , c206d_1.revision                                               -- 版数
                   ) c206d_a
                   ON
                         c206d_a.ccn                 = item_data.ccn                    -- 会社コード
                     AND c206d_a.budget_group        = item_data.budget_group           -- 予算単位コード
                     AND c206d_a.ym                  = item_data.ym                     -- 年月
                     AND c206d_a.item                = item_data.item                   -- 品目
                     AND c206d_a.revision            = item_data.revision               -- 版数
                 LEFT OUTER JOIN
                   ( SELECT
                         c206d_2.xfer_ccn          AS ccn                               -- 会社コード
                       , c206d_2.xfer_budget_group AS budget_group                      -- 予算単位コード
                       , TO_CHAR( c206d_2.posting_date, 'YYYYMM') AS ym                 -- 入出庫日付の年月
                       , c206d_2.item                                                   -- 品目
                       , c206d_2.revision                                               -- 版数
                       , SUM( c206d_2.buy_qty) AS buy_qty                               -- 振替移動入庫数
                     FROM
                       c_c206d  c206d_2         -- <peve入出庫履歴（振替移動入庫数）>
                     WHERE
                           c206d_2.xfer_ccn               = rec_restraint.ccn
                       AND c206d_2.xfer_budget_group      = rec_restraint.budget_group
                       AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = rec_restraint.ym
                       AND c206d_2.item              = rec_s_mlbom2.item
                       AND c206d_2.revision          = rec_s_mlbom2.revision
                       AND SUBSTR( c206d_2.reason, 1, 2) = c_reason_move_issue
                     GROUP BY
                         c206d_2.xfer_ccn                                               -- 相手先会社コード
                       , c206d_2.xfer_budget_group                                      -- 相手先予算単位コード
                       , TO_CHAR( c206d_2.posting_date, 'YYYYMM')                       -- 入出庫日付の年月
                       , c206d_2.item                                                   -- 品目
                       , c206d_2.revision                                               -- 版数
                   ) c206d_b
                   ON
                         c206d_b.ccn                 = item_data.ccn                    -- 会社コード
                     AND c206d_b.budget_group        = item_data.budget_group           -- 予算単位コード
                     AND c206d_b.ym                  = item_data.ym                     -- 年月
                     AND c206d_b.item                = item_data.item                   -- 品目
                     AND c206d_b.revision            = item_data.revision               -- 版数
                 LEFT OUTER JOIN
                   ( SELECT
                         c206d_3.ccn                                                    -- 会社コード
                       , c206d_3.budget_group                                           -- 予算単位コード
                       , TO_CHAR( c206d_3.posting_date, 'YYYYMM') AS ym                 -- 入出庫日付の年月
                       , c206d_3.item                                                   -- 品目
                       , c206d_3.revision                                               -- 版数
                       , SUM( c206d_3.buy_qty) AS buy_qty                               -- 振替移動出庫数
                     FROM
                       c_c206d  c206d_3         -- <peve入出庫履歴（振替移動出庫数）>
                     WHERE
                           c206d_3.ccn               = rec_restraint.ccn
                       AND c206d_3.budget_group      = rec_restraint.budget_group
                       AND TO_CHAR( c206d_3.posting_date, 'YYYYMM') = rec_restraint.ym
                       AND c206d_3.item              = rec_s_mlbom2.item
                       AND c206d_3.revision          = rec_s_mlbom2.revision
                       AND SUBSTR( c206d_3.reason, 1, 2) = c_reason_move_issue
                     GROUP BY
                         c206d_3.ccn                                                    -- 会社コード
                       , c206d_3.budget_group                                           -- 予算単位コード
                       , TO_CHAR( c206d_3.posting_date, 'YYYYMM')                       -- 入出庫日付の年月
                       , c206d_3.item                                                   -- 品目
                       , c206d_3.revision                                               -- 版数
                   ) c206d_c
                   ON
                         c206d_c.ccn                 = item_data.ccn                    -- 会社コード
                     AND c206d_c.budget_group        = item_data.budget_group           -- 予算単位コード
                     AND c206d_c.ym                  = item_data.ym                     -- 年月
                     AND c206d_c.item                = item_data.item                   -- 品目
                     AND c206d_c.revision            = item_data.revision               -- 版数
        ;
        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            v_e212d_inv_qty := 0;
        END;

        /*** デバック用 ***/
        --g_buffer := '予算単位：' ||rec_restraint.budget_group || ' 年月：' || rec_restraint.ym;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'モジュール品番：' || rec_s_mlbom2.item || ' モジュール版数：' || rec_s_mlbom2.revision;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '品種タイプ：' || rec_s_mlbom2.type_;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '在庫数合計：' || v_e212d_inv_qty;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        /*** デバック用 ***/

        -- 理論在庫更新処理
        v_e215d.ccn               := rec_restraint.ccn;
        v_e215d.budget_group      := rec_restraint.budget_group;
        v_e215d.stock_ym          := rec_restraint.ym;
        v_e215d.item              := rec_s_mlbom2.item;
        v_e215d.revision          := rec_s_mlbom2.revision;
        v_e215d.qty               := v_e212d_inv_qty;

        v_e215d_cnt := v_e215d_cnt + 1;
        pr_regist_e215d( 1, v_e215d );

      END LOOP;
    END LOOP;
  END LOOP;

  /* 2015-02-06  FW)YONEYAMA  add-end       V1.005 */

  -------------------------------------------------------------------------------------
  -- モジュール品番の在庫数を元にスタック品の生産実績を登録する
  -------------------------------------------------------------------------------------
  FOR rec_restraint IN cur_restraint (
      p_ccn
  )
  LOOP

    --v_module_stack_cnt := rec_restraint.discharge_test - rec_restraint.defective;

    -- 正展開処理 --
    /* 2018-01-08  FJ)AGATA  mod-start     V1.018 */
    --C_X9105Q.MAIN(
    --  v_process_id1,
    --  rec_restraint.ccn,
    --  rec_restraint.item,
    --  rec_restraint.revision,
    --  c_bcr_type,
    --  c_bcr_alt,
    --  c_assem_qty,
    --  c_incl_cost,
    --  c_incl_alt,
    --  rec_restraint.prod_date,
    --  c_summary,
    --  c_sort,
    --  c_serial_trace,
    --  c_dmy_pass,
    --  c_ml
    --);
    C_R2B02Q.MAIN(
      P_PROCESS_ID   => v_process_id1,
      P_CCN          => rec_restraint.ccn,
      P_ITEM         => rec_restraint.item,
      P_REVISION     => rec_restraint.revision,
      P_BCR_TYPE     => c_bcr_type,
      P_BCR_ALT      => c_bcr_alt,
      P_ASSEM_QTY    => c_assem_qty,
      P_INCL_COST    => c_incl_cost,
      P_INCL_ALT     => c_incl_alt,
      P_EFFDATE      => rec_restraint.prod_date,
      P_SUMMARY      => c_summary,
      P_SORT         => c_sort,
      P_SERIAL_TRACE => c_serial_trace,
      P_DMY_PASS     => c_dmy_pass,
      P_ML           => c_ml
    );
    /* 2018-01-08  FJ)AGATA  mod-end       V1.018 */

    -- 正展開されたTBLよりデータを取得 --
    FOR rec_s_mlbom1 IN cur_s_mlbom1 (
        p_ccn
      , v_process_id1
    )
    LOOP

      /* 2015-01-23  FW)YONEYAMA  update-start  V1.004 */
      /* 2014-11-28  FW)YONEYAMA  update-start  V1.002 */
      --v_module_stack_cnt := rec_restraint.discharge_test - rec_restraint.defective;
      --v_module_stack_cnt := ( rec_restraint.discharge_test - rec_restraint.defective ) * rec_s_mlbom1.qty;
      -- モジュール消費スタック残数(スタック生産数)を設定
      v_module_stack_cnt := rec_restraint.discharge_test * rec_s_mlbom1.qty;
      /* 2014-11-28  FW)YONEYAMA  update-end    V1.002 */
      /* 2015-01-23  FW)YONEYAMA  update-end    V1.004 */

      /*** デバック用 ***/
      --g_buffer := 'EV品番：' || rec_restraint.item || ' 版数：' || rec_restraint.revision;
      --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      --g_buffer := '生産スタック品番：' || rec_s_mlbom1.item || ' 版数：' || rec_s_mlbom1.revision;
      --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      --g_buffer := '生産スタック残数：' || v_module_stack_cnt;
      --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      --g_buffer := '電池区分：' || rec_restraint.hpl;
      --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      /*** デバック用 ***/

      -- 初期化
      v_hit  := FALSE;

      -- 正展開処理 --
      /* 2018-01-08  FJ)AGATA  mod-start     V1.018 */
      --C_X9105Q.MAIN(
      --  v_process_id3,
      --  rec_restraint.ccn,
      --  rec_s_mlbom1.item,
      --  rec_s_mlbom1.revision,
      --  c_bcr_type,
      --  c_bcr_alt,
      --  c_assem_qty,
      --  c_incl_cost,
      --  c_incl_alt,
      --  rec_restraint.prod_date,
      --  c_summary,
      --  c_sort,
      --  c_serial_trace,
      --  c_dmy_pass,
      --  c_ml
      --);
      C_R2B02Q.MAIN(
        P_PROCESS_ID   => v_process_id3,
        P_CCN          => rec_restraint.ccn,
        P_ITEM         => rec_s_mlbom1.item,
        P_REVISION     => rec_s_mlbom1.revision,
        P_BCR_TYPE     => c_bcr_type,
        P_BCR_ALT      => c_bcr_alt,
        P_ASSEM_QTY    => c_assem_qty,
        P_INCL_COST    => c_incl_cost,
        P_INCL_ALT     => c_incl_alt,
        P_EFFDATE      => rec_restraint.prod_date,
        P_SUMMARY      => c_summary,
        P_SORT         => c_sort,
        P_SERIAL_TRACE => c_serial_trace,
        P_DMY_PASS     => c_dmy_pass,
        P_ML           => c_ml
      );
      /* 2018-01-08  FJ)AGATA  mod-end       V1.018 */

      /* 2015-02-06  FW)YONEYAMA  update-start  V1.005 */
      ---- 正展開されたTBLよりデータを取得 --
      --FOR rec_s_mlbom2 IN cur_s_mlbom2 (
      --    p_ccn
      --  , v_process_id2
      --  /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      --  , rec_restraint.hpl
      --  /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      --)
      --LOOP
      --
      --  IF rec_restraint.date_number = rec_restraint.prod_date THEN
      --    -- 前月在庫数の取得
      --    BEGIN
      --      SELECT inv_qty INTO v_e212d_inv_qty
      --        FROM c_e212d
      --       WHERE ccn          = rec_restraint.ccn
      --         AND budget_group = rec_restraint.budget_group
      --         AND inv_ym       = TO_CHAR( ADD_MONTHS( rec_restraint.prod_date, -1), 'YYYYMM')
      --         AND item         = rec_s_mlbom2.item
      --         AND revision     = rec_s_mlbom2.revision
      --         AND dec_flg      = c_inv_st_true
      --      ;
      --    EXCEPTION
      --      WHEN NO_DATA_FOUND THEN
      --        v_e212d_inv_qty := 0;
      --    END;

      --    -- 前月在庫がマイナスの場合は、理論在庫数は0として計算
      --    IF v_e212d_inv_qty < 0 THEN
      --      v_e212d_inv_qty := 0;
      --    END IF;

      --    -- 理論在庫更新処理
      --    v_e215d.ccn               := rec_restraint.ccn;
      --    v_e215d.budget_group      := rec_restraint.budget_group;
      --    v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
      --    v_e215d.item              := rec_s_mlbom2.item;
      --    v_e215d.revision          := rec_s_mlbom2.revision;
      --    v_e215d.qty               := v_e212d_inv_qty;

      --    v_e215d_cnt := v_e215d_cnt + 1;
      --    pr_regist_e215d( 1, v_e215d );

      --  END IF;
      --END LOOP;

      ---- 正展開されたTBLよりデータを取得 --
      --FOR rec_s_mlbom2 IN cur_s_mlbom2 (
      --    p_ccn
      --  , v_process_id2
      --  /* 2014-12-15  FW)YONEYAMA  add-start     V1.003 */
      --  , rec_restraint.hpl
      --  /* 2014-12-15  FW)YONEYAMA  add-end       V1.003 */
      --)
      --LOOP
      --  -- 初期化
      --  v_e215d_qty := 0;

      --  -- 最初に処理したモジュール品
      --  IF v_hit = FALSE THEN
      --    v_hit := TRUE;

      --    v_fst_module_item     := rec_s_mlbom2.item;
      --    v_fst_module_revision := rec_s_mlbom2.revision;
      --    v_fst_module_type     := rec_s_mlbom2.type_;
      --    v_fst_module_qty      := rec_s_mlbom2.qty;
      --    v_fst_module_stock_um := rec_s_mlbom2.stock_um;
      --    v_fst_module_buy_um   := rec_s_mlbom2.buy_um;
      --    v_fst_module_scalar   := rec_s_mlbom2.scalar;

      --  END IF;

      --  -- 理論在庫数の取得
      --  BEGIN
      --    SELECT qty INTO v_e215d_qty
      --      FROM c_e215d
      --     WHERE ccn          = rec_restraint.ccn
      --       AND budget_group = rec_restraint.budget_group
      --       AND stock_ym     = TO_CHAR( rec_restraint.prod_date, 'YYYYMM')
      --       AND item         = rec_s_mlbom2.item
      --       AND revision     = rec_s_mlbom2.revision
      --     ;
      --  EXCEPTION
      --    WHEN NO_DATA_FOUND THEN
      --      v_e215d_qty := 0;
      --  END;

      --  -- 理論在庫数がモジュールの構成数より大きければ
      --  IF (v_e215d_qty >= rec_s_mlbom2.qty) AND (v_e215d_qty > 0) THEN

      --    -- 生産実績（仮拘束・スタック）追加、更新処理
      --    v_e205d.ccn               := rec_restraint.ccn;
      --    v_e205d.budget_group      := rec_restraint.budget_group;
      --    v_e205d.line              := rec_restraint.line;
      --    v_e205d.prod_date         := rec_restraint.prod_date;
      --    v_e205d.item              := rec_s_mlbom1.item;
      --    v_e205d.revision          := rec_s_mlbom1.revision;
      --    v_e205d.item_type         := rec_s_mlbom2.type_;            -- モジュールの品種タイプ
      --    v_e205d.cus_buy_loc       := c_glovia_null_string;          -- 顧客品目番号
      --    v_e205d.cus_rev           := c_glovia_null_string;          -- 顧客品目版数
      --    v_e205d.car               := rec_restraint.issue_num;       -- 車種（号口品番）
      --    --v_e205d.bind_qty          := rec_restraint.bind_qty;
      --    v_e205d.bind_qty          := TO_NUM( SUBSTR(rec_s_mlbom1.item, 4, 2) );         -- 拘束数
      --    /* 2014-11-28  FW)YONEYAMA  update-start  V1.002 */
      --    --v_e205d.type_memo         := rec_restraint.issue_num;
      --    v_e205d.type_memo         := c_glovia_null_string;          -- 通称
      --    /* 2014-11-28  FW)YONEYAMA  update-end    V1.002 */

      --    IF v_module_stack_cnt > TRUNC( v_e215d_qty / rec_s_mlbom2.qty ) THEN
      --      v_e205d.good_qty        := TRUNC( v_e215d_qty / rec_s_mlbom2.qty );
      --    ELSE
      --      v_e205d.good_qty        := v_module_stack_cnt;
      --    END IF;

      --    v_e205d_cnt := v_e205d_cnt + 1;
      --    pr_regist_e205d( v_e205d );

      --    -- 理論在庫更新処理
      --    v_e215d.ccn               := rec_restraint.ccn;
      --    v_e215d.budget_group      := rec_restraint.budget_group;
      --    v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
      --    v_e215d.item              := rec_s_mlbom2.item;
      --    v_e215d.revision          := rec_s_mlbom2.revision;

      --    IF v_module_stack_cnt > TRUNC( v_e215d_qty / rec_s_mlbom2.qty ) THEN
      --      v_e215d.qty             := - ROUND( TRUNC( v_e215d_qty / rec_s_mlbom2.qty ) * rec_s_mlbom2.qty, c_round_digit1 );
      --    ELSE
      --      v_e215d.qty             := - ROUND( v_module_stack_cnt * rec_s_mlbom2.qty, c_round_digit1 );
      --    END IF;

      --    v_e215d_cnt := v_e215d_cnt + 1;
      --    pr_regist_e215d( 0, v_e215d );

      --    -- モジュール消費されていないスタック数を計算
      --    v_module_stack_cnt := v_module_stack_cnt - TRUNC(v_e215d_qty / rec_s_mlbom2.qty);

      --    exit when v_module_stack_cnt <= 0;
      --  END IF;
      --END LOOP;

      ---- モジュール消費可能な在庫がない場合
      --IF (v_module_stack_cnt > 0) AND ( v_hit = TRUE ) THEN

      --  -- 生産実績（仮拘束・スタック）追加、更新処理
      --  v_e205d.ccn               := rec_restraint.ccn;
      --  v_e205d.budget_group      := rec_restraint.budget_group;
      --  v_e205d.line              := rec_restraint.line;
      --  v_e205d.prod_date         := rec_restraint.prod_date;
      --  v_e205d.item              := rec_s_mlbom1.item;              -- スタック品
      --  v_e205d.revision          := rec_s_mlbom1.revision;          -- スタック品
      --  v_e205d.item_type         := v_fst_module_type;              -- モジュールの品種タイプ
      --  v_e205d.cus_buy_loc       := c_glovia_null_string;           -- 顧客品目番号
      --  v_e205d.cus_rev           := c_glovia_null_string;           -- 顧客品目版数
      --  v_e205d.car               := rec_restraint.issue_num;        -- 車種（号口品番）
      --  --v_e205d.bind_qty          := rec_restraint.bind_qty;
      --  v_e205d.bind_qty          := TO_NUM( SUBSTR(rec_s_mlbom1.item, 4, 2) );         -- 拘束数
      --  /* 2014-11-28  FW)YONEYAMA  update-start  V1.002 */
      --  --v_e205d.type_memo         := rec_restraint.issue_num;
      --  v_e205d.type_memo         := c_glovia_null_string;           -- 通称
      --  /* 2014-11-28  FW)YONEYAMA  update-end    V1.002 */
      --  v_e205d.good_qty          := v_module_stack_cnt;

      --  v_e205d_cnt := v_e205d_cnt + 1;
      --  pr_regist_e205d( v_e205d );


      --  -- 拘束種別が '2' (仮⇒本拘束) の場合
      --  IF rec_restraint.bind_kind = c_bind_kind2 THEN

      --    -- 理論在庫更新処理
      --    v_e215d.ccn               := rec_restraint.ccn;
      --    v_e215d.budget_group      := rec_restraint.budget_group;
      --    v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
      --    v_e215d.item              := v_fst_module_item;
      --    v_e215d.revision          := v_fst_module_revision;
      --    v_e215d.qty               := - ROUND( v_module_stack_cnt * v_fst_module_qty, c_round_digit1 );

      --    v_e215d_cnt := v_e215d_cnt + 1;
      --    pr_regist_e215d( 0, v_e215d );

      --  -- 拘束種別が '1' (本⇒再拘束) の場合
      --  ELSIF rec_restraint.bind_kind = c_bind_kind1 THEN

      --    -- 初期化
      --    --IF g_val_ccn.EXISTS( v_array_name ) THEN
      --    --  IF v_array_name <> rec_restraint.ccn || '_' || rec_restraint.budget_group THEN
      --    --    v_array_name := rec_restraint.ccn || '_' || rec_restraint.budget_group;
      --    --    v_array_cnt  := 1;
      --    --  ELSE
      --    --    v_array_cnt  := v_array_cnt + 1;
      --    --  END IF;
      --    --ELSE
      --    --  v_array_name := rec_restraint.ccn || '_' || rec_restraint.budget_group;
      --    --  v_array_cnt  := 1;
      --    --END IF;

      --    -- 設定
      --    --g_val_ccn( v_array_name )(v_array_cnt)                 := rec_restraint.ccn;
      --    --g_val_budget_group( v_array_name )(v_array_cnt)        := rec_restraint.budget_group;
      --    --g_val_line( v_array_name )(v_array_cnt)                := rec_restraint.line;
      --    --g_val_prod_date( v_array_name )(v_array_cnt)           := rec_restraint.prod_date;
      --    --g_val_bind_item( v_array_name )(v_array_cnt)           := rec_restraint.bind_item;
      --    --g_val_bind_revision( v_array_name )(v_array_cnt)       := rec_restraint.bind_revision;
      --    --g_val_mas_loc( v_array_name )(v_array_cnt)             := rec_restraint.mas_loc;
      --    --g_val_stock_um( v_array_name )(v_array_cnt)            := rec_restraint.stock_um;
      --    --g_val_buy_um( v_array_name )(v_array_cnt)              := rec_restraint.buy_um;
      --    --g_val_stock_qty( v_array_name )(v_array_cnt)           := rec_restraint.stock_qty;
      --    --g_val_bind_qty( v_array_name )(v_array_cnt)            := rec_restraint.bind_qty;
      --    --g_val_bef_bind_qty( v_array_name )(v_array_cnt)        := rec_restraint.bef_bind_qty;
      --    --g_val_budget_group_to( v_array_name )(v_array_cnt)     := rec_restraint.budget_group_to;
      --    --g_val_issue_num( v_array_name )(v_array_cnt)           := rec_restraint.issue_num;
      --    --g_val_scalar( v_array_name )(v_array_cnt)              := rec_restraint.scalar;
      --    --g_val_fst_module_item( v_array_name )(v_array_cnt)     := v_fst_module_item;
      --    --g_val_fst_module_revision( v_array_name )(v_array_cnt) := v_fst_module_revision;
      --    --g_val_module_stack_cnt( v_array_name )(v_array_cnt)    := v_module_stack_cnt;

      --    -- 理論在庫数の取得
      --    BEGIN
      --      SELECT qty INTO v_e215d_qty
      --        FROM c_e215d
      --       WHERE ccn          = rec_restraint.ccn
      --         AND budget_group = rec_restraint.budget_group
      --         AND stock_ym     = TO_CHAR( rec_restraint.prod_date, 'YYYYMM')
      --         AND item         = v_fst_module_item
      --         AND revision     = v_fst_module_revision
      --       ;
      --    EXCEPTION
      --      WHEN NO_DATA_FOUND THEN
      --        v_e215d_qty := 0;
      --    END;

      --    /***** PEVE入出庫履歴追加処理(スタック出庫情報) *****/
      --    -- 入出庫履歴No取得
      --    C_X9129Q.pr_get_rec_iss_no(  p_ccn
      --                               , rec_restraint.mas_loc
      --                               , c_num_type2
      --                               , rec_restraint.prod_date
      --                               , v_ret_code_stack
      --                               , v_rec_iss_no_stack
      --                              );
      --    IF v_ret_code_stack <> c_ret_code_ok THEN
      --      RETURN c_ret_code_error;
      --    END IF;

      --    v_c206d_stack.ccn               := p_ccn;                                                 -- 会社コード
      --    v_c206d_stack.mas_loc           := rec_restraint.mas_loc;                                 -- マスタLOC
      --    v_c206d_stack.rec_iss_no        := v_rec_iss_no_stack;                                    -- 入出庫履歴No
      --    v_c206d_stack.item              := rec_restraint.bind_item;                               -- 品番
      --    v_c206d_stack.revision          := rec_restraint.bind_revision;                           -- 版数
      --    v_c206d_stack.budget_group      := rec_restraint.budget_group;                            -- 予算単位
      --    v_c206d_stack.posting_date      := rec_restraint.prod_date;                               -- 入出庫日付
      --    v_c206d_stack.reason            := c_reason_kn;                                           -- 理由
      --    v_c206d_stack.in_out_code       := c_in_out_code_s;                                       -- 入出庫コード
      --    v_c206d_stack.stock_um          := rec_restraint.stock_um;                                -- 在庫単位

      --    IF rec_restraint.scalar IS NULL THEN                                                      -- 入出庫数(換算値が設定されている場合は換算する)
      --      v_c206d_stack.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                            * rec_restraint.bind_qty
      --                                                            - v_e215d_qty
      --                                                          )
      --                                                          / rec_restraint.bef_bind_qty
      --                                                         , 0
      --                                                        )
      --                                            , c_round_digit1
      --                                            );
      --    ELSE
      --      v_c206d_stack.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                            * rec_restraint.bind_qty
      --                                                            - v_e215d_qty
      --                                                          )
      --                                                          / rec_restraint.bef_bind_qty
      --                                                        , 0
      --                                                        )
      --                                              * rec_restraint.scalar
      --                                            , c_round_digit1
      --                                            );
      --    END IF;

      --    v_c206d_stack.buy_um            := rec_restraint.buy_um;                                  -- 購買単位
      --    v_c206d_stack.buy_qty           := fn_roundup( (   v_module_stack_cnt
      --                                                     * rec_restraint.bind_qty
      --                                                     - v_e215d_qty
      --                                                   )
      --                                                   / rec_restraint.bef_bind_qty
      --                                                 , 0
      --                                                 );                                           -- 購買単位入出庫数

      --    v_c206d_stack_cnt := v_c206d_stack_cnt + 1;
      --    pr_regist_c206d( v_c206d_stack );


      --    /*****  PEVE入出庫履歴追加処理(モジュール入庫情報)  *****/
      --    -- 入出庫履歴No取得
      --    C_X9129Q.pr_get_rec_iss_no(  p_ccn
      --                               , rec_restraint.mas_loc
      --                               , c_num_type1
      --                               , rec_restraint.prod_date
      --                               , v_ret_code_module
      --                               , v_rec_iss_no_module
      --                              );
      --    IF v_ret_code_module <> c_ret_code_ok THEN
      --      RETURN c_ret_code_error;
      --    END IF;

      --    v_c206d_module.ccn               := p_ccn;                      -- 会社コード
      --    v_c206d_module.mas_loc           := rec_restraint.mas_loc;      -- マスタLOC
      --    v_c206d_module.rec_iss_no        := v_rec_iss_no_module;        -- 入出庫履歴No
      --    v_c206d_module.item              := v_fst_module_item;          -- 品番
      --    v_c206d_module.revision          := v_fst_module_revision;      -- 版数
      --    v_c206d_module.budget_group      := rec_restraint.budget_group; -- 予算単位
      --    v_c206d_module.posting_date      := rec_restraint.prod_date;    -- 入出庫日付
      --    v_c206d_module.reason            := c_reason_zs;                -- 理由
      --    v_c206d_module.in_out_code       := c_in_out_code_n;            -- 入出庫コード
      --    v_c206d_module.stock_um          := v_fst_module_stock_um;      -- 在庫単位

      --    IF v_fst_module_scalar IS NULL THEN                             -- 入出庫数(換算値が設定されている場合は換算する)
      --      v_c206d_module.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                             * rec_restraint.bind_qty
      --                                                             - v_e215d_qty
      --                                                           )
      --                                                           / rec_restraint.bef_bind_qty
      --                                                           , 0
      --                                                         )
      --                                               * rec_restraint.bef_bind_qty
      --                                             , c_round_digit1
      --                                             );

      --    ELSE
      --      v_c206d_module.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                             * rec_restraint.bind_qty
      --                                                             - v_e215d_qty
      --                                                           )
      --                                                           / rec_restraint.bef_bind_qty
      --                                                           , 0
      --                                                         )
      --                                               * rec_restraint.bef_bind_qty
      --                                               * v_fst_module_scalar
      --                                             , c_round_digit1
      --                                             );
      --    END IF;

      --    v_c206d_module.buy_um            := v_fst_module_buy_um;                                        -- 購買単位
      --    v_c206d_module.buy_qty           := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                             * rec_restraint.bind_qty
      --                                                             - v_e215d_qty
      --                                                           )
      --                                                           / rec_restraint.bef_bind_qty
      --                                                           , 0
      --                                                         )
      --                                               * rec_restraint.bef_bind_qty
      --                                             , c_round_digit1
      --                                             );                                                    -- 購買単位入出庫数

      --    v_regist := TRUE;
      --    v_c206d_module_cnt := v_c206d_module_cnt + 1;
      --    pr_regist_c206d( v_c206d_module );

      --    -- 理論在庫更新処理
      --    v_e215d.ccn               := p_ccn;
      --    v_e215d.budget_group      := rec_restraint.budget_group;
      --    v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
      --    v_e215d.item              := v_fst_module_item;
      --    v_e215d.revision          := v_fst_module_revision;
      --    v_e215d.qty               := ROUND( fn_roundup( (   v_module_stack_cnt
      --                                                      * rec_restraint.bind_qty
      --                                                      - v_e215d_qty
      --                                                    )
      --                                                    / rec_restraint.bef_bind_qty
      --                                                    , 0
      --                                                  )
      --                                         * rec_restraint.bef_bind_qty
      --                                       , c_round_digit1
      --                                       )
      --                                 - ROUND( v_module_stack_cnt * rec_restraint.bind_qty, c_round_digit1 );

      --    v_e215d_cnt := v_e215d_cnt + 1;
      --    pr_regist_e215d( 0, v_e215d );

          /***** スタック品の材料戻し *****/

        --  -- 正展開処理 --
        --  C_X9105Q.MAIN(
        --    v_process_id3,
        --    p_ccn,
        --    rec_restraint.bind_item,
        --    rec_restraint.bind_revision,
        --    c_bcr_type,
        --    c_bcr_alt,
        --    c_assem_qty,
        --    c_incl_cost,
        --    c_incl_alt,
        --    rec_restraint.prod_date,
        --    c_summary,
        --    c_sort,
        --    c_serial_trace,
        --    c_dmy_pass,
        --    c_ml
        --  );

        --  -- 正展開されたTBLよりデータを取得 --
        --  FOR rec_s_mlbom3 IN cur_s_mlbom3 (
        --      p_ccn
        --    , v_process_id3
        --  )
        --  LOOP
        --    -- 作業日報出庫指示情報
        --    v_u236d.ccn               := p_ccn;                                   -- 会社コード
        --    v_u236d.ship_date         := rec_restraint.prod_date;                 -- 出庫日
        --    v_u236d.budget_group_from := rec_restraint.budget_group;              -- 出庫元予算単位コード
        --    v_u236d.rtg_line_from     := rec_restraint.line;                      -- 出庫元ラインコード
        --    v_u236d.item              := rec_s_mlbom3.item;                       -- 品目番号
        --    v_u236d.revision          := rec_s_mlbom3.revision;                   -- 版数
        --    v_u236d.car               := rec_restraint.issue_num;                 -- 車種
        --    v_u236d.budget_group_to   := rec_restraint.budget_group_to;           -- 出庫先予算単位コード
        --    v_u236d.qty               := ROUND( fn_roundup( (   v_module_stack_cnt  -- 送り数
        --                                                      * rec_restraint.bind_qty
        --                                                      - v_e215d_qty
        --                                                    )
        --                                                    / rec_restraint.bef_bind_qty
        --                                                  , 0
        --                                                   )
        --                                        * rec_s_mlbom3.qty
        --                                      , c_round_digit1
        --                                      );
        --    v_u236d.zone_from         := g_zone_d;                                -- 出庫元ゾーンコード

        --    v_u236d_cnt := v_u236d_cnt + 1;
        --    pr_regist_u236d( v_u236d );
        --  END LOOP;

      --    END IF;
      --  END IF;
      --END LOOP;

      FOR rec_s_mlbom2 IN cur_s_mlbom2_qty (
          rec_restraint.ccn
        , rec_restraint.budget_group
        , TO_CHAR( rec_restraint.prod_date, 'YYYYMM')
        , v_process_id3
        /* 2015-04-27  FW)YONEYAMA  update-start  V1.009 */
        --, rec_restraint.hpl
        , rec_restraint.np27_flg
        /* 2015-04-27  FW)YONEYAMA  update-end    V1.009 */
      )
      LOOP

        /*** デバック用 ***/
        --g_buffer := '生産日：' || rec_restraint.prod_date;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'モジュール品番：' || rec_s_mlbom2.item || ' 版数：' || rec_s_mlbom1.revision;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '品種タイプ：' || rec_s_mlbom2.type_;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '品目順番：' || rec_s_mlbom2.num;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'モジュール数：' || rec_s_mlbom2.module_qty;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'モジュール構成数：' || rec_s_mlbom2.qty;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '生産数：' || TRUNC( rec_s_mlbom2.module_qty / rec_s_mlbom2.qty );
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        /*** デバック用 ***/

        /* 2015-02-19  FW)YONEYAMA  update-start  V1.007 */
        -- 品目・版数の昇順で並び替えて1番目となるモジュール品
        --IF v_hit = FALSE AND rec_s_mlbom2.num = 1 THEN
        --  v_hit := TRUE;

        --  v_fst_module_item     := rec_s_mlbom2.item;
        --  v_fst_module_revision := rec_s_mlbom2.revision;
        --  v_fst_module_type     := rec_s_mlbom2.type_;
        --  v_fst_module_qty      := rec_s_mlbom2.qty;
        --  v_fst_module_stock_um := rec_s_mlbom2.stock_um;
        --  v_fst_module_buy_um   := rec_s_mlbom2.buy_um;
        --  v_fst_module_scalar   := rec_s_mlbom2.scalar;

        --END IF;

        -- 1番目に選択されたモジュール品
        v_fst_module_item     := rec_s_mlbom2.item;
        v_fst_module_revision := rec_s_mlbom2.revision;
        v_fst_module_type     := rec_s_mlbom2.type_;
        v_fst_module_qty      := rec_s_mlbom2.qty;
        v_fst_module_stock_um := rec_s_mlbom2.stock_um;
        v_fst_module_buy_um   := rec_s_mlbom2.buy_um;
        v_fst_module_scalar   := rec_s_mlbom2.scalar;
        /* 2015-02-19  FW)YONEYAMA  update-end    V1.007 */

        -- 理論在庫数がモジュールの構成数より大きければ
        IF (rec_s_mlbom2.module_qty >= rec_s_mlbom2.qty)THEN

          -- 生産実績（仮拘束・スタック）追加、更新処理
          v_e205d.ccn               := rec_restraint.ccn;
          v_e205d.budget_group      := rec_restraint.budget_group;
          v_e205d.line              := rec_restraint.line;
          v_e205d.prod_date         := rec_restraint.prod_date;
          v_e205d.item              := rec_s_mlbom1.item;
          v_e205d.revision          := rec_s_mlbom1.revision;
          v_e205d.item_type         := rec_s_mlbom2.type_;            -- モジュールの品種タイプ
          v_e205d.cus_buy_loc       := c_glovia_null_string;          -- 顧客品目番号
          v_e205d.cus_rev           := c_glovia_null_string;          -- 顧客品目版数
          v_e205d.car               := rec_restraint.issue_num;       -- 車種（号口品番）
          v_e205d.bind_qty          := TO_NUM( SUBSTR(rec_s_mlbom1.item, 4, 2) );         -- 拘束数
          v_e205d.type_memo         := c_glovia_null_string;          -- 通称

          IF v_module_stack_cnt > TRUNC( rec_s_mlbom2.module_qty / rec_s_mlbom2.qty ) THEN
            v_e205d.good_qty        := TRUNC( rec_s_mlbom2.module_qty / rec_s_mlbom2.qty );
          ELSE
            v_e205d.good_qty        := v_module_stack_cnt;
          END IF;

          v_e205d_cnt := v_e205d_cnt + 1;
          pr_regist_e205d( v_e205d );

          -- 理論在庫更新処理
          v_e215d.ccn               := rec_restraint.ccn;
          v_e215d.budget_group      := rec_restraint.budget_group;
          v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
          v_e215d.item              := rec_s_mlbom2.item;
          v_e215d.revision          := rec_s_mlbom2.revision;

          IF v_module_stack_cnt > TRUNC( rec_s_mlbom2.module_qty / rec_s_mlbom2.qty ) THEN
            v_e215d.qty             := - ROUND( TRUNC( rec_s_mlbom2.module_qty / rec_s_mlbom2.qty ) * rec_s_mlbom2.qty, c_round_digit1 );
          ELSE
            v_e215d.qty             := - ROUND( v_module_stack_cnt * rec_s_mlbom2.qty, c_round_digit1 );
          END IF;

          v_e215d_cnt := v_e215d_cnt + 1;
          pr_regist_e215d( 0, v_e215d );

          /*** デバック用 ***/
          --g_buffer := '■在庫あり■';
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := '予算単位：' || v_e205d.budget_group;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := 'ラインコード：' || v_e205d.line;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := 'スタック品番：' || v_e205d.item || ' 版数：' || v_e205d.revision;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := '品種タイプ：' || v_e205d.item_type;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := '生産数：' || v_e205d.good_qty;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := 'モジュール数：' || rec_s_mlbom2.module_qty;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := 'モジュール構成数：' || rec_s_mlbom2.qty;
          --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          /*** デバック用 ***/

          -- モジュール消費されていないスタック数を計算
          v_module_stack_cnt := v_module_stack_cnt - TRUNC(rec_s_mlbom2.module_qty / rec_s_mlbom2.qty);

          exit when v_module_stack_cnt <= 0;
        END IF;
      END LOOP;

      -- モジュール消費可能な在庫がない場合

      IF (v_module_stack_cnt > 0) THEN


        -- 生産実績（仮拘束・スタック）追加、更新処理
        v_e205d.ccn               := rec_restraint.ccn;
        v_e205d.budget_group      := rec_restraint.budget_group;
        v_e205d.line              := rec_restraint.line;
        v_e205d.prod_date         := rec_restraint.prod_date;
        v_e205d.item              := rec_s_mlbom1.item;              -- スタック品
        v_e205d.revision          := rec_s_mlbom1.revision;          -- スタック品
        v_e205d.item_type         := v_fst_module_type;              -- モジュールの品種タイプ
        v_e205d.cus_buy_loc       := c_glovia_null_string;           -- 顧客品目番号
        v_e205d.cus_rev           := c_glovia_null_string;           -- 顧客品目版数
        v_e205d.car               := rec_restraint.issue_num;        -- 車種（号口品番）
        v_e205d.bind_qty          := TO_NUM( SUBSTR(rec_s_mlbom1.item, 4, 2) );         -- 拘束数
        v_e205d.type_memo         := c_glovia_null_string;           -- 通称
        v_e205d.good_qty          := v_module_stack_cnt;

        v_e205d_cnt := v_e205d_cnt + 1;

        /*** デバック用 ***/
        --g_buffer := '■在庫なし■';
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '予算単位：' || v_e205d.budget_group;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'ラインコード：' || v_e205d.line;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '生産日：' || v_e205d.prod_date;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := 'スタック品番：' || v_e205d.item || ' 版数：' || v_e205d.revision;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '品種タイプ：' || v_e205d.item_type;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --g_buffer := '生産数：' || v_e205d.good_qty;
        --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        /*** デバック用 ***/

        IF v_fst_module_type IS NULL THEN
          g_buffer := 'モジュール品番取得件数 0件';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '会社コード：' || rec_restraint.ccn;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '予算単位コード：' || rec_restraint.budget_group;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '生産日：' || rec_restraint.prod_date;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := 'スタック品番：' || rec_s_mlbom1.item;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := 'スタック版数：' || rec_s_mlbom1.revision;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '車種：' || rec_restraint.issue_num;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '拘束数：' || TO_NUM( SUBSTR(rec_s_mlbom1.item, 4, 2) );
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        END IF;

        pr_regist_e205d( v_e205d );

        -- 拘束種別が '2' (仮⇒本拘束) の場合
        IF rec_restraint.bind_kind = c_bind_kind2 THEN

          -- 理論在庫更新処理
          v_e215d.ccn               := rec_restraint.ccn;
          v_e215d.budget_group      := rec_restraint.budget_group;
          v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
          v_e215d.item              := v_fst_module_item;
          v_e215d.revision          := v_fst_module_revision;
          v_e215d.qty               := - ROUND( v_module_stack_cnt * v_fst_module_qty, c_round_digit1 );

          v_e215d_cnt := v_e215d_cnt + 1;
          pr_regist_e215d( 0, v_e215d );

        -- 拘束種別が '1' (本⇒再拘束) の場合
        ELSIF rec_restraint.bind_kind = c_bind_kind1 THEN

          -- 理論在庫数の取得
          BEGIN
            SELECT qty INTO v_e215d_qty
              FROM c_e215d
             WHERE ccn          = rec_restraint.ccn
               AND budget_group = rec_restraint.budget_group
               AND stock_ym     = TO_CHAR( rec_restraint.prod_date, 'YYYYMM')
               AND item         = v_fst_module_item
               AND revision     = v_fst_module_revision
             ;
          EXCEPTION
            WHEN NO_DATA_FOUND THEN
              v_e215d_qty := 0;
          END;

          /***** PEVE入出庫履歴追加処理(スタック出庫情報) *****/
          -- 入出庫履歴No取得
          C_X9129Q.pr_get_rec_iss_no(  p_ccn
                                     , rec_restraint.mas_loc
                                     , c_num_type2
                                     , rec_restraint.prod_date
                                     , v_ret_code_stack
                                     , v_rec_iss_no_stack
                                    );
          IF v_ret_code_stack <> c_ret_code_ok THEN
            RETURN c_ret_code_error;
          END IF;

          v_c206d_stack.ccn               := p_ccn;                                                 -- 会社コード
          v_c206d_stack.mas_loc           := rec_restraint.mas_loc;                                 -- マスタLOC
          v_c206d_stack.rec_iss_no        := v_rec_iss_no_stack;                                    -- 入出庫履歴No
          v_c206d_stack.item              := rec_restraint.bind_item;                               -- 品番
          v_c206d_stack.revision          := rec_restraint.bind_revision;                           -- 版数
          v_c206d_stack.budget_group      := rec_restraint.budget_group;                            -- 予算単位
          v_c206d_stack.posting_date      := rec_restraint.prod_date;                               -- 入出庫日付
          v_c206d_stack.reason            := c_reason_kn;                                           -- 理由
          v_c206d_stack.in_out_code       := c_in_out_code_s;                                       -- 入出庫コード
          v_c206d_stack.stock_um          := rec_restraint.stock_um;                                -- 在庫単位

          IF rec_restraint.scalar IS NULL THEN                                                      -- 入出庫数(換算値が設定されている場合は換算する)
            v_c206d_stack.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
                                                                  * rec_restraint.bind_qty
                                                                  - v_e215d_qty
                                                                )
                                                                / rec_restraint.bef_bind_qty
                                                               , 0
                                                              )
                                                  , c_round_digit1
                                                  );
          ELSE
            v_c206d_stack.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
                                                                  * rec_restraint.bind_qty
                                                                  - v_e215d_qty
                                                                )
                                                                / rec_restraint.bef_bind_qty
                                                              , 0
                                                              )
                                                    * rec_restraint.scalar
                                                  , c_round_digit1
                                                  );
          END IF;

          v_c206d_stack.buy_um            := rec_restraint.buy_um;                                  -- 購買単位
          v_c206d_stack.buy_qty           := fn_roundup( (   v_module_stack_cnt
                                                           * rec_restraint.bind_qty
                                                           - v_e215d_qty
                                                         )
                                                         / rec_restraint.bef_bind_qty
                                                       , 0
                                                       );                                           -- 購買単位入出庫数

          v_c206d_stack_cnt := v_c206d_stack_cnt + 1;
          pr_regist_c206d( v_c206d_stack );


          /*****  PEVE入出庫履歴追加処理(モジュール入庫情報)  *****/
          -- 入出庫履歴No取得
          C_X9129Q.pr_get_rec_iss_no(  p_ccn
                                     , rec_restraint.mas_loc
                                     , c_num_type1
                                     , rec_restraint.prod_date
                                     , v_ret_code_module
                                     , v_rec_iss_no_module
                                    );
          IF v_ret_code_module <> c_ret_code_ok THEN
            RETURN c_ret_code_error;
          END IF;

          v_c206d_module.ccn               := p_ccn;                      -- 会社コード
          v_c206d_module.mas_loc           := rec_restraint.mas_loc;      -- マスタLOC
          v_c206d_module.rec_iss_no        := v_rec_iss_no_module;        -- 入出庫履歴No
          v_c206d_module.item              := v_fst_module_item;          -- 品番
          v_c206d_module.revision          := v_fst_module_revision;      -- 版数
          v_c206d_module.budget_group      := rec_restraint.budget_group; -- 予算単位
          v_c206d_module.posting_date      := rec_restraint.prod_date;    -- 入出庫日付
          v_c206d_module.reason            := c_reason_zs;                -- 理由
          v_c206d_module.in_out_code       := c_in_out_code_n;            -- 入出庫コード
          v_c206d_module.stock_um          := v_fst_module_stock_um;      -- 在庫単位

          IF v_fst_module_scalar IS NULL THEN                             -- 入出庫数(換算値が設定されている場合は換算する)
            v_c206d_module.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
                                                                   * rec_restraint.bind_qty
                                                                   - v_e215d_qty
                                                                 )
                                                                 / rec_restraint.bef_bind_qty
                                                                 , 0
                                                               )
                                                     * rec_restraint.bef_bind_qty
                                                   , c_round_digit1
                                                   );
          ELSE
            v_c206d_module.stock_qty       := ROUND( fn_roundup( (   v_module_stack_cnt
                                                                     * rec_restraint.bind_qty
                                                                     - v_e215d_qty
                                                                   )
                                                                   / rec_restraint.bef_bind_qty
                                                                   , 0
                                                                 )
                                                       * rec_restraint.bef_bind_qty
                                                       * v_fst_module_scalar
                                                     , c_round_digit1
                                                     );
          END IF;

          v_c206d_module.buy_um            := v_fst_module_buy_um;                                        -- 購買単位
          v_c206d_module.buy_qty           := ROUND( fn_roundup( (   v_module_stack_cnt
                                                                   * rec_restraint.bind_qty
                                                                   - v_e215d_qty
                                                                 )
                                                                 / rec_restraint.bef_bind_qty
                                                                 , 0
                                                               )
                                                     * rec_restraint.bef_bind_qty
                                                   , c_round_digit1
                                                   );                                                    -- 購買単位入出庫数

          v_regist := TRUE;
          v_c206d_module_cnt := v_c206d_module_cnt + 1;
          pr_regist_c206d( v_c206d_module );

          -- 理論在庫更新処理
          v_e215d.ccn               := p_ccn;
          v_e215d.budget_group      := rec_restraint.budget_group;
          v_e215d.stock_ym          := TO_CHAR( rec_restraint.prod_date, 'YYYYMM');
          v_e215d.item              := v_fst_module_item;
          v_e215d.revision          := v_fst_module_revision;
          v_e215d.qty               := ROUND( fn_roundup( (   v_module_stack_cnt
                                                            * rec_restraint.bind_qty
                                                            - v_e215d_qty
                                                          )
                                                          / rec_restraint.bef_bind_qty
                                                          , 0
                                                        )
                                               * rec_restraint.bef_bind_qty
                                             , c_round_digit1
                                             )
                                       - ROUND( v_module_stack_cnt * rec_restraint.bind_qty, c_round_digit1 );

          v_e215d_cnt := v_e215d_cnt + 1;
          pr_regist_e215d( 0, v_e215d );

        END IF;
      END IF;
    END LOOP;

    /*
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, 'DEBUG', '===================================');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, 'DEBUG', rec_restraint.item);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, 'DEBUG', rec_restraint.revision);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, 'DEBUG', v_module_stack_cnt);
    */

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]　追加件数(更新件数)：' || TO_CHAR( v_e205d_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫[C_E215D]　追加件数(更新件数)：' || TO_CHAR( v_e215d_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve入出庫履歴(スタック出庫情報)[C_C206D]　追加件数(更新件数)：' || TO_CHAR( v_c206d_stack_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve入出庫履歴(モジュール入庫情報)[C_C206D]　追加件数(更新件数)：' || TO_CHAR( v_c206d_module_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  --g_buffer := '作業日報出庫指示情報[C_U236D]　追加件数(更新件数)：' || TO_CHAR( v_u236d_cnt );
  --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM s_mlbom
    WHERE process_id IN ( v_process_id1, v_process_id2, v_process_id3 )
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_proc_restraint1;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 作業日報出庫指示情報削除
  概要   : 作業日報出庫指示情報を削除
  名前   : pr_delete_u236d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
--PROCEDURE pr_delete_u236d(
--    p_ccn         IN  VARCHAR2
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名

--BEGIN

--  -- 実行中プロシジャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_delete_u236d';

  -------------------
  -- 削除          --
  -------------------
--  DELETE
--    FROM zv_c_u236d
--    WHERE EXISTS ( SELECT *
--                   FROM   zv_c_u267d
--                   WHERE  zv_c_u267d.ccn          = zv_c_u236d.ccn
--                   AND    zv_c_u267d.budget_group = zv_c_u236d.budget_group_from
--                   AND    zv_c_u267d.line         = zv_c_u236d.rtg_line_from
--                   AND    zv_c_u267d.prod_date    = zv_c_u236d.ship_date
--                   AND    zv_c_u267d.ccn          = p_ccn
--                   AND    zv_c_u267d.link_flg     = c_edit_target
--                 )
--  ;


  -- 処理結果ログ出力
--  g_buffer := '[作業日報出庫指示情報] 削除件数：' || TO_CHAR( SQL%ROWCOUNT );
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
--  g_active_proc := v_save_active_proc;

--  RETURN;

--EXCEPTION

--  WHEN OTHERS THEN

    -- [作業日報出庫指示情報]削除エラー
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0257, c_message_E0257);

--    RAISE;

--END pr_delete_u236d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 処理対象取得（不良・ロス実績_材料）で取得したデータを
           不良ロス実績（正規）へ反映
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

  v_bind_ccn                c_u220d.ccn%type;                   -- バインド変数（会社コード）
  v_bind_link_flg           c_u220d.link_flg%type;              -- バインド変数（連携フラグ）
  v_bind_lock_date          c_u226d.lock_date%type;             -- バインド変数（タイムスタンプ日付）
  v_bind_lock_time          c_u226d.lock_time%type;             -- バインド変数（タイムスタンプ時刻）
  v_bind_insert_dtm         c_u226d.insert_dtm%type;            -- バインド変数（データ登録日時）
  v_bind_insert_program     c_u226d.insert_program%type;        -- バインド変数（データ登録元プログラム）
  v_bind_insert_id          c_u226d.insert_id%type;             -- バインド変数（データ登録元リソース）
  v_bind_update_dtm         c_u226d.update_dtm%type;            -- バインド変数（データ更新日時）
  v_bind_update_program     c_u226d.update_program%type;        -- バインド変数（データ更新元プログラム）
  v_bind_update_id          c_u226d.update_id%type;             -- バインド変数（データ更新元リソース）
  v_bind_characters_short1  c_x107d.characters_short1%type;     -- バインド変数（文字１）
  v_bind_characters_short2  c_x107d.characters_short2%type;     -- バインド変数（文字２）
  v_bind_characters_short3  c_x107d.characters_short3%type;     -- バインド変数（文字３）
  v_bind_characters_short4  c_x107d.characters_short4%type;     -- バインド変数（文字４）
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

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

    v_bind_characters_short1 := rec.characters_short1;          -- 文字１(転送元テーブル名)
    v_bind_characters_short2 := rec.characters_short2;          -- 文字２(転送元項目名)
    v_bind_characters_short3 := rec.characters_short3;          -- 文字３(小区分コード)
    v_bind_characters_short4 := rec.characters_short4;          -- 文字４(大区分コード)


    -- SQL --
    v_sql1 :=' MERGE INTO c_e206d  e206d '
           ||'   USING '
           ||'     ( SELECT '
           ||'           tbl_1.ccn '                                                      -- 会社コード
           ||'         , tbl_1.budget_group '                                             -- 予算単位コード
           ||'         , tbl_1.line '                                                     -- ラインコード
           ||'         , tbl_1.prod_date '                                                -- 生産日
           ||'         , tbl_1.item '                                                     -- 品目
           ||'         , tbl_1.revision '                                                 -- 版数
           ||'         , tbl_1.good_out_small_class '                                     -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                     -- 良品外大区分
           ||'         , SUM( tbl_1.loss_value) AS loss_defect_qty '                      -- 不良ロス数
           ||'       FROM ';
    v_sql2 := '        ( SELECT '
           ||'               get_tbl.ccn '                                                -- 会社コード
           ||'             , get_tbl.budget_group '                                       -- 予算単位コード
           ||'             , get_tbl.line '                                               -- ラインコード
           ||'             , get_tbl.prod_date '                                          -- 生産日
           ||'             , get_tbl.item '                                               -- 品目
           ||'             , get_tbl.revision '                                           -- 版数
           ||'             , :v_bind_pos01 AS good_out_small_class '                      -- 良品外小区分（バインド変数１)
           ||'             , :v_bind_pos02 AS good_out_large_class '                      -- 良品外大区分（バインド変数２)
           ||'             , get_tbl.' || v_bind_characters_short2 || ' AS loss_value '   -- 不良ロス数
--         ||'           FROM '
--         ||'             c_u220d  u220d '                            -- <作業日報ヘッダ（パック・生産）>
           ||'           FROM ( '
           ||'                         SELECT ccn, budget_group, line, prod_date FROM zv_c_u220d WHERE ccn = :v_bind_posA AND link_flg = :v_bind_posB '  -- <作業日報ヘッダ（パック・生産）>
           ||'                  UNION  SELECT ccn, budget_group, line, prod_date FROM zv_c_u267d WHERE ccn = :v_bind_posC AND link_flg = :v_bind_posD '  -- <作業日報ヘッダ（パック・稼働）>
           ||'                ) u220d '
           ||'             INNER JOIN'
           ||'           ' || v_bind_characters_short1 || ' get_tbl '  -- <取得元テーブル>
           ||'               ON '
           ||'                     get_tbl.ccn          = u220d.ccn '                     -- 会社コード
           ||'                 AND get_tbl.budget_group = u220d.budget_group '            -- 予算単位コード
           ||'                 AND get_tbl.line         = u220d.line '                    -- ラインコード
           ||'                 AND get_tbl.prod_date    = u220d.prod_date '               -- 生産日
--         ||'           WHERE '
--         ||'                 u220d.ccn                = :v_bind_pos03 '                 -- 会社コード  （バインド変数３)
--         ||'             AND u220d.link_flg           = :v_bind_pos04 '                 -- 連携フラグ  （バインド変数４)
           ||'         ) tbl_1 ';
    v_sql3 :='       GROUP BY '
           ||'           tbl_1.ccn '                                                      -- 会社コード
           ||'         , tbl_1.budget_group '                                             -- 予算単位コード
           ||'         , tbl_1.line '                                                     -- ラインコード
           ||'         , tbl_1.prod_date '                                                -- 生産日
           ||'         , tbl_1.item '                                                     -- 品目
           ||'         , tbl_1.revision '                                                 -- 版数
           ||'         , tbl_1.good_out_small_class '                                     -- 良品外小区分
           ||'         , tbl_1.good_out_large_class '                                     -- 良品外大区分
           ||'     ) data '
           ||'   ON( '
           ||'         e206d.ccn                        = data.ccn '                      -- 会社コード
           ||'     AND e206d.budget_group               = data.budget_group '             -- 予算単位コード
           ||'     AND e206d.line                       = data.line '                     -- ラインコード
           ||'     AND e206d.prod_date                  = data.prod_date '                -- 生産日
           ||'     AND e206d.item                       = data.item '                     -- 品目
           ||'     AND e206d.revision                   = data.revision '                 -- 版数
           ||'     AND e206d.good_out_small_class       = data.good_out_small_class '     -- 良品外小区分
           ||'   ) ';
    v_sql4 :=' WHEN MATCHED THEN '
           ||'   UPDATE SET '
           ||'       e206d.loss_defect_qty              = e206d.loss_defect_qty + data.loss_defect_qty '          -- 不良ロス数
           ||'     , e206d.lock_date                    = :v_bind_pos05 '                 -- タイムスタンプ日付    （バインド変数５）
           ||'     , e206d.lock_time                    = :v_bind_pos06 '                 -- タイムスタンプ時刻    （バインド変数６）
           ||'     , e206d.update_dtm                   = :v_bind_pos07 '                 -- データ更新日時        （バインド変数７）
           ||'     , e206d.update_program               = :v_bind_pos08 '                 -- データ更新元プログラム（バインド変数８）
           ||'     , e206d.update_id                    = :v_bind_pos09 '                 -- データ更新元リソース  （バインド変数９）
           ||'   WHERE '
           ||'     data.loss_defect_qty IS NOT NULL ';
    v_sql5 :=' WHEN NOT MATCHED THEN '
           ||'   INSERT( '
           ||'       ccn '                                  -- 会社コード
           ||'     , budget_group '                         -- 予算単位コード
           ||'     , line '                                 -- ラインコード
           ||'     , prod_date '                            -- 生産日
           ||'     , item '                                 -- 品目
           ||'     , revision '                             -- 版数
           ||'     , good_out_small_class '                 -- 良品外小区分
           ||'     , good_out_large_class '                 -- 良品外大区分
           ||'     , loss_defect_qty '                      -- 不良ロス数
           ||'     , total_class01 '                        -- 集計区分01
           ||'     , total_class02 '                        -- 集計区分02
           ||'     , total_class03 '                        -- 集計区分03
           ||'     , user_alpha1 '                          -- ユーザ英字１
           ||'     , user_alpha2 '                          -- ユーザ英字２
           ||'     , user_alpha3 '                          -- ユーザ英字３
           ||'     , user_num1 '                            -- ユーザ数字１
           ||'     , user_num2 '                            -- ユーザ数字２
           ||'     , user_num3 '                            -- ユーザ数字３
           ||'     , user_date '                            -- ユーザ日付
           ||'     , user_time '                            -- ユーザ時間
           ||'     , lock_date '                            -- タイムスタンプ日付
           ||'     , lock_time '                            -- タイムスタンプ時刻
           ||'     , insert_dtm '                           -- データ登録日時
           ||'     , insert_program '                       -- データ登録元プログラム
           ||'     , insert_id '                            -- データ登録元リソース
           ||'     , update_dtm '                           -- データ更新日時
           ||'     , update_program '                       -- データ更新元プログラム
           ||'     , update_id '                            -- データ更新元リソース
           ||'   ) ';
    v_sql6 :='   VALUES ( '
           ||'       data.ccn '                             -- 会社コード
           ||'     , data.budget_group '                    -- 予算単位コード
           ||'     , data.line '                            -- ラインコード
           ||'     , data.prod_date '                       -- 生産日
           ||'     , data.item '                            -- 品目
           ||'     , data.revision '                        -- 版数
           ||'     , data.good_out_small_class '            -- 良品外小区分
           ||'     , data.good_out_large_class '            -- 良品外大区分
           ||'     , data.loss_defect_qty '                 -- 不良ロス数
           ||'     , ''' || c_glovia_null_string || ''''    -- 集計区分01
           ||'     , ''' || c_glovia_null_string || ''''    -- 集計区分02
           ||'     , ''' || c_glovia_null_string || ''''    -- 集計区分03
           ||'     , ''' || c_glovia_null_string || ''''    -- ユーザ英字１
           ||'     , ''' || c_glovia_null_string || ''''    -- ユーザ英字２
           ||'     , ''' || c_glovia_null_string || ''''    -- ユーザ英字３
           ||'     , ' || c_glovia_default_number           -- ユーザ数字１
           ||'     , ' || c_glovia_default_number           -- ユーザ数字２
           ||'     , ' || c_glovia_default_number           -- ユーザ数字３
           ||'     , NULL '                                 -- ユーザ日付
           ||'     , ''' || c_glovia_null_string || ''''    -- ユーザ時間
           ||'     , :v_bind_pos10 '                        -- タイムスタンプ日付    （バインド変数１０）
           ||'     , :v_bind_pos11 '                        -- タイムスタンプ時刻    （バインド変数１１）
           ||'     , :v_bind_pos12 '                        -- データ登録日時        （バインド変数１２）
           ||'     , :v_bind_pos13 '                        -- データ登録元プログラム（バインド変数１３）
           ||'     , :v_bind_pos14 '                        -- データ登録元リソース  （バインド変数１４）
           ||'     , :v_bind_pos15 '                        -- データ更新日時        （バインド変数１５）
           ||'     , :v_bind_pos16 '                        -- データ更新元プログラム（バインド変数１６）
           ||'     , :v_bind_pos17 '                        -- データ更新元リソース  （バインド変数１７）
           ||'   ) '
           ||'   WHERE '
           ||'     data.loss_defect_qty IS NOT NULL ';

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
           v_bind_characters_short3               -- 良品外小区分          （バインド変数１）
         , v_bind_characters_short4               -- 良品外大区分          （バインド変数２）
         , v_bind_ccn                             -- 会社コード            （バインド変数Ａ）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数Ｂ）
         , v_bind_ccn                             -- 会社コード            （バインド変数Ｃ）
         , v_bind_link_flg                        -- 連携フラグ            （バインド変数Ｄ）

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
  g_buffer := '不良ロス実績[C_E206D]　追加件数(更新件数)：' || TO_CHAR( v_rec_num);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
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


/* 2015-06-10  FW)YONEYAMA  del-start     V1.012 */
--/* 2015-02-23  FW)YONEYAMA  add-start     V1.008 */
--/*******************************************************************************
--  タイプ : プロシージャ
--  機能   : 作業日報出庫指示情報追加処理
--  概要   : ※暫定対応  [作業日報出庫指示情報] に追加、更新する。
--  名前   : pr_regist_u236d
----------------------------------------------------------------------------------
--  パラメタ一覧
--    p_ccn      : IN  会社コード
--*******************************************************************************/
--PROCEDURE pr_add_u236d(
--    p_ccn     IN  VARCHAR2
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
--BEGIN

--  -- 実行中プロシージャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_add_u236d';

--  ----------------------
--  -- 出庫指示情報削除 --
--  ----------------------
--  DELETE
--  FROM  c_u236d
--  WHERE (   ccn
--          , budget_group_from
--          , ship_date
--        ) IN
--        (
--          SELECT DISTINCT
--              ccn
--            , budget_group
--            , prod_date
--          FROM
--            zv_c_u267d
--          WHERE
--                ccn      = p_ccn
--            AND link_flg = c_edit_target
--        )
--    AND car   = 'J/B'         -- 車種J/Bのみ削除
--  ;
--
--  -- 処理結果ログ出力
--  g_buffer := '作業日報出庫指示情報削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--  ----------------------
--  -- 出庫指示情報作成 --
--  ----------------------
--  INSERT INTO c_u236d(
--      ccn                  -- 会社コード
--    , ship_date            -- 出庫日
--    , budget_group_from    -- 出庫元予算単位コード
--    , rtg_line_from        -- 出庫元ラインコード
--    , item                 -- 品目番号
--    , revision             -- 版数
--    , car                  -- 車種
--    , budget_group_to      -- 出庫先予算単位コード
--    , qty                  -- 送り数
--    , zone_from            -- 出庫元ゾーンコード
--    , lock_date            -- タイムスタンプ日付
--    , lock_time            -- タイムスタンプ時刻
--    , insert_dtm           -- データ登録日時
--    , insert_program       -- データ登録元プログラム
--    , insert_id            -- データ登録元リソース
--    , update_dtm           -- データ更新日時
--    , update_program       -- データ更新元プログラム
--    , update_id            -- データ更新元リソース
--  )
--  SELECT
--      u222d.ccn                -- 会社コード
--    , u222d.prod_date          -- 出庫日
--    , u222d.budget_group       -- 出庫元予算単位コード
--    , u222d.line               -- 出庫元ラインコード
--    , u222d.item               -- 品目番号
--    , u222d.revision           -- 版数
--    , u222d.issue_num          -- 車種
--    , '12P8X'                  -- 出庫先予算単位コード
--    , SUM( NVL( u222d.shipping, 0) )   -- 送り数（出荷）
--    , '61D0'                   -- 出庫元ゾーンコード
--    , TRUNC( SYSDATE )                   -- タイムスタンプ日付
--    , TO_CHAR( SYSDATE , 'HH24MISS' )    -- タイムスタンプ時刻
--    , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' ) -- データ登録日時
--    , c_program_name           -- データ登録元プログラム
--    , c_resource_id            -- データ登録元リソース
--    , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' ) -- データ更新日時
--    , c_program_name           -- データ更新元プログラム
--    , c_resource_id            -- データ更新元リソース
--  FROM
--    zv_c_u267d  u267d
--    INNER JOIN
--      zv_c_u222d  u222d    -- <作業日報生産出荷実績情報（パック）>
--    ON
--          u222d.ccn          = u267d.ccn          -- 会社コード
--      AND u222d.budget_group = u267d.budget_group -- 予算単位コード
--      AND u222d.line         = u267d.line         -- ラインコード
--      AND u222d.prod_date    = u267d.prod_date    -- 生産日
--  WHERE
--        u267d.ccn            = p_ccn              -- 会社コード
--    AND u267d.link_flg       = c_edit_target      -- 連携フラグ
--    AND u267d.budget_group  <> '12P8X'            -- 予算単位コード
--    AND u222d.issue_num      = 'J/B'              -- 車種
--  GROUP BY
--      u222d.ccn                -- 会社コード
--    , u222d.prod_date          -- 出庫日
--    , u222d.budget_group       -- 出庫元予算単位コード
--    , u222d.line               -- 出庫元ラインコード
--    , u222d.item               -- 品目番号
--    , u222d.revision           -- 版数
--    , u222d.issue_num          -- 車種
--    , '12P8X'                  -- 出庫先予算単位コード
--    , '61D0'                   -- 出庫元ゾーンコード
--  ;

--  -- 処理結果ログ出力
--  g_buffer := '作業日報出庫指示情報追加：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

--  -- 実行中プロシージャ名を復元
--  g_active_proc := v_save_active_proc;

--  RETURN;

--EXCEPTION

--  WHEN OTHERS THEN

--    -- [作業日報出庫指示情報]追加エラー
--    g_buffer := '作業日報出庫指示情報[C_U236D]の登録でエラーが発生しました。';
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--    RAISE;

--END pr_add_u236d;
--/* 2015-02-23  FW)YONEYAMA  add-end       V1.008 */
/* 2015-06-10  FW)YONEYAMA  del-end       V1.012 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索し、後続バッチを呼び出す。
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_ret                 NUMBER(3);                -- 処理結果コード
  v_rec_num             NUMBER(5) := 0;           -- 処理件数
  v_exception           EXCEPTION;                -- ユーザ定義例外

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budget_batchs';


  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group(
    p_ccn
  )
  LOOP

    -- 処理件数
    v_rec_num := v_rec_num + 1;


    -- 材料消費バッチ呼び出し
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費バッチ実行');
    v_ret := C_E0332Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE v_exception;
    END IF;

    -- 仮拘束車種(再拘束含む)処理
    --IF g_val_ccn.EXISTS( p_ccn || '_' || rec.budget_group ) THEN
    --  IF fn_proc_restraint2( p_ccn, rec.budget_group ) <> c_ret_code_ok THEN
    --    RAISE v_exception;
    --  END IF;
    --END IF;

    -- 出庫指示バッチ呼び出し
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示バッチ実行');
    v_ret := C_E0331Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE  v_exception;
    END IF;

    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）バッチ実行');
    v_ret := C_E0506Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE v_exception;
    END IF;

    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）バッチ実行');
    v_ret := C_E0507Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE v_exception;
    END IF;

  END LOOP;

  -- ログ出力（処理件数）
  g_buffer := '予算単位コード処理件数：' || TO_CHAR( v_rec_num);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 後続処理バッチエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_rec_num) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_budget_batchs;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 仮拘束車種(再拘束含む)処理
  概要   : 仮拘束車種(再拘束含む)のデータを検索して、[理論在庫数]、
           [peve入出庫履歴]、[作業日報出庫指示情報]に追加、更新する。
  名前   : fn_proc_restraint2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
/*FUNCTION fn_proc_restraint2(
    p_ccn               IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_regist              BOOLEAN := FALSE;
  v_array_name          VARCHAR2(99):= '';

  v_process_id1         VARCHAR2(8) := 0;         -- C_X9105Q.MAINに渡すPROCESS_ID

  v_module_stack_cnt    NUMBER(12)  := 0;         -- モジュール消費スタック残数

  v_e215d               c_e215d%ROWTYPE;          -- 理論在庫
  v_c206d_stack         c_c206d%ROWTYPE;          -- peve入出庫履歴(スタック出庫情報)
  v_c206d_module        c_c206d%ROWTYPE;          -- peve入出庫履歴(モジュール入庫情報)
  v_u236d               c_u236d%ROWTYPE;          -- 作業日報出庫指示情報

  v_e215d_cnt           NUMBER(10) := 0;          -- 追加件数
  v_c206d_stack_cnt     NUMBER(10) := 0;          -- 追加件数
  v_c206d_module_cnt    NUMBER(10) := 0;          -- 追加件数
  v_u236d_cnt           NUMBER(10) := 0;          -- 追加件数

  v_ret_code_stack      NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no_stack    c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No

  v_ret_code_module     NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no_module   c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_proc_restraint2';

  -- PROCESS_ID作成 --
  v_process_id1 := C_E0901Q.FN_GET_SEQ_NEXTVAL();     -- 再拘束用モジュール品と拘束部材
  v_array_name  := p_ccn || '_' || p_budget_group;

  ---------------------------
  -- メイン
  ---------------------------
  FOR v_array_cnt in 1..g_val_ccn( v_array_name ).COUNT
  LOOP
    -- モジュール消費スタック残数を設定
    v_module_stack_cnt := g_val_module_stack_cnt( v_array_name )( v_array_cnt );

    -- PEVE入出庫履歴追加処理(スタック出庫情報)
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(  p_ccn
                               , g_val_mas_loc( v_array_name )(v_array_cnt)
                               , c_num_type2
                               , g_val_prod_date( v_array_name )(v_array_cnt)
                               , v_ret_code_stack
                               , v_rec_iss_no_stack
                              );
    IF v_ret_code_stack <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;

    v_c206d_stack.ccn               := p_ccn;                                                                -- 会社コード
    v_c206d_stack.mas_loc           := g_val_mas_loc( v_array_name )(v_array_cnt);                           -- マスタLOC
    v_c206d_stack.rec_iss_no        := v_rec_iss_no_stack;                                                   -- 入出庫履歴No
    v_c206d_stack.item              := g_val_bind_item( v_array_name )(v_array_cnt);                         -- 品番
    v_c206d_stack.revision          := g_val_bind_revision( v_array_name )(v_array_cnt);                     -- 版数
    v_c206d_stack.budget_group      := p_budget_group;                                                       -- 予算単位
    v_c206d_stack.posting_date      := g_val_prod_date( v_array_name )(v_array_cnt);                         -- 入出庫日付
    v_c206d_stack.reason            := c_reason_kn;                                                          -- 理由
    v_c206d_stack.in_out_code       := c_in_out_code_s;                                                      -- 入出庫コード
    v_c206d_stack.stock_um          := g_val_stock_um( v_array_name )(v_array_cnt);                          -- 在庫単位

    IF g_val_scalar( v_array_name )(v_array_cnt) IS NULL THEN                                                -- 入出庫数(換算値が設定されている場合は換算する)
      v_c206d_stack.stock_qty       := fn_roundup( v_module_stack_cnt
                                                 * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                 / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                 , 0
                                                 );
    ELSE
      v_c206d_stack.stock_qty       := ROUND( fn_roundup( v_module_stack_cnt
                                                        * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                        / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                        , 0
                                                        )
                                                        * g_val_scalar( v_array_name )(v_array_cnt)
                                            , c_round_digit1
                                            );
    END IF;

    v_c206d_stack.buy_um            := g_val_buy_um( v_array_name )(v_array_cnt);                             -- 購買単位
    v_c206d_stack.buy_qty           := fn_roundup( v_module_stack_cnt
                                                 * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                 / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                 , 0
                                                 );                                                           -- 購買単位入出庫数

    v_c206d_stack_cnt := v_c206d_stack_cnt + 1;
    pr_regist_c206d( v_c206d_stack );


    -- 正展開処理 --
    C_X9105Q.MAIN(
      v_process_id1,
      p_ccn,
      g_val_bind_item( v_array_name )(v_array_cnt),
      g_val_bind_revision( v_array_name )(v_array_cnt),
      c_bcr_type,
      c_bcr_alt,
      c_assem_qty,
      c_incl_cost,
      c_incl_alt,
      g_val_prod_date( v_array_name )(v_array_cnt),
      c_summary,
      c_sort,
      c_serial_trace,
      c_dmy_pass,
      c_ml
    );

    -- 初期化
    v_regist := FALSE;

    -- 正展開されたTBLよりデータを取得 --
    FOR rec_s_mlbom3 IN cur_s_mlbom3 (
        p_ccn
      , v_process_id1
    )
    LOOP
      IF rec_s_mlbom3.saikousoku = c_flg_y THEN

        -- 最初の再拘束用モジュール品のみ処理
        IF v_regist = FALSE THEN

          -- PEVE入出庫履歴追加処理(モジュール入庫情報)
          -- 入出庫履歴No取得
          C_X9129Q.pr_get_rec_iss_no(  p_ccn
                                     , g_val_mas_loc( v_array_name )(v_array_cnt)
                                     , c_num_type1
                                     , g_val_prod_date( v_array_name )(v_array_cnt)
                                     , v_ret_code_module
                                     , v_rec_iss_no_module
                                    );
          IF v_ret_code_module <> c_ret_code_ok THEN
            RETURN c_ret_code_error;
          END IF;

          v_c206d_module.ccn               := p_ccn;                                           -- 会社コード
          v_c206d_module.mas_loc           := g_val_mas_loc( v_array_name )(v_array_cnt);      -- マスタLOC
          v_c206d_module.rec_iss_no        := v_rec_iss_no_module;                             -- 入出庫履歴No
          v_c206d_module.item              := rec_s_mlbom3.item;                               -- 品番
          v_c206d_module.revision          := rec_s_mlbom3.revision;                           -- 版数
          v_c206d_module.budget_group      := p_budget_group;                                  -- 予算単位
          v_c206d_module.posting_date      := g_val_prod_date( v_array_name )(v_array_cnt);    -- 入出庫日付
          v_c206d_module.reason            := c_reason_zs;                                     -- 理由
          v_c206d_module.in_out_code       := c_in_out_code_n;                                 -- 入出庫コード
          v_c206d_module.stock_um          := rec_s_mlbom3.stock_um;                           -- 在庫単位

          IF rec_s_mlbom3.scalar IS NULL THEN                                                  -- 入出庫数(換算値が設定されている場合は換算する)
            v_c206d_module.stock_qty       := ROUND( fn_roundup( v_module_stack_cnt
                                                               * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                               / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                               , 0
                                                               )
                                                               * g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                   , c_round_digit1
                                                   );

          ELSE
            v_c206d_module.stock_qty       := ROUND( fn_roundup( v_module_stack_cnt
                                                               * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                               / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                               , 0
                                                               )
                                                               * g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                               * rec_s_mlbom3.scalar
                                                   , c_round_digit1
                                                   );
          END IF;

          v_c206d_module.buy_um            := rec_s_mlbom3.buy_um;                                      -- 購買単位
          v_c206d_module.buy_qty           := ROUND( fn_roundup( v_module_stack_cnt
                                                               * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                               / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                               , 0
                                                               )
                                                               * g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                   , c_round_digit1
                                                   );                                                    -- 購買単位入出庫数


          v_regist := TRUE;
          v_c206d_module_cnt := v_c206d_module_cnt + 1;
          pr_regist_c206d( v_c206d_module );
        END IF;

      ELSE

         -- 作業日報出庫指示情報
        v_u236d.ccn               := p_ccn;                                                        -- 会社コード
        v_u236d.ship_date         := g_val_prod_date( v_array_name )(v_array_cnt);                 -- 出庫日
        v_u236d.budget_group_from := p_budget_group;                                               -- 出庫元予算単位コード
        v_u236d.rtg_line_from     := g_val_line( v_array_name )(v_array_cnt);                      -- 出庫元ラインコード
        v_u236d.item              := rec_s_mlbom3.item;                                            -- 品目番号
        v_u236d.revision          := rec_s_mlbom3.revision;                                        -- 版数
        v_u236d.car               := g_val_issue_num( v_array_name )(v_array_cnt);                 -- 車種
        v_u236d.budget_group_to   := g_val_budget_group_to( v_array_name )(v_array_cnt);           -- 出庫先予算単位コード
        v_u236d.qty               := ROUND( fn_roundup( v_module_stack_cnt                         -- 送り数
                                                      * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                      / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                      , 0
                                                       )
                                                      * rec_s_mlbom3.qty
                                          , c_round_digit1
                                          );
        v_u236d.zone_from         := g_zone_d;                                                     -- 出庫元ゾーンコード

        v_u236d_cnt := v_u236d_cnt + 1;
        pr_regist_u236d( v_u236d );

      END IF;

    END LOOP;

    -- 理論在庫更新処理
    v_e215d.ccn               := p_ccn;
    v_e215d.budget_group      := p_budget_group;
    v_e215d.stock_ym          := TO_CHAR( g_val_prod_date( v_array_name )(v_array_cnt), 'YYYYMM');
    v_e215d.item              := g_val_fst_module_item( v_array_name )(v_array_cnt);
    v_e215d.revision          := g_val_fst_module_revision( v_array_name )(v_array_cnt);
    v_e215d.qty               := ROUND( fn_roundup( v_module_stack_cnt
                                                  * g_val_bind_qty( v_array_name )(v_array_cnt)
                                                  / g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                                  , 0
                                                  )
                                                  * g_val_bef_bind_qty( v_array_name )(v_array_cnt)
                                       , c_round_digit1
                                       )
                                 - ROUND( v_module_stack_cnt * g_val_bind_qty( v_array_name )(v_array_cnt), c_round_digit1 );

    v_e215d_cnt := v_e215d_cnt + 1;
    pr_regist_e215d( 0, v_e215d );

    g_buffer := '④ 理論在庫更新：' || v_e215d.qty || ' 品目：' || v_e215d.item || ' 版数：' || v_e215d.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '理論在庫[C_E215D]　追加件数(更新件数)：' || TO_CHAR( v_e215d_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve入出庫履歴(スタック出庫情報)[C_C206D]　追加件数(更新件数)：' || TO_CHAR( v_c206d_stack_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve入出庫履歴(モジュール入庫情報)[C_C206D]　追加件数(更新件数)：' || TO_CHAR( v_c206d_module_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '作業日報出庫指示情報[C_U236D]　追加件数(更新件数)：' || TO_CHAR( v_u236d_cnt );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM s_mlbom
    WHERE process_id IN ( v_process_id1 )
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
--    g_buffer := 'エラーレコード：' || TO_CHAR( v_rec_num) || '件目';

    RAISE;

END fn_proc_restraint2;*/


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
    zv_c_u220d    -- <作業日報ヘッダ（パック・生産）>
  SET
      link_flg       = c_not_link_target                           -- 連携フラグ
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
  g_buffer  := '連携フラグ更新件数(生産)　2(反映処理中)→0(連携対象外)：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 連携フラグが反映処理中になっているレコードを連携対象外に更新
  UPDATE
    zv_c_u267d    -- <作業日報ヘッダ（パック・稼働）>
  SET
      link_flg       = c_not_link_target                           -- 連携フラグ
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
  g_buffer  := '連携フラグ更新件数(稼働)　2(反映処理中)→0(連携対象外)：' || TO_CHAR( SQL%ROWCOUNT );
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
  タイプ : プロシージャ
  機能   : 生産実績（仮拘束・スタック）追加、更新処理
  概要   : [生産実績]に追加、更新する。
  名前   : pr_regist_e205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e205d      : IN  [作業日報生産出荷実績情報（パック）]、[s_mlbom]のレコード
*******************************************************************************/
PROCEDURE pr_regist_e205d(
    p_e205d     IN  c_e205d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_e205d';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e205d  e205d
    USING(
      SELECT
          p_e205d.ccn          AS ccn                               -- 会社コード
        , p_e205d.budget_group AS budget_group                      -- 予算単位コード
        , p_e205d.line         AS line                              -- ラインコード
        , p_e205d.prod_date    AS prod_date                         -- 生産日
        , p_e205d.item         AS item                              -- 品目（品目番号）
        , p_e205d.revision     AS revision                          -- 版数（品目版数）
        , p_e205d.cus_buy_loc  AS cus_buy_loc                       -- 顧客品目番号
        , p_e205d.cus_rev      AS cus_rev                           -- 顧客品目版数
        , p_e205d.car          AS car                               -- 車種
        , p_e205d.bind_qty     AS bind_qty                          -- 拘束数
        , p_e205d.item_type    AS item_type                         -- 品種タイプ
        , p_e205d.type_memo    AS type_memo                         -- 通称（号口品番）
        , p_e205d.good_qty     AS good_qty                          -- 良品生産数
       FROM dual
    ) data
    ON (
          e205d.ccn              = data.ccn                         -- 会社コード
      AND e205d.budget_group     = data.budget_group                -- 予算単位コード
      AND e205d.line             = data.line                        -- ラインコード
      AND e205d.prod_date        = data.prod_date                   -- 生産日
      AND e205d.item             = data.item                        -- 品目
      AND e205d.revision         = data.revision                    -- 版数
      AND e205d.item_type        = data.item_type                   -- 品種タイプ
      AND e205d.cus_buy_loc      = data.cus_buy_loc                 -- 顧客品目番号
      AND e205d.cus_rev          = data.cus_rev                     -- 顧客品目版数
      AND e205d.car              = data.car                         -- 車種
      AND e205d.bind_qty         = data.bind_qty                    -- 拘束数
    )
  WHEN MATCHED THEN
    UPDATE SET
        e205d.type_memo          = data.type_memo                   -- 通称（号口品番）
      , e205d.good_qty           = e205d.good_qty + data.good_qty   -- 良品生産数
      , e205d.lock_date          = TRUNC( SYSDATE )                 -- タイムスタンプ日付
      , e205d.lock_time          = TO_CHAR( SYSDATE , 'HH24MISS' )  -- タイムスタンプ時刻
      , e205d.update_dtm         = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ登録日時
      , e205d.update_program     = c_program_name                   -- データ登録元プログラム
      , e205d.update_id          = c_resource_id                    -- データ登録元リソース

  WHEN NOT MATCHED THEN

    INSERT (
        ccn                                            -- 会社コード
      , budget_group                                   -- 予算単位コード
      , line                                           -- ラインコード
      , prod_date                                      -- 生産日
      , item                                           -- 品目
      , revision                                       -- 版数
      , item_type                                      -- 品種タイプ
      , cus_buy_loc                                    -- 顧客品目番号
      , cus_rev                                        -- 顧客品目版数
      , car                                            -- 車種
      , bind_qty                                       -- 拘束数
      , type_memo                                      -- 通称
      , good_qty                                       -- 良品生産数
      , lock_date                                      -- タイムスタンプ日付
      , lock_time                                      -- タイムスタンプ時刻
      , insert_dtm                                     -- データ登録日時
      , insert_program                                 -- データ登録元プログラム
      , insert_id                                      -- データ登録元リソース
      , update_dtm                                     -- データ更新日時
      , update_program                                 -- データ更新元プログラム
      , update_id                                      -- データ更新元リソース
      ) VALUES (
        data.ccn                                       -- 会社コード
      , data.budget_group                              -- 予算単位コード
      , data.line                                      -- ラインコード
      , data.prod_date                                 -- 生産日
      , data.item                                      -- 品目
      , data.revision                                  -- 版数
      , data.item_type                                 -- 品種タイプ
      , data.cus_buy_loc                               -- 顧客品目番号
      , data.cus_rev                                   -- 顧客品目版数
      , data.car                                       -- 車種
      , data.bind_qty                                  -- 拘束数
      , data.type_memo                                 -- 通称
      , data.good_qty                                  -- 良品生産数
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

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [生産実績]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);

    RAISE;

END pr_regist_e205d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 理論在庫更新処理
  概要   : [理論在庫]に更新する。
  名前   : pr_regist_e215d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_flg        : 条件分岐に使用(1:更新時は上書き 0:更新時は加算)
    p_e215d      : IN  [理論在庫]のレコード
*******************************************************************************/
PROCEDURE pr_regist_e215d(
    p_flg       IN  NUMBER
  , p_e215d     IN  c_e215d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_e215d';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e215d  e215d
    USING(
      SELECT
          p_e215d.ccn          AS ccn                               -- 会社コード
        , p_e215d.budget_group AS budget_group                      -- 予算単位コード
        , p_e215d.stock_ym     AS stock_ym                          -- 在庫年月
        , p_e215d.item         AS item                              -- 品目
        , p_e215d.revision     AS revision                          -- 版数
        , p_e215d.qty          AS qty                               -- 在庫数
       FROM dual
    ) data
    ON (
          e215d.ccn              = data.ccn                         -- 会社コード
      AND e215d.budget_group     = data.budget_group                -- 予算単位コード
      AND e215d.stock_ym         = data.stock_ym                    -- 在庫年月
      AND e215d.item             = data.item                        -- 品目
      AND e215d.revision         = data.revision                    -- 版数
    )
  WHEN MATCHED THEN
    UPDATE SET
    --    qty                = e215d.qty + data.qty
        qty                = CASE WHEN p_flg = 1
                               THEN data.qty                        -- 在庫数更新
                               ELSE e215d.qty + data.qty            -- 在庫数加算
                             END
      /* 2015-02-19  FW)YONEYAMA  add-start     V1.007 */
      , user_num1          = CASE WHEN p_flg = 1
                               THEN data.qty                        -- 在庫数で更新
                               ELSE e215d.user_num1
                             END
      /* 2015-02-19  FW)YONEYAMA  add-end       V1.007 */
      , lock_date          = TRUNC( SYSDATE )                 -- タイムスタンプ日付
      , lock_time          = TO_CHAR( SYSDATE , 'HH24MISS' )  -- タイムスタンプ時刻
      , update_dtm         = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ登録日時
      , update_program     = c_program_name                   -- データ登録元プログラム
      , update_id          = c_resource_id                    -- データ登録元リソース

 WHEN NOT MATCHED THEN

    INSERT (
        ccn                                            -- 会社コード
      , budget_group                                   -- 予算単位コード
      , stock_ym                                       -- 在庫年月
      , item                                           -- 品目
      , revision                                       -- 版数
      , qty                                            -- 在庫数
      /* 2015-02-19  FW)YONEYAMA  add-start     V1.007 */
      , user_num1                                      -- ユーザ数字１(当月の在庫合計)
      /* 2015-02-19  FW)YONEYAMA  add-end       V1.007 */
      , lock_date                                      -- タイムスタンプ日付
      , lock_time                                      -- タイムスタンプ時刻
      , insert_dtm                                     -- データ登録日時
      , insert_program                                 -- データ登録元プログラム
      , insert_id                                      -- データ登録元リソース
      , update_dtm                                     -- データ更新日時
      , update_program                                 -- データ更新元プログラム
      , update_id                                      -- データ更新元リソース
      ) VALUES (
        data.ccn                                       -- 会社コード
      , data.budget_group                              -- 予算単位コード
      , data.stock_ym                                  -- 在庫年月
      , data.item                                      -- 品目
      , data.revision                                  -- 版数
      , data.qty                                       -- 在庫数
      /* 2015-02-19  FW)YONEYAMA  add-start     V1.007 */
      , data.qty                                       -- ユーザ数字１(在庫数)
      /* 2015-02-19  FW)YONEYAMA  add-end       V1.007 */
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

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [理論在庫]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0256, c_message_E0256);

    RAISE;

END pr_regist_e215d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : PEVE入出庫履歴追加処理
  概要   : [PEVE入出庫履歴] に追加する。
  名前   : pr_regist_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c206d      : IN  [作業日報生産出荷実績情報（パック）]、[s_mlbom]のレコード
*******************************************************************************/
PROCEDURE pr_regist_c206d(
    p_c206d     IN  c_c206d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_c206d';

  -------------------
  -- SQL           --
  -------------------
  INSERT INTO c_c206d               -- [peve入出庫履歴]
    ( ccn                           -- 会社コード
    , mas_loc                       -- マスタLOC
    , rec_iss_no                    -- 入出庫履歴No
    , item                          -- 品目
    , revision                      -- 版数
    , budget_group                  -- 予算単位コード
    , posting_date                  -- 入出庫日付
    , reason                        -- 理由
    , in_out_code                   -- 入出庫コード
    , stock_um                      -- 在庫単位
    , stock_qty                     -- 入出庫数
    , buy_um                        -- 購買単位
    , buy_qty                       -- 購買単位入出庫数
    , lock_date                     -- タイムスタンプ日付
    , lock_time                     -- タイムスタンプ時刻
    , insert_dtm                    -- データ登録日時
    , insert_program                -- データ登録元プログラム
    , insert_id                     -- データ登録元リソース
    , update_dtm                    -- データ更新日時
    , update_program                -- データ更新元プログラム
    , update_id                     -- データ更新元リソース

    ) VALUES (
      p_c206d.ccn                   -- 会社コード
    , p_c206d.mas_loc               -- マスタLOC
    , p_c206d.rec_iss_no            -- 入出庫履歴No
    , p_c206d.item                  -- 品目
    , p_c206d.revision              -- 版数
    , p_c206d.budget_group          -- 予算単位コード
    , p_c206d.posting_date          -- 入出庫日付
    , p_c206d.reason                -- 理由
    , p_c206d.in_out_code           -- 入出庫コード
    , p_c206d.stock_um              -- 在庫単位
    , p_c206d.stock_qty             -- 入出庫数
    , p_c206d.buy_um                -- 購買単位
    , p_c206d.buy_qty               -- 購買単位入出庫数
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

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0188, c_message_E0188);

    RAISE;

END pr_regist_c206d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 作業日報出庫指示情報追加処理
  概要   : [作業日報出庫指示情報] に追加、更新する。
  名前   : pr_regist_u236d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_u236d      : IN  [作業日報生産出荷実績情報（パック）]、[仮拘束車種マスタ]のレコード
*******************************************************************************/
--PROCEDURE pr_regist_u236d(
--    p_u236d     IN  c_u236d%ROWTYPE
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
--BEGIN

  -- 実行中プロシージャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_regist_u236d';

  -------------------
  -- SQL           --
  -------------------
--  MERGE INTO c_u236d  u236d
--    USING(
--      SELECT
--          p_u236d.ccn               AS ccn                 -- 会社コード
--        , p_u236d.ship_date         AS ship_date           -- 出庫日
--        , p_u236d.budget_group_from AS budget_group_from   -- 出庫元予算単位コード
--        , p_u236d.rtg_line_from     AS rtg_line_from       -- 出庫元ラインコード
--        , p_u236d.item              AS item                -- 品目番号
--        , p_u236d.revision          AS revision            -- 版数
--        , p_u236d.car               AS car                 -- 車種
--        , p_u236d.budget_group_to   AS budget_group_to     -- 出庫先予算単位コード
--        , p_u236d.qty               AS qty                 -- 送り数
--        , p_u236d.zone_from         AS zone_from           -- 出庫元ゾーンコード
--       FROM dual
--    ) data
--    ON (
--          u236d.ccn               = data.ccn
--      AND u236d.ship_date         = data.ship_date
--      AND u236d.budget_group_from = data.budget_group_from
--      AND u236d.rtg_line_from     = data.rtg_line_from
--      AND u236d.item              = data.item
--      AND u236d.revision          = data.revision
--      AND u236d.car               = data.car
--      AND u236d.budget_group_to   = data.budget_group_to
--    )
--  WHEN MATCHED THEN
--    UPDATE SET
--        u236d.qty                = data.qty             -- 送り数
--      , u236d.zone_from          = data.zone_from                   -- 出庫元ゾーンコード
--      , u236d.lock_date          = TRUNC( SYSDATE )                 -- タイムスタンプ日付
--      , u236d.lock_time          = TO_CHAR( SYSDATE , 'HH24MISS' )  -- タイムスタンプ時刻
--      , u236d.update_dtm         = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )  -- データ登録日時
--      , u236d.update_program     = c_program_name                   -- データ登録元プログラム
--      , u236d.update_id          = c_resource_id                    -- データ登録元リソース

--  WHEN NOT MATCHED THEN

--    INSERT (
--        ccn                                            -- 会社コード会社コード
--      , ship_date                                      -- 出庫日予算単位コード
--      , budget_group_from                              -- 出庫元予算単位コードラインコード
--      , rtg_line_from                                  -- 出庫元ラインコード
--      , operation_from                                 -- 出庫元工程コード
--      , machine_num                                    -- 出庫元号機番号
--      , item                                           -- 品目番号品目
--      , revision                                       -- 版数版数
--      , type_                                          -- 品種タイプ
--      , car                                            -- 車種通称
--      , budget_group_to                                -- 出庫先予算単位コード良品生産数
--      , qty                                            -- 送り数良品生産数
--      , zone_from                                      -- 出庫元ゾーンコード良品生産数
--      , lock_date                                      -- タイムスタンプ日付
--      , lock_time                                      -- タイムスタンプ時刻
--      , insert_dtm                                     -- データ登録日時
--      , insert_program                                 -- データ登録元プログラム
--      , insert_id                                      -- データ登録元リソース
--      , update_dtm                                     -- データ更新日時
--      , update_program                                 -- データ更新元プログラム
--      , update_id                                      -- データ更新元リソース

--      ) VALUES (
--        data.ccn                                       -- 会社コード会社コード
--      , data.ship_date                                 -- 出庫日予算単位コード
--      , data.budget_group_from                         -- 出庫元予算単位コードラインコード
--      , data.rtg_line_from                             -- 出庫元ラインコード
--      , c_glovia_null_string                           -- 出庫元工程コード
--      , c_glovia_null_string                           -- 出庫元号機番号
--      , data.item                                      -- 品目番号品目
--      , data.revision                                  -- 版数版数
--      , c_glovia_null_string                           -- 品種タイプ
--      , data.car                                       -- 車種通称
--      , data.budget_group_to                           -- 出庫先予算単位コード良品生産数
--      , data.qty                                       -- 送り数良品生産数
--      , data.zone_from                                 -- 出庫元ゾーンコード良品生産数
--      , TRUNC( SYSDATE )                               -- タイムスタンプ日付
--      , TO_CHAR( SYSDATE , 'HH24MISS' )                -- タイムスタンプ時刻
--      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ登録日時
--      , c_program_name                                 -- データ登録元プログラム
--      , c_resource_id                                  -- データ登録元リソース
--      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ更新日時
--      , c_program_name                                 -- データ更新元プログラム
--      , c_resource_id                                  -- データ更新元リソース
--      )
--    ;

  -- 実行中プロシージャ名を復元
--  g_active_proc := v_save_active_proc;

--  RETURN;

--EXCEPTION

--  WHEN OTHERS THEN

    -- [作業日報出庫指示情報]追加エラー
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0185, c_message_E0185);

--    RAISE;

--END pr_regist_u236d;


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


/*******************************************************************************
  タイプ : ファンクション
  機能   : ROUNDUP(切り上げ)
  概要   : 数値の切り上げ処理を行う。
  名前   : fn_roundup
--------------------------------------------------------------------------------
  パラメタ一覧
    p_num      : 切り上げ処理をする数値
    p_place    : 切り上げ処理をする位置
                 <例> -1 : 整数部(一の位)切り上げ  0: 小数第一位を切り上げ 1: 小数第二位を切り上げ
*******************************************************************************/
FUNCTION fn_roundup(
    p_num   IN NUMBER
  , p_place IN INTEGER
  ) RETURN NUMBER
IS
  v_base NUMBER;
BEGIN
  IF (p_num = 0) THEN
    RETURN 0;
  END IF;

  v_base := 10 ** p_place ; -- POWER(10,p_place)

  RETURN CEIL(ABS(p_num) * v_base) / v_base * SIGN(p_num);
  --  RETURN CEIL(p_num * v_base) / v_base;
END fn_roundup;

END C_E0322Q;
