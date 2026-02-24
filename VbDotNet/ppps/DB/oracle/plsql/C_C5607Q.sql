CREATE OR REPLACE PACKAGE GLOVIA.C_C5607Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 発注数量変更連携バッチ
  概要   : [注文依頼データ変換IF]のオーダ数量と[購買オーダ]オーダ数量に
           差異がある場合、[注文依頼データ変換IF]のオーダ数量を
           [購買オーダ]オーダ数量で更新する。
  名前   : C_C5607Q
  履歴   :
    2015-04-03  FW)SHIMIZU  新規作成  V1.001
    2015-12-07  FW)Y.kawa   修正      V1.002 POクローズ日をUSER_DATEに設定する
    2016-05-26  FW)Shige    修正      Peve-068:PO完了時、NVL(受入数,0)で更新
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_C5607q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2)
    RETURN NUMBER;

END C_C5607Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C5607Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_C5607Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';    -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';    -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;            -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;          -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';        -- 文字型空値（Glovia.com仕様）
  c_glovia_null_number      CONSTANT NUMBER := 0;               -- 数値型空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_empty                   CONSTANT VARCHAR2(1) := '';         -- 空文字列
  c_lock_time_format        CONSTANT VARCHAR2(8) := 'HH24MISS'; -- タイムスタンプ時刻書式
  c_update_dtm_format       CONSTANT VARCHAR2(21) := 'YYYY/MM/DD HH24:MI:SS'; -- 更新日時書式

  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';      -- オペレータID：バッチ処理

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 発注数量変更データ[注文依頼データ変換IF]検索カーソル
  CURSOR cu_c218d(
    p_ccn	c_c218d.ccn%TYPE)
  IS
    with po1 as (select i1.*
                   from PO i1
                  inner join (select i3.PUR_CCN, i3.PO_NUM, '0001' PO_LINE
                                from PO_HDR i3
                               where i3.CCN = p_ccn and substr(i3.USER_ALPHA1,1,1) = 'Y' -- WF連携分のみ
                              ) i4
                     on i4.PUR_CCN = i1.PUR_CCN and i4.PO_NUM = i1.PO_NUM and i4.PO_LINE = i1.PO_LINE),
        C218D as (select *
                    from C_C218D
                   where ccn = p_ccn
                     and order_no <> ' '
                     and user_date is null) -- PO 未CLOSE

    SELECT c.order_rqt_id,
           c.branch_no,
           c.order_no,
           c.unit_price,
           c.qty_ord,
           p.qty_ord AS po_qty_ord,
           c.bef_qty,
-- 2015/12/07 Update Start Y.kawa
           p.closed_date
-- 2015/12/07 Update End Y.kawa
-- 2015/12/07 Update Start Y.kawa
--      FROM c_c218d c
--     INNER JOIN po p
      FROM c218d c
     INNER JOIN po1 p
-- 2015/12/07 Update End Y.kawa
        ON p.pur_ccn = c.ccn
       AND p.po_num  = c.order_no
-- 2015/12/07 Update Start Y.kawa
--     WHERE c.ccn = p_ccn
--       AND c.order_no <> ' '
-- 2015/12/07 Update End Y.kawa
-- 2015/12/07 Update Start Y.kawa
--       AND c.qty_ord <> p.qty_ord
     WHERE ( c.qty_ord <> p.qty_ord
        OR   p.closed_date is not null )
     ORDER BY c.order_rqt_id ASC,
              c.branch_no ASC;
-- 2015/12/07 Update End Y.kawa

  -- グローバル変数定義
  g_log_file_name   VARCHAR2(256);            -- ログファイル名
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_active_proc     CHAR(30);
  g_debug_log       VARCHAR2(1) := c_glovia_null_string;       -- デバッグログ出力

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（発注数量変更連携）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_ret_code    OUT NUMBER);

PROCEDURE write_debug_log
IS
BEGIN
  IF g_debug_log = c_glovia_yes THEN
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '[DEBUG]' || g_buffer);
  END IF;
END write_debug_log;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_C5607q_main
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
FUNCTION fn_C5607q_main(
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
  g_active_proc := 'fn_C5607q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（発注数量変更連携）
  pr_main(p_jobcode, p_ccn, v_ret_code);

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

END fn_C5607q_main;

PROCEDURE pr_update_c218d(
  p_rec_c218d       IN  cu_c218d%ROWTYPE)
IS
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_update_dtm      DATE := SYSDATE;
  v_bef_qty         c_c218d.bef_qty%TYPE;
-- 2015/12/07 Update Start Y.kawa
  v_mod_flag        c_c218d.pevemacs_mod_flag%TYPE;
-- 2015/12/07 Update Endt Y.kawa

BEGIN
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_update_c218d';

  IF p_rec_c218d.bef_qty = 0 THEN
    v_bef_qty := p_rec_c218d.qty_ord;
  ELSE
    v_bef_qty := p_rec_c218d.bef_qty;
  END IF;

-- 2015/12/07 Update Start Y.kawa
--  UPDATE c_c218d
--     SET pevemacs_mod_flag = c_glovia_yes,
--         pevemacs_mod_date = TRUNC(v_update_dtm),
--         qty_ord = p_rec_c218d.po_qty_ord,
--         ord_amt = p_rec_c218d.po_qty_ord * p_rec_c218d.unit_price,
--         bef_qty = v_bef_qty,
--         lock_date = TRUNC(v_update_dtm),
--         lock_time = TO_CHAR(v_update_dtm, c_lock_time_format),
--         update_dtm = TO_CHAR(v_update_dtm, c_update_dtm_format),
--         update_program = c_program_name,
--         update_id = c_opr_bat
--   WHERE order_rqt_id = p_rec_c218d.order_rqt_id
--     AND branch_no = p_rec_c218d.branch_no;

  IF (p_rec_C218d.qty_ord <> p_rec_c218d.po_qty_ord) OR
     (p_rec_c218d.closed_date is not null) THEN
     v_mod_flag := c_glovia_yes;
  ELSE
     v_mod_flag := c_glovia_null_string;
  END IF ;

  UPDATE c_c218d
     SET pevemacs_mod_flag = v_mod_flag,        -- 変更フラグ
         pevemacs_mod_date = TRUNC(v_update_dtm),
         qty_ord = p_rec_c218d.po_qty_ord,
         -- 2016-05-26 ADD-S by Shige Peve-068
         rec_qty = NVL(rec_qty,0),
         -- 2016-05-26 ADD-E
         ord_amt = p_rec_c218d.po_qty_ord * p_rec_c218d.unit_price,
         bef_qty = v_bef_qty,
         user_date = p_rec_c218d.closed_date,   -- クローズ日付
         lock_date = TRUNC(v_update_dtm),
         lock_time = TO_CHAR(v_update_dtm, c_lock_time_format),
         update_dtm = TO_CHAR(v_update_dtm, c_update_dtm_format),
         update_program = c_program_name,
         update_id = c_opr_bat
   WHERE order_rqt_id = p_rec_c218d.order_rqt_id
     AND branch_no = p_rec_c218d.branch_no;
-- 2015/12/07 Update End Y.kawa

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_update_c218d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : [注文依頼データ変換IF]のオーダ数量と[購買オーダ]オーダ数量に
           差異がある場合、[注文依頼データ変換IF]のオーダ数量を
           [購買オーダ]オーダ数量で更新する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_ret_code    OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_update_count      NUMBER(8);                -- 更新件数

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';
  -- 更新件数
  v_update_count := 0;

  FOR rec IN cu_c218d(p_ccn) LOOP

    -- 注文依頼データI/F更新
    pr_update_c218d(rec);

    -- 更新件数を1加算
    v_update_count := v_update_count + 1;

  END LOOP;

  -- 処理件数（更新件数）ログを出力
  g_buffer := '【更新件数】[注文依頼データ変換I/F] ' || TO_CHAR(v_update_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  COMMIT;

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

END C_C5607Q;
/
