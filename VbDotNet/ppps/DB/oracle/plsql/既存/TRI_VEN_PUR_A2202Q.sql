CREATE OR REPLACE TRIGGER tri_VEN_PUR_A2202Q
  AFTER INSERT OR DELETE
  ON ven_pur FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-07-05  CR)ISHIGURO  新規作成  V1.001
 [機能概要]
  － [仕入先購買]の追加、削除に連動させて、[宛先グループマスタ]テーブルに
     レコードを追加、削除する。
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_VEN_PUR_A2202Q
  機能   : [仕入先購買]の追加時に、[仕入先購買]主キーに「標準グループ」を付加
           したキーで[宛先グループマスタ]テーブルにレコードを追加する。
           [仕入先購買]の削除時に、[仕入先購買]主キーで[宛先グループマスタ]
           テーブルからレコードを削除する。
  契機   : VEN_PURレコード追加後、または、削除後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'tri_VEN_PUR_A2202Q';
  c_dest_group_standard CONSTANT VARCHAR2(2) := '00'; -- 標準グループ

  -- 広域変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := c_program_name;

  CASE

    WHEN INSERTING THEN
    -- 追加の場合

      INSERT
        INTO c_c105d (
             ccn,
             vendor,
             pur_loc,
             dest_group_code,
             dest_group_name,
             user_alpha1,
             user_alpha2,
             user_alpha3,
             user_num1,
             user_num2,
             user_num3,
             user_date,
             user_time,
             lock_date,
             lock_time,
             insert_dtm,
             insert_program,
             insert_id,
             update_dtm,
             update_program,
             update_id)
      VALUES (
             :NEW.ccn,
             :NEW.vendor,
             :NEW.pur_loc,
             c_dest_group_standard,
             '標準グループ',
             ' ',
             ' ',
             ' ',
             0,
             0,
             0,
             NULL,
             ' ',
             TRUNC(SYSDATE),
             TO_CHAR(SYSDATE, 'HH24MISS'),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             NVL(C_V9101Q.g_program_id, c_program_name),
             COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' '),
             TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             NVL(C_V9101Q.g_program_id, c_program_name),
             COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' '));

    WHEN DELETING THEN
    -- 削除の場合

      DELETE
        FROM c_c105d c
       WHERE c.ccn     = :OLD.ccn
         AND c.vendor  = :OLD.vendor
         AND c.pur_loc = :OLD.pur_loc;

  END CASE;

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

