CREATE OR REPLACE PACKAGE GLOVIA.C_L0104Q AS
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 事業計画番号取得
  概要   : [投資予算採番管理]から事業計画番号を採番し、取得する。
  名前   : pr_get_business_plan_no
  履歴   :
    2016-04-12  CR)SHIMIZU  新規作成  V1.000
*******************************************************************************/

  -- 事業計画番号採番、取得
  PROCEDURE pr_get_business_plan_no(
    p_ccn           IN  c_l213d.ccn%TYPE,
    p_prefix        IN  c_l213d.prefix%TYPE,
    p_user_id       IN  c_l213d.insert_id%TYPE := ' ',
    p_program_id    IN  c_l213d.insert_program%TYPE := ' ',
    p_bsns_plan_no OUT  VARCHAR2);

END C_L0104Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_L0104Q AS

  c_error_value        CONSTANT VARCHAR2(1) := ' ';        -- エラー時の復帰値

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 事業計画番号取得
  概要   : [投資予算採番管理]から事業計画番号を採番し、取得する。
  名前   : pr_get_business_plan_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn         : IN  会社コード
    p_prefix      : IN  接頭辞
    p_user_id     : IN  ユーザID
    p_program_id  : IN  プログラムID
    p_bsns_plan_no: OUT 事業計画番号(空白:エラー)
*******************************************************************************/
PROCEDURE pr_get_business_plan_no(
  p_ccn           IN  c_l213d.ccn%TYPE,
  p_prefix        IN  c_l213d.prefix%TYPE,
  p_user_id       IN  c_l213d.insert_id%TYPE := ' ',
  p_program_id    IN  c_l213d.insert_program%TYPE := ' ',
  p_bsns_plan_no OUT  VARCHAR2)
IS

  -- 自律型トランザクションを定義
  PRAGMA AUTONOMOUS_TRANSACTION;

  v_ccn       c_l213d.ccn%TYPE;
  v_prefix    c_l213d.prefix%TYPE;
  v_max_seq   c_l213d.max_seq%TYPE;
  v_last_seq  c_l213d.last_seq%TYPE;

BEGIN

    BEGIN
      -- 会社コード、接頭辞を条件に[投資予算採番管理]から対象レコードを取得する。
      SELECT c.ccn,
             c.prefix,
             c.max_seq,
             c.last_seq + 1
        INTO v_ccn,
             v_prefix,
             v_max_seq,
             v_last_seq
        FROM c_l213d c
       WHERE c.ccn = p_ccn
         AND c.prefix = p_prefix
         FOR UPDATE;

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        -- 対象レコードなしの場合、新規レコードを追加する。
        INSERT
          INTO c_l213d(
               ccn,
               prefix,
               min_seq,
               max_seq,
               inc_seq,
               last_seq,
               lock_date,
               lock_time,
               insert_dtm,
               insert_program,
               insert_id,
               update_dtm,
               update_program,
               update_id)
        VALUES (
               p_ccn,
               p_prefix,
               1,
               999,
               1,
               1,
               TRUNC(SYSDATE),
               TO_CHAR(SYSDATE, 'HH24MISS'),
               TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               p_program_id,
               p_user_id,
               TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               p_program_id,
               p_user_id);

        -- コミット
        COMMIT;

        -- 事業計画番号を返却する。
        p_bsns_plan_no := p_prefix || LPAD('1', 3, '0');

        -- 処理終了
        RETURN;
    END;

    IF v_last_seq > v_max_seq THEN
      -- 通し番号最終値＞通し番号最大値の場合、エラーとして終了する。

      -- コミット(行ロック解除)
      COMMIT;

     -- エラーとして空白を返す。
      p_bsns_plan_no := c_error_value;

      RETURN;

    END IF;

    -- 投資予算採番管理の通し番号最終値を更新する。
    UPDATE c_l213d c
       SET c.last_seq       = v_last_seq,
           c.lock_date      = TRUNC(SYSDATE),
           c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           c.update_program = p_program_id,
           c.update_id      = p_user_id
     WHERE c.ccn            = p_ccn
       AND c.prefix         = p_prefix;

    -- コミット
    COMMIT;

    -- 事業計画番号を編集し、返却する。
    p_bsns_plan_no := p_prefix || LPAD(TO_CHAR(v_last_seq), 3, '0');

    RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- エラー発生時は空白を返却し、ロールバックする。
    p_bsns_plan_no := c_error_value;
    ROLLBACK;

END pr_get_business_plan_no;

END C_L0104Q;
/
