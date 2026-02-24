CREATE OR REPLACE PACKAGE GLOVIA.C_F1101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 仕入計上仕訳バッチ
  概要   : 仕入計上仕訳情報を作成する
  名前   : C_F1101Q
  履歴   : 
    2014-02-06  FW)AKISADA  新規作成  V1.000
    2014-04-17  FW)AKISADA  修正      V1.001
           OM_F11-001対応 会計仕入先がない場合、仕入先を設定するように修正
    2015-04-23  FW)MAEDA    変更      V1.002
           二次ステップ・一次改修対応
    2015-08-10  FW)kawasaki 修正      V1.003 ファクタリング会社対応
         (ファクタリング会社以外の仕入先のみ対象とする)
         仕入先コード取得に、有効日付考慮を加味する。(W102→W103に取得元変更)
*******************************************************************************/

  -- 仕入計上仕訳処理
  FUNCTION fn_f1101q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1101Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1101Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1101Q';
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
  c_x107d_code_key1         CONSTANT VARCHAR2(18) := 'ACCOUNT_IF_PATTERN';
                                                             -- 汎用マスタ検索キー１
  c_x107d_code_key2_dr      CONSTANT VARCHAR2(3) := '001';   -- 汎用マスタ検索キー２（借方）
  c_x107d_code_key2_cr      CONSTANT VARCHAR2(3) := '002';   -- 汎用マスタ検索キー２（貸方）


  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] から仕入計上仕訳を検索カーソル
  CURSOR cur_tp_purchase(
      x_ccn         VARCHAR2
    , x_year_month  VARCHAR2
    )
  IS
    SELECT zrec.ccn             -- 会社コード
         , zrec.rec_ym          -- 年月
         , zrec.vendor          -- 仕入先
         , CASE NVL(w103.ap_vendor, ' ')
             WHEN ' ' THEN zrec.vendor
                      ELSE w103.ap_vendor
           END               AS ap_vendor
                                -- 会計取引先コード
         , zrec.vat_rate        -- 消費税率
         , SUM(zrec.buy_amt) AS sum_amt  -- 合計金額
         , ROUND( SUM(zrec.buy_amt) * zrec.vat_rate / 100.0, 0 ) AS sum_vat
         , zrec.terms_code     -- 支払条件
      FROM ( SELECT z205.ccn               AS ccn                      -- 会社コード
                  , TO_CHAR( z205.rec_date, 'YYYYMM' )
                                           AS rec_ym                   -- 年月
                  , z205.vendor            AS vendor                   -- 仕入先
                  , z205.buy_amt
                      * ( CASE z205.in_out_code
                          WHEN  4 THEN -1
                          WHEN 12 THEN -1
                          WHEN 22 THEN -1
                                  ELSE  1
                    END )                  AS buy_amt      -- 受入金額
                  , z205.vat_rate          AS vat_rate     -- 消費税率
                  , z205.terms_code        AS terms_code   -- 支払条件
               FROM ( SELECT c205.ccn               AS ccn               -- 会社コード
                           , c205.rec_date          AS rec_date          -- 受入日
                           , c205.vendor            AS vendor            -- 仕入先
                           , c205.in_out_code       AS in_out_code       -- 入出庫コード
                           , c205.buy_amt           AS buy_amt           -- 受入金額
                           , NVL(rate.amt1, 0)      AS vat_rate          -- 消費税率
                           , aploc.terms_code       AS terms_code        -- 支払条件
                           , rate.vat_eff_beg_date  AS vat_eff_beg_date1 -- 有効日
                           , MAX( rate.vat_eff_beg_date)
                               OVER (PARTITION BY c205.ccn, c205.rec_date
                                         ORDER BY rate.vat_eff_beg_date desc)
                                                    AS max_date          -- 有効の最大日
                        FROM c_c205d                   c205              -- <peve受入実績>
                             INNER JOIN mas_loc        mloc              -- <マスタロケーション>
                                     ON c205.ccn       = mloc.ccn
                                    AND c205.mas_loc   = mloc.mas_loc
                                    AND SUBSTR( mloc.user_alpha1, 1, 1) = ' ' -- ユーザ領域１ = １バイト目が' '(直材)
                             INNER JOIN ap_loc         aploc             -- <支払先ロケーション>
                                     ON c205.ccn       = aploc.ap_ccn
                                    AND c205.vendor    = aploc.vendor
                                    AND c205.pur_loc   = aploc.ven_ap_loc 
                             INNER JOIN itccnadd       itad              -- <品目マスタ追加情報>
                                     ON c205.ccn       = itad.ccn
                                    AND c205.item      = itad.item
                                    AND c205.revision  = itad.revision
                                    AND itad.cust_supplied <> 'Y'        -- 顧客支給品フラグ <> 'Y' (顧客支給品でない)
                             LEFT OUTER JOIN vat_rate  rate              -- <消費税レートマスタ>
                                     ON c205.ccn       = rate.ccn
                                    AND rate.vat       = 'JVAT'
                                    AND rate.vat_eff_beg_date <= c205.rec_date  -- 適用開始≦受入日
                       WHERE c205.ccn               =  x_ccn
                         AND aploc.terms_code      !=  'FAC'
                         AND ( ( c205.reason IN ('A101','C101','A208','F001','F002') ) or ( c205.reason like 'A3%' ) )
                         AND TRUNC( c205.rec_date ) >= TO_DATE( x_year_month || '01', 'YYYYMMDD' )
                         AND TRUNC( c205.rec_date ) <= LAST_DAY( TO_DATE( x_year_month || '01', 'YYYYMMDD' ) )
                    ) z205
              WHERE z205.vat_eff_beg_date1 = z205.max_date
           ) zrec
           LEFT OUTER JOIN c_w103d        w103                           -- <仕入先変換マスタ(日付付き)>
                   ON SUBSTR( zrec.vendor, 1, 5) = w103.vendor
                  AND (       w103.effect_from_date <=  TO_CHAR(LAST_DAY( TO_DATE( x_year_month || '01', 'YYYYMMDD' ) ),'YYYYMMDD')
                        AND   w103.effect_to_date   >=  TO_CHAR(LAST_DAY( TO_DATE( x_year_month || '01', 'YYYYMMDD' ) ),'YYYYMMDD')
                              -- 仕入計上日が、仕入先の有効日の範囲内
                      )
     GROUP BY
           zrec.ccn
         , zrec.rec_ym
         , zrec.vendor
         , CASE NVL(w103.ap_vendor, ' ')
             WHEN ' ' THEN zrec.vendor
                      ELSE w103.ap_vendor
           END
         , zrec.vat_rate
         , terms_code
     ORDER BY
           ccn
         , rec_ym
         , terms_code
         , ap_vendor
         , vat_rate
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_x107d_dr        c_x107d%ROWTYPE;              -- 汎用マスタ（借方）
  g_x107d_cr        c_x107d%ROWTYPE;              -- 汎用マスタ（貸方）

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

  -- [仕入計上仕訳情報]を検索して、[会計連携仕訳情報]に追加
  PROCEDURE pr_regist_tp_purchase(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕入計上仕訳処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1101q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1101q_main(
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
  g_active_proc := 'fn_f1101q_main';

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

END fn_f1101q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して仕入計上仕訳を作成する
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

  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名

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

  -- [仕入計上仕訳情報]を検索して、[会計連携仕訳情報]に追加
  pr_regist_tp_purchase( p_ccn, v_year_month);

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


  -- 汎用マスタを検索（借方）
  v_code_key2 := c_x107d_code_key2_dr;
  SELECT * INTO g_x107d_dr
    FROM c_x107d 
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
     AND code_key2 = v_code_key2
  ;

  -- 汎用マスタを検索（貸方）
  v_code_key2 := c_x107d_code_key2_cr;
  SELECT * INTO g_x107d_cr
    FROM c_x107d 
   WHERE ccn       = p_ccn
     AND mas_loc   = c_mas_loc_all
     AND code_key1 = c_x107d_code_key1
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
    g_buffer := 'コードキー１：' || c_x107d_code_key1;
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
   WHERE output_type    = g_x107d_dr.characters_short1 -- ファイル出力単位区分
     AND journal_type   = g_x107d_dr.characters_short2 -- 仕訳パターン区分
     AND ccn            = g_x107d_dr.characters_short4 -- 会社コード（２桁）
     AND SUBSTR( journal_date, 1, 6) = p_year_month    -- 伝票日付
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
    g_buffer := 'ファイル出力単位区分：' || g_x107d_dr.characters_short1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕訳パターン区分：'     || g_x107d_dr.characters_short2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：'           || g_x107d_dr.characters_short4;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '伝票日付（年月）：'     || p_year_month;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_w501d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕入計上仕訳を作成
  概要   : 対象の会社コード、年月で仕入先計上仕訳を作成する
  名前   : pr_regist_tp_purchase
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
*******************************************************************************/
PROCEDURE pr_regist_tp_purchase(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_w501d               c_w501d%ROWTYPE;          -- 会計連携仕訳情報
  v_input_no            NUMBER(8) := 1;           -- 入力番号(連番)
  v_account_type_dr     CHAR(1);                  -- 貸借区分（借方）
  v_account_type_cr     CHAR(1);                  -- 貸借区分（貸方）
  v_sum_amt             NUMBER(18,3);             -- 金額
  v_vat_amt             NUMBER(18,3);             -- 消費税
  v_ref_vat_amt         NUMBER(18,3);             -- 参考消費税
  v_sel_count           NUMBER(10) := 0;          -- 検索件数
  v_ins_count           NUMBER(10) := 0;          -- 追加件数
  v_cr_date             DATE;                     -- 作成日
  v_save_remark         CHAR(64);                 -- 文字摘要ワーク
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_tp_purchase';

  -- 作成日
  v_cr_date := sysdate;

  -- 仕入計上仕訳を検索する
  FOR rec IN cur_tp_purchase (
      p_ccn
    , p_year_month
    )
  LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    -- 貸借判定
    IF rec.sum_amt >= 0 THEN
        v_account_type_dr := c_debit;        -- 借方(通常仕訳)
        v_account_type_cr := c_credit;       -- 貸方(通常仕訳)
        v_sum_amt := ROUND( rec.sum_amt);
                                             -- 合計金額
        -- 参考消費税
        v_ref_vat_amt := rec.sum_vat;
    ELSE
        v_account_type_dr := c_credit;       -- 借方に貸方(逆仕訳)
        v_account_type_cr := c_debit;        -- 貸方に借方(逆仕訳)
        v_sum_amt := ROUND( rec.sum_amt) * -1;
                                             -- 合計金額
        -- 参考消費税
        v_ref_vat_amt := rec.sum_vat;
    END IF;
    -- 消費税
    v_vat_amt := v_ref_vat_amt;

    -- 文字摘要
    v_save_remark := g_x107d_dr.characters_long2 || ' 支払条件=' || rec.terms_code;


    ----------------
    -- 借方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( g_x107d_dr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_dr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_dr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_dr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.rec_ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_dr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                        -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_dr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_dr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( g_x107d_dr.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( g_x107d_dr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( g_x107d_dr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_dr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_dr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := NVL( g_x107d_dr.characters_short12, ' '); -- 取引先コード : 汎用マスタ．文字１２（仕入先コード）
    v_w501d.segment_code     := NVL( g_x107d_dr.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := NVL( g_x107d_dr.characters_short14, ' '); -- 請求支払先コード : 汎用マスタ．文字１４（支払先コード）
    v_w501d.vat_type         := NVL( g_x107d_dr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := TO_CHAR(rec.vat_rate);                    -- 消費税率区分 : 消費税レートマスタ．税率区分
    v_w501d.func_currency    := v_sum_amt + v_vat_amt;                    -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt      := v_ref_vat_amt;                            -- 参考消費税金額 : 消費税額
    v_w501d.tax_type         := NVL( g_x107d_dr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := v_save_remark;                            -- 文字摘要 : 汎用マスタ．長文字２（文字摘要)＋TERMS_CODE
    v_w501d.contract_no      := NVL( g_x107d_dr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    ----------------
    -- 貸方の編集
    ----------------
    v_w501d.create_date      := v_cr_date;                                -- 作成日
    v_w501d.output_type      := NVL( g_x107d_cr.characters_short1, ' ');  -- ファイル出力単位区分 : 固定値
    v_w501d.journal_type     := NVL( g_x107d_cr.characters_short2, ' ');  -- 仕訳パターン区分 : 固定値
    v_w501d.input_no         := TO_CHAR(v_input_no, 'FM00000000');        -- 入力番号 : 連番
    v_w501d.input_sys_type   := NVL( g_x107d_cr.characters_short3, ' ');  -- 入力システム区分 : 汎用マスタ．文字３（入力システム区分）
    v_w501d.ccn              := NVL( g_x107d_cr.characters_short4, ' ');  -- 会社コード : 汎用マスタ．文字４（会社コード）
    v_w501d.journal_date     := TO_CHAR( LAST_DAY( TO_DATE( rec.rec_ym || '01', 'YYYYMMDD') ), 'YYYYMMDD');
                                                                          -- 伝票日付 : 処理対象月の末日
    v_w501d.journal_note     := NVL( g_x107d_cr.characters_long1, ' ');   -- 伝票備考 : 汎用マスタ．長文字１
    v_w501d.line_no          := 1;                                        -- 行番号 : 固定値
    v_w501d.account_type     := v_account_type_cr;                        -- 伝票明細貸借区分 : 0(＋金額) or 1(－金額)
    v_w501d.account_code     := NVL( g_x107d_cr.characters_short7, ' ');  -- 勘定科目コード : 汎用マスタ．文字７（勘定科目コード）
    v_w501d.department       := NVL( g_x107d_cr.characters_short8, ' ');  -- 会計部門コード : 汎用マスタ．文字８（会計部門コード）
    v_w501d.detail           := NVL( g_x107d_cr.characters_short19, ' '); -- 細目コード : 汎用マスタ．文字１９（細目コード）
    v_w501d.summary_extend_1 := NVL( g_x107d_cr.characters_short9, ' ');  -- 集計拡張コード１ : 汎用マスタ．文字９（集計拡張コード１）
    v_w501d.search_extend_1  := NVL( g_x107d_cr.characters_short10, ' '); -- 検索拡張コード１ : 汎用マスタ．文字１０（検索拡張コード１）
    v_w501d.search_extend_2  := NVL( g_x107d_cr.characters_short11, ' '); -- 検索拡張コード２ : 汎用マスタ．文字１１（検索拡張コード２）
    v_w501d.vendor           := rec.ap_vendor;                            -- 取引先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.segment_code     := NVL( g_x107d_cr.characters_short13, ' '); -- セグメントコード : 汎用マスタ．文字１３（セグメントコード）
    v_w501d.payee_vendor     := rec.ap_vendor;                            -- 請求支払先コード : 仕入先変換マスタ．会計取引先コード（８桁）
    v_w501d.vat_type         := NVL( g_x107d_cr.characters_short15, ' '); -- 消費税区分コード : 汎用マスタ．文字１５（消費税区分）
    v_w501d.vat_rate_type    := NVL( g_x107d_cr.characters_short16, ' '); -- 消費税率区分 : 汎用マスタ．文字１６（消費税率区分）
    v_w501d.func_currency    := v_sum_amt + v_vat_amt;                    -- 機能通貨発生金額 : 受入合計金額＋消費税額
    v_w501d.ref_vat_amt      := 0;                                        -- 参考消費税金額 : 0固定
    v_w501d.tax_type         := NVL( g_x107d_cr.characters_short17, ' '); -- 課税区分 : 汎用マスタ．文字１７（課税区分）
    v_w501d.remark           := NVL( g_x107d_cr.characters_long2, ' ');   -- 文字摘要 : 汎用マスタ．長文字２（文字摘要）
    v_w501d.contract_no      := NVL( g_x107d_cr.characters_short18, ' '); -- 契約番号 : 汎用マスタ．文字１８（契約番号）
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
    c_f1199q.pr_add_w501d( c_program_name, v_w501d);

    -- 追加件数
    v_ins_count := v_ins_count + 1;

    -- 入力番号をカウントアップ
    v_input_no := v_input_no + 1;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '仕入計上仕訳 検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '会計連携情報 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    g_buffer := '仕入計上仕訳 エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_tp_purchase;


END C_F1101Q;
/
