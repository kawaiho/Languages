CREATE OR REPLACE PACKAGE GLOVIA.C_F1122Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : [共通処理]仕訳ファイル出力バッチ
  概要   : 仕訳ファイル出力、会計連携仕訳情報テーブル更新
  名前   : C_F1122Q
  履歴   :
    2014-02-20  FW)ASANO  新規作成  V1.000
    2014-03-03  FW)AKISADA 変更     V1.001
           クライアント側でSPOOLしてファイルを作成する仕様に変更されたため
           DBMS_OUTPUTで、SQLPlusのプロンプトに出力できるように修正
    2014-05-14  FW)AKISADA  修正      V1.003
           ME-004対応     検索拡張コード３～５の編集を追加
    2015-05-02  FW)AKISADA  修正      V1.004
           二次ステップ・一次改修対応
*******************************************************************************/

  -- 仕訳ファイル出力処理
  FUNCTION fn_f1122q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_file_outtype      IN  VARCHAR2
    , p_out_flag          IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1122Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1122Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1122Q';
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

  -- 区分明細マスタ取得
  c_messageid_E0227         CONSTANT VARCHAR2(5) := 'E0227';
  c_message_E0227           CONSTANT VARCHAR2(100) := '区分明細マスタ[C_A120D]が登録されていません。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

  c_out_flag_prom           CONSTANT VARCHAR2(1) := '0';      -- プロンプト出力
  c_out_flag_file           CONSTANT VARCHAR2(1) := '1';      -- ORACLEファイル出力
  c_out_flag_dual           CONSTANT VARCHAR2(1) := '2';      -- 両方出力

  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';   -- マスタロケーション＝'ALL'
  c_x107d_code_key1         CONSTANT VARCHAR2(24) := 'ACCOUNT_APPROVE_PATTERN';

  c_approved                CONSTANT VARCHAR2(1) := '0';      -- 承認区分=承認済み

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- [会計連携仕訳情報テーブル] を検索するカーソル
  CURSOR cur_w501d(
    x_file_outtype  VARCHAR2
  )
  IS
    SELECT *
      FROM c_w501d
        WHERE output_type  =  x_file_outtype                 -- ファイル出力単位区分
          AND output_flag  =  '0'                            -- ファイル出力フラグ
      ORDER BY journal_type,input_no,account_type,line_no    -- 並び順
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_a120d_dir       c_a120d%ROWTYPE;          -- 区分明細マスタ（出力ディレクトリ名）
  g_a120d_file      c_a120d%ROWTYPE;          -- 区分明細マスタ（出力ファイル名）

  g_x107d           c_x107d%ROWTYPE;          -- 汎用マスタ

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn           IN  VARCHAR2
    , p_file_outtype  IN  VARCHAR2
    , p_out_flag      IN  VARCHAR2
    ) RETURN NUMBER;

  -- [区分明細マスタ]から出力ディレクトリ名と出力ファイル名を取得
  PROCEDURE pr_get_a120d(
      p_ccn           IN  VARCHAR2
    , p_file_outtype  IN  VARCHAR2
    );

  -- [会計連携仕訳情報テーブル]から[仕訳ファイル]を出力
  PROCEDURE pr_journal_make(
      p_file_outtype  IN  VARCHAR2
    , p_out_flag      IN  VARCHAR2
    );

  -- [会計連携仕訳情報テーブル]を更新
  PROCEDURE pr_upd_w501d(
      p_file_outtype  IN  VARCHAR2
    );

  -- 汎用マスタ取得
  PROCEDURE pr_get_x107d(
      p_ccn          IN  VARCHAR2
    , p_file_outtype IN  VARCHAR2
    );


/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕訳ファイル出力処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1122q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_file_outtype     : IN  ファイル出力単位区分
    p_out_flag         : IN  ファイル出力先(0:プロンプト/1:ファイル/2:両方)
*******************************************************************************/
FUNCTION fn_f1122q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_file_outtype      IN  VARCHAR2
  , p_out_flag          IN  VARCHAR2
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1122q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || '],'
              || 'ファイル出力単位区分[' || p_file_outtype || ']'
              || 'ファイル出力先[' || p_out_flag || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn , p_file_outtype , p_out_flag );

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

END fn_f1122q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して仕訳ファイルを出力し、会計連携仕訳情報を更新する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_file_outtype     : IN  ファイル出力単位区分
    p_out_flag         : IN  ファイル出力先
*******************************************************************************/
FUNCTION fn_main(
    p_ccn           IN  VARCHAR2
  , p_file_outtype  IN  VARCHAR2
  , p_out_flag      IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- [区分明細マスタ]から出力ディレクトリ名と出力ファイル名を取得
  IF p_out_flag <> c_out_flag_prom THEN
    pr_get_a120d(p_ccn, p_file_outtype);
  END IF;

  -- 汎用マスタを取得する
  pr_get_x107d( p_ccn, p_file_outtype);

  -- [会計連携仕訳情報テーブル]から[仕訳ファイル]を出力
  pr_journal_make(p_file_outtype, p_out_flag);

  -- [会計連携仕訳情報テーブル]を更新
  pr_upd_w501d(p_file_outtype);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 出力先名取得処理
  概要   : 区分明細マスタを検索してディレクトリ名とファイル名を取得する
  名前   : pr_get_a120d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_file_outtype     : IN  ファイル出力単位区分
*******************************************************************************/
PROCEDURE pr_get_a120d(
    p_ccn           IN  VARCHAR2
  , p_file_outtype  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_div1           VARCHAR2(8) := 'W02001';  -- 区分明細マスタ検索キー
  v_code_div2           VARCHAR2(8) := 'W02002';  -- 区分明細マスタ検索キー
  v_code_div_dtl        VARCHAR2(8) := '001';     -- 区分明細マスタ検索キー
  v_code_key1           VARCHAR2(8);
  v_code_key2           VARCHAR2(8);
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_a120d';


  -- 区分明細マスタを検索（出力先ディレクトリ名）
  v_code_key1 := v_code_div1;
  v_code_key2 := v_code_div_dtl;

  SELECT * INTO g_a120d_dir
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_code_key1
     AND div_dtl_no = v_code_key2
  ;

  -- 区分明細マスタを検索（出力先ファイル名）
  v_code_key1 := v_code_div2;
  v_code_key2 := p_file_outtype;

  SELECT * INTO g_a120d_file
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_code_key1
     AND div_dtl_no = v_code_key2
  ;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 区分明細マスタ検索エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0227, c_message_E0227);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分コード：' || v_code_key1;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分明細コード：' || v_code_key2;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_get_a120d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕訳ファイル作成処理
  概要   : [会計連携仕訳情報テーブル]から[仕訳ファイル]を出力
  名前   : pr_journal_make
--------------------------------------------------------------------------------
  パラメタ一覧
    p_file_outtype     : IN  ファイル出力単位区分
    p_out_flag         : IN  ファイル出力先
*******************************************************************************/
PROCEDURE pr_journal_make(
    p_file_outtype  IN  VARCHAR2
  , p_out_flag      IN  VARCHAR2
  )
IS
  v_filedir           VARCHAR2(256) := NULL;    -- 出力先ディレクトリ名
  v_filename          VARCHAR2(256) := NULL;    -- 出力ファイル名
  v_file              utl_file.file_type;
  v_open_flag         BOOLEAN := FALSE;
  v_buffer            VARCHAR2(4000);
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_out_count         NUMBER(10) := 0;          -- 出力件数
  x_file_outtype      VARCHAR2(4);
  cnt                 NUMBER(10) := 0;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_journal_make';

  x_file_outtype := p_file_outtype;

  SELECT COUNT(*) INTO cnt
  FROM c_w501d
    WHERE output_type  =  x_file_outtype        -- ファイル出力単位区分
      AND output_flag  =  '0';                  -- ファイル出力フラグ

  IF cnt > 0 THEN

    IF p_out_flag <> c_out_flag_prom THEN

      v_filedir := g_a120d_dir.free_alpha9;      -- 区分明細マスタより設定
      v_filename := g_a120d_file.free_alpha9;    -- 区分明細マスタより設定

      -- ファイルを上書きモードで開く
      v_file := UTL_FILE.FOPEN( v_filedir, v_filename, 'W', 4000 );
      v_open_flag := TRUE;
    END IF;

    -- [会計連携仕訳情報テーブル]から[仕訳ファイル]を出力
    FOR rec IN cur_w501d(
      x_file_outtype
    )
    LOOP

        v_buffer :=
          LPAD(rec.input_no,8,'0') ||   -- 入力番号
          RPAD(rec.input_sys_type,3) || -- 入力システム区分
          RPAD(rec.ccn,12) ||          -- 会社コード
          '9999999     ' ||            -- 起票社員コード
          '02D00       ' ||            -- 起票部門コード
          '9999999     '               -- 承認社員コード
        ;

      IF SUBSTR( g_x107d.CHARACTERS_SHORT1, 1, 1) = c_approved THEN -- 承認区分
        v_buffer := v_buffer ||
          RPAD(rec.journal_date,8) ||                -- 承認日付
          SUBSTR( g_x107d.CHARACTERS_SHORT1, 1, 1)   -- 承認区分
        ;
      ELSE
        v_buffer := v_buffer ||
          RPAD(' ',8) ||                             -- 承認日付
          SUBSTR( g_x107d.CHARACTERS_SHORT1, 1, 1)   -- 承認区分
        ;
      END IF;

        v_buffer := v_buffer ||
          '00' ||                      -- 仕訳種別区分
          RPAD(rec.journal_date,8) ||  -- 伝票日付
          RPAD(' ',8) ||               -- 伝票番号
          '0' ||                       -- 伝票操作禁止区分
          '0' ||                       -- 仕訳基準種別区分
          RPAD(' ',40) ||              -- システムリザーブ
          RPAD(' ',12) ||              -- 修正事由コード
          RPAD(' ',131) ||             -- システムリザーブ
          RPAD(' ',8) ||               -- 伝票ユーザ開放日付1
          RPAD(' ',24) ||              -- 伝票ユーザ開放コード1
          RPAD(' ',16) ||              -- 伝票ユーザ開放コード2
          RPAD(' ',12) ||              -- システムリザーブ
          RPAD(rec.journal_note,192) || -- 伝票備考
          RPAD(' ',192) ||             -- 承認備考
          RPAD(' ',192) ||             -- 伝票ユーザ開放域
          RPAD(' ',60) ||              -- 伝票ユーザ開放域2
          LPAD(rec.line_no,9,'0') ||   -- 行番号
          RPAD(rec.account_type,1) ||  -- 伝票明細貸借区分
          RPAD(rec.account_code,12) || -- 勘定科目コード
          RPAD(rec.department,12) ||   -- 会計部門コード
          RPAD(' ',4) ||               -- 細目識別区分
          RPAD(rec.detail,12) ||       -- 細目コード
          RPAD(' ',4) ||               -- 内訳識別区分
          RPAD(' ',12) ||              -- 内訳コード
          RPAD(' ',4) ||               -- 集計拡張コード1識別区分
          RPAD(rec.summary_extend_1,12) || -- 集計拡張コード1
          RPAD(' ',4) ||               -- 集計拡張コード2識別区分
          RPAD(' ',12) ||              -- 集計拡張コード2
          RPAD(' ',4) ||               -- 集計拡張コード3識別区分
          RPAD(' ',12) ||              -- 集計拡張コード3
          RPAD(' ',4) ||               -- 集計拡張コード4識別区分
          RPAD(' ',12) ||              -- 集計拡張コード4
          RPAD(' ',4) ||               -- 集計拡張コード5識別区分
          RPAD(' ',12) ||              -- 集計拡張コード5
          RPAD(' ',4) ||               -- 検索拡張コード1識別区分
          RPAD(NVL(rec.search_extend_1, ' '),12) ||  -- 検索拡張コード1
          RPAD(' ',4) ||               -- 検索拡張コード2識別区分
          RPAD(NVL(rec.search_extend_2, ' '),12) ||  -- 検索拡張コード2
          RPAD(' ',4) ||               -- 検索拡張コード3識別区分
          RPAD(NVL(rec.search_extend_3, ' '),12) ||  -- 検索拡張コード3
          RPAD(' ',4) ||               -- 検索拡張コード4識別区分
          RPAD(NVL(rec.search_extend_4, ' '),12) ||  -- 検索拡張コード4
          RPAD(' ',4) ||               -- 検索拡張コード5識別区分
          RPAD(NVL(rec.search_extend_5, ' '),12) ||  -- 検索拡張コード5
          RPAD(rec.vendor,12) ||       -- 取引先コード
          RPAD(rec.segment_code,12) || -- セグメントコード
          RPAD(' ',12) ||              -- 負担元コストセンタコード
          RPAD(rec.payee_vendor,12) || -- 請求支払先コード
          RPAD(' ',12) ||              -- 事業セグメントコード
          RPAD(' ',12) ||              -- 地域セグメントコード
          RPAD(' ',12) ||              -- 顧客セグメントコード
          RPAD(' ',12) ||              -- ユーザ開放セグメントコード1
          RPAD(' ',12) ||              -- ユーザ開放セグメントコード2
          RPAD(' ',12) ||              -- システムリザーブ
          RPAD(rec.currency_type,4) || -- 取引通貨コード
          ' ' ||                       -- 取引通貨為替レート識別区分
          TO_CHAR(rec.currency_rate, 'FM000000.000000') || -- 取引通貨レート
          ' ' ||                       -- 表示通貨為替レート識別区分1
          RPAD(' ',13) ||              -- 表示通貨レート1
          ' ' ||                       -- 表示通貨為替レート識別区分2
          RPAD(' ',13) ||              -- 表示通貨レート2
          ' ' ||                       -- 表示通貨為替レート識別区分3
          RPAD(' ',13) ||              -- 表示通貨レート3
          RPAD(' ',12) ||              -- 資金コード
          RPAD(rec.vat_type,4) ||      -- 消費税区分コード
          RPAD(' ',4) ||               -- システムリザーブ
          RPAD(rec.vat_rate_type,6) || -- 消費税率区分
          TO_CHAR(rec.func_currency, 'FMS000000000000000.000') || -- 機能通貨発生金額
          TO_CHAR(rec.tran_currency, 'FMS000000000000000.000') || -- 取引通貨発生金額
          TO_CHAR(rec.ref_vat_amt,   'FMS000000000000000.000') || -- 参考消費税金額
          '+000000000000000.000' ||    -- ユーザ開放数値1
          RPAD(rec.tax_type,1) ||      -- 課税区分
          RPAD(' ',36) ||              -- 履歴物件コード
          RPAD(' ',234) ||             -- システムリザーブ
          '+000000000000000.000' ||    -- 数量
          RPAD(' ',12) ||              -- 単位コード
          '+000000000000000.000' ||    -- 数量(副)
          RPAD(' ',12) ||              -- 単位コード(副)
          '+000000000000000.000' ||    -- 機能通貨単価
          '+000000000000000.000' ||    -- 取引通貨単価
          '+000000000000000.000' ||    -- 拡張数値1
          '+000000000000000.000' ||    -- 拡張数値2
          '+000000000000000.000' ||    -- 拡張数値3
          RPAD(' ',8) ||               -- ユーザ開放日付1
          RPAD(' ',12) ||              -- ユーザ開放コード1
          RPAD(' ',12) ||              -- ユーザ開放コード2
          RPAD(' ',4) ||               -- ユーザ開放コード3
          RPAD(' ',24) ||              -- ユーザ開放コード4
          RPAD(' ',24) ||              -- ユーザ開放コード5
          RPAD(' ',24) ||              -- ユーザ開放コード6
          RPAD(' ',24) ||              -- ユーザ開放コード7
          RPAD(' ',72) ||              -- ユーザ開放域1
          RPAD(' ',24) ||              -- システムリザーブ
          RPAD(' ',72) ||              -- システムリザーブ
          RPAD(' ',36) ||              -- ユーザ開放域2
          RPAD(' ',36) ||              -- ユーザ開放域3
          RPAD(' ',8) ||               -- ユーザ開放コード8
          RPAD(' ',24) ||              -- ユーザ開放域5
          RPAD(' ',36) ||              -- ユーザ開放域6
          RPAD(' ',60) ||              -- ユーザ開放域7
          RPAD(' ',72) ||              -- ユーザ開放域8
          RPAD(' ',2) ||               -- システムリザーブ
          RPAD(' ',8) ||               -- ユーザ開放日付2
          RPAD(rec.remark,192) ||      -- 文字摘要／手形備考
          RPAD(' ',192) ||             -- 明細ユーザ開放域
          RPAD(' ',384) ||             -- 明細ユーザ開放域2
          RPAD(' ',12) ||              -- 個別消込キー
          RPAD(' ',12) ||              -- 回収支払部門コード
          RPAD(rec.contract_no,12) ||  -- 契約番号
          RPAD(' ',12) ||              -- インボイス番号
          RPAD(' ',8) ||               -- 回収支払予定日付
          RPAD(' ',8) ||               -- 請求支払締め日付
          RPAD(' ',1) ||               -- 更新サブシステム区分
          RPAD(' ',36) ||              -- 物件管理番号
          RPAD(' ',36) ||              -- 手形番号
          RPAD(' ',1) ||               -- 手形種類区分
          RPAD(' ',1) ||               -- 手形区分
          RPAD(' ',2) ||               -- 推移区分
          RPAD(' ',8) ||               -- 手形期日/期日現金決済日
          RPAD(' ',1) ||               -- システムリザーブ
          RPAD(' ',8) ||               -- 取組日付/支払通知日付
          RPAD(' ',8) ||               -- 現金化予定日付
          RPAD(' ',4) ||               -- 手形サイト
          RPAD(' ',4) ||               -- システムリザーブ
          RPAD(' ',15) ||              -- システムリザーブ
          RPAD(' ',192) ||             -- 振出人名称/自社銀行口座名義人/相手銀行口座名義人
          RPAD(' ',12) ||              -- 支払場所銀行コード/相手銀行コード
          RPAD(' ',96) ||              -- 支払場所
          RPAD(' ',12) ||              -- 手形取組銀行コード/自社銀行コード
          RPAD(' ',13) ||              -- 手形割引手数料
          RPAD(' ',1) ||               -- 電信文書振込区分
          RPAD(' ',1) ||               -- 手数料負担区分
          RPAD(' ',1) ||               -- FB振込処理区分
          RPAD(' ',1) ||               -- 自社銀行口座種別
          RPAD(' ',12) ||              -- 自社銀行口座番号
          RPAD(' ',1) ||               -- 相手銀行口座種別
          RPAD(' ',12) ||              -- 相手銀行口座番号
          RPAD(' ',22) ||              -- システムリザーブ
          RPAD(' ',11);                -- システムリザーブ

      -- ファイル出力
      IF p_out_flag <> c_out_flag_prom THEN
        UTL_FILE.PUTF( v_file,  v_buffer || '\n');
      END IF;
      -- プロンプト出力
      IF p_out_flag <> c_out_flag_file THEN
        DBMS_OUTPUT.PUT_LINE( v_buffer);
      END IF;

      v_out_count := v_out_count + 1;

    END LOOP;

    -- ファイルを閉じる
    IF p_out_flag <> c_out_flag_prom THEN
      UTL_FILE.FCLOSE( v_file );
      v_open_flag := FALSE;
    END IF;

  END IF;

  -- 処理結果ログ出力
  g_buffer := '仕訳ファイル 出力件数：' || TO_CHAR( v_out_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- ファイルを閉じる
    IF v_open_flag = TRUE THEN
      UTL_FILE.FCLOSE( v_file );
    END IF;

    RAISE;

END pr_journal_make;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 会計連携仕訳情報更新処理
  概要   : [会計連携仕訳情報テーブル]を更新
  名前   : pr_upd_w501d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_file_outtype     : IN  ファイル出力単位区分
*******************************************************************************/
PROCEDURE pr_upd_w501d(
    p_file_outtype  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
  v_timestamp           VARCHAR2(19);                 -- 更新日時
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_upd_w501d';

  -- 更新日時を取得
  v_timestamp := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');

  -- 会計連携仕訳情報テーブルを更新する
  UPDATE c_w501d
    SET
        output_flag = '1'                           -- ファイル出力フラグ
      , output_date = v_timestamp                   -- ファイル出力日時
      , lock_date = TRUNC( SYSDATE )                -- タイムスタンプ日付
      , lock_time = TO_CHAR( SYSDATE, 'HH24MISS' )  -- タイムスタンプ時刻
      , update_dtm = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , update_program = 'C_F1122Q'                 -- データ更新元プログラム
      , update_id = 'BAT'                           -- データ更新元リソース
    WHERE output_type  =  p_file_outtype            -- ファイル出力単位区分
      AND output_flag  =  '0'                       -- ファイル出力フラグ
  ;

  -- 処理結果ログ出力
  g_buffer := '会計連携仕訳情報テーブル 更新件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 仕訳ファイル出力エラー
  g_buffer := '仕訳ファイル出力エラー';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_upd_w501d;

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
    p_ccn          IN  VARCHAR2
  , p_file_outtype IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_key2           VARCHAR2(4) := '';        -- 汎用マスタ検索キー２
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_x107d';


  -- 汎用マスタを検索
  v_code_key2 := p_file_outtype;
  SELECT * INTO g_x107d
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

END C_F1122Q;
/
