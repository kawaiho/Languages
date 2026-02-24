CREATE OR REPLACE TRIGGER tri_RP_X9801Q
AFTER INSERT OR DELETE OR UPDATE
ON rp
REFERENCING OLD AS OLD NEW AS NEW
FOR EACH ROW
DECLARE
/*******************************************************************************
 2009-12-10  CR)TAKEUCHI  新規作成  V1.001
 [機能概要]
  　　　　 繰返生産(RP)の排他用テーブルC_B701Dの追加/更新/削除をする。
[修正履歴]

*******************************************************************************/
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_RP_X9801Q
  機能   : 繰返生産(RP)の排他用テーブルC_B701Dの追加/更新/削除をする。
  契機   : RP レコード追加後/削除後/更新後
  条件   : 行毎
*******************************************************************************/

  v_nmSqlRowCount  NUMBER;

  c_program_name        CONSTANT VARCHAR2(30) := 'tri_RP_X9801Q';

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : fn_insert_c_b701d
  機能   : 排他用テーブルの追加
--------------------------------------------------------------------------------
  パラメタ一覧
    名前                  : 機能
--------------------------------------------------------------------------------
　　なし
*******************************************************************************/
FUNCTION fn_insert_c_b701d RETURN NUMBER
IS
BEGIN
  INSERT INTO c_b701d
    ( ccn
      ,mas_loc
      ,item
      ,revision
      ,rp_sched
      ,lock_date
      ,lock_time
      ,insert_dtm
      ,insert_program
      ,update_dtm
      ,update_program
    ) VALUES (
       :new.ccn
      ,:new.mas_loc
      ,:new.item
      ,:new.revision
      ,:new.rp_sched
      ,TRUNC(SYSDATE)
      ,TO_CHAR(SYSDATE, 'hh24miss')
      ,TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
      ,c_program_name
      ,TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
      ,c_program_name
    );

    RETURN SQL%ROWCOUNT;

EXCEPTION
  WHEN dup_val_on_index THEN
    RETURN 0;
END fn_insert_c_b701d;

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : fn_update_c_b701d
  機能   : 排他用テーブルの更新
--------------------------------------------------------------------------------
  パラメタ一覧
    名前                  : 機能
--------------------------------------------------------------------------------
　　なし
*******************************************************************************/
FUNCTION fn_update_c_b701d RETURN NUMBER
IS
BEGIN
  UPDATE c_b701d
    SET lock_date = TRUNC(SYSDATE)
       ,lock_time = TO_CHAR(SYSDATE, 'hh24miss')
       ,update_dtm = TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
       ,update_program = c_program_name
    WHERE ccn      = :new.ccn
      AND mas_loc  = :new.mas_loc
      AND item     = :new.item
      AND revision = :new.revision
      AND rp_sched = :new.rp_sched;

  RETURN SQL%ROWCOUNT;

END fn_update_c_b701d;

/*******************************************************************************
  タイプ : 内部プロシジャ
  名前   : fn_delete_c_b701d
  機能   : 排他用テーブルの削除
--------------------------------------------------------------------------------
  パラメタ一覧
    名前                  : 機能
--------------------------------------------------------------------------------
　　なし
*******************************************************************************/
FUNCTION fn_delete_c_b701d RETURN NUMBER
IS
BEGIN

  DELETE FROM c_b701d
    WHERE ccn       = :old.ccn
      AND mas_loc   = :old.mas_loc
      AND  item     = :old.item
      AND  revision = :old.revision
      AND  rp_sched = :old.rp_sched;

  RETURN SQL%ROWCOUNT;

END fn_delete_c_b701d;

BEGIN
/*******************************************************************************
  タイプ : トリガ
  名前   : tri_RP_X9801Q
  機能   : 繰返生産(RP)の排他用テーブルC_B701Dの追加/更新/削除をする。
*******************************************************************************/

  -- 実行中プロシジャ名を設定
  IF INSERTING THEN    -- 追加の場合
    BEGIN
      -- 排他用外付けテーブル追加
      IF fn_insert_c_b701d = 0 THEN
        v_nmSqlRowCount := fn_update_c_b701d;
      END IF;
    END;

  ELSIF UPDATING THEN  -- 更新の場合

    -- 排他用外付けテーブル更新
    IF fn_update_c_b701d = 0 THEN
      v_nmSqlRowCount := fn_insert_c_B701d;
    END IF;

  ELSIF DELETING THEN    -- 削除の場合

    -- 排他用外付けテーブル削除
    v_nmSqlRowCount := fn_delete_c_b701d;

  END IF;

END;
/
