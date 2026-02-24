CREATE OR REPLACE PACKAGE C_X9127Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : メール送信処理ジョブNo採番
  概要   : メール送信処理ジョブNo採番を採番し、取得する。
  名前   : C_X9127Q
  履歴   :
    2010-07-05  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- メール送信処理ジョブNo採番、取得
  PROCEDURE pr_get_sendmail_job_no(
    p_ccn              IN  c_x115d.ccn%TYPE,
    p_num_type         IN  c_x115d.num_type%TYPE,
    p_ret_code         OUT NUMBER,
    p_sendmail_job_no  OUT c_x206d.sendmail_job_no%TYPE,
    p_user_id          IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id       IN  c_x204d.update_program%TYPE DEFAULT '',
    p_max_retry        IN  NUMBER                      DEFAULT 0);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_X9127Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9127Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9127Q';
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';
  c_default_max_retry   CONSTANT NUMBER := 15;
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : メール送信処理ジョブNo採番、取得
  概要   : メール送信処理ジョブNoを採番し、取得する。
  名前   : pr_get_sendmail_job_no
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_num_type        : IN  番号種別
    p_ret_code        : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_sendmail_job_no : OUT メール送信処理ジョブNo（形式: J-mlc-yymm-nnnnn）
    p_user_id         : IN  ユーザID（デフォールト値: 空）
    p_program_id      : IN  プログラムID（デフォールト値: 空）
    p_max_retry       : IN  最大再試行回数（デフォールト値: 0）
*******************************************************************************/
PROCEDURE pr_get_sendmail_job_no(
  p_ccn              IN  c_x115d.ccn%TYPE,
  p_num_type         IN  c_x115d.num_type%TYPE,
  p_ret_code         OUT NUMBER,
  p_sendmail_job_no  OUT c_x206d.sendmail_job_no%TYPE,
  p_user_id          IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id       IN  c_x204d.update_program%TYPE DEFAULT '',
  p_max_retry        IN  NUMBER                      DEFAULT 0)
IS

  v_min_seq             c_x115d.min_seq%TYPE;       -- 作業用通し番号最小値
  v_max_seq             c_x115d.max_seq%TYPE;       -- 作業用通し番号最大値
  v_inc_seq             c_x115d.inc_seq%TYPE;       -- 作業用通し番号増分値
  v_max_retry           c_x115d.max_retry%TYPE;     -- 作業用最大試行回数
  v_last_seq            c_x204d.last_seq%TYPE;      -- 作業用通し番号最終値
  v_time_str            c_x204d.time_str%TYPE;      -- ダミー年月日文字列
  v_new_sendmail_job_no c_x206d.sendmail_job_no%TYPE;
                                                    -- 作業用新メール送信処理ジョブNo
  v_yes                 VARCHAR2(1);                -- 作業用存在フラグ

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_sendmail_job_no';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- メール送信処理ジョブNo採番ルールを取得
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

  -- ダミーの年月日文字列を生成
  v_time_str := c_glovia_null_string;

  FOR i IN 1..v_max_retry LOOP

    -- 通し番号最終値を取得
    v_last_seq :=
      C_X9122Q.fn_get_last_seq(
        p_ccn,
        c_mas_loc_all,
        p_num_type,
        v_min_seq,
        v_max_seq,
        v_inc_seq,
        v_time_str,
        p_user_id,
        NVL(RTRIM(p_program_id, ' '), c_program_name));

    -- 新メール送信処理ジョブNoを組立て
    v_new_sendmail_job_no := TO_CHAR(v_last_seq, 'FM0000000000');

    -- 新メール送信処理ジョブNoを重複チェック
    BEGIN

      SELECT 'Y'
        INTO v_yes
        FROM c_x206d x
       WHERE x.ccn             = p_ccn
         AND x.sendmail_job_no = v_new_sendmail_job_no;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
      -- 見つからなかった場合（重複していなかった場合）

        -- 新メール送信処理ジョブNoを格納
        p_sendmail_job_no := v_new_sendmail_job_no;
        -- 処理結果コードに正常終了を設定
        p_ret_code := c_ret_code_ok;
        EXIT;

      WHEN DUP_VAL_ON_INDEX THEN
      -- 新メール送信処理ジョブNoが重複した場合（再試行）

        NULL;

    END;

  END LOOP;
  -- 最大再試行回数を超えて重複していない新メール送信処理ジョブNoが得られな
  -- ければ、異常終了

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_sendmail_job_no;

END C_X9127Q;
/
