CREATE OR REPLACE TRIGGER PEVEDEMO.TRI_C_X112D_TEST002
AFTER INSERT OR DELETE OR UPDATE 
ON PEVEDEMO.C_X112D_TEST
REFERENCING OLD AS OLD NEW AS NEW
FOR EACH ROW 
DECLARE
/*******************************************************************************
 2010-03-09  CR)FUJISAWA  新規作成  V1.001
 [機能概要]
  － オリジナルテーブルに対してuser_date,user_timeが空いておらず
　　 別途拡張テーブルにタイムスタンプを組み込む場合
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_C_X112D_TEST001
  機能   : タイムスタンプをセットする
  契機   : レコード追加・更新・削除後
  条件   : 行毎
*******************************************************************************/

BEGIN
  
  IF INSERTING THEN
    INSERT
      INTO c_x112d_test1 (
        logon_id
       ,activity_id

       ,lock_date
       ,lock_time)
      VALUES (
        :NEW.logon_id
       ,:NEW.activity_id

       ,TRUNC(SYSDATE)
       ,TO_CHAR(SYSDATE, 'HH24MISS')
      );

  ELSIF UPDATING THEN
    UPDATE
      c_x112d_test1
    SET
       logon_id = :NEW.logon_id
      ,activity_id = :NEW.activity_id
      ,lock_date = TRUNC(SYSDATE)
      ,lock_time = TO_CHAR(SYSDATE, 'HH24MISS')
    WHERE
      logon_id = :OLD.logon_id
      AND
      activity_id = :OLD.activity_id;

  ELSIF DELETING THEN
    DELETE
    FROM c_x112d_test1
    WHERE
      logon_id = :OLD.logon_id
      AND
      activity_id = :OLD.activity_id;

  END IF;

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
END;
/
