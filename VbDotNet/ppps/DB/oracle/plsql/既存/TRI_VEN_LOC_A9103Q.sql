CREATE OR REPLACE TRIGGER TRI_VEN_LOC_A9103Q
  AFTER DELETE ON VEN_LOC FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-02-25  FJCL)OOKUBO  新規作成  V1.001
 [機能概要]
  － 削除時、以下のテーブルの同一キーのレコードを削除する。
     1) [C_A107D（外付仕入先マスタ）]
     2) [C_A108D（仕入先属性明細マスタ）]
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_VEN_LOC_A9103Q
  機能   : 同一キーで関連レコードを削除する。
  契機   : VEN_LOCレコード削除後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'TRI_VEN_LOC_A9103Q';

BEGIN

  -- [C_A107D（外付仕入先マスタ）]を削除
  DELETE
    FROM C_A107D a
   WHERE a.vendor      = :OLD.vendor
     AND a.ven_loc     = :OLD.ven_loc;

  -- [C_A108D（仕入先属性明細マスタ）]を削除
  DELETE
    FROM C_A108D a
   WHERE a.vendor      = :OLD.vendor
     AND a.ven_loc     = :OLD.ven_loc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  C_DBGMSG(c_program_name, SQLERRM);

END;
/
