CREATE OR REPLACE TRIGGER TRI_C_R101D
  before insert or update or delete on C_R101D
  referencing
    OLD as OLD
    NEW as NEW
  for each row
declare
  new_row_count     number(10)                  :=  0;
  old_row_count     number(10)                  :=  0;
  null_string_value varchar2(1)                 :=  ' ';
  null_number_value C_A102D.USER_NUM1%TYPE      :=  0;
  program_name      C_A102D.INSERT_PROGRAM%TYPE :=  'TRI_C_R101D';
  debug_mode        boolean                     :=  false;
begin
  /*******************************************************************************
    タイプ    : トリガー
    機能      : C_R101Dトリガー
    概要      : C_R101Dの編集情報をC_A102Dに連携するトリガー
    名前      : TRI_C_R101D
    条件      : [ C_R101D ] 新規 or 更新 or 削除
    履歴      :
      2018-05-23  CR)Keita TATAMI   新規作成  V1.01
    修正履歴  :
      V1.01
        新規作成
  *******************************************************************************/

  --  NEWデータの件数
  if INSERTING or UPDATING then
    select    count(*)
    into      new_row_count
    from      C_A102D dt
    where     dt.ITEM       = :NEW.ITEM
          and dt.REVISION   = :NEW.REVISION
          and dt.CAR        = :NEW.CAR;
    new_row_count := nvl( new_row_count, 0 );
  end if;
  if debug_mode then
    dbms_output.put_line( '[TRI_C_R101D] NEW_ROW_COUNT [ ' || TO_CHAR( new_row_count ) || ']' );
  end if;

  --  OLDデータの件数
  if not INSERTING then
    select    count(*)
    into      old_row_count
    from      C_A102D dt
    where     dt.ITEM       = :OLD.ITEM
          and dt.REVISION   = :OLD.REVISION
          and dt.CAR        = :OLD.CAR;
    old_row_count := nvl( old_row_count, 0 );
  end if;
  if debug_mode then
    dbms_output.put_line( '[TRI_C_R101D] OLD_ROW_COUNT [ ' || TO_CHAR( old_row_count ) || ']' );
  end if;

  if INSERTING then
    --  INSERT
    if debug_mode then
      dbms_output.put_line( '[TRI_C_R101D] INSERT MODE' );
    end if;
    if new_row_count = 0 then
      if debug_mode then
        dbms_output.put_line( '[TRI_C_R101D] INSERT ROW' );
      end if;
      insert into C_A102D
        (
            ITEM
          , REVISION
          , CAR
          , USER_ALPHA1
          , USER_ALPHA2
          , USER_ALPHA3
          , USER_NUM1
          , USER_NUM2
          , USER_NUM3
          , USER_DATE
          , USER_TIME
          , LOCK_DATE
          , LOCK_TIME
          , INSERT_DTM
          , INSERT_PROGRAM
          , INSERT_ID
          , UPDATE_DTM
          , UPDATE_PROGRAM
          , UPDATE_ID
        )
      values
        (
            :NEW.ITEM                                   --  ITEM
          , :NEW.REVISION                               --  REVISION
          , :NEW.CAR                                    --  CAR
          , null_string_value                           --  USER_ALPHA1
          , null_string_value                           --  USER_ALPHA2
          , null_string_value                           --  USER_ALPHA3
          , null_number_value                           --  USER_NUM1
          , null_number_value                           --  USER_NUM2
          , null_number_value                           --  USER_NUM3
          , NULL                                        --  USER_DATE
          , null_string_value                           --  USER_TIME
          , TRUNC(SYSDATE)                              --  LOCK_DATE
          , TO_CHAR(SYSDATE, 'hh24miss')                --  LOCK_TIME
          , TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')   --  INSERT_DTM
          , program_name                                --  INSERT_PROGRAM
          , :NEW.INSERT_ID                              --  INSERT_ID
          , TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')   --  UPDATE_DTM
          , program_name                                --  UPDATE_PROGRAM
          , :NEW.UPDATE_ID                              --  UPDATE_ID
        );
      if debug_mode then
        dbms_output.put_line( '[TRI_C_R101D] INSERT ROW [ COUNT = ' || SQL%ROWCOUNT || ']' );
      end if;
    end if;

  elsif UPDATING then
    --  UPDATE
    if debug_mode then
      dbms_output.put_line( '[TRI_C_R101D] UPDATE MODE' );
    end if;
    if old_row_count = 0 then
      if new_row_count = 0 then
        -- INSERT
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] INSERT ROW' );
        end if;
        insert into C_A102D
          (
              ITEM
            , REVISION
            , CAR
            , USER_ALPHA1
            , USER_ALPHA2
            , USER_ALPHA3
            , USER_NUM1
            , USER_NUM2
            , USER_NUM3
            , USER_DATE
            , USER_TIME
            , LOCK_DATE
            , LOCK_TIME
            , INSERT_DTM
            , INSERT_PROGRAM
            , INSERT_ID
            , UPDATE_DTM
            , UPDATE_PROGRAM
            , UPDATE_ID
          )
        values
          (
              :NEW.ITEM                                   --  ITEM
            , :NEW.REVISION                               --  REVISION
            , :NEW.CAR                                    --  CAR
            , null_string_value                           --  USER_ALPHA1
            , null_string_value                           --  USER_ALPHA2
            , null_string_value                           --  USER_ALPHA3
            , null_number_value                           --  USER_NUM1
            , null_number_value                           --  USER_NUM2
            , null_number_value                           --  USER_NUM3
            , NULL                                        --  USER_DATE
            , null_string_value                           --  USER_TIME
            , TRUNC(SYSDATE)                              --  LOCK_DATE
            , TO_CHAR(SYSDATE, 'hh24miss')                --  LOCK_TIME
            , TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')   --  INSERT_DTM
            , program_name                                --  INSERT_PROGRAM
            , :NEW.INSERT_ID                              --  INSERT_ID
            , TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')   --  UPDATE_DTM
            , program_name                                --  UPDATE_PROGRAM
            , :NEW.UPDATE_ID                              --  UPDATE_ID
          );
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] INSERT ROW [ COUNT = ' || SQL%ROWCOUNT || ']' );
        end if;
      end if;

    else
      if new_row_count = 0 then
        -- UPDATE
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] UPDATE ROW' );
        end if;
        update    C_A102D
        set       ITEM            = :NEW.ITEM
                , REVISION        = :NEW.REVISION
                , CAR             = :NEW.CAR
                , LOCK_DATE       = TRUNC(SYSDATE)
                , LOCK_TIME       = TO_CHAR(SYSDATE, 'hh24miss')
                , UPDATE_DTM      = TO_CHAR(SYSDATE, 'yyyy/mm/dd hh24:mi:ss')
                , UPDATE_PROGRAM  = program_name
                , UPDATE_ID       = :NEW.UPDATE_ID
        where     ITEM            = :OLD.ITEM
              and REVISION        = :OLD.REVISION
              and CAR             = :OLD.CAR;
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] UPDATE ROW [ COUNT = ' || SQL%ROWCOUNT || ']' );
        end if;

      elsif :NEW.ITEM != :OLD.ITEM or :NEW.REVISION != :OLD.REVISION or :NEW.CAR != :OLD.CAR then
        -- DELETE
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] DELETE ROW' );
        end if;
        delete
        from    C_A102D
        where   ITEM      = :OLD.ITEM
            and REVISION  = :OLD.REVISION
            and CAR       = :OLD.CAR;
        if debug_mode then
          dbms_output.put_line( '[TRI_C_R101D] DELETE ROW [ COUNT = ' || SQL%ROWCOUNT || ']' );
        end if;

      end if;

    end if;

  else
    --  DELETE
    if debug_mode then
      dbms_output.put_line( '[TRI_C_R101D] DELETE MODE' );
    end if;

    if debug_mode then
      dbms_output.put_line( '[TRI_C_R101D] DELETE ROW' );
    end if;
    delete
    from    C_A102D
    where   ITEM      = :OLD.ITEM
        and REVISION  = :OLD.REVISION
        and CAR       = :OLD.CAR;
    if debug_mode then
      dbms_output.put_line( '[TRI_C_R101D] DELETE ROW [ COUNT = ' || SQL%ROWCOUNT || ']' );
    end if;

  end if;

exception
  when others then
    dbms_output.put_line( '[TRI_C_R101D] 例外エラーが発生しました。' );
    dbms_output.put_line( '[TRI_C_R101D] !!! SQLERRM !!!' );
    dbms_output.put_line( SQLERRM );
    dbms_output.put_line( '[TRI_C_R101D] ===============' );

end;
/
