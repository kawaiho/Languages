CREATE OR REPLACE TRIGGER TRI_C_X110D_X9701Q
BEFORE INSERT OR UPDATE
ON C_X110D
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
  名前   : tri_C_X110D_X9701Q
  機能   :登録日時、更新日時をセットする
  契機   : C_X110Dレコード追加後、更新後
  条件   : 行毎
*******************************************************************************/
  v_os_user     VARCHAR2(255);
  v_ip_address  VARCHAR2(255);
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
    :NEW.LOCK_DATE      := TO_CHAR(SYSDATE,'YYYY/MM/DD');
    :NEW.LOCK_TIME      := TO_CHAR(SYSDATE,'HH24MISS');

    :NEW.INSERT_DTM     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.INSERT_PROGRAM := SUBSTR(v_ip_address,1,30);
    :NEW.INSERT_ID      := SUBSTR(v_os_user,1,20);

    :NEW.UPDATE_DTM     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.UPDATE_PROGRAM := SUBSTR(v_ip_address,1,30);
    :NEW.UPDATE_ID      := SUBSTR(v_os_user,1,20);

  ELSIF UPDATING THEN
    :NEW.LOCK_DATE      := TO_CHAR(SYSDATE,'YYYY/MM/DD');
    :NEW.LOCK_TIME      := TO_CHAR(SYSDATE,'HH24MISS');

    :NEW.UPDATE_DTM     := TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS');
    :NEW.UPDATE_PROGRAM := SUBSTR(v_ip_address,1,30);
    :NEW.UPDATE_ID      := SUBSTR(v_os_user,1,20);
  END IF;
END;
/
