CREATE OR REPLACE PACKAGE GLOVIA.C_F1116Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 建仮振替(固定資産本勘定)仕訳バッチ
  概要   :
  名前   : C_F1116Q
  履歴   :
    2016-06-13  FW)YONEYAMA  新規作成  V1.000
*******************************************************************************/

  -- 建仮振替(固定資産本勘定)仕訳処理
  FUNCTION fn_f1116q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_ym           IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1116Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1116Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_F1116Q';
  c_resource_id               CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                   CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start           CONSTANT VARCHAR2(5)   := 'X001I';      -- 処理開始
  c_messageid_normal_end      CONSTANT VARCHAR2(5)   := 'X002I';      -- 正常終了
  c_messageid_abort_end       CONSTANT VARCHAR2(5)   := 'X009E';      -- 異常終了
  c_messageid_syserr          CONSTANT VARCHAR2(5)   := 'X999E';      -- システムエラー
  c_messageid_freemsg         CONSTANT VARCHAR2(5)   := 'X000I';      -- フリーメッセージ用

  -- 固定資産管理台帳更新エラー
  c_messageid_E0294           CONSTANT VARCHAR2(5)   := 'E0294';
  c_message_E0294             CONSTANT VARCHAR2(100) := '固定資産管理台帳[C_L210D]の更新でエラーが発生しました。';
  -- 汎用マスタエラー
  c_messageid_E0225           CONSTANT VARCHAR2(5)   := 'E0225';
  c_message_E0225             CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';


  c_glovia_null_string        CONSTANT VARCHAR2(1)   := ' ';          -- 空値
  c_space_small               CONSTANT VARCHAR2(1)   := ' ';          -- 半角スペース
  c_space_large               CONSTANT VARCHAR2(2)   := '　';         -- 全角スペース
  c_flg_y                     CONSTANT VARCHAR2(1)   := 'Y';          -- フラグ'Y'

  c_ret_code_ok               CONSTANT NUMBER(3)     := 0;            -- 正常終了
  c_ret_code_error            CONSTANT NUMBER(3)     := 100;          -- 異常終了

  c_debit                     CONSTANT VARCHAR2(1)   := '0';          -- 借方
  c_credit                    CONSTANT VARCHAR2(1)   := '1';          -- 貸方

  c_product_dep               CONSTANT VARCHAR2(1)   := '1';          -- 生産関連部門
  c_mgr_sail_dep              CONSTANT VARCHAR2(1)   := '2';          -- 管理・販売・開発部門

  c_mas_loc_all               CONSTANT VARCHAR2(3)   := 'ALL';        -- マスタロケーション＝'ALL'
  c_a120d_dev_depreciation    CONSTANT VARCHAR2(6)   := 'L00030';
  c_x107d_key1                CONSTANT VARCHAR2(18)  := 'ACCOUNT_IF_PATTERN';
                                                                      -- 汎用マスタ検索キー１
  c_x107d_key2_cp_ma_dr            CONSTANT VARCHAR2(3) := '385';     -- 汎用マスタ検索キー２：借方－建仮振替(固定資産本勘定)
  c_x107d_key2_cp_ma_cr            CONSTANT VARCHAR2(3) := '386';     -- 汎用マスタ検索キー２：貸方－建仮振替(固定資産本勘定)
  c_x107d_key2_cp_ca_pr_dr         CONSTANT VARCHAR2(3) := '387';     -- 汎用マスタ検索キー２：借方－建仮振替(消耗品費(建仮) 生産)
  c_x107d_key2_cp_ca_pr_cr         CONSTANT VARCHAR2(3) := '388';     -- 汎用マスタ検索キー２：貸方－建仮振替(消耗品費(建仮) 生産)
  c_x107d_key2_cp_ca_ge_dr         CONSTANT VARCHAR2(3) := '389';     -- 汎用マスタ検索キー２：借方－建仮振替(消耗品費(建仮) 一般)
  c_x107d_key2_cp_ca_ge_cr         CONSTANT VARCHAR2(3) := '390';     -- 汎用マスタ検索キー２：貸方－建仮振替(消耗品費(建仮) 一般)
  c_x107d_key2_cp_res_pr_dr        CONSTANT VARCHAR2(3) := '391';     -- 汎用マスタ検索キー２：借方－建仮振替(研究費(建仮) 生産)
  c_x107d_key2_cp_res_pr_cr        CONSTANT VARCHAR2(3) := '392';     -- 汎用マスタ検索キー２：貸方－建仮振替(研究費(建仮) 生産)
  c_x107d_key2_cp_res_ge_dr        CONSTANT VARCHAR2(3) := '393';     -- 汎用マスタ検索キー２：借方－建仮振替(研究費(建仮) 一般)
  c_x107d_key2_cp_res_ge_cr        CONSTANT VARCHAR2(3) := '394';     -- 汎用マスタ検索キー２：貸方－建仮振替(研究費(建仮) 一般)
  c_x107d_key2_cp_res_id_pr_dr     CONSTANT VARCHAR2(3) := '395';     -- 汎用マスタ検索キー２：借方－建仮振替(研究費_特定(建仮) 生産)
  c_x107d_key2_cp_res_id_pr_cr     CONSTANT VARCHAR2(3) := '396';     -- 汎用マスタ検索キー２：貸方－建仮振替(研究費_特定(建仮) 生産)
  c_x107d_key2_cp_res_id_ge_dr     CONSTANT VARCHAR2(3) := '397';     -- 汎用マスタ検索キー２：借方－建仮振替(研究費_特定(建仮) 一般)
  c_x107d_key2_cp_res_id_ge_cr     CONSTANT VARCHAR2(3) := '398';     -- 汎用マスタ検索キー２：貸方－建仮振替(研究費_特定(建仮) 一般)
  c_x107d_key2_cp_im_pr_dr         CONSTANT VARCHAR2(3) := '399';     -- 汎用マスタ検索キー２：借方－建仮振替(間接材料費(建仮) 生産)
  c_x107d_key2_cp_im_pr_cr         CONSTANT VARCHAR2(3) := '400';     -- 汎用マスタ検索キー２：貸方－建仮振替(間接材料費(建仮) 生産)
  c_x107d_key2_cp_im_ge_dr         CONSTANT VARCHAR2(3) := '401';     -- 汎用マスタ検索キー２：借方－建仮振替(間接材料費(建仮) 一般)
  c_x107d_key2_cp_im_ge_cr         CONSTANT VARCHAR2(3) := '402';     -- 汎用マスタ検索キー２：貸方－建仮振替(間接材料費(建仮) 一般)
  c_x107d_key2_cp_rep_pr_dr        CONSTANT VARCHAR2(3) := '403';     -- 汎用マスタ検索キー２：借方－建仮振替(修繕費(建仮) 生産)
  c_x107d_key2_cp_rep_pr_cr        CONSTANT VARCHAR2(3) := '404';     -- 汎用マスタ検索キー２：貸方－建仮振替(修繕費(建仮) 生産)
  c_x107d_key2_cp_rep_ge_dr        CONSTANT VARCHAR2(3) := '405';     -- 汎用マスタ検索キー２：借方－建仮振替(修繕費(建仮) 一般)
  c_x107d_key2_cp_rep_ge_cr        CONSTANT VARCHAR2(3) := '406';     -- 汎用マスタ検索キー２：貸方－建仮振替(修繕費(建仮) 一般)
  c_x107d_key2_cp_me_pr_dr         CONSTANT VARCHAR2(3) := '407';     -- 汎用マスタ検索キー２：借方－建仮振替(雑費(建仮) 生産)
  c_x107d_key2_cp_me_pr_cr         CONSTANT VARCHAR2(3) := '408';     -- 汎用マスタ検索キー２：貸方－建仮振替(雑費(建仮) 生産)
  c_x107d_key2_cp_me_ge_dr         CONSTANT VARCHAR2(3) := '409';     -- 汎用マスタ検索キー２：借方－建仮振替(雑費(建仮) 一般)
  c_x107d_key2_cp_me_ge_cr         CONSTANT VARCHAR2(3) := '410';     -- 汎用マスタ検索キー２：貸方－建仮振替(雑費(建仮) 一般)
  c_x107d_key2_cp_ca_id_pr_dr      CONSTANT VARCHAR2(3) := '411';     -- 汎用マスタ検索キー２：借方－建仮振替(特定消耗品費(建仮) 生産)
  c_x107d_key2_cp_ca_id_pr_cr      CONSTANT VARCHAR2(3) := '412';     -- 汎用マスタ検索キー２：貸方－建仮振替(特定消耗品費(建仮) 生産)
  c_x107d_key2_cp_ca_id_ge_dr      CONSTANT VARCHAR2(3) := '413';     -- 汎用マスタ検索キー２：借方－建仮振替(特定消耗品費(建仮) 一般)
  c_x107d_key2_cp_ca_id_ge_cr      CONSTANT VARCHAR2(3) := '414';     -- 汎用マスタ検索キー２：貸方－建仮振替(特定消耗品費(建仮) 一般)
  c_x107d_key2_cp_im_id_pr_dr      CONSTANT VARCHAR2(3) := '415';     -- 汎用マスタ検索キー２：借方－建仮振替(特定間接材料費(建仮) 生産)
  c_x107d_key2_cp_im_id_pr_cr      CONSTANT VARCHAR2(3) := '416';     -- 汎用マスタ検索キー２：貸方－建仮振替(特定間接材料費(建仮) 生産)
  c_x107d_key2_cp_im_id_ge_dr      CONSTANT VARCHAR2(3) := '417';     -- 汎用マスタ検索キー２：借方－建仮振替(特定間接材料費(建仮) 一般)
  c_x107d_key2_cp_im_id_ge_cr      CONSTANT VARCHAR2(3) := '418';     -- 汎用マスタ検索キー２：貸方－建仮振替(特定間接材料費(建仮) 一般)
  c_x107d_key2_cp_ren_pr_dr        CONSTANT VARCHAR2(3) := '419';     -- 汎用マスタ検索キー２：借方－建仮振替(賃借料(建仮) 生産)
  c_x107d_key2_cp_ren_pr_cr        CONSTANT VARCHAR2(3) := '420';     -- 汎用マスタ検索キー２：貸方－建仮振替(賃借料(建仮) 生産)
  c_x107d_key2_cp_ren_ge_dr        CONSTANT VARCHAR2(3) := '421';     -- 汎用マスタ検索キー２：借方－建仮振替(賃借料(建仮) 一般)
  c_x107d_key2_cp_ren_ge_cr        CONSTANT VARCHAR2(3) := '422';     -- 汎用マスタ検索キー２：貸方－建仮振替(賃借料(建仮) 一般)

  c_pattern_consumable        CONSTANT VARCHAR2(6)   := '531605';     -- 消耗品費(建仮)
  c_pattern_res_ex            CONSTANT VARCHAR2(6)   := '532300';     -- 研究費(建仮)
  c_pattern_res_ex_spec       CONSTANT VARCHAR2(6)   := '532310';     -- 研究費_特定(建仮)
  c_pattern_indirect          CONSTANT VARCHAR2(6)   := '533420';     -- 間接材料費(建仮)
  c_pattern_repair            CONSTANT VARCHAR2(6)   := '540130';     -- 修繕費(建仮)
  c_pattern_miscellaneous     CONSTANT VARCHAR2(6)   := '540940';     -- 雑費(建仮)
  c_pattern_consumable_spec   CONSTANT VARCHAR2(6)   := '541206';     -- 特定消耗品費(建仮)
  c_pattern_indirect_spec     CONSTANT VARCHAR2(6)   := '541207';     -- 特定間接材料費(建仮)
  c_pattern_rent              CONSTANT VARCHAR2(6)   := '543540';     -- 賃借料(建仮)

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [固定資産管理台帳]と[会計固定資産管理台帳] から建仮振替(固定資産本勘定)仕訳を検索カーソル
  CURSOR cur_fixed_assets(
      x_ccn         VARCHAR2
    , x_proc_ym     VARCHAR2
  )
  IS
    SELECT l210d.ccn                                           -- 会社コード
         , l210d.assets_no                                     -- 固定資産番号
         , l210d.revision                                      -- 版数
         , l210d.assets_short_name                             -- 固定資産短名称
         , l210d.amount                                        -- 金額
         , NVL( l201d.project_code, c_glovia_null_string )  AS project_code     -- プロジェクトコード
         , l210d.approval_no                                   -- 稟議決裁番号
         , l210d.approval_bno                                  -- 稟議枝番
         , l210d.main_vendor_code                              -- 代表取引先コード(会計取引先コード)
         , l210d.plan_bumon_code                               -- 計画部門コード
         , l210d.plan_bumon_name                               -- 計画部門名称
         , a120d.free_alpha9            AS expenses_flag       -- 経費フラグ
         , mst01.attribute1             AS dep                 -- 属性1（部門）
         , a120d.free_alpha8            AS account_code        -- 会計連携勘定科目
    FROM
      c_l210d  l210d   -- <固定資産管理台帳>
      LEFT OUTER JOIN  use_mst_charge_01_a  mst01  -- <賦課部門マスタ>
                   ON  mst01.code   = l210d.plan_bumon_code     -- コード(計画部門コード)
      LEFT OUTER JOIN  ( SELECT  DISTINCT
                             ccn
                           , free_alpha1           -- 自由項目英字１（有効開始日）
                           , free_alpha2           -- 自由項目英字２（有効終了日）
                           , free_alpha3           -- 自由項目英字３（用途種類大分類）
                           , free_alpha4           -- 自由項目英字４（用途種類中分類）
                           , free_alpha7           -- 自由項目英字７（固定資産勘定科目）
                           , free_alpha8           -- 自由項目英字８（会計連携勘定科目）
                           , free_alpha9           -- 自由項目英字９（経費フラグ）
                         FROM
                           c_a120d
                         WHERE
                               ccn    = x_ccn                         -- 会社コード
                           AND div_no = c_a120d_dev_depreciation      -- 区分コード
                        ) a120d
                   ON
                       a120d.ccn           = l210d.ccn                             -- 会社コード
                  AND  a120d.free_alpha1  <= TO_CHAR(l210d.repay_date,'YYYYMMDD')  -- 自由項目英字１（有効開始日）
                  AND  a120d.free_alpha2  >= TO_CHAR(l210d.repay_date,'YYYYMMDD')  -- 自由項目英字２（有効終了日）
                  AND  a120d.free_alpha3   = l210d.large_class_code                -- 自由項目英字３（用途種類大分類）
                  AND  a120d.free_alpha4   = SUBSTR(l210d.middle_class_code,3,2)   -- 自由項目英字４（用途種類中分類）
                  AND  a120d.free_alpha7   = l210d.assets_account_code             -- 自由項目英字７（固定資産勘定科目）
      LEFT OUTER JOIN  c_l214d  l214d            -- <会計固定資産管理台帳>
                   ON  l214d.assets_no   = l210d.assets_no        -- 固定資産番号
                  AND  l214d.revision    = l210d.revision         -- 資産枝番
      LEFT OUTER JOIN  c_l205d  l205d            -- <稟議決裁ヘッダ情報>
                   ON  l205d.ccn         = l210d.ccn            -- 会社コード
                  AND  l205d.approval_no = l210d.approval_no    -- 稟議決裁番号
      LEFT OUTER JOIN  c_l201d  l201d            -- <事業計画ヘッダ情報>
                   ON  l201d.ccn              = l205d.ccn                 -- 会社コード
                  AND  l201d.business_plan_no = l205d.business_plan_no    -- 事業計画番号
    WHERE
          l210d.ccn                      = x_ccn                -- 会社コード
      AND (     (      l214d.assets_no   = l210d.assets_no      -- 固定資産番号   ※会計固定資産管理台帳と固定資産管理台帳に登録済
                  AND  l214d.revision    = l210d.revision       -- 資産枝番
                  AND (    a120d.free_alpha9 = c_glovia_null_string                  -- 自由項目英字９（経費フラグ）
                        OR a120d.free_alpha9 IS NULL
                      )
                )
            OR  (      l214d.ccn IS NULL                        -- 会計固定資産管理台帳に存在しない
                  AND  a120d.free_alpha9 = c_flg_y                               -- 自由項目英字９（経費フラグ）
                )
          )
      AND (    l210d.user_alpha2 IS NULL                                           -- ユーザ英字２(会計連携日）
            OR l210d.user_alpha2 = c_glovia_null_string
          )
      AND TRUNC( l210d.repay_date ) <= TO_DATE( x_proc_ym || '01', 'YYYYMMDD') - 1   -- 処理年月の前月末まで
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                    VARCHAR2(1024);      -- 作業領域
  g_x107d_cp_ma_dr            c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(固定資産本勘定)
  g_x107d_cp_ma_cr            c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(固定資産本勘定)
  g_x107d_cp_ca_pr_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(消耗品費(建仮) 生産)
  g_x107d_cp_ca_pr_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(消耗品費(建仮) 生産)
  g_x107d_cp_ca_ge_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(消耗品費(建仮) 一般)
  g_x107d_cp_ca_ge_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(消耗品費(建仮) 一般)
  g_x107d_cp_res_pr_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(研究費(建仮) 生産)
  g_x107d_cp_res_pr_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(研究費(建仮) 生産)
  g_x107d_cp_res_ge_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(研究費(建仮) 一般)
  g_x107d_cp_res_ge_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(研究費(建仮) 一般)
  g_x107d_cp_res_id_pr_dr     c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(研究費_特定(建仮) 生産)
  g_x107d_cp_res_id_pr_cr     c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(研究費_特定(建仮) 生産)
  g_x107d_cp_res_id_ge_dr     c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(研究費_特定(建仮) 一般)
  g_x107d_cp_res_id_ge_cr     c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(研究費_特定(建仮) 一般)
  g_x107d_cp_im_pr_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(間接材料費(建仮) 生産)
  g_x107d_cp_im_pr_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(間接材料費(建仮) 生産)
  g_x107d_cp_im_ge_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(間接材料費(建仮) 一般)
  g_x107d_cp_im_ge_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(間接材料費(建仮) 一般)
  g_x107d_cp_rep_pr_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(修繕費(建仮) 生産)
  g_x107d_cp_rep_pr_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(修繕費(建仮) 生産)
  g_x107d_cp_rep_ge_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(修繕費(建仮) 一般)
  g_x107d_cp_rep_ge_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(修繕費(建仮) 一般)
  g_x107d_cp_me_pr_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(雑費(建仮) 生産)
  g_x107d_cp_me_pr_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(雑費(建仮) 生産)
  g_x107d_cp_me_ge_dr         c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(雑費(建仮) 一般)
  g_x107d_cp_me_ge_cr         c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(雑費(建仮) 一般)
  g_x107d_cp_ca_id_pr_dr      c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(特定消耗品費(建仮) 生産)
  g_x107d_cp_ca_id_pr_cr      c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(特定消耗品費(建仮) 生産)
  g_x107d_cp_ca_id_ge_dr      c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(特定消耗品費(建仮) 一般)
  g_x107d_cp_ca_id_ge_cr      c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(特定消耗品費(建仮) 一般)
  g_x107d_cp_im_id_pr_dr      c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(特定間接材料費(建仮) 生産)
  g_x107d_cp_im_id_pr_cr      c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(特定間接材料費(建仮) 生産)
  g_x107d_cp_im_id_ge_dr      c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(特定間接材料費(建仮) 一般)
  g_x107d_cp_im_id_ge_cr      c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(特定間接材料費(建仮) 一般)
  g_x107d_cp_ren_pr_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(賃借料(建仮) 生産)
  g_x107d_cp_ren_pr_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(賃借料(建仮) 生産)
  g_x107d_cp_ren_ge_dr        c_x107d%ROWTYPE;     -- 汎用マスタ：借方－建仮振替(賃借料(建仮) 一般)
  g_x107d_cp_ren_ge_cr        c_x107d%ROWTYPE;     -- 汎用マスタ：貸方－建仮振替(賃借料(建仮) 一般)

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_proc_ym     IN  VARCHAR2
    ) RETURN NUMBER;

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
      p_ccn         IN  VARCHAR2
    );

  -- [固定資産管理台帳]と[会計固定資産管理台帳]を検索して、[会計連携仕訳情報]に追加
  FUNCTION fn_regist_fixed_asset(
      p_ccn         IN  VARCHAR2
    , p_proc_ym     IN  VARCHAR2
    ) RETURN NUMBER;

  -- 固定資産管理台帳更新
  PROCEDURE pr_upd_l210d(
      p_ccn            IN c_l210d.ccn%TYPE
    , p_assets_no      IN c_l210d.assets_no%TYPE
    , p_revision       IN c_l210d.revision%TYPE
    , p_expenses_flag  IN c_l210d.expenses_flag%TYPE
    , p_link_datetime  IN VARCHAR2
    );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 建仮振替(固定資産本勘定)仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1116q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_proc_ym          : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1116q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_proc_ym           IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_proc_ym           VARCHAR(6);               -- 処理年月

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1116q_main';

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

  -- 処理日付を判定
  IF p_proc_ym IS NULL THEN
    v_proc_ym := TO_CHAR( SYSDATE, 'YYYYMM');
  ELSE
    v_proc_ym := TO_CHAR( p_proc_ym, 'YYYYMM');
  END IF;

  -- 主処理
  v_ret_code := fn_main( p_ccn, v_proc_ym );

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

END fn_f1116q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 処理日以前の未連携の建仮振替(固定資産本勘定)仕訳計上情報を作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_ym    : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_proc_ym     IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret               NUMBER;                   -- 戻り値

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理日をログ出力
  g_buffer := '【処理日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- マスタ情報を取得する
  pr_get_x107d( p_ccn);

 -- [固定資産管理台帳]と[会計固定資産管理台帳]を検索して、[会計連携仕訳情報]に追加
  v_ret := fn_regist_fixed_asset( p_ccn, p_proc_ym );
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_key2           VARCHAR2(3) := '';        -- 汎用マスタ検索キー２
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_x107d';

  -- 汎用マスタを検索（借方－建仮振替(固定資産本勘定)）
  v_code_key2 := c_x107d_key2_cp_ma_dr;
  SELECT *       INTO g_x107d_cp_ma_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(固定資産本勘定)）
  v_code_key2 := c_x107d_key2_cp_ma_cr;
  SELECT *       INTO g_x107d_cp_ma_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(消耗品費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ca_pr_dr;
  SELECT *       INTO g_x107d_cp_ca_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（汎用マスタ：貸方－建仮振替(消耗品費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ca_pr_cr;
  SELECT *       INTO g_x107d_cp_ca_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(消耗品費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ca_ge_dr;
  SELECT *       INTO g_x107d_cp_ca_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(消耗品費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ca_ge_cr;
  SELECT *       INTO g_x107d_cp_ca_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(研究費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_res_pr_dr;
  SELECT *       INTO g_x107d_cp_res_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(研究費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_res_pr_cr;
  SELECT *       INTO g_x107d_cp_res_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(研究費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_res_ge_dr;
  SELECT *       INTO g_x107d_cp_res_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(研究費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_res_ge_cr;
  SELECT *       INTO g_x107d_cp_res_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(研究費_特定(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_res_id_pr_dr;
  SELECT *       INTO g_x107d_cp_res_id_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(研究費_特定(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_res_id_pr_cr;
  SELECT *       INTO g_x107d_cp_res_id_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(研究費_特定(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_res_id_ge_dr;
  SELECT *       INTO g_x107d_cp_res_id_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(研究費_特定(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_res_id_ge_cr;
  SELECT *       INTO g_x107d_cp_res_id_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(間接材料費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_im_pr_dr;
  SELECT *       INTO g_x107d_cp_im_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(間接材料費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_im_pr_cr;
  SELECT *       INTO g_x107d_cp_im_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(間接材料費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_im_ge_dr;
  SELECT *       INTO g_x107d_cp_im_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(間接材料費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_im_ge_cr;
  SELECT *       INTO g_x107d_cp_im_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(修繕費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_rep_pr_dr;
  SELECT *       INTO g_x107d_cp_rep_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(修繕費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_rep_pr_cr;
  SELECT *       INTO g_x107d_cp_rep_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(修繕費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_rep_ge_dr;
  SELECT *       INTO g_x107d_cp_rep_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(修繕費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_rep_ge_cr;
  SELECT *       INTO g_x107d_cp_rep_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(雑費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_me_pr_dr;
  SELECT *       INTO g_x107d_cp_me_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(雑費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_me_pr_cr;
  SELECT *       INTO g_x107d_cp_me_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(雑費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_me_ge_dr;
  SELECT *       INTO g_x107d_cp_me_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(雑費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_me_ge_cr;
  SELECT *       INTO g_x107d_cp_me_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(特定消耗品費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ca_id_pr_dr;
  SELECT *       INTO g_x107d_cp_ca_id_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(特定消耗品費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ca_id_pr_cr;
  SELECT *       INTO g_x107d_cp_ca_id_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(特定消耗品費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ca_id_ge_dr;
  SELECT *       INTO g_x107d_cp_ca_id_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(特定消耗品費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ca_id_ge_cr;
  SELECT *       INTO g_x107d_cp_ca_id_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(特定間接材料費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_im_id_pr_dr;
  SELECT *       INTO g_x107d_cp_im_id_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(特定間接材料費(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_im_id_pr_cr;
  SELECT *       INTO g_x107d_cp_im_id_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(特定間接材料費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_im_id_ge_dr;
  SELECT *       INTO g_x107d_cp_im_id_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(特定間接材料費(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_im_id_ge_cr;
  SELECT *       INTO g_x107d_cp_im_id_ge_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(賃借料(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ren_pr_dr;
  SELECT *       INTO g_x107d_cp_ren_pr_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(賃借料(建仮) 生産)）
  v_code_key2 := c_x107d_key2_cp_ren_pr_cr;
  SELECT *       INTO g_x107d_cp_ren_pr_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建仮振替(賃借料(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ren_ge_dr;
  SELECT *       INTO g_x107d_cp_ren_ge_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－建仮振替(賃借料(建仮) 一般)）
  v_code_key2 := c_x107d_key2_cp_ren_ge_cr;
  SELECT *       INTO g_x107d_cp_ren_ge_cr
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
  機能   : 建仮振替(固定資産本勘定)仕訳を作成
  概要   : 対象の会社コード、年月で建仮振替(固定資産本勘定)仕訳を作成する
  名前   : fn_regist_fixed_asset
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_ym    : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
FUNCTION fn_regist_fixed_asset(
    p_ccn          IN  VARCHAR2
  , p_proc_ym      IN  VARCHAR2
) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;          -- 会計連携仕訳情報
  v_input_no            NUMBER(8) := 1;           -- 入力番号(連番)
  v_x107d_dr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（借方）
  v_x107d_cr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（貸方）
  v_account_type_dr     CHAR(1);                  -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);                  -- 貸借区分（貸方）
  v_assets_short_name   c_l210d.assets_short_name%TYPE;     -- 固定資産短名称
  v_buy_amt             NUMBER(18,3);             -- 金額
  v_vat_amt             NUMBER(18,3);             -- 消費税
  v_ref_vat_amt         NUMBER(18,3);             -- 参考消費税
  v_journal_date        c_w501d.journal_date%TYPE;          -- 伝票日付
  v_sel_count           NUMBER(10) := 0;          -- 検索件数
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_upd_count           NUMBER(10) := 0;          -- 更新件数
  v_link_datetime       VARCHAR(12);              -- 連携年月日時分
  v_cr_date             DATE;                     -- 作成日
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_fixed_asset';

  -- 連携年月日時分
  v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');

  -- 作成日
  v_cr_date := SYSDATE;

   -- [固定資産管理台帳]と[会計固定資産管理台帳] から建仮振替(固定資産本勘定)仕訳を検索する
  FOR rec IN cur_fixed_assets (
      p_ccn
    , p_proc_ym
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 仕訳パターンの判定
    IF  rec.expenses_flag = c_flg_y  THEN
      -- 部門と会計連携勘定科目の組み合わせで仕訳パターンを決定する
      IF rec.dep = c_product_dep THEN
        -- 生産部門の場合
        CASE rec.account_code
          WHEN  c_pattern_consumable THEN
            v_x107d_dr := g_x107d_cp_ca_pr_dr;     -- 借方－建仮振替(消耗品費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_ca_pr_cr;     -- 貸方－建仮振替(消耗品費(建仮) 生産)

          WHEN  c_pattern_res_ex THEN
            v_x107d_dr := g_x107d_cp_res_pr_dr;    -- 借方－建仮振替(研究費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_res_pr_cr;    -- 貸方－建仮振替(研究費(建仮) 生産)

          WHEN  c_pattern_res_ex_spec THEN
            v_x107d_dr := g_x107d_cp_res_id_pr_dr; -- 借方－建仮振替(研究費_特定(建仮) 生産)
            v_x107d_cr := g_x107d_cp_res_id_pr_cr; -- 貸方－建仮振替(研究費_特定(建仮) 生産)

          WHEN  c_pattern_indirect THEN
            v_x107d_dr := g_x107d_cp_im_pr_dr;     -- 借方－建仮振替(間接材料費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_im_pr_cr;     -- 貸方－建仮振替(間接材料費(建仮) 生産)

          WHEN  c_pattern_repair THEN
            v_x107d_dr := g_x107d_cp_rep_pr_dr;    -- 借方－建仮振替(修繕費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_rep_pr_cr;    -- 貸方－建仮振替(修繕費(建仮) 生産)

          WHEN  c_pattern_miscellaneous THEN
            v_x107d_dr := g_x107d_cp_me_pr_dr;     -- 借方－建仮振替(雑費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_me_pr_cr;     -- 貸方－建仮振替(雑費(建仮) 生産)

          WHEN  c_pattern_consumable_spec THEN
            v_x107d_dr := g_x107d_cp_ca_id_pr_dr;  -- 借方－建仮振替(特定消耗品費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_ca_id_pr_cr;  -- 貸方－建仮振替(特定消耗品費(建仮) 生産)

          WHEN  c_pattern_indirect_spec THEN
            v_x107d_dr := g_x107d_cp_im_id_pr_dr;  -- 借方－建仮振替(特定間接材料費(建仮) 生産)
            v_x107d_cr := g_x107d_cp_im_id_pr_cr;  -- 貸方－建仮振替(特定間接材料費(建仮) 生産)

          WHEN  c_pattern_rent THEN
            v_x107d_dr := g_x107d_cp_ren_pr_dr;    -- 借方－建仮振替(賃借料(建仮) 生産)
            v_x107d_cr := g_x107d_cp_ren_pr_cr;    -- 貸方－建仮振替(賃借料(建仮) 生産)
        END CASE;
      ELSE
        -- 管理・販売・開発部門の場合
        CASE rec.account_code
          WHEN  c_pattern_consumable THEN
            v_x107d_dr := g_x107d_cp_ca_ge_dr;     -- 借方－建仮振替(消耗品費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_ca_ge_cr;     -- 貸方－建仮振替(消耗品費(建仮) 一般)

          WHEN  c_pattern_res_ex THEN
            v_x107d_dr := g_x107d_cp_res_ge_dr;    -- 借方－建仮振替(研究費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_res_ge_cr;    -- 貸方－建仮振替(研究費(建仮) 一般)

          WHEN  c_pattern_res_ex_spec THEN
            v_x107d_dr := g_x107d_cp_res_id_ge_dr; -- 借方－建仮振替(研究費_特定(建仮) 一般)
            v_x107d_cr := g_x107d_cp_res_id_ge_cr; -- 貸方－建仮振替(研究費_特定(建仮) 一般)

          WHEN  c_pattern_indirect THEN
            v_x107d_dr := g_x107d_cp_im_ge_dr;     -- 借方－建仮振替(間接材料費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_im_ge_cr;     -- 貸方－建仮振替(間接材料費(建仮) 一般)

          WHEN  c_pattern_repair THEN
            v_x107d_dr := g_x107d_cp_rep_ge_dr;    -- 借方－建仮振替(修繕費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_rep_ge_cr;    -- 貸方－建仮振替(修繕費(建仮) 一般)

          WHEN  c_pattern_miscellaneous THEN
            v_x107d_dr := g_x107d_cp_me_ge_dr;     -- 借方－建仮振替(雑費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_me_ge_cr;     -- 貸方－建仮振替(雑費(建仮) 一般)

          WHEN  c_pattern_consumable_spec THEN
            v_x107d_dr := g_x107d_cp_ca_id_ge_dr;  -- 借方－建仮振替(特定消耗品費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_ca_id_ge_cr;  -- 貸方－建仮振替(特定消耗品費(建仮) 一般)

          WHEN  c_pattern_indirect_spec THEN
            v_x107d_dr := g_x107d_cp_im_id_ge_dr;  -- 借方－建仮振替(特定間接材料費(建仮) 一般)
            v_x107d_cr := g_x107d_cp_im_id_ge_cr;  -- 貸方－建仮振替(特定間接材料費(建仮) 一般)

          WHEN  c_pattern_rent THEN
            v_x107d_dr := g_x107d_cp_ren_ge_dr;    -- 借方－建仮振替(賃借料(建仮) 一般)
            v_x107d_cr := g_x107d_cp_ren_ge_cr;    -- 貸方－建仮振替(賃借料(建仮) 一般)
        END CASE;
      END IF;
    ELSE
      -- 経費ではない場合
      v_x107d_dr := g_x107d_cp_ma_dr;             -- 借方－建仮振替(固定資産本勘定)
      v_x107d_cr := g_x107d_cp_ma_cr;             -- 貸方－建仮振替(固定資産本勘定)
    END IF;

    -- 貸借判定と合計金額、消費税の計算（全て黒伝票・消費税対象外の仕訳）
    v_account_type_dr := c_debit;       -- 借方(通常仕訳)
    v_account_type_cr := c_credit;      -- 貸方(通常仕訳)
    v_buy_amt         := rec.amount;    -- 合計金額（編集なし）
    v_vat_amt         := 0;             -- 消費税（固定値：0）

    -- 固定資産短名称の変換（会計連携禁止文字変換）
    v_assets_short_name := rec.assets_short_name;
    v_assets_short_name := REPLACE( v_assets_short_name, '"' , ' ');
    v_assets_short_name := REPLACE( v_assets_short_name, '''' , ' ');
    v_assets_short_name := REPLACE( v_assets_short_name, '*' , ' ');
    v_assets_short_name := REPLACE( v_assets_short_name, chr(9) , ' ');
    v_assets_short_name := REPLACE( v_assets_short_name, chr(10) , ' ');
    v_assets_short_name := REPLACE( v_assets_short_name, chr(13) , ' ');

    -- 伝票日付( 処理年月の前月末日 ）
    v_journal_date := TO_CHAR( TO_DATE( p_proc_ym || '01', 'YYYYMMDD') - 1 , 'YYYYMMDD');

    ----------------
    -- 借方の編集
    ----------------
    v_w501d.create_date        := v_cr_date;                                                   -- 作成日
    v_w501d.output_type        := NVL( v_x107d_dr.characters_short1, c_glovia_null_string );   -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type       := NVL( v_x107d_dr.characters_short2, c_glovia_null_string );   -- 仕訳パターン区分 : 固定値
    v_w501d.input_no           := TO_CHAR(v_input_no, 'FM00000000');                           -- 入力番号 : 連番
    v_w501d.input_sys_type     := NVL( v_x107d_dr.characters_short3, c_glovia_null_string );   -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn                := NVL( v_x107d_dr.characters_short4, c_glovia_null_string );   -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date       := v_journal_date;                                              -- 伝票日付 : 処理年月の前月末日
    v_w501d.journal_note       := NVL( v_x107d_dr.characters_long1,  c_glovia_null_string );   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no            := 1;                                                           -- 行番号 : 固定値
    v_w501d.account_type       := v_account_type_dr;                                           -- 伝票明細貸借区分 : "0"固定

    IF rec.expenses_flag = c_flg_y THEN
      v_w501d.account_code     := NVL( v_x107d_dr.characters_short7,  c_glovia_null_string );  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
      v_w501d.department       := NVL( rec.plan_bumon_code, c_glovia_null_string );            -- 会計部門コード   : 計画部門コード
      v_w501d.summary_extend_1 := NVL( rec.project_code,    c_glovia_null_string );            -- 集計拡張コード１ : プロジェクトコード
      v_w501d.search_extend_1  := REPLACE( REPLACE( rec.approval_no || rec.approval_bno ,c_space_small), c_space_large );
                                                                                               -- 検索拡張コード１ : 稟議決裁番号 + 稟議枝番(空白を除く)
    ELSE
      v_w501d.account_code     := NVL( rec.account_code, c_glovia_null_string );               -- 勘定科目コード : 区分明細マスタ．自由項目英字８（勘定科目コード）
      v_w501d.department       := NVL( v_x107d_dr.characters_short8,  c_glovia_null_string);   -- 会計部門コード   : 汎用マスタ．文字８（予算単位）
      v_w501d.summary_extend_1 := c_glovia_null_string;                                        -- 集計拡張コード１ : 空白
      v_w501d.search_extend_1  := c_glovia_null_string;                                        -- 検索拡張コード１ : 空白
    END IF;
    v_w501d.detail             := NVL( v_x107d_dr.characters_short19, c_glovia_null_string );  -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.search_extend_2    := NVL( v_x107d_dr.characters_short11, c_glovia_null_string );  -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3    := NVL( v_x107d_dr.characters_short20, c_glovia_null_string );  -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor             := NVL( rec.main_vendor_code, c_glovia_null_string );           -- 取引先コード : 会計取引先コード
    v_w501d.segment_code       := NVL( v_x107d_dr.characters_short13, c_glovia_null_string );  -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor       := NVL( v_x107d_dr.characters_short14, c_glovia_null_string );  -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type           := NVL( v_x107d_dr.characters_short15, c_glovia_null_string );  -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type      := NVL( v_x107d_dr.characters_short16, c_glovia_null_string );  -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency      := v_buy_amt + v_vat_amt;                                       -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt        := v_vat_amt;                                                   -- 参考消費税金額 : 消費税額
    v_w501d.tax_type           := NVL( v_x107d_dr.characters_short17, c_glovia_null_string );  -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark             := rec.assets_no || rec.revision || v_assets_short_name;        -- 文字摘要 : 固定資産番号 + 版数 + 固定資産短名称
    v_w501d.contract_no        := NVL( v_x107d_dr.characters_short18, c_glovia_null_string );  -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type      := c_glovia_null_string;                         -- 取引通貨コード : ' '
    v_w501d.currency_rate      := 0;                                            -- 取引通貨レート : 0
    v_w501d.tran_currency      := 0;                                            -- 取引通貨発生金額 : 0
    v_w501d.output_flag        := '0';                                          -- ファイル出力フラグ : '0'
    v_w501d.output_date        := c_glovia_null_string;                         -- ファイル出力日時 : ' '
    v_w501d.user_alpha1        := c_glovia_null_string;                         -- ユーザ英字１
    v_w501d.user_alpha2        := c_glovia_null_string;                         -- ユーザ英字２
    v_w501d.user_alpha3        := c_glovia_null_string;                         -- ユーザ英字３
    v_w501d.user_num1          := 0;                                            -- ユーザ数字１
    v_w501d.user_num2          := 0;                                            -- ユーザ数字２
    v_w501d.user_num3          := 0;                                            -- ユーザ数字３
    v_w501d.user_date          := NULL;                                         -- ユーザ日付
    v_w501d.user_time          := c_glovia_null_string;                         -- ユーザ時間
    v_w501d.lock_date          := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_w501d.lock_time          := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
    v_w501d.insert_dtm         := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_w501d.insert_program     := c_program_name;                               -- データ登録元プログラム
    v_w501d.insert_id          := c_resource_id;                                -- データ登録元リソース
    v_w501d.update_dtm         := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_w501d.update_program     := c_program_name;                               -- データ更新元プログラム
    v_w501d.update_id          := c_resource_id;                                -- データ更新元リソース

    -- 借方を追加
    C_F1199Q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集
    ----------------
    v_w501d.create_date        := v_cr_date;                                                   -- 作成日
    v_w501d.output_type        := NVL( v_x107d_cr.characters_short1, c_glovia_null_string );   -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type       := NVL( v_x107d_cr.characters_short2, c_glovia_null_string );   -- 仕訳パターン区分 : 固定値
    v_w501d.input_no           := TO_CHAR(v_input_no, 'FM00000000');                           -- 入力番号 : 連番
    v_w501d.input_sys_type     := NVL( v_x107d_cr.characters_short3, c_glovia_null_string );   -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn                := NVL( v_x107d_cr.characters_short4, c_glovia_null_string );   -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date       := v_journal_date;                                              -- 伝票日付 : 処理年月の前月末日
    v_w501d.journal_note       := NVL( v_x107d_cr.characters_long1, c_glovia_null_string );    -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no            := 1;                                                           -- 行番号 : 固定値
    v_w501d.account_type       := v_account_type_cr;                                           -- 伝票明細貸借区分 : 固定値
    v_w501d.account_code       := NVL( v_x107d_cr.characters_short7, c_glovia_null_string );   -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department         := NVL( v_x107d_cr.characters_short8, c_glovia_null_string );   -- 会計部門コード : 汎用マスタ．文字８（予算単位）
    v_w501d.summary_extend_1   := NVL( rec.project_code, c_glovia_null_string );               -- 集計拡張コード１ : プロジェクトコード
    v_w501d.search_extend_1    := REPLACE( REPLACE( rec.approval_no || rec.approval_bno ,c_space_small), c_space_large );
                                                                                               -- 検索拡張コード１ : 稟議決裁番号 + 稟議枝番(空白を除く)
    v_w501d.detail             := NVL( v_x107d_cr.characters_short19, c_glovia_null_string );  -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.search_extend_2    := NVL( v_x107d_cr.characters_short11, c_glovia_null_string );  -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3    := NVL( v_x107d_cr.characters_short20, c_glovia_null_string );  -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor             := NVL( rec.main_vendor_code, c_glovia_null_string );           -- 取引先コード : 会計取引先コード
    v_w501d.segment_code       := NVL( v_x107d_cr.characters_short13, c_glovia_null_string );  -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor       := NVL( rec.main_vendor_code, c_glovia_null_string );           -- 請求支払先コード : 会計取引先コード
    v_w501d.vat_type           := NVL( v_x107d_cr.characters_short15, c_glovia_null_string );  -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type      := NVL( v_x107d_cr.characters_short16, c_glovia_null_string );  -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency      := v_buy_amt + v_vat_amt;                                       -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt        := v_vat_amt;                                                   -- 参考消費税金額 : 消費税額
    v_w501d.tax_type           := NVL( v_x107d_cr.characters_short17, c_glovia_null_string );  -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark             := NVL( v_x107d_cr.characters_long2, c_glovia_null_string );    -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no        := NVL( v_x107d_cr.characters_short18, c_glovia_null_string );  -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type      := c_glovia_null_string;                         -- 取引通貨コード : ' '
    v_w501d.currency_rate      := 0;                                            -- 取引通貨レート : 0
    v_w501d.tran_currency      := 0;                                            -- 取引通貨発生金額 : 0
    v_w501d.output_flag        := '0';                                          -- ファイル出力フラグ : '0'
    v_w501d.output_date        := c_glovia_null_string;                         -- ファイル出力日時 : ' '
    v_w501d.user_alpha1        := c_glovia_null_string;                         -- ユーザ英字１
    v_w501d.user_alpha2        := c_glovia_null_string;                         -- ユーザ英字２
    v_w501d.user_alpha3        := c_glovia_null_string;                         -- ユーザ英字３
    v_w501d.user_num1          := 0;                                            -- ユーザ数字１
    v_w501d.user_num2          := 0;                                            -- ユーザ数字２
    v_w501d.user_num3          := 0;                                            -- ユーザ数字３
    v_w501d.user_date          := NULL;                                         -- ユーザ日付
    v_w501d.user_time          := c_glovia_null_string;                         -- ユーザ時間
    v_w501d.lock_date          := TRUNC( SYSDATE);                              -- タイムスタンプ日付
    v_w501d.lock_time          := TO_CHAR( SYSDATE, 'HH24MISS');                -- タイムスタンプ時刻
    v_w501d.insert_dtm         := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ登録日時
    v_w501d.insert_program     := c_program_name;                               -- データ登録元プログラム
    v_w501d.insert_id          := c_resource_id;                                -- データ登録元リソース
    v_w501d.update_dtm         := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');   -- データ更新日時
    v_w501d.update_program     := c_program_name;                               -- データ更新元プログラム
    v_w501d.update_id          := c_resource_id;                                -- データ更新元リソース

    -- 貸方を追加
    C_F1199Q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    --------------------------
    -- 固定資産台帳 を更新
    --------------------------
    pr_upd_l210d( rec.ccn, rec.assets_no, rec.revision, rec.expenses_flag, v_link_datetime );

    -- 更新件数
    v_upd_count := v_upd_count + 1;

    -- 入力番号をカウントアップ
    v_input_no := v_input_no + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '建仮振替(固定資産本勘定)仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '固定資産台帳 更新件数：' || TO_CHAR( v_upd_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '建仮振替(固定資産本勘定)仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_fixed_asset;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : [固定資産台帳] を更新
  概要   : [固定資産台帳] の会計連携日（ユーザ英字２を更新する。
  名前   : pr_upd_l210d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn           : IN  会社コード
    p_assets_no     : IN  固定資産番号
    p_revision      : IN  版数
    p_expenses_flag : IN  経費フラグ
    p_link_datetime : IN  連携年月日
*******************************************************************************/
PROCEDURE pr_upd_l210d(
    p_ccn             IN c_l210d.ccn%TYPE
  , p_assets_no       IN c_l210d.assets_no%TYPE
  , p_revision        IN c_l210d.revision%TYPE
  , p_expenses_flag   IN c_l210d.expenses_flag%TYPE
  , p_link_datetime   IN VARCHAR2
)
IS
  v_active_proc     CHAR(30);       -- 実行中プロシージャ名
  v_buffer          VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を設定
  v_active_proc := 'pr_upd_l210d';

  -- peve受入履歴 を更新
  UPDATE c_l210d
     SET expenses_flag  = p_expenses_flag               -- 経費フラグ
       , user_alpha2    = p_link_datetime               -- ユーザ英字２（会計連携データ抽出日）
       , lock_date      = TRUNC( SYSDATE)               -- タイムスタンプ日付
       , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS') -- タイムスタンプ時刻
       , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                        -- データ更新日時
       , update_program = c_program_name                -- データ更新元プログラム
       , update_id      = c_resource_id                 -- データ更新元リソース
   WHERE  ccn           = p_ccn                         -- 会社コード
     AND  assets_no     = p_assets_no                   -- 固定資産番号
     AND  revision      = p_revision                    -- 版数
  ;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- 更新時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_E0294, c_message_E0294);
    v_buffer := '会社コード  ：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '固定資産番号：' || p_assets_no;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '版数        ：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '経費フラグ  ：' || p_expenses_flag;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '連携年月日  ：' || p_link_datetime;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_upd_l210d;


END C_F1116Q;
/
