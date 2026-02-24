CREATE OR REPLACE PACKAGE C_C9101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 納入便マスタパターン取得
  概要   : [納入便マスタ] の設定パターンを調べ、返す。
  名前   : C_C9101Q
  履歴   :
    2010-01-07  CR)ISHIGURO  新規作成  V1.001
    2010-10-21  CR)ISHIGURO  修正      V1.002  A-HN10-011
     － 品目フリーパターン、MLフリーパターンを検索するときは、品目を空白とする。
*******************************************************************************/

  -- 納入便マスタパターン取得
  PROCEDURE pr_get_c101d_pattern(
    p_ccn       IN  c_c101d.ccn%TYPE,
    p_mas_loc   IN  c_c101d.mas_loc%TYPE,
    p_vendor    IN  c_c101d.vendor%TYPE,
    p_pur_loc   IN  c_c101d.pur_loc%TYPE,
    p_item      IN  c_c101d.item%TYPE,
    p_revision  IN  c_c101d.revision%TYPE,
    p_pattern   OUT NUMBER);

  -- 納入便マスタパターン定数
  c_pattern_full_keys     CONSTANT NUMBER := 0;       -- 全キー指定パターン
  c_pattern_item_free     CONSTANT NUMBER := 1;       -- 品目フリーパターン
  c_pattern_mas_loc_free  CONSTANT NUMBER := 2;       -- MLフリーパターン
  c_pattern_not_exist     CONSTANT NUMBER := 3;       -- 非存在パターン

END C_C9101Q;
/

CREATE OR REPLACE PACKAGE BODY C_C9101Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C9101Q';
  c_str_empty           CONSTANT VARCHAR2(1) := ' ';  -- 空文字列（Glovia.com仕様）

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 納入便マスタパターン取得
  概要   : [納入便マスタ] の設定パターンを調べ、返す。
  名前   : pr_get_c101d_pattern
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn      : IN  会社コード
    p_mas_loc  : IN  マスタLoc
    p_vendor   : IN  仕入先
    p_pur_loc  : IN  購買ロケーション
    p_item     : IN  品目
    p_revision : IN  版数
    p_pattern  : OUT パターン番号
                      0: 全キー指定パターン
                      1: 品目フリーパターン
                      2: マスタLoc（ML）フリーパターン
                      3: 非存在パターン
*******************************************************************************/
PROCEDURE pr_get_c101d_pattern(
  p_ccn       IN  c_c101d.ccn%TYPE,
  p_mas_loc   IN  c_c101d.mas_loc%TYPE,
  p_vendor    IN  c_c101d.vendor%TYPE,
  p_pur_loc   IN  c_c101d.pur_loc%TYPE,
  p_item      IN  c_c101d.item%TYPE,
  p_revision  IN  c_c101d.revision%TYPE,
  p_pattern   OUT NUMBER)
IS

  v_count               NUMBER;                       -- 作業用件数

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_get_c101d_pattern';

  -- 出力引数．パターン番号に非存在パターンを初期設定
  p_pattern := c_pattern_not_exist;

  -- 便番号を除く全ての主キーを指定して検索
  SELECT COUNT(*)
    INTO v_count
    FROM c_c101d c
   WHERE c.ccn      = p_ccn
     AND c.mas_loc  = p_mas_loc
     AND c.vendor   = p_vendor
     AND c.pur_loc  = p_pur_loc
     AND c.item     = p_item
     AND c.revision = p_revision;

  IF v_count > 0 THEN

    -- 出力引数．パターン番号に全キー指定パターンを設定
    p_pattern := c_pattern_full_keys;
    GOTO lb_exit;

  END IF;

  -- 品目を外して検索
  SELECT COUNT(*)
    INTO v_count
    FROM c_c101d c
   WHERE c.ccn      = p_ccn
     AND c.mas_loc  = p_mas_loc
     AND c.vendor   = p_vendor
     AND c.pur_loc  = p_pur_loc
     -- 2010-10-21 cr)ishiguro add-start v1.002
     AND c.item     = c_str_empty
     AND c.revision = c_str_empty;
     -- 2010-10-21 cr)ishiguro add-end

  IF v_count > 0 THEN

    -- 出力引数．パターン番号に品目フリーパターンを設定
    p_pattern := c_pattern_item_free;
    GOTO lb_exit;

  END IF;

  -- マスタLocに空を指定して検索
  SELECT COUNT(*)
    INTO v_count
    FROM c_c101d c
   WHERE c.ccn      = p_ccn
     AND c.mas_loc  = c_str_empty
     AND c.vendor   = p_vendor
     AND c.pur_loc  = p_pur_loc
     -- 2010-10-21 cr)ishiguro add-start v1.002
     AND c.item     = c_str_empty
     AND c.revision = c_str_empty;
     -- 2010-10-21 cr)ishiguro add-end

  IF v_count > 0 THEN

    -- 出力引数．パターン番号にマスタLocフリーパターンを設定
    p_pattern := c_pattern_mas_loc_free;
    GOTO lb_exit;

  END IF;

<<lb_exit>>
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 例外は発生しないものと想定
    NULL;
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

END pr_get_c101d_pattern;

END C_C9101Q;
/

