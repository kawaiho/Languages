create or replace PACKAGE C_E0515Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 収支テーブル（仕掛品-充放電）反映処理
  概要   : 
  名前   : C_E0515Q
  履歴   : 
    2014-03-17  FW)sakakura  新規作成  V1.001
    2014-12-02  FW)YONEYAMA  更新      V1.002
         ・SELECT内でコバルト/判定で条件分岐している箇所をエージング/常温に変更
         ・棚卸在庫詳細と充放電工程別生産実績でコバルト/判定で絞っている条件を削除
           ( ２．７系とコバルト・判定は同じ条件でサマリする )
         ・２．７系の表示順序と総生産数の表示に対応
          （ 並び替え順序の修正とセル間溶接の材料の仕掛総生産数を未設定にする処理を追加 )
    2015-01-12  FW)YONEYAMA  更新      V1.003
         ・充放電工程別生産実績の品質確認ロス数と工程ロスを取得・設定する処理を追加
    2015-02-19  FW)YONEYAMA  更新      V1.004
         ・モジュール端数管理用名称の取得を追加
    2015-03-17  FW)YONEYAMA  更新      V1.005
         ・仕掛品収支表の理論在庫と理論在庫の在庫数と理論在庫詳細の在庫数の計算式を修正
    2015-03-26  FW)YONEYAMA  更新      V1.006
         ・棚卸在庫詳細のみに存在する当月在庫のデータも出力の対象とする処理に変更
    2015-04-02  FW)YONEYAMA  更新      V1.007
         ・仕掛品収支表・理論在庫詳細作成時、棚卸在庫詳細テーブル(エージングと常温)の結合条件・抽出条件を修正
         ・仕掛品収支表の前月在庫数取得に承認ステータス"01"を参照するように修正
    2015-06-29  FW)YONEYAMA  更新      V1.008
         ・2.7系のセル間溶接工程の材料(セル)と仕掛品(モジュール)の判定条件を変更
    2015-09-02  FW)YONEYAMA  更新      V1.009
         ・製造承認後の収支表比較処理を追加
    2015-09-25  FW)YONEYAMA  更新      V1.010
         ・ログの出力単位を１日単位に変更
    2017-10-02  FJ)AGATA     更新      V1.011
         ・収支差分データを製造締後収支差分テーブルに保存する処理を追加
*******************************************************************************/

  -- 収支テーブル（仕掛品-充放電）反映処理
  FUNCTION fn_e0515q_main(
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

END C_E0515Q;
/
create or replace PACKAGE BODY C_E0515Q AS

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_E0515Q';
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
  c_messageid_E0191         CONSTANT VARCHAR2(5)   := 'E0191';
  c_message_E0191           CONSTANT VARCHAR2(100) := '理論在庫詳細[C_E228D]の登録でエラーが発生しました。';
  c_messageid_E0210         CONSTANT VARCHAR2(5)   := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  c_messageid_E0237         CONSTANT VARCHAR2(5)   := 'E0237';
  c_message_E0237           CONSTANT VARCHAR2(100) := '理論在庫[C_E215D]の削除でエラーが発生しました。';
  c_messageid_E0238         CONSTANT VARCHAR2(5)   := 'E0238';
  c_message_E0238           CONSTANT VARCHAR2(100) := '理論在庫詳細[C_E228D]の削除でエラーが発生しました。';
  c_messageid_E0239         CONSTANT VARCHAR2(5)   := 'E0239';
  c_message_E0239           CONSTANT VARCHAR2(100) := '仕掛品収支[C_E216D]の削除でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
  c_messageid_E0285         CONSTANT VARCHAR2(5)   := 'E0285';
  c_message_E0285           CONSTANT VARCHAR2(100) := '仕掛品収支ワーク[C_E301D]の削除でエラーが発生しました。';
  c_messageid_E0286         CONSTANT VARCHAR2(5)   := 'E0286';
  c_message_E0286           CONSTANT VARCHAR2(100) := '仕掛品収支ワーク[C_E301D]の登録でエラーが発生しました。';
  c_messageid_E0287         CONSTANT VARCHAR2(5)   := 'E0287';
  c_message_E0287           CONSTANT VARCHAR2(100) := '収支月締承認[C_E230D]の更新でエラーが発生しました。';
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

  /* 2017-10-02  FJ)AGATA     add-start     V1.011 */
  c_messageid_E0288         CONSTANT VARCHAR2(5)   := 'E0288';
  c_message_E0288           CONSTANT VARCHAR2(100) := '製造締後収支差分[C_E231D]の登録でエラーが発生しました。';
  /* 2017-10-02  FJ)AGATA     add-end       V1.011 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';        -- 空値
  c_glovia_default_number   CONSTANT NUMBER(1)     := 0;          -- 数値型のデフォルト値

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;        -- 異常終了

  c_zone_not_subject        CONSTANT VARCHAR2(19)  := 'ZONE_ISSUE_EXCLUDED';   -- 出庫対象外ゾーン
  /* 2015-02-19  FW)YONEYAMA  add-start     V1.004 */
  c_module_fractions        CONSTANT VARCHAR2(19)  := 'MODULE_FRACTIONS';      -- モジュール端数管理用車種
  /* 2015-02-19  FW)YONEYAMA  add-end       V1.004 */
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';      -- 汎用マスタ用  MAS_LOC(ALL)
  c_budget_div_no           CONSTANT VARCHAR2(6)   := 'A03001';   -- 区分明細マスタ用
  c_flg_y                   CONSTANT VARCHAR2(1)   := 'Y';        -- フラグ：'Y'
  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';        -- 承認済み
  /* 2015-06-29  FW)YONEYAMA  add-start     V1.008 */
  c_codekey1_zone_b         CONSTANT VARCHAR2(30)  := 'ZONE_B';   -- 汎用マスタ用  コードキー１(Ｂゾーン)
  /* 2015-06-29  FW)YONEYAMA  add-end       V1.008 */
  c_codekey1_zone_c         CONSTANT VARCHAR2(30)  := 'ZONE_C';   -- 汎用マスタ用  コードキー１(Ｃゾーン)
  c_kobaruto_function       CONSTANT VARCHAR2(4)   := 'CCHG';     -- 工程コード = コバルト
  c_agng_function           CONSTANT VARCHAR2(4)   := 'AGNG';     -- 工程コード = エージング
  c_hantei_function         CONSTANT VARCHAR2(4)   := 'INSP';     -- 工程コード = 判定
  c_jouon_function          CONSTANT VARCHAR2(4)   := 'STOK';     -- 工程コード = 常温
  /* 2014-12-02  FW)YONEYAMA  add-start     V1.002 */
  c_serukan_function1       CONSTANT VARCHAR2(4)   := '8WLD';     -- 工程コード = 8セル間溶接
  c_serukan_function2       CONSTANT VARCHAR2(4)   := '12WD';     -- 工程コード = 12セル間溶接
  /* 2014-12-02  FW)YONEYAMA  add-end       V1.002 */
  c_dec_flg_approval        CONSTANT VARCHAR2(2)   := '01';       -- 承認ステータス = 承認
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
  c_balance_change_true     CONSTANT VARCHAR2(1)   := '1';        -- 収支変更あり(収支変更フラグ)
  c_prod_appr_true          CONSTANT VARCHAR2(1)   := '2';        -- 製造承認済
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */


  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                  VARCHAR2(1024);                       -- 作業領域
  g_peve_date               DATE;                                 -- peve業務日付
  g_bat_start_datetime      DATE;                                 -- バッチ処理開始日時
  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
  g_balance_appr_st         VARCHAR2(1);                          -- 承認ステータス
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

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
      AND zone_cd IN ( SELECT code_key2
                         FROM c_x107d
                        WHERE ccn           = x_ccn
                          AND mas_loc       = c_mas_loc_all
                          AND code_key1     = c_codekey1_zone_c                           -- Ｃゾーンの予算単位コード
                     )
    GROUP BY
      budget_group
    ORDER BY
      budget_group  ASC
  ;

  ---------------------------------------------
  --  仕掛品の収支データを検索するカーソル
  ---------------------------------------------
  CURSOR cur_balance_data(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                      -- 会社コード
      , data_key.budget_group                                                             -- 予算単位コード
      , data_key.function_                                                                -- 工程コード
      , data_key.item                                                                     -- 品目
      , data_key.revision                                                                 -- 版数
      , data_key.item_type                                                                -- 品種タイプ
      --, data_key.bind_qty                                                                 -- 拘束数
      , NVL( data_key.bind_qty, c_glovia_default_number)  AS bind_qty                     -- 拘束数
      , data_key.car                                                                      -- 車種コード
      --, x113d.budget_group_name
      , CASE WHEN LENGTHB( x113d.budget_group_name ) > 36
          THEN  CASE WHEN LENGTHB( function.fun_description ) > 12
                  THEN  SUBSTRB( x113d.budget_group_name, 1, 36 )
                        || '　' ||
                        SUBSTRB( function.fun_description, 1, 12 )
                  ELSE  SUBSTRB( x113d.budget_group_name, 1, 36 )
                        || '　' ||
                        function.fun_description
                END
          ELSE  CASE WHEN LENGTHB( function.fun_description ) > 12
                  THEN  x113d.budget_group_name
                        || '　' ||
                        SUBSTRB( function.fun_description, 1, 12 )
                  ELSE  x113d.budget_group_name
                        || '　' ||
                        function.fun_description
                END
        END  AS budget_group_name                                                         -- 予算単位名
      , x113d.mas_loc                                                                     -- マスタロケーション
      , m_loc.mloc_desc                                                                   -- マスタロケーション名称（工場名）
      , zone.zone_cd                                                                      -- ゾーンコード
      --, a114d.zone_name || ' ' || function.fun_description AS zone_name
      , a114d.zone_name                                                                   -- ゾーン名
      , a120d.div_dtl_no_name                                                             -- 区分明細名
      , item_c_1.buy_um                                                                   -- 購買単位
      , item_c_1.stock_um                                                                 -- 在庫単位
      --, NVL( c213d_a.hold_qty         , c_glovia_default_number) AS hold_qty              -- 保留在庫数(当月)
      --, NVL( c213d_a.ryohin_qty       , c_glovia_default_number) AS ryohin_qty            -- 良品在庫数(当月)
      --, NVL( c213d_a.outside_qty      , c_glovia_default_number) AS outside_qty           -- 外部在庫数(当月)
      --, NVL( c213d_a.inside_qty       , c_glovia_default_number) AS inside_qty            -- 社内在庫数(当月)
      --, NVL( c213d_b.hold_qty         , c_glovia_default_number) AS pre_hold_qty          -- 保留在庫数(前月)
      --, NVL( c213d_b.ryohin_qty       , c_glovia_default_number) AS pre_ryohin_qty        -- 良品在庫数(前月)
      --, NVL( c213d_b.outside_qty      , c_glovia_default_number) AS pre_outside_qty       -- 外部在庫数(前月)
      --, NVL( c213d_b.inside_qty       , c_glovia_default_number) AS pre_inside_qty        -- 社内在庫数(前月)
      --, NVL( c225d_a.good_qty         , c_glovia_default_number) AS good_qty              -- 良品生産数
      --, NVL( c225d_a.loss_defect_qty  , c_glovia_default_number) AS loss_defect_qty       -- 不良ロス数
      --, NVL( c225d_a.trans_receipt_qty, c_glovia_default_number) AS trans_receipt_qty     -- 振替入庫数
      --, NVL( c225d_a.trans_issue_qty  , c_glovia_default_number) AS trans_issue_qty       -- 振替出庫数
      --, NVL( c225d_a.acceptance_qty   , c_glovia_default_number) AS acceptance_qty        -- 引受数
      --, NVL( c225d_a.move_receipt_qty , c_glovia_default_number) AS move_receipt_qty      -- 移動入庫数
      --, NVL( c225d_a.move_issue_qty   , c_glovia_default_number) AS move_issue_qty        -- 移動出庫数
      --, NVL( c225d_a.delivery_qty     , c_glovia_default_number) AS delivery_qty          -- 引渡し数
      --, NVL( c225d_a.consumption      , c_glovia_default_number) AS consumption           -- 消費
      /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.hold_qty         , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.hold_qty          , c_glovia_default_number)
      --  END    AS hold_qty                                                                -- 保留在庫数(当月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.ryohin_qty       , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.ryohin_qty        , c_glovia_default_number)
      --  END    AS ryohin_qty                                                              -- 良品在庫数(当月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.outside_qty      , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.outside_qty       , c_glovia_default_number)
      --  END    AS outside_qty                                                             -- 外部在庫数(当月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.inside_qty       , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.inside_qty        , c_glovia_default_number)
      --  END    AS inside_qty                                                              -- 社内在庫数(当月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_b2.hold_qty         , c_glovia_default_number)
      --    ELSE  NVL( c213d_b.hold_qty          , c_glovia_default_number)
      --  END    AS pre_hold_qty                                                            -- 保留在庫数(前月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_b2.ryohin_qty       , c_glovia_default_number)
      --    ELSE  NVL( c213d_b.ryohin_qty        , c_glovia_default_number)
      --  END    AS pre_ryohin_qty                                                          -- 良品在庫数(前月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_b2.outside_qty      , c_glovia_default_number)
      --    ELSE  NVL( c213d_b.outside_qty       , c_glovia_default_number)
      --  END    AS pre_outside_qty                                                         -- 外部在庫数(前月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_b2.inside_qty       , c_glovia_default_number)
      --    ELSE  NVL( c213d_b.inside_qty        , c_glovia_default_number)
      --  END    AS pre_inside_qty                                                          -- 社内在庫数(前月)
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.good_qty         , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.good_qty          , c_glovia_default_number)
      --  END    AS good_qty                                                                -- 良品生産数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.loss_defect_qty  , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.loss_defect_qty   , c_glovia_default_number)
      --  END    AS loss_defect_qty                                                         -- 不良ロス数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.trans_receipt_qty, c_glovia_default_number)
      --    ELSE  NVL( c225d_a.trans_receipt_qty , c_glovia_default_number)
      --  END    AS trans_receipt_qty                                                       -- 振替入庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.trans_issue_qty  , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.trans_issue_qty   , c_glovia_default_number)
      --  END    AS trans_issue_qty                                                         -- 振替出庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.acceptance_qty   , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.acceptance_qty    , c_glovia_default_number)
      --  END    AS acceptance_qty                                                          -- 引受数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.move_receipt_qty , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.move_receipt_qty  , c_glovia_default_number)
      --  END    AS move_receipt_qty                                                        -- 移動入庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.move_issue_qty   , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.move_issue_qty    , c_glovia_default_number)
      --  END    AS move_issue_qty                                                          -- 移動出庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.delivery_qty     , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.delivery_qty      , c_glovia_default_number)
      --  END    AS delivery_qty                                                            -- 引渡し数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.consumption      , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.consumption       , c_glovia_default_number)
      --  END    AS consumption                                                             -- 消費
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.hold_qty           , c_glovia_default_number)
          ELSE  NVL( c213d_a2.hold_qty          , c_glovia_default_number)
        END    AS hold_qty                                                                -- 保留在庫数(当月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.ryohin_qty         , c_glovia_default_number)
          ELSE  NVL( c213d_a2.ryohin_qty        , c_glovia_default_number)
        END    AS ryohin_qty                                                              -- 良品在庫数(当月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.outside_qty        , c_glovia_default_number)
          ELSE  NVL( c213d_a2.outside_qty       , c_glovia_default_number)
        END    AS outside_qty                                                             -- 外部在庫数(当月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.inside_qty         , c_glovia_default_number)
          ELSE  NVL( c213d_a2.inside_qty        , c_glovia_default_number)
        END    AS inside_qty                                                              -- 社内在庫数(当月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_b.hold_qty           , c_glovia_default_number)
          ELSE  NVL( c213d_b2.hold_qty          , c_glovia_default_number)
        END    AS pre_hold_qty                                                            -- 保留在庫数(前月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_b.ryohin_qty         , c_glovia_default_number)
          ELSE  NVL( c213d_b2.ryohin_qty        , c_glovia_default_number)
        END    AS pre_ryohin_qty                                                          -- 良品在庫数(前月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_b.outside_qty        , c_glovia_default_number)
          ELSE  NVL( c213d_b2.outside_qty       , c_glovia_default_number)
        END    AS pre_outside_qty                                                         -- 外部在庫数(前月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_b.inside_qty         , c_glovia_default_number)
          ELSE  NVL( c213d_b2.inside_qty        , c_glovia_default_number)
        END    AS pre_inside_qty                                                          -- 社内在庫数(前月)
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.good_qty           , c_glovia_default_number)
          ELSE  NVL( c225d_a2.good_qty          , c_glovia_default_number)
        END    AS good_qty                                                                -- 良品生産数
      /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.quality_loss_qty   , c_glovia_default_number)
          ELSE  NVL( c225d_a2.quality_loss_qty  , c_glovia_default_number)
        END    AS quality_loss_qty                                                        -- 品質確認ロス数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.function_loss_qty  , c_glovia_default_number)
          ELSE  NVL( c225d_a2.function_loss_qty , c_glovia_default_number)
        END    AS function_loss_qty                                                       -- 工程ロス数
      /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.loss_defect_qty    , c_glovia_default_number)
          ELSE  NVL( c225d_a2.loss_defect_qty   , c_glovia_default_number)
        END    AS loss_defect_qty                                                         -- 不良ロス数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.trans_receipt_qty  , c_glovia_default_number)
          ELSE  NVL( c225d_a2.trans_receipt_qty , c_glovia_default_number)
        END    AS trans_receipt_qty                                                       -- 振替入庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.trans_issue_qty    , c_glovia_default_number)
          ELSE  NVL( c225d_a2.trans_issue_qty   , c_glovia_default_number)
        END    AS trans_issue_qty                                                         -- 振替出庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.acceptance_qty     , c_glovia_default_number)
          ELSE  NVL( c225d_a2.acceptance_qty    , c_glovia_default_number)
        END    AS acceptance_qty                                                          -- 引受数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.move_receipt_qty   , c_glovia_default_number)
          ELSE  NVL( c225d_a2.move_receipt_qty  , c_glovia_default_number)
        END    AS move_receipt_qty                                                        -- 移動入庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.move_issue_qty     , c_glovia_default_number)
          ELSE  NVL( c225d_a2.move_issue_qty    , c_glovia_default_number)
        END    AS move_issue_qty                                                          -- 移動出庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.delivery_qty       , c_glovia_default_number)
          ELSE  NVL( c225d_a2.delivery_qty      , c_glovia_default_number)
        END    AS delivery_qty                                                            -- 引渡し数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.consumption        , c_glovia_default_number)
          ELSE  NVL( c225d_a2.consumption       , c_glovia_default_number)
        END    AS consumption                                                             -- 消費
      /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
      , SUBSTR( function.user_alpha1  , 1, 5) AS function_number                          -- 工程コードの並び順
      /* 2014-12-02  FW)YONEYAMA  add-start     V1.002 */
      , itm.description                                                                   -- 品名
      , SUBSTR( a105d.user_alpha1 , 1, 4)     AS item_zone                                -- 品目のゾーンコード
      /* 2014-12-02  FW)YONEYAMA  add-end       V1.002 */
      /* 2015-02-19  FW)YONEYAMA  add-start     V1.004 */
      , x107d2.characters_short1              AS module_name                              -- モジュール端数管理名
      /* 2015-02-19  FW)YONEYAMA  add-end       V1.004 */
      /* 2015-06-29  FW)YONEYAMA  add-start     V1.008 */
      , x107d3.code_key2                      AS b_zone_code                              -- ゾーンコード(Bゾーン)
      /* 2015-06-29  FW)YONEYAMA  add-end       V1.008 */
    FROM
      ( SELECT
            union_tbl.ccn                                        -- 会社コード
          , union_tbl.budget_group                               -- 予算単位コード
          , union_tbl.function_                                  -- 工程コード
          , union_tbl.item                                       -- 品目
          , union_tbl.revision                                   -- 版数
          , union_tbl.car                                        -- 車種コード
          , union_tbl.bind_qty                                   -- 拘束数
          , union_tbl.item_type                                  -- 品種タイプ
        FROM
          (
            ( SELECT
                  e225d.ccn                                        -- 会社コード
                , e225d.budget_group                               -- 予算単位コード
                , e225d.function_                                  -- 工程コード
                , e225d.item                                       -- 品目
                , e225d.revision                                   -- 版数
                --, e225d.car                                        -- 車種コード
                --, e225d.bind_qty                                   -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
                --, CASE WHEN e225d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_null_string
                --    ELSE  e225d.car
                --  END  AS car                                      -- 車種コード
                --, CASE WHEN e225d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_default_number
                --    ELSE  e225d.bind_qty
                --  END  AS bind_qty                                 -- 拘束数
                , CASE WHEN e225d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e225d.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e225d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e225d.bind_qty
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
                , e225d.item_type                                  -- 品種タイプ
              FROM
                c_e225d  e225d                                     -- <充放電工程別生産実績>
              WHERE
                    e225d.ccn                           = x_ccn
                AND e225d.budget_group                  = x_budget_group
                AND TO_CHAR( e225d.prod_date, 'YYYYMM') = x_ym
            )
            
            UNION
            
            ( SELECT
                  e213d.ccn                                        -- 会社コード
                , e213d.budget_group                               -- 予算単位コード
                , e213d.function_                                  -- 工程コード
                , e213d.item                                       -- 品目
                , e213d.revision                                   -- 版数
                --, e213d.car                                        -- 車種コード
                --, e213d.restraint AS bind_qty                      -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
                --, CASE WHEN e213d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_null_string
                --    ELSE  e213d.car
                --  END  AS car                                      -- 車種コード
                --, CASE WHEN e213d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_default_number
                --    ELSE  e213d.restraint
                --  END  AS bind_qty                                 -- 拘束数
                , CASE WHEN e213d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e213d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d.restraint
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
                , e213d.item_type                                  -- 品種タイプ
              FROM
                c_e213d  e213d                                     -- <棚卸在庫詳細(前月)>
                INNER JOIN c_e212d e212d                           -- <棚卸在庫>
                  ON (  e213d.ccn          = e212d.ccn
                    AND e213d.budget_group = e212d.budget_group
                    AND e213d.inv_ym       = e212d.inv_ym
                    AND e213d.item         = e212d.item
                    AND e213d.revision     = e212d.revision
                    AND e212d.dec_flg      = c_dec_flg_approval
                     )
              WHERE
                    e213d.ccn          = x_ccn
                AND e213d.budget_group = x_budget_group
                AND e213d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
                AND (    NVL( e213d.ryohin_qty , c_glovia_default_number ) <> 0       -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d.hold_qty   , c_glovia_default_number ) <> 0
                      OR NVL( e213d.outside_qty, c_glovia_default_number ) <> 0
                      OR NVL( e213d.inside_qty , c_glovia_default_number ) <> 0
                    )
            )
            /* 2015-03-26  FW)YONEYAMA  add-start     V1.006 */
            UNION
            
            ( SELECT
                  e213d_2.ccn                                      -- 会社コード
                , e213d_2.budget_group                             -- 予算単位コード
                , e213d_2.function_                                -- 工程コード
                , e213d_2.item                                     -- 品目
                , e213d_2.revision                                 -- 版数
                , CASE WHEN e213d_2.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d_2.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e213d_2.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d_2.restraint
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                , e213d_2.item_type                                -- 品種タイプ
              FROM
                c_e213d  e213d_2                                   -- <棚卸在庫詳細(当月)>
                INNER JOIN c_e212d e212d_2                         -- <棚卸在庫>
                  ON (  e213d_2.ccn          = e212d_2.ccn
                    AND e213d_2.budget_group = e212d_2.budget_group
                    AND e213d_2.inv_ym       = e212d_2.inv_ym
                    AND e213d_2.item         = e212d_2.item
                    AND e213d_2.revision     = e212d_2.revision
                     )
              WHERE
                    e213d_2.ccn          = x_ccn
                AND e213d_2.budget_group = x_budget_group
                AND e213d_2.inv_ym       = x_ym                    -- 棚卸年月（処理対象年月）
                AND (    NVL( e213d_2.ryohin_qty  , c_glovia_default_number ) <> 0     -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d_2.hold_qty    , c_glovia_default_number ) <> 0
                      OR NVL( e213d_2.outside_qty , c_glovia_default_number ) <> 0
                      OR NVL( e213d_2.inside_qty  , c_glovia_default_number ) <> 0
                    )
            )
            /* 2015-03-26  FW)YONEYAMA  add-end       V1.006 */
          ) union_tbl

          INNER JOIN
            item_ccn  item_c           -- <品目マスタ>
            ON
                  item_c.ccn            = union_tbl.ccn                                    -- 会社コード
              AND item_c.item           = union_tbl.item                                   -- 品目
              AND item_c.revision       = union_tbl.revision                               -- 版数
              AND item_c.make           = c_flg_y                                          -- 内作
        GROUP BY union_tbl.ccn
               , union_tbl.budget_group
               , union_tbl.function_
               , union_tbl.item
               , union_tbl.revision
               , union_tbl.car
               , union_tbl.bind_qty
               , union_tbl.item_type
      ) data_key

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.function_                                  -- 工程コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.car                                        -- 車種コード
               , s01.item_type                                  -- 品種タイプ
               , s01.restraint                                  -- 拘束数
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
               , SUM( NVL( s01.inside_qty, c_glovia_default_number ))  AS inside_qty             -- 社内在庫数

          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                /* 2015-04-02  FW)YONEYAMA  add-start     V1.007 */
                AND s01.function_   IN ( c_agng_function, c_jouon_function)
                /* 2015-04-02  FW)YONEYAMA  add-end       V1.007 */
                --AND s02.dec_flg      = c_dec_flg_approval
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = x_ym           -- 棚卸年月（処理対象年月 当月/エージング・常温）
          GROUP BY
              s01.ccn
            , s01.budget_group
            , s01.function_
            , s01.item
            , s01.revision
            , s01.car
            , s01.item_type
            , s01.restraint
        )  c213d_a           -- <棚卸在庫詳細(当月/エージング・常温)>
           ON
                 c213d_a.ccn            = data_key.ccn
             AND c213d_a.budget_group   = data_key.budget_group
             AND c213d_a.function_      = data_key.function_
             /* 2015-04-02  FW)YONEYAMA  del-start     V1.007 */
             --AND c213d_a.function_      IN ( c_agng_function, c_jouon_function)
             /* 2015-04-02  FW)YONEYAMA  del-end       V1.007 */
             AND c213d_a.item           = data_key.item
             AND c213d_a.revision       = data_key.revision
             AND c213d_a.car            = data_key.car
             AND c213d_a.item_type      = data_key.item_type
             AND c213d_a.restraint      = data_key.bind_qty

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.function_                                  -- 工程コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.item_type                                  -- 品種タイプ
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
               , SUM( NVL( s01.inside_qty, c_glovia_default_number ))  AS inside_qty             -- 社内在庫数

          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                --AND s02.dec_flg      = c_dec_flg_approval
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = x_ym           -- 棚卸年月（処理対象年月）
          GROUP BY
              s01.ccn
            , s01.budget_group
            , s01.function_
            , s01.item
            , s01.revision
            , s01.item_type
        )  c213d_a2           -- <棚卸在庫詳細(当月/コバルト・判定・2.7系全工程)>
           ON
                 c213d_a2.ccn            = data_key.ccn
             AND c213d_a2.budget_group   = data_key.budget_group
             AND c213d_a2.function_      = data_key.function_
             /* 2014-12-02  FW)YONEYAMA  del-start     V1.002 */
             --AND c213d_a2.function_      IN ( c_kobaruto_function, c_hantei_function)
             /* 2014-12-02  FW)YONEYAMA  del-end       V1.002 */
             AND c213d_a2.item           = data_key.item
             AND c213d_a2.revision       = data_key.revision
             AND c213d_a2.item_type      = data_key.item_type

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.function_                                  -- 工程コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.car                                        -- 車種コード
               , s01.item_type                                  -- 品種タイプ
               , s01.restraint                                  -- 拘束数
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
               , SUM( NVL( s01.inside_qty, c_glovia_default_number ))  AS inside_qty             -- 社内在庫数

          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                /* 2015-04-02  FW)YONEYAMA  update-start  V1.007 */
                --AND s02.dec_flg      = c_dec_flg_approval
                AND s01.function_   IN ( c_agng_function, c_jouon_function )
                AND s02.dec_flg      = c_dec_flg_approval
                /* 2015-04-02  FW)YONEYAMA  update-end    V1.007 */
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
          GROUP BY
              s01.ccn
            , s01.budget_group
            , s01.function_
            , s01.item
            , s01.revision
            , s01.car
            , s01.item_type
            , s01.restraint
        )  c213d_b           -- <棚卸在庫詳細(前月/エージング・常温)>
           ON
                 c213d_b.ccn            = data_key.ccn
             AND c213d_b.budget_group   = data_key.budget_group
             AND c213d_b.function_      = data_key.function_
             /* 2015-04-02  FW)YONEYAMA  del-start     V1.007 */
             --AND c213d_b.function_      IN ( c_agng_function, c_jouon_function)
             /* 2015-04-02  FW)YONEYAMA  del-end       V1.007 */
             AND c213d_b.item           = data_key.item
             AND c213d_b.revision       = data_key.revision
             AND c213d_b.car            = data_key.car
             AND c213d_b.item_type      = data_key.item_type
             AND c213d_b.restraint      = data_key.bind_qty

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.function_                                  -- 工程コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.item_type                                  -- 品種タイプ
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
               , SUM( NVL( s01.inside_qty, c_glovia_default_number ))  AS inside_qty             -- 社内在庫数

          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                /* 2015-04-02  FW)YONEYAMA  update-start  V1.007 */
                --AND s02.dec_flg      = c_dec_flg_approval
                AND s02.dec_flg      = c_dec_flg_approval
                /* 2015-04-02  FW)YONEYAMA  update-end    V1.007 */
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
          GROUP BY
              s01.ccn
            , s01.budget_group
            , s01.function_
            , s01.item
            , s01.revision
            , s01.item_type
        )  c213d_b2           -- <棚卸在庫詳細(前月/コバルト・判定・2.7系全工程)>
           ON
                 c213d_b2.ccn            = data_key.ccn
             AND c213d_b2.budget_group   = data_key.budget_group
             AND c213d_b2.function_      = data_key.function_
             /* 2014-12-02  FW)YONEYAMA  del-start     V1.002 */
             --AND c213d_b2.function_      IN ( c_kobaruto_function, c_hantei_function)
             /* 2014-12-02  FW)YONEYAMA  del-end       V1.002 */
             AND c213d_b2.item           = data_key.item
             AND c213d_b2.revision       = data_key.revision
             AND c213d_b2.item_type      = data_key.item_type

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                              -- 会社コード
               , s01.budget_group                                     -- 予算単位コード
               , s01.function_                                        -- 工程コード
               , s01.item                                             -- 品目
               , s01.revision                                         -- 版数
               , s01.car                                              -- 車種コード
               , s01.bind_qty                                         -- 拘束数
               , s01.item_type                                        -- 品種タイプ
               , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
               /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
               , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
               , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
               /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
               , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
               , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
               , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
               , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
               , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
               , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
               , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
               , SUM(s01.consumption)       AS consumption            -- 消費
          FROM   c_e225d s01
          WHERE  s01.ccn                           = x_ccn
           AND   s01.budget_group                  = x_budget_group
           AND   TO_CHAR( s01.prod_date, 'YYYYMM') = x_ym
          GROUP BY s01.ccn
                 , s01.budget_group
                 , s01.function_
                 , s01.item
                 , s01.revision
                 , s01.car
                 , s01.bind_qty
                 , s01.item_type
        )  c225d_a                                                    -- <充放電工程別生産実績/エージング・常温>
        ON
              c225d_a.ccn            = data_key.ccn
          AND c225d_a.budget_group   = data_key.budget_group
          AND c225d_a.function_      = data_key.function_
          AND c225d_a.function_      IN ( c_agng_function, c_jouon_function)
          AND c225d_a.item           = data_key.item
          AND c225d_a.revision       = data_key.revision
          AND c225d_a.car            = data_key.car
          AND c225d_a.bind_qty       = data_key.bind_qty
          AND c225d_a.item_type      = data_key.item_type

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                              -- 会社コード
               , s01.budget_group                                     -- 予算単位コード
               , s01.function_                                        -- 工程コード
               , s01.item                                             -- 品目
               , s01.revision                                         -- 版数
               , s01.item_type                                        -- 品種タイプ
               , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
               /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
               , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
               , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
               /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
               , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
               , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
               , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
               , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
               , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
               , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
               , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
               , SUM(s01.consumption)       AS consumption            -- 消費
          FROM   c_e225d s01
          WHERE  s01.ccn                           = x_ccn
           AND   s01.budget_group                  = x_budget_group
           AND   TO_CHAR( s01.prod_date, 'YYYYMM') = x_ym
          GROUP BY s01.ccn
                 , s01.budget_group
                 , s01.function_
                 , s01.item
                 , s01.revision
                 , s01.item_type

        )  c225d_a2                                                   -- <充放電工程別生産実績/コバルト・判定・2.7系全工程>
        ON
              c225d_a2.ccn            = data_key.ccn
          AND c225d_a2.budget_group   = data_key.budget_group
          AND c225d_a2.function_      = data_key.function_
          /* 2014-12-02  FW)YONEYAMA  del-start     V1.002 */
           --AND c225d_a2.function_      IN ( c_kobaruto_function, c_hantei_function)
          /* 2014-12-02  FW)YONEYAMA  del-end       V1.002 */
          AND c225d_a2.item           = data_key.item
          AND c225d_a2.revision       = data_key.revision
          AND c225d_a2.item_type      = data_key.item_type

      LEFT OUTER JOIN
        c_a120d  a120d              -- <区分明細マスタ>
        ON    a120d.ccn              = data_key.ccn                               -- 会社コード
          AND a120d.div_no           = c_budget_div_no                            -- 区分コード
          AND a120d.div_dtl_no       = data_key.item_type                         -- 区分明細コード（品種タイプ）

      /* 2015-02-19  FW)YONEYAMA  add-start     V1.004 */
      LEFT OUTER JOIN
        c_x107d  x107d2             -- <汎用マスタ>
        ON
              x107d2.ccn        = data_key.ccn                                    -- 会社コード
          AND x107d2.mas_loc    = c_mas_loc_all                                   -- マスタロケーション
          AND x107d2.code_key1  = c_module_fractions                              -- コードキー1
          AND x107d2.code_key2  = data_key.car                                    -- コードキー2(車種)
      /* 2015-02-19  FW)YONEYAMA  add-end       V1.004 */

      /* 2015-06-29  FW)YONEYAMA  add-start     V1.008 */
      LEFT OUTER JOIN
        c_x107d  x107d3             -- <汎用マスタ>
        ON
              x107d3.ccn        = data_key.ccn                                    -- 会社コード
          AND x107d3.mas_loc    = c_mas_loc_all                                   -- マスタロケーション
          AND x107d3.code_key1  = c_codekey1_zone_b                               -- コードキー1
      /* 2015-06-29  FW)YONEYAMA  add-end       V1.008 */

      INNER JOIN                    -- <ゾーンコードの取得>
        ( SELECT 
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
                LEFT OUTER JOIN
                  c_a116d  a116d    -- <ゾーン予算単位紐付マスタ>
                  ON
                        x113d.ccn                      = a116d.ccn              -- 会社コード
                    AND x113d.budget_group             = a116d.budget_group     -- 予算単位コード
                    AND a116d.effbeg_date             <= g_peve_date            -- 有効開始日
            ) a116d_data
            INNER JOIN
              c_x107d  x107d        -- <汎用マスタ>
              ON
                    x107d.ccn        = a116d_data.ccn                             -- 会社コード
                AND x107d.mas_loc    = c_mas_loc_all                              -- マスタロケーション
                AND x107d.code_key1  = c_zone_not_subject                         -- コードキー1
          WHERE
                effbeg_date          = max_date                                   -- 有効開始日
            AND zone_cd         NOT IN ( x107d.code_key2 )                        -- コードキー２（出庫対象外ゾーン）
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

      INNER JOIN  
        item  itm                   -- <品目カタログ>
        ON
              itm.item               = data_key.item                              -- 品目
          AND itm.revision           = data_key.revision                          -- 版数

      INNER JOIN
      c_a105d  a105d                -- <外付品目マスタ>
      ON
            a105d.ccn                                = data_key.ccn                   -- 会社コード
        AND a105d.item                               = data_key.item                  -- 品目
        AND a105d.revision                           = data_key.revision              -- 版数

      INNER JOIN  
        function  function          -- <工程マスタ>
        ON
              function.ccn           = data_key.ccn                               -- 会社コード
          AND function.function_     = data_key.function_                         -- 工程コード
    /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
    --ORDER BY SUBSTR( function.user_alpha1  , 1, 5)
    --       , data_key.item_type
    --       --, data_key.car
    --       --, data_key.item_type
    --       --, data_key.function_
    --       , data_key.item
    --       , data_key.revision
    --       , data_key.car
    ORDER BY  SUBSTR( function.user_alpha1  , 1, 5)  ASC     -- 工程コードの表示順
            , data_key.item_type   ASC                       -- 品種タイプの昇順
            , SUBSTR( a105d.user_alpha1 , 1, 4)      ASC     -- 品目のゾーンコードの昇順
            , data_key.item        ASC     -- 品目の昇順
            , data_key.revision    ASC     -- 版数の昇順
            , data_key.car         ASC     -- 車種の昇順
            , data_key.bind_qty    ASC     -- 拘束数の昇順
    /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
  ;

  ---------------------------------------------
  --  理論在庫データを検索するカーソル
  ---------------------------------------------
  CURSOR cur_theory_stock(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                  -- 会社コード
      , data_key.budget_group                                                         -- 予算単位コード
      , data_key.item                                                                 -- 品目
      , data_key.revision                                                             -- 版数
      , NVL( c213d_a.hold_qty         , c_glovia_default_number) AS hold_qty          -- 前月の保留在庫数
      , NVL( c213d_a.ryohin_qty       , c_glovia_default_number) AS ryohin_qty        -- 前月良品在庫数
      , NVL( c213d_a.outside_qty      , c_glovia_default_number) AS outside_qty       -- 前月外部在庫数
      , NVL( c225d_a.good_qty         , c_glovia_default_number) AS good_qty          -- 良品生産数
      /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
      , NVL( c225d_a.quality_loss_qty , c_glovia_default_number) AS quality_loss_qty  -- 品質確認ロス数
      , NVL( c225d_a.function_loss_qty, c_glovia_default_number) AS function_loss_qty -- 工程ロス数
      /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
      , NVL( c225d_a.loss_defect_qty  , c_glovia_default_number) AS loss_defect_qty   -- 不良ロス数
      , NVL( c225d_a.trans_receipt_qty, c_glovia_default_number) AS trans_receipt_qty -- 振替入庫数
      , NVL( c225d_a.trans_issue_qty  , c_glovia_default_number) AS trans_issue_qty   -- 振替出庫数
      , NVL( c225d_a.acceptance_qty   , c_glovia_default_number) AS acceptance_qty    -- 引受数
      , NVL( c225d_a.move_receipt_qty , c_glovia_default_number) AS move_receipt_qty  -- 移動入庫数
      , NVL( c225d_a.move_issue_qty   , c_glovia_default_number) AS move_issue_qty    -- 移動出庫数
      , NVL( c225d_a.delivery_qty     , c_glovia_default_number) AS delivery_qty      -- 引渡し数
      , NVL( c225d_a.consumption      , c_glovia_default_number) AS consumption       -- 消費
      /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
      , NVL( c225d_a.total_prod_qty , c_glovia_default_number)   AS total_prod_qty    -- 総生産数
      /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */

    FROM
      ( SELECT
            union_tbl.ccn                                        -- 会社コード
          , union_tbl.budget_group                               -- 予算単位コード
          , union_tbl.item                                       -- 品目
          , union_tbl.revision                                   -- 版数
        FROM
          (
            ( SELECT e225d.ccn                                     -- 会社コード
                   , e225d.budget_group                            -- 予算単位コード
                   , e225d.item                                    -- 品目
                   , e225d.revision                                -- 版数
              FROM
                c_e225d  e225d                                     -- <充放電工程別生産実績>
              WHERE
                    e225d.ccn                           = x_ccn
                AND e225d.budget_group                  = x_budget_group
                AND TO_CHAR( e225d.prod_date, 'YYYYMM') = x_ym
                --AND e225d.function_                     = c_jouon_function
            )
            
            UNION
            
            ( SELECT
                  e213d.ccn                                        -- 会社コード
                , e213d.budget_group                               -- 予算単位コード
                , e213d.item                                       -- 品目
                , e213d.revision                                   -- 版数
              FROM
                c_e213d  e213d                                     -- <棚卸在庫詳細(前月)>
              INNER JOIN c_e212d e212d                             -- <棚卸在庫>
                ON (  e213d.ccn          = e212d.ccn
                  AND e213d.budget_group = e212d.budget_group
                  AND e213d.inv_ym       = e212d.inv_ym
                  AND e213d.item         = e212d.item
                  AND e213d.revision     = e212d.revision
                  AND e212d.dec_flg      = c_dec_flg_approval
                   )
              WHERE
                    e213d.ccn          = x_ccn
                AND e213d.budget_group = x_budget_group
                AND e213d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
                AND (    NVL( e213d.ryohin_qty, c_glovia_default_number)   <> 0       -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d.hold_qty, c_glovia_default_number)     <> 0
                      OR NVL( e213d.outside_qty, c_glovia_default_number)  <> 0
                      OR NVL( e213d.inside_qty, c_glovia_default_number)   <> 0
                    )
                --AND e213d.function_    = c_jouon_function
            )
            
            /* 2015-03-26  FW)YONEYAMA  add-start     V1.006 */
            UNION
            
            ( SELECT
                  e213d_2.ccn                                      -- 会社コード
                , e213d_2.budget_group                             -- 予算単位コード
                , e213d_2.item                                     -- 品目
                , e213d_2.revision                                 -- 版数
              FROM
                c_e213d  e213d_2                                   -- <棚卸在庫詳細(当月)>
              INNER JOIN c_e212d e212d_2                           -- <棚卸在庫>
                ON (  e213d_2.ccn          = e212d_2.ccn
                  AND e213d_2.budget_group = e212d_2.budget_group
                  AND e213d_2.inv_ym       = e212d_2.inv_ym
                  AND e213d_2.item         = e212d_2.item
                  AND e213d_2.revision     = e212d_2.revision
                   )
              WHERE
                    e213d_2.ccn          = x_ccn
                AND e213d_2.budget_group = x_budget_group
                AND e213d_2.inv_ym       = x_ym                    -- 棚卸年月（処理対象年月）
                AND (    NVL( e213d_2.ryohin_qty, c_glovia_default_number)   <> 0       -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d_2.hold_qty, c_glovia_default_number)     <> 0
                      OR NVL( e213d_2.outside_qty, c_glovia_default_number)  <> 0
                      OR NVL( e213d_2.inside_qty, c_glovia_default_number)   <> 0
                    )
            )
            /* 2015-03-26  FW)YONEYAMA  add-end       V1.006 */
          ) union_tbl
          INNER JOIN
            item_ccn  item_c           -- <品目マスタ>
            ON
                  item_c.ccn            = union_tbl.ccn
              AND item_c.item           = union_tbl.item
              AND item_c.revision       = union_tbl.revision
              AND item_c.make           = c_flg_y               -- 内作
        GROUP BY union_tbl.ccn
               , union_tbl.budget_group
               , union_tbl.item
               , union_tbl.revision
      ) data_key

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , SUM( NVL( s01.hold_qty, c_glovia_default_number))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number)) AS outside_qty            -- 外部在庫数
          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                AND s02.dec_flg      = c_dec_flg_approval
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
          GROUP BY
              s01.ccn
            , s01.budget_group
            , s01.item
            , s01.revision

        )  c213d_a           -- <棚卸在庫詳細(前月)>
           ON
                 c213d_a.ccn            = data_key.ccn
             AND c213d_a.budget_group   = data_key.budget_group
             AND c213d_a.item           = data_key.item
             AND c213d_a.revision       = data_key.revision

      LEFT OUTER JOIN
         ( 
           /* 2015-03-17  FW)YONEYAMA  update-start  V1.005 */
           --SELECT s01.ccn                                              -- 会社コード
           --     , s01.budget_group                                     -- 予算単位コード
           --     , s01.item                                             -- 品目
           --     , s01.revision                                         -- 版数
           --     , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
           --     /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
           --     , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
           --     , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
           --    /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
           --     , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
           --     , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
           --     , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
           --     , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
           --     , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
           --     , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
           --     , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
           --     , SUM(s01.consumption)       AS consumption            -- 消費
           SELECT s01.ccn                                              -- 会社コード
                , s01.budget_group                                     -- 予算単位コード
                , s01.item                                             -- 品目
                , s01.revision                                         -- 版数
                , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
                , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
                , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
                , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
                , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
                , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
                , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
                , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
                , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
                , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
                , SUM(s01.consumption)       AS consumption            -- 消費
                , SUM(s01.total_prod_qty)    AS total_prod_qty         -- 総生産数
           FROM
             ( SELECT s01_work.ccn                                     -- 会社コード
                    , s01_work.budget_group                            -- 予算単位コード
                    , s01_work.item                                    -- 品目
                    , s01_work.revision                                -- 版数
                    , s01_work.good_qty                                -- 良品生産数
                    , s01_work.quality_loss_qty                        -- 品質確認ロス数
                    , s01_work.function_loss_qty                       -- 工程ロス数
                    , s01_work.loss_defect_qty                         -- 不良ロス数
                    , s01_work.trans_receipt_qty                       -- 振替入庫数
                    , s01_work.trans_issue_qty                         -- 振替出庫数
                    , s01_work.acceptance_qty                          -- 引受数
                    , s01_work.move_receipt_qty                        -- 移動入庫数
                    , s01_work.move_issue_qty                          -- 移動出庫数
                    , s01_work.delivery_qty                            -- 引渡し数
                    , s01_work.consumption                             -- 消費
                    /* 2015-06-29  FW)YONEYAMA  update-start  V1.008 */
                    --, CASE WHEN s01_work.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND zone_a.zone_cd <> SUBSTR( a105d.user_alpha1 , 1, 4)
                    , CASE WHEN s01_work.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND x107d.code_key2 = SUBSTR( a105d.user_alpha1 , 1, 4)
                    /* 2015-06-29  FW)YONEYAMA  update-end    V1.008 */
                        THEN   0
                        ELSE   s01_work.good_qty
                             + s01_work.quality_loss_qty
                             + s01_work.function_loss_qty
                             + s01_work.loss_defect_qty
                      END  AS total_prod_qty                          -- 総生産数
               FROM   c_e225d s01_work
                 /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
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
                           OVER ( PARTITION BY  a116d.ccn
                                              , a116d.budget_group
                                              , a116d.zone_cd
                                ) AS max_date
                       FROM 
                         c_x113d  x113d      -- <予算単位>
                         LEFT OUTER JOIN
                           c_a116d  a116d    -- <ゾーン予算単位紐付マスタ>
                           ON
                                 x113d.ccn                      = a116d.ccn              -- 会社コード
                             AND x113d.budget_group             = a116d.budget_group     -- 予算単位コード
                             AND a116d.effbeg_date             <= g_peve_date            -- 有効開始日
                     ) a116d_data
                     INNER JOIN
                       c_x107d  x107d        -- <汎用マスタ>
                       ON
                             x107d.ccn        = a116d_data.ccn                             -- 会社コード
                         AND x107d.mas_loc    = c_mas_loc_all                              -- マスタロケーション
                         AND x107d.code_key1  = c_zone_not_subject                         -- コードキー1
                   WHERE
                         effbeg_date          = max_date                                   -- 有効開始日
                     AND zone_cd         NOT IN ( x107d.code_key2 )                        -- コードキー２（出庫対象外ゾーン）
                   GROUP BY
                       a116d_data.ccn                                                      -- 会社コード
                     , a116d_data.budget_group                                             -- 予算単位コード
                     , a116d_data.zone_cd                                                  -- ゾーンコード
                 ) zone_a
                 ON
                       zone_a.ccn             = s01_work.ccn                               -- 会社コード
                   AND zone_a.budget_group    = s01_work.budget_group                      -- 予算単位コード
                 INNER JOIN
                   c_a105d  a105d              -- <外付品目マスタ>
                   ON
                         a105d.ccn            = s01_work.ccn                               -- 会社コード
                     AND a105d.item           = s01_work.item                              -- 品目
                     AND a105d.revision       = s01_work.revision                          -- 版数
                 /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
                 /* 2015-06-29  FW)YONEYAMA  add-start     V1.008 */
                 LEFT OUTER JOIN
                   c_x107d  x107d             -- <汎用マスタ>
                   ON
                         x107d.ccn        = s01_work.ccn                                    -- 会社コード
                     AND x107d.mas_loc    = c_mas_loc_all                                   -- マスタロケーション
                     AND x107d.code_key1  = c_codekey1_zone_b                               -- コードキー1
                 /* 2015-06-29  FW)YONEYAMA  add-end       V1.008 */
               WHERE  s01_work.ccn                           = x_ccn
                AND   s01_work.budget_group                  = x_budget_group
                AND   TO_CHAR( s01_work.prod_date, 'YYYYMM') = x_ym
                --AND   s01_work.function_                   = c_jouon_function
             ) s01
             /* 2015-03-17  FW)YONEYAMA  update-end    V1.005 */
           GROUP BY s01.ccn
                  , s01.budget_group
                  , s01.item
                  , s01.revision
        )  c225d_a                                                    -- <充放電工程別生産実績>
         ON
               c225d_a.ccn            = data_key.ccn
           AND c225d_a.budget_group   = data_key.budget_group
           AND c225d_a.item           = data_key.item
           AND c225d_a.revision       = data_key.revision

      INNER JOIN
        item_ccn  item_c_1          -- <品目マスタ>
          ON
                item_c_1.ccn           = data_key.ccn
            AND item_c_1.item          = data_key.item
            AND item_c_1.revision      = data_key.revision
  ;

  ---------------------------------------------
  --  理論在庫詳細データを検索するカーソル
  ---------------------------------------------
  CURSOR cur_theory_stock_detail(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        data_key.ccn                                                                      -- 会社コード
      , data_key.budget_group                                                             -- 予算単位コード
      , data_key.function_                                                                -- 工程コード
      , data_key.line                                                                     -- ラインコード
      , data_key.item                                                                     -- 品目
      , data_key.revision                                                                 -- 版数
      , data_key.car                                                                      -- 車種コード
      , data_key.bind_qty                                                                 -- 拘束数
      , data_key.item_type                                                                -- 品種タイプ
      --, NVL( c213d_a.hold_qty         , c_glovia_default_number) AS hold_qty              -- 保留在庫数
      --, NVL( c213d_a.ryohin_qty       , c_glovia_default_number) AS ryohin_qty            -- 良品在庫数
      --, NVL( c213d_a.outside_qty      , c_glovia_default_number) AS outside_qty           -- 外部在庫数
      --, NVL( c225d_a.good_qty         , c_glovia_default_number) AS good_qty              -- 良品生産数
      --, NVL( c225d_a.loss_defect_qty  , c_glovia_default_number) AS loss_defect_qty       -- 不良ロス数
      --, NVL( c225d_a.trans_receipt_qty, c_glovia_default_number) AS trans_receipt_qty     -- 振替入庫数
      --, NVL( c225d_a.trans_issue_qty  , c_glovia_default_number) AS trans_issue_qty       -- 振替出庫数
      --, NVL( c225d_a.acceptance_qty   , c_glovia_default_number) AS acceptance_qty        -- 引受数
      --, NVL( c225d_a.move_receipt_qty , c_glovia_default_number) AS move_receipt_qty      -- 移動入庫数
      --, NVL( c225d_a.move_issue_qty   , c_glovia_default_number) AS move_issue_qty        -- 移動出庫数
      --, NVL( c225d_a.delivery_qty     , c_glovia_default_number) AS delivery_qty          -- 引渡し数
      --, NVL( c225d_a.consumption      , c_glovia_default_number) AS consumption           -- 消費
      /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.hold_qty          , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.hold_qty           , c_glovia_default_number)
      --  END    AS hold_qty                                                                -- 保留在庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.ryohin_qty        , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.ryohin_qty         , c_glovia_default_number)
      --  END    AS ryohin_qty                                                              -- 良品在庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c213d_a2.outside_qty       , c_glovia_default_number)
      --    ELSE  NVL( c213d_a.outside_qty        , c_glovia_default_number)
      --  END    AS outside_qty                                                             -- 外部在庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.good_qty          , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.good_qty           , c_glovia_default_number)
      --  END    AS good_qty                                                                -- 良品生産数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.loss_defect_qty   , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.loss_defect_qty    , c_glovia_default_number)
      --  END    AS loss_defect_qty                                                         -- 不良ロス数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.trans_receipt_qty , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.trans_receipt_qty  , c_glovia_default_number)
      --  END    AS trans_receipt_qty                                                       -- 振替入庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.trans_issue_qty   , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.trans_issue_qty    , c_glovia_default_number)
      --  END    AS trans_issue_qty                                                         -- 振替出庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.acceptance_qty    , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.acceptance_qty     , c_glovia_default_number)
      --  END    AS acceptance_qty                                                          -- 引受数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.move_receipt_qty  , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.move_receipt_qty   , c_glovia_default_number)
      --  END    AS move_receipt_qty                                                        -- 移動入庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.move_issue_qty    , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.move_issue_qty     , c_glovia_default_number)
      --  END    AS move_issue_qty                                                          -- 移動出庫数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.delivery_qty      , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.delivery_qty       , c_glovia_default_number)
      --  END    AS delivery_qty                                                            -- 引渡し数
      --, CASE WHEN data_key.function_ IN ( c_kobaruto_function, c_hantei_function)
      --    THEN  NVL( c225d_a2.consumption       , c_glovia_default_number)
      --    ELSE  NVL( c225d_a.consumption        , c_glovia_default_number)
      --  END    AS consumption                                                             -- 消費
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.hold_qty            , c_glovia_default_number)
          ELSE  NVL( c213d_a2.hold_qty           , c_glovia_default_number)
        END    AS hold_qty                                                                -- 保留在庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.ryohin_qty          , c_glovia_default_number)
          ELSE  NVL( c213d_a2.ryohin_qty         , c_glovia_default_number)
        END    AS ryohin_qty                                                              -- 良品在庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c213d_a.outside_qty         , c_glovia_default_number)
          ELSE  NVL( c213d_a2.outside_qty        , c_glovia_default_number)
        END    AS outside_qty                                                             -- 外部在庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.good_qty            , c_glovia_default_number)
          ELSE  NVL( c225d_a2.good_qty           , c_glovia_default_number)
        END    AS good_qty                                                                -- 良品生産数
      /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.quality_loss_qty   , c_glovia_default_number)
          ELSE  NVL( c225d_a2.quality_loss_qty  , c_glovia_default_number)
        END    AS quality_loss_qty                                                        -- 品質確認ロス数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.function_loss_qty  , c_glovia_default_number)
          ELSE  NVL( c225d_a2.function_loss_qty , c_glovia_default_number)
        END    AS function_loss_qty                                                       -- 工程ロス数
      /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.loss_defect_qty     , c_glovia_default_number)
          ELSE  NVL( c225d_a2.loss_defect_qty    , c_glovia_default_number)
        END    AS loss_defect_qty                                                         -- 不良ロス数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.trans_receipt_qty   , c_glovia_default_number)
          ELSE  NVL( c225d_a2.trans_receipt_qty  , c_glovia_default_number)
        END    AS trans_receipt_qty                                                       -- 振替入庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.trans_issue_qty     , c_glovia_default_number)
          ELSE  NVL( c225d_a2.trans_issue_qty    , c_glovia_default_number)
        END    AS trans_issue_qty                                                         -- 振替出庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.acceptance_qty      , c_glovia_default_number)
          ELSE  NVL( c225d_a2.acceptance_qty     , c_glovia_default_number)
        END    AS acceptance_qty                                                          -- 引受数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.move_receipt_qty    , c_glovia_default_number)
          ELSE  NVL( c225d_a2.move_receipt_qty   , c_glovia_default_number)
        END    AS move_receipt_qty                                                        -- 移動入庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.move_issue_qty      , c_glovia_default_number)
          ELSE  NVL( c225d_a2.move_issue_qty     , c_glovia_default_number)
        END    AS move_issue_qty                                                          -- 移動出庫数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.delivery_qty        , c_glovia_default_number)
          ELSE  NVL( c225d_a2.delivery_qty       , c_glovia_default_number)
        END    AS delivery_qty                                                            -- 引渡し数
      , CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
          THEN  NVL( c225d_a.consumption         , c_glovia_default_number)
          ELSE  NVL( c225d_a2.consumption        , c_glovia_default_number)
        END    AS consumption                                                             -- 消費
      /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
      /* 2015-06-29  FW)YONEYAMA  update-start  V1.008 */
      --, CASE WHEN data_key.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND zone_a.zone_cd <> SUBSTR( a105d.user_alpha1 , 1, 4)
      , CASE WHEN data_key.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND x107d.code_key2 = SUBSTR( a105d.user_alpha1 , 1, 4)
      /* 2015-06-29  FW)YONEYAMA  update-end    V1.008 */
          THEN   0
          ELSE   CASE WHEN data_key.function_ IN ( c_agng_function, c_jouon_function)
                   THEN   NVL( c225d_a.good_qty           , c_glovia_default_number)
                        + NVL( c225d_a.quality_loss_qty   , c_glovia_default_number)
                        + NVL( c225d_a.function_loss_qty  , c_glovia_default_number)
                        + NVL( c225d_a.loss_defect_qty    , c_glovia_default_number)
                   ELSE   NVL( c225d_a2.good_qty          , c_glovia_default_number)
                        + NVL( c225d_a2.quality_loss_qty  , c_glovia_default_number)
                        + NVL( c225d_a2.function_loss_qty , c_glovia_default_number)
                        + NVL( c225d_a2.loss_defect_qty   , c_glovia_default_number)
                 END
        END    AS total_prod_qty                                                          -- 総生産数
      /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
      /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
    FROM
      ( SELECT
            union_tbl.ccn                                        -- 会社コード
          , union_tbl.budget_group                               -- 予算単位コード
          , union_tbl.item                                       -- 品目
          , union_tbl.revision                                   -- 版数
          , union_tbl.function_                                  -- 工程コード
          , union_tbl.line                                       -- ラインコード
          , union_tbl.car                                        -- 車種コード
          , union_tbl.bind_qty                                   -- 拘束数
          , union_tbl.item_type                                  -- 品種タイプ
        FROM
          (
            ( SELECT
                  e225d.ccn                                        -- 会社コード
                , e225d.budget_group                               -- 予算単位コード
                , e225d.item                                       -- 品目
                , e225d.revision                                   -- 版数
                , e225d.function_                                  -- 工程コード
                , e225d.line                                       -- ラインコード
                --, e225d.car                                        -- 車種コード
                --, e225d.bind_qty                                   -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
                --, CASE WHEN e225d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_null_string
                --    ELSE  e225d.car
                --  END  AS car                                      -- 車種コード
                --, CASE WHEN e225d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_default_number
                --    ELSE  e225d.bind_qty
                --  END  AS bind_qty                                 -- 拘束数
                , CASE WHEN e225d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e225d.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e225d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e225d.bind_qty
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
                , e225d.item_type                                  -- 品種タイプ
              FROM
                c_e225d  e225d                                     -- <充放電工程別生産実績>
              WHERE
                    e225d.ccn                           = x_ccn
                AND e225d.budget_group                  = x_budget_group
                AND TO_CHAR( e225d.prod_date, 'YYYYMM') = x_ym
            )
            
            UNION
            
            ( SELECT
                  e213d.ccn                                        -- 会社コード
                , e213d.budget_group                               -- 予算単位コード
                , e213d.item                                       -- 品目
                , e213d.revision                                   -- 版数
                , e213d.function_                                  -- 工程コード
                , e213d.line                                       -- ラインコード
                --, e213d.car                                        -- 車種コード
                --, e213d.restraint                                  -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
                --, CASE WHEN e213d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_null_string
                --    ELSE  e213d.car
                --  END  AS car                                      -- 車種コード
                --, CASE WHEN e213d.function_ IN ( c_kobaruto_function, c_hantei_function)
                --    THEN  c_glovia_default_number
                --    ELSE  e213d.restraint
                --  END  AS bind_qty                                 -- 拘束数
                , CASE WHEN e213d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e213d.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d.restraint
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
                , e213d.item_type                                  -- 品種タイプ
              FROM
                c_e213d  e213d                                     -- <棚卸在庫詳細(前月)>
              INNER JOIN c_e212d e212d                             -- <棚卸在庫>
                ON (  e213d.ccn          = e212d.ccn
                  AND e213d.budget_group = e212d.budget_group
                  AND e213d.inv_ym       = e212d.inv_ym
                  AND e213d.item         = e212d.item
                  AND e213d.revision     = e212d.revision
                  AND e212d.dec_flg      = c_dec_flg_approval
                   )
              WHERE
                    e213d.ccn          = x_ccn
                AND e213d.budget_group = x_budget_group
                AND e213d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
                AND (    NVL( e213d.ryohin_qty, c_glovia_default_number)   <> 0       -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d.hold_qty, c_glovia_default_number)     <> 0
                      OR NVL( e213d.outside_qty, c_glovia_default_number)  <> 0
                      OR NVL( e213d.inside_qty, c_glovia_default_number)   <> 0
                    )
            )
            
            /* 2015-03-26  FW)YONEYAMA  add-start     V1.006 */
            UNION
            
            ( SELECT
                  e213d_2.ccn                                      -- 会社コード
                , e213d_2.budget_group                             -- 予算単位コード
                , e213d_2.item                                     -- 品目
                , e213d_2.revision                                 -- 版数
                , e213d_2.function_                                -- 工程コード
                , e213d_2.line                                     -- ラインコード
                , CASE WHEN e213d_2.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d_2.car
                    ELSE  c_glovia_null_string
                  END  AS car                                      -- 車種コード
                , CASE WHEN e213d_2.function_ IN ( c_agng_function, c_jouon_function)
                    THEN  e213d_2.restraint
                    ELSE  c_glovia_default_number
                  END  AS bind_qty                                 -- 拘束数
                , e213d_2.item_type                                -- 品種タイプ
              FROM
                c_e213d  e213d_2                                   -- <棚卸在庫詳細(当月)>
              INNER JOIN c_e212d e212d_2                           -- <棚卸在庫>
                ON (  e213d_2.ccn          = e212d_2.ccn
                  AND e213d_2.budget_group = e212d_2.budget_group
                  AND e213d_2.inv_ym       = e212d_2.inv_ym
                  AND e213d_2.item         = e212d_2.item
                  AND e213d_2.revision     = e212d_2.revision
                   )
              WHERE
                    e213d_2.ccn          = x_ccn
                AND e213d_2.budget_group = x_budget_group
                AND e213d_2.inv_ym       = x_ym                    -- 棚卸年月（処理対象年月）
                AND (    NVL( e213d_2.ryohin_qty, c_glovia_default_number)   <> 0       -- 在庫数が0以外のもの(良品・保留・外部・社内のいずれかが0以外）
                      OR NVL( e213d_2.hold_qty, c_glovia_default_number)     <> 0
                      OR NVL( e213d_2.outside_qty, c_glovia_default_number)  <> 0
                      OR NVL( e213d_2.inside_qty, c_glovia_default_number)   <> 0
                    )
            )
            /* 2015-03-26  FW)YONEYAMA  add-end       V1.006 */
            
          ) union_tbl
          INNER JOIN
            item_ccn  item_c                                    -- <品目マスタ>
            ON
                  item_c.ccn            = union_tbl.ccn 
              AND item_c.item           = union_tbl.item
              AND item_c.revision       = union_tbl.revision
              AND item_c.make           = c_flg_y               -- 内作
        GROUP BY union_tbl.ccn
               , union_tbl.budget_group
               , union_tbl.item
               , union_tbl.revision
               , union_tbl.function_
               , union_tbl.line
               , union_tbl.car
               , union_tbl.bind_qty
               , union_tbl.item_type
      ) data_key

      LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.function_                                  -- 工程コード
               , s01.line                                       -- ラインコード
               , s01.car                                        -- 車種コード
               , s01.restraint                                  -- 拘束数
               , s01.item_type                                  -- 品種タイプ
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                AND s02.dec_flg      = c_dec_flg_approval
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
            /* 2015-04-02  FW)YONEYAMA  add-start     V1.007 */
            AND s01.function_   IN ( c_agng_function, c_jouon_function)
            /* 2015-04-02  FW)YONEYAMA  add-end       V1.007 */
          GROUP BY
                 s01.ccn
               , s01.budget_group
               , s01.item
               , s01.revision
               , s01.function_
               , s01.line
               , s01.car
               , s01.restraint
               , s01.item_type

        )  c213d_a                                              -- <棚卸在庫詳細(前月/エージング・常温)>
           ON
                 c213d_a.ccn            = data_key.ccn
             AND c213d_a.budget_group   = data_key.budget_group
             AND c213d_a.item           = data_key.item
             AND c213d_a.revision       = data_key.revision
             AND c213d_a.function_      = data_key.function_
             /* 2015-04-02  FW)YONEYAMA  delete-start  V1.007 */
             --AND c213d_a.function_      IN ( c_agng_function, c_jouon_function)
             /* 2015-04-02  FW)YONEYAMA  delete-end    V1.007 */
             AND c213d_a.line           = data_key.line
             AND c213d_a.car            = data_key.car
             AND c213d_a.restraint      = data_key.bind_qty
             AND c213d_a.item_type      = data_key.item_type

        LEFT OUTER JOIN
        ( SELECT s01.ccn                                        -- 会社コード
               , s01.budget_group                               -- 予算単位コード
               , s01.item                                       -- 品目
               , s01.revision                                   -- 版数
               , s01.function_                                  -- 工程コード
               , s01.line                                       -- ラインコード
               , s01.item_type                                  -- 品種タイプ
               , SUM( NVL( s01.hold_qty, c_glovia_default_number ))    AS hold_qty               -- 保留在庫数
               , SUM( NVL( s01.ryohin_qty, c_glovia_default_number ))  AS ryohin_qty             -- 良品在庫数
               , SUM( NVL( s01.outside_qty, c_glovia_default_number )) AS outside_qty            -- 外部在庫数
          FROM  c_e213d s01                                     -- <棚卸在庫詳細>
            INNER JOIN c_e212d s02                              -- <棚卸在庫>
              ON (  s01.ccn          = s02.ccn
                AND s01.budget_group = s02.budget_group
                AND s01.inv_ym       = s02.inv_ym
                AND s01.item         = s02.item
                AND s01.revision     = s02.revision
                AND s02.dec_flg      = c_dec_flg_approval
                 )
          WHERE s01.ccn          = x_ccn
            AND s01.budget_group = x_budget_group
            AND s01.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（処理対象年月 - １ヶ月）
          GROUP BY
                 s01.ccn
               , s01.budget_group
               , s01.item
               , s01.revision
               , s01.function_
               , s01.line
               , s01.item_type

        )  c213d_a2                                             -- <棚卸在庫詳細(前月/コバルト・判定・2.7系全工程)>
           ON
                 c213d_a2.ccn            = data_key.ccn
             AND c213d_a2.budget_group   = data_key.budget_group
             AND c213d_a2.item           = data_key.item
             AND c213d_a2.revision       = data_key.revision
             AND c213d_a2.function_      = data_key.function_
             /* 2014-12-02  FW)YONEYAMA  del-start     V1.002 */
             --AND c213d_a2.function_      IN ( c_kobaruto_function, c_hantei_function)
             /* 2014-12-02  FW)YONEYAMA  del-end       V1.002 */
             AND c213d_a2.line           = data_key.line
             AND c213d_a2.item_type      = data_key.item_type

        LEFT OUTER JOIN
           ( SELECT s01.ccn                                              -- 会社コード
                  , s01.budget_group                                     -- 予算単位コード
                  , s01.item                                             -- 品目
                  , s01.revision                                         -- 版数
                  , s01.function_                                        -- 工程コード
                  , s01.line                                             -- ラインコード
                  , s01.car                                              -- 車種コード
                  , s01.bind_qty                                         -- 拘束数
                  , s01.item_type                                        -- 品種タイプ
                  , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
                  /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
                  , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
                  , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
                  /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
                  , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
                  , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
                  , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
                  , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
                  , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
                  , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
                  , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
                  , SUM(s01.consumption)       AS consumption            -- 消費

             FROM   c_e225d s01
             WHERE  s01.ccn                           = x_ccn
              AND   s01.budget_group                  = x_budget_group
              AND   TO_CHAR( s01.prod_date, 'YYYYMM') = x_ym
             GROUP BY s01.ccn
                    , s01.budget_group
                    , s01.item
                    , s01.revision
                    , s01.function_
                    , s01.line
                    , s01.car
                    , s01.bind_qty
                    , s01.item_type

           )  c225d_a                                                    -- <充放電工程別生産実績/エージング・常温>
           ON
                 c225d_a.ccn            = data_key.ccn
             AND c225d_a.budget_group   = data_key.budget_group
             AND c225d_a.item           = data_key.item
             AND c225d_a.revision       = data_key.revision
             AND c225d_a.function_      = data_key.function_
             AND c225d_a.function_      IN ( c_agng_function, c_jouon_function)
             AND c225d_a.line           = data_key.line
             AND c225d_a.car            = data_key.car
             AND c225d_a.bind_qty       = data_key.bind_qty
             AND c225d_a.item_type      = data_key.item_type

        LEFT OUTER JOIN
           ( SELECT s01.ccn                                              -- 会社コード
                  , s01.budget_group                                     -- 予算単位コード
                  , s01.item                                             -- 品目
                  , s01.revision                                         -- 版数
                  , s01.function_                                        -- 工程コード
                  , s01.line                                             -- ラインコード
                  , s01.item_type                                        -- 品種タイプ
                  , SUM(s01.good_qty)          AS good_qty               -- 良品生産数
                  /* 2015-01-12  FW)YONEYAMA  add-start     V1.003 */
                  , SUM(s01.quality_loss_qty)  AS quality_loss_qty       -- 品質確認ロス数
                  , SUM(s01.function_loss_qty) AS function_loss_qty      -- 工程ロス数
                  /* 2015-01-12  FW)YONEYAMA  add-end       V1.003 */
                  , SUM(s01.loss_defect_qty)   AS loss_defect_qty        -- 不良ロス数
                  , SUM(s01.trans_receipt_qty) AS trans_receipt_qty      -- 振替入庫数
                  , SUM(s01.trans_issue_qty)   AS trans_issue_qty        -- 振替出庫数
                  , SUM(s01.acceptance_qty)    AS acceptance_qty         -- 引受数
                  , SUM(s01.move_receipt_qty)  AS move_receipt_qty       -- 移動入庫数
                  , SUM(s01.move_issue_qty)    AS move_issue_qty         -- 移動出庫数
                  , SUM(s01.delivery_qty)      AS delivery_qty           -- 引渡し数
                  , SUM(s01.consumption)       AS consumption            -- 消費

             FROM   c_e225d s01
             WHERE  s01.ccn                           = x_ccn
              AND   s01.budget_group                  = x_budget_group
              AND   TO_CHAR( s01.prod_date, 'YYYYMM') = x_ym
             GROUP BY s01.ccn
                    , s01.budget_group
                    , s01.item
                    , s01.revision
                    , s01.function_
                    , s01.line
                    , s01.item_type

           )  c225d_a2                                                   -- <充放電工程別生産実績/コバルト・判定・2.7系全工程>
           ON
                 c225d_a2.ccn            = data_key.ccn
             AND c225d_a2.budget_group   = data_key.budget_group
             AND c225d_a2.item           = data_key.item
             AND c225d_a2.revision       = data_key.revision
             AND c225d_a2.function_      = data_key.function_
             /* 2014-12-02  FW)YONEYAMA  del-start     V1.002 */
             --AND c225d_a2.function_      IN ( c_kobaruto_function, c_hantei_function)
             /* 2014-12-02  FW)YONEYAMA  del-end       V1.002 */
             AND c225d_a2.line           = data_key.line
             AND c225d_a2.item_type      = data_key.item_type
        
        /* 2015-06-29  FW)YONEYAMA  add-start     V1.008 */
        LEFT OUTER JOIN
          c_x107d  x107d             -- <汎用マスタ>
          ON
                x107d.ccn        = data_key.ccn                                    -- 会社コード
            AND x107d.mas_loc    = c_mas_loc_all                                   -- マスタロケーション
            AND x107d.code_key1  = c_codekey1_zone_b                               -- コードキー1
        /* 2015-06-29  FW)YONEYAMA  add-end       V1.008 */
        
        INNER JOIN
          item_ccn  item_c_1          -- <品目マスタ>
          ON
                item_c_1.ccn           = data_key.ccn
            AND item_c_1.item          = data_key.item
            AND item_c_1.revision      = data_key.revision
        /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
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
                  OVER ( PARTITION BY  a116d.ccn
                                     , a116d.budget_group
                                     , a116d.zone_cd
                        ) AS max_date
              FROM 
                c_x113d  x113d      -- <予算単位>
                LEFT OUTER JOIN
                  c_a116d  a116d    -- <ゾーン予算単位紐付マスタ>
                  ON
                        x113d.ccn                      = a116d.ccn              -- 会社コード
                    AND x113d.budget_group             = a116d.budget_group     -- 予算単位コード
                    AND a116d.effbeg_date             <= g_peve_date            -- 有効開始日
            ) a116d_data
            INNER JOIN
              c_x107d  x107d        -- <汎用マスタ>
              ON
                    x107d.ccn        = a116d_data.ccn                             -- 会社コード
                AND x107d.mas_loc    = c_mas_loc_all                              -- マスタロケーション
                AND x107d.code_key1  = c_zone_not_subject                         -- コードキー1
          WHERE
                effbeg_date          = max_date                                   -- 有効開始日
            AND zone_cd         NOT IN ( x107d.code_key2 )                        -- コードキー２（出庫対象外ゾーン）
          GROUP BY
              a116d_data.ccn                                                      -- 会社コード
            , a116d_data.budget_group                                             -- 予算単位コード
            , a116d_data.zone_cd                                                  -- ゾーンコード
        ) zone_a
        ON
              zone_a.ccn             = data_key.ccn                               -- 会社コード
          AND zone_a.budget_group    = data_key.budget_group                      -- 予算単位コード
        INNER JOIN
          c_a105d  a105d              -- <外付品目マスタ>
          ON
                a105d.ccn            = data_key.ccn                               -- 会社コード
            AND a105d.item           = data_key.item                              -- 品目
            AND a105d.revision       = data_key.revision                          -- 版数
        /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
  ;

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -----------------------
  -- 処理区分１
  -----------------------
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


  -----------------------
  -- 処理区分２
  -----------------------

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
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
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

  -- 理論在庫テーブル削除処理
  PROCEDURE pr_del_e215d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  -- 理論在庫詳細テーブル削除処理
  PROCEDURE pr_del_e228d(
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


  -----------------------
  -- 処理区分３
  -----------------------
  -- 理論在庫・材料収支テーブル登録処理
  FUNCTION fn_add_theorystock_balance(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  -- 仕掛品収支テーブル登録処理
  PROCEDURE pr_add_e216d(
    p_e216d            IN  c_e216d%ROWTYPE
  );

  -- 理論在庫テーブル登録処理
  PROCEDURE pr_add_e215d(
    p_e215d            IN  c_e215d%ROWTYPE
  );

  -- 理論在庫詳細テーブル登録処理
  PROCEDURE pr_add_e228d(
    p_e228d            IN  c_e228d%ROWTYPE
  );

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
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
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

  /* 2017-10-02  FJ)AGATA     add-start     V1.011 */
  -- 製造締後収支差分テーブル登録処理
  PROCEDURE pr_insert_e231d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  /* 2017-10-02  FJ)AGATA     add-end       V1.011 */

/*******************************************************************************
  タイプ : ファンクション
  機能   : 収支テーブル（仕掛品-充放電）反映
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e05015q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_e0515q_main(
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
  g_active_proc := 'fn_e0515q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.010 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.010 */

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

END fn_e0515q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 処理対象年月を取得し、収支表データ作成（仕掛品-充放電）を呼び出す。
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
  v_bat_execute_ym := SUBSTR( p_execute_datetime, 1, 6 );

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
  機能   : 収支データ作成（仕掛品-充放電）処理呼び出し
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支データ作成（仕掛品-充放電）処理を実行する。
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
    -- 処理結果ログ出力
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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
  機能   : 収支表データ作成（仕掛品-充放電）処理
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

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
  -- 仕掛品収支ワークテーブル再作成処理
  pr_add_make_balance_work( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

  -- [理論在庫]を削除
  pr_del_e215d( p_ccn, p_exe_ym, p_budget_group);

  -- [理論在庫詳細]を削除
  pr_del_e228d( p_ccn, p_exe_ym, p_budget_group);

  -- [仕掛品収支]を削除
  pr_del_e216d( p_ccn, p_exe_ym, p_budget_group);

  -- 仕掛品収支・理論在庫・理論在庫詳細テーブル登録処理
  IF fn_add_theorystock_balance( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  /* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
  -- 仕掛品収支・仕掛品収支ワークの比較処理
  pr_check_make_balance( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_make_balance;


/* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 仕掛品収支ワークテーブル再作成処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           収支月締承認テーブルの承認ステータスが"2"(製造承認済)の場合は、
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
/* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */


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
  v_del_count               NUMBER(10);                                -- 削除件数
  v_save_active_proc        CHAR(30);                                  -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e215d';

  -- [理論在庫]を削除
  DELETE
  FROM  c_e215d  e215d   
  WHERE e215d.ccn             = p_ccn                                  -- 会社コード
    AND e215d.budget_group    = p_budget_group                         -- 予算単位コード
    AND e215d.stock_ym        = p_exe_ym                               -- 在庫年月
    AND e215d.item IN ( SELECT
                          itm_ccn.item                                 -- 品目
                        FROM 
                          item_ccn  itm_ccn       -- <品目マスタ>
                          INNER JOIN
                            c_e215d  e215d
                            ON
                                  e215d.ccn      = itm_ccn.ccn         -- 会社コード
                              AND e215d.item     = itm_ccn.item        -- 品目
                              AND e215d.revision = itm_ccn.revision    -- 版数
                        WHERE 
                          itm_ccn.make           = c_flg_y             -- 内作
                      )
     AND e215d.revision IN ( SELECT
                               itm_ccn2.revision                       -- 版数
                             FROM 
                               item_ccn  itm_ccn2  -- <品目マスタ>
                             INNER JOIN
                               c_e215d  e215d
                               ON
                                   e215d.ccn      = itm_ccn2.ccn       -- 会社コード
                               AND e215d.item     = itm_ccn2.item      -- 品目
                               AND e215d.revision = itm_ccn2.revision  -- 版数
                             WHERE
                               itm_ccn2.make     = c_flg_y             -- 内作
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
  機能   : 理論在庫詳細テーブル削除処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に、
           理論在庫詳細テーブルを削除する。
  名前   : pr_del_e228d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_del_e228d(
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
  g_active_proc := 'pr_del_e228d';

  -- [理論在庫詳細]を削除
  DELETE
  FROM  c_e228d  e228d   
  WHERE e228d.ccn             = p_ccn                                 -- 会社コード
    AND e228d.budget_group    = p_budget_group                        -- 予算単位コード
    AND e228d.stock_ym        = p_exe_ym                              -- 在庫年月
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '理論在庫詳細　削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [理論在庫]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0238, c_message_E0238);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_e228d;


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
  v_del_count               NUMBER(10);                          -- 削除件数
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_del_e216d';

  -- [仕掛品収支]を削除
  DELETE
    FROM c_e216d e216d
   WHERE e216d.ccn          = p_ccn                                    -- 会社コード
     AND e216d.ym           = p_exe_ym                                 -- 年月
     AND e216d.budget_group = p_budget_group                           -- 予算単位コード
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


/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕掛品収支・理論在庫・理論在庫詳細テーブル登録処理
  概要   : 仕掛品収支テーブル登録処理、理論在庫テーブル登録処理、理論在庫詳細テーブル登録処理を実行する。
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
  v_e216d                   c_e216d%ROWTYPE;                      -- 材料収支テーブルレコード
  v_e228d                   c_e228d%ROWTYPE;                      -- 理論在庫詳細テーブルレコード

  v_ins_count1              NUMBER(10) := 0;                      -- レコード追加件数
  v_ins_count2              NUMBER(10) := 0;                      -- レコード追加件数
  v_ins_count3              NUMBER(10) := 0;                      -- レコード追加件数

  v_ret_code                NUMBER(3);                            -- 処理結果の戻り値
  v_save_active_proc        CHAR(30);                             -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_add_theorystock_balance';

  -----------------------------
  --  仕掛品収支登録
  -----------------------------
  -- 処理対象データを検索
  FOR rec IN cur_balance_data (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count1 := v_ins_count1 + 1;
    
    -- 仕掛品収支テーブルのレコード編集
    v_e216d.ccn                      := rec.ccn;                                     -- 会社コード
    v_e216d.ym                       := p_exe_ym;                                    -- 年月
    v_e216d.budget_group             := rec.budget_group;                            -- 予算単位コード
    v_e216d.function_                := rec.function_;                               -- 工程コード
    v_e216d.item                     := rec.item;                                    -- 品目
    v_e216d.revision                 := rec.revision;                                -- 版数
    v_e216d.item_type                := rec.item_type;                               -- 品種タイプ
    v_e216d.cus_buy_loc              := c_glovia_null_string;                        -- 顧客品目番号
    v_e216d.cus_rev                  := c_glovia_null_string;                        -- 顧客品目版数
    v_e216d.car                      := rec.car;                                     -- 車種
    v_e216d.bind_qty                 := rec.bind_qty;                                -- 拘束数
    
    IF EXTRACT( MONTH FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) < 4 THEN                 -- 年度
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))) - 1);
    ELSE
      v_e216d.fiscal_year := TO_CHAR( EXTRACT( YEAR FROM ( TO_DATE( p_exe_ym, 'YYYYMM'))));
    END IF;
    
    v_e216d.budget_group_name        := rec.budget_group_name;                       -- 予算単位名
    v_e216d.mas_loc                  := rec.mas_loc;                                 -- マスタロケーション
    v_e216d.mas_loc_description      := rec.mloc_desc;                               -- 工場名
    v_e216d.zone_cd                  := rec.zone_cd;                                 -- ゾーンコード
    v_e216d.zone_name                := rec.zone_name;                               -- ゾーン名
    --v_e216d.item_description         := rec.car;                                     -- 品名
    
    IF  v_e216d.function_ IN ( c_kobaruto_function, c_hantei_function) THEN
      v_e216d.item_description       := c_glovia_null_string;
    /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
    --ELSE
    --  v_e216d.item_description       := rec.car;
    ELSIF v_e216d.function_ IN ( c_agng_function, c_jouon_function) THEN
      /* 2015-02-19  FW)YONEYAMA  update-start  V1.004 */
      --v_e216d.item_description       := rec.car;
      IF rec.module_name IS NULL THEN
        -- モジュール端数管理名が取得できない：車種コード
        v_e216d.item_description       := rec.car;
      ELSE
        -- モジュール端数管理名が取得できる：モジュール端数管理名称
        v_e216d.item_description       := rec.module_name;
      END IF;
    ELSE
      /** 充放電2.7系は品名 **/
      v_e216d.item_description       := rec.description;
    /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
    END IF;                                                                          -- 品名
    
    v_e216d.popular_name             := rec.div_dtl_no_name;                         -- 通称
    v_e216d.buy_um                   := rec.buy_um;                                  -- 購買単位
    v_e216d.lastmon_stock_qty        := rec.pre_ryohin_qty + rec.pre_hold_qty;       -- 前月在庫数 = 前月の良品在庫数 + 前月の保留在庫数
    v_e216d.good_prod_qty            := rec.good_qty;                                -- 良品生産数
    
    /* 2014-12-02  FW)YONEYAMA  update-start  V1.002 */
    --v_e216d.total_prod_qty           := rec.good_qty + rec.loss_defect_qty;
    /* 2015-06-29  FW)YONEYAMA  update-start  V1.008 */
    --IF v_e216d.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND rec.zone_cd <> rec.item_zone THEN
    IF v_e216d.function_ IN ( c_serukan_function1, c_serukan_function2 ) AND rec.b_zone_code = rec.item_zone THEN
    /* 2015-06-29  FW)YONEYAMA  update-end    V1.008 */
      v_e216d.total_prod_qty         := c_glovia_default_number;                     -- 総生産数：未設定（セル間溶接の材料）
    ELSE
      /* 2015-01-12  FW)YONEYAMA  update-start  V1.003 */
      --v_e216d.total_prod_qty         := rec.good_qty + rec.loss_defect_qty;
      v_e216d.total_prod_qty         :=   rec.good_qty
                                        + rec.quality_loss_qty
                                        + rec.function_loss_qty
                                        + rec.loss_defect_qty;          -- 総生産数 = 良品生産数 + 品質確認ロス数 + 工程ロス数 + 不良数
      /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
    END IF;
    /* 2014-12-02  FW)YONEYAMA  update-end    V1.002 */
    
    v_e216d.acceptance_qty           := rec.acceptance_qty;                          -- 引受数
    /* 2015-01-12  FW)YONEYAMA  update-start  V1.003 */
    --v_e216d.quality_loss_qty         := c_glovia_default_number;
    --v_e216d.function_loss_qty        := c_glovia_default_number;
    v_e216d.quality_loss_qty         := rec.quality_loss_qty;                        -- 品質確認ロス数
    v_e216d.function_loss_qty        := rec.function_loss_qty;                       -- 工程ロス数
    /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
    
    v_e216d.defect_qty               := rec.loss_defect_qty;                         -- 不良数
    v_e216d.trans_issue_qty          := rec.trans_issue_qty - rec.trans_receipt_qty; -- 振替出庫数
    v_e216d.move_issue_qty           := rec.move_issue_qty  - rec.move_receipt_qty;  -- 移動出庫数
    v_e216d.delivery_qty             := rec.delivery_qty;                            -- 引渡し数
    v_e216d.consumption              := rec.consumption;                             -- 消費
    v_e216d.theory_stock_qty         :=                                              -- 理論在庫数
                                          rec.pre_ryohin_qty + rec.pre_hold_qty            -- 前月の良品在庫数 + 前月の保留在庫数(=前月在庫数)
                                        --+ rec.good_qty       + rec.loss_defect_qty
                                        /* 2015-03-17  FW)YONEYAMA  update-start  V1.005 */
                                        --+ rec.good_qty
                                        + v_e216d.total_prod_qty                       -- 総生産数
                                        /* 2015-03-17  FW)YONEYAMA  update-end    V1.005 */
                                        + rec.acceptance_qty                              -- 引受数
                                        - (   rec.delivery_qty    + rec.consumption       -- 引渡し数 + 消費
                                            + rec.trans_issue_qty - rec.trans_receipt_qty -- 振替出庫数 + 振替入庫数(=振替出庫数)
                                            + rec.move_issue_qty  - rec.move_receipt_qty  -- 移動出庫数 + 移動入庫数(=移動出庫数)
                                          )
                                        /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
                                        - (   rec.quality_loss_qty
                                            + rec.function_loss_qty
                                            + rec.loss_defect_qty
                                          );                                              -- 品質確認ロス数 + 工程ロス数 + 不良数
                                        /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
    v_e216d.reserve_stock_qty        := rec.hold_qty;                                -- 保留在庫数
    v_e216d.good_stock_qty           := rec.ryohin_qty;                              -- 良品在庫数
    v_e216d.disp_order               := v_ins_count1;                                -- 表示順
    v_e216d.user_alpha1              := c_glovia_null_string;                        -- ユーザ英字１
    v_e216d.user_alpha2              := c_glovia_null_string;                        -- ユーザ英字２
    v_e216d.user_alpha3              := c_glovia_null_string;                        -- ユーザ英字３
    v_e216d.user_num1                := c_glovia_default_number;                     -- ユーザ数字１
    v_e216d.user_num2                := c_glovia_default_number;                     -- ユーザ数字２
    v_e216d.user_num3                := c_glovia_default_number;                     -- ユーザ数字３
    --v_e216d.user_date                := NULL;
    --v_e216d.user_time                := c_glovia_null_string;
    v_e216d.user_date                := TRUNC( g_bat_start_datetime);                -- ユーザ日付(バッチ処理開始日付)
    v_e216d.user_time                := TO_CHAR( g_bat_start_datetime , 'HH24MISS'); -- ユーザ時間(バッチ処理開始時刻)
    v_e216d.lock_date                := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_e216d.lock_time                := TO_CHAR( SYSDATE , 'HH24MISS');              -- タイムスタンプ時刻
    v_e216d.insert_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_e216d.insert_program           := c_program_name;                              -- データ登録元プログラム
    v_e216d.insert_id                := c_resource_id;                               -- データ登録元リソース
    v_e216d.update_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_e216d.update_program           := c_program_name;                              -- データ更新元プログラム
    v_e216d.update_id                := c_resource_id;                               -- データ更新元リソース
    
    -- 仕掛品収支テーブル登録処理
    pr_add_e216d( v_e216d);
    
  END LOOP;


  -----------------------------
  --  理論在庫登録
  -----------------------------
  -- 処理対象データを検索
  FOR rec IN cur_theory_stock (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count2 := v_ins_count2 + 1;
    -- 理論在庫テーブルのレコード編集
    v_e215d.ccn                      := rec.ccn;                                     -- 会社コード
    v_e215d.budget_group             := rec.budget_group;                            -- 予算単位コード
    v_e215d.stock_ym                 := p_exe_ym;                                    -- 在庫年月
    v_e215d.item                     := rec.item;                                    -- 品目
    v_e215d.revision                 := rec.revision;                                -- 版数
    v_e215d.qty                      :=                                                   -- 在庫数
                                          rec.ryohin_qty + rec.hold_qty                   -- 前月の良品在庫数 + 前月の保留在庫数
                                        --+ rec.good_qty   + rec.loss_defect_qty
                                        /* 2015-03-17  FW)YONEYAMA  update-start  V1.005 */
                                        --+ rec.good_qty
                                        + rec.total_prod_qty                              -- 総生産数
                                        /* 2015-03-17  FW)YONEYAMA  update-end    V1.005 */
                                        + rec.acceptance_qty                              -- 引受数
                                        - (   rec.delivery_qty    + rec.consumption       -- 引渡し数 + 消費
                                            + rec.trans_issue_qty - rec.trans_receipt_qty -- 振替出庫数 + 振替入庫数
                                            + rec.move_issue_qty  - rec.move_receipt_qty  -- 移動出庫数 + 移動入庫数 
                                          )
                                        /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
                                        - (   rec.quality_loss_qty
                                            + rec.function_loss_qty
                                            + rec.loss_defect_qty
                                          );                                              -- 品質確認ロス数 + 工程ロス数 + 不良数
                                        /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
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


  -----------------------------
  --  理論在庫詳細登録
  -----------------------------
  -- 処理対象データを検索
  FOR rec IN cur_theory_stock_detail (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    
    v_ins_count3 := v_ins_count3 + 1;
    
    -- 理論在庫詳細テーブルのレコード編集
    v_e228d.ccn                      := rec.ccn;                                     -- 会社コード
    v_e228d.budget_group             := rec.budget_group;                            -- 予算単位コード
    v_e228d.stock_ym                 := p_exe_ym;                                    -- 在庫年月
    v_e228d.function_                := rec.function_;                               -- 工程コード
    v_e228d.line                     := rec.line;                                    -- ラインコード
    v_e228d.item                     := rec.item;                                    -- 品目
    v_e228d.revision                 := rec.revision;                                -- 版数
    v_e228d.disp_seq                 := c_glovia_default_number;                     -- 表示順(未設定)
    v_e228d.car                      := rec.car;                                     -- 車種コード
    v_e228d.restraint                := rec.bind_qty;                                -- 拘束数
    v_e228d.item_type                := rec.item_type;                               -- 品種タイプ
    v_e228d.qty                      :=                                                   -- 在庫数
                                          rec.ryohin_qty + rec.hold_qty                   -- 前月の良品在庫数 + 前月の保留在庫数
                                        --+ rec.good_qty   + rec.loss_defect_qty            -- 良品生産数 + 不良数
                                        /* 2015-03-17  FW)YONEYAMA  update-start  V1.005 */
                                        --+ rec.good_qty
                                        + rec.total_prod_qty                              -- 総生産数
                                        /* 2015-03-17  FW)YONEYAMA  update-end    V1.005 */
                                        + rec.acceptance_qty                              -- 引受数
                                        - (   rec.delivery_qty    + rec.consumption       -- 引渡し数 + 消費
                                            + rec.trans_issue_qty - rec.trans_receipt_qty -- 振替出庫数 + 振替入庫数
                                            + rec.move_issue_qty  - rec.move_receipt_qty  -- 移動出庫数 + 移動入庫数 
                                          )
                                        /* 2015-03-17  FW)YONEYAMA  add-start     V1.005 */
                                        - (   rec.quality_loss_qty
                                            + rec.function_loss_qty
                                            + rec.loss_defect_qty
                                          );                                              -- 品質確認ロス数 + 工程ロス数 + 不良数
                                        /* 2015-03-17  FW)YONEYAMA  add-end       V1.005 */
    v_e228d.user_alpha1              := c_glovia_null_string;                        -- ユーザ英字１
    v_e228d.user_alpha2              := c_glovia_null_string;                        -- ユーザ英字２
    v_e228d.user_alpha3              := c_glovia_null_string;                        -- ユーザ英字３
    v_e228d.user_num1                := c_glovia_default_number;                     -- ユーザ数字１
    v_e228d.user_num2                := c_glovia_default_number;                     -- ユーザ数字２
    v_e228d.user_num3                := c_glovia_default_number;                     -- ユーザ数字３
    v_e228d.user_date                := NULL;                                        -- ユーザ日付
    v_e228d.user_time                := c_glovia_null_string;                        -- ユーザ時間
    v_e228d.lock_date                := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_e228d.lock_time                := TO_CHAR( SYSDATE , 'HH24MISS');              -- タイムスタンプ時刻
    v_e228d.insert_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_e228d.insert_program           := c_program_name;                              -- データ登録元プログラム
    v_e228d.insert_id                := c_resource_id;                               -- データ登録元リソース
    v_e228d.update_dtm               := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_e228d.update_program           := c_program_name;                              -- データ更新元プログラム
    v_e228d.update_id                := c_resource_id;                               -- データ更新元リソース
    
    -- ログ --
    --g_buffer := '会社コード　　予算単位コード　　在庫年月　　工程コード　　ラインコード　　品目　　版数　　車種コード　　拘束数　　品種タイプ　　前月保留在庫　　前月良品在庫';
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --g_buffer := v_e228d.ccn || '　　' || v_e228d.budget_group || '　　' || v_e228d.stock_ym || '　　' || v_e228d.function_ || '　　' || v_e228d.line || '　　' || v_e228d.item || '　　' || v_e228d.revision || '　　' || v_e228d.car || '　　' || v_e228d.restraint || '　　' || v_e228d.item_type || '　　' || rec.ryohin_qty || '　　' || rec.hold_qty;
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 理論在庫詳細テーブル登録処理
    pr_add_e228d( v_e228d );
    
  END LOOP;

  -- ログ --
  g_buffer := '仕掛品収支テーブル　追加件数：' || TO_CHAR( v_ins_count1 );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫テーブル　追加件数：' || TO_CHAR( v_ins_count2 );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '理論在庫詳細テーブル　追加件数：' || TO_CHAR( v_ins_count3 );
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
    , item_type                             -- 品種タイプ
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
    , trans_issue_qty                       -- 振替出庫数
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
    , p_e216d.item_type                     -- 品種タイプ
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
    g_buffer := '品種タイプ：' || p_e216d.item_type;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '顧客品目番号：' || p_e216d.cus_buy_loc;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '顧客品目版数：' || p_e216d.cus_rev;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '車種：' || p_e216d.car;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '拘束数：' || p_e216d.bind_qty;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e216d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 理論在庫テーブル登録処理
  概要   : [理論在庫]に１レコード追加する。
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

  -- [理論在庫] に１レコード追加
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

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 理論在庫詳細テーブル登録処理
  概要   : [理論在庫詳細]に１レコード追加する。
  名前   : pr_add_e228d
--------------------------------------------------------------------------------
  パラメタ一覧
     p_ccn            IN  会社コード
     p_exe_ym         IN  処理対象年月
     p_budget_group   IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_e228d(
  p_e228d     IN  c_e228d%ROWTYPE
  )
IS
  
  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e228d';

  -- [理論在庫] に１レコード追加
  INSERT INTO c_e228d
    ( ccn                                   -- 会社コード
    , budget_group                          -- 予算単位コード
    , stock_ym                              -- 在庫年月
    , function_                             -- 工程コード
    , line                                  -- ラインコード
    , item                                  -- 品目
    , revision                              -- 版数
    , car                                   -- 車種コード
    , restraint                             -- 拘束数
    , item_type                             -- 品種タイプ
    , disp_seq                              -- 表示順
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
    ( p_e228d.ccn                           -- 会社コード
    , p_e228d.budget_group                  -- 予算単位コード
    , p_e228d.stock_ym                      -- 在庫年月
    , p_e228d.function_                     -- 工程コード
    , p_e228d.line                          -- ラインコード
    , p_e228d.item                          -- 品目
    , p_e228d.revision                      -- 版数
    , p_e228d.car                           -- 車種コード
    , p_e228d.restraint                     -- 拘束数
    , p_e228d.item_type                     -- 品種タイプ
    , p_e228d.disp_seq                      -- 表示順
    , p_e228d.qty                           -- 在庫数
    , p_e228d.user_alpha1                   -- ユーザ英字１
    , p_e228d.user_alpha2                   -- ユーザ英字２
    , p_e228d.user_alpha3                   -- ユーザ英字３
    , p_e228d.user_num1                     -- ユーザ数字１
    , p_e228d.user_num2                     -- ユーザ数字２
    , p_e228d.user_num3                     -- ユーザ数字３
    , p_e228d.user_date                     -- ユーザ日付
    , p_e228d.user_time                     -- ユーザ時間
    , p_e228d.lock_date                     -- タイムスタンプ日付
    , p_e228d.lock_time                     -- タイムスタンプ時刻
    , p_e228d.insert_dtm                    -- データ登録日時
    , p_e228d.insert_program                -- データ登録元プログラム
    , p_e228d.insert_id                     -- データ登録元リソース
    , p_e228d.update_dtm                    -- データ更新日時
    , p_e228d.update_program                -- データ更新元プログラム
    , p_e228d.update_id                     -- データ更新元リソース
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

EXCEPTION

  WHEN OTHERS THEN

    -- [理論在庫詳細]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0191, c_message_E0191);      --エラーメッセージ
    g_buffer := '会社コード：' || p_e228d.ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_e228d.budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '在庫年月：' || p_e228d.stock_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '工程コード：' || p_e228d.function_;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'ラインコード：' || p_e228d.line;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品目：' || p_e228d.item;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_e228d.revision;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '車種コード：' || p_e228d.car;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '拘束数：' || p_e228d.restraint;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品種タイプ：' || p_e228d.item_type;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '表示順：' || p_e228d.disp_seq;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e228d;


/* 2015-09-02  FW)YONEYAMA  add-start     V1.009 */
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

	  /* 2017-10-02  FJ)AGATA     add-start     V1.011 */
      -- 製造締後収支差分の登録(収支変更あり)
      pr_insert_e231d( p_ccn, p_exe_ym, p_budget_group );
      /* 2017-10-02  FJ)AGATA     add-end       V1.011 */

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
/* 2015-09-02  FW)YONEYAMA  add-end       V1.009 */

/* 2017-10-02  FJ)AGATA     add-start     V1.011 */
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
/* 2017-10-02  FJ)AGATA     add-end       V1.011 */

END C_E0515Q;