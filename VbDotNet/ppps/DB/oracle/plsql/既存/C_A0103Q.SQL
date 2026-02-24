CREATE OR REPLACE PACKAGE C_A0103Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 部品用メンテナンス(調達用)変更可否判定
  概要   : 部品用メンテナンス(調達用)画面で有効日と代替が変更可能か調べ、返す。
  名前   : C_A0103Q
  履歴   :
    2013-06-10  CR)YAMAGATA  新規作成  V1.001
*******************************************************************************/

  -- 部品用メンテナンス(調達用)変更可否判定
  PROCEDURE pr_check_bom(
    p_ccn        IN  bom.ccn%TYPE,
    p_item       IN  bom.item%TYPE,
    p_revision   IN  bom.revision%TYPE,
    p_comp_item  IN  bom.comp_item%TYPE,
    p_comp_rev   IN  bom.comp_rev%TYPE,
    p_ret_code   OUT NUMBER);
END C_A0103Q;
/
CREATE OR REPLACE PACKAGE BODY C_A0103Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_A0103Q';
  c_str_empty           CONSTANT VARCHAR2(1) := ' ';  -- 空文字列（Glovia.com仕様）
  c_chang_ok            CONSTANT NUMBER := 0;         -- 変更可能
  c_chang_ng1           CONSTANT NUMBER := 1;         -- 変更不可(構成品が内製品)
  c_chang_ng2           CONSTANT NUMBER := 2;         -- 変更不可(親品番が購買品)
  c_chang_ng9           CONSTANT NUMBER := 9;         -- エラー



  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 部品用メンテナンス(調達用)変更可否判定
  概要   : 部品用メンテナンス(調達用)画面で有効日と代替が変更可能か調べ、返す。
  名前   : pr_check_bom
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_item       : IN  品番(親品番)
    p_revision   : IN  版数(親品番)
    p_comp_item  : IN  品番(子品番)
    p_comp_rev   : IN  版数(子品番)
    p_ret_code   : OUT 戻り値
                      0: 変更可能
                      1: 変更不可(構成品が内製品)
                      2: 変更不可(親品番が購買品)
*******************************************************************************/
PROCEDURE pr_check_bom(
    p_ccn        IN  bom.ccn%TYPE,
    p_item       IN  bom.item%TYPE,
    p_revision   IN  bom.revision%TYPE,
    p_comp_item  IN  bom.comp_item%TYPE,
    p_comp_rev   IN  bom.comp_rev%TYPE,
    p_ret_code   OUT NUMBER)
IS

  v_oya_make       item_ccn.make%TYPE;          --内作(親品番)
  v_oya_direct_div c_a105d.direct_div%TYPE;
  v_ko_make        item_ccn.make%TYPE;          --内作(構成品)

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_check_bom';

  -- 親品番の判定
  BEGIN
    SELECT  c.make
           ,a.direct_div
      INTO  v_oya_make
           ,v_oya_direct_div
      FROM  item_ccn c
          , c_a105d  a
     WHERE c.ccn        = p_ccn
       AND c.item       = p_item
       AND c.revision   = p_revision
       AND a.ccn        = c.ccn
       AND a.item       = c.item
       AND a.revision   = c.revision;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      -- データ無の場合(エラー)
      p_ret_code := c_chang_ng9;
      RETURN;
  END;

  IF v_oya_direct_div != 'Y' THEN
    -- 親品番が間材の場合、変更可能
    p_ret_code := c_chang_ok;
    RETURN;
  END IF;

  IF v_oya_make = 'Y' THEN
  -- 親品番が内製の場合、構成品のチェックを行う
    BEGIN
      SELECT make
        INTO v_ko_make
        FROM item_ccn c
       WHERE c.ccn        = p_ccn
         AND c.item       = p_comp_item
         AND c.revision   = p_comp_rev;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        -- データ無の場合(エラー)
        p_ret_code := c_chang_ng9;
        RETURN;
    END;

    IF v_ko_make = 'Y' THEN
      -- 構成品が内製の場合、変更不可
      p_ret_code := c_chang_ng1;
    ELSE
      -- 構成品が購買の場合、変更可能
      p_ret_code := c_chang_ok;
    END IF;

  ELSE
    -- 親品番が購買品の場合、変更不可
      p_ret_code := c_chang_ng2;
  END IF;

  RETURN;

END pr_check_bom;

END C_A0103Q;
/
