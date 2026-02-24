CREATE OR REPLACE PACKAGE GLOVIA.C_F1113Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 他勘定振替仕訳バッチ
  概要   : 他勘定振替仕訳情報を作成する。
  名前   : C_F1113Q
  履歴   :
    2015-04-10  FW)MAEDA  新規作成  V1.000
*******************************************************************************/

  -- 他勘定振替仕訳処理
  FUNCTION fn_f1113q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_date         IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1113Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1113Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1113Q';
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
  -- マスタチェックエラー
  c_messageid_E0263         CONSTANT VARCHAR2(5) := 'E0263';
  c_message_E0263           CONSTANT VARCHAR2(100) := '会計連携処理で必要なマスタが存在しません。';
  -- 入出庫履歴更新エラー
  c_messageid_E0202          CONSTANT VARCHAR2(5) := 'E0202';
  c_message_E0202            CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の更新でエラーが発生しました。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_ret_code_master_err     CONSTANT NUMBER(3)   := 101;      -- 異常終了（マスタなし）

  c_debit                   CONSTANT VARCHAR2(1) := '0';      -- 借方
  c_credit                  CONSTANT VARCHAR2(1) := '1';      -- 貸方

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'

  c_x107d_key1               CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                                   -- 汎用マスタ検索キー１
  c_x107d_key2_dr_res_pr        CONSTANT VARCHAR2(3) := '301';   -- 汎用マスタ検索キー２（借方－研究費(生産)）
  c_x107d_key2_cr_res_mat_pr    CONSTANT VARCHAR2(3) := '302';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   1-1）
  c_x107d_key2_cr_res_lab_pr    CONSTANT VARCHAR2(3) := '303';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   1-2）
  c_x107d_key2_cr_res_ind_pr    CONSTANT VARCHAR2(3) := '304';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 1-3）
  c_x107d_key2_dr_res_ge        CONSTANT VARCHAR2(3) := '305';   -- 汎用マスタ検索キー２（借方－研究費(一般)）
  c_x107d_key2_cr_res_mat_ge    CONSTANT VARCHAR2(3) := '306';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   2-1）
  c_x107d_key2_cr_res_lab_ge    CONSTANT VARCHAR2(3) := '307';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   2-2）
  c_x107d_key2_cr_res_ind_ge    CONSTANT VARCHAR2(3) := '308';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 2-3）
  c_x107d_key2_dr_sp_res_pr     CONSTANT VARCHAR2(3) := '309';   -- 汎用マスタ検索キー２（借方－特定研究費(生産)）
  c_x107d_key2_cr_sp_res_mat_pr CONSTANT VARCHAR2(3) := '310';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   3-1）
  c_x107d_key2_cr_sp_res_lab_pr CONSTANT VARCHAR2(3) := '311';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   3-2）
  c_x107d_key2_cr_sp_res_ind_pr CONSTANT VARCHAR2(3) := '312';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 3-3）
  c_x107d_key2_dr_sp_res_ge     CONSTANT VARCHAR2(3) := '313';   -- 汎用マスタ検索キー２（借方－特定研究費(一般)）
  c_x107d_key2_cr_sp_res_mat_ge CONSTANT VARCHAR2(3) := '314';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   4-1）
  c_x107d_key2_cr_sp_res_lab_ge CONSTANT VARCHAR2(3) := '315';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   4-2）
  c_x107d_key2_cr_sp_res_ind_ge CONSTANT VARCHAR2(3) := '316';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 4-3）
  c_x107d_key2_dr_met           CONSTANT VARCHAR2(3) := '317';   -- 汎用マスタ検索キー２（借方－建設仮勘定）
  c_x107d_key2_cr_met_mat       CONSTANT VARCHAR2(3) := '318';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   5-1）
  c_x107d_key2_cr_met_lab       CONSTANT VARCHAR2(3) := '319';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   5-2）
  c_x107d_key2_cr_met_ind       CONSTANT VARCHAR2(3) := '320';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 5-3）
  c_x107d_key2_dr_sup_pr        CONSTANT VARCHAR2(3) := '321';   -- 汎用マスタ検索キー２（借方－消耗品費(生産)）
  c_x107d_key2_cr_sup_mat_pr    CONSTANT VARCHAR2(3) := '322';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   6-1）
  c_x107d_key2_cr_sup_lab_pr    CONSTANT VARCHAR2(3) := '323';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   6-2）
  c_x107d_key2_cr_sup_ind_pr    CONSTANT VARCHAR2(3) := '324';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 6-3）
  c_x107d_key2_dr_sup_ge        CONSTANT VARCHAR2(3) := '325';   -- 汎用マスタ検索キー２（借方－消耗品費(一般)）
  c_x107d_key2_cr_sup_mat_ge    CONSTANT VARCHAR2(3) := '326';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   7-1）
  c_x107d_key2_cr_sup_lab_ge    CONSTANT VARCHAR2(3) := '327';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   7-2）
  c_x107d_key2_cr_sup_ind_ge    CONSTANT VARCHAR2(3) := '328';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 7-3）
  c_x107d_key2_dr_sp_sup_pr     CONSTANT VARCHAR2(3) := '329';   -- 汎用マスタ検索キー２（借方－特定消耗品費(生産)）
  c_x107d_key2_cr_sp_sup_mat_pr CONSTANT VARCHAR2(3) := '330';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   8-1）
  c_x107d_key2_cr_sp_sup_lab_pr CONSTANT VARCHAR2(3) := '331';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   8-2）
  c_x107d_key2_cr_sp_sup_ind_pr CONSTANT VARCHAR2(3) := '332';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 8-3）
  c_x107d_key2_dr_sp_sup_ge     CONSTANT VARCHAR2(3) := '333';   -- 汎用マスタ検索キー２（借方－特定消耗品費(一般)）
  c_x107d_key2_cr_sp_sup_mat_ge CONSTANT VARCHAR2(3) := '334';   -- 汎用マスタ検索キー２（貸方－標準直接材料費   9-1）
  c_x107d_key2_cr_sp_sup_lab_ge CONSTANT VARCHAR2(3) := '335';   -- 汎用マスタ検索キー２（貸方－標準直接労務費   9-2）
  c_x107d_key2_cr_sp_sup_ind_ge CONSTANT VARCHAR2(3) := '336';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費 9-3）
  c_x107d_key2_dr_exp_pr        CONSTANT VARCHAR2(3) := '337';   -- 汎用マスタ検索キー２（借方－間接材料費(生産)）
  c_x107d_key2_cr_exp_mat_pr    CONSTANT VARCHAR2(3) := '338';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  10-1）
  c_x107d_key2_cr_exp_lab_pr    CONSTANT VARCHAR2(3) := '339';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  10-2）
  c_x107d_key2_cr_exp_ind_pr    CONSTANT VARCHAR2(3) := '340';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費10-3）
  c_x107d_key2_dr_sp_exp        CONSTANT VARCHAR2(3) := '341';   -- 汎用マスタ検索キー２（借方－特定間接材料費）
  c_x107d_key2_cr_sp_exp_mat    CONSTANT VARCHAR2(3) := '342';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  11-1）
  c_x107d_key2_cr_sp_exp_lab    CONSTANT VARCHAR2(3) := '343';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  11-2）
  c_x107d_key2_cr_sp_exp_ind    CONSTANT VARCHAR2(3) := '344';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費11-3）
  c_x107d_key2_dr_dir_mat       CONSTANT VARCHAR2(3) := '345';   -- 汎用マスタ検索キー２（借方－標準直接材料費）
  c_x107d_key2_dr_dir_lab       CONSTANT VARCHAR2(3) := '346';   -- 汎用マスタ検索キー２（借方－標準直接労務費）
  c_x107d_key2_dr_dir_ind       CONSTANT VARCHAR2(3) := '347';   -- 汎用マスタ検索キー２（借方－標準直製造間接費）
  c_x107d_key2_cr_dir_mat       CONSTANT VARCHAR2(3) := '348';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  12-1）
  c_x107d_key2_cr_dir_lab       CONSTANT VARCHAR2(3) := '349';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  12-2）
  c_x107d_key2_cr_dir_ind       CONSTANT VARCHAR2(3) := '350';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費12-3）
  c_x107d_key2_dr_zap_pr        CONSTANT VARCHAR2(3) := '351';   -- 汎用マスタ検索キー２（借方－雑費(生産)）
  c_x107d_key2_cr_zap_mat_pr    CONSTANT VARCHAR2(3) := '352';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  13-1）
  c_x107d_key2_cr_zap_lab_pr    CONSTANT VARCHAR2(3) := '353';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  13-2）
  c_x107d_key2_cr_zap_ind_pr    CONSTANT VARCHAR2(3) := '354';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費13-3）
  c_x107d_key2_dr_zap_ge        CONSTANT VARCHAR2(3) := '355';   -- 汎用マスタ検索キー２（借方－雑費(一般)）
  c_x107d_key2_cr_zap_mat_ge    CONSTANT VARCHAR2(3) := '356';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  14-1）
  c_x107d_key2_cr_zap_lab_ge    CONSTANT VARCHAR2(3) := '357';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  14-2）
  c_x107d_key2_cr_zap_ind_ge    CONSTANT VARCHAR2(3) := '358';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費14-3）
  c_x107d_key2_dr_etc           CONSTANT VARCHAR2(3) := '359';   -- 汎用マスタ検索キー２（借方－仮払金）
  c_x107d_key2_cr_etc_mat       CONSTANT VARCHAR2(3) := '360';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  15-1）
  c_x107d_key2_cr_etc_lab       CONSTANT VARCHAR2(3) := '361';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  15-2）
  c_x107d_key2_cr_etc_ind       CONSTANT VARCHAR2(3) := '362';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費15-3）
  c_x107d_key2_dr_sample        CONSTANT VARCHAR2(3) := '363';   -- 汎用マスタ検索キー２（借方－品質抜取）
  c_x107d_key2_cr_sample_mat    CONSTANT VARCHAR2(3) := '364';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  16-1）
  c_x107d_key2_cr_sample_lab    CONSTANT VARCHAR2(3) := '365';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  16-2）
  c_x107d_key2_cr_sample_ind    CONSTANT VARCHAR2(3) := '366';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費16-3）
  c_x107d_key2_dr_sales         CONSTANT VARCHAR2(3) := '367';   -- 汎用マスタ検索キー２（借方－販売促進費用）
  c_x107d_key2_cr_sales_mat     CONSTANT VARCHAR2(3) := '368';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  17-1）
  c_x107d_key2_cr_sales_lab     CONSTANT VARCHAR2(3) := '369';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  17-2）
  c_x107d_key2_cr_sales_ind     CONSTANT VARCHAR2(3) := '370';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費17-3）
  c_x107d_key2_dr_exp_ge        CONSTANT VARCHAR2(3) := '371';   -- 汎用マスタ検索キー２（借方－間接材料費(一般)）
  c_x107d_key2_cr_exp_mat_ge    CONSTANT VARCHAR2(3) := '372';   -- 汎用マスタ検索キー２（貸方－標準直接材料費  18-1）
  c_x107d_key2_cr_exp_lab_ge    CONSTANT VARCHAR2(3) := '373';   -- 汎用マスタ検索キー２（貸方－標準直接労務費  18-2）
  c_x107d_key2_cr_exp_ind_ge    CONSTANT VARCHAR2(3) := '374';   -- 汎用マスタ検索キー２（貸方－標準直製造間接費18-3）

  c_x107d_key2_dr_dir_mat_wf    CONSTANT VARCHAR2(3) := '901';   -- 汎用マスタ検索キー２（借方－直接材料費 WF判定用）

  c_reason_S101                 CONSTANT VARCHAR2(4) := 'S101';   -- 理由コード（研究費）
  c_reason_S201                 CONSTANT VARCHAR2(4) := 'S201';   -- 理由コード（研究費）
  c_reason_S102                 CONSTANT VARCHAR2(4) := 'S102';   -- 理由コード（研究費）
  c_reason_S202                 CONSTANT VARCHAR2(4) := 'S202';   -- 理由コード（研究費）
  c_reason_S103                 CONSTANT VARCHAR2(4) := 'S103';   -- 理由コード（間接材料費）
  c_reason_S203                 CONSTANT VARCHAR2(4) := 'S203';   -- 理由コード（間接材料費）
  c_reason_S104                 CONSTANT VARCHAR2(4) := 'S104';   -- 理由コード（建設仮勘定）
  c_reason_S204                 CONSTANT VARCHAR2(4) := 'S204';   -- 理由コード（建設仮勘定）
  c_reason_S105                 CONSTANT VARCHAR2(4) := 'S105';   -- 理由コード（消耗品費）
  c_reason_S205                 CONSTANT VARCHAR2(4) := 'S205';   -- 理由コード（消耗品費）
  c_reason_S106                 CONSTANT VARCHAR2(4) := 'S106';   -- 理由コード（仮払金）
  c_reason_S206                 CONSTANT VARCHAR2(4) := 'S206';   -- 理由コード（仮払金）
  c_reason_S107                 CONSTANT VARCHAR2(4) := 'S107';   -- 理由コード（直接材料費）
  c_reason_S207                 CONSTANT VARCHAR2(4) := 'S207';   -- 理由コード（直接材料費）
  c_reason_S108                 CONSTANT VARCHAR2(4) := 'S108';   -- 理由コード（特定間接材料費）
  c_reason_S208                 CONSTANT VARCHAR2(4) := 'S208';   -- 理由コード（特定間接材料費）
  c_reason_S109                 CONSTANT VARCHAR2(4) := 'S109';   -- 理由コード（特定消耗品費）
  c_reason_S209                 CONSTANT VARCHAR2(4) := 'S209';   -- 理由コード（特定消耗品費）
  c_reason_S110                 CONSTANT VARCHAR2(4) := 'S110';   -- 理由コード（特定研究費）
  c_reason_S210                 CONSTANT VARCHAR2(4) := 'S210';   -- 理由コード（特定研究費）
  c_reason_S111                 CONSTANT VARCHAR2(4) := 'S111';   -- 理由コード（雑費）
  c_reason_S211                 CONSTANT VARCHAR2(4) := 'S211';   -- 理由コード（雑費）

  c_product_dep                 CONSTANT VARCHAR2(1) := '1';     -- 生産関連部門

  c_data_type                   CONSTANT VARCHAR2(10) := 'ISSU'; -- データ種別＝ISSU（他勘定振替）

  c_proc_type                   CONSTANT VARCHAR2(10) := 'E_TRANSFER';   -- 処理種別＝'E_TRANSFER'

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- マスタ存在チェックカーソル
  CURSOR cur_master_check(
      x_ccn         VARCHAR2
    , x_proc_date   VARCHAR2
  )
  IS
    SELECT zrec.ccn        -- 会社コード
         , zrec.ym         -- 年月
         , zrec.item       -- 品番
         , zrec.revision   -- 版数
      FROM ( SELECT c206.ccn                                      -- 会社コード
                  , TO_CHAR( c206.posting_date, 'YYYYMM' ) AS ym  -- 年月
                  , c206.item                                     -- 品番
                  , c206.revision                                 -- 版数
                  , c_f1199q.fn_get_cost_f103( c206.ccn
                                             , c206.item
                                             , c206.revision
                                             , c206.posting_date
                                             , 1) AS cost
               FROM c_c206d c206
                     INNER JOIN mas_loc    masloc       -- <マスターロケーション>
                             ON c206.ccn      = masloc.ccn
                            AND c206.mas_loc  = masloc.mas_loc
                     INNER JOIN itccnadd    itcad      -- <品目マスタ追加情報>
                             ON c206.ccn      = itcad.ccn
                            AND c206.item     = itcad.item
                            AND c206.revision = itcad.revision
                     LEFT OUTER JOIN c_c220d c220
                             ON c206.ccn        = c220.ccn
                            AND c206.rec_iss_no = c220.rec_iss_no
              WHERE c206.ccn       = x_ccn
--                AND (   (     SUBSTR( c206.user_alpha1, 1, 2) = ' Y'
                AND (   (     c206.user_alpha1 >= ' Y'              --(性能改善のため判定条件変更）
                          AND c220.proc_type = c_proc_type
                          AND c220.acc_recognize_date IS NOT NULL
                          AND C220.reason <> 'S4WF'                 -- 移動TRN以外
                        )
                       OR
                        (     SUBSTR( c206.user_alpha1, 1, 2) <> ' Y'
                            AND (    c206.reason like 'S1%'
                                  OR c206.reason like 'S2%'
                                 )
                        )
                    )
                AND (    c206.user_alpha2 IS NULL
                      OR SUBSTR( c206.user_alpha2, 1, 1) = ' '
                    )                                          -- ユーザ英字２（会計連携データ抽出日）
                AND TRUNC( c206.posting_date) <= TO_DATE( x_proc_date , 'YYYYMMDD')
           ) zrec
     WHERE zrec.cost IS NULL
  ;

  -- [peve入出庫履歴] から他勘定振替を検索するカーソル
  CURSOR cur_other_accounts(
      x_ccn        VARCHAR2
    , x_proc_date  VARCHAR2
    )
  IS
    SELECT zrec.data_type                                    -- データ種別（1:振替WF / 2:振替WF以外 ）
         , zrec.ccn                                          -- 会社コード
         , zrec.rec_iss_no                                   --入出庫履歴No
         , zrec.posting_date                                 -- 入出庫日
         , zrec.mas_loc                                      -- マスターロケーション
         , zrec.budget_group                                 -- 予算単位
         , zrec.xfer_budget_group                            -- 相手予算単位
         , zrec.reason                                       -- 理由（勘定科目）
         , zrec.item                                         -- 品番
         , zrec.revision                                     -- 版数
         , zrec.peve_order_num   AS denpyo_no                -- 伝票番号
         , CEIL( zrec.std_cst1 * zrec.stock_qty )
             * CASE zrec.in_out_code
               WHEN  3 THEN  1
               WHEN  4 THEN  1
                       ELSE -1
               END
             AS std_amt1                                     -- 標準金額（材料費）
         , CEIL( zrec.std_cst2 * zrec.stock_qty )
             * CASE zrec.in_out_code
               WHEN  3 THEN  1
               WHEN  4 THEN  1
                       ELSE -1
               END
             AS std_amt2                                     -- 標準金額（労務費）
         , CEIL( zrec.std_cst3 * zrec.stock_qty )
             * CASE zrec.in_out_code
               WHEN  3 THEN  1
               WHEN  4 THEN  1
                       ELSE -1
               END
             AS std_amt3                                     -- 標準金額（間接費）
         , NVL(usgm.segment_code , ' ') AS segment_code      -- セグメントコード
         , CASE
             WHEN zrec.data_type = '1'
             THEN zrec.approval_no_220
             ELSE zrec.approval_no_206
             END
             AS approval_no                                  -- 決裁番号
         , CASE
             WHEN zrec.data_type = '1'
             THEN zrec.project_cd_220
             ELSE zrec.project_cd_206
             END
             AS project_cd                                   -- プロジェクトコード
         , zrec.note                                         -- NOTE
         , NVL(uchg.attribute1, ' ')   AS dep                -- 属性1（部門種別）
         , zrec.account_title                                -- 勘定科目
      FROM ( SELECT CASE
                      WHEN SUBSTR( c206.user_alpha1, 1, 2) = ' Y'
                      THEN '1'
                      ELSE '2'
                      END
                      AS data_type                     -- データ種類
                  , c206.ccn                           -- 会社コード
                  , c206.rec_iss_no                    --入出庫履歴No
                  , c206.posting_date                  -- 入出庫日
                  , c206.item                          -- 品番
                  , c206.revision                      -- 版数
                  , c206.peve_order_num                -- 伝票番号
                  , c206.mas_loc                       -- マスターロケーション
                  , c206.move_tkt_num                  -- 移動チケット番号
                  , c206.note                          -- NOTE
                  , NVL( c206.xfer_budget_group, ' ')
                     AS xfer_budget_group              -- 相手予算単位
                  , NVL( c206.budget_group, ' ')
                     AS budget_group                   -- 出庫元予算単位
                  , c220.xfer_project_cd
                      AS project_cd_220                -- C220 プロジェクトコード
                  , CASE NVL( x107.ap_project_cd, ' ')
                      WHEN ' ' THEN NVL( c206.xfer_project_cd, ' ')
                               ELSE x107.ap_project_cd
                      END
                      AS project_cd_206                -- C206 プロジェクトコード
                  , c220.xfer_approval_no              -- 相手先決裁番号
                      AS approval_no_220               -- C220 決裁番号
                  , SUBSTRB(c206.user_alpha3,1,10)     -- ユーザー文字３（決裁番号）
                      AS approval_no_206               -- C206 決裁番号
                  , c206.reason                        -- 理由
                  , c220.account_title                 -- 勘定科目コード
                  , c206.in_out_code                   -- 入出力区分
                  , c206.stock_qty                     -- 在庫数量
                  , NVL(c_f1199q.fn_get_cost_f103( c206.ccn
                                                 , c206.item
                                                 , c206.revision
                                                 , c206.posting_date
                                                 , 1),0)
                    AS std_cst1                  -- 標準金額（材料費）
                  , NVL(c_f1199q.fn_get_cost_f103( c206.ccn
                                                 , c206.item
                                                 , c206.revision
                                                 , c206.posting_date
                                                 , 4),0)
                    AS std_cst2                  -- 標準金額（労務費）
                  , NVL(c_f1199q.fn_get_cost_f103( c206.ccn
                                                 , c206.item
                                                 , c206.revision
                                                 , c206.posting_date
                                                 , 12),0)
                    AS std_cst3                  -- 標準金額（間接費）
               FROM c_c206d c206
                     INNER JOIN mas_loc    masloc       -- <マスターロケーション>
                             ON c206.ccn      = masloc.ccn
                            AND c206.mas_loc  = masloc.mas_loc
                     INNER JOIN itccnadd    itcad      -- <品目マスタ追加情報>
                             ON c206.ccn      = itcad.ccn
                            AND c206.item     = itcad.item
                            AND c206.revision = itcad.revision
                     LEFT OUTER JOIN c_c220d c220
                             ON c206.ccn        = c220.ccn
                            AND c206.rec_iss_no = c220.rec_iss_no
                     LEFT OUTER JOIN ( SELECT SUBSTR( code_key2, 1, 5) AS project_cd
                                            , characters_short1        AS ap_project_cd -- <会計プロジェクトコード>
                                         FROM c_x107d
                                        WHERE ccn       = x_ccn
                                          AND mas_loc   = 'ALL'
                                          AND code_key1 = 'PEVE_PROJECT'
                                     ) x107                                   -- <汎用マスタ>
                             ON c206.xfer_project_cd = x107.project_cd
              WHERE c206.ccn       = x_ccn
--                AND (   (     SUBSTR( c206.user_alpha1, 1, 2) = ' Y'-- WF連携 TRN
                AND (   (     c206.user_alpha1 >= ' Y'                 --(性能改善のため判定条件変更）
                          AND c220.proc_type = c_proc_type
                          AND c220.acc_recognize_date IS NOT NULL
                          AND C220.reason <> 'S4WF'                 -- 移動TRN以外
                         )
                       OR
                        (     SUBSTR( c206.user_alpha1, 1, 2) <> ' Y'
                          AND (    c206.reason like 'S1%'
                                OR c206.reason like 'S2%'
                               )
                        )
                    )
                AND (    c206.user_alpha2 IS NULL
                      OR SUBSTR( c206.user_alpha2, 1, 1) = ' '
                    )                                          -- ユーザ英字２（会計連携データ抽出日）
                AND TRUNC( c206.posting_date) <= TO_DATE( x_proc_date , 'YYYYMMDD')
           ) zrec
           LEFT OUTER JOIN use_mst_charge_01_a        uchg          -- <賦課部門マスタ>（予算単位）
                   ON zrec.xfer_budget_group = uchg.code
           LEFT OUTER JOIN use_mst_segment_mapping_a  usgm          -- <賦課部門マスタ>（相手予算単位）
                   ON zrec.xfer_budget_group = usgm.charge_code
           LEFT OUTER JOIN c_a120d  c120
                   ON SUBSTR(zrec.budget_group,1,3) = c120.div_dtl_no
                  AND div_no = 'W01001'
           LEFT OUTER JOIN use_mst_segment_mapping_a  usgx          -- <賦課部門セグメント対応マスタ>（相手予算単位）
                   ON c120.free_alpha1 = usgx.charge_code
     ORDER BY
           zrec.posting_date
         , zrec.mas_loc
         , zrec.rec_iss_no
         , zrec.move_tkt_num
    ;


  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                 VARCHAR2(1024);         -- 作業領域
  g_x107d_dr_res_pr        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－研究費（生産））
  g_x107d_cr_res_mat_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   1-1）
  g_x107d_cr_res_lab_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   1-2）
  g_x107d_cr_res_ind_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 1-3）
  g_x107d_dr_res_ge        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－研究費（一般））
  g_x107d_cr_res_mat_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   2-1）
  g_x107d_cr_res_lab_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   2-2）
  g_x107d_cr_res_ind_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 2-3）
  g_x107d_dr_sp_res_pr     c_x107d%ROWTYPE;        -- 汎用マスタ（借方－特定研究費(生産)）
  g_x107d_cr_sp_res_mat_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   3-1）
  g_x107d_cr_sp_res_lab_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   3-2）
  g_x107d_cr_sp_res_ind_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 3-3）
  g_x107d_dr_sp_res_ge     c_x107d%ROWTYPE;        -- 汎用マスタ（借方－特定研究費(一般)）
  g_x107d_cr_sp_res_mat_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   4-1）
  g_x107d_cr_sp_res_lab_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   4-2）
  g_x107d_cr_sp_res_ind_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 4-3）
  g_x107d_dr_met           c_x107d%ROWTYPE;        -- 汎用マスタ（借方－建設仮勘定）
  g_x107d_cr_met_mat       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   5-1）
  g_x107d_cr_met_lab       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   5-2）
  g_x107d_cr_met_ind       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 5-3）
  g_x107d_dr_sup_pr        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－消耗品費(生産)）
  g_x107d_cr_sup_mat_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   6-1）
  g_x107d_cr_sup_lab_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   6-2）
  g_x107d_cr_sup_ind_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 6-3）
  g_x107d_dr_sup_ge        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－消耗品費(一般)）
  g_x107d_cr_sup_mat_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   7-1）
  g_x107d_cr_sup_lab_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   7-2）
  g_x107d_cr_sup_ind_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 7-3）
  g_x107d_dr_sp_sup_pr     c_x107d%ROWTYPE;        -- 汎用マスタ（借方－特定消耗品費(生産)）
  g_x107d_cr_sp_sup_mat_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   8-1）
  g_x107d_cr_sp_sup_lab_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   8-2）
  g_x107d_cr_sp_sup_ind_pr c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 8-3）
  g_x107d_dr_sp_sup_ge     c_x107d%ROWTYPE;        -- 汎用マスタ（借方－特定消耗品費(一般)）
  g_x107d_cr_sp_sup_mat_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費   9-1）
  g_x107d_cr_sp_sup_lab_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費   9-2）
  g_x107d_cr_sp_sup_ind_ge c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費 9-3）
  g_x107d_dr_exp_pr        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－間接材料費(生産)）
  g_x107d_cr_exp_mat_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  10-1）
  g_x107d_cr_exp_lab_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  10-2）
  g_x107d_cr_exp_ind_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費10-3）
  g_x107d_dr_sp_exp        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－特定間接材料費）
  g_x107d_cr_sp_exp_mat    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  11-1）
  g_x107d_cr_sp_exp_lab    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  11-2）
  g_x107d_cr_sp_exp_ind    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費11-3）
  g_x107d_dr_dir_mat       c_x107d%ROWTYPE;        -- 汎用マスタ（借方－標準直接材料費）
  g_x107d_dr_dir_lab       c_x107d%ROWTYPE;        -- 汎用マスタ（借方－標準直接労務費）
  g_x107d_dr_dir_ind       c_x107d%ROWTYPE;        -- 汎用マスタ（借方－標準直製造間接費）
  g_x107d_cr_dir_mat       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  12-1）
  g_x107d_cr_dir_lab       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  12-2）
  g_x107d_cr_dir_ind       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費12-3）
  g_x107d_dr_zap_pr        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－雑費(生産)）
  g_x107d_cr_zap_mat_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  13-1）
  g_x107d_cr_zap_lab_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  13-2）
  g_x107d_cr_zap_ind_pr    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費13-3）
  g_x107d_dr_zap_ge        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－雑費(一般)）
  g_x107d_cr_zap_mat_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（借方－標準直接材料費  14-1）
  g_x107d_cr_zap_lab_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  14-2）
  g_x107d_cr_zap_ind_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費14-3）
  g_x107d_dr_etc           c_x107d%ROWTYPE;        -- 汎用マスタ（借方－仮払金）
  g_x107d_cr_etc_mat       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  15-1）
  g_x107d_cr_etc_lab       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  15-2）
  g_x107d_cr_etc_ind       c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費15-3）
  g_x107d_dr_sample        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－品質抜取）
  g_x107d_cr_sample_mat    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  16-1）
  g_x107d_cr_sample_lab    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  16-2）
  g_x107d_cr_sample_ind    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費16-3）
  g_x107d_dr_sales         c_x107d%ROWTYPE;        -- 汎用マスタ（借方－販売促進費用）
  g_x107d_cr_sales_mat     c_x107d%ROWTYPE;        -- 汎用マスタ（借方－標準直接材料費  17-1）
  g_x107d_cr_sales_lab     c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  17-2）
  g_x107d_cr_sales_ind     c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費17-3）
  g_x107d_dr_exp_ge        c_x107d%ROWTYPE;        -- 汎用マスタ（借方－間接材料費(一般)）
  g_x107d_cr_exp_mat_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接材料費  18-1）
  g_x107d_cr_exp_lab_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直接労務費  18-2）
  g_x107d_cr_exp_ind_ge    c_x107d%ROWTYPE;        -- 汎用マスタ（貸方－標準直製造間接費18-3）

  g_x107d_dr_dir_mat_wf    c_x107d%ROWTYPE;        -- 汎用マスタ（借方－直接材料費 WF判定用）


  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- マスタ存在チェック処理
  FUNCTION fn_master_check(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    );

  -- [peve入出庫履歴]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_other_accounts(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    );

  -- 入出庫履歴更新
  PROCEDURE pr_upd_c206d(
      p_ccn     IN c_c206d.ccn%TYPE
    , p_mas_loc IN c_c206d.mas_loc%TYPE
    , p_rec_iss_no IN c_c206d.rec_iss_no%TYPE
    , p_link_datetime IN VARCHAR2
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 材料費計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1113q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    proc_date          : IN  処理対象年月日 (YYYYMMDD) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1113q_main(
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
  g_active_proc := 'fn_f1113q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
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

END fn_f1113q_main;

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

  v_peve_month          VARCHAR2(6);              -- peve業務年月
  v_proc_date           VARCHAR2(8);              -- 処理対象年月日 (YYYYMMDD)
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret                 NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理年月を設定
  IF p_proc_date IS NULL THEN
    -- システム日付の前月
    v_proc_date := TO_CHAR(SYSDATE, 'YYYYMMDD');
  ELSE
    -- 処理年月を設定
    v_proc_date := p_proc_date;
  END IF;

  -- 処理年月をログ出力
  g_buffer := '【処理年月】' || v_proc_date;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 汎用マスタを取得する
  pr_get_x107d( p_ccn);

  -- マスタの存在チェックを行い、未存在データが存在すれば警告終了する
  v_ret := fn_master_check( p_ccn, v_proc_date);
  IF v_ret = c_ret_code_master_err THEN
    g_active_proc := v_save_active_proc;
    RETURN v_ret;
  END IF;

  -- [入庫履歴データ]を検索して、[会計連携仕訳情報]に追加
  pr_other_accounts( p_ccn, v_proc_date);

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
  v_save_active_proc := g_active_proc ;
  g_active_proc := 'pr_get_x107d';

  -- 汎用マスタを検索（借方－研究費（生産））
  v_code_key2 := c_x107d_key2_dr_res_pr ;
  SELECT *       INTO g_x107d_dr_res_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

 -- 汎用マスタ検索（貸方－標準直接材料費   1-1）
  v_code_key2 := c_x107d_key2_cr_res_mat_pr ;
  SELECT *       INTO g_x107d_cr_res_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

 -- 汎用マスタ（貸方－標準直接労務費   1-2）
  v_code_key2 := c_x107d_key2_cr_res_lab_pr ;
  SELECT *       INTO g_x107d_cr_res_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタ（貸方－標準直製造間接費 1-3）
  v_code_key2 := c_x107d_key2_cr_res_ind_pr ;
  SELECT *       INTO g_x107d_cr_res_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－研究費（一般））
  v_code_key2 := c_x107d_key2_dr_res_ge ;
  SELECT *       INTO g_x107d_dr_res_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接材料費   2-1）
  v_code_key2 := c_x107d_key2_cr_res_mat_ge ;
  SELECT *       INTO g_x107d_cr_res_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費   2-2）
  v_code_key2 := c_x107d_key2_cr_res_lab_ge ;
  SELECT *       INTO g_x107d_cr_res_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 2-3）
  v_code_key2 := c_x107d_key2_cr_res_ind_ge ;
  SELECT *       INTO g_x107d_cr_res_ind_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定研究費(生産)）
  v_code_key2 := c_x107d_key2_dr_sp_res_pr ;
  SELECT *       INTO g_x107d_dr_sp_res_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 3-1）
  v_code_key2 := c_x107d_key2_cr_sp_res_mat_pr ;
  SELECT *       INTO g_x107d_cr_sp_res_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 3-2）
  v_code_key2 := c_x107d_key2_cr_sp_res_lab_pr ;
  SELECT *       INTO g_x107d_cr_sp_res_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 3-3）
  v_code_key2 := c_x107d_key2_cr_sp_res_ind_pr ;
  SELECT *       INTO g_x107d_cr_sp_res_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定研究費(一般)）
  v_code_key2 := c_x107d_key2_dr_sp_res_ge ;
  SELECT *       INTO g_x107d_dr_sp_res_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 4-1）
  v_code_key2 := c_x107d_key2_cr_sp_res_mat_ge ;
  SELECT *       INTO g_x107d_cr_sp_res_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 4-2）
  v_code_key2 := c_x107d_key2_cr_sp_res_lab_ge ;
  SELECT *       INTO g_x107d_cr_sp_res_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 4-3）
  v_code_key2 := c_x107d_key2_cr_sp_res_ind_ge ;
  SELECT *       INTO g_x107d_cr_sp_res_ind_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建設仮勘定）
  v_code_key2 := c_x107d_key2_dr_met ;
  SELECT *       INTO g_x107d_dr_met
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 5-1）
  v_code_key2 := c_x107d_key2_cr_met_mat ;
  SELECT *       INTO g_x107d_cr_met_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 5-2）
  v_code_key2 := c_x107d_key2_cr_met_lab ;
  SELECT *       INTO g_x107d_cr_met_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 5-3）
  v_code_key2 := c_x107d_key2_cr_met_ind ;
  SELECT *       INTO g_x107d_cr_met_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（生産））
  v_code_key2 := c_x107d_key2_dr_sup_pr ;
  SELECT *       INTO g_x107d_dr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 6-1）
  v_code_key2 := c_x107d_key2_cr_sup_mat_pr ;
  SELECT *       INTO g_x107d_cr_sup_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 6-2）
  v_code_key2 := c_x107d_key2_cr_sup_lab_pr ;
  SELECT *       INTO g_x107d_cr_sup_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 6-3）
  v_code_key2 := c_x107d_key2_cr_sup_ind_pr ;
  SELECT *       INTO g_x107d_cr_sup_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（一般））
  v_code_key2 := c_x107d_key2_dr_sup_ge ;
  SELECT *       INTO g_x107d_dr_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 7-1）
  v_code_key2 := c_x107d_key2_cr_sup_mat_ge ;
  SELECT *       INTO g_x107d_cr_sup_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 7-2）
  v_code_key2 := c_x107d_key2_cr_sup_lab_ge ;
  SELECT *       INTO g_x107d_cr_sup_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 7-3）
  v_code_key2 := c_x107d_key2_cr_sup_ind_ge ;
  SELECT *       INTO g_x107d_cr_sup_ind_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定消耗品費(生産)）
  v_code_key2 := c_x107d_key2_dr_sp_sup_pr;
  SELECT *       INTO g_x107d_dr_sp_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 8-1）
  v_code_key2 := c_x107d_key2_cr_sp_sup_mat_pr ;
  SELECT *       INTO g_x107d_cr_sp_sup_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 8-2）
  v_code_key2 := c_x107d_key2_cr_sp_sup_lab_pr ;
  SELECT *       INTO g_x107d_cr_sp_sup_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 8-3）
  v_code_key2 := c_x107d_key2_cr_sp_sup_ind_pr ;
  SELECT *       INTO g_x107d_cr_sp_sup_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定消耗品費(一般)）
  v_code_key2 := c_x107d_key2_dr_sp_sup_ge;
  SELECT *       INTO g_x107d_dr_sp_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 9-1）
  v_code_key2 := c_x107d_key2_cr_sp_sup_mat_ge ;
  SELECT *       INTO g_x107d_cr_sp_sup_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 9-2）
  v_code_key2 := c_x107d_key2_cr_sp_sup_lab_ge ;
  SELECT *       INTO g_x107d_cr_sp_sup_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 9-3）
  v_code_key2 := c_x107d_key2_cr_sp_sup_ind_ge ;
  SELECT *       INTO g_x107d_cr_sp_sup_ind_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－間接材料費(生産)）
  v_code_key2 := c_x107d_key2_dr_exp_pr ;
  SELECT *       INTO g_x107d_dr_exp_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 10-1）
  v_code_key2 := c_x107d_key2_cr_exp_mat_pr ;
  SELECT *       INTO g_x107d_cr_exp_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 10-2）
  v_code_key2 := c_x107d_key2_cr_exp_lab_pr ;
  SELECT *       INTO g_x107d_cr_exp_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 10-3）
  v_code_key2 := c_x107d_key2_cr_exp_ind_pr ;
  SELECT *       INTO g_x107d_cr_exp_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定間接材料費）
  v_code_key2 := c_x107d_key2_dr_sp_exp;
  SELECT *       INTO g_x107d_dr_sp_exp
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 11-1）
  v_code_key2 := c_x107d_key2_cr_sp_exp_mat ;
  SELECT *       INTO g_x107d_cr_sp_exp_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 11-2）
  v_code_key2 := c_x107d_key2_cr_sp_exp_lab ;
  SELECT *       INTO g_x107d_cr_sp_exp_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 11-3）
  v_code_key2 := c_x107d_key2_cr_sp_exp_ind ;
  SELECT *       INTO g_x107d_cr_sp_exp_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－標準直接材料費）
  v_code_key2 := c_x107d_key2_dr_dir_mat ;
  SELECT *       INTO g_x107d_dr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－標準直接労務費）
  v_code_key2 := c_x107d_key2_dr_dir_lab ;
  SELECT *       INTO g_x107d_dr_dir_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－標準直製造間接費）
  v_code_key2 := c_x107d_key2_dr_dir_ind ;
  SELECT *       INTO g_x107d_dr_dir_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- 汎用マスタを検索（貸方－標準直接材料費  12-1）
  v_code_key2 := c_x107d_key2_cr_dir_mat ;
  SELECT *       INTO g_x107d_cr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  12-2）
  v_code_key2 := c_x107d_key2_cr_dir_lab ;
  SELECT *       INTO g_x107d_cr_dir_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費12-3）
  v_code_key2 := c_x107d_key2_cr_dir_ind ;
  SELECT *       INTO g_x107d_cr_dir_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－雑費(生産)）
  v_code_key2 := c_x107d_key2_dr_zap_pr ;
  SELECT *       INTO g_x107d_dr_zap_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接材料費  13-1）
  v_code_key2 := c_x107d_key2_cr_zap_mat_pr;
  SELECT *       INTO g_x107d_cr_zap_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  13-2）
  v_code_key2 := c_x107d_key2_cr_zap_lab_pr;
  SELECT *       INTO g_x107d_cr_zap_lab_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費13-3）
  v_code_key2 := c_x107d_key2_cr_zap_ind_pr;
  SELECT *       INTO g_x107d_cr_zap_ind_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－雑費(一般)）
  v_code_key2 := c_x107d_key2_dr_zap_ge ;
  SELECT *       INTO g_x107d_dr_zap_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接材料費  14-1）
  v_code_key2 := c_x107d_key2_cr_zap_mat_ge ;
  SELECT *       INTO g_x107d_cr_zap_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  14-2）
  v_code_key2 := c_x107d_key2_cr_zap_lab_ge ;
  SELECT *       INTO g_x107d_cr_zap_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費14-3）
  v_code_key2 := c_x107d_key2_cr_zap_ind_ge ;
  SELECT *       INTO g_x107d_cr_zap_ind_ge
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

  -- 汎用マスタを検索（貸方－標準直接材料費  15-1）
  v_code_key2 := c_x107d_key2_cr_etc_mat;
  SELECT *       INTO g_x107d_cr_etc_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  15-2）
  v_code_key2 := c_x107d_key2_cr_etc_lab;
  SELECT *       INTO g_x107d_cr_etc_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費15-3）
  v_code_key2 := c_x107d_key2_cr_etc_ind;
  SELECT *       INTO g_x107d_cr_etc_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－品質抜取）
  v_code_key2 := c_x107d_key2_dr_sample ;
  SELECT *       INTO g_x107d_dr_sample
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接材料費  16-1）
  v_code_key2 := c_x107d_key2_cr_sample_mat ;
  SELECT *       INTO g_x107d_cr_sample_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  16-2）
  v_code_key2 := c_x107d_key2_cr_sample_lab ;
  SELECT *       INTO g_x107d_cr_sample_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費16-3）
  v_code_key2 := c_x107d_key2_cr_sample_ind ;
  SELECT *       INTO g_x107d_cr_sample_ind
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

  -- 汎用マスタを検索（貸方－標準直接材料費  17-1）
  v_code_key2 := c_x107d_key2_cr_sales_mat ;
  SELECT *       INTO g_x107d_cr_sales_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直接労務費  17-2）
  v_code_key2 := c_x107d_key2_cr_sales_lab ;
  SELECT *       INTO g_x107d_cr_sales_lab
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費17-3）
  v_code_key2 := c_x107d_key2_cr_sales_ind ;
  SELECT *       INTO g_x107d_cr_sales_ind
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－間接材料費(一般)）
  v_code_key2 := c_x107d_key2_dr_exp_ge ;
  SELECT *       INTO g_x107d_dr_exp_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 18-1）
  v_code_key2 := c_x107d_key2_cr_exp_mat_ge ;
  SELECT *       INTO g_x107d_cr_exp_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 18-2）
  v_code_key2 := c_x107d_key2_cr_exp_lab_ge ;
  SELECT *       INTO g_x107d_cr_exp_lab_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－標準直製造間接費 18-3）
  v_code_key2 := c_x107d_key2_cr_exp_ind_ge ;
  SELECT *       INTO g_x107d_cr_exp_ind_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;




  -- 汎用マスタを検索（借方－標準直接材料費 WF判定用）
  v_code_key2 := c_x107d_key2_dr_dir_mat_wf ;
  SELECT *       INTO g_x107d_dr_dir_mat_wf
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
  タイプ : プロシージャ
  機能   : 材料費計上仕訳作成
  概要   : 対象の会社コード、年月で材料費計上仕訳を作成する
  名前   : pr_other_accounts
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_date  : IN  処理対象年月日 (YYYYMMDD)
*******************************************************************************/
PROCEDURE pr_other_accounts(
    p_ccn         IN  VARCHAR2
  , p_proc_date   IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;      -- 会計連携仕訳情報
  v_x107d_wk_dr1        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 借方（材料費）
  v_x107d_wk_dr2        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 借方（労務費）
  v_x107d_wk_dr3        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 借方（間接費）
  v_x107d_wk_cr1        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 貸方（材料費）
  v_x107d_wk_cr2        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 貸方（労務費）
  v_x107d_wk_cr3        c_x107d%ROWTYPE;      -- 会計連携仕訳情報 貸方（間接費）
  v_input_no            NUMBER(8) := 5000001; -- 入力番号(連番)
  v_account_type_dr     CHAR(1);              -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);              -- 貸借区分（貸方）
  v_amt1                NUMBER(18,3);         -- 金額（材料費）
  v_amt2                NUMBER(18,3);         -- 金額（労務費）
  v_amt3                NUMBER(18,3);         -- 金額（間接費）
  v_sum_amt             NUMBER(18,3) := 0;    -- 合計金額
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  v_ins_count           NUMBER(10) := 0;      -- 追加件数
  v_upd_count           NUMBER(10) := 0;      -- 更新件数
  v_cr_date             DATE;                 -- 作成日
  v_link_datetime       VARCHAR(12);          -- 連携年月日時分
  v_keiri_flg           BOOLEAN;              -- 経理部固定フラグ
  v_etc_flg             BOOLEAN;              -- 仮払金判定フラグ
  v_dir_mat_flg         BOOLEAN;              -- 直材費判定フラグ
  v_note                VARCHAR(200);         -- NOTE
  v_note64              VARCHAR(64);          -- NOTE64文字用

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_other_accounts';

  -- 作成日
  v_cr_date := sysdate;

  -- 連携年月日時分
  v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');

  -- 他勘定振替仕訳を検索する
  FOR rec IN cur_other_accounts (
      p_ccn
    , p_proc_date
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    v_dir_mat_flg := FALSE;
    v_keiri_flg   := FALSE;
    v_etc_flg     := FALSE;

    -- 使用する汎用マスタを判定

    IF rec.data_type = '1' THEN
    -- 振替WF の場合、設定されている勘定科目から仕訳パターンを判定する
      IF    SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_res_pr.characters_short7, 1, 4) THEN        -- ■5322 研究費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_res_pr ;            --借方－研究費(生産)
        v_x107d_wk_cr1 := g_x107d_cr_res_mat_pr ;        --貸方－標準直接材料費   1-1
        v_x107d_wk_cr2 := g_x107d_cr_res_lab_pr ;        --貸方－標準直接労務費   1-2
        v_x107d_wk_cr3 := g_x107d_cr_res_ind_pr ;        --貸方－標準直製造間接費 1-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_res_ge.characters_short7, 1, 4) THEN        -- ■6322 研究費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_res_ge ;            --借方－研究費(一般)
        v_x107d_wk_cr1 := g_x107d_cr_res_mat_ge ;        --貸方－標準直接材料費   2-1
        v_x107d_wk_cr2 := g_x107d_cr_res_lab_ge ;        --貸方－標準直接労務費   2-2
        v_x107d_wk_cr3 := g_x107d_cr_res_ind_ge ;        --貸方－標準直製造間接費 2-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_res_pr.characters_short7, 1, 4) THEN     -- ■5322 特定研究費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_sp_res_pr ;         --借方－特定研究費(生産)
        v_x107d_wk_cr1 := g_x107d_cr_sp_res_mat_pr ;     --貸方－標準直接材料費   3-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_res_lab_pr ;     --貸方－標準直接労務費   3-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_res_ind_pr ;     --貸方－標準直製造間接費 3-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_res_ge.characters_short7, 1, 4) THEN     -- ■6322 特定研究費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_sp_res_ge ;         --借方－特定研究費(一般)
        v_x107d_wk_cr1 := g_x107d_cr_sp_res_mat_ge ;     --貸方－標準直接材料費   4-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_res_lab_ge ;     --貸方－標準直接労務費   4-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_res_ind_ge ;     --貸方－標準直製造間接費 4-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_met.characters_short7, 1, 4) THEN           -- ■1007 建設仮勘定
        v_x107d_wk_dr1 := g_x107d_dr_met ;               --借方－建設仮勘定
        v_x107d_wk_cr1 := g_x107d_cr_met_mat ;           --貸方－標準直接材料費   5-1
        v_x107d_wk_cr2 := g_x107d_cr_met_lab ;           --貸方－標準直接労務費   5-2
        v_x107d_wk_cr3 := g_x107d_cr_met_ind ;           --貸方－標準直製造間接費 5-3
        v_keiri_flg := TRUE;                             --●経理部ON
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sup_pr.characters_short7, 1, 4)  THEN       -- ■5316 消耗品費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_sup_pr ;            --借方－消耗品費(生産)
        v_x107d_wk_cr1 := g_x107d_cr_sup_mat_pr ;        --貸方－標準直接材料費   6-1
        v_x107d_wk_cr2 := g_x107d_cr_sup_lab_pr ;        --貸方－標準直接労務費   6-2
        v_x107d_wk_cr3 := g_x107d_cr_sup_ind_pr ;        --貸方－標準直製造間接費 6-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sup_ge.characters_short7, 1, 4)  THEN       -- ■6316 消耗品費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_sup_ge ;            --借方－消耗品費(一般)
        v_x107d_wk_cr1 := g_x107d_cr_sup_mat_ge ;        --貸方－標準直接材料費   7-1
        v_x107d_wk_cr2 := g_x107d_cr_sup_lab_ge ;        --貸方－標準直接労務費   7-2
        v_x107d_wk_cr3 := g_x107d_cr_sup_ind_ge ;        --貸方－標準直製造間接費 7-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_sup_pr.characters_short7, 1, 4)  THEN    -- ■5412 特定消耗品費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_sp_sup_pr ;         --借方－特定消耗品費(生産)
        v_x107d_wk_cr1 := g_x107d_cr_sp_sup_mat_pr ;     --貸方－標準直接材料費   8-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_sup_lab_pr ;     --貸方－標準直接労務費   8-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_sup_ind_pr ;     --貸方－標準直製造間接費 8-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_sup_ge.characters_short7, 1, 4)  THEN    -- ■6412 特定消耗品費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_sp_sup_ge ;         --借方－特定消耗品費(一般)
        v_x107d_wk_cr1 := g_x107d_cr_sp_sup_mat_ge ;     --貸方－標準直接材料費   9-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_sup_lab_ge ;     --貸方－標準直接労務費   9-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_sup_ind_ge ;     --貸方－標準直製造間接費 9-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_exp_pr.characters_short7, 1, 4) THEN        -- ■5334 間接材料費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_exp_pr ;            --借方－間接材料費
        v_x107d_wk_cr1 := g_x107d_cr_exp_mat_pr ;        --貸方－標準直接材料費   10-1
        v_x107d_wk_cr2 := g_x107d_cr_exp_lab_pr ;        --貸方－標準直接労務費   10-2
        v_x107d_wk_cr3 := g_x107d_cr_exp_ind_pr ;        --貸方－標準直製造間接費 10-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sp_exp.characters_short7, 1, 4) THEN        -- ■5412 特定間接材料費
        v_x107d_wk_dr1 := g_x107d_dr_sp_exp ;            --借方－特定間接材料費
        v_x107d_wk_cr1 := g_x107d_cr_sp_exp_mat ;        --貸方－標準直接材料費   11-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_exp_lab ;        --貸方－標準直接労務費   11-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_exp_ind ;        --貸方－標準直製造間接費 11-3
--      ELSIF (   SUBSTR( rec.account_title, 1, 4)
--              = SUBSTR( g_x107d_dr_dir_mat.characters_short7, 1, 4)
--             OR SUBSTR( rec.account_title, 1, 4)
--              = SUBSTR( g_x107d_dr_dir_lab.characters_short7, 1, 4)
--             OR SUBSTR( rec.account_title, 1, 4)
--              = SUBSTR( g_x107d_dr_dir_ind.characters_short7, 1, 4)  --仕掛品（品質抜取)と頭４桁が同じため判定外
--            ) THEN
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_dir_mat_wf.characters_short7, 1, 4) THEN    -- ■5001 直接材料費
        v_x107d_wk_dr1 := g_x107d_dr_dir_mat ;           --借方－標準直接材料費
        v_x107d_wk_dr2 := g_x107d_dr_dir_lab ;           --借方－標準直接労務費
        v_x107d_wk_dr3 := g_x107d_dr_dir_ind ;           --借方－標準直製造間接費
        v_x107d_wk_cr1 := g_x107d_cr_dir_mat ;           --貸方－標準直接材料費   12-1
        v_x107d_wk_cr2 := g_x107d_cr_dir_lab ;           --貸方－標準直接労務費   12-2
        v_x107d_wk_cr3 := g_x107d_cr_dir_ind ;           --貸方－標準直製造間接費 12-3
        v_dir_mat_flg := TRUE;                           --●直接材料費ON
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_zap_pr.characters_short7, 1, 4) THEN        -- ■5409 雑費(生産)
        v_x107d_wk_dr1 := g_x107d_dr_zap_pr ;            --借方－雑費(生産)
        v_x107d_wk_cr1 := g_x107d_cr_zap_mat_pr ;        --貸方－標準直接材料費   13-1
        v_x107d_wk_cr2 := g_x107d_cr_zap_lab_pr ;        --貸方－標準直接労務費   13-2
        v_x107d_wk_cr3 := g_x107d_cr_zap_ind_pr ;        --貸方－標準直製造間接費 13-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_zap_ge.characters_short7, 1, 4) THEN        -- ■6409 雑費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_zap_ge ;            --借方－雑費(一般)
        v_x107d_wk_cr1 := g_x107d_cr_zap_mat_ge ;        --貸方－標準直接材料費   14-1
        v_x107d_wk_cr2 := g_x107d_cr_zap_lab_ge ;        --貸方－標準直接労務費   14-2
        v_x107d_wk_cr3 := g_x107d_cr_zap_ind_ge ;        --貸方－標準直製造間接費 14-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sample.characters_short7, 1, 4) THEN        -- ■5604 品質抜取
        v_x107d_wk_dr1 := g_x107d_dr_sample ;            --借方－品質抜取
        v_x107d_wk_cr1 := g_x107d_cr_sample_mat ;        --貸方－標準直接材料費   16-1
        v_x107d_wk_cr2 := g_x107d_cr_sample_lab ;        --貸方－標準直接労務費   16-2
        v_x107d_wk_cr3 := g_x107d_cr_sample_ind ;        --貸方－標準直製造間接費 16-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_sales.characters_short7, 1, 4) THEN         -- ■6410 販売促進費用
        v_x107d_wk_dr1 := g_x107d_dr_sales ;             --借方－販売促進費用
        v_x107d_wk_cr1 := g_x107d_cr_sales_mat ;         --貸方－標準直接材料費   17-1
        v_x107d_wk_cr2 := g_x107d_cr_sales_lab ;         --貸方－標準直接労務費   17-2
        v_x107d_wk_cr3 := g_x107d_cr_sales_ind ;         --貸方－標準直製造間接費 17-3
      ELSIF SUBSTR( rec.account_title, 1, 4)
          = SUBSTR( g_x107d_dr_exp_ge.characters_short7, 1, 4) THEN        -- ■6334 間接材料費(一般)
        v_x107d_wk_dr1 := g_x107d_dr_exp_ge ;            --借方－間接材料費
        v_x107d_wk_cr1 := g_x107d_cr_exp_mat_ge ;        --貸方－標準直接材料費   18-1
        v_x107d_wk_cr2 := g_x107d_cr_exp_lab_ge ;        --貸方－標準直接労務費   18-2
        v_x107d_wk_cr3 := g_x107d_cr_exp_ind_ge ;        --貸方－標準直製造間接費 18-3
      ELSE                                                                 -- ■上記以外 仮払金
        v_x107d_wk_dr1 := g_x107d_dr_etc ;               --借方－仮払金
        v_x107d_wk_cr1 := g_x107d_cr_etc_mat ;           --貸方－標準直接材料費   15-1
        v_x107d_wk_cr2 := g_x107d_cr_etc_lab ;           --貸方－標準直接労務費   15-2
        v_x107d_wk_cr3 := g_x107d_cr_etc_ind ;           --貸方－標準直製造間接費 15-3
        v_keiri_flg    := TRUE;                          --●経理部ON
        v_etc_flg      := TRUE;                          --●仮払金ON
      END IF;
    ELSE
    -- 振替WF以外 の場合
      IF    rec.reason = c_reason_S101
         OR rec.reason = c_reason_S201
         OR rec.reason = c_reason_S102
         OR rec.reason = c_reason_S202 THEN           -- ■研究費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_res_pr ;         --借方－研究費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_res_mat_pr ;     --貸方－標準直接材料費   1-1
           v_x107d_wk_cr2 := g_x107d_cr_res_lab_pr ;     --貸方－標準直接労務費   1-2
           v_x107d_wk_cr3 := g_x107d_cr_res_ind_pr ;     --貸方－標準直製造間接費 1-3
        ELSE                                             -- 2（管理・販売・開発部門）
           v_x107d_wk_dr1 := g_x107d_dr_res_ge ;         --借方－研究費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_res_mat_ge ;     --貸方－標準直接材料費   2-1
           v_x107d_wk_cr2 := g_x107d_cr_res_lab_ge ;     --貸方－標準直接労務費   2-2
           v_x107d_wk_cr3 := g_x107d_cr_res_ind_ge ;     --貸方－標準直製造間接費 2-3
        END IF;
      ELSIF    rec.reason = c_reason_S110
            OR rec.reason = c_reason_S210 THEN        -- ■特定研究費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_sp_res_pr ;      --借方－特定研究費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_sp_res_mat_pr ;  --貸方－標準直接材料費   3-1
           v_x107d_wk_cr2 := g_x107d_cr_sp_res_lab_pr ;  --貸方－標準直接労務費   3-2
           v_x107d_wk_cr3 := g_x107d_cr_sp_res_ind_pr ;  --貸方－標準直製造間接費 3-3
        ELSE                                             -- 2（管理・販売・開発部門）
           v_x107d_wk_dr1 := g_x107d_dr_sp_res_ge ;      --借方－特定研究費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_sp_res_mat_ge ;  --貸方－標準直接材料費   4-1
           v_x107d_wk_cr2 := g_x107d_cr_sp_res_lab_ge ;  --貸方－標準直接労務費   4-2
           v_x107d_wk_cr3 := g_x107d_cr_sp_res_ind_ge ;  --貸方－標準直製造間接費 4-3
        END IF;
      ELSIF    rec.reason = c_reason_S104
            OR rec.reason = c_reason_S204 THEN        -- ■建設仮勘定
        v_x107d_wk_dr1 := g_x107d_dr_met ;               --借方－建設仮勘定
        v_x107d_wk_cr1 := g_x107d_cr_met_mat ;           --貸方－標準直接材料費   5-1
        v_x107d_wk_cr2 := g_x107d_cr_met_lab ;           --貸方－標準直接労務費   5-2
        v_x107d_wk_cr3 := g_x107d_cr_met_ind ;           --貸方－標準直製造間接費 5-3
        v_keiri_flg := TRUE;                             --●経理部ON
      ELSIF    rec.reason = c_reason_S105
            OR rec.reason = c_reason_S205 THEN        -- ■消耗品費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_sup_pr ;         --借方－消耗品費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_sup_mat_pr ;     --貸方－標準直接材料費   6-1
           v_x107d_wk_cr2 := g_x107d_cr_sup_lab_pr ;     --貸方－標準直接労務費   6-2
           v_x107d_wk_cr3 := g_x107d_cr_sup_ind_pr ;     --貸方－標準直製造間接費 6-3
        ELSE                                             -- 2（管理・販売・開発部門）
           v_x107d_wk_dr1 := g_x107d_dr_sup_ge ;         --借方－消耗品費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_sup_mat_ge ;     --貸方－標準直接材料費   7-1
           v_x107d_wk_cr2 := g_x107d_cr_sup_lab_ge ;     --貸方－標準直接労務費   7-2
           v_x107d_wk_cr3 := g_x107d_cr_sup_ind_ge ;     --貸方－標準直製造間接費 7-3
        END IF;
      ELSIF    rec.reason = c_reason_S109
            OR rec.reason = c_reason_S209 THEN        -- ■特定消耗品費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_sp_sup_pr ;      --借方－特定消耗品費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_sp_sup_mat_pr ;  --貸方－標準直接材料費   8-1
           v_x107d_wk_cr2 := g_x107d_cr_sp_sup_lab_pr ;  --貸方－標準直接労務費   8-2
           v_x107d_wk_cr3 := g_x107d_cr_sp_sup_ind_pr ;  --貸方－標準直製造間接費 8-3
        ELSE                                             -- 2（管理・販売・開発部）
           v_x107d_wk_dr1 := g_x107d_dr_sp_sup_ge ;      --借方－特定消耗品費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_sp_sup_mat_ge ;  --貸方－標準直接材料費   9-1
           v_x107d_wk_cr2 := g_x107d_cr_sp_sup_lab_ge ;  --貸方－標準直接労務費   9-2
           v_x107d_wk_cr3 := g_x107d_cr_sp_sup_ind_ge ;  --貸方－標準直製造間接費 9-3
        END IF;
      ELSIF    rec.reason = c_reason_S103
            OR rec.reason = c_reason_S203 THEN        -- ■間接材料費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_exp_pr ;               --借方－間接材料費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_exp_mat_pr ;           --貸方－標準直接材料費   10-1
           v_x107d_wk_cr2 := g_x107d_cr_exp_lab_pr ;           --貸方－標準直接労務費   10-2
           v_x107d_wk_cr3 := g_x107d_cr_exp_ind_pr ;           --貸方－標準直製造間接費 10-3
        ELSE                                             -- 2（管理・販売・開発部）
           v_x107d_wk_dr1 := g_x107d_dr_exp_ge ;               --借方－間接材料費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_exp_mat_ge ;           --貸方－標準直接材料費   18-1
           v_x107d_wk_cr2 := g_x107d_cr_exp_lab_ge ;           --貸方－標準直接労務費   18-2
           v_x107d_wk_cr3 := g_x107d_cr_exp_ind_ge ;           --貸方－標準直製造間接費 18-3
        END IF;
      ELSIF    rec.reason = c_reason_S108
            OR rec.reason = c_reason_S208 THEN        -- ■特定間接材料費
        v_x107d_wk_dr1 := g_x107d_dr_sp_exp ;            --借方－特定間接材料費
        v_x107d_wk_cr1 := g_x107d_cr_sp_exp_mat ;        --貸方－標準直接材料費   11-1
        v_x107d_wk_cr2 := g_x107d_cr_sp_exp_lab ;        --貸方－標準直接労務費   11-2
        v_x107d_wk_cr3 := g_x107d_cr_sp_exp_ind ;        --貸方－標準直製造間接費 11-3
      ELSIF    rec.reason = c_reason_S107
            OR rec.reason = c_reason_S207 THEN        -- ■直接材料費
        v_x107d_wk_dr1 := g_x107d_dr_dir_mat ;           --借方－標準直接材料費
        v_x107d_wk_dr2 := g_x107d_dr_dir_lab ;           --借方－標準直接労務費
        v_x107d_wk_dr3 := g_x107d_dr_dir_ind ;           --借方－標準直製造間接費
        v_x107d_wk_cr1 := g_x107d_cr_dir_mat ;           --貸方－標準直接材料費   12-1
        v_x107d_wk_cr2 := g_x107d_cr_dir_lab ;           --貸方－標準直接労務費   12-2
        v_x107d_wk_cr3 := g_x107d_cr_dir_ind ;           --貸方－標準直製造間接費 12-3
        v_dir_mat_flg := TRUE;                           --●直接材料費ON
      ELSIF    rec.reason = c_reason_S111
            OR rec.reason = c_reason_S211 THEN        -- ■雑費
        IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN    -- 1（生産関連部門）
           v_x107d_wk_dr1 := g_x107d_dr_zap_pr ;         --借方－雑費(生産)
           v_x107d_wk_cr1 := g_x107d_cr_zap_mat_pr ;     --貸方－標準直接材料費   13-1
           v_x107d_wk_cr2 := g_x107d_cr_zap_lab_pr ;     --貸方－標準直接労務費   13-2
           v_x107d_wk_cr3 := g_x107d_cr_zap_ind_pr ;     --貸方－標準直製造間接費 13-3
        ELSE                                             -- 2（管理・販売・開発部）
           v_x107d_wk_dr1 := g_x107d_dr_zap_ge ;         --借方－雑費(一般)
           v_x107d_wk_cr1 := g_x107d_cr_zap_mat_ge ;     --貸方－標準直接材料費   14-1
           v_x107d_wk_cr2 := g_x107d_cr_zap_lab_ge ;     --貸方－標準直接労務費   14-2
           v_x107d_wk_cr3 := g_x107d_cr_zap_ind_ge ;     --貸方－標準直製造間接費 14-3
        END IF;
      ELSIF    rec.reason = c_reason_S106
            OR rec.reason = c_reason_S206 THEN        -- ■仮払金
        v_x107d_wk_dr1 := g_x107d_dr_etc ;               --借方－仮払金
        v_x107d_wk_cr1 := g_x107d_cr_etc_mat ;           --貸方－標準直接材料費   15-1
        v_x107d_wk_cr2 := g_x107d_cr_etc_lab ;           --貸方－標準直接労務費   15-2
        v_x107d_wk_cr3 := g_x107d_cr_etc_ind ;           --貸方－標準直製造間接費 15-3
        v_keiri_flg := TRUE;                             --●経理部ON
        v_etc_flg := TRUE;                               --●仮払金ON
      ELSE                                            -- ■上記以外
        v_x107d_wk_dr1 := g_x107d_dr_etc ;               --借方－仮払金
        v_x107d_wk_cr1 := g_x107d_cr_etc_mat ;           --貸方－標準直接材料費   15-1
        v_x107d_wk_cr2 := g_x107d_cr_etc_lab ;           --貸方－標準直接労務費   15-2
        v_x107d_wk_cr3 := g_x107d_cr_etc_ind ;           --貸方－標準直製造間接費 15-3
        v_keiri_flg := TRUE;                             --●経理部ON
        v_etc_flg := TRUE;                               --●仮払金ON
      END IF;
    END IF;

      -- 貸方の貸借判定
    IF rec.std_amt1 >= 0 THEN
      -- 貸借区分（貸方）
      v_account_type_dr := c_debit;
      v_account_type_cr := c_credit;
      -- 金額
      v_amt1    := ROUND( rec.std_amt1);    --材料費金額
      v_amt2    := ROUND( rec.std_amt2);    --労務費金額
      v_amt3    := ROUND( rec.std_amt3);    --間接費金額
      v_sum_amt := v_amt1 + v_amt2 + v_amt3;
    ELSE
      -- 貸借区分（借方 逆仕訳）
      v_account_type_dr := c_credit;
      v_account_type_cr := c_debit;
      -- 金額
      v_amt1    := ROUND( rec.std_amt1) * -1;  --材料費金額
      v_amt2    := ROUND( rec.std_amt2) * -1;  --労務費金額
      v_amt3    := ROUND( rec.std_amt3) * -1;  --間接費金額
      v_sum_amt := v_amt1 + v_amt2 + v_amt3;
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

    -- レコードを編集                                                           -- ■ 借方(合計)／借方(直接材料費)
    v_w501d.create_date      := v_cr_date;                                      -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_dr1.characters_short1, ' ');    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_dr1.characters_short2, ' ');    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');              -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_dr1.characters_short3, ' ');    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_dr1.characters_short4, ' ');    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR(rec.posting_date , 'YYYYMMDD');         -- 伝票日付 : 入出庫日
    v_w501d.journal_note     := NVL( v_x107d_wk_dr1.characters_long1, ' ');     -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                              -- 行番号 : 借方で1で固定
    v_w501d.account_type     := v_account_type_dr;                              -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    IF rec.data_type = '1' AND v_etc_flg = FALSE AND v_dir_mat_flg = FALSE THEN  -- ＷＦ、かつ、仮払でない場合
      v_w501d.account_code     := rec.account_title;                              -- 勘定科目コード : 勘定科目
    ELSE
      v_w501d.account_code     := NVL( v_x107d_wk_dr1.characters_short7, ' ');    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    END IF;
    IF v_keiri_flg = TRUE THEN
      v_w501d.department       := NVL( v_x107d_wk_dr1.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（予算単位コード）
    ELSE
      v_w501d.department       := rec.xfer_budget_group;                        -- 会計部門コード : 相手予算単位コード
    END IF;
    v_w501d.detail           := NVL( v_x107d_wk_dr1.characters_short19, ' ');   -- 細目コード : 汎用マスタ．文字１９（細目コード）
    IF v_etc_flg = TRUE THEN
      v_w501d.summary_extend_1 := NVL( v_x107d_wk_dr1.characters_short9, ' ');  -- 集計拡張コード１ : 文字９（プロジェクトコード）
      v_w501d.search_extend_1  := NVL( v_x107d_wk_dr1.characters_short10, ' '); -- 検索拡張コード１ : 文字１０（決済番号）
    ELSE
      v_w501d.summary_extend_1 := rec.project_cd;                               -- 集計拡張コード１ : プロジェクトコード
      v_w501d.search_extend_1  := rec.approval_no;                              -- 検索拡張コード１ : 決済番号
    END IF;
    v_w501d.search_extend_2  := NVL( v_x107d_wk_dr1.characters_short11, ' ');   -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_dr1.characters_short12, ' ');   -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）,仮払は9999999固定
    IF v_keiri_flg = TRUE THEN
      v_w501d.segment_code     := NVL( v_x107d_wk_dr1.characters_short13, ' '); -- セグメントコード : ブランク
    ELSE
      v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
    END IF;
    v_w501d.payee_vendor     := NVL( v_x107d_wk_dr1.characters_short14, ' ');   -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_dr1.characters_short15, ' ');   -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_dr1.characters_short16, ' ');   -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    IF v_dir_mat_flg = TRUE THEN
      --直接材料費の場合
      v_w501d.func_currency    := v_amt1;                                       -- 機能通貨発生金額 : 材料費金額
    ELSE
      --直接材料費以外の場合
      v_w501d.func_currency    := v_sum_amt;                                    -- 機能通貨発生金額 : 受入合計金額
    END IF;
    v_w501d.ref_vat_amt      := 0;                                              -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_dr1.characters_short17, ' ');   -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := v_note;                                         -- 文字摘要 : 文字摘要 : NOTE
    v_w501d.contract_no      := NVL( v_x107d_wk_dr1.characters_short18, ' ');   -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                            -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                              -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                              -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                            -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                            -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                            -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                            -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                            -- ユーザ英字３
    v_w501d.user_num1        := 0;                                              -- ユーザ数字１
    v_w501d.user_num2        := 0;                                              -- ユーザ数字２
    v_w501d.user_num3        := 0;                                              -- ユーザ数字３
    v_w501d.user_date        := NULL;                                           -- ユーザ日付
    v_w501d.user_time        := ' ';                                            -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                  -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                 -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                  -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
    v_w501d.update_program   := c_program_name;                                 -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                  -- データ更新元リソース

    -- 借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    IF v_dir_mat_flg = TRUE THEN
      --直接材料費の場合

      -- レコードを編集                                                           -- ■ －／借方(直接労務費)  <直材のみ>
      v_w501d.create_date      := v_cr_date;                                    -- 作成日
      v_w501d.output_type      := NVL( v_x107d_wk_dr2.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( v_x107d_wk_dr2.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');            -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( v_x107d_wk_dr2.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( v_x107d_wk_dr2.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR(rec.posting_date , 'YYYYMMDD');       -- 伝票日付 : 入出庫日
      v_w501d.journal_note     := NVL( v_x107d_wk_dr2.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      v_w501d.line_no          := 2;                                            -- 行番号 : 2で固定
      v_w501d.account_type     := v_account_type_dr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( v_x107d_wk_dr2.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := rec.xfer_budget_group;                        -- 会計部門コード : 相手予算単位コード
      v_w501d.detail           := NVL( v_x107d_wk_dr2.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := rec.project_cd;                               -- 集計拡張コード１ : プロジェクトコード
      v_w501d.search_extend_1  := rec.approval_no;                              -- 検索拡張コード１ : 決済番号
      v_w501d.search_extend_2  := NVL( v_x107d_wk_dr2.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( v_x107d_wk_dr2.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( v_x107d_wk_dr2.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( v_x107d_wk_dr2.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( v_x107d_wk_dr2.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_amt2;                                       -- 機能通貨発生金額 : 労務費金額
      v_w501d.ref_vat_amt      := 0;                                            -- 参考消費税金額 : 0固定
      v_w501d.tax_type         := NVL( v_x107d_wk_dr2.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := v_note;                                       -- 文字摘要 : 文字摘要 : NOTE
      v_w501d.contract_no      := NVL( v_x107d_wk_dr2.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
      v_w501d.currency_type    := ' ';                                          -- 取引通貨コード : ' '
      v_w501d.currency_rate    := 0;                                            -- 取引通貨レート : 0
      v_w501d.tran_currency    := 0;                                            -- 取引通貨発生金額 : 0
      v_w501d.output_flag      := '0';                                          -- ファイル出力フラグ : '0'
      v_w501d.output_date      := ' ';                                          -- ファイル出力日時 : ' '
      v_w501d.user_alpha1      := ' ';                                          -- ユーザ英字１
      v_w501d.user_alpha2      := ' ';                                          -- ユーザ英字２
      v_w501d.user_alpha3      := ' ';                                          -- ユーザ英字３
      v_w501d.user_num1        := 0;                                            -- ユーザ数字１
      v_w501d.user_num2        := 0;                                            -- ユーザ数字２
      v_w501d.user_num3        := 0;                                            -- ユーザ数字３
      v_w501d.user_date        := NULL;                                         -- ユーザ日付
      v_w501d.user_time        := ' ';                                          -- ユーザ時間
      v_w501d.lock_date        := TRUNC( SYSDATE);                              -- タイムスタンプ日付
      v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
      v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
      v_w501d.insert_program   := c_program_name;                               -- データ登録元プログラム
      v_w501d.insert_id        := c_resource_id;                                -- データ登録元リソース
      v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
      v_w501d.update_program   := c_program_name;                               -- データ更新元プログラム
      v_w501d.update_id        := c_resource_id;                                -- データ更新元リソース

      -- 標準直接労務費の借方を追加
      c_f1199q.pr_add_w501d( c_program_name, v_w501d);
      -- 追加件数
      v_ins_count := v_ins_count + 1;

      -- レコードを編集                                                           -- ■ －／借方(製造間接費)  <直材のみ>
      v_w501d.create_date      := v_cr_date;                                    -- 作成日
      v_w501d.output_type      := NVL( v_x107d_wk_dr3.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( v_x107d_wk_dr3.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');            -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( v_x107d_wk_dr3.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( v_x107d_wk_dr3.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR(rec.posting_date , 'YYYYMMDD');       -- 伝票日付 : 入出庫日
      v_w501d.journal_note     := NVL( v_x107d_wk_dr3.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      v_w501d.line_no          := 3;                                            -- 行番号 : 3で固定
      v_w501d.account_type     := v_account_type_dr;                            -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( v_x107d_wk_dr3.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := rec.xfer_budget_group;                        -- 会計部門コード : 相手予算単位コード
      v_w501d.detail           := NVL( v_x107d_wk_dr3.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := rec.project_cd;                               -- 集計拡張コード１ : プロジェクトコード
      v_w501d.search_extend_1  := rec.approval_no;                              -- 検索拡張コード１ : 決済番号
      v_w501d.search_extend_2  := NVL( v_x107d_wk_dr3.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
      v_w501d.vendor           := NVL( v_x107d_wk_dr3.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := rec.segment_code;                             -- セグメントコード : セグメントコード
      v_w501d.payee_vendor     := NVL( v_x107d_wk_dr3.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( v_x107d_wk_dr3.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( v_x107d_wk_dr3.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_amt3;                                       -- 機能通貨発生金額 : 間接費金額
      v_w501d.ref_vat_amt      := 0;                                            -- 参考消費税金額 : 0固定
      v_w501d.tax_type         := NVL( v_x107d_wk_dr3.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := v_note;                                       -- 文字摘要 : 文字摘要 : NOTE
      v_w501d.contract_no      := NVL( v_x107d_wk_dr3.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
      v_w501d.currency_type    := ' ';                                          -- 取引通貨コード : ' '
      v_w501d.currency_rate    := 0;                                            -- 取引通貨レート : 0
      v_w501d.tran_currency    := 0;                                            -- 取引通貨発生金額 : 0
      v_w501d.output_flag      := '0';                                          -- ファイル出力フラグ : '0'
      v_w501d.output_date      := ' ';                                          -- ファイル出力日時 : ' '
      v_w501d.user_alpha1      := ' ';                                          -- ユーザ英字１
      v_w501d.user_alpha2      := ' ';                                          -- ユーザ英字２
      v_w501d.user_alpha3      := ' ';                                          -- ユーザ英字３
      v_w501d.user_num1        := 0;                                            -- ユーザ数字１
      v_w501d.user_num2        := 0;                                            -- ユーザ数字２
      v_w501d.user_num3        := 0;                                            -- ユーザ数字３
      v_w501d.user_date        := NULL;                                         -- ユーザ日付
      v_w501d.user_time        := ' ';                                          -- ユーザ時間
      v_w501d.lock_date        := TRUNC( SYSDATE);                              -- タイムスタンプ日付
      v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
      v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
      v_w501d.insert_program   := c_program_name;                               -- データ登録元プログラム
      v_w501d.insert_id        := c_resource_id;                                -- データ登録元リソース
      v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
      v_w501d.update_program   := c_program_name;                               -- データ更新元プログラム
      v_w501d.update_id        := c_resource_id;                                -- データ更新元リソース

      -- 標準製造間接費の借方を追加
      c_f1199q.pr_add_w501d( c_program_name, v_w501d);
      -- 追加件数
      v_ins_count := v_ins_count + 1;

    END IF;

    ----------------
    -- 貸方の編集
    ----------------

    -- レコードを編集                                                           -- ■ 貸方(直接材料費)
    v_w501d.create_date      := v_cr_date;                                      -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_cr1.characters_short1, ' ');    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_cr1.characters_short2, ' ');    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');              -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_cr1.characters_short3, ' ');    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_cr1.characters_short4, ' ');    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR(rec.posting_date, 'YYYYMMDD');          -- 伝票日付 : 入出庫日
    v_w501d.journal_note     := NVL( v_x107d_wk_cr1.characters_long1, ' ');     -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                              -- 行番号 : 1固定値
    v_w501d.account_type     := v_account_type_cr;                              -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_cr1.characters_short7, ' ');    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                               -- 会計部門コード : 予算単位コード
    v_w501d.detail           := NVL( v_x107d_wk_cr1.characters_short19, ' ');   -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_wk_cr1.characters_short9, ' ');    -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_wk_cr1.characters_short10, ' ');   -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_wk_cr1.characters_short11, ' ');   -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_cr1.characters_short12, ' ');   -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( v_x107d_wk_cr1.characters_short13, ' ');   -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( v_x107d_wk_cr1.characters_short14, ' ');   -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_cr1.characters_short15, ' ');   -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_cr1.characters_short16, ' ');   -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt1;                                         -- 機能通貨発生金額 : 材料費金額
    v_w501d.ref_vat_amt      := 0;                                              -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_cr1.characters_short17, ' ');   -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_wk_cr1.characters_long2, ' ');     -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_wk_cr1.characters_short18, ' ');   -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                            -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                              -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                              -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                            -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                            -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                            -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                            -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                            -- ユーザ英字３
    v_w501d.user_num1        := 0;                                              -- ユーザ数字１
    v_w501d.user_num2        := 0;                                              -- ユーザ数字２
    v_w501d.user_num3        := 0;                                              -- ユーザ数字３
    v_w501d.user_date        := NULL;                                           -- ユーザ日付
    v_w501d.user_time        := ' ';                                            -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                  -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                 -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                  -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
    v_w501d.update_program   := c_program_name;                                 -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                  -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -- レコードを編集                                                           -- ■ 貸方(直接労務費)
    v_w501d.create_date      := v_cr_date;                                      -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_cr2.characters_short1, ' ');    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_cr2.characters_short2, ' ');    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');              -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_cr2.characters_short3, ' ');    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_cr2.characters_short4, ' ');    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR(rec.posting_date, 'YYYYMMDD');          -- 伝票日付 : 入出庫日
    v_w501d.journal_note     := NVL( v_x107d_wk_cr2.characters_long1, ' ');     -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 2;                                              -- 行番号 : 2固定値
    v_w501d.account_type     := v_account_type_cr;                              -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_cr2.characters_short7, ' ');    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                               -- 会計部門コード : 予算単位コード
    v_w501d.detail           := NVL( v_x107d_wk_cr2.characters_short19, ' ');   -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_wk_cr2.characters_short9, ' ');    -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_wk_cr2.characters_short10, ' ');   -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_wk_cr2.characters_short11, ' ');   -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_cr2.characters_short12, ' ');   -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( v_x107d_wk_cr2.characters_short13, ' ');   -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( v_x107d_wk_cr2.characters_short14, ' ');   -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_cr2.characters_short15, ' ');   -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_cr2.characters_short16, ' ');   -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt2;                                         -- 機能通貨発生金額 : 労務費金額
    v_w501d.ref_vat_amt      := 0;                                              -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_cr2.characters_short17, ' ');   -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_wk_cr2.characters_long2, ' ');     -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_wk_cr2.characters_short18, ' ');   -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                            -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                              -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                              -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                            -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                            -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                            -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                            -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                            -- ユーザ英字３
    v_w501d.user_num1        := 0;                                              -- ユーザ数字１
    v_w501d.user_num2        := 0;                                              -- ユーザ数字２
    v_w501d.user_num3        := 0;                                              -- ユーザ数字３
    v_w501d.user_date        := NULL;                                           -- ユーザ日付
    v_w501d.user_time        := ' ';                                            -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                  -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                 -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                  -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
    v_w501d.update_program   := c_program_name;                                 -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                  -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -- レコードを編集                                                           -- ■ 貸方(間接材料費)
    v_w501d.create_date      := v_cr_date;                                      -- 作成日
    v_w501d.output_type      := NVL( v_x107d_wk_cr3.characters_short1, ' ');    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_wk_cr3.characters_short2, ' ');    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');              -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_wk_cr3.characters_short3, ' ');    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_wk_cr3.characters_short4, ' ');    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR(rec.posting_date, 'YYYYMMDD');          -- 伝票日付 : 入出庫日
    v_w501d.journal_note     := NVL( v_x107d_wk_cr3.characters_long1, ' ');     -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 3;                                              -- 行番号 : 3固定値
    v_w501d.account_type     := v_account_type_cr;                              -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_cr3.characters_short7, ' ');    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                               -- 会計部門コード : 予算単位コード
    v_w501d.detail           := NVL( v_x107d_wk_cr3.characters_short19, ' ');   -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_wk_cr3.characters_short9, ' ');    -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_wk_cr3.characters_short10, ' ');   -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_wk_cr3.characters_short11, ' ');   -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( v_x107d_wk_cr3.characters_short12, ' ');   -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( v_x107d_wk_cr3.characters_short13, ' ');   -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( v_x107d_wk_cr3.characters_short14, ' ');   -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_wk_cr3.characters_short15, ' ');   -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_wk_cr3.characters_short16, ' ');   -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt3;                                         -- 機能通貨発生金額 :  間接費金額
    v_w501d.ref_vat_amt      := 0;                                              -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( v_x107d_wk_cr3.characters_short17, ' ');   -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_wk_cr3.characters_long2, ' ');     -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_wk_cr3.characters_short18, ' ');   -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                            -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                              -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                              -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                            -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                            -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                            -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                            -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                            -- ユーザ英字３
    v_w501d.user_num1        := 0;                                              -- ユーザ数字１
    v_w501d.user_num2        := 0;                                              -- ユーザ数字２
    v_w501d.user_num3        := 0;                                              -- ユーザ数字３
    v_w501d.user_date        := NULL;                                           -- ユーザ日付
    v_w501d.user_time        := ' ';                                            -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                  -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                 -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                  -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
    v_w501d.update_program   := c_program_name;                                 -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                  -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -------------------------
    -- 入出庫履歴 を更新
    -------------------------
    pr_upd_c206d( rec.ccn, rec.mas_loc, rec.rec_iss_no, v_link_datetime);

    -- 更新件数
    v_upd_count := v_upd_count + 1;

     -- 入力番号をカウントアップ
    v_input_no := v_input_no + 1;
  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '仕掛品他勘定振替 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '入出庫履歴 更新件数：' || TO_CHAR( v_upd_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '仕掛品他勘定振替 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_other_accounts;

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

END C_F1113Q;
/
