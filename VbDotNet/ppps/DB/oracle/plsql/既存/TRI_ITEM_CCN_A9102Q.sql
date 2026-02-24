CREATE OR REPLACE TRIGGER TRI_ITEM_CCN_A9102Q
  AFTER DELETE ON item_ccn FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-02-25  FJCL)OOKUBO  新規作成  V1.001
 [機能概要]
  － 削除時、以下のテーブルの同一キーのレコードを削除する。
     1) [C_A104D（品目予算単位マスタ）]
     2) [C_A105D（外付品目マスタ）]
     3) [C_A106D（外付品目マスタ・支給情報）]
     4) [CUS_ITEM（顧客品目）]

[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_ITEM_CCN_A9102Q
  機能   : 同一キーで関連レコードを削除する。
  契機   : ITEM_CCNレコード削除後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'TRI_ITEM_CCN_A9102Q';

BEGIN

  -- [品目予算単位マスタ]を削除
  DELETE
    FROM c_a104d a
   WHERE a.ccn      = :OLD.ccn
     AND a.item     = :OLD.item
     AND a.revision = :OLD.revision;

  -- [外付品目マスタ]を削除
  DELETE
    FROM c_a105d a
   WHERE a.ccn      = :OLD.ccn
     AND a.item     = :OLD.item
     AND a.revision = :OLD.revision;

  -- [外付品目マスタ（支給情報）]を削除
  DELETE
    FROM c_a106d a
   WHERE a.ccn      = :OLD.ccn
     AND a.item     = :OLD.item
     AND a.revision = :OLD.revision;

  -- [CUS_ITEM（顧客品目）]を削除
  DELETE
    FROM CUS_ITEM a
   WHERE a.ccn      = :OLD.ccn
     AND a.item     = :OLD.item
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
