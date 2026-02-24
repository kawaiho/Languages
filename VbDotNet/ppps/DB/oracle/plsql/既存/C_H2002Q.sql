CREATE OR REPLACE PACKAGE C_H2002Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ棚卸白票追加
  概要   : 指定された会社コード、マスタLOC, ロケーションについて、指定された
           棚卸白票を追加する。
  名前   : C_H2002Q
  履歴   :
    2010-06-15  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 棚卸白票追加
  PROCEDURE pr_add_blank_tags(
    p_process_id        IN  VARCHAR2,
    p_user_id           IN  VARCHAR2,
    p_program_id        IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_pi_group          IN  VARCHAR2,
    p_mas_loc           IN  VARCHAR2,
    p_location          IN  VARCHAR2,
    p_blank_tag_count   IN  NUMBER,
    p_ret_code          OUT NUMBER,
    p_ret_dtl_code      OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_H2002Q;
/

CREATE OR REPLACE PACKAGE BODY C_H2002Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H2002Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_glovia_null_number  CONSTANT NUMBER := 0;           -- Glovia.comの空数値
  c_yes                 CONSTANT VARCHAR2(1) := 'Y';    -- Yes
  c_pi_status_in_pi     CONSTANT VARCHAR2(1) := 'I';    -- 棚卸原票発行済
  c_pi_status_out_of_pi CONSTANT VARCHAR2(1) := 'X';    -- 棚卸原票更新済
  c_loc_div_vendor      CONSTANT VARCHAR2(2) := '03';   -- LOC区分：仕入先LOC
  c_msg_cd_program_error    CONSTANT VARCHAR2(5) := 'E0001';  -- プログラムエラー
  c_msg_cd_h101d_not_found  CONSTANT VARCHAR2(5) := 'E0161';  -- [棚卸実施単位マスタ]不在エラー
  c_msg_cd_out_of_pi_error  CONSTANT VARCHAR2(5) := 'W0383';  -- 棚卸原票更新済エラー
  c_msg_cd_h102d_not_found  CONSTANT VARCHAR2(5) := 'E0163';  -- [LOC棚卸実施単位紐付マスタ]不在エラー

  -- ユーザ定義例外
  ex_h101d_not_found    EXCEPTION;                -- [棚卸実施単位マスタ]不在例外
  ex_out_of_pi          EXCEPTION;                -- 棚卸原票更新済例外
  ex_h102d_not_found    EXCEPTION;                -- [LOC棚卸実施単位紐付マスタ]不在例外

  -- グローバル変数
  g_process_id          VARCHAR2(8);              -- プロセスID
  g_ccn                 VARCHAR2(6);              -- 会社コード
  g_pi_group            c_h101d.pi_group%TYPE;    -- 棚卸実施単位
  g_mas_loc             VARCHAR2(3);              -- マスタLOC
  g_location            VARCHAR2(8);              -- ロケーション
  g_user_id             VARCHAR2(20);             -- ユーザID
  g_program_id          VARCHAR2(30);             -- プログラムID
  g_pi_cntrl_upd_count  NUMBER;                   -- [棚卸管理]更新件数
  g_pi_tag_add_count    NUMBER;                   -- [棚卸原票]追加件数
  g_h203d_add_count     NUMBER;                   -- [外付棚卸原票]追加件数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

  -- 環境変数設定
  PROCEDURE pr_set_env_var(
    p_process_id  IN  VARCHAR2,
    p_user_id     IN  VARCHAR2,
    p_program_id  IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_pi_group    IN  VARCHAR2,
    p_mas_loc     IN  VARCHAR2,
    p_location    IN  VARCHAR2);

  -- 棚卸原票更新済チェック（循環棚卸ID, LOC区分取得）
  PROCEDURE pr_check_out_of_pi(
    p_pi_cycle  OUT VARCHAR2,
    p_loc_div   OUT VARCHAR2);

  -- 棚卸原票終了番号更新、取得
  PROCEDURE pr_update_pi_end_tag(
    p_pi_cycle  IN  VARCHAR2,
    p_tag_num   OUT VARCHAR2);

  -- 棚卸白票追加
  PROCEDURE pr_add_blank_pi_tag(
    p_pi_cycle  IN  VARCHAR2,
    p_tag_num   IN  VARCHAR2);

  -- 外付棚卸白票追加
  PROCEDURE pr_add_blank_h203d(
    p_pi_cycle  IN  VARCHAR2,
    p_loc_div   IN  VARCHAR2,
    p_tag_num   IN  VARCHAR2);

  -- 循環棚卸更新
  PROCEDURE pr_update_pi_cntrl(p_pi_cycle IN VARCHAR2);

  -- 後処理
  PROCEDURE pr_post_process;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸白票追加
  概要   : 指定された会社コード、マスタLOC, ロケーションについて、指定された
           棚卸白票を追加する。
  名前   : pr_add_blank_tags
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id      : IN  プロセスID
    p_user_id         : IN  ユーザID
    p_program_id      : IN  プログラムID
    p_ccn             : IN  会社コード
    p_pi_group        : IN  棚卸実施単位
    p_mas_loc         : IN  マスタLOC
    p_location        : IN  ロケーション
    p_blank_tag_count : IN  棚卸白票枚数
    p_ret_code        : OUT 処理結果コード
    p_ret_dtl_code    : OUT 処理結果詳細コード
*******************************************************************************/
PROCEDURE pr_add_blank_tags(
  p_process_id        IN  VARCHAR2,
  p_user_id           IN  VARCHAR2,
  p_program_id        IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_pi_group          IN  VARCHAR2,
  p_mas_loc           IN  VARCHAR2,
  p_location          IN  VARCHAR2,
  p_blank_tag_count   IN  NUMBER,
  p_ret_code          OUT NUMBER,
  p_ret_dtl_code      OUT VARCHAR2)
IS

  v_pi_cycle            pi_cntrl.pi_cycle%TYPE;   -- 作業用循環棚卸ID
  v_loc_div             VARCHAR2(2);              -- 作業用LOC区分
  v_tag_num             VARCHAR2(8);              -- 作業用棚卸原票番号

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_add_blank_tags';

  -- 件数を初期設定
  g_pi_cntrl_upd_count := 0;
  g_pi_tag_add_count   := 0;
  g_h203d_add_count    := 0;

  -- 入力パラメタを環境変数化
  pr_set_env_var(
    p_process_id => p_process_id,
    p_user_id    => p_user_id,
    p_program_id => p_program_id,
    p_ccn        => p_ccn,
    p_pi_group   => p_pi_group,
    p_mas_loc    => p_mas_loc,
    p_location   => p_location);

  -- 棚卸原票更新済をチェック（同時に、循環棚卸ID, LOC区分を取得）
  pr_check_out_of_pi(v_pi_cycle, v_loc_div);

  FOR i IN 1..p_blank_tag_count LOOP

    -- [棚卸管理]棚卸原票終了番号を更新し、取得
    pr_update_pi_end_tag(v_pi_cycle, v_tag_num);

    -- 棚卸白票の[棚卸原票]を追加
    pr_add_blank_pi_tag(v_pi_cycle, v_tag_num);

    -- 棚卸白票の[外付棚卸原票]を追加
    pr_add_blank_h203d(v_pi_cycle, v_loc_div, v_tag_num);

  END LOOP;

  -- [棚卸管理]棚卸原票承認をリセット
  pr_update_pi_cntrl(v_pi_cycle);

  -- 後処理
  pr_post_process;

  COMMIT;

---- 各処理件数をデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸管理]更新件数 = ' || TO_CHAR(g_pi_cntrl_upd_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸原票]追加件数 = ' || TO_CHAR(g_pi_tag_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[外付棚卸原票]追加件数 = ' || TO_CHAR(g_h203d_add_count));

  -- 処理結果コード：正常終了を設定
  p_ret_code := c_ret_code_ok;
  -- 処理結果詳細コード：エラーなしを設定
  p_ret_dtl_code := c_glovia_null_string;

  RETURN;

EXCEPTION

  WHEN ex_h101d_not_found THEN
  -- [棚卸実施単位マスタ]不在例外の場合

--  -- 例外をデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, '[棚卸実施単位マスタ]不在例外');

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：[棚卸実施単位マスタ]不在エラーを設定
    p_ret_dtl_code := c_msg_cd_h101d_not_found;

  WHEN ex_out_of_pi THEN
  -- 棚卸原票更新済例外の場合

--  -- 例外をデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票更新済例外');

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：棚卸原票更新済エラーを設定
    p_ret_dtl_code := c_msg_cd_out_of_pi_error;

  WHEN ex_h102d_not_found THEN
  -- [LOC棚卸実施単位紐付マスタ]不在例外の場合

--  -- 例外をデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, '[LOC棚卸実施単位紐付マスタ]不在例外');

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：[LOC棚卸実施単位紐付マスタ]不在エラーを設定
    p_ret_dtl_code := c_msg_cd_h102d_not_found;

  WHEN OTHERS THEN

    ROLLBACK;

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：プログラムエラーを設定
    p_ret_dtl_code := c_msg_cd_program_error;

END pr_add_blank_tags;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 環境変数設定
  概要   : 入力パラメタを環境変数として設定する。
  名前   : pr_set_env_var
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ccn        : IN  会社コード
    p_pi_group   : IN  棚卸実施単位
    p_mas_loc    : IN  マスタLOC
    p_location   : IN  ロケーション
*******************************************************************************/
PROCEDURE pr_set_env_var(
  p_process_id  IN  VARCHAR2,
  p_user_id     IN  VARCHAR2,
  p_program_id  IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_pi_group    IN  VARCHAR2,
  p_mas_loc     IN  VARCHAR2,
  p_location    IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_env_var';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '環境変数設定を呼出し');

  -- 入力パラメタを環境変数として設定
  g_process_id := p_process_id;
  g_user_id    := p_user_id;
  g_program_id := p_program_id;
  g_ccn        := p_ccn;
  g_pi_group   := p_pi_group;
  g_mas_loc    := p_mas_loc;
  g_location   := p_location;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_env_var;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票更新済チェック（循環棚卸ID、LOC区分取得）
  概要   : 棚卸状態が「棚卸原票更新済」かチェックする。同時に、循環棚卸IDを取得
           する。
  名前   : pr_check_out_of_pi
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pi_cycle : OUT 循環棚卸ID
    p_loc_div  : OUT LOC区分
*******************************************************************************/
PROCEDURE pr_check_out_of_pi(
  p_pi_cycle  OUT VARCHAR2,
  p_loc_div   OUT VARCHAR2)
IS

  v_status              c_h101d.status%TYPE;      -- 作業用棚卸状態
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_check_out_of_pi';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票更新済チェックを呼出し');

  BEGIN

    -- [棚卸実施単位マスタ]棚卸状態を取得
    SELECT h.status
      INTO v_status
      FROM c_h101d h
     WHERE h.ccn      = g_ccn
       AND h.pi_group = g_pi_group;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      -- ★[棚卸実施単位マスタ]不在例外
      RAISE ex_h101d_not_found;

  END;

  IF v_status IN (c_pi_status_out_of_pi, c_glovia_null_string) THEN
  -- 棚卸原票更新済の場合

    -- ★棚卸原票更新済例外
    RAISE ex_out_of_pi;

  END IF;

  BEGIN

    -- [LOC棚卸実施単位紐付マスタ]循環棚卸IDを取得
    SELECT h.pi_cycle
      INTO p_pi_cycle
      FROM c_h102d h
     WHERE h.ccn      = g_ccn
       AND h.mas_loc  = g_mas_loc
       AND h.location = g_location
       AND h.pi_group = g_pi_group;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      -- ★[LOC棚卸実施単位紐付マスタ]不在例外
      RAISE ex_h102d_not_found;

  END;

  -- LOC区分を取得
  SELECT SUBSTR(l.user_alpha1, 1, 2)
    INTO p_loc_div
    FROM loc l
   WHERE l.ccn      = g_ccn
     AND l.mas_loc  = g_mas_loc
     AND l.location = g_location;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_out_of_pi;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票終了番号更新、取得
  概要   : [棚卸管理]棚卸原票終了番号を更新し、取得する。
  名前   : pr_update_pi_end_tag
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pi_cycle : IN  循環棚卸ID
    p_tag_num  : OUT 棚卸原票番号
*******************************************************************************/
PROCEDURE pr_update_pi_end_tag(
  p_pi_cycle  IN  VARCHAR2,
  p_tag_num   OUT VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_pi_end_tag';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票終了番号更新、取得を呼出し');

  -- [棚卸管理]棚卸原票終了番号を更新し、取得
  UPDATE pi_cntrl c
     SET c.pi_end_tag_num = c.pi_end_tag_num + c.pi_tag_inc
   WHERE c.ccn      = g_ccn
     AND c.mas_loc  = g_mas_loc
     AND c.pi_cycle = p_pi_cycle
  RETURNING LPAD(TO_CHAR(c.pi_end_tag_num), 8, ' ')
       INTO p_tag_num;

  -- [棚卸管理]更新件数を更新
  g_pi_cntrl_upd_count := g_pi_cntrl_upd_count + 1;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_pi_end_tag;

/*******************************************************************************
  タイプ : 作業プロシジャ
  機能   : 棚卸白票追加
  概要   : 棚卸白票の[棚卸原票]を追加
  名前   : pr_add_blank_pi_tag
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pi_cycle : IN  循環棚卸ID
    p_tag_num  : IN  棚卸原票番号
*******************************************************************************/
PROCEDURE pr_add_blank_pi_tag(
  p_pi_cycle  IN  VARCHAR2,
  p_tag_num   IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_blank_pi_tag';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸白票追加を呼出し');

  -- 棚卸白票の[棚卸原票]を追加
  INSERT
    INTO pi_tag (
         ccn,
         mas_loc,
         pi_cycle,
         pi_tag,
         pi_void_tag,
         reason,
         pi_orig_cnt_rcrd,
         item,
         revision,
         location,
         bin,
         lot_ser_ccn,
         lot,
         serial,
         insp_stat,
         mrb_disp,
         pi_orig_cnt,
         pi_recount,
         pi_recount_num,
         pi_final_count,
         pi_frzn_oh_qty,
         pi_adj_frz_qty,
         pi_counted_by,
         cnt_date,
         agc,
         pi_item_type,
         pi_cost_method,
         pi_item_cost1,
         pi_item_cost2,
         pi_item_cost3,
         pi_item_cost4,
         pi_item_cost5,
         pi_item_cost6,
         pi_item_cost7,
         pi_item_cost8,
         pi_item_cost9,
         pi_item_cost10,
         pi_item_cost11,
         pi_item_cost12,
         pi_item_cost13,
         pi_item_cost14,
         pi_item_cost15,
         pi_item_cost16,
         pi_item_cost17,
         pi_item_cost18,
         pi_item_cost19,
         pi_item_cost20,
         pi_item_cost21,
         pi_item_cost22,
         pi_item_cost23,
         pi_item_cost24,
         updated,
         upd_error,
         accepted,
         accounted)
  VALUES (
         g_ccn,
         g_mas_loc,
         p_pi_cycle,
         p_tag_num,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         g_location,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         NULL,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string);

  -- [棚卸原票]追加件数を更新
  g_pi_tag_add_count := g_pi_tag_add_count + 1;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_blank_pi_tag;

/*******************************************************************************
  タイプ : 作業プロシジャ
  機能   : 外付棚卸白票追加
  概要   : 棚卸白票の[外付棚卸原票]を追加する。
  名前   : pr_add_blank_h203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pi_cycle : IN  循環棚卸ID
    p_loc_div  : IN  LOC区分
    p_tag_num  : IN  棚卸原票番号
*******************************************************************************/
PROCEDURE pr_add_blank_h203d(
  p_pi_cycle  IN  VARCHAR2,
  p_loc_div   IN  VARCHAR2,
  p_tag_num   IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_blank_h203d';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '外付棚卸白票追加を呼出し');

  -- 棚卸白票の[外付棚卸原票]を追加
  INSERT
    INTO c_h203d (
         ccn,
         mas_loc,
         pi_cycle,
         pi_tag,
         peve_pi_tag,
         budget_group,
         stock_um,
         std_cost,
         buy_um,
         buy_um_scalar,
         buy_std_cost,
         buy_frzn_oh_qty,
         buy_adj_frz_qty,
         buy_pi_count,
         blank_tag_flg,
         check_date,
         check_time,
         check_oh_qty,
         check_com_qty,
         check_resv_qty,
         res_code,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         g_ccn,
         g_mas_loc,
         p_pi_cycle,
         p_tag_num,
         (
           SELECT LPAD(TO_CHAR(MAX(TO_NUMBER(h.peve_pi_tag)) + 1), 8, ' ')
             FROM c_h203d h
            WHERE h.ccn = g_ccn
              AND (h.mas_loc, h.pi_cycle) IN (
                    SELECT g.mas_loc,
                           g.pi_cycle
                      FROM c_h102d g
                     WHERE g.ccn      = h.ccn
                       AND g.pi_group = g_pi_group
                       AND g.mas_loc =
                             CASE p_loc_div
                               WHEN c_loc_div_vendor THEN
                                 g.mas_loc
                               ELSE
                                 g_mas_loc
                             END
                       AND g.location = g_location)
         ),
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_yes,
         NULL,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g_program_id,
         g_user_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g_program_id,
         g_user_id);

  -- [外付棚卸原票]追加件数を更新
  g_h203d_add_count := g_h203d_add_count + 1;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_blank_h203d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 循環棚卸更新
  概要   : [棚卸管理]棚卸原票承認をリセットする。
  名前   : pr_update_pi_cntrl
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pi_cycle : IN  循環棚卸ID
*******************************************************************************/
PROCEDURE pr_update_pi_cntrl(p_pi_cycle IN VARCHAR2) IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_pi_cntrl';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '循環棚卸更新を呼出し');

  -- [棚卸管理]棚卸原票承認フラグをクリア
  UPDATE pi_cntrl c
     SET c.pi_tag_acct = c_glovia_null_string
   WHERE c.ccn      = g_ccn
     AND c.mas_loc  = g_mas_loc
     AND c.pi_cycle = p_pi_cycle;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_pi_cntrl;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後処理
  概要   : 後処理として、[棚卸実施単位マスタ]棚卸状態に「棚卸原票発行済」を設定
           する。
  名前   : pr_post_process
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_post_process IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_post_process';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '後処理を呼出し');

  -- [棚卸実施単位マスタ]棚卸状態を更新
  UPDATE c_h101d h
     SET h.status         = c_pi_status_in_pi,
         h.lock_date      = TRUNC(SYSDATE),
         h.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         h.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         h.update_program = g_program_id,
         h.update_id      = g_user_id
   WHERE h.ccn      = g_ccn
     AND h.pi_group = g_pi_group;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_post_process;

END C_H2002Q;
/
