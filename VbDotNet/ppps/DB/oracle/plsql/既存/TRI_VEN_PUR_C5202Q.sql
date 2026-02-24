CREATE OR REPLACE TRIGGER tri_VEN_PUR_C5202Q
  AFTER INSERT OR DELETE ON ven_pur
  REFERENCING OLD AS OLD NEW AS NEW
  FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-04-13  CR)TAKEUCHI  新規作成  V1.001
 [機能概要]
  － 仕入先マスタ登録と同時に、[送付先マスタ]を登録する
  　 仕入先マスタ削除時には、[送付先マスタ][送付先グループ品番紐付けマスタ]
     を削除する。
 [修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_VEN_PUR_C5202Q
  機能   : [送付先マスタ]のデフォルトレコードを登録する。
  契機   : VEN_PURレコード追加/削除後
  条件   : 行毎
*******************************************************************************/

  c_slip_send_group_default       VARCHAR2(1)  := ' ';    -- 送付先グループ
  c_slip_div_default              VARCHAR2(2)  := '01';   -- 注文書
  c_send_div_default              VARCHAR2(1)  := '2';    -- edi gate
  c_program_id                    VARCHAR2(30) := 'TRI_VEN_PUR_C5202Q';

BEGIN

  IF INSERTING THEN
  -- 追加の場合

    --[送付先マスタ]追加
    INSERT INTO c_c102d
      ( ccn
       ,vendor
       ,pur_loc
       ,send_group
       ,slip_div
       ,send_div
       ,lock_date
       ,lock_time
       ,insert_dtm
       ,insert_program
       ,insert_id
       ,update_dtm
       ,update_program
       ,update_id
      )VALUES (
         :NEW.ccn
        ,:NEW.vendor
        ,:NEW.pur_loc
        ,c_slip_send_group_default
        ,c_slip_div_default
        ,c_send_div_default
       ,TRUNC(SYSDATE)
       ,TO_CHAR(SYSDATE,'HH24MISS')
       ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
       ,c_program_id
       ,glovia.opr
       ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
       ,c_program_id
       ,glovia.opr
      );

  ELSIF DELETING THEN
  -- 削除の場合

    --[送付先マスタ]削除
    DELETE FROM c_c102d
      WHERE ccn     = :OLD.ccn
      AND   vendor  = :OLD.vendor
      AND   pur_loc = :OLD.pur_loc;

    --[送付先グループ品番紐付マスタ]削除
    DELETE FROM c_c103d
      WHERE ccn     = :OLD.ccn
      AND   vendor  = :OLD.vendor
      AND   pur_loc = :OLD.pur_loc;

  END IF;

EXCEPTION
  WHEN OTHERS THEN
    NULL;
END;
/
