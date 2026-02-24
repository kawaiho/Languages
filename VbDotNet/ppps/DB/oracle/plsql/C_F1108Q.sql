CREATE OR REPLACE PACKAGE GLOVIA.C_F1108Q AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : 経費振替仕訳バッチ
    概要   :
    名前   : C_F1108Q
    履歴   :
      2014-02-13  FW)AKISADA  新規作成  V1.000
      2014-04-10  FW)AKISADA  変更      V1.001
            IT_F11-012対応 伝票備考に品番を追加
      2014-06-09  FW)AKISADA  変更      V1.002
            ME-009対応 建設仮勘定・仮払金は会計部門を経理部固定とする
      2014-09-14  FW)AKISADA  変更      V1.003
            ME-011対応 保全パッケージ品対応
      2015-04-01  FW)AKISADA  変更      V1.004
            二次ステップ・一次改修対応
      2017-11-09  CR)TATAMI   変更      V1.005
            修繕費の突発対応
            ログ出力を追加
  *******************************************************************************/

  -- 経費振替仕訳処理
  FUNCTION fn_f1108q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_date         IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc           CHAR(30);

END C_F1108Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1108Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name                CONSTANT VARCHAR2(8)      := 'C_F1108Q';
  c_resource_id                 CONSTANT VARCHAR2(3)      := 'BAT';
  c_log_ext                     CONSTANT VARCHAR2(4)      := '.log';
  c_messageid_start             CONSTANT VARCHAR2(5)      := 'X001I';                                                             -- 処理開始
  c_messageid_normal_end        CONSTANT VARCHAR2(5)      := 'X002I';                                                             -- 正常終了
  c_messageid_abort_end         CONSTANT VARCHAR2(5)      := 'X009E';                                                             -- 異常終了
  c_messageid_syserr            CONSTANT VARCHAR2(5)      := 'X999E';                                                             -- システムエラー
  c_messageid_freemsg           CONSTANT VARCHAR2(5)      := 'X000I';                                                             -- フリーメッセージ用
  -- 入出庫履歴更新エラー
  c_messageid_E0202             CONSTANT VARCHAR2(5)      := 'E0202';
  c_message_E0202               CONSTANT VARCHAR2(100)    := 'peve入出庫履歴[C_C205D]の更新でエラーが発生しました。';
  -- 汎用マスタエラー
  c_messageid_E0225             CONSTANT VARCHAR2(5)      := 'E0225';
  c_message_E0225               CONSTANT VARCHAR2(100)    := '汎用マスタ[C_X107D]が登録されていません。';
  -- 定数
  c_glovia_null_string          CONSTANT VARCHAR2(1)      := ' ';                                                                 -- 空値
  -- 終了値
  c_ret_code_ok                 CONSTANT NUMBER(3)        := 0;                                                                   -- 正常終了
  c_ret_code_error              CONSTANT NUMBER(3)        := 100;                                                                 -- 異常終了
  -- 借方・貸方
  c_debit                       CONSTANT VARCHAR2(1)      := '0';                                                                 -- 借方
  c_credit                      CONSTANT VARCHAR2(1)      := '1';                                                                 -- 貸方
  c_product_dep                 CONSTANT VARCHAR2(1)      := '1';                                                                 -- 生産関連部門
  c_tax_sales                   CONSTANT VARCHAR2(1)      := 'A';                                                                 -- 課税売上
  c_tech_dep                    CONSTANT VARCHAR2(1)      := '3';                                                                 -- 技術部門
  -- マスタＬＯＣ
  c_mas_loc_all                 CONSTANT VARCHAR2(3)      := 'ALL';                                                               -- マスタロケーション＝'ALL'
  -- ＡＣ区分
  c_agc_exp_mat                 CONSTANT VARCHAR2(4)      := 'AGC2';                                                              -- ＡＣ区分（間接材料費）
  c_agc_repairs                 CONSTANT VARCHAR2(4)      := 'AGC5';                                                              -- ＡＣ区分（修繕費）
  c_agc_supply                  CONSTANT VARCHAR2(4)      := 'AGC6';                                                              -- ＡＣ区分（消耗品費）
  -- 汎用マスタ検索キー１
  c_x107d_key1                  CONSTANT VARCHAR2(18)     := 'ACCOUNT_IF_PATTERN';                                                -- 汎用マスタ検索キー１
  -- 汎用マスタ検索キー２（課税売上）
  c_x107d_key2_ts_ex_mat_dr     CONSTANT VARCHAR2(3)      := '117';                                                               -- 汎用マスタ検索キー２（借方－課税売上・間接材料費振替）
  c_x107d_key2_ts_ex_mat_cr     CONSTANT VARCHAR2(3)      := '118';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・間接材料費振替）
  c_x107d_key2_ts_res_ge_dr     CONSTANT VARCHAR2(3)      := '119';                                                               -- 汎用マスタ検索キー２（借方－課税売上・研究費（一般）振替）
  c_x107d_key2_ts_res_ge_cr     CONSTANT VARCHAR2(3)      := '120';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・研究費（一般）振替）
  c_x107d_key2_ts_res_pr_dr     CONSTANT VARCHAR2(3)      := '149';                                                               -- 汎用マスタ検索キー２（借方－課税売上・研究費（生産）振替）
  c_x107d_key2_ts_res_pr_cr     CONSTANT VARCHAR2(3)      := '150';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・研究費（生産）振替）
  c_x107d_key2_ts_sup_dr        CONSTANT VARCHAR2(3)      := '121';                                                               -- 汎用マスタ検索キー２（借方－課税売上・消耗品費振替）
  c_x107d_key2_ts_sup_cr        CONSTANT VARCHAR2(3)      := '122';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・消耗品費振替）
  c_x107d_key2_ts_sup_ge_dr     CONSTANT VARCHAR2(3)      := '123';                                                               -- 汎用マスタ検索キー２（借方－課税売上・消耗品費（一般）振替）
  c_x107d_key2_ts_sup_ge_cr     CONSTANT VARCHAR2(3)      := '124';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・消耗品費（一般）振替）
  c_x107d_key2_ts_sup_pr_dr     CONSTANT VARCHAR2(3)      := '125';                                                               -- 汎用マスタ検索キー２（借方－課税売上・消耗品費（生産）振替）
  c_x107d_key2_ts_sup_pr_cr     CONSTANT VARCHAR2(3)      := '126';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・消耗品費（生産）振替）
  c_x107d_key2_ts_rep_ge_dr     CONSTANT VARCHAR2(3)      := '127';                                                               -- 汎用マスタ検索キー２（借方－課税売上・修繕費（一般）振替）
  c_x107d_key2_ts_rep_ge_cr     CONSTANT VARCHAR2(3)      := '128';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・修繕費（一般）振替）
  c_x107d_key2_ts_rep_pr_dr     CONSTANT VARCHAR2(3)      := '129';                                                               -- 汎用マスタ検索キー２（借方－課税売上・修繕費（生産）振替）
  c_x107d_key2_ts_rep_pr_cr     CONSTANT VARCHAR2(3)      := '130';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・修繕費（生産）振替）
  c_x107d_key2_ts_etc_dr        CONSTANT VARCHAR2(3)      := '131';                                                               -- 汎用マスタ検索キー２（借方－課税売上・仮払金振替）
  c_x107d_key2_ts_etc_cr        CONSTANT VARCHAR2(3)      := '132';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・仮払金振替）
  c_x107d_key2_ts_rep_ge_dr_reg CONSTANT VARCHAR2(3)      := '157';                                                               -- 汎用マスタ検索キー２（借方－課税売上・修繕費・定期（一般）振替）
  c_x107d_key2_ts_rep_ge_cr_reg CONSTANT VARCHAR2(3)      := '158';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・修繕費　　　（一般）振替）
  c_x107d_key2_ts_rep_pr_dr_reg CONSTANT VARCHAR2(3)      := '159';                                                               -- 汎用マスタ検索キー２（借方－課税売上・修繕費・定期（生産）振替）
  c_x107d_key2_ts_rep_pr_cr_reg CONSTANT VARCHAR2(3)      := '160';                                                               -- 汎用マスタ検索キー２（貸方－課税売上・修繕費　　　（生産）振替）
  -- 汎用マスタ検索キー２（共通）
  c_x107d_key2_co_ex_mat_dr     CONSTANT VARCHAR2(3)      := '133';                                                               -- 汎用マスタ検索キー２（借方－共通・間接材料費振替）
  c_x107d_key2_co_ex_mat_cr     CONSTANT VARCHAR2(3)      := '134';                                                               -- 汎用マスタ検索キー２（貸方－共通・間接材料費振替）
  c_x107d_key2_co_res_ge_dr     CONSTANT VARCHAR2(3)      := '135';                                                               -- 汎用マスタ検索キー２（借方－共通・研究費（一般）振替）
  c_x107d_key2_co_res_ge_cr     CONSTANT VARCHAR2(3)      := '136';                                                               -- 汎用マスタ検索キー２（貸方－共通・研究費（一般）振替）
  c_x107d_key2_co_res_pr_dr     CONSTANT VARCHAR2(3)      := '151';                                                               -- 汎用マスタ検索キー２（借方－共通・研究費（生産）振替）
  c_x107d_key2_co_res_pr_cr     CONSTANT VARCHAR2(3)      := '152';                                                               -- 汎用マスタ検索キー２（貸方－共通・研究費（生産）振替）
  c_x107d_key2_co_sup_dr        CONSTANT VARCHAR2(3)      := '137';                                                               -- 汎用マスタ検索キー２（借方－共通・消耗品費振替）
  c_x107d_key2_co_sup_cr        CONSTANT VARCHAR2(3)      := '138';                                                               -- 汎用マスタ検索キー２（貸方－共通・消耗品費振替）
  c_x107d_key2_co_sup_ge_dr     CONSTANT VARCHAR2(3)      := '139';                                                               -- 汎用マスタ検索キー２（借方－共通・消耗品費（一般）振替）
  c_x107d_key2_co_sup_ge_cr     CONSTANT VARCHAR2(3)      := '140';                                                               -- 汎用マスタ検索キー２（貸方－共通・消耗品費（一般）振替）
  c_x107d_key2_co_sup_pr_dr     CONSTANT VARCHAR2(3)      := '141';                                                               -- 汎用マスタ検索キー２（借方－共通・消耗品費（生産）振替）
  c_x107d_key2_co_sup_pr_cr     CONSTANT VARCHAR2(3)      := '142';                                                               -- 汎用マスタ検索キー２（貸方－共通・消耗品費（生産）振替）
  c_x107d_key2_co_rep_ge_dr     CONSTANT VARCHAR2(3)      := '143';                                                               -- 汎用マスタ検索キー２（借方－共通・修繕費（一般）振替）
  c_x107d_key2_co_rep_ge_cr     CONSTANT VARCHAR2(3)      := '144';                                                               -- 汎用マスタ検索キー２（貸方－共通・修繕費（一般）振替）
  c_x107d_key2_co_rep_pr_dr     CONSTANT VARCHAR2(3)      := '145';                                                               -- 汎用マスタ検索キー２（借方－共通・修繕費（生産）振替）
  c_x107d_key2_co_rep_pr_cr     CONSTANT VARCHAR2(3)      := '146';                                                               -- 汎用マスタ検索キー２（貸方－共通・修繕費（生産）振替）
  c_x107d_key2_co_etc_dr        CONSTANT VARCHAR2(3)      := '147';                                                               -- 汎用マスタ検索キー２（借方－共通・仮払金振替）
  c_x107d_key2_co_etc_cr        CONSTANT VARCHAR2(3)      := '148';                                                               -- 汎用マスタ検索キー２（貸方－共通・仮払金振替）

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] から経費振替仕訳を検索カーソル
  CURSOR cur_trans_cost(
        x_ccn         VARCHAR2
      , x_proc_date   VARCHAR2
    )
  IS
    SELECT  zrec.ccn                                                                                                              -- 会社コード
          , zrec.mas_loc                                                                                                          -- マスタLOC
          , zrec.rec_iss_no                                                                                                       -- 入出庫履歴No
          , zrec.move_tkt_num                                                                                                     -- 移動チケット番号
          , zrec.budget_group       AS budget_group                                                                               -- 予算単位
          , zrec.xfer_budget_group  AS xfer_budget_group                                                                          -- 相手先予算単位
          , zrec.posting_date                                                                                                     -- 入出庫日
          , zrec.buy_qty                                                                                                          -- 入出庫数
          , CEIL(
                  NVL( c_f1199q.fn_get_cost_costitm(  zrec.ccn, zrec.item, zrec.revision, zrec.posting_date ), 0 )
               *  buy_qty
               *  CASE zrec.in_out_code
                    WHEN  3 THEN  1
                    WHEN  4 THEN  1
                            ELSE -1
                    END
              ) AS buy_amt                                                                                                        -- 入出庫金額
          , zrec.vat_rate                                                                                                         -- 消費税率
          , CASE NVL( x107.ap_project_cd, ' ')
              WHEN ' '  THEN zrec.project_cd
                        ELSE x107.ap_project_cd
              END AS project_cd                                                                                                   -- プロジェクトコード
          , itcn.agc                                                                                                              -- ＡＣ区分
          , zrec.item                                                                                                             -- 品番
          , zrec.revision                                                                                                         -- 版数
          , zrec.app_no                                                                                                           -- 決裁番号
          , itca.description                                                                                                      -- 品名
          , uchg.attribute1   AS dep_type                                                                                         -- 属性1（部門種別）
          , uchg.attribute2   AS tax_control                                                                                      -- 属性2（課税仕入制御）
          , uchg.attribute3   AS tech_dep                                                                                         -- 属性3（技術部門判定）
          , NVL( usgk.segment_code, ' ' ) AS k_segment_code                                                                       -- セグメントコード
          , NVL( usgx.segment_code, ' ' ) AS x_segment_code                                                                       -- セグメントコード
          , zrec.is_reg                                                                                                           -- 定期対象フラグ
    FROM    (
              SELECT  c206.ccn                    AS ccn                                                                          -- 会社コード
                    , c206.mas_loc                AS mas_loc                                                                      -- マスタLOC
                    , c206.rec_iss_no             AS rec_iss_no                                                                   -- 入出庫履歴No
                    , c206.move_tkt_num           AS move_tkt_num                                                                 -- 移動チケット番号
                    , c206.posting_date           AS posting_date                                                                 -- 入出庫日
                    , c206.item                   AS item                                                                         -- 品番
                    , c206.revision               AS revision                                                                     -- 版数
                    , c206.budget_group           AS budget_group                                                                 -- 予算単位
                    , c206.xfer_budget_group      AS xfer_budget_group                                                            -- 相手先予算単位
                    , c206.vendor                 AS vendor                                                                       -- 仕入先
                    , NVL( c206.project_cd, ' ' ) AS project_cd                                                                   -- プロジェクトコード
                    , c206.in_out_code            AS in_out_code                                                                  -- 入出庫コード
                    , CASE
                        WHEN  c206.stock_um = c206.buy_um  THEN c206.stock_qty
                        ELSE  ROUND(
                                (
                                    c206.stock_qty
                                  * NVL(
                                      NVL(
                                        (
                                          SELECT  um_itm_scalar AS um_scalar
                                          FROM    um_itm_s                                                                        -- < 品目単位換算マスタ >
                                          WHERE   item       = c206.item
                                              AND revision   = c206.revision
                                              AND um_itm_in  = c206.stock_um
                                              AND um_itm_out = c206.buy_um
                                        ),
                                        (
                                          SELECT  um_scalar
                                          FROM    um_gen_s                                                                        -- < 一般単位換算マスタ >
                                          WHERE   um_in      = c206.stock_um
                                              AND um_out     = c206.buy_um
                                        )
                                      ),
                                    0)
                                ),
                                4
                              )
                        END AS buy_qty                                                                                            -- 入出庫数
                    , c_f1199q.fn_get_vatrate( c206.ccn, 'JVAT', c206.posting_date ) AS vat_rate                                  -- 消費税率
                    , SUBSTR( c206.user_alpha3, 1, 10 ) AS app_no                                                                 -- 決裁番号
                    , CASE
                        WHEN  LENGTH( c206.USER_ALPHA1 ) < 4          THEN  'N'
                        WHEN  SUBSTR( c206.USER_ALPHA1, 4, 1 ) = 'Y'  THEN  'Y'
                                                                      ELSE  'N'
                        END AS is_reg                                                                                             -- 定期対象フラグ
              FROM    c_c206d c206                                                                                                -- <peve入出庫履歴>
                INNER JOIN  mas_loc mloc                                                                                          -- <マスタロケーション>
                  ON        c206.ccn                          =   mloc.ccn
                        AND c206.mas_loc                      =   mloc.mas_loc
                        AND SUBSTR( mloc.user_alpha1, 1, 1)   =   'Y'                                                             -- ユーザ領域１(間材)
                INNER JOIN itccnadd itad                                                                                          -- <品目マスタ追加情報>
                  ON        c206.ccn                          =   itad.ccn
                        AND c206.item                         =   itad.item
                        AND c206.revision                     =   itad.revision
                        AND itad.cust_supplied                <>  'Y'                                                             -- 顧客支給品フラグ（顧客支給品でない）
              WHERE   c206.ccn                  =   x_ccn                                                                         -- 会社コード
                  AND TRUNC( c206.posting_date) <=  TO_DATE( x_proc_date, 'YYYYMMDD' )                                            -- 入出庫日≦処理日
                  AND c206.reason NOT IN ( 'G501', 'G602', 'X301' )
                  AND c206.user_alpha1          <>  'Y'                                                                           -- ユーザ英字１（非標準品ではない）
                  AND (
                            c206.user_alpha2 IS NULL
                        OR  c206.user_alpha2 = ' '
                      )                                                                                                           -- ユーザ英字２（会計連携データ抽出日）
           ) zrec
      INNER JOIN        item_ccn itcn                                                                                             -- <品目マスタ>
        ON              zrec.ccn                  =   itcn.ccn
                    AND zrec.item                 =   itcn.item
                    AND zrec.revision             =   itcn.revision
      INNER JOIN        item itca                                                                                                 -- <品目カタログ>
        ON              zrec.item                 =   itca.item
                    AND zrec.revision             =   itca.revision
      LEFT OUTER JOIN   use_mst_charge_01_a uchg                                                                                  -- <賦課部門マスタ>
        ON              zrec.xfer_budget_group    =   uchg.code
      LEFT OUTER JOIN   use_mst_segment_mapping_a usgk                                                                            -- <賦課部門セグメント対応マスタ>
        ON              zrec.budget_group         =   usgk.charge_code
      LEFT OUTER JOIN   use_mst_segment_mapping_a usgx                                                                            -- <賦課部門セグメント対応マスタ>
        ON              zrec.xfer_budget_group    =   usgx.charge_code
      LEFT OUTER JOIN   (
                          SELECT  SUBSTR( code_key2, 1, 5 ) AS project_cd
                                , characters_short1         AS ap_project_cd                                                      -- <会計プロジェクトコード>
                          FROM    c_x107d
                          WHERE   ccn             =   x_ccn
                              AND mas_loc         =   'ALL'
                              AND code_key1       =   'PEVE_PROJECT'
                        ) x107                                                                                                    -- <汎用マスタ>
        ON              zrec.project_cd           =   x107.project_cd
     ORDER BY   zrec.posting_date
              , zrec.mas_loc
              , zrec.rec_iss_no
              , zrec.move_tkt_num
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                  VARCHAR2(1024);                                                                                       -- 作業領域
  g_x107d_ts_ex_mat_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・間接材料費振替）
  g_x107d_ts_ex_mat_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・間接材料費振替）
  g_x107d_ts_res_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・研究費（一般）振替）
  g_x107d_ts_res_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・研究費（一般）振替）
  g_x107d_ts_res_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・研究費（生産）振替）
  g_x107d_ts_res_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・研究費（生産）振替）
  g_x107d_ts_sup_dr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・消耗品費振替）
  g_x107d_ts_sup_cr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・消耗品費振替）
  g_x107d_ts_sup_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・消耗品費（一般）振替）
  g_x107d_ts_sup_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・消耗品費（一般）振替）
  g_x107d_ts_sup_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・消耗品費（生産）振替）
  g_x107d_ts_sup_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・消耗品費（生産）振替）
  g_x107d_ts_rep_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・修繕費（一般）振替）
  g_x107d_ts_rep_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・修繕費（一般）振替）
  g_x107d_ts_rep_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・修繕費（生産）振替）
  g_x107d_ts_rep_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・修繕費（生産）振替）
  g_x107d_ts_etc_dr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・仮払金振替）
  g_x107d_ts_etc_cr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・仮払金振替）
  g_x107d_ts_rep_ge_dr_reg  c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・修繕費・定期（一般）振替）
  g_x107d_ts_rep_ge_cr_reg  c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・修繕費　　　（一般）振替）
  g_x107d_ts_rep_pr_dr_reg  c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－課税売上・修繕費・定期（生産）振替）
  g_x107d_ts_rep_pr_cr_reg  c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－課税売上・修繕費　　　（生産）振替）

  g_x107d_co_ex_mat_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・間接材料費振替）
  g_x107d_co_ex_mat_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・間接材料費振替）
  g_x107d_co_res_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・研究費（一般）振替）
  g_x107d_co_res_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・研究費（一般）振替）
  g_x107d_co_res_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・研究費（生産）振替）
  g_x107d_co_res_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・研究費（生産）振替）
  g_x107d_co_sup_dr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・消耗品費振替）
  g_x107d_co_sup_cr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・消耗品費振替）
  g_x107d_co_sup_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・消耗品費（一般）振替）
  g_x107d_co_sup_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・消耗品費（一般）振替）
  g_x107d_co_sup_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・消耗品費（生産）振替）
  g_x107d_co_sup_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・消耗品費（生産）振替）
  g_x107d_co_rep_ge_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・修繕費（一般）振替）
  g_x107d_co_rep_ge_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・修繕費（一般）振替）
  g_x107d_co_rep_pr_dr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・修繕費（生産）振替）
  g_x107d_co_rep_pr_cr      c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・修繕費（生産）振替）
  g_x107d_co_etc_dr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（借方－共通・仮払金振替）
  g_x107d_co_etc_cr         c_x107d%ROWTYPE;                                                                                      -- 汎用マスタ（貸方－共通・仮払金振替）

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
        p_ccn         IN  VARCHAR2
      , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
        p_ccn         IN  VARCHAR2
    );

  -- [経費振替仕訳情報]を検索して、[会計連携仕訳情報]に追加
  FUNCTION fn_regist_trans_cost(
        p_ccn         IN  VARCHAR2
      , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- peve入出庫履歴更新
  PROCEDURE pr_upd_c206d(
        p_ccn          IN c_c206d.ccn%TYPE
      , p_mas_loc      IN c_c206d.mas_loc%TYPE
      , p_rec_iss_no   IN c_c206d.rec_iss_no%TYPE
      , p_move_tkt_num IN c_c206d.move_tkt_num%TYPE
      , p_link_datetime IN VARCHAR2
    );
  
  /*******************************************************************************
    タイプ : プロシージャ
    機能   : 経費振替仕訳処理
    概要   : バッチログの出力と主処理の呼出しを行う。
    名前   : fn_f1108q_main
    戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_jobcode          : IN  ジョブコード
      p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
      p_log_directory    : IN  ログディレクトリ
      p_ccn              : IN  会社コード
      p_proc_date        : IN  処理対象日 (YYYYMMDD) デフォルトNULL
  *******************************************************************************/
  FUNCTION fn_f1108q_main(
        p_jobcode           IN  VARCHAR2
      , p_execute_datetime  IN  VARCHAR2
      , p_log_directory     IN  VARCHAR2
      , p_ccn               IN  VARCHAR2
      , p_proc_date         IN  VARCHAR2  DEFAULT NULL
    ) RETURN NUMBER
  IS
    v_log_file_name     VARCHAR2(512);                                                                                            -- ログファイル名
    v_ret_code          NUMBER(3);                                                                                                -- 処理結果コード
    v_proc_date         VARCHAR(8);                                                                                               -- 処理日付
  BEGIN
    -- 実行中プロシージャ名を設定
    g_active_proc := 'fn_f1108q_main';

    -- 開始ログを出力
    v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
    C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL );

    -- peve業務日付ログを出力
    g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
    c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

    -- 入力引数ログを出力
    g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

    -- 処理日付を判定
    IF p_proc_date IS NULL THEN
      v_proc_date := TO_CHAR( SYSDATE, 'YYYYMMDD' );
    ELSE
      v_proc_date := p_proc_date;
    END IF;

    -- 主処理
    v_ret_code := fn_main( p_ccn, v_proc_date );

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
  END fn_f1108q_main;

  /*******************************************************************************
    タイプ : プロシージャ
    機能   : 主処理
    概要   : 処理日以前の未連携の経費振替仕訳計上情報を作成する
    名前   : fn_main
    戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn        : IN  会社コード
      p_proc_date  : IN  処理対象日 (YYYYMMDD)
  *******************************************************************************/
  FUNCTION fn_main(
        p_ccn         IN  VARCHAR2
      , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER
  IS
  
    v_save_active_proc  CHAR(30);                                                                                                 -- 退避実行中プロシージャ名
    v_ret               NUMBER;                                                                                                   -- 戻り値
  
  BEGIN
  
    -- 実行中プロシージャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'fn_main';
  
    -- 処理日をログ出力
    g_buffer := '【処理日】' || p_proc_date;
    c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
    -- マスタ情報を取得する
    pr_get_x107d( p_ccn);
  
    -- [経費振替仕訳情報]を検索して、[会計連携仕訳情報]に追加
    v_ret := fn_regist_trans_cost( p_ccn, p_proc_date );
    IF v_ret = c_ret_code_error THEN
      -- 異常復帰
      RETURN v_ret;
    END IF;
  
    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;
  
    RETURN c_ret_code_ok;
  
  EXCEPTION
    WHEN OTHERS THEN
      RAISE;
  
  END fn_main;
  
  /*******************************************************************************
    タイプ : プロシージャ
    機能   : マスタ情報取得
    概要   : マスタ情報を取得する
    名前   : pr_get_x107d
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn        : IN  会社コード
  *******************************************************************************/
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    )
    IS
      v_save_active_proc    CHAR(30);                                                                                             -- 退避実行中プロシージャ名
      v_code_key2           VARCHAR2(3) := '';                                                                                    -- 汎用マスタ検索キー２
  BEGIN
  
    -- 実行中プロシージャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_get_x107d';
  
    -- 汎用マスタを検索（借方－課税売上・間接材料費振替）
    v_code_key2 := c_x107d_key2_ts_ex_mat_dr;
    SELECT *       INTO g_x107d_ts_ex_mat_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・間接材料費振替）
    v_code_key2 := c_x107d_key2_ts_ex_mat_cr;
    SELECT *       INTO g_x107d_ts_ex_mat_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・研究費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_res_ge_dr;
    SELECT *       INTO g_x107d_ts_res_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・研究費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_res_ge_cr;
    SELECT *       INTO g_x107d_ts_res_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・研究費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_res_pr_dr;
    SELECT *       INTO g_x107d_ts_res_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・研究費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_res_pr_cr;
    SELECT *       INTO g_x107d_ts_res_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・消耗品費振替）
    v_code_key2 := c_x107d_key2_ts_sup_dr;
    SELECT *       INTO g_x107d_ts_sup_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・消耗品費振替）
    v_code_key2 := c_x107d_key2_ts_sup_cr;
    SELECT *       INTO g_x107d_ts_sup_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・消耗品費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_sup_ge_dr;
    SELECT *       INTO g_x107d_ts_sup_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・消耗品費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_sup_ge_cr;
    SELECT *       INTO g_x107d_ts_sup_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・消耗品費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_sup_pr_dr;
    SELECT *       INTO g_x107d_ts_sup_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・消耗品費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_sup_pr_cr;
    SELECT *       INTO g_x107d_ts_sup_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・修繕費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_rep_ge_dr;
    SELECT *       INTO g_x107d_ts_rep_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・修繕費（一般）振替）
    v_code_key2 := c_x107d_key2_ts_rep_ge_cr;
    SELECT *       INTO g_x107d_ts_rep_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・修繕費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_rep_pr_dr;
    SELECT *       INTO g_x107d_ts_rep_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・修繕費（生産）振替）
    v_code_key2 := c_x107d_key2_ts_rep_pr_cr;
    SELECT *       INTO g_x107d_ts_rep_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－課税売上・仮払金振替）
    v_code_key2 := c_x107d_key2_ts_etc_dr;
    SELECT *       INTO g_x107d_ts_etc_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－課税売上・仮払金振替）
    v_code_key2 := c_x107d_key2_ts_etc_cr;
    SELECT *       INTO g_x107d_ts_etc_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタ（借方－課税売上・修繕費・定期（一般）振替）
    v_code_key2 := c_x107d_key2_ts_rep_ge_dr_reg;
    SELECT *       INTO g_x107d_ts_rep_ge_dr_reg
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタ（貸方－課税売上・修繕費　　　（一般）振替）
    v_code_key2 := c_x107d_key2_ts_rep_ge_cr_reg;
    SELECT *       INTO g_x107d_ts_rep_ge_cr_reg
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタ（借方－課税売上・修繕費・定期（生産）振替）
    v_code_key2 := c_x107d_key2_ts_rep_pr_dr_reg;
    SELECT *       INTO g_x107d_ts_rep_pr_dr_reg
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタ（貸方－課税売上・修繕費　　　（生産）振替）
    v_code_key2 := c_x107d_key2_ts_rep_pr_cr_reg;
    SELECT *       INTO g_x107d_ts_rep_pr_cr_reg
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・間接材料費振替）
    v_code_key2 := c_x107d_key2_co_ex_mat_dr;
    SELECT *       INTO g_x107d_co_ex_mat_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・間接材料費振替）
    v_code_key2 := c_x107d_key2_co_ex_mat_cr;
    SELECT *       INTO g_x107d_co_ex_mat_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・研究費（一般）振替）
    v_code_key2 := c_x107d_key2_co_res_ge_dr;
    SELECT *       INTO g_x107d_co_res_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・研究費（一般）振替）
    v_code_key2 := c_x107d_key2_co_res_ge_cr;
    SELECT *       INTO g_x107d_co_res_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・研究費（生産）振替）
    v_code_key2 := c_x107d_key2_co_res_pr_dr;
    SELECT *       INTO g_x107d_co_res_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・研究費（生産）振替）
    v_code_key2 := c_x107d_key2_co_res_pr_cr;
    SELECT *       INTO g_x107d_co_res_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・消耗品費振替）
    v_code_key2 := c_x107d_key2_co_sup_dr;
    SELECT *       INTO g_x107d_co_sup_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・消耗品費振替）
    v_code_key2 := c_x107d_key2_co_sup_cr;
    SELECT *       INTO g_x107d_co_sup_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・消耗品費（一般）振替）
    v_code_key2 := c_x107d_key2_co_sup_ge_dr;
    SELECT *       INTO g_x107d_co_sup_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・消耗品費（一般）振替）
    v_code_key2 := c_x107d_key2_co_sup_ge_cr;
    SELECT *       INTO g_x107d_co_sup_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・消耗品費（生産）振替）
    v_code_key2 := c_x107d_key2_co_sup_pr_dr;
    SELECT *       INTO g_x107d_co_sup_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・消耗品費（生産）振替）
    v_code_key2 := c_x107d_key2_co_sup_pr_cr;
    SELECT *       INTO g_x107d_co_sup_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・修繕費（一般）振替）
    v_code_key2 := c_x107d_key2_co_rep_ge_dr;
    SELECT *       INTO g_x107d_co_rep_ge_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・修繕費（一般）振替）
    v_code_key2 := c_x107d_key2_co_rep_ge_cr;
    SELECT *       INTO g_x107d_co_rep_ge_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・修繕費（生産）振替）
    v_code_key2 := c_x107d_key2_co_rep_pr_dr;
    SELECT *       INTO g_x107d_co_rep_pr_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・修繕費（生産）振替）
    v_code_key2 := c_x107d_key2_co_rep_pr_cr;
    SELECT *       INTO g_x107d_co_rep_pr_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（借方－共通・仮払金振替）
    v_code_key2 := c_x107d_key2_co_etc_dr;
    SELECT *       INTO g_x107d_co_etc_dr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 汎用マスタを検索（貸方－共通・仮払金振替）
    v_code_key2 := c_x107d_key2_co_etc_cr;
    SELECT *       INTO g_x107d_co_etc_cr
      FROM c_x107d
     WHERE ccn       = p_ccn
       AND mas_loc   = c_mas_loc_all
       AND code_key1 = c_x107d_key1
       AND code_key2 = v_code_key2
    ;
  
    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;
  
    RETURN;
  
  EXCEPTION
    WHEN OTHERS THEN
      -- 汎用マスタ検索エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0225, c_message_E0225);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := 'マスタLOC：' || c_mas_loc_all;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := 'コードキー１：' || c_x107d_key1;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := 'コードキー２：' || v_code_key2;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      RAISE;
  
  END pr_get_x107d;
  
  /*******************************************************************************
    タイプ : ファンクション
    機能   : 経費振替仕訳を作成
    概要   : 対象の会社コード、年月で経費振替仕訳を作成する
    名前   : fn_regist_trans_cost
    戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn        : IN  会社コード
      p_proc_date  : IN  処理対象日 (YYYYMMDD)
  *******************************************************************************/
  FUNCTION fn_regist_trans_cost(
        p_ccn         IN  VARCHAR2
      , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER
    IS
      v_save_active_proc    CHAR(30);                                                                                             -- 退避実行中プロシージャ名
      v_w501d               c_w501d%ROWTYPE;                                                                                      -- 会計連携仕訳情報
      v_input_no            NUMBER(8)         := 7200001;                                                                         -- 入力番号(連番)
      v_x107d_dr            c_x107d%ROWTYPE;                                                                                      -- 汎用マスタワーク（借方）
      v_x107d_cr            c_x107d%ROWTYPE;                                                                                      -- 汎用マスタワーク（貸方）
      v_account_type_dr     CHAR(1);                                                                                              -- 貸借区分（借方）
      v_account_type_cr     CHAR(1);                                                                                              -- 貸借区分（貸方）
      v_buy_amt             NUMBER(18,3);                                                                                         -- 金額
      v_vat_amt             NUMBER(18,3);                                                                                         -- 消費税
      v_ref_vat_amt         NUMBER(18,3);                                                                                         -- 参考消費税
      v_sel_count           NUMBER(10)        := 0;                                                                               -- 検索件数
      v_ins_count           NUMBER(10)        := 0;                                                                               -- 追加件数
      v_upd_count           NUMBER(10)        := 0;                                                                               -- 更新件数
      v_link_datetime       VARCHAR(12);                                                                                          -- 連携年月日時分
      v_cr_date             DATE;                                                                                                 -- 作成日
      v_description         VARCHAR2(500);                                                                                        -- 品名
      v_temp_pay_flag       BOOLEAN;                                                                                              -- 仮払フラグ
  BEGIN
  
    -- 実行中プロシージャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'fn_regist_trans_cost';
  
    -- 連携年月日時分
    v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');
  
    -- 作成日
    v_cr_date := sysdate;
  
    -- 経費振替仕訳を検索する
    FOR rec IN cur_trans_cost (
        p_ccn
      , p_proc_date
      )
    LOOP
  
      -- 検索件数
      v_sel_count := v_sel_count + 1;
  
      -- 仮払フラグ
      v_temp_pay_flag := FALSE;
  
      -- 勘定科目の判定
      IF rec.agc = c_agc_exp_mat THEN                                           -- 間接材料費
        IF rec.dep_type = c_product_dep THEN                                    ---- 部門種別＝生産部門
          IF rec.tech_dep = c_tech_dep THEN                                     ------ 技術部門である
            IF rec.tax_control = c_tax_sales THEN                               -------- 課税売上
              v_x107d_dr := g_x107d_ts_res_pr_dr;                               ---------- 借方－課税売上・研究費（生産）振替
              v_x107d_cr := g_x107d_ts_res_pr_cr;                               ---------- 貸方－課税売上・研究費（生産）振替
              g_buffer := '[間接材料費 - 生産部門 - 技術部門 - 課税売上]';
            ELSE                                                                -------- 共通
              v_x107d_dr := g_x107d_co_res_pr_dr;                               ---------- 借方－共通・研究費（生産）振替
              v_x107d_cr := g_x107d_co_res_pr_cr;                               ---------- 貸方－共通・研究費（生産）振替
              g_buffer := '[間接材料費 - 生産部門 - 技術部門 - 共通]';
            END IF;
          ELSE                                                                  ------ 技術部門でない
            IF rec.tax_control = c_tax_sales THEN                               -------- 課税売上
              v_x107d_dr := g_x107d_ts_ex_mat_dr;                               ---------- 借方－課税売上・間接材料費振替
              v_x107d_cr := g_x107d_ts_ex_mat_cr;                               ---------- 貸方－課税売上・間接材料費振替
              g_buffer := '[間接材料費 - 生産部門 - 技術部門でない - 課税売上]';
            ELSE                                                                -------- 共通
              v_x107d_dr := g_x107d_co_ex_mat_dr;                               ---------- 借方－共通・間接材料費振替
              v_x107d_cr := g_x107d_co_ex_mat_cr;                               ---------- 貸方－共通・間接材料費振替
              g_buffer := '[間接材料費 - 生産部門 - 技術部門でない - 共通]';
            END IF;
          END IF;
        ELSE                                                                    ---- 部門種別＝管理・販売・開発部門
          IF rec.tech_dep = c_tech_dep THEN                                     ------ 技術部門である
            IF rec.tax_control = c_tax_sales THEN                               -------- 課税売上
              v_x107d_dr := g_x107d_ts_res_ge_dr;                               ---------- 借方－課税売上・研究費（一般）振替
              v_x107d_cr := g_x107d_ts_res_ge_cr;                               ---------- 貸方－課税売上・研究費（一般）振替
              g_buffer := '[研究費（一般）振替 - 管理・販売・開発部門 - 技術部門 - 課税売上]';
            ELSE                                                                -------- 共通
              v_x107d_dr := g_x107d_co_res_ge_dr;                               ---------- 借方－共通・研究費（一般）振替
              v_x107d_cr := g_x107d_co_res_ge_cr;                               ---------- 貸方－共通・研究費（一般）振替
              g_buffer := '[研究費（一般）振替 - 管理・販売・開発部門 - 技術部門 - 共通]';
            END IF;
          ELSE                                                                  ------ 技術部門でない
            IF rec.tax_control = c_tax_sales THEN                               -------- 課税売上
              v_x107d_dr := g_x107d_ts_sup_dr;                                  ---------- 借方－課税売上・消耗品費振替
              v_x107d_cr := g_x107d_ts_sup_cr;                                  ---------- 貸方－課税売上・消耗品費振替
              g_buffer := '[消耗品費振替 - 管理・販売・開発部門 - 技術部門でない - 課税売上]';
            ELSE                                                                -------- 共通
              v_x107d_dr := g_x107d_co_sup_dr;                                  ---------- 借方－共通・消耗品費振替
              v_x107d_cr := g_x107d_co_sup_cr;                                  ---------- 貸方－共通・消耗品費振替
              g_buffer := '[消耗品費振替 - 管理・販売・開発部門 - 技術部門でない - 共通]';
            END IF;
          END IF;
        END IF;
  
      ELSIF rec.agc = c_agc_repairs THEN                                        -- 修繕費
  
        IF rec.tax_control = c_tax_sales THEN                                   ---- 課税売上
          IF rec.dep_type = c_product_dep THEN                                  ------ 部門種別＝生産部門
            IF rec.is_reg = 'Y' THEN                                            -------- 定期
              v_x107d_dr := g_x107d_ts_rep_pr_dr_reg;                           ---------- 借方－課税売上・修繕費・定期（生産）振替
              v_x107d_cr := g_x107d_ts_rep_pr_cr_reg;                           ---------- 貸方－課税売上・修繕費　　　（生産）振替
              g_buffer := '[修繕費（生産）振替 - 課税売上 - 生産部門 - 定期]';
            ELSE                                                                -------- 突発
              v_x107d_dr := g_x107d_ts_rep_pr_dr;                               ---------- 借方－課税売上・修繕費（生産）振替
              v_x107d_cr := g_x107d_ts_rep_pr_cr;                               ---------- 貸方－課税売上・修繕費（生産）振替
              g_buffer := '[修繕費（生産）振替 - 課税売上 - 生産部門 - 突発]';
            END IF;
          ELSE                                                                  ------ 部門種別＝管理・販売・開発部門
            IF rec.is_reg = 'Y' THEN                                            -------- 定期
              v_x107d_dr := g_x107d_ts_rep_ge_dr_reg;                           ---------- 借方－課税売上・修繕費・定期（一般）振替
              v_x107d_cr := g_x107d_ts_rep_ge_cr_reg;                           ---------- 貸方－課税売上・修繕費　　　（一般）振替
              g_buffer := '[修繕費（一般）振替 - 課税売上 - 管理・販売・開発部門 - 定期]';
            ELSE                                                                -------- 突発
              v_x107d_dr := g_x107d_ts_rep_ge_dr;                               ---------- 借方－課税売上・修繕費（一般）振替
              v_x107d_cr := g_x107d_ts_rep_ge_cr;                               ---------- 貸方－課税売上・修繕費（一般）振替
              g_buffer := '[修繕費（一般）振替 - 課税売上 - 管理・販売・開発部門 - 突発]';
            END IF;
          END IF;
        ELSE                                                                    ---- 共通
          IF rec.dep_type = c_product_dep THEN                                  ------ 部門種別＝生産部門
            v_x107d_dr := g_x107d_co_rep_pr_dr;                                 -------- 借方－共通・修繕費（生産）振替
            v_x107d_cr := g_x107d_co_rep_pr_cr;                                 -------- 貸方－共通・修繕費（生産）振替
            g_buffer := '[修繕費（生産）振替 - 共通 - 生産部門]';
          ELSE                                                                  ------ 部門種別＝管理・販売・開発部門
            v_x107d_dr := g_x107d_co_rep_ge_dr;                                 -------- 借方－共通・修繕費（一般）振替
            v_x107d_cr := g_x107d_co_rep_ge_cr;                                 -------- 貸方－共通・修繕費（一般）振替
            g_buffer := '[修繕費（一般）振替 - 共通 - 管理・販売・開発部門]';
          END IF;
        END IF;
  
      ELSIF rec.agc = c_agc_supply THEN                                         -- 消耗品費
  
        IF rec.dep_type = c_product_dep THEN                                    ---- 部門種別＝生産部門
          IF rec.tax_control = c_tax_sales THEN                                 ------ 課税売上
            v_x107d_dr := g_x107d_ts_sup_pr_dr;                                 -------- 借方－課税売上・消耗品費（生産）振替
            v_x107d_cr := g_x107d_ts_sup_pr_cr;                                 -------- 貸方－課税売上・消耗品費（生産）振替
            g_buffer := '[消耗品費（生産）振替 - 生産部門 - 課税売上]';
          ELSE                                                                  ------ 共通
            v_x107d_dr := g_x107d_co_sup_pr_dr;                                 -------- 借方－共通・消耗品費（生産）振替
            v_x107d_cr := g_x107d_co_sup_pr_cr;                                 -------- 貸方－共通・消耗品費（生産）振替
            g_buffer := '[消耗品費（生産）振替 - 生産部門 - 共通]';
          END IF;
        ELSE                                                                    ---- 部門種別＝管理・販売・開発部門
          IF rec.tax_control = c_tax_sales THEN                                 ------ 課税売上
            v_x107d_dr := g_x107d_ts_sup_ge_dr;                                 -------- 借方－課税売上・消耗品費（一般）振替
            v_x107d_cr := g_x107d_ts_sup_ge_cr;                                 -------- 貸方－課税売上・消耗品費（一般）振替
            g_buffer := '[消耗品費（一般）振替 - 管理・販売・開発部門 - 課税売上]';
          ELSE                                                                  ------ 共通
            v_x107d_dr := g_x107d_co_sup_ge_dr;                                 -------- 借方－共通・消耗品費（一般）振替
            v_x107d_cr := g_x107d_co_sup_ge_cr;                                 -------- 貸方－共通・消耗品費（一般）振替
            g_buffer := '[消耗品費（一般）振替 - 管理・販売・開発部門 - 共通]';
          END IF;
        END IF;
  
      ELSE                                                                      -- 上記以外は、仮払金
        v_temp_pay_flag := TRUE;                                                ---- 仮払フラグON
        IF rec.tax_control = c_tax_sales THEN                                   ---- 課税売上
          v_x107d_dr := g_x107d_ts_etc_dr;                                      ------ 借方－課税売上・仮払金振替
          v_x107d_cr := g_x107d_ts_etc_cr;                                      ------ 貸方－課税売上・仮払金振替
          g_buffer := '[仮払金振替 - 課税売上]';
        ELSE                                                                    ---- 共通
          v_x107d_dr := g_x107d_co_etc_dr;                                      ------ 借方－共通・仮払金振替
          v_x107d_cr := g_x107d_co_etc_cr;                                      ------ 貸方－共通・仮払金振替
          g_buffer := '[仮払金振替 - 共通]';
        END IF;
  
      END IF;
  
      g_buffer := TO_CHAR(v_sel_count) || '件目 - ' || TO_CHAR(rec.rec_iss_no) || ' - ' || TO_CHAR(rec.move_tkt_num) || g_buffer;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
      -- 貸借判定
      IF rec.buy_amt >= 0 THEN
        v_account_type_dr := c_debit;                                           -- 借方(通常仕訳)
        v_account_type_cr := c_credit;                                          -- 貸方(通常仕訳)
        v_buy_amt         := ROUND( rec.buy_amt, 0);                            -- 合計金額
        -- 参考消費税
        v_ref_vat_amt := ROUND( v_buy_amt * rec.vat_rate / 100.000, 0);         -- 消費税
        -- 課税売上
        IF rec.tax_control = c_tax_sales THEN
          v_vat_amt := 0;
        ELSE
          v_vat_amt := v_ref_vat_amt;
        END IF;
      ELSE
        v_account_type_dr := c_credit;                                          -- 借方(逆仕訳)
        v_account_type_cr := c_debit;                                           -- 貸方(逆仕訳)
        v_buy_amt         := ROUND( rec.buy_amt, 0) * -1;                       -- 合計金額
        -- 参考消費税
        v_ref_vat_amt     := ROUND( v_buy_amt * rec.vat_rate / 100.000, 0);     -- 消費税
        -- 課税売上
        IF rec.tax_control = c_tax_sales THEN
          v_vat_amt := 0;
        ELSE
          v_vat_amt := v_ref_vat_amt;
        END IF;
      END IF;
  
      -- 品名の特殊文字変換（会計連携禁止文字変換）
      v_description := rec.item || ' ' || rec.description ;
      v_description := REPLACE( v_description, '"' , ' ');
      v_description := REPLACE( v_description, '''' , ' ');
      v_description := REPLACE( v_description, '*' , ' ');
      v_description := REPLACE( v_description, chr(9) , ' ');
      v_description := REPLACE( v_description, chr(10) , ' ');
      v_description := REPLACE( v_description, chr(13) , ' ');
  
      -- 保全パッケージ品ML以外 を追加する
      IF SUBSTR( rec.mas_loc, 3, 1) <> 'H'  THEN
  
        ----------------
        -- 借方の編集
        ----------------
        v_w501d.create_date      := v_cr_date;                                                                                    -- 作成日
        v_w501d.output_type      := NVL( v_x107d_dr.characters_short1, ' ');                                                      -- ファイル出力単位区分 : 固定値
        v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2, ' ');                                                      -- 仕訳パターン区分 : 固定値
        v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');                                                            -- 入力番号 : 連番
        v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3, ' ');                                                      -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
        v_w501d.ccn              := NVL( v_x107d_dr.characters_short4, ' ');                                                      -- 会社コード : 汎用マスタ．文字４（会社コード）
        v_w501d.journal_date     := TO_CHAR( rec.posting_date, 'YYYYMMDD');                                                       -- 伝票日付 : 入出庫日
        v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1, ' ');                                                       -- 伝票備考 : 汎用マスタ．長文字１
        v_w501d.line_no          := 1;                                                                                            -- 行番号 : 固定値
        v_w501d.account_type     := v_account_type_dr;                                                                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
        v_w501d.account_code     := NVL( v_x107d_dr.characters_short7, ' ');                                                      -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
        IF v_temp_pay_flag = TRUE THEN
          v_w501d.department       := NVL( v_x107d_dr.characters_short8, ' ');                                                    -- 会計部門コード : 汎用マスタ．文字８（予算単位）
        ELSE
          v_w501d.department       := rec.xfer_budget_group;                                                                      -- 会計部門コード : 相手先予算単位
        END IF;
        v_w501d.detail           := NVL( v_x107d_dr.characters_short19, ' ');                                                     -- 細目コード : 汎用マスタ．文字１９（細目コード）
        IF v_temp_pay_flag = TRUE THEN
          v_w501d.summary_extend_1 := NVL( v_x107d_dr.characters_short9, ' ');                                                    -- 集計拡張コード１ : プロジェクトコード
        ELSE
          v_w501d.summary_extend_1 := rec.project_cd;                                                                             -- 集計拡張コード１ : プロジェクトコード
        END IF;
        v_w501d.search_extend_1  := rec.app_no;                                                                                   -- 検索拡張コード１ : 決裁番号
        v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, ' ');                                                     -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
        v_w501d.vendor           := NVL( v_x107d_dr.characters_short12, ' ');                                                     -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
        IF v_temp_pay_flag = TRUE THEN
          v_w501d.segment_code     := NVL( v_x107d_dr.characters_short13, ' ');                                                   -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
        ELSE
          v_w501d.segment_code     := rec.x_segment_code;                                                                         -- セグメントコード : セグメントコード
        END IF;
        v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, ' ');                                                     -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
        v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, ' ');                                                     -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
        IF rec.tax_control = c_tax_sales THEN                                                                                     -- 課税売上
          v_w501d.vat_rate_type  := NVL( v_x107d_dr.characters_short16, ' ');                                                     -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
        ELSE
          IF v_temp_pay_flag = TRUE THEN                                                                                          -- 仮払金の場合は税率区分を設定しない
            v_w501d.vat_rate_type := NVL( v_x107d_dr.characters_short16, ' ');                                                    -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
          ELSE
            v_w501d.vat_rate_type := TO_CHAR(rec.vat_rate);                                                                       -- 消費税率区分 : 消費税レートマスタ．税率区分
          END IF;
        END IF;
        v_w501d.func_currency    := v_buy_amt + v_vat_amt;                                                                        -- 機能通貨発生金額 : 受入合計金額＋消費税額
        IF v_temp_pay_flag = TRUE THEN                                                                                            -- 仮払金の場合は税率区分を設定しない
          v_w501d.ref_vat_amt    := 0;                                                                                            -- 参考消費税金額 : 0
        ELSE
          v_w501d.ref_vat_amt    := v_vat_amt;                                                                                    -- 参考消費税金額 : 消費税額
        END IF;
        v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, ' ');                                                     -- 課税区分 : 汎用マスタ．文字１７（課税区分）
        v_w501d.remark           := v_description || ':' || TO_CHAR( rec.buy_qty);                                                -- 文字摘要 : 品目カタログ．品目名＋：＋数量
        v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, ' ');                                                     -- 契約番号 : 汎用マスタ．文字１８（契約番号）
        v_w501d.currency_type    := ' ';                                                                                          -- 取引通貨コード : ' '
        v_w501d.currency_rate    := 0;                                                                                            -- 取引通貨レート : 0
        v_w501d.tran_currency    := 0;                                                                                            -- 取引通貨発生金額 : 0
        v_w501d.output_flag      := '0';                                                                                          -- ファイル出力フラグ : '0'
        v_w501d.output_date      := ' ';                                                                                          -- ファイル出力日時 : ' '
        v_w501d.user_alpha1      := ' ';                                                                                          -- ユーザ英字１
        v_w501d.user_alpha2      := ' ';                                                                                          -- ユーザ英字２
        v_w501d.user_alpha3      := ' ';                                                                                          -- ユーザ英字３
        v_w501d.user_num1        := 0;                                                                                            -- ユーザ数字１
        v_w501d.user_num2        := 0;                                                                                            -- ユーザ数字２
        v_w501d.user_num3        := 0;                                                                                            -- ユーザ数字３
        v_w501d.user_date        := NULL;                                                                                         -- ユーザ日付
        v_w501d.user_time        := ' ';                                                                                          -- ユーザ時間
        v_w501d.lock_date        := TRUNC( SYSDATE);                                                                              -- タイムスタンプ日付
        v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                                                                -- タイムスタンプ時刻
        v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');                                                   -- データ登録日時
        v_w501d.insert_program   := c_program_name;                                                                               -- データ登録元プログラム
        v_w501d.insert_id        := c_resource_id;                                                                                -- データ登録元リソース
        v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');                                                   -- データ更新日時
        v_w501d.update_program   := c_program_name;                                                                               -- データ更新元プログラム
        v_w501d.update_id        := c_resource_id;                                                                                -- データ更新元リソース
  
        c_f1199q.pr_add_w501d( c_program_name, v_w501d);                                                                          -- 借方を追加
        v_ins_count := v_ins_count + 1;                                                                                           -- 追加件数
  
        ----------------
        -- 貸方の編集
        ----------------
        v_w501d.create_date      := v_cr_date;                                                                                    -- 作成日
        v_w501d.output_type      := NVL( v_x107d_cr.characters_short1, ' ');                                                      -- ファイル出力単位区分 : 固定値
        v_w501d.journal_type     := NVL( v_x107d_cr.characters_short2, ' ');                                                      -- 仕訳パターン区分 : 固定値
        v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');                                                            -- 入力番号 : 連番
        v_w501d.input_sys_type   := NVL( v_x107d_cr.characters_short3, ' ');                                                      -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
        v_w501d.ccn              := NVL( v_x107d_cr.characters_short4, ' ');                                                      -- 会社コード : 汎用マスタ．文字４（会社コード）
        v_w501d.journal_date     := TO_CHAR( rec.posting_date, 'YYYYMMDD');                                                       -- 伝票日付 : 入出庫日
        v_w501d.journal_note     := NVL( v_x107d_cr.characters_long1, ' ');                                                       -- 伝票備考 : 汎用マスタ．長文字１
        v_w501d.line_no          := 1;                                                                                            -- 行番号 : 固定値
        v_w501d.account_type     := v_account_type_cr;                                                                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
        v_w501d.account_code     := NVL( v_x107d_cr.characters_short7, ' ');                                                      -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
        v_w501d.department       := rec.budget_group;                                                                             -- 会計部門コード : 予算単位
        v_w501d.detail           := NVL( v_x107d_cr.characters_short19, ' ');                                                     -- 細目コード : 汎用マスタ．文字１９（細目コード）
        v_w501d.summary_extend_1 := NVL( v_x107d_cr.characters_short9, ' ');                                                      -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
        v_w501d.search_extend_1  := NVL( v_x107d_cr.characters_short10, ' ');                                                     -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
        v_w501d.search_extend_2  := NVL( v_x107d_cr.characters_short11, ' ');                                                     -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
        v_w501d.vendor           := NVL( v_x107d_cr.characters_short12, ' ');                                                     -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
        v_w501d.segment_code     := rec.k_segment_code;                                                                           -- セグメントコード : セグメントコード
        v_w501d.payee_vendor     := NVL( v_x107d_cr.characters_short14, ' ');                                                     -- 請求支払先コード : 仕入先変換マスタ．会計取引先コード（８桁）
        v_w501d.vat_type         := NVL( v_x107d_cr.characters_short15, ' ');                                                     -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
        IF rec.tax_control = c_tax_sales THEN                                                                                     -- 課税売上
          v_w501d.vat_rate_type  := NVL( v_x107d_cr.characters_short16, ' ');                                                     -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
        ELSE
          IF v_temp_pay_flag = TRUE THEN                                                                                          -- 仮払金の場合は税率区分を設定しない
            v_w501d.vat_rate_type := NVL( v_x107d_cr.characters_short16, ' ');                                                    -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
          ELSE
            v_w501d.vat_rate_type := TO_CHAR(rec.vat_rate);                                                                       -- 消費税率区分 : 消費税レートマスタ．税率区分
          END IF;
        END IF;
        v_w501d.func_currency    := v_buy_amt + v_vat_amt;                                                                        -- 機能通貨発生金額 : 受入合計金額＋消費税額
        IF v_temp_pay_flag = TRUE THEN                                                                                            -- 仮払金の場合は税率区分を設定しない
          v_w501d.ref_vat_amt    := 0;                                                                                            -- 参考消費税金額 : 0
        ELSE
          v_w501d.ref_vat_amt    := v_vat_amt;                                                                                    -- 参考消費税金額 : 消費税額
        END IF;
        v_w501d.tax_type         := NVL( v_x107d_cr.characters_short17, ' ');                                                     -- 課税区分 : 汎用マスタ．文字１７（課税区分）
        v_w501d.remark           := v_description || ':' || TO_CHAR( rec.buy_qty);                                                -- 文字摘要 : 品目カタログ．品目名＋：＋数量
        v_w501d.contract_no      := NVL( v_x107d_cr.characters_short18, ' ');                                                     -- 契約番号 : 汎用マスタ．文字１８（契約番号）
        v_w501d.currency_type    := ' ';                                                                                          -- 取引通貨コード : ' '
        v_w501d.currency_rate    := 0;                                                                                            -- 取引通貨レート : 0
        v_w501d.tran_currency    := 0;                                                                                            -- 取引通貨発生金額 : 0
        v_w501d.output_flag      := '0';                                                                                          -- ファイル出力フラグ : '0'
        v_w501d.output_date      := ' ';                                                                                          -- ファイル出力日時 : ' '
        v_w501d.user_alpha1      := ' ';                                                                                          -- ユーザ英字１
        v_w501d.user_alpha2      := ' ';                                                                                          -- ユーザ英字２
        v_w501d.user_alpha3      := ' ';                                                                                          -- ユーザ英字３
        v_w501d.user_num1        := 0;                                                                                            -- ユーザ数字１
        v_w501d.user_num2        := 0;                                                                                            -- ユーザ数字２
        v_w501d.user_num3        := 0;                                                                                            -- ユーザ数字３
        v_w501d.user_date        := NULL;                                                                                         -- ユーザ日付
        v_w501d.user_time        := ' ';                                                                                          -- ユーザ時間
        v_w501d.lock_date        := TRUNC( SYSDATE);                                                                              -- タイムスタンプ日付
        v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                                                                -- タイムスタンプ時刻
        v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');                                                   -- データ登録日時
        v_w501d.insert_program   := c_program_name;                                                                               -- データ登録元プログラム
        v_w501d.insert_id        := c_resource_id;                                                                                -- データ登録元リソース
        v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');                                                   -- データ更新日時
        v_w501d.update_program   := c_program_name;                                                                               -- データ更新元プログラム
        v_w501d.update_id        := c_resource_id;                                                                                -- データ更新元リソース
  
        c_f1199q.pr_add_w501d( c_program_name, v_w501d);                                                                          -- 貸方を追加
        v_ins_count := v_ins_count + 1;                                                                                           -- 追加件数
  
      END IF;
  
      --------------------------
      -- peve入出庫履歴 を更新
      --------------------------
      pr_upd_c206d( rec.ccn, rec.mas_loc, rec.rec_iss_no, rec.move_tkt_num, v_link_datetime);
  
      v_upd_count := v_upd_count + 1;                                                                                             -- 更新件数
  
      v_input_no := v_input_no + 1;                                                                                               -- 入力番号をカウントアップ
  
    END LOOP;
  
    -- 処理結果ログ出力
    g_buffer := '経費振替仕訳 検索件数：' || TO_CHAR( v_sel_count);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'peve入出庫実績 更新件数：' || TO_CHAR( v_upd_count);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;
  
    RETURN c_ret_code_ok;
  
  EXCEPTION
    WHEN OTHERS THEN
      g_buffer := '経費振替仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      RAISE;
  
  END fn_regist_trans_cost;
  
  /*******************************************************************************
    タイプ : プロシジャ
    機能   : [peve入出庫履歴] を更新
    概要   : [peve入出庫履歴] を１レコード追加する。
    名前   : pr_upd_c206d
  --------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn           : IN  会社コード
      p_mas_loc       : IN  マスタロケーション
      p_rec_iss_no    : IN  入出庫履歴No
      p_move_tkt_num  : IN  移動チケット番号
      p_link_datetime : IN  連携年月日
  *******************************************************************************/
  PROCEDURE pr_upd_c206d(
        p_ccn             IN  c_c206d.ccn%TYPE
      , p_mas_loc         IN  c_c206d.mas_loc%TYPE
      , p_rec_iss_no      IN  c_c206d.rec_iss_no%TYPE
      , p_move_tkt_num    IN  c_c206d.move_tkt_num%TYPE
      , p_link_datetime   IN  VARCHAR2
    )
    IS
      v_active_proc     CHAR(30);                                                                                                 -- 実行中プロシージャ名
      v_buffer          VARCHAR2(1024);                                                                                           -- 作業領域
  BEGIN
  
    -- 実行中プロシージャ名を設定
    v_active_proc := 'pr_upd_c206d';
  
    -- peve受入履歴 を更新
    UPDATE c_c206d
       SET user_alpha2    = p_link_datetime                                                                                       -- ユーザ英字２（会計連携データ抽出日）
         , lock_date      = TRUNC( SYSDATE)                                                                                       -- タイムスタンプ日付
         , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS')                                                                         -- タイムスタンプ時刻
         , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')                                                            -- データ更新日時
         , update_program = c_program_name                                                                                        -- データ更新元プログラム
         , update_id      = c_resource_id                                                                                         -- データ更新元リソース
     WHERE ccn          = p_ccn                                                                                                   -- 会社コード
       AND mas_loc      = p_mas_loc                                                                                               -- マスタLOC
       AND rec_iss_no   = p_rec_iss_no                                                                                            -- 入出庫履歴No
       AND move_tkt_num = p_move_tkt_num                                                                                          -- 移動チケット番号
    ;
  
    RETURN;
  
  
  EXCEPTION
  
    WHEN OTHERS THEN
      -- 更新時のエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_E0202, c_message_E0202);
      v_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
      v_buffer := 'マスタロケーション：' || p_mas_loc;
      C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
      v_buffer := '入出庫履歴NO：' || p_rec_iss_no;
      C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
      v_buffer := '移動チケット番号：' || p_move_tkt_num;
      C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
  
      RAISE;
  
  END pr_upd_c206d;

END C_F1108Q;
/
