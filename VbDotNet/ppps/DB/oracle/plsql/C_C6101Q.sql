CREATE OR REPLACE PACKAGE GLOVIA.C_C6101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : EDI納入指示情報退避バッチ
  概要   : 過去6年より前に登録されたEDI納入指示情報について、
             ・テキストファイルに退避（出力）
             ・DBから削除
  名前   : C_C6101Q
  履歴   :
    2015-09-11  FW)IWASE  新規作成  V1.001
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_c6101q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2)
    RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc     CHAR(30);

  -- EDI納入指示情報TSVファイル出力先パス
  c_output_tsv_dir CONSTANT VARCHAR2(200) := 'EDI/';

  -- EDI納入指示情報TSVファイル名称プレフィックス
  c_tsvfile_prefix CONSTANT VARCHAR2(50) := 'EDI_C_C223D';

  -- EDI納入指示情報TSVファイル拡張子
  c_tsvfile_ext CONSTANT VARCHAR2(50) := '.tsv';

  -- EDI納入指示情報保持年数
  -- c_keep_data_year CONSTANT NUMBER(2, 0) := 6;

END C_C6101Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C6101Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_C6101Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC: 全社
  c_date_dlmt               CONSTANT VARCHAR2(1) := '/';      -- 日付のデリミタ
  c_time_dlmt               CONSTANT VARCHAR2(1) := ':';      -- 時間のデリミタ
  c_datetime_dlmt           CONSTANT VARCHAR2(1) := ' ';      -- 日付と時間の間のデリミタ
  c_col_dlmt                CONSTANT VARCHAR2(1) := CHR(9);   -- 日付と時間の間のデリミタ

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] 等から受入情報を検索するカーソル
  CURSOR cu_c223d_ex(
    x_ccn            c_c223d.ccn%TYPE,
    x_keep_dtm_from  c_c223d.insert_dtm%TYPE)
  IS
    SELECT
           c223.ccn                ccn                ,  -- 会社コード
           c223.edi_delv_num       edi_delv_num       ,  -- EDI納品書番号
           c223.edi_delv_line      edi_delv_line      ,  -- EDI納品書明細番号
           c223.edi_delv_req_num   edi_delv_req_num   ,  -- EDI納入指示番号
           c223.edi_mod_info_id    edi_mod_info_id    ,  -- 変更情報提供識別
           c223.edi_delv_num_old   edi_delv_num_old   ,  -- EDI納品書番号(変更前)
           c223.edi_delv_line_old  edi_delv_line_old  ,  -- EDI納品書明細番号(変更前)
           c223.po_num             po_num             ,  -- 購買オーダ
           c223.po_line            po_line            ,  -- 購買ライン
           c223.po_del_num         po_del_num         ,  -- 納入ライン
           c223.delv_num           delv_num           ,  -- 納入便
           c223.reqd_date          reqd_date          ,  -- 納入指示日
           c223.edi_cmpny_order    edi_cmpny_order    ,  -- 発注者（企業コード）
           c223.edi_offc_order     edi_offc_order     ,  -- 発注者（工区コード）
           c223.edi_cmpny_cntrct   edi_cmpny_cntrct   ,  -- 受注者（企業コード）
           c223.edi_offc_cntrct    edi_offc_cntrct    ,  -- 受注者（工区コード）
           c223.edi_cmpny_ownr     edi_cmpny_ownr     ,  -- 発注元（企業コード）
           c223.edi_offc_ownr      edi_offc_ownr      ,  -- 発注元（工区コード）
           c223.edi_cmpny_delv     edi_cmpny_delv     ,  -- 納入先（企業コード）
           c223.edi_offc_delv      edi_offc_delv      ,  -- 納入先（工区コード）
           c223.edi_delv_loc       edi_delv_loc       ,  -- 納入場所
           c223.edi_cmpny_ship     edi_cmpny_ship     ,  -- 出荷元（企業コード）
           c223.edi_offc_ship      edi_offc_ship      ,  -- 出荷元(工区コード)
           c223.edi_ship_loc       edi_ship_loc       ,  -- 出荷場所
           c223.edi_item           edi_item           ,  -- 部品番号
           c223.edi_item_id        edi_item_id        ,  -- 部品取扱識別
           c223.print_rev          print_rev          ,  -- 印刷枝番
           c223.issue_date         issue_date         ,  -- 発行日
           c223.proc_date          proc_date          ,  -- 処理日
           c223.proc_time          proc_time          ,  -- 処理時刻
           c223.proc_id            proc_id            ,  -- 処理番号
           c223.res_code           res_code           ,  -- 処理結果
           c223.user_alpha1        user_alpha1        ,  -- ユーザ英字１
           c223.user_alpha2        user_alpha2        ,  -- ユーザ英字２
           c223.user_alpha3        user_alpha3        ,  -- ユーザ英字３
           c223.user_num1          user_num1          ,  -- ユーザ数字１
           c223.user_num2          user_num2          ,  -- ユーザ数字２
           c223.user_num3          user_num3          ,  -- ユーザ数字３
           c223.user_date          user_date          ,  -- ユーザ日付
           c223.user_time          user_time          ,  -- ユーザ時間
           c223.lock_date          lock_date          ,  -- タイムスタンプ日付
           c223.lock_time          lock_time          ,  -- タイムスタンプ時刻
           c223.insert_dtm         insert_dtm         ,  -- データ登録日時
           c223.insert_program     insert_program     ,  -- データ登録元プログラム
           c223.insert_id          insert_id          ,  -- データ登録元リソース
           c223.update_dtm         update_dtm         ,  -- データ更新日時
           c223.update_program     update_program     ,  -- データ更新元プログラム
           c223.update_id          update_id             -- データ更新元リソース
      FROM c_c223d c223
     WHERE c223.ccn = x_ccn
       AND c223.insert_dtm < x_keep_dtm_from
     ORDER BY c223.insert_dtm ASC;

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);            -- ログファイル名
  g_buffer            VARCHAR2(1024);           -- 作業領域

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（EDI納入指示情報退避）
  PROCEDURE pr_main(
    p_jobcode           IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ret_code          OUT NUMBER);

  -- EDI納入指示情報削除
  PROCEDURE pr_delete_c223d(
    p_ccn            IN  c_c223d.ccn%TYPE,
    p_keep_dtm_from  IN  c_c223d.insert_dtm%TYPE);

  -- EDI納入指示情報保持期間開始日時取得
  FUNCTION fn_get_keep_dtm_from(
    p_execute_datetime  IN  VARCHAR2)
  RETURN VARCHAR2;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_c6101q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_c6101q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_c6101q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（実行日時、会社コード）を出力
  g_buffer := '【パラメタ】実行日時[' || p_execute_datetime || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（EDI納入指示情報退避）
  pr_main(p_jobcode, p_ccn, p_execute_datetime, p_log_directory, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_c6101q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 過去6年より前に登録されたEDI納入指示情報について、
             ・テキストファイルに退避（出力）
             ・DBから削除
           をする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode           IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ret_code          OUT NUMBER)
IS
  v_file               utl_file.file_type;

  v_output_count       NUMBER(6);                -- ファイルへの出力件数
  v_save_active_proc   CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_keep_dtm_from      c_c223d.insert_dtm%TYPE;  -- EDI納入指示情報保持期間開始日時
  v_dateformat_checker DATE;
  v_file_name          VARCHAR2(1024);
  v_record             VARCHAR2(2048);

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- パラメータをチェック
  -- 会社コード
  IF p_ccn IS NULL THEN
      g_buffer := '【エラー情報】[E0210] パラメタ：会社コードが設定されていません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;
  END IF;

  -- バッチ起動年月日
  BEGIN
    v_dateformat_checker := TO_DATE(p_execute_datetime, 'YYYYMMDDHH24MISS');

    IF LENGTH(p_execute_datetime) < 14 THEN
      g_buffer := '【エラー情報】[E0210] パラメタ：バッチ起動年月日の書式が不正です。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;
    END IF;

  EXCEPTION
    WHEN OTHERS THEN
      g_buffer := '【エラー情報】[E0210] パラメタ：バッチ起動年月日の書式が不正です。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;
  END;

  -- EDI納入指示情報保持期間開始日時取得
  v_keep_dtm_from := fn_get_keep_dtm_from(p_execute_datetime);
  IF v_keep_dtm_from IS NULL THEN
      GOTO lb_error_exit;
  END IF;

  -- EDI納入指示情報TSVファイル名称生成
  v_file_name := c_tsvfile_prefix || TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF') || c_tsvfile_ext;

  -- EDI納入指示情報取得
  v_file := utl_file.fopen(p_log_directory || '/' || c_output_tsv_dir, v_file_name, 'A');
  v_output_count := 0;
  FOR rec IN cu_c223d_ex(p_ccn, v_keep_dtm_from) LOOP

    -- EDI納入指示情報ファイル出力
    v_record := rec.ccn;                                            -- 会社コード
    v_record := v_record || c_col_dlmt || rec.edi_delv_num       ;  -- EDI納品書番号
    v_record := v_record || c_col_dlmt || rec.edi_delv_line      ;  -- EDI納品書明細番号
    v_record := v_record || c_col_dlmt || rec.edi_delv_req_num   ;  -- EDI納入指示番号
    v_record := v_record || c_col_dlmt || rec.edi_mod_info_id    ;  -- 変更情報提供識別
    v_record := v_record || c_col_dlmt || rec.edi_delv_num_old   ;  -- EDI納品書番号(変更前)
    v_record := v_record || c_col_dlmt || rec.edi_delv_line_old  ;  -- EDI納品書明細番号(変更前)
    v_record := v_record || c_col_dlmt || rec.po_num             ;  -- 購買オーダ
    v_record := v_record || c_col_dlmt || rec.po_line            ;  -- 購買ライン
    v_record := v_record || c_col_dlmt || rec.po_del_num         ;  -- 納入ライン
    v_record := v_record || c_col_dlmt || rec.delv_num           ;  -- 納入便
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.reqd_date, 'YYYY/MM/DD HH24:MI:SS');  -- 納入指示日
    v_record := v_record || c_col_dlmt || rec.edi_cmpny_order    ;  -- 発注者（企業コード）
    v_record := v_record || c_col_dlmt || rec.edi_offc_order     ;  -- 発注者（工区コード）
    v_record := v_record || c_col_dlmt || rec.edi_cmpny_cntrct   ;  -- 受注者（企業コード）
    v_record := v_record || c_col_dlmt || rec.edi_offc_cntrct    ;  -- 受注者（工区コード）
    v_record := v_record || c_col_dlmt || rec.edi_cmpny_ownr     ;  -- 発注元（企業コード）
    v_record := v_record || c_col_dlmt || rec.edi_offc_ownr      ;  -- 発注元（工区コード）
    v_record := v_record || c_col_dlmt || rec.edi_cmpny_delv     ;  -- 納入先（企業コード）
    v_record := v_record || c_col_dlmt || rec.edi_offc_delv      ;  -- 納入先（工区コード）
    v_record := v_record || c_col_dlmt || rec.edi_delv_loc       ;  -- 納入場所
    v_record := v_record || c_col_dlmt || rec.edi_cmpny_ship     ;  -- 出荷元（企業コード）
    v_record := v_record || c_col_dlmt || rec.edi_offc_ship      ;  -- 出荷元(工区コード)
    v_record := v_record || c_col_dlmt || rec.edi_ship_loc       ;  -- 出荷場所
    v_record := v_record || c_col_dlmt || rec.edi_item           ;  -- 部品番号
    v_record := v_record || c_col_dlmt || rec.edi_item_id        ;  -- 部品取扱識別
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.print_rev) ;  -- 印刷枝番
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.issue_date, 'YYYY/MM/DD HH24:MI:SS');  -- 発行日
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.proc_date, 'YYYY/MM/DD HH24:MI:SS');  -- 処理日
    v_record := v_record || c_col_dlmt || rec.proc_time          ;  -- 処理時刻
    v_record := v_record || c_col_dlmt || rec.proc_id            ;  -- 処理番号
    v_record := v_record || c_col_dlmt || rec.res_code           ;  -- 処理結果
    v_record := v_record || c_col_dlmt || rec.user_alpha1        ;  -- ユーザ英字１
    v_record := v_record || c_col_dlmt || rec.user_alpha2        ;  -- ユーザ英字２
    v_record := v_record || c_col_dlmt || rec.user_alpha3        ;  -- ユーザ英字３
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.user_num1) ;  -- ユーザ数字１
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.user_num2) ;  -- ユーザ数字２
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.user_num3) ;  -- ユーザ数字３
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.user_date, 'YYYY/MM/DD HH24:MI:SS');  -- ユーザ日付
    v_record := v_record || c_col_dlmt || rec.user_time          ;  -- ユーザ時間
    v_record := v_record || c_col_dlmt || TO_CHAR(rec.lock_date, 'YYYY/MM/DD HH24:MI:SS');  -- タイムスタンプ日付
    v_record := v_record || c_col_dlmt || rec.lock_time          ;  -- タイムスタンプ時刻
    v_record := v_record || c_col_dlmt || rec.insert_dtm         ;  -- データ登録日時
    v_record := v_record || c_col_dlmt || rec.insert_program     ;  -- データ登録元プログラム
    v_record := v_record || c_col_dlmt || rec.insert_id          ;  -- データ登録元リソース
    v_record := v_record || c_col_dlmt || rec.update_dtm         ;  -- データ更新日時
    v_record := v_record || c_col_dlmt || rec.update_program     ;  -- データ更新元プログラム
    v_record := v_record || c_col_dlmt || rec.update_id          ;  -- データ更新元リソース

    UTL_FILE.PUTF(v_file, '%s\n', v_record);

    v_output_count := v_output_count + 1;

  END LOOP;

  UTL_FILE.FCLOSE(v_file);

  -- EDI納入指示情報削除
  pr_delete_c223d(p_ccn, v_keep_dtm_from);

  COMMIT;

  -- 処理件数（ファイルへの出力件数）ログを出力
  g_buffer := '【ファイルへの出力件数】[EDI納入指示情報TSVファイル] ' || TO_CHAR(v_output_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

<<lb_error_exit>>
  ROLLBACK;

  --!★異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : EDI納入指示情報削除
  概要   : 保持期間より前のEDI納入指示情報を削除する
  名前   : pr_delete_c223d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_keep_dtm_from  : IN  EDI納入指示情報保持期間開始日時
*******************************************************************************/
PROCEDURE pr_delete_c223d(
  p_ccn            IN  c_c223d.ccn%TYPE,
  p_keep_dtm_from  IN  c_c223d.insert_dtm%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_c223d';

  -- 処理対象年月の [受入実績集計] を削除
  DELETE
    FROM c_c223d c223
   WHERE c223.ccn        = p_ccn
     AND c223.insert_dtm < p_keep_dtm_from;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_c223d;


/*******************************************************************************
  タイプ : ファンクション
  機能   : EDI納入指示情報保持期間開始日時取得
  概要   : 実行日時 (YYYYMMDDHH24MISS)を基に、EDI納入指示情報保持期間開始日時を取得する。
  名前   : fn_get_keep_dtm_from
  戻り値 : 
--------------------------------------------------------------------------------
  パラメタ一覧
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
--------------------------------------------------------------------------------
  返値
    NUMBER : EDI納入指示情報保持期間開始日時
*******************************************************************************/
FUNCTION fn_get_keep_dtm_from(
  p_execute_datetime  IN  VARCHAR2)
RETURN VARCHAR2
IS
  v_result    VARCHAR2(20);
  v_wk_date   DATE;
  v_keep_year c_x107d.numerical1%TYPE;

BEGIN

  v_result := NULL;

  -- EDI納入指示データ保管年数取得
  BEGIN
    SELECT x107.numerical1
      INTO v_keep_year
      FROM c_x107d x107
     WHERE x107.ccn       = 'PEVE'
       AND x107.mas_loc   = 'ALL'
       AND x107.code_key1 = 'EDI_KEEP_DELV_YEAR'
       AND x107.code_key2 = '01';

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      g_buffer := '【エラー情報】[E0211] 汎用マスタにEDI納入指示データ保管年数(EDI_KEEP_DELV_YEAR)が登録されていません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      RETURN v_result;
  END;

  -- EDI納入指示情報保持期間開始日時生成
  v_wk_date := ADD_MONTHS(TRUNC(TO_DATE(
    p_execute_datetime, 'YYYYMMDDHH24MISS'), 'Y'), -(v_keep_year * 12));

  v_result := TO_CHAR(v_wk_date, 'YYYY')
    || c_date_dlmt
    || TO_CHAR(v_wk_date, 'MM')
    || c_date_dlmt
    || TO_CHAR(v_wk_date, 'DD')
    || c_datetime_dlmt
    || TO_CHAR(v_wk_date, 'HH24')
    || c_time_dlmt
    || TO_CHAR(v_wk_date, 'MI')
    || c_time_dlmt
    || TO_CHAR(v_wk_date, 'SS');

  RETURN v_result;
END;

END C_C6101Q;
/
