CREATE OR REPLACE PACKAGE GLOVIA.C_F1107Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 経費計上仕訳バッチ
  概要   :
  名前   : C_F1107Q
  履歴   :
    2014-02-13  FW)AKISADA  新規作成  V1.000
    2014-04-17  FW)AKISADA  修正      V1.001
           OM_F11-001対応 会計仕入先がない場合、仕入先を設定するように修正
    2014-04-23  FW)AKISADA  修正      V1.002
           ME-003対応     赤・黒判定が逆転していたため修正
    2014-05-14  FW)AKISADA  修正      V1.003
           ME-004対応     注文Noの編集先を修正
    2014-06-18  FW)AKISADA  修正      V1.004
           ME-010対応     借方に取引先コードを設定するように修正
    2015-08-25  FW)KAWASAKI 修正      V1.005
                          仕入先の有効日付考慮(W102D→W103Dへの取得先変更)
    2016-06-20  FW)KAWASAKI 修正      V1.0006
                          投資予算管理システム対応（建仮仕訳追加）
    2017-05-11  FJ)Shige    修正      V1.0007
                          固定資産(支払無)データは連携対象外とする
*******************************************************************************/

  -- 経費計上仕訳処理
  FUNCTION fn_f1107q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_proc_date         IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1107Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1107Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name             CONSTANT VARCHAR2(8) := 'C_F1107Q';
  c_resource_id              CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                  CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start          CONSTANT VARCHAR2(5) := 'X001I'; -- 処理開始
  c_messageid_normal_end     CONSTANT VARCHAR2(5) := 'X002I'; -- 正常終了
  c_messageid_abort_end      CONSTANT VARCHAR2(5) := 'X009E'; -- 異常終了
  c_messageid_syserr         CONSTANT VARCHAR2(5) := 'X999E'; -- システムエラー
  c_messageid_freemsg        CONSTANT VARCHAR2(5) := 'X000I'; -- フリーメッセージ用

  -- 受入履歴更新エラー
  c_messageid_E0201          CONSTANT VARCHAR2(5) := 'E0201';
  c_message_E0201            CONSTANT VARCHAR2(100) := 'peve受入履歴[C_C205D]の更新でエラーが発生しました。';
  -- 経費計上エラー
  c_messageid_E0224          CONSTANT VARCHAR2(5) := 'E0224';
  c_message_E0224            CONSTANT VARCHAR2(100) := '経費計上で、AGC2（間接材料費）、AGC5（修繕費）以外が登録されています。';
  -- 汎用マスタエラー
  c_messageid_E0225         CONSTANT VARCHAR2(5) := 'E0225';
  c_message_E0225           CONSTANT VARCHAR2(100) := '汎用マスタ[C_X107D]が登録されていません。';
  -- 会計連携仕訳情報の入力番号取得エラー
  c_messageid_E0241         CONSTANT VARCHAR2(5) := 'E0241';
  c_message_E0241           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の入力番号取得でエラーが発生しました。';
  -- 区分明細マスタエラー
  c_messageid_E0227         CONSTANT VARCHAR2(5) := 'E0227';
  c_message_E0227           CONSTANT VARCHAR2(100) := '区分明細マスタ[C_A120D]が登録されていません。';
  -- 会計連携仕訳情報追加エラー
  c_messageid_E0199         CONSTANT VARCHAR2(5) := 'E0199';
  c_message_E0199           CONSTANT VARCHAR2(100) := '会計連携仕訳情報[C_W501D]の登録でエラーが発生しました。';

  c_glovia_null_string       CONSTANT VARCHAR2(1) := ' ';     -- 空値

  c_ret_code_ok              CONSTANT NUMBER(3)   := 0;       -- 正常終了
  c_ret_code_error           CONSTANT NUMBER(3)   := 100;     -- 異常終了

  c_debit                   CONSTANT VARCHAR2(1) := '0';      -- 借方
  c_credit                  CONSTANT VARCHAR2(1) := '1';      -- 貸方

  c_mas_loc_all              CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'
  c_x107d_key1               CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                              -- 汎用マスタ検索キー１
  c_x107d_key2_exp_mat_in_dr CONSTANT VARCHAR2(3) := '101';   -- 汎用マスタ検索キー２（借方－間接材料費（税込））
  c_x107d_key2_exp_mat_in_cr CONSTANT VARCHAR2(3) := '102';   -- 汎用マスタ検索キー２（貸方－未払費用A1）
  c_x107d_key2_repairs_in_dr CONSTANT VARCHAR2(3) := '103';   -- 汎用マスタ検索キー２（借方－修繕費（税込））
  c_x107d_key2_repairs_in_cr CONSTANT VARCHAR2(3) := '104';   -- 汎用マスタ検索キー２（貸方－未払費用A2）
  c_x107d_key2_supply_in_dr  CONSTANT VARCHAR2(3) := '105';   -- 汎用マスタ検索キー２（借方－消耗品費（税込））
  c_x107d_key2_supply_in_cr  CONSTANT VARCHAR2(3) := '106';   -- 汎用マスタ検索キー２（貸方－未払費用A3）
  c_x107d_key2_etc_in_dr     CONSTANT VARCHAR2(3) := '107';   -- 汎用マスタ検索キー２（借方－仮払金（税込））
  c_x107d_key2_etc_in_cr     CONSTANT VARCHAR2(3) := '108';   -- 汎用マスタ検索キー２（貸方－未払費用A4）
  c_x107d_key2_const_in_dr   CONSTANT VARCHAR2(3) := '153';   -- 汎用マスタ検索キー２（借方－建設仮勘定（税込））/* add 2016/6/20 y.k. */
  c_x107d_key2_const_in_cr   CONSTANT VARCHAR2(3) := '154';   -- 汎用マスタ検索キー２（貸方－未払費用A5）       /* add 2016/6/20 y.k. */

  c_x107d_key2_exp_mat_ex_dr CONSTANT VARCHAR2(3) := '109';   -- 汎用マスタ検索キー２（借方－間接材料費（税抜））
  c_x107d_key2_exp_mat_ex_cr CONSTANT VARCHAR2(3) := '110';   -- 汎用マスタ検索キー２（貸方－未払費用B1）
  c_x107d_key2_repairs_ex_dr CONSTANT VARCHAR2(3) := '111';   -- 汎用マスタ検索キー２（借方－修繕費（税抜））
  c_x107d_key2_repairs_ex_cr CONSTANT VARCHAR2(3) := '112';   -- 汎用マスタ検索キー２（貸方－未払費用B2）
  c_x107d_key2_supply_ex_dr  CONSTANT VARCHAR2(3) := '113';   -- 汎用マスタ検索キー２（借方－消耗品費（税抜））
  c_x107d_key2_supply_ex_cr  CONSTANT VARCHAR2(3) := '114';   -- 汎用マスタ検索キー２（貸方－未払費用B3）
  c_x107d_key2_etc_ex_dr     CONSTANT VARCHAR2(3) := '115';   -- 汎用マスタ検索キー２（借方－仮払金（税抜））
  c_x107d_key2_etc_ex_cr     CONSTANT VARCHAR2(3) := '116';   -- 汎用マスタ検索キー２（貸方－未払費用B4）
  c_x107d_key2_const_ex_dr   CONSTANT VARCHAR2(3) := '155';   -- 汎用マスタ検索キー２（借方－建設仮勘定（税抜））/* add 2016/6/20 y.k. */
  c_x107d_key2_const_ex_cr   CONSTANT VARCHAR2(3) := '156';   -- 汎用マスタ検索キー２（貸方－未払費用B5）        /* add 2016/6/20 y.k. */

  c_a120d_dev_no_tax_ex      CONSTANT VARCHAR2(6) := 'W01002';
                                                              -- 区分明細マスタ．区分コード（経費計上税抜取引先）
  c_a120d_dev_dtl_no_tax_ex  CONSTANT VARCHAR2(2) := '10';    -- 区分明細マスタ．区分明細コード（経費計上税抜取引先）
  c_a120d_dev_no_cl_day      CONSTANT VARCHAR2(6) := 'W01003';
                                                              -- 区分明細マスタ．区分コード（経費計上税抜取引先）
  c_a120d_dev_dtl_no_cl_day  CONSTANT VARCHAR2(8) := 'ZZZZZZZZ';
                                                              -- 区分明細マスタ．区分明細コード（経費計上税抜取引先）

  c_tax_include              CONSTANT NUMBER(1)   := 0;       -- 税込み
  c_tax_exclude              CONSTANT NUMBER(1)   := 1;       -- 税抜き

  c_agc_exp_mat              CONSTANT VARCHAR2(4) := 'AGC2';  -- ＡＣ区分（間接材料費）
  c_agc_repairs              CONSTANT VARCHAR2(4) := 'AGC5';  -- ＡＣ区分（修繕費）
  c_agc_supply               CONSTANT VARCHAR2(4) := 'AGC6';  -- ＡＣ区分（消耗品費）
  c_agc_const                CONSTANT VARCHAR2(4) := 'AGC7';  -- ＡＣ区分（建設仮勘定:固定資産） /* add 2016/6/20 y.k. */
  c_agc_except               CONSTANT VARCHAR2(4) := 'AGC8';  -- ＡＣ区分（固定資産：支払無）    /* add 2017/5/11 */


  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] から経費計上仕訳を検索カーソル
  CURSOR cur_expence(
      x_ccn         VARCHAR2
    , x_proc_date   VARCHAR2
    )
  IS
    SELECT zrec.ccn                    -- 会社コード
         , zrec.mas_loc                -- マスタLOC
         , zrec.recv_no                -- 受入No
         , zrec.rec_date               -- 受入日
         , zrec.budget_group           -- 予算単位
         , zrec.order_num              -- 注文番号
         , zrec.buy_amt
             * ( case zrec.in_out_code
                 WHEN  4 THEN -1
                 WHEN 12 THEN -1
                 WHEN 22 THEN -1
                         ELSE  1
                 END )   AS buy_amt    -- 受入金額
         , zrec.note                   -- 備考      /* add 2016/6/20 y.k. */
         , zrec.applove_no             -- 決済番号  /* add 2016/6/20 y.k. */
         , zrec.vat_rate               -- 消費税率
         , itcn.agc                    -- ＡＣ区分
         , itca.description            -- 品名
         , CASE NVL( w103.ap_vendor, ' ')
             WHEN ' ' THEN zrec.vendor
                      ELSE w103.ap_vendor
           END                          AS ap_vendor    -- 会計取引先コード
         , zrec.vendor                  AS vendor       -- PeveMacs取引先コード
         , NVL( useg.segment_code, ' ') AS segment_code -- セグメントコード
         , a120.free_alpha1            -- 締め日（デフォルト以外）
      FROM ( SELECT z205.ccn               AS ccn               -- 会社コード
                  , z205.mas_loc           AS mas_loc           -- マスタLOC
                  , z205.recv_no           AS recv_no           -- 受入No
                  , z205.item              AS item              -- 品目
                  , z205.revision          AS revision          -- 版数
                  , z205.rec_date          AS rec_date          -- 受入日
                  , z205.vendor            AS vendor            -- 仕入先
                  , z205.budget_group      AS budget_group      -- 予算単位
                  , z205.order_num         AS order_num         -- 注文番号
                  , z205.in_out_code       AS in_out_code       -- 入出庫コード
                  , z205.buy_amt           AS buy_amt           -- 金額
                  , z205.note              AS note              -- 備考     /* add 2016/6/20 y.k. */
                  , z205.applove_no        AS applove_no        -- 決済番号 /* add 2016/6/20 y.k. */
                  , z205.vat_rate          AS vat_rate          -- 消費税率
               FROM ( select c205.ccn               AS ccn               -- 会社コード
                           , c205.mas_loc           AS mas_loc           -- マスタLOC
                           , c205.item              AS item              -- 品目
                           , c205.revision          AS revision          -- 版数
                           , c205.recv_no           AS recv_no           -- 受入No
                           , c205.rec_date          AS rec_date          -- 受入日
                           , c205.vendor            AS vendor            -- 仕入先
                           , c205.budget_group      AS budget_group      -- 予算単位
                           , c205.order_num         AS order_num         -- 注文番号
                           , c205.in_out_code       AS in_out_code       -- 入出庫コード
                           , c205.buy_amt           AS buy_amt           -- 受入金額
                           , c205.note              AS note              -- 備考 /* add 2016/6/20 y.k. */
　                         , SUBSTR(c205.user_alpha3,21,10)
　                                                  AS applove_no        -- 決済番号 /* add 2016/6/20 y.k. */
                           , nvl(rate.amt1, 0)      AS vat_rate          -- 消費税率
                           , rate.vat_eff_beg_date  AS vat_eff_beg_date1 -- 有効日
                           , MAX(rate.vat_eff_beg_date)
                               OVER (PARTITION BY c205.ccn, c205.rec_date
                                         ORDER BY rate.vat_eff_beg_date desc)
                                                    AS max_date          -- 有効の最大日
                        FROM c_c205d                   c205                     -- <peve受入履歴>
                             INNER JOIN mas_loc        mloc                     -- <マスタロケーション>
                                     ON c205.ccn       = mloc.ccn
                                    AND c205.mas_loc   = mloc.mas_loc
                                    AND SUBSTR( mloc.user_alpha1, 1, 1) = 'Y'   -- ユーザ領域１（間材）
                             INNER JOIN itccnadd       itad                     -- <品目マスタ追加情報>
                                     ON c205.ccn       = itad.ccn
                                    AND c205.item      = itad.item
                                    AND c205.revision  = itad.revision
                                    AND itad.cust_supplied <> 'Y'               -- 顧客支給品フラグ（顧客支給品でない）
                             LEFT OUTER JOIN vat_rate  rate                     -- <消費税レートマスタ>
                                     ON c205.ccn       = rate.ccn
                                    AND rate.vat       = 'JVAT'
                                    AND rate.vat_eff_beg_date <= c205.rec_date  -- 適用開始≦受入日
                       WHERE c205.ccn = x_ccn                                   -- 会社コード
                         AND TRUNC( c205.rec_date) <= TO_DATE( x_proc_date, 'YYYYMMDD')  -- 受入日 ≦ 処理日
                         AND (    c205.user_alpha1     = ' '                    /* UPD 2016/6/20 y.k. */
                               OR c205.user_alpha1     = '  '                   /* UPD 2016/6/20 y.k. */
                              )                                                 -- ユーザ英字１（非標準品ではない）
                         AND (    c205.user_alpha2 IS NULL
                               OR c205.user_alpha2 = ' '
                             )                                                  -- ユーザ英字２（会計連携データ抽出日）
                    ) Z205
              WHERE z205.vat_eff_beg_date1 = z205.max_date
           ) zrec
           INNER JOIN item_ccn               itcn                            -- <品目マスタ>
                   ON zrec.ccn             = itcn.ccn
                  AND zrec.item            = itcn.item
                  AND zrec.revision        = itcn.revision
                  AND itcn.agc            <> c_agc_except                    -- 固定資産(支払無)は対象外 /* add 2017/05/11 */
           INNER JOIN item                   itca                            -- <品目カタログ>
                   ON zrec.item            = itca.item
                  AND zrec.revision        = itca.revision
           LEFT OUTER JOIN use_mst_segment_mapping_a  useg                   -- <賦課部門セグメント対応マスタ>
                   ON zrec.budget_group    = useg.charge_code
           LEFT OUTER JOIN c_w103d           w103                            -- <仕入先変換マスタ>
                   ON SUBSTR( zrec.vendor, 1, 5) = w103.vendor
                  AND (       w103.effect_from_date <=  TO_CHAR(zrec.rec_date,'YYYYMMDD')
                        AND   w103.effect_to_date   >=  TO_CHAR(zrec.rec_date,'YYYYMMDD')  -- 受入日が、仕入先の有効日の範囲内
                      )
           LEFT OUTER JOIN c_a120d           a120                            -- <区分明細マスタ>（締め日の個別取得）
                   ON a120.ccn             = zrec.ccn
                  AND a120.div_no          = 'W01003'
                  AND a120.div_dtl_no      = w103.ap_vendor
     ORDER BY
           zrec.rec_date
         , zrec.mas_loc
         , zrec.recv_no
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer               VARCHAR2(1024);     -- 作業領域
  g_x107d_exp_mat_in_dr  c_x107d%ROWTYPE;    -- 汎用マスタ（借方－間接材料費（税込））
  g_x107d_exp_mat_in_cr  c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A1）
  g_x107d_repairs_in_dr  c_x107d%ROWTYPE;    -- 汎用マスタ（借方－修繕費（税込））
  g_x107d_repairs_in_cr  c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A2）
  g_x107d_supply_in_dr   c_x107d%ROWTYPE;    -- 汎用マスタ（借方－消耗品費（税込））
  g_x107d_supply_in_cr   c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A3）
  g_x107d_etc_in_dr      c_x107d%ROWTYPE;    -- 汎用マスタ（借方－仮払金（税込））
  g_x107d_etc_in_cr      c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A4）
  g_x107d_const_in_dr    c_x107d%ROWTYPE;    -- 汎用マスタ（借方－建設仮勘定（税込））
  g_x107d_const_in_cr    c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A5）

  g_x107d_exp_mat_ex_dr  c_x107d%ROWTYPE;    -- 汎用マスタ（借方－間接材料費（税抜））
  g_x107d_exp_mat_ex_cr  c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用B1）
  g_x107d_repairs_ex_dr  c_x107d%ROWTYPE;    -- 汎用マスタ（借方－修繕費（税抜））
  g_x107d_repairs_ex_cr  c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用B2）
  g_x107d_supply_ex_dr   c_x107d%ROWTYPE;    -- 汎用マスタ（借方－消耗品費（税抜））
  g_x107d_supply_ex_cr   c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A3）
  g_x107d_etc_ex_dr      c_x107d%ROWTYPE;    -- 汎用マスタ（借方－仮払金（税抜））
  g_x107d_etc_ex_cr      c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A4）
  g_x107d_const_ex_dr    c_x107d%ROWTYPE;    -- 汎用マスタ（借方－建設仮勘定（税抜））
  g_x107d_const_ex_cr    c_x107d%ROWTYPE;    -- 汎用マスタ（貸方－未払費用A5）

  g_a120d_tax_excluded   c_a120d%ROWTYPE;    -- 区分明細マスタ（税抜会計取引先コード）
  g_def_closing_day      NUMBER(2);          -- 基本締日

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

  -- [経費計上仕訳情報]を検索して、[会計連携仕訳情報]に追加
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
      p_ccn     IN c_c205d.ccn%TYPE
    , p_mas_loc IN c_c205d.mas_loc%TYPE
    , p_recv_no IN c_c205d.recv_no%TYPE
    , p_link_datetime IN VARCHAR2
    );

  -- [会計連携仕訳情報]追加
  PROCEDURE pr_add_w501d(
      p_w501d IN c_w501d%ROWTYPE
    );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 経費計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1107q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_proc_date        : IN  処理対象日 (YYYYMMDD) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1107q_main(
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
  g_active_proc := 'fn_f1107q_main';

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

END fn_f1107q_main;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 処理日以前の未連携の経費計上仕訳情報を作成する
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

  -- [経費計上仕訳情報]を検索して、[会計連携仕訳情報]に追加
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


  -- 汎用マスタを検索（借方－間接材料費（税込））
  v_code_key2 := c_x107d_key2_exp_mat_in_dr;
  SELECT *       INTO g_x107d_exp_mat_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用A1）
  v_code_key2 := c_x107d_key2_exp_mat_in_cr;
  SELECT *       INTO g_x107d_exp_mat_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費（税込））
  v_code_key2 := c_x107d_key2_repairs_in_dr;
  SELECT *       INTO g_x107d_repairs_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用A2）
  v_code_key2 := c_x107d_key2_repairs_in_cr;
  SELECT *       INTO g_x107d_repairs_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（税込））
  v_code_key2 := c_x107d_key2_supply_in_dr;
  SELECT *       INTO g_x107d_supply_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用A3）
  v_code_key2 := c_x107d_key2_supply_in_cr;
  SELECT *       INTO g_x107d_supply_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－仮払金（税込））
  v_code_key2 := c_x107d_key2_etc_in_dr;
  SELECT *       INTO g_x107d_etc_in_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用A4）
  v_code_key2 := c_x107d_key2_etc_in_cr;
  SELECT *       INTO g_x107d_etc_in_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－建設仮勘定（税込））/* add 2016/6/20 y.k. */
  v_code_key2 := c_x107d_key2_const_in_dr;       /* add 2016/6/20 y.k. */
  SELECT *       INTO g_x107d_const_in_dr        /* add 2016/6/20 y.k. */
    FROM c_x107d                                 /* add 2016/6/20 y.k. */
   WHERE ccn       = p_ccn                       /* add 2016/6/20 y.k. */
     AND mas_loc   = c_mas_loc_all               /* add 2016/6/20 y.k. */
     AND code_key1 = c_x107d_key1                /* add 2016/6/20 y.k. */
     AND code_key2 = v_code_key2                 /* add 2016/6/20 y.k. */
  ;

  -- 汎用マスタを検索（貸方－未払費用A5）        /* add 2016/6/20 y.k. */
  v_code_key2 := c_x107d_key2_const_in_cr;       /* add 2016/6/20 y.k. */
  SELECT *       INTO g_x107d_const_in_cr        /* add 2016/6/20 y.k. */
    FROM c_x107d                                 /* add 2016/6/20 y.k. */
   WHERE ccn       = p_ccn                       /* add 2016/6/20 y.k. */
     AND mas_loc   = c_mas_loc_all               /* add 2016/6/20 y.k. */
     AND code_key1 = c_x107d_key1                /* add 2016/6/20 y.k. */
     AND code_key2 = v_code_key2                 /* add 2016/6/20 y.k. */
  ;


  -- 汎用マスタを検索（借方－間接材料費（税抜））
  v_code_key2 := c_x107d_key2_exp_mat_ex_dr;
  SELECT *       INTO g_x107d_exp_mat_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用B1）
  v_code_key2 := c_x107d_key2_exp_mat_ex_cr;
  SELECT *       INTO g_x107d_exp_mat_ex_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－修繕費（税抜））
  v_code_key2 := c_x107d_key2_repairs_ex_dr;
  SELECT *       INTO g_x107d_repairs_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用B2）
  v_code_key2 := c_x107d_key2_repairs_ex_cr;
  SELECT *       INTO g_x107d_repairs_ex_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－消耗品費（税抜））
  v_code_key2 := c_x107d_key2_supply_ex_dr;
  SELECT *       INTO g_x107d_supply_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用B3）
  v_code_key2 := c_x107d_key2_supply_ex_cr;
  SELECT *       INTO g_x107d_supply_ex_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（借方－仮払金（税抜））
  v_code_key2 := c_x107d_key2_etc_ex_dr;
  SELECT *       INTO g_x107d_etc_ex_dr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方－未払費用B4）
  v_code_key2 := c_x107d_key2_etc_ex_cr;
  SELECT *       INTO g_x107d_etc_ex_cr
    FROM c_x107d
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_key1
     AND code_key2 = v_code_key2
  ;
  -- 汎用マスタを検索（借方－建設仮勘定（税抜）） /* add 2016/6/20 y.k. */
  v_code_key2 := c_x107d_key2_const_ex_dr;        /* add 2016/6/20 y.k. */
  SELECT *       INTO g_x107d_const_ex_dr         /* add 2016/6/20 y.k. */
    FROM c_x107d                                  /* add 2016/6/20 y.k. */
   WHERE ccn       = p_ccn                        /* add 2016/6/20 y.k. */
     AND mas_loc   = c_mas_loc_all                /* add 2016/6/20 y.k. */
     AND code_key1 = c_x107d_key1                 /* add 2016/6/20 y.k. */
     AND code_key2 = v_code_key2                  /* add 2016/6/20 y.k. */
  ;

  -- 汎用マスタを検索（貸方－未払費用B3）         /* add 2016/6/20 y.k. */
  v_code_key2 := c_x107d_key2_const_ex_cr;        /* add 2016/6/20 y.k. */
  SELECT *       INTO g_x107d_const_ex_cr         /* add 2016/6/20 y.k. */
    FROM c_x107d                                  /* add 2016/6/20 y.k. */
   WHERE ccn       = p_ccn                        /* add 2016/6/20 y.k. */
     AND mas_loc   = c_mas_loc_all                /* add 2016/6/20 y.k. */
     AND code_key1 = c_x107d_key1                 /* add 2016/6/20 y.k. */
     AND code_key2 = v_code_key2                  /* add 2016/6/20 y.k. */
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
  g_def_closing_day := TO_NUMBER( v_a120d.FREE_ALPHA1);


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
  機能   : 経費計上仕訳を作成
  概要   : 対象の会社コード、年月で経費計上仕訳を作成する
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
  v_input_no            NUMBER(8) := 7100001;     -- 入力番号(連番)
  v_journal_date        VARCHAR2(8);              -- 伝票日付
  v_account_type_dr     CHAR(1);                  -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);                  -- 貸借区分（貸方）
  v_buy_amt             NUMBER(18,3);             -- 金額
  v_vat_amt             NUMBER(18,3);             -- 消費税
  v_ref_vat_amt         NUMBER(18,3);             -- 参考消費税
  v_closing_day         NUMBER(2);                -- 締め日
  v_sel_count           NUMBER(10) := 0;          -- 検索件数
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_upd_count           NUMBER(10) := 0;          -- 更新件数
  v_link_datetime       VARCHAR(12);              -- 連携年月日時分
  v_cr_date             DATE;                     -- 作成日
  v_description         VARCHAR2(500);            -- 品名
  v_temp_pay_flag       BOOLEAN;                  -- 仮払フラグ
  v_ap_vendor           VARCHAR2(8);              -- 会計仕入先
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_expence';

  -- 連携年月日時分
  v_link_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MI');

  -- 作成日
  v_cr_date := sysdate;

  -- 経費計上仕訳を検索する
  FOR rec IN cur_expence (
      p_ccn
    , p_proc_date
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 仮払フラグ
    v_temp_pay_flag := FALSE;

 /* 2015/09/02 update start 伝票日付判断時に、仕入先有効開始日で再セット */
    -- 伝票日付の変換
    IF    rec.free_alpha1 IS NULL
       OR TRIM( rec.free_alpha1) = '' THEN  -- NULL or 未設定の場合
      v_closing_day := g_def_closing_day;
    ELSE
      v_closing_day := TO_NUMBER( rec.free_alpha1);
    END IF;
    -- 締め日を越えていたら翌月にする
    IF TO_NUMBER( TO_CHAR( rec.rec_date, 'DD')) > v_closing_day THEN
      -- 翌月で処理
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
            v_ap_vendor := rec.vendor;  -- 会計仕入先再取得できない場合は、PeveMacs仕入先とする
      END;

    ELSE
      -- 当月で処理
      v_journal_date := TO_CHAR( rec.rec_date, 'YYYYMMDD');
      v_ap_vendor := rec.ap_vendor;
    END IF;

 /* 2015/09/02 update end 伝票日付判断時に、仕入先有効開始日で再セット */

    -- 税抜・税込の判定
 /* 2015/09/02 update start 会計仕入先再セット
    v_tax := fn_judge_tax( rec.ap_vendor);
     2015/09/02 update end 会計仕入先再セット*/

    v_tax := fn_judge_tax( v_ap_vendor);

    -- 勘定科目の判定
    IF rec.agc = c_agc_exp_mat THEN        -- 間接材料費
      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_exp_mat_in_dr;
        v_x107d_cr := g_x107d_exp_mat_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_exp_mat_ex_dr;
        v_x107d_cr := g_x107d_exp_mat_ex_cr;
      END IF;
    ELSIF rec.agc = c_agc_repairs THEN     -- 修繕費
      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_repairs_in_dr;
        v_x107d_cr := g_x107d_repairs_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_repairs_ex_dr;
        v_x107d_cr := g_x107d_repairs_ex_cr;
      END IF;
    ELSIF rec.agc = c_agc_supply THEN      -- 消耗品費
      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_supply_in_dr;
        v_x107d_cr := g_x107d_supply_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_supply_ex_dr;
        v_x107d_cr := g_x107d_supply_ex_cr;
      END IF;
   ELSIF rec.agc = c_agc_const THEN      -- 建設仮勘定  /* add 2016/6/20 y.k. */
      IF v_tax = c_tax_include THEN -- 税込             /* add 2016/6/20 y.k. */
        v_x107d_dr := g_x107d_const_in_dr;              /* add 2016/6/20 y.k. */
        v_x107d_cr := g_x107d_const_in_cr;              /* add 2016/6/20 y.k. */
      ELSE                          -- 税抜             /* add 2016/6/20 y.k. */
        v_x107d_dr := g_x107d_const_ex_dr;              /* add 2016/6/20 y.k. */
        v_x107d_cr := g_x107d_const_ex_cr;              /* add 2016/6/20 y.k. */
      END IF;                                           /* add 2016/6/20 y.k. */
    ELSE                                   -- 上記以外は、仮払金
      -- 仮払フラグON
      v_temp_pay_flag := TRUE;

      IF v_tax = c_tax_include THEN -- 税込
        v_x107d_dr := g_x107d_etc_in_dr;
        v_x107d_cr := g_x107d_etc_in_cr;
      ELSE                          -- 税抜
        v_x107d_dr := g_x107d_etc_ex_dr;
        v_x107d_cr := g_x107d_etc_ex_cr;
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

/* 2015/09/02 Update Start 伝票日付変換のタイミング変更
    -- 伝票日付の変換
    IF    rec.free_alpha1 IS NULL
       OR TRIM( rec.free_alpha1) = '' THEN  -- NULL or 未設定の場合
      v_closing_day := g_def_closing_day;
    ELSE
      v_closing_day := TO_NUMBER( rec.free_alpha1);
    END IF;
    -- 締め日を越えていたら翌月にする
    IF TO_NUMBER( TO_CHAR( rec.rec_date, 'DD')) > v_closing_day THEN
      -- 翌月で処理
      v_journal_date := TO_CHAR( ADD_MONTHS( TO_DATE( TO_CHAR( rec.rec_date, 'YYYYMM') || '01'), 1), 'YYYYMMDD');
    ELSE
      -- 当月で処理
      v_journal_date := TO_CHAR( rec.rec_date, 'YYYYMMDD');
    END IF;

     2015/09/02 Update End 伝票日付変換のタイミング変更 */

    -- 品名の特殊文字変換（会計連携禁止文字変換）
    v_description := RTRIM(rec.description)  || ' 備考: ' || RTRIM(rec.note) ;  /* add 2016/6/20 y.k. */
    v_description := SUBSTRB(v_description,1,64);                               /* add 2016/6/20 y.k. */

    v_description := REPLACE( v_description, '"' , ' ');
    v_description := REPLACE( v_description, '''' , ' ');
    v_description := REPLACE( v_description, '*' , ' ');
    v_description := REPLACE( v_description, chr(9) , ' ');
    v_description := REPLACE( v_description, chr(10) , ' ');
    v_description := REPLACE( v_description, chr(13) , ' ');

    ----------------
    -- 借方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := v_journal_date;                           -- 伝票日付 : 変換した伝票日付
    v_w501d.journal_note     := NVL( v_x107d_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                        -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_dr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := rec.budget_group;                         -- 会計部門コード : 予算単位
    v_w501d.detail           := NVL( v_x107d_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
 --   v_w501d.search_extend_1  := NVL( v_x107d_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_1  := rec.applove_no;                             -- 検索拡張コード１ : 決済番号    /* upd 2016/6/20 y.k. */
    v_w501d.search_extend_2  := NVL( v_x107d_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.search_extend_3  := NVL( v_x107d_dr.characters_short20, ' '); -- 検索拡張コード３ : 汎用マスタ．文字２０（検索拡張コード３）
    v_w501d.vendor           := v_ap_vendor;                            -- 取引先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.segment_code     := rec.segment_code;                         -- セグメントコード : セグメントコード
    v_w501d.payee_vendor     := NVL( v_x107d_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( v_x107d_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    IF v_temp_pay_flag = TRUE THEN                                        -- 仮払金の場合は税率区分を設定しない
      v_w501d.vat_rate_type := NVL( v_x107d_dr.characters_short16, ' ');  -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    ELSE
      v_w501d.vat_rate_type    := TO_CHAR(rec.vat_rate);                  -- 消費税率区分 : 消費税レートマスタ．税率区分
    END IF;
    v_w501d.func_currency    := v_buy_amt + v_vat_amt;                    -- 機能通貨発生金額 : 受入合計金額＋消費税額
    IF v_temp_pay_flag = TRUE THEN                                        -- 仮払金の場合は参考消費税を設定しない
      v_w501d.ref_vat_amt      := 0;                                      -- 参考消費税金額 : 0
    ELSE
      v_w501d.ref_vat_amt      := v_ref_vat_amt;                          -- 参考消費税金額 : 消費税額
    END IF;
    v_w501d.tax_type         := NVL( v_x107d_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := v_description;                            -- 文字摘要 : 品目カタログ．品目名
    v_w501d.contract_no      := NVL( v_x107d_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
    v_w501d.user_num1        := 0;                                        -- ユーザ数字１
    v_w501d.user_num2        := 0;                                        -- ユーザ数字２
    v_w501d.user_num3        := 0;                                        -- ユーザ数字３
    v_w501d.user_date        := NULL;                                     -- ユーザ日付
    v_w501d.user_time        := ' ';                                      -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース


    -- 借方を追加
    pr_add_w501d( v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( v_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( v_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( v_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( v_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := v_journal_date;                           -- 伝票日付 : 変換した伝票日付
    v_w501d.journal_note     := NVL( v_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                        -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_cr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( v_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( v_x107d_cr.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( v_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( v_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( v_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( SUBSTR(rec.order_num,  1, 10), ' '); -- 検索拡張コード２ : peve受入履歴．注文番号　１～１０
    v_w501d.search_extend_3  := NVL( SUBSTR(rec.order_num, 11, 10), ' '); -- 検索拡張コード３ : peve受入履歴．注文番号１１～２０
    v_w501d.vendor           := v_ap_vendor;                            -- 取引先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.segment_code     := NVL( v_x107d_cr.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := v_ap_vendor;                            -- 請求支払先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.vat_type         := NVL( v_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( v_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_buy_amt + v_vat_amt;                    -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( v_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( v_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( v_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
    v_w501d.currency_type    := ' ';                                      -- 取引通貨コード : ' '
    v_w501d.currency_rate    := 0;                                        -- 取引通貨レート : 0
    v_w501d.tran_currency    := 0;                                        -- 取引通貨発生金額 : 0
    v_w501d.output_flag      := '0';                                      -- ファイル出力フラグ : '0'
    v_w501d.output_date      := ' ';                                      -- ファイル出力日時 : ' '
    v_w501d.user_alpha1      := ' ';                                      -- ユーザ英字１
    v_w501d.user_alpha2      := ' ';                                      -- ユーザ英字２
    v_w501d.user_alpha3      := ' ';                                      -- ユーザ英字３
    v_w501d.user_num1        := 0;                                        -- ユーザ数字１
    v_w501d.user_num2        := 0;                                        -- ユーザ数字２
    v_w501d.user_num3        := 0;                                        -- ユーザ数字３
    v_w501d.user_date        := NULL;                                     -- ユーザ日付
    v_w501d.user_time        := ' ';                                      -- ユーザ時間
    v_w501d.lock_date        := TRUNC( SYSDATE);                          -- タイムスタンプ日付
    v_w501d.lock_time        := TO_CHAR( SYSDATE, 'HH24MISS');            -- タイムスタンプ時刻
    v_w501d.insert_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ登録日時
    v_w501d.insert_program   := c_program_name;                           -- データ登録元プログラム
    v_w501d.insert_id        := c_resource_id;                            -- データ登録元リソース
    v_w501d.update_dtm       := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'); -- データ更新日時
    v_w501d.update_program   := c_program_name;                           -- データ更新元プログラム
    v_w501d.update_id        := c_resource_id;                            -- データ更新元リソース

    -- 貸方を追加
    pr_add_w501d( v_w501d);
    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -------------------------
    -- peve受入履歴 を更新
    -------------------------
    pr_upd_c205d( rec.ccn, rec.mas_loc, rec.recv_no, v_link_datetime);

    -- 更新件数
    v_upd_count := v_upd_count + 1;

    -- 入力番号をカウントアップ
    v_input_no := v_input_no + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '経費計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := 'peve受入履歴 更新件数：' || TO_CHAR( v_upd_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '経費計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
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
  概要   : [peve受入履歴] を１レコード追加する。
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
  機能   : [会計連携仕訳情報] を追加
  概要   : [会計連携仕訳情報] を１レコード追加する。
  名前   : pr_add_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_w501d : IN  [会計連携仕訳情報] レコード
*******************************************************************************/
PROCEDURE pr_add_w501d(
    p_w501d IN c_w501d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
  v_buffer              VARCHAR2(1024); -- 作業領域
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_w501d';

  -- [会計連携仕訳情報] に１レコード追加
  INSERT INTO c_w501d
    ( create_date                         -- 作成日
    , output_type                         -- ファイル出力単位区分
    , journal_type                        -- 仕訳パターン区分
    , input_no                            -- 入力番号
    , input_sys_type                      -- 入力システム区分
    , ccn                                 -- 会社コード
    , journal_date                        -- 伝票日付
    , journal_note                        -- 伝票備考
    , line_no                             -- 行番号
    , account_type                        -- 伝票明細貸借区分
    , account_code                        -- 勘定科目コード
    , department                          -- 会計部門コード
    , detail                              -- 細目コード
    , summary_extend_1                    -- 集計拡張コード１
    , search_extend_1                     -- 検索拡張コード１
    , search_extend_2                     -- 検索拡張コード２
    , search_extend_3                     -- 検索拡張コード３
    , search_extend_4                     -- 検索拡張コード４
    , search_extend_5                     -- 検索拡張コード５
    , vendor                              -- 取引先コード
    , segment_code                        -- セグメントコード
    , payee_vendor                        -- 請求支払先コード
    , currency_type                       -- 取引通貨コード
    , currency_rate                       -- 取引通貨レート
    , vat_type                            -- 消費税区分コード
    , vat_rate_type                       -- 消費税率区分
    , func_currency                       -- 機能通貨発生金額
    , tran_currency                       -- 取引通貨発生金額
    , ref_vat_amt                         -- 参考消費税金額
    , tax_type                            -- 課税区分
    , remark                              -- 文字摘要
    , contract_no                         -- 契約番号
    , output_flag                         -- ファイル出力フラグ
    , output_date                         -- ファイル出力日時
    , user_alpha1                         -- ユーザ英字１
    , user_alpha2                         -- ユーザ英字２
    , user_alpha3                         -- ユーザ英字３
    , user_num1                           -- ユーザ数字１
    , user_num2                           -- ユーザ数字２
    , user_num3                           -- ユーザ数字３
    , user_date                           -- ユーザ日付
    , user_time                           -- ユーザ時間
    , lock_date                           -- タイムスタンプ日付
    , lock_time                           -- タイムスタンプ時刻
    , insert_dtm                          -- データ登録日時
    , insert_program                      -- データ登録元プログラム
    , insert_id                           -- データ登録元リソース
    , update_dtm                          -- データ更新日時
    , update_program                      -- データ更新元プログラム
    , update_id                           -- データ更新元リソース
    )
  VALUES
    ( p_w501d.create_date                 -- 作成日
    , p_w501d.output_type                 -- ファイル出力単位区分
    , p_w501d.journal_type                -- 仕訳パターン区分
    , p_w501d.input_no                    -- 入力番号
    , p_w501d.input_sys_type              -- 入力システム区分
    , p_w501d.ccn                         -- 会社コード
    , p_w501d.journal_date                -- 伝票日付
    , p_w501d.journal_note                -- 伝票備考
    , p_w501d.line_no                     -- 行番号
    , p_w501d.account_type                -- 伝票明細貸借区分
    , p_w501d.account_code                -- 勘定科目コード
    , p_w501d.department                  -- 会計部門コード
    , p_w501d.detail                      -- 細目コード
    , p_w501d.summary_extend_1            -- 集計拡張コード１
    , NVL(p_w501d.search_extend_1, ' ')   -- 検索拡張コード１
    , NVL(p_w501d.search_extend_2, ' ')   -- 検索拡張コード２
    , NVL(p_w501d.search_extend_3, ' ')   -- 検索拡張コード３
    , NVL(p_w501d.search_extend_4, ' ')   -- 検索拡張コード４
    , NVL(p_w501d.search_extend_5, ' ')   -- 検索拡張コード５
    , p_w501d.vendor                      -- 取引先コード
    , p_w501d.segment_code                -- セグメントコード
    , p_w501d.payee_vendor                -- 請求支払先コード
    , p_w501d.currency_type               -- 取引通貨コード
    , p_w501d.currency_rate               -- 取引通貨レート
    , p_w501d.vat_type                    -- 消費税区分コード
    , p_w501d.vat_rate_type               -- 消費税率区分
    , p_w501d.func_currency               -- 機能通貨発生金額
    , p_w501d.tran_currency               -- 取引通貨発生金額
    , p_w501d.ref_vat_amt                 -- 参考消費税金額
    , p_w501d.tax_type                    -- 課税区分
    , p_w501d.remark                      -- 文字摘要
    , p_w501d.contract_no                 -- 契約番号
    , p_w501d.output_flag                 -- ファイル出力フラグ
    , p_w501d.output_date                 -- ファイル出力日時
    , p_w501d.user_alpha1                 -- ユーザ英字１
    , p_w501d.user_alpha2                 -- ユーザ英字２
    , p_w501d.user_alpha3                 -- ユーザ英字３
    , p_w501d.user_num1                   -- ユーザ数字１
    , p_w501d.user_num2                   -- ユーザ数字２
    , p_w501d.user_num3                   -- ユーザ数字３
    , p_w501d.user_date                   -- ユーザ日付
    , p_w501d.user_time                   -- ユーザ時間
    , p_w501d.lock_date                   -- タイムスタンプ日付
    , p_w501d.lock_time                   -- タイムスタンプ時刻
    , p_w501d.insert_dtm                  -- データ登録日時
    , p_w501d.insert_program              -- データ登録元プログラム
    , p_w501d.insert_id                   -- データ登録元リソース
    , p_w501d.update_dtm                  -- データ更新日時
    , p_w501d.update_program              -- データ更新元プログラム
    , p_w501d.update_id                   -- データ更新元リソース
  );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;


EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0199, c_message_E0199);
    v_buffer := 'ファイル出力単位区分：' || p_w501d.output_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '仕訳パターン区分：' || p_w501d.journal_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '入力番号：' || p_w501d.input_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票日付：' || p_w501d.journal_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '行番号：' || TO_CHAR( p_w501d.line_no);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);
    v_buffer := '伝票明細貸借区分：' || p_w501d.account_type;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_buffer);

    RAISE;

END pr_add_w501d;

END C_F1107Q;
/
