CREATE OR REPLACE TRIGGER TRI_ITEM_A9101Q
  AFTER DELETE ON item FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-02-25  FJCL)OOKUBO  新規作成  V1.001
 [機能概要]
  － 削除時、以下のテーブルの同一キーのレコードを削除する。
     1) C_A102D（車種品目マスタ）
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_ITEM_A9101Q
  機能   : 同一キーで関連レコードを削除する。
  契機   : ITEMレコード削除後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'TRI_ITEM_A9101Q';

BEGIN

  -- [C_A102D（車種品目マスタ）]を削除
  DELETE
    FROM C_A102D a
   WHERE a.item     = :OLD.item
     AND a.revision = :OLD.revision;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  C_DBGMSG(c_program_name, SQLERRM);

END;
/
