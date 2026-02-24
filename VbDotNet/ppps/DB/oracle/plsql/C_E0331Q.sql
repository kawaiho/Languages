CREATE OR REPLACE PACKAGE GLOVIA.C_E0331Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 出庫指示テーブル反映
  概要   : 
  名前   : C_E0331Q
  履歴   :
    2014-02-13  FW)YONEYAMA  新規作成  V1.001
    2014-12-12  FW)YONEYAMA  更新      V1.002
         ・出庫指示情報テーブル追加処理でユーザ英字１・ユーザ数字１の設定を追加
    2014-12-22  FW)YONEYAMA  更新      V1.003
         ・Ｃゾーンの出庫指示で2.7系の判定を追加
    2015-02-18  FW)YONEYAMA  更新      V1.004
         ・スタック→モジュールに変換する条件を変更(端数管理用のコードを追加）
    2015-09-25  FW)YONEYAMA  更新      V1.005
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 出庫指示テーブル反映
  FUNCTION fn_e0331q_main(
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
    , p_budget_group        IN  VARCHAR2 DEFAULT NULL
    ) RETURN NUMBER;
  
  -- 実行中プロシジャ名
  g_active_proc             CHAR(30);

END C_E0331Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0331Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_E0331Q';
  c_resource_id             CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5)   := 'X001I';         -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5)   := 'X002I';         -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5)   := 'X009E';         -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5)   := 'X999E';         -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5)   := 'X000I';         -- フリーメッセージ用
  
  c_messageid_E0188         CONSTANT VARCHAR2(5)   := 'E0188';
  c_message_E0188           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';
  c_messageid_E0197         CONSTANT VARCHAR2(5)   := 'E0197';
  c_message_E0197           CONSTANT VARCHAR2(100) := '出庫指示情報[C_E226D]の登録でエラーが発生しました。';
  c_messageid_E0210         CONSTANT VARCHAR2(5)   := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  c_messageid_E0225         CONSTANT VARCHAR2(5)   := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  c_messageid_E0230         CONSTANT VARCHAR2(5)   := 'E0230';
  c_message_E0230           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の削除でエラーが発生しました。';
  c_messageid_E0231         CONSTANT VARCHAR2(5)   := 'E0231';
  c_message_E0231           CONSTANT VARCHAR2(100) := '出庫指示情報[C_E226D]の削除でエラーが発生しました。';

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';             -- 空値
  c_glovia_default_number   CONSTANT NUMBER(1)     := 0;               -- 数値型のデフォルト値

  c_ret_code_ok             CONSTANT NUMBER(3)     := 0;               -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)     := 100;             -- 異常終了

  c_proc_st_true            CONSTANT VARCHAR2(1)   := '1';             -- 承認済み
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';           -- 汎用マスタ用  MAS_LOC(ALL)
  c_codekey1_zone_b         CONSTANT VARCHAR2(30)  := 'ZONE_B';        -- 汎用マスタ用  コードキー１(Ｂゾーン)
  c_codekey1_zone_c         CONSTANT VARCHAR2(30)  := 'ZONE_C';        -- 汎用マスタ用  コードキー１(Ｃゾーン)
--c_div_dtl_no_car          CONSTANT VARCHAR2(30)  := 'E03008';          -- 区分明細マスタ取得用（仮拘束車種取得用）
  c_type_div_no1            CONSTANT VARCHAR2(6)   := 'A03001';        -- 区分明細マスタ取得用（品種記号）
  c_num_type                CONSTANT VARCHAR2(30)  := 'E_TRANSFER';    -- 番号種別（peve入出庫履歴No取得用)
  c_bind_kind_no1           CONSTANT VARCHAR2(1)   := '2';             -- 拘束種別(仮⇒本拘束)
  /* 2015-02-18  FW)YONEYAMA  add-start     V1.004 */
  c_bind_kind_no2           CONSTANT VARCHAR2(1)   := '0';             -- 拘束種別(モジュール端数管理用)
  /* 2015-02-18  FW)YONEYAMA  add-end       V1.004 */

  c_reason_loc_in           CONSTANT VARCHAR2(4)   := 'I102';          -- 理由：ロケ移動（入庫）
  c_reason_fnc_in           CONSTANT VARCHAR2(4)   := 'I103';          -- 理由：工程移動（入庫）
  c_reason_loc_out          CONSTANT VARCHAR2(4)   := 'I202';          -- 理由：ロケ移動（出庫）
  c_reason_fnc_out          CONSTANT VARCHAR2(4)   := 'I203';          -- 理由：工程移動（出庫）
  c_fnc_normal_tmp          CONSTANT VARCHAR2(4)   := 'STOK';          -- 工程コード：常温(2.2系)
  c_fnc_normal_cchg         CONSTANT VARCHAR2(4)   := 'CCHG';          -- 工程コード：コバルト(2.2系)
  /* 2014-12-22  FW)YONEYAMA  add-start     V1.003 */
  c_fnc_normal_bstk         CONSTANT VARCHAR2(4)   := 'BSTK';          -- 工程コード：造り貯め在庫(2.7系)
  /* 2014-12-22  FW)YONEYAMA  add-end       V1.003 */
  c_move_code               CONSTANT NUMBER(2)     := '3';             -- 入出庫コード（移動）

  ----------------------------
  -- グローバル変数定義
  ----------------------------

  g_buffer              VARCHAR2(1024);                                -- 作業領域
  g_zone_c              c_x107d.code_key2%TYPE;                        -- Ｃゾーン（充放電）のゾーンコード
  g_peve_date           DATE;                                          -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  --  [ゾーン予算単位紐付マスタ]から予算単位コードを検索するカーソル
  CURSOR cur_budget_group(
    x_ccn         VARCHAR2
  )
  IS
    SELECT
        budget_group                                                   -- 予算単位コード
    FROM
      ( SELECT
            a116d.budget_group                                         -- 予算単位コード
          , a116d.effbeg_date                                          -- 有効開始日
          , MAX( a116d.effbeg_date )
            OVER ( PARTITION BY   a116d.ccn
                                , a116d.budget_group
                 ) AS MAX_DATE                                         -- 有効開始日の最大
        FROM
          c_a116d  a116d          -- <ゾーン予算単位紐付マスタ>
        WHERE
              a116d.effbeg_date                <= g_peve_date          -- 有効開始日
          AND a116d.ccn                         = x_ccn                -- 会社コード
       )
    WHERE 
      effbeg_date = max_date
    GROUP BY
      budget_group
  ;

  -- [作業日報出庫指示情報]から処理対象データを検索カーソル
  CURSOR cur_processing_object(
      x_ccn           VARCHAR2
    , x_ym            VARCHAR2
    , x_budget_group  VARCHAR2
  )
  IS
    SELECT DISTINCT
        u236d.ccn                            -- 会社コード
      , u236d.ship_date                      -- 出庫日
      , u236d.budget_group_from              -- 出庫元予算単位
      , u236d.rtg_line_from                  -- 出庫元ラインコード
      , u236d.operation_from                 -- 出庫元工程コード
      , u236d.machine_num                    -- 出庫元号機番号
      --, CASE WHEN u217d_data.restraint IS NULL
      --    THEN u236d.item
      --    ELSE itm.item
      --  END AS item
      --, CASE WHEN u217d_data.restraint IS NOT NULL OR u236d.operation_from = c_fnc_normal_cchg
      --    THEN NVL(itm.item, c_glovia_null_string)
      --    ELSE u236d.item
      --  END AS item
      , CASE WHEN u236d.car = e107d.car
          THEN NVL(itm.item, c_glovia_null_string)
          ELSE 
            CASE WHEN u236d.operation_from = c_fnc_normal_cchg
              THEN NVL(itm.item, c_glovia_null_string)
              ELSE u236d.item
            END
        END AS item                          -- 品目番号
      --, CASE WHEN u217d_data.restraint IS NULL
      --    THEN u236d.revision
      --    ELSE itm.revision
      --  END AS revision
      --, CASE WHEN u217d_data.restraint IS NOT NULL OR u236d.operation_from = c_fnc_normal_cchg
      --    THEN NVL(itm.revision, c_glovia_null_string)
      --    ELSE u236d.revision
      --  END AS revision
      , CASE WHEN u236d.car = e107d.car
          THEN NVL(itm.revision, c_glovia_null_string)
          ELSE 
            CASE WHEN u236d.operation_from = c_fnc_normal_cchg
              THEN NVL(itm.revision, c_glovia_null_string)
              ELSE u236d.revision
            END
        END AS revision                      -- 版数
      , u236d.type_                          -- 品種タイプ
      , u236d.car                            -- 車種
      , u236d.budget_group_to                -- 出庫先予算単位
      , u236d.qty                            -- 送り数
      , u236d.zone_from                      -- 出庫元ゾーンコード
      --, u217d_data.restraint
      , NVL( u236d.user_num1, 0)               AS restraint         -- 拘束数
      , NVL( e107d.car, c_glovia_null_string)  AS karikousoku_car   -- 仮拘束車種
      , itm_ccn.buy_um                       -- 購買単位
      , itm_ccn.stock_um                     -- 在庫単位
      , CASE WHEN um_itm.um_itm_scalar IS NULL
               THEN NVL( um_gen.um_scalar, 0)
               ELSE um_itm.um_itm_scalar
             END AS um_scalar                -- 換算値
      , x113d_from.mas_loc AS from_mas_loc   -- 出庫元マスタLoc
      , x113d_to.mas_loc AS to_mas_loc       -- 出庫先マスタLoc
    FROM
      zv_c_u236d  u236d         -- <作業日報出庫指示情報>
      INNER JOIN
        c_x113d  x113d_from  --<予算単位(出庫元)>
        ON
              x113d_from.ccn          = u236d.ccn
          AND x113d_from.budget_group = u236d.budget_group_from
      INNER JOIN
        c_x113d  x113d_to    --<予算単位(出庫先）>
        ON
              x113d_to.ccn            = u236d.ccn
          AND x113d_to.budget_group   = u236d.budget_group_to
      LEFT OUTER JOIN
        c_a120d r01          -- <区分明細マスタ>
        ON 
              r01.ccn            = u236d.ccn
          AND r01.div_no         = c_type_div_no1    -- 区分名：品種記号
          AND r01.div_dtl_no     = u236d.type_
      LEFT OUTER JOIN
--        item  itm            --<品目カタログ>
      (
        SELECT
            itm.item
          , itm.revision
          , itm.type_
        FROM item  itm            --<品目カタログ>
          INNER JOIN
            c_a105d  a105d        -- <外付品目マスタ>
            ON
                  a105d.ccn      = x_ccn           -- 会社コード
              AND a105d.item     = itm.item        -- 品目
              AND a105d.revision = itm.revision    -- 版数
              AND SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
                                                       FROM c_x107d
                                                      WHERE ccn           = a105d.ccn
                                                        AND mas_loc       = c_mas_loc_all
                                                        AND code_key1     = c_codekey1_zone_b
                                                   ) -- Ｂゾーンの品目
       ) itm
        ON
          --    itm.type_            = u236d.type_
              itm.type_            = r01.free_alpha1    -- 消費用の品種記号からモジュール品番を取得
          AND u236d.zone_from      = g_zone_c
          --AND u236d.operation_from = c_fnc_normal_tmpc_fnc_normal_cchg
          AND u236d.operation_from IN ( c_fnc_normal_cchg, c_fnc_normal_tmp)
      --LEFT OUTER JOIN
      --(
      --  SELECT
      --      u217d.ccn
      --    , u217d.budget_group
      --    , u217d.prod_date
      --    , u217d.car
      --    , u217d.restraint
      --  FROM  
      --    (
      --              SELECT ccn, budget_group, prod_date, car01 AS car, restraint01 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car02 AS car, restraint02 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car03 AS car, restraint03 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car04 AS car, restraint04 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car05 AS car, restraint05 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car06 AS car, restraint06 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car07 AS car, restraint07 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car08 AS car, restraint08 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car09 AS car, restraint09 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car10 AS car, restraint10 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car11 AS car, restraint11 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car12 AS car, restraint12 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car13 AS car, restraint13 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car14 AS car, restraint14 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car15 AS car, restraint15 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car16 AS car, restraint16 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car17 AS car, restraint17 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car18 AS car, restraint18 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car19 AS car, restraint19 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car20 AS car, restraint20 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car21 AS car, restraint21 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car22 AS car, restraint22 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car23 AS car, restraint23 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car24 AS car, restraint24 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --       UNION  SELECT ccn, budget_group, prod_date, car25 AS car, restraint25 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = x_ccn AND zv_c_u217d.budget_group = x_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = x_ym
      --    ) u217d
      --    INNER JOIN
      --      c_e107d  e107d    -- <仮拘束車種マスタ>
      --      ON 
      --            e107d.car       = u217d.car              -- 車種
      --        AND e107d.bind_qty  = u217d.restraint        -- 拘束数
      --        AND e107d.bind_kind = c_bind_kind_no1        -- 拘束種別
      --) u217d_data
      --ON
      --      u217d_data.ccn          = u236d.ccn
      --  AND u217d_data.budget_group = u236d.budget_group_from
      --  AND u217d_data.prod_date    = u236d.ship_date
      --  AND u217d_data.car          = u236d.car
      --  AND u236d.zone_from         = g_zone_c
      --  AND u236d.operation_from    = c_fnc_normal_tmp
      LEFT OUTER JOIN
        item_ccn  itm_ccn    -- <品目マスタ>
        ON
              itm_ccn.ccn      = u236d.ccn
          --AND itm_ccn.item     = CASE WHEN u217d_data.restraint IS NULL
          AND itm_ccn.item     = CASE WHEN itm.item IS NULL
                                   THEN u236d.item
                                   ELSE itm.item
                                 END
          --AND itm_ccn.revision = CASE WHEN u217d_data.restraint IS NULL
          AND itm_ccn.revision = CASE WHEN itm.item IS NULL
                                   THEN u236d.revision
                                   ELSE itm.revision
                                 END
      LEFT OUTER JOIN
      ( SELECT
            ccn
          , car
          , user_num1
          , bind_kind
        FROM
          c_e107d        -- <仮拘束車種マスタ>
        GROUP BY
            ccn
          , car
          , user_num1
          , bind_kind
      ) e107d
        ON
              e107d.ccn             = u236d.ccn
          AND e107d.car             = u236d.car                -- 車種
          AND e107d.user_num1       = u236d.user_num1          -- 拘束数
          /* 2015-02-18  FW)YONEYAMA  update-start  V1.004 */
          --AND e107d.bind_kind       = c_bind_kind_no1
          AND e107d.bind_kind      IN ( c_bind_kind_no1, c_bind_kind_no2 )         -- 拘束区分
          /* 2015-02-18  FW)YONEYAMA  update-end    V1.004 */
          --AND e107d.budget_group_to = u236d.budget_group_from  -- 部材返却先予算単位
          AND u236d.zone_from       = g_zone_c
          AND u236d.operation_from  = c_fnc_normal_tmp
      LEFT OUTER JOIN
        um_itm_s  um_itm     -- <品目単位換算マスタ>
        ON
              um_itm.item       = itm_ccn.item          -- 品目
          AND um_itm.revision   = itm_ccn.revision      -- 版数
          AND um_itm.um_itm_in  = itm_ccn.buy_um        -- 換算元単位
          AND um_itm.um_itm_out = itm_ccn.stock_um      -- 換算先単位
      LEFT OUTER JOIN
        um_gen_s  um_gen     -- <一般単位換算マスタ>
        ON
              um_gen.um_in      = itm_ccn.buy_um        -- 換算元単位
          AND um_gen.um_out     = itm_ccn.stock_um      -- 換算先単位
    WHERE
          u236d.ccn = x_ccn
      AND u236d.budget_group_from = x_budget_group
      AND TO_CHAR( u236d.ship_date, 'YYYYMM' ) = x_ym
      AND u236d.qty <> 0    -- 送り数が0のpeve入出庫履歴は作成しない
    ;

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- Ｃゾーン（充放電）のゾーンコード取得
  PROCEDURE pr_get_zonecode_c(
    p_ccn            IN  VARCHAR2
  );
  
  -- 最大締年月を取得
  FUNCTION fn_get_simeym(
    p_ccn               IN  VARCHAR2
  ) RETURN VARCHAR2;
  
  -- peve入出庫履歴、出庫指示情報テーブルの削除・登録処理呼び出し
  FUNCTION fn_picking_reflect(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- peve入出庫履歴、出庫指示情報テーブルの削除・登録処理
  FUNCTION fn_picking_reflect_main(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- 作業日報出庫指示情報の対象データ取得・反映処理
  FUNCTION fn_peve_reflect(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER;
  
  -- peve入出庫履歴テーブル削除処理（全予算単位）
  PROCEDURE pr_alldel_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
  );
  
  -- peve入出庫履歴テーブル削除処理(入庫情報)
  PROCEDURE pr_indel_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- peve入出庫履歴テーブル削除処理(出庫情報)
  PROCEDURE pr_outdel_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- 出庫指示情報テーブル削除処理
  PROCEDURE pr_del_e226d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );
  
  -- peve入出庫履歴テーブル追加処理
  PROCEDURE pr_add_c206d(
    p_c206d            IN  c_c206d%ROWTYPE
  );
  
  -- 出庫指示情報テーブル追加処理
  PROCEDURE pr_add_e226d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 出庫指示テーブル反映
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0331q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_budget_group     : IN  予算単位コード デフォルトNULL
*******************************************************************************/
FUNCTION fn_e0331q_main(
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
  g_active_proc := 'fn_e0331q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.005 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.005 */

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

END fn_e0331q_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 処理対象年月を取得して、画面で登録された作業日報出庫指示情報を
           peve入出庫履歴テーブル、出庫指示情報テーブルに反映する。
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

  -- Ｃゾーンのゾーンコード取得
  pr_get_zonecode_c( p_ccn);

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

  -- 処理対象年月からバッチ起動年月日の年月まで処理を行う。
  WHILE ( v_execute_ym <= v_bat_execute_ym) LOOP
    
    -- 出庫指示テーブル反映処理
    IF fn_picking_reflect( p_ccn, v_execute_ym, p_budget_group) <> c_ret_code_ok THEN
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
  タイプ : プロシジャ
  機能   : Ｃゾーン（充放電）のゾーンコード取得
  概要   : 汎用マスタからＣゾーン（充放電）のゾーンコード取得する。
  名前   : pr_get_zonecode_c
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_zonecode_c(
    p_ccn            IN  VARCHAR2
  )
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_zonecode_c';
  
  -- Ｃゾーン（充放電）のゾーンコードを取得
  SELECT code_key2 INTO g_zone_c
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_codekey1_zone_c
  ;
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN
    --  汎用マスタ取得エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_get_zonecode_c;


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
  機能   : peve入出庫履歴、出庫指示情報テーブルの削除・登録処理呼び出し
  概要   : 予算単位コードを元にpeve入出庫履歴、出庫指示情報テーブルの削除・登録処理
           を呼び出す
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
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_picking_reflect';
  
  IF p_budget_group IS NULL THEN
    
    -- 全予算単位でpeve入出庫履歴を削除する
    pr_alldel_c206d(p_ccn, p_exe_ym);
    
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

      -- 予算単位毎にpeve入出庫履歴、出庫指示情報テーブルの削除・登録処理をする
      IF fn_picking_reflect_main( p_ccn, p_exe_ym, rec.budget_group ) <> c_ret_code_ok THEN
        RETURN c_ret_code_error;
      END IF;
    
    END LOOP;
    
  ELSE
    
    -- パラメタの予算単位を元にpeve入出庫履歴、出庫指示情報テーブルの削除・登録処理をする
    IF fn_picking_reflect_main( p_ccn, p_exe_ym, p_budget_group ) <> c_ret_code_ok THEN
      RETURN c_ret_code_error;
    END IF;
    
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_picking_reflect;


/*******************************************************************************
  タイプ : ファンクション
  機能   : peve入出庫履歴、出庫指示情報テーブルの削除・登録処理
  概要   : peve入出庫履歴テーブル、出庫指示情報テーブルを削除し、出庫指示テーブルの情報を
           peve入出庫履歴テーブル、出庫指示情報テーブルに反映する。
  名前   : fn_picking_reflect_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_picking_reflect_main(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
    , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_picking_reflect_main';
  
  -- [peve入出庫履歴](入庫情報)を削除
  pr_indel_c206d( p_ccn, p_exe_ym, p_budget_group);
  
  -- [peve入出庫履歴](出庫情報)を削除
  pr_outdel_c206d( p_ccn, p_exe_ym, p_budget_group);
  
  -- [出庫指示情報]を削除
  pr_del_e226d( p_ccn, p_exe_ym, p_budget_group);
  
  -- [peve入出庫履歴]反映処理
  IF fn_peve_reflect( p_ccn, p_exe_ym, p_budget_group) <> c_ret_code_ok THEN
    RETURN c_ret_code_error;
  END IF;
  
  -- 出庫指示情報追加処理
  pr_add_e226d( p_ccn, p_exe_ym, p_budget_group);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_picking_reflect_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 作業日報出庫指示情報の対象データ取得・反映処理
  概要   : 作業日報出庫指示情報の対象データ取得・反映処理をpeve入出庫履歴テーブルに反映する。
  名前   : fn_peve_reflect
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
FUNCTION fn_peve_reflect(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_c206d_out               c_c206d%ROWTYPE;                     -- peve入出庫履歴（出庫情報追加用）
  v_c206d_in                c_c206d%ROWTYPE;                     -- peve入出庫履歴（入庫情報追加用）
  v_ins_count_out           NUMBER(10) := 0;                     -- peve入出庫履歴（出庫情報）の追加件数
  v_ins_count_in            NUMBER(10) := 0;                     -- peve入出庫履歴（入庫情報）の追加件数
  v_ret_code                NUMBER(3);                           -- 処理結果の戻り値
  v_rec_iss_no              c_c206d.rec_iss_no%TYPE;             -- 入出庫履歴No
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_peve_reflect';
  
  -- [作業日報出庫指示情報]から処理対象データを検索
  FOR rec IN cur_processing_object (
      p_ccn
    , p_exe_ym
    , p_budget_group
  )
  LOOP
      
    -- peve入出庫履歴（出庫情報）のレコード編集
    v_c206d_out.ccn               := rec.ccn;                                      -- 会社コード
    v_c206d_out.mas_loc           := rec.from_mas_loc;                             -- マスタLOC
    
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                               , rec.from_mas_loc
                               , c_num_type
                               --, C_X9101Q.fn_get_peve_date( rec.ccn)
                               , rec.ship_date
                               , v_ret_code
                               , v_rec_iss_no
                              );
                              
    -- 入出庫履歴Noの取得結果を確認
    IF v_ret_code <> c_ret_code_ok THEN
      g_buffer := 'peve入出庫履歴Noの取得に失敗しました';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      RETURN c_ret_code_error;
    END IF;
    
    v_c206d_out.rec_iss_no        := v_rec_iss_no;                                 -- 入出庫履歴No
    v_c206d_out.move_tkt_num      := c_glovia_null_string;                         -- 移動チケット番号
    v_c206d_out.item              := rec.item;                                     -- 品番
    v_c206d_out.revision          := rec.revision;                                 -- 版数
    v_c206d_out.location          := c_glovia_null_string;                         -- ロケーション
    v_c206d_out.bin               := c_glovia_null_string;                         -- 棚
    v_c206d_out.budget_group      := rec.budget_group_from;                        -- 予算単位
    v_c206d_out.posting_date      := rec.ship_date;                                -- 入出庫日付
    
    --IF rec.zone_from = g_zone_c AND rec.operation_from = c_fnc_normal_tmp THEN
      -- 出庫元ゾーンがＣゾーンかつ出庫元工程コードが常温の場合
      --v_c206d_out.reason          := c_reason_fnc_out;                             -- 理由：工程移動（出庫）
    
    IF rec.zone_from = g_zone_c THEN
      
      /* 2014-12-22  FW)YONEYAMA  update-start  V1.003 */
      --IF rec.operation_from = c_fnc_normal_tmp THEN
      IF rec.operation_from IN ( c_fnc_normal_tmp, c_fnc_normal_bstk ) THEN
      /* 2014-12-22  FW)YONEYAMA  update-end    V1.003 */
      
        -- 出庫元ゾーンがＣゾーンかつ出庫元工程コードが常温 または 造り貯め在庫の場合
        v_c206d_out.reason        := c_reason_loc_out;                             -- 理由：ロケ移動（出庫）
        
        --IF rec.restraint IS NOT NULL THEN
        --  v_c206d_out.buy_qty     := rec.qty * rec.restraint;
        --ELSE
        --  v_c206d_out.buy_qty     := rec.qty;
        --END IF;
        
        -- 仮拘束車種
        IF NVL( rec.car, c_glovia_null_string ) <> c_glovia_null_string AND rec.karikousoku_car = rec.car THEN                                      -- 購買単位入出庫数(仮拘束はモジュール数に変換)
          v_c206d_out.buy_qty     := rec.qty * rec.restraint;
        ELSE
          v_c206d_out.buy_qty     := rec.qty;
        END IF;
      
      ELSE
        -- 出庫元ゾーンがＣゾーンかつ出庫元工程コードが常温 または 造り貯め在庫以外
        v_c206d_out.reason        := c_reason_fnc_out;                             -- 理由：工程移動（出庫）
        v_c206d_out.buy_qty       := rec.qty;
        
      END IF;
      
    ELSE
      -- 出庫元ゾーンがＣゾーン以外
      v_c206d_out.reason          := c_reason_loc_out;                             -- 理由：ロケ移動（出庫）
      v_c206d_out.buy_qty         := rec.qty;                                      -- 購買単位入出庫数
      
    END IF;
    
    v_c206d_out.in_out_code       := c_move_code;                                  -- 入出庫コード
    v_c206d_out.stock_um          := rec.stock_um;                                 -- 在庫単位
    
    IF rec.buy_um <> rec.stock_um THEN                                             -- 入出庫数
      -- 換算値で換算する
      v_c206d_out.stock_qty       := ROUND( v_c206d_out.buy_qty * rec.um_scalar, 4);
    ELSE
      v_c206d_out.stock_qty       := v_c206d_out.buy_qty;
    END IF;
    
    v_c206d_out.buy_um            := rec.buy_um;                                   -- 購買単位
    v_c206d_out.operator          := c_glovia_null_string;                         -- 入出庫担当
    v_c206d_out.xfer_ccn          := rec.ccn;                                      -- 相手先会社コード
    v_c206d_out.xfer_mas_loc      := rec.to_mas_loc;                               -- 相手先マスタLOC
    v_c206d_out.xfer_location     := c_glovia_null_string;                         -- 相手先ロケーション
    v_c206d_out.xfer_bin          := c_glovia_null_string;                         -- 相手先棚
    v_c206d_out.xfer_budget_group := rec.budget_group_to;                          -- 相手先予算単位
    v_c206d_out.vendor            := c_glovia_null_string;                         -- 仕入先
    v_c206d_out.pur_loc           := c_glovia_null_string;                         -- 購買ロケーション
    v_c206d_out.peve_order_num    := c_glovia_null_string;                         -- 伝票番号
    v_c206d_out.issue_report_flg  := c_glovia_null_string;                         -- 出庫明細書対象フラグ
    v_c206d_out.note              := c_glovia_null_string;                         -- 備考
    v_c206d_out.project_cd        := c_glovia_null_string;                         -- プロジェクトコード
    v_c206d_out.xfer_project_cd   := c_glovia_null_string;                         -- 相手先プロジェクトコード
    v_c206d_out.user_alpha1       := c_glovia_null_string;                         -- ユーザ英字１
    v_c206d_out.user_alpha2       := c_glovia_null_string;                         -- ユーザ英字２
    v_c206d_out.user_alpha3       := c_glovia_null_string;                         -- ユーザ英字３
    v_c206d_out.user_num1         := c_glovia_default_number;                      -- ユーザ数字１
    v_c206d_out.user_num2         := c_glovia_default_number;                      -- ユーザ数字２
    v_c206d_out.user_num3         := c_glovia_default_number;                      -- ユーザ数字３
    v_c206d_out.user_date         := NULL;                                         -- ユーザ日付
    v_c206d_out.user_time         := c_glovia_null_string;                         -- ユーザ時間
    v_c206d_out.lock_date         := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_c206d_out.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');               -- タイムスタンプ時刻
    v_c206d_out.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_c206d_out.insert_program    := c_program_name;                               -- データ登録元プログラム
    v_c206d_out.insert_id         := c_resource_id;                                -- データ登録元リソース
    v_c206d_out.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_c206d_out.update_program    := c_program_name;                               -- データ更新元プログラム
    v_c206d_out.update_id         := c_resource_id;                                -- データ更新元リソース
    
    -- peve入出庫履歴（入庫情報）のレコード編集
    v_c206d_in.ccn               := rec.ccn;                                       -- 会社コード
    v_c206d_in.mas_loc           := rec.to_mas_loc;                                -- マスタLOC
    
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(  rec.ccn
                               , rec.to_mas_loc
                               , c_num_type
                               --, C_X9101Q.fn_get_peve_date( rec.ccn)
                               , rec.ship_date
                               , v_ret_code
                               , v_rec_iss_no
                              );
    IF v_ret_code <> c_ret_code_ok THEN
      g_buffer := 'peve入出庫履歴Noの取得に失敗しました';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      RETURN c_ret_code_error;
    END IF;
    
    v_c206d_in.rec_iss_no        := v_rec_iss_no;                                  -- 入出庫履歴No
    v_c206d_in.move_tkt_num      := c_glovia_null_string;                          -- 移動チケット番号
    v_c206d_in.item              := rec.item;                                      -- 品番
    v_c206d_in.revision          := rec.revision;                                  -- 版数
    v_c206d_in.location          := c_glovia_null_string;                          -- ロケーション
    v_c206d_in.bin               := c_glovia_null_string;                          -- 棚
    v_c206d_in.budget_group      := rec.budget_group_to;                           -- 予算単位
    v_c206d_in.posting_date      := rec.ship_date;                                 -- 入出庫日付
    
    IF rec.zone_from = g_zone_c THEN
      
      /* 2014-12-22  FW)YONEYAMA  update-start  V1.003 */
      --IF rec.operation_from = c_fnc_normal_tmp THEN
      IF rec.operation_from IN ( c_fnc_normal_tmp, c_fnc_normal_bstk ) THEN
      /* 2014-12-22  FW)YONEYAMA  update-end    V1.003 */
        -- 出庫元ゾーンがＣゾーンかつ出庫元工程コードが常温 または 造り貯め在庫の場合
        v_c206d_in.reason          := c_reason_loc_in;                             -- 理由：ロケ移動（入庫）
      ELSE
        -- 出庫元ゾーンがＣゾーンかつ出庫元工程コードが常温 または 造り貯め在庫以外
        v_c206d_in.reason          := c_reason_fnc_in;                             -- 理由：工程移動（入庫）
      END IF;
      
    ELSE
      -- 出庫元ゾーンがＣゾーン以外
      v_c206d_in.reason            := c_reason_loc_in;                             -- 理由：ロケ移動（入庫）
    END IF;
    
    v_c206d_in.in_out_code       := c_move_code;                                   -- 入出庫コード
    v_c206d_in.stock_um          := rec.stock_um;                                  -- 在庫単位
    v_c206d_in.stock_qty         := v_c206d_out.stock_qty;                         -- 入出庫数(出庫履歴で設定した値）
    v_c206d_in.buy_um            := rec.buy_um;                                    -- 購買単位
    v_c206d_in.buy_qty           := v_c206d_out.buy_qty;                           -- 購買単位入出庫数(出庫履歴で設定した値）
    v_c206d_in.operator          := c_glovia_null_string;                          -- 入出庫担当
    v_c206d_in.xfer_ccn          := rec.ccn;                                       -- 相手先会社コード
    v_c206d_in.xfer_mas_loc      := rec.from_mas_loc;                              -- 相手先マスタLOC
    v_c206d_in.xfer_location     := c_glovia_null_string;                          -- 相手先ロケーション
    v_c206d_in.xfer_bin          := c_glovia_null_string;                          -- 相手先棚
    v_c206d_in.xfer_budget_group := rec.budget_group_from;                         -- 相手先予算単位
    v_c206d_in.vendor            := c_glovia_null_string;                          -- 仕入先
    v_c206d_in.pur_loc           := c_glovia_null_string;                          -- 購買ロケーション
    v_c206d_in.peve_order_num    := c_glovia_null_string;                          -- 伝票番号
    v_c206d_in.issue_report_flg  := c_glovia_null_string;                          -- 出庫明細書対象フラグ
    v_c206d_in.note              := c_glovia_null_string;                          -- 備考
    v_c206d_in.project_cd        := c_glovia_null_string;                          -- プロジェクトコード
    v_c206d_in.xfer_project_cd   := c_glovia_null_string;                          -- 相手先プロジェクトコード
    v_c206d_in.user_alpha1       := c_glovia_null_string;                          -- ユーザ英字１
    v_c206d_in.user_alpha2       := c_glovia_null_string;                          -- ユーザ英字２
    v_c206d_in.user_alpha3       := c_glovia_null_string;                          -- ユーザ英字３
    v_c206d_in.user_num1         := c_glovia_default_number;                       -- ユーザ数字１
    v_c206d_in.user_num2         := c_glovia_default_number;                       -- ユーザ数字２
    v_c206d_in.user_num3         := c_glovia_default_number;                       -- ユーザ数字３
    v_c206d_in.user_date         := NULL;                                          -- ユーザ日付
    v_c206d_in.user_time         := c_glovia_null_string;                          -- ユーザ時間
    v_c206d_in.lock_date         := TRUNC( SYSDATE);                               -- タイムスタンプ日付
    v_c206d_in.lock_time         := TO_CHAR( SYSDATE , 'HH24MISS');                -- タイムスタンプ時刻
    v_c206d_in.insert_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_c206d_in.insert_program    := c_program_name;                                -- データ登録元プログラム
    v_c206d_in.insert_id         := c_resource_id;                                 -- データ登録元リソース
    v_c206d_in.update_dtm        := TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_c206d_in.update_program    := c_program_name;                                -- データ更新元プログラム
    v_c206d_in.update_id         := c_resource_id;                                 -- データ更新元リソース
    
    -- peve入出庫履歴（出庫情報・入庫情報）のレコード追加
    pr_add_c206d( v_c206d_out);
    pr_add_c206d( v_c206d_in);
    
    -- peve入出庫履歴（出庫情報・入庫情報）のレコード件数カウント
    v_ins_count_out := v_ins_count_out + 1;
    v_ins_count_in := v_ins_count_in + 1;
    
  END LOOP;
  
  g_buffer := 'peve入出庫履歴情報（出庫情報）　追加件数：' || TO_CHAR( v_ins_count_out);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve入出庫履歴情報（入庫情報）　追加件数：' || TO_CHAR( v_ins_count_in);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;
  
EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_peve_reflect;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴テーブル削除処理（全予算単位）
  概要   : peve入出庫履歴テーブルから理由がロケ移動（入庫または出庫）、
           工程移動（入庫または出庫）のデータを削除する。
  名前   : pr_alldel_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
*******************************************************************************/
PROCEDURE pr_alldel_c206d(
      p_ccn            IN  VARCHAR2
    , p_exe_ym         IN  VARCHAR2
  )
IS
  v_del_count               NUMBER(10) := 0;                     -- 削除件数
  v_save_active_proc        CHAR(30);                            -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_alldel_c206d';
  
  -- [peve入出庫履歴]を削除
  DELETE
    FROM c_c206d
   WHERE 
         ccn                              = p_ccn                                 -- 会社コード
     AND TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym                              -- 処理対象年月
     AND reason                          IN ( c_reason_loc_in, c_reason_fnc_in, c_reason_loc_out, c_reason_fnc_out) -- 理由（入庫・出庫）
  ;
  
  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := 'peve入出庫履歴(全予算単位)　削除件数：' || TO_CHAR( v_del_count);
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

    RAISE;

END pr_alldel_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴テーブル削除処理(入庫情報)
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元にpeve入出庫履歴テーブルから
           理由がロケ移動（入庫）、工程移動（入庫）のデータを削除する。
  名前   : pr_indel_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_indel_c206d(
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
  g_active_proc := 'pr_indel_c206d';
  
  -- [peve入出庫履歴]（入庫情報）を削除
  DELETE
    FROM c_c206d
   WHERE ccn                              = p_ccn                                 -- 会社コード
     AND budget_group                    IN ( SELECT xfer_budget_group
                                                FROM c_c206d  c206d_2
                                               WHERE c206d_2.ccn                             = p_ccn                                  -- 会社コード
                                                 AND TO_CHAR( c206d_2.posting_date,'YYYYMM') = p_exe_ym                               -- 処理対象年月
                                                 AND c206d_2.budget_group                    = p_budget_group                         -- 予算単位コード
                                                 AND c206d_2.reason                          IN ( c_reason_loc_out, c_reason_fnc_out) -- 理由
                                              GROUP BY xfer_budget_group
                                            )
     AND TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym                              -- 処理対象年月
     AND reason                          IN ( c_reason_loc_in, c_reason_fnc_in)   -- 理由（入庫）
     AND xfer_ccn                         = p_ccn                                 -- 相手先会社コード
     AND xfer_budget_group                = p_budget_group                        -- 相手先予算単位
  ;
  
  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := 'peve入出庫履歴(入庫情報)　削除件数：' || TO_CHAR( v_del_count);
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

END pr_indel_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴テーブル削除処理(出庫情報)
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元にpeve入出庫履歴テーブルから
           理由がロケ移動（出庫）、工程移動（出庫）のデータを削除する。
  名前   : pr_outdel_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_outdel_c206d(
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
  g_active_proc := 'pr_outdel_c206d';
  
  -- [peve入出庫履歴]（出庫情報）を削除
   DELETE
    FROM c_c206d
   WHERE ccn                              = p_ccn                                 -- 会社コード
     AND budget_group                     = p_budget_group                        -- 予算単位コード
     AND TO_CHAR( posting_date, 'YYYYMM') = p_exe_ym                              -- 処理対象年月
     AND reason                          IN ( c_reason_loc_out, c_reason_fnc_out) -- 理由（出庫）
  ;
  
  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := 'peve入出庫履歴(出庫情報)　削除件数：' || TO_CHAR( v_del_count);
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

END pr_outdel_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 出庫指示情報テーブル削除処理
  概要   : パラメタの会社コード、処理対象年月、予算単位コードを元に
           出庫指示情報テーブルのデータを削除する。
  名前   : pr_del_e226d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_exe_ym       : IN  処理対象年月
    p_budget_group : IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_del_e226d(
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
  g_active_proc := 'pr_del_e226d';
  
  -- [出庫指示情報]を削除
  DELETE
    FROM c_e226d
   WHERE ccn                           = p_ccn                  -- 会社コード
     AND TO_CHAR( ship_date, 'YYYYMM') = p_exe_ym               -- 処理対象年月
     AND budget_group_from             = p_budget_group         -- 振替元予算単位コード
  ;
  
  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '出庫指示情報　削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN

    --  [出庫指示情報]削除エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0231, c_message_E0231);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_del_e226d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴追加処理
  概要   : [peve入出庫履歴] を１レコード追加する。
  名前   : pr_add_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c206d    :  IN  [peve入出庫履歴] レコード
*******************************************************************************/
PROCEDURE pr_add_c206d(
  p_c206d     IN  c_c206d%ROWTYPE
  )
IS

  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_c206d';
  
  -- [peve入出庫履歴] に１レコード追加
  INSERT INTO c_c206d
    ( ccn                            -- 会社コード
    , mas_loc                        -- マスタLOC
    , rec_iss_no                     -- 入出庫履歴No
    , move_tkt_num                   -- 移動チケット番号
    , item                           -- 品番
    , revision                       -- 版数
    , location                       -- ロケーション
    , bin                            -- 棚
    , budget_group                   -- 予算単位
    , posting_date                   -- 入出庫日付
    , reason                         -- 理由
    , in_out_code                    -- 入出庫コード
    , stock_um                       -- 在庫単位
    , stock_qty                      -- 入出庫数
    , buy_um                         -- 購買単位
    , buy_qty                        -- 購買単位入出庫数
    , operator                       -- 入出庫担当
    , xfer_ccn                       -- 相手先会社コード
    , xfer_mas_loc                   -- 相手先マスタLOC
    , xfer_location                  -- 相手先ロケーション
    , xfer_bin                       -- 相手先棚
    , xfer_budget_group              -- 相手先予算単位
    , vendor                         -- 仕入先
    , pur_loc                        -- 購買ロケーション
    , peve_order_num                 -- 伝票番号
    , issue_report_flg               -- 出庫明細書対象フラグ
    , note                           -- 備考
    , project_cd                     -- プロジェクトコード
    , xfer_project_cd                -- 相手先プロジェクトコード
    , user_alpha1                    -- ユーザ英字１
    , user_alpha2                    -- ユーザ英字２
    , user_alpha3                    -- ユーザ英字３
    , user_num1                      -- ユーザ数字１
    , user_num2                      -- ユーザ数字２
    , user_num3                      -- ユーザ数字３
    , user_date                      -- ユーザ日付
    , user_time                      -- ユーザ時間
    , lock_date                      -- タイムスタンプ日付
    , lock_time                      -- タイムスタンプ時刻
    , insert_dtm                     -- データ登録日時
    , insert_program                 -- データ登録元プログラム
    , insert_id                      -- データ登録元リソース
    , update_dtm                     -- データ更新日時
    , update_program                 -- データ更新元プログラム
    , update_id                      -- データ更新元リソース
    )
  VALUES
    ( p_c206d.ccn                    -- 会社コード
    , p_c206d.mas_loc                -- マスタLOC
    , p_c206d.rec_iss_no             -- 入出庫履歴No
    , p_c206d.move_tkt_num           -- 移動チケット番号
    , p_c206d.item                   -- 品番
    , p_c206d.revision               -- 版数
    , p_c206d.location               -- ロケーション
    , p_c206d.bin                    -- 棚
    , p_c206d.budget_group           -- 予算単位
    , p_c206d.posting_date           -- 入出庫日付
    , p_c206d.reason                 -- 理由
    , p_c206d.in_out_code            -- 入出庫コード
    , p_c206d.stock_um               -- 在庫単位
    , p_c206d.stock_qty              -- 入出庫数
    , p_c206d.buy_um                 -- 購買単位
    , p_c206d.buy_qty                -- 購買単位入出庫数
    , p_c206d.operator               -- 入出庫担当
    , p_c206d.xfer_ccn               -- 相手先会社コード
    , p_c206d.xfer_mas_loc           -- 相手先マスタLOC
    , p_c206d.xfer_location          -- 相手先ロケーション
    , p_c206d.xfer_bin               -- 相手先棚
    , p_c206d.xfer_budget_group      -- 相手先予算単位
    , p_c206d.vendor                 -- 仕入先
    , p_c206d.pur_loc                -- 購買ロケーション
    , p_c206d.peve_order_num         -- 伝票番号
    , p_c206d.issue_report_flg       -- 出庫明細書対象フラグ
    , p_c206d.note                   -- 備考
    , p_c206d.project_cd             -- プロジェクトコード
    , p_c206d.xfer_project_cd        -- 相手先プロジェクトコード
    , p_c206d.user_alpha1            -- ユーザ英字１
    , p_c206d.user_alpha2            -- ユーザ英字２
    , p_c206d.user_alpha3            -- ユーザ英字３
    , p_c206d.user_num1              -- ユーザ数字１
    , p_c206d.user_num2              -- ユーザ数字２
    , p_c206d.user_num3              -- ユーザ数字３
    , p_c206d.user_date              -- ユーザ日付
    , p_c206d.user_time              -- ユーザ時間
    , p_c206d.lock_date              -- タイムスタンプ日付
    , p_c206d.lock_time              -- タイムスタンプ時刻
    , p_c206d.insert_dtm             -- データ登録日時
    , p_c206d.insert_program         -- データ登録元プログラム
    , p_c206d.insert_id              -- データ登録元リソース
    , p_c206d.update_dtm             -- データ更新日時
    , p_c206d.update_program         -- データ更新元プログラム
    , p_c206d.update_id              -- データ更新元リソース
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN

    --  [peve入出庫履歴]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0188, c_message_E0188);
    g_buffer := '会社コード：' || p_c206d.ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_c206d.mas_loc;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '入出庫履歴No：' || p_c206d.rec_iss_no;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '移動チケット番号：' || p_c206d.move_tkt_num;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    RAISE;

END pr_add_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 出庫指示情報テーブル追加処理
  概要   : [作業日報出庫指示情報]の対象データを[出庫指示情報] を追加する。
  名前   : pr_add_e226d
--------------------------------------------------------------------------------
  パラメタ一覧
     p_ccn            IN  会社コード
     p_exe_ym         IN  処理対象年月
     p_budget_group   IN  予算単位コード
*******************************************************************************/
PROCEDURE pr_add_e226d(
    p_ccn            IN  VARCHAR2
  , p_exe_ym         IN  VARCHAR2
  , p_budget_group   IN  VARCHAR2
  )
IS
  v_ins_count           NUMBER(10) := 0;    -- 追加件数
  v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e226d';
  
  -- [作業日報出庫指示情報]の対象データを[出庫指示情報] に追加する。
  INSERT INTO c_e226d
    ( ccn                                                           -- 会社コード
    , ship_date                                                     -- 出庫日
    , budget_group_from                                             -- 出庫元予算単位コード
    , rtg_line_from                                                 -- 出庫元ラインコード
    , operation_from                                                -- 出庫元工程コード
    , item                                                          -- 品目番号
    , revision                                                      -- 版数
    , type_                                                         -- 品種タイプ
    , car                                                           -- 車種
    , budget_group_to                                               -- 出庫先予算単位コード
    , qty                                                           -- 送り数
    , zone_from                                                     -- 出庫元ゾーンコード
    , hpl                                                           -- 電池区分コード
    , user_alpha1                                                   -- ユーザ英字１
    , user_alpha2                                                   -- ユーザ英字２
    , user_alpha3                                                   -- ユーザ英字３
    , user_num1                                                     -- ユーザ数字１
    , user_num2                                                     -- ユーザ数字２
    , user_num3                                                     -- ユーザ数字３
    , user_date                                                     -- ユーザ日付
    , user_time                                                     -- ユーザ時間
    , lock_date                                                     -- タイムスタンプ日付
    , lock_time                                                     -- タイムスタンプ時刻
    , insert_dtm                                                    -- データ登録日時
    , insert_program                                                -- データ登録元プログラム
    , insert_id                                                     -- データ登録元リソース
    , update_dtm                                                    -- データ更新日時
    , update_program                                                -- データ更新元プログラム
    , update_id                                                     -- データ更新元リソース
    )
  SELECT DISTINCT
      u236d.ccn                                                     -- 会社コード
    , u236d.ship_date                                               -- 出庫日
    , u236d.budget_group_from                                       -- 出庫元予算単位コード
    , CASE WHEN u236d.rtg_line_from = c_glovia_null_string          -- 出庫元ラインコード
        THEN  u236d.machine_num                                     -- (ラインコード未設定時は、出庫元号機番号を入れる）
        ELSE  u236d.rtg_line_from
      END
    , u236d.operation_from                                          -- 出庫元工程コード
    --, u236d.item
    --, u236d.revision
    --, CASE WHEN u217d_data.restraint IS NOT NULL OR u236d.operation_from = c_fnc_normal_cchg
    --    THEN NVL(itm.item, c_glovia_null_string)
    --    ELSE u236d.item
    --  END AS item                                                   -- 品目番号
    --, CASE WHEN u217d_data.restraint IS NOT NULL OR u236d.operation_from = c_fnc_normal_cchg
    --    THEN NVL(itm.revision, c_glovia_null_string)
    --    ELSE u236d.revision
    --  END AS revision                                               -- 版数
    , CASE WHEN u236d.car = e107d.car
        THEN NVL(itm.item, c_glovia_null_string)
        ELSE 
          CASE WHEN u236d.operation_from = c_fnc_normal_cchg
            THEN NVL(itm.item, c_glovia_null_string)
            ELSE u236d.item
          END
      END AS item                                                   -- 品目番号
    , CASE WHEN u236d.car = e107d.car
        THEN NVL(itm.revision, c_glovia_null_string)
        ELSE 
          CASE WHEN u236d.operation_from = c_fnc_normal_cchg
            THEN NVL(itm.revision, c_glovia_null_string)
            ELSE u236d.revision
          END
      END AS revision                                               -- 版数
    , u236d.type_                                                   -- 品種タイプ
    , u236d.car                                                     -- 車種
    , u236d.budget_group_to                                         -- 出庫先予算単位コード
    --, u236d.qty
    --, CASE WHEN u217d_data.restraint IS NULL
    --    THEN u236d.qty
    --    ELSE u217d_data.restraint * u236d.qty
    --  END
    , CASE WHEN u236d.car = e107d.car
        THEN NVL(u236d.qty, 0) * NVL(u236d.user_num1, 0)
        ELSE 
          CASE WHEN u236d.operation_from = c_fnc_normal_cchg
            THEN NVL(u236d.qty, 0) * NVL(u236d.user_num1, 0)
            ELSE NVL(u236d.qty, 0)
          END
      END AS qty                                                    -- 送り数
    , u236d.zone_from                                               -- 出庫元ゾーンコード
    , u236d.hpl                                                     -- 電池区分コード
    /* 2014-12-12  FW)YONEYAMA  update-start  V1.002 */
    --, c_glovia_null_string
    , u236d.user_alpha1                                             -- ユーザ英字１
    /* 2014-12-12  FW)YONEYAMA  update-end    V1.002 */
    , c_glovia_null_string                                          -- ユーザ英字２
    , c_glovia_null_string                                          -- ユーザ英字３
    /* 2014-12-12  FW)YONEYAMA  update-start  V1.002 */
    --, c_glovia_default_number
    , CASE WHEN u236d.car = e107d.car
        THEN c_glovia_default_number
        ELSE NVL(u236d.user_num1, 0)
      END                                                           -- ユーザ数字１
    /* 2014-12-12  FW)YONEYAMA  update-end    V1.002 */
    , c_glovia_default_number                                       -- ユーザ数字２
    , c_glovia_default_number                                       -- ユーザ数字３
    , NULL                                                          -- ユーザ日付
    , c_glovia_null_string                                          -- ユーザ時間
    , TRUNC( SYSDATE)                                               -- タイムスタンプ日付
    , TO_CHAR( SYSDATE , 'HH24MISS')                                -- タイムスタンプ時刻
    , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                   -- データ登録日時
    , c_program_name                                                -- データ登録元プログラム
    , c_resource_id                                                 -- データ登録元リソース
    , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                   -- データ更新日時
    , c_program_name                                                -- データ更新元プログラム
    , c_resource_id                                                 -- データ更新元リソース
  FROM
    zv_c_u236d  u236d
    LEFT OUTER JOIN
      c_a120d r01          -- <区分明細マスタ>
      ON 
            r01.ccn            = u236d.ccn
        AND r01.div_no         = c_type_div_no1    -- 区分名：品種記号
        AND r01.div_dtl_no     = u236d.type_
    LEFT OUTER JOIN
    (
      SELECT
          itm.item
        , itm.revision
        , itm.type_
      FROM item  itm            --<品目カタログ>
        INNER JOIN
          c_a105d  a105d        -- <外付品目マスタ>
          ON
                a105d.ccn      = p_ccn           -- 会社コード
            AND a105d.item     = itm.item        -- 品目
            AND a105d.revision = itm.revision    -- 版数
            AND SUBSTR( a105d.user_alpha1 , 1, 4) = ( SELECT code_key2
                                                       FROM c_x107d
                                                      WHERE ccn           = a105d.ccn
                                                        AND mas_loc       = c_mas_loc_all
                                                        AND code_key1     = c_codekey1_zone_b
                                                    ) -- Ｂゾーンの品目
     ) itm
     ON
           itm.type_            = r01.free_alpha1    -- 消費用の品種記号からモジュール品番を取得
       AND u236d.zone_from      = g_zone_c
       AND u236d.operation_from IN ( c_fnc_normal_cchg, c_fnc_normal_tmp)
     --LEFT OUTER JOIN
     --(
     --  SELECT
     --      u217d.ccn
     --    , u217d.budget_group
     --    , u217d.prod_date
     --    , u217d.car
     --    , u217d.restraint
     --  FROM  
     --    (
     --              SELECT ccn, budget_group, prod_date, car01 AS car, restraint01 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car02 AS car, restraint02 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car03 AS car, restraint03 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car04 AS car, restraint04 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car05 AS car, restraint05 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car06 AS car, restraint06 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car07 AS car, restraint07 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car08 AS car, restraint08 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car09 AS car, restraint09 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car10 AS car, restraint10 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car11 AS car, restraint11 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car12 AS car, restraint12 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car13 AS car, restraint13 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car14 AS car, restraint14 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car15 AS car, restraint15 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car16 AS car, restraint16 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car17 AS car, restraint17 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car18 AS car, restraint18 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car19 AS car, restraint19 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car20 AS car, restraint20 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car21 AS car, restraint21 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car22 AS car, restraint22 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car23 AS car, restraint23 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car24 AS car, restraint24 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --       UNION  SELECT ccn, budget_group, prod_date, car25 AS car, restraint25 AS restraint FROM zv_c_u217d WHERE zv_c_u217d.ccn = p_ccn AND zv_c_u217d.budget_group = p_budget_group AND TO_CHAR( zv_c_u217d.prod_date, 'YYYYMM' ) = p_exe_ym
     --    ) u217d
     --    INNER JOIN
     --      c_e107d  e107d    -- <仮拘束車種マスタ>
     --      ON 
     --            e107d.car       = u217d.car              -- 車種
     --        AND e107d.bind_qty  = u217d.restraint        -- 拘束数
     --        AND e107d.bind_kind = c_bind_kind_no1        -- 拘束種別
     --) u217d_data
     --ON
     --      u217d_data.ccn          = u236d.ccn
     --  AND u217d_data.budget_group = u236d.budget_group_from
     --  AND u217d_data.prod_date    = u236d.ship_date
     --  AND u217d_data.car          = u236d.car
     --  AND u236d.zone_from         = g_zone_c
     --  AND u236d.operation_from    = c_fnc_normal_tmp
     LEFT OUTER JOIN
       item_ccn  itm_ccn    -- <品目マスタ>
       ON
             itm_ccn.ccn      = u236d.ccn
         AND itm_ccn.item     = CASE WHEN itm.item IS NULL
                                  THEN u236d.item
                                  ELSE itm.item
                                END
         AND itm_ccn.revision = CASE WHEN itm.item IS NULL
                                  THEN u236d.revision
                                  ELSE itm.revision
                                END
     LEFT OUTER JOIN
     ( SELECT
            ccn
          , car
          , user_num1
          , bind_kind
        FROM
          c_e107d        -- <仮拘束車種マスタ>
        GROUP BY
            ccn
          , car
          , user_num1
          , bind_kind
     ) e107d
       ON 
             e107d.ccn             = u236d.ccn
         AND e107d.car             = u236d.car                -- 車種
         AND e107d.user_num1       = u236d.user_num1          -- 拘束数
         /* 2015-02-18  FW)YONEYAMA  update-start  V1.004 */
         --AND e107d.bind_kind       = c_bind_kind_no1
         AND e107d.bind_kind      IN ( c_bind_kind_no1, c_bind_kind_no2 )         -- 拘束区分
         /* 2015-02-18  FW)YONEYAMA  update-end    V1.004 */
         --AND e107d.budget_group_to = u236d.budget_group_from  -- 部材返却先予算単位
         AND u236d.zone_from       = g_zone_c
         AND u236d.operation_from  = c_fnc_normal_tmp
  WHERE
        u236d.ccn = p_ccn
    AND TO_CHAR( u236d.ship_date, 'YYYYMM') = p_exe_ym 
    AND u236d.budget_group_from = p_budget_group 
  ;
  
  -- 処理結果ログ出力
  v_ins_count := SQL%ROWCOUNT;
  g_buffer := '出庫指示情報　追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
EXCEPTION

  WHEN OTHERS THEN
  
    --  [出庫指示情報]追加エラー
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_E0197, c_message_E0197);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '処理対象年月：' || p_exe_ym;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位コード：' || p_budget_group;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    RAISE;

END pr_add_e226d;

END C_E0331Q;
/
