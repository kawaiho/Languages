CREATE OR REPLACE PACKAGE C_C9111Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 注文書発行No採番
  概要   : 注文書発行Noを採番し、取得する。または、戻し入れる。
  名前   : C_C9111Q
  履歴   :
    2010-01-18  CR)ISHIDA  新規作成
*******************************************************************************/

  -- 注文書発行No採番、取得
  PROCEDURE pr_get_issue_order_num(
    p_ccn               IN  c_x115d.ccn%TYPE,
    p_mas_loc           IN  c_x115d.mas_loc%TYPE,
    p_num_type          IN  c_x115d.num_type%TYPE,
    p_user_id           IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id        IN  c_x204d.update_program%TYPE DEFAULT '',
    p_max_retry         IN  NUMBER                      DEFAULT 0,
    p_ret_code          OUT NUMBER,
    p_issue_order_num   OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_C9111Q;
/

CREATE OR REPLACE PACKAGE BODY C_C9111Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C9111Q';
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 注文書発行No採番、取得
  概要   : 注文書発行Noを採番し、取得する。
  名前   : pr_get_issue_order_num
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_mas_loc         : IN  マスタLOC
    p_num_type        : IN  番号種別
    p_ret_code        : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_issue_order_num : OUT 注文書発行No（形式: pyymmddnnn）
    p_user_id         : IN  ユーザID（デフォールト値: 空）
    p_program_id      : IN  プログラムID（デフォールト値: 空）
    p_max_retry       : IN  最大再試行回数（デフォールト値: 0）
*******************************************************************************/
PROCEDURE pr_get_issue_order_num(
  p_ccn               IN  c_x115d.ccn%TYPE,
  p_mas_loc           IN  c_x115d.mas_loc%TYPE,
  p_num_type          IN  c_x115d.num_type%TYPE,
  p_user_id           IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id        IN  c_x204d.update_program%TYPE DEFAULT '',
  p_max_retry         IN  NUMBER                      DEFAULT 0,
  p_ret_code          OUT NUMBER,
  p_issue_order_num   OUT VARCHAR2)
IS

  v_prefix               c_x115d.prefix%TYPE;         -- 作業用注文書発行Noプレフィックス
  v_min_seq              c_x115d.min_seq%TYPE;        -- 作業用通し番号初期値
  v_max_seq              c_x115d.max_seq%TYPE;        -- 作業用通し番号最大値
  v_inc_seq              c_x115d.inc_seq%TYPE;        -- 作業用通し番号増分値
  v_max_retry            c_x115d.max_retry%TYPE;      -- 作業用最大試行回数
  v_last_seq             c_x204d.last_seq%TYPE;       -- 作業用通し番号最終値
  v_time_str             VARCHAR2(6);                 -- 作業用注文書発行No年月文字列
  v_new_issue_order_num  c_c204d.order_issue_no%TYPE; -- 作業用新注文書発行No
  v_yes                  VARCHAR2(1);                 -- 作業用存在フラグ

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_issue_order_num';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- 注文書発行No採番ルールを取得
  SELECT x.prefix,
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
     AND x.mas_loc  = c_mas_loc_all
     AND x.num_type = p_num_type;

  -- システム日付から注文書発行Noの構成要素の年月日文字列を取得
  v_time_str := TO_CHAR(SYSDATE, 'YYMMDD');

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

    -- 新注文書発行Noを組立て
    v_new_issue_order_num :=
      v_prefix || v_time_str || TO_CHAR(v_last_seq, 'FM000');

    -- 新注文書発行Noを重複チェック
    BEGIN

      SELECT 'Y'
        INTO v_yes
        FROM c_c204d c
       WHERE c.ccn            = p_ccn
         AND c.order_issue_no = v_new_issue_order_num;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
      -- 見つからなかった場合（重複していなかった場合）

        -- 新注文書発行Noを格納
        p_issue_order_num := v_new_issue_order_num;
        -- 処理結果コードに正常終了を設定
        p_ret_code := c_ret_code_ok;
        EXIT;

      WHEN DUP_VAL_ON_INDEX THEN
      -- 新注文書発行Noが重複した場合（再試行）

        NULL;

    END;

  END LOOP;
  -- 最大再試行回数を超えて重複していない新注文書発行Noが得られなければ、
  -- 異常終了

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 異常終了
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);
    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_issue_order_num;

END C_C9111Q;
/
