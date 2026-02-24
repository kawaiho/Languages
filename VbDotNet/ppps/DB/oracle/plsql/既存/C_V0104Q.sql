CREATE OR REPLACE PACKAGE C_V0104Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 生産計画稼働日カレンダチェック
  概要   : 指定された生産計画の稼働日カレンダが存在するか調べる。
  名前   : C_V0104Q
  履歴   :
    2010-06-23  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 生産計画稼働日カレンダチェック
  PROCEDURE pr_check_rp_cal_wrkd(
    p_process_id  IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_mas_loc     IN  VARCHAR2,
    p_item        IN  VARCHAR2,
    p_revision    IN  VARCHAR2,
    p_rp_sched    IN  VARCHAR2,
    p_ret_code    OUT VARCHAR2);

END C_V0104Q;
/

CREATE OR REPLACE PACKAGE BODY C_V0104Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_V0104Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_yes                 CONSTANT VARCHAR2(1) := 'Y';    -- Yes
  c_wrkd_type_cur       CONSTANT VARCHAR2(3) := 'CUR';  -- 稼働日種別：現在
  c_ret_code_no_mrp_cyc   CONSTANT VARCHAR2(5) := 'E0164';-- [MRPサイクル]に見つからない
  c_ret_code_no_cal_wrkd  CONSTANT VARCHAR2(5) := 'E0165';-- 稼働日カレンダーに見つからない

  -- グローバル変数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産計画稼働日カレンダチェック
  概要   : 指定された生産計画の稼働日カレンダが存在するか調べる。
  名前   :
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_ccn        : IN  会社コード
    p_mas_loc    : IN  マスタLOC
    p_item       : IN  品目
    p_revision   : IN  版数
    p_rp_sched   : IN  生産計画ID
    p_ret_code   : OUT 処理結果コード（正常時：空白、異常時：メッセージCD）
*******************************************************************************/
PROCEDURE pr_check_rp_cal_wrkd(
  p_process_id  IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_mas_loc     IN  VARCHAR2,
  p_item        IN  VARCHAR2,
  p_revision    IN  VARCHAR2,
  p_rp_sched    IN  VARCHAR2,
  p_ret_code    OUT VARCHAR2)
IS

  v_wrkd_wc             cal_wrkd.wrkd_wc%TYPE;    -- 作業用稼働日WC
  v_char                VARCHAR2(1);              -- 作業用１文字

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_check_rp_cal_wrkd';

  DECLARE

    -- 生産計画TKIF検索用（生産単位毎の最終生産計画日を取得）
    CURSOR cu_v602d IS
      SELECT MAX(v.rp_date) AS max_rp_date,
             v.budget_group
        FROM c_v602d v
       WHERE v.process_id = p_process_id
         AND v.ccn        = p_ccn
         AND v.mas_loc    = p_mas_loc
         AND v.item       = p_item
         AND v.revision   = p_revision
         AND v.rp_sched   = p_rp_sched
       GROUP BY v.budget_group;

  BEGIN

    -- 生産単位毎の最終生産計画日を取得
    FOR rec IN cu_v602d LOOP

      -- [MRPサイクル] から稼働日WCを取得
      BEGIN

        SELECT NVL(RTRIM(SUBSTR(m.cyc_user_alpha3, 1, 8), ' '), ' ')
          INTO v_wrkd_wc
          FROM mrp_cyc m
         WHERE m.ccn             = p_ccn
           AND m.mps_type        = c_glovia_null_string
           AND m.cyc_user_alpha1 = rec.budget_group
           AND ROWNUM            = 1;

      EXCEPTION

        WHEN NO_DATA_FOUND THEN

          -- 処理結果コードに「[MRPサイクル]に見つからない」を設定
          p_ret_code := c_ret_code_no_mrp_cyc;
          GOTO lb_exit;

      END;

      -- 稼働日カレンダに最終生産計画が存在するか確認
      BEGIN

        SELECT 'Y'
          INTO v_char
          FROM cal_wrkd c
         WHERE c.ccn       = p_ccn
           AND c.wrkd_wc   = v_wrkd_wc
           AND c.wrkd_type = c_wrkd_type_cur
           AND c.cal_date  = rec.max_rp_date;

      EXCEPTION

        WHEN NO_DATA_FOUND THEN

          -- 処理結果コードに「稼働日カレンダーに見つからない」を設定
          p_ret_code := c_ret_code_no_cal_wrkd;
          GOTO lb_exit;

      END;

    END LOOP;

  END;

  p_ret_code := c_glovia_null_string;

<<lb_exit>>
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- SQL例外メッセージをデバグログ出力（PT後に削除する）
    C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    NULL;

END pr_check_rp_cal_wrkd;

END C_V0104Q;
/
