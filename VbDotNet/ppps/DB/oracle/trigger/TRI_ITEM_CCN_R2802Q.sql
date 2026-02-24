CREATE OR REPLACE TRIGGER TRI_ITEM_CCN_R2802Q
  after update of MAKE, PHANTOM on ITEM_CCN
  referencing
    OLD as OLD
    NEW as NEW
  for each row
begin
  /*******************************************************************************
    タイプ  : トリガー
    機能    : ITEM_CCN 修正トリガー
    概要    : ITEM_CCN 修正時に起動する
    名前    : TRI_ITEM_CCN_R2802Q
    条件    : ITEM_CCN ( MAKE, PHANTOM ) 更新
    履歴    :
      2018-05-24  FW)Keita TATAMI   新規作成  V1.01
      2018-05-28  FW)Keita TATAMI   修正      V1.02
    詳細    :
      2018-05-28  FW)Keita TATAMI
        変更前と変更後をチェックするように条件を追加。
  *******************************************************************************/

  if :NEW.MAKE != :OLD.MAKE or :NEW.PHANTOM != :OLD.PHANTOM then
    C_A0601Q.MAIN_ITEM_CCN( :NEW.CCN, :NEW.ITEM, :NEW.REVISION, :NEW.MAKE, :NEW.PHANTOM );
  end if;

exception
  when others then
    dbms_output.put_line( '[TRI_ITEM_CCN_R2802Q] 例外エラーが発生しました。' );
    dbms_output.put_line( '[TRI_ITEM_CCN_R2802Q] !!! SQLERRM !!!' );
    dbms_output.put_line( SQLERRM );
    dbms_output.put_line( '[TRI_ITEM_CCN_R2802Q] ===============' );

end;
/
