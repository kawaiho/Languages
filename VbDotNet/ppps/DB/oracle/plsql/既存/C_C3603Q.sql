CREATE OR REPLACE PACKAGE C_C3603Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : スケジュール採番
  概要   : スケジュールを採番し、取得する。または、戻し入れる。
  名前   : C_C3603Q
  履歴   :
    2010-04-23  CR)ISHIDA  新規作成
*******************************************************************************/

  -- スケジュール採番、取得
  PROCEDURE pr_get_rp_sched(
    p_ccn               IN  c_x115d.ccn%TYPE,
    p_num_type          IN  c_x115d.num_type%TYPE,
    p_rp_month          IN  c_c209d.rp_month%TYPE,
    p_user_id           IN  c_x204d.update_id%TYPE      DEFAULT '',
    p_program_id        IN  c_x204d.update_program%TYPE DEFAULT '',
    p_max_retry         IN  NUMBER                      DEFAULT 0,
    p_ret_code          OUT NUMBER,
    p_rp_sched   OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_warning    CONSTANT NUMBER := 1;         -- 警告終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_C3603Q;
/
CREATE OR REPLACE PACKAGE BODY C_C3603Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C3603Q';
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';
  -- 月記号
  g_cv2Month        CONSTANT VARCHAR2(12) := 'ABCDEFGHIJKL';
  g_cv2MonthEx      CONSTANT VARCHAR2(12) := 'MNOPQRSTUVWX';


  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : スケジュール採番、取得
  概要   : スケジュールを採番し、取得する。
  名前   : pr_get_rp_sched
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_num_type        : IN  番号種別
    p_ret_code        : OUT 処理結果コード（正常時: 0、異常時: 2）
    p_rp_sched : OUT スケジュール（形式: pyymmddnnn）
    p_user_id         : IN  ユーザID（デフォールト値: 空）
    p_program_id      : IN  プログラムID（デフォールト値: 空）
    p_max_retry       : IN  最大再試行回数（デフォールト値: 0）
*******************************************************************************/
PROCEDURE pr_get_rp_sched(
  p_ccn               IN  c_x115d.ccn%TYPE,
  p_num_type          IN  c_x115d.num_type%TYPE,
  p_rp_month          IN  c_c209d.rp_month%TYPE,
  p_user_id           IN  c_x204d.update_id%TYPE      DEFAULT '',
  p_program_id        IN  c_x204d.update_program%TYPE DEFAULT '',
  p_max_retry         IN  NUMBER                      DEFAULT 0,
  p_ret_code          OUT NUMBER,
  p_rp_sched   OUT VARCHAR2)
IS

  v_prefix               c_x115d.prefix%TYPE;         -- 作業用スケジュールプレフィックス
  v_min_seq              c_x115d.min_seq%TYPE;        -- 作業用通し番号初期値
  v_max_seq              c_x115d.max_seq%TYPE;        -- 作業用通し番号最大値
  v_inc_seq              c_x115d.inc_seq%TYPE;        -- 作業用通し番号増分値
  v_max_retry            c_x115d.max_retry%TYPE;      -- 作業用最大試行回数
  v_last_seq             c_x204d.last_seq%TYPE;       -- 作業用通し番号最終値
  v_time_str             VARCHAR2(6);                 -- 作業用スケジュール年月文字列
  v_new_rp_sched 		 c_c209d.rp_sched%TYPE; -- 作業用新スケジュール
  v_yes                  VARCHAR2(1);                 -- 作業用存在フラグ
  g_v2Year               VARCHAR2(2);                       -- 年（西暦下2桁）
  g_nmMonth              NUMBER;                       -- 月（1-12の数値）

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_rp_sched';

  -- 処理結果コードを初期設定（異常終了）
  p_ret_code := c_ret_code_error;

  -- スケジュール採番ルールを取得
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

  -- システム日付からスケジュールの構成要素の年月日文字列を取得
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
        p_program_id);

  g_v2Year :=SUBSTR(p_rp_month, 3, 2);
  g_nmMonth := TO_NUMBER(SUBSTR(p_rp_month, 5, 2));


    -- 新スケジュールを組立て
    v_new_rp_sched :=
      v_prefix || g_v2Year || SUBSTR(g_cv2Month, g_nmMonth, 1) || TO_CHAR(v_last_seq, 'FM0000');

    -- 新スケジュールを重複チェック
    BEGIN

      SELECT 'Y'
        INTO v_yes
        FROM c_c209d c
       WHERE c.ccn            = p_ccn
         AND c.rp_sched = v_new_rp_sched;

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
      -- 見つからなかった場合（重複していなかった場合）

        -- 新スケジュールを格納
        p_rp_sched := v_new_rp_sched;
        -- 処理結果コードに正常終了を設定
        p_ret_code := c_ret_code_ok;
        EXIT;

      WHEN DUP_VAL_ON_INDEX THEN
      -- 新スケジュールが重複した場合（再試行）

        NULL;

    END;

  END LOOP;
  -- 最大再試行回数を超えて重複していない新スケジュールが得られなければ、
  -- 異常終了

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 異常終了
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);
    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_get_rp_sched;

END C_C3603Q;
/
