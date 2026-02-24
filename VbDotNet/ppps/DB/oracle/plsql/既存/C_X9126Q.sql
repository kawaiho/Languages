CREATE OR REPLACE PACKAGE C_X9126Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : メール送信管理No採番
  概要   : メール送信管理Noを採番し、取得する。
  名前   : C_X9126Q
  履歴   :
    2010-07-05  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- メール送信管理No採番、取得
  PROCEDURE pr_get_sendmail_no(
    p_ccn           IN  c_x208d.ccn%TYPE,
    p_vendor        IN  c_x208d.vendor%TYPE,
    p_pur_loc       IN  c_x208d.pur_loc%TYPE,
    p_num_type      IN  c_x208d.num_type%TYPE,
    p_ret_code      OUT NUMBER,
    p_sendmail_no   OUT c_x206d.sendmail_no%TYPE,
    p_user_id       IN  c_x208d.update_id%TYPE      DEFAULT '',
    p_program_id    IN  c_x208d.update_program%TYPE DEFAULT '',
    p_max_retry     IN  NUMBER                      DEFAULT 0);

  -- 通し番号最終値取得（共通ファンクション）
  --!※通し番号桁溢れ時にエラー番号「-20001」で例外が返る。
  --!  例外メッセージは「通し番号桁溢れ例外」
  FUNCTION fn_get_last_seq(
    p_ccn         IN  c_x208d.ccn%TYPE,
    p_vendor      IN  c_x208d.vendor%TYPE,
    p_pur_loc     IN  c_x208d.pur_loc%TYPE,
    p_num_type    IN  c_x208d.num_type%TYPE,
    p_min_seq     IN  c_x115d.min_seq%TYPE,
    p_max_seq     IN  c_x115d.max_seq%TYPE,
    p_inc_seq     IN  c_x115d.inc_seq%TYPE,
    p_time_str    IN  c_x208d.time_str%TYPE,
    p_user_id     IN  c_x208d.update_id%TYPE,
    p_program_id  IN  c_x208d.update_program%TYPE)
    RETURN c_x208d.last_seq%TYPE;

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_X9126Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9126Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9126Q';
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';
  c_default_max_retry   CONSTANT NUMBER := 15;
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : メール送信管理No採番、取得
  概要   : メール送信管理Noを採番し、取得する。
  名前   : pr_get_sendmail_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn         : IN  会社コード
    p_vendor      : IN  仕入先
    p_pur_loc     : IN  購買LOC
    p_num_type    : IN  番号種別
    p_ret_code    : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_sendmail_no : OUT メール送信管理No（形式: vvvvvyynnnn）
    p_user_id     : IN  ユーザID（デフォールト値: 空）
    p_program_id  : IN  プログラムID（デフォールト値: 空）
    p_max_retry   : IN  最大再試行回数（デフォールト値: 0）
*******************************************************************************/
PROCEDURE pr_get_sendmail_no(
  p_ccn           IN  c_x208d.ccn%TYPE,
  p_vendor        IN  c_x208d.vendor%TYPE,
  p_pur_loc       IN  c_x208d.pur_loc%TYPE,
  p_num_type      IN  c_x208d.num_type%TYPE,
  p_ret_code      OUT NUMBER,
  p_sendmail_no   OUT c_x206d.sendmail_no%TYPE,
  p_user_id       IN  c_x208d.update_id%TYPE      DEFAULT '',
  p_program_id    IN  c_x208d.update_program%TYPE DEFAULT '',
  p_max_retry     IN  NUMBER                      DEFAULT 0)
IS

  v_min_seq         c_x115d.min_seq%TYPE;     -- 作業用通し番号最小値
  v_max_seq         c_x115d.max_seq%TYPE;     -- 作業用通し番号最大値
  v_inc_seq         c_x115d.inc_seq%TYPE;     -- 作業用通し番号増分値
  v_max_retry       c_x115d.max_retry%TYPE;   -- 作業用最大試行回数
  v_last_seq        c_x208d.last_seq%TYPE;    -- 作業用通し番号最終値
  v_time_str        c_x208d.time_str%TYPE;    -- 作業用メール送信管理No年文字列
  v_new_sendmail_no c_x206d.sendmail_no%TYPE; -- 作業用新メール送信管理No
  v_yes             VARCHAR2(1);              -- 作業用存在フラグ

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_sendmail_no';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- メール送信管理No採番ルールを取得
  SELECT x.min_seq,
         x.max_seq,
         x.inc_seq,
         CASE
           WHEN p_max_retry > 0 THEN
             p_max_retry
           WHEN p_max_retry = 0 AND x.max_retry > 0 THEN
             x.max_retry
           ELSE
             c_default_max_retry
         END
    INTO v_min_seq,
         v_max_seq,
         v_inc_seq,
         v_max_retry
    FROM c_x115d x
   WHERE x.ccn      = p_ccn
     AND x.mas_loc  = c_mas_loc_all
     AND x.num_type = p_num_type;

  -- システム日付からメール送信管理Noの構成要素の年文字列を生成
  v_time_str := TO_CHAR(SYSDATE, 'YY');

  FOR i IN 1..v_max_retry LOOP

    -- 通し番号最終値を取得
    v_last_seq :=
      C_X9126Q.fn_get_last_seq(
        p_ccn,
        p_vendor,
        p_pur_loc,
        p_num_type,
        v_min_seq,
        v_max_seq,
        v_inc_seq,
        v_time_str,
        p_user_id,
        NVL(RTRIM(p_program_id, ' '), c_program_name));

    -- 新メール送信管理Noを組立て
    v_new_sendmail_no :=
      p_vendor || v_time_str || TO_CHAR(v_last_seq, 'FM0000');

    -- 新メール送信管理Noを重複チェック
    BEGIN

      SELECT 'Y'
        INTO v_yes
        FROM c_x206d x
       WHERE x.ccn         = p_ccn
         AND x.sendmail_no = v_new_sendmail_no;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
      -- 見つからなかった場合（重複していなかった場合）

        -- 新メール送信管理Noを格納
        p_sendmail_no := v_new_sendmail_no;
        -- 処理結果コードに正常終了を設定
        p_ret_code := c_ret_code_ok;
        EXIT;

      WHEN DUP_VAL_ON_INDEX THEN
      -- 新メール送信管理Noが重複した場合（再試行）

        NULL;

    END;

  END LOOP;
  -- 最大再試行回数を超えて重複していない新メール送信管理Noが得られなければ、
  -- 異常終了

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_sendmail_no;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 通し番号最終値採番、取得（仕入先、購買LOC指定版）
  概要   : 通し番号最終値を採番し、返す。
  名前   : fn_get_last_seq
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_vendor     : IN  仕入先
    p_pur_loc    : IN  購買LOC
    p_num_type   : IN  番号種別
    p_min_seq    : IN  番号最小値
    p_max_seq    : IN  番号最大値
    p_inc_seq    : IN  番号増分値
    p_time_str   : IN  年月文字列
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
--------------------------------------------------------------------------------
  返り値
    c_x208d.last_seq%TYPE : 通し番号最終値
*******************************************************************************/
FUNCTION fn_get_last_seq(
  p_ccn         IN  c_x208d.ccn%TYPE,
  p_vendor      IN  c_x208d.vendor%TYPE,
  p_pur_loc     IN  c_x208d.pur_loc%TYPE,
  p_num_type    IN  c_x208d.num_type%TYPE,
  p_min_seq     IN  c_x115d.min_seq%TYPE,
  p_max_seq     IN  c_x115d.max_seq%TYPE,
  p_inc_seq     IN  c_x115d.inc_seq%TYPE,
  p_time_str    IN  c_x208d.time_str%TYPE,
  p_user_id     IN  c_x208d.update_id%TYPE,
  p_program_id  IN  c_x208d.update_program%TYPE)
  RETURN c_x208d.last_seq%TYPE
IS

  PRAGMA AUTONOMOUS_TRANSACTION;                    -- ローカルトランザクション

  v_last_seq            c_x208d.last_seq%TYPE;      -- 通し番号最終値
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_last_seq';

  -- 通し番号最終値を取得（行ロック）
  BEGIN

    SELECT x.last_seq + p_inc_seq
      INTO v_last_seq
      FROM c_x208d x
     WHERE x.ccn      = p_ccn
       AND x.vendor   = p_vendor
       AND x.pur_loc  = p_pur_loc
       AND x.num_type = p_num_type
       AND x.time_str = p_time_str
       FOR UPDATE;

    IF v_last_seq > p_max_seq THEN
    -- 通し番号最終値が最大値を超えた場合

      -- 通し番号桁溢れ例外
      RAISE_APPLICATION_ERROR(-20001, '通し番号桁溢れ例外');

    END IF;

    -- 通し番号最終値を更新
    UPDATE c_x208d x
       SET x.last_seq       = v_last_seq,
           x.lock_date      = TRUNC(SYSDATE),
           x.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           x.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           x.update_program = p_program_id,
           x.update_id      = COALESCE(p_user_id, GLOVIA.term,
                                c_glovia_null_string)
     WHERE x.ccn      = p_ccn
       AND x.vendor   = p_vendor
       AND x.pur_loc  = p_pur_loc
       AND x.num_type = p_num_type
       AND x.time_str = p_time_str;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN
    -- 通し番号最終値がなかった場合（新規期間に入った場合）

      -- 通し番号最終値に最小値を設定
      v_last_seq := p_min_seq;

      -- 通し番号最終値を新規追加
      INSERT
        INTO c_x208d (
             ccn,
             vendor,
             pur_loc,
             num_type,
             time_str,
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
             p_vendor,
             p_pur_loc,
             p_num_type,
             p_time_str,
             v_last_seq,
             TRUNC(SYSDATE),
             TO_CHAR(SYSDATE, 'HH24MISS'),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             p_program_id,
             COALESCE(p_user_id, GLOVIA.term, c_glovia_null_string),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             p_program_id,
             COALESCE(p_user_id, GLOVIA.term, c_glovia_null_string));

  END;

  -- 更新を確定（行ロックを解除）
  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN v_last_seq;

EXCEPTION

  WHEN OTHERS THEN

    -- 行ロックを解除
    ROLLBACK;

    RAISE;

END fn_get_last_seq;

END C_X9126Q;
/
