create or replace PACKAGE C_E0506Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 収支テーブル（材料）反映処理
  概要   : 
  名前   : C_E0506Q
  履歴   : 
    2014-03-06  FW)YONEYAMA  新規作成  V1.001
    2015-01-09  FW)YONEYAMA  更新      V1.002
         ・出庫対象外ゾーンの取得を修正
    2015-02-05  FW)YONEYAMA  更新      V1.003
         ・peve入出庫履歴のみに存在する品目の出力対象を相手先予算単位コードも対象にする処理に修正
           （移動のみの履歴の場合、送った相手側の収支表が作成されないケースがある為）
    2015-03-25  FW)YONEYAMA  更新      V1.004
         ・当月の棚卸在庫データも出力対象になるように修正
    2015-04-09  FW)YONEYAMA  更新      V1.005
         ・振替入力（振替取消・振替消費・振替移動）のデータ取得をpeve入出庫履歴の理由の先頭２文字
           で判定する処理に修正
    2015-04-16  FW)YONEYAMA  更新      V1.006
         ・peve入出庫履歴の品番は、ロケーション(相手先ロケーション)のロケーション区分が"04"(材料置き場)
           のみのレコードを出力対象とする処理に修正
    2015-06-01  FW)YONEYAMA  更新      V1.007
         ・円筒リビルト品の材料消費戻し対応(材料消費戻しの理由の取得を追加)
    2015-09-02  FW)YONEYAMA  更新      V1.008
         ・製造承認後の収支表比較処理を追加
    2015-09-25  FW)YONEYAMA  更新      V1.009
         ・ログの出力単位を１日単位に変更
    2017-10-02  FJ)AGATA     更新      V1.010
         ・収支差分データを製造締後収支差分テーブルに保存する処理を追加
*******************************************************************************/

  -- 収支テーブル（材料）反映処理
  FUNCTION fn_e0506q_main(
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

END C_E0506Q;
/
create or replace PACKAGE BODY C_E0506Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_E0506Q';
  c_resource_id             CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5)   := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5)   := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5)   := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5)   := 'X999E';    -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5)   := 'X000I';    -- フリーメッセージ用

  c_messageid_E0190         CONSTANT VARCHAR2(5)   := 'E0190';
  c_message_E0190           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の登録でエラーが発生しました。';
  c_messageid_E0193         CONSTANT VARCHAR2(5)   := 'E0193';
  c_message_E0193           CONSTANT VARCHAR2(100) := '材料収支[C_E217D]の登録でエラーが発生しました。';
  c_messageid_E0210         CONSTANT VARCHAR2(5)   := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  c_messageid_E0237         CONSTANT VARCHAR2(5)   := 'E0237';
  c_message_E0237           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の削除でエラーが発生しました。';
  c_messageid_E0240         CONSTANT VARCHAR2(5)   := 'E0240';
  c_message_E0240           CONSTANT VARCHAR2(100) := '材料収支[C_E217D]の削除でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  c_messageid_E0283         CONSTANT VARCHAR2(5)   := 'E0283';
  c_message_E0283           CONSTANT VARCHAR2(100) := '材料収支ワーク[C_E302D]の削除でエラーが発生しました。';
  c_messageid_E0284         CONSTANT VARCHAR2(5)   := 'E0284';
  c_message_E0284           CONSTANT VARCHAR2(100) := '材料収支ワーク[C_E302D]の登録でエラーが発生しました。';
  c_messageid_E0287         CONSTANT VARCHAR2(5)   := 'E0287';
  c_message_E0287           CONSTANT VARCHAR2(100) := '収支月締承認[C_E230D]の更新でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  /* 2017-10-02  FJ)AGATA     add-start     V1.010 */
  c_messageid_E0288         CONSTANT VARCHAR2(5)   := 'E0288';
  c_message_E0288           CONSTANT VARCHAR2(100) := '製造締後収支差分[C_E231D]の登録でエラーが発生しました。';
  /* 2017-10-02  FJ)AGATA     add-end       V1.010 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';        -- 空値
  c_glovia_default_number   CONSTANT NUMBER(1)     := 0;          -- 数値型のデフォルト値

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;        -- 異常終了

  c_zone_not_subject        CONSTANT VARCHAR2(19)  := 'ZONE_ISSUE_EXCLUDED';   -- 出庫対象外ゾーンのキー
  --c_zone_kneading           CONSTANT VARCHAR2(17)  := 'ZONE_POS_KNEADING';     -- 正極練合ゾーンのキー
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';      -- 汎用マスタ用  MAS_LOC(ALL)
  c_budget_div_no           CONSTANT VARCHAR2(6)   := 'E03005';   -- 区分明細マスタ用（区分コード：振替元予算単位コード）
  c_kbn_agc1                CONSTANT VARCHAR2(4)   := 'AGC1';     -- AGC区分(直接材料費)
  c_flg_y                   CONSTANT VARCHAR2(1)   := 'Y';        -- フラグ：'Y'
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';        -- 承認済み
  c_inv_st_true             CONSTANT VARCHAR2(2)   := '01';       -- 棚卸承認済み
  c_mate_area               CONSTANT VARCHAR2(2)   := '04';       -- 材料置き場
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  c_balance_change_true     CONSTANT VARCHAR2(1)   := '1';        -- 収支変更あり(収支変更フラグ)
  c_prod_appr_true          CONSTANT VARCHAR2(1)   := '2';        -- 製造承認済
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  c_good_out_mate_quo       CONSTANT VARCHAR2(2)   := '01';       -- 良品外大区分：材料_工程抜取ロス
  c_good_out_mate_fnc       CONSTANT VARCHAR2(2)   := '02';       -- 良品外大区分：材料_工程ロス
  c_good_out_mate_bad       CONSTANT VARCHAR2(2)   := '03';       -- 良品外大区分：材料_不良
  --c_good_out_make_quo       CONSTANT VARCHAR2(2)   := '04';       -- 良品外大区分：仕掛_品質確認ロス
  --c_good_out_make_fnc       CONSTANT VARCHAR2(2)   := '05';       -- 良品外大区分：仕掛_工程ロス
  --c_good_out_make_bad       CONSTANT VARCHAR2(2)   := '06';       -- 良品外大区分：仕掛_不良

  /* 2015-04-09  FW)YONEYAMA  update-start  V1.005 */
  --c_reason_cancel           CONSTANT VARCHAR2(4)   := 'B103';
  --c_reason_trans_issue      CONSTANT VARCHAR2(4)   := 'B202';
  --c_reason_move_issue       CONSTANT VARCHAR2(4)   := 'B401';
  c_reason_cancel           CONSTANT VARCHAR2(2)   := 'B1';       -- 理由：材料の振替取消
  c_reason_trans_issue      CONSTANT VARCHAR2(2)   := 'B2';       -- 理由：材料の振替消費
  c_reason_move_issue       CONSTANT VARCHAR2(2)   := 'B4';       -- 理由：材料の振替移動
  /* 2015-04-09  FW)YONEYAMA  update-end    V1.005 */
  c_reason_consumption_del  CONSTANT VARCHAR2(4)   := 'I105';     -- 理由：材料消費取消
  /* 2015-06-01  FW)YONEYAMA  add-start     V1.007 */
  c_reason_item_return      CONSTANT VARCHAR2(4)   := 'I106';     -- 理由：材料消費戻し
  /* 2015-06-01  FW)YONEYAMA  add-end       V1.007 */
  c_reason_move_out         CONSTANT VARCHAR2(4)   := 'D401';     -- 理由：出庫移動
  c_reason_stock_in         CONSTANT VARCHAR2(4)   := 'G501';     -- 理由：棚卸調整(在庫増)
  c_reason_stock_out        CONSTANT VARCHAR2(4)   := 'G602';     -- 理由：棚卸調整(在庫減)

  ----------------------------
  -- グローバル変数定義
  ----------------------------

  g_buffer                  VARCHAR2(1024);                       -- 作業領域
  g_peve_date               DATE;                                 -- peve業務日付
  g_bat_start_datetime      DATE;                                 -- バッチ処理開始日時
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  g_balance_appr_st         VARCHAR2(1);                          -- 承認ステータス
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [ゾーン予算単位紐付マスタ]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn         VARCHAR2
  )
  IS
    SELECT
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
        WHERE
              a116d.effbeg_date                <= g_peve_date                             -- 有効開始日
          AND a116d.ccn                         = x_ccn                                   -- 会社コード
       )
    WHERE 
          effbeg_date = max_date
      --AND zone_cd NOT IN ( SELECT code_key2
      --                       FROM c_x107d
      --                      WHERE ccn           = x_ccn
      --                        AND mas_loc       = c_mas_loc_all
      --                        AND code_key1     = c_zone_kneading                         -- 正極練合以外の予算単位コード
      --                   )
    GROUP BY
      budget_group
  ;

  -- 材料の収支データを検索するカーソル
  CURSOR cur_balance_data(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                           -- 会社コード
      , data_key.budget_group                                                                  -- 予算単位コード
      , data_key.item                                                                          -- 品目
      , data_key.revision                                                                      -- 版数
      , x113d.budget_group_name                                                                -- 予算単位名
      , x113d.mas_loc                                                                          -- マスタロケーション
      , m_loc.mloc_desc                                                                        -- マスタロケーション名称（工場名）
      , zone.zone_cd                                                                           -- ゾーンコード
      , a114d.zone_name                                                                        -- ゾーン名
      , itm.description                                                                        -- 品名
      , item_c_1.buy_um                                                                        -- 購買単位
      , item_c_1.stock_um                                                                      -- 在庫単位
      , NVL( e212d_1.inv_qty, c_glovia_default_number)           AS lastmon_stock_qty          -- 前月在庫
      , NVL( e212d_3.inv_qty, c_glovia_default_number)           AS trans_lastmon_stock_qty    -- 振替元予算単位の前月在庫
      , NVL( c206d_a.buy_qty, c_glovia_default_number)           AS acceptance_qty             -- 引受数（出庫移動)
      , NVL( c206d_f.buy_qty, c_glovia_default_number)           AS trans_acceptance_qty       -- 振替元予算単位の引受数（出庫移動)
      , NVL( e227d_a.quality_loss_qty, c_glovia_default_number)  AS quality_loss_qty           -- 品質確認ロス数（工程抜取ロス）
      , NVL( e227d_a.function_loss_qty, c_glovia_default_number) AS function_loss_qty          -- 工程ロス数
      , NVL( e227d_a.defect_loss_qty, c_glovia_default_number)   AS defect_loss_qty            -- 不良ロス数
      , NVL( e227d_b.quality_loss_qty, c_glovia_default_number)  AS trans_quality_loss_qty     -- 振替元予算単位の品質確認ロス数（工程抜取ロス）
      , NVL( e227d_b.function_loss_qty, c_glovia_default_number) AS trans_function_loss_qty    -- 振替元予算単位の工程ロス数
      , NVL( e227d_b.defect_loss_qty, c_glovia_default_number)   AS trans_defect_loss_qty      -- 振替元予算単位の不良ロス数
      /* 2015-04-09  FW)YONEYAMA  update-start  V1.005 */
      --, NVL( c206d_b.buy_qty, c_glovia_default_number) AS trans_issue_qty
      --, NVL( c206d_d.cancel_buy_qty, c_glovia_default_number) AS calcel_trans_qty
      --, NVL( c206d_c.buy_qty, c_glovia_default_number) AS move_issue_qty
      --, NVL( c206d_e.buy_qty, c_glovia_default_number) AS move_issue_qty_in
      , NVL( c206d_b.trans_issue_qty  , c_glovia_default_number) AS trans_issue_qty            -- 材料の振替出庫数
      , NVL( c206d_b.cancel_buy_qty   , c_glovia_default_number) AS calcel_trans_qty           -- 材料の振替出庫取消数
      , NVL( c206d_b.move_issue_qty   , c_glovia_default_number) AS move_issue_qty             -- 材料の移動出庫数
      , NVL( c206d_c.move_issue_qty_in, c_glovia_default_number) AS move_issue_qty_in          -- 材料の移動入庫数
      /* 2015-04-09  FW)YONEYAMA  update-end    V1.005 */
      , NVL( c206d_g.buy_qty, c_glovia_default_number)           AS consumption_del_qty        -- 材料の消費取消
      --, NVL( c206d_c.cancel_buy_qty, c_glovia_default_number) AS cancel_move_qty               -- 材料の移動出庫取消数
      , NVL( e221d_a.consumption_qty, c_glovia_default_number)   AS consumption_qty            -- 消費数
      --, SUM( NVL( e227d_3.loss_defect_qty, 0) ) AS loss_consumption_qty                      -- 不良ロス仕掛品の消費数
      , NVL( e212d_2.horyu_qty, c_glovia_default_number)         AS horyu_qty                  -- 保留在庫数
      , NVL( e212d_2.ryohin_qty, c_glovia_default_number)        AS ryohin_qty                 -- 良品在庫数
      , NVL( e212d_4.horyu_qty, c_glovia_default_number)         AS trans_horyu_qty            -- 振替元予算単位の保留在庫数
      , NVL( e212d_4.ryohin_qty, c_glovia_default_number)        AS trans_ryohin_qty           -- 振替元予算単位の良品在庫数
      --, NVL( e221d_a.proc_item, c_glovia_null_string) AS proc_item                             -- 仕掛品目
      --, NVL( e221d_a.proc_revision, c_glovia_null_string) AS proc_revision                     -- 仕掛版数
      , NVL( e221d_a.proc_total_qty, c_glovia_default_number)    AS proc_total_qty             -- 仕掛総生産数
      --, NVL( e221d_b.defect_loss_qty, c_glovia_default_number) AS loss_proc_total_qty          -- 不良ロス仕掛品の仕掛総生産数
      , NVL( e221d_a.comp_qty, c_glovia_default_number)          AS comp_qty                   -- 員数
      --, CASE WHEN um_itm.um_itm_scalar IS NULL
      --    THEN NVL( um_gen.um_scalar, 0)
      --    ELSE um_itm.um_itm_scalar
      --  END AS um_scalar                                                                       -- 換算値
    FROM
      ( SELECT
            key.ccn                                              -- 会社コード
          , key.budget_group                                     -- 予算単位コード
          , key.item                                             -- 品目
          , key.revision                                         -- 版数
        FROM
          ( SELECT
                e221d.ccn                                        -- 会社コード
              , e221d.budget_group                               -- 予算単位コード
              , e221d.comp_item AS item                          -- 品目（構成品目）
              , e221d.comp_revision AS revision                  -- 版数（構成版数）
            FROM
              c_e221d  e221d           -- <生産実績材料>
              INNER JOIN
                item_ccn  item_c   -- <品目マスタ>
                ON
                      item_c.ccn         = e221d.ccn             -- 会社コード
                  AND item_c.item        = e221d.comp_item       -- 品目
                  AND item_c.revision    = e221d.comp_revision   -- 版数
                  AND item_c.make       <> c_flg_y               -- 内作
                  AND item_c.agc         = c_kbn_agc1            -- AGC区分
              INNER JOIN
                c_a105d  a105d_1   -- <外付品目マスタ>
                ON
                      a105d_1.ccn        = item_c.ccn            -- 会社コード
                  AND a105d_1.item       = item_c.item           -- 品目
                  AND a105d_1.revision   = item_c.revision       -- 版数
                  AND a105d_1.direct_div = c_flg_y               -- 直財フラグ
            WHERE
                  e221d.ccn              = x_ccn                 -- 会社コード
              AND e221d.budget_group     = x_budget_group        -- 予算単位コード
              AND TO_CHAR( e221d.prod_date, 'YYYYMM') = x_ym     -- 処理対象年月
            
            UNION
            
            SELECT
                e212d_a.ccn                                      -- 会社コード
              , e212d_a.budget_group                             -- 予算単位コード
              , e212d_a.item                                     -- 品目
              , e212d_a.revision                                 -- 版数
            FROM
              c_e212d  e212d_a         -- <棚卸在庫(前月)>
              INNER JOIN
                item_ccn  item_c   -- <品目マスタ>
                ON
                      item_c.ccn         = e212d_a.ccn           -- 会社コード
                  AND item_c.item        = e212d_a.item          -- 品目
                  AND item_c.revision    = e212d_a.revision      -- 版数
                  AND item_c.make       <> c_flg_y               -- 内作
                  AND item_c.agc         = c_kbn_agc1            -- AGC区分
              INNER JOIN
                c_a105d  a105d_1   -- <外付品目マスタ>
                ON
                      a105d_1.ccn        = item_c.ccn            -- 会社コード
                  AND a105d_1.item       = item_c.item           -- 品目
                  AND a105d_1.revision   = item_c.revision       -- 版数
                  AND a105d_1.direct_div = c_flg_y               -- 直財フラグ
            WHERE
                  e212d_a.ccn              = x_ccn               -- 会社コード
              AND e212d_a.budget_group     = x_budget_group      -- 予算単位コード
              AND e212d_a.inv_ym = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
              AND e212d_a.dec_flg          = c_inv_st_true       -- 承認ステータス
              AND e212d_a.inv_qty         <> 0                   -- 前月棚卸在庫が0以外のもの
            
            UNION
            
            /* 2015-03-25  FW)YONEYAMA  add-start     V1.004 */
            SELECT
                e212d_b.ccn                                      -- 会社コード
              , e212d_b.budget_group                             -- 予算単位コード
              , e212d_b.item                                     -- 品目
              , e212d_b.revision                                 -- 版数
            FROM
              c_e212d  e212d_b           -- <棚卸在庫(当月)>
              INNER JOIN
                item_ccn  item_c   -- <品目マスタ>
                ON
                      item_c.ccn         = e212d_b.ccn           -- 会社コード
                  AND item_c.item        = e212d_b.item          -- 品目
                  AND item_c.revision    = e212d_b.revision      -- 版数
                  AND item_c.make       <> c_flg_y               -- 内作
                  AND item_c.agc         = c_kbn_agc1            -- AGC区分
              INNER JOIN
                c_a105d  a105d_1   -- <外付品目マスタ>
                ON
                      a105d_1.ccn        = item_c.ccn            -- 会社コード
                  AND a105d_1.item       = item_c.item           -- 品目
                  AND a105d_1.revision   = item_c.revision       -- 版数
                  AND a105d_1.direct_div = c_flg_y               -- 直財フラグ
            WHERE
                  e212d_b.ccn              = x_ccn               -- 会社コード
              AND e212d_b.budget_group     = x_budget_group      -- 予算単位コード
              AND e212d_b.inv_ym           = x_ym                -- 棚卸年月（処理対象年月）
              AND e212d_b.inv_qty         <> 0                   -- 前月棚卸在庫が0以外のもの
            /* 2015-03-25  FW)YONEYAMA  add-end       V1.004 */
            
            UNION
            
            SELECT
                c206d.ccn                                        -- 会社コード
              , c206d.budget_group                               -- 予算単位コード
              , c206d.item                                       -- 品目
              , c206d.revision                                   -- 版数
            FROM
              c_c206d  c206d           -- <peve入庫出庫履歴/予算単位基準>
              INNER JOIN
                item_ccn  item_c   -- <品目マスタ>
                ON
                      item_c.ccn         = c206d.ccn             -- 会社コード
                  AND item_c.item        = c206d.item            -- 品目
                  AND item_c.revision    = c206d.revision        -- 版数
                  AND item_c.make       <> c_flg_y               -- 内作
                  AND item_c.agc         = c_kbn_agc1            -- AGC区分
              INNER JOIN
                c_a105d  a105d_1     -- <外付品目マスタ>
                ON
                      a105d_1.ccn        = item_c.ccn            -- 会社コード
                  AND a105d_1.item       = item_c.item           -- 品目
                  AND a105d_1.revision   = item_c.revision       -- 版数
                  AND a105d_1.direct_div = c_flg_y               -- 直財フラグ
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              LEFT OUTER JOIN
              loc  loc_a    -- <ロケーション>
                ON
                      loc_a.ccn      = c206d.ccn                 -- 会社コード
                  AND loc_a.mas_loc  = c206d.mas_loc             -- マスタロケーション
                  AND loc_a.location = c206d.location            -- ロケーション
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            WHERE
                  c206d.ccn              = x_ccn                 -- 会社コード
              AND c206d.budget_group     = x_budget_group        -- 予算単位コード
              AND TO_CHAR( c206d.posting_date, 'YYYYMM') = x_ym  -- 入出庫日付の年月
              AND c206d.reason NOT IN ( c_reason_stock_in, c_reason_stock_out)    -- 理由が棚卸調整のレコードは除く
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              AND ( NVL( c206d.location, c_glovia_null_string) = c_glovia_null_string
                    OR
                    SUBSTR(loc_a.user_alpha1, 1, 2) = c_mate_area                 -- ロケーション区分(材料置き場)
                  )
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
              
            /* 2015-02-05  FW)YONEYAMA  add-start     V1.003 */
            UNION
            
            SELECT
                c206d_2.xfer_ccn          AS ccn                 -- 会社コード
              , c206d_2.xfer_budget_group AS budget_group        -- 予算単位コード
              , c206d_2.item                                     -- 品目
              , c206d_2.revision                                 -- 版数
            FROM
              c_c206d  c206d_2         -- <peve入庫出庫履歴/相手先予算単位基準>
              INNER JOIN
                item_ccn  item_c   -- <品目マスタ>
                ON
                      item_c.ccn         = c206d_2.ccn           -- 会社コード
                  AND item_c.item        = c206d_2.item          -- 品目
                  AND item_c.revision    = c206d_2.revision      -- 版数
                  AND item_c.make       <> c_flg_y               -- 内作
                  AND item_c.agc         = c_kbn_agc1            -- AGC区分
              INNER JOIN
                c_a105d  a105d_1     -- <外付品目マスタ>
                ON
                      a105d_1.ccn        = item_c.ccn            -- 会社コード
                  AND a105d_1.item       = item_c.item           -- 品目
                  AND a105d_1.revision   = item_c.revision       -- 版数
                  AND a105d_1.direct_div = c_flg_y               -- 直財フラグ
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              INNER JOIN
              loc  loc_b    -- <ロケーション>
                ON
                      loc_b.ccn      = c206d_2.xfer_ccn          -- 会社コード
                  AND loc_b.mas_loc  = c206d_2.xfer_mas_loc      -- マスタロケーション
                  AND loc_b.location = c206d_2.xfer_location     -- ロケーション
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            WHERE
                  c206d_2.xfer_ccn          = x_ccn                   -- 相手先会社コード
              AND c206d_2.xfer_budget_group = x_budget_group          -- 相手先予算単位コード
              AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym     -- 入出庫日付の年月
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              AND  SUBSTR(loc_b.user_alpha1, 1, 2) = c_mate_area      -- ロケーション区分(材料置き場)
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            
            /* 2015-02-05  FW)YONEYAMA  add-end       V1.003 */
        ) key
          --INNER JOIN
          --  item_ccn  item_c           -- <品目マスタ>
          --  ON
          --        item_c.ccn            = key.ccn                                    -- 会社コード
          --    AND item_c.item           = key.item                                   -- 品目
          --    AND item_c.revision       = key.revision                               -- 版数
          --    AND item_c.make          <> c_flg_y                                    -- 内作
          --    AND item_c.agc            = c_kbn_agc1                                 -- AGC区分
          --INNER JOIN
          --  c_a105d  a105d_1           -- <外付品目マスタ>
          --  ON
          --        a105d_1.ccn           = item_c.ccn                                 -- 会社コード
          --    AND a105d_1.item          = item_c.item                                -- 品目
          --    AND a105d_1.revision      = item_c.revision                            -- 版数
          --    AND a105d_1.direct_div    = c_flg_y                                    -- 直財フラグ
      )data_key
        LEFT OUTER JOIN
          c_a120d  a120d              -- <区分明細マスタ>
          ON    a120d.ccn              = data_key.ccn                               -- 会社コード
            AND a120d.div_no           = c_budget_div_no                            -- 区分コード
            AND a120d.free_alpha1      = data_key.budget_group                      -- 自由英字１（振替先予算単位コード）
        LEFT OUTER JOIN
          c_e212d  e212d_1            -- <棚卸在庫（前月）>
          ON    e212d_1.ccn            = data_key.ccn                               -- 会社コード
            AND e212d_1.budget_group   = data_key.budget_group                      -- 予算単位コード
            AND e212d_1.item           = data_key.item                              -- 品目
            AND e212d_1.revision       = data_key.revision                          -- 版数
            AND e212d_1.inv_ym = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
            AND e212d_1.dec_flg        = c_inv_st_true                              -- 承認ステータス
        LEFT OUTER JOIN
          c_e212d  e212d_2            -- <棚卸在庫（今月）>
          ON    e212d_2.ccn            = data_key.ccn                               -- 会社コード
            AND e212d_2.budget_group   = data_key.budget_group                      -- 予算単位コード
            AND e212d_2.item           = data_key.item                              -- 品目
            AND e212d_2.revision       = data_key.revision                          -- 版数
            AND e212d_2.inv_ym         = x_ym                                       -- 棚卸年月（処理対象年月）
            --AND e212d_2.dec_flg        = c_inv_st_true                              -- 承認ステータス
        LEFT OUTER JOIN
          c_e212d  e212d_3            -- <棚卸在庫（前月）>
          ON    e212d_3.ccn            = data_key.ccn                               -- 会社コード
            AND e212d_3.budget_group   = a120d.div_dtl_no                           -- 振替元予算単位コード
            AND e212d_3.item           = data_key.item                              -- 品目
            AND e212d_3.revision       = data_key.revision                          -- 版数
            AND e212d_3.inv_ym = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
            AND e212d_3.dec_flg        = c_inv_st_true                              -- 承認ステータス
        LEFT OUTER JOIN
          c_e212d  e212d_4            -- <棚卸在庫（今月）>
          ON    e212d_4.ccn            = data_key.ccn                               -- 会社コード
            AND e212d_4.budget_group   = a120d.div_dtl_no                           -- 振替元予算単位コード
            AND e212d_4.item           = data_key.item                              -- 品目
            AND e212d_4.revision       = data_key.revision                          -- 版数
            AND e212d_4.inv_ym         = x_ym                                       -- 棚卸年月（処理対象年月）
            --AND e212d_4.dec_flg        = c_inv_st_true                              -- 承認ステータス
        LEFT OUTER JOIN 
          ( SELECT
                e221d.ccn                                                           -- 会社コード
              , e221d.budget_group                                                  -- 予算単位コード
              --, e221d.item AS proc_item                                             -- 仕掛品目
              --, e221d.revision AS proc_revision                                     -- 仕掛版数
              , e221d.comp_item AS item                                             -- 品目
              , e221d.comp_revision AS revision                                     -- 版数
              , SUM( e221d.proc_total_qty) AS proc_total_qty                        -- 仕掛総生産数
              , SUM( e221d.consumption_qty) AS consumption_qty                      -- 消費数
              --, e221d.comp_qty AS comp_qty                                          -- 員数
              --, ROUND( AVG(e221d.comp_qty), 4 ) AS comp_qty                         -- 員数
              , ROUND( AVG(e221d.comp_qty), 8 ) AS comp_qty                         -- 員数
            FROM
              c_e221d  e221d          -- <生産実績材料>
            WHERE
                  e221d.ccn              = x_ccn                                    -- 会社コード
              AND e221d.budget_group     = x_budget_group                           -- 予算単位コード
              AND TO_CHAR( e221d.prod_date, 'YYYYMM') = x_ym                        -- 生産日の年月
            GROUP BY
                e221d.ccn
              , e221d.budget_group
              --, e221d.item
              --, e221d.revision
              , e221d.comp_item
              , e221d.comp_revision
              --, e221d.comp_qty
          ) e221d_a
          ON
                e221d_a.ccn            = data_key.ccn                               -- 会社コード
            AND e221d_a.budget_group   = data_key.budget_group                      -- 予算単位コード
            AND e221d_a.item           = data_key.item                              -- 品目
            AND e221d_a.revision       = data_key.revision                          -- 版数
        --LEFT OUTER JOIN
        --  c_e227d  e227d_3            -- <不良ロス実績材料>
        --  ON    e227d_3.ccn            = data_key.ccn                               -- 会社コード
        --    AND e227d_3.budget_group   = data_key.budget_group                      -- 予算単位コード
        --    AND e227d_3.comp_item      = data_key.item                              -- 品目
        --    AND e227d_3.comp_revision  = data_key.revision                          -- 版数
        --    AND TO_CHAR( e227d_3.prod_date, 'YYYYMM') = x_ym                        -- 生産日の年月
        --    AND e227d_3.good_out_large_class IN (   c_good_out_make_quo
        --                                          , c_good_out_make_fnc
        --                                          , c_good_out_make_bad)            -- 良品外大区分
        --LEFT OUTER JOIN 
        --  ( SELECT
        --        e221d.ccn                                                           -- 会社コード
        --      , e221d.budget_group                                                  -- 予算単位コード
        --      , e221d.comp_item                                                     -- 品目
        --      , e221d.comp_revision                                                 -- 版数
        --      , SUM( e206d_a.defect_loss_qty) AS defect_loss_qty                    -- 仕掛不良ロス数
        --    FROM
        --      c_e221d  e221d          -- <生産実績材料>
        --      LEFT OUTER JOIN
        --        ( SELECT
        --              e206d.ccn                                                     -- 会社コード
        --            , e206d.budget_group                                            -- 予算単位コード
        --            , e206d.line                                                    -- ラインコード
        --            , e206d.item                                                    -- 品目
        --            , e206d.revision                                                -- 版数
        --            , e206d.prod_date                                               -- 生産日
        --            , NVL( e206d.loss_defect_qty, 0) AS defect_loss_qty             -- 仕掛不良ロス数
        --          FROM
        --            c_e206d  e206d   -- <不良ロス実績>
        --          WHERE
        --                TO_CHAR( e206d.prod_date, 'YYYYMM') = x_ym                  -- 生産日の年月
        --            AND e206d.good_out_large_class IN (   c_good_out_make_quo
        --                                                , c_good_out_make_fnc
        --                                                , c_good_out_make_bad)      -- 良品外大区分
        --        )e206d_a
        --        ON    
        --              e206d_a.ccn             = e221d.ccn                           -- 会社コード
        --          AND e206d_a.budget_group    = e221d.budget_group                  -- 予算単位コード
        --          AND e206d_a.line            = e221d.line                          -- ラインコード
        --          AND e206d_a.item            = e221d.item                          -- 品目
        --          AND e206d_a.revision        = e221d.revision                      -- 版数
        --          AND e206d_a.prod_date       = e221d.prod_date                     -- 生産日
        --    GROUP BY
        --        e221d.ccn                                                           -- 会社コード
        --      , e221d.budget_group                                                  -- 予算単位コード
        --      , e221d.comp_item                                                     -- 品目
        --      , e221d.comp_revision                                                 -- 版数
        --  ) e221d_b
        --  ON
        --        e221d_b.ccn            = data_key.ccn                               -- 会社コード
        --    AND e221d_b.budget_group   = data_key.budget_group                      -- 予算単位コード
        --    AND e221d_b.comp_item      = data_key.item                              -- 品目
        --    AND e221d_b.comp_revision  = data_key.revision                          -- 版数
        LEFT OUTER JOIN 
          ( SELECT
                c206d_1.xfer_ccn                                                    -- 相手先会社コード
              , c206d_1.xfer_budget_group                                           -- 相手先予算単位コード
              , c206d_1.item                                                        -- 品目
              , c206d_1.revision                                                    -- 版数
              , SUM( c206d_1.buy_qty) AS buy_qty                                    -- 出庫移動数
            FROM
              c_c206d  c206d_1        -- <peve入出庫履歴（出庫移動）>
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              INNER JOIN
              loc  loc_3    -- <ロケーション>
                ON
                      loc_3.ccn      = c206d_1.xfer_ccn                             -- 会社コード
                  AND loc_3.mas_loc  = c206d_1.xfer_mas_loc                         -- マスタロケーション
                  AND loc_3.location = c206d_1.xfer_location                        -- ロケーション
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            WHERE
                  c206d_1.xfer_ccn          = x_ccn                                 -- 会社コード
              AND c206d_1.xfer_budget_group = x_budget_group                        -- 予算単位コード
              AND TO_CHAR( c206d_1.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付の年月
              AND c206d_1.reason            = c_reason_move_out                     -- 理由（出庫移動）
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              AND SUBSTR(loc_3.user_alpha1, 1, 2) = c_mate_area                     -- ロケーション区分(材料置き場)
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            GROUP BY
                c206d_1.xfer_ccn  
              , c206d_1.xfer_budget_group
              , c206d_1.item
              , c206d_1.revision
          ) c206d_a
          ON
                c206d_a.xfer_ccn          = data_key.ccn                            -- 相手先会社コード
            AND c206d_a.xfer_budget_group = data_key.budget_group                   -- 相手先予算単位コード
            AND c206d_a.item              = data_key.item                           -- 品目
            AND c206d_a.revision          = data_key.revision                       -- 版数
        LEFT OUTER JOIN 
          ( SELECT
                c206d_6.xfer_ccn                                                    -- 相手先会社コード
              , c206d_6.xfer_budget_group                                           -- 相手先予算単位コード
              , c206d_6.item                                                        -- 品目
              , c206d_6.revision                                                    -- 版数
              , SUM( c206d_6.buy_qty) AS buy_qty                                    -- 出庫移動数
            FROM
              c_c206d  c206d_6        -- <peve入出庫履歴（出庫移動/振替元予算単位）>
              LEFT OUTER JOIN
                c_a120d  a120d_2            -- <区分明細マスタ>
                ON    a120d_2.ccn           = c206d_6.ccn                           -- 会社コード
                  AND a120d_2.div_no        = c_budget_div_no                       -- 区分コード
                  AND a120d_2.free_alpha1   = x_budget_group                        -- 自由英字１（振替先予算単位コード）
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              INNER JOIN
              loc  loc_4    -- <ロケーション>
                ON
                      loc_4.ccn      = c206d_6.xfer_ccn                             -- 会社コード
                  AND loc_4.mas_loc  = c206d_6.xfer_mas_loc                         -- マスタロケーション
                  AND loc_4.location = c206d_6.xfer_location                        -- ロケーション
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            WHERE
                  c206d_6.xfer_ccn          = x_ccn                                 -- 会社コード
              AND c206d_6.xfer_budget_group = a120d_2.div_dtl_no                    -- 振替元予算単位コード
              AND TO_CHAR( c206d_6.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付の年月
              AND c206d_6.reason     = c_reason_move_out                            -- 理由（出庫移動）
              /* 2015-04-16  FW)YONEYAMA  add-start     V1.006 */
              AND SUBSTR(loc_4.user_alpha1, 1, 2) = c_mate_area                     -- ロケーション区分(材料置き場)
              /* 2015-04-16  FW)YONEYAMA  add-end       V1.006 */
            GROUP BY
                c206d_6.xfer_ccn  
              , c206d_6.xfer_budget_group
              , c206d_6.item
              , c206d_6.revision
          ) c206d_f
          ON
                c206d_f.xfer_ccn          = data_key.ccn                            -- 相手先会社コード
            AND c206d_f.xfer_budget_group = a120d.div_dtl_no                        -- 振替元予算単位コード
            AND c206d_f.item              = data_key.item                           -- 品目
            AND c206d_f.revision          = data_key.revision                       -- 版数
        LEFT OUTER JOIN 
          ( SELECT
                c206d_7.ccn                                                           -- 会社コード
              , c206d_7.budget_group                                                  -- 予算単位コード
              , c206d_7.item                                                          -- 品目
              , c206d_7.revision                                                      -- 版数
              , SUM( c206d_7.buy_qty) AS buy_qty                                      -- 材料消費取消数(材料消費戻し数)
            FROM
              c_c206d  c206d_7       -- <peve入出庫履歴（材料消費取消）>
            WHERE
                  c206d_7.ccn          = x_ccn                                        -- 会社コード
              AND c206d_7.budget_group = x_budget_group                               -- 予算単位コード
              AND TO_CHAR( c206d_7.posting_date, 'YYYYMM') = x_ym                     -- 入出庫日付
              /* 2015-06-01  FW)YONEYAMA  update-start  V1.007 */
              --AND c206d_7.reason       = c_reason_consumption_del
              AND c206d_7.reason      IN ( c_reason_consumption_del, c_reason_item_return )    -- 理由（材料消費取消・材料消費戻し）
              /* 2015-06-01  FW)YONEYAMA  update-end    V1.007 */
            GROUP BY
                c206d_7.ccn                                                           -- 会社コード
              , c206d_7.budget_group                                                  -- 予算単位コード
              , c206d_7.item                                                          -- 品目
              , c206d_7.revision                                                      -- 版数
          ) c206d_g
          ON
                c206d_g.ccn                 = data_key.ccn                            -- 会社コード
            AND c206d_g.budget_group        = data_key.budget_group                   -- 予算単位コード
            AND c206d_g.item                = data_key.item                           -- 品目
            AND c206d_g.revision            = data_key.revision                       -- 版数
       /* 2015-04-09  FW)YONEYAMA  update-start  V1.005 */
       --LEFT OUTER JOIN 
       --  ( SELECT
       --        c206d_2.ccn                                                         -- 会社コード
       --      , c206d_2.budget_group                                                -- 予算単位コード
       --      , c206d_2.item                                                        -- 品目
       --      , c206d_2.revision                                                    -- 版数
       --      , SUM( c206d_2.buy_qty) AS buy_qty                                    -- 材料の振替出庫数
       --    FROM
       --      c_c206d  c206d_2        -- <peve入出庫履歴（材料の振替）>
       --      INNER JOIN
       --        loc        -- <ロケーション>
       --        ON
       --              loc.ccn      = c206d_2.ccn                     -- 会社コード
       --          AND loc.mas_loc  = c206d_2.mas_loc                 -- マスタロケーション
       --          AND loc.location = c206d_2.location                -- ロケーション
       --          AND SUBSTR(loc.user_alpha1, 1 , 2) = c_mate_area   -- ロケーション区分
       --    WHERE
       --          c206d_2.ccn          = x_ccn                                      -- 会社コード
       --      AND c206d_2.budget_group = x_budget_group                             -- 予算単位コード
       --      AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付
       --      AND c206d_2.reason                           = c_reason_trans_issue   -- 理由（材料の振替）
       --    GROUP BY
       --        c206d_2.ccn
       --      , c206d_2.budget_group
       --      , c206d_2.item
       --      , c206d_2.revision
       --  ) c206d_b
       --  ON
       --        c206d_b.ccn            = data_key.ccn                               -- 会社コード
       --    AND c206d_b.budget_group   = data_key.budget_group                      -- 予算単位コード
       --    AND c206d_b.item           = data_key.item                              -- 品目
       --    AND c206d_b.revision       = data_key.revision                          -- 版数
       -- LEFT OUTER JOIN 
       --   ( SELECT
       --         c206d_3.ccn                                                         -- 会社コード
       --       , c206d_3.budget_group                                                -- 予算単位コード
       --       , c206d_3.item                                                        -- 品目
       --       , c206d_3.revision                                                    -- 版数
       --       , SUM( NVL( c206d_3.buy_qty, 0)) AS cancel_buy_qty                    -- 材料の振替出庫取消数
       --     FROM
       --       c_c206d  c206d_3        -- <peve入出庫履歴（材料の振替取消）>
       --       INNER JOIN
       --         loc        -- <ロケーション>
       --         ON
       --               loc.ccn      = c206d_3.ccn                     -- 会社コード
       --           AND loc.mas_loc  = c206d_3.mas_loc                 -- マスタロケーション
       --           AND loc.location = c206d_3.location                -- ロケーション
       --           AND SUBSTR(loc.user_alpha1, 1 , 2) = c_mate_area   -- ロケーション区分
       --     WHERE
       --           c206d_3.ccn          = x_ccn                                      -- 会社コード
       --       AND c206d_3.budget_group = x_budget_group                             -- 予算単位コード
       --       AND TO_CHAR( c206d_3.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付
       --       AND c206d_3.reason                           = c_reason_cancel        -- 理由（材料の振替取消）
       --     GROUP BY
       --         c206d_3.ccn
       --       , c206d_3.budget_group
       --       , c206d_3.item
       --       , c206d_3.revision
       --   ) c206d_d
       --   ON
       --         c206d_d.ccn            = data_key.ccn                               -- 会社コード
       --     AND c206d_d.budget_group   = data_key.budget_group                      -- 予算単位コード
       --     AND c206d_d.item           = data_key.item                              -- 品目
       --     AND c206d_d.revision       = data_key.revision                          -- 版数
       -- LEFT OUTER JOIN 
       --   ( SELECT
       --         c206d_4.ccn                                                         -- 会社コード
       --       , c206d_4.budget_group                                                -- 予算単位コード
       --       , c206d_4.item                                                        -- 品目
       --       , c206d_4.revision                                                    -- 版数
       --       , SUM( c206d_4.buy_qty) AS buy_qty                                    -- 材料の振替移動数
       --       --, SUM( NVL( c206d_5.buy_qty, 0)) AS cancel_buy_qty                    -- 材料の振替移動取消数
       --     FROM
       --       c_c206d  c206d_4        -- <peve入出庫履歴（材料の移動-出庫数）>
       --       INNER JOIN
       --         loc        -- <ロケーション>
       --         ON
       --               loc.ccn      = c206d_4.ccn                     -- 会社コード
       --           AND loc.mas_loc  = c206d_4.mas_loc                 -- マスタロケーション
       --           AND loc.location = c206d_4.location                -- ロケーション
       --           AND SUBSTR(loc.user_alpha1, 1 , 2) = c_mate_area   -- ロケーション区分
       --       --LEFT OUTER JOIN 
       --       --  c_c206d  c206d_5      -- <peve入出庫履歴（材料の移動取消数）>
       --       --  ON    c206d_5.ccn                          = c206d_4.ccn            -- 会社コード
       --       --    AND c206d_5.budget_group                 = c206d_4.budget_group   -- 予算単位コード
       --       --    AND c206d_5.move_tkt_num                 = c206d_4.move_tkt_num   -- 移動チケット番号
       --       --    AND c206d_5.reason                       = c_reason_cancel        -- 理由（材料の振替取消）
       --     WHERE
       --           c206d_4.ccn          = x_ccn                                      -- 会社コード
       --       AND c206d_4.budget_group = x_budget_group                             -- 予算単位コード
       --       AND TO_CHAR( c206d_4.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付
       --       AND c206d_4.reason                           = c_reason_move_issue    -- 理由（材料の移動）
       --     GROUP BY
       --         c206d_4.ccn
       --       , c206d_4.budget_group
       --       , c206d_4.item
       --       , c206d_4.revision
       --   ) c206d_c
       --   ON
       --         c206d_c.ccn            = data_key.ccn                               -- 会社コード
       --     AND c206d_c.budget_group   = data_key.budget_group                      -- 予算単位コード
       --     AND c206d_c.item           = data_key.item                              -- 品目
       --     AND c206d_c.revision       = data_key.revision                          -- 版数
       -- LEFT OUTER JOIN 
       --   ( SELECT
       --         c206d_5.xfer_ccn                                                    -- 会社コード
       --       , c206d_5.xfer_budget_group                                           -- 予算単位コード
       --       , c206d_5.item                                                        -- 品目
       --       , c206d_5.revision                                                    -- 版数
       --       , SUM( c206d_5.buy_qty) AS buy_qty                                    -- 材料の振替移動数
       --     FROM
       --       c_c206d  c206d_5        -- <peve入出庫履歴（材料の移動-入庫数）>
       --       INNER JOIN
       --         loc        -- <ロケーション>
       --         ON
       --               loc.ccn      = c206d_5.xfer_ccn                -- 会社コード
       --           AND loc.mas_loc  = c206d_5.xfer_mas_loc            -- マスタロケーション
       --           AND loc.location = c206d_5.xfer_location           -- ロケーション
       --           AND SUBSTR(loc.user_alpha1, 1 , 2) = c_mate_area   -- ロケーション区分
       --     WHERE
       --           c206d_5.xfer_ccn          = x_ccn                                 -- 会社コード
       --       AND c206d_5.xfer_budget_group = x_budget_group                        -- 予算単位コード
       --       AND TO_CHAR( c206d_5.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付
       --       AND c206d_5.reason            = c_reason_move_issue                   -- 理由（材料の移動）
       --     GROUP BY
       --         c206d_5.xfer_ccn
       --       , c206d_5.xfer_budget_group
       --       , c206d_5.item
       --       , c206d_5.revision
       --   ) c206d_e
       --   ON
       --         c206d_e.xfer_ccn          = data_key.ccn                            -- 会社コード
       --     AND c206d_e.xfer_budget_group = data_key.budget_group                   -- 予算単位コード
       --     AND c206d_e.item              = data_key.item                           -- 品目
       --     AND c206d_e.revision          = data_key.revision                       -- 版数
       LEFT OUTER JOIN 
        ( SELECT
              c206d_2.ccn                                                           -- 会社コード
            , c206d_2.budget_group                                                  -- 予算単位コード
            , c206d_2.item                                                          -- 品目
            , c206d_2.revision                                                      -- 版数
            , SUM( CASE WHEN SUBSTR( c206d_2.reason, 1, 2) = c_reason_cancel
                     THEN  c206d_2.buy_qty
                     ELSE  0
                   END
                 )        AS cancel_buy_qty                                         -- 材料の振替取消
            , SUM( CASE WHEN SUBSTR( c206d_2.reason, 1, 2) = c_reason_trans_issue
                     THEN  c206d_2.buy_qty
                     ELSE  0
                   END
                 )        AS trans_issue_qty                                        -- 材料の振替消費
            , SUM( CASE WHEN SUBSTR( c206d_2.reason, 1, 2) = c_reason_move_issue
                     THEN  c206d_2.buy_qty
                     ELSE  0
                   END
                 )        AS move_issue_qty                                         -- 材料の振替移動(出庫)
          FROM
            c_c206d  c206d_2       -- <peve入出庫履歴（振替入力/予算単位基準）>
            INNER JOIN
              loc  loc_1    -- <ロケーション>
                ON
                      loc_1.ccn      = c206d_2.ccn                     -- 会社コード
                  AND loc_1.mas_loc  = c206d_2.mas_loc                 -- マスタロケーション
                  AND loc_1.location = c206d_2.location                -- ロケーション
                  AND SUBSTR(loc_1.user_alpha1, 1, 2) = c_mate_area    -- ロケーション区分(材料置き場)
          WHERE
                c206d_2.ccn          = x_ccn                                        -- 会社コード
            AND c206d_2.budget_group = x_budget_group                               -- 予算単位コード
            AND TO_CHAR( c206d_2.posting_date, 'YYYYMM') = x_ym                     -- 入出庫日付
            AND SUBSTR( c206d_2.reason, 1, 2) IN (   c_reason_cancel                -- 理由の先頭２文字
                                                   , c_reason_trans_issue
                                                   , c_reason_move_issue
                                                 )
          GROUP BY
              c206d_2.ccn                                                           -- 会社コード
            , c206d_2.budget_group                                                  -- 予算単位コード
            , c206d_2.item                                                          -- 品目
            , c206d_2.revision                                                      -- 版数
        ) c206d_b
        ON
              c206d_b.ccn                 = data_key.ccn                            -- 会社コード
          AND c206d_b.budget_group        = data_key.budget_group                   -- 予算単位コード
          AND c206d_b.item                = data_key.item                           -- 品目
          AND c206d_b.revision            = data_key.revision                       -- 版数
        LEFT OUTER JOIN 
        (  SELECT
                c206d_3.xfer_ccn                                                    -- 会社コード
              , c206d_3.xfer_budget_group                                           -- 予算単位コード
              , c206d_3.item                                                        -- 品目
              , c206d_3.revision                                                    -- 版数
              , SUM( c206d_3.buy_qty ) AS move_issue_qty_in                         -- 材料の振替移動(入庫)
            FROM
              c_c206d  c206d_3        -- <peve入出庫履歴（振替入力/相手先予算単位基準）>
              INNER JOIN
                loc  loc_2    -- <ロケーション>
                ON
                      loc_2.ccn      = c206d_3.xfer_ccn                -- 会社コード
                  AND loc_2.mas_loc  = c206d_3.xfer_mas_loc            -- マスタロケーション
                  AND loc_2.location = c206d_3.xfer_location           -- ロケーション
                  AND SUBSTR(loc_2.user_alpha1, 1 , 2) = c_mate_area   -- ロケーション区分
            WHERE
                  c206d_3.xfer_ccn          = x_ccn                                 -- 会社コード
              AND c206d_3.xfer_budget_group = x_budget_group                        -- 予算単位コード
              AND TO_CHAR( c206d_3.posting_date, 'YYYYMM') = x_ym                   -- 入出庫日付
              AND SUBSTR( c206d_3.reason, 1, 2) =  c_reason_move_issue              -- 理由の先頭２文字
            GROUP BY
                c206d_3.xfer_ccn
              , c206d_3.xfer_budget_group
              , c206d_3.item
              , c206d_3.revision
          ) c206d_c
          ON
                c206d_c.xfer_ccn          = data_key.ccn                            -- 会社コード
            AND c206d_c.xfer_budget_group = data_key.budget_group                   -- 予算単位コード
            AND c206d_c.item              = data_key.item                           -- 品目
            AND c206d_c.revision          = data_key.revision                       -- 版数
        /* 2015-04-09  FW)YONEYAMA  update-end    V1.005 */
        LEFT OUTER JOIN
          ( SELECT
                e227d_1.ccn
              , e227d_1.budget_group
              , e227d_1.comp_item
              , e227d_1.comp_revision
              , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_quo
                          THEN e227d_1.loss_defect_qty
                     ELSE 0 END) AS quality_loss_qty                                -- 工程抜取ロス数
              , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_fnc
                          THEN e227d_1.loss_defect_qty
                     ELSE 0 END) AS function_loss_qty                               -- 工程ロス数
              , SUM( CASE WHEN e227d_1.good_out_large_class = c_good_out_mate_bad
                          THEN e227d_1.loss_defect_qty
                     ELSE 0 END) AS defect_loss_qty                                 -- 不良ロス数
            FROM
              c_e227d  e227d_1          -- <不良ロス実績材料>
            WHERE
                  e227d_1.ccn          = x_ccn                                      -- 会社コード
              AND e227d_1.budget_group = x_budget_group                             -- 予算単位コード
              AND TO_CHAR( e227d_1.prod_date, 'YYYYMM') = x_ym                      -- 生産日の年月
              AND e227d_1.good_out_large_class IN (   c_good_out_mate_quo
                                                    , c_good_out_mate_fnc
                                                    , c_good_out_mate_bad)          -- 良品外区分(工程抜取ロス・工程ロス・不良ロス)
            GROUP BY
                e227d_1.ccn
              , e227d_1.budget_group
              , e227d_1.comp_item
              , e227d_1.comp_revision
          ) e227d_a
          ON
                e227d_a.ccn            = data_key.ccn                               -- 会社コード
            AND e227d_a.budget_group   = data_key.budget_group                      -- 予算単位コード
            AND e227d_a.comp_item      = data_key.item                              -- 品目
            AND e227d_a.comp_revision  = data_key.revision                          -- 版数
        LEFT OUTER JOIN 
          ( SELECT
                e227d_2.ccn
              , e227d_2.budget_group
              , e227d_2.comp_item
              , e227d_2.comp_revision
              , SUM( CASE WHEN e227d_2.good_out_large_class = c_good_out_mate_quo
                          THEN e227d_2.loss_defect_qty
                     ELSE 0 END) AS quality_loss_qty                                -- 工程抜取ロス数
              , SUM( CASE WHEN e227d_2.good_out_large_class = c_good_out_mate_fnc
                          THEN e227d_2.loss_defect_qty
                     ELSE 0 END) AS function_loss_qty                               -- 工程ロス数
              , SUM( CASE WHEN e227d_2.good_out_large_class = c_good_out_mate_bad
                          THEN e227d_2.loss_defect_qty
                     ELSE 0 END) AS defect_loss_qty                                 -- 不良ロス数
            FROM
              c_e227d  e227d_2          -- <不良ロス実績材料>
              LEFT OUTER JOIN
                c_a120d  a120d_3            -- <区分明細マスタ>
                ON    a120d_3.ccn           = e227d_2.ccn                           -- 会社コード
                  AND a120d_3.div_no        = c_budget_div_no                       -- 区分コード
                  AND a120d_3.free_alpha1   = x_budget_group                        -- 自由英字１（振替先予算単位コード）
            WHERE
                  e227d_2.ccn          = x_ccn                                      -- 会社コード
              AND e227d_2.budget_group = a120d_3.div_dtl_no                         -- 予算単位コード(振替元予算単位）
              AND TO_CHAR( e227d_2.prod_date, 'YYYYMM') = x_ym                      -- 生産日の年月
              AND e227d_2.good_out_large_class IN (   c_good_out_mate_quo
                                                    , c_good_out_mate_fnc
                                                    , c_good_out_mate_bad)          -- 良品外区分(工程抜取ロス・工程ロス・不良ロス)
            GROUP BY
                e227d_2.ccn
              , e227d_2.budget_group
              , e227d_2.comp_item
              , e227d_2.comp_revision
          ) e227d_b
          ON
                e227d_b.ccn            = data_key.ccn                               -- 会社コード
            AND e227d_b.budget_group   = a120d.div_dtl_no                           -- 予算単位コード(振替元予算単位）
            AND e227d_b.comp_item      = data_key.item                              -- 品目
            AND e227d_b.comp_revision  = data_key.revision                          -- 版数
        INNER JOIN                    -- <ゾーンコードの取得>
          ( SELECT DISTINCT
                a116d_data.ccn                                                      -- 会社コード
              , a116d_data.budget_group                                             -- 予算単位コード
              , a116d_data.zone_cd                                                  -- ゾーンコード
            FROM 
              ( SELECT
                    a116d.ccn                                                       -- 会社コード
                  , a116d.budget_group                                              -- 予算単位コード
                  , a116d.zone_cd                                                   -- ゾーンコード
                  , a116d.effbeg_date                                               -- 有効開始日
                  , MAX( a116d.effbeg_date )                                        -- 有効開始日（システム日付の直近日）
                   OVER ( PARTITION BY   a116d.ccn
                                       , a116d.budget_group
                                       , a116d.zone_cd
                        ) AS max_date
                FROM 
                  c_x113d  x113d      -- <予算単位>
                  /* 2015-01-09  FW)YONEYAMA  update-start  V1.002 */
                  --LEFT OUTER JOIN
                  --  c_a116d  a116d    -- <ゾーン予算単位紐付マスタ>
                  --  ON
                  --          x113d.ccn                      = a116d.ccn              -- 会社コード
                  --      AND x113d.budget_group             = a116d.budget_group     -- 予算単位コード
                  --      AND a116d.effbeg_date             <= g_peve_date            -- 有効開始日
                  INNER JOIN
                    ( SELECT
                          a116d.ccn
                        , a116d.budget_group
                        , a116d.zone_cd
                        , a116d.effbeg_date
                      FROM
                        c_a116d  a116d    -- <ゾーン予算単位紐付マスタ>
                      WHERE 
                            a116d.budget_group   = x_budget_group         -- 予算単位コード
                        AND a116d.effbeg_date   <= g_peve_date            -- 有効開始日
                        AND a116d.zone_cd   NOT IN ( SELECT x107d.code_key2
                                                       FROM c_x107d  x107d
                                                      WHERE x107d.ccn       = x_ccn                 -- 会社コード
                                                        AND x107d.mas_loc   = c_mas_loc_all         -- マスタロケーション
                                                        AND x107d.code_key1 = c_zone_not_subject    -- コードキー1
                                                   ) 
                   ) a116d
                   ON
                         a116d.ccn                      = x113d.ccn              -- 会社コード
                     AND a116d.budget_group             = x113d.budget_group     -- 予算単位コード
                  /* 2015-01-09  FW)YONEYAMA  update-end    V1.002 */
              ) a116d_data
              /* 2015-01-09  FW)YONEYAMA  delete-start  V1.002 */
              --INNER JOIN
              --  c_x107d  x107d        -- <汎用マスタ>
              --  ON
              --        x107d.ccn        = a116d_data.ccn                             -- 会社コード
              --    AND x107d.mas_loc    = c_mas_loc_all                              -- マスタロケーション
              --    AND x107d.code_key1  = c_zone_not_subject                         -- コードキー1
              /* 2015-01-09  FW)YONEYAMA  delete-end    V1.002 */
            WHERE
                  effbeg_date          = max_date                                   -- 有効開始日
              /* 2015-01-09  FW)YONEYAMA  delete-start  V1.002 */
              --AND zone_cd         NOT IN ( x107d.code_key2 )                        -- コードキー２（出庫対象外ゾーン）
              /* 2015-01-09  FW)YONEYAMA  delete-end    V1.002 */
            GROUP BY
                a116d_data.ccn                                                      -- 会社コード
              , a116d_data.budget_group                                             -- 予算単位コード
              , a116d_data.zone_cd                                                  -- ゾーンコード
          ) zone
          ON
                zone.ccn               = data_key.ccn                               -- 会社コード
            AND zone.budget_group      = data_key.budget_group                      -- 予算単位コード
        INNER JOIN
          c_a114d  a114d              -- <ゾーンマスタ>
          ON
                a114d.ccn              = data_key.ccn                               -- 会社コード
            AND a114d.zone_cd          = zone.zone_cd                               -- ゾーンコード
        INNER JOIN  
          c_x113d  x113d              -- <予算単位>
          ON
                x113d.ccn              = data_key.ccn                               -- 会社コード
            AND x113d.budget_group     = data_key.budget_group                      -- 予算単位コード
        INNER JOIN  
          mas_loc  m_loc              -- <マスタロケーション>
          ON
                 m_loc.ccn             = x113d.ccn                                  -- 会社コード
             AND m_loc.mas_loc         = x113d.mas_loc                              -- マスタロケーション
        INNER JOIN
          item_ccn  item_c_1          -- <品目マスタ>
          ON
                item_c_1.ccn           = data_key.ccn                               -- 会社コード
            AND item_c_1.item          = data_key.item                              -- 品目
            AND item_c_1.revision      = data_key.revision                          -- 版数
        --LEFT OUTER JOIN
        --  um_itm_s  um_itm            -- <品目単位換算マスタ>
        --  ON
        --        um_itm.item            = item_c_1.item                              -- 品目
        --    AND um_itm.revision        = item_c_1.revision                          -- 版数
        --    AND um_itm.um_itm_in       = item_c_1.buy_um                            -- 変換元単位
        --    AND um_itm.um_itm_out      = item_c_1.stock_um                          -- 変換先単位
        --LEFT OUTER JOIN
        --  um_gen_s  um_gen            -- <一般単位換算マスタ>
        --  ON
        --        um_gen.um_in           = item_c_1.buy_um                            -- 変換元単位
        --    AND um_gen.um_out          = item_c_1.stock_um                          -- 変換先単位
        INNER JOIN  
          item  itm                   -- <品目カタログ>
          ON
                itm.item               = data_key.item                              -- 品目
            AND itm.revision           = data_key.revision                          -- 版数
      GROUP BY
          data_key.ccn                                                              -- 会社コード
        , data_key.budget_group                                                     -- 予算単位コード
        , data_key.item                                                             -- 品目
        , data_key.revision                                                         -- 版数
        , x113d.budget_group_name                                                   -- 予算単位名
        , x113d.mas_loc                                                             -- マスタロケーション
        , m_loc.mloc_desc                                                           -- マスタロケーション名称（工場名）
        , zone.zone_cd                                                              -- ゾーンコード
        , a114d.zone_name                                                           -- ゾーン名
        , itm.description                                                           -- 品名
        , item_c_1.buy_um                                                           -- 購買単位
        , item_c_1.stock_um                                                         -- 在庫単位
        , NVL( e212d_1.inv_qty, c_glovia_default_number)                            -- 前月在庫
        , NVL( e212d_3.inv_qty, c_glovia_default_number)                            -- 振替元予算単位の前月在庫
        , NVL( c206d_a.buy_qty, c_glovia_default_number)                            -- 引受数（出庫移動)
        , NVL( c206d_f.buy_qty, c_glovia_default_number)                            -- 振替元予算単位の引受数（出庫移動)
        , NVL( e227d_a.quality_loss_qty, c_glovia_default_number)                   -- 品質確認ロス数（工程抜取ロス）
        , NVL( e227d_a.function_loss_qty, c_glovia_default_number)                  -- 工程ロス数
        , NVL( e227d_a.defect_loss_qty, c_glovia_default_number)                    -- 不良ロス数
        , NVL( e227d_b.quality_loss_qty, c_glovia_default_number)                   -- 振替先予算単位の品質確認ロス数（工程抜取ロス）
        , NVL( e227d_b.function_loss_qty, c_glovia_default_number)                  -- 振替先予算単位の工程ロス数
        , NVL( e227d_b.defect_loss_qty, c_glovia_default_number)                    -- 振替先予算単位の不良ロス数
        /* 2015-04-09  FW)YONEYAMA  update-start  V1.005 */
        --, NVL( c206d_b.buy_qty, c_glovia_default_number)
        --, NVL( c206d_d.cancel_buy_qty, c_glovia_default_number)
        --, NVL( c206d_c.buy_qty, c_glovia_default_number)
        --, NVL( c206d_e.buy_qty, c_glovia_default_number)
        , NVL( c206d_b.trans_issue_qty  , c_glovia_default_number)                  -- 材料の振替出庫数
        , NVL( c206d_b.cancel_buy_qty   , c_glovia_default_number)                  -- 材料の振替出庫取消数
        , NVL( c206d_b.move_issue_qty   , c_glovia_default_number)                  -- 材料の移動出庫数
        , NVL( c206d_c.move_issue_qty_in, c_glovia_default_number)                  -- 材料の移動入庫数
        /* 2015-04-09  FW)YONEYAMA  update-end    V1.005 */
        , NVL( c206d_g.buy_qty, c_glovia_default_number)                            -- 材料の消費取消
        --, NVL( c206d_c.cancel_buy_qty, c_glovia_default_number)                     -- 材料の移動出庫取消数
        , NVL( e221d_a.consumption_qty, c_glovia_default_number)                    -- 消費数
        , NVL( e212d_2.horyu_qty, c_glovia_default_number)                          -- 保留在庫数
        , NVL( e212d_2.ryohin_qty, c_glovia_default_number)                         -- 良品在庫数
        , NVL( e212d_4.horyu_qty, c_glovia_default_number)                          -- 振替元予算単位の保留在庫数
        , NVL( e212d_4.ryohin_qty, c_glovia_default_number)                         -- 振替元予算単位の良品在庫数
        --, NVL( e221d_a.proc_item, c_glovia_null_string)                             -- 仕掛品目
        --, NVL( e221d_a.proc_revision, c_glovia_null_string)                         -- 仕掛版数
        , NVL( e221d_a.proc_total_qty, c_glovia_default_number)                     -- 仕掛総生産数
        --, NVL( e221d_b.defect_loss_qty, c_glovia_default_number)                    -- 不良ロス仕掛品の仕掛総生産数
        , NVL( e221d_a.comp_qty, c_glovia_default_number)                           -- 員数
        --, CASE WHEN um_itm.um_itm_scalar IS NULL
        --    THEN NVL( um_gen.um_scalar, 0)
        --    ELSE um_itm.um_itm_scalar
        --  END                                                                       -- 換算値
      ORDER BY
          data_key.item ASC                                                         -- 品目
        , data_key.revision ASC                                                     -- 版数
    ;

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn              IN  VARCHAR2
  ) RETURN VARCHAR2;
  
  -- 収支データ作成（材料）処理呼び出し
  FUNCTION fn_mate_balance_main(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- 収支データ作成（材料）処理
  FUNCTION fn_mate_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- 理論在庫・材料収支テーブル登録処理
  FUNCTION fn_add_theorystock_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  -- 材料収支ワークテーブル再作成処理
  PROCEDURE pr_add_mate_balance_work(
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
  
  -- 材料収支ワークテーブル登録処理
  PROCEDURE pr_add_e302d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */
  
  -- 理論在庫テーブル削除処理
  PROCEDURE pr_del_e215d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 材料収支テーブル削除処理
  PROCEDURE pr_del_e217d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 材料収支テーブル登録処理
  PROCEDURE pr_add_e217d(
    p_e217d            IN  c_e217d%ROWTYPE
  );
  
  -- 理論在庫テーブル登録処理
  PROCEDURE pr_add_e215d(
    p_e215d            IN  c_e215d%ROWTYPE
  );
  
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  -- 材料収支・材料収支ワークの比較処理
  PROCEDURE pr_check_mate_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 材料収支・材料収支ワークの差異件数取得処理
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
  
  -- 材料収支ワークテーブル削除処理
  PROCEDURE pr_del_e302d;
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  /* 2017-10-02  FJ)AGATA     add-start     V1.010 */
  -- 製造締後収支差分テーブル登録処理
  PROCEDURE pr_insert_e231d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  /* 2017-10-02  FJ)AGATA     add-end     V1.010 */

/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支表データ作成（材料）（バッチ呼出処理）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0506q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_e0506q_main(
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
  g_active_proc := 'fn_e0506q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.009 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.009 */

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

END fn_e0506q_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 処理対象年月を取得し、収支表データ作成（材料）処理を呼び出す。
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

  -- peve業務日付を再取得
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
    
    -- 収支データ作成（材料）処理呼び出し
    IF fn_mate_balance_main( p_ccn, v_execute_ym, p_budget_group) <> c_ret_code_ok THEN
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
  機能   : 収支データ作成（材料）処理呼び出し
  概要   : パラメタの予算単位コードがない場合は、予算単位コードを検索し、
           収支データ作成（材料）処理を実行する。
  名前   : fn_mate_balance_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_mate_balance_main(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_mate_balance_main';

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
      
      -- 予算単位毎に収支データ作成（材料）処理をする
      IF fn_mate_balance( p_ccn, p_exe_ym, rec.budget_group ) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
      
    END LOOP;
    
  ELSE
    
    -- パラメタの予算単位を元に収支データ作成（材料）処理をする
    IF fn_mate_balance( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
    
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_mate_balance_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支データ作成（材料）処理
  概要   : 理論在庫テーブル削除処理、材料収支テーブル削除処理、
           理論在庫・材料収支テーブル登録処理を実行する。
  名前   : fn_mate_balance
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_mate_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_mate_balance';

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  -- 材料収支ワークテーブル再作成処理
  pr_add_mate_balance_work( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  -- [理論在庫]を削除
  pr_del_e215d( p_ccn, p_exe_ym, p_budget_group );

  -- [材料収支]を削除
  pr_del_e217d( p_ccn, p_exe_ym, p_budget_group );

  -- 理論在庫・材料収支テーブル登録処理
  IF fn_add_theorystock_balance( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
  -- 材料収支・材料収支ワークの比較処理
  pr_check_mate_balance( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_mate_balance;


/* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 材料収支ワークテーブル再作成処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支月締承認テーブルの承認ステータスが"2"(製造承認済)の場合は
           材料収支テーブルのデータを材料収支ワークテーブルに登録する。
  名前   : pr_add_mate_balance_work
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_mate_balance_work(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_mate_balance_work';

  -- 収支月締承認の承認ステータスを取得
  g_balance_appr_st := fn_get_approval_status( p_ccn, p_exe_ym, p_budget_group );

  IF g_balance_appr_st = c_prod_appr_true THEN
    -- 製造承認済の場合のみ材料収支ワークテーブル登録処理を実行
    pr_add_e302d( p_ccn, p_exe_ym, p_budget_group );
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_add_mate_balance_work;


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
  機能   : 材料収支ワークテーブル登録処理
  概要   : 材料収支テーブルのデータを材料収支ワークテーブルに登録する。
  名前   : pr_add_e302d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_e302d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e302d';

  -- [材料収支ワーク]に追加
  INSERT INTO
    c_e302d
  SELECT
    *
  FROM
    c_e217d
  WHERE
        ccn          = p_ccn            -- 会社コード
   AND  ym           = p_exe_ym         -- 年月
   AND  budget_group = p_budget_group   -- 予算単位コード
  ;

  -- 処理結果ログ出力
  g_buffer := '材料収支ワーク　追加件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [材料収支ワーク]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0284, c_message_E0284);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e302d;
/* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */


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
  v_del_count               NUMBER(10);                               -- 削除件数
  v_save_active_proc        CHAR(30);                                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e215d';

  -- [理論在庫]を削除
  DELETE
  FROM c_e215d  e215d
  WHERE e215d.ccn                 = p_ccn                                      -- 会社コード
     AND e215d.budget_group       = p_budget_group                             -- 予算単位コード
     AND e215d.stock_ym           = p_exe_ym                                   -- 在庫年月
     AND e215d.item IN ( SELECT
                           itm_ccn.item                                        -- 品目
                         FROM 
                           item_ccn  itm_ccn       -- <品目マスタ>
                           INNER JOIN
                             c_e215d  e215d
                             ON
                                   e215d.ccn      = itm_ccn.ccn                -- 会社コード
                               AND e215d.item     = itm_ccn.item               -- 品目
                               AND e215d.revision = itm_ccn.revision           -- 版数
                         WHERE 
                           itm_ccn.make          <> c_flg_y                    -- 内作
                       ) 
     AND e215d.revision IN ( SELECT
                               itm_ccn2.revision                               -- 版数
                             FROM 
                               item_ccn  itm_ccn2  -- <品目マスタ>
                             INNER JOIN
                               c_e215d  e215d
                               ON
                                   e215d.ccn      = itm_ccn2.ccn               -- 会社コード
                               AND e215d.item     = itm_ccn2.item              -- 品目
                               AND e215d.revision = itm_ccn2.revision          -- 版数
                             WHERE
                               itm_ccn2.make     <> c_flg_y                    -- 内作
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
  機能   : 材料収支テーブル削除処理
  概要   : 材料収支テーブルを削除する。
  名前   : pr_del_e217d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_del_e217d(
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
  g_active_proc := 'pr_del_e217d';

  -- [材料収支]を削除
  DELETE
    FROM c_e217d
   WHERE ccn                   = p_ccn                                         -- 会社コード
     AND ym                    = p_exe_ym                                      -- 年月
     AND budget_group          = p_budget_group                                -- 予算単位コード
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '材料収支　削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [材料収支]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0240, c_message_E0240);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_e217d;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 理論在庫・材料収支テーブル登録処理
  概要   : 材料収支テーブル登録処理、理論在庫テーブル登録処理を実行する。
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
  v_e217d                   c_e217d%ROWTYPE;                      -- 材料収支テーブルレコード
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
    
    -- 材料収支テーブルのレコード編集
    v_e217d.ccn                      := rec.ccn;                                     -- 会社コード
    v_e217d.ym                       := p_exe_ym;                                    -- 年月
    v_e217d.budget_group             := rec.budget_group;                            -- 予算単位コード
    v_e217d.cost_link_budget_group   := rec.budget_group;                            -- 原価連携予算単位コード
    v_e217d.item                     := rec.item;                                    -- 品目
    v_e217d.revision                 := rec.revision;                                -- 版数
    
    IF EXTRACT( MONTH FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) < 4 THEN                 -- 年度
      v_e217d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) - 1);
    ELSE
      v_e217d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))));
    END IF;
    
    v_e217d.budget_group_name        := rec.budget_group_name;                       -- 予算単位名
    v_e217d.mas_loc                  := rec.mas_loc;                                 -- マスタロケーション
    v_e217d.mas_loc_description      := rec.mloc_desc;                               -- 工場名
    v_e217d.zone_cd                  := rec.zone_cd;                                 -- ゾーンコード
    v_e217d.zone_name                := rec.zone_name;                               -- ゾーン名
    v_e217d.item_description         := rec.description;                             -- 品名
    v_e217d.popular_name             := c_glovia_null_string;                        -- 通称（未設定）
    v_e217d.buy_um                   := rec.buy_um;                                  -- 購買単位
    --v_e217d.lastmon_stock_qty        := rec.lastmon_stock_qty;
    v_e217d.lastmon_stock_qty        :=   rec.lastmon_stock_qty 
                                        + rec.trans_lastmon_stock_qty;               -- 前月在庫数
    v_e217d.total_prod_qty           := c_glovia_default_number;                     -- 総生産数（未設定）
    --v_e217d.acceptance_qty           := rec.acceptance_qty;
    v_e217d.acceptance_qty           :=   rec.acceptance_qty
                                        + rec.trans_acceptance_qty;                  -- 引受数
    v_e217d.quality_loss_qty         :=   rec.quality_loss_qty                       -- 品質確認ロス数
                                        + rec.trans_quality_loss_qty;
    v_e217d.function_loss_qty        :=   rec.function_loss_qty                      -- 工程ロス数
                                        + rec.trans_function_loss_qty;
    v_e217d.defect_qty               :=   rec.defect_loss_qty                        -- 不良数
                                        + rec.trans_defect_loss_qty;
    v_e217d.trans_issue_qty          := rec.trans_issue_qty - rec.calcel_trans_qty;  -- 振替出庫数
    --v_e217d.move_issue_qty           := rec.move_issue_qty - rec.cancel_move_qty;    -- 移動出庫数
    --v_e217d.move_issue_qty           := rec.move_issue_qty;                          -- 移動出庫数
    v_e217d.move_issue_qty           := rec.move_issue_qty - rec.move_issue_qty_in;  -- 移動出庫数(出庫数 - 入庫数)
    v_e217d.delivery_qty             := c_glovia_default_number;                     -- 引渡し数（未設定）
    v_e217d.consumption              :=   rec.consumption_qty                        -- 消費(消費 - 消費取消数)
                                        - rec.consumption_del_qty;
                                        --+ rec.loss_consumption_qty;
    v_e217d.theory_stock_qty         :=   v_e217d.lastmon_stock_qty                  -- 理論在庫数
                                        + v_e217d.acceptance_qty                     -- 計算式：前月在庫数 + 引受数
                                        - (   v_e217d.consumption                    --         -（消費 + 振替出庫数 + 移動出庫数）
                                            + v_e217d.trans_issue_qty                --         -（品質確認ロス数＋工程ロス数＋不良数）
                                            + v_e217d.move_issue_qty
                                          )
                                        - (   v_e217d.quality_loss_qty
                                            + v_e217d.function_loss_qty
                                            + v_e217d.defect_qty
                                          );
    
    v_e217d.reserve_stock_qty        :=   rec.horyu_qty
                                        + rec.trans_horyu_qty;                       -- 保留在庫数
    v_e217d.good_stock_qty           :=   rec.ryohin_qty
                                        + rec.trans_ryohin_qty;                      -- 良品在庫数
    --v_e217d.proc_item                := rec.proc_item;                               -- 仕掛品目
    --v_e217d.proc_revision            := rec.proc_revision;                           -- 仕掛版数
    v_e217d.proc_total_qty           :=   rec.proc_total_qty;                        -- 仕掛総生産数
                                        --+ rec.loss_proc_total_qty;
    v_e217d.comp_qty                 := rec.comp_qty;                                -- 員数
    v_e217d.standard_monomer         := rec.comp_qty;                                -- 基準単量
    
    --IF rec.comp_qty = c_glovia_default_number THEN                                   -- 基準単量
    --  -- 生産実績材料が取得されない場合
    --  v_e217d.standard_monomer       := c_glovia_default_number;
    --ELSIF rec.buy_um = rec.stock_um THEN
    --  -- 購買単位 = 在庫単位
    --  v_e217d.standard_monomer       := rec.comp_qty;
    --ELSE
    --  -- 購買単位 <> 在庫単位
    --  v_e217d.standard_monomer       := ROUND( rec.comp_qty * rec.um_scalar, 4);     -- 員数×換算値
    --END IF;
    
    v_e217d.disp_order               := v_ins_count;                                 -- 表示順
    v_e217d.user_alpha1              := c_glovia_null_string;                        -- ユーザ英字１
    v_e217d.user_alpha2              := c_glovia_null_string;                        -- ユーザ英字２
    v_e217d.user_alpha3              := c_glovia_null_string;                        -- ユーザ英字３
    v_e217d.user_num1                := c_glovia_default_number;                     -- ユーザ数字１
    v_e217d.user_num2                := c_glovia_default_number;                     -- ユーザ数字２
    v_e217d.user_num3                := c_glovia_default_number;                     -- ユーザ数字３
    --v_e217d.user_date                := NULL;
    --v_e217d.user_time                := c_glovia_null_string;
    v_e217d.user_date                := TRUNC( g_bat_start_datetime);                -- ユーザ日付(バッチ処理開始日付)
    v_e217d.user_time                := TO_CHAR( g_bat_start_datetime , 'HH24MISS'); -- ユーザ時間(バッチ処理開始時刻)
    v_e217d.lock_date                := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_e217d.lock_time                := TO_CHAR( SYSDATE , 'HH24MISS');              -- タイムスタンプ時刻
    v_e217d.insert_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_e217d.insert_program           := c_program_name;                              -- データ登録元プログラム
    v_e217d.insert_id                := c_resource_id;                               -- データ登録元リソース
    v_e217d.update_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_e217d.update_program           := c_program_name;                              -- データ更新元プログラム
    v_e217d.update_id                := c_resource_id;                               -- データ更新元リソース
    
    -- 材料収支テーブル登録処理
    pr_add_e217d( v_e217d);
    
    -- 理論在庫テーブルのレコード編集
    v_e215d.ccn                      := rec.ccn;                                     -- 会社コード
    v_e215d.budget_group             := rec.budget_group;                            -- 予算単位コード
    v_e215d.stock_ym                 := p_exe_ym;                                    -- 在庫年月
    v_e215d.item                     := rec.item;                                    -- 品目
    v_e215d.revision                 := rec.revision;                                -- 版数
    v_e215d.qty                      := v_e217d.theory_stock_qty;                    -- 在庫数（仕掛品収支で計算した理論在庫数）
    v_e215d.user_alpha1              := c_glovia_null_string;                        -- ユーザ英字１
    v_e215d.user_alpha2              := c_glovia_null_string;                        -- ユーザ英字２
    v_e215d.user_alpha3              := c_glovia_null_string;                        -- ユーザ英字３
    v_e215d.user_num1                := c_glovia_default_number;                     -- ユーザ数字１
    v_e215d.user_num2                := c_glovia_default_number;                     -- ユーザ数字２
    v_e215d.user_num3                := c_glovia_default_number;                     -- ユーザ数字３
    v_e215d.user_date                := NULL;                                        -- ユーザ日付
    v_e215d.user_time                := c_glovia_null_string;                        -- ユーザ時間
    v_e215d.lock_date                := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_e215d.lock_time                := TO_CHAR( SYSDATE , 'HH24MISS');              -- タイムスタンプ時刻
    v_e215d.insert_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_e215d.insert_program           := c_program_name;                              -- データ登録元プログラム
    v_e215d.insert_id                := c_resource_id;                               -- データ登録元リソース
    v_e215d.update_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_e215d.update_program           := c_program_name;                              -- データ更新元プログラム
    v_e215d.update_id                := c_resource_id;                               -- データ更新元リソース
    
    -- 理論在庫テーブル登録処理
    pr_add_e215d( v_e215d);
    
  END LOOP;
  
  g_buffer := '材料収支テーブル　追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫テーブル　追加件数：' || TO_CHAR( v_ins_count);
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
  機能   : 材料収支テーブル登録処理
  概要   : [材料収支] に１レコード追加する。
  名前   : pr_add_e217d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e216d    :  IN  [材料収支] レコード
*******************************************************************************/
PROCEDURE pr_add_e217d(
  p_e217d     IN  c_e217d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e217d';
  
  -- [材料収支] に１レコード追加
  INSERT INTO c_e217d
    ( ccn                                   -- 会社コード
    , ym                                    -- 年月
    , budget_group                          -- 予算単位コード
    , item                                  -- 品目
    , revision                              -- 版数
    , cost_link_budget_group                -- 原価連携予算単位コード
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
    , total_prod_qty                        -- 総生産数
    , acceptance_qty                        -- 引受数
    , quality_loss_qty                      -- 品質確認ロス数
    , function_loss_qty                     -- 工程ロス数
    , defect_qty                            -- 不良数
    , trans_issue_qty                       -- 振替出庫数
    , move_issue_qty                        -- 移動出庫数
    , delivery_qty                          -- 引渡し数
    , consumption                           -- 消費
    , theory_stock_qty                      -- 理論在庫数
    , reserve_stock_qty                     -- 保留在庫数
    , good_stock_qty                        -- 良品在庫数
    --, proc_item                             -- 仕掛品目
    --, proc_revision                         -- 仕掛版数
    , proc_total_qty                        -- 仕掛総生産数
    , comp_qty                              -- 員数
    , standard_monomer                      -- 基準単量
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
    ( p_e217d.ccn                           -- 会社コード
    , p_e217d.ym                            -- 年月
    , p_e217d.budget_group                  -- 予算単位コード
    , p_e217d.item                          -- 品目
    , p_e217d.revision                      -- 版数
    , p_e217d.cost_link_budget_group        -- 原価連携予算単位コード
    , p_e217d.fiscal_year                   -- 年度
    , p_e217d.budget_group_name             -- 予算単位名
    , p_e217d.mas_loc                       -- マスタロケーション
    , p_e217d.mas_loc_description           -- 工場名
    , p_e217d.zone_cd                       -- ゾーンコード
    , p_e217d.zone_name                     -- ゾーン名
    , p_e217d.item_description              -- 品名
    , p_e217d.popular_name                  -- 通称
    , p_e217d.buy_um                        -- 購買単位
    , p_e217d.lastmon_stock_qty             -- 前月在庫数
    , p_e217d.total_prod_qty                -- 総生産数
    , p_e217d.acceptance_qty                -- 引受数
    , p_e217d.quality_loss_qty              -- 品質確認ロス数
    , p_e217d.function_loss_qty             -- 工程ロス数
    , p_e217d.defect_qty                    -- 不良数
    , p_e217d.trans_issue_qty               -- 振替出庫数
    , p_e217d.move_issue_qty                -- 移動出庫数
    , p_e217d.delivery_qty                  -- 引渡し数
    , p_e217d.consumption                   -- 消費
    , p_e217d.theory_stock_qty              -- 理論在庫数
    , p_e217d.reserve_stock_qty             -- 保留在庫数
    , p_e217d.good_stock_qty                -- 良品在庫数
    --, p_e217d.proc_item                     -- 仕掛品目
    --, p_e217d.proc_revision                 -- 仕掛版数
    , p_e217d.proc_total_qty                -- 仕掛総生産数
    , p_e217d.comp_qty                      -- 員数
    , p_e217d.standard_monomer              -- 基準単量
    , p_e217d.disp_order                    -- 表示順
    , p_e217d.user_alpha1                   -- ユーザ英字１
    , p_e217d.user_alpha2                   -- ユーザ英字２
    , p_e217d.user_alpha3                   -- ユーザ英字３
    , p_e217d.user_num1                     -- ユーザ数字１
    , p_e217d.user_num2                     -- ユーザ数字２
    , p_e217d.user_num3                     -- ユーザ数字３
    , p_e217d.user_date                     -- ユーザ日付
    , p_e217d.user_time                     -- ユーザ時間
    , p_e217d.lock_date                     -- タイムスタンプ日付
    , p_e217d.lock_time                     -- タイムスタンプ時刻
    , p_e217d.insert_dtm                    -- データ登録日時
    , p_e217d.insert_program                -- データ登録元プログラム
    , p_e217d.insert_id                     -- データ登録元リソース
    , p_e217d.update_dtm                    -- データ更新日時
    , p_e217d.update_program                -- データ更新元プログラム
    , p_e217d.update_id                     -- データ更新元リソース
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN

    -- [材料収支]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0193, c_message_E0193);
    g_buffer := '会社コード：' || p_e217d.ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '年月：' || p_e217d.ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_e217d.budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品目：' || p_e217d.item;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_e217d.revision;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e217d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 理論在庫テーブル登録処理
  概要   : [理論在庫]に１レコード追加する。既に存在している場合は在庫数を足して更新する。
  名前   : pr_add_e215d
--------------------------------------------------------------------------------
  パラメタ一覧
     p_ccn            IN  会社コード
     p_exe_ym         IN  処理対象年月
     p_budget_group   IN  予算単位コード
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
  INSERT INTO c_e215d
    ( ccn                                   -- 会社コード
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
  VALUES
    ( p_e215d.ccn                           -- 会社コード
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


/* 2015-09-02  FW)YONEYAMA  add-start     V1.008 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 材料収支・材料収支ワークの比較処理
  概要   : 製造承認済の材料収支テーブルと材料収支ワークテーブルを比較し、
           差異がある場合は、収支月締承認テーブルの収支変更フラグを"1"(差異あり)に更新する。
  名前   : pr_check_mate_balance
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_check_mate_balance(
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
  g_active_proc := 'pr_check_mate_balance';
  
  IF g_balance_appr_st = c_prod_appr_true THEN
    -- 製造承認済の場合のみ材料収支と材料収支ワークテーブルの比較処理を実行
    IF fn_get_difference_data_num( p_ccn, p_exe_ym, p_budget_group ) <> 0 THEN
    
      /* 2017-10-02  FJ)AGATA     add-start     V1.010 */
      -- 製造締後収支差分の登録(収支変更あり)
      pr_insert_e231d( p_ccn, p_exe_ym, p_budget_group );
      /* 2017-10-02  FJ)AGATA     add-end       V1.010 */
      
      -- 収支月締承認の更新(収支変更あり)
      pr_update_e230d( p_ccn, p_exe_ym, p_budget_group );
    END IF;
  END IF;
  
  -- 材料収支ワークテーブルの削除
  pr_del_e302d();
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_check_mate_balance;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 材料収支・材料収支ワークの差異件数取得処理
  概要   : 材料収支テーブルと材料収支ワークテーブルを比較し、差異のある件数を返す。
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
  
  -- 材料収支ワークとの差異件数(材料収支を主に比較)と材料収支との差異件数(材料収支ワークを主に比較)の合計を取得
  SELECT
    work_a.num + work_b.num  INTO v_unmatch_num
  FROM
      ( SELECT   -- 材料収支ワークと差異のあるレコード件数(材料収支ワークに存在しないレコードも含む)
          COUNT(*) AS num
        FROM
          ( SELECT
                a.ccn                       -- 会社コード
              , a.ym                        -- 年月
              , a.budget_group              -- 予算単位コード
              , a.item                      -- 品目
              , a.revision                  -- 版数
              , a.cost_link_budget_group    -- 原価連携予算単位コード
              , a.fiscal_year               -- 年度
              , a.budget_group_name         -- 予算単位名
              , a.mas_loc                   -- マスタロケーション
              , a.mas_loc_description       -- 工場名
              , a.zone_cd                   -- ゾーンコード
              , a.zone_name                 -- ゾーン名
              , a.item_description          -- 品名
              , a.popular_name              -- 通称
              , a.buy_um                    -- 購買単位
              , a.lastmon_stock_qty         -- 前月在庫数
              , a.total_prod_qty            -- 総生産数
              , a.acceptance_qty            -- 引受数
              , a.quality_loss_qty          -- 品質確認ロス数
              , a.function_loss_qty         -- 工程ロス数
              , a.defect_qty                -- 不良数
              , a.trans_issue_qty           -- 振替出庫数
              , a.move_issue_qty            -- 移動出庫数
              , a.delivery_qty              -- 引渡し数
              , a.consumption               -- 消費
              , a.theory_stock_qty          -- 理論在庫数
              , a.reserve_stock_qty         -- 保留在庫数
              , a.good_stock_qty            -- 良品在庫数
              , a.proc_total_qty            -- 仕掛総生産数
              , a.comp_qty                  -- 員数
              , a.standard_monomer          -- 基準単量
              , a.disp_order                -- 表示順
            FROM
              c_e217d  a     -- <材料収支>
            WHERE
                  a.ccn          = p_ccn               -- 会社コード
              AND a.ym           = p_exe_ym            -- 年月
              AND a.budget_group = p_budget_group      -- 予算単位コード
            
            MINUS
            
            SELECT
                b.ccn                       -- 会社コード
              , b.ym                        -- 年月
              , b.budget_group              -- 予算単位コード
              , b.item                      -- 品目
              , b.revision                  -- 版数
              , b.cost_link_budget_group    -- 原価連携予算単位コード
              , b.fiscal_year               -- 年度
              , b.budget_group_name         -- 予算単位名
              , b.mas_loc                   -- マスタロケーション
              , b.mas_loc_description       -- 工場名
              , b.zone_cd                   -- ゾーンコード
              , b.zone_name                 -- ゾーン名
              , b.item_description          -- 品名
              , b.popular_name              -- 通称
              , b.buy_um                    -- 購買単位
              , b.lastmon_stock_qty         -- 前月在庫数
              , b.total_prod_qty            -- 総生産数
              , b.acceptance_qty            -- 引受数
              , b.quality_loss_qty          -- 品質確認ロス数
              , b.function_loss_qty         -- 工程ロス数
              , b.defect_qty                -- 不良数
              , b.trans_issue_qty           -- 振替出庫数
              , b.move_issue_qty            -- 移動出庫数
              , b.delivery_qty              -- 引渡し数
              , b.consumption               -- 消費
              , b.theory_stock_qty          -- 理論在庫数
              , b.reserve_stock_qty         -- 保留在庫数
              , b.good_stock_qty            -- 良品在庫数
              , b.proc_total_qty            -- 仕掛総生産数
              , b.comp_qty                  -- 員数
              , b.standard_monomer          -- 基準単量
              , b.disp_order                -- 表示順
            FROM
              c_e302d  b     -- <材料収支ワーク>
            WHERE
                  b.ccn          = p_ccn               -- 会社コード
              AND b.ym           = p_exe_ym            -- 年月
              AND b.budget_group = p_budget_group      -- 予算単位コード
         )
      ) work_a
    , ( SELECT   -- 材料収支と差異のあるレコード件数(材料収支に存在しないレコードも含む)
          COUNT(*) AS num
        FROM
          ( SELECT
                c.ccn                       -- 会社コード
              , c.ym                        -- 年月
              , c.budget_group              -- 予算単位コード
              , c.item                      -- 品目
              , c.revision                  -- 版数
              , c.cost_link_budget_group    -- 原価連携予算単位コード
              , c.fiscal_year               -- 年度
              , c.budget_group_name         -- 予算単位名
              , c.mas_loc                   -- マスタロケーション
              , c.mas_loc_description       -- 工場名
              , c.zone_cd                   -- ゾーンコード
              , c.zone_name                 -- ゾーン名
              , c.item_description          -- 品名
              , c.popular_name              -- 通称
              , c.buy_um                    -- 購買単位
              , c.lastmon_stock_qty         -- 前月在庫数
              , c.total_prod_qty            -- 総生産数
              , c.acceptance_qty            -- 引受数
              , c.quality_loss_qty          -- 品質確認ロス数
              , c.function_loss_qty         -- 工程ロス数
              , c.defect_qty                -- 不良数
              , c.trans_issue_qty           -- 振替出庫数
              , c.move_issue_qty            -- 移動出庫数
              , c.delivery_qty              -- 引渡し数
              , c.consumption               -- 消費
              , c.theory_stock_qty          -- 理論在庫数
              , c.reserve_stock_qty         -- 保留在庫数
              , c.good_stock_qty            -- 良品在庫数
              , c.proc_total_qty            -- 仕掛総生産数
              , c.comp_qty                  -- 員数
              , c.standard_monomer          -- 基準単量
              , c.disp_order                -- 表示順
            FROM
              c_e302d  c     -- <材料収支ワーク>
            WHERE
                  c.ccn          = p_ccn               -- 会社コード
              AND c.ym           = p_exe_ym            -- 年月
              AND c.budget_group = p_budget_group      -- 予算単位コード
            
            MINUS
            
            SELECT
                d.ccn                       -- 会社コード
              , d.ym                        -- 年月
              , d.budget_group              -- 予算単位コード
              , d.item                      -- 品目
              , d.revision                  -- 版数
              , d.cost_link_budget_group    -- 原価連携予算単位コード
              , d.fiscal_year               -- 年度
              , d.budget_group_name         -- 予算単位名
              , d.mas_loc                   -- マスタロケーション
              , d.mas_loc_description       -- 工場名
              , d.zone_cd                   -- ゾーンコード
              , d.zone_name                 -- ゾーン名
              , d.item_description          -- 品名
              , d.popular_name              -- 通称
              , d.buy_um                    -- 購買単位
              , d.lastmon_stock_qty         -- 前月在庫数
              , d.total_prod_qty            -- 総生産数
              , d.acceptance_qty            -- 引受数
              , d.quality_loss_qty          -- 品質確認ロス数
              , d.function_loss_qty         -- 工程ロス数
              , d.defect_qty                -- 不良数
              , d.trans_issue_qty           -- 振替出庫数
              , d.move_issue_qty            -- 移動出庫数
              , d.delivery_qty              -- 引渡し数
              , d.consumption               -- 消費
              , d.theory_stock_qty          -- 理論在庫数
              , d.reserve_stock_qty         -- 保留在庫数
              , d.good_stock_qty            -- 良品在庫数
              , d.proc_total_qty            -- 仕掛総生産数
              , d.comp_qty                  -- 員数
              , d.standard_monomer          -- 基準単量
              , d.disp_order                -- 表示順
            FROM
              c_e217d  d     -- <材料収支>
            WHERE
                  d.ccn          = p_ccn               -- 会社コード
              AND d.ym           = p_exe_ym            -- 年月
              AND d.budget_group = p_budget_group      -- 予算単位コード
          )
      ) work_b
  ;

  -- 処理結果ログ出力
  g_buffer := '材料収支ワークとの差異件数：' || v_unmatch_num;
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  RETURN v_unmatch_num;

EXCEPTION

  WHEN OTHERS THEN
    
    g_buffer := '材料収支[C_E217D]と材料収支ワーク[C_E302D]の差異比較処理に失敗しました。';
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
  機能   : 材料収支ワークテーブル削除処理
  概要   : 材料収支ワークテーブルのデータを削除する。
  名前   : pr_del_e302d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_del_e302d
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e302d';
  
  -- 材料収支ワークテーブルの削除
  DELETE FROM c_e302d;

  -- 処理結果ログ出力
  g_buffer := '材料収支ワーク　削除件数：' || TO_CHAR( SQL%ROWCOUNT );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

EXCEPTION

  WHEN OTHERS THEN

    -- [材料収支ワーク]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0283, c_message_E0283);
    RAISE;

END pr_del_e302d;
/* 2015-09-02  FW)YONEYAMA  add-end       V1.008 */

/* 2017-10-02  FJ)AGATA     add-start     V1.010 */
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
    , ITEM
    , REVISION
    , COST_LINK_BUDGET_GROUP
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
    , PROC_TOTAL_QTY
    , COMP_QTY
    , STANDARD_MONOMER
    )
  SELECT
      a.ccn                       -- 会社コード
    , a.ym                        -- 年月
    , a.budget_group              -- 予算単位コード
    , v_mod_no                    -- 変更NO
    , '1'                         -- 変更区分
    , a.item                      -- 品目
    , a.revision                  -- 版数
    , a.cost_link_budget_group    -- 原価連携予算単位コード
    , a.fiscal_year               -- 年度
    , a.budget_group_name         -- 予算単位名
    , a.mas_loc                   -- マスタロケーション
    , a.mas_loc_description       -- 工場名
    , a.zone_cd                   -- ゾーンコード
    , a.zone_name                 -- ゾーン名
    , a.item_description          -- 品名
    , a.popular_name              -- 通称
    , a.buy_um                    -- 購買単位
    , a.lastmon_stock_qty         -- 前月在庫数
    , a.total_prod_qty            -- 総生産数
    , a.acceptance_qty            -- 引受数
    , a.quality_loss_qty          -- 品質確認ロス数
    , a.function_loss_qty         -- 工程ロス数
    , a.defect_qty                -- 不良数
    , a.trans_issue_qty           -- 振替出庫数
    , a.move_issue_qty            -- 移動出庫数
    , a.delivery_qty              -- 引渡し数
    , a.consumption               -- 消費
    , a.theory_stock_qty          -- 理論在庫数
    , a.reserve_stock_qty         -- 保留在庫数
    , a.good_stock_qty            -- 良品在庫数
    , a.proc_total_qty            -- 仕掛総生産数
    , a.comp_qty                  -- 員数
    , a.standard_monomer          -- 基準単量
  FROM
    c_e217d  a     -- <材料収支>
  WHERE
        a.ccn          = p_ccn               -- 会社コード
    AND a.ym           = p_exe_ym            -- 年月
    AND a.budget_group = p_budget_group      -- 予算単位コード
  
  MINUS
  
  SELECT
      b.ccn                       -- 会社コード
    , b.ym                        -- 年月
    , b.budget_group              -- 予算単位コード
    , v_mod_no                    -- 変更NO
    , '1'                         -- 変更区分
    , b.item                      -- 品目
    , b.revision                  -- 版数
    , b.cost_link_budget_group    -- 原価連携予算単位コード
    , b.fiscal_year               -- 年度
    , b.budget_group_name         -- 予算単位名
    , b.mas_loc                   -- マスタロケーション
    , b.mas_loc_description       -- 工場名
    , b.zone_cd                   -- ゾーンコード
    , b.zone_name                 -- ゾーン名
    , b.item_description          -- 品名
    , b.popular_name              -- 通称
    , b.buy_um                    -- 購買単位
    , b.lastmon_stock_qty         -- 前月在庫数
    , b.total_prod_qty            -- 総生産数
    , b.acceptance_qty            -- 引受数
    , b.quality_loss_qty          -- 品質確認ロス数
    , b.function_loss_qty         -- 工程ロス数
    , b.defect_qty                -- 不良数
    , b.trans_issue_qty           -- 振替出庫数
    , b.move_issue_qty            -- 移動出庫数
    , b.delivery_qty              -- 引渡し数
    , b.consumption               -- 消費
    , b.theory_stock_qty          -- 理論在庫数
    , b.reserve_stock_qty         -- 保留在庫数
    , b.good_stock_qty            -- 良品在庫数
    , b.proc_total_qty            -- 仕掛総生産数
    , b.comp_qty                  -- 員数
    , b.standard_monomer          -- 基準単量
  FROM
    c_e302d  b     -- <材料収支ワーク>
  WHERE
        b.ccn          = p_ccn               -- 会社コード
    AND b.ym           = p_exe_ym            -- 年月
    AND b.budget_group = p_budget_group      -- 予算単位コード
  UNION
  SELECT
      c.ccn                       -- 会社コード
    , c.ym                        -- 年月
    , c.budget_group              -- 予算単位コード
    , v_mod_no                    -- 変更NO
    , '0'                         -- 変更区分
    , c.item                      -- 品目
    , c.revision                  -- 版数
    , c.cost_link_budget_group    -- 原価連携予算単位コード
    , c.fiscal_year               -- 年度
    , c.budget_group_name         -- 予算単位名
    , c.mas_loc                   -- マスタロケーション
    , c.mas_loc_description       -- 工場名
    , c.zone_cd                   -- ゾーンコード
    , c.zone_name                 -- ゾーン名
    , c.item_description          -- 品名
    , c.popular_name              -- 通称
    , c.buy_um                    -- 購買単位
    , c.lastmon_stock_qty         -- 前月在庫数
    , c.total_prod_qty            -- 総生産数
    , c.acceptance_qty            -- 引受数
    , c.quality_loss_qty          -- 品質確認ロス数
    , c.function_loss_qty         -- 工程ロス数
    , c.defect_qty                -- 不良数
    , c.trans_issue_qty           -- 振替出庫数
    , c.move_issue_qty            -- 移動出庫数
    , c.delivery_qty              -- 引渡し数
    , c.consumption               -- 消費
    , c.theory_stock_qty          -- 理論在庫数
    , c.reserve_stock_qty         -- 保留在庫数
    , c.good_stock_qty            -- 良品在庫数
    , c.proc_total_qty            -- 仕掛総生産数
    , c.comp_qty                  -- 員数
    , c.standard_monomer          -- 基準単量
  FROM
    c_e302d  c     -- <材料収支ワーク>
  WHERE
        c.ccn          = p_ccn               -- 会社コード
    AND c.ym           = p_exe_ym            -- 年月
    AND c.budget_group = p_budget_group      -- 予算単位コード
  
  MINUS
  
  SELECT
      d.ccn                       -- 会社コード
    , d.ym                        -- 年月
    , d.budget_group              -- 予算単位コード
    , v_mod_no                    -- 変更NO
    , '0'                         -- 変更区分
    , d.item                      -- 品目
    , d.revision                  -- 版数
    , d.cost_link_budget_group    -- 原価連携予算単位コード
    , d.fiscal_year               -- 年度
    , d.budget_group_name         -- 予算単位名
    , d.mas_loc                   -- マスタロケーション
    , d.mas_loc_description       -- 工場名
    , d.zone_cd                   -- ゾーンコード
    , d.zone_name                 -- ゾーン名
    , d.item_description          -- 品名
    , d.popular_name              -- 通称
    , d.buy_um                    -- 購買単位
    , d.lastmon_stock_qty         -- 前月在庫数
    , d.total_prod_qty            -- 総生産数
    , d.acceptance_qty            -- 引受数
    , d.quality_loss_qty          -- 品質確認ロス数
    , d.function_loss_qty         -- 工程ロス数
    , d.defect_qty                -- 不良数
    , d.trans_issue_qty           -- 振替出庫数
    , d.move_issue_qty            -- 移動出庫数
    , d.delivery_qty              -- 引渡し数
    , d.consumption               -- 消費
    , d.theory_stock_qty          -- 理論在庫数
    , d.reserve_stock_qty         -- 保留在庫数
    , d.good_stock_qty            -- 良品在庫数
    , d.proc_total_qty            -- 仕掛総生産数
    , d.comp_qty                  -- 員数
    , d.standard_monomer          -- 基準単量
  FROM
    c_e217d  d     -- <材料収支>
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
/* 2017-10-02  FJ)AGATA     add-end       V1.010 */

END C_E0506Q;