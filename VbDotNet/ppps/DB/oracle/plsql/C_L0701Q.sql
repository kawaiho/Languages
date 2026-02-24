CREATE OR REPLACE PACKAGE GLOVIA.C_L0701Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 投資予算日次バッチ
  概要   : オープン中の事業計画の配下にある稟議決裁情報について、PO情報、受入
           情報等々を集計し、稟議決裁ヘッダ情報、明細情報を作成する。
  名前   : C_L0701Q
  履歴   :
    2016-04-06  FW)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 投資予算日次バッチ：外部呼出し口
  FUNCTION fn_l0701q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2)
    RETURN NUMBER;

END C_L0701Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_L0701Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_L0701Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';   -- ログファイルサフィックス
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_null_num         CONSTANT NUMBER := 0;             -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_glovia_no               CONSTANT VARCHAR2(1) := ' ';      -- NO（Glovia.com仕様）
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC：全社
  c_bcr_type_std            CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_prv            CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：前回
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理
  c_pdf_ext                 CONSTANT VARCHAR2(4) := '.pdf';   -- PDFファイルサフィックス
  c_comp_flag_open          CONSTANT VARCHAR2(1) := 'O';      -- 完了フラグ：オープン
  c_order_type_xfr          CONSTANT VARCHAR2(1) := '1';      -- 伝票種別：振替 (transfer)
  c_order_type_migdata      CONSTANT VARCHAR2(1) := '2';      -- 伝票種別：移行データ (migrate-data)
  c_order_type_purdin       CONSTANT VARCHAR2(1) := '3';      -- 伝票種別：購入実績入力 (purchase-direct-in)
  c_order_type_invbud       CONSTANT VARCHAR2(1) := '4';      -- 伝票種別：投資予算 (investment-budget)
  c_order_type_tegaki       CONSTANT VARCHAR2(1) := '5';      -- 伝票種別：手書伝票 (TEGAKI)
  c_rec_stat_open           CONSTANT VARCHAR2(1) := '0';      -- 受入状態：未受入
  c_rec_stat_comp           CONSTANT VARCHAR2(1) := '1';      -- 受入状態：受入済
  c_rec_stat_part           CONSTANT VARCHAR2(1) := '2';      -- 受入状態：分割受入
  c_rec_stat_else           CONSTANT VARCHAR2(1) := '9';      -- 受入状態：その他（不明）
  c_rec_stat_none           CONSTANT VARCHAR2(1) := '-';      -- 受入状態：指定なし
  c_checked_flag_none       CONSTANT VARCHAR2(1) := '-';      -- 検収状態：指定なし
  c_checked_kbn_comp        CONSTANT VARCHAR2(1) := '1';      -- 検収区分：完納
  c_reason_receipt          CONSTANT VARCHAR2(4) := 'C101';   -- 理由コード：受入
  c_rec_amt_over            CONSTANT VARCHAR2(4) := 'OVER';   -- 受入＞発注の差分金額
  c_bat_type_next           CONSTANT VARCHAR2(1) := 'N';      -- バッチ種別：次期準備
  c_data_type_order         CONSTANT VARCHAR2(1) := '1';      -- データタイプ：発注
  c_data_type_check         CONSTANT VARCHAR2(1) := '2';      -- データタイプ：検収
  c_data_type_both          CONSTANT VARCHAR2(1) := '3';      -- データタイプ：発注・検収

  -- グローバル型定義
  TYPE tab_yyyymm IS TABLE OF CHAR(6) INDEX BY BINARY_INTEGER;  -- YYYYMM（年月）

  -- 環境変数定義（準定数－一旦値を設定したら変更しない）
  g_log_file_name         VARCHAR2(256);              -- ログファイル名
  g_ccn                   VARCHAR2(6);                -- CCN
  g_target_start_ym       CHAR(6);                    -- 処理対象年度開始月
  g_target_curr_ym        tab_yyyymm;                 -- 処理対象年月配列（当年）
  g_target_next_ym        tab_yyyymm;                 -- 処理対象年月配列（翌年）
  g_target_nex2_ym        tab_yyyymm;                 -- 処理対象年月配列（翌々年）
  g_previous_start_ym     CHAR(6);                    -- 前年度開始月

  -- グローバル変数定義
  g_add_l303d_count       NUMBER(6);                  -- [投資予算処理対象キーワーク]追加件数
  g_correct_c218d_count   NUMBER(6);                  -- [発注依頼データ変換]補正件数
  g_correct_c221d_count   NUMBER(6);                  -- [発注依頼データ変換_投資予算]補正件数
  g_add_l301d_count       NUMBER(6);                  -- [投資予算受入実績集計ワーク]追加件数
  g_update_l301d_count    NUMBER(6);                  -- [投資予算受入実績集計ワーク]更新件数
  g_update_l206d_count    NUMBER(6);                  -- [稟議決裁明細情報]更新件数
  g_update_l205d_count    NUMBER(6);                  -- [稟議決裁ヘッダ情報]更新件数
  g_update_l203d_count    NUMBER(6);                  -- [事業計画実績明細情報]更新件数
  g_update_l204d_count    NUMBER(6);                  -- [事業計画発注実績情報]更新件数
  g_update_l207d_count    NUMBER(6);                  -- [事業計画検収実績情報]更新件数
  g_add_l302d_count       NUMBER(6);                  -- [投資予算発注情報ワーク]追加件数
  g_delete_l212d_count    NUMBER(6);                  -- [検収実績]削除件数
  g_add_l212d_count       NUMBER(6);                  -- [検収実績]追加件数
  g_buffer                VARCHAR2(1024);             -- 作業領域
  g_active_proc           CHAR(30);                   -- 実行中プロシジャ名
  g_active_info           VARCHAR2(256);              -- 処理中情報

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（稟議決裁ヘッダ情報、明細情報を作成）
  PROCEDURE pr_main(
    p_ccn       IN  VARCHAR2,
    p_ret_code  OUT NUMBER);

  -- 処理対象年月文字列を生成、設定
  PROCEDURE pr_make_target_ym;

  -- [投資予算受入実績集計ワーク],[投資予算発注情報ワーク]をクリア
  PROCEDURE pr_truncate_work;

  -- オープン中の稟議決裁キーを[投資予算処理対象キーワーク]に追加
  PROCEDURE pr_add_l303d;

  -- [発注依頼データ変換]のオーダ数量、オーダ金額、要求日を補正
  PROCEDURE pr_correct_c218d;

  -- [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正（部門検収）
  PROCEDURE pr_correct_c221d_bumon;

  -- [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正（ヤード検収）
  PROCEDURE pr_correct_c221d_yard;

  -- 発注依頼データ変換I/Fの発注残情報を[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_po_c218d;

  -- 発注依頼データ変換_投資予算I/Fの発注残情報を[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_po_c221d;

  -- 検収実績情報を[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_c221d;

  -- 受入実績情報を[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_c205d;

  -- 振替実績情報を[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_c206d;

  -- 移行データを[投資予算受入実績集計ワーク]に追加
  PROCEDURE pr_add_l301d_from_l212d;

  -- 投資予算受入実績集計ワークの事業計画番号を更新
  PROCEDURE pr_update_l301d_for_planno;

  -- [稟議決裁明細情報]に決裁金額を設定
  PROCEDURE pr_update_l206d;

  -- [稟議決裁ヘッダ情報]に合計決裁金額を設定
  PROCEDURE pr_update_l205d;

  -- [事業計画実績明細情報]に未使用金額を加算
  --PROCEDURE pr_update_l203d_by_open_amt;

  -- [事業計画実績明細情報]に決裁金額を設定
  PROCEDURE pr_update_l203d;

  -- [事業計画発注実績情報]に発注金額を設定
  PROCEDURE pr_update_l204d;

  -- [事業計画検収実績情報]に検収金額を設定
  PROCEDURE pr_update_l207d;

  -- [事業計画実績明細情報]に総合計を設定
  PROCEDURE pr_update_l203d_for_sum;

  -- [事業計画発注実績情報]に総合計を設定
  PROCEDURE pr_update_l204d_for_sum;

  -- [事業計画検収実績情報]に総合計を設定
  PROCEDURE pr_update_l207d_for_sum;

  -- 投資予算の発注情報を[投資予算発注情報ワーク]に追加
  PROCEDURE pr_add_l302d_from_c221d;

  -- 購入実績入力情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE pr_add_l302d_from_c205d;

  -- 振替実績情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE pr_add_l302d_from_c206d;

  -- 移行データの検収実績情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE pr_add_l302d_from_l212d;

  -- 手書伝票の発注情報を[投資予算発注情報ワーク]に追加
  PROCEDURE pr_add_l302d_from_c218d;

  -- [検収実績]の移行データ以外を削除
  PROCEDURE pr_delete_l212d_x_migdata;

  -- [投資予算発注情報ワーク]の購入実績、振替実績、手書伝票を[検収実績]に追加
  PROCEDURE pr_add_l212d_from_l302d;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 投資予算日次バッチ：外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_l0701q_main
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
FUNCTION fn_l0701q_main(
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
  g_active_proc := 'fn_l0701q_main';
  g_active_info := NULL;

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（稟議決裁ヘッダ情報、明細情報を作成）
  pr_main(p_ccn, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
      IF g_active_info IS NOT NULL THEN
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_active_info);
      END IF;
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_l0701q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 稟議決裁ヘッダ情報、明細情報を作成する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_ret_code : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_ccn       IN  VARCHAR2,
  p_ret_code  OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  ------------
  -- 前処理 --
  ------------

  -- 環境変数設定
  g_ccn := p_ccn;

  -- 処理対象年月文字列を生成、設定
  pr_make_target_ym;

  -- 件数を初期設定
  g_add_l303d_count := 0;
  g_correct_c218d_count := 0;
  g_correct_c221d_count := 0;
  g_add_l301d_count := 0;
  g_update_l301d_count := 0;
  g_update_l206d_count := 0;
  g_update_l205d_count := 0;
  g_update_l203d_count := 0;
  g_update_l204d_count := 0;
  g_update_l207d_count := 0;
  g_add_l302d_count := 0;
  g_delete_l212d_count := 0;
  g_add_l212d_count := 0;

  -----------------
  -- 3. 削除処理 --
  -----------------

  -- [投資予算受入実績集計ワーク],[投資予算発注情報ワーク],[投資予算処理対象キーワーク]をクリア
  pr_truncate_work;

  ---------------------------------------------------------
  -- 4. 対象データの抽出および稟議明細実績データ登録処理 --
  ---------------------------------------------------------

  -- オープン中の稟議決裁キーを[投資予算処理対象キーワーク]に追加
  pr_add_l303d;

  -- [発注依頼データ変換]のオーダ数量、オーダ金額、要求日を補正
  pr_correct_c218d;

  -- [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正（部門検収）
  pr_correct_c221d_bumon;

  -- [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正（ヤード検収）
  pr_correct_c221d_yard;

  -- 発注依頼データ変換I/Fの発注残情報を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_po_c218d;

  -- 発注依頼データ変換_投資予算I/Fの発注残情報を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_po_c221d;

  -- 検収実績情報を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_c221d;

  -- 受入実績情報を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_c205d;

  -- 振替実績情報（振替実績対象データ）を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_c206d;

  -- 移行データ（検収実績）を[投資予算受入実績集計ワーク]に追加
  pr_add_l301d_from_l212d;

  -- 投資予算受入実績集計ワークの事業計画番号を更新
  pr_update_l301d_for_planno;

  -- [稟議決裁明細情報]に決裁金額を設定
  pr_update_l206d;

  -------------------------------------------------
  -- 5. 稟議ヘッダ処理および事業計画実績登録処理 --
  -------------------------------------------------

  -- [稟議決裁ヘッダ情報]に合計決裁金額を設定
  pr_update_l205d;

  -- [事業計画実績明細情報]に決裁金額を設定
  pr_update_l203d;

  -- [事業計画発注実績情報]に発注金額を設定
  pr_update_l204d;

  -- [事業計画検収実績情報]に検収金額を設定
  pr_update_l207d;

  -- [事業計画実績明細情報]に未使用金額を加算
  --pr_update_l203d_by_open_amt;

  -- [事業計画実績明細情報]に総合計を設定
  pr_update_l203d_for_sum;

  -- [事業計画発注実績情報]に総合計を設定
  pr_update_l204d_for_sum;

  -- [事業計画検収実績情報]に総合計を設定
  pr_update_l207d_for_sum;

  ---------------------------------------
  -- 6. 投資予算発注情報ワーク登録処理 --
  ---------------------------------------

  -- 投資予算の発注情報を[投資予算発注情報ワーク]に追加
  pr_add_l302d_from_c221d;

  -- 購入実績入力情報を発注情報として[投資予算発注情報ワーク]に追加
  pr_add_l302d_from_c205d;

  -- 振替実績情報を発注情報として[投資予算発注情報ワーク]に追加
  pr_add_l302d_from_c206d;

  -- 移行データの検収実績情報を発注情報として[投資予算発注情報ワーク]に追加
  pr_add_l302d_from_l212d;

  -- 手書伝票の発注情報を[投資予算発注情報ワーク]に追加
  pr_add_l302d_from_c218d;

  -------------------------
  -- 7. 検収実績登録処理 --
  -------------------------

  -- [検収実績]の移行データ以外を削除
  pr_delete_l212d_x_migdata;

  -- [投資予算発注情報ワーク]の購入実績、振替実績、手書伝票を[検収実績]に追加
  pr_add_l212d_from_l302d;

  ------------
  -- 後処理 --
  ------------

  COMMIT;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【[投資予算処理対象キーワーク]追加件数】' || TO_CHAR(g_add_l303d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[発注依頼データ変換IF]補正件数】' || TO_CHAR(g_correct_c218d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[発注依頼データ変換_投資予算IF]補正件数】' || TO_CHAR(g_correct_c221d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[投資予算受入実績集計ワーク]追加件数】' || TO_CHAR(g_add_l301d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[投資予算受入実績集計ワーク]更新件数】' || TO_CHAR(g_update_l301d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[稟議決裁明細情報]更新件数】' || TO_CHAR(g_update_l206d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[稟議決裁ヘッダ情報]更新件数】' || TO_CHAR(g_update_l205d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[事業計画実績明細情報]更新件数】' || TO_CHAR(g_update_l203d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[事業計画発注実績情報]更新件数】' || TO_CHAR(g_update_l204d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[事業計画検収実績情報]更新件数】' || TO_CHAR(g_update_l207d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[投資予算発注情報ワーク]追加件数】' || TO_CHAR(g_add_l302d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【[検収実績]洗替え件数】-' || TO_CHAR(g_delete_l212d_count) || '/+' || TO_CHAR(g_add_l212d_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 処理対象年月文字列を生成、設定
  概要   : 処理対象年月文字列配列（当年から3年分）を生成し、設定する。また、
           処理対象開始月、前年度開始月を取得し、設定する。
  名前   : pr_make_target_ym
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_make_target_ym IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_target_curr_year  CHAR(4);                  -- 作業用処理対象年（当年）
  v_target_next_year  CHAR(4);                  -- 作業用処理対象年（翌年）
  v_target_nex2_year  CHAR(4);                  -- 作業用処理対象年（翌々年）
  v_target_nex3_year  CHAR(4);                  -- 作業用処理対象年（翌々々年）

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_make_target_ym';

  -- 処理対象年度開始月を取得、設定
--2017/05/12 Mod ST ito 処理対象年度開始月の判定誤りの修正
--  SELECT SUBSTR(CURRENT_VALUE, 1, 4) || '04' INTO g_target_start_ym FROM C_L211D WHERE CCN = g_ccn AND BAT_TYPE = c_bat_type_next;
  SELECT CURRENT_VALUE INTO g_target_start_ym FROM C_L211D WHERE CCN = g_ccn AND BAT_TYPE = c_bat_type_next;

  IF SUBSTR(g_target_start_ym, 5, 6) IN ('01', '02', '03') THEN
    g_target_start_ym := TO_CHAR(TO_NUMBER(SUBSTR(g_target_start_ym, 1, 4)) - 1, 'FM0000') || '04';
  ElSE
    g_target_start_ym := SUBSTR(g_target_start_ym, 1, 4) || '04';
  END IF;
--2017/05/12 Mod ED ito 処理対象年度開始月の判定誤りの修正

  v_target_curr_year := SUBSTR(g_target_start_ym, 1, 4);
  v_target_next_year := TO_CHAR(TO_NUMBER(v_target_curr_year) + 1, 'FM0000');
  v_target_nex2_year := TO_CHAR(TO_NUMBER(v_target_curr_year) + 2, 'FM0000');
  v_target_nex3_year := TO_CHAR(TO_NUMBER(v_target_curr_year) + 3, 'FM0000');

  -- 処理対象年度の4月から翌々々年の3月までの文字列を生成
  FOR i IN 4..(12 + 3) LOOP

    IF i <= 12 THEN
      -- 4月～12月の場合

      g_target_curr_ym(i) := v_target_curr_year || TO_CHAR(i, 'FM00');
      g_target_next_ym(i) := v_target_next_year || TO_CHAR(i, 'FM00');
      g_target_nex2_ym(i) := v_target_nex2_year || TO_CHAR(i, 'FM00');

    ELSE
    -- 翌年1月～3月の場合

      g_target_curr_ym(i) := v_target_next_year || TO_CHAR(i - 12, 'FM00');
      g_target_next_ym(i) := v_target_nex2_year || TO_CHAR(i - 12, 'FM00');
      g_target_nex2_ym(i) := v_target_nex3_year || TO_CHAR(i - 12, 'FM00');

    END IF;

  END LOOP;

  -- 前年度開始月を取得、設定
  g_previous_start_ym := TO_CHAR(ADD_MONTHS(TO_DATE(g_target_start_ym, 'YYYYMM'), -12), 'YYYYMM');

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_make_target_ym;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [投資予算受入実績集計ワーク],[投資予算発注情報ワーク]をクリア
  概要   : [投資予算受入実績集計ワーク],[投資予算発注情報ワーク]をTRUNCATE
           TABLEでレコード全消去する。
  名前   : pr_truncate_work
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_truncate_work IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_truncate_work';

  -- [投資予算受入実績集計ワーク]をクリア
  EXECUTE IMMEDIATE 'TRUNCATE TABLE c_l301d';

  -- [投資予算処理対象キーワーク]をクリア
  EXECUTE IMMEDIATE 'TRUNCATE TABLE c_l303d';

  -- [投資予算発注情報ワーク]をクリア
  -- □トランザクションテーブル的なものなので、異常終了時ROLLBACKできるように。
  DELETE
    FROM c_l302d l302
   WHERE l302.ccn = g_ccn;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_truncate_work;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : オープン中の稟議決裁キーを[投資予算処理対象キーワーク]に追加
  概要   : [事業計画ヘッダ情報],[稟議決裁ヘッダ情報]から処理対象のキーデータを
           抽出し、[投資予算処理対象キーワーク]に追加する。
  名前   : pr_add_l303d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l303d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l303d';

  -- [事業計画ヘッダ情報],[稟議決裁ヘッダ情報]から処理対象データを抽出し、
  -- [投資予算処理対象キーワーク]に追加
  INSERT
    INTO c_l303d (
         ccn,
         business_plan_no,
         approval_no,
         user_alpha1,
         user_alpha2,
         user_alpha3,
         user_num1,
         user_num2,
         user_num3,
         user_date,
         user_time,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  SELECT g_ccn,
         l201.business_plan_no,
         l205.approval_no,
         c_glovia_null_string AS user_alpha1,
         c_glovia_null_string AS user_alpha2,
         c_glovia_null_string AS user_alpha3,
         c_glovia_null_num AS user_num1,
         c_glovia_null_num AS user_num2,
         c_glovia_null_num AS user_num3,
         NULL AS user_date,
         c_glovia_null_string AS user_time,
         TRUNC(SYSDATE) AS lock_date,
         TO_CHAR(SYSDATE, 'HH24MISS') AS lock_time,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS insert_dtm,
         c_program_name AS insert_program,
         c_opr_bat AS insert_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') AS update_dtm,
         c_program_name AS update_program,
         c_opr_bat AS update_id
    FROM c_l201d l201
   INNER JOIN c_l205d l205
      ON l205.ccn = l201.ccn
     AND l205.business_plan_no = l201.business_plan_no
   WHERE l201.ccn = g_ccn
     AND l201.comp_flag = c_comp_flag_open;

  g_add_l303d_count := g_add_l303d_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_l303d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [発注依頼データ変換]のオーダ数量、オーダ金額、要求日を補正
  概要   : オープン中の事業計画の配下にある[発注依頼データ変換]から、オーダ数量、
           納期（要求日）が[PO明細]と差異があるものについて、オーダ数量、
           オーダ金額、納期を補正する（[PO明細]の値を正として設定する）。
  名前   : pr_correct_c218d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_correct_c218d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換],[PO明細]から処理対象データを抽出
  CURSOR cur_c218d IS
    SELECT c218.order_rqt_id,
           c218.branch_no,
           CASE WHEN po.closed_date IS NULL
             THEN
               po.qty_ord
             ELSE
               po.qty_rec
           END AS qty_ord,
           c218.unit_price,
           po.reqd_date
      FROM c_c218d c218
     INNER JOIN po
             ON po.pur_ccn = c218.ccn
            AND po.po_num = c218.order_no
            AND ( po.qty_ord != c218.qty_ord
              OR  ( po.closed_date IS NOT NULL
                AND po.qty_ord != po.qty_rec )     -- 数量変更
              OR  po.reqd_date != c218.reqd_date ) -- 納期変更
     WHERE c218.ccn = g_ccn
       AND SUBSTR(c218.approval_no, 1, 7) IN (
             SELECT l303.approval_no
               FROM c_l303d l303 );

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_correct_c218d';

  -- [発注依頼データ変換],[PO明細]から処理対象データを抽出
  FOR rec IN cur_c218d LOOP

    g_active_info := '[c_c218d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no;

    -- [発注依頼データ変換]の数量、金額、納入予定日を補正
    UPDATE c_c218d c218
       SET qty_ord        = rec.qty_ord,
           ord_amt        = CEIL(rec.qty_ord * rec.unit_price),
           reqd_date      = rec.reqd_date,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = c_program_name,
           update_id      = c_opr_bat
     WHERE c218.ccn = g_ccn
       AND c218.order_rqt_id = rec.order_rqt_id
       AND c218.branch_no = rec.branch_no;

    g_correct_c218d_count := g_correct_c218d_count + 1;

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_correct_c218d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正
  概要   : オープン中の事業計画の[PO明細]から、[発注依頼データ変換_投資予算]の
           数量、納入予定日、クローズ日付、受入数量と差異があるものについて、
           補正する（POの値を設定する）。
  名前   : pr_correct_c221d_bumon
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_correct_c221d_bumon IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換_投資予算],[PO明細]から処理対象データを抽出
  CURSOR cur_c221d IS
    SELECT c221.order_rqt_id,          -- 発注依頼ID
           c221.branch_no,             -- 枝番
           po.unit_price AS unit_price,-- 単価
           po.qty_ord AS qty_ord,      -- オーダ数量
           po.reqd_date,               -- 納期
           po.closed_date,             -- クローズ日付
           CASE WHEN po.qty_ord = 1 AND po.um = '式'
           THEN
               1 -- １式
           ELSE
               2 -- １式以外
           END AS order_type
      FROM c_c221d c221
     INNER JOIN po
             ON po.pur_ccn = c221.ccn
            AND po.po_num  = c221.order_no
            AND (
                   po.qty_ord     != c221.qty_ord
                OR NVL(po.closed_date, sysdate) != NVL(c221.closed_date, sysdate)
                OR NVL(po.reqd_date, sysdate)   != NVL(c221.delv_date, sysdate)
                )
     WHERE c221.ccn = g_ccn
       AND c221.vch_basis_flag = c_glovia_yes   -- 部門検収
       AND c221.approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 );

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_correct_c221d_bumon';

  -- [発注依頼データ変換_投資予算],[PO明細]から処理対象データを抽出
  FOR rec IN cur_c221d LOOP

    g_active_info := '[c_c221d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no;

    -- [発注依頼データ変換_投資予算]の数量、金額、納入予定日、クローズ日などを補正
    UPDATE c_c221d c221
       SET qty_ord            = rec.qty_ord,                        -- オーダ数量
           ord_amt            = CEIL(rec.qty_ord * rec.unit_price), -- 金額
           delv_date          = rec.reqd_date,                      -- 納入予定日
           checked_flag       = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     CASE WHEN c221.checked_amt = 0
                                     THEN c_rec_stat_open     -- 0:未検収
                                     ELSE c_rec_stat_part     -- 2:分納(一部検収済)
                                     END
                                 ELSE
                                     CASE WHEN rec.qty_ord = 0
                                     THEN c_rec_stat_open     -- 0:未検収
                                     ELSE c_rec_stat_comp     -- 1:完納(検収済)
                                     END
                                 END
                                ),                              -- 検収状態
           qty_no_checked     = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     CASE WHEN rec.order_type = 1
                                     THEN
                                         1
                                     ELSE
                                         rec.qty_ord - c221.qty_checked
                                     END
                                 ELSE
                                     0
                                 END
                                ),                              -- 未検収数量
           no_checked_amt     = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     CEIL(rec.qty_ord * rec.unit_price) - c221.checked_amt
                                 ELSE
                                     CASE WHEN rec.order_type = 1
                                     THEN
                                         0
                                     ELSE
                                         CASE WHEN c221.qty_ord = c221.qty_checked
                                         THEN
                                             CEIL(rec.qty_ord * rec.unit_price) - c221.checked_amt
                                         ELSE
                                             0
                                         END
                                     END
                                 END
                                ),                              -- 未検収金額
           closed_date        = rec.closed_date,                -- クローズ日付
           lock_date          = TRUNC(SYSDATE),
           lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program     = c_program_name,
           update_id          = c_opr_bat
     WHERE c221.ccn = g_ccn
       AND c221.order_rqt_id = rec.order_rqt_id
       AND c221.branch_no = rec.branch_no;

    g_correct_c221d_count := g_correct_c221d_count + 1;

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_correct_c221d_bumon;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [発注依頼データ変換_投資予算]のオーダ数量、オーダ金額、納入予定日、等々を補正
  概要   : オープン中の事業計画の[PO明細]から、[発注依頼データ変換_投資予算]の
           数量、納入予定日、クローズ日付、受入数量と差異があるものについて、
           補正する（POの値を設定する）。
  名前   : pr_correct_c221d_yard
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_correct_c221d_yard IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換_投資予算],[PO明細]から処理対象データを抽出
  CURSOR cur_c221d IS
    SELECT c221.order_rqt_id,          -- 発注依頼ID
           c221.branch_no,             -- 枝番
           po.unit_price,              -- 単価
           po.qty_ord,                 -- オーダ数量
           po.reqd_date,               -- 納期
           po.closed_date,             -- クローズ日付
           po.qty_rec,                 -- 受入数
           po.rec_amt,                 -- 受入金額
           c205.buy_unit_price,        -- 購買単価
           c205.rec_date               -- 受入日
      FROM c_c221d c221
     INNER JOIN po
             ON po.pur_ccn = c221.ccn
            AND po.po_num  = c221.order_no
            AND (
                   po.qty_ord     != c221.qty_ord
                OR NVL(po.closed_date, sysdate) != NVL(c221.closed_date, sysdate)
                OR NVL(po.reqd_date, sysdate)   != NVL(c221.delv_date, sysdate)
                OR po.qty_rec != c221.qty_checked -- ヤード受入あり
                )
     LEFT OUTER JOIN (
                  SELECT c205a.ccn,
                         c205a.mas_loc,
                         c205a.order_num,
                         MAX(c205a.rec_date) AS rec_date,
                         MAX(c205a.buy_unit_price) AS buy_unit_price
                    FROM c_c205d c205a
                   WHERE reason = c_reason_receipt
                   GROUP BY c205a.ccn,
                            c205a.mas_loc,
                            c205a.order_num
                ) c205
             ON c205.ccn = c221.ccn
            AND c205.mas_loc = c221.mas_loc
            AND c205.order_num = c221.order_no
     WHERE c221.ccn = g_ccn
       AND c221.vch_basis_flag = c_glovia_null_string   -- ヤード検収
       AND c221.approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 );

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_correct_c221d_yard';

  -- [発注依頼データ変換_投資予算],[PO明細]から処理対象データを抽出
  FOR rec IN cur_c221d LOOP

    g_active_info := '[c_c221d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no;

    -- [発注依頼データ変換_投資予算]の数量、金額、納入予定日、クローズ日などを補正
    UPDATE c_c221d c221
       SET qty_ord            = rec.qty_ord,                        -- オーダ数量
           ord_amt            = CEIL(rec.qty_ord * rec.unit_price), -- 金額
           delv_date          = rec.reqd_date,                      -- 納入予定日
           checked_flag       = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     CASE WHEN rec.rec_amt = 0
                                     THEN c_rec_stat_open       -- 0:未検収
                                     ELSE c_rec_stat_part       -- 2:分納(一部検収済)
                                     END
                                 ELSE
                                     CASE WHEN rec.qty_ord = 0
                                     THEN c_rec_stat_open       -- 0:未検収
                                     ELSE c_rec_stat_comp       -- 1:完納(検収済)
                                     END
                                 END
                                ),                              -- 検収状態
           qty_checked        = rec.qty_rec,                    -- 検収数量
           checked_amt        = rec.rec_amt,                    -- 検収金額
           checked_unit_price = rec.buy_unit_price,             -- 検収単価
           qty_no_checked     = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     rec.qty_ord - rec.qty_rec
                                 ELSE
                                     0
                                 END
                                ),                              -- 未検収数量
           no_checked_amt     = (
                                 CASE WHEN rec.closed_date IS NULL
                                 THEN
                                     CEIL(rec.qty_ord * rec.unit_price) - rec.rec_amt
                                 ELSE
                                     CASE WHEN rec.qty_ord = rec.qty_rec
                                     THEN
                                         CEIL(rec.qty_ord * rec.unit_price) - rec.rec_amt
                                     ELSE
                                         0
                                     END
                                 END
                                ),                              -- 未検収金額
           closed_date        = rec.closed_date,                -- クローズ日付
           notify_flag        = (
                                 CASE WHEN rec.qty_rec != c221.qty_checked
                                 THEN
                                     c_glovia_yes
                                 ELSE
                                     c_glovia_null_string
                                 END
                                ),                              -- 検収通知フラグ
           lock_date          = TRUNC(SYSDATE),
           lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program     = c_program_name,
           update_id          = c_opr_bat
     WHERE c221.ccn = g_ccn
       AND c221.order_rqt_id = rec.order_rqt_id
       AND c221.branch_no = rec.branch_no;

    g_correct_c221d_count := g_correct_c221d_count + 1;

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_correct_c221d_yard;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注残情報を[投資予算受入実績集計ワーク]に追加
  概要   : 発注依頼データ変換I/Fにより発注されたPOの発注情報を
           [投資予算受入実績集計ワーク]に追加する。
  名前   : pr_add_l301d_from_po
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_po_c218d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換IF]から処理対象データを抽出
  CURSOR cur_c218d IS
    SELECT c218.order_rqt_id,
           c218.branch_no,
           c218.mas_loc,
           c218.order_no AS po_num,
           SUBSTR(c218.approval_no, 1, 7) AS approval_no,
           NVL(SUBSTR(c218.approval_no, 8, 3), c_glovia_null_string) AS approval_bno,
           TO_CHAR(
             CASE
               WHEN c218.reqd_date < TRUNC(SYSDATE) THEN
                 TRUNC(SYSDATE)
               ELSE
                 c218.reqd_date
             END, 'YYYYMM') AS proc_ym,
           po.qty_ord AS qty,
           CEIL(po.qty_ord * po.unit_price) AS amt,
           c_data_type_order AS data_type
      FROM c_c218d c218
     INNER JOIN po po
        ON po.pur_ccn = c218.ccn
       AND po.po_num = c218.order_no
     WHERE c218.ccn = g_ccn
       AND SUBSTR(c218.approval_no, 1, 7) IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
       AND c218.reqd_date >= TO_DATE(g_target_start_ym, 'YYYYMM')
    ;

  -- [発注依頼データ変換IF]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_po_c218d(q_c218d IN cur_c218d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_c218d.mas_loc,                                -- マスタロケーション
           c_glovia_null_string,                           -- 受入No
           c_glovia_null_string,                           -- 入出庫履歴No
           c_glovia_null_string,                           -- 移動チケット番号
           q_c218d.order_rqt_id,                           -- 発注依頼ID
           q_c218d.branch_no,                              -- 枝番
           q_c218d.po_num,                                 -- 購買オーダ
           '0001',                                         -- 購買ライン
           q_c218d.approval_no,                            -- 稟議決裁番号
           q_c218d.approval_bno,                           -- 稟議枝番
           c_glovia_null_string,                           -- 理由コード
           q_c218d.proc_ym,                                -- 処理年月
           q_c218d.qty,                                    -- 数量
           q_c218d.amt,                                    -- 金額
           q_c218d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_po_c218d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_po_c218d';

  -- [発注依頼データ変換IF]から処理対象データを抽出
  FOR rec IN cur_c218d LOOP

    g_active_info := '[c_c218d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no ||
        '/mas_loc=' || rec.mas_loc || '/po_num=' || rec.po_num || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno || '/proc_ym=' || rec.proc_ym;

    -- [発注依頼データ変換IF]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_po_c218d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_po_c218d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 発注残情報を[投資予算受入実績集計ワーク]に追加
  概要   : 発注依頼データ変換_投資予算I/Fにより発注されたPOの発注情報を
           [投資予算受入実績集計ワーク]に追加する。
  名前   : pr_add_l301d_from_po_c221d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_po_c221d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換_投資予算IF]から処理対象データを抽出
  CURSOR cur_c221d IS
    SELECT c221.order_rqt_id,
           c221.branch_no,
           c221.mas_loc,
           c221.order_no AS po_num,
           c221.approval_no,
           c221.approval_bno,
           TO_CHAR(
             CASE WHEN c221.delv_date < TRUNC(SYSDATE)
               THEN
                 TRUNC(SYSDATE)
               ELSE
                 c221.delv_date
             END, 'YYYYMM') AS proc_ym,
           c221.qty_ord AS qty,
           c221.ord_amt AS amt,
           c_data_type_order AS data_type
      FROM c_c221d c221
     WHERE c221.ccn = g_ccn
       AND c221.approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
       AND c221.delv_date >= TO_DATE(g_target_start_ym, 'YYYYMM')
    ;

  -- [発注依頼データ変換_投資予算IF]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_po_c221d(q_c221d IN cur_c221d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_c221d.mas_loc,                                -- マスタロケーション
           c_glovia_null_string,                           -- 受入No
           c_glovia_null_string,                           -- 入出庫履歴No
           c_glovia_null_string,                           -- 移動チケット番号
           q_c221d.order_rqt_id,                           -- 発注依頼ID
           q_c221d.branch_no,                              -- 枝番
           q_c221d.po_num,                                 -- 購買オーダ
           '0001',                                         -- 購買ライン
           q_c221d.approval_no,                            -- 稟議決裁番号
           q_c221d.approval_bno,                           -- 稟議枝番
           c_glovia_null_string,                           -- 理由コード
           q_c221d.proc_ym,                                -- 処理年月
           q_c221d.qty,                                    -- 受入数
           q_c221d.amt,                                    -- 受入金額
           q_c221d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_po_c221d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_po_c221d';

  -- [発注依頼データ変換_投資予算IF]から処理対象データを抽出
  FOR rec IN cur_c221d LOOP

    g_active_info := '[c_c221d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no ||
        '/mas_loc=' || rec.mas_loc || '/po_num=' || rec.po_num || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno || '/proc_ym=' || rec.proc_ym;

    -- [発注依頼データ変換_投資予算IF]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_po_c221d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_po_c221d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 検収実績情報を[投資予算受入実績集計ワーク]に追加
  概要   : 発注依頼データ変換_投資予算I/Fにより発注されたPOで、部門検収品として
           受入された検収実績情報を[投資予算受入実績集計ワーク]に追加する。
  メモ   : 一部検収の状態ではPEVE受入履歴が作成されないため、IFを参照している。
  名前   : pr_add_l301d_from_c221d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_c221d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換_投資予算IF]から処理対象データを抽出
  CURSOR cur_c221d IS
    SELECT c221.order_rqt_id,
           c221.branch_no,
           c221.mas_loc,
           c221.order_no AS po_num,
           c221.approval_no,
           c221.approval_bno,
           TO_CHAR(
             CASE
               WHEN TO_NUMBER(EXTRACT(DAY FROM c221.checked_date)) >= 21 THEN
                 ADD_MONTHS(c221.checked_date, 1)
               ELSE
                 c221.checked_date
             END, 'YYYYMM') AS proc_ym,
           c221.qty_checked AS qty,
           c221.checked_amt AS amt,
           c_data_type_check AS data_type
      FROM c_c221d c221
     WHERE c221.ccn = g_ccn
       AND c221.vch_basis_flag = c_glovia_yes   -- 部門検収
       AND c221.approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
       AND ( ( TO_NUMBER(EXTRACT(DAY FROM c221.checked_date)) >= 21
           AND ADD_MONTHS(c221.checked_date, 1) >= TO_DATE(g_target_start_ym, 'YYYYMM') )
         OR  c221.checked_date >= TO_DATE(g_target_start_ym, 'YYYYMM') );

  -- [発注依頼データ変換_投資予算IF]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_c221d(q_c221d IN cur_c221d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_c221d.mas_loc,                                -- マスタロケーション
           c_glovia_null_string,                           -- 受入No
           c_glovia_null_string,                           -- 入出庫履歴No
           c_glovia_null_string,                           -- 移動チケット番号
           c_glovia_null_string,                           -- 発注依頼ID
           c_glovia_null_string,                           -- 枝番
           q_c221d.po_num,                                 -- 購買オーダ
           '0001',                                         -- 購買ライン
           q_c221d.approval_no,                            -- 稟議決裁番号
           q_c221d.approval_bno,                           -- 稟議枝番
           c_reason_receipt,                               -- 理由コード
           q_c221d.proc_ym,                                -- 処理年月
           q_c221d.qty,                                    -- 受入数
           q_c221d.amt,                                    -- 受入金額
           q_c221d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_c221d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_c221d';

  -- [発注依頼データ変換_投資予算IF]から処理対象データを抽出
  FOR rec IN cur_c221d LOOP

    g_active_info := '[c_c221d] order_rqt_id=' || rec.order_rqt_id || '/branch_no=' || rec.branch_no ||
        '/mas_loc=' || rec.mas_loc || '/po_num=' || rec.po_num || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno || '/proc_ym=' || rec.proc_ym;

    -- [発注依頼データ変換_投資予算IF]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_c221d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_c221d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 受入実績情報を[投資予算受入実績集計ワーク]に追加
  概要   : 受入履歴に、
            1) 発注依頼データ変換_投資予算I/Fにより発注されたPOで、
               ヤード検収品として受入された実績情報、
            2) 発注依頼データ変換I/Fにより発注されたPOの受入実績情報、
            3) 手書伝票の購入実績入力（固定資産分）で登録された受入実績情報
           を[投資予算受入実績集計ワーク]に追加する。
  名前   : pr_add_l301d_from_c205d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_c205d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [peve受入履歴]から処理対象データを抽出
  CURSOR cur_c205d IS
    SELECT c205.mas_loc,
           c205.recv_no,
           TO_CHAR(
             CASE
               WHEN a105.direct_div = c_glovia_no AND TO_NUMBER(EXTRACT(DAY FROM c205.rec_date)) >= 21 THEN
                 ADD_MONTHS(c205.rec_date, 1)
               ELSE
                 c205.rec_date
             END, 'YYYYMM') AS proc_ym,
           c205.reason,
           c205.buy_qty,
           c205.buy_amt,
           c205.order_num AS po_num,
           c205.order_line AS po_line,
           SUBSTR(c205.user_alpha3, 21, 7) AS approval_no,
           SUBSTR(c205.user_alpha3, 28, 3) AS approval_bno,
--           c_data_type_check AS data_type
           CASE WHEN TRIM(SUBSTR(c205.user_alpha1, 1, 2)) IS NULL AND c205.reason IN ( 'A208', 'A304', 'F001', 'F002' ) THEN c_data_type_both ELSE c_data_type_check END AS data_type
      FROM c_c205d c205
     INNER JOIN c_a105d a105
        ON a105.ccn = c205.ccn
       AND a105.item = c205.item
       AND a105.revision = c205.revision
     WHERE c205.ccn = g_ccn
       AND SUBSTR(c205.user_alpha3, 21, 7) IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
       AND ( ( NVL(SUBSTR(c205.user_alpha1, 2, 1), c_glovia_no) = c_glovia_yes  -- W/F連携（投資予算）
           AND EXISTS (
                 SELECT *
                   FROM c_c221d c221
                  WHERE c221.ccn = c205.ccn
                    AND c221.order_no = c205.order_num
                    AND c221.vch_basis_flag = c_glovia_no ) )                   -- ヤード検収
         OR  NVL(SUBSTR(c205.user_alpha1, 1, 1), c_glovia_no) = c_glovia_yes    -- W/F連携（手書伝票）
         OR  ( TRIM(SUBSTR(c205.user_alpha1, 1, 2)) IS NULL                     -- W/F連携でない
           AND c205.reason IN ( 'A208', 'A304', 'F001', 'F002' ) ) )            -- 固定資産関連（購入実績入力）
       AND ( ( a105.direct_div = c_glovia_no
           AND TO_NUMBER(EXTRACT(DAY FROM c205.rec_date)) >= 21
           AND ADD_MONTHS(c205.rec_date, 1) >= TO_DATE(g_target_start_ym, 'YYYYMM') )
         OR  c205.rec_date >= TO_DATE(g_target_start_ym, 'YYYYMM') );

  -- [peve受入履歴]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_c205d(q_c205d IN cur_c205d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_c205d.mas_loc,                                -- マスタロケーション
           q_c205d.recv_no,                                -- 受入No
           c_glovia_null_string,                           -- 入出庫履歴No
           c_glovia_null_string,                           -- 移動チケット番号
           c_glovia_null_string,                           -- 発注依頼ID
           c_glovia_null_string,                           -- 枝番
           q_c205d.po_num,                                 -- 購買オーダ
           q_c205d.po_line,                                -- 購買ライン
           q_c205d.approval_no,                            -- 稟議決裁番号
           q_c205d.approval_bno,                           -- 稟議枝番
           q_c205d.reason,                                 -- 理由コード
           q_c205d.proc_ym,                                -- 処理年月
           q_c205d.buy_qty,                                -- 受入数
           q_c205d.buy_amt,                                -- 受入金額
           q_c205d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_c205d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_c205d';

  -- [peve受入履歴]から処理対象データを抽出
  FOR rec IN cur_c205d LOOP

    g_active_info := '[c_c205d] mas_loc=' || rec.mas_loc || '/recv_no=' || rec.recv_no || '/po_num=' || rec.po_num ||
        '/approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno || '/reason=' || rec.reason ||
        '/proc_ym=' || rec.proc_ym;

    -- [peve受入履歴]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_c205d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_c205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 振替実績情報を[投資予算受入実績集計ワーク]に追加
  概要   : 入出庫履歴に、振替消費、振替消費取消にて登録された振替実績情報を
           [投資予算受入実績集計ワーク]に追加する。
  名前   : pr_add_l301d_from_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_c206d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [peve入出庫履歴]から処理対象データを抽出
  CURSOR cur_c206d IS
    SELECT c206.mas_loc,
           c206.rec_iss_no,
           c206.move_tkt_num,
           TO_CHAR(c206.posting_date, 'YYYYMM') AS proc_ym,
           c206.reason,
           c206.buy_qty,
           CEIL(NVL(f103.sum_va_cost20, 0) * c206.stock_qty) AS buy_amt,
           SUBSTR(c206.user_alpha3, 1, 7) AS approval_no,
           SUBSTR(c206.user_alpha3, 8, 3) AS approval_bno,
           c_data_type_both AS data_type
      FROM c_c206d c206
LEFT OUTER JOIN c_f103d f103
        ON f103.ccn = c206.ccn
       AND f103.item = c206.item
       AND f103.revision = c206.revision
       AND ( ( f103.cost_asof <= c206.posting_date
           AND f103.bcr_type = c_bcr_type_std )
         OR  ( f103.cost_asof > c206.posting_date
           AND f103.bcr_type = c_bcr_type_prv ) )
     WHERE c206.ccn = g_ccn
       AND c206.posting_date >= TO_DATE(g_target_start_ym, 'YYYYMM')
       AND SUBSTR(c206.user_alpha3, 1, 7) IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
       AND ( ( NVL(SUBSTR(c206.user_alpha1, 2, 1), c_glovia_no) = c_glovia_no
           AND ( c206.reason LIKE 'B1%'
             OR  c206.reason LIKE 'B2%' ) )
         OR  NVL(SUBSTR(c206.user_alpha1, 2, 1), c_glovia_no) = c_glovia_yes );

  -- [peve入出庫履歴]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_c206d(q_c206d IN cur_c206d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_c206d.mas_loc,                                -- マスタロケーション
           c_glovia_null_string,                           -- 受入No
           q_c206d.rec_iss_no,                             -- 入出庫履歴No
           q_c206d.move_tkt_num,                           -- 移動チケット番号
           c_glovia_null_string,                           -- 発注依頼ID
           c_glovia_null_string,                           -- 枝番
           c_glovia_null_string,                           -- 購買オーダ
           c_glovia_null_string,                           -- 購買ライン
           q_c206d.approval_no,                            -- 稟議決裁番号
           q_c206d.approval_bno,                           -- 稟議枝番
           q_c206d.reason,                                 -- 理由コード
           q_c206d.proc_ym,                                -- 処理年月
           q_c206d.buy_qty,                                -- 受入数
           q_c206d.buy_amt,                                -- 受入金額
           q_c206d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_c206d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_c206d';

  -- [peve入出庫履歴]から処理対象データを抽出
  FOR rec IN cur_c206d LOOP

    g_active_info := '[c_c206d] mas_loc=' || rec.mas_loc || '/rec_iss_no=' || rec.rec_iss_no ||
        '/approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno || '/reason=' || rec.reason ||
        '/proc_ym=' || rec.proc_ym;

    -- [peve入出庫履歴]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_c206d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_c206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 移行データを[投資予算受入実績集計ワーク]に追加
  概要   : 移行データ（検収実績の検収種別が2のデータ）を
           [投資予算受入実績集計ワーク]に追加する。
  名前   : pr_add_l301d_from_l212d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l301d_from_l212d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [検収実績]から処理対象データを抽出
  CURSOR cur_l212d IS
    SELECT l212.order_no,
           TO_CHAR(l212.checked_date, 'YYYYMM') AS proc_ym,
           '9999' AS reason,
           l212.checked_qty,
           l212.checked_amt,
           l212.main_approval_no,
           l212.approval_bno,
           c_data_type_both AS data_type
      FROM c_l212d l212
     WHERE l212.ccn = g_ccn
       AND l212.checked_type = '2'
--       AND l212.checked_date >= TO_DATE(g_target_start_ym, 'YYYYMM')
       AND l212.main_approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 );

  -- [検収実績]から[投資予算受入実績集計ワーク]を追加
  PROCEDURE ipr_add_l301d_from_l212d(q_l212d IN cur_l212d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l301d (
           ccn,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           order_rqt_id,
           branch_no,
           po_num,
           po_line,
           approval_no,
           approval_bno,
           reason,
           proc_ym,
           qty,
           amt,
           data_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           c_glovia_null_string,                           -- マスタロケーション
           c_glovia_null_string,                           -- 受入No
           c_glovia_null_string,                           -- 入出庫履歴No
           c_glovia_null_string,                           -- 移動チケット番号
           c_glovia_null_string,                           -- 発注依頼ID
           c_glovia_null_string,                           -- 枝番
           q_l212d.order_no,                               -- 購買オーダ
           c_glovia_null_string,                           -- 購買ライン
           q_l212d.main_approval_no,                       -- 稟議決裁番号
           q_l212d.approval_bno,                           -- 稟議枝番
           q_l212d.reason,                                 -- 理由コード
           q_l212d.proc_ym,                                -- 処理年月
           q_l212d.checked_qty,                            -- 受入数
           q_l212d.checked_amt,                            -- 受入金額
           q_l212d.data_type,                              -- データタイプ
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l301d_count := g_add_l301d_count + 1;

  END ipr_add_l301d_from_l212d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l301d_from_l212d';

  -- [検収実績]から処理対象データを抽出
  FOR rec IN cur_l212d LOOP

    g_active_info := '[c_l212d] order_no=' || rec.order_no ||
        '/approval_no=' || rec.main_approval_no || '/approval_bno=' || rec.approval_bno || '/reason=' || rec.reason ||
        '/proc_ym=' || rec.proc_ym;

    -- [検収実績]から[投資予算受入実績集計ワーク]を追加
    ipr_add_l301d_from_l212d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l301d_from_l212d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 投資予算受入実績集計ワークの事業計画番号を更新
  概要   : 投資予算受入実績集計ワークの事業計画番号を更新
  名前   : pr_update_l301d_for_planno
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l301d_for_planno IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l301d_for_planno';

  UPDATE
    C_L301D
  SET
    BUSINESS_PLAN_NO =
      (
      SELECT
          C_L205D.BUSINESS_PLAN_NO
      FROM
          C_L206D
         ,C_L205D
      WHERE
          C_L301D.CCN          = C_L206D.CCN
      AND C_L301D.APPROVAL_NO  = C_L206D.APPROVAL_NO
      AND C_L301D.APPROVAL_BNO = C_L206D.APPROVAL_BNO
      AND C_L206D.CCN          = C_L205D.CCN
      AND C_L206D.APPROVAL_NO  = C_L205D.APPROVAL_NO
      )
  ;

  g_update_l301d_count := SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l301d_for_planno;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [稟議決裁明細情報]に決裁金額を設定
  概要   : [投資予算受入実績集計ワーク]から決裁番号、稟議枝番毎に受入金額を集約
           して、[稟議決裁明細情報]に合計発注金額、合計検収金額、処理対象年月毎
           の発注金額を設定する。
  名前   : pr_update_l206d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l206d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [投資予算受入実績集計ワーク]から処理対象データを抽出
  CURSOR cur_l301d IS
    SELECT l301a.approval_no,
           l301a.approval_bno,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) THEN l301a.ym_amt ELSE 0 END) AS ordered_amt,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_check, c_data_type_both) THEN l301a.ym_amt ELSE 0 END) AS checked_amt,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym >= g_target_curr_ym(4) AND l301a.proc_ym <= g_target_curr_ym(15) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_sum,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym >= g_target_next_ym(4) AND l301a.proc_ym <= g_target_next_ym(15) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_sum,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym >= g_target_nex2_ym(4) THEN l301a.ym_amt ELSE 0 END) AS future_ordered_sum,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_check, c_data_type_both) AND l301a.proc_ym >= g_target_curr_ym(4) AND l301a.proc_ym <= g_target_curr_ym(15) THEN l301a.ym_amt ELSE 0 END) AS curr_checked_sum,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(4)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_04m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(5)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_05m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(6)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_06m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(7)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_07m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(8)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_08m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(9)  THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_09m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(10) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_10m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(11) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_11m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(12) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_12m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(13) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_13m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(14) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_14m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_curr_ym(15) THEN l301a.ym_amt ELSE 0 END) AS curr_ordered_15m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(4)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_04m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(5)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_05m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(6)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_06m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(7)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_07m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(8)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_08m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(9)  THEN l301a.ym_amt ELSE 0 END) AS next_ordered_09m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(10) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_10m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(11) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_11m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(12) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_12m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(13) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_13m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(14) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_14m,
           SUM(CASE WHEN l301a.data_type IN(c_data_type_order, c_data_type_both) AND l301a.proc_ym = g_target_next_ym(15) THEN l301a.ym_amt ELSE 0 END) AS next_ordered_15m
      FROM (
             SELECT l301.approval_no,
                    l301.approval_bno,
                    l301.proc_ym,
                    l301.data_type,
                    SUM(
                      CASE
                        WHEN l301.reason IN ( 'A208', 'F002' ) OR  -- 返品、値差（減）
                             l301.reason LIKE 'B1%'                -- 振替取消
                        THEN
                          l301.amt * (-1)
                        ELSE
                          l301.amt
                      END
                    ) AS ym_amt
               FROM c_l301d l301
              GROUP BY l301.approval_no,
                       l301.approval_bno,
                       l301.proc_ym,
                       l301.data_type
           ) l301a
     GROUP BY l301a.approval_no,
              l301a.approval_bno;

  -- [稟議決裁明細情報]に決裁金額を設定
  PROCEDURE ipr_update_l206d(q_l301d IN cur_l301d%ROWTYPE) IS

  BEGIN

    UPDATE c_l206d l206
--       SET ordered_amt        = past_ordered_sum + prev_ordered_sum + q_l301d.ordered_amt,
--           checked_amt        = past_checked_sum + prev_checked_sum + q_l301d.checked_amt,
       SET ordered_amt        = q_l301d.ordered_amt,
           checked_amt        = q_l301d.checked_amt,
           curr_ordered_sum   = q_l301d.curr_ordered_sum,
           next_ordered_sum   = q_l301d.next_ordered_sum,
           future_ordered_sum = q_l301d.future_ordered_sum,
           curr_checked_sum   = q_l301d.curr_checked_sum,
           curr_ordered_04m   = q_l301d.curr_ordered_04m,
           curr_ordered_05m   = q_l301d.curr_ordered_05m,
           curr_ordered_06m   = q_l301d.curr_ordered_06m,
           curr_ordered_07m   = q_l301d.curr_ordered_07m,
           curr_ordered_08m   = q_l301d.curr_ordered_08m,
           curr_ordered_09m   = q_l301d.curr_ordered_09m,
           curr_ordered_10m   = q_l301d.curr_ordered_10m,
           curr_ordered_11m   = q_l301d.curr_ordered_11m,
           curr_ordered_12m   = q_l301d.curr_ordered_12m,
           curr_ordered_13m   = q_l301d.curr_ordered_13m,
           curr_ordered_14m   = q_l301d.curr_ordered_14m,
           curr_ordered_15m   = q_l301d.curr_ordered_15m,
           next_ordered_04m   = q_l301d.next_ordered_04m,
           next_ordered_05m   = q_l301d.next_ordered_05m,
           next_ordered_06m   = q_l301d.next_ordered_06m,
           next_ordered_07m   = q_l301d.next_ordered_07m,
           next_ordered_08m   = q_l301d.next_ordered_08m,
           next_ordered_09m   = q_l301d.next_ordered_09m,
           next_ordered_10m   = q_l301d.next_ordered_10m,
           next_ordered_11m   = q_l301d.next_ordered_11m,
           next_ordered_12m   = q_l301d.next_ordered_12m,
           next_ordered_13m   = q_l301d.next_ordered_13m,
           next_ordered_14m   = q_l301d.next_ordered_14m,
           next_ordered_15m   = q_l301d.next_ordered_15m,
           lock_date          = TRUNC(SYSDATE),
           lock_time          = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm         = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program     = c_program_name,
           update_id          = c_opr_bat
     WHERE l206.ccn = g_ccn
       AND l206.approval_no = q_l301d.approval_no
       AND l206.approval_bno = q_l301d.approval_bno;

    g_update_l206d_count := g_update_l206d_count + SQL%ROWCOUNT;

  END ipr_update_l206d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l206d';

  -- [投資予算受入実績集計ワーク]から処理対象データを抽出
  FOR rec IN cur_l301d LOOP

    g_active_info := '[c_l301d] approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno;

    -- [稟議決裁明細情報]に決裁金額を設定
    ipr_update_l206d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [稟議決裁ヘッダ情報]に合計決裁金額を設定
  概要   : 集計した稟議決裁明細をもとに稟議決裁ヘッダの発注金額、検収済金額を
           設定する。
  名前   : pr_update_l205d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l205d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [稟議決裁明細情報]から処理対象データを抽出
  CURSOR cur_c206d IS
    SELECT l206.approval_no,
           SUM(l206.ordered_amt) AS ordered_amt,
           SUM(l206.checked_amt) AS checked_amt
      FROM c_l206d l206
     WHERE l206.ccn = g_ccn
       AND l206.approval_no IN (
             SELECT l303.approval_no
               FROM c_l303d l303 )
     GROUP BY l206.approval_no;

  -- [稟議決裁ヘッダ情報]に合計決裁金額を設定
  PROCEDURE ipr_update_l205d(q_c206d IN cur_c206d%ROWTYPE) IS

  BEGIN

    UPDATE c_l205d l205
       SET ordered_amt    = q_c206d.ordered_amt,
           checked_amt    = q_c206d.checked_amt,
           lock_date      = TRUNC(SYSDATE),
           lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program = c_program_name,
           update_id      = c_opr_bat
     WHERE l205.ccn = g_ccn
       AND l205.approval_no = q_c206d.approval_no;

    g_update_l205d_count := g_update_l205d_count + SQL%ROWCOUNT;

  END ipr_update_l205d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l205d';

  -- [稟議決裁明細情報]から処理対象データを抽出
  FOR rec IN cur_c206d LOOP

    g_active_info := '[c_c206d] approval_no=' || rec.approval_no;

    -- [稟議決裁ヘッダ情報]に合計決裁金額を設定
    ipr_update_l205d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画実績明細情報]に決裁金額を設定
  概要   : 該当事業計画に紐付く稟議決裁明細情報を集計し、事業計画の明細金額
           （月度など）に集計し、設定する。
  名前   : pr_update_l203d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l203d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [稟議決裁ヘッダ情報],[稟議決裁明細情報]から処理対象データを抽出
  CURSOR cur_l205d_l206d IS
    SELECT l20x.business_plan_no,
           SUM(CASE WHEN (l20x.plan_ym >= g_target_curr_ym(4) AND l20x.plan_ym <= g_target_curr_ym(15)) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_amt,
           SUM(CASE WHEN (l20x.plan_ym >= g_target_next_ym(4) AND l20x.plan_ym <= g_target_next_ym(15)) THEN l20x.approved_amt ELSE 0 END) AS next_approved_amt,
           SUM(CASE WHEN (l20x.plan_ym >= g_target_nex2_ym(4)) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_amt,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(4)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(5)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(6)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(7)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(8)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(9)  THEN l20x.approved_amt ELSE 0 END) AS curr_approved_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(10) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(11) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(12) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(13) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(14) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(15) THEN l20x.approved_amt ELSE 0 END) AS curr_approved_15m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(4)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(5)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(6)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(7)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(8)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(9)  THEN l20x.approved_amt ELSE 0 END) AS next_approved_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(10) THEN l20x.approved_amt ELSE 0 END) AS next_approved_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(11) THEN l20x.approved_amt ELSE 0 END) AS next_approved_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(12) THEN l20x.approved_amt ELSE 0 END) AS next_approved_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(13) THEN l20x.approved_amt ELSE 0 END) AS next_approved_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(14) THEN l20x.approved_amt ELSE 0 END) AS next_approved_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(15) THEN l20x.approved_amt ELSE 0 END) AS next_approved_15m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(4)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(5)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(6)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(7)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(8)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(9)  THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(10) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(11) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(12) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(13) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(14) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(15) THEN l20x.approved_amt ELSE 0 END) AS nex2_approved_15m
      FROM (
             SELECT l205.business_plan_no,
                    TO_CHAR(l206.running_plan_date, 'YYYYMM') AS plan_ym,
                    l206.approved_amt AS approved_amt
               FROM c_l205d l205
              INNER JOIN c_l206d l206
                 ON l206.ccn = l205.ccn
                AND l206.approval_no = l205.approval_no
              WHERE l205.ccn = g_ccn
                AND l205.business_plan_no IN (
                      SELECT l303.business_plan_no
                        FROM c_l303d l303 )
           ) l20x
     GROUP BY l20x.business_plan_no;

  -- [事業計画実績明細情報]に決裁金額を設定
  PROCEDURE ipr_update_l203d(q_l20xd IN cur_l205d_l206d%ROWTYPE) IS

  BEGIN

    UPDATE c_l203d l203
       SET curr_approved_sum = q_l20xd.curr_approved_amt,
           next_approved_sum = q_l20xd.next_approved_amt,
           nex2_approved_sum = q_l20xd.nex2_approved_amt,
           curr_approved_04m = q_l20xd.curr_approved_04m,
           curr_approved_05m = q_l20xd.curr_approved_05m,
           curr_approved_06m = q_l20xd.curr_approved_06m,
           curr_approved_07m = q_l20xd.curr_approved_07m,
           curr_approved_08m = q_l20xd.curr_approved_08m,
           curr_approved_09m = q_l20xd.curr_approved_09m,
           curr_approved_10m = q_l20xd.curr_approved_10m,
           curr_approved_11m = q_l20xd.curr_approved_11m,
           curr_approved_12m = q_l20xd.curr_approved_12m,
           curr_approved_13m = q_l20xd.curr_approved_13m,
           curr_approved_14m = q_l20xd.curr_approved_14m,
           curr_approved_15m = q_l20xd.curr_approved_15m,
           next_approved_04m = q_l20xd.next_approved_04m,
           next_approved_05m = q_l20xd.next_approved_05m,
           next_approved_06m = q_l20xd.next_approved_06m,
           next_approved_07m = q_l20xd.next_approved_07m,
           next_approved_08m = q_l20xd.next_approved_08m,
           next_approved_09m = q_l20xd.next_approved_09m,
           next_approved_10m = q_l20xd.next_approved_10m,
           next_approved_11m = q_l20xd.next_approved_11m,
           next_approved_12m = q_l20xd.next_approved_12m,
           next_approved_13m = q_l20xd.next_approved_13m,
           next_approved_14m = q_l20xd.next_approved_14m,
           next_approved_15m = q_l20xd.next_approved_15m,
           nex2_approved_04m = q_l20xd.nex2_approved_04m,
           nex2_approved_05m = q_l20xd.nex2_approved_05m,
           nex2_approved_06m = q_l20xd.nex2_approved_06m,
           nex2_approved_07m = q_l20xd.nex2_approved_07m,
           nex2_approved_08m = q_l20xd.nex2_approved_08m,
           nex2_approved_09m = q_l20xd.nex2_approved_09m,
           nex2_approved_10m = q_l20xd.nex2_approved_10m,
           nex2_approved_11m = q_l20xd.nex2_approved_11m,
           nex2_approved_12m = q_l20xd.nex2_approved_12m,
           nex2_approved_13m = q_l20xd.nex2_approved_13m,
           nex2_approved_14m = q_l20xd.nex2_approved_14m,
           nex2_approved_15m = q_l20xd.nex2_approved_15m,
           lock_date         = TRUNC(SYSDATE),
           lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program    = c_program_name,
           update_id         = c_opr_bat
     WHERE l203.ccn = g_ccn
       AND l203.business_plan_no = q_l20xd.business_plan_no
       AND l203.plan_ym = (
             SELECT MAX(l203a.plan_ym)
               FROM c_l203d l203a
              WHERE l203a.ccn = l203.ccn
                AND l203a.business_plan_no = l203.business_plan_no );

    g_update_l203d_count := g_update_l203d_count + SQL%ROWCOUNT;

  END ipr_update_l203d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l203d';

  -- [稟議決裁明細情報]から処理対象データを抽出
  FOR rec IN cur_l205d_l206d LOOP

    g_active_info := '[c_l205d,c_l206d] business_plan_no' || rec.business_plan_no;

    -- [事業計画実績明細情報]に決裁金額を設定
    ipr_update_l203d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l203d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画発注実績情報]に発注金額を設定
  概要   : オープン中の事業計画に紐づく発注の発注金額を納入予定年月別に集計し、
           各月の金額に設定する。
  名前   : pr_update_l204d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l204d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [投資予算受入実績集計ワーク]から処理対象データを抽出
  CURSOR cur_l301d IS

    SELECT l301a.business_plan_no,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_curr_ym(4) AND l301a.proc_ym <= g_target_curr_ym(15)) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_amt,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_next_ym(4) AND l301a.proc_ym <= g_target_next_ym(15)) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_amt,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_nex2_ym(4)) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_amt,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(4)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(5)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(6)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(7)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(8)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(9)  THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(10) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(11) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(12) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(13) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(14) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(15) THEN l301a.ordered_amt ELSE 0 END) AS curr_ordered_15m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(4)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(5)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(6)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(7)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(8)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(9)  THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(10) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(11) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(12) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(13) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(14) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(15) THEN l301a.ordered_amt ELSE 0 END) AS next_ordered_15m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(4)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(5)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(6)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(7)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(8)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(9)  THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(10) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(11) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(12) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(13) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(14) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(15) THEN l301a.ordered_amt ELSE 0 END) AS nex2_ordered_15m
      FROM (
             SELECT l301.business_plan_no,
                    l301.data_type,
                    l301.proc_ym,
                    SUM(
                      CASE
                        WHEN l301.reason IN ( 'A208', 'F002' ) OR  -- 返品、値差（減）
                             l301.reason LIKE 'B1%'                -- 振替取消
                        THEN
                          l301.amt * (-1)
                        ELSE
                          l301.amt
                      END
                    ) AS ordered_amt
               FROM c_l301d l301
              WHERE l301.data_type in(c_data_type_order, c_data_type_both)
              GROUP BY l301.business_plan_no,
                       l301.data_type,
                       l301.proc_ym
           ) l301a
     GROUP BY l301a.business_plan_no
     ;

  -- [事業計画実績明細情報]に決裁金額を設定
  PROCEDURE ipr_update_l204d(q_l20xd IN cur_l301d%ROWTYPE) IS

  BEGIN

    UPDATE c_l204d l204
       SET curr_ordered_sum = q_l20xd.curr_ordered_amt,
           next_ordered_sum = q_l20xd.next_ordered_amt,
           nex2_ordered_sum = q_l20xd.nex2_ordered_amt,
           curr_ordered_04m = q_l20xd.curr_ordered_04m,
           curr_ordered_05m = q_l20xd.curr_ordered_05m,
           curr_ordered_06m = q_l20xd.curr_ordered_06m,
           curr_ordered_07m = q_l20xd.curr_ordered_07m,
           curr_ordered_08m = q_l20xd.curr_ordered_08m,
           curr_ordered_09m = q_l20xd.curr_ordered_09m,
           curr_ordered_10m = q_l20xd.curr_ordered_10m,
           curr_ordered_11m = q_l20xd.curr_ordered_11m,
           curr_ordered_12m = q_l20xd.curr_ordered_12m,
           curr_ordered_13m = q_l20xd.curr_ordered_13m,
           curr_ordered_14m = q_l20xd.curr_ordered_14m,
           curr_ordered_15m = q_l20xd.curr_ordered_15m,
           next_ordered_04m = q_l20xd.next_ordered_04m,
           next_ordered_05m = q_l20xd.next_ordered_05m,
           next_ordered_06m = q_l20xd.next_ordered_06m,
           next_ordered_07m = q_l20xd.next_ordered_07m,
           next_ordered_08m = q_l20xd.next_ordered_08m,
           next_ordered_09m = q_l20xd.next_ordered_09m,
           next_ordered_10m = q_l20xd.next_ordered_10m,
           next_ordered_11m = q_l20xd.next_ordered_11m,
           next_ordered_12m = q_l20xd.next_ordered_12m,
           next_ordered_13m = q_l20xd.next_ordered_13m,
           next_ordered_14m = q_l20xd.next_ordered_14m,
           next_ordered_15m = q_l20xd.next_ordered_15m,
           nex2_ordered_04m = q_l20xd.nex2_ordered_04m,
           nex2_ordered_05m = q_l20xd.nex2_ordered_05m,
           nex2_ordered_06m = q_l20xd.nex2_ordered_06m,
           nex2_ordered_07m = q_l20xd.nex2_ordered_07m,
           nex2_ordered_08m = q_l20xd.nex2_ordered_08m,
           nex2_ordered_09m = q_l20xd.nex2_ordered_09m,
           nex2_ordered_10m = q_l20xd.nex2_ordered_10m,
           nex2_ordered_11m = q_l20xd.nex2_ordered_11m,
           nex2_ordered_12m = q_l20xd.nex2_ordered_12m,
           nex2_ordered_13m = q_l20xd.nex2_ordered_13m,
           nex2_ordered_14m = q_l20xd.nex2_ordered_14m,
           nex2_ordered_15m = q_l20xd.nex2_ordered_15m,
           lock_date         = TRUNC(SYSDATE),
           lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program    = c_program_name,
           update_id         = c_opr_bat
     WHERE l204.ccn = g_ccn
       AND l204.business_plan_no = q_l20xd.business_plan_no
       AND l204.plan_ym = (
             SELECT MAX(l204a.plan_ym)
               FROM c_l204d l204a
              WHERE l204a.ccn = l204.ccn
                AND l204a.business_plan_no = l204.business_plan_no );

    g_update_l204d_count := g_update_l204d_count + SQL%ROWCOUNT;

  END ipr_update_l204d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l204d';

  -- [稟議決裁明細情報]から処理対象データを抽出
  FOR rec IN cur_l301d LOOP

    g_active_info := '[c_l301d] business_plan_no' || rec.business_plan_no;

    -- [事業計画発注実績情報]に発注金額を設定
    ipr_update_l204d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画検収実績情報]に検収金額を設定
  概要   : オープン中の事業計画に紐づく発注の検収（受入）金額を検収年月別に集計し、
           各月の金額に設定する。
  名前   : pr_update_l207d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l207d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [投資予算受入実績集計ワーク]から処理対象データを抽出
  CURSOR cur_l301d IS

    SELECT l301a.business_plan_no,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_curr_ym(4) AND l301a.proc_ym <= g_target_curr_ym(15)) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_amt,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_next_ym(4) AND l301a.proc_ym <= g_target_next_ym(15)) THEN l301a.checked_amt ELSE 0 END) AS next_checked_amt,
           SUM(CASE WHEN (l301a.proc_ym >= g_target_nex2_ym(4)) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_amt,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(4)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(5)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(6)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(7)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(8)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(9)  THEN l301a.checked_amt ELSE 0 END) AS curr_checked_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(10) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(11) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(12) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(13) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(14) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_curr_ym(15) THEN l301a.checked_amt ELSE 0 END) AS curr_checked_15m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(4)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(5)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(6)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(7)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(8)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(9)  THEN l301a.checked_amt ELSE 0 END) AS next_checked_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(10) THEN l301a.checked_amt ELSE 0 END) AS next_checked_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(11) THEN l301a.checked_amt ELSE 0 END) AS next_checked_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(12) THEN l301a.checked_amt ELSE 0 END) AS next_checked_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(13) THEN l301a.checked_amt ELSE 0 END) AS next_checked_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(14) THEN l301a.checked_amt ELSE 0 END) AS next_checked_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_next_ym(15) THEN l301a.checked_amt ELSE 0 END) AS next_checked_15m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(4)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_04m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(5)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_05m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(6)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_06m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(7)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_07m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(8)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_08m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(9)  THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_09m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(10) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_10m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(11) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_11m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(12) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_12m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(13) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_13m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(14) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_14m,
           SUM(CASE WHEN l301a.proc_ym = g_target_nex2_ym(15) THEN l301a.checked_amt ELSE 0 END) AS nex2_checked_15m
      FROM (
             SELECT l301.business_plan_no,
                    l301.data_type,
                    l301.proc_ym,
                    SUM(
                      CASE
                        WHEN l301.reason IN ( 'A208', 'F002' ) OR  -- 返品、値差（減）
                             l301.reason LIKE 'B1%'                -- 振替取消
                        THEN
                          l301.amt * (-1)
                        ELSE
                          l301.amt
                      END
                    ) AS checked_amt
               FROM c_l301d l301
              WHERE l301.data_type in(c_data_type_check, c_data_type_both)
              GROUP BY l301.business_plan_no,
                       l301.data_type,
                       l301.proc_ym
           ) l301a
     GROUP BY l301a.business_plan_no
     ;

  -- [事業計画実績明細情報]に決裁金額を設定
  PROCEDURE ipr_update_l207d(q_l20xd IN cur_l301d%ROWTYPE) IS

  BEGIN

    UPDATE c_l207d l207
       SET curr_checked_sum = q_l20xd.curr_checked_amt,
           next_checked_sum = q_l20xd.next_checked_amt,
           nex2_checked_sum = q_l20xd.nex2_checked_amt,
           curr_checked_04m = q_l20xd.curr_checked_04m,
           curr_checked_05m = q_l20xd.curr_checked_05m,
           curr_checked_06m = q_l20xd.curr_checked_06m,
           curr_checked_07m = q_l20xd.curr_checked_07m,
           curr_checked_08m = q_l20xd.curr_checked_08m,
           curr_checked_09m = q_l20xd.curr_checked_09m,
           curr_checked_10m = q_l20xd.curr_checked_10m,
           curr_checked_11m = q_l20xd.curr_checked_11m,
           curr_checked_12m = q_l20xd.curr_checked_12m,
           curr_checked_13m = q_l20xd.curr_checked_13m,
           curr_checked_14m = q_l20xd.curr_checked_14m,
           curr_checked_15m = q_l20xd.curr_checked_15m,
           next_checked_04m = q_l20xd.next_checked_04m,
           next_checked_05m = q_l20xd.next_checked_05m,
           next_checked_06m = q_l20xd.next_checked_06m,
           next_checked_07m = q_l20xd.next_checked_07m,
           next_checked_08m = q_l20xd.next_checked_08m,
           next_checked_09m = q_l20xd.next_checked_09m,
           next_checked_10m = q_l20xd.next_checked_10m,
           next_checked_11m = q_l20xd.next_checked_11m,
           next_checked_12m = q_l20xd.next_checked_12m,
           next_checked_13m = q_l20xd.next_checked_13m,
           next_checked_14m = q_l20xd.next_checked_14m,
           next_checked_15m = q_l20xd.next_checked_15m,
           nex2_checked_04m = q_l20xd.nex2_checked_04m,
           nex2_checked_05m = q_l20xd.nex2_checked_05m,
           nex2_checked_06m = q_l20xd.nex2_checked_06m,
           nex2_checked_07m = q_l20xd.nex2_checked_07m,
           nex2_checked_08m = q_l20xd.nex2_checked_08m,
           nex2_checked_09m = q_l20xd.nex2_checked_09m,
           nex2_checked_10m = q_l20xd.nex2_checked_10m,
           nex2_checked_11m = q_l20xd.nex2_checked_11m,
           nex2_checked_12m = q_l20xd.nex2_checked_12m,
           nex2_checked_13m = q_l20xd.nex2_checked_13m,
           nex2_checked_14m = q_l20xd.nex2_checked_14m,
           nex2_checked_15m = q_l20xd.nex2_checked_15m,
           lock_date         = TRUNC(SYSDATE),
           lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program    = c_program_name,
           update_id         = c_opr_bat
     WHERE l207.ccn = g_ccn
       AND l207.business_plan_no = q_l20xd.business_plan_no
       AND l207.plan_ym = (
             SELECT MAX(l207a.plan_ym)
               FROM c_l207d l207a
              WHERE l207a.ccn = l207.ccn
                AND l207a.business_plan_no = l207.business_plan_no );

    g_update_l207d_count := g_update_l207d_count + SQL%ROWCOUNT;

  END ipr_update_l207d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l207d';

  -- [稟議決裁明細情報]から処理対象データを抽出
  FOR rec IN cur_l301d LOOP

    g_active_info := '[c_l301d] business_plan_no' || rec.business_plan_no;

    -- [事業計画発注実績情報]に発注金額を設定
    ipr_update_l207d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l207d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画実績明細情報]に未使用金額を加算
  概要   : 該当事業計画に紐付く稟議決裁明細情報の稟議金額－発注済金額の値が正の
           場合、稟議決裁金額の未使用金額として稟議決裁の稼働予定日の月度に実績
           金額として加算する。
  名前   : pr_update_l203d_by_open_amt
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l203d_by_open_amt IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [稟議決裁ヘッダ情報],[稟議決裁明細情報]から処理対象データを抽出
  CURSOR cur_l205d_l206d IS
    SELECT l20x.business_plan_no,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(4) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(5) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(6) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(7) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(8) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(9) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(10) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(11) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(12) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(13) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(14) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_curr_ym(15) THEN l20x.open_amt ELSE 0 END) AS curr_open_amt_15m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(4) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(5) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(6) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(7) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(8) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(9) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(10) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(11) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(12) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(13) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(14) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_next_ym(15) THEN l20x.open_amt ELSE 0 END) AS next_open_amt_15m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(4) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_04m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(5) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_05m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(6) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_06m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(7) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_07m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(8) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_08m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(9) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_09m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(10) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_10m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(11) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_11m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(12) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_12m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(13) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_13m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(14) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_14m,
           SUM(CASE WHEN l20x.plan_ym = g_target_nex2_ym(15) THEN l20x.open_amt ELSE 0 END) AS nex2_open_amt_15m
      FROM (
             SELECT l205.business_plan_no,
                    TO_CHAR(l206.running_plan_date, 'YYYYMM') AS plan_ym,
                    -- 2016/07/25
                    --CASE
                    --  WHEN l206.approved_amt - l206.ordered_amt > 0 THEN
                    --    l206.approved_amt - l206.ordered_amt
                    --  ELSE
                    --    0
                    --END AS open_amt
                    l206.approved_amt - l206.ordered_amt AS open_amt
               FROM c_l205d l205
              INNER JOIN c_l206d l206
                 ON l206.ccn = l205.ccn
                AND l206.approval_no = l205.approval_no
                AND l206.approved_amt - l206.ordered_amt > 0
              WHERE l205.ccn = g_ccn
                -- 2016/07/25 未使用の判定は稟議ヘッダ単位で実施する
                AND l205.approved_amt - l205.ordered_amt > 0
                AND l205.business_plan_no IN (
                      SELECT l303.business_plan_no
                        FROM c_l303d l303 )
           ) l20x
     GROUP BY l20x.business_plan_no;

  -- [事業計画実績明細情報]に未使用金額を加算
  PROCEDURE ipr_update_l203d_by_open_amt(q_l20xd IN cur_l205d_l206d%ROWTYPE) IS

  BEGIN

    UPDATE c_l203d l203
       SET curr_approved_sum = curr_approved_sum +
                               q_l20xd.curr_open_amt_04m +
                               q_l20xd.curr_open_amt_05m +
                               q_l20xd.curr_open_amt_06m +
                               q_l20xd.curr_open_amt_07m +
                               q_l20xd.curr_open_amt_08m +
                               q_l20xd.curr_open_amt_09m +
                               q_l20xd.curr_open_amt_10m +
                               q_l20xd.curr_open_amt_11m +
                               q_l20xd.curr_open_amt_12m +
                               q_l20xd.curr_open_amt_13m +
                               q_l20xd.curr_open_amt_14m +
                               q_l20xd.curr_open_amt_15m,
           next_approved_sum = next_approved_sum +
                               q_l20xd.next_open_amt_04m +
                               q_l20xd.next_open_amt_05m +
                               q_l20xd.next_open_amt_06m +
                               q_l20xd.next_open_amt_07m +
                               q_l20xd.next_open_amt_08m +
                               q_l20xd.next_open_amt_09m +
                               q_l20xd.next_open_amt_10m +
                               q_l20xd.next_open_amt_11m +
                               q_l20xd.next_open_amt_12m +
                               q_l20xd.next_open_amt_13m +
                               q_l20xd.next_open_amt_14m +
                               q_l20xd.next_open_amt_15m,
           nex2_approved_sum = nex2_approved_sum +
                               q_l20xd.nex2_open_amt_04m +
                               q_l20xd.nex2_open_amt_05m +
                               q_l20xd.nex2_open_amt_06m +
                               q_l20xd.nex2_open_amt_07m +
                               q_l20xd.nex2_open_amt_08m +
                               q_l20xd.nex2_open_amt_09m +
                               q_l20xd.nex2_open_amt_10m +
                               q_l20xd.nex2_open_amt_11m +
                               q_l20xd.nex2_open_amt_12m +
                               q_l20xd.nex2_open_amt_13m +
                               q_l20xd.nex2_open_amt_14m +
                               q_l20xd.nex2_open_amt_15m,
           curr_approved_04m = curr_approved_04m + q_l20xd.curr_open_amt_04m,
           curr_approved_05m = curr_approved_05m + q_l20xd.curr_open_amt_05m,
           curr_approved_06m = curr_approved_06m + q_l20xd.curr_open_amt_06m,
           curr_approved_07m = curr_approved_07m + q_l20xd.curr_open_amt_07m,
           curr_approved_08m = curr_approved_08m + q_l20xd.curr_open_amt_08m,
           curr_approved_09m = curr_approved_09m + q_l20xd.curr_open_amt_09m,
           curr_approved_10m = curr_approved_10m + q_l20xd.curr_open_amt_10m,
           curr_approved_11m = curr_approved_11m + q_l20xd.curr_open_amt_11m,
           curr_approved_12m = curr_approved_12m + q_l20xd.curr_open_amt_12m,
           curr_approved_13m = curr_approved_13m + q_l20xd.curr_open_amt_13m,
           curr_approved_14m = curr_approved_14m + q_l20xd.curr_open_amt_14m,
           curr_approved_15m = curr_approved_15m + q_l20xd.curr_open_amt_15m,
           next_approved_04m = next_approved_04m + q_l20xd.next_open_amt_04m,
           next_approved_05m = next_approved_05m + q_l20xd.next_open_amt_05m,
           next_approved_06m = next_approved_06m + q_l20xd.next_open_amt_06m,
           next_approved_07m = next_approved_07m + q_l20xd.next_open_amt_07m,
           next_approved_08m = next_approved_08m + q_l20xd.next_open_amt_08m,
           next_approved_09m = next_approved_09m + q_l20xd.next_open_amt_09m,
           next_approved_10m = next_approved_10m + q_l20xd.next_open_amt_10m,
           next_approved_11m = next_approved_11m + q_l20xd.next_open_amt_11m,
           next_approved_12m = next_approved_12m + q_l20xd.next_open_amt_12m,
           next_approved_13m = next_approved_13m + q_l20xd.next_open_amt_13m,
           next_approved_14m = next_approved_14m + q_l20xd.next_open_amt_14m,
           next_approved_15m = next_approved_15m + q_l20xd.next_open_amt_15m,
           nex2_approved_04m = nex2_approved_04m + q_l20xd.nex2_open_amt_04m,
           nex2_approved_05m = nex2_approved_05m + q_l20xd.nex2_open_amt_05m,
           nex2_approved_06m = nex2_approved_06m + q_l20xd.nex2_open_amt_06m,
           nex2_approved_07m = nex2_approved_07m + q_l20xd.nex2_open_amt_07m,
           nex2_approved_08m = nex2_approved_08m + q_l20xd.nex2_open_amt_08m,
           nex2_approved_09m = nex2_approved_09m + q_l20xd.nex2_open_amt_09m,
           nex2_approved_10m = nex2_approved_10m + q_l20xd.nex2_open_amt_10m,
           nex2_approved_11m = nex2_approved_11m + q_l20xd.nex2_open_amt_11m,
           nex2_approved_12m = nex2_approved_12m + q_l20xd.nex2_open_amt_12m,
           nex2_approved_13m = nex2_approved_13m + q_l20xd.nex2_open_amt_13m,
           nex2_approved_14m = nex2_approved_14m + q_l20xd.nex2_open_amt_14m,
           nex2_approved_15m = nex2_approved_15m + q_l20xd.nex2_open_amt_15m,
           lock_date         = TRUNC(SYSDATE),
           lock_time         = TO_CHAR(SYSDATE, 'HH24MISS'),
           update_dtm        = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           update_program    = c_program_name,
           update_id         = c_opr_bat
     WHERE l203.ccn = g_ccn
       AND l203.business_plan_no = q_l20xd.business_plan_no
       AND l203.plan_ym = (
             SELECT MAX(l203a.plan_ym)
               FROM c_l203d l203a
              WHERE l203a.ccn = l203.ccn
                AND l203a.business_plan_no = l203.business_plan_no );

  END ipr_update_l203d_by_open_amt;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l203d_by_open_amt';

  -- [稟議決裁ヘッダ情報],[稟議決裁明細情報]から処理対象データを抽出
  FOR rec IN cur_l205d_l206d LOOP

    g_active_info := '[c_l205d,c_l206d] business_plan_no' || rec.business_plan_no;

    -- [事業計画実績明細情報]に未使用金額を加算
    ipr_update_l203d_by_open_amt(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_update_l203d_by_open_amt;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画実績明細情報]に稟議決裁金額総合計を設定
  概要   : 該当事業計画実績明細情報の以前の決裁済金額合計、前年度決裁済金額合計、
           当年度決裁済金額合計、翌年度決裁済金額合計、翌々年度決裁済金額合計を
           合計して、稟議決裁金額総合計として設定する。
  名前   : pr_update_l203d_for_sum
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l203d_for_sum IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l203d_for_sum';

  -- [事業計画実績明細情報]に稟議決裁金額総合計を設定
  UPDATE c_l203d l203
     SET approved_sum   = l203.past_approved_sum +
                          l203.prev_approved_sum +
                          l203.curr_approved_sum +
                          l203.next_approved_sum +
                          l203.nex2_approved_sum,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE l203.ccn = g_ccn
     AND l203.business_plan_no IN (
           SELECT l303.business_plan_no
             FROM c_l303d l303 )
     AND l203.plan_ym = (
           SELECT MAX(l203a.plan_ym)
             FROM c_l203d l203a
            WHERE l203a.ccn = l203.ccn
              AND l203a.business_plan_no = l203.business_plan_no );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_l203d_for_sum;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画発注実績情報]に稟議決裁金額総合計を設定
  概要   : 該当事業計画発注実績情報の以前の発注済金額合計、前年度発注済金額合計、
           当年度発注済金額合計、翌年度発注済金額合計、翌々年度発注済金額合計を
           合計して、稟議決裁金額総合計として設定する。
  名前   : pr_update_l204d_for_sum
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l204d_for_sum IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l204d_for_sum';

  -- [事業計画実績明細情報]に稟議決裁金額総合計を設定
  UPDATE c_l204d l204
     SET ordered_sum    = l204.past_ordered_sum +
                          l204.prev_ordered_sum +
                          l204.curr_ordered_sum +
                          l204.next_ordered_sum +
                          l204.nex2_ordered_sum,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE l204.ccn = g_ccn
     AND l204.business_plan_no IN (
           SELECT l303.business_plan_no
             FROM c_l303d l303 )
     AND l204.plan_ym = (
           SELECT MAX(l204a.plan_ym)
             FROM c_l204d l204a
            WHERE l204a.ccn = l204.ccn
              AND l204a.business_plan_no = l204.business_plan_no );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_l204d_for_sum;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [事業計画実績明細情報]に稟議決裁金額総合計を設定
  概要   : 該当事業計画実績明細情報の以前の検収済金額合計、前年度検収済金額合計、
           当年度検収済金額合計、翌年度検収済金額合計、翌々年度検収済金額合計を
           合計して、稟議決裁金額総合計として設定する。
  名前   : pr_update_l207d_for_sum
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_l207d_for_sum IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_l207d_for_sum';

  -- [事業計画実績明細情報]に稟議決裁金額総合計を設定
  UPDATE c_l207d l207
     SET checked_sum    = l207.past_checked_sum +
                          l207.prev_checked_sum +
                          l207.curr_checked_sum +
                          l207.next_checked_sum +
                          l207.nex2_checked_sum,
         lock_date      = TRUNC(SYSDATE),
         lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         update_program = c_program_name,
         update_id      = c_opr_bat
   WHERE l207.ccn = g_ccn
     AND l207.business_plan_no IN (
           SELECT l303.business_plan_no
             FROM c_l303d l303 )
     AND l207.plan_ym = (
           SELECT MAX(l207a.plan_ym)
             FROM c_l207d l207a
            WHERE l207a.ccn = l207.ccn
              AND l207a.business_plan_no = l207.business_plan_no );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_l207d_for_sum;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 投資予算の発注情報を[投資予算発注情報ワーク]に追加
  概要   : [発注依頼データ変換_投資予算IF],[POヘッダ],[PO明細],[peve受入履歴]等々
           から投資予算の発注情報を抽出し、[投資予算発注情報ワーク]に追加する。
  名前   : pr_add_l302d_from_c221d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l302d_from_c221d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換_投資予算IF],[POヘッダ],[PO明細],[peve受入履歴]等々から処理対象データを抽出
  CURSOR cur_c221d_etc IS
    SELECT ord.order_num,
           ord.mas_loc,
           ord.recv_no,
           ord.item,
           ord.revision,
           ord.item_description,
           ord.reqd_date,
           ord.qty_ord,
           ord.unit_price,
           ord.ord_amt,
           ord.vendor,
           ord.vch_basis_flag,
           ord.rqt_no,
           ord.rqt_file,
           ord.remarks,
           ord.rec_status,
           ord.rec_date,
           ord.buy_qty,
           ord.buy_amt,
           ord.checked_flag,
           ord.checked_date,
           ord.qty_checked,
           ord.checked_amt,
           l205.business_plan_no,
           l205.draft_budget,
           l205.draft_budget_name,
           l205.approval_type,
           l206.approval_no,
           l206.approval_bno,
           l206.subject_name,
           l206.contract_budget,
           l206.contract_budget_name,
           l206.running_plan_date,
           l206.approved_amt,
           l206.ordered_amt,
           l206.checked_amt AS ringi_checked_amt,
           ven.name AS vendor_name,
           a120a.div_dtl_no_name AS approval_type_name,
           a120b.div_dtl_no_name AS vch_basis_flag_name,
           a120c.div_dtl_no_name AS rec_status_name,
           a120d.div_dtl_no_name AS checked_flag_name,
           NVL(assets_no_list.assets_no_list, c_glovia_no) AS assets_no_list
      FROM (
             SELECT c221.ccn,
                    c221.approval_no,
                    c221.approval_bno,
                    po.po_num AS order_num,
                    po.mas_loc,
                    c205.recv_no,
                    po.item,
                    po.revision,
                    c221.ven_item_description AS item_description,
                    po.reqd_date,
                    po.qty_ord,
                    po.unit_price,
                    CEIL(po.qty_ord * po.unit_price) AS ord_amt,
                    hdr.vendor,
                    c221.vch_basis_flag,
--2017/03/13 Mod ST ito 見積依頼番号→見積番号
--                    c221.rqt_no,
--                    c221.rqt_no || c_pdf_ext AS rqt_file,
                    c221.quot_no AS rqt_no,
                    c221.quot_no || c_pdf_ext AS rqt_file,
--                    TRIM(c221.order_no) || c_pdf_ext AS rqt_file,
--2017/03/13 Mod ED ito 見積依頼番号→見積番号
                    c221.remarks,
                    CASE
                      WHEN c205.buy_amt IS NULL OR c205.buy_amt = 0 THEN
                        c_rec_stat_open
                      WHEN c205.buy_amt >= c221.ord_amt THEN
                        c_rec_stat_comp
                      WHEN c205.buy_amt < c221.ord_amt THEN
                        c_rec_stat_part
                      ELSE
                        c_rec_stat_else
                    END AS rec_status,
                    c205.rec_date,
                    c205.buy_qty,
                    c205.buy_amt,
                    c221.checked_flag,
                    c221.checked_date,
                    c221.qty_checked,
                    c221.checked_amt
               FROM c_c221d c221
              INNER JOIN po_hdr hdr
                 ON hdr.ccn = c221.ccn
                AND hdr.po_num = c221.order_no
              INNER JOIN po po
                 ON po.pur_ccn = c221.ccn
                AND po.po_num = c221.order_no
                AND po.po_line = '0001'
         LEFT OUTER JOIN (
                      SELECT c205a.ccn,
                             c205a.mas_loc,
                             c205a.order_num,
                             MAX(c205a.rec_date) AS rec_date,
                             SUM(c205a.buy_qty) AS buy_qty,
                             SUM(c205a.buy_amt) AS buy_amt,
                             MAX(c205a.recv_no) AS recv_no
                        FROM c_c205d c205a
                       GROUP BY c205a.ccn,
                                c205a.mas_loc,
                                c205a.order_num
                    ) c205
                 ON c205.ccn = c221.ccn
                AND c205.mas_loc = c221.mas_loc
                AND c205.order_num = c221.order_no
              WHERE c221.ccn = g_ccn
                AND TO_CHAR(NVL(c221.checked_date, SYSDATE), 'YYYYMM') >= g_previous_start_ym
           ) ord
     INNER JOIN c_l206d l206
        ON l206.ccn = ord.ccn
       AND l206.approval_no = ord.approval_no
       AND l206.approval_bno = ord.approval_bno
     INNER JOIN c_l205d l205
        ON l205.ccn = ord.ccn
       AND l205.approval_no = ord.approval_no
LEFT OUTER JOIN ven_loc ven
        ON ven.vendor = ord.vendor
       AND ven.ven_loc = c_glovia_null_string
LEFT OUTER JOIN c_a120d a120a
        ON a120a.ccn = l205.ccn
       AND a120a.div_no = 'L00005'
       AND a120a.div_dtl_no = l205.approval_type
LEFT OUTER JOIN c_a120d a120b
        ON a120b.ccn = ord.ccn
       AND a120b.div_no = 'L00010'
       AND a120b.div_dtl_no = ord.vch_basis_flag
LEFT OUTER JOIN c_a120d a120c
        ON a120c.ccn = ord.ccn
       AND a120c.div_no = 'L00032'
       AND a120c.div_dtl_no = ord.rec_status
LEFT OUTER JOIN c_a120d a120d
        ON a120d.ccn = ord.ccn
       AND a120d.div_no = 'L00032'
       AND a120d.div_dtl_no = ord.checked_flag
LEFT OUTER JOIN
        (
        SELECT
         order_no
        ,  MAX(CASE WHEN rn = '0' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '1' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '2' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '3' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '4' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '5' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '6' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '7' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '8' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn = '9' THEN assets_no || ';' ELSE '' END )
        || MAX(CASE WHEN rn ='10' THEN assets_no || ';' ELSE '' END ) AS assets_no_list
        FROM
                (
                SELECT
                    c_c221d.order_no
                   ,CASE WHEN (c_c221d.assets_no || c_c221d.assets_revision) = (c_l208d.assets_no || c_l208d.revision) THEN
                        c_c221d.assets_no || '-' || c_c221d.assets_revision
                    ELSE
                        CASE WHEN TRIM(c_l208d.assets_no) IS NULL THEN
                            c_c221d.assets_no || '-' || c_c221d.assets_revision
                        ELSE
                            CASE WHEN TRIM(c_c221d.assets_no) IS NULL THEN
                                c_l208d.assets_no || '-' || c_l208d.revision
                            ELSE
                                c_c221d.assets_no || '-' || c_c221d.assets_revision || ';' || c_l208d.assets_no || '-' || c_l208d.revision
                            END
                        END
                    END AS ASSETS_NO
                   ,ROW_NUMBER() OVER (PARTITION BY c_c221d.order_no ORDER BY c_c221d.assets_no) AS rn
                FROM
                    c_c221d
                LEFT OUTER JOIN c_l208d
                 ON c_c221d.ccn = c_l208d.ccn
                AND c_c221d.order_no = c_l208d.order_no
                WHERE
                    c_c221d.ccn              = g_ccn
                AND TO_CHAR(NVL(c_c221d.checked_date, SYSDATE), 'YYYYMM') >= g_previous_start_ym
                AND (   TRIM(c_c221d.assets_no) IS NOT NULL
                     OR TRIM(c_l208d.assets_no) IS NOT NULL
                    )
                )
        GROUP BY
            order_no
        ) assets_no_list
        ON g_ccn = ord.ccn
       AND assets_no_list.order_no = ord.order_num;

  -- 投資予算の発注情報を[投資予算発注情報ワーク]に追加
  PROCEDURE ipr_add_l302d_from_c221d(q_ord IN cur_c221d_etc%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l302d (
           ccn,
           business_plan_no,
           draft_budget,
           draft_budget_name,
           approval_type,
           approval_type_name,
           approval_no,
           approval_bno,
           subject_name,
           contract_budget,
           contract_budget_name,
           running_plan_date,
           approved_amt,
           ordered_amt,
           ringi_checked_amt,
           order_type,
           order_num,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           item,
           revision,
           item_description,
           reqd_date,
           qty_ord,
           unit_price,
           ord_amt,
           vendor,
           vendor_name,
           vch_basis_flag,
           vch_basis_flag_name,
           rqt_no,
           rqt_file,
           remarks,
           rec_status,
           rec_status_name,
           rec_date,
           buy_qty,
           buy_amt,
           checked_flag,
           checked_flag_name,
           checked_date,
           qty_checked,
           checked_amt,
           assets_no_list,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_ord.business_plan_no,                         -- 事業計画番号
           q_ord.draft_budget,                             -- 起案予算単位
           q_ord.draft_budget_name,                        -- 起案予算単位名称
           q_ord.approval_type,                            -- 稟議種別
           q_ord.approval_type_name,                       -- 稟議種別名称
           q_ord.approval_no,                              -- 稟議決裁番号
           q_ord.approval_bno,                             -- 稟議枝番
           q_ord.subject_name,                             -- 案件名称
           q_ord.contract_budget,                          -- 発注予算単位
           q_ord.contract_budget_name,                     -- 発注予算単位名称
           q_ord.running_plan_date,                        -- 稼働予定日
           q_ord.approved_amt,                             -- 稟議決裁金額
           q_ord.ordered_amt,                              -- 発注済金額
           q_ord.ringi_checked_amt,                        -- 検収済金額
           c_order_type_invbud,                            -- 伝票種別
           q_ord.order_num,                                -- 伝票番号
           q_ord.mas_loc,                                  -- マスタLOC
           q_ord.recv_no,                                  -- 受入No
           NULL,                                           -- 入出庫履歴No
           NULL,                                           -- 移動チケット番号
           q_ord.item,                                     -- 品番
           q_ord.revision,                                 -- 版数
           q_ord.item_description,                         -- 品名
           q_ord.reqd_date,                                -- 納期
           q_ord.qty_ord,                                  -- オーダ数量
           q_ord.unit_price,                               -- 単価
           q_ord.ord_amt,                                  -- 伝票金額
           q_ord.vendor,                                   -- 仕入先コード
           q_ord.vendor_name,                              -- 仕入先名称
           q_ord.vch_basis_flag,                           -- 検収基準
           q_ord.vch_basis_flag_name,                      -- 検収基準名称
           q_ord.rqt_no,                                   -- 見積番号
           q_ord.rqt_file,                                 -- 見積添付ファイル
           q_ord.remarks,                                  -- 特記事項
           q_ord.rec_status,                               -- 受入状態
           q_ord.rec_status_name,                          -- 受入状態名称
           q_ord.rec_date,                                 -- 受入日
           q_ord.buy_qty,                                  -- 受入数
           q_ord.buy_amt,                                  -- 受入金額
           q_ord.checked_flag,                             -- 検収状況
           q_ord.checked_flag_name,                        -- 検収状況名称
           q_ord.checked_date,                             -- 検収実績日（最終）
           q_ord.qty_checked,                              -- 検収数量
           q_ord.checked_amt,                              -- 検収金額
           q_ord.assets_no_list,                           -- WF連携固定資産番号リスト
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l302d_count := g_add_l302d_count + 1;

  END ipr_add_l302d_from_c221d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l302d_from_c221d';

  -- [発注依頼データ変換_投資予算IF],[POヘッダ],[PO明細],[peve受入履歴]等々から処理対象データを抽出
  FOR rec IN cur_c221d_etc LOOP

    g_active_info := '[c_c221d,etc] mas_loc=' || rec.mas_loc || '/order_num=' || rec.order_num ||
        '/business_plan_no=' || rec.business_plan_no || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno;

    -- 投資予算の発注情報を[投資予算発注情報ワーク]に追加
    ipr_add_l302d_from_c221d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l302d_from_c221d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 購入実績入力情報を発注情報として[投資予算発注情報ワーク]に追加
  概要   : [peve受入履歴]等から購入実績入力情報を抽出し、発注情報として
           [投資予算発注情報ワーク]に追加する。
  名前   : pr_add_l302d_from_c205d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l302d_from_c205d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [peve受入履歴]等から処理対象データを抽出
  CURSOR cur_c205d_etc IS
    SELECT ord.mas_loc,
           ord.recv_no,
           ord.item,
           ord.revision,
           ord.item_description,
           ord.reqd_date,
           ord.unit_price,
           ord.vendor,
           ord.rec_date,
           ord.buy_qty,
           ord.buy_amt,
           ord.remarks,
           l205.business_plan_no,
           l205.draft_budget,
           l205.draft_budget_name,
           l205.approval_type,
           l206.approval_no,
           l206.approval_bno,
           l206.subject_name,
           l206.contract_budget,
           l206.contract_budget_name,
           l206.running_plan_date,
           l206.approved_amt,
           l206.ordered_amt,
           l206.checked_amt AS ringi_checked_amt,
           ven.name AS vendor_name,
           a120a.div_dtl_no_name AS approval_type_name,
           a120b.div_dtl_no_name AS rec_status_name,
           a120c.div_dtl_no_name AS checked_flag_name
      FROM (
             SELECT c205.ccn,
                    SUBSTR(c205.user_alpha3, 21, 7) AS approval_no,
                    SUBSTR(c205.user_alpha3, 28, 3) AS approval_bno,
                    c205.mas_loc,
                    c205.recv_no,
                    c205.item,
                    c205.revision,
                    itm.description AS item_description,
                    c205.reqd_date,
                    c205.buy_unit_price AS unit_price,
                    c205.vendor,
                    c205.rec_date,
                    CASE
                      WHEN c205.reason IN ( 'A208', 'F002' ) THEN
                        c205.buy_qty * (-1)
                      ELSE
                        c205.buy_qty
                    END AS buy_qty,
                    CASE
                      WHEN c205.reason IN ( 'A208', 'F002' ) THEN
                        c205.buy_amt * (-1)
                      ELSE
                        c205.buy_amt
                    END AS buy_amt,
                    SUBSTRB(c205.note, 1, 50) AS remarks
               FROM c_c205d c205
              INNER JOIN item itm
                 ON itm.item = c205.item
                AND itm.revision = c205.revision
              WHERE c205.ccn = g_ccn
                AND c205.reason IN ( 'A208', 'A304', 'F001', 'F002' )   -- 固定資産関連
                AND TO_CHAR(c205.rec_date, 'YYYYMM') >= g_previous_start_ym
                AND TRIM(SUBSTR(c205.user_alpha1, 1, 2)) IS NULL  -- W/F連携でない
                AND LENGTH(c205.user_alpha3) = 30   -- 決裁番号あり
           ) ord
     INNER JOIN c_l206d l206
        ON l206.ccn = ord.ccn
       AND l206.approval_no = ord.approval_no
       AND l206.approval_bno = ord.approval_bno
     INNER JOIN c_l205d l205
        ON l205.ccn = ord.ccn
       AND l205.approval_no = ord.approval_no
LEFT OUTER JOIN ven_loc ven
        ON ven.vendor = ord.vendor
       AND ven.ven_loc = c_glovia_null_string
LEFT OUTER JOIN c_a120d a120a
        ON a120a.ccn = l205.ccn
       AND a120a.div_no = 'L00005'
       AND a120a.div_dtl_no = l205.approval_type
LEFT OUTER JOIN c_a120d a120b
        ON a120b.ccn = ord.ccn
       AND a120b.div_no = 'L00032'
       AND a120b.div_dtl_no = c_rec_stat_none
LEFT OUTER JOIN c_a120d a120c
        ON a120c.ccn = ord.ccn
       AND a120c.div_no = 'L00032'
       AND a120c.div_dtl_no = c_checked_flag_none;

  -- 購入実績入力情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE ipr_add_l302d_from_c205d(q_ord IN cur_c205d_etc%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l302d (
           ccn,
           business_plan_no,
           draft_budget,
           draft_budget_name,
           approval_type,
           approval_type_name,
           approval_no,
           approval_bno,
           subject_name,
           contract_budget,
           contract_budget_name,
           running_plan_date,
           approved_amt,
           ordered_amt,
           ringi_checked_amt,
           order_type,
           order_num,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           item,
           revision,
           item_description,
           reqd_date,
           qty_ord,
           unit_price,
           ord_amt,
           vendor,
           vendor_name,
           vch_basis_flag,
           vch_basis_flag_name,
           rqt_no,
           rqt_file,
           remarks,
           rec_status,
           rec_status_name,
           rec_date,
           buy_qty,
           buy_amt,
           checked_flag,
           checked_flag_name,
           checked_date,
           qty_checked,
           checked_amt,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_ord.business_plan_no,                         -- 事業計画番号
           q_ord.draft_budget,                             -- 起案予算単位
           q_ord.draft_budget_name,                        -- 起案予算単位名称
           q_ord.approval_type,                            -- 稟議種別
           q_ord.approval_type_name,                       -- 稟議種別名称
           q_ord.approval_no,                              -- 稟議決裁番号
           q_ord.approval_bno,                             -- 稟議枝番
           q_ord.subject_name,                             -- 案件名称
           q_ord.contract_budget,                          -- 発注予算単位
           q_ord.contract_budget_name,                     -- 発注予算単位名称
           q_ord.running_plan_date,                        -- 稼働予定日
           q_ord.approved_amt,                             -- 稟議決裁金額
           q_ord.ordered_amt,                              -- 発注済金額
           q_ord.ringi_checked_amt,                        -- 検収済金額
           c_order_type_purdin,                            -- 伝票種別
           q_ord.recv_no,                                  -- 伝票番号
           q_ord.mas_loc,                                  -- マスタLOC
           q_ord.recv_no,                                  -- 受入No
           NULL,                                           -- 入出庫履歴No
           NULL,                                           -- 移動チケット番号
           q_ord.item,                                     -- 品番
           q_ord.revision,                                 -- 版数
--           q_ord.item_description,                         -- 品名
           q_ord.remarks,                                  -- 品名
           q_ord.reqd_date,                                -- 納期
           q_ord.buy_qty,                                  -- オーダ数量
           q_ord.unit_price,                               -- 単価
           q_ord.buy_amt,                                  -- 伝票金額
           q_ord.vendor,                                   -- 仕入先コード
           q_ord.vendor_name,                              -- 仕入先名称
           NULL,                                           -- 検収基準
           NULL,                                           -- 検収基準名称
           NULL,                                           -- 見積番号
           NULL,                                           -- 見積添付ファイル
--           q_ord.remarks,                                  -- 特記事項
           q_ord.item_description,                         -- 特記事項
           c_rec_stat_none,                                -- 受入状態
           q_ord.rec_status_name,                          -- 受入状態名称
           q_ord.rec_date,                                 -- 受入日
           q_ord.buy_qty,                                  -- 受入数
           q_ord.buy_amt,                                  -- 受入金額
           c_checked_flag_none,                            -- 検収状況
           q_ord.checked_flag_name,                        -- 検収状況名称
           NULL,                                           -- 検収実績日（最終）
           NULL,                                           -- 検収数量
           NULL,                                           -- 検収金額
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l302d_count := g_add_l302d_count + 1;

  END ipr_add_l302d_from_c205d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l302d_from_c205d';

  -- [peve受入履歴]等から処理対象データを抽出
  FOR rec IN cur_c205d_etc LOOP

    g_active_info := '[c_c205d,etc] mas_loc=' || rec.mas_loc || '/recv_no=' || rec.recv_no ||
        '/business_plan_no=' || rec.business_plan_no || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno;

    -- 購入実績入力情報を発注情報として[投資予算発注情報ワーク]に追加
    ipr_add_l302d_from_c205d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l302d_from_c205d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 振替実績情報を発注情報として[投資予算発注情報ワーク]に追加
  概要   : [peve入出庫履歴]等から振替実績情報を抽出し、発注情報として
           [投資予算発注情報ワーク]に追加する。
  名前   : pr_add_l302d_from_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l302d_from_c206d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [peve入出庫履歴]等から処理対象データを抽出
  CURSOR cur_c206d_etc IS
    SELECT ord.mas_loc,
           ord.rec_iss_no,
           ord.move_tkt_num,
           ord.item,
           ord.revision,
           ord.item_description,
           ord.unit_price,
           ord.vendor,
           ord.rec_date,
           ord.buy_qty,
           ord.buy_amt,
           ord.remarks,
           l205.business_plan_no,
           l205.draft_budget,
           l205.draft_budget_name,
           l205.approval_type,
           l206.approval_no,
           l206.approval_bno,
           l206.subject_name,
           l206.contract_budget,
           l206.contract_budget_name,
           l206.running_plan_date,
           l206.approved_amt,
           l206.ordered_amt,
           l206.checked_amt AS ringi_checked_amt,
           ven.name AS vendor_name,
           a120a.div_dtl_no_name AS approval_type_name,
           a120b.div_dtl_no_name AS rec_status_name,
           a120c.div_dtl_no_name AS checked_flag_name
      FROM (
             SELECT c206.ccn,
                    SUBSTR(c206.user_alpha3, 1, 7) AS approval_no,
                    SUBSTR(c206.user_alpha3, 8, 3) AS approval_bno,
                    c206.mas_loc,
                    c206.rec_iss_no,
                    c206.move_tkt_num,
                    c206.item,
                    c206.revision,
                    itm.description AS item_description,
                    NVL(f103.sum_va_cost20, 0) * C_X9110Q.fn_get_um_scalar(c206.buy_um, c206.stock_um) AS unit_price,
                    c206.vendor,
                    c206.posting_date AS rec_date,
                    CASE
                      WHEN c206.reason LIKE 'B1%' THEN
                        c206.buy_qty * (-1)
                      ELSE
                        c206.buy_qty
                    END AS buy_qty,
                    CASE
                      WHEN c206.reason LIKE 'B1%' THEN
                        CEIL(c206.stock_qty * NVL(f103.sum_va_cost20, 0) * (-1))
                      ELSE
                        CEIL(c206.stock_qty * NVL(f103.sum_va_cost20, 0))
                    END AS buy_amt,
                    SUBSTRB(c206.note, 1, 50) AS remarks
               FROM c_c206d c206
              INNER JOIN item itm
                 ON itm.item = c206.item
                AND itm.revision = c206.revision
         LEFT OUTER JOIN c_f103d f103
                 ON f103.ccn = c206.ccn
                AND f103.item = c206.item
                AND f103.revision = c206.revision
                AND ( ( f103.cost_asof <= c206.posting_date
                    AND f103.bcr_type = c_bcr_type_std )
                  OR  ( f103.cost_asof > c206.posting_date
                    AND f103.bcr_type = c_bcr_type_prv ) )
              WHERE c206.ccn = g_ccn
                AND TO_CHAR(c206.posting_date, 'YYYYMM') >= g_previous_start_ym
                AND ( NVL(SUBSTR(c206.user_alpha1, 2, 1), c_glovia_no) = c_glovia_yes   -- 振替W/F連携
                  OR  ( NVL(SUBSTR(c206.user_alpha1, 2, 1), c_glovia_no) = c_glovia_no  -- それ以外で振替消費/取消
                    AND ( c206.reason LIKE 'B1%'
                      OR  c206.reason LIKE 'B2%' ) ) )
                AND LENGTH(c206.user_alpha3) >= 10  -- 決裁番号あり
           ) ord
     INNER JOIN c_l206d l206
        ON l206.ccn = ord.ccn
       AND l206.approval_no = ord.approval_no
       AND l206.approval_bno = ord.approval_bno
     INNER JOIN c_l205d l205
        ON l205.ccn = ord.ccn
       AND l205.approval_no = ord.approval_no
LEFT OUTER JOIN ven_loc ven
        ON ven.vendor = ord.vendor
       AND ven.ven_loc = c_glovia_null_string
LEFT OUTER JOIN c_a120d a120a
        ON a120a.ccn = l205.ccn
       AND a120a.div_dtl_no = l205.approval_type
       AND a120a.div_no = 'L00005'
LEFT OUTER JOIN c_a120d a120b
        ON a120b.ccn = ord.ccn
       AND a120b.div_dtl_no = c_rec_stat_none
       AND a120b.div_no = 'L00032'
LEFT OUTER JOIN c_a120d a120c
        ON a120c.ccn = ord.ccn
       AND a120c.div_dtl_no = c_checked_flag_none
       AND a120c.div_no = 'L00032';

  -- 振替実績情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE ipr_add_l302d_from_c206d(q_ord IN cur_c206d_etc%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l302d (
           ccn,
           business_plan_no,
           draft_budget,
           draft_budget_name,
           approval_type,
           approval_type_name,
           approval_no,
           approval_bno,
           subject_name,
           contract_budget,
           contract_budget_name,
           running_plan_date,
           approved_amt,
           ordered_amt,
           ringi_checked_amt,
           order_type,
           order_num,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           item,
           revision,
           item_description,
           reqd_date,
           qty_ord,
           unit_price,
           ord_amt,
           vendor,
           vendor_name,
           vch_basis_flag,
           vch_basis_flag_name,
           rqt_no,
           rqt_file,
           remarks,
           rec_status,
           rec_status_name,
           rec_date,
           buy_qty,
           buy_amt,
           checked_flag,
           checked_flag_name,
           checked_date,
           qty_checked,
           checked_amt,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_ord.business_plan_no,                         -- 事業計画番号
           q_ord.draft_budget,                             -- 起案予算単位
           q_ord.draft_budget_name,                        -- 起案予算単位名称
           q_ord.approval_type,                            -- 稟議種別
           q_ord.approval_type_name,                       -- 稟議種別名称
           q_ord.approval_no,                              -- 稟議決裁番号
           q_ord.approval_bno,                             -- 稟議枝番
           q_ord.subject_name,                             -- 案件名称
           q_ord.contract_budget,                          -- 発注予算単位
           q_ord.contract_budget_name,                     -- 発注予算単位名称
           q_ord.running_plan_date,                        -- 稼働予定日
           q_ord.approved_amt,                             -- 稟議決裁金額
           q_ord.ordered_amt,                              -- 発注済金額
           q_ord.ringi_checked_amt,                        -- 検収済金額
           c_order_type_xfr,                               -- 伝票種別
           q_ord.rec_iss_no,                               -- 伝票番号
           q_ord.mas_loc,                                  -- マスタLOC
           NULL,                                           -- 受入No
           q_ord.rec_iss_no,                               -- 入出庫履歴No
           q_ord.move_tkt_num,                             -- 移動チケット番号
           q_ord.item,                                     -- 品番
           q_ord.revision,                                 -- 版数
           q_ord.item_description,                         -- 品名
           NULL,                                           -- 納期
           q_ord.buy_qty,                                  -- オーダ数量
           q_ord.unit_price,                               -- 単価
           q_ord.buy_amt,                                  -- 伝票金額
           q_ord.vendor,                                   -- 仕入先コード
           q_ord.vendor_name,                              -- 仕入先名称
           NULL,                                           -- 検収基準
           NULL,                                           -- 検収基準名称
           NULL,                                           -- 見積番号
           NULL,                                           -- 見積添付ファイル
           q_ord.remarks,                                  -- 特記事項
           c_rec_stat_none,                                -- 受入状態
           q_ord.rec_status_name,                          -- 受入状態名称
           q_ord.rec_date,                                 -- 受入日
           q_ord.buy_qty,                                  -- 受入数
           q_ord.buy_amt,                                  -- 受入金額
           c_checked_flag_none,                            -- 検収状況
           q_ord.checked_flag_name,                        -- 検収状況名称
           NULL,                                           -- 検収実績日（最終）
           NULL,                                           -- 検収数量
           NULL,                                           -- 検収金額
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l302d_count := g_add_l302d_count + 1;

  END ipr_add_l302d_from_c206d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l302d_from_c206d';

  -- [peve入出庫履歴]等から処理対象データを抽出
  FOR rec IN cur_c206d_etc LOOP

    g_active_info := '[c_c206d,etc] mas_loc=' || rec.mas_loc || '/rec_iss_no=' || rec.rec_iss_no ||
        '/move_tkt_num=' || rec.move_tkt_num || '/business_plan_no=' || rec.business_plan_no ||
        '/approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno;

    -- 振替実績情報を発注情報として[投資予算発注情報ワーク]に追加
    ipr_add_l302d_from_c206d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l302d_from_c206d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 移行データの検収実績情報を発注情報として[投資予算発注情報ワーク]に追加
  概要   : [検収実績]等から移行データの検収実績情報を抽出し、発注情報として
           [投資予算発注情報ワーク]に追加する。
  名前   : pr_add_l302d_from_l212d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l302d_from_l212d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [検収実績]等から処理対象データを抽出
  CURSOR cur_l212d_etc IS
    SELECT ord.order_no,
           ord.description,
           ord.rec_date,
           ord.buy_amt,
           ord.remarks,
           l205.business_plan_no,
           l205.draft_budget,
           l205.draft_budget_name,
           l205.approval_type,
           l206.approval_no,
           l206.approval_bno,
           l206.subject_name,
           l206.contract_budget,
           l206.contract_budget_name,
           l206.running_plan_date,
           l206.approved_amt,
           l206.ordered_amt,
           l206.checked_amt AS ringi_checked_amt,
           a120a.div_dtl_no_name AS approval_type_name,
           a120b.div_dtl_no_name AS rec_status_name,
           a120c.div_dtl_no_name AS checked_flag_name
      FROM (
             SELECT l212.ccn,
                    l212.order_no,
                    l212.description,
                    l212.main_approval_no AS approval_no,
                    l212.approval_bno AS approval_bno,
                    l212.checked_date AS rec_date,
                    l212.checked_amt AS buy_amt,
                    l212.remarks
               FROM c_l212d l212
              WHERE l212.ccn = g_ccn
                AND l212.checked_type = '2'             -- 移行データ
--                AND TO_CHAR(l212.checked_date, 'YYYYMM') >= g_previous_start_ym
                AND LENGTH(l212.main_approval_no) = 7   -- 決裁番号指定あり
                AND LENGTH(l212.approval_bno) = 3       -- 稟議枝番指定あり
           ) ord
     INNER JOIN c_l206d l206
        ON l206.ccn = ord.ccn
       AND l206.approval_no = ord.approval_no
       AND l206.approval_bno = ord.approval_bno
     INNER JOIN c_l205d l205
        ON l205.ccn = ord.ccn
       AND l205.approval_no = ord.approval_no
LEFT OUTER JOIN c_a120d a120a
        ON a120a.ccn = l205.ccn
       AND a120a.div_dtl_no = l205.approval_type
       AND a120a.div_no = 'L00005'
LEFT OUTER JOIN c_a120d a120b
        ON a120b.ccn = ord.ccn
       AND a120b.div_dtl_no = c_rec_stat_none
       AND a120b.div_no = 'L00032'
LEFT OUTER JOIN c_a120d a120c
        ON a120c.ccn = ord.ccn
       AND a120c.div_dtl_no = c_checked_flag_none
       AND a120c.div_no = 'L00032';

  -- 移行データの検収実績情報を発注情報として[投資予算発注情報ワーク]に追加
  PROCEDURE ipr_add_l302d_from_l212d(q_ord IN cur_l212d_etc%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l302d (
           ccn,
           business_plan_no,
           draft_budget,
           draft_budget_name,
           approval_type,
           approval_type_name,
           approval_no,
           approval_bno,
           subject_name,
           contract_budget,
           contract_budget_name,
           running_plan_date,
           approved_amt,
           ordered_amt,
           ringi_checked_amt,
           order_type,
           order_num,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           item,
           revision,
           item_description,
           reqd_date,
           qty_ord,
           unit_price,
           ord_amt,
           vendor,
           vendor_name,
           vch_basis_flag,
           vch_basis_flag_name,
           rqt_no,
           rqt_file,
           remarks,
           rec_status,
           rec_status_name,
           rec_date,
           buy_qty,
           buy_amt,
           checked_flag,
           checked_flag_name,
           checked_date,
           qty_checked,
           checked_amt,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_ord.business_plan_no,                         -- 事業計画番号
           q_ord.draft_budget,                             -- 起案予算単位
           q_ord.draft_budget_name,                        -- 起案予算単位名称
           q_ord.approval_type,                            -- 稟議種別
           q_ord.approval_type_name,                       -- 稟議種別名称
           q_ord.approval_no,                              -- 稟議決裁番号
           q_ord.approval_bno,                             -- 稟議枝番
           q_ord.subject_name,                             -- 案件名称
           q_ord.contract_budget,                          -- 発注予算単位
           q_ord.contract_budget_name,                     -- 発注予算単位名称
           q_ord.running_plan_date,                        -- 稼働予定日
           q_ord.approved_amt,                             -- 稟議決裁金額
           q_ord.ordered_amt,                              -- 発注済金額
           q_ord.ringi_checked_amt,                        -- 検収済金額
           c_order_type_migdata,                           -- 伝票種別
           q_ord.order_no,                                 -- 伝票番号
           NULL,                                           -- マスタLOC
           NULL,                                           -- 受入No
           NULL,                                           -- 入出庫履歴No
           NULL,                                           -- 移動チケット番号
           NULL,                                           -- 品番
           NULL,                                           -- 版数
           q_ord.description,                              -- 品名
           NULL,                                           -- 納期
           NULL,                                           -- オーダ数量
           NULL,                                           -- 単価
           q_ord.buy_amt,                                  -- 伝票金額
           NULL,                                           -- 仕入先コード
           NULL,                                           -- 仕入先名称
           NULL,                                           -- 検収基準
           NULL,                                           -- 検収基準名称
           NULL,                                           -- 見積番号
           NULL,                                           -- 見積添付ファイル
           q_ord.remarks,                                  -- 特記事項
           c_rec_stat_none,                                -- 受入状態
           q_ord.rec_status_name,                          -- 受入状態名称
           q_ord.rec_date,                                 -- 受入日
           NULL,                                           -- 受入数
           q_ord.buy_amt,                                  -- 受入金額
           c_checked_flag_none,                            -- 検収状況
           q_ord.checked_flag_name,                        -- 検収状況名称
           NULL,                                           -- 検収実績日（最終）
           NULL,                                           -- 検収数量
           q_ord.buy_amt,                                  -- 検収金額
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l302d_count := g_add_l302d_count + 1;

  END ipr_add_l302d_from_l212d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l302d_from_l212d';

  -- [検収実績]等から処理対象データを抽出
  FOR rec IN cur_l212d_etc LOOP

    g_active_info := '[c_l212d,etc] order_no=' || rec.order_no || '/business_plan_no=' || rec.business_plan_no ||
        '/approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno;

    -- 移行データの検収実績情報を発注情報として[投資予算発注情報ワーク]に追加
    ipr_add_l302d_from_l212d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l302d_from_l212d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 手書伝票の発注情報を[投資予算発注情報ワーク]に追加
  概要   : [発注依頼データ変換IF],[POヘッダ],[PO明細],[peve受入履歴]等々から
           手書伝票の発注情報を抽出し、[投資予算発注情報ワーク]に追加する。
  名前   : pr_add_l302d_from_c218d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l302d_from_c218d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [発注依頼データ変換IF],[POヘッダ],[PO明細],[peve受入履歴]等々から処理対象データを抽出
  CURSOR cur_c218d_etc IS
    SELECT ord.order_num,
           ord.mas_loc,
           ord.recv_no,
           ord.item,
           ord.revision,
           ord.item_description,
           ord.reqd_date,
           ord.qty_ord,
           ord.unit_price,
           ord.ord_amt,
           ord.vendor,
           ord.remarks,
           ord.rec_status,
           ord.rec_date,
           ord.buy_qty,
           ord.buy_amt,
           l205.business_plan_no,
           l205.draft_budget,
           l205.draft_budget_name,
           l205.approval_type,
           l206.approval_no,
           l206.approval_bno,
           l206.subject_name,
           l206.contract_budget,
           l206.contract_budget_name,
           l206.running_plan_date,
           l206.approved_amt,
           l206.ordered_amt,
           l206.checked_amt AS ringi_checked_amt,
           ven.name AS vendor_name,
           a120a.div_dtl_no_name AS approval_type_name,
           a120b.div_dtl_no_name AS rec_status_name,
           a120c.div_dtl_no_name AS checked_flag_name
      FROM (
             SELECT c218.ccn,
                    SUBSTR(c218.approval_no, 1, 7) AS approval_no,
                    SUBSTR(c218.approval_no, 8, 3) AS approval_bno,
                    po.po_num AS order_num,
                    po.mas_loc,
                    c205.recv_no,
                    po.item,
                    po.revision,
                    c218.ven_item_description AS item_description,
                    po.reqd_date,
                    po.qty_ord,
                    po.unit_price,
                    CEIL(po.qty_ord * po.unit_price) AS ord_amt,
                    hdr.vendor,
                    c218.remarks,
                    CASE
                      WHEN c205.buy_amt IS NULL OR c205.buy_amt = 0 THEN
                        c_rec_stat_open
                      WHEN c205.buy_amt = c218.ord_amt THEN
                        c_rec_stat_comp
                      WHEN c205.buy_amt < c218.ord_amt THEN
                        c_rec_stat_part
                      ELSE
                        c_rec_stat_else
                    END AS rec_status,
                    c205.rec_date,
                    c205.buy_qty,
                    c205.buy_amt
               FROM c_c218d c218
              INNER JOIN po_hdr hdr
                 ON hdr.ccn = c218.ccn
                AND hdr.po_num = c218.order_no
              INNER JOIN po po
                 ON po.pur_ccn = c218.ccn
                AND po.po_num = c218.order_no
                AND po.po_line = '0001'
         LEFT OUTER JOIN (
                      SELECT c205a.ccn,
                             c205a.mas_loc,
                             c205a.order_num,
                             MAX(c205a.rec_date) AS rec_date,
                             SUM(c205a.buy_qty) AS buy_qty,
                             SUM(c205a.buy_amt) AS buy_amt,
                             MAX(c205a.recv_no) AS recv_no
                        FROM c_c205d c205a
                       GROUP BY c205a.ccn,
                                c205a.mas_loc,
                                c205a.order_num
                    ) c205
                 ON c205.ccn = c218.ccn
                AND c205.mas_loc = c218.mas_loc
                AND c205.order_num = c218.order_no
              WHERE c218.ccn = g_ccn
                AND TO_CHAR(NVL(c205.rec_date, SYSDATE), 'YYYYMM') >= g_previous_start_ym
           ) ord
     INNER JOIN c_l206d l206
        ON l206.ccn = ord.ccn
       AND l206.approval_no = ord.approval_no
       AND l206.approval_bno = ord.approval_bno
     INNER JOIN c_l205d l205
        ON l205.ccn = ord.ccn
       AND l205.approval_no = ord.approval_no
LEFT OUTER JOIN ven_loc ven
        ON ven.vendor = ord.vendor
       AND ven.ven_loc = c_glovia_null_string
LEFT OUTER JOIN c_a120d a120a
        ON a120a.ccn = l205.ccn
       AND a120a.div_dtl_no = l205.approval_type
       AND a120a.div_no = 'L00005'
LEFT OUTER JOIN c_a120d a120b
        ON a120b.ccn = ord.ccn
       AND a120b.div_dtl_no = ord.rec_status
       AND a120b.div_no = 'L00032'
LEFT OUTER JOIN c_a120d a120c
        ON a120c.ccn = ord.ccn
       AND a120c.div_dtl_no = c_checked_flag_none
       AND a120c.div_no = 'L00032';

  -- 手書伝票の発注情報を[投資予算発注情報ワーク]に追加
  PROCEDURE ipr_add_l302d_from_c218d(q_ord IN cur_c218d_etc%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l302d (
           ccn,
           business_plan_no,
           draft_budget,
           draft_budget_name,
           approval_type,
           approval_type_name,
           approval_no,
           approval_bno,
           subject_name,
           contract_budget,
           contract_budget_name,
           running_plan_date,
           approved_amt,
           ordered_amt,
           ringi_checked_amt,
           order_type,
           order_num,
           mas_loc,
           recv_no,
           rec_iss_no,
           move_tkt_num,
           item,
           revision,
           item_description,
           reqd_date,
           qty_ord,
           unit_price,
           ord_amt,
           vendor,
           vendor_name,
           vch_basis_flag,
           vch_basis_flag_name,
           rqt_no,
           rqt_file,
           remarks,
           rec_status,
           rec_status_name,
           rec_date,
           buy_qty,
           buy_amt,
           checked_flag,
           checked_flag_name,
           checked_date,
           qty_checked,
           checked_amt,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           q_ord.business_plan_no,                         -- 事業計画番号
           q_ord.draft_budget,                             -- 起案予算単位
           q_ord.draft_budget_name,                        -- 起案予算単位名称
           q_ord.approval_type,                            -- 稟議種別
           q_ord.approval_type_name,                       -- 稟議種別名称
           q_ord.approval_no,                              -- 稟議決裁番号
           q_ord.approval_bno,                             -- 稟議枝番
           q_ord.subject_name,                             -- 案件名称
           q_ord.contract_budget,                          -- 発注予算単位
           q_ord.contract_budget_name,                     -- 発注予算単位名称
           q_ord.running_plan_date,                        -- 稼働予定日
           q_ord.approved_amt,                             -- 稟議決裁金額
           q_ord.ordered_amt,                              -- 発注済金額
           q_ord.ringi_checked_amt,                        -- 検収済金額
           c_order_type_tegaki,                            -- 伝票種別
           q_ord.order_num,                                -- 伝票番号
           q_ord.mas_loc,                                  -- マスタLOC
           q_ord.recv_no,                                  -- 受入No
           NULL,                                           -- 入出庫履歴No
           NULL,                                           -- 移動チケット番号
           q_ord.item,                                     -- 品番
           q_ord.revision,                                 -- 版数
           q_ord.item_description,                         -- 品名
           q_ord.reqd_date,                                -- 納期
           q_ord.qty_ord,                                  -- オーダ数量
           q_ord.unit_price,                               -- 単価
           q_ord.ord_amt,                                  -- 伝票金額
           q_ord.vendor,                                   -- 仕入先コード
           q_ord.vendor_name,                              -- 仕入先名称
           NULL,                                           -- 検収基準
           NULL,                                           -- 検収基準名称
           NULL,                                           -- 見積番号
           NULL,                                           -- 見積添付ファイル
           q_ord.remarks,                                  -- 特記事項
           q_ord.rec_status,                               -- 受入状態
           q_ord.rec_status_name,                          -- 受入状態名称
           q_ord.rec_date,                                 -- 受入日
           q_ord.buy_qty,                                  -- 受入数
           q_ord.buy_amt,                                  -- 受入金額
           NULL,                                           -- 検収状況
           NULL,                                           -- 検収状況名称
           NULL,                                           -- 検収実績日（最終）
           NULL,                                           -- 検収数量
           NULL,                                           -- 検収金額
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l302d_count := g_add_l302d_count + 1;

  END ipr_add_l302d_from_c218d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l302d_from_c218d';

  -- [発注依頼データ変換IF],[POヘッダ],[PO明細],[peve受入履歴]等々から処理対象データを抽出
  FOR rec IN cur_c218d_etc LOOP

    g_active_info := '[c_c218d,etc] mas_loc=' || rec.mas_loc || '/order_num=' || rec.order_num ||
        '/business_plan_no=' || rec.business_plan_no || '/approval_no=' || rec.approval_no ||
        '/approval_bno=' || rec.approval_bno;

    -- 手書伝票の発注情報を[投資予算発注情報ワーク]に追加
    ipr_add_l302d_from_c218d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l302d_from_c218d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [検収実績]の移行データ以外を削除
  概要   : [検収実績]の移行データ以外を削除する。
  名前   : pr_delete_l212d_x_migdata
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_delete_l212d_x_migdata IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_l212d_x_migdata';

  -- [検収実績]の移行データ以外を削除
  DELETE
    FROM c_l212d l212
   WHERE l212.ccn = g_ccn
     AND l212.checked_type != c_order_type_migdata;

  g_delete_l212d_count := SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_l212d_x_migdata;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [投資予算発注情報ワーク]のを[検収実績]に追加
  概要   : [投資予算発注情報ワーク]の購入実績、振替実績、手書伝票を[検収実績]に
           追加する。
  名前   : pr_add_l212d_from_l302d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_l212d_from_l302d IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  -- [投資予算発注情報ワーク]から処理対象データを抽出
  CURSOR cur_l302d IS
    SELECT l302.approval_no,
           l302.approval_bno,
           l302.order_type,
           l302.rec_date,
           l302.buy_qty,
           l302.buy_amt,
           l302.order_num,
           CASE
             WHEN l302.order_type IN ( c_order_type_xfr, c_order_type_purdin ) THEN
               c_checked_kbn_comp   -- 完納
             ELSE
               l302.rec_status      -- □検収区分と受入状態はコード体系が同じものとしている。
           END AS checked_kbn,
           CASE WHEN l302.order_type = c_order_type_xfr THEN '2'    -- 材料振替
                WHEN l302.order_type = c_order_type_purdin THEN '3' -- 購入実績入力
           ELSE '1'                                                 -- 手書伝票
           END AS sys_code
      FROM c_l302d l302
     WHERE l302.ccn = g_ccn
       AND ( l302.order_type IN ( c_order_type_xfr, c_order_type_purdin )
         OR  ( l302.order_type = c_order_type_tegaki
           AND l302.rec_status IN ( c_rec_stat_comp, c_rec_stat_part ) ) );

    -- [投資予算発注情報ワーク]の購入実績、振替実績、手書伝票を[検収実績]に追加
  PROCEDURE ipr_add_l212d_from_l302d(q_l302d IN cur_l302d%ROWTYPE) IS

  BEGIN

    INSERT
      INTO c_l212d (
           ccn,
           checked_num,
           checked_line,
           order_rqt_id,
           branch_no,
           order_no,
           check_code,
           checked_date,
           approved_date,
           checked_amt,
           checked_qty,
           checked_um,
           remarks,
           assets_no,
           revision,
           main_approval_no,
           approval_bno,
           sys_code,
           cooperated_date,
           checked_type,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           g_ccn,                                          -- 会社コード
           NULL,                                           -- 検収依頼番号
           NULL,                                           -- 検収依頼明細番号
           NULL,                                           -- 発注依頼番号
           NULL,                                           -- 発注依頼明細番号
           q_l302d.order_num,                              -- 注文No
           q_l302d.checked_kbn,                            -- 検収区分
           q_l302d.rec_date,                               -- 部門確認日
           q_l302d.rec_date,                               -- 調達承認日
           q_l302d.buy_amt,                                -- 検収金額
           q_l302d.buy_qty,                                -- 検収数量
           NULL,                                           -- 検収単位
           NULL,                                           -- 備考
           NULL,                                           -- 固定資産番号
           NULL,                                           -- 版数
           q_l302d.approval_no,                            -- 本決裁番号
           q_l302d.approval_bno,                           -- 稟議枝番
--           NULL,                                           -- システム区分
           q_l302d.sys_code,                               -- システム区分
           NULL,                                           -- 会計連携日
           q_l302d.order_type,                             -- 検収種別
           c_glovia_null_string,                           -- ユーザ英字１
           c_glovia_null_string,                           -- ユーザ英字２
           c_glovia_null_string,                           -- ユーザ英字３
           c_glovia_null_num,                              -- ユーザ数字１
           c_glovia_null_num,                              -- ユーザ数字２
           c_glovia_null_num,                              -- ユーザ数字３
           NULL,                                           -- ユーザ日付
           c_glovia_null_string,                           -- ユーザ時間
           TRUNC(SYSDATE),                                 -- タイムスタンプ日付
           TO_CHAR(SYSDATE, 'HH24MISS'),                   -- タイムスタンプ時刻
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ登録日時
           c_program_name,                                 -- データ登録元プログラム
           c_opr_bat,                                      -- データ登録元リソース
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),      -- データ更新日時
           c_program_name,                                 -- データ更新元プログラム
           c_opr_bat);                                     -- データ更新元リソース

    g_add_l212d_count := g_add_l212d_count + 1;

  END ipr_add_l212d_from_l302d;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_l212d_from_l302d';

  -- [投資予算発注情報ワーク]から処理対象データを抽出
  FOR rec IN cur_l302d LOOP

    g_active_info := '[c_l302d] approval_no=' || rec.approval_no || '/approval_bno=' || rec.approval_bno;

    -- [投資予算発注情報ワーク]の購入実績、振替実績、手書伝票を[検収実績]に追加
    ipr_add_l212d_from_l302d(rec);

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  g_active_info := NULL;
  RETURN;

END pr_add_l212d_from_l302d;

END C_L0701Q;
/
