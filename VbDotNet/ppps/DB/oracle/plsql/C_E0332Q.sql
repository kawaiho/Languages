create or replace PACKAGE "C_E0332Q" AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 材料消費
  概要   : 材料消費データを作成する
  名前   : C_E0332Q
  履歴   :
    2014-02-21  FW)SAKAKURA  新規作成  V1.001
    2015-02-11  FW)YONEYAMA  更新      V1.002
         ・選択品番の選択順序を変更
    2015-02-25  FW)YONEYAMA  更新      V1.003
         ・収支表出力対象外ゾーンは消費させない処理を追加
    2015-03-13  FW)YONEYAMA  更新      V1.004
         ・材料消費で展開する対象を生産実績の良品生産数が0以外
           または 不良ロス実績の不良数が0以外に変更
           (消費数が0になるケースは展開処理を行わない）
         ・仕掛品の不良数を材料に展開する処理を削除
           (仕掛品の不良は消費として生産実績材料に登録されている為、不要）
    2015-03-20  FW)YONEYAMA  更新      V1.005
         ・使用していない処理を削除(2015-03-13修正で不要になった箇所）
         ・消費する材料をライン毎または予算単位毎に指定できるように修正
    2015-04-01  FW)YONEYAMA  更新      V1.006
         ・ゾーン予算紐付マスタの取得条件を修正
         ・材料取消のpeve入出庫履歴の削除条件を修正
    2015-04-21  FW)YONEYAMA  更新      V1.007
         ・選択品番のみ、消費する材料を検索する処理に修正し、
           同じ材料が複数の不良項目に設定されている場合にも対応する
    2015-04-27  FW)YONEYAMA  更新      V1.008
         ・2.7系の電池区分か判定する条件を修正(汎用マスタを使用)
    2015-05-07  FW)YONEYAMA  更新      V1.009
         ・材料取消のpeve入出庫履歴の削除条件を修正(Cゾーンの予算単位の条件を追加)
    2015-09-25  FW)YONEYAMA  更新      V1.010
         ・ログの出力単位を１日単位に変更
    2016-02-02  FW)OHKUBO  更新        V1.011
         ・不良年月を生産日に変更
    2016-02-24  FW)AGATA   更新        V1.012
         ・選択品のモジュールで、生産実績品目に品種が設定されていない場合の対応
    2018-01-08  FJ)AGATA     更新      V1.013
         ・正展開モジュールをC_X9105QからC_R2B02Qに変更
*******************************************************************************/

  -- 材料消費データ作成処理
  FUNCTION fn_E0332q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_budget_group      IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 主処理
  FUNCTION fn_main(
      p_ccn               IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_budget_group      IN  VARCHAR2
    ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0332Q;
/
create or replace PACKAGE BODY "C_E0332Q" AS
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0332Q';
  c_program_name2           CONSTANT VARCHAR2(5) := '0332Q';

  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- エラー --
  c_messageid_E0001         CONSTANT VARCHAR2(5)   := 'E0001';
  c_message_E0001           CONSTANT VARCHAR2(100) := '異常終了しました。';

  c_messageid_E0186         CONSTANT VARCHAR2(5)   := 'E0186';
  c_message_E0186           CONSTANT VARCHAR2(100) := '生産実績材料[C_E221D]の登録でエラーが発生しました。';

  c_messageid_E0187         CONSTANT VARCHAR2(5)   := 'E0187';
  c_message_E0187           CONSTANT VARCHAR2(100) := '不良ロス実績材料[C_E227D]の登録でエラーが発生しました。';

  c_messageid_E0188         CONSTANT VARCHAR2(5)   := 'E0188';
  c_message_E0188           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';

  c_messageid_E0230         CONSTANT VARCHAR2(5)   := 'E0230';
  c_message_E0230           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の削除でエラーが発生しました。';

  c_messageid_E0235         CONSTANT VARCHAR2(5)   := 'E0235';
  c_message_E0235           CONSTANT VARCHAR2(100) := '生産実績材料[C_E221D]の削除でエラーが発生しました。';

  c_messageid_E0236         CONSTANT VARCHAR2(5)   := 'E0236';
  c_message_E0236           CONSTANT VARCHAR2(100) := '不良ロス実績材料[C_E227D]の削除でエラーが発生しました。';

  -- 初期値 --
  c_glovia_null_string      CONSTANT VARCHAR2(1)  := ' ';      -- 空値
  c_ret_code_ok             CONSTANT NUMBER(3)    := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)    := 100;      -- 異常終了

  c_proc_st_true            CONSTANT VARCHAR2(1)  := '1';           -- 承認済み
  c_inv_st_true             CONSTANT VARCHAR2(2)  := '01';          -- 棚卸承認済み
  c_num_type1               CONSTANT VARCHAR2(7)  := 'E_ISSUE';     -- 番号種別-材料消費（peve入出庫履歴No取得用)
  c_num_type2               CONSTANT VARCHAR2(9)  := 'E_RECEIPT';   -- 番号種別-完成入庫（peve入出庫履歴No取得用)
  c_sentakuhin              CONSTANT VARCHAR2(1)  := ' ';           -- 選択品
  c_flg_y                   CONSTANT VARCHAR2(1)  := 'Y';           -- フラグ：'Y'
  c_bcr_type_current        CONSTANT VARCHAR2(3)  := 'CUR';         -- BCR種別 = 'CUR' (カレント)
  c_level_zero              CONSTANT NUMBER(1)    := 0;             -- S_MLBOMのLVL_比較用
  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';         -- MAS_LOC = 'ALL'
  c_codekey1_zone_b         CONSTANT VARCHAR2(30) := 'ZONE_B';      -- 汎用マスタ用  コードキー１(Ｂゾーン)
  c_codekey1_zone_c         CONSTANT VARCHAR2(30) := 'ZONE_C';      -- 汎用マスタ用  コードキー１(Ｃゾーン)
  /* 2015-04-27  FW)YONEYAMA  add-start     V1.008 */
  c_np27_code_key1          CONSTANT VARCHAR2(30) := 'HPL2.7_GROUPING';    -- 汎用マスタ取得キー（NP2.7系の電池区分グループ）
  /* 2015-04-27  FW)YONEYAMA  add-end       V1.008 */
  --c_code_key1               CONSTANT VARCHAR2(17) := 'ZONE_POS_KNEADING';  -- ゾーンコード = 正極練合を取得するためのキー。
  c_type_div_no1            CONSTANT VARCHAR2(6)  := 'A03001';      -- 区分明細マスタ用（品種記号）
  c_budget_div_no           CONSTANT VARCHAR2(6)  := 'E03005';      -- 区分明細マスタ用（区分コード：振替元予算単位コード）
  /* 2015-02-25  FW)YONEYAMA  add-start     V1.003 */
  c_not_output_div_no       CONSTANT VARCHAR2(6)  := 'E03010';      -- 区分明細マスタ用  収支表出力対象外ゾーン
  /* 2015-02-25  FW)YONEYAMA  add-end       V1.003 */
  c_round_digit1            CONSTANT NUMBER(1)    := 4;             -- 小数点四捨五入桁数
  c_round_digit2            CONSTANT NUMBER(1)    := 8;             -- 小数点四捨五入桁数
  c_nvl_default1            CONSTANT NUMBER(1)    := 0;             -- NVL関数初期値
  c_rank1                   CONSTANT NUMBER(1)    := 1;             -- 表示順で抽出する番号

  -- 理由 --
  c_reason_kn               CONSTANT VARCHAR2(4)  := 'I101';        -- 完成入庫
  c_reason_zs               CONSTANT VARCHAR2(4)  := 'I201';        -- 材料消費
  c_reason_zfr              CONSTANT VARCHAR2(4)  := 'I209';        -- 材料不良ロス
  c_reason_zs_cancel        CONSTANT VARCHAR2(4)  := 'I105';        -- 材料消費取消


  -- 入出庫コード --
  c_in_out_code_n                CONSTANT VARCHAR2(4) := '1';       -- 入庫
  c_in_out_code_s                CONSTANT VARCHAR2(4) := '4';       -- 出庫
  --c_in_out_code_s                CONSTANT VARCHAR2(4) := '2';       -- 出庫

  -- 良品外大区分 --
  c_good_out_large_class_z_knr   CONSTANT VARCHAR2(2) := '01';      -- 材料_工程抜取ロス
  c_good_out_large_class_z_kr    CONSTANT VARCHAR2(2) := '02';      -- 材料_工程ロス
  c_good_out_large_class_z_f     CONSTANT VARCHAR2(2) := '03';      -- 材料_不良
  c_good_out_large_class_s_hkr   CONSTANT VARCHAR2(2) := '04';      -- 仕掛_品質確認ロス
  c_good_out_large_class_s_kr    CONSTANT VARCHAR2(2) := '05';      -- 仕掛_工程ロス
  c_good_out_large_class_s_f     CONSTANT VARCHAR2(2) := '06';      -- 仕掛_不良

  /* 2015-04-27  FW)YONEYAMA  del-start     V1.008 */
  ---- 電池区分(モジュールの仕掛品が完成するゾーンがCゾーンになる電池区分)--
  --c_module_hpl_czone             CONSTANT VARCHAR2(4) := 'NP25';    -- NP25以降はモジュールはCゾーンで完成する
  /* 2015-04-27  FW)YONEYAMA  del-end       V1.008 */

  -- C_X9105Q.MAINに渡す固定値 --
  c_bcr_type       CONSTANT VARCHAR2(3) := 'CUR';                   -- 'CUR'固定
  c_bcr_alt        CONSTANT VARCHAR2(1) := ' ';                     -- ' '固定
  c_assem_qty      CONSTANT VARCHAR2(1) := '1';                     -- 構成数(数量を文字で設定する)
  c_incl_cost      CONSTANT VARCHAR2(1) := 'N';                     -- 'N'固定 費用の計算をするか
  c_incl_alt       CONSTANT VARCHAR2(1) := 'Y';                     -- 'Y'固定 代替構成品も展開するか
  c_summary        CONSTANT VARCHAR2(1) := 'N';                     -- 'N'固定 Y：品目毎に合計して[S_SUMQAV]に出力する  N：合計しない
  c_sort           CONSTANT VARCHAR2(1) := 'C';                     -- 並び順 C:構成品目・版数順/U:USEQ順/B:バルーン順
  c_serial_trace   CONSTANT VARCHAR2(1) := 'N';                     -- 'N'固定
  c_dmy_pass       CONSTANT VARCHAR2(1) := 'Y';                     -- 'Y'固定(ファントム品なし)
  c_ml             CONSTANT VARCHAR2(1) := 'S';                     -- 'S'(１段展開)、'M'(多段展開)
  c_alt_comp_mark  CONSTANT VARCHAR2(1) := 'Y';                     -- 'Y' グループ毎に選択品番の番号付けを行う、' ' 選択品番の番号付けをしない

  /* 2016-02-24  FW)AGATA  add-start  V1.012 */
  -- 仮拘束区分 --
  c_bind_kind_1    CONSTANT VARCHAR2(4) := '1';                     -- 本拘束⇒本拘束
  /* 2016-02-24  FW)AGATA  add-end  V1.012 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer       VARCHAR2(1024);               -- 作業領域
  g_peve_date    DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  --  [予算単位]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn         VARCHAR2
  )
  IS
    /* 2015-04-01  FW)YONEYAMA  update-start  V1.006 */
    --SELECT
    --  a116d.budget_group
    --FROM
    --  c_a116d a116d       --  [ゾーン予算単位紐付マスタ]
    --WHERE
    --  a116d.ccn = x_ccn
    --AND
    --  a116d.effbeg_date  = ( SELECT MAX(s01.effbeg_date)
    --                         FROM  c_a116d s01
    --                         WHERE s01.ccn          = a116d.ccn
    --                         AND   s01.zone_cd      = a116d.zone_cd
    --                         AND   s01.mas_loc      = a116d.mas_loc
    --                         AND   s01.line         = a116d.line
    --                         AND   s01.effbeg_date <= g_peve_date
    --                       )
    --GROUP BY
    --  a116d.budget_group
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
    GROUP BY
      budget_group
    /* 2015-04-01  FW)YONEYAMA  update-end    V1.006 */
  ;

  -- 生産実績データ取得
  CURSOR cur_e205d_to_e221d(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT c_e205d.ccn
         , c_e205d.budget_group
         , c_e205d.line
         , c_e205d.prod_date
         , c_e205d.item
         , c_e205d.revision
         , c_e205d.item_type
         , c_e205d.cus_buy_loc
         , c_e205d.cus_rev
         , c_e205d.car
         , c_e205d.bind_qty
         , c_e205d.good_qty                -- 良品生産数
         , r01.free_alpha1 AS m_item_type  -- モジュール消費用品種タイプ
         , SUM( NVL( e206d.loss_defect_qty, c_nvl_default1 ) ) AS loss_defect_qty   -- 仕掛品の不良数
         , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
             THEN
               NULL
             ELSE
               CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
                 THEN    -- [品目単位換算マスタ]が取得できなかった
                   NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
                 ELSE    -- [品目単位換算マスタ]が取得できた（購買→在庫単位）
                   to_stock_um_itm.um_itm_scalar
               END
           END AS to_stock_scalar
        , CASE WHEN item_ccn.stock_um = item_ccn.buy_um          -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
            THEN
              NULL
            ELSE
              CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                THEN    -- [品目単位換算マスタ]が取得できなかった
                  NVL( to_buy_um_gen.um_scalar, c_nvl_default1 )
                ELSE    -- [品目単位換算マスタ]が取得できた（在庫→購買単位）
                  to_buy_um_itm.um_itm_scalar
              END
          END AS to_buy_scalar
        , item.hpl                         -- 電池区分(デバッグ用)
        /* 2015-04-27  FW)YONEYAMA  add-start     V1.008 */
        , SUBSTR( hpl.user_alpha3,1, 4)            AS  hpl_group     -- 電池区分グループ(デバッグ用)
        , CASE WHEN x107d.code_key2 IS NOT NULL
            THEN  c_flg_y
            ELSE  NULL
          END  AS  np27_flg            -- NP2.7系フラグ
        /* 2015-04-27  FW)YONEYAMA  add-end       V1.008 */
    FROM c_e205d                                              -- [生産実績]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        ON   item_ccn.ccn               = c_e205d.ccn
        AND  item_ccn.item              = c_e205d.item
        AND  item_ccn.revision          = c_e205d.revision
      INNER JOIN item                                        -- [品目カタログ]
        ON   item.item                  = item_ccn.item
        AND  item.revision              = item_ccn.revision
      /* 2015-04-27  FW)YONEYAMA  add-start     V1.008 */
      LEFT OUTER JOIN hpl                                    -- [HPL]
        ON   hpl.hpl                    = item.hpl
      LEFT OUTER JOIN c_x107d   x107d                        -- [汎用マスタ(2.7系の電池区分取得)]
        ON   x107d.ccn                  = c_e205d.ccn
        AND  x107d.mas_loc              = c_mas_loc_all
        AND  x107d.code_key1            = c_np27_code_key1
        AND  x107d.code_key2            = SUBSTR( hpl.user_alpha3,1, 4)
      /* 2015-04-27  FW)YONEYAMA  add-end       V1.008 */
      LEFT OUTER JOIN c_e206d   e206d                         -- [不良ロス実績]
        ON   e206d.ccn                  = c_e205d.ccn
        AND  e206d.budget_group         = c_e205d.budget_group
        AND  e206d.line                 = c_e205d.line
        AND  e206d.prod_date            = c_e205d.prod_date
        AND  e206d.item                 = c_e205d.item
        AND  e206d.revision             = c_e205d.revision
        AND  e206d.cus_buy_loc          = c_e205d.cus_buy_loc
        AND  e206d.cus_rev              = c_e205d.cus_rev
        AND  e206d.car                  = c_e205d.car
        AND  e206d.bind_qty             = c_e205d.bind_qty
        AND  e206d.good_out_large_class IN ( c_good_out_large_class_s_hkr, c_good_out_large_class_s_kr, c_good_out_large_class_s_f )     -- 良品外大区分
      LEFT OUTER JOIN c_a120d r01   -- [区分明細マスタ]
        ON   r01.ccn                    = c_e205d.ccn
        AND  r01.div_no                 = c_type_div_no1    -- 区分名：品種記号
        AND  r01.div_dtl_no             = c_e205d.item_type
      LEFT OUTER JOIN um_itm_s  to_stock_um_itm               -- [品目単位換算マスタ](在庫単位変換）
        ON   to_stock_um_itm.item       = item_ccn.item
        AND  to_stock_um_itm.revision   = item_ccn.revision
        AND  to_stock_um_itm.um_itm_in  = item_ccn.buy_um
        AND  to_stock_um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  to_stock_um_gen               -- [一般単位換算マスタ](在庫単位変換）
        ON   to_stock_um_gen.um_in      = item_ccn.buy_um
        AND  to_stock_um_gen.um_out     = item_ccn.stock_um
      LEFT OUTER JOIN um_itm_s  to_buy_um_itm                 -- [品目単位換算マスタ](購買単位変換）
        ON   to_buy_um_itm.item         = item_ccn.item
        AND  to_buy_um_itm.revision     = item_ccn.revision
        AND  to_buy_um_itm.um_itm_in    = item_ccn.stock_um
        AND  to_buy_um_itm.um_itm_out   = item_ccn.buy_um
      LEFT OUTER JOIN um_gen_s  to_buy_um_gen                 -- [一般単位換算マスタ](購買単位変換）
        ON   to_buy_um_gen.um_in        = item_ccn.stock_um
        AND  to_buy_um_gen.um_out       = item_ccn.buy_um
    WHERE c_e205d.ccn                           = x_ccn
    AND   TO_CHAR( c_e205d.prod_date, 'YYYYMM') = x_exe_ym
    AND   c_e205d.budget_group                  = x_budget_group
    /* 2015-03-13  FW)YONEYAMA  add-start     V1.004 */
    AND   ( c_e205d.good_qty <> 0  OR e206d.loss_defect_qty <> 0 )
    /* 2015-03-13  FW)YONEYAMA  add-end       V1.004 */
    --AND   c_e205d.budget_group NOT IN ( SELECT c_a116d.budget_group
    --                                    FROM   c_a116d        -- [ゾーン予算単位紐付マスタ]
    --                                    WHERE  c_a116d.ccn          = c_e205d.ccn
    --                                    AND    c_a116d.budget_group = c_e205d.budget_group
    --                                    --AND    c_a116d.line         = c_e205d.line
    --                                    AND    c_a116d.zone_cd      = ( SELECT code_key2
    --                                                                    FROM   c_x107d
    --                                                                    WHERE  ccn       = c_a116d.ccn
    --                                                                    AND    mas_loc   = c_mas_loc_all
    --                                                                    AND    code_key1 = c_code_key1
    --                                                                )
    --                                    AND    c_a116d.effbeg_date  = ( SELECT  MAX(s01.effbeg_date)
    --                                                                    FROM  c_a116d s01
    --                                                                    WHERE s01.ccn          = c_a116d.ccn
    --                                                                    AND   s01.zone_cd      = c_a116d.zone_cd
    --                                                                    AND   s01.mas_loc      = c_a116d.mas_loc
    --                                                                    --AND   s01.line         = c_a116d.line
    --                                                                    AND   s01.effbeg_date <= g_peve_date
    --                                                                )
    --                                   )
    GROUP BY
        c_e205d.ccn
      , c_e205d.budget_group
      , c_e205d.line
      , c_e205d.prod_date
      , c_e205d.item
      , c_e205d.revision
      , c_e205d.item_type
      , c_e205d.cus_buy_loc
      , c_e205d.cus_rev
      , c_e205d.car
      , c_e205d.bind_qty
      , c_e205d.good_qty
      , r01.free_alpha1
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_stock_um_itm.um_itm_scalar
            END
        END
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_buy_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_buy_um_itm.um_itm_scalar
            END
        END
      , item.hpl
      /* 2015-04-27  FW)YONEYAMA  add-start     V1.008 */
      , SUBSTR( hpl.user_alpha3,1, 4)
      , CASE WHEN x107d.code_key2 IS NOT NULL
          THEN  c_flg_y
          ELSE  NULL
        END
      /* 2015-04-27  FW)YONEYAMA  add-end       V1.008 */
    ;

  /* 2015-03-13  FW)YONEYAMA  del-start     V1.004 */
  -- 不良ロス実績データ取得(仕掛用)
  --CURSOR cur_e206d_to_e227d(
  --    x_ccn           VARCHAR2
  --  , x_exe_ym        VARCHAR2
  --  , x_budget_group  VARCHAR2
  --)
  --IS
  --  SELECT c_e206d.ccn
  --       , c_e206d.budget_group
  --       , c_e206d.line
  --       , c_e206d.prod_date
  --       , c_e206d.item
  --       , c_e206d.revision
  --       , c_e206d.cus_buy_loc
  --       , c_e206d.cus_rev
  --       , c_e206d.car
  --       , c_e206d.bind_qty
  --       , c_e206d.total_key01   -- 集計キー01
  --       , c_e206d.total_key02   -- 集計キー02
  --       , c_e206d.total_key03   -- 集計キー03
  --       , c_e206d.good_out_small_class
  --       , c_e206d.good_out_large_class
  --       --, c_e206d.loss_defect_qty
  --       , SUM( NVL( c_e206d.loss_defect_qty, 0 ) ) AS loss_defect_qty
  --       , c_e206d.total_class01
  --       , c_e206d.total_class02
  --       , c_e206d.total_class03
  --       , CASE WHEN item_ccn.stock_um = item_ccn.buy_um         -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
  --           THEN
  --             NULL
  --           ELSE
  --             CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
  --               THEN    -- [品目単位換算マスタ]が取得できなかった
  --                 NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
  --               ELSE    -- [品目単位換算マスタ]が取得できた（購買→在庫単位）
  --                 to_stock_um_itm.um_itm_scalar
  --             END
  --         END AS to_stock_scalar
  --      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um          -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
  --           THEN
  --             NULL
  --           ELSE
  --             CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
  --               THEN    -- [品目単位換算マスタ]が取得できなかった
  --                 NVL( to_buy_um_gen.um_scalar, c_nvl_default1 )
  --               ELSE    -- [品目単位換算マスタ]が取得できた（在庫→購買単位）
  --                 to_buy_um_itm.um_itm_scalar
  --             END
  --         END AS to_buy_scalar
  --  FROM c_e206d                                              -- [不良ロス実績]
  --    INNER JOIN item_ccn                                     -- [品目マスタ]
  --      ON   item_ccn.ccn      = c_e206d.ccn
  --      AND  item_ccn.item     = c_e206d.item
  --      AND  item_ccn.revision = c_e206d.revision
  --    LEFT OUTER JOIN um_itm_s  to_stock_um_itm               -- [品目単位換算マスタ](在庫単位変換）
  --      ON   to_stock_um_itm.item       = item_ccn.item
  --      AND  to_stock_um_itm.revision   = item_ccn.revision
  --      AND  to_stock_um_itm.um_itm_in  = item_ccn.buy_um
  --      AND  to_stock_um_itm.um_itm_out = item_ccn.stock_um
  --    LEFT OUTER JOIN um_gen_s  to_stock_um_gen               -- [一般単位換算マスタ](在庫単位変換）
  --      ON   to_stock_um_gen.um_in      = item_ccn.buy_um
  --      AND  to_stock_um_gen.um_out     = item_ccn.stock_um
  --    LEFT OUTER JOIN um_itm_s  to_buy_um_itm                 -- [品目単位換算マスタ](購買単位変換）
  --      ON   to_buy_um_itm.item         = item_ccn.item
  --      AND  to_buy_um_itm.revision     = item_ccn.revision
  --      AND  to_buy_um_itm.um_itm_in    = item_ccn.stock_um
  --      AND  to_buy_um_itm.um_itm_out   = item_ccn.buy_um
  --    LEFT OUTER JOIN um_gen_s  to_buy_um_gen                 -- [一般単位換算マスタ](購買単位変換）
  --      ON   to_buy_um_gen.um_in        = item_ccn.stock_um
  --      AND  to_buy_um_gen.um_out       = item_ccn.buy_um
  --  WHERE c_e206d.ccn                           = x_ccn
  --  AND   TO_CHAR( c_e206d.prod_date, 'YYYYMM') = x_exe_ym
  --  AND   c_e206d.budget_group                  = x_budget_group
  --  --AND   SUBSTR( item_ccn.user_alpha2, 1, 1 )  <> c_sentakuhin
  --  AND   good_out_large_class in ( c_good_out_large_class_s_hkr, c_good_out_large_class_s_kr, c_good_out_large_class_s_f )     -- 良品外大区分
  --  GROUP BY
  --      c_e206d.ccn
  --    , c_e206d.budget_group
  --    , c_e206d.line
  --    , c_e206d.prod_date
  --    , c_e206d.item
  --    , c_e206d.revision
  --    , c_e206d.cus_buy_loc
  --    , c_e206d.cus_rev
  --    , c_e206d.car
  --    , c_e206d.bind_qty
  --    , c_e206d.total_key01
  --    , c_e206d.total_key02
  --    , c_e206d.total_key03
  --    , c_e206d.good_out_small_class
  --    , c_e206d.good_out_large_class
  --    , c_e206d.total_class01
  --    , c_e206d.total_class02
  --    , c_e206d.total_class03
  --    , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
  --        THEN
  --          NULL
  --        ELSE
  --          CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
  --            THEN
  --              NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
  --            ELSE
  --              to_stock_um_itm.um_itm_scalar
  --          END
  --      END
  --    , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
  --        THEN
  --          NULL
  --        ELSE
  --          CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
  --            THEN
  --              NVL( to_buy_um_gen.um_scalar, c_nvl_default1 )
  --            ELSE
  --              to_buy_um_itm.um_itm_scalar
  --          END
  --      END
  --  ;
  /* 2015-03-13  FW)YONEYAMA  del-end       V1.004 */


  -- 完了入庫データ取得(完成入庫用)
  CURSOR cur_e205d_to_c206d(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT c_e205d.ccn
         , c_e205d.item
         , c_e205d.revision
         , c_e205d.budget_group
         , c_e205d.prod_date
         --, c_e205d.good_qty
         , SUM( c_e205d.good_qty ) AS good_qty
         , c_x113d.mas_loc
         , item_ccn.stock_um
         , item_ccn.buy_um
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
         --, SUM( ROUND( NVL(
         --               CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
         --                      c_e205d.good_qty
         --                    ELSE  -- 換算値
         --                      CASE WHEN um_itm.um_itm_scalar IS NULL THEN
         --                          c_e205d.good_qty * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
         --                        ELSE
         --                         c_e205d.good_qty * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
         --                      END
         --               END
         --              , c_nvl_default1
         --            )
         --        , c_round_digit1
         --       ) ) AS conversion_qty
    FROM c_e205d                                              -- [生産実績]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        ON   item_ccn.ccn      = c_e205d.ccn
        AND  item_ccn.item     = c_e205d.item
        AND  item_ccn.revision = c_e205d.revision
      INNER JOIN c_x113d                                      -- [予算単位マスタ]
        ON   c_x113d.ccn          = c_e205d.ccn
        AND  c_x113d.budget_group = c_e205d.budget_group
      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
        ON   um_itm.item       = item_ccn.item
        AND  um_itm.revision   = item_ccn.revision
        AND  um_itm.um_itm_in  = item_ccn.buy_um
        AND  um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
        ON   um_gen.um_in      = item_ccn.buy_um
        AND  um_gen.um_out     = item_ccn.stock_um
    WHERE c_e205d.ccn                           = x_ccn
    AND   TO_CHAR( c_e205d.prod_date, 'YYYYMM') = x_exe_ym
    AND   c_e205d.budget_group                  = x_budget_group
    GROUP BY
        c_e205d.ccn
      , c_e205d.item
      , c_e205d.revision
      , c_e205d.budget_group
      , c_e205d.prod_date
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
    ;


  -- 完了入庫データ取得(材料出庫用)
  CURSOR cur_e221d_to_c206d(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
           c_e221d.ccn
         , c_e221d.comp_item
         , c_e221d.comp_revision
         , c_e221d.budget_group
         , c_e221d.prod_date
         , SUM( c_e221d.consumption_qty) AS consumption_qty
         --, NVL( e227d.loss_defect_qty, 0) AS loss_defect_qty
         , c_x113d.mas_loc
         , item_ccn.stock_um
         , item_ccn.buy_um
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
         --, SUM( ROUND( NVL(
         --               CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
         --                      c_e221d.consumption_qty
         --                    ELSE  -- 換算値
         --                      CASE WHEN um_itm.um_itm_scalar IS NULL THEN
         --                          c_e221d.consumption_qty * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
         --                        ELSE
         --                          c_e221d.consumption_qty * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
         --                      END
         --               END
         --              , c_nvl_default1
         --            )
         --        , c_round_digit1
         --       ) ) AS conversion_qty
    FROM c_e221d                                              -- [生産実績材料]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        ON   item_ccn.ccn      = c_e221d.ccn
        AND  item_ccn.item     = c_e221d.comp_item
        AND  item_ccn.revision = c_e221d.comp_revision
      INNER JOIN c_x113d                                      -- [予算単位マスタ]
        ON   c_x113d.ccn          = c_e221d.ccn
        AND  c_x113d.budget_group = c_e221d.budget_group
      --LEFT OUTER JOIN                                         -- [不良ロス実績材料] (仕掛_品質確認ロス・仕掛_工程ロス・仕掛_不良)
      --  ( SELECT
      --          c_e227d.ccn
      --        , c_e227d.budget_group
      --        , c_e227d.comp_item
      --        , c_e227d.comp_revision
      --        , c_e227d.prod_date
      --        , SUM( NVL( c_e227d.loss_defect_qty, 0 )) AS loss_defect_qty
      --        FROM c_e227d
      --       WHERE
      --              TO_CHAR( c_e227d.prod_date, 'YYYYMM') = x_exe_ym
      --         AND  c_e227d.good_out_large_class IN ( c_good_out_large_class_s_hkr, c_good_out_large_class_s_kr, c_good_out_large_class_s_f)
      --       GROUP BY
      --          c_e227d.ccn
      --        , c_e227d.budget_group
      --        , c_e227d.comp_item
      --        , c_e227d.comp_revision
      --        , c_e227d.prod_date
      --  ) e227d
      --  ON   e227d.ccn           = c_e221d.ccn
      --  AND  e227d.comp_item     = c_e221d.comp_item
      --  AND  e227d.comp_revision = c_e221d.comp_revision
      --  AND  e227d.budget_group  = c_e221d.budget_group
      --  AND  e227d.prod_date     = c_e221d.prod_date
      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
        ON   um_itm.item       = item_ccn.item
        AND  um_itm.revision   = item_ccn.revision
        AND  um_itm.um_itm_in  = item_ccn.buy_um
        AND  um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
        ON   um_gen.um_in      = item_ccn.buy_um
        AND  um_gen.um_out     = item_ccn.stock_um
    WHERE c_e221d.ccn                           = x_ccn
    AND   TO_CHAR( c_e221d.prod_date, 'YYYYMM') = x_exe_ym
    AND   c_e221d.budget_group                  = x_budget_group
    GROUP BY
        c_e221d.ccn
      , c_e221d.comp_item
      , c_e221d.comp_revision
      , c_e221d.budget_group
      , c_e221d.prod_date
      --, e227d.loss_defect_qty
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
    ;


  -- 完了入庫データ取得(不良ロス出庫用)
  CURSOR cur_e206d_to_c206d(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
         --  c_e227d.ccn
         --, c_e227d.comp_item
         --, c_e227d.comp_revision
         --, c_e227d.budget_group
         --, c_e227d.prod_date
         --, SUM( c_e227d.loss_defect_qty) AS loss_defect_qty
           c_e206d.ccn
         , c_e206d.budget_group
         , c_e206d.prod_date
         , c_e206d.item
         , c_e206d.revision
         , SUM( c_e206d.loss_defect_qty) AS loss_defect_qty
         , c_x113d.mas_loc
         , item_ccn.stock_um
         , item_ccn.buy_um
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
         --, SUM( ROUND( NVL(
         --               CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
         --                      c_e227d.loss_defect_qty
         --                    ELSE  -- 換算値
         --                      CASE WHEN um_itm.um_itm_scalar IS NULL THEN
         --                          c_e227d.loss_defect_qty * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
         --                        ELSE
         --                          c_e227d.loss_defect_qty * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
         --                      END
         --               END
         --              , c_nvl_default1
         --            )
         --        , c_round_digit1
         --       ) ) AS conversion_qty
    --FROM c_e227d                                              -- [不良ロス実績材料]
    FROM c_e206d                                              -- [不良ロス実績]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        --ON   item_ccn.ccn      = c_e227d.ccn
        --AND  item_ccn.item     = c_e227d.comp_item
        --AND  item_ccn.revision = c_e227d.comp_revision
        ON   item_ccn.ccn      = c_e206d.ccn
        AND  item_ccn.item     = c_e206d.item
        AND  item_ccn.revision = c_e206d.revision
      INNER JOIN c_x113d                                      -- [予算単位マスタ]
        --ON   c_x113d.ccn          = c_e227d.ccn
        --AND  c_x113d.budget_group = c_e227d.budget_group
        ON   c_x113d.ccn          = c_e206d.ccn
        AND  c_x113d.budget_group = c_e206d.budget_group
      LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
        ON   um_itm.item       = item_ccn.item
        AND  um_itm.revision   = item_ccn.revision
        AND  um_itm.um_itm_in  = item_ccn.buy_um
        AND  um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
        ON   um_gen.um_in      = item_ccn.buy_um
        AND  um_gen.um_out     = item_ccn.stock_um
    WHERE c_e206d.ccn                           = x_ccn
    AND   TO_CHAR( c_e206d.prod_date, 'YYYYMM') = x_exe_ym
    AND   c_e206d.budget_group                  = x_budget_group
    --WHERE c_e227d.ccn                           = x_ccn
    --AND   TO_CHAR( c_e227d.prod_date, 'YYYYMM') = x_exe_ym
    --AND   c_e227d.budget_group                  = x_budget_group
    GROUP BY
      --  c_e227d.ccn
      --, c_e227d.comp_item
      --, c_e227d.comp_revision
      --, c_e227d.budget_group
      --, c_e227d.prod_date
        c_e206d.ccn
      , c_e206d.budget_group
      , c_e206d.prod_date
      , c_e206d.item
      , c_e206d.revision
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
    ;


    -- 正展開されたTBL(生産実績用) --
  CURSOR cur_s_mlbom1(
      x_ccn           VARCHAR2
    , x_budget_group  VARCHAR2
    /* 2015-03-21  FW)YONEYAMA  add-start     V1.005 */
    , x_rtg_line      VARCHAR2
    , x_proc_item     VARCHAR2
    , x_proc_revision VARCHAR2
    /* 2015-03-21  FW)YONEYAMA  add-end       V1.005 */
    , x_process_id    VARCHAR2
    , x_item_type     VARCHAR2
    , x_ym            VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-start  V1.008 */
    --, x_hpl           VARCHAR2
    , x_np27_flg      VARCHAR2
    /* 2015-04-27  FW)YONEYAMA  update-end    V1.008 */
    /* 2016-02-24  FW)AGATA  add-start  V1.012 */
    , x_car           VARCHAR2
    /* 2016-02-24  FW)AGATA  add-start  V1.012 */
  )
  IS
    SELECT
        s_mlbom_data.item               -- 品目
      , s_mlbom_data.revision           -- 版数
      --, s_mlbom_data.selection   -- 選択品番のグループ番号(空白は選択品番でない品目)
      , s_mlbom_data.make               -- 内作
      , SUM( s_mlbom_data.qty) AS qty   -- 構成数
      , s_mlbom_data.scalar             -- 換算値
    FROM
      ( SELECT
            s_mlbom_work.item
          , s_mlbom_work.revision
          , s_mlbom_work.selection
          , s_mlbom_work.make
          , s_mlbom_work.qty
          , s_mlbom_work.num           -- 選択品番のグループ毎の表示順位
          , s_mlbom_work.scalar
        FROM
          /* 2015-03-21  FW)YONEYAMA  update-start  V1.005 */
          --( SELECT
          --      s_mlbom.item
          --    , s_mlbom.revision
          --    , s_mlbom.selection                                -- 選択品番のグループ番号(空白は選択品番でない品目)
          --    , item_ccn.make                                    -- 内作
          --    , SUM( s_mlbom.qty) AS qty                         -- 構成数
          --    ,   NVL( e212d.inv_qty, c_nvl_default1 )
          --      + NVL( e212d_2.inv_qty, c_nvl_default1 )  AS inv_qty  -- 前月棚卸数
          --    , RANK()
          --      OVER ( PARTITION BY
          --                 s_mlbom.selection
          --             ORDER BY
          --               /* 2015-02-11  FW)YONEYAMA  update-start  V1.002 */
          --               --  NVL( e212d.inv_qty, c_nvl_default1 ) DESC
          --               --, s_mlbom.item DESC
          --               --, s_mlbom.item ASC
          --               --, s_mlbom.revision DESC
          --                 NVL( e212d.inv_qty, c_nvl_default1 ) DESC  -- 前月在庫の降順
          --               , s_mlbom.alt ASC                            -- ALTの昇順
          --               , s_mlbom.item DESC
          --               , s_mlbom.revision DESC
          --               /* 2015-02-11  FW)YONEYAMA  update-end    V1.002 */
          --           ) AS num  -- 選択品番のグループ毎の表示順位
          --    , CASE WHEN item_ccn.stock_um = item_ccn.buy_um    -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
          --        THEN
          --          NULL
          --        ELSE
          --          CASE WHEN um_itm.um_itm_scalar IS NULL
          --            THEN
          --              NVL( um_gen.um_scalar, c_nvl_default1 )  -- [品目単位換算マスタ]が取得できなかった
          --            ELSE
          --              um_itm.um_itm_scalar                     -- [品目単位換算マスタ]が取得できた
          --          END
          --      END AS scalar
          --    , SUBSTR( a105d.user_alpha1 , 1, 4) AS item_zone   -- 品目のゾーン
          --    , CASE WHEN x_hpl >= c_module_hpl_czone
          --        THEN  c_zone.code_key2
          --        ELSE  b_zone.code_key2
          --      END AS module_zone                               -- モジュールが作成されているゾーン
          --     --, SUM( ROUND( NVL(
          --     --               CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
          --     --                      s_mlbom.qty
          --     --                    ELSE  -- 換算値
          --     --                      CASE WHEN um_itm.um_itm_scalar IS NULL THEN
          --     --                         s_mlbom.qty * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
          --     --                        ELSE
          --     --                          s_mlbom.qty * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
          --     --                      END
          --     --               END
          --     --              , c_nvl_default1
          --     --            )
          --     --        , c_round_digit1
          --     --       ) ) AS qty
          --  FROM s_mlbom
          --    INNER JOIN item_ccn                                     -- [品目マスタ]
          --      ON   item_ccn.ccn      = x_ccn
          --      AND  item_ccn.item     = s_mlbom.item
          --      AND  item_ccn.revision = s_mlbom.revision
          --    LEFT OUTER JOIN c_x107d b_zone
          --      ON   b_zone.ccn       = x_ccn
          --      AND  b_zone.mas_loc   = c_mas_loc_all
          --      AND  b_zone.code_key1 = c_codekey1_zone_b
          --    LEFT OUTER JOIN c_x107d c_zone
          --      ON   c_zone.ccn       = x_ccn
          --      AND  c_zone.mas_loc   = c_mas_loc_all
          --      AND  c_zone.code_key1 = c_codekey1_zone_c
          --    --LEFT OUTER JOIN item                                    -- [品目カタログ]
          --    --  ON   item.item         = item_ccn.item
          --    --  AND  item.revision     = item_ccn.revision
          --    --  AND  item.type_        = x_item_type
          --    INNER JOIN c_a105d  a105d                               -- [外付品目マスタ]
          --      ON   a105d.ccn         = item_ccn.ccn
          --      AND  a105d.item        = item_ccn.item
          --      AND  a105d.revision    = item_ccn.revision
          --    LEFT OUTER JOIN c_a120d  a120d                          -- [区分明細マスタ]
          --      ON   a120d.ccn         = x_ccn
          --      AND  a120d.div_no      = c_budget_div_no
          --      AND  a120d.free_alpha1 = x_budget_group
          --    LEFT OUTER JOIN  c_e212d  e212d                         -- [棚卸在庫（前月）]
          --      ON  e212d.ccn          = x_ccn              -- 会社コード
          --      AND e212d.budget_group = x_budget_group     -- 予算単位コード
          --      AND e212d.item         = s_mlbom.item       -- 品目
          --      AND e212d.revision     = s_mlbom.revision   -- 版数
          --      AND e212d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
          --      AND e212d.dec_flg      = c_inv_st_true      -- 承認ステータス
          --    LEFT OUTER JOIN  c_e212d  e212d_2                       -- [棚卸在庫（前月）・振替元予算単位]
          --      ON  e212d.ccn          = x_ccn              -- 会社コード
          --      AND e212d.budget_group = a120d.div_dtl_no   -- 振替元予算単位コード
          --      AND e212d.item         = s_mlbom.item       -- 品目
          --      AND e212d.revision     = s_mlbom.revision   -- 版数
          --      AND e212d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
          --      AND e212d.dec_flg      = c_inv_st_true      -- 承認ステータス
          --    LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
          --      ON   um_itm.item       = item_ccn.item
          --      AND  um_itm.revision   = item_ccn.revision
          --      AND  um_itm.um_itm_in  = item_ccn.stock_um
          --      AND  um_itm.um_itm_out = item_ccn.buy_um
          --    LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
          --      ON   um_gen.um_in      = item_ccn.stock_um
          --      AND  um_gen.um_out     = item_ccn.buy_um
          --  WHERE s_mlbom.process_id = x_process_id
          --    AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
          --    /* 2015-02-25  FW)YONEYAMA  add-start     V1.003 */
          --    AND SUBSTR( a105d.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
          --                                                     FROM  c_a120d
          --                                                    WHERE  ccn    = x_ccn               -- 会社コード
          --                                                      AND  div_no = c_not_output_div_no -- 区分コード
          --                                                 )
          --    /* 2015-02-25  FW)YONEYAMA  add-end       V1.003 */
          --
          --    --AND ( s_mlbom.selection  <> c_sentakuhin
          --    --      s_mlbom.selection = c_sentakuhin
          --    --      OR (
          --    --           s_mlbom.selection = c_sentakuhin
          --    --               s_mlbom.selection <> c_sentakuhin   -- 選択品かつ内製品(モジュール）
          --    --           AND item_ccn.make      = c_flg_y
          --    --           AND SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
          --    --                                                       FROM c_x107d
          --    --                                                      WHERE ccn       = a105d.ccn
          --    --                                                        AND mas_loc   = c_mas_loc_all
          --    --                                                        AND code_key1 = c_codekey1_zone_b
          --    --                                                   ) -- Ｂゾーンの品目
          --    --            AND item.item <> ' '
          --    --            AND item.item IS NOT NULL
          --    --            AND item.type_ <> ' '
          --    --         )
          --    --
          --    --      OR (
          --    --               s_mlbom.selection <> c_sentakuhin     -- 内製品以外の選択品
          --    --           AND item_ccn.make <> c_flg_y
          --    --         )
          --    --    )
          --  GROUP BY
          --      s_mlbom.item
          --    , s_mlbom.revision
          --    , s_mlbom.selection
          --    /* 2015-02-11  FW)YONEYAMA  add-start     V1.002 */
          --    , s_mlbom.alt
          --    /* 2015-02-11  FW)YONEYAMA  add-end       V1.002 */
          --    , item_ccn.make
          --    , NVL( e212d.inv_qty, c_nvl_default1 )
          --    , NVL( e212d_2.inv_qty, c_nvl_default1 )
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
          --    , SUBSTR( a105d.user_alpha1 , 1, 4)
          --    , CASE WHEN x_hpl >= c_module_hpl_czone
          --        THEN  c_zone.code_key2
          --        ELSE  b_zone.code_key2
          --      END
          ( SELECT
                s_mlbom_work2.item                      -- 構成品目
              , s_mlbom_work2.revision                  -- 構成版数
              , s_mlbom_work2.alt                       -- ALT
              , s_mlbom_work2.selection                 -- 選択品番のグループ番号(空白は選択品番でない品目)
              , s_mlbom_work2.make                      -- 内作
              , s_mlbom_work2.qty                       -- 構成数
              , s_mlbom_work2.inv_qty                   -- 前月棚卸数
              , s_mlbom_work2.scalar                    -- 換算値
              , s_mlbom_work2.item_zone                 -- 品目のゾーン
              , s_mlbom_work2.module_zone               -- モジュールが作成されているゾーン
              , s_mlbom_work2.consumption_number        -- 消費材料設定フラグ
              , RANK()
                OVER ( PARTITION BY
                           s_mlbom_work2.selection                    -- 選択品番のグループ番号ごとに順番を設定
                       ORDER BY
                           s_mlbom_work2.consumption_number  ASC
                         , s_mlbom_work2.inv_qty             DESC
                         , s_mlbom_work2.alt                 ASC
                         , s_mlbom_work2.item                DESC
                         , s_mlbom_work2.revision            DESC
                     ) AS num  -- 選択品番のグループ毎の表示順位
            FROM
              ( SELECT
                    s_mlbom.item                                      -- 構成品目
                  , s_mlbom.revision                                  -- 構成版数
                  , s_mlbom.alt                                       -- ALT
                  , s_mlbom.selection                                 -- 選択品番のグループ番号(空白は選択品番でない品目)
                  , item_ccn.make                                     -- 内作
                  , SUM( s_mlbom.qty) AS qty                          -- 構成数
                  , CASE WHEN (  NVL( e212d.inv_qty, c_nvl_default1 )
                                + NVL( e212d_2.inv_qty, c_nvl_default1 ) ) <= 0
                      THEN  0
                      ELSE   NVL( e212d.inv_qty, c_nvl_default1 )
                           + NVL( e212d_2.inv_qty, c_nvl_default1 )
                    END  AS inv_qty   -- 前月棚卸数
                  , CASE WHEN item_ccn.stock_um = item_ccn.buy_um     -- [品目マスタ]．購買単位 = [品目マスタ]．在庫単位の場合
                      THEN  NULL
                      ELSE  CASE WHEN um_itm.um_itm_scalar IS NULL
                              THEN  NVL( um_gen.um_scalar, c_nvl_default1 )     -- [品目単位換算マスタ]が取得できなかった
                              ELSE  um_itm.um_itm_scalar                        -- [品目単位換算マスタ]が取得できた
                            END
                    END  AS scalar                                    -- 換算値
                  , SUBSTR( a105d.user_alpha1 , 1, 4)  AS item_zone   -- 品目のゾーン
                  /* 2015-04-27  FW)YONEYAMA  update-start  V1.008 */
                  --, CASE WHEN x_hpl >= c_module_hpl_czone
                  , CASE WHEN x_np27_flg = c_flg_y
                  /* 2015-04-27  FW)YONEYAMA  update-end    V1.008 */
                      THEN  c_zone.code_key2
                      ELSE  b_zone.code_key2
                    END  AS module_zone                               -- モジュールが作成されているゾーン
                  /* 2015-04-21  FW)YONEYAMA  update-start  V1.007 */
                  --, CASE WHEN ( e210d_1.item = s_mlbom.item AND e210d_1.revision = s_mlbom.revision )
                  --    THEN  1            -- ライン毎で消費する材料が指定されている
                  --    ELSE  CASE WHEN ( e210d_2.item = s_mlbom.item AND e210d_2.revision = s_mlbom.revision )
                  --            THEN  2    -- 共通(予算単位毎)で消費する材料が指定されている
                  --            ELSE  3    -- 消費する材料は指定されていない
                  --          END
                  --  END  AS consumption_number
                  , CASE WHEN s_mlbom.selection = c_sentakuhin
                      THEN  0                    -- 選択品番ではない品目
                      ELSE  CASE WHEN ( e210d_1.item = s_mlbom.item AND e210d_1.revision = s_mlbom.revision )
                              THEN  1            -- ライン毎で消費する材料が指定されている
                              ELSE  CASE WHEN ( e210d_2.item = s_mlbom.item AND e210d_2.revision = s_mlbom.revision )
                                      THEN  2    -- 共通(予算単位毎)で消費する材料が指定されている
                                      ELSE  3    -- 消費する材料は指定されていない
                                    END
                            END
                    END  AS consumption_number                        -- 消費材料設定フラグ
                  /* 2015-04-21  FW)YONEYAMA  update-end    V1.007 */
                FROM s_mlbom
                  INNER JOIN item_ccn                                     -- [品目マスタ]
                    ON   item_ccn.ccn      = x_ccn                -- 会社コード
                    AND  item_ccn.item     = s_mlbom.item         -- 品目
                    AND  item_ccn.revision = s_mlbom.revision     -- 版数
                  LEFT OUTER JOIN c_x107d b_zone                          -- [汎用マスタ(Bゾーンのゾーンコード取得)]
                    ON   b_zone.ccn       = x_ccn                 -- 会社コード
                    AND  b_zone.mas_loc   = c_mas_loc_all         -- マスタロケーション
                    AND  b_zone.code_key1 = c_codekey1_zone_b     -- コードキー1
                  LEFT OUTER JOIN c_x107d c_zone                          -- [汎用マスタ(Cゾーンのゾーンコード取得)]
                    ON   c_zone.ccn       = x_ccn                 -- 会社コード
                    AND  c_zone.mas_loc   = c_mas_loc_all         -- マスタロケーション
                    AND  c_zone.code_key1 = c_codekey1_zone_c     -- コードキー1
                  INNER JOIN c_a105d  a105d                               -- [外付品目マスタ]
                    ON   a105d.ccn         = item_ccn.ccn         -- 会社コード
                    AND  a105d.item        = item_ccn.item        -- 品目
                    AND  a105d.revision    = item_ccn.revision    -- 版数
                  LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
                    ON   um_itm.item       = item_ccn.item        -- 品目
                    AND  um_itm.revision   = item_ccn.revision    -- 版数
                    AND  um_itm.um_itm_in  = item_ccn.stock_um    -- 変換元単位
                    AND  um_itm.um_itm_out = item_ccn.buy_um      -- 変換先単位
                  LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
                    ON   um_gen.um_in      = item_ccn.stock_um    -- 変換元単位
                    AND  um_gen.um_out     = item_ccn.buy_um      -- 変換先単位
                  LEFT OUTER JOIN c_a120d  a120d                          -- [区分明細マスタ]
                    ON   a120d.ccn         = x_ccn                -- 会社コード
                    AND  a120d.div_no      = c_budget_div_no      -- 区分コード(振替元予算単位コード)
                    AND  a120d.free_alpha1 = x_budget_group       -- 自由英字1(予算単位コード)
                  LEFT OUTER JOIN  c_e212d  e212d                         -- [棚卸在庫（前月）]
                    ON  e212d.ccn          = x_ccn                -- 会社コード
                    AND e212d.budget_group = x_budget_group       -- 予算単位コード
                    AND e212d.item         = s_mlbom.item         -- 品目
                    AND e212d.revision     = s_mlbom.revision     -- 版数
                    AND e212d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
                    AND e212d.dec_flg      = c_inv_st_true        -- 承認ステータス
                  LEFT OUTER JOIN  c_e212d  e212d_2                       -- [棚卸在庫（前月）・振替元予算単位]
                    ON  e212d_2.ccn          = x_ccn              -- 会社コード
                    AND e212d_2.budget_group = a120d.div_dtl_no   -- 振替元予算単位コード
                    AND e212d_2.item         = s_mlbom.item       -- 品目
                    AND e212d_2.revision     = s_mlbom.revision   -- 版数
                    AND e212d_2.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
                    AND e212d_2.dec_flg      = c_inv_st_true      -- 承認ステータス
                  /* 2015-04-21  FW)YONEYAMA  update-start  V1.007 */
                  --LEFT OUTER JOIN  c_e210d  e210d_1                       -- [材料品番変換情報/ライン毎での取得]
                  --  ON  e210d_1.ccn           = x_ccn             -- 会社コード
                  --  AND e210d_1.budget_group  = x_budget_group    -- 予算単位コード
                  --  AND e210d_1.rtg_line      = x_rtg_line        -- ラインコード
                  --  AND e210d_1.proc_item     = x_proc_item       -- 仕掛品番
                  --  AND e210d_1.proc_revision = x_proc_revision   -- 仕掛版数
                  --  AND e210d_1.item          = s_mlbom.item      -- 品目(材料)
                  --  AND e210d_1.revision      = s_mlbom.revision  -- 版数(材料)
                  --LEFT OUTER JOIN  c_e210d  e210d_2                       -- [材料品番変換情報/ラインなしでの取得]
                  --  ON  e210d_2.ccn           = x_ccn             -- 会社コード
                  --  AND e210d_2.budget_group  = x_budget_group    -- 予算単位コード
                  --  AND NVL( e210d_2.rtg_line, c_glovia_null_string ) = c_glovia_null_string        -- ラインコード(空白で検索）
                  --  AND e210d_2.proc_item     = x_proc_item       -- 仕掛品番
                  --  AND e210d_2.proc_revision = x_proc_revision   -- 仕掛版数
                  --  AND e210d_2.item          = s_mlbom.item      -- 品目(材料)
                  --  AND e210d_2.revision      = s_mlbom.revision  -- 版数(材料)
                  LEFT OUTER JOIN
                  ( SELECT DISTINCT
                        a.item
                      , a.revision
                    FROM
                      c_e210d  a                   -- [材料品番変換情報/ライン毎での取得]
                    WHERE
                          a.ccn           = x_ccn             -- 会社コード
                      AND a.budget_group  = x_budget_group    -- 予算単位コード
                      AND a.rtg_line      = x_rtg_line        -- ラインコード
                      AND a.proc_item     = x_proc_item       -- 仕掛品番
                      AND a.proc_revision = x_proc_revision   -- 仕掛版数
                  ) e210d_1
                    ON
                        e210d_1.item          = s_mlbom.item      -- 品目(材料)
                    AND e210d_1.revision      = s_mlbom.revision  -- 版数(材料)
                  LEFT OUTER JOIN
                  ( SELECT DISTINCT
                        b.item
                      , b.revision
                    FROM
                      c_e210d  b                   -- [材料品番変換情報/ライン毎での取得]
                    WHERE
                          b.ccn           = x_ccn             -- 会社コード
                      AND b.budget_group  = x_budget_group    -- 予算単位コード
                      AND NVL( b.rtg_line, c_glovia_null_string ) = c_glovia_null_string        -- ラインコード(空白で検索）
                      AND b.proc_item     = x_proc_item       -- 仕掛品番
                      AND b.proc_revision = x_proc_revision   -- 仕掛版数
                  ) e210d_2
                    ON
                        e210d_2.item          = s_mlbom.item      -- 品目(材料)
                    AND e210d_2.revision      = s_mlbom.revision  -- 版数(材料)
                 /* 2015-04-21  FW)YONEYAMA  update-end    V1.007 */
                WHERE s_mlbom.process_id = x_process_id
                  AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
                  AND SUBSTR( a105d.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
                                                                   FROM  c_a120d
                                                                  WHERE  ccn    = x_ccn               -- 会社コード
                                                                    AND  div_no = c_not_output_div_no -- 区分コード
                                                               )
                GROUP BY
                    s_mlbom.item
                  , s_mlbom.revision
                  , s_mlbom.alt
                  , s_mlbom.selection
                  , item_ccn.make
                  , NVL( e212d.inv_qty, c_nvl_default1 )
                  , NVL( e212d_2.inv_qty, c_nvl_default1 )
                  , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
                      THEN  NULL
                      ELSE  CASE WHEN um_itm.um_itm_scalar IS NULL
                              THEN  NVL( um_gen.um_scalar, c_nvl_default1 )
                              ELSE  um_itm.um_itm_scalar
                            END
                    END
                  , SUBSTR( a105d.user_alpha1 , 1, 4)
                  /* 2015-04-27  FW)YONEYAMA  update-start  V1.008 */
                  --, CASE WHEN x_hpl >= c_module_hpl_czone
                  , CASE WHEN x_np27_flg = c_flg_y
                  /* 2015-04-27  FW)YONEYAMA  update-end    V1.008 */
                      THEN  c_zone.code_key2
                      ELSE  b_zone.code_key2
                    END
                  /* 2015-04-21  FW)YONEYAMA  update-start  V1.007 */
                  --, CASE WHEN ( e210d_1.item = s_mlbom.item AND e210d_1.revision = s_mlbom.revision )
                  --    THEN  1            -- ライン毎で消費する材料が指定されている
                  --    ELSE  CASE WHEN ( e210d_2.item = s_mlbom.item AND e210d_2.revision = s_mlbom.revision )
                  --            THEN  2    -- 共通(予算単位毎)で消費する材料が指定されている
                  --            ELSE  3    -- 消費する材料は指定されていない
                  --          END
                  --  END
                  , CASE WHEN s_mlbom.selection = c_sentakuhin
                      THEN  0                    -- 選択品番ではない品目
                      ELSE  CASE WHEN ( e210d_1.item = s_mlbom.item AND e210d_1.revision = s_mlbom.revision )
                              THEN  1            -- ライン毎で消費する材料が指定されている
                              ELSE  CASE WHEN ( e210d_2.item = s_mlbom.item AND e210d_2.revision = s_mlbom.revision )
                                      THEN  2    -- 共通(予算単位毎)で消費する材料が指定されている
                                      ELSE  3    -- 消費する材料は指定されていない
                                    END
                            END
                    END
                  /* 2015-04-21  FW)YONEYAMA  update-end    V1.007 */
              ) s_mlbom_work2
            /* 2015-03-21  FW)YONEYAMA  update-end    V1.005 */
         ) s_mlbom_work
         INNER JOIN item                                         -- [品目カタログ]
           ON   item.item         = s_mlbom_work.item
           AND  item.revision     = s_mlbom_work.revision
         WHERE
                 s_mlbom_work.selection = c_sentakuhin           -- 選択品ではない品目
               OR (
                        s_mlbom_work.selection <> c_sentakuhin   -- 選択品かつ選択品のグループ内の表示順が1の品目(材料)
                    AND s_mlbom_work.num   = c_rank1
                    AND s_mlbom_work.make <> c_flg_y
                  )
               /* 2016-02-24  FW)AGATA  update-start  V1.012 */
               --OR (
               --         s_mlbom_work.selection <> c_sentakuhin   -- 選択品かつ選択品のグループ内の表示順が1の品目(仕掛品・モジュールを除く)
               --     AND s_mlbom_work.num  = c_rank1
               --     AND s_mlbom_work.make = c_flg_y
               --     AND s_mlbom_work.item_zone <> module_zone
               --   )
               --OR (
               --         s_mlbom_work.selection <> c_sentakuhin   -- 選択品かつ内製品(モジュール）
               --     AND s_mlbom_work.make      = c_flg_y         -- 品目カタログの品種タイプとパラメタの品種タイプ（生産実績の品種タイプ）から取得できたＢゾーンまたはＣゾーンの内製品
               --     AND item.type_             = x_item_type
               --     AND s_mlbom_work.item_zone = module_zone
               --    )
               OR (
                        s_mlbom_work.selection <> c_sentakuhin            -- 選択品かつ
                    AND s_mlbom_work.make      =  c_flg_y                 -- 内製品かつ
                    AND (
                            s_mlbom_work.item_zone <> module_zone         -- モジュール以外
                         OR (                                             -- 又は
                                 s_mlbom_work.item_zone = module_zone     -- モジュールかつ
                             AND x_item_type is null                      -- 生産実績品目に品種が設定されていない
                             AND NOT EXISTS                               -- 仮拘束マスタに本拘束⇒本拘束で設定された車種でない
                               ( SELECT 1
                                   FROM c_e107d e107 -- [仮拘束マスタ]
                                  WHERE e107.ccn          = x_ccn
                                    AND e107.budget_group = x_budget_group
                                    AND e107.bef_car      = x_car
                                    AND e107.bind_kind    = c_bind_kind_1
                               )
                            )
                        )
                    AND s_mlbom_work.num  = c_rank1                       -- 選択品のグループ内の表示順が1の品目
                  )
               OR (
                        s_mlbom_work.selection <> c_sentakuhin            -- 選択品かつ
                    AND s_mlbom_work.make      =  c_flg_y                 -- 内製品かつ
                    AND s_mlbom_work.item_zone = module_zone              -- モジュールかつ(2系はＢゾーン,2.5系はＣゾーン)
                    AND x_item_type            <> c_glovia_null_string    -- 生産実績品目に品種が設定されている
                    AND item.type_             = x_item_type              -- 品目カタログの品種タイプとパラメタの品種タイプ（生産実績の品種タイプ）
                   )
               /* 2016-02-24  FW)AGATA  update-end  V1.012 */
      ) s_mlbom_data
    --WHERE
    --       s_mlbom_data.selection = c_sentakuhin       -- 選択品ではない品目
    --  OR (
    --           s_mlbom_data.selection <> c_sentakuhin  -- 選択品かつ選択品のグループ内の表示順が1の品目
    --       AND s_mlbom_data.num = c_rank1
    --     )
    --  OR s_mlbom_data.make = c_flg_y                   -- 内製品の品目
    GROUP BY
        s_mlbom_data.item               -- 品目
      , s_mlbom_data.revision           -- 版数
      , s_mlbom_data.make               -- 内作
      , s_mlbom_data.scalar             -- 換算値
    ;

  /* 2015-03-20  FW)YONEYAMA  del-start     V1.005 */
  ---- 正展開されたTBL(不良ロス実績用) --
  --CURSOR cur_s_mlbom2(
  --    x_ccn          VARCHAR2
  --  , x_budget_group VARCHAR2
  --  , x_process_id   VARCHAR2
  --  , x_ym           VARCHAR2
  --)
  --IS
  --  SELECT
  --      s_mlbom_data.item               -- 品目
  --    , s_mlbom_data.revision           -- 版数
  --    --, s_mlbom_data.selection   -- 選択品番のグループ番号(空白は選択品番でない品目)
  --    , s_mlbom_data.make               -- 内作
  --    , SUM( s_mlbom_data.qty) AS qty   -- 構成数
  --    , s_mlbom_data.scalar             -- 換算値
  --  FROM
  --    ( SELECT
  --          s_mlbom.item
  --        , s_mlbom.revision
  --        , s_mlbom.selection
  --        , item_ccn.make                                         -- 内作
  --        , SUM( s_mlbom.qty) AS qty                              -- 構成数
  --        ,   NVL( e212d.inv_qty, c_nvl_default1 )
  --          + NVL( e212d_2.inv_qty, c_nvl_default1 )  AS inv_qty  -- 前月棚卸数
  --        , RANK()
  --          OVER ( PARTITION BY
  --                     s_mlbom.selection
  --                 ORDER BY
  --                   /* 2015-02-11  FW)YONEYAMA  update-start  V1.002 */
  --                   --  NVL( e212d.inv_qty, c_nvl_default1 ) DESC
  --                   --, s_mlbom.item DESC
  --                   --, s_mlbom.item ASC
  --                   --, s_mlbom.revision DESC
  --                     NVL( e212d.inv_qty, c_nvl_default1 ) DESC  -- 前月在庫の降順
  --                   , s_mlbom.alt ASC                            -- ALTの昇順
  --                   , s_mlbom.item DESC
  --                   , s_mlbom.revision DESC
  --                   /* 2015-02-11  FW)YONEYAMA  update-end    V1.002 */
  --               ) AS num  -- 選択品番のグループ毎の表示順位
  --        , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
  --            THEN      -- [品目マスタ]．購買単位 ＝ [品目マスタ]．在庫単位
  --              NULL
  --            ELSE      -- [品目マスタ]．購買単位 ≠ [品目マスタ]．在庫単位
  --              CASE WHEN um_itm.um_itm_scalar IS NULL
  --                THEN  -- [品目単位換算マスタ]が取得できない
  --                  NVL( um_gen.um_scalar, c_nvl_default1 )
  --                ELSE  -- [品目単位換算マスタ]が取得できた
  --                  um_itm.um_itm_scalar
  --                END
  --          END AS scalar                             -- 換算値
  --        --, SUM( ROUND( NVL(
  --        --               CASE WHEN item_ccn.stock_um = item_ccn.buy_um THEN     -- [品目マスタ]．購買単位＝[品目マスタ]．在庫単位の場合
  --        --                      s_mlbom.qty
  --        --                    ELSE  -- 換算値
  --        --                      CASE WHEN um_itm.um_itm_scalar IS NULL THEN
  --        --                          s_mlbom.qty * NVL( um_gen.um_scalar, 0 )  -- [品目単位換算マスタ]が取得できなかった
  --        --                        ELSE
  --        --                          s_mlbom.qty * um_itm.um_itm_scalar        -- [品目単位換算マスタ]が取得できた
  --        --                      END
  --        --               END
  --        --              , c_nvl_default1
  --        --            )
  --        --        , c_round_digit1
  --        --       ) ) AS qty
  --      FROM s_mlbom
  --        INNER JOIN item_ccn                                     -- [品目マスタ]
  --          ON   item_ccn.ccn      = x_ccn
  --          AND  item_ccn.item     = s_mlbom.item
  --          AND  item_ccn.revision = s_mlbom.revision
  --        /* 2015-02-25  FW)YONEYAMA  add-start     V1.003 */
  --        INNER JOIN c_a105d  a105d                               -- [外付品目マスタ]
  --          ON   a105d.ccn         = item_ccn.ccn
  --          AND  a105d.item        = item_ccn.item
  --          AND  a105d.revision    = item_ccn.revision
  --        /* 2015-02-25  FW)YONEYAMA  add-end       V1.003 */
  --        LEFT OUTER JOIN c_a120d  a120d                          -- [区分明細マスタ]
  --          ON   a120d.ccn         = x_ccn
  --          AND  a120d.div_no      = c_budget_div_no
  --          AND  a120d.free_alpha1 = x_budget_group
  --        LEFT OUTER JOIN  c_e212d  e212d                         -- [棚卸在庫（前月）]
  --          ON  e212d.ccn          = x_ccn              -- 会社コード
  --          AND e212d.budget_group = x_budget_group     -- 予算単位コード
  --          AND e212d.item         = s_mlbom.item       -- 品目
  --          AND e212d.revision     = s_mlbom.revision   -- 版数
  --          AND e212d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
  --          AND e212d.dec_flg      = c_inv_st_true      -- 承認ステータス
  --        LEFT OUTER JOIN  c_e212d  e212d_2                       -- [棚卸在庫（前月）・振替元予算単位]
  --          ON  e212d.ccn          = x_ccn              -- 会社コード
  --          AND e212d.budget_group = a120d.div_dtl_no   -- 振替元予算単位コード
  --          AND e212d.item         = s_mlbom.item       -- 品目
  --          AND e212d.revision     = s_mlbom.revision   -- 版数
  --          AND e212d.inv_ym       = TO_CHAR( ADD_MONTHS( TO_DATE( x_ym, 'YYYYMM'), -1), 'YYYYMM')    -- 棚卸年月（生産日の年月 - １ヶ月）
  --          AND e212d.dec_flg      = c_inv_st_true      -- 承認ステータス
  --        LEFT OUTER JOIN um_itm_s  um_itm                        -- [品目単位換算マスタ]
  --          ON   um_itm.item       = item_ccn.item
  --          AND  um_itm.revision   = item_ccn.revision
  --          AND  um_itm.um_itm_in  = item_ccn.stock_um
  --          AND  um_itm.um_itm_out = item_ccn.buy_um
  --        LEFT OUTER JOIN um_gen_s  um_gen                        -- [一般単位換算マスタ]
  --          ON   um_gen.um_in      = item_ccn.stock_um
  --          AND  um_gen.um_out     = item_ccn.buy_um
  --      WHERE s_mlbom.process_id = x_process_id
  --        AND LVL_ > c_level_zero                                 -- 正展開対象となった品目は除外する。
  --        AND (         s_mlbom.selection = c_sentakuhin
  --             OR (
  --                      s_mlbom.selection <> c_sentakuhin      -- 内製品以外の選択品
  --                  AND item_ccn.make <> c_flg_y
  --                )
  --             )
  --        /* 2015-02-25  FW)YONEYAMA  add-start     V1.003 */
  --        AND SUBSTR( a105d.user_alpha1 , 1, 4) NOT IN ( SELECT  div_dtl_no
  --                                                         FROM  c_a120d
  --                                                        WHERE  ccn    = x_ccn               -- 会社コード
  --                                                          AND  div_no = c_not_output_div_no -- 区分コード
  --                                                     )
  --        /* 2015-02-25  FW)YONEYAMA  add-end       V1.003 */
  --        --AND s_mlbom.selection <> c_sentakuhin
  --      GROUP BY
  --          s_mlbom.item
  --        , s_mlbom.revision
  --        , s_mlbom.selection
  --        /* 2015-02-11  FW)YONEYAMA  add-start     V1.002 */
  --        , s_mlbom.alt
  --        /* 2015-02-11  FW)YONEYAMA  add-end       V1.002 */
  --        , item_ccn.make
  --        , NVL( e212d.inv_qty, c_nvl_default1 )
  --        , NVL( e212d_2.inv_qty, c_nvl_default1 )
  --        , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
  --            THEN
  --              NULL
  --            ELSE
  --              CASE WHEN um_itm.um_itm_scalar IS NULL
  --                THEN
  --                  NVL( um_gen.um_scalar, c_nvl_default1 )
  --                ELSE
  --                  um_itm.um_itm_scalar
  --              END
  --          END
  --    ) s_mlbom_data
  --  WHERE
  --         s_mlbom_data.selection = ' '       -- 選択品ではない品目
  --    OR (
  --             s_mlbom_data.selection <> ' '  -- 選択品かつ選択品のグループ内の表示順が1の品目
  --         AND s_mlbom_data.num = 1
  --       )
  --  GROUP BY
  --      s_mlbom_data.item               -- 品目
  --    , s_mlbom_data.revision           -- 版数
  --    , s_mlbom_data.make               -- 内作
  --    , s_mlbom_data.scalar             -- 換算値
  --  ;
  /* 2015-03-20  FW)YONEYAMA  del-end       V1.005 */

  -- 材料消費取消(充放電)入庫データ取得
  CURSOR cur_czone_syouhi_torikeshi(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        c_u237d.ccn                           -- 会社コード
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, c_u237d.def_ym                        -- 不良年月
      , c_u237d.prod_date                     -- 生産日
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      , c_u237d.budget_group                  -- 予算単位
      , c_u237d.item                          -- 品目
      , c_u237d.revision                      -- 版数
      , SUM( NVL( c_u237d.return_qty, c_nvl_default1) ) AS return_qty  -- 判定戻し数量
      , c_x113d.mas_loc                       -- マスタロケーション
      , item_ccn.stock_um                     -- 在庫単位
      , item_ccn.buy_um                       -- 購買単位
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_stock_um_itm.um_itm_scalar
            END
        END AS scalar                          -- 換算値
      /* 2016-02-02  FW)OHKUBO  delete-start    V1.011 */
      --, LAST_DAY ( TO_DATE( c_u237d.def_ym, 'YYYYMM') ) AS last_day    -- 不良年月の末日,,
      /* 2016-02-02  FW)OHKUBO  delete-end      V1.011 */
    FROM c_u237d                                              -- [作業日報不良情報（充放電）]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        ON   item_ccn.ccn      = c_u237d.ccn
        AND  item_ccn.item     = c_u237d.item
        AND  item_ccn.revision = c_u237d.revision
      LEFT OUTER JOIN um_itm_s  to_stock_um_itm               -- [品目単位換算マスタ](在庫単位変換）
        ON   to_stock_um_itm.item       = item_ccn.item
        AND  to_stock_um_itm.revision   = item_ccn.revision
        AND  to_stock_um_itm.um_itm_in  = item_ccn.buy_um
        AND  to_stock_um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  to_stock_um_gen               -- [一般単位換算マスタ](在庫単位変換）
        ON   to_stock_um_gen.um_in      = item_ccn.buy_um
        AND  to_stock_um_gen.um_out     = item_ccn.stock_um
      LEFT OUTER JOIN c_x113d                                 -- [予算単位マスタ]
        ON   c_x113d.ccn          = c_u237d.ccn
        AND  c_x113d.budget_group = c_u237d.budget_group
    WHERE c_u237d.ccn          = x_ccn
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --AND c_u237d.def_ym       = x_exe_ym
      AND   TO_CHAR( c_u237d.prod_date, 'YYYYMM') = x_exe_ym
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      AND c_u237d.budget_group = x_budget_group
    GROUP BY
        c_u237d.ccn                           -- 会社コード
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, c_u237d.def_ym                        -- 不良年月
      , c_u237d.prod_date                     -- 生産日
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      , c_u237d.budget_group                  -- 予算単位
      , c_u237d.item                          -- 品目
      , c_u237d.revision                      -- 版数
      , c_x113d.mas_loc                       -- マスタロケーション
      , item_ccn.stock_um                     -- 在庫単位
      , item_ccn.buy_um                       -- 購買単位
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_stock_um_itm.um_itm_scalar
            END
        END                                    -- 換算値
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, LAST_DAY ( TO_DATE( c_u237d.def_ym, 'YYYYMM') )   -- 不良年月の末日
      , c_u237d.prod_date
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
    ;

  -- 組替消費(充放電)出庫データ取得
  CURSOR cur_czone_kumikae_syouhi(
      x_ccn           VARCHAR2
    , x_exe_ym        VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT
        c_u237d.ccn                           -- 会社コード
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, c_u237d.def_ym                        -- 不良年月
      , c_u237d.prod_date                     -- 生産日
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      , c_u237d.budget_group                  -- 予算単位
      , c_u237d.item                          -- 品目
      , c_u237d.revision                      -- 版数
      , SUM( NVL( c_u237d.reclass_qty, c_nvl_default1) ) AS reclass_qty  -- 組替使用数量
      , c_x113d.mas_loc                       -- マスタロケーション
      , item_ccn.stock_um                     -- 在庫単位
      , item_ccn.buy_um                       -- 購買単位
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_stock_um_itm.um_itm_scalar
            END
        END AS scalar                         -- 換算値
      /* 2016-02-02  FW)OHKUBO  delete-start  V1.011 */
      --, LAST_DAY ( TO_DATE( c_u237d.def_ym, 'YYYYMM') ) AS last_day    -- 不良年月の末日
      /* 2016-02-02  FW)OHKUBO  delete-end    V1.011 */
    FROM c_u237d                                              -- [作業日報不良情報（充放電）]
      INNER JOIN item_ccn                                     -- [品目マスタ]
        ON   item_ccn.ccn      = c_u237d.ccn
        AND  item_ccn.item     = c_u237d.item
        AND  item_ccn.revision = c_u237d.revision
      LEFT OUTER JOIN um_itm_s  to_stock_um_itm               -- [品目単位換算マスタ](在庫単位変換）
        ON   to_stock_um_itm.item       = item_ccn.item
        AND  to_stock_um_itm.revision   = item_ccn.revision
        AND  to_stock_um_itm.um_itm_in  = item_ccn.buy_um
        AND  to_stock_um_itm.um_itm_out = item_ccn.stock_um
      LEFT OUTER JOIN um_gen_s  to_stock_um_gen               -- [一般単位換算マスタ](在庫単位変換）
        ON   to_stock_um_gen.um_in      = item_ccn.buy_um
        AND  to_stock_um_gen.um_out     = item_ccn.stock_um
      LEFT OUTER JOIN c_x113d                                 -- [予算単位マスタ]
        ON   c_x113d.ccn          = c_u237d.ccn
        AND  c_x113d.budget_group = c_u237d.budget_group
    WHERE c_u237d.ccn          = x_ccn
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --AND c_u237d.def_ym       = x_exe_ym
      AND TO_CHAR( c_u237d.prod_date, 'YYYYMM') = x_exe_ym
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      AND c_u237d.budget_group = x_budget_group
    GROUP BY
        c_u237d.ccn                           -- 会社コード
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, c_u237d.def_ym                        -- 不良年月
      , c_u237d.prod_date                     -- 生産日
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      , c_u237d.budget_group                  -- 予算単位
      , c_u237d.item                          -- 品目
      , c_u237d.revision                      -- 版数
      , c_x113d.mas_loc                       -- マスタロケーション
      , item_ccn.stock_um                     -- 在庫単位
      , item_ccn.buy_um                       -- 購買単位
      , CASE WHEN item_ccn.stock_um = item_ccn.buy_um
          THEN
            NULL
          ELSE
            CASE WHEN to_stock_um_itm.um_itm_scalar IS NULL
              THEN
                NVL( to_stock_um_gen.um_scalar, c_nvl_default1 )
              ELSE
                to_stock_um_itm.um_itm_scalar
            END
        END                                    -- 換算値
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      --, LAST_DAY ( TO_DATE( c_u237d.def_ym, 'YYYYMM') )   -- 不良年月の末日
        , c_u237d.prod_date
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
    ;

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -----------------------
  -- 処理区分１
  -----------------------
  -- 処理対象年月を取得
  FUNCTION fn_get_exeym(
      p_ccn            IN  VARCHAR2
    , p_bat_execute_ym IN  VARCHAR2
  ) RETURN VARCHAR2;

  -- 材料消費データの追加・削除処理呼び出し
  FUNCTION fn_call_process(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  -- 材料消費データの追加・削除
  FUNCTION fn_picking_reflect(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;


  -----------------------
  -- 処理区分２
  -----------------------
  -- [生産実績材料]削除
  PROCEDURE pr_delete_e221d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  -- [不良ロス実績材料]削除
  PROCEDURE pr_delete_e227d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  -- [peve入出庫履歴]削除
  PROCEDURE pr_delete_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  -- [peve入出庫履歴]削除(充放電-材料消費取消)
  PROCEDURE pr_delete_c206d_syouhi_cancel(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  -----------------------
  -- 処理区分３
  -----------------------
  -- [生産実績材料]追加
  PROCEDURE pr_create_actual_production(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  PROCEDURE pr_add_e221d(
      p_e221d     IN  c_e221d%ROWTYPE

  );

  -- [不良ロス実績材料](材料用)追加
  PROCEDURE pr_create_loss_defect_type1(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  PROCEDURE pr_add_e227d_type1(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );

  /* 2015-03-13  FW)YONEYAMA  del-start     V1.004 */
  ---- [不良ロス実績材料](仕掛用)追加
  --PROCEDURE pr_create_loss_defect_type2(
  --    p_ccn            IN  VARCHAR2
  --  , p_exe_ym         IN  VARCHAR2
  --  , p_budget_group   IN  VARCHAR2
  --);
  --
  --PROCEDURE pr_add_e227d_type2(
  --    p_e227d     IN  c_e227d%ROWTYPE
  --);
  /* 2015-03-13  FW)YONEYAMA  del-end       V1.004 */


  -----------------------
  -- 処理区分４
  -----------------------
  FUNCTION fn_reflect_c206d_from_c205d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  FUNCTION fn_reflect_c206d_from_c221d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  FUNCTION fn_reflect_c206d_from_e206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  FUNCTION fn_reflect_c206d_from_u237d_in(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  FUNCTION fn_reflect_c206d_from_u237d_ot(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;

  -- [peve入出庫履歴]追加
  PROCEDURE pr_add_c206d(
      p_c206d     IN  c_c206d%ROWTYPE
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 材料消費データ作成処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0332q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード デフォルトNULL
*******************************************************************************/
FUNCTION fn_E0332q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_budget_group      IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_E0332q_main';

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
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】BUDGET_GROUP [' || p_budget_group || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn, p_execute_datetime, p_budget_group);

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

END fn_E0332q_main;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 材料消費関連のデータ更新を行う。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                : IN  会社コード
    p_execute_datetime   : IN  バッチ起動年月日
    p_budget_group       : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_budget_group      IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_bat_execute_ym      VARCHAR2(6);              -- バッチ起動年月日の年月
  v_execute_ym          VARCHAR2(6);              -- 処理対象年月
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- peve業務日付を再取得(日報反映時に取得されない為)
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);

  -- バッチ起動年月日の年月を取得
--v_bat_execute_ym := TO_CHAR( p_execute_datetime, 'YYYYMM');
  v_bat_execute_ym := SUBSTR( p_execute_datetime, 1, 6 );

  -- 処理対象年月を取得
  v_execute_ym := fn_get_exeym( p_ccn, v_bat_execute_ym );

  -- 処理対象年月からバッチ起動年月日の年月まで処理を行う。
  WHILE ( v_execute_ym <= v_bat_execute_ym) LOOP

    -- 材料消費データの追加・削除処理呼び出し
    IF fn_call_process( p_ccn, v_execute_ym, p_budget_group ) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;

    -- 処理対象年月の翌月を取得する
    v_execute_ym := TO_CHAR( ADD_MONTHS( TO_DATE( v_execute_ym, 'YYYYMM'), 1), 'YYYYMM');
  END LOOP;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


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
  タイプ : ファンクション
  機能   : 材料消費データの追加・削除処理呼び出し
  概要   : 材料消費データの追加・削除を行う処理を呼び出す。
  名前   : fn_call_process
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_call_process(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_call_process';

  -- 処理結果ログ出力
--  g_buffer := '処理対象年月：' || p_exe_ym;
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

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

      -- 材料消費データの追加・削除
      IF fn_picking_reflect( p_ccn, p_exe_ym, rec.budget_group ) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
    END LOOP;

  ELSE
    -- 処理結果ログ出力
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- 材料消費データの追加・削除
    IF fn_picking_reflect( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
  END IF;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_call_process;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 材料消費データの追加・削除
  概要   : 対象データの削除、生産実績材料データ作成、不良ロス実績材料データ作成、
           入出庫履歴データ作成の処理を呼び出す。
  名前   : fn_picking_reflect
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_picking_reflect(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_picking_reflect';


  --------------------------------------------
  -- 削除                                   --
  --------------------------------------------
  -- [生産実績材料]削除
  pr_delete_e221d( p_ccn, p_exe_ym, p_budget_group );

  -- [不良ロス実績材料]削除
  pr_delete_e227d( p_ccn, p_exe_ym, p_budget_group );

  -- [peve入出庫履歴]削除
  pr_delete_c206d( p_ccn, p_exe_ym, p_budget_group );

  -- [peve入出庫履歴]削除(充放電-材料消費取消
  pr_delete_c206d_syouhi_cancel( p_ccn, p_exe_ym, p_budget_group );

  --------------------------------------------
  -- 材料データの登録                       --
  --------------------------------------------
  -- [生産実績材料]追加
  pr_create_actual_production( p_ccn, p_exe_ym, p_budget_group );

  -- [不良ロス実績材料](材料用)追加
  pr_create_loss_defect_type1( p_ccn, p_exe_ym, p_budget_group );

  /* 2015-03-13  FW)YONEYAMA  del-start     V1.004 */
  ---- [不良ロス実績材料](仕掛用)追加
  --pr_create_loss_defect_type2( p_ccn, p_exe_ym, p_budget_group );
  /* 2015-03-13  FW)YONEYAMA  del-end       V1.004 */


  --------------------------------------------
  -- peve入出庫履歴の登録                   --
  --------------------------------------------
  -- [peve入出庫履歴](完成入庫用)反映
  IF fn_reflect_c206d_from_c205d( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  -- [peve入出庫履歴](材料出庫用)反映
  IF fn_reflect_c206d_from_c221d( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  -- [peve入出庫履歴](不良ロス出庫用)反映
  IF fn_reflect_c206d_from_e206d( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  -- [peve入出庫履歴](材料消費取消データ(充放電)-入庫)反映
  IF fn_reflect_c206d_from_u237d_in( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  -- [peve入出庫履歴](組替消費データ(充放電)-出庫)反映
  IF fn_reflect_c206d_from_u237d_ot( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_picking_reflect;

/**************************************************************************************************

                                             処理区分２

**************************************************************************************************/
/*******************************************************************************
  タイプ : プロシージャ
  機能   : [生産実績材料]削除
  概要   : [生産実績材料]を削除する。
  名前   : pr_delete_e221d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_delete_e221d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_e221d';

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM c_e221d
    WHERE ccn                           = p_ccn
    AND   TO_CHAR( PROD_DATE, 'YYYYMM') = p_exe_ym
    AND   budget_group                  = p_budget_group
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[生産実績材料] 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [生産実績材料]削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0235, c_message_E0235);

    RAISE;

END pr_delete_e221d;



/*******************************************************************************
  タイプ : プロシージャ
  機能   : [不良ロス実績材料]削除
  概要   : [不良ロス実績材料]を削除する。
  名前   : pr_delete_e227d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_delete_e227d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_e227d';

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM c_e227d
    WHERE ccn                           = p_ccn
    AND   TO_CHAR( PROD_DATE, 'YYYYMM') = p_exe_ym
    AND   budget_group                  = p_budget_group
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[不良ロス実績材料] 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [不良ロス実績材料]削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0236, c_message_E0236);

    RAISE;

END pr_delete_e227d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [peve入出庫履歴]削除
  概要   : [peve入出庫履歴]を削除する。
  名前   : pr_delete_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_delete_c206d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_c206d';

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM c_c206d
    WHERE ccn                              = p_ccn
    AND   TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym
    AND   budget_group                     = p_budget_group
    AND   reason in ( c_reason_kn, c_reason_zs, c_reason_zfr )     -- 理由
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[peve入出庫履歴] 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0230, c_message_E0230);

    RAISE;

END pr_delete_c206d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [peve入出庫履歴]削除(充放電-消費取消)
  概要   : 理由が消費取消かつＣゾーンの[peve入出庫履歴]を削除する。
  名前   : pr_delete_c206d_syouhi_cancel
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_delete_c206d_syouhi_cancel(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_c206d_syouhi_cancel';

  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM c_c206d
    WHERE ccn                              = p_ccn
    AND   TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym
    AND   budget_group                     = p_budget_group
    AND   reason = c_reason_zs_cancel     -- 理由
    /* 2015-04-01  FW)YONEYAMA  delete-start  V1.006 */
    --AND   budget_group IN ( SELECT
    --                          a116d.budget_group
    --                        FROM
    --                          c_a116d a116d       --  [ゾーン予算単位紐付マスタ]
    --                        WHERE
    --                              a116d.ccn = p_ccn
    --                          AND a116d.effbeg_date  = ( SELECT MAX(s01.effbeg_date)
    --                                                       FROM  c_a116d s01
    --                                                       WHERE s01.ccn          = a116d.ccn
    --                                                       AND   s01.zone_cd      = a116d.zone_cd
    --                                                       AND   s01.mas_loc      = a116d.mas_loc
    --                                                       AND   s01.line         = a116d.line
    --                                                       AND   s01.effbeg_date <= g_peve_date
    --                                                   )
    --                          AND a116d.zone_cd      = ( SELECT  code_key2
    --                                                       FROM  c_x107d
    --                                                      WHERE  ccn       = a116d.ccn
    --                                                        AND  mas_loc   = c_mas_loc_all
    --                                                        AND  code_key1 = c_codekey1_zone_c
    --                                                   )
    --                        GROUP BY
    --                          a116d.budget_group
    --                      )
    /* 2015-04-01  FW)YONEYAMA  delete-end    V1.006 */
    /* 2015-04-09  FW)YONEYAMA  add-start     V1.009 */
    AND   budget_group IN ( SELECT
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
                                  AND a116d.ccn                         = p_ccn                                   -- 会社コード
                               )
                            WHERE
                                  effbeg_date = max_date
                              AND zone_cd IN ( SELECT code_key2
                                                 FROM c_x107d
                                                WHERE ccn           = p_ccn
                                                  AND mas_loc       = c_mas_loc_all
                                                  AND code_key1     = c_codekey1_zone_c                           -- Ｃゾーンの予算単位コード
                                             )
                            GROUP BY
                              budget_group
                          )
    /* 2015-04-09  FW)YONEYAMA  add-end       V1.009 */
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[peve入出庫履歴] (充放電-消費取消) 削除件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0230, c_message_E0230);

    RAISE;

END pr_delete_c206d_syouhi_cancel;


/**************************************************************************************************

                                             処理区分３

**************************************************************************************************/
/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産実績材料データ作成
  概要   : [生産実績材料]へ登録する処理を呼び出す。
  名前   : pr_create_actual_production
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_create_actual_production(
    p_ccn           IN  VARCHAR2
  , p_exe_ym        IN  VARCHAR2
  , p_budget_group  IN  VARCHAR2  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_e221d               c_e221d%ROWTYPE;          -- 生産実績材料
  v_process_id          VARCHAR2(8);              -- C_X9105Q.MAINに渡すPROCESS_ID
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_create_actual_production';

  -- PROCESS_ID作成 --
  v_process_id := C_E0901Q.FN_GET_SEQ_NEXTVAL();

  -- [生産実績]から処理対象データを検索
  FOR rec IN cur_e205d_to_e221d (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    -- 正展開処理 --
    /* 2018-01-08  FJ)AGATA  mod-start     V1.013 */
    --C_X9105Q.MAIN(
    --  v_process_id,
    --  rec.ccn,
    --  rec.item,
    --  rec.revision,
    --  c_bcr_type,
    --  c_bcr_alt,
    --  c_assem_qty,
    --  c_incl_cost,
    --  c_incl_alt,
    --  rec.prod_date,
    --  c_summary,
    --  c_sort,
    --  c_serial_trace,
    --  c_dmy_pass,
    --  c_ml,
    --  c_alt_comp_mark
    --);
    C_R2B02Q.MAIN(
      P_PROCESS_ID   => v_process_id,
      P_CCN          => rec.ccn,
      P_ITEM         => rec.item,
      P_REVISION     => rec.revision,
      P_BCR_TYPE     => c_bcr_type,
      P_BCR_ALT      => c_bcr_alt,
      P_ASSEM_QTY    => c_assem_qty,
      P_INCL_COST    => c_incl_cost,
      P_INCL_ALT     => c_incl_alt,
      P_EFFDATE      => rec.prod_date,
      P_SUMMARY      => c_summary,
      P_SORT         => c_sort,
      P_SERIAL_TRACE => c_serial_trace,
      P_DMY_PASS     => c_dmy_pass,
      P_ML           => c_ml
    );
    /* 2018-01-08  FJ)AGATA  mod-end       V1.013 */

    -- 正展開されたTBLよりデータを取得 --
    FOR rec_s_mlbom IN cur_s_mlbom1 (
        p_ccn
      , p_budget_group
      /* 2015-03-21  FW)YONEYAMA  add-start     V1.005 */
      , rec.line
      , rec.item
      , rec.revision
      /* 2015-03-21  FW)YONEYAMA  add-end       V1.005 */
      , v_process_id
      --, rec.item_type
      , rec.m_item_type
      , TO_CHAR( rec.prod_date , 'YYYYMM')
      /* 2015-04-27  FW)YONEYAMA  update-start  V1.008 */
      --, rec.hpl
      , rec.np27_flg
      /* 2015-04-27  FW)YONEYAMA  update-end    V1.008 */
      /* 2016-02-24  FW)AGATA  add-start  V1.012 */
      , rec.car
      /* 2016-02-24  FW)AGATA  add-end  V1.012 */
    )
    LOOP
      -- 仕掛生産数0の履歴は作らない
      IF rec.good_qty <> 0 OR rec.loss_defect_qty <> 0 THEN
        -- 登録データ
        v_e221d.ccn                  := rec.ccn;                                       -- 会社コード
        v_e221d.budget_group         := rec.budget_group;                              -- 予算単位コード
        v_e221d.line                 := rec.line;                                      -- ラインコード
        v_e221d.prod_date            := rec.prod_date;                                 -- 生産日
        v_e221d.item                 := rec.item;                                      -- 品目
        v_e221d.revision             := rec.revision;                                  -- 版数
        v_e221d.item_type            := rec.item_type;                                 -- 品種タイプ
        v_e221d.cus_buy_loc          := rec.cus_buy_loc;                               -- 顧客品目番号
        v_e221d.cus_rev              := rec.cus_rev;                                   -- 顧客品目版数
        v_e221d.car                  := rec.car;                                       -- 車種コード
        v_e221d.bind_qty             := rec.bind_qty;                                  -- 拘束数
        v_e221d.comp_item            := rec_s_mlbom.item;                              -- 構成品目
        v_e221d.comp_revision        := rec_s_mlbom.revision;                          -- 構成版数

        --v_e221d.comp_qty             := rec_s_mlbom.qty;                               -- 員数
        --v_e221d.consumption_qty      := rec.good_qty * rec_s_mlbom.qty;                -- 消費数

        --IF rec_s_mlbom.scalar IS NULL THEN
        --  v_e221d.comp_qty             := rec_s_mlbom.qty;                                               -- 員数
        --  v_e221d.consumption_qty      := rec.good_qty * rec_s_mlbom.qty;                                -- 消費数
        --ELSE
        --  v_e221d.comp_qty             := ROUND( rec_s_mlbom.qty * rec_s_mlbom.scalar, c_round_digit2);  -- 員数
        --  v_e221d.consumption_qty      := ROUND( (rec.good_qty * rec_s_mlbom.qty) * rec_s_mlbom.scalar, c_round_digit1);       -- 消費数
        --END IF;

        IF rec.to_stock_scalar IS NULL THEN    -- 在庫単位への換算値の設定有無の確認
          IF rec_s_mlbom.scalar IS NULL THEN
            -- 員数
            v_e221d.comp_qty         := rec_s_mlbom.qty;
            -- 消費数[(良品生産数 + 仕掛不良数)×構成数]
            v_e221d.consumption_qty  := ROUND( (rec.good_qty + rec.loss_defect_qty) * rec_s_mlbom.qty, c_round_digit1);
          ELSE
            -- 員数（構成数×購買単位への換算値）
            v_e221d.comp_qty         := ROUND( rec_s_mlbom.qty * rec_s_mlbom.scalar, c_round_digit2);
            -- 消費数[(良品生産数 + 仕掛不良数)×構成数×購買単位への換算値）]
            v_e221d.consumption_qty  := ROUND( (rec.good_qty + rec.loss_defect_qty) * rec_s_mlbom.qty * rec_s_mlbom.scalar, c_round_digit1);
          END IF;
        ELSE
          IF rec_s_mlbom.scalar IS NULL THEN
            -- 員数（構成数【在庫単位】×在庫単位の換算値×購買単位の換算値）
            v_e221d.comp_qty         := ROUND( rec_s_mlbom.qty * rec.to_stock_scalar * rec.to_buy_scalar, c_round_digit2);
            -- 消費数[（良品生産数【購買単位】+ 仕掛不良数【購買単位】) ×在庫単位の換算値×構成数【在庫単位】×購買単位の換算値]
            v_e221d.consumption_qty  := ROUND( ( ( (rec.good_qty + rec.loss_defect_qty) * rec.to_stock_scalar) * rec_s_mlbom.qty) * rec.to_buy_scalar, c_round_digit1);
          ELSE
            -- 員数（構成数× 構成数【在庫単位】 ×購買単位への換算値【員数】）
            v_e221d.comp_qty         := ROUND( rec_s_mlbom.qty * rec.to_stock_scalar * rec_s_mlbom.scalar, c_round_digit2);
            -- 消費数[（良品生産数【購買単位】+ 仕掛不良数【購買単位】）×在庫単位の換算値×構成数【在庫単位】× 購買単位への換算値【員数】）
            v_e221d.consumption_qty  := ROUND( ( ( (rec.good_qty + rec.loss_defect_qty) * rec.to_stock_scalar) * rec_s_mlbom.qty) * rec_s_mlbom.scalar, c_round_digit1);
          END IF;
        END IF;

        v_e221d.proc_total_qty       := rec.good_qty + rec.loss_defect_qty;            -- 仕掛総生産数（良品生産数 + 仕掛不良数）
        v_e221d.lock_date            := TRUNC( SYSDATE);                               -- タイムスタンプ日付
        v_e221d.lock_time            := TO_CHAR( SYSDATE , 'HH24MISS');                -- タイムスタンプ時刻
        v_e221d.insert_dtm           := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
        v_e221d.insert_program       := c_program_name;                                -- データ登録元プログラム
        v_e221d.insert_id            := c_resource_id;                                 -- データ登録元リソース
        v_e221d.update_dtm           := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
        v_e221d.update_program       := c_program_name;                                -- データ更新元プログラム
        v_e221d.update_id            := c_resource_id;                                 -- データ更新元リソース

        -- [生産実績材料]追加
        pr_add_e221d( v_e221d );

        -- 処理件数カウントアップ
        v_ins_count := v_ins_count + 1;
      END IF;

    END LOOP;
  END LOOP;

  g_buffer := '[生産実績材料] 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- 削除          --
  -------------------
  DELETE
    FROM s_mlbom
    WHERE process_id = v_process_id
  ;

  -- 処理結果ログ出力
  g_buffer := '[S_MLBOM] 削除件数：'  || v_process_id || '=' || TO_CHAR( SQL%ROWCOUNT);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_create_actual_production;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [生産実績材料]追加
  概要   : [生産実績材料]にデータを追加する。
  名前   : pr_add_e221d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_e221d      : IN  [生産実績]、[s_mlbom]のレコード
*******************************************************************************/
PROCEDURE pr_add_e221d(
    p_e221d     IN  c_e221d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e221d';

  -------------------
  -- 登録          --
  -------------------
  INSERT INTO c_e221d               -- [生産実績材料]
    ( ccn                           -- 会社コード
    , budget_group                  -- 予算単位コード
    , line                          -- ラインコード
    , prod_date                     -- 生産日
    , item                          -- 品目
    , revision                      -- 版数
    , item_type                     -- 品種タイプ
    , cus_buy_loc                   -- 顧客品目番号
    , cus_rev                       -- 顧客品目版数
    , car                           -- 車種
    , bind_qty                      -- 拘束数
    , comp_item                     -- 構成品目
    , comp_revision                 -- 構成版数
    , comp_qty                      -- 員数
    , consumption_qty               -- 消費数
    , proc_total_qty                -- 仕掛総生産数
    , lock_date                     -- タイムスタンプ日付
    , lock_time                     -- タイムスタンプ時刻
    , insert_dtm                    -- データ登録日時
    , insert_program                -- データ登録元プログラム
    , insert_id                     -- データ登録元リソース
    , update_dtm                    -- データ更新日時
    , update_program                -- データ更新元プログラム
    , update_id                     -- データ更新元リソース

    ) VALUES (
      p_e221d.ccn                   -- 会社コード
    , p_e221d.budget_group          -- 予算単位コード
    , p_e221d.line                  -- ラインコード
    , p_e221d.prod_date             -- 生産日
    , p_e221d.item                  -- 生産品目
    , p_e221d.revision              -- 生産版数
    , p_e221d.item_type             -- 品種タイプ
    , p_e221d.cus_buy_loc           -- 顧客品目番号
    , p_e221d.cus_rev               -- 顧客品目版数
    , p_e221d.car                   -- 車種
    , p_e221d.bind_qty              -- 拘束数
    , p_e221d.comp_item             -- 構成品目
    , p_e221d.comp_revision         -- 構成版数
    , p_e221d.comp_qty              -- 員数
    , p_e221d.consumption_qty       -- 消費数
    , p_e221d.proc_total_qty        -- 仕掛総生産数
    , p_e221d.lock_date             -- タイムスタンプ日付
    , p_e221d.lock_time             -- タイムスタンプ時刻
    , p_e221d.insert_dtm            -- データ登録日時
    , p_e221d.insert_program        -- データ登録元プログラム
    , p_e221d.insert_id             -- データ登録元リソース
    , p_e221d.update_dtm            -- データ更新日時
    , p_e221d.update_program        -- データ更新元プログラム
    , p_e221d.update_id             -- データ更新元リソース
    )
  ;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [生産実績材料]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0186, c_message_E0186);

    RAISE;

END pr_add_e221d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良ロス実績材料データ作成(材料用)
  概要   : [不良ロス実績材料](材料)へ登録する処理を呼び出す。
  名前   : pr_create_loss_defect_type1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_create_loss_defect_type1(
    p_ccn           IN  VARCHAR2
  , p_exe_ym        IN  VARCHAR2
  , p_budget_group  IN  VARCHAR2  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_create_loss_defect_type1';

  -- [不良ロス実績材料](材料用)追加
  pr_add_e227d_type1( p_ccn, p_exe_ym, p_budget_group );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_create_loss_defect_type1;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : [不良ロス実績材料](材料)追加
  概要   : [不良ロス実績]を検索し、[不良ロス実績材料](材料)にデータを追加する。
  名前   : pr_add_e227d_type1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_e227d_type1(
    p_ccn           IN  VARCHAR2
  , p_exe_ym        IN  VARCHAR2
  , p_budget_group  IN  VARCHAR2  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e227d_type1';

  -------------------
  -- 登録          --
  -------------------
  INSERT INTO c_e227d
    ( ccn                           -- 会社コード
    , budget_group                  -- 予算単位コード
    , line                          -- ラインコード
    , prod_date                     -- 生産日
    , item                          -- 不良品目
    , revision                      -- 不良版数
    , cus_buy_loc                   -- 顧客品目番号
    , cus_rev                       -- 顧客品目版数
    , car                           -- 車種コード
    , bind_qty                      -- 拘束数
    , comp_item                     -- 構成品目
    , comp_revision                 -- 構成版数
    , total_key01                   -- 集計キー01
    , total_key02                   -- 集計キー02
    , total_key03                   -- 集計キー03
    , good_out_small_class          -- 良品外小区分
    , good_out_large_class          -- 良品外大区分
    , loss_defect_qty               -- 不良ロス数
    , total_class01                 -- 集計区分01
    , total_class02                 -- 集計区分02
    , total_class03                 -- 集計区分03
    , lock_date                     -- タイムスタンプ日付
    , lock_time                     -- タイムスタンプ時刻
    , insert_dtm                    -- データ登録日時
    , insert_program                -- データ登録元プログラム
    , insert_id                     -- データ登録元リソース
    , update_dtm                    -- データ更新日時
    , update_program                -- データ更新元プログラム
    , update_id                     -- データ更新元リソース

    )  (
  SELECT ccn                                            -- 会社コード
    , budget_group                                      -- 予算単位コード
    , line                                              -- ラインコード
    , prod_date                                         -- 生産日
    , item                                              -- 品目
    , revision                                          -- 版数
    , cus_buy_loc                                       -- 顧客品目番号
    , cus_rev                                           -- 顧客品目版数
    , car                                               -- 車種コード
    , bind_qty                                          -- 拘束数
    , item                                              -- 構成品目
    , revision                                          -- 構成版数
    , total_key01                                       -- 集計キー01
    , total_key02                                       -- 集計キー02
    , total_key03                                       -- 集計キー03
    , good_out_small_class                              -- 良品外小区分
    , good_out_large_class                              -- 良品外大区分
    , loss_defect_qty                                   -- 不良ロス数
    , total_class01                                     -- 集計区分01
    , total_class02                                     -- 集計区分02
    , total_class03                                     -- 集計区分03
    , TRUNC(SYSDATE)                                    -- タイムスタンプ日付
    , TO_CHAR(SYSDATE , 'HH24MISS')                     -- タイムスタンプ時刻
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')        -- データ登録日時
    , c_program_name                                    -- データ登録元プログラム
    , c_resource_id                                     -- データ登録元リソース
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')        -- データ更新日時
    , c_program_name                                    -- データ更新元プログラム
    , c_resource_id                                     -- データ更新元リソース
    FROM c_e206d
    WHERE ccn                           = p_ccn
    AND   TO_CHAR( prod_date, 'YYYYMM') = p_exe_ym
    AND   budget_group                  = p_budget_group
    AND   good_out_large_class in ( c_good_out_large_class_z_knr, c_good_out_large_class_z_kr, c_good_out_large_class_z_f )     -- 良品外大区分
    --AND   loss_defect_qty > 0    -- ロス0のデータは不良ロス実績材料には入れない
    )
  ;

  v_ins_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '[不良ロス実績材料](材料用) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [不良ロス実績材料](材料用)追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0187, c_message_E0187);

    RAISE;

END pr_add_e227d_type1;


/* 2015-03-13  FW)YONEYAMA  del-start     V1.004 */
--/*******************************************************************************
--  タイプ : プロシージャ
--  機能   : 不良ロス実績材料データ作成(仕掛用)
--  概要   : [不良ロス実績材料](仕掛品)へ登録する処理を呼び出す。
--  名前   : pr_create_loss_defect_type2
----------------------------------------------------------------------------------
--  パラメタ一覧
--    p_ccn          : IN  会社コード
--    p_exe_ym       : IN  処理対象年月
--    p_budget_group : IN  予算単位コード
--*******************************************************************************/
--PROCEDURE pr_create_loss_defect_type2(
--    p_ccn           IN  VARCHAR2
--  , p_exe_ym        IN  VARCHAR2
--  , p_budget_group  IN  VARCHAR2  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
--  v_ins_count           NUMBER(10) := 0;          -- 追加件数
--  v_e227d               c_e227d%ROWTYPE;          -- 不良ロス実績材料
--  v_process_id          VARCHAR2(8);              -- C_X9105Q.MAINに渡すPROCESS_ID
--BEGIN
--
--  -- 実行中プロシージャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_create_loss_defect_type2';
--
--  -- PROCESS_ID作成 --
--  v_process_id := C_E0901Q.FN_GET_SEQ_NEXTVAL();
--
--  -- [不良ロス実績]から処理対象データを検索
--  FOR rec IN cur_e206d_to_e227d (
--      p_ccn
--    , p_exe_ym
--    , p_budget_group
--  )
--  LOOP
--    -- 正展開処理 --
--    C_X9105Q.MAIN(
--      v_process_id,
--      rec.ccn,
--      rec.item,
--      rec.revision,
--      c_bcr_type,
--      c_bcr_alt,
--      c_assem_qty,
--      c_incl_cost,
--      c_incl_alt,
--      rec.prod_date,
--      c_summary,
--      c_sort,
--      c_serial_trace,
--      c_dmy_pass,
--      c_ml,
--      c_alt_comp_mark
--    );
--
--    -- 正展開されたTBLよりデータを取得 --
--    FOR rec_s_mlbom IN cur_s_mlbom2 (
--        p_ccn
--      , p_budget_group
--      , v_process_id
--      , TO_CHAR( rec.prod_date , 'YYYYMM')
--    )
--    LOOP
--
--      --IF rec.loss_defect_qty > 0 THEN
--      -- 登録データ
--      v_e227d.ccn                  := rec.ccn;                                       -- 会社コード
--      v_e227d.budget_group         := rec.budget_group;                              -- 予算単位コード
--      v_e227d.line                 := rec.line;                                      -- ラインコード
--      v_e227d.prod_date            := rec.prod_date;                                 -- 生産日
--      v_e227d.item                 := rec.item;                                      -- 品目
--      v_e227d.revision             := rec.revision;                                  -- 版数
--      v_e227d.cus_buy_loc          := rec.cus_buy_loc;                               -- 顧客品目番号
--      v_e227d.cus_rev              := rec.cus_rev;                                   -- 顧客品目版数
--      v_e227d.car                  := rec.car;                                       -- 車種コード
--      v_e227d.bind_qty             := rec.bind_qty;                                  -- 拘束数
--      v_e227d.total_key01          := rec.total_key01;                               -- 集計キー01
--      v_e227d.total_key02          := rec.total_key02;                               -- 集計キー02
--      v_e227d.total_key03          := rec.total_key03;                               -- 集計キー03
--      v_e227d.comp_item            := rec_s_mlbom.item;                              -- 構成品目
--      v_e227d.comp_revision        := rec_s_mlbom.revision;                          -- 構成版数
--      v_e227d.total_class01        := rec.total_class01;                             -- 集計区分01
--      v_e227d.total_class02        := rec.total_class02;                             -- 集計区分02
--      v_e227d.total_class03        := rec.total_class03;                             -- 集計区分03
--      v_e227d.good_out_small_class := rec.good_out_small_class;                      -- 良品外小区分
--      v_e227d.good_out_large_class := rec.good_out_large_class;                      -- 良品外大区分
--
--      --v_e227d.loss_defect_qty      := rec.loss_defect_qty * rec_s_mlbom.qty;         -- 不良ロス数
--      --IF rec_s_mlbom.scalar IS NULL THEN                                                     -- 不良ロス数(換算値が取得でいた場合は換算する)
--      --  v_e227d.loss_defect_qty      := rec.loss_defect_qty * rec_s_mlbom.qty;
--      --ELSE
--      --  v_e227d.loss_defect_qty      := ROUND( ( rec.loss_defect_qty * rec_s_mlbom.qty) * rec_s_mlbom.scalar, c_round_digit1);
--      --END IF;
--
--      IF rec.to_stock_scalar IS NULL THEN    -- 在庫単位への換算値の設定有無の確認
--        IF rec_s_mlbom.scalar IS NULL THEN
--          -- 不良ロス数（不良数×構成数）
--          v_e227d.loss_defect_qty  := ROUND( rec.loss_defect_qty * rec_s_mlbom.qty, c_round_digit1);
--        ELSE
--          -- 不良ロス数（不良数×構成数×購買単位への換算値）
--          v_e227d.loss_defect_qty  := ROUND( rec.loss_defect_qty * rec_s_mlbom.qty * rec_s_mlbom.scalar, c_round_digit1);
--        END IF;
--      ELSE
--        IF rec_s_mlbom.scalar IS NULL THEN
--          -- 不良ロス数（不良数【購買単位】×在庫単位の換算値×構成数【在庫単位】×購買単位の換算値）
--          v_e227d.loss_defect_qty  := ROUND( ( (rec.loss_defect_qty * rec.to_stock_scalar) * rec_s_mlbom.qty) * rec.to_buy_scalar, c_round_digit1);
--        ELSE
--          -- 不良ロス数（不良数【購買単位】×在庫単位の換算値×構成数【在庫単位】× 購買単位への換算値【員数】）
--          v_e227d.loss_defect_qty  := ROUND( ( (rec.loss_defect_qty * rec.to_stock_scalar) * rec_s_mlbom.qty) * rec_s_mlbom.scalar, c_round_digit1);
--        END IF;
--      END IF;
--
--      v_e227d.lock_date            := TRUNC( SYSDATE);                               -- タイムスタンプ日付
--      v_e227d.lock_time            := TO_CHAR( SYSDATE , 'HH24MISS');                -- タイムスタンプ時刻
--      v_e227d.insert_dtm           := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
--      v_e227d.insert_program       := c_program_name;                                -- データ登録元プログラム
--      v_e227d.insert_id            := c_resource_id;                                 -- データ登録元リソース
--      v_e227d.update_dtm           := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
--      v_e227d.update_program       := c_program_name;                                -- データ更新元プログラム
--      v_e227d.update_id            := c_resource_id;                                 -- データ更新元リソース
--
--      -- [不良ロス実績材料](仕掛品)追加
--      pr_add_e227d_type2( v_e227d );
--
--      -- 処理件数カウントアップ
--      v_ins_count := v_ins_count + 1;
--      --END IF;
--    END LOOP;
--  END LOOP;
--
--
--  g_buffer := '[不良ロス実績材料](仕掛品) 追加件数：' || TO_CHAR( v_ins_count);
--  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--
--  -------------------
--  -- 削除          --
--  -------------------
--  DELETE
--    FROM s_mlbom
--    WHERE process_id = v_process_id
--  ;
--
--  -- 処理結果ログ出力
--  g_buffer := '[S_MLBOM] 削除件数：' || v_process_id || '=' || TO_CHAR( SQL%ROWCOUNT);
--  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
--
--
--  -- 実行中プロシージャ名を復元
--  g_active_proc := v_save_active_proc;
--
--  RETURN;
--
--EXCEPTION
--
--  WHEN OTHERS THEN
--    RAISE;
--
--END pr_create_loss_defect_type2;
--
--/*******************************************************************************
--  タイプ : プロシージャ
--  機能   : [不良ロス実績材料](仕掛品)追加
--  概要   : [不良ロス実績材料]にデータを追加する。
--  名前   : pr_add_e227d_type2
----------------------------------------------------------------------------------
--  パラメタ一覧
--    p_e227d      : IN  [不良ロス実績]、[s_mlbom]のレコード
--*******************************************************************************/
--PROCEDURE pr_add_e227d_type2(
--    p_e227d     IN  c_e227d%ROWTYPE
--  )
--IS
--  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
--BEGIN
--
--  -- 実行中プロシージャ名を退避、設定
--  v_save_active_proc := g_active_proc;
--  g_active_proc := 'pr_add_e227d_type2';
--
--  -------------------
--  -- 登録          --
--  -------------------
--  INSERT INTO c_e227d               -- [不良ロス実績材料]
--    ( ccn                           -- 会社コード
--    , budget_group                  -- 予算単位コード
--    , line                          -- ラインコード
--    , prod_date                     -- 生産日
--    , item                          -- 不良品目
--    , revision                      -- 不良版数
--    , cus_buy_loc                   -- 顧客品目番号
--    , cus_rev                       -- 顧客品目版数
--    , car                           -- 車種コード
--    , bind_qty                      -- 拘束数
--    , comp_item                     -- 構成品目
--    , comp_revision                 -- 構成版数
--    , total_key01                   -- 集計キー01
--    , total_key02                   -- 集計キー02
--    , total_key03                   -- 集計キー03
--    , good_out_small_class          -- 良品外小区分
--    , good_out_large_class          -- 良品外大区分
--    , loss_defect_qty               -- 不良ロス数
--    , total_class01                 -- 集計区分01
--    , total_class02                 -- 集計区分02
--    , total_class03                 -- 集計区分03
--    , lock_date                     -- タイムスタンプ日付
--    , lock_time                     -- タイムスタンプ時刻
--    , insert_dtm                    -- データ登録日時
--    , insert_program                -- データ登録元プログラム
--    , insert_id                     -- データ登録元リソース
--    , update_dtm                    -- データ更新日時
--    , update_program                -- データ更新元プログラム
--    , update_id                     -- データ更新元リソース
--
--    ) VALUES (
--      p_e227d.ccn                   -- 会社コード
--    , p_e227d.budget_group          -- 予算単位コード
--    , p_e227d.line                  -- ラインコード
--    , p_e227d.prod_date             -- 生産日
--    , p_e227d.item                  -- 不良品目
--    , p_e227d.revision              -- 不良版数
--    , p_e227d.cus_buy_loc           -- 顧客品目番号
--    , p_e227d.cus_rev               -- 顧客品目版数
--    , p_e227d.car                   -- 車種コード
--    , p_e227d.bind_qty              -- 拘束数
--    , p_e227d.comp_item             -- 構成品目
--    , p_e227d.comp_revision         -- 構成版数
--    , p_e227d.total_key01           -- 集計キー01
--    , p_e227d.total_key02           -- 集計キー02
--    , p_e227d.total_key03           -- 集計キー03
--    , p_e227d.good_out_small_class  -- 良品外小区分
--    , p_e227d.good_out_large_class  -- 良品外大区分
--    , p_e227d.loss_defect_qty       -- 不良ロス数
--    , p_e227d.total_class01         -- 集計区分01
--    , p_e227d.total_class02         -- 集計区分02
--    , p_e227d.total_class03         -- 集計区分03
--    , p_e227d.lock_date             -- タイムスタンプ日付
--    , p_e227d.lock_time             -- タイムスタンプ時刻
--    , p_e227d.insert_dtm            -- データ登録日時
--    , p_e227d.insert_program        -- データ登録元プログラム
--    , p_e227d.insert_id             -- データ登録元リソース
--    , p_e227d.update_dtm            -- データ更新日時
--    , p_e227d.update_program        -- データ更新元プログラム
--    , p_e227d.update_id             -- データ更新元リソース
--    )
--  ;
--
--  -- 実行中プロシージャ名を復元
--  g_active_proc := v_save_active_proc;
--
--  RETURN;
--
--EXCEPTION
--
--  WHEN OTHERS THEN
--
--    -- [不良ロス実績材料](仕掛品)追加エラー
--    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0187, c_message_E0187);
--
--    RAISE;
--
--END pr_add_e227d_type2;
/* 2015-03-13  FW)YONEYAMA  del-end       V1.004 */


/**************************************************************************************************

                                             処理区分４

**************************************************************************************************/
/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴]データ反映(完成入庫用)
  概要   : [生産実績]の対象データを取得し、[peve入出庫履歴]に反映する。
  名前   : fn_reflect_c206d_from_c205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_reflect_c206d_from_c205d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2

  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_c206d               c_c206d%ROWTYPE;          -- peve入出庫履歴
  v_ret_code            NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no          c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_reflect_c206d_from_c205d';

  -- [生産実績]から処理対象データを検索
  FOR rec IN cur_e205d_to_c206d (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    -- 良品生産数0の履歴は作らない
    --IF rec.good_qty > 0 THEN
    IF rec.good_qty <> 0 THEN

      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                                 , rec.mas_loc
                                 , c_num_type2
                                 , rec.prod_date
                                 , v_ret_code
                                 , v_rec_iss_no
                                );
      IF v_ret_code <> c_ret_code_ok THEN
        g_buffer := '入出庫履歴No取得に失敗しました';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        RETURN c_ret_code_error;
      END IF;

      -- 登録データ
      v_c206d.ccn               := rec.ccn;                                         -- 会社コード
      v_c206d.mas_loc           := rec.mas_loc;                                     -- マスタLOC
      v_c206d.rec_iss_no        := v_rec_iss_no;                                    -- 入出庫履歴No
      v_c206d.item              := rec.item;                                        -- 品番
      v_c206d.revision          := rec.revision;                                    -- 版数
      v_c206d.budget_group      := rec.budget_group;                                -- 予算単位
      v_c206d.posting_date      := rec.prod_date;                                   -- 入出庫日付
      v_c206d.reason            := c_reason_kn;                                     -- 理由
      v_c206d.in_out_code       := c_in_out_code_n;                                 -- 入出庫コード
      v_c206d.stock_um          := rec.stock_um;                                    -- 在庫単位

      --v_c206d.stock_qty         := rec.conversion_qty;                              -- 入出庫数
      IF rec.scalar IS NULL THEN                                                    -- 入出庫数(換算値が設定されている場合は換算する)
        v_c206d.stock_qty         := rec.good_qty;
      ELSE
        v_c206d.stock_qty         := ROUND( rec.good_qty * rec.scalar, c_round_digit1);
      END IF;

      v_c206d.buy_um            := rec.buy_um;                                      -- 購買単位
      v_c206d.buy_qty           := rec.good_qty;                                    -- 購買単位入出庫数
      v_c206d.lock_date         := TRUNC( SYSDATE);                                 -- タイムスタンプ日付
      v_c206d.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                  -- タイムスタンプ時刻
      v_c206d.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
      v_c206d.insert_program    := c_program_name;                                  -- データ登録元プログラム
      v_c206d.insert_id         := c_resource_id;                                   -- データ登録元リソース
      v_c206d.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
      v_c206d.update_program    := c_program_name;                                  -- データ更新元プログラム
      v_c206d.update_id         := c_resource_id;                                   -- データ更新元リソース

      -- [peve入出庫履歴]追加・更新
      pr_add_c206d( v_c206d );

      -- 処理件数カウントアップ
      v_ins_count := v_ins_count + 1;
    END IF;

  END LOOP;

  g_buffer := '[peve入出庫履歴](完成入庫用) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_reflect_c206d_from_c205d;


/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴]データ反映(材料出庫用)
  概要   : [生産実績材料]の対象データを取得し、[peve入出庫履歴]に反映する。
  名前   : fn_reflect_c206d_from_c221d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_reflect_c206d_from_c221d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2

  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_c206d               c_c206d%ROWTYPE;          -- peve入出庫履歴
  v_ret_code            NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no          c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_reflect_c206d_from_c221d';

  -- [生産実績材料]から処理対象データを検索
  FOR rec IN cur_e221d_to_c206d (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP

    -- 消費数0の履歴は作らない
    --IF rec.conversion_qty > 0 THEN
    IF rec.consumption_qty <> 0 THEN
      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                                 , rec.mas_loc
                                 , c_num_type1
                                 , rec.prod_date
                                 , v_ret_code
                                 , v_rec_iss_no
                                );
      IF v_ret_code <> c_ret_code_ok THEN
        g_buffer := '入出庫履歴No取得に失敗しました';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        RETURN c_ret_code_error;
      END IF;

      -- 登録データ
      v_c206d.ccn               := rec.ccn;                                       -- 会社コード
      v_c206d.mas_loc           := rec.mas_loc;                                   -- マスタLOC
      v_c206d.rec_iss_no        := v_rec_iss_no;                                  -- 入出庫履歴No
      v_c206d.item              := rec.comp_item;                                 -- 品番
      v_c206d.revision          := rec.comp_revision;                             -- 版数
      v_c206d.budget_group      := rec.budget_group;                              -- 予算単位
      v_c206d.posting_date      := rec.prod_date;                                 -- 入出庫日付
      v_c206d.reason            := c_reason_zs;                                   -- 理由
      v_c206d.in_out_code       := c_in_out_code_s;                               -- 入出庫コード
      v_c206d.stock_um          := rec.stock_um;                                  -- 在庫単位

      --v_c206d.stock_qty         := rec.conversion_qty;                            -- 入出庫数
      IF rec.scalar IS NULL THEN                                                  -- 入出庫数(換算値が設定されている場合は換算する)
        v_c206d.stock_qty         := rec.consumption_qty;
      ELSE
        v_c206d.stock_qty         := ROUND( rec.consumption_qty * rec.scalar, c_round_digit1);
      END IF;

      v_c206d.buy_um            := rec.buy_um;                                    -- 購買単位
      v_c206d.buy_qty           := rec.consumption_qty;                           -- 消費数
      v_c206d.lock_date         := TRUNC( SYSDATE);                               -- タイムスタンプ日付
      v_c206d.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                -- タイムスタンプ時刻
      v_c206d.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
      v_c206d.insert_program    := c_program_name;                                -- データ登録元プログラム
      v_c206d.insert_id         := c_resource_id;                                 -- データ登録元リソース
      v_c206d.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
      v_c206d.update_program    := c_program_name;                                -- データ更新元プログラム
      v_c206d.update_id         := c_resource_id;                                 -- データ更新元リソース

      -- [peve入出庫履歴]追加・更新
      pr_add_c206d( v_c206d );

      -- 処理件数カウントアップ
      v_ins_count := v_ins_count + 1;
    END IF;

  END LOOP;

  g_buffer := '[peve入出庫履歴](材料出庫用) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_reflect_c206d_from_c221d;

/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴]データ反映(不良ロス出庫用)
  概要   : [不良ロス実績]の対象データを取得し、[peve入出庫履歴]に反映する。
  名前   : fn_reflect_c206d_from_e206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_reflect_c206d_from_e206d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2

  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_c206d               c_c206d%ROWTYPE;          -- peve入出庫履歴
  v_ret_code            NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no          c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_reflect_c206d_from_e206d';

  -- [不良ロス実績]から処理対象データを検索
  FOR rec IN cur_e206d_to_c206d (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP

    IF rec.loss_defect_qty <> 0 THEN
      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                                 , rec.mas_loc
                                 , c_num_type1
                                 , rec.prod_date
                                 , v_ret_code
                                 , v_rec_iss_no
                                );
      IF v_ret_code <> c_ret_code_ok THEN
        g_buffer := '入出庫履歴No取得に失敗しました';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        RETURN c_ret_code_error;
      END IF;

      -- 登録データ
      v_c206d.ccn               := rec.ccn;                                       -- 会社コード
      v_c206d.mas_loc           := rec.mas_loc;                                   -- マスタLOC
      v_c206d.rec_iss_no        := v_rec_iss_no;                                  -- 入出庫履歴No
      --v_c206d.item              := rec.comp_item;                                 -- 品番
      --v_c206d.revision          := rec.comp_revision;                             -- 版数
      v_c206d.item              := rec.item;                                      -- 品番
      v_c206d.revision          := rec.revision;                                  -- 版数
      v_c206d.budget_group      := rec.budget_group;                              -- 予算単位
      v_c206d.posting_date      := rec.prod_date;                                 -- 入出庫日付
      v_c206d.reason            := c_reason_zfr;                                  -- 理由
      v_c206d.in_out_code       := c_in_out_code_s;                               -- 入出庫コード
      v_c206d.stock_um          := rec.stock_um;                                  -- 在庫単位

      --v_c206d.stock_qty         := rec.conversion_qty;                            -- 入出庫数
      IF rec.scalar IS NULL THEN                                                  -- 入出庫数(換算値が設定されている場合は換算する)
        v_c206d.stock_qty         := rec.loss_defect_qty;
      ELSE
        v_c206d.stock_qty         := ROUND( rec.loss_defect_qty * rec.scalar, c_round_digit1);
      END IF;

      v_c206d.buy_um            := rec.buy_um;                                    -- 購買単位
      v_c206d.buy_qty           := rec.loss_defect_qty;                           -- 購買単位入出庫数
      v_c206d.lock_date         := TRUNC( SYSDATE);                               -- タイムスタンプ日付
      v_c206d.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                -- タイムスタンプ時刻
      v_c206d.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
      v_c206d.insert_program    := c_program_name;                                -- データ登録元プログラム
      v_c206d.insert_id         := c_resource_id;                                 -- データ登録元リソース
      v_c206d.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
      v_c206d.update_program    := c_program_name;                                -- データ更新元プログラム
      v_c206d.update_id         := c_resource_id;                                 -- データ更新元リソース

      -- [peve入出庫履歴]追加・更新
      pr_add_c206d( v_c206d );

      -- 処理件数カウントアップ
      v_ins_count := v_ins_count + 1;
    END IF;

  END LOOP;

  g_buffer := '[peve入出庫履歴](不良ロス材料出庫用) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_reflect_c206d_from_e206d;


/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴]データ反映(材料消費取消データ(充放電)-入庫)
  概要   : [作業日報不良情報（充放電）]の対象データを取得し、[peve入出庫履歴]に反映する。
  名前   : fn_reflect_c206d_from_u237d_in
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_reflect_c206d_from_u237d_in(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2

  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_c206d               c_c206d%ROWTYPE;          -- peve入出庫履歴
  v_ret_code            NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no          c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_reflect_c206d_from_u237d_in';

  -- [作業日報不良情報（充放電）]から処理対象データ(材料消費取消データ)を検索
  FOR rec IN cur_czone_syouhi_torikeshi (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    -- 判定戻し数量0の履歴は作らない
    IF rec.return_qty <> 0 THEN

      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                                 , rec.mas_loc
                                 , c_num_type1
                                 /* 2016-02-02  FW)OHKUBO  update-start  V1.011 */
                                 --, rec.last_day
                                 , rec.prod_date
                                 /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
                                 , v_ret_code
                                 , v_rec_iss_no
                                );
      IF v_ret_code <> c_ret_code_ok THEN
        g_buffer := '入出庫履歴No取得に失敗しました';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        RETURN c_ret_code_error;
      END IF;

      -- 登録データ
      v_c206d.ccn               := rec.ccn;                                         -- 会社コード
      v_c206d.mas_loc           := rec.mas_loc;                                     -- マスタLOC
      v_c206d.rec_iss_no        := v_rec_iss_no;                                    -- 入出庫履歴No
      v_c206d.item              := rec.item;                                        -- 品番
      v_c206d.revision          := rec.revision;                                    -- 版数
      v_c206d.budget_group      := rec.budget_group;                                -- 予算単位
      /* 2016-02-02  FW)OHKUBO  update-start  V1.011 */
      --v_c206d.posting_date      := rec.last_day;                                    -- 入出庫日付(不良年月の末日）
      v_c206d.posting_date      := rec.prod_date;                                   -- 入出庫日付
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      v_c206d.reason            := c_reason_zs_cancel;                              -- 理由
      v_c206d.in_out_code       := c_in_out_code_n;                                 -- 入出庫コード
      v_c206d.stock_um          := rec.stock_um;                                    -- 在庫単位

      IF rec.scalar IS NULL THEN                                                    -- 入出庫数(換算値が設定されている場合は換算する)
        v_c206d.stock_qty         := rec.return_qty;
      ELSE
        v_c206d.stock_qty         := ROUND( rec.return_qty * rec.scalar, c_round_digit1);
      END IF;

      v_c206d.buy_um            := rec.buy_um;                                      -- 購買単位
      v_c206d.buy_qty           := rec.return_qty;                                  -- 購買単位入出庫数
      v_c206d.lock_date         := TRUNC( SYSDATE);                                 -- タイムスタンプ日付
      v_c206d.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                  -- タイムスタンプ時刻
      v_c206d.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
      v_c206d.insert_program    := c_program_name;                                  -- データ登録元プログラム
      v_c206d.insert_id         := c_resource_id;                                   -- データ登録元リソース
      v_c206d.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
      v_c206d.update_program    := c_program_name;                                  -- データ更新元プログラム
      v_c206d.update_id         := c_resource_id;                                   -- データ更新元リソース

      -- [peve入出庫履歴]追加・更新
      pr_add_c206d( v_c206d );

      -- 処理件数カウントアップ
      v_ins_count := v_ins_count + 1;
    END IF;

  END LOOP;

  g_buffer := '[peve入出庫履歴](材料消費取消データ(充放電)-入庫) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_reflect_c206d_from_u237d_in;


/*******************************************************************************
  タイプ : ファンクション
  機能   : [peve入出庫履歴]データ反映(組替消費データ(充放電)-出庫)
  概要   : [作業日報不良情報（充放電）]の対象データを取得し、[peve入出庫履歴]に反映する。
  名前   : fn_reflect_c206d_from_u237d_ot
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_reflect_c206d_from_u237d_ot(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2

  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_c206d               c_c206d%ROWTYPE;          -- peve入出庫履歴
  v_ret_code            NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no          c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_reflect_c206d_from_u237d_ot';

  -- [作業日報不良情報（充放電）]から処理対象データ(組替消費データ)を検索
  FOR rec IN cur_czone_kumikae_syouhi (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
    -- 判定戻し数量0の履歴は作らない
    IF rec.reclass_qty <> 0 THEN

      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                                 , rec.mas_loc
                                 , c_num_type1
                                 /* 2016-02-02  FW)OHKUBO  update-start  V1.011 */
                                 --, rec.last_day
                                 , rec.prod_date
                                 /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
                                 , v_ret_code
                                 , v_rec_iss_no
                                );
      IF v_ret_code <> c_ret_code_ok THEN
        g_buffer := '入出庫履歴No取得に失敗しました';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        RETURN c_ret_code_error;
      END IF;

      -- 登録データ
      v_c206d.ccn               := rec.ccn;                                         -- 会社コード
      v_c206d.mas_loc           := rec.mas_loc;                                     -- マスタLOC
      v_c206d.rec_iss_no        := v_rec_iss_no;                                    -- 入出庫履歴No
      v_c206d.item              := rec.item;                                        -- 品番
      v_c206d.revision          := rec.revision;                                    -- 版数
      v_c206d.budget_group      := rec.budget_group;                                -- 予算単位
      /* 2016-02-02  FW)OHKUBO  update-start  V1.011 */
      --v_c206d.posting_date      := rec.last_day;                                    -- 入出庫日付(不良年月の末日）
      v_c206d.posting_date      := rec.prod_date;                                   -- 入出庫日付
      /* 2016-02-02  FW)OHKUBO  update-end    V1.011 */
      v_c206d.reason            := c_reason_zs;                                     -- 理由
      v_c206d.in_out_code       := c_in_out_code_s;                                 -- 入出庫コード
      v_c206d.stock_um          := rec.stock_um;                                    -- 在庫単位

      IF rec.scalar IS NULL THEN                                                    -- 入出庫数(換算値が設定されている場合は換算する)
        v_c206d.stock_qty         := rec.reclass_qty;
      ELSE
        v_c206d.stock_qty         := ROUND( rec.reclass_qty * rec.scalar, c_round_digit1);
      END IF;

      v_c206d.buy_um            := rec.buy_um;                                      -- 購買単位
      v_c206d.buy_qty           := rec.reclass_qty;                                 -- 購買単位入出庫数
      v_c206d.lock_date         := TRUNC( SYSDATE);                                 -- タイムスタンプ日付
      v_c206d.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                  -- タイムスタンプ時刻
      v_c206d.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
      v_c206d.insert_program    := c_program_name;                                  -- データ登録元プログラム
      v_c206d.insert_id         := c_resource_id;                                   -- データ登録元リソース
      v_c206d.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
      v_c206d.update_program    := c_program_name;                                  -- データ更新元プログラム
      v_c206d.update_id         := c_resource_id;                                   -- データ更新元リソース

      -- [peve入出庫履歴]追加・更新
      pr_add_c206d( v_c206d );

      -- 処理件数カウントアップ
      v_ins_count := v_ins_count + 1;
    END IF;

  END LOOP;

  g_buffer := '[peve入出庫履歴](組替消費データ(充放電)-出庫) 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_reflect_c206d_from_u237d_ot;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : [peve入出庫履歴]追加
  概要   : [peve入出庫履歴]にデータを追加する。
  名前   : pr_add_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c206d      : IN  [生産実績]または[生産実績材料]または[不良ロス実績]のレコード
*******************************************************************************/
PROCEDURE pr_add_c206d(
    p_c206d     IN  c_c206d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_c206d';

  -------------------
  -- 登録          --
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
    , p_c206d.lock_date             -- タイムスタンプ日付
    , p_c206d.lock_time             -- タイムスタンプ時刻
    , p_c206d.insert_dtm            -- データ登録日時
    , p_c206d.insert_program        -- データ登録元プログラム
    , p_c206d.insert_id             -- データ登録元リソース
    , p_c206d.update_dtm            -- データ更新日時
    , p_c206d.update_program        -- データ更新元プログラム
    , p_c206d.update_id             -- データ更新元リソース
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

END pr_add_c206d;


END C_E0332Q;