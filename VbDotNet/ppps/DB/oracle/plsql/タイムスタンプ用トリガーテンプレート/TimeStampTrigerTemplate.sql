CREATE OR REPLACE TRIGGER PEVEDEMO.TRI_C_X112D_TEST001
BEFORE INSERT OR UPDATE 
ON PEVEDEMO.C_X112D_TEST
REFERENCING OLD AS OLD NEW AS NEW
FOR EACH ROW 
DECLARE

/*******************************************************************************
 2010-03-09  CR)FUJISAWA  新規作成  V1.001
 [機能概要]
  － オリジナルテーブルに対してuser_date,user_timeに排他ロック用のタイムスタンプを組み込む場合
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_C_X112D_TEST001
  機能   : タイムスタンプをセットする
  契機   : レコード追加・更新前
  条件   : 行毎
*******************************************************************************/

BEGIN

-- 本処理はオリジナルテーブルに対してuser_date,user_timeに排他ロック用のタイムスタンプを組み込む場合
  IF INSERTING OR UPDATING THEN

    :NEW.user_date := TRUNC(SYSDATE);
    :NEW.user_time := TO_CHAR(SYSDATE, 'hh24miss');
    --:NEW.update_dtm := TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss');
    --:NEW.update_program := NVL(C_V9101Q.g_program_id, c_program_name);
    --:NEW.update_id := COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ');

    --IF INSERTING THEN
    --    :NEW.insert_dtm := TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss');
    --    :NEW.insert_program := NVL(C_V9101Q.g_program_id, c_program_name);
    --    :NEW.insert_id := COALESCE(C_V9101Q.g_user_id, GLOVIA.term, ' ');
    --END IF

  END IF;

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
END;
/
