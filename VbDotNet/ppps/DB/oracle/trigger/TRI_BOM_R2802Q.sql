CREATE OR REPLACE TRIGGER TRI_BOM_R2802Q
  before insert on BOM
  referencing
    OLD as OLD
    NEW as NEW
  for each row
begin
  /*******************************************************************************
    タイプ  : トリガー
    機能    : BOM修正トリガー
    概要    : BOM情報を正しい値に修正するトリガー
    名前    : TRI_BOM_R2802Q
    条件    : BOM 新規 or 更新
    履歴    :
      2018-05-17  FW)Keita TATAMI   新規作成  V1.01
      2018-05-18  FW)Keita TATAMI   修正      V1.02
      2018-05-24  FW)Keita TATAMI   修正      V1.03
    修正履歴  :
      V1.02
        BOMのトリガー経由で起動した場合に、トリガーの制約でUpdateが実行できなくなる
        問題に対応しました。
      V1.03
        C_A0601Qのプロシージャ名と起動引数を変更しました。
  *******************************************************************************/

  C_A0601Q.MAIN_BOM( :NEW.CCN, :NEW.COMP_ITEM, :NEW.COMP_REV, :NEW.USER_ALPHA1, :NEW.BACKFLUSH, :NEW.COMMIT_, :NEW.PRINT );

exception
  when others then
    dbms_output.put_line( '[TRI_BOM_R2802Q] 例外エラーが発生しました。' );
    dbms_output.put_line( '[TRI_BOM_R2802Q] !!! SQLERRM !!!' );
    dbms_output.put_line( SQLERRM );
    dbms_output.put_line( '[TRI_BOM_R2802Q] ===============' );

end;
/
