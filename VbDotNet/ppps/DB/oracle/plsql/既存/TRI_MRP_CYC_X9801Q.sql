CREATE OR REPLACE TRIGGER TRI_MRP_CYC_X9801Q
BEFORE INSERT OR UPDATE 
ON MRP_CYC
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
  名前   : TRI_MRP_CYC_X9801Q
  機能   : タイムスタンプをセットする
  契機   : レコード追加・更新前
  条件   : 行毎
*******************************************************************************/

BEGIN

-- 本処理はオリジナルテーブルに対してuser_date,user_timeに排他ロック用のタイムスタンプを組み込む場合
  IF INSERTING OR UPDATING THEN

    :NEW.CYC_USER_DATE := TRUNC(SYSDATE);
    :NEW.CYC_USER_TIME := TO_CHAR(SYSDATE, 'hh24miss');
    

  END IF;

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
END;
/
