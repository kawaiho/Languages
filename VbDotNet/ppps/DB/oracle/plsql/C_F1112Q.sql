CREATE OR REPLACE PACKAGE GLOVIA.C_F1112Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 材料費計上仕訳バッチ
  概要   : 材料費計上仕訳情報を作成する。
  名前   : C_F1112Q
  履歴   :
    2015-04-06  FW)MAEDA  新規作成  V1.000
*******************************************************************************/

  -- 材料費計上仕訳処理
  FUNCTION fn_f1112q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_date         IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1112Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1112Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1112Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- 業務年月取得
  c_messageid_E0210         CONSTANT VARCHAR2(5) := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';
  -- 汎用マスタエラー
  c_messageid_E0225         CONSTANT VARCHAR2(5) := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  -- 入出庫履歴更新エラー
  c_messageid_E0202          CONSTANT VARCHAR2(5) := 'E0202';
  c_message_E0202            CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の更新でエラーが発生しました。';
 -- 振替WF IF更新エラー
  c_messageid_E0203          CONSTANT VARCHAR2(5) := 'E0203';
  c_message_E0203            CONSTANT VARCHAR2(100) := '振替WF I/F[C_C220D]の更新でエラーが発生しました。';
  -- マスタチェックエラー
  c_messageid_E0263         CONSTANT VARCHAR2(5) := 'E0263';
  c_message_E0263           CONSTANT VARCHAR2(100) := '会計連携処理で必要なマスタが存在しません。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_ret_code_master_err     CONSTANT NUMBER(3)   := 101;      -- 異常終了（マスタなし）

  c_debit                   CONSTANT VARCHAR2(1) := '0';      -- 借方
  c_credit                  CONSTANT VARCHAR2(1) := '1';      -- 貸方

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'

  c_x107d_key1               CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                                   -- 汎用マスタ検索キー
  c_x107d_key2_dr_dir_mat       CONSTANT VARCHAR2(3) := '251';     -- 汎用マスタ検索キー２（借方－直接材料費）
  c_x107d_key2_cr_dir_mat       CONSTANT VARCHAR2(3) := '252';     -- 汎用マスタ検索キー２（貸方－直接材料費1）
  c_x107d_key2_dr_exp_mat_pr    CONSTANT VARCHAR2(3) := '253';     -- 汎用マスタ検索キー２（借方－間接材料費（生産））
  c_x107d_key2_cr_exp_mat_pr    CONSTANT VARCHAR2(3) := '254';     -- 汎用マスタ検索キー２（貸方－直接材料費2）
  c_x107d_key2_dr_sp_exp_mat    CONSTANT VARCHAR2(3) := '255';     -- 汎用マスタ検索キー２（借方－特定間接材料費）
  c_x107d_key2_cr_sp_exp_mat    CONSTANT VARCHAR2(3) := '256';     -- 汎用マスタ検索キー２（貸方－直接材料費3）
  c_x107d_key2_dr_met_pat       CONSTANT VARCHAR2(3) := '257';     -- 汎用マスタ検索キー２（借方－建設仮勘定）
  c_x107d_key2_cr_met_pat       CONSTANT VARCHAR2(3) := '258';     -- 汎用マスタ検索キー２（貸方－直接材料費4）
  c_x107d_key2_dr_res_cst_pr    CONSTANT VARCHAR2(3) := '259';     -- 汎用マスタ検索キー２（借方－研究費（生産））
  c_x107d_key2_cr_res_cst_pr    CONSTANT VARCHAR2(3) := '260';     -- 汎用マスタ検索キー２（貸方－直接材料費5）
  c_x107d_key2_dr_res_cst_ge    CONSTANT VARCHAR2(3) := '261';     -- 汎用マスタ検索キー２（借方－研究費（一般））
  c_x107d_key2_cr_res_cst_ge    CONSTANT VARCHAR2(3) := '262';     -- 汎用マスタ検索キー２（貸方－直接材料費6）
  c_x107d_key2_dr_sp_res_cst_pr CONSTANT VARCHAR2(3) := '263';     -- 汎用マスタ検索キー２（借方－特定研究費（生産））
  c_x107d_key2_cr_sp_res_cst_pr CONSTANT VARCHAR2(3) := '264';     -- 汎用マスタ検索キー２（貸方－直接材料費7）
  c_x107d_key2_dr_sp_res_cst_ge CONSTANT VARCHAR2(3) := '265';     -- 汎用マスタ検索キー２（借方－特定研究費（一般））
  c_x107d_key2_cr_sp_res_cst_ge CONSTANT VARCHAR2(3) := '266';     -- 汎用マスタ検索キー２（貸方－直接材料費8）
  c_x107d_key2_dr_sup_pr        CONSTANT VARCHAR2(3) := '267';     -- 汎用マスタ検索キー２（借方－消耗品（生産））
  c_x107d_key2_cr_sup_pr        CONSTANT VARCHAR2(3) := '268';     -- 汎用マスタ検索キー２（貸方－直接材料費9）
  c_x107d_key2_dr_sup_ge        CONSTANT VARCHAR2(3) := '269';     -- 汎用マスタ検索キー２（借方－消耗品（一般））
  c_x107d_key2_cr_sup_ge        CONSTANT VARCHAR2(3) := '270';     -- 汎用マスタ検索キー２（貸方－直接材料費10）
  c_x107d_key2_dr_sp_sup_pr     CONSTANT VARCHAR2(3) := '271';     -- 汎用マスタ検索キー２（借方－特定消耗品費（生産））
  c_x107d_key2_cr_sp_sup_pr     CONSTANT VARCHAR2(3) := '272';     -- 汎用マスタ検索キー２（貸方－直接材料費11）
  c_x107d_key2_dr_sp_sup_ge     CONSTANT VARCHAR2(3) := '273';     -- 汎用マスタ検索キー２（借方－特定消耗品費（一般））
  c_x107d_key2_cr_sp_sup_ge     CONSTANT VARCHAR2(3) := '274';     -- 汎用マスタ検索キー２（貸方－直接材料費12）
  c_x107d_key2_dr_zap_pr        CONSTANT VARCHAR2(3) := '275';     -- 汎用マスタ検索キー２（借方－雑費（生産））
  c_x107d_key2_cr_zap_pr        CONSTANT VARCHAR2(3) := '276';     -- 汎用マスタ検索キー２（貸方－直接材料費13）
  c_x107d_key2_dr_zap_ge        CONSTANT VARCHAR2(3) := '277';     -- 汎用マスタ検索キー２（借方－雑費（一般））
  c_x107d_key2_cr_zap_ge        CONSTANT VARCHAR2(3) := '278';     -- 汎用マスタ検索キー２（貸方－直接材料費14）
  c_x107d_key2_dr_etc           CONSTANT VARCHAR2(3) := '279';     -- 汎用マスタ検索キー２（借方－仮払金）
  c_x107d_key2_cr_etc           CONSTANT VARCHAR2(3) := '280';     -- 汎用マスタ検索キー２（貸方－直接材料費15）
  c_x107d_key2_dr_loss          CONSTANT VARCHAR2(3) := '281';     -- 汎用マスタ検索キー２（借方－直接材料費（廃棄損））
  c_x107d_key2_cr_loss          CONSTANT VARCHAR2(3) := '282';     -- 汎用マスタ検索キー２（貸方－直接材料費16）
  c_x107d_key2_dr_sales         CONSTANT VARCHAR2(3) := '283';     -- 汎用マスタ検索キー２（借方－販売促進費用）
  c_x107d_key2_cr_sales         CONSTANT VARCHAR2(3) := '284';     -- 汎用マスタ検索キー２（貸方－直接材料費17）
  c_x107d_key2_dr_exp_mat_ge    CONSTANT VARCHAR2(3) := '285';     -- 汎用マスタ検索キー２（借方－間接材料費（一般））
  c_x107d_key2_cr_exp_mat_ge    CONSTANT VARCHAR2(3) := '286';     -- 汎用マスタ検索キー２（貸方－直接材料費18）


  c_agc_dir_mat              CONSTANT VARCHAR2(4) := 'AGC1';  -- 品目マスタＡＣ区分（直接材料費）
  c_agc_exp_mat              CONSTANT VARCHAR2(4) := 'AGC2';  -- 品目マスタＡＣ区分（間接材料費）
  c_agc_met_pat              CONSTANT VARCHAR2(4) := 'AGC3';  -- 品目マスタＡＣ区分（建設仮勘定）
  c_agc_res_cst              CONSTANT VARCHAR2(4) := 'AGC4';  -- 品目マスタＡＣ区分（研究費）
  c_agc_sup                  CONSTANT VARCHAR2(4) := 'AGC6';  -- 品目マスタＡＣ区分（消耗品費）
  c_agc_sp_exp_mat           CONSTANT VARCHAR2(4) := 'AGT2';  -- 品目マスタＡＣ区分（特定間接材料費）
  c_agc_sp_res_cst           CONSTANT VARCHAR2(4) := 'AGT4';  -- 品目マスタＡＣ区分（特定研究費）
  c_agc_sp_sup               CONSTANT VARCHAR2(4) := 'AGT6';  -- 品目マスタＡＣ区分（特定消耗品費）
  c_agc_zap                  CONSTANT VARCHAR2(4) := 'ZAP1';  -- 品目マスタＡＣ区分（雑費）
  c_agc_etc                  CONSTANT VARCHAR2(4) := 'AGC9';  -- 品目マスタＡＣ区分（その他）

  c_product_dep              CONSTANT VARCHAR2(1) := '1';     -- 生産関連部門

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- マスタ存在チェックカーソル
  CURSOR cur_master_check(
      x_ccn         VARCHAR2
    , x_proc_date   VARCHAR2
  )
  IS
    SELECT zrec.ym                    -- 年月
         , zrec.ccn                   -- 会社コード
         , zrec.item                  -- 品番
         , zrec.revision              -- 版数
      FROM ( SELECT c206.ccn                     -- 会社コード
                  , TO_CHAR( c206.posting_date, 'YYYYMM' )
                      AS ym                      -- 年月
                  , c206.item                    -- 品目
                  , c206.revision                -- 版数
                  , c_f1199q.fn_get_cost_f103( c206.ccn
                                             , c206.item
                                             , c206.revision
                                             , c206.posting_date
                                             , 20)
                     AS cost                     -- 金額
               FROM c_c206d      c206                         -- <peve入出庫履歴>
                    INNER JOIN mas_loc    mlocc               -- <マスタロケーション>
                            ON c206.ccn      = mlocc.ccn
                           AND c206.mas_loc  = mlocc.mas_loc
                           AND SUBSTR(mlocc.user_alpha1, 1, 1) = ' ' -- ユーザ領域１ = １バイト目が' '(直材)
                    INNER JOIN itccnadd   itadc               --  <品目マスタ追加情報>
                            ON c206.ccn      = itadc.ccn
                           AND c206.item     = itadc.item
                           AND c206.revision = itadc.revision
                           AND itadc.cust_supplied <> 'Y'     -- 顧客支給品フラグ <> 'Y' (顧客支給品でない)
                    INNER JOIN item_ccn    itcnc              -- <品目マスタ>
                            ON c206.ccn      = itcnc.ccn
                           AND c206.item     = itcnc.item
                           AND c206.revision = itcnc.revision
                    LEFT OUTER JOIN c_c220d c220              -- <>
                            ON c206.ccn      = c220.ccn
                           AND c206.rec_iss_no = c220.rec_iss_no
             WHERE c206.ccn     = x_ccn
--                AND (   (     SUBSTR(c206.user_alpha1, 1, 2) = ' Y'
                AND (   (     c206.user_alpha1 >= ' Y'   -- (性能改善のため判定処理変更）
                          AND c220.proc_type = 'TRANSFER'
                          AND c220.acc_recognize_date IS NOT NULL
                          AND C220.reason <> 'B4WF'                -- 移動TRN以外
                        )
                      OR
                        (     SUBSTR(c206.user_alpha1, 1, 2) <> ' Y'
                          AND (    c206.reason LIKE 'B1%'
                                OR c206.reason LIKE 'B2%'
                               )
                        )
                    )
                AND (    c206.user_alpha2 IS NULL
                      OR SUBSTR( c206.user_alpha2, 1, 1) = ' '
                    )                                               -- ユーザ英字２（会計連携データ抽出日）
                AND TRUNC( c206.posting_date) <= TO_DATE( x_proc_date , 'YYYYMMDD')
           ) zrec
     WHERE zrec.cost IS NULL
  ;


  -- 材料費計上仕訳情報を検索するカーソル
  CURSOR cur_exp_material_cost(
      x_ccn         VARCHAR2
    , x_proc_date   VARCHAR2
    )
  IS
    SELECT zrec.data_type             -- データ種別（1:振替WF / 2:振替WF以外 ）
         , zrec.ym                    -- 年月
         , zrec.ccn                   -- 会社コード
         , zrec.mas_loc               -- マスタロケーション
         , zrec.budget_group          -- 予算単位
         , zrec.xfer_budget_group     -- 相手先予算単位
         , zrec.agc                   -- ＡＣ区分
         , zrec.account_title         -- 勘定科目
         , zrec.posting_date          -- 入出庫日付
         , zrec.note                  -- NOTE
         , zrec.rec_iss_no            -- 入出庫履歴No
         , zrec.vat_rate              -- 消費税率
         , zrec.item                            -- 品番
         , zrec.revision                        -- 版数
         , zrec.peve_order_num   AS denpyo_no   -- 伝票番号
         , CEIL( zrec.std_cst * zrec.stock_qty )
             * CASE zrec.in_out_code
               WHEN  1 THEN -1
                       ELSE  1
               END
             AS buy_amt               -- 受入金額(標準金額)
         , CASE
             WHEN zrec.data_type = '1'
             THEN zrec.approval_no_220     -- 相手先決裁番号
             ELSE zrec.approval_no_206     -- ユーザー文字３（決裁番号）
             END
             AS approval_no           -- 決裁番号
         , CASE
             WHEN zrec.data_type = '1'
             THEN zrec.project_cd_220
             ELSE zrec.project_cd_206
             END
             AS project_cd            -- プロジェクトコード
         , NVL(uchg.attribute1, ' ')   AS dep          -- 属性1（部門種別）
         , NVL(useg.segment_code, ' ') AS segment_code -- セグメントコード
      FROM ( SELECT CASE
                      WHEN SUBSTR( c206.user_alpha1, 1, 2) = ' Y'
                      THEN '1'
                      ELSE '2'
                      END
                      AS data_type               -- データ種類
                  , c206.ccn                     -- 会社コード
                  , c206.posting_date            -- 入出庫日
                  , TO_CHAR( c206.posting_date, 'YYYYMM' )
                      AS ym                      -- 年月
                  , c206.mas_loc                 -- マスタロケーション
                  , c206.item                    -- 品目
                  , c206.revision                -- 版数
                  , c206.peve_order_num          -- 伝票番号
                  , NVL( c206.budget_group, ' ')
                      AS budget_group            -- 出庫元予算単位
                  , NVL( c206.xfer_budget_group, ' ')
                      AS xfer_budget_group       -- 相手先予算単位
                  , c206.note                    -- NOTE
                  , c206.reason
                  , c206.in_out_code
                  , c206.user_alpha1
                  , c206.rec_iss_no              --入出庫履歴No
                  , c220.xfer_project_cd
                      AS project_cd_220          -- C220 プロジェクトコード
                  , CASE NVL( x107.ap_project_cd, ' ')
                      WHEN ' ' THEN NVL( c206.xfer_project_cd, ' ')
                               ELSE x107.ap_project_cd
                      END
                      AS project_cd_206          -- C206 プロジェクトコード
                  , c220.xfer_approval_no          -- C220 相手先決裁番号
                      AS approval_no_220           -- C220 決裁番号
                  , SUBSTRB(c206.user_alpha3,1,10) -- C206 ユーザー文字３（決裁番号）
                      AS approval_no_206           -- C206 決裁番号
                  , c220.account_title             -- 勘定科目コード
                  , c206.stock_qty                 -- 在庫数量
                  , CASE
                      WHEN c206.reason = 'B111' THEN 'AGC4'
                      WHEN c206.reason = 'B112' THEN 'AGC4'
                      WHEN c206.reason = 'B113' THEN 'AGC2'
                      WHEN c206.reason = 'B114' THEN 'AGC3'
                      WHEN c206.reason = 'B115' THEN 'AGC6'
                      WHEN c206.reason = 'B116' THEN 'AGC9'       -- 仮払
                      WHEN c206.reason = 'B117' THEN 'AGC1'
                      WHEN c206.reason = 'B118' THEN 'AGT2'
                      WHEN c206.reason = 'B119' THEN 'AGT6'
                      WHEN c206.reason = 'B120' THEN 'AGT4'
                      WHEN c206.reason = 'B121' THEN 'ZAP1'
                      WHEN c206.reason = 'B211' THEN 'AGC4'
                      WHEN c206.reason = 'B212' THEN 'AGC4'
                      WHEN c206.reason = 'B213' THEN 'AGC2'
                      WHEN c206.reason = 'B214' THEN 'AGC3'
                      WHEN c206.reason = 'B215' THEN 'AGC6'
                      WHEN c206.reason = 'B216' THEN 'AGC9'       -- 仮払
                      WHEN c206.reason = 'B217' THEN 'AGC1'
                      WHEN c206.reason = 'B218' THEN 'AGT2'
                      WHEN c206.reason = 'B219' THEN 'AGT6'
                      WHEN c206.reason = 'B220' THEN 'AGT4'
                      WHEN c206.reason = 'B221' THEN 'ZAP1'
                      WHEN c206.reason IN ('B202','B103' )
                           THEN ( CASE itcnc.agc
                                  WHEN 'AGC1' THEN 'AGC1'
                                  WHEN 'AGC2' THEN 'AGC2'
                                  WHEN 'AGC3' THEN 'AGC3'
                                  WHEN 'AGC4' THEN 'AGC4'
                                  WHEN 'AGC5' THEN 'AGC9'       -- 仮払
                                  WHEN 'AGC6' THEN 'AGC6'
                                  WHEN 'AGC7' THEN 'AGC3'       -- AGC7は建設仮勘定を設定する
                                  WHEN 'AGT2' THEN 'AGT2'
                                  WHEN 'AGT4' THEN 'AGT4'
                                  WHEN 'AGT5' THEN 'AGC9'       -- 仮払
                                  WHEN 'AGT6' THEN 'AGT6'
                                              ELSE 'AGC9'
                                END)
                    ELSE 'AGC9'       -- 仮払
                    END
                    AS agc                       -- ＡＣ区分
                  , NVL(c_f1199q.fn_get_cost_f103( c206.ccn
                                                 , c206.item
                                                 , c206.revision
                                                 , c206.posting_date
                                                 , 20),0)
                     AS std_cst                  -- 標準金額
                  , c_f1199q.fn_get_vatrate( c206.ccn
                                           , 'JVAT'
                                           , c206.posting_date)
                     AS vat_rate                         -- 消費税率
               FROM c_c206d      c206                         -- <peve入出庫履歴>
                    INNER JOIN mas_loc    mlocc               -- <マスタロケーション>
                            ON c206.ccn      = mlocc.ccn
                           AND c206.mas_loc  = mlocc.mas_loc
                           AND SUBSTR(mlocc.user_alpha1, 1, 1) = ' ' -- ユーザ領域１ = １バイト目が' '(直材)
                    INNER JOIN itccnadd   itadc               --  <品目マスタ追加情報>
                            ON c206.ccn      = itadc.ccn
                           AND c206.item     = itadc.item
                           AND c206.revision = itadc.revision
                           AND itadc.cust_supplied <> 'Y'     -- 顧客支給品フラグ <> 'Y' (顧客支給品でない)
                    INNER JOIN item_ccn    itcnc              -- <品目マスタ>
                            ON c206.ccn      = itcnc.ccn
                           AND c206.item     = itcnc.item
                           AND c206.revision = itcnc.revision
                    LEFT OUTER JOIN c_c220d c220              -- <>
                            ON c206.ccn      = c220.ccn
                           AND c206.rec_iss_no = c220.rec_iss_no
                    LEFT OUTER JOIN ( SELECT SUBSTR( code_key2, 1, 5) AS project_cd
                                           , characters_short1        AS ap_project_cd -- <会計プロジェクトコード>
                                        FROM c_x107d
                                       WHERE ccn       = x_ccn
                                         AND mas_loc   = 'ALL'
                                         AND code_key1 = 'PEVE_PROJECT'
                                    ) x107                                   -- <汎用マスタ>
                            ON c206.xfer_project_cd = x107.project_cd
              WHERE c206.ccn     = x_ccn
--                AND (   (     SUBSTR(c206.user_alpha1, 1, 2) = ' Y'
                AND (   (     c206.user_alpha1 >= ' Y'   -- (性能改善のため判定処理変更）
                          AND c220.proc_type = 'TRANSFER'
                          AND c220.acc_recognize_date IS NOT NULL
                          AND C220.reason <> 'B4WF'                -- 移動TRN以外
                        )
                      OR
                        (     SUBSTR(c206.user_alpha1, 1, 2) <> ' Y'
                          AND (    c206.reason LIKE 'B1%'
                                OR c206.reason LIKE 'B2%'
                               )
                        )
                    )
                AND (    c206.user_alpha2 IS NULL
                      OR SUBSTR( c206.user_alpha2, 1, 1) = ' '
                    )                                               -- ユーザ英字２（会計連携データ抽出日）
                AND TRUNC( c206.posting_date) <= TO_DATE( x_proc_date , 'YYYYMMDD')
           ) zrec
           LEFT OUTER JOIN use_mst_charge_01_a        uchg          -- <賦課部門マスタ>
                   ON zrec.xfer_budget_group = uchg.code
           LEFT OUTER JOIN use_mst_segment_mapping_a  useg          -- <賦課部門セグメント対応マスタ>
                   ON zrec.xfer_budget_group = useg.charge_code
     ORDER BY
           zrec.ym
         , zrec.budget_group
         , zrec.rec_iss_no
    ;


  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer              VARCHAR2(1024);           -- 作業領域
  g_x107d_dr_dir_mat        c_x107d%ROWTYPE;      -- 汎用マスタ（借方－直接材料費）
  g_x107d_cr_dir_mat        c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費1）
  g_x107d_dr_exp_mat_pr     c_x107d%ROWTYPE;      -- 汎用マスタ（借方－間接材料費）
  g_x107d_cr_exp_mat_pr     c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費2）
  g_x107d_dr_sp_exp_mat     c_x107d%ROWTYPE;      -- 汎用マスタ（借方－特定間接材料費）
  g_x107d_cr_sp_exp_mat     c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費3）
  g_x107d_dr_met_pat        c_x107d%ROWTYPE;      -- 汎用マスタ（借方－建設仮勘定）
  g_x107d_cr_met_pat        c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費4）
  g_x107d_dr_res_cst_pr     c_x107d%ROWTYPE;      -- 汎用マスタ（借方－研究費（生産））
  g_x107d_cr_res_cst_pr     c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費5）
  g_x107d_dr_res_cst_ge     c_x107d%ROWTYPE;      -- 汎用マスタ（借方－研究費（一般））
  g_x107d_cr_res_cst_ge     c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費6）
  g_x107d_dr_sp_res_cst_pr  c_x107d%ROWTYPE;      -- 汎用マスタ（借方－特定研究費（生産））
  g_x107d_cr_sp_res_cst_pr  c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費7）
  g_x107d_dr_sp_res_cst_ge  c_x107d%ROWTYPE;      -- 汎用マスタ（借方－特定研究費（一般））
  g_x107d_cr_sp_res_cst_ge  c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費8）
  g_x107d_dr_sup_pr         c_x107d%ROWTYPE;      -- 汎用マスタ（借方－消耗品（生産））
  g_x107d_cr_sup_pr         c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費9）
  g_x107d_dr_sup_ge         c_x107d%ROWTYPE;      -- 汎用マスタ（借方－消耗品（一般））
  g_x107d_cr_sup_ge         c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費10）
  g_x107d_dr_sp_sup_pr      c_x107d%ROWTYPE;      -- 汎用マスタ（借方－特定消耗品費（生産））
  g_x107d_cr_sp_sup_pr      c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費11）
  g_x107d_dr_sp_sup_ge      c_x107d%ROWTYPE;      -- 汎用マスタ（借方－特定消耗品費（一般））
  g_x107d_cr_sp_sup_ge      c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費12）
  g_x107d_dr_zap_pr         c_x107d%ROWTYPE;      -- 汎用マスタ（借方－雑費（生産））
  g_x107d_cr_zap_pr         c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費13）
  g_x107d_dr_zap_ge         c_x107d%ROWTYPE;      -- 汎用マスタ（借方－雑費（一般））
  g_x107d_cr_zap_ge         c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費14）
  g_x107d_dr_etc            c_x107d%ROWTYPE;      -- 汎用マスタ（借方－仮払金）
  g_x107d_cr_etc            c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費15）
  g_x107d_dr_loss           c_x107d%ROWTYPE;      -- 汎用マスタ（借方－直接材料費（廃棄損））
  g_x107d_cr_loss           c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費16）
  g_x107d_dr_sales          c_x107d%ROWTYPE;      -- 汎用マスタ（借方－販売促進費用）
  g_x107d_cr_sales          c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費17）
  g_x107d_dr_exp_mat_ge     c_x107d%ROWTYPE;      -- 汎用マスタ（借方－間接材料費）
  g_x107d_cr_exp_mat_ge     c_x107d%ROWTYPE;      -- 汎用マスタ（貸方－直接材料費18）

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

  -- マスタ存在チェック処理
  FUNCTION fn_master_check(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- [材料費計上仕訳情報(間接材料費分)]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_exp_material_cost(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    , p_cr_date     IN  DATE
    , p_input_no    IN OUT NUMBER
    );

  -- 入出庫履歴更新
  PROCEDURE pr_upd_c206d(
      p_ccn     IN c_c206d.ccn%TYPE
    , p_mas_loc IN c_c206d.mas_loc%TYPE
    , p_rec_iss_no IN c_c206d.rec_iss_no%TYPE
    , p_link_datetime IN VARCHAR2
    );

   -- 振替WF I/F更新
  PROCEDURE pr_upd_c220d(
      p_ccn     IN c_c220d.ccn%TYPE
    , p_mas_loc IN c_c220d.mas_loc%TYPE
    , p_rec_iss_no IN c_c220d.rec_iss_no%TYPE
    );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 材料費計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1112q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_proc_date        : IN  処理対象年月日 (YYYYMMDD) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1112q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_proc_date         IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1112q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn, p_proc_date );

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

END fn_f1112q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して材料仕訳計上情報を作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_date  : IN  処理対象年月日 (YYYYMMDD)
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_proc_date   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_proc_date           VARCHAR2(8);              -- 処理対象年月 (YYYYMMDD)
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_input_no            NUMBER(8) := 1500001;     -- 入力番号(連番)
  v_cr_date             DATE;                     -- 作成日
  v_ret                 NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理年月を設定
  IF p_proc_date IS NULL THEN
    -- システム日付
    v_proc_date := TO_CHAR(SYSDATE, 'YYYYMMDD');
  ELSE
    -- 処理年月日を設定
    v_proc_date := p_proc_date;
  END IF;

  -- 処理年月をログ出力
  g_buffer := '【処理年月日】' || v_proc_date;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 汎用マスタを取得する
  pr_get_x107d( p_ccn);

  -- マスタの存在チェックを行い、未存在データが存在すれば警告終了する
  v_ret := fn_master_check( p_ccn, v_proc_date);
  IF v_ret = c_ret_code_master_err THEN
    g_active_proc := v_save_active_proc;
    RETURN v_ret;
  END IF;

  -- 作成日
  v_cr_date := sysdate;

  -- [材料費計上仕訳情報(間接材料費分)]を検索して、[会計連携仕訳情報]に追加
  pr_exp_material_cost( p_ccn, v_proc_date, v_cr_date, v_input_no);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : マスタ存在チェック
  概要   : 標準原価積上情報マスタに存在しているかチェックを行う
  名前   : fn_master_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_date  : IN  処理対象年月日
*******************************************************************************/
FUNCTION fn_master_check(
    p_ccn         IN  VARCHAR2
  , p_proc_date   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_err_count           NUMBER(10) := 0;       -- 出力件数
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_master_check';

  -- マスタ存在チェックを行う
  FOR rec IN cur_master_check(
      p_ccn
    , p_proc_date
  )
  LOOP

    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0263, c_message_E0263);
    g_buffer := '品目：' || rec.item || ' 版数：' || rec.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- エラー件数
    v_err_count := v_err_count + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := 'マスタチェックエラー件数：' || TO_CHAR( v_err_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  -- エラー件数で戻り値を決定
  IF v_err_count > 0 THEN
    RETURN c_ret_code_master_err;
  ELSE
    RETURN c_ret_code_ok;
  END IF;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := 'マスタ存在チェックエラー';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_master_check;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 汎用マスタ取得
  概要   : 汎用マスタを取得する
  名前   : pr_get_x107d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_x107d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_key2           VARCHAR2(3) := '';        -- 汎用マスタ検索キー２
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_x107d';


  -- 汎用マスタを検索（借方－直接材料費）
  v_code_key2 := c_x107d_key2_dr_dir_mat;
  SELECT *       INTO g_x107d_dr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費1）
  v_code_key2 := c_x107d_key2_cr_dir_mat;
  SELECT *       INTO g_x107d_cr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－間接材料費(生産)）
  v_code_key2 := c_x107d_key2_dr_exp_mat_pr;
  SELECT *       INTO g_x107d_dr_exp_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費2）
  v_code_key2 := c_x107d_key2_cr_exp_mat_pr;
  SELECT *       INTO g_x107d_cr_exp_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定間接材料費）
  v_code_key2 := c_x107d_key2_dr_sp_exp_mat;
  SELECT *       INTO g_x107d_dr_sp_exp_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費3）
  v_code_key2 := c_x107d_key2_cr_sp_exp_mat;
  SELECT *       INTO g_x107d_cr_sp_exp_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建設仮勘定）
  v_code_key2 := c_x107d_key2_dr_met_pat;
  SELECT *       INTO g_x107d_dr_met_pat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費4）
  v_code_key2 := c_x107d_key2_cr_met_pat;
  SELECT *       INTO g_x107d_cr_met_pat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－研究費（生産））
  v_code_key2 := c_x107d_key2_dr_res_cst_pr;
  SELECT *       INTO g_x107d_dr_res_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費5）
  v_code_key2 := c_x107d_key2_cr_res_cst_pr;
  SELECT *       INTO g_x107d_cr_res_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－研究費（一般））
  v_code_key2 := c_x107d_key2_dr_res_cst_ge;
  SELECT *       INTO g_x107d_dr_res_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費6）
  v_code_key2 := c_x107d_key2_cr_res_cst_ge;
  SELECT *       INTO g_x107d_cr_res_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定研究費（生産））
  v_code_key2 := c_x107d_key2_dr_sp_res_cst_pr;
  SELECT *       INTO g_x107d_dr_sp_res_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費7）
  v_code_key2 := c_x107d_key2_cr_sp_res_cst_pr;
  SELECT *       INTO g_x107d_cr_sp_res_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定研究費（一般））
  v_code_key2 := c_x107d_key2_dr_sp_res_cst_ge;
  SELECT *       INTO g_x107d_dr_sp_res_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費8）
  v_code_key2 := c_x107d_key2_cr_sp_res_cst_ge;
  SELECT *       INTO g_x107d_cr_sp_res_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品（生産））
  v_code_key2 := c_x107d_key2_dr_sup_pr;
  SELECT *       INTO g_x107d_dr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費9）
  v_code_key2 := c_x107d_key2_cr_sup_pr;
  SELECT *       INTO g_x107d_cr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

-- 汎用マスタを検索（借方－消耗品（一般））
  v_code_key2 := c_x107d_key2_dr_sup_ge;
  SELECT *       INTO g_x107d_dr_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費10）
  v_code_key2 := c_x107d_key2_cr_sup_ge;
  SELECT *       INTO g_x107d_cr_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定消耗品費（生産））
  v_code_key2 := c_x107d_key2_dr_sp_sup_pr;
  SELECT *       INTO g_x107d_dr_sp_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費11）
  v_code_key2 := c_x107d_key2_cr_sp_sup_pr;
  SELECT *       INTO g_x107d_cr_sp_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;
  -- 汎用マスタを検索（借方－特定消耗品費（一般））
  v_code_key2 := c_x107d_key2_dr_sp_sup_ge;
  SELECT *       INTO g_x107d_dr_sp_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費12）
  v_code_key2 := c_x107d_key2_cr_sp_sup_ge;
  SELECT *       INTO g_x107d_cr_sp_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－雑費（生産））
  v_code_key2 := c_x107d_key2_dr_zap_pr;
  SELECT *       INTO g_x107d_dr_zap_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費13）
  v_code_key2 := c_x107d_key2_cr_zap_pr;
  SELECT *       INTO g_x107d_cr_zap_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－雑費（一般））
  v_code_key2 := c_x107d_key2_dr_zap_ge;
  SELECT *       INTO g_x107d_dr_zap_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費14）
  v_code_key2 := c_x107d_key2_cr_zap_ge;
  SELECT *       INTO g_x107d_cr_zap_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－仮払金）
  v_code_key2 := c_x107d_key2_dr_etc;
  SELECT *       INTO g_x107d_dr_etc
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費15）
  v_code_key2 := c_x107d_key2_cr_etc;
  SELECT *       INTO g_x107d_cr_etc
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－直接材料費（廃棄損））
  v_code_key2 := c_x107d_key2_dr_loss ;
  SELECT *       INTO g_x107d_dr_loss
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費16）
  v_code_key2 := c_x107d_key2_cr_loss;
  SELECT *       INTO g_x107d_cr_loss
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－販売促進費用）
  v_code_key2 := c_x107d_key2_dr_sales ;
  SELECT *       INTO g_x107d_dr_sales
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費17）
  v_code_key2 := c_x107d_key2_cr_sales ;
  SELECT *       INTO g_x107d_cr_sales
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－間接材料費(一般)）
  v_code_key2 := c_x107d_key2_dr_exp_mat_ge;
  SELECT *       INTO g_x107d_dr_exp_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－直接材料費2）
  v_code_key2 := c_x107d_key2_cr_exp_mat_ge;
  SELECT *       INTO g_x107d_cr_exp_mat_ge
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
  タイプ : プロシジャ
  機能   : [入出庫履歴] を更新
  概要   : [入出庫履歴] を更新する。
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
      p_ccn     IN c_c206d.ccn%TYPE
    , p_mas_loc IN c_c206d.mas_loc%TYPE
    , p_rec_iss_no IN c_c206d.rec_iss_no%TYPE
    , p_link_datetime IN VARCHAR2
  )
IS
  v_active_proc     CHAR(30);       -- 実行中プロシージャ名
  v_buffer          VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を設定
  v_active_proc := 'pr_upd_c206d';

  -- 入出庫履歴 を更新
  UPDATE c_c206d
     SET user_alpha2    = p_link_datetime               -- ユーザ英字２（会計連携データ抽出日）
       , lock_date      = TRUNC( SYSDATE)               -- タイムスタンプ日付
       , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS') -- タイムスタンプ時刻
       , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                        -- データ更新日時
       , update_program = c_program_name                -- データ更新元プログラム
       , update_id      = c_resource_id                 -- データ更新元リソース
   WHERE ccn     = p_ccn
     AND mas_loc = p_mas_loc
     AND rec_iss_no = p_rec_iss_no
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
    v_buffer := '入出庫履歴No：' || p_rec_iss_no;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_upd_c206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [振替WF　I/F] を更新
  概要   : [振替WF　I/F] を更新する。
  名前   : pr_upd_c220d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn           : IN  会社コード
    p_mas_loc       : IN  マスタロケーション
    p_rec_iss_no    : IN  入出庫履歴No
    p_link_datetime : IN  連携年月日
*******************************************************************************/
PROCEDURE pr_upd_c220d(
      p_ccn     IN c_c220d.ccn%TYPE
    , p_mas_loc IN c_c220d.mas_loc%TYPE
    , p_rec_iss_no IN c_c220d.rec_iss_no%TYPE
  )
IS
  v_active_proc     CHAR(30);       -- 実行中プロシージャ名
  v_buffer          VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を設定
  v_active_proc := 'pr_upd_c220d';

  -- 入出庫履歴 を更新
  UPDATE c_c220d
     SET account_link_date    =  TRUNC( SYSDATE)        -- 会計連携日付
       , lock_date      = TRUNC( SYSDATE)               -- タイムスタンプ日付
       , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS') -- タイムスタンプ時刻
       , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                        -- データ更新日時
       , update_program = c_program_name                -- データ更新元プログラム
       , update_id      = c_resource_id                 -- データ更新元リソース
   WHERE ccn     = p_ccn
     AND mas_loc = p_mas_loc
     AND rec_iss_no = p_rec_iss_no
  ;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- 更新時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_E0203, c_message_E0203);
    v_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'マスタロケーション：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '振替WF入出庫No：' || p_rec_iss_no;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_upd_c220d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 材料費計上仕訳作成
  概要   : 対象の会社コード、年月で材料費計上仕訳を作成する
  名前   : pr_exp_material_cost
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_date  : IN  処理対象年月日 (YYYYMMDD)
    p_cr_date    : IN  作成日
    p_input_no   : IN OUT 伝票番号
*******************************************************************************/
PROCEDURE pr_exp_material_cost(
    p_ccn         IN  VARCHAR2
  , p_proc_date   IN  VARCHAR2
  , p_cr_date     IN  DATE
  , p_input_no    IN OUT NUMBER
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;      -- 会計連携仕訳情報
  v_account_type_dr     CHAR(1);              -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);              -- 貸借区分（貸方）
  v_amt                 NUMBER(18,3);         -- 金額
  v_x107d_wk_dr         c_x107d%ROWTYPE;      -- 汎用マスタワーク
  v_x107d_wk_cr         c_x107d%ROWTYPE;      -- 汎用マスタワーク
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  v_ins_count           NUMBER(10) := 0;      -- 追加件数
  v_upd_count           NUMBER(10) := 0;      -- 更新件数
  v_ref_vat_amt         NUMBER(18,3);         -- 参考消費税
  v_note                VARCHAR(200);         -- NOTE
  v_note64              VARCHAR(64);          -- NOTE64文字用
  v_keiri_flg           BOOLEAN;              -- 経理部固定フラグ
  v_link_datetime       VARCHAR(12);          -- 連携年月日時分
  v_etc_flg             BOOLEAN;              -- 仮払金判定フラグ
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_exp_material_cost';

  -- 連携年月日時分
  v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');

  -- 材料費計上仕訳を検索する
  FOR rec IN cur_exp_material_cost (
      p_ccn
    , p_proc_date
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 初期設定
    v_keiri_flg := FALSE;
    v_etc_flg := FALSE;

    -- 使用する汎用マスタを判定

    IF rec.data_type = '1' THEN

    -- 振替WF の場合、設定されている勘定科目から仕訳パターンを判定する
      IF    SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_dir_mat.characters_short7, 1, 4) THEN        -- 5001 直接材料費
        v_x107d_wk_dr := g_x107d_dr_dir_mat;
        v_x107d_wk_cr := g_x107d_cr_dir_mat;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_exp_mat_pr.characters_short7, 1, 4) THEN     -- 5334 間接材料費(生産)
        v_x107d_wk_dr := g_x107d_dr_exp_mat_pr;
        v_x107d_wk_cr := g_x107d_cr_exp_mat_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_exp_mat.characters_short7, 1, 4) THEN     -- 5412 特定間接材料費
        v_x107d_wk_dr := g_x107d_dr_sp_exp_mat;
        v_x107d_wk_cr := g_x107d_cr_sp_exp_mat;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_met_pat.characters_short7, 1, 4) THEN        -- 1007 建設仮勘定
        v_x107d_wk_dr := g_x107d_dr_met_pat;
        v_x107d_wk_cr := g_x107d_cr_met_pat;
        v_keiri_flg := TRUE;               -- 経理部ON
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_res_cst_pr.characters_short7, 1, 4) THEN     -- 5322 研究費（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_res_cst_pr;
        v_x107d_wk_cr := g_x107d_cr_res_cst_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_res_cst_ge.characters_short7, 1, 4) THEN     -- 6322 研究費（管理・販売・開発部門）
        v_x107d_wk_dr := g_x107d_dr_res_cst_ge;
        v_x107d_wk_cr := g_x107d_cr_res_cst_ge;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_res_cst_pr.characters_short7, 1, 4) THEN  -- 5322 特定研究費（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_sp_res_cst_pr;
        v_x107d_wk_cr := g_x107d_cr_sp_res_cst_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_res_cst_ge.characters_short7, 1, 4) THEN  -- 6322 特定研究費（管理・販売・開発部門）
        v_x107d_wk_dr := g_x107d_dr_sp_res_cst_ge;
        v_x107d_wk_cr := g_x107d_cr_sp_res_cst_ge;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sup_pr.characters_short7, 1, 4) THEN         -- 5316 消耗品費（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_sup_pr;
          v_x107d_wk_cr := g_x107d_cr_sup_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sup_ge.characters_short7, 1, 4) THEN         -- 6316 消耗品費（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_sup_ge;
          v_x107d_wk_cr := g_x107d_cr_sup_ge;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_sup_pr.characters_short7, 1, 4) THEN      -- 5412 特定消耗品費（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_sp_sup_pr;
          v_x107d_wk_cr := g_x107d_cr_sp_sup_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_sup_ge.characters_short7, 1, 4) THEN      -- 6412 特定消耗品費（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_sp_sup_ge;
          v_x107d_wk_cr := g_x107d_cr_sp_sup_ge;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_zap_pr.characters_short7, 1, 4) THEN         -- 5409 雑費（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_zap_pr;
          v_x107d_wk_cr := g_x107d_cr_zap_pr;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_zap_ge.characters_short7, 1, 4) THEN         -- 6409 雑費（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_zap_ge;
          v_x107d_wk_cr := g_x107d_cr_zap_ge;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_loss.characters_short7, 1, 4) THEN           -- 5012 直接材料費（廃棄損）
          v_x107d_wk_dr := g_x107d_dr_loss;
          v_x107d_wk_cr := g_x107d_cr_loss;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sales.characters_short7, 1, 4) THEN          -- 6410 販売促進費用
          v_x107d_wk_dr := g_x107d_dr_sales;
          v_x107d_wk_cr := g_x107d_cr_sales;
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_exp_mat_ge.characters_short7, 1, 4) THEN     -- 6334 間接材料費(一般)
        v_x107d_wk_dr := g_x107d_dr_exp_mat_ge;
        v_x107d_wk_cr := g_x107d_cr_exp_mat_ge;
      ELSE                                                                  -- 上記以外、仮払金
        v_x107d_wk_dr := g_x107d_dr_etc;
        v_x107d_wk_cr := g_x107d_cr_etc;
        v_keiri_flg := TRUE;               -- 経理部ON
        v_etc_flg := TRUE;                 -- 仮払金ON
      END IF;

    ELSE
    -- 振替WF以外 の場合
      IF rec.agc = c_agc_dir_mat THEN      -- 直接材料費
        v_x107d_wk_dr := g_x107d_dr_dir_mat;
        v_x107d_wk_cr := g_x107d_cr_dir_mat;
      ELSIF rec.agc = c_agc_exp_mat THEN   -- 間接材料費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_exp_mat_pr;
          v_x107d_wk_cr := g_x107d_cr_exp_mat_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_exp_mat_ge;
          v_x107d_wk_cr := g_x107d_cr_exp_mat_ge;
        END IF;
      ELSIF rec.agc = c_agc_sp_exp_mat THEN   -- 特定間接材料費
        v_x107d_wk_dr := g_x107d_dr_sp_exp_mat;
        v_x107d_wk_cr := g_x107d_cr_sp_exp_mat;
      ELSIF rec.agc = c_agc_met_pat THEN   -- 建設仮勘定
        v_x107d_wk_dr := g_x107d_dr_met_pat;
        v_x107d_wk_cr := g_x107d_cr_met_pat;
        v_keiri_flg := TRUE;               -- 経理部ON
      ELSIF rec.agc = c_agc_res_cst THEN   -- 研究費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_res_cst_pr;
          v_x107d_wk_cr := g_x107d_cr_res_cst_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_res_cst_ge;
          v_x107d_wk_cr := g_x107d_cr_res_cst_ge;
        END IF;
      ELSIF rec.agc = c_agc_sp_res_cst THEN   -- 特定研究費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_sp_res_cst_pr;
          v_x107d_wk_cr := g_x107d_cr_sp_res_cst_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_sp_res_cst_ge;
          v_x107d_wk_cr := g_x107d_cr_sp_res_cst_ge;
        END IF;
      ELSIF rec.agc = c_agc_sup THEN   -- 消耗品費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_sup_pr;
          v_x107d_wk_cr := g_x107d_cr_sup_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_sup_ge;
          v_x107d_wk_cr := g_x107d_cr_sup_ge;
        END IF;
      ELSIF rec.agc = c_agc_sp_sup THEN       -- 特定消耗品費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_sp_sup_pr;
          v_x107d_wk_cr := g_x107d_cr_sp_sup_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_sp_sup_ge;
          v_x107d_wk_cr := g_x107d_cr_sp_sup_ge;
        END IF;
      ELSIF rec.agc = c_agc_zap THEN       -- 雑費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
          v_x107d_wk_dr := g_x107d_dr_zap_pr;
          v_x107d_wk_cr := g_x107d_cr_zap_pr;
        ELSE                                           -- 2（管理・販売・開発部門）
          v_x107d_wk_dr := g_x107d_dr_zap_ge;
          v_x107d_wk_cr := g_x107d_cr_zap_ge;
        END IF;
      ELSE                                 -- 上記以外、仮払金
        v_x107d_wk_dr := g_x107d_dr_etc;
        v_x107d_wk_cr := g_x107d_cr_etc;
        v_keiri_flg := TRUE;               -- 経理部ON
        v_etc_flg := TRUE;                 -- 仮払金ON
      END IF;
    END IF;
    -- NOTEの特殊文字変換（会計連携禁止文字変換）
    v_note := '振替Od:' || rtrim(rec.denpyo_no) || 'Itm:' || rtrim(rec.item) || '/' ||
              rtrim(rec.revision)  || ' Nt:'  || rec.note;
    v_note64 := SUBSTRB(v_note,1,64);
    v_note := ' ';
    v_note := v_note64;
    v_note := REPLACE( v_note, '"' , ' ');
    v_note := REPLACE( v_note, '''' , ' ');
    v_note := REPLACE( v_note, '*' , ' ');
    v_note := REPLACE( v_note, chr(9) , ' ');
    v_note := REPLACE( v_note, chr(10) , ' ');
    v_note := REPLACE( v_note, chr(13) , ' ');

    ----------------
    -- 借方の編集
    ----------------

    -- 間接材料の貸借判定
    IF rec.buy_amt >= 0 THEN
      -- 貸借区分（借方）
      v_account_type_dr := c_debit;
      v_account_type_cr := c_credit;
      -- 金額
      v_amt := ROUND( rec.buy_amt, 0);
    ELSE
      -- 貸借区分（貸方 逆仕訳）
      v_account_type_dr := c_credit;
      v_account_type_cr := c_debit;
      -- 金額
      v_amt := ROUND( rec.buy_amt, 0) * -1;
    END IF;

    -- 参考消費税
    v_ref_vat_amt := ROUND( v_amt * rec.vat_rate / 100.000, 0);

    -- レコードを編集
    v_w501d.create_date      := p_cr_date;                                   -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');          -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( rec.posting_date , 'YYYYMMDD');     -- 伝票日付 : 入出庫日付
    v_w501d.journal_note     := NVL( v_x107d_wk_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                           -- 行番号 : 借方で連番
    v_w501d.account_type     := v_account_type_dr;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    IF rec.data_type = '1' AND v_etc_flg = FALSE THEN                         -- ＷＦ、かつ、仮払でない場合
      v_w501d.account_code     := rec.account_title;                           -- 勘定科目コード : 勘定科目
    ELSE
      v_w501d.account_code     := NVL( v_x107d_wk_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    END IF;
    IF v_keiri_flg = TRUE THEN
      v_w501d.department       := NVL( v_x107d_wk_dr.characters_short8, ' ');  -- 会計部門コード : 経理部
    ELSE
      v_w501d.department       := rec.xfer_budget_group;                       -- 会計部門コード : 相手先予算単位コード
    END IF;
    v_w501d.detail           := NVL( v_x107d_wk_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    IF v_etc_flg = TRUE THEN
      v_w501d.summary_extend_1 := NVL( v_x107d_wk_dr.characters_short9, ' ');  -- 集計拡張コード１ : ブランク
    ELSE
      v_w501d.summary_extend_1 := rec.project_cd;                              -- 集計拡張コード１ : プロジェクトコード
    END IF;
    IF v_etc_flg = TRUE THEN
      v_w501d.search_extend_1  := NVL( v_x107d_wk_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    ELSE
      v_w501d.search_extend_1  := rec.approval_no;                             -- 検索拡張コード１ : 決裁番号
    END IF;
    v_w501d.search_extend_2  := NVL( v_x107d_wk_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    IF v_keiri_flg = TRUE THEN
      v_w501d.segment_code     := NVL( v_x107d_wk_dr.characters_short13, ' '); -- セグメントコード : ブランク
    ELSE
      v_w501d.segment_code     := rec.segment_code;                            -- セグメントコード : 賦課部門セグメント対応マスタ．セグメントコード
    END IF;
    v_w501d.payee_vendor     := NVL( v_x107d_wk_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_dr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt;                                       -- 機能通貨発生金額 : 受入合計金額
    v_w501d.ref_vat_amt      := 0;                                           -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := v_note;                                      -- 文字摘要 : NOTE
    v_w501d.contract_no      := NVL( v_x107d_wk_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                         -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                           -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                           -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                         -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                         -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                         -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                         -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                         -- ユーザ英字３
    v_w501d.user_num1        := 0;                                           -- ユーザ数字１
    v_w501d.user_num2        := 0;                                           -- ユーザ数字２
    v_w501d.user_num3        := 0;                                           -- ユーザ数字３
    v_w501d.user_date        := NULL;                                        -- ユーザ日付
    v_w501d.user_time        := ' ';                                         -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');               -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_w501d.insert_program   := c_program_name;                              -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                               -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_w501d.update_program   := c_program_name;                              -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                               -- データ更新元リソース

    -- 間接材料の借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集
    ----------------

    -- レコードを編集
    v_w501d.create_date      := p_cr_date;                                   -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(p_input_no, 'FM00000000');           -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( rec.posting_date , 'YYYYMMDD');     -- 伝票日付 : 入出庫日付
    v_w501d.journal_note     := NVL( v_x107d_wk_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                           -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_cr;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                            -- 会計部門コード : 出庫元予算単位
    v_w501d.detail           := NVL( v_x107d_wk_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_wk_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_wk_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_wk_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_cr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( v_x107d_wk_cr.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( v_x107d_wk_cr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt;                                       -- 機能通貨発生金額 : 合計金額
    v_w501d.ref_vat_amt      := 0;                                           -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_wk_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_wk_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                         -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                           -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                           -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                         -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                         -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                         -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                         -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                         -- ユーザ英字３
    v_w501d.user_num1        := 0;                                           -- ユーザ数字１
    v_w501d.user_num2        := 0;                                           -- ユーザ数字２
    v_w501d.user_num3        := 0;                                           -- ユーザ数字３
    v_w501d.user_date        := NULL;                                        -- ユーザ日付
    v_w501d.user_time        := ' ';                                         -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                             -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');               -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
    v_w501d.insert_program   := c_program_name;                              -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                               -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
    v_w501d.update_program   := c_program_name;                              -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                               -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -------------------------
    -- 入出庫履歴 を更新
    -------------------------
    pr_upd_c206d( rec.ccn, rec.mas_loc, rec.rec_iss_no, v_link_datetime);


    -------------------------
    -- 振替WF I/F を更新
    -------------------------
    IF rec.data_type = '1' THEN  -- 振替WFの場合

       pr_upd_c220d( rec.ccn, rec.mas_loc, rec.rec_iss_no);

    END IF;

    -- 更新件数
    v_upd_count := v_upd_count + 1;

    -- 入力番号をカウントアップ
    p_input_no := p_input_no + 1;

  END LOOP;


  -- 処理結果ログ出力
  g_buffer := '材料費計上仕訳（間接材料費分） 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報（間接材料費分） 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '入出庫履歴 更新件数：' || TO_CHAR( v_upd_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '材料費計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_exp_material_cost;


END C_F1112Q;
/
