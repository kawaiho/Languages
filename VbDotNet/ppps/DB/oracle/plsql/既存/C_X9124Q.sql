CREATE OR REPLACE PACKAGE C_X9124Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 伝票番号採番
  概要   : 伝票番号を採番し、取得する。または、戻し入れる。
  名前   : C_X9124Q
  履歴   :
    2010-03-08  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 伝票番号採番、取得
  PROCEDURE pr_get_peve_order_num(
    p_ccn             IN  c_x115d.ccn%TYPE,
    p_mas_loc         IN  c_x115d.mas_loc%TYPE,
    p_num_type        IN  c_x115d.num_type%TYPE,
    p_ret_code        OUT NUMBER,
    p_peve_order_num  OUT VARCHAR2,
    p_user_id         IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id      IN  c_x204d.update_program%TYPE DEFAULT '');

  -- 通し番号最終値取得（年月日文字列返却版。共通ファンクション）
  FUNCTION fn_get_last_seq(
    p_ccn         IN     c_x115d.ccn%TYPE,
    p_mas_loc     IN     c_x115d.mas_loc%TYPE,
    p_num_type    IN     c_x115d.num_type%TYPE,
    p_min_seq     IN     c_x115d.min_seq%TYPE,
    p_max_seq     IN     c_x115d.max_seq%TYPE,
    p_inc_seq     IN     c_x115d.inc_seq%TYPE,
    p_time_str    IN OUT c_x204d.time_str%TYPE,
    p_user_id     IN     c_x204d.update_id%TYPE,
    p_program_id  IN     c_x204d.update_program%TYPE)
    RETURN c_x204d.last_seq%TYPE;

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_X9124Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9124Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9124Q';
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';

  -- グローバル変数
  g_new_peve_order_num  VARCHAR2(5);                  -- 新伝票番号
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 伝票番号採番、取得
  概要   : 伝票番号を採番し、取得する。
  名前   : pr_get_peve_order_num
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_mas_loc        : IN  マスタLOC
    p_num_type       : IN  番号種別
    p_ret_code       : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_peve_order_num : OUT 伝票番号（形式: annnn）
    p_user_id        : IN  ユーザID（デフォールト値: 空）
    p_program_id     : IN  プログラムID（デフォールト値: 空）
*******************************************************************************/
PROCEDURE pr_get_peve_order_num(
  p_ccn             IN  c_x115d.ccn%TYPE,
  p_mas_loc         IN  c_x115d.mas_loc%TYPE,
  p_num_type        IN  c_x115d.num_type%TYPE,
  p_ret_code        OUT NUMBER,
  p_peve_order_num  OUT VARCHAR2,
  p_user_id         IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id      IN  c_x204d.update_program%TYPE DEFAULT '')
IS

  v_min_seq             c_x115d.min_seq%TYPE;   -- 作業用通し番号最小値
  v_max_seq             c_x115d.max_seq%TYPE;   -- 作業用通し番号最大値
  v_inc_seq             c_x115d.inc_seq%TYPE;   -- 作業用通し番号増分値
  v_last_seq            c_x204d.last_seq%TYPE;  -- 作業用通し番号最終値
  v_time_str            c_x204d.time_str%TYPE;  -- 作業用伝票番号年月日文字列
  v_new_peve_order_num  VARCHAR2(5);            -- 作業用新伝票番号
  v_yes                 VARCHAR2(1);            -- 作業用存在フラグ

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_peve_order_num';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- 伝票番号採番ルールを取得
  SELECT x.min_seq,
         x.max_seq,
         x.inc_seq
    INTO v_min_seq,
         v_max_seq,
         v_inc_seq
    FROM c_x115d x
   WHERE x.ccn      = p_ccn
     AND x.mas_loc  = c_mas_loc_all
     AND x.num_type = p_num_type;

  -- 採番管理テーブルから最新年月日文字列を取得
  SELECT MAX(x.time_str)
    INTO v_time_str
    FROM c_x204d x
   WHERE x.ccn      = p_ccn
     AND x.mas_loc  = c_mas_loc_all
     AND x.num_type = p_num_type;

  IF v_time_str IS NULL THEN
  -- 見つからなかった場合

    -- システム日付から伝票番号の構成要素の年月日文字列を生成
    v_time_str := '[' || TO_CHAR(SYSDATE, 'YYMMDD') || '0]A';

  END IF;

  -- 通し番号最終値を取得
  v_last_seq :=
    C_X9124Q.fn_get_last_seq(
      p_ccn,
      c_mas_loc_all,
      p_num_type,
      v_min_seq,
      v_max_seq,
      v_inc_seq,
      v_time_str,
      p_user_id,
      NVL(RTRIM(p_program_id, ' '), c_program_name));

  -- 新伝票番号を組立て
  p_peve_order_num := SUBSTR(v_time_str, -1) || TO_CHAR(v_last_seq, 'FM0000');

  -- 処理結果コードを設定
  p_ret_code := c_ret_code_ok;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 異常終了
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);
    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_peve_order_num;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 通し番号最終値採番、取得（年月日文字列返却版）
  概要   : 通し番号最終値を採番し、返す。
  名前   : fn_get_last_seq
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
    p_num_type   : IN  番号種別
    p_min_seq    : IN  通し番号最小値
    p_max_seq    : IN  通し番号最大値
    p_inc_seq    : IN  通し番号増分値
    p_time_str   : I/O 伝票番号年月文字列
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
--------------------------------------------------------------------------------
  返り値
    c_x204d.last_seq%TYPE : 通し番号最終値
*******************************************************************************/
FUNCTION fn_get_last_seq(
  p_ccn         IN     c_x115d.ccn%TYPE,
  p_mas_loc     IN     c_x115d.mas_loc%TYPE,
  p_num_type    IN     c_x115d.num_type%TYPE,
  p_min_seq     IN     c_x115d.min_seq%TYPE,
  p_max_seq     IN     c_x115d.max_seq%TYPE,
  p_inc_seq     IN     c_x115d.inc_seq%TYPE,
  p_time_str    IN OUT c_x204d.time_str%TYPE,
  p_user_id     IN     c_x204d.update_id%TYPE,
  p_program_id  IN     c_x204d.update_program%TYPE)
  RETURN c_x204d.last_seq%TYPE
IS

  PRAGMA AUTONOMOUS_TRANSACTION;                    -- ローカルトランザクション

  c_alphabet_str        CONSTANT VARCHAR2(26) := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  v_last_seq            c_x204d.last_seq%TYPE;  -- 通し番号最終値
  v_time_str            c_x204d.time_str%TYPE;  -- 作業用年月日文字列
  v_branch_no           VARCHAR2(1);            -- 作業用年月日文字列枝番
  v_slip_char           VARCHAR2(1);            -- 作業用伝票番号文字
  v_index               NUMBER;                 -- 作業用インデクス
  v_count               NUMBER;                 -- 作業用カウンタ
  v_save_active_proc    VARCHAR2(30);           -- 退避実行中プロシジャ名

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

      -- 新しい年月日文字列を生成
      v_time_str := TO_CHAR(SYSDATE, 'YYMMDD');

      -- 現年月日文字列枝番、現伝票番号文字を取得
      --   [yymmddb]a
      --   1234567890
      v_branch_no := SUBSTR(p_time_str, 8, 1);
      v_slip_char := SUBSTR(p_time_str, -1);

      IF v_slip_char = 'Z' THEN

        v_slip_char := 'A';

        IF v_time_str = SUBSTR(p_time_str, 2, 6) THEN
        -- 年月日文字列が現行年月日文字列と同じだった場合

          -- 年月日文字列枝番を更新
          v_branch_no := SUBSTR(TO_CHAR(TO_NUMBER(v_branch_no) + 1), -1);

          -- 念のため、年月日文字列＋枝番以上のエントリを削除
          DELETE
            FROM c_x204d x
           WHERE x.ccn      = p_ccn
             AND x.mas_loc  = p_mas_loc
             AND x.num_type = p_num_type
             AND x.time_str >= '[' || v_time_str || v_branch_no || ']A';

        ELSE
        -- 年月日文字列が現行年月日文字列と異なっていた場合

          v_branch_no := '0';

        END IF;

      ELSE

        v_index := INSTR(c_alphabet_str, v_slip_char) + 1;
        v_slip_char := SUBSTR(c_alphabet_str, v_index, 1);

      END IF;

      p_time_str := '[' || v_time_str || v_branch_no || ']' || v_slip_char;

      -- 通し番号最終値がなかった場合に合流
      RAISE NO_DATA_FOUND;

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

END C_X9124Q;
/
