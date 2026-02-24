create or replace PACKAGE C_E0507Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 収支テーブル（仕掛品）反映処理
  概要   : 
  名前   : C_E0507Q
  履歴   : 
    2014-02-25  FW)YONEYAMA  新規作成  V1.001
    2014-11-18  FW)YONEYAMA  更新      V1.002
         ・収支表を作成する際、仮拘束車種の条件を追加
    2014-12-01  FW)YONEYAMA  更新      V1.003
         ・顧客品番が設定されていない場合は、全て品目・版数でサマリする処理に修正
    2015-01-07  FW)YONEYAMA  更新      V1.004
         ・ECUゾーンの取得処理を追加
         ・出庫対象外ゾーン以外のゾーンコード取得処理の修正
    2015-01-29  FW)YONEYAMA  更新      V1.005
         ・ECUゾーンの工程名取得を工程グループ名取得に変更
    2015-02-05  FW)YONEYAMA  更新      V1.006
         ・peve入出庫履歴のみに存在する品目の出力対象を相手先予算単位コードも対象にする処理を追加
    2015-02-23  FW)YONEYAMA  更新      V1.007
         ・自工程で生産された品目の場合、引受数を未設定にする処理を削除
    2015-02-24  FW)YONEYAMA  更新      V1.008
         ・収支表に出力させたくないゾーンの取得を追加
           (区分明細マスタで設定されたゾーンの品目は出力させない）
    2015-03-10  FW)YONEYAMA  更新      V1.009
         ・レスポンス改善対応
           （予算単位のゾーンコード取得タイミングの変更・テーブル結合条件の見直し）
         ・総生産数の計算式修正と仮拘束車種マスタの結合を削除
         ・出庫対象外フラグの取得を削除
    2015-03-25  FW)YONEYAMA  更新      V1.010
         ・当月の棚卸在庫データも出力対象になるように修正
    2015-06-29  FW)YONEYAMA  更新      V1.011
         ・ECUの集約条件を修正（機種を外す）  ※暫定対応
    2015-07-21  FW)YONEYAMA  更新      V1.012
         ・仕掛品収支表の取得処理を「ECU」、「パック(円筒)」、「ECU/パック以外」に分割
    2015-09-02  FW)YONEYAMA  更新      V1.013
         ・製造承認後の収支表比較処理を追加
    2015-09-25  FW)YONEYAMA  更新      V1.014
         ・ログの出力単位を１日単位に変更
    2017-10-02  FJ)AGATA     更新      V1.015
         ・収支差分データを製造締後収支差分テーブルに保存する処理を追加
*******************************************************************************/

  -- 収支テーブル（仕掛品）反映処理
  FUNCTION fn_e0507q_main(
      p_jobcode             IN  VARCHAR2
    , p_execute_datetime    IN  VARCHAR2
    , p_log_directory       IN  VARCHAR2
    , p_ccn                 IN  VARCHAR2
    , p_budget_group        IN  VARCHAR2 DEFAULT NULL
    ) RETURN NUMBER;
  
  -- 主処理
  FUNCTION fn_main(
      p_ccn                 IN  VARCHAR2
    , p_execute_datetime    IN  VARCHAR2
    , p_budget_group        IN  VARCHAR2
    ) RETURN NUMBER;
  
  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0507Q;
/
create or replace PACKAGE BODY C_E0507Q AS
  
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_E0507Q';
  c_resource_id             CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5)   := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5)   := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5)   := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5)   := 'X999E';    -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5)   := 'X000I';    -- フリーメッセージ用

  c_messageid_E0189         CONSTANT VARCHAR2(5)   := 'E0189';
  c_message_E0189           CONSTANT VARCHAR2(100) := '仕掛品収支[C_E216D]の登録でエラーが発生しました。';
  c_messageid_E0190         CONSTANT VARCHAR2(5)   := 'E0190';
  c_message_E0190           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の登録でエラーが発生しました。';
  c_messageid_E0210         CONSTANT VARCHAR2(5)   := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  c_messageid_E0237         CONSTANT VARCHAR2(5)   := 'E0237';
  c_message_E0237           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の削除でエラーが発生しました。';
  c_messageid_E0239         CONSTANT VARCHAR2(5)   := 'E0239';
  c_message_E0239           CONSTANT VARCHAR2(100) := '仕掛品収支[C_E216D]の削除でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  c_messageid_E0285         CONSTANT VARCHAR2(5)   := 'E0285';
  c_message_E0285           CONSTANT VARCHAR2(100) := '仕掛品収支ワーク[C_E301D]の削除でエラーが発生しました。';
  c_messageid_E0286         CONSTANT VARCHAR2(5)   := 'E0286';
  c_message_E0286           CONSTANT VARCHAR2(100) := '仕掛品収支ワーク[C_E301D]の登録でエラーが発生しました。';
  c_messageid_E0287         CONSTANT VARCHAR2(5)   := 'E0287';
  c_message_E0287           CONSTANT VARCHAR2(100) := '収支月締承認[C_E230D]の更新でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */
  
  /* 2017-10-02  FJ)AGATA     add-start     V1.015 */
  c_messageid_E0288         CONSTANT VARCHAR2(5)   := 'E0288';
  c_message_E0288           CONSTANT VARCHAR2(100) := '製造締後収支差分[C_E231D]の登録でエラーが発生しました。';
  /* 2017-10-02  FJ)AGATA     add-end       V1.015 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';        -- 空値
  c_glovia_default_number   CONSTANT NUMBER(1)     := 0;          -- 数値型のデフォルト値

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;        -- 異常終了

  c_zone_not_subject        CONSTANT VARCHAR2(19)  := 'ZONE_ISSUE_EXCLUDED';   -- 出庫対象外ゾーンのキー
  c_codekey1_zone_c         CONSTANT VARCHAR2(30)  := 'ZONE_C';   -- 汎用マスタ用  コードキー１(Ｃゾーン)
  /* 2015-07-21  FW)YONEYAMA  add-start     V1.012 */
  c_codekey1_zone_d         CONSTANT VARCHAR2(30)  := 'ZONE_D';          -- 汎用マスタ用  コードキー１(Ｄゾーン)
  c_codekey1_zone_cylinder  CONSTANT VARCHAR2(30)  := 'ZONE_CYLINDER';   -- 汎用マスタ用  コードキー１(円筒ゾーン)
  c_codekey1_zone_ecu       CONSTANT VARCHAR2(30)  := 'ZONE_ECU';        -- 汎用マスタ用  コードキー１(ＥＣＵゾーン)
  /* 2015-07-21  FW)YONEYAMA  add-end       V1.012 */
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';      -- 汎用マスタ用  MAS_LOC(ALL)
  /* 2015-02-24  FW)YONEYAMA  add-start     V1.008 */
  c_div_no1                 CONSTANT VARCHAR2(8)   := 'E03010';   -- 区分明細マスタ用  収支表出力対象外ゾーン
  /* 2015-02-24  FW)YONEYAMA  add-end       V1.008 */
  c_flg_y                   CONSTANT VARCHAR2(1)   := 'Y';        -- フラグ：'Y'
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';        -- 承認済み
  c_inv_st_true             CONSTANT VARCHAR2(2)   := '01';       -- 棚卸承認済み
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  c_balance_change_true     CONSTANT VARCHAR2(1)   := '1';        -- 収支変更あり(収支変更フラグ)
  c_prod_appr_true          CONSTANT VARCHAR2(1)   := '2';        -- 製造承認済
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

  c_good_out_mate_quo       CONSTANT VARCHAR2(2)   := '01';       -- 良品外大区分：材料_工程抜取ロス
  c_good_out_mate_fnc       CONSTANT VARCHAR2(2)   := '02';       -- 良品外大区分：材料_工程ロス
  c_good_out_mate_bad       CONSTANT VARCHAR2(2)   := '03';       -- 良品外大区分：材料_不良
  c_good_out_make_quo       CONSTANT VARCHAR2(2)   := '04';       -- 良品外大区分：仕掛_品質確認ロス
  c_good_out_make_fnc       CONSTANT VARCHAR2(2)   := '05';       -- 良品外大区分：仕掛_工程ロス
  c_good_out_make_bad       CONSTANT VARCHAR2(2)   := '06';       -- 良品外大区分：仕掛_不良

  -- 入出庫コード --
  c_reason_cancel           CONSTANT VARCHAR2(2)   := 'S1';       -- 理由：仕掛品の振替取消
  c_reason_trans_issue      CONSTANT VARCHAR2(2)   := 'S2';       -- 理由：仕掛品の振替
  c_reason_move_issue       CONSTANT VARCHAR2(2)   := 'S4';       -- 理由：仕掛品の移動
  c_reason_loc_in           CONSTANT VARCHAR2(4)   := 'I102';     -- 理由：ロケ移動（入庫）
  c_reason_make_in_del      CONSTANT VARCHAR2(4)   := 'I205';     -- 理由：仕掛完成取消
  c_reason_consumption_del  CONSTANT VARCHAR2(4)   := 'I105';     -- 理由：材料消費取消
  c_reason_stock_in         CONSTANT VARCHAR2(4)   := 'G501';     -- 理由：棚卸調整(在庫増)
  c_reason_stock_out        CONSTANT VARCHAR2(4)   := 'G602';     -- 理由：棚卸調整(在庫減)
  c_rank1                   CONSTANT NUMBER(1)     := 1;          -- 品目の先頭番号
  /* 2015-01-29  FW)YONEYAMA  add-start     V1.005 */
  c_div_no_fnc_seq          CONSTANT VARCHAR2(6)   := 'U01023';   -- 区分明細マスタ用：工程順序
  c_div_no_fnc_group        CONSTANT VARCHAR2(6)   := 'U01025';   -- 区分明細マスタ用：工程グループ
  /* 2015-01-29  FW)YONEYAMA  add-end       V1.005 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------

  g_buffer                  VARCHAR2(1024);                       -- 作業領域
  g_peve_date               DATE;                                 -- peve業務日付
  g_bat_start_datetime      DATE;                                 -- バッチ処理開始日時
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  g_balance_appr_st         VARCHAR2(1);                          -- 承認ステータス
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [ゾーン予算単位紐付マスタ]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn         VARCHAR2
  )
  IS
    SELECT DISTINCT
        budget_group                                                                      -- 予算単位コード
    FROM
      ( SELECT
            a116d.budget_group                                                            -- 予算単位コード
          , a116d.zone_cd                                                                 -- ゾーンコード
          , a116d.effbeg_date                                                             -- 有効開始日
          , MAX( a116d.effbeg_date )
            OVER ( PARTITION BY   a116d.ccn
                                , a116d.budget_group
                                , a116d.zone_cd
                 ) AS MAX_DATE                                                            -- 有効開始日の最大
        FROM
          c_a116d  a116d          -- <ゾーン予算単位紐付マスタ>
          INNER JOIN
            c_x113d  x113d        -- <予算単位>
            ON    x113d.ccn                     = a116d.ccn                               -- 会社コード
              AND x113d.budget_group            = a116d.budget_group                      -- 予算単位
        WHERE
              a116d.effbeg_date                <= g_peve_date                             -- 有効開始日
          AND a116d.ccn                         = x_ccn                                   -- 会社コード
       )
    WHERE 
          effbeg_date = max_date
      AND zone_cd NOT IN ( SELECT code_key2
                             FROM c_x107d
                            WHERE ccn           = x_ccn
                              AND mas_loc       = c_mas_loc_all
                              AND code_key1     = c_codekey1_zone_c                       -- Ｃゾーンの予算単位コード
                         )
    ;
  
  /* 2015-07-21  FW)YONEYAMA  add-start     V1.012 */
  -- 仕掛品の収支データ(Dゾーン・円筒)を検索するカーソル
  CURSOR cur_balance_data_pack(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                      -- 会社コード
      , data_key.budget_group                                                             -- 予算単位コード
      , data_key.item                                                                     -- 品目
      , data_key.revision                                                                 -- 版数
      , data_key.cus_buy_loc                                                              -- 顧客品目番号
      , data_key.cus_rev                                                                  -- 顧客品目版数
      , data_key.car                                                                      -- 車種コード
      , data_key.bind_qty                                                                 -- 拘束数
      , x113d_a.budget_group_name                         AS budget_group_name            -- 予算単位名
      , x113d_a.mas_loc                                                                   -- マスタロケーション
      , m_loc.mloc_desc                                                                   -- 工場名（マスタロケーションの名称）
      , zone_a.zone_cd                                                                    -- ゾーンコード
      , SUBSTR( a105d_a.user_alpha1 , 1, 4)               AS item_zone_cd                 -- 品目のゾーンコード
      , a114d_a.zone_name                                                                 -- ゾーン名
      , itm.description                                                                   -- 品名
      , NVL( e205d_a.popular_name, c_glovia_null_string ) AS popular_name                 -- 通称
      , item_c.buy_um                                                                     -- 購買単位
      , NVL( e212d_a.inv_qty, 0)                          AS lastmon_stock_qty            -- 前月在庫
      , NVL( e205d_a.good_prod_qty, 0 )                   AS good_prod_qty                -- 良品生産数
      , NVL( c206d_a.acceptance_qty, 0 )                  AS acceptance_qty               -- 引受数(ロケ移動の入庫)
      , SUM( NVL( e206d_a.quality_loss_qty, 0 ) )         AS make_quality_loss_qty        -- 不良ロス数（仕掛品_工程抜取ロス）
      , NVL( e227d_a.quality_loss_qty, 0)                 AS mate_quality_loss_qty        -- 不良ロス数（材料_品質確認ロス）
      , SUM( NVL( e206d_a.function_loss_qty, 0 ) )        AS make_function_loss_qty       -- 不良ロス数（仕掛品_工程ロス）
      , NVL( e227d_a.function_loss_qty, 0 )               AS mate_function_loss_qty       -- 不良ロス数（材料_工程ロス）
      , SUM( NVL( e206d_a.defect_loss_qty, 0 ) )          AS make_defect_loss_qty         -- 不良ロス数（仕掛品_不良ロス）
      , NVL( e227d_a.defect_loss_qty, 0 )                 AS mate_defect_loss_qty         -- 不良ロス数（材料_不良ロス）
      , NVL( c206d_a.trans_issue_qty, 0 )                 AS trans_issue_qty              -- 仕掛品の振替
      , NVL( c206d_a.calcel_trans_qty, 0 )                AS calcel_trans_qty             -- 仕掛品の振替取消数
      , NVL( c206d_a.move_issue_qty, 0 )                  AS move_issue_qty               -- 仕掛品の移動
      , NVL( c206d_b.move_issue_qty_in, 0 )               AS move_issue_qty_in            -- 仕掛品の移動入庫数
      , NVL( c206d_a.make_out_qty, 0 )                    AS make_out_qty                 -- 完成入庫の出庫数(仕掛完成取消数)
      , NVL( c206d_a.consumption_del_qty, 0 )             AS consumption_del_qty          -- 材料消費取消数
      , NVL( e205d_a.delivery_qty, 0 )                    AS delivery_qty                 -- 引渡し数
      , NVL( e221d_a.consumption_qty, 0 )                 AS consumption_qty              -- 消費数
      , NVL( e212d_b.horyu_qty, 0 )                       AS horyu_qty                    -- 保留在庫数
      , NVL( e212d_b.ryohin_qty, 0 )                      AS ryohin_qty                   -- 良品在庫数
      , RANK()
        OVER ( PARTITION BY
                   data_key.item                            -- 品目
                 , data_key.revision                        -- 版数
               ORDER BY
                   data_key.cus_buy_loc ASC                 -- 顧客品目番号
                 , data_key.cus_rev     ASC                 -- 顧客品目版数
                 , data_key.car         ASC                 -- 車種コード
                 , data_key.bind_qty    ASC                 -- 拘束数
             )                                            AS item_number                  -- 品目ごとの並び順
    FROM
      ( SELECT DISTINCT
            key.ccn                                                                       -- 会社コード
          , key.budget_group                                                              -- 予算単位コード
          , key.item                                                                      -- 品目
          , key.revision                                                                  -- 版数
          , key.cus_buy_loc                                                               -- 顧客品目番号
          , key.cus_rev                                                                   -- 顧客品目版数
          , key.car                                                                       -- 車種コード
          , key.bind_qty                                                                  -- 拘束数
        FROM
          ( SELECT DISTINCT
                e205d_h.ccn                                            -- 会社コード
              , e205d_h.budget_group                                   -- 予算単位コード
              , e205d_h.item                                           -- 品目
              , e205d_h.revision                                       -- 版数
              , e205d_h.cus_buy_loc                                    -- 顧客品目番号
              , e205d_h.cus_rev                                        -- 顧客品目版数
              , CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
                  THEN  c_glovia_null_string
                  ELSE  e205d_h.car
                END   AS car                                           -- 車種コード
              , CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
                  THEN  0
                  ELSE  e205d_h.bind_qty
                END   AS bind_qty                                      -- 拘束数
            FROM
              c_e205d  e205d_h    -- <生産実績>
              INNER JOIN
                item_ccn  item_c_h1      -- <品目マスタ>
                ON
                      item_c_h1.ccn      = e205d_h.ccn           -- 会社コード
                  AND item_c_h1.item     = e205d_h.item          -- 品目
                  AND item_c_h1.revision = e205d_h.revision      -- 版数
              INNER JOIN
                c_a105d  a105d_h1       -- <外付品目マスタ>
                ON
                      a105d_h1.ccn       = item_c_h1.ccn         -- 会社コード
                  AND a105d_h1.item      = item_c_h1.item        -- 品目
                  AND a105d_h1.revision  = item_c_h1.revision    -- 版数
            WHERE
                  e205d_h.ccn                           = x_ccn               -- 会社コード
              AND e205d_h.budget_group                  = x_budget_group      -- 予算単位コード
              AND TO_CHAR( e205d_h.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
              AND item_c_h1.make = c_flg_y                                    -- 内作
              AND SUBSTR( a105d_h1.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn     -- 会社コード
                                                                   AND  div_no = c_div_no1 -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT
                e221d_h.ccn                                           -- 会社コード
              , e221d_h.budget_group                                  -- 予算単位コード
              , e221d_h.comp_item       AS item                       -- 品目（構成品目）
              , e221d_h.comp_revision   AS revision                   -- 版数（構成版数）
              , c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              , c_glovia_null_string    AS cus_rev                    -- 顧客品目版数
              , c_glovia_null_string    AS car                        -- 車種コード
              , 0                       AS bind_qty                   -- 拘束数
            FROM
              c_e221d  e221d_h    -- <生産実績材料>
              INNER JOIN
                item_ccn  item_c_h2     -- <品目マスタ>
                ON
                      item_c_h2.ccn      = e221d_h.ccn                -- 会社コード
                  AND item_c_h2.item     = e221d_h.comp_item          -- 品目
                  AND item_c_h2.revision = e221d_h.comp_revision      -- 版数
              INNER JOIN
                c_a105d  a105d_h2       -- <外付品目マスタ>
                ON
                      a105d_h2.ccn       = item_c_h2.ccn              -- 会社コード
                  AND a105d_h2.item      = item_c_h2.item             -- 品目
                  AND a105d_h2.revision  = item_c_h2.revision         -- 版数
            WHERE
                  e221d_h.ccn                            = x_ccn                -- 会社コード
              AND e221d_h.budget_group                   = x_budget_group       -- 予算単位コード
              AND TO_CHAR( e221d_h.prod_date, 'YYYYMM')  = x_ym                 -- 処理対象年月
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e221d_h.ccn                 -- 会社コード
                       AND budget_group = e221d_h.budget_group        -- 予算単位コード
                       AND item         = e221d_h.comp_item           -- 品目
                       AND revision     = e221d_h.comp_revision       -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h2.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h2.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d 
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                e212d_h.ccn                                           -- 会社コード
              , e212d_h.budget_group                                  -- 予算単位コード
              , e212d_h.item                                          -- 品目
              , e212d_h.revision                                      -- 版数
              , c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              , c_glovia_null_string    AS cus_rev                    -- 顧客品目
              , c_glovia_null_string    AS car                        -- 車種コード
              , 0                       AS bind_qty                   -- 拘束数
            FROM
              c_e212d  e212d_h    -- <棚卸在庫（前月）>
              INNER JOIN
                item_ccn  item_c_h3     -- <品目マスタ>
                ON
                      item_c_h3.ccn      = e212d_h.ccn                -- 会社コード
                  AND item_c_h3.item     = e212d_h.item               -- 品目
                  AND item_c_h3.revision = e212d_h.revision           -- 版数
              INNER JOIN
                c_a105d  a105d_h3       -- <外付品目マスタ>
                ON
                      a105d_h3.ccn       = item_c_h3.ccn              -- 会社コード
                  AND a105d_h3.item      = item_c_h3.item             -- 品目
                  AND a105d_h3.revision  = item_c_h3.revision         -- 版数
            WHERE
                  e212d_h.ccn          = x_ccn                        -- 会社コード
              AND e212d_h.budget_group = x_budget_group               -- 予算単位コード
              AND e212d_h.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
              AND e212d_h.dec_flg      = c_inv_st_true                -- 承認ステータス
              AND e212d_h.inv_qty NOT IN ( 0 )                        -- 前月棚卸在庫が0以外のもの
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e212d_h.ccn                 -- 会社コード
                       AND budget_group = e212d_h.budget_group        -- 予算単位コード
                       AND item         = e212d_h.item                -- 品目
                       AND revision     = e212d_h.revision            -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = e212d_h.ccn                -- 会社コード
                       AND budget_group  = e212d_h.budget_group       -- 予算単位コード
                       AND comp_item     = e212d_h.item               -- 品目
                       AND comp_revision = e212d_h.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h3.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h3.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                e212d_h2.ccn                                          -- 会社コード
              , e212d_h2.budget_group                                 -- 予算単位コード
              , e212d_h2.item                                         -- 品目
              , e212d_h2.revision                                     -- 版数
              , c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              , c_glovia_null_string    AS cus_rev                    -- 顧客品目
              , c_glovia_null_string    AS car                        -- 車種コード
              , 0                       AS bind_qty                   -- 拘束数
            FROM
              c_e212d  e212d_h2   -- <棚卸在庫（当月）>
              INNER JOIN
                item_ccn  item_c_h6     -- <品目マスタ>
                ON
                      item_c_h6.ccn      = e212d_h2.ccn               -- 会社コード
                  AND item_c_h6.item     = e212d_h2.item              -- 品目
                  AND item_c_h6.revision = e212d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h6       -- <外付品目マスタ>
                ON
                      a105d_h6.ccn       = item_c_h6.ccn              -- 会社コード
                  AND a105d_h6.item      = item_c_h6.item             -- 品目
                  AND a105d_h6.revision  = item_c_h6.revision         -- 版数
            WHERE
                  e212d_h2.ccn          = x_ccn                       -- 会社コード
              AND e212d_h2.budget_group = x_budget_group              -- 予算単位コード
              AND e212d_h2.inv_ym       = x_ym                        -- 棚卸年月（処理対象年月）
              AND e212d_h2.inv_qty NOT IN ( 0 )                       -- 前月棚卸在庫が0以外のもの
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e212d_h2.ccn                -- 会社コード
                       AND budget_group = e212d_h2.budget_group       -- 予算単位コード
                       AND item         = e212d_h2.item               -- 品目
                       AND revision     = e212d_h2.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = e212d_h2.ccn               -- 会社コード
                       AND budget_group  = e212d_h2.budget_group      -- 予算単位コード
                       AND comp_item     = e212d_h2.item              -- 品目
                       AND comp_revision = e212d_h2.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h6.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h6.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h1.ccn                                          -- 会社コード
              , c206d_h1.budget_group                                 -- 予算単位コード
              , c206d_h1.item                                         -- 品目
              , c206d_h1.revision                                     -- 版数
              , c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              , c_glovia_null_string    AS cus_rev                    -- 顧客品目
              , c_glovia_null_string    AS car                        -- 車種コード
              , 0                       AS bind_qty                   -- 拘束数
            FROM
              c_c206d  c206d_h1    -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h4     -- <品目マスタ>
                ON
                      item_c_h4.ccn      = c206d_h1.ccn               -- 会社コード
                  AND item_c_h4.item     = c206d_h1.item              -- 品目
                  AND item_c_h4.revision = c206d_h1.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h4       -- <外付品目マスタ>
                ON
                      a105d_h4.ccn       = item_c_h4.ccn              -- 会社コード
                  AND a105d_h4.item      = item_c_h4.item             -- 品目
                  AND a105d_h4.revision  = item_c_h4.revision         -- 版数
            WHERE
                  c206d_h1.ccn                              = x_ccn             -- 会社コード
              AND c206d_h1.budget_group                     = x_budget_group    -- 予算単位コード
              AND TO_CHAR( c206d_h1.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              AND c206d_h1.reason NOT IN ( c_reason_stock_in, c_reason_stock_out )   -- 理由が棚卸調整のレコードは除く
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = c206d_h1.ccn                -- 会社コード
                       AND budget_group = c206d_h1.budget_group       -- 予算単位コード
                       AND item         = c206d_h1.item               -- 品目
                       AND revision     = c206d_h1.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = c206d_h1.ccn               -- 会社コード
                       AND budget_group  = c206d_h1.budget_group      -- 予算単位コード
                       AND comp_item     = c206d_h1.item              -- 品目
                       AND comp_revision = c206d_h1.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h4.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h4.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h2.xfer_ccn          AS ccn                     -- 相手先会社コード
              , c206d_h2.xfer_budget_group AS budget_group            -- 相手先予算単位コード
              , c206d_h2.item                                         -- 品目
              , c206d_h2.revision                                     -- 版数
              , c_glovia_null_string       AS cus_buy_loc             -- 顧客品目番号
              , c_glovia_null_string       AS cus_rev                 -- 顧客品目
              , c_glovia_null_string       AS car                     -- 車種コード
              , 0                          AS bind_qty                -- 拘束数
            FROM
              c_c206d  c206d_h2     -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h5     -- <品目マスタ>
                ON
                      item_c_h5.ccn      = c206d_h2.xfer_ccn          -- 会社コード
                  AND item_c_h5.item     = c206d_h2.item              -- 品目
                  AND item_c_h5.revision = c206d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h5       -- <外付品目マスタ>
                ON
                      a105d_h5.ccn       = item_c_h5.ccn              -- 会社コード
                  AND a105d_h5.item      = item_c_h5.item             -- 品目
                  AND a105d_h5.revision  = item_c_h5.revision         -- 版数
            WHERE
                  c206d_h2.xfer_ccn                         = x_ccn             -- 会社コード
              AND c206d_h2.xfer_budget_group                = x_budget_group    -- 相手先予算単位コード
              AND TO_CHAR( c206d_h2.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = c206d_h2.xfer_ccn           -- 会社コード
                       AND budget_group = c206d_h2.xfer_budget_group  -- 予算単位コード
                       AND item         = c206d_h2.item               -- 品目
                       AND revision     = c206d_h2.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = c206d_h2.xfer_ccn          -- 会社コード
                       AND budget_group  = c206d_h2.xfer_budget_group -- 予算単位コード
                       AND comp_item     = c206d_h2.item              -- 品目
                       AND comp_revision = c206d_h2.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h5.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h5.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
          ) key
      ) data_key
      LEFT OUTER JOIN
        ( SELECT 
              e205d_1.ccn                                            -- 会社コード
            , e205d_1.budget_group                                   -- 予算単位コード
            , e205d_1.item                                           -- 品目
            , e205d_1.revision                                       -- 版数
            , e205d_1.cus_buy_loc                                    -- 顧客品目番号
            , e205d_1.cus_rev                                        -- 顧客品目版数
            , CASE WHEN e205d_1.cus_buy_loc = c_glovia_null_string
                THEN  c_glovia_null_string
                ELSE  e205d_1.car
              END   AS car                                           -- 車種コード
            , CASE WHEN e205d_1.cus_buy_loc = c_glovia_null_string
                THEN  0
                ELSE  e205d_1.bind_qty
              END   AS bind_qty                                      -- 拘束数
            , MIN( NVL( e205d_1.type_memo, c_glovia_null_string) )  AS popular_name     -- 通称
            , SUM( NVL( e205d_1.good_qty, 0 ) )                     AS good_prod_qty    -- 良品生産数
            , SUM( NVL( e205d_1.delivery_qty, 0) )                  AS delivery_qty     -- 引渡し数
          FROM
            c_e205d  e205d_1    -- <生産実績>
          WHERE
                e205d_1.ccn                           = x_ccn               -- 会社コード
            AND e205d_1.budget_group                  = x_budget_group      -- 予算単位コード
            AND TO_CHAR( e205d_1.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
          GROUP BY
              e205d_1.ccn                                            -- 会社コード
            , e205d_1.budget_group                                   -- 予算単位コード
            , e205d_1.item                                           -- 品目
            , e205d_1.revision                                       -- 版数
            , e205d_1.cus_buy_loc                                    -- 顧客品目番号
            , e205d_1.cus_rev                                        -- 顧客品目版数
            , CASE WHEN e205d_1.cus_buy_loc = c_glovia_null_string
                THEN  c_glovia_null_string
                ELSE  e205d_1.car
              END                                                    -- 車種コード
            , CASE WHEN e205d_1.cus_buy_loc = c_glovia_null_string
                THEN  0
                ELSE  e205d_1.bind_qty
              END                                                    -- 拘束数
        ) e205d_a
        ON
               e205d_a.ccn          = data_key.ccn                   -- 会社コード
           AND e205d_a.budget_group = data_key.budget_group          -- 予算単位コード
           AND e205d_a.item         = data_key.item                  -- 品目
           AND e205d_a.revision     = data_key.revision              -- 版数
           AND e205d_a.cus_buy_loc  = data_key.cus_buy_loc           -- 顧客品目番号
           AND e205d_a.cus_rev      = data_key.cus_rev               -- 顧客品目版数
           AND e205d_a.car          = data_key.car                   -- 車種コード
           AND e205d_a.bind_qty     = data_key.bind_qty              -- 拘束数
      LEFT OUTER JOIN
        ( SELECT
              e221d_1.ccn                                             -- 会社コード
            , e221d_1.budget_group                                    -- 予算単位コード
            , e221d_1.comp_item                                       -- 品目（構成品目）
            , e221d_1.comp_revision                                   -- 版数（構成版数）
            , SUM( e221d_1.consumption_qty) AS consumption_qty        -- 消費数
          FROM
            c_e221d  e221d_1    -- <生産実績材料 / 消費数>
          WHERE
                e221d_1.ccn                           = x_ccn              -- 会社コード
            AND e221d_1.budget_group                  = x_budget_group     -- 予算単位コード
            AND TO_CHAR( e221d_1.prod_date, 'YYYYMM') = x_ym               -- 生産日の年月
          GROUP BY
              e221d_1.ccn                                             -- 会社コード
            , e221d_1.budget_group                                    -- 予算単位コード
            , e221d_1.comp_item                                       -- 品目（構成品目）
            , e221d_1.comp_revision                                   -- 版数（構成版数）
        ) e221d_a
        ON
              e221d_a.ccn           = data_key.ccn                    -- 会社コード
          AND e221d_a.budget_group  = data_key.budget_group           -- 予算単位コード
          AND e221d_a.comp_item     = data_key.item                   -- 品目
          AND e221d_a.comp_revision = data_key.revision               -- 版数
      LEFT OUTER JOIN
        ( SELECT
              e206d_1.ccn                                              -- 会社コード
            , e206d_1.budget_group                                     -- 予算単位コード
            , e206d_1.item                                             -- 品目
            , e206d_1.revision                                         -- 版数
            , e206d_1.cus_buy_loc                                      -- 顧客品目番号
            , e206d_1.cus_rev                                          -- 顧客品目版数
            , CASE WHEN e206d_1.cus_buy_loc = c_glovia_null_string
                THEN  c_glovia_null_string
                ELSE  e206d_1.car
              END         AS car                                       -- 車種コード
            , CASE WHEN e206d_1.cus_buy_loc = c_glovia_null_string
                THEN  0
                ELSE  e206d_1.bind_qty
              END         AS bind_qty                                  -- 拘束数
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_quo
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS quality_loss_qty                          -- 不良ロス数（品質確認ロス）
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_fnc
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_bad
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
          FROM
            c_e206d  e206d_1    -- <不良ロス実績 / 仕掛品>
          WHERE
                e206d_1.ccn                           = x_ccn          -- 会社コード
            AND e206d_1.budget_group                  = x_budget_group -- 予算単位コード
            AND TO_CHAR( e206d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
            AND e206d_1.good_out_large_class IN (   c_good_out_make_quo
                                                  , c_good_out_make_fnc
                                                  , c_good_out_make_bad
                                                )                      -- 良品外区分(品質確認ロス・工程ロス・不良ロス)
          GROUP BY
              e206d_1.ccn                                              -- 会社コード
            , e206d_1.budget_group                                     -- 予算単位コード
            , e206d_1.item                                             -- 品目
            , e206d_1.revision                                         -- 版数
            , e206d_1.cus_buy_loc                                      -- 顧客品目番号
            , e206d_1.cus_rev                                          -- 顧客品目版数
            , CASE WHEN e206d_1.cus_buy_loc = c_glovia_null_string
                THEN  c_glovia_null_string
                ELSE  e206d_1.car
              END                                                      -- 車種コード
            , CASE WHEN e206d_1.cus_buy_loc = c_glovia_null_string
                THEN  0
                ELSE  e206d_1.bind_qty
              END                                                      -- 拘束数
        ) e206d_a
        ON
              e206d_a.ccn          = data_key.ccn                      -- 会社コード
          AND e206d_a.budget_group = data_key.budget_group             -- 予算単位コード
          AND e206d_a.item         = data_key.item                     -- 品目
          AND e206d_a.revision     = data_key.revision                 -- 版数
          AND e206d_a.cus_buy_loc  = data_key.cus_buy_loc              -- 顧客品目番号
          AND e206d_a.cus_rev      = data_key.cus_rev                  -- 顧客品目版数
          AND e206d_a.car          = data_key.car                      -- 車種コード
          AND e206d_a.bind_qty     = data_key.bind_qty                 -- 拘束数
      LEFT OUTER JOIN 
        ( SELECT
              e227d_1.ccn                                              -- 会社コード
            , e227d_1.budget_group                                     -- 予算単位コード
            , e227d_1.comp_item                                        -- 構成品目
            , e227d_1.comp_revision                                    -- 構成版数
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_quo
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS quality_loss_qty                          -- 不良ロス数（工程抜取ロス）
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_fnc
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_bad
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
          FROM
            c_e227d  e227d_1    -- <不良ロス実績材料 / 材料>
          WHERE
                e227d_1.ccn                           = x_ccn          -- 会社コード
            AND e227d_1.budget_group                  = x_budget_group -- 予算単位コード
            AND TO_CHAR( e227d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
            AND e227d_1.good_out_large_class IN (   c_good_out_mate_quo
                                                  , c_good_out_mate_fnc
                                                  , c_good_out_mate_bad
                                                )                      -- 良品外区分(工程抜取ロス・工程ロス・不良ロス)
          GROUP BY
              e227d_1.ccn                                              -- 会社コード
            , e227d_1.budget_group                                     -- 予算単位コード
            , e227d_1.comp_item                                        -- 構成品目
            , e227d_1.comp_revision                                    -- 構成版数
        ) e227d_a
        ON
              e227d_a.ccn           = data_key.ccn                     -- 会社コード
          AND e227d_a.budget_group  = data_key.budget_group            -- 予算単位コード
          AND e227d_a.comp_item     = data_key.item                    -- 品目
          AND e227d_a.comp_revision = data_key.revision                -- 版数
      
      LEFT OUTER JOIN
        ( SELECT
              c206d_1.ccn                                              -- 会社コード
            , c206d_1.budget_group                                     -- 予算単位コード
            , c206d_1.item                                             -- 品目
            , c206d_1.revision                                         -- 版数
            , SUM( CASE WHEN c206d_1.reason = c_reason_loc_in
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS acceptance_qty                            -- 引受数(ロケ移動の入庫)
            , SUM( CASE WHEN c206d_1.reason = c_reason_make_in_del
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS make_out_qty                              -- 完成入庫の出庫数(仕掛完成取消数)
            , SUM( CASE WHEN c206d_1.reason = c_reason_consumption_del
                     THEN c206d_1.buy_qty
                     ELSE 0 
                   END
                 )        AS consumption_del_qty                       -- 材料消費取消数
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_trans_issue
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS trans_issue_qty                           -- 仕掛品の振替
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_cancel
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS calcel_trans_qty                          -- 仕掛品の振替取消数
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_move_issue
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS move_issue_qty                            -- 仕掛品の移動
          FROM
            c_c206d  c206d_1       -- <peve入出庫履歴（予算単位基準での取得）>
          WHERE
                c206d_1.ccn                              = x_ccn            -- 会社コード
            AND c206d_1.budget_group                     = x_budget_group   -- 予算単位コード
            AND TO_CHAR( c206d_1.posting_date, 'YYYYMM') = x_ym             -- 入出庫日付
            AND ( c206d_1.reason  IN (   c_reason_loc_in               -- 理由（ロケ移動：入庫）
                                       , c_reason_make_in_del          -- 理由（仕掛完成取消）
                                       , c_reason_consumption_del      -- 理由（材料消費取消）
                                     )
                  OR
                  SUBSTR( c206d_1.reason, 1, 2) IN (   c_reason_trans_issue      -- 理由（仕掛品の振替）
                                                     , c_reason_cancel           -- 理由（仕掛品の振替取消）
                                                     , c_reason_move_issue       -- 理由（仕掛品の移動）
                                                   )
                )
          GROUP BY
              c206d_1.ccn                                              -- 会社コード
            , c206d_1.budget_group                                     -- 予算単位コード
            , c206d_1.item                                             -- 品目
            , c206d_1.revision                                         -- 版数
        ) c206d_a
        ON
              c206d_a.ccn          = data_key.ccn                      -- 会社コード
          AND c206d_a.budget_group = data_key.budget_group             -- 予算単位コード
          AND c206d_a.item         = data_key.item                     -- 品目
          AND c206d_a.revision     = data_key.revision                 -- 版数
      
      LEFT OUTER JOIN
        ( SELECT
              c206d_2.xfer_ccn                                         -- 相手先会社コード
            , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
            , c206d_2.item                                             -- 品目
            , c206d_2.revision                                         -- 版数
            , SUM( c206d_2.buy_qty) AS move_issue_qty_in               -- 仕掛品の移動入庫数
          FROM
            c_c206d  c206d_2       -- <peve入出庫履歴（相手先予算単位基準での取得）>
          WHERE
                c206d_2.xfer_ccn                         = x_ccn                 -- 会社コード
            AND c206d_2.xfer_budget_group                = x_budget_group        -- 予算単位コード
            AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym                  -- 入出庫日付
            AND SUBSTR( c206d_2.reason, 1, 2)            = c_reason_move_issue   -- 理由（仕掛品の移動）
          GROUP BY
              c206d_2.xfer_ccn                                         -- 相手先会社コード
            , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
            , c206d_2.item                                             -- 品目
            , c206d_2.revision                                         -- 版数
        ) c206d_b
        ON
              c206d_b.xfer_ccn          = data_key.ccn                 -- 相手先会社コード
          AND c206d_b.xfer_budget_group = data_key.budget_group        -- 相手先予算単位コード
          AND c206d_b.item              = data_key.item                -- 品目
          AND c206d_b.revision          = data_key.revision            -- 版数
      INNER JOIN
        c_a105d  a105d_a           -- <外付品目マスタ>
        ON
              a105d_a.ccn      = data_key.ccn                          -- 会社コード
          AND a105d_a.item     = data_key.item                         -- 品目
          AND a105d_a.revision = data_key.revision                     -- 版数
      INNER JOIN
        c_x113d  x113d_a           -- <予算単位>
        ON
              x113d_a.ccn          = data_key.ccn                      -- 会社コード
          AND x113d_a.budget_group = data_key.budget_group             -- 予算単位コード
      INNER JOIN                   -- <ゾーンコードの取得>
        ( SELECT DISTINCT
              ccn                                                      -- 会社コード
            , budget_group                                             -- 予算単位コード
            , zone_cd                                                  -- ゾーンコード
          FROM 
            ( SELECT
                  a116d_1.ccn                                          -- 会社コード
                , a116d_1.budget_group                                 -- 予算単位コード
                , a116d_1.zone_cd                                      -- ゾーンコード
                , a116d_1.effbeg_date                                  -- 有効開始日
                , MAX( a116d_1.effbeg_date )                           -- 有効開始日（システム日付の直近日）
                  OVER ( PARTITION BY   a116d_1.ccn
                                      , a116d_1.budget_group
                                      , a116d_1.zone_cd
                       ) AS max_date
             FROM 
               c_a116d  a116d_1    -- <ゾーン予算単位紐付マスタ>
               INNER JOIN
                 c_x113d  x113d_1    -- <予算単位>
               ON    x113d_1.ccn          = a116d_1.ccn                -- 会社コード
                 AND x113d_1.budget_group = a116d_1.budget_group       -- 予算単位コード
                 AND x113d_1.mas_loc      = a116d_1.mas_loc            -- マスタロケーション
             WHERE
                   a116d_1.ccn          = x_ccn                        -- 会社コード
               AND a116d_1.budget_group = x_budget_group               -- 予算単位コード
               AND a116d_1.effbeg_date <= SYSDATE                      -- 有効開始日
            ) a116d_work
          WHERE
                a116d_work.effbeg_date  = max_date                     -- 有効開始日
            AND a116d_work.zone_cd NOT IN ( SELECT 
                                              x107d_1.code_key2        -- コードキー２（出庫対象外ゾーン）
                                            FROM
                                              c_x107d  x107d_1    -- <汎用マスタ>
                                            WHERE
                                                  x107d_1.ccn       = x_ccn                  -- 会社コード
                                              AND x107d_1.mas_loc   = c_mas_loc_all        -- マスタロケーション
                                              AND x107d_1.code_key1 = c_zone_not_subject   -- コードキー1
                                          )
        ) zone_a
        ON
              zone_a.ccn          = data_key.ccn                       -- 会社コード
          AND zone_a.budget_group = data_key.budget_group              -- 予算単位コード
      INNER JOIN
        c_a114d  a114d_a           -- <ゾーンマスタ>
        ON
              a114d_a.ccn     = zone_a.ccn                             -- 会社コード
          AND a114d_a.zone_cd = zone_a.zone_cd                         -- ゾーンコード
      LEFT OUTER JOIN
        c_e212d  e212d_a           -- <棚卸在庫（前月）>
        ON    e212d_a.ccn          = data_key.ccn                      -- 会社コード
          AND e212d_a.budget_group = data_key.budget_group             -- 予算単位コード
          AND e212d_a.item         = data_key.item                     -- 品目
          AND e212d_a.revision     = data_key.revision                 -- 版数
          AND e212d_a.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')   -- 棚卸年月（処理対象年月 - １ヶ月）
          AND e212d_a.dec_flg      = c_inv_st_true                     -- 承認ステータス
      LEFT OUTER JOIN
        c_e212d  e212d_b           -- <棚卸在庫（当月）>
        ON    e212d_b.ccn          = data_key.ccn                      -- 会社コード
          AND e212d_b.budget_group = data_key.budget_group             -- 予算単位コード
          AND e212d_b.item         = data_key.item                     -- 品目
          AND e212d_b.revision     = data_key.revision                 -- 版数
          AND e212d_b.inv_ym       = x_ym                              -- 棚卸年月（処理対象年月）
      INNER JOIN
        mas_loc  m_loc             -- <マスタロケーション>
        ON
              m_loc.ccn     = x113d_a.ccn                              -- 会社コード
          AND m_loc.mas_loc = x113d_a.mas_loc                          -- マスタロケーション
      INNER JOIN
        item_ccn  item_c           -- <品目マスタ>
        ON
              item_c.ccn      = data_key.ccn                           -- 会社コード
          AND item_c.item     = data_key.item                          -- 品目
          AND item_c.revision = data_key.revision                      -- 版数
      INNER JOIN  
        item  itm                  -- <品目カタログ>
        ON
              itm.item     = data_key.item                             -- 品目
          AND itm.revision = data_key.revision                         -- 版数
    GROUP BY
        data_key.ccn                                                   -- 会社コード
      , data_key.budget_group                                          -- 予算単位コード
      , data_key.item                                                  -- 品目
      , data_key.revision                                              -- 版数
      , data_key.cus_buy_loc                                           -- 顧客品目番号
      , data_key.cus_rev                                               -- 顧客品目版数
      , data_key.car                                                   -- 車種コード
      , data_key.bind_qty                                              -- 拘束数
      , x113d_a.budget_group_name                                      -- 予算単位名
      , x113d_a.mas_loc                                                -- マスタロケーション
      , m_loc.mloc_desc                                                -- 工場名（マスタロケーションの名称）
      , zone_a.zone_cd                                                 -- ゾーンコード
      , SUBSTR( a105d_a.user_alpha1 , 1, 4)                            -- 品目のゾーンコード
      , a114d_a.zone_name                                              -- ゾーン名
      , itm.description                                                -- 品名
      , NVL( e205d_a.popular_name, c_glovia_null_string )              -- 通称
      , item_c.buy_um                                                  -- 購買単位
      , NVL( e212d_a.inv_qty, 0)                                       -- 前月在庫
      , NVL( e205d_a.good_prod_qty, 0 )                                -- 良品生産数
      , NVL( c206d_a.acceptance_qty, 0 )                               -- 引受数(ロケ移動の入庫)
      , NVL( e227d_a.quality_loss_qty, 0)                              -- 不良ロス数（材料_品質確認ロス）
      , NVL( e227d_a.function_loss_qty, 0 )                            -- 不良ロス数（材料_工程ロス）
      , NVL( e227d_a.defect_loss_qty, 0 )                              -- 不良ロス数（材料_不良ロス）
      , NVL( c206d_a.trans_issue_qty, 0 )                              -- 仕掛品の振替
      , NVL( c206d_a.calcel_trans_qty, 0 )                             -- 仕掛品の振替取消数
      , NVL( c206d_a.move_issue_qty, 0 )                               -- 仕掛品の移動
      , NVL( c206d_b.move_issue_qty_in, 0 )                            -- 仕掛品の移動入庫数
      , NVL( c206d_a.make_out_qty, 0 )                                 -- 完成入庫の出庫数(仕掛完成取消数)
      , NVL( c206d_a.consumption_del_qty, 0 )                          -- 材料消費取消数
      , NVL( e205d_a.delivery_qty, 0 )                                 -- 引渡し数
      , NVL( e221d_a.consumption_qty, 0 )                              -- 消費数
      , NVL( e212d_b.horyu_qty, 0 )                                    -- 保留在庫数
      , NVL( e212d_b.ryohin_qty, 0 )                                   -- 良品在庫数
    ORDER BY
        SUBSTR( a105d_a.user_alpha1 , 1, 4) ASC                        -- 品目のゾーンコード
      , data_key.item          ASC                                     -- 品目
      , data_key.revision      ASC                                     -- 版数
      , data_key.cus_buy_loc   ASC                                     -- 顧客品目番号
      , data_key.cus_rev       ASC                                     -- 顧客品目版数
      , data_key.car           ASC                                     -- 車種コード
      , data_key.bind_qty      ASC                                     -- 拘束数
    ;

  -- 仕掛品の収支データ(ECU)を検索するカーソル
  CURSOR cur_balance_data_ecu(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                      -- 会社コード
      , data_key.budget_group                                                             -- 予算単位コード
      , data_key.item                                                                     -- 品目
      , data_key.revision                                                                 -- 版数
      , data_key.car                                                                      -- 車種コード
      , CASE WHEN NVL(  data_key.function_,c_glovia_null_string ) = c_glovia_null_string
          THEN  x113d_a.budget_group_name
          ELSE  CASE WHEN LENGTHB( x113d_a.budget_group_name ) > 36
                  THEN  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
                          THEN  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
                                || '　' ||
                                SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
                          ELSE  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
                                || '　' ||
                                a120d_b.div_dtl_no_name
                        END
                  ELSE  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
                          THEN  x113d_a.budget_group_name
                                || '　' ||
                                SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
                          ELSE  x113d_a.budget_group_name
                                || '　' ||
                                a120d_b.div_dtl_no_name
                        END
                END
        END                                               AS budget_group_name            -- 予算単位名
      , x113d_a.mas_loc                                                                   -- マスタロケーション
      , m_loc.mloc_desc                                                                   -- 工場名（マスタロケーションの名称）
      , zone_a.zone_cd                                                                    -- ゾーンコード
      , SUBSTR( a105d_a.user_alpha1 , 1, 4)               AS item_zone_cd                 -- 品目のゾーンコード
      , a114d_a.zone_name                                                                 -- ゾーン名
      , itm.description                                                                   -- 品名
      , NVL( e205d_a.popular_name, c_glovia_null_string ) AS popular_name                 -- 通称
      , item_c.buy_um                                                                     -- 購買単位
      , NVL( e212d_a.inv_qty, 0)                          AS lastmon_stock_qty            -- 前月在庫
      , NVL( e205d_a.good_prod_qty, 0 )                   AS good_prod_qty                -- 良品生産数
      , NVL( c206d_a.acceptance_qty, 0 )                  AS acceptance_qty               -- 引受数(ロケ移動の入庫)
      , SUM( NVL( e206d_a.quality_loss_qty, 0 ) )         AS make_quality_loss_qty        -- 不良ロス数（仕掛品_工程抜取ロス）
      , NVL( e227d_a.quality_loss_qty, 0)                 AS mate_quality_loss_qty        -- 不良ロス数（材料_品質確認ロス）
      , SUM( NVL( e206d_a.function_loss_qty, 0 ) )        AS make_function_loss_qty       -- 不良ロス数（仕掛品_工程ロス）
      , NVL( e227d_a.function_loss_qty, 0 )               AS mate_function_loss_qty       -- 不良ロス数（材料_工程ロス）
      , SUM( NVL( e206d_a.defect_loss_qty, 0 ) )          AS make_defect_loss_qty         -- 不良ロス数（仕掛品_不良ロス）
      , NVL( e227d_a.defect_loss_qty, 0 )                 AS mate_defect_loss_qty         -- 不良ロス数（材料_不良ロス）
      , NVL( c206d_a.trans_issue_qty, 0 )                 AS trans_issue_qty              -- 仕掛品の振替
      , NVL( c206d_a.calcel_trans_qty, 0 )                AS calcel_trans_qty             -- 仕掛品の振替取消数
      , NVL( c206d_a.move_issue_qty, 0 )                  AS move_issue_qty               -- 仕掛品の移動
      , NVL( c206d_b.move_issue_qty_in, 0 )               AS move_issue_qty_in            -- 仕掛品の移動入庫数
      , NVL( c206d_a.make_out_qty, 0 )                    AS make_out_qty                 -- 完成入庫の出庫数(仕掛完成取消数)
      , NVL( c206d_a.consumption_del_qty, 0 )             AS consumption_del_qty          -- 材料消費取消数
      , NVL( e205d_a.delivery_qty, 0 )                    AS delivery_qty                 -- 引渡し数
      , NVL( e221d_a.consumption_qty, 0 )                 AS consumption_qty              -- 消費数
      , NVL( e212d_b.horyu_qty, 0 )                       AS horyu_qty                    -- 保留在庫数
      , NVL( e212d_b.ryohin_qty, 0 )                      AS ryohin_qty                   -- 良品在庫数
      , RANK()
        OVER ( PARTITION BY
                   data_key.item                            -- 品目
                 , data_key.revision                        -- 版数
               ORDER BY
                   data_key.car         ASC                 -- 車種コード(機種)
             )                                            AS item_number                  -- 品目ごとの並び順
      , func.user_alpha1                                                                  -- 工程コード表示順
    FROM
      ( SELECT DISTINCT
            key.ccn                                                                       -- 会社コード
          , key.budget_group                                                              -- 予算単位コード
          , key.item                                                                      -- 品目
          , key.revision                                                                  -- 版数
          , key.car                                                                       -- 車種コード
          , key.function_                                                                 -- 工程コード
        FROM
          ( SELECT DISTINCT
                e205d_h.ccn                                            -- 会社コード
              , e205d_h.budget_group                                   -- 予算単位コード
              , e205d_h.item                                           -- 品目
              , e205d_h.revision                                       -- 版数
              , e205d_h.car                                            -- 車種(機種)
              , e205d_h.user_alpha1  AS function_                      -- 工程コード
            FROM
              c_e205d  e205d_h    -- <生産実績>
              INNER JOIN
                item_ccn  item_c_h1      -- <品目マスタ>
                ON
                      item_c_h1.ccn      = e205d_h.ccn                -- 会社コード
                  AND item_c_h1.item     = e205d_h.item               -- 品目
                  AND item_c_h1.revision = e205d_h.revision           -- 版数
              INNER JOIN
                c_a105d  a105d_h1       -- <外付品目マスタ>
                ON
                      a105d_h1.ccn       = item_c_h1.ccn              -- 会社コード
                  AND a105d_h1.item      = item_c_h1.item             -- 品目
                  AND a105d_h1.revision  = item_c_h1.revision         -- 版数
              
              WHERE
                    e205d_h.ccn                           = x_ccn               -- 会社コード
                AND e205d_h.budget_group                  = x_budget_group      -- 予算単位コード
                AND TO_CHAR( e205d_h.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
                AND item_c_h1.make = c_flg_y                                    -- 内作
                AND SUBSTR( a105d_h1.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                    FROM  c_a120d
                                                                   WHERE  ccn    = x_ccn     -- 会社コード
                                                                     AND  div_no = c_div_no1 -- 区分コード
                                                                )
            
            UNION ALL
            
            SELECT
                e221d_h.ccn                                           -- 会社コード
              , e221d_h.budget_group                                  -- 予算単位コード
              , e221d_h.comp_item       AS item                       -- 品目（構成品目）
              , e221d_h.comp_revision   AS revision                   -- 版数（構成版数）
              , e221d_h.car             AS car                        -- 車種コード
              , c_glovia_null_string    AS function_                  -- 工程コード
            FROM
              c_e221d  e221d_h    -- <生産実績材料>
              INNER JOIN
                item_ccn  item_c_h2     -- <品目マスタ>
                ON
                      item_c_h2.ccn      = e221d_h.ccn                -- 会社コード
                  AND item_c_h2.item     = e221d_h.comp_item          -- 品目
                  AND item_c_h2.revision = e221d_h.comp_revision      -- 版数
              INNER JOIN
                c_a105d  a105d_h2       -- <外付品目マスタ>
                ON
                      a105d_h2.ccn       = item_c_h2.ccn              -- 会社コード
                  AND a105d_h2.item      = item_c_h2.item             -- 品目
                  AND a105d_h2.revision  = item_c_h2.revision         -- 版数
            WHERE
                  e221d_h.ccn                            = x_ccn                -- 会社コード
              AND e221d_h.budget_group                   = x_budget_group       -- 予算単位コード
              AND TO_CHAR( e221d_h.prod_date, 'YYYYMM')  = x_ym                 -- 処理対象年月
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e221d_h.ccn                 -- 会社コード
                       AND budget_group = e221d_h.budget_group        -- 予算単位コード
                       AND item         = e221d_h.comp_item           -- 品目
                       AND revision     = e221d_h.comp_revision       -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND item_c_h2.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h2.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d 
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                e212d_h.ccn                                           -- 会社コード
              , e212d_h.budget_group                                  -- 予算単位コード
              , e212d_h.item                                          -- 品目
              , e212d_h.revision                                      -- 版数
              , c_glovia_null_string    AS car                        -- 車種コード
              , c_glovia_null_string    AS function_                  -- 工程コード
            FROM
              c_e212d  e212d_h    -- <棚卸在庫（前月）>
              INNER JOIN
                item_ccn  item_c_h3     -- <品目マスタ>
                ON
                      item_c_h3.ccn      = e212d_h.ccn                -- 会社コード
                  AND item_c_h3.item     = e212d_h.item               -- 品目
                  AND item_c_h3.revision = e212d_h.revision           -- 版数
              INNER JOIN
                c_a105d  a105d_h3       -- <外付品目マスタ>
                ON
                      a105d_h3.ccn       = item_c_h3.ccn              -- 会社コード
                  AND a105d_h3.item      = item_c_h3.item             -- 品目
                  AND a105d_h3.revision  = item_c_h3.revision         -- 版数
            WHERE
                  e212d_h.ccn          = x_ccn                        -- 会社コード
              AND e212d_h.budget_group = x_budget_group               -- 予算単位コード
              AND e212d_h.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
              AND e212d_h.dec_flg      = c_inv_st_true                -- 承認ステータス
              AND e212d_h.inv_qty NOT IN ( 0 )                        -- 前月棚卸在庫が0以外のもの
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e212d_h.ccn                 -- 会社コード
                       AND budget_group = e212d_h.budget_group        -- 予算単位コード
                       AND item         = e212d_h.item                -- 品目
                       AND revision     = e212d_h.revision            -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = e212d_h.ccn                -- 会社コード
                       AND budget_group  = e212d_h.budget_group       -- 予算単位コード
                       AND comp_item     = e212d_h.item               -- 品目
                       AND comp_revision = e212d_h.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h3.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h3.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                e212d_h2.ccn                                          -- 会社コード
              , e212d_h2.budget_group                                 -- 予算単位コード
              , e212d_h2.item                                         -- 品目
              , e212d_h2.revision                                     -- 版数
              , c_glovia_null_string    AS car                        -- 車種コード
              , c_glovia_null_string    AS function_                  -- 工程コード
            FROM
              c_e212d  e212d_h2   -- <棚卸在庫（当月）>
              INNER JOIN
                item_ccn  item_c_h6     -- <品目マスタ>
                ON
                      item_c_h6.ccn      = e212d_h2.ccn               -- 会社コード
                  AND item_c_h6.item     = e212d_h2.item              -- 品目
                  AND item_c_h6.revision = e212d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h6       -- <外付品目マスタ>
                ON
                      a105d_h6.ccn       = item_c_h6.ccn              -- 会社コード
                  AND a105d_h6.item      = item_c_h6.item             -- 品目
                  AND a105d_h6.revision  = item_c_h6.revision         -- 版数
            WHERE
                  e212d_h2.ccn          = x_ccn                       -- 会社コード
              AND e212d_h2.budget_group = x_budget_group              -- 予算単位コード
              AND e212d_h2.inv_ym       = x_ym                        -- 棚卸年月（処理対象年月）
              AND e212d_h2.inv_qty NOT IN ( 0 )                       -- 前月棚卸在庫が0以外のもの
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = e212d_h2.ccn                -- 会社コード
                       AND budget_group = e212d_h2.budget_group       -- 予算単位コード
                       AND item         = e212d_h2.item               -- 品目
                       AND revision     = e212d_h2.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = e212d_h2.ccn               -- 会社コード
                       AND budget_group  = e212d_h2.budget_group      -- 予算単位コード
                       AND comp_item     = e212d_h2.item              -- 品目
                       AND comp_revision = e212d_h2.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h6.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h6.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h1.ccn                                          -- 会社コード
              , c206d_h1.budget_group                                 -- 予算単位コード
              , c206d_h1.item                                         -- 品目
              , c206d_h1.revision                                     -- 版数
              , c_glovia_null_string    AS car                        -- 車種コード
              , c_glovia_null_string    AS function_                  -- 工程コード
            FROM
              c_c206d  c206d_h1    -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h4     -- <品目マスタ>
                ON
                      item_c_h4.ccn      = c206d_h1.ccn               -- 会社コード
                  AND item_c_h4.item     = c206d_h1.item              -- 品目
                  AND item_c_h4.revision = c206d_h1.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h4       -- <外付品目マスタ>
                ON
                      a105d_h4.ccn       = item_c_h4.ccn              -- 会社コード
                  AND a105d_h4.item      = item_c_h4.item             -- 品目
                  AND a105d_h4.revision  = item_c_h4.revision         -- 版数
            WHERE
                  c206d_h1.ccn                              = x_ccn             -- 会社コード
              AND c206d_h1.budget_group                     = x_budget_group    -- 予算単位コード
              AND TO_CHAR( c206d_h1.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              AND c206d_h1.reason NOT IN ( c_reason_stock_in, c_reason_stock_out )   -- 理由が棚卸調整のレコードは除く
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = c206d_h1.ccn                -- 会社コード
                       AND budget_group = c206d_h1.budget_group       -- 予算単位コード
                       AND item         = c206d_h1.item               -- 品目
                       AND revision     = c206d_h1.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = c206d_h1.ccn               -- 会社コード
                       AND budget_group  = c206d_h1.budget_group      -- 予算単位コード
                       AND comp_item     = c206d_h1.item              -- 品目
                       AND comp_revision = c206d_h1.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h4.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h4.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h2.xfer_ccn          AS ccn                     -- 相手先会社コード
              , c206d_h2.xfer_budget_group AS budget_group            -- 相手先予算単位コード
              , c206d_h2.item                                         -- 品目
              , c206d_h2.revision                                     -- 版数
              , c_glovia_null_string       AS car                     -- 車種コード
              , c_glovia_null_string       AS function_               -- 工程コード
            FROM
              c_c206d  c206d_h2     -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h5     -- <品目マスタ>
                ON
                      item_c_h5.ccn      = c206d_h2.xfer_ccn          -- 会社コード
                  AND item_c_h5.item     = c206d_h2.item              -- 品目
                  AND item_c_h5.revision = c206d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h5       -- <外付品目マスタ>
                ON
                      a105d_h5.ccn       = item_c_h5.ccn              -- 会社コード
                  AND a105d_h5.item      = item_c_h5.item             -- 品目
                  AND a105d_h5.revision  = item_c_h5.revision         -- 版数
            WHERE
                  c206d_h2.xfer_ccn                         = x_ccn             -- 会社コード
              AND c206d_h2.xfer_budget_group                = x_budget_group    -- 相手先予算単位コード
              AND TO_CHAR( c206d_h2.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              AND NOT EXISTS                      -- 生産実績のレコードは除く
                  ( SELECT * 
                      FROM c_e205d
                     WHERE ccn          = c206d_h2.xfer_ccn           -- 会社コード
                       AND budget_group = c206d_h2.xfer_budget_group  -- 予算単位コード
                       AND item         = c206d_h2.item               -- 品目
                       AND revision     = c206d_h2.revision           -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                 )
              AND NOT EXISTS                      -- 生産実績材料のレコードは除く
                  ( SELECT * 
                      FROM c_e221d
                     WHERE ccn           = c206d_h2.xfer_ccn          -- 会社コード
                       AND budget_group  = c206d_h2.xfer_budget_group -- 予算単位コード
                       AND comp_item     = c206d_h2.item              -- 品目
                       AND comp_revision = c206d_h2.revision          -- 版数
                       AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
                  )
              AND item_c_h5.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h5.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
          ) key
      ) data_key
      LEFT OUTER JOIN
        ( SELECT 
              e205d_1.ccn                                             -- 会社コード
            , e205d_1.budget_group                                    -- 予算単位コード
            , e205d_1.item                                            -- 品目
            , e205d_1.revision                                        -- 版数
            , e205d_1.car                                             -- 車種(機種)
            , e205d_1.user_alpha1  AS function_                       -- 工程コード
            , MIN( NVL( e205d_1.type_memo, c_glovia_null_string) )  AS popular_name     -- 通称
            , SUM( NVL( e205d_1.good_qty, 0 ) )                     AS good_prod_qty    -- 良品生産数
            , SUM( NVL( e205d_1.delivery_qty, 0) )                  AS delivery_qty     -- 引渡し数
          FROM
            c_e205d  e205d_1    -- <生産実績>
          WHERE
                e205d_1.ccn                           = x_ccn               -- 会社コード
            AND e205d_1.budget_group                  = x_budget_group      -- 予算単位コード
            AND TO_CHAR( e205d_1.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
          GROUP BY
              e205d_1.ccn                                             -- 会社コード
            , e205d_1.budget_group                                    -- 予算単位コード
            , e205d_1.item                                            -- 品目
            , e205d_1.revision                                        -- 版数
            , e205d_1.car                                             -- 車種(機種)
            , e205d_1.user_alpha1                                     -- 工程コード
        ) e205d_a
        ON
               e205d_a.ccn          = data_key.ccn                    -- 会社コード
           AND e205d_a.budget_group = data_key.budget_group           -- 予算単位コード
           AND e205d_a.item         = data_key.item                   -- 品目
           AND e205d_a.revision     = data_key.revision               -- 版数
           AND e205d_a.car          = data_key.car                    -- 車種(機種)
           AND e205d_a.function_    = data_key.function_              -- 工程コード
      LEFT OUTER JOIN
        ( SELECT
              e221d_1.ccn                                             -- 会社コード
            , e221d_1.budget_group                                    -- 予算単位コード
            , e221d_1.comp_item                                       -- 品目（構成品目）
            , e221d_1.comp_revision                                   -- 版数（構成版数）
            , e221d_1.car                                             -- 車種コード（機種）
            , SUM( e221d_1.consumption_qty) AS consumption_qty        -- 消費数
          FROM
            c_e221d  e221d_1    -- <生産実績材料 / 消費数>
          WHERE
                e221d_1.ccn                           = x_ccn              -- 会社コード
            AND e221d_1.budget_group                  = x_budget_group     -- 予算単位コード
            AND TO_CHAR( e221d_1.prod_date, 'YYYYMM') = x_ym               -- 生産日の年月
          GROUP BY
              e221d_1.ccn                                             -- 会社コード
            , e221d_1.budget_group                                    -- 予算単位コード
            , e221d_1.comp_item                                       -- 品目（構成品目）
            , e221d_1.comp_revision                                   -- 版数（構成版数）
            , e221d_1.car                                             -- 車種コード（機種）
        ) e221d_a
        ON
              e221d_a.ccn           = data_key.ccn                    -- 会社コード
          AND e221d_a.budget_group  = data_key.budget_group           -- 予算単位コード
          AND e221d_a.comp_item     = data_key.item                   -- 品目
          AND e221d_a.comp_revision = data_key.revision               -- 版数
          AND e221d_a.car           = data_key.car                    -- 車種コード（機種）
      LEFT OUTER JOIN
        ( SELECT
              e206d_1.ccn                                              -- 会社コード
            , e206d_1.budget_group                                     -- 予算単位コード
            , e206d_1.item                                             -- 品目
            , e206d_1.revision                                         -- 版数
            , e206d_1.car                                              -- 車種コード
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_quo
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS quality_loss_qty                          -- 不良ロス数（品質確認ロス）
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_fnc
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
            , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_bad
                     THEN e206d_1.loss_defect_qty 
                     ELSE 0
                   END
                 )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
          FROM
            c_e206d  e206d_1    -- <不良ロス実績 / 仕掛品>
          WHERE
                e206d_1.ccn                           = x_ccn          -- 会社コード
            AND e206d_1.budget_group                  = x_budget_group -- 予算単位コード
            AND TO_CHAR( e206d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
            AND e206d_1.good_out_large_class IN (   c_good_out_make_quo
                                                  , c_good_out_make_fnc
                                                  , c_good_out_make_bad
                                                )                     -- 良品外区分(品質確認ロス・工程ロス・不良ロス)
          GROUP BY
              e206d_1.ccn                                             -- 会社コード
            , e206d_1.budget_group                                    -- 予算単位コード
            , e206d_1.item                                            -- 品目
            , e206d_1.revision                                        -- 版数
            , e206d_1.car                                             -- 車種コード
        ) e206d_a
        ON
              e206d_a.ccn          = data_key.ccn                   -- 会社コード
          AND e206d_a.budget_group = data_key.budget_group          -- 予算単位コード
          AND e206d_a.item         = data_key.item                  -- 品目
          AND e206d_a.revision     = data_key.revision              -- 版数
          AND e206d_a.car          = data_key.car                   -- 車種コード（機種）
      LEFT OUTER JOIN 
        ( SELECT
              e227d_1.ccn                                              -- 会社コード
            , e227d_1.budget_group                                     -- 予算単位コード
            , e227d_1.comp_item                                        -- 構成品目
            , e227d_1.comp_revision                                    -- 構成版数
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_quo
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS quality_loss_qty                          -- 不良ロス数（工程抜取ロス）
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_fnc
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
            , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_bad
                     THEN e227d_1.loss_defect_qty
                     ELSE 0
                   END
                 )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
          FROM
            c_e227d  e227d_1    -- <不良ロス実績材料 / 材料>
          WHERE
                e227d_1.ccn                           = x_ccn          -- 会社コード
            AND e227d_1.budget_group                  = x_budget_group -- 予算単位コード
            AND TO_CHAR( e227d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
            AND e227d_1.good_out_large_class IN (   c_good_out_mate_quo
                                                  , c_good_out_mate_fnc
                                                  , c_good_out_mate_bad
                                                )                      -- 良品外区分(工程抜取ロス・工程ロス・不良ロス)
          GROUP BY
              e227d_1.ccn                                              -- 会社コード
            , e227d_1.budget_group                                     -- 予算単位コード
            , e227d_1.comp_item                                        -- 構成品目
            , e227d_1.comp_revision                                    -- 構成版数
        ) e227d_a
        ON
              e227d_a.ccn           = data_key.ccn                     -- 会社コード
          AND e227d_a.budget_group  = data_key.budget_group            -- 予算単位コード
          AND e227d_a.comp_item     = data_key.item                    -- 品目
          AND e227d_a.comp_revision = data_key.revision                -- 版数
      LEFT OUTER JOIN
        ( SELECT
              c206d_1.ccn                                              -- 会社コード
            , c206d_1.budget_group                                     -- 予算単位コード
            , c206d_1.item                                             -- 品目
            , c206d_1.revision                                         -- 版数
            , SUM( CASE WHEN c206d_1.reason = c_reason_loc_in
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS acceptance_qty                            -- 引受数(ロケ移動の入庫)
            , SUM( CASE WHEN c206d_1.reason = c_reason_make_in_del
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS make_out_qty                              -- 完成入庫の出庫数(仕掛完成取消数)
            , SUM( CASE WHEN c206d_1.reason = c_reason_consumption_del
                     THEN c206d_1.buy_qty
                     ELSE 0 
                   END
                 )        AS consumption_del_qty                       -- 材料消費取消数
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_trans_issue
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS trans_issue_qty                           -- 仕掛品の振替
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_cancel
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS calcel_trans_qty                          -- 仕掛品の振替取消数
            , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_move_issue
                     THEN c206d_1.buy_qty
                     ELSE 0
                   END
                 )        AS move_issue_qty                            -- 仕掛品の移動
          FROM
            c_c206d  c206d_1       -- <peve入出庫履歴（予算単位基準での取得）>
          WHERE
                c206d_1.ccn                              = x_ccn            -- 会社コード
            AND c206d_1.budget_group                     = x_budget_group   -- 予算単位コード
            AND TO_CHAR( c206d_1.posting_date, 'YYYYMM') = x_ym             -- 入出庫日付
            AND ( c206d_1.reason  IN (   c_reason_loc_in               -- 理由（ロケ移動：入庫）
                                       , c_reason_make_in_del          -- 理由（仕掛完成取消）
                                       , c_reason_consumption_del      -- 理由（材料消費取消）
                                     )
                  OR
                  SUBSTR( c206d_1.reason, 1, 2) IN (   c_reason_trans_issue      -- 理由（仕掛品の振替）
                                                     , c_reason_cancel           -- 理由（仕掛品の振替取消）
                                                     , c_reason_move_issue       -- 理由（仕掛品の移動）
                                                   )
                )
          GROUP BY
              c206d_1.ccn                                              -- 会社コード
            , c206d_1.budget_group                                     -- 予算単位コード
            , c206d_1.item                                             -- 品目
            , c206d_1.revision                                         -- 版数
        ) c206d_a
        ON
              c206d_a.ccn          = data_key.ccn                      -- 会社コード
          AND c206d_a.budget_group = data_key.budget_group             -- 予算単位コード
          AND c206d_a.item         = data_key.item                     -- 品目
          AND c206d_a.revision     = data_key.revision                 -- 版数
      LEFT OUTER JOIN
        ( SELECT
              c206d_2.xfer_ccn                                         -- 相手先会社コード
            , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
            , c206d_2.item                                             -- 品目
            , c206d_2.revision                                         -- 版数
            , SUM( c206d_2.buy_qty) AS move_issue_qty_in               -- 仕掛品の移動入庫数
          FROM
            c_c206d  c206d_2       -- <peve入出庫履歴（相手先予算単位基準での取得）>
          WHERE
                c206d_2.xfer_ccn                         = x_ccn                 -- 会社コード
            AND c206d_2.xfer_budget_group                = x_budget_group        -- 予算単位コード
            AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym                  -- 入出庫日付
            AND SUBSTR( c206d_2.reason, 1, 2)            = c_reason_move_issue   -- 理由（仕掛品の移動）
          GROUP BY
              c206d_2.xfer_ccn                                         -- 相手先会社コード
            , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
            , c206d_2.item                                             -- 品目
            , c206d_2.revision                                         -- 版数
        ) c206d_b
        ON
              c206d_b.xfer_ccn          = data_key.ccn                 -- 相手先会社コード
          AND c206d_b.xfer_budget_group = data_key.budget_group        -- 相手先予算単位コード
          AND c206d_b.item              = data_key.item                -- 品目
          AND c206d_b.revision          = data_key.revision            -- 版数
      INNER JOIN
        c_a105d  a105d_a           -- <外付品目マスタ>
        ON
              a105d_a.ccn      = data_key.ccn                          -- 会社コード
          AND a105d_a.item     = data_key.item                         -- 品目
          AND a105d_a.revision = data_key.revision                     -- 版数
      INNER JOIN
        c_x113d  x113d_a           -- <予算単位>
        ON
              x113d_a.ccn          = data_key.ccn                      -- 会社コード
          AND x113d_a.budget_group = data_key.budget_group             -- 予算単位コード
      INNER JOIN    -- <ゾーンコードの取得>
        ( SELECT DISTINCT
              ccn                                                      -- 会社コード
            , budget_group                                             -- 予算単位コード
            , zone_cd                                                  -- ゾーンコード
          FROM 
            ( SELECT
                  a116d_1.ccn                                          -- 会社コード
                , a116d_1.budget_group                                 -- 予算単位コード
                , a116d_1.zone_cd                                      -- ゾーンコード
                , a116d_1.effbeg_date                                  -- 有効開始日
                , MAX( a116d_1.effbeg_date )                           -- 有効開始日（システム日付の直近日）
                  OVER ( PARTITION BY   a116d_1.ccn
                                      , a116d_1.budget_group
                                      , a116d_1.zone_cd
                       ) AS max_date
             FROM 
               c_a116d  a116d_1    -- <ゾーン予算単位紐付マスタ>
               INNER JOIN
                 c_x113d  x113d_1    -- <予算単位>
               ON    x113d_1.ccn          = a116d_1.ccn                -- 会社コード
                 AND x113d_1.budget_group = a116d_1.budget_group       -- 予算単位コード
                 AND x113d_1.mas_loc      = a116d_1.mas_loc            -- マスタロケーション
             WHERE
                   a116d_1.ccn          = x_ccn                        -- 会社コード
               AND a116d_1.budget_group = x_budget_group               -- 予算単位コード
               AND a116d_1.effbeg_date <= SYSDATE                      -- 有効開始日
            ) a116d_work
          WHERE
                a116d_work.effbeg_date  = max_date                     -- 有効開始日
            AND a116d_work.zone_cd NOT IN ( SELECT 
                                              x107d_1.code_key2        -- コードキー２（出庫対象外ゾーン）
                                            FROM
                                              c_x107d  x107d_1    -- <汎用マスタ>
                                            WHERE
                                                  x107d_1.ccn       = x_ccn                  -- 会社コード
                                              AND x107d_1.mas_loc   = c_mas_loc_all        -- マスタロケーション
                                              AND x107d_1.code_key1 = c_zone_not_subject   -- コードキー1
                                          )
        ) zone_a
        ON
              zone_a.ccn          = data_key.ccn                       -- 会社コード
          AND zone_a.budget_group = data_key.budget_group              -- 予算単位コード
      INNER JOIN
        c_a114d  a114d_a           -- <ゾーンマスタ>
        ON
              a114d_a.ccn     = data_key.ccn                           -- 会社コード
          AND a114d_a.zone_cd = zone_a.zone_cd                         -- ゾーンコード
      LEFT OUTER JOIN
        c_e212d  e212d_a           -- <棚卸在庫（前月）>
        ON    e212d_a.ccn          = data_key.ccn                      -- 会社コード
          AND e212d_a.budget_group = data_key.budget_group             -- 予算単位コード
          AND e212d_a.item         = data_key.item                     -- 品目
          AND e212d_a.revision     = data_key.revision                 -- 版数
          AND e212d_a.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')   -- 棚卸年月（処理対象年月 - １ヶ月）
          AND e212d_a.dec_flg      = c_inv_st_true                     -- 承認ステータス
      LEFT OUTER JOIN
        c_e212d  e212d_b           -- <棚卸在庫（当月）>
        ON    e212d_b.ccn          = data_key.ccn                      -- 会社コード
          AND e212d_b.budget_group = data_key.budget_group             -- 予算単位コード
          AND e212d_b.item         = data_key.item                     -- 品目
          AND e212d_b.revision     = data_key.revision                 -- 版数
          AND e212d_b.inv_ym       = x_ym                              -- 棚卸年月（処理対象年月）
      INNER JOIN
        mas_loc  m_loc             -- <マスタロケーション>
        ON
              m_loc.ccn     = x113d_a.ccn                              -- 会社コード
          AND m_loc.mas_loc = x113d_a.mas_loc                          -- マスタロケーション
      INNER JOIN
        item_ccn  item_c           -- <品目マスタ>
        ON
              item_c.ccn      = data_key.ccn                           -- 会社コード
          AND item_c.item     = data_key.item                          -- 品目
          AND item_c.revision = data_key.revision                      -- 版数
      INNER JOIN  
        item  itm                  -- <品目カタログ>
        ON
              itm.item     = data_key.item                             -- 品目
          AND itm.revision = data_key.revision                         -- 版数
      LEFT OUTER JOIN
        function  func             -- <工程マスタ>
        ON
              func.ccn       = data_key.ccn                            -- 会社コード
          AND func.function_ = data_key.function_                      -- 工程コード
      LEFT OUTER JOIN
        c_a120d  a120d_a           -- <区分明細マスタ/工程グループ取得>
        ON
              a120d_a.ccn        = data_key.ccn                        -- 会社コード
          AND a120d_a.div_no     = c_div_no_fnc_seq                    -- 区分コード(工程順序)
          AND a120d_a.div_dtl_no = data_key.function_                  -- 区分明細コード(工程コード)
      LEFT OUTER JOIN
        c_a120d  a120d_b           -- <区分明細マスタ/工程グループ名取得>
        ON
              a120d_b.ccn        = data_key.ccn                        -- 会社コード
          AND a120d_b.div_no     = c_div_no_fnc_group                  -- 区分コード(工程グループ)
          AND a120d_b.div_dtl_no = a120d_a.free_alpha1                 -- 区分明細コード(工程グループ)
    GROUP BY
        data_key.ccn                                                   -- 会社コード
      , data_key.budget_group                                          -- 予算単位コード
      , data_key.item                                                  -- 品目
      , data_key.revision                                              -- 版数
      , data_key.car                                                   -- 車種コード
      , CASE WHEN NVL(  data_key.function_,c_glovia_null_string ) = c_glovia_null_string
          THEN  x113d_a.budget_group_name
          ELSE  CASE WHEN LENGTHB( x113d_a.budget_group_name ) > 36
                  THEN  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
                          THEN  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
                                || '　' ||
                                SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
                          ELSE  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
                                || '　' ||
                                a120d_b.div_dtl_no_name
                        END
                  ELSE  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
                          THEN  x113d_a.budget_group_name
                                || '　' ||
                                SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
                          ELSE  x113d_a.budget_group_name
                                || '　' ||
                                a120d_b.div_dtl_no_name
                        END
                END
        END                                                            -- 予算単位名
      , x113d_a.mas_loc                                                -- マスタロケーション
      , m_loc.mloc_desc                                                -- 工場名（マスタロケーションの名称）
      , zone_a.zone_cd                                                 -- ゾーンコード
      , SUBSTR( a105d_a.user_alpha1 , 1, 4)                            -- 品目のゾーンコード
      , a114d_a.zone_name                                              -- ゾーン名
      , itm.description                                                -- 品名
      , NVL( e205d_a.popular_name, c_glovia_null_string )              -- 通称
      , item_c.buy_um                                                  -- 購買単位
      , NVL( e212d_a.inv_qty, 0)                                       -- 前月在庫
      , NVL( e205d_a.good_prod_qty, 0 )                                -- 良品生産数
      , NVL( c206d_a.acceptance_qty, 0 )                               -- 引受数(ロケ移動の入庫)
      , NVL( e227d_a.quality_loss_qty, 0)                              -- 不良ロス数（材料_品質確認ロス）
      , NVL( e227d_a.function_loss_qty, 0 )                            -- 不良ロス数（材料_工程ロス）
      , NVL( e227d_a.defect_loss_qty, 0 )                              -- 不良ロス数（材料_不良ロス）
      , NVL( c206d_a.trans_issue_qty, 0 )                              -- 仕掛品の振替
      , NVL( c206d_a.calcel_trans_qty, 0 )                             -- 仕掛品の振替取消数
      , NVL( c206d_a.move_issue_qty, 0 )                               -- 仕掛品の移動
      , NVL( c206d_b.move_issue_qty_in, 0 )                            -- 仕掛品の移動入庫数
      , NVL( c206d_a.make_out_qty, 0 )                                 -- 完成入庫の出庫数(仕掛完成取消数)
      , NVL( c206d_a.consumption_del_qty, 0 )                          -- 材料消費取消数
      , NVL( e205d_a.delivery_qty, 0 )                                 -- 引渡し数
      , NVL( e221d_a.consumption_qty, 0 )                              -- 消費数
      , NVL( e212d_b.horyu_qty, 0 )                                    -- 保留在庫数
      , NVL( e212d_b.ryohin_qty, 0 )                                   -- 良品在庫数
      , func.user_alpha1                                               -- 工程コード表示順
    ORDER BY
        SUBSTR( a105d_a.user_alpha1 , 1, 4) ASC                        -- 品目のゾーンコード
      , data_key.car           ASC                                     -- 車種コード
      , func.user_alpha1       ASC                                     -- 工程コード表示順
      , data_key.item          ASC                                     -- 品目
      , data_key.revision      ASC                                     -- 版数
  ;
  /* 2015-07-21  FW)YONEYAMA  add-end       V1.012 */
  
  -- 仕掛品の収支データを検索するカーソル
  CURSOR cur_balance_data(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                      -- 会社コード
      , data_key.budget_group                                                             -- 予算単位コード
      , data_key.item                                                                     -- 品目
      , data_key.revision                                                                 -- 版数
      /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
      --, data_key.cus_buy_loc                                                              -- 顧客品目番号
      --, data_key.cus_rev                                                                  -- 顧客品目版数
      --, data_key.car                                                                      -- 車種コード
      --, data_key.bind_qty                                                                 -- 拘束数
      /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
      /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
      --, CASE WHEN NVL(  data_key.function_,c_glovia_null_string ) = c_glovia_null_string
      --    THEN  x113d_a.budget_group_name
      --    ELSE  CASE WHEN LENGTHB( x113d_a.budget_group_name ) > 36
      --            THEN  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
      --                    THEN  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
      --                          || '　' ||
      --                          SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
      --                    ELSE  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
      --                          || '　' ||
      --                          a120d_b.div_dtl_no_name
      --                  END
      --            ELSE  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
      --                    THEN  x113d_a.budget_group_name
      --                          || '　' ||
      --                          SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
      --                    ELSE  x113d_a.budget_group_name
      --                          || '　' ||
      --                          a120d_b.div_dtl_no_name
      --                  END
      --          END
      --  END                                               
      , x113d_a.budget_group_name                         AS budget_group_name            -- 予算単位名
      /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
      , x113d_a.mas_loc                                                                   -- マスタロケーション
      , m_loc.mloc_desc                                                                   -- 工場名（マスタロケーションの名称）
      , zone_a.zone_cd                                                                    -- ゾーンコード
      , SUBSTR( a105d_a.user_alpha1 , 1, 4)               AS item_zone_cd                 -- 品目のゾーンコード
      , a114d_a.zone_name                                                                 -- ゾーン名
      , itm.description                                                                   -- 品名
      /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
      --, data_key.popular_name
      , NVL( e205d_a.popular_name ,c_glovia_null_string ) AS popular_name                 -- 通称
      /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
      , item_c.buy_um                                                                     -- 購買単位
      , NVL( e212d_a.inv_qty, 0)                          AS lastmon_stock_qty            -- 前月在庫
      /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
      --, data_key.good_prod_qty
      , NVL( e205d_a.good_prod_qty, 0 )                   AS good_prod_qty                -- 良品生産数
      /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
      , NVL( c206d_a.acceptance_qty, 0 )                  AS acceptance_qty               -- 引受数(ロケ移動の入庫)
      , NVL( e206d_a.quality_loss_qty, 0 )                AS make_quality_loss_qty        -- 不良ロス数（仕掛品_工程抜取ロス）
      , NVL( e227d_a.quality_loss_qty, 0)                 AS mate_quality_loss_qty        -- 不良ロス数（材料_品質確認ロス）
      , NVL( e206d_a.function_loss_qty, 0 )               AS make_function_loss_qty       -- 不良ロス数（仕掛品_工程ロス）
      , NVL( e227d_a.function_loss_qty, 0 )               AS mate_function_loss_qty       -- 不良ロス数（材料_工程ロス）
      , NVL( e206d_a.defect_loss_qty, 0 )                 AS make_defect_loss_qty         -- 不良ロス数（仕掛品_不良ロス）
      , NVL( e227d_a.defect_loss_qty, 0 )                 AS mate_defect_loss_qty         -- 不良ロス数（材料_不良ロス）
      , NVL( c206d_a.trans_issue_qty, 0 )                 AS trans_issue_qty              -- 仕掛品の振替
      , NVL( c206d_a.calcel_trans_qty, 0 )                AS calcel_trans_qty             -- 仕掛品の振替取消数
      , NVL( c206d_a.move_issue_qty, 0 )                  AS move_issue_qty               -- 仕掛品の移動
      , NVL( c206d_b.move_issue_qty_in, 0 )               AS move_issue_qty_in            -- 仕掛品の移動入庫数
      , NVL( c206d_a.make_out_qty, 0 )                    AS make_out_qty                 -- 完成入庫の出庫数(仕掛完成取消数)
      , NVL( c206d_a.consumption_del_qty, 0 )             AS consumption_del_qty          -- 材料消費取消数
      /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
      --, data_key.delivery_qty
      , NVL( e205d_a.delivery_qty , 0 )                   AS delivery_qty                 -- 引渡し数
      /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
      , NVL( e221d_a.consumption_qty, 0 )                 AS consumption_qty              -- 消費数
      , NVL( e212d_b.horyu_qty, 0 )                       AS horyu_qty                    -- 保留在庫数
      , NVL( e212d_b.ryohin_qty, 0 )                      AS ryohin_qty                   -- 良品在庫数
      /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
      --, RANK()
      --  OVER ( PARTITION BY
      --             data_key.item                            -- 品目
      --           , data_key.revision                        -- 版数
      --         ORDER BY
      --             data_key.cus_buy_loc ASC                 -- 顧客品目番号
      --           , data_key.cus_rev     ASC                 -- 顧客品目版数
      --           , data_key.car         ASC                 -- 車種コード
      --           , data_key.bind_qty    ASC                 -- 拘束数
      --       )                                            AS item_number                  -- 品目ごとの並び順
      --, func.user_alpha1                                                                  -- 工程コード表示順
      /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
    FROM
      ( SELECT DISTINCT
            key.ccn                                                                       -- 会社コード
          , key.budget_group                                                              -- 予算単位コード
          , key.item                                                                      -- 品目
          , key.revision                                                                  -- 版数
          /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
          --, key.popular_name                                                              -- 通称
          --, key.good_prod_qty                                                             -- 良品生産数
          --, key.delivery_qty                                                              -- 引渡し数
          --, key.cus_buy_loc                                                               -- 顧客品目番号
          --, key.cus_rev                                                                   -- 顧客品目版数
          --, key.car                                                                       -- 車種コード
          --, key.bind_qty                                                                  -- 拘束数
          --, key.function_                                                                 -- 工程コード
          /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
        FROM
          ( SELECT DISTINCT
                e205d_h.ccn                                            -- 会社コード
              , e205d_h.budget_group                                   -- 予算単位コード
              , e205d_h.item                                           -- 品目
              , e205d_h.revision                                       -- 版数
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, MIN( NVL( e205d_h.type_memo, c_glovia_null_string) )  AS popular_name     -- 通称
              --, SUM( NVL( e205d_h.good_qty, 0 ) )                     AS good_prod_qty    -- 良品生産数
              --, SUM( NVL( e205d_h.delivery_qty, 0) )                  AS delivery_qty     -- 引渡し数
              --, e205d_h.cus_buy_loc                                    -- 顧客品目番号
              --, e205d_h.cus_rev                                        -- 顧客品目版数
              --/* 2015-06-29  FW)YONEYAMA  update-start  V1.011 */
              ----, CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
              ----    THEN  CASE WHEN NVL( e205d_h.user_alpha1, c_glovia_null_string) = c_glovia_null_string
              ----            THEN  c_glovia_null_string
              ----            ELSE  e205d_h.car
              ----          END
              ----    ELSE  e205d_h.car
              ----  END                                  AS car
              --, CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
              --    THEN  c_glovia_null_string
              --    ELSE  e205d_h.car
              --  END                                  AS car           -- 車種コード
              --/* 2015-06-29  FW)YONEYAMA  update-end    V1.011 */
              --, CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
              --    THEN  0
              --    ELSE  e205d_h.bind_qty
              --  END AS bind_qty                                       -- 拘束数
              --, e205d_h.user_alpha1                  AS function_     -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_e205d  e205d_h    -- <生産実績>
              INNER JOIN
                item_ccn  item_c_h1      -- <品目マスタ>
                ON
                      item_c_h1.ccn      = e205d_h.ccn                -- 会社コード
                  AND item_c_h1.item     = e205d_h.item               -- 品目
                  AND item_c_h1.revision = e205d_h.revision           -- 版数
              INNER JOIN
                c_a105d  a105d_h1       -- <外付品目マスタ>
                ON
                      a105d_h1.ccn       = item_c_h1.ccn              -- 会社コード
                  AND a105d_h1.item      = item_c_h1.item             -- 品目
                  AND a105d_h1.revision  = item_c_h1.revision         -- 版数
              
              WHERE
                    e205d_h.ccn                           = x_ccn               -- 会社コード
                AND e205d_h.budget_group                  = x_budget_group      -- 予算単位コード
                AND TO_CHAR( e205d_h.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
                AND item_c_h1.make = c_flg_y                                    -- 内作
                AND SUBSTR( a105d_h1.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                    FROM  c_a120d
                                                                   WHERE  ccn    = x_ccn     -- 会社コード
                                                                     AND  div_no = c_div_no1 -- 区分コード
                                                                )
            /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
            --GROUP BY
            --    e205d_h.ccn                                           -- 会社コード
            --  , e205d_h.budget_group                                  -- 予算単位コード
            --  , e205d_h.item                                          -- 品目
            --  , e205d_h.revision                                      -- 版数
            --  , e205d_h.cus_buy_loc                                   -- 顧客品目番号
            --  , e205d_h.cus_rev                                       -- 顧客品目版数
            --  /* 2015-06-29  FW)YONEYAMA  update-start  V1.011 */
            --  --, CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
            --  --    THEN  CASE WHEN NVL( e205d_h.user_alpha1, c_glovia_null_string) = c_glovia_null_string
            --  --            THEN  c_glovia_null_string
            --  --            ELSE  e205d_h.car
            --  --          END
            --  --    ELSE  e205d_h.car
            --  --  END
            --  , CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
            --      THEN  c_glovia_null_string
            --      ELSE  e205d_h.car
            --    END                                                   -- 車種コード
            --  /* 2015-06-29  FW)YONEYAMA  update-end    V1.011 */
            --  , CASE WHEN e205d_h.cus_buy_loc = c_glovia_null_string
            --      THEN  0
            --      ELSE  e205d_h.bind_qty
            --    END                                                   -- 拘束数
            --  , e205d_h.user_alpha1
            /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            
            UNION ALL
            
            SELECT
                e221d_h.ccn                                           -- 会社コード
              , e221d_h.budget_group                                  -- 予算単位コード
              , e221d_h.comp_item       AS item                       -- 品目（構成品目）
              , e221d_h.comp_revision   AS revision                   -- 版数（構成版数）
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              --, c_glovia_null_string    AS cus_rev                    -- 顧客品目版数
              --, c_glovia_null_string    AS car                        -- 車種コード
              --, 0                       AS bind_qty                   -- 拘束数
              --, c_glovia_null_string    AS popular_name               -- 通称
              --, 0                       AS good_prod_qty              -- 良品生産数
              --, 0                       AS delivery_qty               -- 引渡し数
              --, c_glovia_null_string    AS function_                  -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_e221d  e221d_h    -- <生産実績材料>
              INNER JOIN
                item_ccn  item_c_h2     -- <品目マスタ>
                ON
                      item_c_h2.ccn      = e221d_h.ccn                -- 会社コード
                  AND item_c_h2.item     = e221d_h.comp_item          -- 品目
                  AND item_c_h2.revision = e221d_h.comp_revision      -- 版数
              INNER JOIN
                c_a105d  a105d_h2       -- <外付品目マスタ>
                ON
                      a105d_h2.ccn       = item_c_h2.ccn              -- 会社コード
                  AND a105d_h2.item      = item_c_h2.item             -- 品目
                  AND a105d_h2.revision  = item_c_h2.revision         -- 版数
            WHERE
                  e221d_h.ccn                            = x_ccn                -- 会社コード
              AND e221d_h.budget_group                   = x_budget_group       -- 予算単位コード
              AND TO_CHAR( e221d_h.prod_date, 'YYYYMM')  = x_ym                 -- 処理対象年月
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --AND NOT EXISTS                      -- 生産実績のレコードは除く
              --    ( SELECT * 
              --        FROM c_e205d
              --       WHERE ccn          = e221d_h.ccn                 -- 会社コード
              --         AND budget_group = e221d_h.budget_group        -- 予算単位コード
              --         AND item         = e221d_h.comp_item           -- 品目
              --         AND revision     = e221d_h.comp_revision       -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
              --   )
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
              AND item_c_h2.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h2.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d 
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                e212d_h.ccn                                           -- 会社コード
              , e212d_h.budget_group                                  -- 予算単位コード
              , e212d_h.item                                          -- 品目
              , e212d_h.revision                                      -- 版数
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              --, c_glovia_null_string    AS cus_rev                    -- 顧客品目版数
              --, c_glovia_null_string    AS car                        -- 車種コード
              --, 0                       AS bind_qty                   -- 拘束数
              --, c_glovia_null_string    AS popular_name               -- 通称
              --, 0                       AS good_prod_qty              -- 良品生産数
              --, 0                       AS delivery_qty               -- 引渡し数
              --, c_glovia_null_string    AS function_                  -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_e212d  e212d_h    -- <棚卸在庫（前月）>
              INNER JOIN
                item_ccn  item_c_h3     -- <品目マスタ>
                ON
                      item_c_h3.ccn      = e212d_h.ccn                -- 会社コード
                  AND item_c_h3.item     = e212d_h.item               -- 品目
                  AND item_c_h3.revision = e212d_h.revision           -- 版数
              INNER JOIN
                c_a105d  a105d_h3       -- <外付品目マスタ>
                ON
                      a105d_h3.ccn       = item_c_h3.ccn              -- 会社コード
                  AND a105d_h3.item      = item_c_h3.item             -- 品目
                  AND a105d_h3.revision  = item_c_h3.revision         -- 版数
            WHERE
                  e212d_h.ccn          = x_ccn                        -- 会社コード
              AND e212d_h.budget_group = x_budget_group               -- 予算単位コード
              AND e212d_h.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
              AND e212d_h.dec_flg      = c_inv_st_true                -- 承認ステータス
              AND e212d_h.inv_qty NOT IN ( 0 )                        -- 前月棚卸在庫が0以外のもの
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --AND NOT EXISTS                      -- 生産実績のレコードは除く
              --    ( SELECT * 
              --        FROM c_e205d
              --       WHERE ccn          = e212d_h.ccn                 -- 会社コード
              --         AND budget_group = e212d_h.budget_group        -- 予算単位コード
              --         AND item         = e212d_h.item                -- 品目
              --         AND revision     = e212d_h.revision            -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
              --   )
              --AND NOT EXISTS                      -- 生産実績材料のレコードは除く
              --    ( SELECT * 
              --        FROM c_e221d
              --       WHERE ccn           = e212d_h.ccn                -- 会社コード
              --         AND budget_group  = e212d_h.budget_group       -- 予算単位コード
              --         AND comp_item     = e212d_h.item               -- 品目
              --         AND comp_revision = e212d_h.revision           -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
              --    )
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
              AND item_c_h3.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h3.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            /* 2015-03-25  FW)YONEYAMA  add-start     V1.010 */
            SELECT DISTINCT
                e212d_h2.ccn                                          -- 会社コード
              , e212d_h2.budget_group                                 -- 予算単位コード
              , e212d_h2.item                                         -- 品目
              , e212d_h2.revision                                     -- 版数
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              --, c_glovia_null_string    AS cus_rev                    -- 顧客品目版数
              --, c_glovia_null_string    AS car                        -- 車種コード
              --, 0                       AS bind_qty                   -- 拘束数
              --, c_glovia_null_string    AS popular_name               -- 通称
              --, 0                       AS good_prod_qty              -- 良品生産数
              --, 0                       AS delivery_qty               -- 引渡し数
              --, c_glovia_null_string    AS function_                  -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_e212d  e212d_h2   -- <棚卸在庫（当月）>
              INNER JOIN
                item_ccn  item_c_h6     -- <品目マスタ>
                ON
                      item_c_h6.ccn      = e212d_h2.ccn               -- 会社コード
                  AND item_c_h6.item     = e212d_h2.item              -- 品目
                  AND item_c_h6.revision = e212d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h6       -- <外付品目マスタ>
                ON
                      a105d_h6.ccn       = item_c_h6.ccn              -- 会社コード
                  AND a105d_h6.item      = item_c_h6.item             -- 品目
                  AND a105d_h6.revision  = item_c_h6.revision         -- 版数
            WHERE
                  e212d_h2.ccn          = x_ccn                       -- 会社コード
              AND e212d_h2.budget_group = x_budget_group              -- 予算単位コード
              AND e212d_h2.inv_ym       = x_ym                        -- 棚卸年月（処理対象年月）
              AND e212d_h2.inv_qty NOT IN ( 0 )                       -- 棚卸在庫が0以外のもの
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --AND NOT EXISTS                      -- 生産実績のレコードは除く
              --    ( SELECT * 
              --        FROM c_e205d
              --       WHERE ccn          = e212d_h2.ccn                -- 会社コード
              --         AND budget_group = e212d_h2.budget_group       -- 予算単位コード
              --         AND item         = e212d_h2.item               -- 品目
              --         AND revision     = e212d_h2.revision           -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
              --   )
              --AND NOT EXISTS                      -- 生産実績材料のレコードは除く
              --    ( SELECT * 
              --        FROM c_e221d
              --       WHERE ccn           = e212d_h2.ccn               -- 会社コード
              --         AND budget_group  = e212d_h2.budget_group      -- 予算単位コード
              --         AND comp_item     = e212d_h2.item              -- 品目
              --         AND comp_revision = e212d_h2.revision          -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = x_ym       -- 生産日の年月
              --    )
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
              AND item_c_h6.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h6.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            /* 2015-03-25  FW)YONEYAMA  add-end       V1.010 */
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h1.ccn                                          -- 会社コード
              , c206d_h1.budget_group                                 -- 予算単位コード
              , c206d_h1.item                                         -- 品目
              , c206d_h1.revision                                     -- 版数
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, c_glovia_null_string    AS cus_buy_loc                -- 顧客品目番号
              --, c_glovia_null_string    AS cus_rev                    -- 顧客品目版数
              --, c_glovia_null_string    AS car                        -- 車種コード
              --, 0                       AS bind_qty                   -- 拘束数
              --, c_glovia_null_string    AS popular_name               -- 通称
              --, 0                       AS good_prod_qty              -- 良品生産数
              --, 0                       AS delivery_qty               -- 引渡し数
              --, c_glovia_null_string    AS function_                  -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_c206d  c206d_h1    -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h4     -- <品目マスタ>
                ON
                      item_c_h4.ccn      = c206d_h1.ccn               -- 会社コード
                  AND item_c_h4.item     = c206d_h1.item              -- 品目
                  AND item_c_h4.revision = c206d_h1.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h4       -- <外付品目マスタ>
                ON
                      a105d_h4.ccn       = item_c_h4.ccn              -- 会社コード
                  AND a105d_h4.item      = item_c_h4.item             -- 品目
                  AND a105d_h4.revision  = item_c_h4.revision         -- 版数
            WHERE
                  c206d_h1.ccn                              = x_ccn             -- 会社コード
              AND c206d_h1.budget_group                     = x_budget_group    -- 予算単位コード
              AND TO_CHAR( c206d_h1.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              AND c206d_h1.reason NOT IN ( c_reason_stock_in, c_reason_stock_out )   -- 理由が棚卸調整のレコードは除く
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --AND NOT EXISTS                      -- 生産実績のレコードは除く
              --    ( SELECT * 
              --        FROM c_e205d
              --       WHERE ccn          = c206d_h1.ccn                -- 会社コード
              --         AND budget_group = c206d_h1.budget_group       -- 予算単位コード
              --         AND item         = c206d_h1.item               -- 品目
              --         AND revision     = c206d_h1.revision           -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = TO_CHAR( c206d_h1.posting_date, 'YYYYMM')     -- 生産日の年月
              --   )
              --AND NOT EXISTS                      -- 生産実績材料のレコードは除く
              --    ( SELECT * 
              --        FROM c_e221d
              --       WHERE ccn           = c206d_h1.ccn               -- 会社コード
              --         AND budget_group  = c206d_h1.budget_group      -- 予算単位コード
              --         AND comp_item     = c206d_h1.item              -- 品目
              --         AND comp_revision = c206d_h1.revision          -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = TO_CHAR( c206d_h1.posting_date, 'YYYYMM')     -- 生産日の年月
              --    )
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
              AND item_c_h4.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h4.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
            
            UNION ALL
            
            SELECT DISTINCT
                c206d_h2.xfer_ccn          AS ccn                     -- 相手先会社コード
              , c206d_h2.xfer_budget_group AS budget_group            -- 相手先予算単位コード
              , c206d_h2.item                                         -- 品目
              , c206d_h2.revision                                     -- 版数
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --, c_glovia_null_string       AS cus_buy_loc             -- 顧客品目番号
              --, c_glovia_null_string       AS cus_rev                 -- 顧客品目版数
              --, c_glovia_null_string       AS car                     -- 車種コード
              --, 0                          AS bind_qty                -- 拘束数
              --, c_glovia_null_string       AS popular_name            -- 通称
              --, 0                          AS good_prod_qty           -- 良品生産数
              --, 0                          AS delivery_qty            -- 引渡し数
              --, c_glovia_null_string       AS function_               -- 工程コード
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
            FROM
              c_c206d  c206d_h2     -- <peve入庫出庫履歴>
              INNER JOIN
                item_ccn  item_c_h5     -- <品目マスタ>
                ON
                      item_c_h5.ccn      = c206d_h2.xfer_ccn          -- 会社コード
                  AND item_c_h5.item     = c206d_h2.item              -- 品目
                  AND item_c_h5.revision = c206d_h2.revision          -- 版数
              INNER JOIN
                c_a105d  a105d_h5       -- <外付品目マスタ>
                ON
                      a105d_h5.ccn       = item_c_h5.ccn              -- 会社コード
                  AND a105d_h5.item      = item_c_h5.item             -- 品目
                  AND a105d_h5.revision  = item_c_h5.revision         -- 版数
            WHERE
                  c206d_h2.xfer_ccn                         = x_ccn             -- 会社コード
              AND c206d_h2.xfer_budget_group                = x_budget_group    -- 相手先予算単位コード
              AND TO_CHAR( c206d_h2.posting_date, 'YYYYMM') = x_ym              -- 入出庫日付の年月
              /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
              --AND NOT EXISTS                      -- 生産実績のレコードは除く
              --    ( SELECT * 
              --        FROM c_e205d
              --       WHERE ccn          = c206d_h2.xfer_ccn           -- 会社コード
              --         AND budget_group = c206d_h2.xfer_budget_group  -- 予算単位コード
              --         AND item         = c206d_h2.item               -- 品目
              --         AND revision     = c206d_h2.revision           -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = TO_CHAR( c206d_h2.posting_date, 'YYYYMM')     -- 生産日の年月
              --   )
              --AND NOT EXISTS                      -- 生産実績材料のレコードは除く
              --    ( SELECT * 
              --        FROM c_e221d
              --       WHERE ccn           = c206d_h2.xfer_ccn          -- 会社コード
              --         AND budget_group  = c206d_h2.xfer_budget_group -- 予算単位コード
              --         AND comp_item     = c206d_h2.item              -- 品目
              --         AND comp_revision = c206d_h2.revision          -- 版数
              --         AND TO_CHAR( prod_date, 'YYYYMM') = TO_CHAR( c206d_h2.posting_date, 'YYYYMM')     -- 生産日の年月
              --    )
              /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
              AND item_c_h5.make = c_flg_y                            -- 内作
              AND SUBSTR( a105d_h5.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                  FROM  c_a120d
                                                                 WHERE  ccn    = x_ccn         -- 会社コード
                                                                   AND  div_no = c_div_no1     -- 区分コード
                                                              )
          ) key
     ) data_key
     /* 2015-07-21  FW)YONEYAMA  add-start     V1.012 */
     LEFT OUTER JOIN
       ( SELECT 
             e205d_1.ccn                                             -- 会社コード
           , e205d_1.budget_group                                    -- 予算単位コード
           , e205d_1.item                                            -- 品目
           , e205d_1.revision                                        -- 版数
           , MIN( NVL( e205d_1.type_memo, c_glovia_null_string) )  AS popular_name     -- 通称
           , SUM( NVL( e205d_1.good_qty, 0 ) )                     AS good_prod_qty    -- 良品生産数
           , SUM( NVL( e205d_1.delivery_qty, 0) )                  AS delivery_qty     -- 引渡し数
         FROM
           c_e205d  e205d_1    -- <生産実績>
         WHERE
               e205d_1.ccn                           = x_ccn               -- 会社コード
           AND e205d_1.budget_group                  = x_budget_group      -- 予算単位コード
           AND TO_CHAR( e205d_1.prod_date, 'YYYYMM') = x_ym                -- 処理対象年月
         GROUP BY
             e205d_1.ccn                                             -- 会社コード
           , e205d_1.budget_group                                    -- 予算単位コード
           , e205d_1.item                                            -- 品目
           , e205d_1.revision                                        -- 版数
       ) e205d_a
       ON
              e205d_a.ccn          = data_key.ccn                    -- 会社コード
          AND e205d_a.budget_group = data_key.budget_group           -- 予算単位コード
          AND e205d_a.item         = data_key.item                   -- 品目
          AND e205d_a.revision     = data_key.revision               -- 版数
     /* 2015-07-21  FW)YONEYAMA  add-end       V1.012 */
     LEFT OUTER JOIN
       ( SELECT
             e221d_1.ccn                                             -- 会社コード
           , e221d_1.budget_group                                    -- 予算単位コード
           , e221d_1.comp_item                                       -- 品目（構成品目）
           , e221d_1.comp_revision                                   -- 版数（構成版数）
           , SUM( e221d_1.consumption_qty) AS consumption_qty        -- 消費数
          FROM
            c_e221d  e221d_1    -- <生産実績材料 / 消費数>
          WHERE
                e221d_1.ccn                           = x_ccn              -- 会社コード
            AND e221d_1.budget_group                  = x_budget_group     -- 予算単位コード
            AND TO_CHAR( e221d_1.prod_date, 'YYYYMM') = x_ym               -- 生産日の年月
          GROUP BY
              e221d_1.ccn                                             -- 会社コード
            , e221d_1.budget_group                                    -- 予算単位コード
            , e221d_1.comp_item                                       -- 品目（構成品目）
            , e221d_1.comp_revision                                   -- 版数（構成版数）
        ) e221d_a
        ON
              e221d_a.ccn           = data_key.ccn                    -- 会社コード
          AND e221d_a.budget_group  = data_key.budget_group           -- 予算単位コード
          AND e221d_a.comp_item     = data_key.item                   -- 品目
          AND e221d_a.comp_revision = data_key.revision               -- 版数
     LEFT OUTER JOIN
       ( SELECT
             e206d_1.ccn                                              -- 会社コード
           , e206d_1.budget_group                                     -- 予算単位コード
           , e206d_1.item                                             -- 品目
           , e206d_1.revision                                         -- 版数
            /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
           --, e206d_1.cus_buy_loc                                      -- 顧客品目番号
           --, e206d_1.cus_rev                                          -- 顧客品目版数
           --/* 2015-06-29  FW)YONEYAMA  update-start  V1.011 */
           ----, e206d_1.car
           --, CASE WHEN SUBSTR( a105d_a.user_alpha1,1, 4) = 'E110'
           --    THEN  c_glovia_null_string
           --    ELSE  e206d_1.car
           --  END         AS CAR                                       -- 車種コード
           --/* 2015-06-29  FW)YONEYAMA  update-end    V1.011 */
           --, e206d_1.bind_qty                                         -- 拘束数
           /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
           , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_quo
                    THEN e206d_1.loss_defect_qty 
                    ELSE 0
                  END
                )        AS quality_loss_qty                          -- 不良ロス数（品質確認ロス）
           , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_fnc
                    THEN e206d_1.loss_defect_qty 
                    ELSE 0
                  END
                )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
           , SUM( CASE WHEN e206d_1.good_out_large_class = c_good_out_make_bad
                    THEN e206d_1.loss_defect_qty 
                    ELSE 0
                  END
                )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
         FROM
           c_e206d  e206d_1    -- <不良ロス実績 / 仕掛品>
           /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
           --/* 2015-06-29  FW)YONEYAMA  add-start  V1.011 */
           --INNER JOIN
           --  c_a105d  a105d_a           -- <外付品目マスタ>
           --  ON
           --        a105d_a.ccn      = e206d_1.ccn                    -- 会社コード
           --    AND a105d_a.item     = e206d_1.item                   -- 品目
           --    AND a105d_a.revision = e206d_1.revision               -- 版数
           --/* 2015-06-29  FW)YONEYAMA  add-end  V1.011 */
           /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
         WHERE
               e206d_1.ccn                           = x_ccn          -- 会社コード
           AND e206d_1.budget_group                  = x_budget_group -- 予算単位コード
           AND TO_CHAR( e206d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
           AND e206d_1.good_out_large_class IN (   c_good_out_make_quo
                                                 , c_good_out_make_fnc
                                                 , c_good_out_make_bad
                                               )                      -- 良品外区分(品質確認ロス・工程ロス・不良ロス)
         GROUP BY
             e206d_1.ccn                                              -- 会社コード
           , e206d_1.budget_group                                     -- 予算単位コード
           , e206d_1.item                                             -- 品目
           , e206d_1.revision                                         -- 版数
           /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
           --, e206d_1.cus_buy_loc                                      -- 顧客品目番号
           --, e206d_1.cus_rev                                          -- 顧客品目版数
           --/* 2015-06-29  FW)YONEYAMA  update-start  V1.011 */
           ----, e206d_1.car
           --, CASE WHEN SUBSTR( a105d_a.user_alpha1,1, 4) = 'E110'
           --    THEN  c_glovia_null_string
           --    ELSE  e206d_1.car
           --  END                                                      -- 車種コード
           --/* 2015-06-29  FW)YONEYAMA  update-end    V1.011 */
           --, e206d_1.bind_qty                                         -- 拘束数
           /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
       ) e206d_a
       ON
             e206d_a.ccn          = data_key.ccn                   -- 会社コード
         AND e206d_a.budget_group = data_key.budget_group          -- 予算単位コード
         AND e206d_a.item         = data_key.item                  -- 品目
         AND e206d_a.revision     = data_key.revision              -- 版数
         /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
         --AND e206d_a.cus_buy_loc  = CASE WHEN data_key.cus_buy_loc = c_glovia_null_string      -- 顧客品目番号
         --                             THEN c_glovia_null_string
         --                             ELSE data_key.cus_buy_loc
         --                           END
         --AND e206d_a.cus_rev      = CASE WHEN data_key.cus_buy_loc = c_glovia_null_string      -- 顧客品目版数
         --                             THEN c_glovia_null_string
         --                             ELSE data_key.cus_rev
         --                           END
         --/* 2015-06-29  FW)YONEYAMA  update-start  V1.011 */
         ----AND e206d_a.car          = CASE WHEN data_key.cus_buy_loc = c_glovia_null_string      -- 車種
         ----                             THEN  CASE WHEN data_key.function_ = c_glovia_null_string
         ----                                     -- 顧客品番なし かつ 工程コード設定あり：ECU
         ----                                     THEN c_glovia_null_string
         ----                                     ELSE data_key.car
         ----                                   END
         ----                             ELSE  data_key.car
         ----                           END
         --AND e206d_a.car          = CASE WHEN data_key.cus_buy_loc = c_glovia_null_string      -- 車種
         --                             THEN  c_glovia_null_string
         --                             ELSE  data_key.car
         --                           END
         --/* 2015-06-29  FW)YONEYAMA  update-end    V1.011 */
         --AND e206d_a.bind_qty     = CASE WHEN data_key.cus_buy_loc = c_glovia_null_string      -- 拘束数
         --                             THEN  0
         --                             ELSE  data_key.bind_qty
         --                           END
         /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
     LEFT OUTER JOIN 
       ( SELECT
             e227d_1.ccn                                              -- 会社コード
           , e227d_1.budget_group                                     -- 予算単位コード
           , e227d_1.comp_item                                        -- 構成品目
           , e227d_1.comp_revision                                    -- 構成版数
           , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_quo
                    THEN e227d_1.loss_defect_qty
                    ELSE 0
                  END
                )        AS quality_loss_qty                          -- 不良ロス数（工程抜取ロス）
           , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_fnc
                    THEN e227d_1.loss_defect_qty
                    ELSE 0
                  END
                )        AS function_loss_qty                         -- 不良ロス数（工程ロス）
           , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_bad
                    THEN e227d_1.loss_defect_qty
                    ELSE 0
                  END
                )        AS defect_loss_qty                           -- 不良ロス数（不良ロス）
         FROM
           c_e227d  e227d_1    -- <不良ロス実績材料 / 材料>
         WHERE
               e227d_1.ccn                           = x_ccn          -- 会社コード
           AND e227d_1.budget_group                  = x_budget_group -- 予算単位コード
           AND TO_CHAR( e227d_1.prod_date, 'YYYYMM') = x_ym           -- 生産日の年月
           AND e227d_1.good_out_large_class IN (   c_good_out_mate_quo
                                                 , c_good_out_mate_fnc
                                                 , c_good_out_mate_bad
                                               )                      -- 良品外区分(工程抜取ロス・工程ロス・不良ロス)
         GROUP BY
             e227d_1.ccn                                              -- 会社コード
           , e227d_1.budget_group                                     -- 予算単位コード
           , e227d_1.comp_item                                        -- 構成品目
           , e227d_1.comp_revision                                    -- 構成版数
       ) e227d_a
       ON
             e227d_a.ccn           = data_key.ccn                     -- 会社コード
         AND e227d_a.budget_group  = data_key.budget_group            -- 予算単位コード
         AND e227d_a.comp_item     = data_key.item                    -- 品目
         AND e227d_a.comp_revision = data_key.revision                -- 版数
     
     LEFT OUTER JOIN
       ( SELECT
             c206d_1.ccn                                              -- 会社コード
           , c206d_1.budget_group                                     -- 予算単位コード
           , c206d_1.item                                             -- 品目
           , c206d_1.revision                                         -- 版数
           , SUM( CASE WHEN c206d_1.reason = c_reason_loc_in
                    THEN c206d_1.buy_qty
                    ELSE 0
                  END
                )        AS acceptance_qty                            -- 引受数(ロケ移動の入庫)
           , SUM( CASE WHEN c206d_1.reason = c_reason_make_in_del
                    THEN c206d_1.buy_qty
                    ELSE 0
                  END
                )        AS make_out_qty                              -- 完成入庫の出庫数(仕掛完成取消数)
           , SUM( CASE WHEN c206d_1.reason = c_reason_consumption_del
                    THEN c206d_1.buy_qty
                    ELSE 0 
                  END
                )        AS consumption_del_qty                       -- 材料消費取消数
           , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_trans_issue
                    THEN c206d_1.buy_qty
                    ELSE 0
                  END
                )        AS trans_issue_qty                           -- 仕掛品の振替
           , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_cancel
                    THEN c206d_1.buy_qty
                    ELSE 0
                  END
                )        AS calcel_trans_qty                          -- 仕掛品の振替取消数
           , SUM( CASE WHEN SUBSTR( c206d_1.reason, 1, 2) = c_reason_move_issue
                    THEN c206d_1.buy_qty
                    ELSE 0
                  END
                )        AS move_issue_qty                            -- 仕掛品の移動
         FROM
           c_c206d  c206d_1       -- <peve入出庫履歴（予算単位基準での取得）>
         WHERE
               c206d_1.ccn                              = x_ccn            -- 会社コード
           AND c206d_1.budget_group                     = x_budget_group   -- 予算単位コード
           AND TO_CHAR( c206d_1.posting_date, 'YYYYMM') = x_ym             -- 入出庫日付
           AND ( c206d_1.reason  IN (   c_reason_loc_in               -- 理由（ロケ移動：入庫）
                                      , c_reason_make_in_del          -- 理由（仕掛完成取消）
                                      , c_reason_consumption_del      -- 理由（材料消費取消）
                                    )
                 OR
                 SUBSTR( c206d_1.reason, 1, 2) IN (   c_reason_trans_issue      -- 理由（仕掛品の振替）
                                                    , c_reason_cancel           -- 理由（仕掛品の振替取消）
                                                    , c_reason_move_issue       -- 理由（仕掛品の移動）
                                                  )
               )
         GROUP BY
             c206d_1.ccn                                              -- 会社コード
           , c206d_1.budget_group                                     -- 予算単位コード
           , c206d_1.item                                             -- 品目
           , c206d_1.revision                                         -- 版数
       ) c206d_a
       ON
             c206d_a.ccn          = data_key.ccn                      -- 会社コード
         AND c206d_a.budget_group = data_key.budget_group             -- 予算単位コード
         AND c206d_a.item         = data_key.item                     -- 品目
         AND c206d_a.revision     = data_key.revision                 -- 版数
     
     LEFT OUTER JOIN
       ( SELECT
             c206d_2.xfer_ccn                                         -- 相手先会社コード
           , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
           , c206d_2.item                                             -- 品目
           , c206d_2.revision                                         -- 版数
           , SUM( c206d_2.buy_qty) AS move_issue_qty_in               -- 仕掛品の移動入庫数
         FROM
           c_c206d  c206d_2       -- <peve入出庫履歴（相手先予算単位基準での取得）>
         WHERE
               c206d_2.xfer_ccn                         = x_ccn                 -- 会社コード
           AND c206d_2.xfer_budget_group                = x_budget_group        -- 予算単位コード
           AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym                  -- 入出庫日付
           AND SUBSTR( c206d_2.reason, 1, 2)            = c_reason_move_issue   -- 理由（仕掛品の移動）
         GROUP BY
             c206d_2.xfer_ccn                                         -- 相手先会社コード
           , c206d_2.xfer_budget_group                                -- 相手先予算単位コード
           , c206d_2.item                                             -- 品目
           , c206d_2.revision                                         -- 版数
       ) c206d_b
       ON
             c206d_b.xfer_ccn          = data_key.ccn                 -- 相手先会社コード
         AND c206d_b.xfer_budget_group = data_key.budget_group        -- 相手先予算単位コード
         AND c206d_b.item              = data_key.item                -- 品目
         AND c206d_b.revision          = data_key.revision            -- 版数
     INNER JOIN
       c_a105d  a105d_a           -- <外付品目マスタ>
       ON
             a105d_a.ccn      = data_key.ccn                          -- 会社コード
         AND a105d_a.item     = data_key.item                         -- 品目
         AND a105d_a.revision = data_key.revision                     -- 版数
     INNER JOIN
       c_x113d  x113d_a           -- <予算単位>
       ON
             x113d_a.ccn          = data_key.ccn                      -- 会社コード
         AND x113d_a.budget_group = data_key.budget_group             -- 予算単位コード
     INNER JOIN                   -- <ゾーンコードの取得>
       ( SELECT DISTINCT
             ccn                                                      -- 会社コード
           , budget_group                                             -- 予算単位コード
           , zone_cd                                                  -- ゾーンコード
         FROM 
           ( SELECT
                 a116d_1.ccn                                          -- 会社コード
               , a116d_1.budget_group                                 -- 予算単位コード
               , a116d_1.zone_cd                                      -- ゾーンコード
               , a116d_1.effbeg_date                                  -- 有効開始日
               , MAX( a116d_1.effbeg_date )                           -- 有効開始日（システム日付の直近日）
                 OVER ( PARTITION BY   a116d_1.ccn
                                     , a116d_1.budget_group
                                     , a116d_1.zone_cd
                      ) AS max_date
            FROM 
              c_a116d  a116d_1    -- <ゾーン予算単位紐付マスタ>
              INNER JOIN
                c_x113d  x113d_1    -- <予算単位>
              ON    x113d_1.ccn          = a116d_1.ccn                -- 会社コード
                AND x113d_1.budget_group = a116d_1.budget_group       -- 予算単位コード
                AND x113d_1.mas_loc      = a116d_1.mas_loc            -- マスタロケーション
            WHERE
                  a116d_1.ccn          = x_ccn                        -- 会社コード
              AND a116d_1.budget_group = x_budget_group               -- 予算単位コード
              AND a116d_1.effbeg_date <= SYSDATE                      -- 有効開始日
           ) a116d_work
         WHERE
               a116d_work.effbeg_date  = max_date                     -- 有効開始日
           AND a116d_work.zone_cd NOT IN ( SELECT 
                                             x107d_1.code_key2        -- コードキー２（出庫対象外ゾーン）
                                           FROM
                                             c_x107d  x107d_1    -- <汎用マスタ>
                                           WHERE
                                                 x107d_1.ccn       = x_ccn                  -- 会社コード
                                             AND x107d_1.mas_loc   = c_mas_loc_all        -- マスタロケーション
                                             AND x107d_1.code_key1 = c_zone_not_subject   -- コードキー1
                                         )
       ) zone_a
       ON
             zone_a.ccn          = data_key.ccn                       -- 会社コード
         AND zone_a.budget_group = data_key.budget_group              -- 予算単位コード
     INNER JOIN
       c_a114d  a114d_a           -- <ゾーンマスタ>
       ON
             a114d_a.ccn     = zone_a.ccn                             -- 会社コード
         AND a114d_a.zone_cd = zone_a.zone_cd                         -- ゾーンコード
     LEFT OUTER JOIN
       c_e212d  e212d_a           -- <棚卸在庫（前月）>
       ON    e212d_a.ccn          = data_key.ccn                      -- 会社コード
         AND e212d_a.budget_group = data_key.budget_group             -- 予算単位コード
         AND e212d_a.item         = data_key.item                     -- 品目
         AND e212d_a.revision     = data_key.revision                 -- 版数
         AND e212d_a.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')   -- 棚卸年月（処理対象年月 - １ヶ月）
         AND e212d_a.dec_flg      = c_inv_st_true                     -- 承認ステータス
     LEFT OUTER JOIN
       c_e212d  e212d_b           -- <棚卸在庫（当月）>
       ON    e212d_b.ccn          = data_key.ccn                      -- 会社コード
         AND e212d_b.budget_group = data_key.budget_group             -- 予算単位コード
         AND e212d_b.item         = data_key.item                     -- 品目
         AND e212d_b.revision     = data_key.revision                 -- 版数
         AND e212d_b.inv_ym       = x_ym                              -- 棚卸年月（処理対象年月）
     INNER JOIN
       mas_loc  m_loc             -- <マスタロケーション>
       ON
             m_loc.ccn     = x113d_a.ccn                              -- 会社コード
         AND m_loc.mas_loc = x113d_a.mas_loc                          -- マスタロケーション
     INNER JOIN
       item_ccn  item_c           -- <品目マスタ>
       ON
             item_c.ccn      = data_key.ccn                           -- 会社コード
         AND item_c.item     = data_key.item                          -- 品目
         AND item_c.revision = data_key.revision                      -- 版数
     INNER JOIN  
       item  itm                  -- <品目カタログ>
       ON
             itm.item     = data_key.item                             -- 品目
         AND itm.revision = data_key.revision                         -- 版数
     /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
     --LEFT OUTER JOIN
     --  function  func             -- <工程マスタ>
     --  ON
     --        func.ccn       = data_key.ccn                            -- 会社コード
     --    AND func.function_ = data_key.function_                      -- 工程コード
     --LEFT OUTER JOIN
     --  c_a120d  a120d_a           -- <区分明細マスタ/工程グループ取得>
     --  ON
     --        a120d_a.ccn        = data_key.ccn                        -- 会社コード
     --    AND a120d_a.div_no     = c_div_no_fnc_seq                    -- 区分コード(工程順序)
     --    AND a120d_a.div_dtl_no = data_key.function_                  -- 区分明細コード(工程コード)
     --LEFT OUTER JOIN
     --  c_a120d  a120d_b           -- <区分明細マスタ/工程グループ名取得>
     --  ON
     --        a120d_b.ccn        = data_key.ccn                        -- 会社コード
     --    AND a120d_b.div_no     = c_div_no_fnc_group                  -- 区分コード(工程グループ)
     --    AND a120d_b.div_dtl_no = a120d_a.free_alpha1                 -- 区分明細コード(工程グループ)
     /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
   /* 2015-07-21  FW)YONEYAMA  del-start     V1.012 */
   --GROUP BY
   --    data_key.ccn                                                   -- 会社コード
   --  , data_key.budget_group                                          -- 予算単位コード
   --  , data_key.item                                                  -- 品目
   --  , data_key.revision                                              -- 版数
   --  , data_key.cus_buy_loc                                                              -- 顧客品目番号
   --  , data_key.cus_rev                                                                  -- 顧客品目版数
   --  , data_key.car                                                                      -- 車種コード
   --  , data_key.bind_qty                                                                 -- 拘束数
   --  , CASE WHEN NVL(  data_key.function_,c_glovia_null_string ) = c_glovia_null_string
   --      THEN  x113d_a.budget_group_name
   --      ELSE  CASE WHEN LENGTHB( x113d_a.budget_group_name ) > 36
   --              THEN  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
   --                      THEN  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
   --                            || '　' ||
   --                            SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
   --                      ELSE  SUBSTRB( x113d_a.budget_group_name, 1, 36 )
   --                            || '　' ||
   --                            a120d_b.div_dtl_no_name
   --                    END
   --              ELSE  CASE WHEN LENGTHB( a120d_b.div_dtl_no_name ) > 12
   --                      THEN  x113d_a.budget_group_name
   --                            || '　' ||
   --                            SUBSTRB( a120d_b.div_dtl_no_name, 1, 12 )
   --                      ELSE  x113d_a.budget_group_name
   --                            || '　' ||
   --                            a120d_b.div_dtl_no_name
   --                    END
   --            END
   --    END                                                            -- 予算単位名
   --  , x113d_a.mas_loc                                                -- マスタロケーション
   --  , m_loc.mloc_desc                                                -- 工場名（マスタロケーションの名称）
   --  , zone_a.zone_cd                                                 -- ゾーンコード
   --  , SUBSTR( a105d_a.user_alpha1 , 1, 4)                            -- 品目のゾーンコード
   --  , a114d_a.zone_name                                              -- ゾーン名
   --  , itm.description                                                -- 品名
   --  , data_key.popular_name                                          -- 通称
   --  , item_c.buy_um                                                  -- 購買単位
   --  , NVL( e212d_a.inv_qty, 0 )                                      -- 前月在庫
   --  , data_key.good_prod_qty                                         -- 良品生産数
   --  , NVL( c206d_a.acceptance_qty, 0 )                               -- 引受数(ロケ移動の入庫)
   --  , NVL( e227d_a.quality_loss_qty, 0 )                             -- 不良ロス数（材料_品質確認ロス）
   --  , NVL( e227d_a.function_loss_qty, 0 )                            -- 不良ロス数（材料_工程ロス）
   --  , NVL( e227d_a.defect_loss_qty, 0 )                              -- 不良ロス数（材料_不良ロス）
   --  , NVL( c206d_a.trans_issue_qty, 0 )                              -- 仕掛品の振替
   --  , NVL( c206d_a.calcel_trans_qty, 0 )                             -- 仕掛品の振替取消数
   --  , NVL( c206d_a.move_issue_qty, 0 )                               -- 仕掛品の移動
   --  , NVL( c206d_b.move_issue_qty_in, 0 )                            -- 仕掛品の移動入庫数
   --  , NVL( c206d_a.make_out_qty, 0 )                                 -- 完成入庫の出庫数(仕掛完成取消数)
   --  , NVL( c206d_a.consumption_del_qty, 0 )                          -- 材料消費取消数
   --  , data_key.delivery_qty                                          -- 引渡し数
   --  , NVL( e221d_a.consumption_qty, 0 )                              -- 消費数
   --  , NVL( e212d_b.horyu_qty, 0 )                                    -- 保留在庫数
   --  , NVL( e212d_b.ryohin_qty, 0 )                                   -- 良品在庫数
   --  , func.user_alpha1                                               -- 工程コード表示順
   /* 2015-07-21  FW)YONEYAMA  del-end       V1.012 */
   ORDER BY
     /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
     --  data_key.budget_group  ASC
     --, SUBSTR( a105d_a.user_alpha1 , 1, 4) ASC
     --, zone_a.zone_cd         ASC
     --, func.user_alpha1       ASC
     --, data_key.item          ASC
     --, data_key.revision      ASC
     --, data_key.cus_buy_loc   ASC
     --, data_key.cus_rev       ASC
     --, data_key.car           ASC
     --, data_key.bind_qty      ASC
       SUBSTR( a105d_a.user_alpha1 , 1, 4) ASC                        -- 品目のゾーンコード
     , data_key.item          ASC                                     -- 品目
     , data_key.revision      ASC                                     -- 版数
     /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
   ;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn               IN  VARCHAR2
  ) RETURN VARCHAR2;
  
  -- 収支データ作成（仕掛品）処理呼び出し
  FUNCTION fn_make_balance_main(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- 収支データ作成（仕掛品）処理
  FUNCTION fn_make_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  /* 2015-07-21  FW)YONEYAMA  add-start     V1.012 */
  -- 予算単位コードから仕掛品収支表の登録処理を選択
  FUNCTION fn_balance_data_pattern(
      p_ccn            IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- Dゾーン(円筒)の理論在庫・仕掛品収支テーブル登録処理
  FUNCTION fn_add_theorystock_balance_pak(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- ECUの理論在庫・仕掛品収支テーブル登録処理
  FUNCTION fn_add_theorystock_balance_ecu(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  /* 2015-07-21  FW)YONEYAMA  add-end       V1.012 */
  
  -- 理論在庫・仕掛品収支テーブル登録処理
  FUNCTION fn_add_theorystock_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  -- 仕掛品収支ワークテーブル再作成処理
  PROCEDURE pr_add_make_balance_work(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 収支承認ステータス取得処理
  FUNCTION fn_get_approval_status(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN VARCHAR2;
  
  -- 仕掛品収支ワークテーブル登録処理
  PROCEDURE pr_add_e301d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */
  
  -- 理論在庫テーブル削除処理
  PROCEDURE pr_del_e215d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 仕掛品収支テーブル削除処理
  PROCEDURE pr_del_e216d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 仕掛品収支テーブル登録処理
  PROCEDURE pr_add_e216d(
    p_e216d            IN  c_e216d%ROWTYPE
  );
  
  -- 理論在庫テーブル登録処理
  PROCEDURE pr_add_e215d(
    p_e215d            IN  c_e215d%ROWTYPE
  );

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  -- 仕掛品収支・仕掛品収支ワークの比較処理
  PROCEDURE pr_check_make_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 仕掛品収支・仕掛品収支ワークの差異件数取得処理
  FUNCTION fn_get_difference_data_num(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- 収支月締承認テーブル更新処理
  PROCEDURE pr_update_e230d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 仕掛品収支ワークテーブル削除処理
  PROCEDURE pr_del_e301d;
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

  /* 2017-10-02  FJ)AGATA     add-start     V1.015 */
  -- 製造締後収支差分テーブル登録処理
  PROCEDURE pr_insert_e231d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  /* 2017-10-02  FJ)AGATA     add-end       V1.015 */

/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支テーブル（仕掛品）反映
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0507q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_e0507q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_e0507q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.014 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.014 */

  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || '] ';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】BUDGET_GROUP [' || p_budget_group || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn, p_execute_datetime, p_budget_group);

  IF v_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了ログを出力
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_e0507q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 処理対象年月を取得し、収支表データ作成処理を呼び出す。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                : IN  会社コード
    p_execute_datetime   : IN  バッチ起動年月日
    p_budget_group       : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_main(
    p_ccn               IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_bat_execute_ym      VARCHAR2(6);              -- バッチ起動年月日の年月
  v_execute_ym          VARCHAR2(6);              -- 処理対象年月
  v_budget_group        VARCHAR2(8);              -- 予算単位コード
  v_sime_ym             VARCHAR2(6);              -- 承認済みの最大締年月
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- peve業務日付を再取得(日報反映時に取得されない為)
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);

  -- バッチ起動年月日の年月を取得
  v_bat_execute_ym := SUBSTR( p_execute_datetime, 1, 6);

  -- 承認済みの最大締年月を取得
  v_sime_ym := fn_get_simeym( p_ccn);

  -- 処理対象年月を設定する
  IF v_sime_ym IS NULL THEN
    -- バッチ起動年月日の年月を処理対象年月に設定する
    v_execute_ym := v_bat_execute_ym;
  ELSE
    -- 承認済みの最大締年月の翌月を処理対象年月に設定する
    v_execute_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_sime_ym, 'YYYYMM'), 1), 'YYYYMM');
  END IF;

  -- バッチ処理開始日時の取得
  g_bat_start_datetime := SYSDATE;
  g_buffer := 'バッチ処理開始日：' || TRUNC( g_bat_start_datetime);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'バッチ処理開始時間：' || TO_CHAR( g_bat_start_datetime , 'HH24MISS');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 処理対象年月からバッチ起動年月日の年月まで処理を行う。
  WHILE ( v_execute_ym <= v_bat_execute_ym) LOOP
    
    g_buffer := '処理年月：' || v_execute_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 収支データ作成（仕掛品）処理呼び出し
    IF fn_make_balance_main( p_ccn, v_execute_ym, p_budget_group) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
        
    -- 処理対象年月の翌月を取得する
    v_execute_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_execute_ym, 'YYYYMM'), 1), 'YYYYMM');
    
  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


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

  -- 取得した年月の翌月を返す
  RETURN v_e214d_sime_ym;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_get_simeym;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支データ作成（仕掛品）処理呼び出し
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支データ作成（仕掛品）処理を実行する。
  名前   : fn_make_balance_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_make_balance_main(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_make_balance_main';

  IF p_budget_group IS NULL THEN
    
    -- 予算単位コードを検索
    FOR rec IN cur_budget_group (
      p_ccn
    )
    LOOP
      -- 処理結果ログ出力
      g_buffer := '処理対象年月：' || p_exe_ym;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '予算単位コード：' || rec.budget_group;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      
      -- 予算単位毎に収支データ作成（仕掛品）処理をする
      IF fn_make_balance( p_ccn, p_exe_ym, rec.budget_group ) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
    
    END LOOP;
    
  ELSE
    
    -- パラメタの予算単位を元に収支データ作成（仕掛品）処理する
    IF fn_make_balance( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
    
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_make_balance_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支データ作成（仕掛品）処理
  概要   : 理論在庫テーブル、仕掛品収支テーブルの削除処理・登録処理を実行する。
  名前   : fn_make_balance
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_make_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_make_balance';

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  -- 仕掛品収支ワークテーブル再作成処理
  pr_add_make_balance_work( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

  -- [理論在庫]を削除
  pr_del_e215d( p_ccn, p_exe_ym, p_budget_group);

  -- [仕掛品収支]を削除
  pr_del_e216d( p_ccn, p_exe_ym, p_budget_group);

  /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
  ---- 理論在庫・仕掛品収支テーブル登録処理
  --IF fn_add_theorystock_balance( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
  --  RETURN c_ret_code_error;
  --END IF;

  -- 予算単位コードから仕掛品収支表の登録処理を選択
  CASE  fn_balance_data_pattern( p_ccn, p_budget_group )
    WHEN 1 THEN
      -- Dゾーン(円筒)の理論在庫・仕掛品収支テーブル登録処理
      IF fn_add_theorystock_balance_pak( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
    WHEN 2 THEN
      -- ECUの理論在庫・仕掛品収支テーブル登録処理
      IF fn_add_theorystock_balance_ecu( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
    ELSE
      -- Dゾーン(円筒) / ECU以外の理論在庫・仕掛品収支テーブル登録処理
      IF fn_add_theorystock_balance( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
  END CASE ;
  /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
  -- 仕掛品収支・仕掛品収支ワークの比較処理
  pr_check_make_balance( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_make_balance;


/* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支ワークテーブル再作成処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支月締承認テーブルの承認ステータスが"2"(製造承認済)の場合は
           仕掛品収支テーブルのデータを仕掛品収支ワークテーブルに登録する。
  名前   : pr_add_make_balance_work
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_make_balance_work(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_make_balance_work';

  -- 収支月締承認の承認ステータスを取得
  g_balance_appr_st := fn_get_approval_status( p_ccn, p_exe_ym, p_budget_group );

  IF g_balance_appr_st = c_prod_appr_true THEN
    -- 製造承認済の場合のみ仕掛品収支ワークテーブル登録処理を実行
    pr_add_e301d( p_ccn, p_exe_ym, p_budget_group );
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_add_make_balance_work;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支承認ステータス取得処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支月締承認テーブルの承認ステータスを取得する。
  名前   : fn_get_approval_status
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_get_approval_status(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN VARCHAR2
IS
  v_appr_st                 CHAR(1);                              -- 承認ステータス
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_approval_status';

  -- 収支月締承認テーブルから承認ステータスを取得する
  BEGIN
    SELECT
      appr_st INTO v_appr_st
    FROM
      c_e230d     -- <収支月締承認>
    WHERE
          ccn          = p_ccn
      AND budget_group = p_budget_group
      AND sime_ym      = p_exe_ym
    ;
  EXCEPTION 
    WHEN NO_DATA_FOUND THEN
      v_appr_st := NULL;
  END;

  -- 処理結果ログ出力
  IF v_appr_st IS NULL THEN
    g_buffer := '収支月締承認レコードなし';
  ELSE
    g_buffer := '承認ステータス：' || v_appr_st;
  END IF;
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  RETURN v_appr_st;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '収支月締承認[C_E230D]の承認ステータス取得に失敗しました。';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '締年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_get_approval_status;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支ワークテーブル登録処理
  概要   : 仕掛品収支テーブルのデータを仕掛品収支ワークテーブルに登録する。
  名前   : pr_add_e301d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_e301d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e301d';

  -- [仕掛品収支ワーク]に追加
  INSERT INTO
    c_e301d
  SELECT
    *
  FROM
    c_e216d
  WHERE
        ccn          = p_ccn            -- 会社コード
   AND  ym           = p_exe_ym         -- 年月
   AND  budget_group = p_budget_group   -- 予算単位コード
  ;

  -- 処理結果ログ出力
  g_buffer := '仕掛品収支ワーク　追加件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [仕掛品収支ワーク]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0286, c_message_E0286);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e301d;
/* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 理論在庫テーブル削除処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           理論在庫テーブルを削除する。
  名前   : pr_del_e215d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_del_e215d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  )
IS
  v_del_count               NUMBER(10);                                           -- 削除件数
  v_save_active_proc        CHAR(30);                                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e215d';

  -- [理論在庫]を削除
  DELETE
  FROM c_e215d  e215d   
  WHERE e215d.ccn              = p_ccn                                           -- 会社コード
     AND e215d.budget_group    = p_budget_group                                  -- 予算単位コード
     AND e215d.stock_ym        = p_exe_ym                                        -- 在庫年月
     AND e215d.item IN ( SELECT
                           itm_ccn.item                                          -- 品目
                         FROM 
                           item_ccn  itm_ccn    -- <品目マスタ>
                           INNER JOIN
                             c_e215d  e215d
                           ON
                                 e215d.ccn        = itm_ccn.ccn                  -- 会社コード
                             AND e215d.item       = itm_ccn.item                 -- 品目
                             AND e215d.revision   = itm_ccn.revision             -- 版数
                         WHERE 
                           itm_ccn.make           = c_flg_y                      -- 内作
                       ) 
     AND e215d.revision IN ( SELECT
                               itm_ccn2.revision                                 -- 版数
                             FROM 
                               item_ccn  itm_ccn2
                             INNER JOIN
                               c_e215d  e215d
                               ON
                                   e215d.ccn      = itm_ccn2.ccn                 -- 会社コード
                               AND e215d.item     = itm_ccn2.item                -- 品目
                               AND e215d.revision = itm_ccn2.revision            -- 版数
                             WHERE
                               itm_ccn2.make      = c_flg_y                      -- 内作
                           )
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '理論在庫　削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [理論在庫]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0237, c_message_E0237);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_e215d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支テーブル削除処理
  概要   : 会社コード、処理対象年月、予算単位コードを元に
           仕掛品収支テーブルを削除する。
  名前   : pr_del_e216d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_del_e216d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_del_count               NUMBER(10);                                 -- 削除件数
  v_save_active_proc        CHAR(30);                                   -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e216d';
  
  -- [仕掛品収支]を削除
  DELETE
    FROM c_e216d
   WHERE ccn                = p_ccn                                     -- 会社コード
     AND ym                 = p_exe_ym                                  -- 年月
     AND budget_group       = p_budget_group                            -- 振替元予算単位コード
     AND function_          = c_glovia_null_string                      -- 工程コード
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '仕掛品収支　削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [仕掛品収支]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0239, c_message_E0239);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_e216d;


/* 2015-07-21  FW)YONEYAMA  add-start     V1.012 */
/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕掛品収支表の作成パターンの検索処理
  概要   : 予算単位コードからゾーン予算単位紐付マスタのゾーンコードを参照し、
           仕掛品収支表の登録パターンのコードを返す
           1・・・「Dゾーン、円筒ゾーン」
           2・・・「ECUゾーン」
           3・・・「Dゾーン、円筒ゾーン」「ECUゾーン」以外
  名前   : fn_balance_data_pattern
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_balance_data_pattern(
    p_ccn            IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
  v_pattern_code            NUMBER(1);                            -- 仕掛品収支表の登録パターンを返すコード
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_balance_data_pattern';

  SELECT
    CASE WHEN pack_zone.code_key2 IS NOT NULL
      THEN  1      -- パック(円筒)の仕掛品収支表を作成するコード
      ELSE  CASE WHEN ecu_zone.code_key2 IS NOT NULL
        THEN  2    -- ECUの仕掛品収支表を作成するコード
        ELSE  3    -- パック(円筒)・ECU以外の仕掛品収支表を作成するコード
      END
    END  INTO v_pattern_code
  FROM
    ( SELECT DISTINCT
          ccn                                                      -- 会社コード
        , budget_group                                             -- 予算単位コード
        , zone_cd                                                  -- ゾーンコード
      FROM 
        ( SELECT
              a116d_1.ccn                                          -- 会社コード
            , a116d_1.budget_group                                 -- 予算単位コード
            , a116d_1.zone_cd                                      -- ゾーンコード
            , a116d_1.effbeg_date                                  -- 有効開始日
            , MAX( a116d_1.effbeg_date )                           -- 有効開始日（システム日付の直近日）
              OVER ( PARTITION BY   a116d_1.ccn
                                  , a116d_1.budget_group
                                  , a116d_1.zone_cd
                   ) AS max_date
         FROM 
           c_a116d  a116d_1    -- <ゾーン予算単位紐付マスタ>
         WHERE
               a116d_1.ccn          = p_ccn                        -- 会社コード
           AND a116d_1.budget_group = p_budget_group               -- 予算単位コード
           AND a116d_1.effbeg_date <= SYSDATE                      -- 有効開始日
        ) a116d_work
      WHERE
            a116d_work.effbeg_date  = max_date                     -- 有効開始日
        AND a116d_work.zone_cd NOT IN ( SELECT 
                                          code_key2                -- コードキー２（出庫対象外ゾーン）
                                        FROM
                                          c_x107d                  -- <汎用マスタ>
                                        WHERE
                                              ccn       = p_ccn                  -- 会社コード
                                          AND mas_loc   = c_mas_loc_all          -- マスタロケーション
                                          AND code_key1 = c_zone_not_subject     -- コードキー1
                                      )
    ) zone
    LEFT OUTER JOIN
      ( SELECT 
          x107d_1.code_key2        -- コードキー２（ゾーンコード）
        FROM
          c_x107d  x107d_1    -- <汎用マスタ>
        WHERE
              x107d_1.ccn        = p_ccn                    -- 会社コード
          AND x107d_1.mas_loc    = c_mas_loc_all            -- マスタロケーション
          AND x107d_1.code_key1 IN ( c_codekey1_zone_d, c_codekey1_zone_cylinder  )     -- コードキー1(Dゾーン、円筒ゾーン)
      ) pack_zone
      ON
        pack_zone.code_key2 = zone.zone_cd
    LEFT OUTER JOIN
      ( SELECT 
          x107d_2.code_key2        -- コードキー２（ゾーンコード）
        FROM
          c_x107d  x107d_2    -- <汎用マスタ>
        WHERE
              x107d_2.ccn        = p_ccn                    -- 会社コード
          AND x107d_2.mas_loc    = c_mas_loc_all            -- マスタロケーション
          AND x107d_2.code_key1 IN ( c_codekey1_zone_ecu )  -- コードキー1(ECUゾーン)
      ) ecu_zone
      ON
        ecu_zone.code_key2 = zone.zone_cd
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  -- 仕掛品収支表の作成パターンのコードを返す
  RETURN v_pattern_code;

EXCEPTION

  WHEN OTHERS THEN
    -- 仕掛品収支表の作成パターンの検索処理エラー
    g_buffer := '予算単位コードから仕掛品収支表の作成パターンの検索に失敗しました。';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕掛品収支表の登録パターン：' || v_pattern_code;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END fn_balance_data_pattern;


/*******************************************************************************
  タイプ : ファンクション
  機能   : パック(円筒)の理論在庫・仕掛品収支テーブル登録処理
  概要   : パック(円筒)の仕掛品収支テーブル、理論在庫テーブルの登録処理を実行する。
  名前   : fn_add_theorystock_balance_pak
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_add_theorystock_balance_pak(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_e215d                   c_e215d%ROWTYPE;                      -- 理論在庫テーブルレコード
  v_e216d                   c_e216d%ROWTYPE;                      -- 仕掛品収支テーブルレコード
  v_ins_count               NUMBER(10) := 0;                      -- レコード追加件数
  v_ret_code                NUMBER(3);                            -- 処理結果の戻り値
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_theorystock_balance_pak';

  -- 処理対象データを検索
  FOR rec IN cur_balance_data_pack (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count := v_ins_count + 1;
    
    -- 仕掛品収支テーブルのレコード編集
    v_e216d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e216d.ym                    := p_exe_ym;                                     -- 年月
    v_e216d.budget_group          := rec.budget_group ;                            -- 予算単位コード
    v_e216d.function_             := c_glovia_null_string;                         -- 工程コード
    v_e216d.item                  := rec.item;                                     -- 品目
    v_e216d.revision              := rec.revision;                                 -- 版数
    v_e216d.cus_buy_loc           := rec.cus_buy_loc;                              -- 顧客品目番号
    v_e216d.cus_rev               := rec.cus_rev;                                  -- 顧客品目版数
    v_e216d.car                   := rec.car;                                      -- 車種コード
    v_e216d.bind_qty              := rec.bind_qty;                                 -- 拘束数
    
    IF rec.cus_buy_loc <> c_glovia_null_string THEN
      -- 顧客品目番号 = 品目、顧客品目版数 = 版数の場合：ＰＥＶＥ品番　それ以外：顧客品目番号
      IF v_e216d.item = rec.cus_buy_loc AND v_e216d.revision = rec.cus_rev THEN
        v_e216d.item_description    := rec.description;                              -- 品名（品目マスタの品名）
      ELSE
        IF rec.cus_rev = c_glovia_null_string THEN
          v_e216d.item_description  := rec.cus_buy_loc;                              -- 品名（顧客品目番号）
        ELSE
          v_e216d.item_description  := rec.cus_buy_loc || '-' || rec.cus_rev;        -- 品名（顧客品目番号 + '-' + 顧客品目版数）
        END IF;
      END IF;
    ELSE
      v_e216d.item_description      := rec.description;                              -- 品名（品目マスタの品名）
    END IF;
    
    IF EXTRACT( MONTH FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) < 4 THEN               -- 年度
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) - 1);
    ELSE
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))));
    END IF;
    
    v_e216d.budget_group_name     := rec.budget_group_name;                        -- 予算単位名
    v_e216d.mas_loc               := rec.mas_loc;                                  -- マスタロケーション
    v_e216d.mas_loc_description   := rec.mloc_desc;                                -- 工場名
    v_e216d.zone_cd               := rec.zone_cd;                                  -- ゾーンコード
    v_e216d.zone_name             := rec.zone_name;                                -- ゾーン名
    v_e216d.popular_name          := rec.popular_name;                             -- 通称
    v_e216d.buy_um                := rec.buy_um;                                   -- 購買単位
    v_e216d.good_prod_qty         := rec.good_prod_qty;                            -- 良品生産数
    v_e216d.delivery_qty          := rec.delivery_qty;                             -- 引渡し数
    
    IF rec.item_number = c_rank1 THEN
      -- 同じ品目の先頭
      v_e216d.lastmon_stock_qty   := rec.lastmon_stock_qty;                        -- 前月在庫数
      
      v_e216d.acceptance_qty      := rec.acceptance_qty;                           -- 引受数
      v_e216d.quality_loss_qty    :=   rec.make_quality_loss_qty
                                     + rec.mate_quality_loss_qty;                  -- 品質確認ロス数(仕掛品 + 材料)
      v_e216d.function_loss_qty   :=   rec.make_function_loss_qty
                                     + rec.mate_function_loss_qty;                 -- 工程ロス数(仕掛品 + 材料)
      v_e216d.defect_qty          :=   rec.make_defect_loss_qty
                                     + rec.mate_defect_loss_qty;                   -- 不良ロス数(仕掛品 + 材料)
      v_e216d.trans_issue_qty     :=   rec.trans_issue_qty
                                     - rec.calcel_trans_qty;                       -- 振替出庫数（仕掛品の振替数 - 振替取消数）
      v_e216d.move_issue_qty      :=   rec.move_issue_qty
                                     - rec.move_issue_qty_in;                      -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
      v_e216d.consumption         :=   rec.consumption_qty
                                     - rec.consumption_del_qty
                                     + rec.make_out_qty;                           -- 消費(消費 - 材料消費取消数 + 仕掛完成取消数)
      v_e216d.reserve_stock_qty   := rec.horyu_qty;                                -- 保留在庫数
      v_e216d.good_stock_qty      := rec.ryohin_qty;                               -- 良品在庫数
      
    ELSE
      -- 同じ品目の2番目以降
      v_e216d.lastmon_stock_qty   := c_glovia_default_number;                      -- 前月在庫数
      v_e216d.acceptance_qty      := c_glovia_default_number;                      -- 引受数
      v_e216d.quality_loss_qty    := rec.make_quality_loss_qty;                    -- 品質確認ロス数(仕掛品) /* 仕掛品の不良は顧客品目番号毎に集計できる*/
      v_e216d.function_loss_qty   := rec.make_function_loss_qty;                   -- 工程ロス数(仕掛品)
      v_e216d.defect_qty          := rec.make_defect_loss_qty;                     -- 不良ロス数(仕掛品)
      v_e216d.trans_issue_qty     := c_glovia_default_number;                      -- 振替出庫数（仕掛品の振替数 - 振替取消数）
      v_e216d.move_issue_qty      := c_glovia_default_number;                      -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
      v_e216d.consumption         := c_glovia_default_number;                      -- 消費
      v_e216d.reserve_stock_qty   := c_glovia_default_number;                      -- 保留在庫数
      v_e216d.good_stock_qty      := c_glovia_default_number;                      -- 良品在庫数
      
    END IF;
    
    v_e216d.total_prod_qty        :=   rec.good_prod_qty                           -- 総生産数
                                     + rec.make_quality_loss_qty                   -- 計算式：良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
                                     + rec.make_function_loss_qty
                                     + rec.make_defect_loss_qty;
    
    v_e216d.theory_stock_qty      :=   v_e216d.lastmon_stock_qty                   -- 理論在庫数
                                     + v_e216d.total_prod_qty                      -- 計算式：前月在庫数 + 総生産数 + 引受数 －
                                     + v_e216d.acceptance_qty                      -- （引渡し数 + 消費＋振替出庫数＋移動出庫数）－
                                     - (   v_e216d.delivery_qty                    -- （品質確認ロス数 + 工程ロス数 + 不良数）
                                         + v_e216d.consumption
                                         + v_e216d.trans_issue_qty
                                         + v_e216d.move_issue_qty
                                       )
                                     - (   v_e216d.quality_loss_qty
                                         + v_e216d.function_loss_qty
                                         + v_e216d.defect_qty
                                       );
    
    v_e216d.disp_order            := v_ins_count;                                  -- 表示順
    v_e216d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e216d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e216d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e216d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e216d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e216d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e216d.user_date             := TRUNC( g_bat_start_datetime);                 -- ユーザ日付(バッチ処理開始日付)
    v_e216d.user_time             := TO_CHAR( g_bat_start_datetime , 'HH24MISS');  -- ユーザ時間(バッチ処理開始時刻)
    v_e216d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e216d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e216d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e216d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e216d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e216d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e216d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e216d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 仕掛品収支テーブル登録処理
    pr_add_e216d( v_e216d);
    
    -- 理論在庫テーブルのレコード編集
    v_e215d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e215d.budget_group          := rec.budget_group;                             -- 予算単位コード
    v_e215d.stock_ym              := p_exe_ym;                                     -- 在庫年月
    v_e215d.item                  := rec.item;                                     -- 品目
    v_e215d.revision              := rec.revision;                                 -- 版数
    v_e215d.qty                   := v_e216d.theory_stock_qty;                     -- 在庫数（仕掛品収支で計算した理論在庫数）
    v_e215d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e215d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e215d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e215d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e215d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e215d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e215d.user_date             := NULL;                                         -- ユーザ日付
    v_e215d.user_time             := c_glovia_null_string;                         -- ユーザ時間
    v_e215d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e215d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e215d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e215d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e215d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e215d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e215d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e215d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 理論在庫テーブル登録処理
    pr_add_e215d( v_e215d);
    
  END LOOP;

  g_buffer := '仕掛品収支テーブル　追加件数(Dゾーン・円筒)：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫テーブル　追加件数(Dゾーン・円筒)：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_add_theorystock_balance_pak;


/*******************************************************************************
  タイプ : ファンクション
  機能   : ECUの理論在庫・仕掛品収支テーブル登録処理
  概要   : ECUの仕掛品収支テーブル、理論在庫テーブルの登録処理を実行する。
  名前   : fn_add_theorystock_balance_ecu
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_add_theorystock_balance_ecu(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_e215d                   c_e215d%ROWTYPE;                      -- 理論在庫テーブルレコード
  v_e216d                   c_e216d%ROWTYPE;                      -- 仕掛品収支テーブルレコード
  v_ins_count               NUMBER(10) := 0;                      -- レコード追加件数
  v_ret_code                NUMBER(3);                            -- 処理結果の戻り値
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_theorystock_balance_ecu';

  -- 処理対象データを検索
  FOR rec IN cur_balance_data_ecu (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count := v_ins_count + 1;
    
    -- 仕掛品収支テーブルのレコード編集
    v_e216d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e216d.ym                    := p_exe_ym;                                     -- 年月
    v_e216d.budget_group          := rec.budget_group ;                            -- 予算単位コード
    v_e216d.function_             := c_glovia_null_string;                         -- 工程コード
    v_e216d.item                  := rec.item;                                     -- 品目
    v_e216d.revision              := rec.revision;                                 -- 版数
    v_e216d.cus_buy_loc           := c_glovia_null_string;                         -- 顧客品目番号
    v_e216d.cus_rev               := c_glovia_null_string;                         -- 顧客品目版数
    v_e216d.car                   := rec.car;                                      -- 車種コード
    v_e216d.bind_qty              := 0;                                            -- 拘束数
    v_e216d.item_description      := rec.description;                              -- 品名（品目マスタの品名）
    
    IF EXTRACT( MONTH FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) < 4 THEN               -- 年度
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) - 1);
    ELSE
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))));
    END IF;
    
    v_e216d.budget_group_name     := rec.budget_group_name;                        -- 予算単位名
    v_e216d.mas_loc               := rec.mas_loc;                                  -- マスタロケーション
    v_e216d.mas_loc_description   := rec.mloc_desc;                                -- 工場名
    v_e216d.zone_cd               := rec.zone_cd;                                  -- ゾーンコード
    v_e216d.zone_name             := rec.zone_name;                                -- ゾーン名
    v_e216d.popular_name          := rec.popular_name;                             -- 通称
    v_e216d.buy_um                := rec.buy_um;                                   -- 購買単位
    v_e216d.good_prod_qty         := rec.good_prod_qty;                            -- 良品生産数
    v_e216d.delivery_qty          := rec.delivery_qty;                             -- 引渡し数
    
    IF rec.item_number = c_rank1 THEN
      -- 同じ品目の先頭
      v_e216d.lastmon_stock_qty   := rec.lastmon_stock_qty;                        -- 前月在庫数
      
      v_e216d.acceptance_qty      := rec.acceptance_qty;                           -- 引受数
      v_e216d.quality_loss_qty    :=   rec.make_quality_loss_qty
                                     + rec.mate_quality_loss_qty;                  -- 品質確認ロス数(仕掛品 + 材料)
      v_e216d.function_loss_qty   :=   rec.make_function_loss_qty
                                     + rec.mate_function_loss_qty;                 -- 工程ロス数(仕掛品 + 材料)
      v_e216d.defect_qty          :=   rec.make_defect_loss_qty
                                     + rec.mate_defect_loss_qty;                   -- 不良ロス数(仕掛品 + 材料)
      v_e216d.trans_issue_qty     :=   rec.trans_issue_qty
                                     - rec.calcel_trans_qty;                       -- 振替出庫数（仕掛品の振替数 - 振替取消数）
      v_e216d.move_issue_qty      :=   rec.move_issue_qty
                                     - rec.move_issue_qty_in;                      -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
      v_e216d.consumption         :=   rec.consumption_qty
                                     - rec.consumption_del_qty
                                     + rec.make_out_qty;                           -- 消費(消費 - 材料消費取消数 + 仕掛完成取消数)
      v_e216d.reserve_stock_qty   := rec.horyu_qty;                                -- 保留在庫数
      v_e216d.good_stock_qty      := rec.ryohin_qty;                               -- 良品在庫数
      
    ELSE
      -- 同じ品目の2番目以降
      v_e216d.lastmon_stock_qty   := c_glovia_default_number;                      -- 前月在庫数
      v_e216d.acceptance_qty      := c_glovia_default_number;                      -- 引受数
      v_e216d.quality_loss_qty    := rec.make_quality_loss_qty;                    -- 品質確認ロス数(仕掛品)  /* 仕掛品の不良は車種（機種）毎に集計できる*/
      v_e216d.function_loss_qty   := rec.make_function_loss_qty;                   -- 工程ロス数(仕掛品)
      v_e216d.defect_qty          := rec.make_defect_loss_qty;                     -- 不良ロス数(仕掛品)
      v_e216d.trans_issue_qty     := c_glovia_default_number;                      -- 振替出庫数（仕掛品の振替数 - 振替取消数）
      v_e216d.move_issue_qty      := c_glovia_default_number;                      -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
      v_e216d.consumption         := rec.consumption_qty;                          -- 消費(消費数のみ)
      v_e216d.reserve_stock_qty   := c_glovia_default_number;                      -- 保留在庫数
      v_e216d.good_stock_qty      := c_glovia_default_number;                      -- 良品在庫数
      
    END IF;
    
    v_e216d.total_prod_qty        :=   rec.good_prod_qty                           -- 総生産数
                                     + rec.make_quality_loss_qty                   -- 計算式：良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
                                     + rec.make_function_loss_qty
                                     + rec.make_defect_loss_qty;
    
    v_e216d.theory_stock_qty      :=   v_e216d.lastmon_stock_qty                   -- 理論在庫数
                                     + v_e216d.total_prod_qty                      -- 計算式：前月在庫数 + 総生産数 + 引受数 －
                                     + v_e216d.acceptance_qty                      -- （引渡し数 + 消費＋振替出庫数＋移動出庫数）－
                                     - (   v_e216d.delivery_qty                    -- （品質確認ロス数 + 工程ロス数 + 不良数）
                                         + v_e216d.consumption
                                         + v_e216d.trans_issue_qty
                                         + v_e216d.move_issue_qty
                                       )
                                     - (   v_e216d.quality_loss_qty
                                         + v_e216d.function_loss_qty
                                         + v_e216d.defect_qty
                                       );
    v_e216d.disp_order            := v_ins_count;                                  -- 表示順
    v_e216d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e216d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e216d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e216d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e216d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e216d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e216d.user_date             := TRUNC( g_bat_start_datetime);                 -- ユーザ日付(バッチ処理開始日付)
    v_e216d.user_time             := TO_CHAR( g_bat_start_datetime , 'HH24MISS');  -- ユーザ時間(バッチ処理開始時刻)
    v_e216d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e216d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e216d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e216d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e216d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e216d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e216d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e216d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 仕掛品収支テーブル登録処理
    pr_add_e216d( v_e216d);
    
    -- 理論在庫テーブルのレコード編集
    v_e215d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e215d.budget_group          := rec.budget_group;                             -- 予算単位コード
    v_e215d.stock_ym              := p_exe_ym;                                     -- 在庫年月
    v_e215d.item                  := rec.item;                                     -- 品目
    v_e215d.revision              := rec.revision;                                 -- 版数
    v_e215d.qty                   := v_e216d.theory_stock_qty;                     -- 在庫数（仕掛品収支で計算した理論在庫数）
    v_e215d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e215d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e215d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e215d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e215d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e215d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e215d.user_date             := NULL;                                         -- ユーザ日付
    v_e215d.user_time             := c_glovia_null_string;                         -- ユーザ時間
    v_e215d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e215d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e215d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e215d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e215d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e215d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e215d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e215d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 理論在庫テーブル登録処理
    pr_add_e215d( v_e215d);
    
  END LOOP;
  
  g_buffer := '仕掛品収支テーブル　追加件数(ECU)：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫テーブル　追加件数(ECU)：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_add_theorystock_balance_ecu;
/* 2015-07-21  FW)YONEYAMA  add-end       V1.012 */


/*******************************************************************************
  タイプ : ファンクション
  機能   : 理論在庫・仕掛品収支テーブル登録処理
  概要   : 仕掛品収支テーブル、理論在庫テーブルの登録処理を実行する。
  名前   : fn_add_theorystock_balance
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_add_theorystock_balance(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_e215d                   c_e215d%ROWTYPE;                      -- 理論在庫テーブルレコード
  v_e216d                   c_e216d%ROWTYPE;                      -- 仕掛品収支テーブルレコード
  v_ins_count               NUMBER(10) := 0;                      -- レコード追加件数
  v_ret_code                NUMBER(3);                            -- 処理結果の戻り値
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_theorystock_balance';

  -- 処理対象データを検索
  FOR rec IN cur_balance_data (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count := v_ins_count + 1;
    
    -- 仕掛品収支テーブルのレコード編集
    v_e216d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e216d.ym                    := p_exe_ym;                                     -- 年月
    v_e216d.budget_group          := rec.budget_group ;                            -- 予算単位コード
    v_e216d.function_             := c_glovia_null_string;                         -- 工程コード
    v_e216d.item                  := rec.item;                                     -- 品目
    v_e216d.revision              := rec.revision;                                 -- 版数
    /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
    --v_e216d.cus_buy_loc           := rec.cus_buy_loc;
    --v_e216d.cus_rev               := rec.cus_rev;
    --v_e216d.car                   := rec.car;
    --v_e216d.bind_qty              := rec.bind_qty;
    v_e216d.cus_buy_loc           := c_glovia_null_string;                         -- 顧客品目番号
    v_e216d.cus_rev               := c_glovia_null_string;                         -- 顧客品目版数
    v_e216d.car                   := c_glovia_null_string;                         -- 車種コード
    v_e216d.bind_qty              := 0;                                            -- 拘束数
    /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
    
    -- 生産実績の顧客品目番号が取得できた場合（Ｄゾーン）は設定内容を変更
    --IF rec.cus_buy_loc = c_glovia_null_string THEN
    --  v_e216d.item                := rec.item;                                     -- 品目
    --  v_e216d.revision            := rec.revision;                                 -- 版数
    --  v_e216d.item_description    := rec.description;                              -- 品名
    --ELSE
    --  v_e216d.item                := rec.cus_buy_loc;                              -- 品目（顧客品目番号）
    --  v_e216d.revision            := rec.cus_rev;                                  -- 版数（顧客品目版数）
    --  v_e216d.item_description    := rec.item;                                     -- 品名（品目）
    --END IF;
    
    /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
    --IF rec.cus_buy_loc <> c_glovia_null_string THEN
    --  -- 顧客品目番号 = 品目、顧客品目版数 = 版数の場合：ＰＥＶＥ品番　それ以外：Ｇ品番
    --  IF v_e216d.item = rec.cus_buy_loc AND v_e216d.revision = rec.cus_rev THEN
    --    v_e216d.item_description    := rec.description;                              -- 品名（品目マスタの品名）
    --  ELSE
    --    IF rec.cus_rev = c_glovia_null_string THEN
    --      v_e216d.item_description  := rec.cus_buy_loc;                              -- 品名（顧客品目番号）
    --    ELSE
    --      v_e216d.item_description  := rec.cus_buy_loc || '-' || rec.cus_rev;        -- 品名（顧客品目番号 + '-' + 顧客品目版数）
    --    END IF;
    --  END IF;
    --ELSE
    --  v_e216d.item_description      := rec.description;                              -- 品名（品目マスタの品名）
    --END IF;
    v_e216d.item_description      := rec.description; 
    /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
    
    IF EXTRACT( MONTH FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) < 4 THEN               -- 年度
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) - 1);
    ELSE
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))));
    END IF;
    
    v_e216d.budget_group_name     := rec.budget_group_name;                        -- 予算単位名
    v_e216d.mas_loc               := rec.mas_loc;                                  -- マスタロケーション
    v_e216d.mas_loc_description   := rec.mloc_desc;                                -- 工場名
    v_e216d.zone_cd               := rec.zone_cd;                                  -- ゾーンコード
    v_e216d.zone_name             := rec.zone_name;                                -- ゾーン名
    v_e216d.popular_name          := rec.popular_name;                             -- 通称
    v_e216d.buy_um                := rec.buy_um;                                   -- 購買単位
    v_e216d.good_prod_qty         := rec.good_prod_qty;                            -- 良品生産数
    v_e216d.quality_loss_qty      :=   rec.make_quality_loss_qty
                                     + rec.mate_quality_loss_qty;                  -- 品質確認ロス数(仕掛品 + 材料)
    v_e216d.function_loss_qty     :=   rec.make_function_loss_qty
                                     + rec.mate_function_loss_qty;                 -- 工程ロス数(仕掛品 + 材料)
    v_e216d.defect_qty            :=   rec.make_defect_loss_qty
                                     + rec.mate_defect_loss_qty;                   -- 不良ロス数(仕掛品 + 材料)
    v_e216d.delivery_qty          := rec.delivery_qty;                             -- 引渡し数
    
    /* 2015-07-21  FW)YONEYAMA  update-start  V1.012 */
    --IF rec.item_number = c_rank1 THEN
    --  -- 同じ品目の先頭
    --  v_e216d.lastmon_stock_qty   := rec.lastmon_stock_qty;
    --  
    --  v_e216d.acceptance_qty      := rec.acceptance_qty;
    --  v_e216d.trans_issue_qty     :=   rec.trans_issue_qty
    --                                 - rec.calcel_trans_qty;
    --  v_e216d.move_issue_qty      :=   rec.move_issue_qty
    --                                 - rec.move_issue_qty_in;
    --  v_e216d.consumption         :=   rec.consumption_qty
    --                                 - rec.consumption_del_qty
    --                                 + rec.make_out_qty;
    --  v_e216d.reserve_stock_qty   := rec.horyu_qty;
    --  v_e216d.good_stock_qty      := rec.ryohin_qty;
    --  
    --ELSE
    --  -- 同じ品目の2番目以降
    --  v_e216d.lastmon_stock_qty   := c_glovia_default_number;
    --  v_e216d.acceptance_qty      := c_glovia_default_number;
    --  v_e216d.trans_issue_qty     := c_glovia_default_number;
    --  v_e216d.move_issue_qty      := c_glovia_default_number;
    --  v_e216d.consumption         := rec.consumption_qty;
    --  v_e216d.reserve_stock_qty   := c_glovia_default_number;
    --  v_e216d.good_stock_qty      := c_glovia_default_number;
    --  
    --END IF;
    
    v_e216d.lastmon_stock_qty     := rec.lastmon_stock_qty;                        -- 前月在庫数
    v_e216d.acceptance_qty        := rec.acceptance_qty;                           -- 引受数
    v_e216d.trans_issue_qty       :=   rec.trans_issue_qty
                                     - rec.calcel_trans_qty;                       -- 振替出庫数（仕掛品の振替数 - 振替取消数）
    v_e216d.move_issue_qty        :=   rec.move_issue_qty
                                     - rec.move_issue_qty_in;                      -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
    v_e216d.consumption           :=   rec.consumption_qty
                                     - rec.consumption_del_qty
                                     + rec.make_out_qty;                           -- 消費(消費 - 材料消費取消数 + 仕掛完成取消数)
    v_e216d.reserve_stock_qty     := rec.horyu_qty;                                -- 保留在庫数
    v_e216d.good_stock_qty        := rec.ryohin_qty;                               -- 良品在庫数
    /* 2015-07-21  FW)YONEYAMA  update-end    V1.012 */
    
    /* 2015-03-10  FW)YONEYAMA  update-start  V1.009 */
    --IF rec.zone_cd <> rec.item_zone_cd THEN
    --  -- 予算単位のゾーンが品目のゾーンと異なる場合（自工程以外）
    --  --v_e216d.acceptance_qty      :=   rec.acceptance_qty
    --  --                               - rec.make_out_qty
    --  --                               + rec.consumption_in_qty;
    --  --v_e216d.acceptance_qty      :=   rec.acceptance_qty
    --  --                               - rec.make_out_qty;
    --  --v_e216d.acceptance_qty      :=   rec.acceptance_qty;                           -- 引受数
    --  
    --  IF rec.zone_issue_flg <> c_flg_y THEN
    --    -- 予算単位のゾーンが品目のゾーンと異なり、かつ出庫対象外の品目ではない場合
    --    /* 2014-11-17  FW)YONEYAMA  update-start V1.002 */
    --    IF rec.karikousoku_car = rec.car THEN
    --      -- Ｄゾーンで生産 ＆ 消費するスタック品目
    --      v_e216d.total_prod_qty    :=   rec.good_prod_qty                         -- 総生産数
    --                                   + rec.make_quality_loss_qty                 -- 計算式：良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
    --                                   + rec.make_function_loss_qty
    --                                   + rec.make_defect_loss_qty;
    --    ELSE
    --      -- 前工程の材料
    --      v_e216d.total_prod_qty    := c_glovia_default_number;                    -- 総生産数（前工程：未設定）
    --    END IF;
    --    /* 2014-11-17  FW)YONEYAMA  update-end  V1.002 */
    --  ELSE
    --    -- 出庫対象外の品目の場合
    --    --v_e216d.total_prod_qty    :=   rec.good_prod_qty
    --    --                             + rec.make_quality_loss_qty
    --    --                             + rec.make_function_loss_qty
    --    --                             + rec.make_defect_loss_qty;
    --    --                             + rec.quality_loss_qty
    --    --                             + rec.function_loss_qty
    --    --                             + rec.defect_loss_qty;
    --    v_e216d.total_prod_qty    :=   rec.good_prod_qty                           -- 総生産数
    --                                 + rec.make_quality_loss_qty                   -- 計算式：良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
    --                                 + rec.make_function_loss_qty
    --                                 + rec.make_defect_loss_qty;
    --  END IF;
    --
    --ELSE
    --  -- 予算単位のゾーンが品目のゾーンの場合（自工程）
    --  
    --  /* 2015-02-23  FW)YONEYAMA  del-start     V1.007 */
    --  --v_e216d.acceptance_qty      := c_glovia_default_number;                      -- 引受数
    --  /* 2015-02-23  FW)YONEYAMA  del-end       V1.007 */
    --  
    --  v_e216d.total_prod_qty      :=   rec.good_prod_qty                           -- 総生産数
    --                                 + rec.make_quality_loss_qty                   -- 計算式：  良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
    --                                 + rec.make_function_loss_qty                  --         + 材料_品質確認ロス数 + 材料_工程ロス数 + 材料_不良数
    --                                 + rec.make_defect_loss_qty
    --                                 + rec.mate_quality_loss_qty
    --                                 + rec.mate_function_loss_qty
    --                                 + rec.mate_defect_loss_qty;
    --  --                               + rec.quality_loss_qty                        -- 計算式：良品生産数 + 品質確認ロス数 + 工程ロス数 + 不良数
    --  --                               + rec.function_loss_qty
    --  --                               + rec.defect_loss_qty;
    --END IF;
    --
    ----v_e216d.quality_loss_qty      := rec.quality_loss_qty;                         -- 品質確認ロス数
    ----v_e216d.function_loss_qty     := rec.function_loss_qty;                        -- 工程ロス数
    ----v_e216d.defect_qty            := rec.defect_loss_qty;                          -- 不良ロス数
    ----v_e216d.quality_loss_qty      :=   rec.make_quality_loss_qty
    ----                                 + rec.mate_quality_loss_qty;                  -- 品質確認ロス数(仕掛品 + 材料)
    ----v_e216d.function_loss_qty     :=   rec.make_function_loss_qty
    ----                                 + rec.mate_function_loss_qty;                 -- 工程ロス数(仕掛品 + 材料)
    ----v_e216d.defect_qty            :=   rec.make_defect_loss_qty
    ----                                 + rec.mate_defect_loss_qty;                   -- 不良ロス数(仕掛品 + 材料)
    ----v_e216d.trans_issue_qty       := rec.trans_issue_qty - rec.calcel_trans_qty;   -- 振替出庫数（仕掛品の振替数 - 振替取消数）
    ----v_e216d.move_issue_qty        := rec.move_issue_qty - rec.cancel_move_qty;     -- 移動出庫数（仕掛品の移動数 - 振替取消数）
    ----v_e216d.move_issue_qty        := rec.move_issue_qty;                           -- 移動出庫数（仕掛品の移動数）
    ----v_e216d.move_issue_qty        := rec.move_issue_qty - rec.move_issue_qty_in;   -- 移動出庫数（仕掛品の移動出庫数 - 仕掛品の移動入庫数）
    ----v_e216d.consumption           := rec.consumption_qty;
    
    v_e216d.total_prod_qty        :=   rec.good_prod_qty                           -- 総生産数
                                     + rec.make_quality_loss_qty                   -- 計算式：良品生産数 + 仕掛品_品質確認ロス数 + 仕掛品_工程ロス数 + 仕掛品_不良数
                                     + rec.make_function_loss_qty
                                     + rec.make_defect_loss_qty;
    /* 2015-03-10  FW)YONEYAMA  update-end    V1.009 */
    
    v_e216d.theory_stock_qty      :=   v_e216d.lastmon_stock_qty                   -- 理論在庫数
                                     + v_e216d.total_prod_qty                      -- 計算式：前月在庫数 + 総生産数 + 引受数 －
                                     + v_e216d.acceptance_qty                      -- （引渡し数 + 消費＋振替出庫数＋移動出庫数）－
                                     - (   v_e216d.delivery_qty                    -- （品質確認ロス数 + 工程ロス数 + 不良数）
                                         + v_e216d.consumption
                                         + v_e216d.trans_issue_qty
                                         + v_e216d.move_issue_qty
                                       )
                                     - (   v_e216d.quality_loss_qty
                                         + v_e216d.function_loss_qty
                                         + v_e216d.defect_qty
                                       );
    v_e216d.disp_order            := v_ins_count;                                  -- 表示順
    v_e216d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e216d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e216d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e216d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e216d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e216d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e216d.user_date             := TRUNC( g_bat_start_datetime);                 -- ユーザ日付(バッチ処理開始日付)
    v_e216d.user_time             := TO_CHAR( g_bat_start_datetime , 'HH24MISS');  -- ユーザ時間(バッチ処理開始時刻)
    v_e216d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e216d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e216d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e216d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e216d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e216d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e216d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e216d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 仕掛品収支テーブル登録処理
    pr_add_e216d( v_e216d);
    
    -- 理論在庫テーブルのレコード編集
    v_e215d.ccn                   := rec.ccn;                                      -- 会社コード
    v_e215d.budget_group          := rec.budget_group;                             -- 予算単位コード
    v_e215d.stock_ym              := p_exe_ym;                                     -- 在庫年月
    v_e215d.item                  := rec.item;                                     -- 品目
    v_e215d.revision              := rec.revision;                                 -- 版数
    v_e215d.qty                   := v_e216d.theory_stock_qty;                     -- 在庫数（仕掛品収支で計算した理論在庫数）
    v_e215d.user_alpha1           := c_glovia_null_string;                         -- ユーザ英字１
    v_e215d.user_alpha2           := c_glovia_null_string;                         -- ユーザ英字２
    v_e215d.user_alpha3           := c_glovia_null_string;                         -- ユーザ英字３
    v_e215d.user_num1             := c_glovia_default_number;                      -- ユーザ数字１
    v_e215d.user_num2             := c_glovia_default_number;                      -- ユーザ数字２
    v_e215d.user_num3             := c_glovia_default_number;                      -- ユーザ数字３
    v_e215d.user_date             := NULL;                                         -- ユーザ日付
    v_e215d.user_time             := c_glovia_null_string;                         -- ユーザ時間
    v_e215d.lock_date             := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_e215d.lock_time             := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_e215d.insert_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_e215d.insert_program        := c_program_name;                               -- データ登録元プログラム
    v_e215d.insert_id             := c_resource_id;                                -- データ登録元リソース
    v_e215d.update_dtm            := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_e215d.update_program        := c_program_name;                               -- データ更新元プログラム
    v_e215d.update_id             := c_resource_id;                                -- データ更新元リソース
    
    -- 理論在庫テーブル登録処理
    pr_add_e215d( v_e215d);
    
  END LOOP;

  g_buffer := '仕掛品収支テーブル　追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫テーブル　追加・更新件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_add_theorystock_balance;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支テーブル登録処理
  概要   : [仕掛品収支] に１レコード追加する。
  名前   : pr_add_e216d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e216d    :  IN  [仕掛品収支] レコード
*******************************************************************************/
PROCEDURE pr_add_e216d(
  p_e216d     IN  c_e216d%ROWTYPE
  )
IS

  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e216d';

  -- [仕掛品収支] に１レコード追加
  INSERT INTO c_e216d
    ( ccn                                   -- 会社コード
    , ym                                    -- 年月
    , budget_group                          -- 予算単位コード
    , function_                             -- 工程コード
    , item                                  -- 品目
    , revision                              -- 版数
    , cus_buy_loc                           -- 顧客品目番号
    , cus_rev                               -- 顧客品目版数
    , car                                   -- 車種
    , bind_qty                              -- 拘束数
    , fiscal_year                           -- 年度
    , budget_group_name                     -- 予算単位名
    , mas_loc                               -- マスタロケーション
    , mas_loc_description                   -- 工場名
    , zone_cd                               -- ゾーンコード
    , zone_name                             -- ゾーン名
    , item_description                      -- 品名
    , popular_name                          -- 通称
    , buy_um                                -- 購買単位
    , lastmon_stock_qty                     -- 前月在庫数
    , good_prod_qty                         -- 良品生産数
    , total_prod_qty                        -- 総生産数
    , acceptance_qty                        -- 引受数
    , quality_loss_qty                      -- 品質確認ロス数
    , function_loss_qty                     -- 工程ロス数
    , defect_qty                            -- 不良数
    , trans_issue_qty                       -- 仕掛品の振替
    , move_issue_qty                        -- 移動出庫数
    , delivery_qty                          -- 引渡し数
    , consumption                           -- 消費
    , theory_stock_qty                      -- 理論在庫数
    , reserve_stock_qty                     -- 保留在庫数
    , good_stock_qty                        -- 良品在庫数
    , disp_order                            -- 表示順
    , user_alpha1                           -- ユーザ英字１
    , user_alpha2                           -- ユーザ英字２
    , user_alpha3                           -- ユーザ英字３
    , user_num1                             -- ユーザ数字１
    , user_num2                             -- ユーザ数字２
    , user_num3                             -- ユーザ数字３
    , user_date                             -- ユーザ日付
    , user_time                             -- ユーザ時間
    , lock_date                             -- タイムスタンプ日付
    , lock_time                             -- タイムスタンプ時刻
    , insert_dtm                            -- データ登録日時
    , insert_program                        -- データ登録元プログラム
    , insert_id                             -- データ登録元リソース
    , update_dtm                            -- データ更新日時
    , update_program                        -- データ更新元プログラム
    , update_id                             -- データ更新元リソース
    )
  VALUES
    ( p_e216d.ccn                           -- 会社コード
    , p_e216d.ym                            -- 年月
    , p_e216d.budget_group                  -- 予算単位コード
    , p_e216d.function_                     -- 工程コード
    , p_e216d.item                          -- 品目
    , p_e216d.revision                      -- 版数
    , p_e216d.cus_buy_loc                   -- 顧客品目番号
    , p_e216d.cus_rev                       -- 顧客品目版数
    , p_e216d.car                           -- 車種
    , p_e216d.bind_qty                      -- 拘束数
    , p_e216d.fiscal_year                   -- 年度
    , p_e216d.budget_group_name             -- 予算単位名
    , p_e216d.mas_loc                       -- マスタロケーション
    , p_e216d.mas_loc_description           -- 工場名
    , p_e216d.zone_cd                       -- ゾーンコード
    , p_e216d.zone_name                     -- ゾーン名
    , p_e216d.item_description              -- 品名
    , p_e216d.popular_name                  -- 通称
    , p_e216d.buy_um                        -- 購買単位
    , p_e216d.lastmon_stock_qty             -- 前月在庫数
    , p_e216d.good_prod_qty                 -- 良品生産数
    , p_e216d.total_prod_qty                -- 総生産数
    , p_e216d.acceptance_qty                -- 引受数
    , p_e216d.quality_loss_qty              -- 品質確認ロス数
    , p_e216d.function_loss_qty             -- 工程ロス数
    , p_e216d.defect_qty                    -- 不良数
    , p_e216d.trans_issue_qty               -- 仕掛品の振替
    , p_e216d.move_issue_qty                -- 移動出庫数
    , p_e216d.delivery_qty                  -- 引渡し数
    , p_e216d.consumption                   -- 消費
    , p_e216d.theory_stock_qty              -- 理論在庫数
    , p_e216d.reserve_stock_qty             -- 保留在庫数
    , p_e216d.good_stock_qty                -- 良品在庫数
    , p_e216d.disp_order                    -- 表示順
    , p_e216d.user_alpha1                   -- ユーザ英字１
    , p_e216d.user_alpha2                   -- ユーザ英字２
    , p_e216d.user_alpha3                   -- ユーザ英字３
    , p_e216d.user_num1                     -- ユーザ数字１
    , p_e216d.user_num2                     -- ユーザ数字２
    , p_e216d.user_num3                     -- ユーザ数字３
    , p_e216d.user_date                     -- ユーザ日付
    , p_e216d.user_time                     -- ユーザ時間
    , p_e216d.lock_date                     -- タイムスタンプ日付
    , p_e216d.lock_time                     -- タイムスタンプ時刻
    , p_e216d.insert_dtm                    -- データ登録日時
    , p_e216d.insert_program                -- データ登録元プログラム
    , p_e216d.insert_id                     -- データ登録元リソース
    , p_e216d.update_dtm                    -- データ更新日時
    , p_e216d.update_program                -- データ更新元プログラム
    , p_e216d.update_id                     -- データ更新元リソース
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [仕掛品収支]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0189, c_message_E0189);
    g_buffer := '会社コード：' || p_e216d.ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '年月：' || p_e216d.ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_e216d.budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '工程コード：' || p_e216d.function_;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品目：' || p_e216d.item;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_e216d.revision;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e216d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 理論在庫テーブル登録処理
  概要   : 会社・予算単位・品目・版数毎の理論在庫数を[理論在庫]に追加する。
  名前   : pr_add_e215d
--------------------------------------------------------------------------------
  パラメタ一覧
     p_e215d            IN  理論在庫レコード
*******************************************************************************/
PROCEDURE pr_add_e215d(
  p_e215d     IN  c_e215d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e215d';

  -- [理論在庫] に１レコード追加または更新
  --INSERT INTO c_e215d
  --  ( ccn                                   -- 会社コード
  --  , budget_group                          -- 予算単位コード
  --  , stock_ym                              -- 在庫年月
  --  , item                                  -- 品目
  --  , revision                              -- 版数
  --  , qty                                   -- 在庫数
  --  , user_alpha1                           -- ユーザ英字１
  --  , user_alpha2                           -- ユーザ英字２
  --  , user_alpha3                           -- ユーザ英字３
  --  , user_num1                             -- ユーザ数字１
  --  , user_num2                             -- ユーザ数字２
  --  , user_num3                             -- ユーザ数字３
  --  , user_date                             -- ユーザ日付
  --  , user_time                             -- ユーザ時間
  --  , lock_date                             -- タイムスタンプ日付
  --  , lock_time                             -- タイムスタンプ時刻
  --  , insert_dtm                            -- データ登録日時
  --  , insert_program                        -- データ登録元プログラム
  --  , insert_id                             -- データ登録元リソース
  --  , update_dtm                            -- データ更新日時
  --  , update_program                        -- データ更新元プログラム
  --  , update_id                             -- データ更新元リソース
  --  )
  --VALUES
  --  ( p_e215d.ccn                           -- 会社コード
  --  , p_e215d.budget_group                  -- 予算単位コード
  --  , p_e215d.stock_ym                      -- 在庫年月
  --  , p_e215d.item                          -- 品目
  --  , p_e215d.revision                      -- 版数
  --  , p_e215d.qty                           -- 在庫数
  --  , p_e215d.user_alpha1                   -- ユーザ英字１
  --  , p_e215d.user_alpha2                   -- ユーザ英字２
  --  , p_e215d.user_alpha3                   -- ユーザ英字３
  --  , p_e215d.user_num1                     -- ユーザ数字１
  --  , p_e215d.user_num2                     -- ユーザ数字２
  --  , p_e215d.user_num3                     -- ユーザ数字３
  --  , p_e215d.user_date                     -- ユーザ日付
  --  , p_e215d.user_time                     -- ユーザ時間
  --  , p_e215d.lock_date                     -- タイムスタンプ日付
  --  , p_e215d.lock_time                     -- タイムスタンプ時刻
  --  , p_e215d.insert_dtm                    -- データ登録日時
  --  , p_e215d.insert_program                -- データ登録元プログラム
  --  , p_e215d.insert_id                     -- データ登録元リソース
  --  , p_e215d.update_dtm                    -- データ更新日時
  --  , p_e215d.update_program                -- データ更新元プログラム
  --  , p_e215d.update_id                     -- データ更新元リソース
  --);

  MERGE INTO c_e215d e215d
  USING (
    SELECT
        p_e215d.ccn          AS ccn              -- 会社コード
      , p_e215d.budget_group AS budget_group     -- 予算単位コード
      , p_e215d.stock_ym     AS stock_ym         -- 在庫年月
      , p_e215d.item         AS item             -- 品目
      , p_e215d.revision     AS revision         -- 版数
    FROM DUAL
  ) e215d_data
    ON (
          e215d_data.ccn          = e215d.ccn
      AND e215d_data.budget_group = e215d.budget_group
      AND e215d_data.stock_ym     = e215d.stock_ym
      AND e215d_data.item         = e215d.item
      AND e215d_data.revision     = e215d.revision
   )
  WHEN MATCHED THEN
  UPDATE SET
      e215d.qty            = e215d.qty + p_e215d.qty    -- 在庫数
    , e215d.lock_date      = p_e215d.lock_date
    , e215d.lock_time      = p_e215d.lock_time
    , e215d.update_dtm     = p_e215d.update_dtm
    , e215d.update_program = p_e215d.update_program
    , e215d.update_id      = p_e215d.update_id
  WHEN NOT MATCHED THEN
  INSERT (
      ccn                                   -- 会社コード
    , budget_group                          -- 予算単位コード
    , stock_ym                              -- 在庫年月
    , item                                  -- 品目
    , revision                              -- 版数
    , qty                                   -- 在庫数
    , user_alpha1                           -- ユーザ英字１
    , user_alpha2                           -- ユーザ英字２
    , user_alpha3                           -- ユーザ英字３
    , user_num1                             -- ユーザ数字１
    , user_num2                             -- ユーザ数字２
    , user_num3                             -- ユーザ数字３
    , user_date                             -- ユーザ日付
    , user_time                             -- ユーザ時間
    , lock_date                             -- タイムスタンプ日付
    , lock_time                             -- タイムスタンプ時刻
    , insert_dtm                            -- データ登録日時
    , insert_program                        -- データ登録元プログラム
    , insert_id                             -- データ登録元リソース
    , update_dtm                            -- データ更新日時
    , update_program                        -- データ更新元プログラム
    , update_id                             -- データ更新元リソース
    )
  VALUES (
      p_e215d.ccn                           -- 会社コード
    , p_e215d.budget_group                  -- 予算単位コード
    , p_e215d.stock_ym                      -- 在庫年月
    , p_e215d.item                          -- 品目
    , p_e215d.revision                      -- 版数
    , p_e215d.qty                           -- 在庫数
    , p_e215d.user_alpha1                   -- ユーザ英字１
    , p_e215d.user_alpha2                   -- ユーザ英字２
    , p_e215d.user_alpha3                   -- ユーザ英字３
    , p_e215d.user_num1                     -- ユーザ数字１
    , p_e215d.user_num2                     -- ユーザ数字２
    , p_e215d.user_num3                     -- ユーザ数字３
    , p_e215d.user_date                     -- ユーザ日付
    , p_e215d.user_time                     -- ユーザ時間
    , p_e215d.lock_date                     -- タイムスタンプ日付
    , p_e215d.lock_time                     -- タイムスタンプ時刻
    , p_e215d.insert_dtm                    -- データ登録日時
    , p_e215d.insert_program                -- データ登録元プログラム
    , p_e215d.insert_id                     -- データ登録元リソース
    , p_e215d.update_dtm                    -- データ更新日時
    , p_e215d.update_program                -- データ更新元プログラム
    , p_e215d.update_id                     -- データ更新元リソース
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [理論在庫]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0190, c_message_E0190);
    g_buffer := '会社コード：' || p_e215d.ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_e215d.budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '在庫年月：' || p_e215d.stock_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品目：' || p_e215d.item;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_e215d.revision;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_add_e215d;


/* 2015-09-02  FW)YONEYAMA  add-start     V1.013 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支・仕掛品収支ワークの比較処理
  概要   : 製造承認済の仕掛品収支テーブルと仕掛品収支ワークテーブルを比較し、
           差異がある場合は、収支月締承認テーブルの収支変更フラグを"1"(差異あり)に更新する。
  名前   : pr_check_make_balance
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_check_make_balance(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_del_count               NUMBER(10);                          -- 削除件数
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_check_make_balance';

  IF g_balance_appr_st = c_prod_appr_true THEN
    -- 製造承認済の場合のみ仕掛品収支と仕掛品収支ワークテーブルの比較処理を実行
    IF fn_get_difference_data_num( p_ccn, p_exe_ym, p_budget_group ) <> 0 THEN
    
      /* 2017-10-02  FJ)AGATA     add-start     V1.015 */
      -- 製造締後収支差分の登録(収支変更あり)
      pr_insert_e231d( p_ccn, p_exe_ym, p_budget_group );
      /* 2017-10-02  FJ)AGATA     add-end       V1.015 */
      
      -- 収支月締承認の更新(収支変更あり)
      pr_update_e230d( p_ccn, p_exe_ym, p_budget_group );
    END IF;
  END IF;

  -- 仕掛品収支ワークテーブルの削除
  pr_del_e301d();

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_check_make_balance;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕掛品収支・仕掛品収支ワークの差異件数取得処理
  概要   : 仕掛品収支テーブルと仕掛品収支ワークテーブルを比較し、差異のある件数を返す。
  名前   : fn_get_difference_data_num
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_get_difference_data_num(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_unmatch_num           NUMBER(10);                            -- 差異のある件数
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_difference_data_num';

  -- 仕掛品収支ワークとの差異件数(仕掛品収支を主に比較)と仕掛品収支との差異件数(仕掛品収支ワークを主に比較)の合計を取得
  SELECT
    work_a.num + work_b.num  INTO v_unmatch_num
  FROM
      ( SELECT   -- 仕掛品収支ワークと差異のあるレコード件数(仕掛品収支ワークに存在しないレコードも含む)
          COUNT(*) AS num
        FROM
          ( SELECT
                a.ccn                        -- 会社コード
              , a.ym                         -- 年月
              , a.budget_group               -- 予算単位コード
              , a.function_                  -- 工程コード
              , a.item                       -- 品目
              , a.revision                   -- 版数
              , a.item_type                  -- 品種タイプ
              , a.cus_buy_loc                -- 顧客品目番号
              , a.cus_rev                    -- 顧客品目版数
              , a.car                        -- 車種コード
              , a.bind_qty                   -- 拘束数
              , a.fiscal_year                -- 年度
              , a.budget_group_name          -- 予算単位名
              , a.mas_loc                    -- マスタロケーション
              , a.mas_loc_description        -- 工場名
              , a.zone_cd                    -- ゾーンコード
              , a.zone_name                  -- ゾーン名
              , a.item_description           -- 品名
              , a.popular_name               -- 通称
              , a.buy_um                     -- 購買単位
              , a.lastmon_stock_qty          -- 前月在庫数
              , a.good_prod_qty              -- 良品生産数
              , a.total_prod_qty             -- 総生産数
              , a.acceptance_qty             -- 引受数
              , a.quality_loss_qty           -- 品質確認ロス数
              , a.function_loss_qty          -- 工程ロス数
              , a.defect_qty                 -- 不良数
              , a.trans_issue_qty            -- 振替出庫数
              , a.move_issue_qty             -- 移動出庫数
              , a.delivery_qty               -- 引渡し数
              , a.consumption                -- 消費
              , a.theory_stock_qty           -- 理論在庫数
              , a.reserve_stock_qty          -- 保留在庫数
              , a.good_stock_qty             -- 良品在庫数
              , a.disp_order                 -- 表示順
            FROM
              c_e216d  a     -- <仕掛品収支>
            WHERE
                  a.ccn          = p_ccn               -- 会社コード
              AND a.ym           = p_exe_ym            -- 年月
              AND a.budget_group = p_budget_group      -- 予算単位コード
            
            MINUS
            
            SELECT
                b.ccn                        -- 会社コード
              , b.ym                         -- 年月
              , b.budget_group               -- 予算単位コード
              , b.function_                  -- 工程コード
              , b.item                       -- 品目
              , b.revision                   -- 版数
              , b.item_type                  -- 品種タイプ
              , b.cus_buy_loc                -- 顧客品目番号
              , b.cus_rev                    -- 顧客品目版数
              , b.car                        -- 車種コード
              , b.bind_qty                   -- 拘束数
              , b.fiscal_year                -- 年度
              , b.budget_group_name          -- 予算単位名
              , b.mas_loc                    -- マスタロケーション
              , b.mas_loc_description        -- 工場名
              , b.zone_cd                    -- ゾーンコード
              , b.zone_name                  -- ゾーン名
              , b.item_description           -- 品名
              , b.popular_name               -- 通称
              , b.buy_um                     -- 購買単位
              , b.lastmon_stock_qty          -- 前月在庫数
              , b.good_prod_qty              -- 良品生産数
              , b.total_prod_qty             -- 総生産数
              , b.acceptance_qty             -- 引受数
              , b.quality_loss_qty           -- 品質確認ロス数
              , b.function_loss_qty          -- 工程ロス数
              , b.defect_qty                 -- 不良数
              , b.trans_issue_qty            -- 振替出庫数
              , b.move_issue_qty             -- 移動出庫数
              , b.delivery_qty               -- 引渡し数
              , b.consumption                -- 消費
              , b.theory_stock_qty           -- 理論在庫数
              , b.reserve_stock_qty          -- 保留在庫数
              , b.good_stock_qty             -- 良品在庫数
              , b.disp_order                 -- 表示順
            FROM
              c_e301d  b     -- <仕掛品収支ワーク>
            WHERE
                  b.ccn          = p_ccn               -- 会社コード
              AND b.ym           = p_exe_ym            -- 年月
              AND b.budget_group = p_budget_group      -- 予算単位コード
         )
      ) work_a
    , ( SELECT   -- 仕掛品収支と差異のあるレコード件数(仕掛品収支に存在しないレコードも含む)
          COUNT(*) AS num
        FROM
          ( SELECT
                c.ccn                        -- 会社コード
              , c.ym                         -- 年月
              , c.budget_group               -- 予算単位コード
              , c.function_                  -- 工程コード
              , c.item                       -- 品目
              , c.revision                   -- 版数
              , c.item_type                  -- 品種タイプ
              , c.cus_buy_loc                -- 顧客品目番号
              , c.cus_rev                    -- 顧客品目版数
              , c.car                        -- 車種コード
              , c.bind_qty                   -- 拘束数
              , c.fiscal_year                -- 年度
              , c.budget_group_name          -- 予算単位名
              , c.mas_loc                    -- マスタロケーション
              , c.mas_loc_description        -- 工場名
              , c.zone_cd                    -- ゾーンコード
              , c.zone_name                  -- ゾーン名
              , c.item_description           -- 品名
              , c.popular_name               -- 通称
              , c.buy_um                     -- 購買単位
              , c.lastmon_stock_qty          -- 前月在庫数
              , c.good_prod_qty              -- 良品生産数
              , c.total_prod_qty             -- 総生産数
              , c.acceptance_qty             -- 引受数
              , c.quality_loss_qty           -- 品質確認ロス数
              , c.function_loss_qty          -- 工程ロス数
              , c.defect_qty                 -- 不良数
              , c.trans_issue_qty            -- 振替出庫数
              , c.move_issue_qty             -- 移動出庫数
              , c.delivery_qty               -- 引渡し数
              , c.consumption                -- 消費
              , c.theory_stock_qty           -- 理論在庫数
              , c.reserve_stock_qty          -- 保留在庫数
              , c.good_stock_qty             -- 良品在庫数
              , c.disp_order                 -- 表示順
            FROM
              c_e301d  c     -- <仕掛品収支ワーク>
            WHERE
                  c.ccn          = p_ccn               -- 会社コード
              AND c.ym           = p_exe_ym            -- 年月
              AND c.budget_group = p_budget_group      -- 予算単位コード
            
            MINUS
            
            SELECT
                d.ccn                        -- 会社コード
              , d.ym                         -- 年月
              , d.budget_group               -- 予算単位コード
              , d.function_                  -- 工程コード
              , d.item                       -- 品目
              , d.revision                   -- 版数
              , d.item_type                  -- 品種タイプ
              , d.cus_buy_loc                -- 顧客品目番号
              , d.cus_rev                    -- 顧客品目版数
              , d.car                        -- 車種コード
              , d.bind_qty                   -- 拘束数
              , d.fiscal_year                -- 年度
              , d.budget_group_name          -- 予算単位名
              , d.mas_loc                    -- マスタロケーション
              , d.mas_loc_description        -- 工場名
              , d.zone_cd                    -- ゾーンコード
              , d.zone_name                  -- ゾーン名
              , d.item_description           -- 品名
              , d.popular_name               -- 通称
              , d.buy_um                     -- 購買単位
              , d.lastmon_stock_qty          -- 前月在庫数
              , d.good_prod_qty              -- 良品生産数
              , d.total_prod_qty             -- 総生産数
              , d.acceptance_qty             -- 引受数
              , d.quality_loss_qty           -- 品質確認ロス数
              , d.function_loss_qty          -- 工程ロス数
              , d.defect_qty                 -- 不良数
              , d.trans_issue_qty            -- 振替出庫数
              , d.move_issue_qty             -- 移動出庫数
              , d.delivery_qty               -- 引渡し数
              , d.consumption                -- 消費
              , d.theory_stock_qty           -- 理論在庫数
              , d.reserve_stock_qty          -- 保留在庫数
              , d.good_stock_qty             -- 良品在庫数
              , d.disp_order                 -- 表示順
            FROM
              c_e216d  d     -- <仕掛品収支>
            WHERE
                  d.ccn          = p_ccn               -- 会社コード
              AND d.ym           = p_exe_ym            -- 年月
              AND d.budget_group = p_budget_group      -- 予算単位コード
          )
      ) work_b
  ;

  -- 処理結果ログ出力
  g_buffer := '仕掛品収支ワークとの差異件数：' || v_unmatch_num;
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  RETURN v_unmatch_num;

EXCEPTION

  WHEN OTHERS THEN
    
    g_buffer := '仕掛品収支[C_E216D]と仕掛品収支ワーク[C_E301D]の差異比較処理に失敗しました。';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    RAISE;

END fn_get_difference_data_num;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 収支月締承認テーブル更新処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支月締承認テーブルの収支変更フラグを"1"(収支変更あり）に更新する。
  名前   : pr_update_e230d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_update_e230d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_e230d';

  -- 収支月締承認テーブルの更新
  UPDATE
    c_e230d
  SET
      bala_chan_flg  = c_balance_change_true      -- 収支変更フラグ
    , lock_date      = TRUNC( SYSDATE )                               -- タイムスタンプ日付
    , lock_time      = TO_CHAR( SYSDATE , 'HH24MISS' )                -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ更新日時
    , update_program = c_program_name             -- データ更新元プログラム
    , update_id      = c_resource_id              -- データ更新元リソース
  WHERE
        ccn          = p_ccn            -- 会社コード
    AND budget_group = p_budget_group   -- 予算単位コード
    AND sime_ym      = p_exe_ym         -- 締年月
  ;

  -- 処理結果ログ出力
  g_buffer := '収支月締承認　更新件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

EXCEPTION

  WHEN OTHERS THEN

    -- [収支月締承認]更新エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0287, c_message_E0287);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '締年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_update_e230d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支ワークテーブル削除処理
  概要   : 仕掛品収支ワークテーブルのデータを削除する。
  名前   : pr_del_e301d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_del_e301d
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e301d';

  -- 仕掛品収支ワークテーブルの削除
  DELETE FROM c_e301d;

  -- 処理結果ログ出力
  g_buffer := '仕掛品収支ワーク　削除件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

EXCEPTION

  WHEN OTHERS THEN

    -- [仕掛品収支ワーク]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0285, c_message_E0285);
    RAISE;

END pr_del_e301d;
/* 2015-09-02  FW)YONEYAMA  add-end       V1.013 */

/* 2017-10-02  FJ)AGATA     add-start     V1.015 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支・仕掛品収支ワークの差異データ保存処理
  概要   : 仕掛品収支テーブルと仕掛品収支ワークテーブルを比較し、
           製造締後収支差分データを保存する。
  名前   : pr_insert_e231d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_insert_e231d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
  v_mod_no                  NUMBER(8);                           -- 変更NO
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_e231d';

  -- 設定する変更番号を取得
  SELECT NVL( MAX( MOD_NO), 0) + 1
  INTO   v_mod_no
  FROM   C_E231D;

  -- 製造締後収支差分テーブルの登録
  INSERT INTO
    C_E231D                                  -- 製造締後収支差分
    ( CCN
    , YM
    , BUDGET_GROUP
    , MOD_NO
    , MOD_CLASS
    , FUNCTION_
    , ITEM
    , REVISION
    , ITEM_TYPE
    , CUS_BUY_LOC
    , CUS_REV
    , CAR
    , BIND_QTY
    , FISCAL_YEAR
    , BUDGET_GROUP_NAME
    , MAS_LOC
    , MAS_LOC_DESCRIPTION
    , ZONE_CD
    , ZONE_NAME
    , ITEM_DESCRIPTION
    , POPULAR_NAME
    , BUY_UM
    , LASTMON_STOCK_QTY
    , GOOD_PROD_QTY
    , TOTAL_PROD_QTY
    , ACCEPTANCE_QTY
    , QUALITY_LOSS_QTY
    , FUNCTION_LOSS_QTY
    , DEFECT_QTY
    , TRANS_ISSUE_QTY
    , MOVE_ISSUE_QTY
    , DELIVERY_QTY
    , CONSUMPTION
    , THEORY_STOCK_QTY
    , RESERVE_STOCK_QTY
    , GOOD_STOCK_QTY
    )
  SELECT
      a.ccn                        -- 会社コード
    , a.ym                         -- 年月
    , a.budget_group               -- 予算単位コード
    , v_mod_no                     -- 変更NO
    , '1'                          -- 変更区分
    , a.function_                  -- 工程コード
    , a.item                       -- 品目
    , a.revision                   -- 版数
    , a.item_type                  -- 品種タイプ
    , a.cus_buy_loc                -- 顧客品目番号
    , a.cus_rev                    -- 顧客品目版数
    , a.car                        -- 車種コード
    , a.bind_qty                   -- 拘束数
    , a.fiscal_year                -- 年度
    , a.budget_group_name          -- 予算単位名
    , a.mas_loc                    -- マスタロケーション
    , a.mas_loc_description        -- 工場名
    , a.zone_cd                    -- ゾーンコード
    , a.zone_name                  -- ゾーン名
    , a.item_description           -- 品名
    , a.popular_name               -- 通称
    , a.buy_um                     -- 購買単位
    , a.lastmon_stock_qty          -- 前月在庫数
    , a.good_prod_qty              -- 良品生産数
    , a.total_prod_qty             -- 総生産数
    , a.acceptance_qty             -- 引受数
    , a.quality_loss_qty           -- 品質確認ロス数
    , a.function_loss_qty          -- 工程ロス数
    , a.defect_qty                 -- 不良数
    , a.trans_issue_qty            -- 振替出庫数
    , a.move_issue_qty             -- 移動出庫数
    , a.delivery_qty               -- 引渡し数
    , a.consumption                -- 消費
    , a.theory_stock_qty           -- 理論在庫数
    , a.reserve_stock_qty          -- 保留在庫数
    , a.good_stock_qty             -- 良品在庫数
  FROM
    c_e216d  a     -- <仕掛品収支>
  WHERE
        a.ccn          = p_ccn               -- 会社コード
    AND a.ym           = p_exe_ym            -- 年月
    AND a.budget_group = p_budget_group      -- 予算単位コード
  
  MINUS
  
  SELECT
      b.ccn                        -- 会社コード
    , b.ym                         -- 年月
    , b.budget_group               -- 予算単位コード
    , v_mod_no                     -- 変更NO
    , '1'                          -- 変更区分
    , b.function_                  -- 工程コード
    , b.item                       -- 品目
    , b.revision                   -- 版数
    , b.item_type                  -- 品種タイプ
    , b.cus_buy_loc                -- 顧客品目番号
    , b.cus_rev                    -- 顧客品目版数
    , b.car                        -- 車種コード
    , b.bind_qty                   -- 拘束数
    , b.fiscal_year                -- 年度
    , b.budget_group_name          -- 予算単位名
    , b.mas_loc                    -- マスタロケーション
    , b.mas_loc_description        -- 工場名
    , b.zone_cd                    -- ゾーンコード
    , b.zone_name                  -- ゾーン名
    , b.item_description           -- 品名
    , b.popular_name               -- 通称
    , b.buy_um                     -- 購買単位
    , b.lastmon_stock_qty          -- 前月在庫数
    , b.good_prod_qty              -- 良品生産数
    , b.total_prod_qty             -- 総生産数
    , b.acceptance_qty             -- 引受数
    , b.quality_loss_qty           -- 品質確認ロス数
    , b.function_loss_qty          -- 工程ロス数
    , b.defect_qty                 -- 不良数
    , b.trans_issue_qty            -- 振替出庫数
    , b.move_issue_qty             -- 移動出庫数
    , b.delivery_qty               -- 引渡し数
    , b.consumption                -- 消費
    , b.theory_stock_qty           -- 理論在庫数
    , b.reserve_stock_qty          -- 保留在庫数
    , b.good_stock_qty             -- 良品在庫数
  FROM
    c_e301d  b     -- <仕掛品収支ワーク>
  WHERE
        b.ccn          = p_ccn               -- 会社コード
    AND b.ym           = p_exe_ym            -- 年月
    AND b.budget_group = p_budget_group      -- 予算単位コード
  UNION
  SELECT
      c.ccn                        -- 会社コード
    , c.ym                         -- 年月
    , c.budget_group               -- 予算単位コード
    , v_mod_no                     -- 変更NO
    , '0'                          -- 変更区分
    , c.function_                  -- 工程コード
    , c.item                       -- 品目
    , c.revision                   -- 版数
    , c.item_type                  -- 品種タイプ
    , c.cus_buy_loc                -- 顧客品目番号
    , c.cus_rev                    -- 顧客品目版数
    , c.car                        -- 車種コード
    , c.bind_qty                   -- 拘束数
    , c.fiscal_year                -- 年度
    , c.budget_group_name          -- 予算単位名
    , c.mas_loc                    -- マスタロケーション
    , c.mas_loc_description        -- 工場名
    , c.zone_cd                    -- ゾーンコード
    , c.zone_name                  -- ゾーン名
    , c.item_description           -- 品名
    , c.popular_name               -- 通称
    , c.buy_um                     -- 購買単位
    , c.lastmon_stock_qty          -- 前月在庫数
    , c.good_prod_qty              -- 良品生産数
    , c.total_prod_qty             -- 総生産数
    , c.acceptance_qty             -- 引受数
    , c.quality_loss_qty           -- 品質確認ロス数
    , c.function_loss_qty          -- 工程ロス数
    , c.defect_qty                 -- 不良数
    , c.trans_issue_qty            -- 振替出庫数
    , c.move_issue_qty             -- 移動出庫数
    , c.delivery_qty               -- 引渡し数
    , c.consumption                -- 消費
    , c.theory_stock_qty           -- 理論在庫数
    , c.reserve_stock_qty          -- 保留在庫数
    , c.good_stock_qty             -- 良品在庫数
  FROM
    c_e301d  c     -- <仕掛品収支ワーク>
  WHERE
        c.ccn          = p_ccn               -- 会社コード
    AND c.ym           = p_exe_ym            -- 年月
    AND c.budget_group = p_budget_group      -- 予算単位コード
  
  MINUS
  
  SELECT
      d.ccn                        -- 会社コード
    , d.ym                         -- 年月
    , d.budget_group               -- 予算単位コード
    , v_mod_no                     -- 変更NO
    , '0'                          -- 変更区分
    , d.function_                  -- 工程コード
    , d.item                       -- 品目
    , d.revision                   -- 版数
    , d.item_type                  -- 品種タイプ
    , d.cus_buy_loc                -- 顧客品目番号
    , d.cus_rev                    -- 顧客品目版数
    , d.car                        -- 車種コード
    , d.bind_qty                   -- 拘束数
    , d.fiscal_year                -- 年度
    , d.budget_group_name          -- 予算単位名
    , d.mas_loc                    -- マスタロケーション
    , d.mas_loc_description        -- 工場名
    , d.zone_cd                    -- ゾーンコード
    , d.zone_name                  -- ゾーン名
    , d.item_description           -- 品名
    , d.popular_name               -- 通称
    , d.buy_um                     -- 購買単位
    , d.lastmon_stock_qty          -- 前月在庫数
    , d.good_prod_qty              -- 良品生産数
    , d.total_prod_qty             -- 総生産数
    , d.acceptance_qty             -- 引受数
    , d.quality_loss_qty           -- 品質確認ロス数
    , d.function_loss_qty          -- 工程ロス数
    , d.defect_qty                 -- 不良数
    , d.trans_issue_qty            -- 振替出庫数
    , d.move_issue_qty             -- 移動出庫数
    , d.delivery_qty               -- 引渡し数
    , d.consumption                -- 消費
    , d.theory_stock_qty           -- 理論在庫数
    , d.reserve_stock_qty          -- 保留在庫数
    , d.good_stock_qty             -- 良品在庫数
  FROM
    c_e216d  d     -- <仕掛品収支>
  WHERE
        d.ccn          = p_ccn               -- 会社コード
    AND d.ym           = p_exe_ym            -- 年月
    AND d.budget_group = p_budget_group      -- 予算単位コード
  ;
  -- 処理結果ログ出力
  g_buffer := '製造締後収支差分　登録件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

EXCEPTION

  WHEN OTHERS THEN

    -- [製造締後収支差分]登録エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0288, c_message_E0288);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '締年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_insert_e231d;
/* 2017-10-02  FJ)AGATA     add-end       V1.015 */


END C_E0507Q;