CREATE OR REPLACE PACKAGE GLOVIA.C_V0502Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 購買オーダ受TK I/F処理結果設定
  概要   : [購買オーダ受入TK I/F] に処理結果を設定する。
           指定があれば、自律型トランザクションを使用して処理結果を確定する。
  名前   : C_V0502Q
  履歴   :
    2010-02-17  CR)ISHIGURO  新規作成  V1.001
    2014-05-29  FW)ISHIGURO  修正      V2.001
     － オプション引数を追加し、処理結果を自律型トランザクションを使用して確定
        するか否かを指定できるように修正する。
*******************************************************************************/

  -- 購買オーダ受入TK I/F処理結果設定処理
  PROCEDURE pr_set_v605d_res_code(
    p_process_id  IN  c_v605d.process_id%TYPE,
    p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
    p_po_num      IN  c_v605d.po_num%TYPE,
    p_po_line     IN  c_v605d.po_line%TYPE,
    p_po_del_num  IN  c_v605d.po_del_num%TYPE,
    p_delv_num    IN  c_v605d.delv_num%TYPE,
    p_seq         IN  c_v605d.seq%TYPE,
    p_res_code    IN  c_v605d.res_code%TYPE,
    p_commit_flg  IN  VARCHAR2);

END C_V0502Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_V0502Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_V0502Q';
  c_flag_yes            CONSTANT VARCHAR2(1) := 'Y';          -- フラグ値：Yes

  -- 購買オーダ受TK I/F処理結果設定（自立型トランザクション使用）
  PROCEDURE pr_set_v605d_res_code_wat(
    p_process_id  IN  c_v605d.process_id%TYPE,
    p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
    p_po_num      IN  c_v605d.po_num%TYPE,
    p_po_line     IN  c_v605d.po_line%TYPE,
    p_po_del_num  IN  c_v605d.po_del_num%TYPE,
    p_delv_num    IN  c_v605d.delv_num%TYPE,
    p_seq         IN  c_v605d.seq%TYPE,
    p_res_code    IN  c_v605d.res_code%TYPE);

  -- 購買オーダ受TK I/F処理結果設定
  PROCEDURE pr_set_v605d_res_code_sub(
    p_process_id  IN  c_v605d.process_id%TYPE,
    p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
    p_po_num      IN  c_v605d.po_num%TYPE,
    p_po_line     IN  c_v605d.po_line%TYPE,
    p_po_del_num  IN  c_v605d.po_del_num%TYPE,
    p_delv_num    IN  c_v605d.delv_num%TYPE,
    p_seq         IN  c_v605d.seq%TYPE,
    p_res_code    IN  c_v605d.res_code%TYPE);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 購買オーダ受TK I/F処理結果設定
  概要   : [購買オーダ受入TK I/F] に処理結果を設定する。
  名前   : pr_set_v605d_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_pur_ccn    : IN  購買会社コード
    p_po_num     : IN  購買オーダ番号
                       ※値が「空」は、フリーを意味する。
    p_po_line    : IN  購買オーダ明細番号
    p_po_del_num : IN  購買オーダ納入明細番号
    p_delv_num   : IN  納入便番号
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
    p_commit_flg : IN  確定フラグ（'Y'のとき自律型トランザクションを使用して
                         処理結果を確定する）
*******************************************************************************/
PROCEDURE pr_set_v605d_res_code(
  p_process_id  IN  c_v605d.process_id%TYPE,
  p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
  p_po_num      IN  c_v605d.po_num%TYPE,
  p_po_line     IN  c_v605d.po_line%TYPE,
  p_po_del_num  IN  c_v605d.po_del_num%TYPE,
  p_delv_num    IN  c_v605d.delv_num%TYPE,
  p_seq         IN  c_v605d.seq%TYPE,
  p_res_code    IN  c_v605d.res_code%TYPE,
  p_commit_flg  IN  VARCHAR2)
IS

BEGIN

  IF p_commit_flg = c_flag_yes THEN
  -- 確定フラグの値が'Y'の場合

    -- [購買オーダ受入TK I/F] 処理結果を自立型トランザクション使用して設定
    pr_set_v605d_res_code_wat(
      p_process_id,
      p_pur_ccn,
      p_po_num,
      p_po_line,
      p_po_del_num,
      p_delv_num,
      p_seq,
      p_res_code);

  ELSE
  -- 確定フラグの値が'Y'でない場合

    -- [購買オーダ受入TK I/F] 処理結果を設定
    pr_set_v605d_res_code_sub(
      p_process_id,
      p_pur_ccn,
      p_po_num,
      p_po_line,
      p_po_del_num,
      p_delv_num,
      p_seq,
      p_res_code);

  END IF;

END pr_set_v605d_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 購買オーダ受TK I/F処理結果設定（自立型トランザクション使用）
  概要   : [購買オーダ受入TK I/F] に自律型トランザクションを使用して処理結果を
           設定する。(with autonomous-commit)
  名前   : pr_set_v605d_res_code_wat
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_pur_ccn    : IN  購買会社コード
    p_po_num     : IN  購買オーダ番号
                       ※値が「空」は、フリーを意味する。
    p_po_line    : IN  購買オーダ明細番号
    p_po_del_num : IN  購買オーダ納入明細番号
    p_delv_num   : IN  納入便番号
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v605d_res_code_wat(
  p_process_id  IN  c_v605d.process_id%TYPE,
  p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
  p_po_num      IN  c_v605d.po_num%TYPE,
  p_po_line     IN  c_v605d.po_line%TYPE,
  p_po_del_num  IN  c_v605d.po_del_num%TYPE,
  p_delv_num    IN  c_v605d.delv_num%TYPE,
  p_seq         IN  c_v605d.seq%TYPE,
  p_res_code    IN  c_v605d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- [購買オーダ受入TK I/F] 処理結果を設定
  pr_set_v605d_res_code_sub(
    p_process_id,
    p_pur_ccn,
    p_po_num,
    p_po_line,
    p_po_del_num,
    p_delv_num,
    p_seq,
    p_res_code);

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v605d_res_code', SQLERRM);
--  C_DBGMSG(c_program_name || '.pr_set_v605d_res_code',
--    p_process_id || '/' || p_pur_ccn || '/' || p_po_num || '/' ||
--      p_po_line || '/' || p_po_del_num || '/' || p_delv_num);

END pr_set_v605d_res_code_wat;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 購買オーダ受TK I/F処理結果設定
  概要   : [購買オーダ受入TK I/F] に処理結果を設定する。
  名前   : pr_set_v605d_res_code_sub
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_pur_ccn    : IN  購買会社コード
    p_po_num     : IN  購買オーダ番号
                       ※値が「空」は、フリーを意味する。
    p_po_line    : IN  購買オーダ明細番号
    p_po_del_num : IN  購買オーダ納入明細番号
    p_delv_num   : IN  納入便番号
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v605d_res_code_sub(
  p_process_id  IN  c_v605d.process_id%TYPE,
  p_pur_ccn     IN  c_v605d.pur_ccn%TYPE,
  p_po_num      IN  c_v605d.po_num%TYPE,
  p_po_line     IN  c_v605d.po_line%TYPE,
  p_po_del_num  IN  c_v605d.po_del_num%TYPE,
  p_delv_num    IN  c_v605d.delv_num%TYPE,
  p_seq         IN  c_v605d.seq%TYPE,
  p_res_code    IN  c_v605d.res_code%TYPE)
IS

BEGIN

  CASE

    WHEN RTRIM(p_po_num, ' ') IS NULL THEN
    -- 主キーの内、購買オーダ番号以下がフリーの場合

      -- [購買オーダ受入TK I/F] 処理結果を設定
      UPDATE c_v605d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.pur_ccn    = p_pur_ccn;

    ELSE
    -- 全主キー指定の場合

      -- [購買オーダ受入TK I/F] 処理結果を設定
      UPDATE c_v605d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.pur_ccn    = p_pur_ccn
         AND v.po_num     = p_po_num
         AND v.po_line    = p_po_line
         AND v.po_del_num = p_po_del_num
         AND v.delv_num   = p_delv_num
         AND v.seq        = p_seq;

  END CASE;

END pr_set_v605d_res_code_sub;

END C_V0502Q;
/
