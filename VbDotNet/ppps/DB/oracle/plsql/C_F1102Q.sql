CREATE OR REPLACE PACKAGE GLOVIA.C_F1102Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 材料費計上仕訳バッチ
  概要   : 材料費計上仕訳情報を作成する。
  名前   : C_F1102Q
  履歴   :
    2014-02-10  FW)AKISADA  新規作成  V1.000
    2014-06-09  FW)AKISADA  変更      V1.001
           ME-009対応 建設仮勘定・仮払金は会計部門を経理部固定とする
    2015-04-23  FW)MAEDA    変更      V1.002
           二次ステップ・一次改修対応
    2016-10-06  FW)Kawasaki 変更      V1.003
           S2016-0162対応 文字摘要は64Byteを上限とする
    2017-04-27  FJ)Shige  i 変更      V1.004
           H2017-00051対応 金型の仕入先自給対応
*******************************************************************************/

  -- 材料費計上仕訳処理
  FUNCTION fn_f1102q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1102Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1102Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1102Q';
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
  -- 会計連携仕訳情報削除エラー
  c_messageid_E0226         CONSTANT VARCHAR2(5) := 'E0226';
  c_message_E0226           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の削除でエラーが発生しました。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

  c_debit                   CONSTANT VARCHAR2(1) := '0';      -- 借方
  c_credit                  CONSTANT VARCHAR2(1) := '1';      -- 貸方

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'

  c_x107d_key1              CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                                   -- 汎用マスタ検索キー１
  c_x107d_key2_dr_dir_mat       CONSTANT VARCHAR2(3) := '003';   -- 汎用マスタ検索キー２（借方－直接材料費）
  c_x107d_key2_dr_mat_pur       CONSTANT VARCHAR2(3) := '004';   -- 汎用マスタ検索キー２（借方－仕入材料価格差）
  c_x107d_key2_cr_dir_mat       CONSTANT VARCHAR2(3) := '005';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差1）
  c_x107d_key2_dr_exp_mat_pr    CONSTANT VARCHAR2(3) := '006';   -- 汎用マスタ検索キー２（借方－間接材料費（生産））
  c_x107d_key2_cr_exp_mat_pr    CONSTANT VARCHAR2(3) := '007';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差2）
  c_x107d_key2_dr_sp_exp_mat    CONSTANT VARCHAR2(3) := '201';   -- 汎用マスタ検索キー２（借方－特定間接材料費）
  c_x107d_key2_cr_sp_exp_mat    CONSTANT VARCHAR2(3) := '202';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差3）
  c_x107d_key2_dr_met_pat       CONSTANT VARCHAR2(3) := '008';   -- 汎用マスタ検索キー２（借方－建設仮勘定）
  c_x107d_key2_cr_met_pat       CONSTANT VARCHAR2(3) := '009';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差4）
  c_x107d_key2_dr_res_cst_pr    CONSTANT VARCHAR2(3) := '010';   -- 汎用マスタ検索キー２（借方－研究費（生産））
  c_x107d_key2_cr_res_cst_pr    CONSTANT VARCHAR2(3) := '011';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差5）
  c_x107d_key2_dr_res_cst_ge    CONSTANT VARCHAR2(3) := '012';   -- 汎用マスタ検索キー２（借方－研究費（一般））
  c_x107d_key2_cr_res_cst_ge    CONSTANT VARCHAR2(3) := '013';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差6）
  c_x107d_key2_dr_sp_res_cst_pr CONSTANT VARCHAR2(3) := '203';   -- 汎用マスタ検索キー２（借方－特定研究費（生産））
  c_x107d_key2_cr_sp_res_cst_pr CONSTANT VARCHAR2(3) := '204';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差7）
  c_x107d_key2_dr_sp_res_cst_ge CONSTANT VARCHAR2(3) := '205';   -- 汎用マスタ検索キー２（借方－特定研究費（一般））
  c_x107d_key2_cr_sp_res_cst_ge CONSTANT VARCHAR2(3) := '206';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差8）
  c_x107d_key2_dr_rep_cst_pr    CONSTANT VARCHAR2(3) := '014';   -- 汎用マスタ検索キー２（借方－修繕費（生産））
  c_x107d_key2_cr_rep_cst_pr    CONSTANT VARCHAR2(3) := '015';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差9）
  c_x107d_key2_dr_rep_cst_ge    CONSTANT VARCHAR2(3) := '016';   -- 汎用マスタ検索キー２（借方－修繕費（一般））
  c_x107d_key2_cr_rep_cst_ge    CONSTANT VARCHAR2(3) := '017';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差10）
  c_x107d_key2_dr_rep_t_cst_pr  CONSTANT VARCHAR2(3) := '207';   -- 汎用マスタ検索キー２（借方－修繕費‐突発（生産））
  c_x107d_key2_cr_rep_t_cst_pr  CONSTANT VARCHAR2(3) := '208';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差11）
  c_x107d_key2_dr_rep_t_cst_ge  CONSTANT VARCHAR2(3) := '209';   -- 汎用マスタ検索キー２（借方－修繕費‐突発（一般））
  c_x107d_key2_cr_rep_t_cst_ge  CONSTANT VARCHAR2(3) := '210';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差12）
  c_x107d_key2_dr_sup_pr        CONSTANT VARCHAR2(3) := '211';   -- 汎用マスタ検索キー２（借方－耗品費（生産））
  c_x107d_key2_cr_sup_pr        CONSTANT VARCHAR2(3) := '212';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差13）
  c_x107d_key2_dr_sup_ge        CONSTANT VARCHAR2(3) := '213';   -- 汎用マスタ検索キー２（借方－耗品費（一般））
  c_x107d_key2_cr_sup_ge        CONSTANT VARCHAR2(3) := '214';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差14）
  c_x107d_key2_dr_sp_sup_pr     CONSTANT VARCHAR2(3) := '215';   -- 汎用マスタ検索キー２（借方－特定消耗品費（生産））
  c_x107d_key2_cr_sp_sup_pr     CONSTANT VARCHAR2(3) := '216';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差15）
  c_x107d_key2_dr_sp_sup_ge     CONSTANT VARCHAR2(3) := '217';   -- 汎用マスタ検索キー２（借方－特定消耗品費（一般））
  c_x107d_key2_cr_sp_sup_ge     CONSTANT VARCHAR2(3) := '218';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差16）
  c_x107d_key2_dr_etc           CONSTANT VARCHAR2(3) := '018';   -- 汎用マスタ検索キー２（借方－仮払金）
  c_x107d_key2_cr_etc           CONSTANT VARCHAR2(3) := '019';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差17）
  c_x107d_key2_dr_exp_mat_ge    CONSTANT VARCHAR2(3) := '219';   -- 汎用マスタ検索キー２（借方－間接材料費（一般））
  c_x107d_key2_cr_exp_mat_ge    CONSTANT VARCHAR2(3) := '220';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差18）
-- 2017-04-27 ADD-S H2017-00051対応 
  c_x107d_key2_dr_tool          CONSTANT VARCHAR2(3) := '221';   -- 汎用マスタ検索キー２（借方－直接工具費）
  c_x107d_key2_cr_tool          CONSTANT VARCHAR2(3) := '222';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差19）
  c_x107d_key2_dr_adv           CONSTANT VARCHAR2(3) := '223';   -- 汎用マスタ検索キー２（借方－前払費用）
  c_x107d_key2_cr_adv           CONSTANT VARCHAR2(3) := '224';   -- 汎用マスタ検索キー２（貸方－仕入材料価格差20）
-- 2017-04-27 ADD-E 


  c_agc_dir_mat             CONSTANT VARCHAR2(4) := 'AGC1';  -- 品目マスタＡＣ区分（直接材料費）
  c_agc_exp_mat             CONSTANT VARCHAR2(4) := 'AGC2';  -- 品目マスタＡＣ区分（間接材料費）
  c_agc_met_pat             CONSTANT VARCHAR2(4) := 'AGC3';  -- 品目マスタＡＣ区分（建設仮勘定）
  c_agc_res_cst             CONSTANT VARCHAR2(4) := 'AGC4';  -- 品目マスタＡＣ区分（研究費）
  c_agc_rep_cst             CONSTANT VARCHAR2(4) := 'AGC5';  -- 品目マスタＡＣ区分（修繕費－定期）
  c_agc_sup                 CONSTANT VARCHAR2(4) := 'AGC6';  -- 品目マスタＡＣ区分（消耗品費）
  c_agc_etc                 CONSTANT VARCHAR2(4) := 'AGC9';  -- 品目マスタＡＣ区分（仮払金）

  c_agc_sp_exp_mat          CONSTANT VARCHAR2(4) := 'AGT2';  -- 品目マスタＡＣ区分（特定間接材料費）
  c_agc_sp_res_cst          CONSTANT VARCHAR2(4) := 'AGT4';  -- 品目マスタＡＣ区分（特定研究費）
  c_agc_rep_t_cst           CONSTANT VARCHAR2(4) := 'AGT5';  -- 品目マスタＡＣ区分（修繕費‐突発）
  c_agc_sp_sup              CONSTANT VARCHAR2(4) := 'AGT6';  -- 品目マスタＡＣ区分（特定消耗品費）

  c_product_dep             CONSTANT VARCHAR2(1) := '1';     -- 生産関連部門

-- 2017-04-27 ADD-S H2017-00051対応 
  c_reason_dr_tool          CONSTANT VARCHAR2(4) := 'A313';  -- 理由コード（直接工具費）
  c_reason_dr_adv           CONSTANT VARCHAR2(4) := 'A314';  -- 理由コード（前払費用）
-- 2017-04-27 ADD-E 

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 材料費計上仕訳情報（直接材料費分）を検索するカーソル
  CURSOR cur_dir_material_cost(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
    )
  IS
    SELECT zrec.ym                                       -- 年月
         , zrec.budget_group                             -- 予算単位
         , zrec.vat_rate                                 -- 消費税率
         , zrec.agc                                      -- ＡＣ区分
         , CASE NVL( x107.ap_project_cd, ' ')
             WHEN ' ' THEN zrec.project_cd
                      ELSE x107.ap_project_cd
           END                         AS project_cd   -- プロジェクトコード
         , zrec.user_alpha3                              -- ユーザー文字３（決裁番号）
         , NVL(uchg.attribute1, ' ')   AS dep            -- 属性1（部門種別）
         , NVL(useg.segment_code, ' ') AS segment_code   -- セグメントコード
         , bgrp.free_alpha1            AS area_budget_group
                                                         -- 地区
         , SUM(zrec.std_amt)           AS sum_std_amt    -- 標準金額計
         , SUM(zrec.buy_amt)           AS sum_buy_amt    -- 実際金額計
      FROM ( -- 入庫データ
             SELECT c205a.ccn                              -- 会社コード
                  , TO_CHAR( c205a.rec_date, 'YYYYMM' )
                                        AS ym              -- 年月
                  , c205a.mas_loc                          -- マスタロケーション
                  , c205a.item                             -- 品番
                  , c205a.revision                         -- 版数
                  , c205a.budget_group                     -- 予算単位
                  , c205a.project_cd                       -- プロジェクトコード
                  , CASE NVL( c205a.order_num, ' ' )
                      WHEN ' ' THEN TRIM( c205a.peve_order_num )
                               ELSE SUBSTR( TRIM( c205a.order_num ), 1, 12)
                    END           AS order_num             -- オーダ番号
                  , c205a.note                             -- NOTE
                  , c_f1199q.fn_get_vatrate( c205a.ccn
                                           , 'JVAT'
                                           , c205a.rec_date)
                       AS vat_rate                         -- 消費税率
                  , NVL(SUBSTRB(c205a.user_alpha3,21,10), ' ')
                      AS user_alpha3                       -- ユーザー文字３（決裁番号）
                  , CASE 
                      WHEN c205a.reason = 'A101' THEN 'AGC1'
                      WHEN c205a.reason = 'A302' THEN 'AGC2'
                      WHEN c205a.reason = 'A303' THEN 'AGC3'
                      WHEN c205a.reason = 'A304' THEN 'AGC3'
                      WHEN c205a.reason = 'A305' THEN 'AGC4'
                      WHEN c205a.reason = 'A306' THEN 'AGC5'
                      WHEN c205a.reason = 'A307' THEN 'AGC9'
                      WHEN c205a.reason = 'A308' THEN 'AGC6'
                      WHEN c205a.reason = 'A309' THEN 'AGT2'
                      WHEN c205a.reason = 'A310' THEN 'AGT4'
                      WHEN c205a.reason = 'A311' THEN 'AGT6'
                      WHEN c205a.reason = 'A312' THEN 'AGT5'
-- 2017-04-27 ADD-S H2017-00051対応 
                      WHEN c205a.reason = 'A313' THEN 'AGC3'
                      WHEN c205a.reason = 'A314' THEN 'AGC3'
-- 2017-04-27 ADD-E 
                      WHEN c205a.reason in ('C101','A208','F001','F002') 
                                  THEN 
                                  ( CASE itcna.agc
                                        WHEN 'AGC1' THEN 'AGC1'
                                        WHEN 'AGC2' THEN 'AGC2'
                                        WHEN 'AGC3' THEN 'AGC3'
                                        WHEN 'AGC4' THEN 'AGC4'
                                        WHEN 'AGC5' THEN 'AGC5'
                                        WHEN 'AGC6' THEN 'AGC6'
                                        WHEN 'AGC7' THEN 'AGC3'       -- AGC7は建設仮勘定を設定する
                                        WHEN 'AGT2' THEN 'AGT2'
                                        WHEN 'AGT4' THEN 'AGT4'
                                        WHEN 'AGT5' THEN 'AGT5'
                                        WHEN 'AGT6' THEN 'AGT6'
                                        ELSE 'AGC9'
                                   END )
                    ELSE 'AGC9'
                    END                 AS agc             -- ＡＣ区分
                 , ( c205a.buy_amt
                        * CASE c205a.in_out_code
                            WHEN 4  THEN -1
                            WHEN 12 THEN -1
                            WHEN 22 THEN -1
                            ELSE          1
                          END
                    ) AS buy_amt         -- 受入金額
                  , ( CEIL(
                          NVL(
                              c_f1199q.fn_get_cost_costitm( c205a.ccn
                                                          , c205a.item
                                                          , c205a.revision
                                                          , c205a.rec_date )
                            , 0) * c205a.buy_qty)
                        * CASE c205a.in_out_code
                            WHEN 4  THEN -1
                            WHEN 12 THEN -1
                            WHEN 22 THEN -1
                            ELSE          1
                          END
                    ) AS std_amt                     -- 標準金額
               FROM c_c205d    c205a                               -- <peve受入実績>
                    INNER JOIN mas_loc     mloca                   -- <マスタロケーション>
                            ON c205a.ccn      = mloca.ccn
                           AND c205a.mas_loc  = mloca.mas_loc
                           AND SUBSTR( mloca.user_alpha1, 1, 1) = ' ' -- ユーザ領域１ = １バイト目が' '(直材)
                    INNER JOIN itccnadd    itada                   -- <品目マスタ追加情報>
                            ON c205a.ccn      = itada.ccn
                           AND c205a.item     = itada.item
                           AND c205a.revision = itada.revision
                           AND itada.cust_supplied <> 'Y'          -- 顧客支給品フラグ <> 'Y' (顧客支給品でない)
                    LEFT OUTER JOIN item_ccn    itcna              -- <品目マスタ>
                            ON c205a.ccn      = itcna.ccn
                           AND c205a.item     = itcna.item
                           AND c205a.revision = itcna.revision
              WHERE c205a.ccn    = x_ccn
                AND (    ( c205a.reason IN ('A101','C101','A208','F001','F002') )
                      or ( c205a.reason like 'A3%' )
                     )  
                AND TRUNC( c205a.rec_date ) >= TO_DATE( x_year_month || '01', 'YYYYMMDD')
                AND TRUNC( c205a.rec_date ) <= LAST_DAY(TO_DATE( x_year_month || '01', 'YYYYMMDD'))
           ) zrec
           LEFT OUTER JOIN use_mst_charge_01_a        uchg          -- <賦課部門マスタ>
                   ON zrec.budget_group = uchg.code
           LEFT OUTER JOIN use_mst_segment_mapping_a  useg          -- <賦課部門セグメント対応マスタ>
                   ON zrec.budget_group = useg.charge_code
           LEFT OUTER JOIN ( SELECT SUBSTR( code_key2, 1, 5)
                                                      AS project_cd
                                  , characters_short1 AS ap_project_cd -- <会計プロジェクトコード>
                               FROM c_x107d
                              WHERE ccn       = x_ccn
                                AND mas_loc   = 'ALL'
                                AND code_key1 = 'PEVE_PROJECT'
                           ) x107                                   -- <汎用マスタ>
                   ON zrec.project_cd = x107.project_cd
           LEFT OUTER JOIN c_a120d bgrp                            -- <集約部門（区分明細マスタ)>
                   ON zrec.ccn = bgrp.ccn
                  AND SUBSTR( zrec.budget_group, 1, 2) = SUBSTR( bgrp.div_dtl_no, 1, 2)
                  AND bgrp.div_no = 'W01001'
     WHERE zrec.agc = 'AGC1'
     GROUP BY
           zrec.ym                                       -- 年月
         , zrec.budget_group                             -- 予算単位
         , zrec.vat_rate                                 -- 消費税率
         , zrec.agc                                      -- ＡＣ区分
         , CASE NVL( x107.ap_project_cd, ' ')
             WHEN ' ' THEN zrec.project_cd
                      ELSE x107.ap_project_cd
           END                                           -- プロジェクトコード
         , zrec.user_alpha3                              -- ユーザー文字３（決裁番号）
         , NVL(uchg.attribute1, ' ')                     -- 属性1（部門種別）
         , NVL(useg.segment_code, ' ')                   -- セグメントコード
         , bgrp.free_alpha1                              -- 地区
     ORDER BY
           zrec.ym
         , zrec.budget_group
         , zrec.vat_rate
         , zrec.agc
         , zrec.user_alpha3
    ;



  -- 材料費計上仕訳情報（間接材料費分）を検索するカーソル
  CURSOR cur_exp_material_cost(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
    )
  IS
    SELECT zrec.ym                                     -- 年月
         , zrec.budget_group                           -- 予算単位
         , CASE NVL( x107.ap_project_cd, ' ')
             WHEN ' ' THEN zrec.project_cd
                      ELSE x107.ap_project_cd
           END                         AS project_cd   -- プロジェクトコード
         , zrec.note                                   -- NOTE
         , zrec.vat_rate                               -- 消費税率
         , zrec.agc                                    -- ＡＣ区分
         , zrec.std_amt                                -- 標準金額計
         , zrec.buy_amt                                -- 実際金額計
         , zrec.user_alpha3                            -- ユーザー文字３（決裁番号）
         , zrec.order_num                              -- オーダ番号
         , NVL(uchg.attribute1, ' ')   AS dep          -- 属性1（部門種別）
         , NVL(useg.segment_code, ' ') AS segment_code -- セグメントコード
         , zrec.vendor                                 -- Vendor
-- 2017-04-27 ADD-S H2017-00051対応 
         , zrec.reason                                 -- 理由コード
-- 2017-04-27 ADD-E 
      FROM ( -- 入庫データ
             SELECT c205a.ccn                              -- 会社コード
                  , TO_CHAR( c205a.rec_date, 'YYYYMM' )
                                        AS ym              -- 年月
                  , c205a.mas_loc                          -- マスタロケーション
                  , c205a.item                             -- 品番
                  , c205a.revision                         -- 版数
                  , c205a.budget_group                     -- 予算単位
                  , c205a.project_cd                       -- プロジェクトコード
                  , CASE NVL( c205a.order_num, ' ' )
                      WHEN ' ' THEN TRIM( c205a.peve_order_num )
                               ELSE SUBSTR( TRIM( c205a.order_num ), 1, 12)
                    END           AS order_num             -- オーダ番号
                  , c205a.note                             -- NOTE
                  , c205a.vendor                           -- Vendor
                  , c_f1199q.fn_get_vatrate( c205a.ccn
                                           , 'JVAT'
                                           , c205a.rec_date)
                       AS vat_rate                         -- 消費税率
                  , NVL(SUBSTRB(c205a.user_alpha3,21,10), ' ')
                      AS user_alpha3                       -- ユーザー文字３（決裁番号）
                  , CASE 
                      WHEN c205a.reason = 'A101' THEN 'AGC1'
                      WHEN c205a.reason = 'A302' THEN 'AGC2'
                      WHEN c205a.reason = 'A303' THEN 'AGC3'
                      WHEN c205a.reason = 'A304' THEN 'AGC3'
                      WHEN c205a.reason = 'A305' THEN 'AGC4'
                      WHEN c205a.reason = 'A306' THEN 'AGC5'
                      WHEN c205a.reason = 'A307' THEN 'AGC9'
                      WHEN c205a.reason = 'A308' THEN 'AGC6'
                      WHEN c205a.reason = 'A309' THEN 'AGT2'
                      WHEN c205a.reason = 'A310' THEN 'AGT4'
                      WHEN c205a.reason = 'A311' THEN 'AGT6'
                      WHEN c205a.reason = 'A312' THEN 'AGT5'
-- 2017-04-27 ADD-S H2017-00051対応 
                      WHEN c205a.reason = 'A313' THEN 'AGC3'
                      WHEN c205a.reason = 'A314' THEN 'AGC3'
-- 2017-04-27 ADD-E 
                      WHEN c205a.reason in ('C101','A208','F001','F002') 
                                  THEN 
                                  ( CASE itcna.agc
                                        WHEN 'AGC1' THEN 'AGC1'
                                        WHEN 'AGC2' THEN 'AGC2'
                                        WHEN 'AGC3' THEN 'AGC3'
                                        WHEN 'AGC4' THEN 'AGC4'
                                        WHEN 'AGC5' THEN 'AGC5'
                                        WHEN 'AGC6' THEN 'AGC6'
                                        WHEN 'AGC7' THEN 'AGC3'       -- AGC7は建設仮勘定を設定する
                                        WHEN 'AGT2' THEN 'AGT2'
                                        WHEN 'AGT4' THEN 'AGT4'
                                        WHEN 'AGT5' THEN 'AGT5'
                                        WHEN 'AGT6' THEN 'AGT6'
                                        ELSE 'AGC9'
                                   END )
                    ELSE 'AGC9'
                    END                 AS agc             -- ＡＣ区分
                  , ( c205a.buy_amt
                        * CASE c205a.in_out_code
                            WHEN 4  THEN -1
                            WHEN 12 THEN -1
                            WHEN 22 THEN -1
                            ELSE          1
                          END
                    ) AS buy_amt         -- 受入金額
                  , ( CEIL(
                          NVL(
                              c_f1199q.fn_get_cost_costitm( c205a.ccn
                                                          , c205a.item
                                                          , c205a.revision
                                                          , c205a.rec_date )
                            , 0) * c205a.buy_qty)
                        * CASE c205a.in_out_code
                            WHEN 4  THEN -1
                            WHEN 12 THEN -1
                            WHEN 22 THEN -1
                            ELSE          1
                          END
                    ) AS std_amt                     -- 標準金額
-- 2017-04-27 ADD-S H2017-00051対応 
                  , c205a.reason                     -- 理由コード
-- 2017-04-27 ADD-E 
               FROM c_c205d    c205a                               -- <peve受入実績>
                    INNER JOIN mas_loc     mloca                   -- <マスタロケーション>
                            ON c205a.ccn      = mloca.ccn
                           AND c205a.mas_loc  = mloca.mas_loc
                           AND SUBSTR( mloca.user_alpha1, 1, 1) = ' ' -- ユーザ領域１ = １バイト目が' '(直材)
                    INNER JOIN itccnadd    itada                   -- <品目マスタ追加情報>
                            ON c205a.ccn      = itada.ccn
                           AND c205a.item     = itada.item
                           AND c205a.revision = itada.revision
                           AND itada.cust_supplied <> 'Y'          -- 顧客支給品フラグ <> 'Y' (顧客支給品でない)
                    LEFT OUTER JOIN item_ccn    itcna              -- <品目マスタ>
                            ON c205a.ccn      = itcna.ccn
                           AND c205a.item     = itcna.item
                           AND c205a.revision = itcna.revision
              WHERE c205a.ccn    = x_ccn
                AND (    ( c205a.reason IN ('A101','C101','A208','F001','F002') )
                      or ( c205a.reason like 'A3%' )
                     )  
                AND TRUNC( c205a.rec_date ) >= TO_DATE( x_year_month || '01', 'YYYYMMDD')
                AND TRUNC( c205a.rec_date ) <= LAST_DAY(TO_DATE( x_year_month || '01', 'YYYYMMDD'))
           ) zrec
           LEFT OUTER JOIN use_mst_charge_01_a        uchg          -- <賦課部門マスタ>
                   ON zrec.budget_group = uchg.code
           LEFT OUTER JOIN use_mst_segment_mapping_a  useg          -- <賦課部門セグメント対応マスタ>
                   ON zrec.budget_group = useg.charge_code
           LEFT OUTER JOIN ( SELECT SUBSTR( code_key2, 1, 5)
                                                      AS project_cd
                                  , characters_short1 AS ap_project_cd -- <会計プロジェクトコード>
                               FROM c_x107d
                              WHERE ccn       = x_ccn
                                AND mas_loc   = 'ALL'
                                AND code_key1 = 'PEVE_PROJECT'
                           ) x107                                   -- <汎用マスタ>
                   ON zrec.project_cd = x107.project_cd
     WHERE zrec.agc <> 'AGC1'
     ORDER BY
           zrec.ym
         , zrec.budget_group
         , zrec.project_cd
         , zrec.vat_rate
         , zrec.agc
    ;


  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                 VARCHAR2(1024);           -- 作業領域
  g_x107d_dr_dir_mat       c_x107d%ROWTYPE;          -- 汎用マスタ（借方－直接材料費）
  g_x107d_dr_mat_pur       c_x107d%ROWTYPE;          -- 汎用マスタ（借方－仕入材料価格差）
  g_x107d_cr_dir_mat       c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差1）
  g_x107d_dr_exp_mat_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－間接材料費（生産））
  g_x107d_cr_exp_mat_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差2）
  g_x107d_dr_sp_exp_mat    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－特定間接材料費）
  g_x107d_cr_sp_exp_mat    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差3）
  g_x107d_dr_met_pat       c_x107d%ROWTYPE;          -- 汎用マスタ（借方－建設仮勘定）
  g_x107d_cr_met_pat       c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差4）
  g_x107d_dr_res_cst_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－研究費（生産））
  g_x107d_cr_res_cst_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差5）
  g_x107d_dr_res_cst_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－研究費（一般））
  g_x107d_cr_res_cst_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差6）
  g_x107d_dr_sp_res_cst_pr c_x107d%ROWTYPE;          -- 汎用マスタ（借方－特定研究費（生産））
  g_x107d_cr_sp_res_cst_pr c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差7）
  g_x107d_dr_sp_res_cst_ge c_x107d%ROWTYPE;          -- 汎用マスタ（借方－特定研究費（一般））
  g_x107d_cr_sp_res_cst_ge c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差8）
  g_x107d_dr_rep_cst_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費（生産））
  g_x107d_cr_rep_cst_pr    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差9）
  g_x107d_dr_rep_cst_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費（一般））
  g_x107d_cr_rep_cst_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差10）
  g_x107d_dr_rep_t_cst_pr  c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費‐突発（生産））
  g_x107d_cr_rep_t_cst_pr  c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差11）
  g_x107d_dr_rep_t_cst_ge  c_x107d%ROWTYPE;          -- 汎用マスタ（借方－修繕費‐突発（一般））
  g_x107d_cr_rep_t_cst_ge  c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差12）
  g_x107d_dr_sup_pr        c_x107d%ROWTYPE;          -- 汎用マスタ（借方－消耗品費（生産））
  g_x107d_cr_sup_pr        c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差13）
  g_x107d_dr_sup_ge        c_x107d%ROWTYPE;          -- 汎用マスタ（借方－消耗品費（一般））
  g_x107d_cr_sup_ge        c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差14）
  g_x107d_dr_sp_sup_pr     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－特定消耗品費（生産））
  g_x107d_cr_sp_sup_pr     c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差15）
  g_x107d_dr_sp_sup_ge     c_x107d%ROWTYPE;          -- 汎用マスタ（借方－特定消耗品費（一般））
  g_x107d_cr_sp_sup_ge     c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差16）
  g_x107d_dr_etc           c_x107d%ROWTYPE;          -- 汎用マスタ（借方－仮払金）
  g_x107d_cr_etc           c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差17）
  g_x107d_dr_exp_mat_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（借方－間接材料費（一般））
  g_x107d_cr_exp_mat_ge    c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差18）
-- 2017-04-27 ADD-S H2017-00051対応 
  g_x107d_dr_tool          c_x107d%ROWTYPE;          -- 汎用マスタ（借方－直接工具費）
  g_x107d_cr_tool          c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差19）
  g_x107d_dr_adv           c_x107d%ROWTYPE;          -- 汎用マスタ（借方－前払費用）
  g_x107d_cr_adv           c_x107d%ROWTYPE;          -- 汎用マスタ（貸方－仕入材料価格差20）
-- 2017-04-27 ADD-E 


  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    ) RETURN NUMBER;

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    );

  -- 会計連携仕訳情報削除
  PROCEDURE pr_delete_w501d(
      p_year_month  IN  VARCHAR2
    );

  -- [材料費計上仕訳情報(直接材料費分)]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_dir_material_cost(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    , p_cr_date     IN  DATE
    , p_input_no    IN OUT NUMBER
    );

  -- [材料費計上仕訳情報(間接材料費分)]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_exp_material_cost(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    , p_cr_date     IN  DATE
    , p_input_no    IN OUT NUMBER
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 材料費計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1102q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1102q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1102q_main';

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
  v_ret_code := fn_main( p_ccn, p_year_month );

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

END fn_f1102q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して材料仕訳計上情報を作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_peve_month          VARCHAR2(6);              -- peve業務年月
  v_year_month          VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_input_no            NUMBER(8) := 1200001;     -- 入力番号(連番)
  v_cr_date             DATE;                     -- 作成日
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理年月を設定
  IF p_year_month IS NULL THEN
    -- システム日付の前月
    v_year_month := TO_CHAR(ADD_MONTHS( SYSDATE, -1), 'YYYYMM');
  ELSE
    -- 処理年月を設定
    v_year_month := p_year_month;
  END IF;

  -- 処理年月をログ出力
  g_buffer := '【処理年月】' || v_year_month;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 汎用マスタを取得する
  pr_get_x107d( p_ccn);

  -- [会計連携仕訳情報]を削除
  pr_delete_w501d( v_year_month);

  -- 作成日
  v_cr_date := sysdate;


  -- [材料費計上仕訳情報(直接材料費分)]を検索して、[会計連携仕訳情報]に追加
  pr_dir_material_cost( p_ccn, v_year_month, v_cr_date, v_input_no);

  -- [材料費計上仕訳情報(間接材料費分)]を検索して、[会計連携仕訳情報]に追加
  pr_exp_material_cost( p_ccn, v_year_month, v_cr_date, v_input_no);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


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

  -- ■ 直接材料費
  -- 汎用マスタを検索（借方－直接材料費）
  v_code_key2 := c_x107d_key2_dr_dir_mat;
  SELECT *       INTO g_x107d_dr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－仕入材料価格差）
  v_code_key2 := c_x107d_key2_dr_mat_pur;
  SELECT *       INTO g_x107d_dr_mat_pur
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差1）
  v_code_key2 := c_x107d_key2_cr_dir_mat;
  SELECT *       INTO g_x107d_cr_dir_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- ■ 間接材料費
  -- 汎用マスタを検索（借方－間接材料費（生産））
  v_code_key2 := c_x107d_key2_dr_exp_mat_pr ;
  SELECT *       INTO g_x107d_dr_exp_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差2）
  v_code_key2 := c_x107d_key2_cr_exp_mat_pr ;
  SELECT *       INTO g_x107d_cr_exp_mat_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－特定間接材料費））
  v_code_key2 := c_x107d_key2_dr_sp_exp_mat;
  SELECT *       INTO g_x107d_dr_sp_exp_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差3）
  v_code_key2 := c_x107d_key2_cr_sp_exp_mat;
  SELECT *       INTO g_x107d_cr_sp_exp_mat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- ■ 建設仮勘定
  -- 汎用マスタを検索（借方－建設仮勘定）
  v_code_key2 := c_x107d_key2_dr_met_pat;
  SELECT *       INTO g_x107d_dr_met_pat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差4）
  v_code_key2 := c_x107d_key2_cr_met_pat;
  SELECT *       INTO g_x107d_cr_met_pat
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- ■ 研究費
  -- 汎用マスタを検索（借方－研究費（生産））
  v_code_key2 := c_x107d_key2_dr_res_cst_pr;
  SELECT *       INTO g_x107d_dr_res_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差5）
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

  -- 汎用マスタを検索（貸方－仕入材料価格差6）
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

  -- 汎用マスタを検索（貸方－仕入材料価格差7）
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

  -- 汎用マスタを検索（貸方－仕入材料価格差8）
  v_code_key2 := c_x107d_key2_cr_sp_res_cst_ge;
  SELECT *       INTO g_x107d_cr_sp_res_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- ■ 修繕費

  -- 汎用マスタを検索（借方－修繕費（生産））
  v_code_key2 := c_x107d_key2_dr_rep_cst_pr;
  SELECT *       INTO g_x107d_dr_rep_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差9）
  v_code_key2 := c_x107d_key2_cr_rep_cst_pr;
  SELECT *       INTO g_x107d_cr_rep_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費（一般））
  v_code_key2 := c_x107d_key2_dr_rep_cst_ge;
  SELECT *       INTO g_x107d_dr_rep_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差10）
  v_code_key2 := c_x107d_key2_cr_rep_cst_ge;
  SELECT *       INTO g_x107d_cr_rep_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費‐突発（生産））
  v_code_key2 := c_x107d_key2_dr_rep_t_cst_pr;
  SELECT *       INTO g_x107d_dr_rep_t_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差11）
  v_code_key2 := c_x107d_key2_cr_rep_t_cst_pr;
  SELECT *       INTO g_x107d_cr_rep_t_cst_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費‐突発（一般））
  v_code_key2 := c_x107d_key2_dr_rep_t_cst_ge;
  SELECT *       INTO g_x107d_dr_rep_t_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差12）
  v_code_key2 := c_x107d_key2_cr_rep_t_cst_ge;
  SELECT *       INTO g_x107d_cr_rep_t_cst_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- ■ 消耗品費

  -- 汎用マスタを検索（借方－消耗品費（生産））
  v_code_key2 := c_x107d_key2_dr_sup_pr;
  SELECT *       INTO g_x107d_dr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差13）
  v_code_key2 := c_x107d_key2_cr_sup_pr;
  SELECT *       INTO g_x107d_cr_sup_pr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（一般））
  v_code_key2 := c_x107d_key2_dr_sup_ge;
  SELECT *       INTO g_x107d_dr_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差14）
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

  -- 汎用マスタを検索（貸方－仕入材料価格差15）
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

  -- 汎用マスタを検索（貸方－仕入材料価格差16）
  v_code_key2 := c_x107d_key2_cr_sp_sup_ge;
  SELECT *       INTO g_x107d_cr_sp_sup_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- ■ 仮払金
  -- 汎用マスタを検索（借方－仮払金）
  v_code_key2 := c_x107d_key2_dr_etc;
  SELECT *       INTO g_x107d_dr_etc
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差17）
  v_code_key2 := c_x107d_key2_cr_etc;
  SELECT *       INTO g_x107d_cr_etc
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;


  -- ■ 間接材料費
  -- 汎用マスタを検索（借方－間接材料費（一般））
  v_code_key2 := c_x107d_key2_dr_exp_mat_ge ;
  SELECT *       INTO g_x107d_dr_exp_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差18）
  v_code_key2 := c_x107d_key2_cr_exp_mat_ge ;
  SELECT *       INTO g_x107d_cr_exp_mat_ge
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

-- 2017-04-27 ADD-S H2017-00051対応 
  -- ■ 直接工具費
  -- 汎用マスタを検索（借方－直接工具費）
  v_code_key2 := c_x107d_key2_dr_tool ;
  SELECT *       INTO g_x107d_dr_tool
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差19）
  v_code_key2 := c_x107d_key2_cr_tool ;
  SELECT *       INTO g_x107d_cr_tool
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- ■ 前払費用
  -- 汎用マスタを検索（借方－前払費用）
  v_code_key2 := c_x107d_key2_dr_adv ;
  SELECT *       INTO g_x107d_dr_adv
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－仕入材料価格差20）
  v_code_key2 := c_x107d_key2_cr_adv ;
  SELECT *       INTO g_x107d_cr_adv
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;
-- 2017-04-27 ADD-E 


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
  機能   : 会計連係情報削除
  概要   : 会計連携情報テーブルを削除する
  名前   : pr_delete_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理年月
*******************************************************************************/
PROCEDURE pr_delete_w501d(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_del_count           NUMBER;                   -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_w501d';

  -- [会計連携仕訳情報]を削除
  DELETE
    FROM c_w501d
   WHERE output_type    =    g_x107d_dr_dir_mat.characters_short1 -- ファイル出力単位区分
     AND journal_type   IN ( g_x107d_dr_dir_mat.characters_short2
                           , g_x107d_dr_exp_mat_pr.characters_short2
                           , g_x107d_dr_exp_mat_ge.characters_short2
                           , g_x107d_dr_sp_exp_mat.characters_short2
                           , g_x107d_dr_met_pat.characters_short2
                           , g_x107d_dr_res_cst_pr.characters_short2
                           , g_x107d_dr_res_cst_ge.characters_short2
                           , g_x107d_dr_sp_res_cst_pr.characters_short2
                           , g_x107d_dr_sp_res_cst_ge.characters_short2
                           , g_x107d_dr_rep_cst_pr.characters_short2
                           , g_x107d_dr_rep_cst_ge.characters_short2
                           , g_x107d_dr_rep_t_cst_pr.characters_short2
                           , g_x107d_dr_rep_t_cst_ge.characters_short2
                           , g_x107d_dr_sup_pr.characters_short2
                           , g_x107d_dr_sup_ge.characters_short2
                           , g_x107d_dr_sp_sup_pr.characters_short2
                           , g_x107d_dr_sp_sup_ge.characters_short2
                           , g_x107d_dr_etc.characters_short2
-- 2017-04-27 ADD-S H2017-00051対応 
                           , g_x107d_dr_tool.characters_short2
                           , g_x107d_dr_adv.characters_short2
-- 2017-04-27 ADD-E 
                           )                                   -- 仕訳パターン区分
     AND ccn            =    g_x107d_dr_dir_mat.characters_short4 -- 会社コード（２桁）
     AND SUBSTR( journal_date, 1, 6) = p_year_month            -- 伝票日付
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '会計連携情報 削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 会計連携仕訳情報削除エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0226, c_message_E0226);
    g_buffer := 'ファイル出力単位区分：' || g_x107d_dr_dir_mat.characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕訳パターン区分：'     || g_x107d_dr_dir_mat.characters_short2
                                  || ',' || g_x107d_dr_exp_mat_pr.characters_short2
                                  || ',' || g_x107d_dr_exp_mat_ge.characters_short2
                                  || ',' || g_x107d_dr_sp_exp_mat.characters_short2
                                  || ',' || g_x107d_dr_met_pat.characters_short2
                                  || ',' || g_x107d_dr_res_cst_pr.characters_short2
                                  || ',' || g_x107d_dr_res_cst_ge.characters_short2
                                  || ',' || g_x107d_dr_sp_res_cst_pr.characters_short2
                                  || ',' || g_x107d_dr_sp_res_cst_ge.characters_short2
                                  || ',' || g_x107d_dr_rep_cst_pr.characters_short2
                                  || ',' || g_x107d_dr_rep_cst_ge.characters_short2
                                  || ',' || g_x107d_dr_rep_t_cst_pr.characters_short2
                                  || ',' || g_x107d_dr_rep_t_cst_ge.characters_short2
                                  || ',' || g_x107d_dr_sup_pr.characters_short2
                                  || ',' || g_x107d_dr_sup_ge.characters_short2
                                  || ',' || g_x107d_dr_sp_sup_pr.characters_short2
                                  || ',' || g_x107d_dr_sp_sup_ge.characters_short2
                                  || ',' || g_x107d_dr_etc.characters_short2
-- 2017-04-27 ADD-S H2017-00051対応 
                                  || ',' || g_x107d_dr_tool.characters_short2
                                  || ',' || g_x107d_dr_adv.characters_short2;
-- 2017-04-27 ADD-E 
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：'           || g_x107d_dr_dir_mat.characters_short4;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '伝票日付（年月）：'     || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_w501d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 材料費計上仕訳作成
  概要   : 対象の会社コード、年月で材料費計上仕訳を作成する
  名前   : pr_dir_material_cost
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_cr_date    : IN  作成日
    p_input_no   : IN OUT 伝票番号
*******************************************************************************/
PROCEDURE pr_dir_material_cost(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  , p_cr_date     IN  DATE
  , p_input_no    IN OUT NUMBER
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;      -- 会計連携仕訳情報
  v_line_no             NUMBER(2);            -- 行番号
  v_line_no_dr          NUMBER(2) := 0;       -- 行番号（借方）
  v_line_no_cr          NUMBER(2) := 0;       -- 行番号（貸方）
  v_account_type        CHAR(1);              -- 貸借区分
  v_amt                 NUMBER(18,3);         -- 金額
  v_sum_amt             NUMBER(18,3) := 0;    -- 合計金額
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  v_ins_count           NUMBER(10) := 0;      -- 追加件数
  v_ref_vat_amt         NUMBER(18,3);         -- 参考消費税
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_dir_material_cost';

  -- 材料費計上仕訳を検索する
  FOR rec IN cur_dir_material_cost (
      p_ccn
    , p_year_month
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 貸方用金額初期化
    -- 行番号クリア
    v_line_no_dr := 0;
    v_line_no_cr := 0;
    -- 合計金額クリア
    v_sum_amt := 0;

    ----------------
    -- 借方の編集
    ----------------

    ----------------
    -- 直接材料費
    ----------------

    -- 直接材料費の貸借判定
    IF rec.sum_std_amt >= 0 THEN
      -- 貸借区分（借方）
      v_account_type := c_debit;
      -- 借方行番号設定
      v_line_no_dr := v_line_no_dr + 1;
      v_line_no := v_line_no_dr;
      -- 金額
      v_amt := ROUND( rec.sum_std_amt, 0);
    ELSE
      -- 貸借区分（貸方 逆仕訳）
      v_account_type := c_credit;
      -- 貸方行番号設定
      v_line_no_cr := v_line_no_cr + 1;
      v_line_no := v_line_no_cr;
      -- 金額
      v_amt := ROUND( rec.sum_std_amt, 0) * -1;
    END IF;
    -- 参考消費税
    v_ref_vat_amt := ROUND( v_amt * rec.vat_rate / 100.000, 0);

    -- 貸方金額を加算
    v_sum_amt := v_sum_amt + rec.sum_std_amt;

    -- レコードを編集
    v_w501d.create_date      := p_cr_date;                                        -- 作成日
    v_w501d.output_type      := NVL( g_x107d_dr_dir_mat.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_dr_dir_mat.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(p_input_no, 'FM00000000');                -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_dr_dir_mat.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_dr_dir_mat.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                                  -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_dr_dir_mat.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := v_line_no;                                        -- 行番号 : 借方で連番
    v_w501d.account_type     := v_account_type;                                   -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_dr_dir_mat.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                                 -- 会計部門コード : 予算単位コード
    v_w501d.detail           := NVL( g_x107d_dr_dir_mat.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := rec.project_cd;                                   -- 集計拡張コード１ : プロジェクトコード
    v_w501d.search_extend_1  := rec.user_alpha3;                                  -- 検索拡張コード１ : ユーザー文字３（決裁番号）
    v_w501d.search_extend_2  := NVL( g_x107d_dr_dir_mat.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( g_x107d_dr_mat_pur.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０
    v_w501d.vendor           := NVL( g_x107d_dr_dir_mat.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := rec.segment_code;                                 -- セグメントコード : 賦課部門セグメント対応マスタ．セグメントコード
    v_w501d.payee_vendor     := NVL( g_x107d_dr_dir_mat.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_dr_dir_mat.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_dr_dir_mat.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt;                                            -- 機能通貨発生金額 : 合計金額
    v_w501d.ref_vat_amt      := 0;                                                -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( g_x107d_dr_dir_mat.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_dr_dir_mat.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_dr_dir_mat.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                              -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                                -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                                -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                              -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                              -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                              -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                              -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                              -- ユーザ英字３
    v_w501d.user_num1        := 0;                                                -- ユーザ数字１
    v_w501d.user_num2        := 0;                                                -- ユーザ数字２
    v_w501d.user_num3        := 0;                                                -- ユーザ数字３
    v_w501d.user_date        := NULL;                                             -- ユーザ日付
    v_w501d.user_time        := ' ';                                              -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                  -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                    -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');       -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                   -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                    -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');       -- データ更新日時
    v_w501d.update_program   := c_program_name;                                   -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                    -- データ更新元リソース

    -- 直接材料費の借方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    --------------------
    -- 仕入材料価格差
    --------------------

    -- 価格差を算出
    v_amt := ROUND( rec.sum_buy_amt, 0) - ROUND( rec.sum_std_amt, 0);
    -- 貸方金額を加算
    v_sum_amt := v_sum_amt + v_amt;

    -- 価格差が０円でない場合、レコードを追加する
    IF v_amt <> 0 THEN

      -- 仕入材料価格差の貸借判定
      IF v_amt >= 0 THEN
        -- 貸借区分（借方）
        v_account_type := c_debit;
        -- 借方行番号設定
        v_line_no_dr := v_line_no_dr + 1;
        v_line_no := v_line_no_dr;
      ELSE
        -- 貸借区分（貸方 逆仕訳）
        v_account_type := c_credit;
        -- 貸方行番号設定
        v_line_no_cr := v_line_no_cr + 1;
        v_line_no := v_line_no_cr;
        -- 金額
        v_amt := v_amt * -1;
      END IF;

      -- 参考消費税
      v_ref_vat_amt := ROUND( v_amt * rec.vat_rate / 100.000, 0);

      -- レコードを編集
      v_w501d.create_date      := p_cr_date;                                        -- 作成日
      v_w501d.output_type      := NVL( g_x107d_dr_mat_pur.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
      v_w501d.journal_type     := NVL( g_x107d_dr_mat_pur.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
      v_w501d.input_no         := TO_CHAR( p_input_no, 'FM00000000');               -- 入力番号 : 連番
      v_w501d.input_sys_type   := NVL( g_x107d_dr_mat_pur.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
      v_w501d.ccn              := NVL( g_x107d_dr_mat_pur.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
      v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                                    -- 伝票日付 : 処理対象月の末日
      v_w501d.journal_note     := NVL( g_x107d_dr_mat_pur.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
      v_w501d.line_no          := v_line_no;                                        -- 行番号 : 借方で連番
      v_w501d.account_type     := v_account_type;                                   -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
      v_w501d.account_code     := NVL( g_x107d_dr_mat_pur.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := NVL( g_x107d_dr_mat_pur.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（予算単位コード）
      v_w501d.detail           := NVL( g_x107d_dr_mat_pur.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
      v_w501d.summary_extend_1 := NVL( g_x107d_dr_mat_pur.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
      v_w501d.search_extend_1  := NVL( g_x107d_dr_mat_pur.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
      v_w501d.search_extend_2  := rec.area_budget_group;                            -- 検索拡張コード２ : 地区
      v_w501d.search_extend_3  := NVL( g_x107d_dr_mat_pur.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０
      v_w501d.vendor           := NVL( g_x107d_dr_mat_pur.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
      v_w501d.segment_code     := NVL( g_x107d_dr_mat_pur.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
      v_w501d.payee_vendor     := NVL( g_x107d_dr_mat_pur.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
      v_w501d.vat_type         := NVL( g_x107d_dr_mat_pur.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
      v_w501d.vat_rate_type    := NVL( g_x107d_dr_mat_pur.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
      v_w501d.func_currency    := v_amt;                                            -- 機能通貨発生金額 : 受入合計金額
      v_w501d.ref_vat_amt      := 0;                                                -- 参考消費税金額 : 0固定
      v_w501d.tax_type         := NVL( g_x107d_dr_mat_pur.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
      v_w501d.remark           := NVL( g_x107d_dr_mat_pur.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
      v_w501d.contract_no      := NVL( g_x107d_dr_mat_pur.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
      v_w501d.currency_type    := ' ';                                              -- 取引通貨コード : ' '
      v_w501d.currency_rate    := 0;                                                -- 取引通貨レート : 0
      v_w501d.tran_currency    := 0;                                                -- 取引通貨発生金額 : 0
      v_w501d.output_flag      := '0';                                              -- ファイル出力フラグ : '0'
      v_w501d.output_date      := ' ';                                              -- ファイル出力日時 : ' '
      v_w501d.user_alpha1      := ' ';                                              -- ユーザ英字１
      v_w501d.user_alpha2      := ' ';                                              -- ユーザ英字２
      v_w501d.user_alpha3      := ' ';                                              -- ユーザ英字３
      v_w501d.user_num1        := 0;                                                -- ユーザ数字１
      v_w501d.user_num2        := 0;                                                -- ユーザ数字２
      v_w501d.user_num3        := 0;                                                -- ユーザ数字３
      v_w501d.user_date        := NULL;                                             -- ユーザ日付
      v_w501d.user_time        := ' ';                                              -- ユーザ時間
      v_w501d.lock_date        := TRUNC( SYSDATE);                                  -- タイムスタンプ日付
      v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                    -- タイムスタンプ時刻
      v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');        -- データ登録日時
      v_w501d.insert_program   := c_program_name;                                   -- データ登録元プログラム
      v_w501d.insert_id        := c_resource_id;                                    -- データ登録元リソース
      v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');        -- データ更新日時
      v_w501d.update_program   := c_program_name;                                   -- データ更新元プログラム
      v_w501d.update_id        := c_resource_id;                                    -- データ更新元リソース

      -- 仕入材料価格差の借方を追加
      c_f1199q.pr_add_w501d( c_program_name, v_w501d);

      -- 追加件数
      v_ins_count := v_ins_count + 1;

    END IF;


    ----------------
    -- 貸方の編集
    ----------------

    -- 貸方の貸借判定
    IF v_sum_amt >= 0 THEN
      -- 貸借区分（貸方）
      v_account_type := c_credit;
      -- 貸方行番号設定
      v_line_no_cr := v_line_no_cr + 1;
      v_line_no := v_line_no_cr;
      -- 金額
      v_amt := ROUND( v_sum_amt, 0);
    ELSE
      -- 貸借区分（借方 逆仕訳）
      v_account_type := c_debit;
      -- 借方行番号設定
      v_line_no_dr := v_line_no_dr + 1;
      v_line_no := v_line_no_dr;
      -- 金額
      v_amt := ROUND( v_sum_amt, 0) * -1;
    END IF;
    -- 参考消費税
    v_ref_vat_amt := ROUND( v_amt * rec.vat_rate / 100.000, 0);

    -- レコードを編集
    v_w501d.create_date      := p_cr_date;                                        -- 作成日
    v_w501d.output_type      := NVL( g_x107d_cr_dir_mat.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_cr_dir_mat.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(p_input_no, 'FM00000000');                -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_cr_dir_mat.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_cr_dir_mat.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                                  -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_cr_dir_mat.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := v_line_no;                                        -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type;                                   -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_cr_dir_mat.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( g_x107d_cr_dir_mat.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( g_x107d_cr_dir_mat.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( g_x107d_cr_dir_mat.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_cr_dir_mat.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_cr_dir_mat.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( g_x107d_cr_dir_mat.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０
    v_w501d.vendor           := NVL( g_x107d_cr_dir_mat.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( g_x107d_cr_dir_mat.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( g_x107d_cr_dir_mat.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_cr_dir_mat.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_cr_dir_mat.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_amt;                                            -- 機能通貨発生金額 : 合計金額
    v_w501d.ref_vat_amt      := 0;                                                -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( g_x107d_cr_dir_mat.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_cr_dir_mat.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_cr_dir_mat.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                              -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                                -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                                -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                              -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                              -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                              -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                              -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                              -- ユーザ英字３
    v_w501d.user_num1        := 0;                                                -- ユーザ数字１
    v_w501d.user_num2        := 0;                                                -- ユーザ数字２
    v_w501d.user_num3        := 0;                                                -- ユーザ数字３
    v_w501d.user_date        := NULL;                                             -- ユーザ日付
    v_w501d.user_time        := ' ';                                              -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                  -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                    -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');       -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                   -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                    -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');       -- データ更新日時
    v_w501d.update_program   := c_program_name;                                   -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                    -- データ更新元リソース

    -- 貸方を追加
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -- 入力番号をカウントアップ
    p_input_no := p_input_no + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '材料費計上仕訳（直接材料費分） 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報（直接材料費分） 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '材料費計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_dir_material_cost;



/*******************************************************************************
  タイプ : プロシージャ
  機能   : 材料費計上仕訳作成
  概要   : 対象の会社コード、年月で材料費計上仕訳を作成する
  名前   : pr_exp_material_cost
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_cr_date    : IN  作成日
    p_input_no   : IN OUT 伝票番号
*******************************************************************************/
PROCEDURE pr_exp_material_cost(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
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
  v_ref_vat_amt         NUMBER(18,3);         -- 参考消費税
  v_note                VARCHAR(200);         -- NOTE
-- 2016-10-06 ADD-S by FW)Kawasaki
  v_note64              VARCHAR(64);          -- NOTE64文字用
-- 2016-10-06 ADD-E
  v_keiri_flg           BOOLEAN;              -- 経理部固定フラグ
  v_etc_flg             BOOLEAN;              -- 仮払金判定フラグ
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_exp_material_cost';

  -- 材料費計上仕訳を検索する
  FOR rec IN cur_exp_material_cost (
      p_ccn
    , p_year_month
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 初期設定
    v_keiri_flg := FALSE;
    v_etc_flg := FALSE;
    
    -- 使用する汎用マスタを判定
    IF rec.agc = c_agc_exp_mat THEN      -- 間接材料費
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
    ELSIF rec.agc = c_agc_met_pat THEN   -- 建設仮勘定 or 直接工具費

-- 2017-04-27 ADD-S H2017-00051対応 
       IF rec.reason = c_reason_dr_tool THEN   -- 直接工具費
         v_x107d_wk_dr := g_x107d_dr_tool;
         v_x107d_wk_cr := g_x107d_cr_tool;
       ELSIF rec.reason = c_reason_dr_adv THEN   -- 前払費用
         v_x107d_wk_dr := g_x107d_dr_adv;
         v_x107d_wk_cr := g_x107d_cr_adv;
         v_keiri_flg := TRUE;               -- 経理部ON
         v_etc_flg := TRUE;                 -- 仮払金ON
       ELSE
-- 2017-04-27 ADD-E 
      v_x107d_wk_dr := g_x107d_dr_met_pat;
      v_x107d_wk_cr := g_x107d_cr_met_pat;
      v_keiri_flg := TRUE;               -- 経理部ON
-- 2017-04-27 ADD-S H2017-00051対応 
       END IF;
-- 2017-04-27 ADD-E 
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
      ELSE                                           -- 2（管理・販売・開発部）
        v_x107d_wk_dr := g_x107d_dr_sp_res_cst_ge;
        v_x107d_wk_cr := g_x107d_cr_sp_res_cst_ge;
      END IF;

    ELSIF rec.agc = c_agc_rep_cst THEN   -- 修繕費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_rep_cst_pr;
        v_x107d_wk_cr := g_x107d_cr_rep_cst_pr;
      ELSE                                           -- 2（管理・販売・開発部門）
        v_x107d_wk_dr := g_x107d_dr_rep_cst_ge;
        v_x107d_wk_cr := g_x107d_cr_rep_cst_ge;
      END IF;
   ELSIF rec.agc = c_agc_rep_t_cst THEN    -- 修繕費‐突発
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_rep_t_cst_pr;
        v_x107d_wk_cr := g_x107d_cr_rep_t_cst_pr;
      ELSE                                           -- 2（管理・販売・開発部）
        v_x107d_wk_dr := g_x107d_dr_rep_t_cst_ge;
        v_x107d_wk_cr := g_x107d_cr_rep_t_cst_ge;
      END IF;

    ELSIF rec.agc = c_agc_sup THEN       -- 消耗品費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_sup_pr;
        v_x107d_wk_cr := g_x107d_cr_sup_pr;
      ELSE                                           -- 2（管理・販売・開発部）
        v_x107d_wk_dr := g_x107d_dr_sup_ge;
        v_x107d_wk_cr := g_x107d_cr_sup_ge;
      END IF;
    ELSIF rec.agc = c_agc_sp_sup THEN    -- 特定消耗品費
      IF SUBSTR(rec.dep, 1, 1) = c_product_dep THEN  -- 1（生産関連部門）
        v_x107d_wk_dr := g_x107d_dr_sp_sup_pr;
        v_x107d_wk_cr := g_x107d_cr_sp_sup_pr;
      ELSE                                           -- 2（管理・販売・開発部）
        v_x107d_wk_dr := g_x107d_dr_sp_sup_ge;
        v_x107d_wk_cr := g_x107d_cr_sp_sup_ge;
      END IF;
-- 2017-04-27 ADD-S H2017-00051対応 
-- 2017-04-27 ADD-E 
    ELSE                                 -- 上記以外、仮払金
      v_x107d_wk_dr := g_x107d_dr_etc;
      v_x107d_wk_cr := g_x107d_cr_etc;
      v_keiri_flg := TRUE;               -- 経理部ON
      v_etc_flg := TRUE;                 -- 仮払金ON
    END IF;

    -- NOTEの特殊文字変換（会計連携禁止文字変換）
    v_note := '買掛金振替 仕入先' || rec.vendor || ' ' || rec.note;

-- 2016-10-06 ADD-S by FW)Kawasaki
    v_note64 := SUBSTRB(v_note,1,64);
    v_note := ' ';
    v_note := v_note64;    
-- 2016-10-06 ADD-E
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
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                             -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_wk_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                           -- 行番号 : 借方で連番
    v_w501d.account_type     := v_account_type_dr;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    IF v_keiri_flg = TRUE THEN
      v_w501d.department       := NVL( v_x107d_wk_dr.characters_short8, ' ');  -- 会計部門コード : 経理部
    ELSE
      v_w501d.department       := rec.budget_group;                            -- 会計部門コード : 予算単位コード
    END IF;
    v_w501d.detail           := NVL( v_x107d_wk_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    IF v_etc_flg = TRUE THEN
      v_w501d.summary_extend_1 := NVL( v_x107d_wk_dr.characters_short9, ' ');  -- 集計拡張コード１ : ブランク
    ELSE
      v_w501d.summary_extend_1 := rec.project_cd;                              -- 集計拡張コード１ : プロジェクトコード
    END IF;
    IF v_etc_flg = TRUE THEN
      v_w501d.search_extend_1  := NVL( v_x107d_wk_dr.characters_short10, ' ');   -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    ELSE
      v_w501d.search_extend_1  := rec.user_alpha3;                               -- 検索拡張コード１ : ユーザー文字３（決裁番号）
    END IF;
    v_w501d.search_extend_2  := rec.budget_group;                              -- 検索拡張コード２ : 予算単位
    v_w501d.search_extend_3  := rec.order_num;                                 -- 検索拡張コード３ : オーダー番号 or ブランク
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
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( p_year_month || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                             -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( v_x107d_wk_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                           -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_cr;                           -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_wk_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( v_x107d_wk_cr.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( v_x107d_wk_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_wk_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_wk_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( v_x107d_wk_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( v_x107d_wk_cr.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０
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

    -- 入力番号をカウントアップ
    p_input_no := p_input_no + 1;

  END LOOP;


  -- 処理結果ログ出力
  g_buffer := '材料費計上仕訳（間接材料費分） 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報（間接材料費分） 追加件数：' || TO_CHAR( v_ins_count);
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


END C_F1102Q;
/
