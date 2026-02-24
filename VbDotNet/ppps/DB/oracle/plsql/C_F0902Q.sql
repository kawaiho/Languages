CREATE OR REPLACE PACKAGE GLOVIA.C_F0902Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 受入実績集計（内訳）追加、削除（購入実績単価算出バッチ）
  概要   : 受入実績集計（内訳）を追加、削除する。
  名前   : C_F0902Q
  履歴   :
    2014-02-07  FW)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- [受入実績集計（内訳）] 追加
  PROCEDURE pr_add_f203d(p_f203d IN c_f203d%ROWTYPE);

  -- [受入実績集計（内訳）] 削除
  PROCEDURE pr_delete_f203d(
    p_ccn         IN  c_f203d.ccn%TYPE,
    p_year_month  IN  c_f203d.year_month%TYPE,
    p_item        IN  c_f203d.item%TYPE,
    p_revision    IN  c_f203d.revision%TYPE);

END C_F0902Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F0902Q AS

  -- グローバル定数
  c_program_name    CONSTANT VARCHAR2(8) := 'C_F0902Q';
  c_opr_bat         CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計（内訳）] 削除
  概要   : 処理対象年月の [受入実績集計（内訳）] を削除する。
  名前   : pr_delete_f203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_item       : IN  品目
    p_revision   : IN  版数
*******************************************************************************/
PROCEDURE pr_delete_f203d(
  p_ccn         IN  c_f203d.ccn%TYPE,
  p_year_month  IN  c_f203d.year_month%TYPE,
  p_item        IN  c_f203d.item%TYPE,
  p_revision    IN  c_f203d.revision%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := C_F0901Q.g_active_proc;
  C_F0901Q.g_active_proc := 'pr_delete_f203d';

  -- 処理対象年月の [受入実績集計（内訳）] を削除
  DELETE
    FROM c_f203d f
   WHERE f.ccn        = p_ccn
     AND f.item       = NVL(p_item, f.item)
     AND f.revision   = NVL(p_revision, f.revision)
     AND f.year_month = p_year_month;

  -- 実行中プロシジャ名を復元
  C_F0901Q.g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f203d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計（内訳）] 追加
  概要   : 処理対象年月の [受入実績集計（内訳）] を１レコード追加する。
  名前   : pr_add_f203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f203d : IN  [受入実績集計（内訳）] レコード
*******************************************************************************/
PROCEDURE pr_add_f203d(p_f203d IN c_f203d%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := C_F0901Q.g_active_proc;
  C_F0901Q.g_active_proc := 'pr_add_f203d';

  -- [受入実績集計（内訳）] に１レコード追加
  INSERT
    INTO c_f203d (
         ccn,
         item,
         revision,
         year_month,
         buy_um,
         rec_qty,
         mkt_rec_amt_dtl1,
         mkt_rec_amt_dtl2,
         mkt_rec_amt_dtl3,
         mkt_rec_amt_dtl4,
         mkt_rec_amt_dtl5,
         mkt_rec_amt_dtl6,
         mkt_rec_amt_dtl7,
         mkt_rec_amt_dtl8,
         mkt_rec_amt_dtl9,
         mkt_rec_amt_dtl10,
         mkt_rec_amt_dtl11,
         mkt_rec_amt_dtl12,
         mkt_rec_amt_dtl13,
         mkt_rec_amt_dtl14,
         mkt_rec_amt_dtl15,
         mkt_rec_amt_dtl16,
         mkt_rec_amt_dtl17,
         mkt_rec_amt_dtl18,
         mkt_rec_amt_dtl19,
         mkt_rec_amt_dtl20,
         mkt_rec_amt_dtl21,
         mkt_rec_amt_dtl22,
         mkt_rec_amt_dtl23,
         mkt_rec_amt_dtl24,
         mkt_rec_amt_dtl25,
         mkt_rec_amt_dtl26,
         mkt_rec_amt_dtl27,
         mkt_rec_amt_dtl28,
         mkt_rec_amt_dtl29,
         mkt_rec_amt_dtl30,
         dsc_rec_amt_dtl1,
         dsc_rec_amt_dtl2,
         dsc_rec_amt_dtl3,
         dsc_rec_amt_dtl4,
         dsc_rec_amt_dtl5,
         dsc_rec_amt_dtl6,
         dsc_rec_amt_dtl7,
         dsc_rec_amt_dtl8,
         dsc_rec_amt_dtl9,
         dsc_rec_amt_dtl10,
         dsc_rec_amt_dtl11,
         dsc_rec_amt_dtl12,
         dsc_rec_amt_dtl13,
         dsc_rec_amt_dtl14,
         dsc_rec_amt_dtl15,
         dsc_rec_amt_dtl16,
         dsc_rec_amt_dtl17,
         dsc_rec_amt_dtl18,
         dsc_rec_amt_dtl19,
         dsc_rec_amt_dtl20,
         dsc_rec_amt_dtl21,
         dsc_rec_amt_dtl22,
         dsc_rec_amt_dtl23,
         dsc_rec_amt_dtl24,
         dsc_rec_amt_dtl25,
         dsc_rec_amt_dtl26,
         dsc_rec_amt_dtl27,
         dsc_rec_amt_dtl28,
         dsc_rec_amt_dtl29,
         dsc_rec_amt_dtl30,
         sum_rec_amt_dtl1,
         sum_rec_amt_dtl2,
         sum_rec_amt_dtl3,
         sum_rec_amt_dtl4,
         sum_rec_amt_dtl5,
         sum_rec_amt_dtl6,
         sum_rec_amt_dtl7,
         sum_rec_amt_dtl8,
         sum_rec_amt_dtl9,
         sum_rec_amt_dtl10,
         sum_rec_amt_dtl11,
         sum_rec_amt_dtl12,
         sum_rec_amt_dtl13,
         sum_rec_amt_dtl14,
         sum_rec_amt_dtl15,
         sum_rec_amt_dtl16,
         sum_rec_amt_dtl17,
         sum_rec_amt_dtl18,
         sum_rec_amt_dtl19,
         sum_rec_amt_dtl20,
         sum_rec_amt_dtl21,
         sum_rec_amt_dtl22,
         sum_rec_amt_dtl23,
         sum_rec_amt_dtl24,
         sum_rec_amt_dtl25,
         sum_rec_amt_dtl26,
         sum_rec_amt_dtl27,
         sum_rec_amt_dtl28,
         sum_rec_amt_dtl29,
         sum_rec_amt_dtl30,
         mkt_rec_untprc_dtl1,
         mkt_rec_untprc_dtl2,
         mkt_rec_untprc_dtl3,
         mkt_rec_untprc_dtl4,
         mkt_rec_untprc_dtl5,
         mkt_rec_untprc_dtl6,
         mkt_rec_untprc_dtl7,
         mkt_rec_untprc_dtl8,
         mkt_rec_untprc_dtl9,
         mkt_rec_untprc_dtl10,
         mkt_rec_untprc_dtl11,
         mkt_rec_untprc_dtl12,
         mkt_rec_untprc_dtl13,
         mkt_rec_untprc_dtl14,
         mkt_rec_untprc_dtl15,
         mkt_rec_untprc_dtl16,
         mkt_rec_untprc_dtl17,
         mkt_rec_untprc_dtl18,
         mkt_rec_untprc_dtl19,
         mkt_rec_untprc_dtl20,
         mkt_rec_untprc_dtl21,
         mkt_rec_untprc_dtl22,
         mkt_rec_untprc_dtl23,
         mkt_rec_untprc_dtl24,
         mkt_rec_untprc_dtl25,
         mkt_rec_untprc_dtl26,
         mkt_rec_untprc_dtl27,
         mkt_rec_untprc_dtl28,
         mkt_rec_untprc_dtl29,
         mkt_rec_untprc_dtl30,
         dsc_rec_untprc_dtl1,
         dsc_rec_untprc_dtl2,
         dsc_rec_untprc_dtl3,
         dsc_rec_untprc_dtl4,
         dsc_rec_untprc_dtl5,
         dsc_rec_untprc_dtl6,
         dsc_rec_untprc_dtl7,
         dsc_rec_untprc_dtl8,
         dsc_rec_untprc_dtl9,
         dsc_rec_untprc_dtl10,
         dsc_rec_untprc_dtl11,
         dsc_rec_untprc_dtl12,
         dsc_rec_untprc_dtl13,
         dsc_rec_untprc_dtl14,
         dsc_rec_untprc_dtl15,
         dsc_rec_untprc_dtl16,
         dsc_rec_untprc_dtl17,
         dsc_rec_untprc_dtl18,
         dsc_rec_untprc_dtl19,
         dsc_rec_untprc_dtl20,
         dsc_rec_untprc_dtl21,
         dsc_rec_untprc_dtl22,
         dsc_rec_untprc_dtl23,
         dsc_rec_untprc_dtl24,
         dsc_rec_untprc_dtl25,
         dsc_rec_untprc_dtl26,
         dsc_rec_untprc_dtl27,
         dsc_rec_untprc_dtl28,
         dsc_rec_untprc_dtl29,
         dsc_rec_untprc_dtl30,
         sum_rec_untprc_dtl1,
         sum_rec_untprc_dtl2,
         sum_rec_untprc_dtl3,
         sum_rec_untprc_dtl4,
         sum_rec_untprc_dtl5,
         sum_rec_untprc_dtl6,
         sum_rec_untprc_dtl7,
         sum_rec_untprc_dtl8,
         sum_rec_untprc_dtl9,
         sum_rec_untprc_dtl10,
         sum_rec_untprc_dtl11,
         sum_rec_untprc_dtl12,
         sum_rec_untprc_dtl13,
         sum_rec_untprc_dtl14,
         sum_rec_untprc_dtl15,
         sum_rec_untprc_dtl16,
         sum_rec_untprc_dtl17,
         sum_rec_untprc_dtl18,
         sum_rec_untprc_dtl19,
         sum_rec_untprc_dtl20,
         sum_rec_untprc_dtl21,
         sum_rec_untprc_dtl22,
         sum_rec_untprc_dtl23,
         sum_rec_untprc_dtl24,
         sum_rec_untprc_dtl25,
         sum_rec_untprc_dtl26,
         sum_rec_untprc_dtl27,
         sum_rec_untprc_dtl28,
         sum_rec_untprc_dtl29,
         sum_rec_untprc_dtl30,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_f203d.ccn,
         p_f203d.item,
         p_f203d.revision,
         p_f203d.year_month,
         p_f203d.buy_um,
         p_f203d.rec_qty,
         p_f203d.mkt_rec_amt_dtl1,
         p_f203d.mkt_rec_amt_dtl2,
         p_f203d.mkt_rec_amt_dtl3,
         p_f203d.mkt_rec_amt_dtl4,
         p_f203d.mkt_rec_amt_dtl5,
         p_f203d.mkt_rec_amt_dtl6,
         p_f203d.mkt_rec_amt_dtl7,
         p_f203d.mkt_rec_amt_dtl8,
         p_f203d.mkt_rec_amt_dtl9,
         p_f203d.mkt_rec_amt_dtl10,
         p_f203d.mkt_rec_amt_dtl11,
         p_f203d.mkt_rec_amt_dtl12,
         p_f203d.mkt_rec_amt_dtl13,
         p_f203d.mkt_rec_amt_dtl14,
         p_f203d.mkt_rec_amt_dtl15,
         p_f203d.mkt_rec_amt_dtl16,
         p_f203d.mkt_rec_amt_dtl17,
         p_f203d.mkt_rec_amt_dtl18,
         p_f203d.mkt_rec_amt_dtl19,
         p_f203d.mkt_rec_amt_dtl20,
         p_f203d.mkt_rec_amt_dtl21,
         p_f203d.mkt_rec_amt_dtl22,
         p_f203d.mkt_rec_amt_dtl23,
         p_f203d.mkt_rec_amt_dtl24,
         p_f203d.mkt_rec_amt_dtl25,
         p_f203d.mkt_rec_amt_dtl26,
         p_f203d.mkt_rec_amt_dtl27,
         p_f203d.mkt_rec_amt_dtl28,
         p_f203d.mkt_rec_amt_dtl29,
         p_f203d.mkt_rec_amt_dtl30,
         p_f203d.dsc_rec_amt_dtl1,
         p_f203d.dsc_rec_amt_dtl2,
         p_f203d.dsc_rec_amt_dtl3,
         p_f203d.dsc_rec_amt_dtl4,
         p_f203d.dsc_rec_amt_dtl5,
         p_f203d.dsc_rec_amt_dtl6,
         p_f203d.dsc_rec_amt_dtl7,
         p_f203d.dsc_rec_amt_dtl8,
         p_f203d.dsc_rec_amt_dtl9,
         p_f203d.dsc_rec_amt_dtl10,
         p_f203d.dsc_rec_amt_dtl11,
         p_f203d.dsc_rec_amt_dtl12,
         p_f203d.dsc_rec_amt_dtl13,
         p_f203d.dsc_rec_amt_dtl14,
         p_f203d.dsc_rec_amt_dtl15,
         p_f203d.dsc_rec_amt_dtl16,
         p_f203d.dsc_rec_amt_dtl17,
         p_f203d.dsc_rec_amt_dtl18,
         p_f203d.dsc_rec_amt_dtl19,
         p_f203d.dsc_rec_amt_dtl20,
         p_f203d.dsc_rec_amt_dtl21,
         p_f203d.dsc_rec_amt_dtl22,
         p_f203d.dsc_rec_amt_dtl23,
         p_f203d.dsc_rec_amt_dtl24,
         p_f203d.dsc_rec_amt_dtl25,
         p_f203d.dsc_rec_amt_dtl26,
         p_f203d.dsc_rec_amt_dtl27,
         p_f203d.dsc_rec_amt_dtl28,
         p_f203d.dsc_rec_amt_dtl29,
         p_f203d.dsc_rec_amt_dtl30,
         p_f203d.sum_rec_amt_dtl1,
         p_f203d.sum_rec_amt_dtl2,
         p_f203d.sum_rec_amt_dtl3,
         p_f203d.sum_rec_amt_dtl4,
         p_f203d.sum_rec_amt_dtl5,
         p_f203d.sum_rec_amt_dtl6,
         p_f203d.sum_rec_amt_dtl7,
         p_f203d.sum_rec_amt_dtl8,
         p_f203d.sum_rec_amt_dtl9,
         p_f203d.sum_rec_amt_dtl10,
         p_f203d.sum_rec_amt_dtl11,
         p_f203d.sum_rec_amt_dtl12,
         p_f203d.sum_rec_amt_dtl13,
         p_f203d.sum_rec_amt_dtl14,
         p_f203d.sum_rec_amt_dtl15,
         p_f203d.sum_rec_amt_dtl16,
         p_f203d.sum_rec_amt_dtl17,
         p_f203d.sum_rec_amt_dtl18,
         p_f203d.sum_rec_amt_dtl19,
         p_f203d.sum_rec_amt_dtl20,
         p_f203d.sum_rec_amt_dtl21,
         p_f203d.sum_rec_amt_dtl22,
         p_f203d.sum_rec_amt_dtl23,
         p_f203d.sum_rec_amt_dtl24,
         p_f203d.sum_rec_amt_dtl25,
         p_f203d.sum_rec_amt_dtl26,
         p_f203d.sum_rec_amt_dtl27,
         p_f203d.sum_rec_amt_dtl28,
         p_f203d.sum_rec_amt_dtl29,
         p_f203d.sum_rec_amt_dtl30,
         p_f203d.mkt_rec_untprc_dtl1,
         p_f203d.mkt_rec_untprc_dtl2,
         p_f203d.mkt_rec_untprc_dtl3,
         p_f203d.mkt_rec_untprc_dtl4,
         p_f203d.mkt_rec_untprc_dtl5,
         p_f203d.mkt_rec_untprc_dtl6,
         p_f203d.mkt_rec_untprc_dtl7,
         p_f203d.mkt_rec_untprc_dtl8,
         p_f203d.mkt_rec_untprc_dtl9,
         p_f203d.mkt_rec_untprc_dtl10,
         p_f203d.mkt_rec_untprc_dtl11,
         p_f203d.mkt_rec_untprc_dtl12,
         p_f203d.mkt_rec_untprc_dtl13,
         p_f203d.mkt_rec_untprc_dtl14,
         p_f203d.mkt_rec_untprc_dtl15,
         p_f203d.mkt_rec_untprc_dtl16,
         p_f203d.mkt_rec_untprc_dtl17,
         p_f203d.mkt_rec_untprc_dtl18,
         p_f203d.mkt_rec_untprc_dtl19,
         p_f203d.mkt_rec_untprc_dtl20,
         p_f203d.mkt_rec_untprc_dtl21,
         p_f203d.mkt_rec_untprc_dtl22,
         p_f203d.mkt_rec_untprc_dtl23,
         p_f203d.mkt_rec_untprc_dtl24,
         p_f203d.mkt_rec_untprc_dtl25,
         p_f203d.mkt_rec_untprc_dtl26,
         p_f203d.mkt_rec_untprc_dtl27,
         p_f203d.mkt_rec_untprc_dtl28,
         p_f203d.mkt_rec_untprc_dtl29,
         p_f203d.mkt_rec_untprc_dtl30,
         p_f203d.dsc_rec_untprc_dtl1,
         p_f203d.dsc_rec_untprc_dtl2,
         p_f203d.dsc_rec_untprc_dtl3,
         p_f203d.dsc_rec_untprc_dtl4,
         p_f203d.dsc_rec_untprc_dtl5,
         p_f203d.dsc_rec_untprc_dtl6,
         p_f203d.dsc_rec_untprc_dtl7,
         p_f203d.dsc_rec_untprc_dtl8,
         p_f203d.dsc_rec_untprc_dtl9,
         p_f203d.dsc_rec_untprc_dtl10,
         p_f203d.dsc_rec_untprc_dtl11,
         p_f203d.dsc_rec_untprc_dtl12,
         p_f203d.dsc_rec_untprc_dtl13,
         p_f203d.dsc_rec_untprc_dtl14,
         p_f203d.dsc_rec_untprc_dtl15,
         p_f203d.dsc_rec_untprc_dtl16,
         p_f203d.dsc_rec_untprc_dtl17,
         p_f203d.dsc_rec_untprc_dtl18,
         p_f203d.dsc_rec_untprc_dtl19,
         p_f203d.dsc_rec_untprc_dtl20,
         p_f203d.dsc_rec_untprc_dtl21,
         p_f203d.dsc_rec_untprc_dtl22,
         p_f203d.dsc_rec_untprc_dtl23,
         p_f203d.dsc_rec_untprc_dtl24,
         p_f203d.dsc_rec_untprc_dtl25,
         p_f203d.dsc_rec_untprc_dtl26,
         p_f203d.dsc_rec_untprc_dtl27,
         p_f203d.dsc_rec_untprc_dtl28,
         p_f203d.dsc_rec_untprc_dtl29,
         p_f203d.dsc_rec_untprc_dtl30,
         p_f203d.sum_rec_untprc_dtl1,
         p_f203d.sum_rec_untprc_dtl2,
         p_f203d.sum_rec_untprc_dtl3,
         p_f203d.sum_rec_untprc_dtl4,
         p_f203d.sum_rec_untprc_dtl5,
         p_f203d.sum_rec_untprc_dtl6,
         p_f203d.sum_rec_untprc_dtl7,
         p_f203d.sum_rec_untprc_dtl8,
         p_f203d.sum_rec_untprc_dtl9,
         p_f203d.sum_rec_untprc_dtl10,
         p_f203d.sum_rec_untprc_dtl11,
         p_f203d.sum_rec_untprc_dtl12,
         p_f203d.sum_rec_untprc_dtl13,
         p_f203d.sum_rec_untprc_dtl14,
         p_f203d.sum_rec_untprc_dtl15,
         p_f203d.sum_rec_untprc_dtl16,
         p_f203d.sum_rec_untprc_dtl17,
         p_f203d.sum_rec_untprc_dtl18,
         p_f203d.sum_rec_untprc_dtl19,
         p_f203d.sum_rec_untprc_dtl20,
         p_f203d.sum_rec_untprc_dtl21,
         p_f203d.sum_rec_untprc_dtl22,
         p_f203d.sum_rec_untprc_dtl23,
         p_f203d.sum_rec_untprc_dtl24,
         p_f203d.sum_rec_untprc_dtl25,
         p_f203d.sum_rec_untprc_dtl26,
         p_f203d.sum_rec_untprc_dtl27,
         p_f203d.sum_rec_untprc_dtl28,
         p_f203d.sum_rec_untprc_dtl29,
         p_f203d.sum_rec_untprc_dtl30,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  -- 実行中プロシジャ名を復元
  C_F0901Q.g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f203d;

END C_F0902Q;
/
