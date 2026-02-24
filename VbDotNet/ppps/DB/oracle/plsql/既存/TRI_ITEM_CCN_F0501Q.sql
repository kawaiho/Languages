CREATE OR REPLACE TRIGGER tri_ITEM_CCN_F0501Q
  AFTER INSERT OR UPDATE OF make
  ON item_ccn FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-05-24  CR)ISHIGURO  新規作成  V1.001
 [機能概要]
  － 同一キーで以下のテーブルにレコードを追加する。
     1) 品目原価[COST_ITM]
     2) 品目原価詳細[CST_IDET]
     3) 工程原価[COST_OPR]
     4) 工程原価詳細[CST_ODET]
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_ITEM_CCN_F0501Q
  機能   : 同一キーで関連レコードを追加する。
  契機   : ITEM_CCNレコード追加後、更新後(MAKE)
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'tri_ITEM_CCN_F0501Q';

  -- 広域変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_cost_itm
  機能   : 品目原価レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前                  : 機能
--------------------------------------------------------------------------------
    p_ccn                 : IN  会社コード
    p_bcr_type            : IN  BCRタイプ
    p_item                : IN  品目
    p_revision            : IN  版数
    p_item_has_oper_costs : IN  工程原価フラグ
*******************************************************************************/
PROCEDURE pr_insert_cost_itm(
  p_ccn                   IN  cost_itm.ccn%TYPE,
  p_bcr_type              IN  cost_itm.bcr_type%TYPE,
  p_item                  IN  cost_itm.item%TYPE,
  p_revision              IN  cost_itm.revision%TYPE,
  p_item_has_oper_costs   IN  cost_itm.item_has_oper_costs%TYPE)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cost_itm';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 品目原価レコードの追加
    INSERT
      INTO cost_itm(
           ccn,
           bcr_type,
           item,
           revision,
           bcr_alt,
           cost_asof,
           cost_manual,
           item_has_oper_costs)
    VALUES (
           p_ccn,
           p_bcr_type,
           p_item,
           p_revision,
           ' ',
           TRUNC(SYSDATE),
           'N',
           p_item_has_oper_costs);

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cost_itm;

/*******************************************************************************
  タイプ ： 内部プロシジャ
  名前   ： pr_insert_cst_idet
  機能   ： 品目原価詳細レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前 ： 機能
--------------------------------------------------------------------------------
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCRタイプ
    p_item     : IN  品目
    p_revision : IN  版数
*******************************************************************************/
PROCEDURE pr_insert_cst_idet(
  p_ccn       IN  cst_idet.ccn%TYPE,
  p_bcr_type  IN  cst_idet.bcr_type%TYPE,
  p_item      IN  cst_idet.item%TYPE,
  p_revision  IN  cst_idet.revision%TYPE)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cst_idet';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 品目原価詳細レコードの追加
    INSERT
      INTO cst_idet(
           ccn,
           bcr_type,
           item,
           revision,
           bcr_alt)
    VALUES (
           p_ccn,
           p_bcr_type,
           p_item,
           p_revision,
           ' ');

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cst_idet;

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_cost_opr
  機能   : 工程原価レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前       : 機能
--------------------------------------------------------------------------------
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCRタイプ
    p_item     : IN  品目
    p_revision : IN  版数
*******************************************************************************/
PROCEDURE pr_insert_cost_opr(
  p_ccn       IN  cost_opr.ccn%TYPE,
  p_bcr_type  IN  cost_opr.bcr_type%TYPE,
  p_item      IN  cost_opr.item%TYPE,
  p_revision  IN  cost_opr.revision%TYPE)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cost_opr';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 工程原価レコードの追加
    INSERT
      INTO cost_opr(
           ccn,
           bcr_type,
           item,
           revision,
           bcr_alt,
           operation)
    VALUES (
           p_ccn,
           p_bcr_type,
           p_item,
           p_revision,
           ' ',
           LPAD('0', 4, ' '));

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cost_opr;

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_cst_odet
  機能   : 工程原価詳細レコードの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前 : 機能
--------------------------------------------------------------------------------
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCRタイプ
    p_item     : IN  品目
    p_revision : IN  版数
*******************************************************************************/
PROCEDURE pr_insert_cst_odet(
  p_ccn       IN  cst_odet.ccn%TYPE,
  p_bcr_type  IN  cst_odet.bcr_type%TYPE,
  p_item      IN  cst_odet.item%TYPE,
  p_revision  IN  cst_odet.revision%TYPE)
IS

  c_procedure_name      CONSTANT VARCHAR2(30) := 'pr_insert_cst_odet';
  v_save_active_proc    VARCHAR2(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := c_procedure_name;

  BEGIN

    -- 工程原価詳細レコードの追加
    INSERT
      INTO cst_odet(
           ccn,
           bcr_type,
           item,
           revision,
           bcr_alt,
           operation)
    VALUES (
           p_ccn,
           p_bcr_type,
           p_item,
           p_revision,
           ' ',
           LPAD('0', 4, ' '));

  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      -- 既に存在する場合には、何もしない。
      NULL;
  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_insert_cst_odet;

/*******************************************************************************
  タイプ : トリガ
  名前   : tri_ITEM_CCN_F0501Q
  機能   : 同一キーで関連レコードを追加する。
*******************************************************************************/

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := c_program_name;

  IF INSERTING OR UPDATING THEN
  -- 追加の場合

    -- 内作品の場合
    IF :NEW.make = 'Y' THEN
      -- 品目原価レコードの追加
      pr_insert_cost_itm(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision, :NEW.make);
      pr_insert_cost_itm(:NEW.ccn, 'STD', :NEW.item, :NEW.revision, :NEW.make);

      -- 品目原価詳細レコードの追加
      pr_insert_cst_idet(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision);
      pr_insert_cst_idet(:NEW.ccn, 'STD', :NEW.item, :NEW.revision);

      -- 工程原価レコードの追加
      pr_insert_cost_opr(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision);
      pr_insert_cost_opr(:NEW.ccn, 'STD', :NEW.item, :NEW.revision);

      -- 工程原価詳細レコードの追加
      pr_insert_cst_odet(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision);
      pr_insert_cst_odet(:NEW.ccn, 'STD', :NEW.item, :NEW.revision);

    END IF;

  END IF;

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  RAISE_APPLICATION_ERROR(
--    -20999, '[' || c_program_id || '.' || g_active_proc || '] ' || SQLERRM);
END;
/
