create or replace TRIGGER TRI_VEN_LOC_A0401Q
  AFTER INSERT ON VEN_LOC
  REFERENCING OLD AS OLD NEW AS NEW
  FOR EACH ROW
DECLARE
/*******************************************************************************
 2010-06-28  FJCL)OOKUBO  新規作成  V1.001
 [機能概要]
  　　　　 仕入先マスタを作成した際に、外付仕入先マスタを作成する。
　　　　　 ※下請法対象フラグは、下請法対象でデフォルト設定する。
 [修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : TRI_VEN_LOC_A0401Q
  機能   : 仕入先マスタを作成した際に、外付仕入先マスタを作成する。
  　　　　 ※下請法対象フラグは、下請法対象でデフォルト設定する。
  契機   : VEN_LOCレコード追加後
  条件   : 行毎
*******************************************************************************/

  c_subcontract_div     VARCHAR2(1)  := 'Y';    -- 下請法対象
  c_program_name        VARCHAR2(30) := 'TRI_VEN_LOC_A0401Q';

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : pr_insert_c_a107d
  機能   : 仕入先マスタ
--------------------------------------------------------------------------------
  パラメタ一覧
    名前                  : 機能
--------------------------------------------------------------------------------
　　なし
*******************************************************************************/

BEGIN
  INSERT INTO c_a107d
    (  VENDOR
      ,VEN_LOC
      ,VENDOR_DIV
      ,CUST_SUPPLIED
      ,DELV_LOC
      ,DELV_BIN
      ,CAPITAL
      ,DEAL_AGGR
      ,CONTRACT_NO
      ,PURCHASE_ITEM
      ,CONNECTION
      ,FACTORING
      ,CUSSUP_PAYEE
      ,VEN_URL
      ,COMMEND_RESULT
      ,MEMO
      ,MEMO2
      ,MEMO3
      ,MEMO4
      ,MEMO5
      ,SUBCONTRACT_DIV
      ,SECTION_NAME
      ,POSITION
      ,CHARGE_NAME
      ,DIRECTOR_NAME
      ,EMAIL
      ,TEL
      ,FAX
      ,EMERGENCY_CONTACT
      ,USER_ALPHA1
      ,USER_ALPHA2
      ,USER_ALPHA3
      ,USER_NUM1
      ,USER_NUM2
      ,USER_NUM3
      ,USER_DATE
      ,USER_TIME
      ,LOCK_DATE
      ,LOCK_TIME
      ,INSERT_DTM
      ,INSERT_PROGRAM
      ,INSERT_ID
      ,UPDATE_DTM
      ,UPDATE_PROGRAM
      ,UPDATE_ID
    ) VALUES (
      :new.vendor
      ,:new.ven_loc
      ,' '
      ,' '
      ,' '
      ,' '
      ,0
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,'Y'
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,' '
      ,0
      ,0
      ,0
      ,null
      ,0
      ,TRUNC(SYSDATE)
      ,TO_CHAR(SYSDATE, 'hh24miss')
      ,TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
      ,c_program_name
      ,c_program_name
      ,TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
      ,c_program_name
      ,c_program_name
    );

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 何があっても異常終了しないようにする
    NULL;
    -- デバグのときは、以下を有効にすれば良い。
--  C_DBGMSG(c_program_name, SQLERRM);

END;