CREATE OR REPLACE PACKAGE GLOVIA.C_V0402Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 入庫、出庫、移動TK I/F処理結果設定
  概要   : [入庫、出庫、移動TK I/F] に処理結果を設定する。
           指定があれば、自律型トランザクションを使用して処理結果を確定する。
  名前   : C_V0402Q
  履歴   :
    2010-02-15  CR)ISHIGURO  新規作成  V1.001
    2014-05-29  FW)ISHIGURO  修正      V2.001
     － オプション引数を追加し、処理結果を自律型トランザクションを使用して確定
        するか否かを指定できるように修正する。
*******************************************************************************/

  -- 入庫、出庫、移動TK I/F処理結果設定処理
  PROCEDURE pr_set_v604d_res_code(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_ccn         IN  c_v604d.ccn%TYPE,
    p_mas_loc     IN  c_v604d.mas_loc%TYPE,
    p_seq         IN  c_v604d.seq%TYPE,
    p_res_code    IN  c_v604d.res_code%TYPE,
    p_commit_flg  IN  VARCHAR2);

END C_V0402Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_V0402Q AS

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8) := 'C_V0402Q';
  c_flag_yes              CONSTANT VARCHAR2(1) := 'Y';        -- フラグ値：Yes

  -- 入庫、出庫、移動TK I/F処理結果設定処理（自立型トランザクション使用）
  PROCEDURE pr_set_v604d_res_code_wat(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_ccn         IN  c_v604d.ccn%TYPE,
    p_mas_loc     IN  c_v604d.mas_loc%TYPE,
    p_seq         IN  c_v604d.seq%TYPE,
    p_res_code    IN  c_v604d.res_code%TYPE);

  -- 入庫、出庫、移動TK I/F処理結果設定処理
  PROCEDURE pr_set_v604d_res_code_sub(
    p_process_id  IN  c_v604d.process_id%TYPE,
    p_ccn         IN  c_v604d.ccn%TYPE,
    p_mas_loc     IN  c_v604d.mas_loc%TYPE,
    p_seq         IN  c_v604d.seq%TYPE,
    p_res_code    IN  c_v604d.res_code%TYPE);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 入庫、出庫、移動TK I/F処理結果設定処理
  概要   : [入庫、出庫、移動TK I/F] に処理結果を設定する。
  名前   : pr_set_v604d_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
                       ※値が「*」は、フリーを意味する。
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
    p_commit_flg : IN  確定フラグ（'Y'のとき自律型トランザクションを使用して
                         処理結果を確定する）
*******************************************************************************/
PROCEDURE pr_set_v604d_res_code(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_ccn         IN  c_v604d.ccn%TYPE,
  p_mas_loc     IN  c_v604d.mas_loc%TYPE,
  p_seq         IN  c_v604d.seq%TYPE,
  p_res_code    IN  c_v604d.res_code%TYPE,
  p_commit_flg  IN  VARCHAR2)
IS

BEGIN

  IF p_commit_flg = c_flag_yes THEN
  -- 確定フラグの値が'Y'の場合

    -- 入庫、出庫、移動TK I/F処理結果設定処理（自立型トランザクション使用）
    pr_set_v604d_res_code_wat(p_process_id, p_ccn, p_mas_loc, p_seq, p_res_code);

  ELSE
  -- 確定フラグの値が'Y'でない場合

    -- 入庫、出庫、移動TK I/F処理結果設定処理
    pr_set_v604d_res_code_sub(p_process_id, p_ccn, p_mas_loc, p_seq, p_res_code);

  END IF;

END pr_set_v604d_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 入庫、出庫、移動TK I/F処理結果設定処理（自立型トランザクション使用）
  概要   : [入庫、出庫、移動TK I/F] に自律型トランザクションを使用して処理結果
           を設定する。(with autonomous-commit)
  名前   : pr_set_v604d_res_code_wat
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
                       ※値が「*」は、フリーを意味する。
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v604d_res_code_wat(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_ccn         IN  c_v604d.ccn%TYPE,
  p_mas_loc     IN  c_v604d.mas_loc%TYPE,
  p_seq         IN  c_v604d.seq%TYPE,
  p_res_code    IN  c_v604d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- 入庫、出庫、移動TK I/F処理結果設定処理
  pr_set_v604d_res_code_sub(p_process_id, p_ccn, p_mas_loc, p_seq, p_res_code);

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v604d_res_code', SQLERRM);
--  C_DBGMSG(c_program_name || '.pr_set_v604d_res_code',
--    p_process_id || '/' || p_ccn || '/' || p_mas_loc || '/' || TO_CHAR(p_seq) || '/' || p_res_code);

END pr_set_v604d_res_code_wat;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 入庫、出庫、移動TK I/F処理結果設定処理
  概要   : [入庫、出庫、移動TK I/F] に処理結果を設定する。
  名前   : pr_set_v604d_res_code_sub
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
                       ※値が「*」は、フリーを意味する。
    p_seq        : IN  順序番号
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v604d_res_code_sub(
  p_process_id  IN  c_v604d.process_id%TYPE,
  p_ccn         IN  c_v604d.ccn%TYPE,
  p_mas_loc     IN  c_v604d.mas_loc%TYPE,
  p_seq         IN  c_v604d.seq%TYPE,
  p_res_code    IN  c_v604d.res_code%TYPE)
IS

BEGIN

  CASE

    WHEN p_mas_loc = '*' THEN
    -- 主キーの内、マスタLOC以下フリーの場合

      -- [入庫、出庫、移動TK I/F] 処理結果を設定
      UPDATE c_v604d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn;

    ELSE
    -- 全主キー指定の場合

      -- [入庫、出庫、移動TK I/F] 処理結果を設定
      UPDATE c_v604d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn
         AND v.mas_loc    = p_mas_loc
         AND v.seq        = p_seq;

  END CASE;

END pr_set_v604d_res_code_sub;

END C_V0402Q;
/
