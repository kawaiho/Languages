CREATE OR REPLACE TRIGGER tri_ITCCNADD_F0701Q
  AFTER INSERT OR UPDATE OF cust_supplied ON itccnadd FOR EACH ROW
WHEN (NEW.cust_supplied = 'Y')
DECLARE
/*******************************************************************************
 [名称] 顧客支給品対応品目原価初期値設定
 2010-08-03  CR)ISHIGURO  新規作成  V1.001
 [機能概要]
  － 顧客支給品フラグがONのレコードが追加されたとき、および、顧客支給品フラグが
     OFFからONに変更されたとき、以下のテーブルにレコードが存在しなければレコード
     を追加する。
     1) 品目原価[COST_ITM]
     2) 品目原価詳細[CST_IDET]
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_ITCCNADD_F0701Q
  機能   : 顧客支給品フラグがONのレコードが追加されたとき、および、顧客支給品
           フラグがOFFからONに変更されたとき、品目原価テーブルにレコードが存在
           しなければ、レコードを追加する。
  契機   : ITCCNADDレコード追加後および変更後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'tri_ITCCNADD_F0701Q';

  -- 広域変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_cost_itm
  機能   : 品目原価レコードの追加（外作品として処理している）
--------------------------------------------------------------------------------
  パラメタ一覧
    名前       : 機能
--------------------------------------------------------------------------------
    p_ccn      : IN  会社コード
    p_bcr_type : IN  BCRタイプ
    p_item     : IN  品目
    p_revision : IN  版数
*******************************************************************************/
PROCEDURE pr_insert_cost_itm(
  p_ccn       IN  cost_itm.ccn%TYPE,
  p_bcr_type  IN  cost_itm.bcr_type%TYPE,
  p_item      IN  cost_itm.item%TYPE,
  p_revision  IN  cost_itm.revision%TYPE)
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
           cost_manual)
    VALUES (
           p_ccn,
           p_bcr_type,
           p_item,
           p_revision,
           ' ',
           TRUNC(SYSDATE),
           'N');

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
  タイプ : トリガ
  名前   : tri_ITCCNADD_F0701Q
  機能   : 顧客支給品フラグがONのレコードが追加されたとき、および、顧客支給品
           フラグがOFFからONに変更されたとき、品目原価テーブルにレコードが存在
           しなければ、レコードを追加する。
*******************************************************************************/

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := c_program_name;

  -- 品目原価レコードの追加
  pr_insert_cost_itm(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision);
  pr_insert_cost_itm(:NEW.ccn, 'STD', :NEW.item, :NEW.revision);

  -- 品目原価詳細レコードの追加
  pr_insert_cst_idet(:NEW.ccn, 'CUR', :NEW.item, :NEW.revision);
  pr_insert_cst_idet(:NEW.ccn, 'STD', :NEW.item, :NEW.revision);

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  RAISE_APPLICATION_ERROR(
--    -20999, '[' || c_program_name || '.' || g_active_proc || '] ' || SQLERRM);
END;
/
