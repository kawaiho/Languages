CREATE OR REPLACE PACKAGE C_X9122Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : peve受入No採番
  概要   : peve受入Noを採番し、取得する。または、戻し入れる。
  名前   : C_X9122Q
  履歴   :
    2010-03-02  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- peve受入No採番、取得
  PROCEDURE pr_get_recv_no(
    p_ccn              IN  c_x115d.ccn%TYPE,
    p_mas_loc          IN  c_x115d.mas_loc%TYPE,
    p_num_type         IN  c_x115d.num_type%TYPE,
    p_peve_order_date  IN  DATE,
    p_ret_code         OUT NUMBER,
    p_recv_no          OUT c_c205d.recv_no%TYPE,
    p_user_id          IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id       IN  c_x204d.update_program%TYPE DEFAULT '',
    p_max_retry        IN  NUMBER                      DEFAULT 0);

  -- peve受入No戻入れ
  PROCEDURE pr_unget_recv_no(
    p_ccn         IN  c_x115d.ccn%TYPE,
    p_mas_loc     IN  c_x115d.mas_loc%TYPE,
    p_num_type    IN  c_x115d.num_type%TYPE,
    p_recv_no     IN  c_c205d.recv_no%TYPE,
    p_ret_code    OUT NUMBER,
    p_user_id     IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id  IN  c_x204d.update_program%TYPE DEFAULT '');

  -- 通し番号最終値取得（共通ファンクション）
  --!※通し番号桁溢れ時にエラー番号「-20001」で例外が返る。
  --!  例外メッセージは「通し番号桁溢れ例外」
  FUNCTION fn_get_last_seq(
    p_ccn         IN  c_x115d.ccn%TYPE,
    p_mas_loc     IN  c_x115d.mas_loc%TYPE,
    p_num_type    IN  c_x115d.num_type%TYPE,
    p_min_seq     IN  c_x115d.min_seq%TYPE,
    p_max_seq     IN  c_x115d.max_seq%TYPE,
    p_inc_seq     IN  c_x115d.inc_seq%TYPE,
    p_time_str    IN  c_x204d.time_str%TYPE,
    p_user_id     IN  c_x204d.update_id%TYPE,
    p_program_id  IN  c_x204d.update_program%TYPE)
    RETURN c_x204d.last_seq%TYPE;

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_X9122Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9122Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9122Q';
  c_mas_loc_any         CONSTANT VARCHAR2(3) := 'ANY';

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve受入No採番、取得
  概要   : peve受入Noを採番し、取得する。
  名前   : pr_get_recv_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_mas_loc          : IN  マスタLOC
    p_num_type         : IN  番号種別
    p_peve_order_date  : IN  処理日付
    p_ret_code         : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_recv_no          : OUT peve受入No（形式: Rx-mlc-yymm-nnnnn）
    p_user_id          : IN  ユーザID（デフォールト値: 空）
    p_program_id       : IN  プログラムID（デフォールト値: 空）
    p_max_retry        : IN  最大再試行回数（デフォールト値: 0）
*******************************************************************************/
PROCEDURE pr_get_recv_no(
  p_ccn              IN  c_x115d.ccn%TYPE,
  p_mas_loc          IN  c_x115d.mas_loc%TYPE,
  p_num_type         IN  c_x115d.num_type%TYPE,
  p_peve_order_date  IN  DATE,
  p_ret_code         OUT NUMBER,
  p_recv_no          OUT c_c205d.recv_no%TYPE,
  p_user_id          IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id       IN  c_x204d.update_program%TYPE DEFAULT '',
  p_max_retry        IN  NUMBER                      DEFAULT 0)
IS

  v_prefix        c_x115d.prefix%TYPE;    -- 作業用peve受入Noプレフィックス
  v_min_seq       c_x115d.min_seq%TYPE;   -- 作業用通し番号最小値
  v_max_seq       c_x115d.max_seq%TYPE;   -- 作業用通し番号最大値
  v_inc_seq       c_x115d.inc_seq%TYPE;   -- 作業用通し番号増分値
  v_max_retry     c_x115d.max_retry%TYPE; -- 作業用最大試行回数
  v_last_seq      c_x204d.last_seq%TYPE;  -- 作業用通し番号最終値
  v_time_str      c_x204d.time_str%TYPE;  -- 作業用peve受入No年月文字列
  v_new_recv_no   c_c205d.recv_no%TYPE;   -- 作業用新peve受入No
  v_yes           VARCHAR2(1);            -- 作業用存在フラグ

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_recv_no';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- peve受入No採番ルールを取得
  SELECT x.prefix || '-' || p_mas_loc || '-',
         x.min_seq,
         x.max_seq,
         x.inc_seq,
         CASE
           WHEN p_max_retry > 0 THEN
             p_max_retry
           WHEN p_max_retry = 0 AND x.max_retry > 0 THEN
             x.max_retry
           ELSE
             15
         END
    INTO v_prefix,
         v_min_seq,
         v_max_seq,
         v_inc_seq,
         v_max_retry
    FROM c_x115d x
   WHERE x.ccn      = p_ccn
     AND x.mas_loc  = c_mas_loc_any
     AND x.num_type = p_num_type;

  -- システム日付からpeve受入Noの構成要素の年月文字列を生成
  v_time_str := TO_CHAR(p_peve_order_date, 'YYMM');

  FOR i IN 1..v_max_retry LOOP

    -- 通し番号最終値を取得
    v_last_seq :=
      C_X9122Q.fn_get_last_seq(
        p_ccn,
        p_mas_loc,
        p_num_type,
        v_min_seq,
        v_max_seq,
        v_inc_seq,
        v_time_str,
        p_user_id,
        NVL(RTRIM(p_program_id, ' '), c_program_name));

    -- 新peve受入Noを組立て
    v_new_recv_no :=
      v_prefix || v_time_str || '-' || TO_CHAR(v_last_seq, 'FM00000');

    -- 新peve受入Noを重複チェック
    BEGIN

      SELECT 'Y'
        INTO v_yes
        FROM c_c205d c
       WHERE c.ccn     = p_ccn
         AND c.mas_loc = p_mas_loc
         AND c.recv_no = v_new_recv_no;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
      -- 見つからなかった場合（重複していなかった場合）

        -- 新peve受入Noを格納
        p_recv_no := v_new_recv_no;
        -- 処理結果コードに正常終了を設定
        p_ret_code := c_ret_code_ok;
        EXIT;

      WHEN DUP_VAL_ON_INDEX THEN
      -- 新peve受入Noが重複した場合（再試行）

        NULL;

    END;

  END LOOP;
  -- 最大再試行回数を超えて重複していない新peve受入Noが得られなければ、
  -- 異常終了

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- 異常終了
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);
    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_recv_no;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 通し番号最終値採番、取得（マスタLOC指定版）
  概要   : 通し番号最終値を採番し、返す。
  名前   : fn_get_last_seq
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
    p_num_type   : IN  番号種別
    p_min_seq    : IN  番号最小値
    p_max_seq    : IN  番号最大値
    p_inc_seq    : IN  番号増分値
    p_time_str   : IN  年月文字列
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
--------------------------------------------------------------------------------
  返り値
    c_x204d.last_seq%TYPE : 通し番号最終値
*******************************************************************************/
FUNCTION fn_get_last_seq(
  p_ccn         IN  c_x115d.ccn%TYPE,
  p_mas_loc     IN  c_x115d.mas_loc%TYPE,
  p_num_type    IN  c_x115d.num_type%TYPE,
  p_min_seq     IN  c_x115d.min_seq%TYPE,
  p_max_seq     IN  c_x115d.max_seq%TYPE,
  p_inc_seq     IN  c_x115d.inc_seq%TYPE,
  p_time_str    IN  c_x204d.time_str%TYPE,
  p_user_id     IN  c_x204d.update_id%TYPE,
  p_program_id  IN  c_x204d.update_program%TYPE)
  RETURN c_x204d.last_seq%TYPE
IS

  PRAGMA AUTONOMOUS_TRANSACTION;                    -- ローカルトランザクション

  v_last_seq            c_x204d.last_seq%TYPE;      -- 通し番号最終値
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_get_last_seq';

  -- 通し番号最終値を取得（行ロック）
  BEGIN

    SELECT x.last_seq + p_inc_seq
      INTO v_last_seq
      FROM c_x204d x
     WHERE x.ccn      = p_ccn
       AND x.mas_loc  = p_mas_loc
       AND x.num_type = p_num_type
       AND x.time_str = p_time_str
       FOR UPDATE;

    IF v_last_seq > p_max_seq THEN
    -- 通し番号最終値が最大値を超えた場合

      -- 通し番号桁溢れ例外
      RAISE_APPLICATION_ERROR(-20001, '通し番号桁溢れ例外');

    END IF;

    -- 通し番号最終値を更新
    UPDATE c_x204d x
       SET x.last_seq       = v_last_seq,
           x.lock_date      = TRUNC(SYSDATE),
           x.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           x.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           x.update_program = p_program_id,
           x.update_id      = COALESCE(p_user_id, GLOVIA.term, ' ')
     WHERE x.ccn      = p_ccn
       AND x.mas_loc  = p_mas_loc
       AND x.num_type = p_num_type
       AND x.time_str = p_time_str;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN
    -- 通し番号最終値がなかった場合（新規期間に入った場合）

      -- 通し番号最終値に最小値を設定
      v_last_seq := p_min_seq;

      -- 通し番号最終値を新規追加
      INSERT
        INTO c_x204d (
             ccn,
             mas_loc,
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
             p_mas_loc,
             p_num_type,
             p_time_str,
             v_last_seq,
             TRUNC(SYSDATE),
             TO_CHAR(SYSDATE, 'HH24MISS'),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             p_program_id,
             COALESCE(p_user_id, GLOVIA.term, ' '),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             p_program_id,
             COALESCE(p_user_id, GLOVIA.term, ' '));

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

/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve受入No戻入れ
  概要   : peve受入Noを戻し入れる。
  名前   : pr_unget_recv_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
    p_num_type   : IN  番号種別
    p_recv_no    : IN  peve受入No（形式: Rx-mlc-yymm-nnnnn）
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_user_id    : IN  ユーザID（デフォールト値: 空）
    p_program_id : IN  プログラムID（デフォールト値: 空）
*******************************************************************************/
PROCEDURE pr_unget_recv_no(
  p_ccn         IN  c_x115d.ccn%TYPE,
  p_mas_loc     IN  c_x115d.mas_loc%TYPE,
  p_num_type    IN  c_x115d.num_type%TYPE,
  p_recv_no     IN  c_c205d.recv_no%TYPE,
  p_ret_code    OUT NUMBER,
  p_user_id     IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id  IN  c_x204d.update_program%TYPE DEFAULT '')
IS

  PRAGMA AUTONOMOUS_TRANSACTION;            -- ローカルトランザクション

  v_prefix          c_x115d.prefix%TYPE;    -- 作業用peve受入Noプレフィックス
  v_mas_loc         c_x115d.mas_loc%TYPE;   -- 作業用peve受入NoマスタLOC
  v_prefix2         c_x115d.prefix%TYPE;    -- 作業用peve受入Noプレフィックス
  v_min_seq         c_x115d.min_seq%TYPE;   -- 作業用通し番号最小値
  v_max_seq         c_x115d.max_seq%TYPE;   -- 作業用通し番号最大値
  v_inc_seq         c_x115d.inc_seq%TYPE;   -- 作業用通し番号増分値
  v_time_str        c_x204d.time_str%TYPE;  -- 作業用peve受入No年月文字列
  v_current_seq     c_x204d.last_seq%TYPE;  -- 現行通し番号最終値
  v_last_seq        c_x204d.last_seq%TYPE;  -- 最終通し番号

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_unget_recv_no';

  -- 処理結果コードを初期設定（警告終了）
  p_ret_code := c_ret_code_warning;

  -- 戻入れpeve受入Noのプレフィクス、マスタLOC, 年月文字列、通し番号を取得
  v_prefix      := SUBSTR(p_recv_no, 1, 2);
  v_mas_loc     := SUBSTR(p_recv_no, 4, 3);
  v_time_str    := SUBSTR(p_recv_no, 8, 4);
  v_current_seq := TO_NUMBER(SUBSTR(p_recv_no, 13, 5));

  IF v_mas_loc != p_mas_loc THEN
  -- マスタLOCが一致しない場合

    RAISE_APPLICATION_ERROR(-20002, 'マスタLOC違い例外');

  END IF;

  -- peve受入No採番ルールを取得
  SELECT x.prefix,
         x.min_seq,
         x.max_seq,
         x.inc_seq
    INTO v_prefix2,
         v_min_seq,
         v_max_seq,
         v_inc_seq
    FROM c_x115d x
   WHERE x.ccn      = p_ccn
     AND x.mas_loc  = c_mas_loc_any
     AND x.num_type = p_num_type;

  IF v_prefix2 != v_prefix THEN
  -- プレフィクスが一致しない場合

    RAISE_APPLICATION_ERROR(-20003, 'プレフィクス違い例外');

  END IF;

  IF v_current_seq < v_min_seq OR v_current_seq > v_max_seq THEN
  -- 通し番号が最小値未満または最大値超えの場合

    RAISE_APPLICATION_ERROR(-20004, '通し番号範囲外例外');

  END IF;

  BEGIN

    -- 直前の通し番号最終値を取得
    SELECT x.last_seq - v_inc_seq
      INTO v_last_seq
      FROM c_x204d x
     WHERE x.ccn      = p_ccn
       AND x.mas_loc  = p_mas_loc
       AND x.num_type = p_num_type
       AND x.time_str = v_time_str
       AND x.last_seq = v_current_seq
       AND NOT EXISTS (
             SELECT *
               FROM c_c205d c
              WHERE c.ccn     = p_ccn
                AND c.mas_loc = p_mas_loc
                AND c.recv_no = p_recv_no)
       FOR UPDATE;

    -- 通し番号最終値を更新
    UPDATE c_x204d x
       SET x.last_seq       = v_last_seq,
           x.lock_date      = TRUNC(SYSDATE),
           x.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           x.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           x.update_program = NVL(RTRIM(p_program_id, ' '), c_program_name),
           x.update_id      = COALESCE(p_user_id, GLOVIA.term, ' ')
     WHERE x.ccn      = p_ccn
       AND x.mas_loc  = p_mas_loc
       AND x.num_type = p_num_type
       AND x.time_str = v_time_str
       AND x.last_seq = v_current_seq;

    -- 処理結果コードに正常終了を設定
    p_ret_code := c_ret_code_ok;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN
    -- 番号最終値が一致しないか、peve受入Noに使用されている場合

      NULL;

  END;

  -- 更新を確定（行ロックを解除）
  COMMIT;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 行ロックを解除
    ROLLBACK;
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);
    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_unget_recv_no;

END C_X9122Q;
/
