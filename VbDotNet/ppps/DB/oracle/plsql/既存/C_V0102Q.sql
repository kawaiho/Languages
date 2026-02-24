CREATE OR REPLACE PACKAGE C_V0102Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 繰返計画保守ヘッダ/明細処理結果設定
  概要   : [繰返計画保守ヘッダTK I/F], [繰返計画保守明細TK I/F] に自律型
           トランザクションを使用して処理結果を設定する。
  名前   : C_V0102Q
  履歴   :
    2009-12-03  CR)ISHIGURO  新規作成  V1.001
    2010-02-23  CR)ISHIGURO  修正      V1.002  性能改善
*******************************************************************************/

  -- 共通定数
  c_no_date             CONSTANT DATE := TO_DATE('18000101', 'YYYYMMDD');
                                                  -- DATE型の未指定時に使用

  -- 繰返計画保守ヘッダ処理結果（正常終了）設定処理
  PROCEDURE pr_set_v601d_ok_res_code(
    p_process_id  IN  c_v601d.process_id%TYPE,
    p_ccn         IN  c_v601d.ccn%TYPE,
    p_res_code    IN  c_v601d.res_code%TYPE);

  -- 繰返計画保守ヘッダ処理結果（エラーコード）設定処理
  PROCEDURE pr_set_v601d_error_res_code(
    p_process_id  IN  c_v601d.process_id%TYPE,
    p_ccn         IN  c_v601d.ccn%TYPE,
    p_mas_loc     IN  c_v601d.mas_loc%TYPE    DEFAULT '*',
    p_item        IN  c_v601d.item%TYPE       DEFAULT '',
    p_revision    IN  c_v601d.revision%TYPE   DEFAULT '',
    p_rp_sched    IN  c_v601d.rp_sched%TYPE   DEFAULT '',
    p_res_code    IN  c_v601d.res_code%TYPE);

  -- 繰返計画保守明細処理結果（正常終了）設定処理
  PROCEDURE pr_set_v602d_ok_res_code(
    p_process_id  IN  c_v602d.process_id%TYPE,
    p_ccn         IN  c_v602d.ccn%TYPE,
    p_res_code    IN  c_v602d.res_code%TYPE);

  -- 繰返計画保守明細処理結果（エラーコード）設定処理
  PROCEDURE pr_set_v602d_error_res_code(
    p_process_id  IN  c_v602d.process_id%TYPE,
    p_ccn         IN  c_v602d.ccn%TYPE,
    p_mas_loc     IN  c_v602d.mas_loc%TYPE    DEFAULT '*',
    p_item        IN  c_v602d.item%TYPE       DEFAULT '',
    p_revision    IN  c_v602d.revision%TYPE   DEFAULT '',
    p_rp_sched    IN  c_v602d.rp_sched%TYPE   DEFAULT '',
    p_rp_date     IN  c_v602d.rp_date%TYPE    DEFAULT c_no_date,
    p_res_code    IN  c_v602d.res_code%TYPE);

END C_V0102Q;
/

CREATE OR REPLACE PACKAGE BODY C_V0102Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_V0102Q';

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 繰返計画保守ヘッダ処理結果（正常終了）設定処理
  概要   : [繰返計画保守ヘッダTK I/F] に自律型トランザクションを使用して正常終了
           の処理結果を設定する。
           ※処理結果が未設定のレコードが正常終了しているものとする。
  名前   : pr_set_v601d_ok_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v601d_ok_res_code(
  p_process_id  IN  c_v601d.process_id%TYPE,
  p_ccn         IN  c_v601d.ccn%TYPE,
  p_res_code    IN  c_v601d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- [繰返計画保守ヘッダTK I/F] 処理結果（正常終了）を設定
  UPDATE c_v601d v
     SET v.res_code       = p_res_code,
         v.lock_date      = TRUNC(SYSDATE),
         v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
         v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
   WHERE v.process_id = p_process_id
     AND v.ccn        = p_ccn
     AND RTRIM(v.res_code, ' ') IS NULL;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v601d_ok_res_code', SQLERRM);

END pr_set_v601d_ok_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 繰返計画保守ヘッダ処理結果（エラーコード）設定処理
  概要   : [繰返計画保守ヘッダTK I/F] に自律型トランザクションを使用して異常終了
           の処理結果を設定する。
  名前   : pr_set_v601d_error_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLoc または '*'（マスタLoc 以下の全てのレコード）
    p_item       : IN  品目
    p_revision   : IN  版数
    p_rp_sched   : IN  スケジュール
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v601d_error_res_code(
  p_process_id  IN  c_v601d.process_id%TYPE,
  p_ccn         IN  c_v601d.ccn%TYPE,
  p_mas_loc     IN  c_v601d.mas_loc%TYPE    DEFAULT '*',
  p_item        IN  c_v601d.item%TYPE       DEFAULT '',
  p_revision    IN  c_v601d.revision%TYPE   DEFAULT '',
  p_rp_sched    IN  c_v601d.rp_sched%TYPE   DEFAULT '',
  p_res_code    IN  c_v601d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  CASE
    WHEN p_mas_loc = '*' THEN
    -- 主キーの内、マスタLoc以下フリーの場合

      -- [繰返計画保守ヘッダTK I/F] 処理結果（エラーコード）を設定
      UPDATE c_v601d v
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

      -- [繰返計画保守ヘッダTK I/F] 処理結果（エラーコード）を設定
      UPDATE c_v601d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn
         AND v.mas_loc    = p_mas_loc
         AND v.item       = p_item
         AND v.revision   = p_revision
         AND v.rp_sched   = p_rp_sched;

  END CASE;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v601d_error_res_code', SQLERRM);

END pr_set_v601d_error_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 繰返計画保守明細処理結果（正常終了）設定処理
  概要   : [繰返計画保守明細TK I/F] に自律型トランザクションを使用して正常終了の
           処理結果を設定する。
           ※処理結果が未設定のレコードが正常終了しているものとする。
  名前   : pr_set_v602d_ok_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v602d_ok_res_code(
  p_process_id  IN  c_v602d.process_id%TYPE,
  p_ccn         IN  c_v602d.ccn%TYPE,
  p_res_code    IN  c_v602d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  -- [繰返計画保守明細TK I/F] 処理結果（正常終了）を設定
  UPDATE c_v602d v
     SET v.res_code       = p_res_code,
         v.lock_date      = TRUNC(SYSDATE),
         v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
         v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
   WHERE v.process_id = p_process_id
     AND v.ccn        = p_ccn
     AND RTRIM(v.res_code, ' ') IS NULL;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v602d_ok_res_code', SQLERRM);

END pr_set_v602d_ok_res_code;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 繰返計画保守明細処理結果（エラーコード）設定処理
  概要   : [繰返計画保守明細TK I/F] に自律型トランザクションを使用して異常終了の
           処理結果を設定する。
  名前   : pr_set_v602d_res_code
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLoc または '*'（マスタLoc 以下の全てのレコード）
    p_item       : IN  品目
    p_revision   : IN  版数
    p_rp_sched   : IN  スケジュール
    p_rp_date    : IN  要求日 または '18000101'（要求日以下の全てのレコード）
    p_res_code   : IN  処理結果コード
*******************************************************************************/
PROCEDURE pr_set_v602d_error_res_code(
  p_process_id  IN  c_v602d.process_id%TYPE,
  p_ccn         IN  c_v602d.ccn%TYPE,
  p_mas_loc     IN  c_v602d.mas_loc%TYPE    DEFAULT '*',
  p_item        IN  c_v602d.item%TYPE       DEFAULT '',
  p_revision    IN  c_v602d.revision%TYPE   DEFAULT '',
  p_rp_sched    IN  c_v602d.rp_sched%TYPE   DEFAULT '',
  p_rp_date     IN  c_v602d.rp_date%TYPE    DEFAULT c_no_date,
  p_res_code    IN  c_v602d.res_code%TYPE)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

BEGIN

  CASE
    WHEN p_mas_loc = '*' THEN
    -- 主キーの内、マスタLoc以下フリーの場合

      -- [繰返計画保守明細TK I/F] 処理結果（エラーコード）を設定
      UPDATE c_v602d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn;

    WHEN p_rp_date = c_no_date THEN
    -- 主キーの内、要求日以下フリーの場合

      -- [繰返計画保守明細TK I/F] 処理結果（エラーコード）を設定
      UPDATE c_v602d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn
         AND v.mas_loc    = p_mas_loc
         AND v.item       = p_item
         AND v.revision   = p_revision
         AND v.rp_sched   = p_rp_sched;

    ELSE
    -- 全主キー指定の場合

      -- [繰返計画保守明細TK I/F] 処理結果（エラーコード）を設定
      UPDATE c_v602d v
         SET v.res_code       = p_res_code,
             v.lock_date      = TRUNC(SYSDATE),
             v.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             v.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             v.update_program = NVL(C_V9101Q.g_program_id, c_program_name),
             v.update_id      = COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ')
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn
         AND v.mas_loc    = p_mas_loc
         AND v.item       = p_item
         AND v.revision   = p_revision
         AND v.rp_sched   = p_rp_sched
         AND v.rp_date    = p_rp_date;

  END CASE;

  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.pr_set_v602d_error_res_code', SQLERRM);

END pr_set_v602d_error_res_code;

END C_V0102Q;
/
