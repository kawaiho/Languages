CREATE OR REPLACE TRIGGER tri_ITRN_HIS_X8001Q
  AFTER INSERT ON itrn_his FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-02-12  CR)ISHIGURO  新規作成  V1.001
 [機能概要]
  － 入出庫履歴[ITRN_HIS]と同一キーでレコードを追加する。
 [修正履歴]
 2010-03-11  CR)ISHIGURO  修正 V2.001
  － 入出庫履歴追加情報 C_X8001Q パッケージから伝票番号を取得し、設定する。

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_ITRN_HIS_X8001Q
  機能   : 入出庫履歴[ITRN_HIS]と同一キーでレコードを追加する。
  契機   : ITRN_HISレコード追加後
  条件   : 行毎
*******************************************************************************/

  -- 定数
  c_program_name        CONSTANT VARCHAR2(30) := 'tri_ITRN_HIS_X8001Q';

BEGIN

  IF INSERTING THEN
  -- 追加の場合

    INSERT
      INTO c_x205d (
           ccn,
           mas_loc,
           item,
           revision,
           itrn_his_date,
           itrn_his_terminal,
           itrn_his_time,
           itrn_his_seq,
           itrn_his_msec,
           source,
           source_qual,
           peve_order_num,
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
           :NEW.mas_loc,
           :NEW.item,
           :NEW.revision,
           :NEW.itrn_his_date,
           :NEW.itrn_his_terminal,
           :NEW.itrn_his_time,
           :NEW.itrn_his_seq,
           TO_CHAR(SYSTIMESTAMP, 'FF6'),
           :NEW.source,
           :NEW.source_qual,
           NVL(C_X8001Q.g_peve_order_num, ' '),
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

  END IF;

  RETURN;


EXCEPTION
  WHEN OTHERS THEN
    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  C_DBGMSG(c_program_name, SQLERRM);
END;
/
