CREATE OR REPLACE PACKAGE GLOVIA.C_V0304Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 個別発注登録処理結果設定
  概要   : [個別発注登録TK I/F] に処理結果を設定する。
           指定があれば、自律型トランザクションを使用して処理結果を確定する。
  名前   : C_V0304Q
  履歴   :
    2010-01-15  CR)ISHIGURO  新規作成  V1.001
    2010-02-18  CR)ISHIGURO  修正      V2.001
    2014-05-29  FW)ISHIGURO  修正      V3.001
     － 引数を追加し、処理結果を自律型トランザクションを使用して確定するか否か
        を指定できるように修正する。
*******************************************************************************/

  -- 個別発注登録処理結果設定
  PROCEDURE pr_set_v603d_res_code(
    p_message_id  IN  c_v603d.message_id%TYPE,
    p_proc_line   IN  c_v603d.proc_line%TYPE,
    p_po_num      IN  c_v603d.po_num%TYPE,
    p_po_line     IN  c_v603d.po_line%TYPE,
    p_po_del_num  IN  c_v603d.po_del_num%TYPE,
    p_delv_num    IN  c_v603d.delv_num%TYPE,
    p_res_code    IN  c_v603d.res_code%TYPE,
    p_commit_flg  IN  VARCHAR2);

END C_V0304Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_V0304Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_V0304Q';
  c_flag_yes            CONSTANT VARCHAR2(1) := 'Y';          -- フラグ値：Yes

  -- 個別発注登録処理結果設定（自律型トランザクション使用）
  PROCEDURE pr_set_v603d_res_code_wat(
    p_message_id  IN  c_v603d.message_id%TYPE,
    p_proc_line   IN  c_v603d.proc_line%TYPE,
    p_po_num      IN  c_v603d.po_num%TYPE,
    p_po_line     IN  c_v603d.po_line%TYPE,
    p_po_del_num  IN  c_v603d.po_del_num%TYPE,
    p_delv_num    IN  c_v603d.delv_num%TYPE,
    p_res_code    IN  c_v603d.res_code%TYPE);

  -- 個別発注登録処理結果設定
  PROCEDURE pr_set_v603d_res_code_sub(
    p_message_id  IN  c_v603d.message_id%TYPE,
    p_proc_line   IN  c_v603d.proc_line%TYPE,
    p_po_num      IN  c_v603d.po_num%TYPE,
    p_po_line     IN  c_v603d.po_line%TYPE,
    p_po_del_num  IN  c_v603d.po_del_num%TYPE,
    p_delv_num    IN  c_v603d.delv_num%TYPE,
    p_res_code    IN  c_v603d.res_code%TYPE);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 個別発注登録処理結果設定
  概要   : [個別発注登録TK I/F] に処理結果を設定する。
  名前   : pr_set_v603d_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id : IN  メッセージID
    p_proc_line  : IN  プロセスライン
                       ※値が「空」は、フリーを意味する。
    p_po_num     : IN  購買オーダー番号
    p_po_line    : IN  購買オーダー名詞亜番号
    p_po_del_num : IN  購買オーダー納入明細番号
    p_delv_num   : IN  購買オーダー納入便番号
    p_res_code   : IN  処理結果コード
    p_commit_flg : IN  確定フラグ（'Y'のとき自律型トランザクションを使用して
                         処理結果を確定する）
*******************************************************************************/
PROCEDURE pr_set_v603d_res_code(
  p_message_id  IN  c_v603d.message_id%TYPE,
  p_proc_line   IN  c_v603d.proc_line%TYPE,
  p_po_num      IN  c_v603d.po_num%TYPE,
  p_po_line     IN  c_v603d.po_line%TYPE,
  p_po_del_num  IN  c_v603d.po_del_num%TYPE,
  p_delv_num    IN  c_v603d.delv_num%TYPE,
  p_res_code    IN  c_v603d.res_code%TYPE,
  p_commit_flg  IN  VARCHAR2)
IS

BEGIN

  IF p_commit_flg = c_flag_yes THEN
  -- 確定フラグの値が'Y'の場合

    -- [個別発注TK I/F] 処理結果を自立型トランザクション使用して設定
    pr_set_v603d_res_code_wat(
      p_message_id,
      p_proc_line,
      p_po_num,
      p_po_line,
      p_po_del_num,
      p_delv_num,
      p_res_code);

  ELSE
  -- 確定フラグの値が'Y'でない場合

    -- [個別発注TK I/F] 処理結果を設定
    pr_set_v603d_res_code_sub(
      p_message_id,
      p_proc_line,
      p_po_num,
      p_po_line,
      p_po_del_num,
      p_delv_num,
      p_res_code);

  END IF;

END pr_set_v603d_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 個別発注登録処理結果設定（自律型トランザクション使用）
  概要   : [個別発注登録TK I/F] に自律型トランザクションを使用して処理結果を
           設定する。(with autonomous-transacsion)
  名前   : pr_set_v603d_res_code_wat
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id : IN  メッセージID
    p_proc_line  : IN  プロセスライン
                       ※値が「空」は、フリーを意味する。
    p_po_num     : IN  購買オーダー番号
    p_po_line    : IN  購買オーダー名詞亜番号
    p_po_del_num : IN  購買オーダー納入明細番号
    p_delv_num   : IN  購買オーダー納入便番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v603d_res_code_wat(
  p_message_id  IN  c_v603d.message_id%TYPE,
  p_proc_line   IN  c_v603d.proc_line%TYPE,
  p_po_num      IN  c_v603d.po_num%TYPE,
  p_po_line     IN  c_v603d.po_line%TYPE,
  p_po_del_num  IN  c_v603d.po_del_num%TYPE,
  p_delv_num    IN  c_v603d.delv_num%TYPE,
  p_res_code    IN  c_v603d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- [個別発注TK I/F] 処理結果を設定
  pr_set_v603d_res_code_sub(
    p_message_id,
    p_proc_line,
    p_po_num,
    p_po_line,
    p_po_del_num,
    p_delv_num,
    p_res_code);

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v603d_res_code', SQLERRM);
--  C_DBGMSG(c_program_name || '.pr_set_v603d_res_code',
--    p_message_id || '/' || p_ploc_line || '/' || p_po_num || '/' ||
--      p_po_line || '/' || p_po_del_num || '/' || p_delv_num);

END pr_set_v603d_res_code_wat;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 個別発注登録処理結果設定
  概要   : [個別発注登録TK I/F] に処理結果を設定する。
  名前   : pr_set_v603d_res_code_sub
--------------------------------------------------------------------------------
  パラメタ一覧
    p_message_id : IN  メッセージID
    p_proc_line  : IN  プロセスライン
                       ※値が「空」は、フリーを意味する。
    p_po_num     : IN  購買オーダー番号
    p_po_line    : IN  購買オーダー名詞亜番号
    p_po_del_num : IN  購買オーダー納入明細番号
    p_delv_num   : IN  購買オーダー納入便番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v603d_res_code_sub(
  p_message_id  IN  c_v603d.message_id%TYPE,
  p_proc_line   IN  c_v603d.proc_line%TYPE,
  p_po_num      IN  c_v603d.po_num%TYPE,
  p_po_line     IN  c_v603d.po_line%TYPE,
  p_po_del_num  IN  c_v603d.po_del_num%TYPE,
  p_delv_num    IN  c_v603d.delv_num%TYPE,
  p_res_code    IN  c_v603d.res_code%TYPE)
IS

BEGIN

  CASE

    WHEN RTRIM(p_proc_line, ' ') IS NULL THEN
    -- 主キーの内、プロセスラインがフリーの場合

      -- [個別発注TK I/F] 処理結果を設定
      UPDATE c_v603d v
         SET v.po_num         = p_po_num,
             v.po_line        = p_po_line,
             v.po_del_num     = p_po_del_num,
             v.delv_num       = p_delv_num,
             v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.message_id = p_message_id;

    ELSE
    -- 全主キー指定の場合

      -- [個別発注TK I/F] 処理結果を設定
      UPDATE c_v603d v
         SET v.po_num         = p_po_num,
             v.po_line        = p_po_line,
             v.po_del_num     = p_po_del_num,
             v.delv_num       = p_delv_num,
             v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.message_id = p_message_id
         AND v.proc_line  = p_proc_line;

  END CASE;

END pr_set_v603d_res_code_sub;

END C_V0304Q;
/
