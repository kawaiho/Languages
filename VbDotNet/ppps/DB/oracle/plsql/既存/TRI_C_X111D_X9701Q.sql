CREATE OR REPLACE TRIGGER TRI_C_X111D_X9701Q
BEFORE INSERT OR UPDATE
ON C_X111D
REFERENCING OLD AS OLD NEW AS NEW
FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-10-29  CR)TAKEUCHI  新規作成  V1.001
 [機能概要]
  － レコードを追加／変更された場合、登録日時、更新日時に値をセットする。
　　　※当テーブルはメンテナンス画面が存在しない為に、追加、修正した日時が
　　　　わからない為、トリガーでセットする。
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_C_X111D_X9701Q
  機能   :登録日時、更新日時をセットする
  契機   : C_X111Dレコード追加後、更新後
  条件   : 行毎
*******************************************************************************/
  v_os_user       VARCHAR2(255);
  v_ip_address    VARCHAR2(255);
BEGIN

  -- 接続情報取得
  BEGIN
    SELECT SYS_CONTEXT( 'USERENV', 'OS_USER' )
          ,SYS_CONTEXT( 'USERENV', 'IP_ADDRESS' )
    INTO v_os_user
        ,v_ip_address
    FROM  DUAL;
  EXCEPTION
    WHEN OTHERS THEN
      v_os_user     := ' ';
      v_ip_address  := ' ';
  END;

  IF INSERTING THEN
    :NEW.lock_date      := TO_CHAR(SYSDATE,'YYYY/MM/DD');
    :NEW.lock_time      := TO_CHAR(SYSDATE,'HH24MISS');

    :NEW.insert_dtm     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.insert_program := SUBSTR(v_ip_address,1,30);
    :NEW.insert_id      := SUBSTR(v_os_user,1,20);

    :NEW.update_dtm     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.update_program := SUBSTR(v_ip_address,1,30);
    :NEW.update_id      := SUBSTR(v_os_user,1,20);

  ELSIF UPDATING THEN
    :NEW.lock_date      := TO_CHAR(SYSDATE,'YYYY/MM/DD');
    :NEW.lock_time      := TO_CHAR(SYSDATE,'HH24MISS');

    :NEW.update_dtm     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.update_program := SUBSTR(v_ip_address,1,30);
    :NEW.update_id      := SUBSTR(v_os_user,1,20);
  END IF;
END;
/
