CREATE OR REPLACE PACKAGE C_F1115Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 建仮計上仕訳（手書き連携品）作成バッチ
  概要   :
  名前   : C_F1115Q
  履歴   :
    2014-03-27  FW)YONEYAMA   新規作成  V1.000
    2017-03-24  FW)ITO        修正      V1.001
         部門検収分の建仮計上仕訳について、部門確認日（受入日）＝処理日を
         対象としていたところを、部門確認日（受入日）＜＝処理日に修正。
         承認されてからＷ／Ｆから連携されるため、部門確認日では処理されない
         検収が発生していた。
    2017-03-29  FW)ITO        修正      V1.002
         建仮計上仕訳 契約番号について、借方で補助金区分の設定無/有によって
         固定値"3"/"4"を設定していたところを、条件によらず区分明細マスタ
         (仕訳パターン)からの取得値を設定するように変更。
    2017-04-24  FJ)Shige      修正      V1.003
         C_W103D未設定時、AP_VENDOR は取得元テーブルのVENDORを設定する。
    2018-05-23  FJ)Shige      修正      V1.004
         ヤード検収品の場合に「固定資産手書受入品」判定条件の誤りを修正。
*******************************************************************************/

  -- 建仮計上仕訳（手書き連携品）処理
  FUNCTION fn_f1115q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_date         IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1115Q;
/


CREATE OR REPLACE PACKAGE BODY C_F1115Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_F1115Q';
  c_resource_id               CONSTANT VARCHAR2(3)   := 'BAT';

  c_log_ext                   CONSTANT VARCHAR2(4)   := '.log';
  c_messageid_start           CONSTANT VARCHAR2(5)   := 'X001I'; -- 処理開始
  c_messageid_normal_end      CONSTANT VARCHAR2(5)   := 'X002I'; -- 正常終了
  c_messageid_abort_end       CONSTANT VARCHAR2(5)   := 'X009E'; -- 異常終了
  c_messageid_syserr          CONSTANT VARCHAR2(5)   := 'X999E'; -- システムエラー
  c_messageid_freemsg         CONSTANT VARCHAR2(5)   := 'X000I'; -- フリーメッセージ用

  -- 受入履歴更新エラー
  c_messageid_E0201           CONSTANT VARCHAR2(5)   := 'E0201';
  c_message_E0201             CONSTANT VARCHAR2(100) := 'peve受入履歴[C_C205D]の更新でエラーが発生しました。';
  -- 汎用マスタエラー
  c_messageid_E0225           CONSTANT VARCHAR2(5)   := 'E0225';
  c_message_E0225             CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  -- 区分明細マスタエラー
  c_messageid_E0227           CONSTANT VARCHAR2(5)   := 'E0227';
  c_message_E0227             CONSTANT VARCHAR2(100) := '区分明細マスタ[C_A120D]が登録されていません。';
  -- 会計連携仕訳情報追加エラー
  c_messageid_E0199           CONSTANT VARCHAR2(5)   := 'E0199';
  c_message_E0199             CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の登録でエラーが発生しました。';
  -- 検収実績IF更新エラー
  c_messageid_E0293           CONSTANT VARCHAR2(5)   := 'E0293';
  c_message_E0293             CONSTANT VARCHAR2(100) := '検収実績IF[C_L208D]の更新でエラーが発生しました。';

  c_glovia_null_string        CONSTANT VARCHAR2(1)   := ' ';     -- 空値
  c_flg_y                     CONSTANT VARCHAR2(1)   := 'Y';     -- フラグ'Y'

  c_ret_code_ok               CONSTANT NUMBER(3)     := 0;       -- 正常終了
  c_ret_code_error            CONSTANT NUMBER(3)     := 100;     -- 異常終了

  c_debit                     CONSTANT VARCHAR2(1)   := '0';     -- 借方
  c_credit                    CONSTANT VARCHAR2(1)   := '1';     -- 貸方

  c_mas_loc_all               CONSTANT VARCHAR2(3)   := 'ALL';   -- マスタロケーション＝'ALL'
  c_vat                       CONSTANT VARCHAR2(4)   := 'JVAT';  -- 消費税

  c_x107d_key1                CONSTANT VARCHAR2(18)  := 'ACCOUNT_IF_PATTERN';
                                                                 -- 汎用マスタ検索キー１
  c_x107d_key2_ts_in_dr       CONSTANT VARCHAR2(3)   := '377';   -- 汎用マスタ検索キー２：借方－課税売上・税込
  c_x107d_key2_ts_in_cr       CONSTANT VARCHAR2(3)   := '378';   -- 汎用マスタ検索キー２：貸方－課税売上・税込(未払費用)
  c_x107d_key2_co_in_dr       CONSTANT VARCHAR2(3)   := '379';   -- 汎用マスタ検索キー２：借方－共通・税込
  c_x107d_key2_co_in_cr       CONSTANT VARCHAR2(3)   := '380';   -- 汎用マスタ検索キー２：貸方－共通・税込(未払費用)
  c_x107d_key2_ts_ex_dr       CONSTANT VARCHAR2(3)   := '381';   -- 汎用マスタ検索キー２：借方－課税売上・税抜
  c_x107d_key2_ts_ex_cr       CONSTANT VARCHAR2(3)   := '382';   -- 汎用マスタ検索キー２：貸方－課税売上・税抜(未払費用）
  c_x107d_key2_co_ex_dr       CONSTANT VARCHAR2(3)   := '383';   -- 汎用マスタ検索キー２：借方－共通・税抜
  c_x107d_key2_co_ex_cr       CONSTANT VARCHAR2(3)   := '384';   -- 汎用マスタ検索キー２：貸方－共通・税抜(未払費用）

  c_a120d_dev_no_tax_ex       CONSTANT VARCHAR2(6)   := 'W01002';
                                                                 -- 区分明細マスタ．区分コード（経費計上税抜取引先）
  c_a120d_dev_dtl_no_tax_ex   CONSTANT VARCHAR2(2)   := '10';    -- 区分明細マスタ．区分明細コード（経費計上税抜取引先）
  c_a120d_dev_no_cl_day       CONSTANT VARCHAR2(6)   := 'W01003';
                                                                 -- 区分明細マスタ．区分コード（取引先の基本締日）
  c_a120d_dev_dtl_no_cl_day   CONSTANT VARCHAR2(8)   := 'ZZZZZZZZ';
                                                                 -- 区分明細マスタ．区分明細コード（取引先の基本締日）
  c_tax_include               CONSTANT NUMBER(1)     := 0;       -- 税込
  c_tax_exclude               CONSTANT NUMBER(1)     := 1;       -- 税抜

  c_tax_sales                 CONSTANT VARCHAR2(1)   := 'A';     -- 課税売上

  -- Del ST 2017/03/29 ito -V1.002---------------------------------------
  --c_contract_no_3             CONSTANT VARCHAR2(1)   := '3';     -- 契約番号（固定値："3"）
  --c_contract_no_4             CONSTANT VARCHAR2(1)   := '4';     -- 契約番号（固定値："4"）
  -- Del ED 2017/03/29 ito -V1.002---------------------------------------

  c_change_char               CONSTANT VARCHAR2(1)   := ' ';     -- 会計連携禁止文字の変換後の文字列

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] と[検収実績IF]から建仮計上仕訳（手書き連携品）を検索するカーソル
  CURSOR cur_expence(
      x_ccn         VARCHAR2
    , x_proc_date   VARCHAR2
    )
  IS
    SELECT z205.order_rqt_id                     -- 発注依頼No
         , z205.branch_no                        -- 枝番
         , z205.prj_code                         -- プロジェクトコード
         , z205.vendor                           -- 仕入先
         , z205.order_no                         -- 注文番号
         , z205.approval_no                      -- 決裁番号
         , z205.approval_bno                     -- 稟議枝番
         , z205.segment                          -- セグメント
         , z205.subsidy_code                     -- 補助金区分
         , z205.item                             -- 品目
         , z205.item_revision                    -- 版数
         , z205.item_description                 -- 品名
         , z205.rec_date                         -- 受入日
         , z205.buy_qty                          -- 受入数
         , z205.buy_amt                          -- 受入金額
         , z205.vat_rate                         -- 消費税率
         , z205.attribute2        AS tax_control -- 課税仕入
         , z205.ap_vendor                        -- 会計取引先コード
         , z205.closing_day                      -- 締め日の個別取得
         /** 受入履歴の更新キー **/
         , z205.ccn               AS rec_key_ccn            -- 会社コード(更新キー）
         , z205.mas_loc           AS rec_key_mas_loc        -- マスタLOC（更新キー）
         , z205.recv_no           AS rec_key_recv_no        -- 受入No（更新キー）
         /** 検収実績IFの更新キー(ダミー) **/
         , c_glovia_null_string   AS res_key_ccn            -- 会社コード（ダミー）
         , c_glovia_null_string   AS res_key_checked_num    -- 検収依頼番号（ダミー）
         , c_glovia_null_string   AS res_key_checked_line   -- 検収依頼明細番号(ダミー）
    FROM ( SELECT c221d_a.order_rqt_id                                  -- 発注依頼No
                , c221d_a.branch_no                                     -- 枝番
                , c221d_a.budget_group                                  -- 予算単位
                , NVL( c221d_a.prj_code, c_glovia_null_string )       AS prj_code         -- プロジェクトコード
                , c205d.vendor                                          -- 仕入先
                , c221d_a.order_no                                      -- 注文番号
                , c221d_a.approval_no                                   -- 決裁番号
                , c221d_a.approval_bno                                  -- 稟議枝番
                , NVL( c221d_a.segment, c_glovia_null_string )        AS segment          -- セグメント
                , NVL( c221d_a.subsidy_code, c_glovia_null_string )   AS subsidy_code     -- 補助金区分
                , c221d_a.item                                          -- 品目
                , c221d_a.item_revision                                 -- 版数
                , CASE WHEN NVL( c221d_a.ven_item_description, c_glovia_null_string ) = c_glovia_null_string
                    THEN  item_a.description
                    ELSE  c221d_a.ven_item_description
                  END                               AS item_description -- 仕入先品目説明
                , c205d.rec_date                                        -- 受入日
                , c205d.buy_qty                                         -- 受入数
                , c205d.buy_amt * ( CASE c205d.in_out_code
                                      WHEN  4  THEN -1
                                      WHEN 12  THEN -1
                                      WHEN 22  THEN -1
                                      ELSE  1
                                    END )           AS buy_amt          -- 受入金額
                , NVL(rate_a.amt1, 0)               AS vat_rate         -- 消費税率
                , mst01_a.attribute2                                    -- 属性２（課税仕入）
                -- 2017/04/24 MOD-S by FJ)Shige
                --, w103d_a.ap_vendor                                     -- 会計取引先コード
                , DECODE( w103d_a.ap_vendor, '', c205d.vendor, w103d_a.ap_vendor ) ap_vendor
                                                                        -- 会計取引先コード
                -- 2017/04/24 MOD-E
                , a120d_a.free_alpha1               AS closing_day      -- 締め日の個別取得
                , c205d.ccn                                             -- 会社コード
                , c205d.mas_loc                                         -- マスタLOC
                , c205d.recv_no                                         -- 受入No
                , rate_a.vat_eff_beg_date           AS vat_eff_beg_date -- 有効日
                , MAX(rate_a.vat_eff_beg_date)
                  OVER ( PARTITION BY c205d.ccn, c205d.rec_date
                             ORDER BY rate_a.vat_eff_beg_date DESC )
                                                    AS max_date         -- 有効の最大日
             FROM c_c205d  c205d       -- <peve受入履歴>
               INNER JOIN       c_c221d  c221d_a           -- <発注依頼データ変換IF投資予算>
                            ON  c221d_a.ccn           = c205d.ccn       -- 会社コード
                           AND  c221d_a.order_no      = c205d.order_num -- 注文番号
                           AND  c221d_a.item          = c205d.item      -- 品番
                           AND  c221d_a.item_revision = c205d.revision  -- 版数
               INNER JOIN       item  item_a               -- <品目カタログ>
                            ON  c221d_a.item          = item_a.item
                           AND  c221d_a.item_revision = item_a.revision
               LEFT OUTER JOIN  vat_rate  rate_a           -- <消費税レートマスタ>
                            ON  rate_a.ccn               = c205d.ccn          -- 会社コード
                           AND  rate_a.vat               = c_vat              -- 消費税
                           AND  rate_a.vat_eff_beg_date <= c205d.rec_date     -- 適用開始≦受入日
               LEFT OUTER JOIN  use_mst_charge_01_a  mst01_a  -- <賦課部門マスタ>
                            ON  mst01_a.code = c221d_a.budget_group           -- コード(予算単位)
               LEFT OUTER JOIN  c_w103d  w103d_a            -- <仕入先変換マスタ(受入用)>
                            ON  w103d_a.vendor = c205d.vendor                 -- 仕入先コード
                           AND  TO_CHAR( TRUNC(c205d.rec_date), 'YYYYMMDD')  BETWEEN  w103d_a.effect_from_date   -- 有効開始日～有効終了日
                                                                                AND  w103d_a.effect_to_date
               LEFT OUTER JOIN  c_a120d  a120d_a            -- <区分明細マスタ>（締め日の個別取得）
                            ON   a120d_a.ccn        = c221d_a.ccn             -- 会社コード
                           AND   a120d_a.div_no     = c_a120d_dev_no_cl_day   -- 区分コード
                           AND   a120d_a.div_dtl_no = w103d_a.ap_vendor       -- 区分明細コード（会計取引先コード)
            WHERE  c205d.ccn = x_ccn                                     -- 会社コード
              AND  TRUNC( c205d.rec_date ) <= x_proc_date                -- 受入日 ≦ 処理日
              AND (    c205d.user_alpha2 IS NULL
                    OR c205d.user_alpha2 = c_glovia_null_string
                  )                                                      -- ユーザ英字２（会計連携データ抽出日が未設定）
              -- 2018/05/23 MOD-S by FJ)Shige
              --AND SUBSTR(c205d.user_alpha1,1,1)  = c_flg_y               -- ユーザ英字１の１文字目（'Y'：固定資産手書受入品）
              AND SUBSTR(c205d.user_alpha1,2,1)  = c_flg_y               -- ユーザ英字１の１文字目（'Y'：固定資産手書受入品）
              -- 2018/05/23 MOD-E by FJ)Shige
              AND c221d_a.vch_basis_flag         = c_glovia_null_string  -- 検収基準(' '：ヤード受入）
        ) z205
    WHERE z205.vat_eff_beg_date = z205.max_date

    UNION ALL

    SELECT z208.order_rqt_id                -- 発注依頼No
         , z208.branch_no                   -- 枝番
         , z208.prj_code                    -- プロジェクトコード
         , z208.vendor                      -- 仕入先
         , z208.order_no                    -- 注文番号
         , z208.approval_no                 -- 決裁番号
         , z208.approval_bno                -- 稟議枝番
         , z208.segment                     -- セグメント
         , z208.subsidy_code                -- 補助金区分
         , z208.item                        -- 品目
         , z208.item_revision               -- 版数
         , z208.item_description            -- 品名
         , z208.rec_date                    -- 受入日
         , z208.buy_qty                     -- 受入数
         , z208.buy_amt                     -- 受入金額
         , z208.vat_rate                    -- 消費税率
         , z208.attribute2        AS tax_control           -- 課税仕入
         , z208.ap_vendor                   -- 会計取引先コード
         , z208.closing_day                 -- 締め日の個別取得
         /** 受入履歴の更新キー(ダミー)  **/
         , c_glovia_null_string   AS rec_key_ccn           -- 会社コード(ダミー）
         , c_glovia_null_string   AS rec_key_mas_loc       -- マスタLOC（ダミー）
         , c_glovia_null_string   AS rec_key_recv_no       -- 受入No（ダミー）
         /** 検収実績IFの更新キー**/
         , z208.ccn               AS res_key_ccn           -- 会社コード（更新キー）
         , z208.checked_num       AS res_key_checked_num   -- 検収依頼番号（更新キー）
         , z208.checked_line      AS res_key_checked_line  -- 検収依頼明細番号(更新キー）
    FROM ( SELECT l208d.ccn                 -- 会社コード
                , l208d.checked_num         -- 検収依頼番号
                , l208d.checked_line        -- 検収依頼明細番号
                , l208d.order_rqt_id        -- 発注依頼ID
                , l208d.branch_no           -- 枝番
                , NVL( c221d_b.prj_code, c_glovia_null_string )       AS prj_code           -- プロジェクトコード
                , c221d_b.vendor            -- 仕入先
                , l208d.order_no            -- 注文No
                , c221d_b.approval_no       -- 決裁番号
                , c221d_b.approval_bno      -- 稟議枝番
                , NVL( c221d_b.segment, c_glovia_null_string )        AS segment          -- セグメント
                , NVL( c221d_b.subsidy_code, c_glovia_null_string )   AS subsidy_code     -- 補助金区分
                , c221d_b.item              -- 品目
                , c221d_b.item_revision     -- 版数
                , CASE WHEN NVL( c221d_b.ven_item_description, c_glovia_null_string ) = c_glovia_null_string
                    THEN  item_b.description
                    ELSE  c221d_b.ven_item_description
                  END                       AS item_description      -- 仕入先品目説明
                , l208d.checked_date        AS rec_date              -- 受入日
                , l208d.checked_qty         AS buy_qty               -- 検収数量
                , l208d.checked_amt         AS buy_amt               -- 検収金額
                , NVL(rate_b.amt1, 0)       AS vat_rate              -- 消費税率
                , mst01_b.attribute2                                 -- 属性２（課税仕入）
                -- 2017/04/24 MOD-S by FJ)Shige
                --, w103d_b.ap_vendor                                  -- 会計取引先コード
                , DECODE( w103d_b.ap_vendor, '', c221d_b.vendor, w103d_b.ap_vendor ) ap_vendor
                                                                     -- 会計取引先コード
                -- 2017/04/24 MOD-E
                , a120d_b.free_alpha1       AS closing_day           -- 締め日の個別取得
                , rate_b.vat_eff_beg_date   AS vat_eff_beg_date      -- 有効日
                , MAX(rate_b.vat_eff_beg_date)
                  OVER (PARTITION BY l208d.ccn, l208d.checked_date
                            ORDER BY rate_b.vat_eff_beg_date desc)
                                            AS max_date              -- 有効の最大日
             FROM  c_l208d  l208d      -- <検収実績IF>
               INNER JOIN       c_c221d  c221d_b           -- <発注依頼データ変換IF投資予算>
                            ON  c221d_b.order_no     = l208d.order_no        -- 注文番号
                           AND  c221d_b.ccn          = l208d.ccn             -- 会社コード
                           AND  c221d_b.order_rqt_id = l208d.order_rqt_id    -- 発注依頼ID
                           AND  c221d_b.branch_no    = l208d.branch_no       -- 枝番
               INNER JOIN       item  item_b               -- <品目カタログ>
                            ON  item_b.item     = c221d_b.item               -- 品目
                           AND  item_b.revision = c221d_b.item_revision      -- 版数
               LEFT OUTER JOIN  vat_rate  rate_b           -- <消費税レートマスタ>
                            ON rate_b.ccn               = l208d.ccn          -- 会社コード
                           AND rate_b.vat               = c_vat              -- 消費税
                           AND rate_b.vat_eff_beg_date <= l208d.checked_date -- 適用開始≦受入日
               LEFT OUTER JOIN  use_mst_charge_01_a  mst01_b -- <賦課部門マスタ>
                            ON  mst01_b.code = c221d_b.budget_group          -- コード(予算単位)
               LEFT OUTER JOIN  c_w103d  w103d_b           -- <仕入先変換マスタ>
                            ON  w103d_b.vendor = c221d_b.vendor              -- 仕入先コード
                           AND  TO_CHAR( TRUNC(l208d.checked_date), 'YYYYMMDD') BETWEEN  w103d_b.effect_from_date   -- 有効開始日～有効終了日
                                                                                    AND  w103d_b.effect_to_date
               LEFT OUTER JOIN  c_a120d  a120d_b           -- <区分明細マスタ>（締め日の個別取得）
                            ON   a120d_b.ccn        = c221d_b.ccn            -- 会社コード
                           AND   a120d_b.div_no     = c_a120d_dev_no_cl_day  -- 区分コード
                           AND   a120d_b.div_dtl_no = w103d_b.ap_vendor      -- 区分明細コード（会計取引先コード)
            WHERE  l208d.ccn              = x_ccn           -- 会社コード
              AND  l208d.cooperated_date  IS NULL           -- 会計連携日
              AND  c221d_b.vch_basis_flag = c_flg_y         -- 検収基準('Y'：ヤード以外で受入）
  -- Mod st 2017/03/24 ito -V1.001---------------------------------------
--              AND  c221d_b.checked_date   = x_proc_date     -- 部門確認日（受入日）
              AND  TRUNC( l208d.checked_date )  <= x_proc_date  -- 部門確認日（受入日）
  -- Mod ed 2017/03/24 ito -V1.001---------------------------------------
         ) z208
    WHERE  z208.vat_eff_beg_date = z208.max_date
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer                    VARCHAR2(1024);     -- 作業領域
  g_x107d_ts_in_dr            c_x107d%ROWTYPE;    -- 汎用マスタ：借方－課税売上・税込
  g_x107d_ts_in_cr            c_x107d%ROWTYPE;    -- 汎用マスタ：貸方－課税売上・税込(未払費用)
  g_x107d_co_in_dr            c_x107d%ROWTYPE;    -- 汎用マスタ：借方－共通・税込
  g_x107d_co_in_cr            c_x107d%ROWTYPE;    -- 汎用マスタ：貸方－共通・税込(未払費用)
  g_x107d_ts_ex_dr            c_x107d%ROWTYPE;    -- 汎用マスタ：借方－課税売上・税抜
  g_x107d_ts_ex_cr            c_x107d%ROWTYPE;    -- 汎用マスタ：貸方－課税売上・税抜(未払費用）
  g_x107d_co_ex_dr            c_x107d%ROWTYPE;    -- 汎用マスタ：借方－共通・税抜
  g_x107d_co_ex_cr            c_x107d%ROWTYPE;    -- 汎用マスタ：貸方－共通・税抜(未払費用）
  g_a120d_tax_excluded        c_a120d%ROWTYPE;    -- 区分明細マスタ（税抜会計取引先コード）
  g_def_closing_day           NUMBER(2);          -- 基本締日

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

  -- 区分明細マスタ取得
  PROCEDURE pr_get_a120d(
      p_ccn         IN  VARCHAR2
    );

  -- [peve受入履歴]と[検収実績IF]を検索して、[会計連携仕訳情報]に追加
  FUNCTION fn_regist_expence(
      p_ccn         IN  VARCHAR2
    , p_proc_date   IN  VARCHAR2
    ) RETURN NUMBER;

  -- 税込・税抜判定処理
  FUNCTION fn_judge_tax(
      p_ap_vendor   IN  VARCHAR2
    ) RETURN NUMBER;

  -- peve受入履歴更新
  PROCEDURE pr_upd_c205d(
      p_ccn           IN c_c205d.ccn%TYPE
    , p_mas_loc       IN c_c205d.mas_loc%TYPE
    , p_recv_no       IN c_c205d.recv_no%TYPE
    , p_link_datetime IN VARCHAR2
    );

  -- 検収実績IF更新
  PROCEDURE pr_upd_l208d(
     p_ccn              IN c_l208d.ccn%TYPE
    , p_checked_num     IN c_l208d.checked_num%TYPE
    , p_checked_line    IN c_l208d.checked_line%TYPE
    , p_link_datetime   IN VARCHAR2
    );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 建仮計上仕訳
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1115q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_proc_date        : IN  処理対象日 (YYYYMMDD) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1115q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_proc_date         IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_proc_date         VARCHAR(8);               -- 処理日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1115q_main';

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
  IF p_proc_date IS NULL THEN
    v_proc_date := TO_CHAR( SYSDATE, 'YYYYMMDD');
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

END fn_f1115q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 処理日以前の未連携の建仮計上仕訳を作成する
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

  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret               NUMBER;                   -- 戻り値

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理日をログ出力
  g_buffer := '【処理日】' || p_proc_date;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 汎用マスタ情報を取得する
  pr_get_x107d( p_ccn);

  -- 区分明細マスタ情報を取得する
  pr_get_a120d( p_ccn);

  -- [peve受入履歴]と[検収実績]を検索して、[会計連携仕訳情報]に追加
  v_ret := fn_regist_expence( p_ccn, p_proc_date );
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
  機能   : 汎用マスタ情報取得
  概要   : 汎用マスタ情報を取得する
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


  -- 汎用マスタを検索：借方－課税売上・税込
  v_code_key2 := c_x107d_key2_ts_in_dr;
  SELECT *       INTO g_x107d_ts_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：貸方－課税売上・税込(未払費用)
  v_code_key2 := c_x107d_key2_ts_in_cr;
  SELECT *       INTO g_x107d_ts_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：借方－共通・税込
  v_code_key2 := c_x107d_key2_co_in_dr;
  SELECT *       INTO g_x107d_co_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：貸方－共通・税込(未払費用)
  v_code_key2 := c_x107d_key2_co_in_cr;
  SELECT *       INTO g_x107d_co_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：借方－課税売上・税抜
  v_code_key2 := c_x107d_key2_ts_ex_dr;
  SELECT *       INTO g_x107d_ts_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：貸方－課税売上・税抜(未払費用）
  v_code_key2 := c_x107d_key2_ts_ex_cr;
  SELECT *       INTO g_x107d_ts_ex_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：借方－共通・税抜
  v_code_key2 := c_x107d_key2_co_ex_dr;
  SELECT *       INTO g_x107d_co_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索：貸方－共通・税抜(未払費用）
  v_code_key2 := c_x107d_key2_co_ex_cr;
  SELECT *       INTO g_x107d_co_ex_cr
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
  機能   : 区分明細マスタ情報取得
  概要   : 区分明細マスタ情報を取得する
  名前   : pr_get_a120d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_a120d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_a120d               c_a120d%ROWTYPE;          -- 区分明細マスタワークレコード
  v_div_no              VARCHAR2(8);              -- 区分コード
  v_div_dtl_no          VARCHAR2(8);              -- 区分明細コード
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_a120d';


  -- 区分明細マスタを検索（税抜会計取引先コード）
  v_div_no     := c_a120d_dev_no_tax_ex;
  v_div_dtl_no := c_a120d_dev_dtl_no_tax_ex;
  SELECT * INTO g_a120d_tax_excluded
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_div_no
     AND div_dtl_no = v_div_dtl_no
  ;

  -- 区分明細マスタを検索（基本締日）
  v_div_no     := c_a120d_dev_no_cl_day;
  v_div_dtl_no := c_a120d_dev_dtl_no_cl_day;
  SELECT * INTO v_a120d
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_div_no
     AND div_dtl_no = v_div_dtl_no
  ;
  g_def_closing_day := TO_NUMBER( v_a120d.free_alpha1);


  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 区分明細マスタ検索エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0227, c_message_E0227);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分コード：' || v_div_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分明細コード：' || v_div_dtl_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_get_a120d;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 建仮計上仕訳（手書き連携品）を作成
  概要   : 対象の会社コード、年月日で建仮計上仕訳（手書き連携品）を作成する
  名前   : fn_regist_expence
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_proc_date  : IN  処理対象日 (YYYYMMDD)
*******************************************************************************/
FUNCTION fn_regist_expence(
    p_ccn         IN  VARCHAR2
  , p_proc_date   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;          -- 会計連携仕訳情報
  v_tax                 NUMBER(1);                -- 税抜・税込判定
  v_x107d_dr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（借方）
  v_x107d_cr            c_x107d%ROWTYPE;          -- 汎用マスタワーク（貸方）
  v_input_no            NUMBER(8) := 1;           -- 入力番号(連番)
  v_journal_date        VARCHAR2(8);              -- 伝票日付
  v_account_type_dr     CHAR(1);                  -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);                  -- 貸借区分（貸方）
  v_buy_amt             NUMBER(18,3);             -- 金額
  v_vat_amt             NUMBER(18,3);             -- 消費税
  v_ref_vat_amt         NUMBER(18,3);             -- 参考消費税
  v_closing_day         NUMBER(2);                -- 締め日
  v_sel_count           NUMBER(10) := 0;          -- 検索件数
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_upd_c205d_count     NUMBER(10) := 0;          -- 更新件数(peve受入履歴)
  v_upd_l208d_count     NUMBER(10) := 0;          -- 更新件数(検収実績IF)
  v_link_datetime       VARCHAR(12);              -- 連携年月日時分
  v_cr_date             DATE;                     -- 作成日
  v_description         VARCHAR2(500);            -- 品名
  v_ap_vendor           VARCHAR2(8);              -- 会計仕入先
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_expence';

  -- 連携年月日時分
  v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');

  -- 作成日
  v_cr_date := SYSDATE;

  -- 経費計上仕訳を検索する
  FOR rec IN cur_expence (
      p_ccn
    , p_proc_date
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 伝票日付の変換
    IF    rec.closing_day IS NULL
       OR TRIM( rec.closing_day) = '' THEN  -- NULL or 未設定の場合(個別で締日が設定されていない場合)
      v_closing_day := g_def_closing_day;              -- 共通の締日を設定
    ELSE
      v_closing_day := TO_NUMBER( rec.closing_day);    -- 個別の締日を設定
    END IF;

    -- 締め日を越えていたら翌月の１日にする
    IF TO_NUMBER( TO_CHAR( rec.rec_date, 'DD')) > v_closing_day THEN
      -- 翌月の１日で処理
      v_journal_date := TO_CHAR( ADD_MONTHS( TO_DATE( TO_CHAR( rec.rec_date, 'YYYYMM') || '01'), 1), 'YYYYMMDD');

      BEGIN
        SELECT  w103.ap_vendor  INTO v_ap_vendor
          FROM  c_w103d w103
          WHERE w103.vendor = SUBSTR( rec.vendor, 1, 5)
                AND (       w103.effect_from_date <=  v_journal_date
                      AND   w103.effect_to_date   >=  v_journal_date  -- 補正受入日で会計仕入先再取得
                     );
        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            v_ap_vendor := rec.vendor;  -- 会計仕入先が再取得できない場合は、PeveMacs仕入先とする
      END;

    ELSE
      -- 当月で処理
      v_journal_date := TO_CHAR( rec.rec_date, 'YYYYMMDD');
      v_ap_vendor := rec.ap_vendor;
    END IF;

    v_tax := fn_judge_tax( v_ap_vendor);

    -- 勘定科目の判定
    IF rec.tax_control = c_tax_sales THEN        -- 課税売上
      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_ts_in_dr;
        v_x107d_cr := g_x107d_ts_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_ts_ex_dr;
        v_x107d_cr := g_x107d_ts_ex_cr;
      END IF;
    ELSE                                         -- 共通
      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_co_in_dr;
        v_x107d_cr := g_x107d_co_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_co_ex_dr;
        v_x107d_cr := g_x107d_co_ex_cr;
      END IF;
    END IF;

    -- 貸借判定
    IF rec.buy_amt >= 0 THEN
        v_account_type_dr := c_debit;        -- 借方(通常仕訳)
        v_account_type_cr := c_credit;       -- 貸方(通常仕訳)
        v_buy_amt := rec.buy_amt;            -- 合計金額

        -- 参考消費税
        v_ref_vat_amt := ROUND( v_buy_amt * rec.vat_rate / 100.000, 0);
        -- 消費税
        IF v_tax = c_tax_include THEN -- 税込
          v_vat_amt := v_ref_vat_amt;
        ELSE                          -- 税抜
          v_vat_amt := 0;
        END IF;
    ELSE
        v_account_type_dr := c_credit;       -- 借方(逆仕訳)
        v_account_type_cr := c_debit;        -- 貸方(逆仕訳)
        v_buy_amt := rec.buy_amt * -1;       -- 合計金額

        -- 参考消費税
        v_ref_vat_amt := ROUND( v_buy_amt * rec.vat_rate / 100.000, 0);
        -- 消費税
        IF v_tax = c_tax_include THEN -- 税込
          v_vat_amt := v_ref_vat_amt;
        ELSE                          -- 税抜
          v_vat_amt := 0;
        END IF;
    END IF;

    -- 伝票日付の変換
    IF    rec.closing_day IS NULL
       OR TRIM( rec.closing_day) = '' THEN  -- NULL or 未設定の場合
      v_closing_day := g_def_closing_day;
    ELSE
      v_closing_day := TO_NUMBER( rec.closing_day);
    END IF;

    -- 締め日を越えていたら翌月にする
    IF TO_NUMBER( TO_CHAR( rec.rec_date, 'DD')) > v_closing_day THEN
      -- 翌月で処理
      v_journal_date := TO_CHAR( ADD_MONTHS( TO_DATE( TO_CHAR( rec.rec_date, 'YYYYMM') || '01'), 1), 'YYYYMMDD');
    ELSE
      -- 当月で処理
      v_journal_date := TO_CHAR( rec.rec_date, 'YYYYMMDD');
    END IF;

    -- 仕入先品名（品名）の特殊文字変換（会計連携禁止文字変換）
    v_description := rec.item_description;

    v_description := REPLACE( v_description, '"'     , c_change_char );
    v_description := REPLACE( v_description, ''''    , c_change_char );
    v_description := REPLACE( v_description, '*'     , c_change_char );
    v_description := REPLACE( v_description, chr(9)  , c_change_char );
    v_description := REPLACE( v_description, chr(10) , c_change_char );
    v_description := REPLACE( v_description, chr(13) , c_change_char );

    ----------------
    -- 借方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                                     -- 作成日
    v_w501d.output_type      := NVL( v_x107d_dr.characters_short1,  c_glovia_null_string );    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2,  c_glovia_null_string );    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');                             -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3,  c_glovia_null_string );    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_dr.characters_short4,  c_glovia_null_string );    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := v_journal_date;                                                -- 伝票日付 : 変換した伝票日付
    v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1,   c_glovia_null_string );    -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                                             -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_dr;                                             -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_dr.characters_short7,  c_glovia_null_string );    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( v_x107d_dr.characters_short8,  c_glovia_null_string );    -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( v_x107d_dr.characters_short19, c_glovia_null_string );    -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := rec.prj_code;                                                  -- 集計拡張コード１ : プロジェクトコード
    v_w501d.search_extend_1  := rec.approval_no || rec.approval_bno;                           -- 検索拡張コード１ : 決済番号+稟議枝番
    v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, c_glovia_null_string );    -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( v_x107d_dr.characters_short20, c_glovia_null_string );    -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor           := v_ap_vendor;                                                   -- 取引先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.segment_code     := rec.segment;                                                   -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, c_glovia_null_string );    -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, c_glovia_null_string );    -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := TO_CHAR(rec.vat_rate);                                         -- 消費税率区分 : 消費税レートマスタ．税率区分
    v_w501d.func_currency    := v_buy_amt + v_vat_amt;                                         -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt      := v_ref_vat_amt;                                                 -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, c_glovia_null_string );    -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    IF NVL( rec.rec_key_ccn, c_glovia_null_string) = c_glovia_null_string THEN
      -- 検収実績IFから取得した場合
      v_w501d.remark           := v_description;                                     -- 文字摘要 : 仕入先品名
    ELSE
      -- peve受入履歴から取得した場合
      v_w501d.remark           := v_description || ':' || TO_CHAR( rec.buy_qty);     -- 文字摘要 : 仕入先品名 + "：" + 受入数
    END IF;

    -- Mod ST 2017/03/29 ito -V1.002---------------------------------------
    --IF NVL( rec.subsidy_code, c_glovia_null_string ) = c_glovia_null_string THEN
    --  -- [発注依頼データ変換_投資予算IF].補助金区分がブランク
    --  v_w501d.contract_no      := c_contract_no_3;                                   -- 契約番号 : 固定値（"3")
    --ELSE
    --  v_w501d.contract_no      := c_contract_no_4;                                   -- 契約番号 : 固定値（"4")
    --END IF;
    v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, c_glovia_null_string );
    -- Mod ED 2017/03/29 ito -V1.002---------------------------------------

    v_w501d.currency_type    := c_glovia_null_string;                                -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                                   -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                                   -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                                 -- ファイル出力フラグ : '0'
    v_w501d.output_date      := c_glovia_null_string;                                -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := c_glovia_null_string;                                -- ユーザ英字１
    v_w501d.user_alpha2      := c_glovia_null_string;                                -- ユーザ英字２
    v_w501d.user_alpha3      := c_glovia_null_string;                                -- ユーザ英字３
    v_w501d.user_num1        := 0;                                                   -- ユーザ数字１
    v_w501d.user_num2        := 0;                                                   -- ユーザ数字２
    v_w501d.user_num3        := 0;                                                   -- ユーザ数字３
    v_w501d.user_date        := NULL;                                                -- ユーザ日付
    v_w501d.user_time        := c_glovia_null_string;                                -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                     -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                       -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');          -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                      -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                       -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');          -- データ更新日時
    v_w501d.update_program   := c_program_name;                                      -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                       -- データ更新元リソース

    -- 借方を追加
    C_F1199Q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                                     -- 作成日
    v_w501d.output_type      := NVL( v_x107d_cr.characters_short1,  c_glovia_null_string );    -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_cr.characters_short2,  c_glovia_null_string );    -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');                             -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_cr.characters_short3,  c_glovia_null_string );    -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_cr.characters_short4,  c_glovia_null_string );    -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := v_journal_date;                                                -- 伝票日付 : 変換した伝票日付
    v_w501d.journal_note     := NVL( v_x107d_cr.characters_long1,   c_glovia_null_string );    -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                                             -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_cr;                                             -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_cr.characters_short7,  c_glovia_null_string );    -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( v_x107d_cr.characters_short8,  c_glovia_null_string );    -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( v_x107d_cr.characters_short19, c_glovia_null_string );    -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_cr.characters_short9,  c_glovia_null_string );    -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_cr.characters_short10, c_glovia_null_string );    -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( SUBSTR(rec.order_no,  1, 10),  c_glovia_null_string );    -- 検索拡張コード２ : peve受入履歴．注文番号　１～１０
    v_w501d.search_extend_3  := NVL( SUBSTR(rec.order_no, 11, 10),  c_glovia_null_string );    -- 検索拡張コード３ : peve受入履歴．注文番号１１～２０
    v_w501d.vendor           := v_ap_vendor;                                                   -- 取引先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.segment_code     := NVL( v_x107d_cr.characters_short13, c_glovia_null_string );    -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := v_ap_vendor;                                                   -- 請求支払先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.vat_type         := NVL( v_x107d_cr.characters_short15, c_glovia_null_string );    -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_cr.characters_short16, c_glovia_null_string );    -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_buy_amt + v_vat_amt;                                         -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt      := 0;                                                             -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_cr.characters_short17, c_glovia_null_string );    -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_cr.characters_long2,   c_glovia_null_string );    -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_cr.characters_short18, c_glovia_null_string );    -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := c_glovia_null_string;                           -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                              -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                              -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                            -- ファイル出力フラグ : '0'
    v_w501d.output_date      := c_glovia_null_string;                           -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := c_glovia_null_string;                           -- ユーザ英字１
    v_w501d.user_alpha2      := c_glovia_null_string;                           -- ユーザ英字２
    v_w501d.user_alpha3      := c_glovia_null_string;                           -- ユーザ英字３
    v_w501d.user_num1        := 0;                                              -- ユーザ数字１
    v_w501d.user_num2        := 0;                                              -- ユーザ数字２
    v_w501d.user_num3        := 0;                                              -- ユーザ数字３
    v_w501d.user_date        := NULL;                                           -- ユーザ日付
    v_w501d.user_time        := c_glovia_null_string;                           -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                                -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');                  -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ登録日時
    v_w501d.insert_program   := c_program_name;                                 -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                                  -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');     -- データ更新日時
    v_w501d.update_program   := c_program_name;                                 -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                                  -- データ更新元リソース

    -- 貸方を追加
    C_F1199Q.pr_add_w501d( c_program_name, v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -------------------------
    -- peve受入履歴 または 検収実績IF を更新
    -------------------------
    IF rec.rec_key_ccn != c_glovia_null_string THEN
      -- peve受入履歴を更新
      pr_upd_c205d( rec.rec_key_ccn, rec.rec_key_mas_loc, rec.rec_key_recv_no, v_link_datetime);
      v_upd_c205d_count := v_upd_c205d_count + 1;
    ELSE
      -- 検収実績IFを更新
      pr_upd_l208d( rec.res_key_ccn, rec.res_key_checked_num, rec.res_key_checked_line, v_link_datetime);
      v_upd_l208d_count := v_upd_l208d_count + 1;
    END IF;

    -- 入力番号をカウントアップ
    v_input_no := v_input_no + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '建仮計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve受入履歴 更新件数：' || TO_CHAR( v_upd_c205d_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '検収実績IF   更新件数：' || TO_CHAR( v_upd_l208d_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '建仮計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_expence;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 税込・税抜判定
  概要   : 会計取引先コードから、税込・税抜を判定する
  名前   : fn_judge_tax
  戻り値 : 判定結果（税込:c_tax_include  税抜:c_tax_exclude）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ap_vendor  : IN  会計取引先コード
*******************************************************************************/
FUNCTION fn_judge_tax(
    p_ap_vendor   IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_ap_vendor     VARCHAR2(4);
BEGIN

  -- ４桁未満の場合は、税込みと判定
  IF LENGTH(p_ap_vendor) < 4 THEN
    RETURN c_tax_include;
  END IF;

  -- 頭４桁で判定する
  v_ap_vendor := SUBSTR( p_ap_vendor, 1, 4);

  -- 税抜の判定
  IF v_ap_vendor = g_a120d_tax_excluded.free_alpha1 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha2 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha3 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha4 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha5 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha6 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha7 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha8 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha9 THEN
    RETURN c_tax_exclude;
  ELSIF v_ap_vendor = g_a120d_tax_excluded.free_alpha10 THEN
    RETURN c_tax_exclude;
  END IF;

  -- 税込と判定
  RETURN c_tax_include;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_judge_tax;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : [peve受入履歴] を更新
  概要   : [peve受入履歴] のユーザ英字２（会計連携日）を更新する。
  名前   : pr_upd_c205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn           : IN  会社コード
    p_mas_loc       : IN  マスタロケーション
    p_recv_no       : IN  受入履歴No
    p_link_datetime : IN  連携年月日
*******************************************************************************/
PROCEDURE pr_upd_c205d(
    p_ccn           IN c_c205d.ccn%TYPE
  , p_mas_loc       IN c_c205d.mas_loc%TYPE
  , p_recv_no       IN c_c205d.recv_no%TYPE
  , p_link_datetime IN VARCHAR2
  )
IS
  v_active_proc     CHAR(30);       -- 実行中プロシージャ名
  v_buffer          VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を設定
  v_active_proc := 'pr_upd_c205d';

  -- peve受入履歴 を更新
  UPDATE c_c205d
     SET user_alpha2    = p_link_datetime               -- ユーザ英字２（会計連携データ抽出日）
       , lock_date      = TRUNC( SYSDATE)               -- タイムスタンプ日付
       , lock_time      = TO_CHAR( SYSDATE, 'HH24MISS') -- タイムスタンプ時刻
       , update_dtm     = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                        -- データ更新日時
       , update_program = c_program_name                -- データ更新元プログラム
       , update_id      = c_resource_id                 -- データ更新元リソース
   WHERE ccn     = p_ccn
     AND mas_loc = p_mas_loc
     AND recv_no = p_recv_no
  ;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- 更新時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_E0201, c_message_E0201);
    v_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := 'マスタロケーション：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '受入履歴NO：' || p_recv_no;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_upd_c205d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : [検収実績IF] を更新
  概要   : [検収実績IF] の会計連携日を更新する。
  名前   : pr_upd_l208d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn           : IN  会社コード
    p_checked_num   : IN  検収依頼番号
    p_checked_line  : IN  検収依頼明細番号
    p_link_datetime : IN  連携年月日
*******************************************************************************/
PROCEDURE pr_upd_l208d(
    p_ccn             IN c_l208d.ccn%TYPE
  , p_checked_num     IN c_l208d.checked_num%TYPE
  , p_checked_line    IN c_l208d.checked_line%TYPE
  , p_link_datetime   IN VARCHAR2
  )
IS
  v_active_proc     CHAR(30);       -- 実行中プロシージャ名
  v_buffer          VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を設定
  v_active_proc := 'pr_upd_l208d';

  -- peve受入履歴 を更新
  UPDATE c_l208d
     SET cooperated_date = TO_DATE( p_link_datetime, 'YYYYMMDDHH24MISS')   -- 会計連携日
       , lock_date       = TRUNC( SYSDATE)               -- タイムスタンプ日付
       , lock_time       = TO_CHAR( SYSDATE, 'HH24MISS') -- タイムスタンプ時刻
       , update_dtm      = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                                                         -- データ更新日時
       , update_program  = c_program_name                -- データ更新元プログラム
       , update_id       = c_resource_id                 -- データ更新元リソース
   WHERE ccn          = p_ccn
     AND checked_num  = p_checked_num
     AND checked_line = p_checked_line
  ;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- 更新時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_E0293, c_message_E0293);
    v_buffer := '会社コード      ：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '検収依頼番号    ：' || p_checked_num;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '検収依頼明細番号：' || p_checked_line;
    C_X9141Q.pr_writelog(c_program_name, v_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_upd_l208d;

END C_F1115Q;
/
