CREATE OR REPLACE PACKAGE C_A0601Q is
  /*******************************************************************************
    タイプ    : パッケージ
    機能      : BOM再設定処理
    概要      : BOMの再展開フラグと在庫引落しフラグなどを再設定します。
    名前      : C_A0601Q
    備考      :
    履歴      :
      2018-05-17  FW)TATAMI Keita             V1.01 新規作成
      2018-05-18  FW)TATAMI Keita             V1.02 修正
      2018-05-22  FW)TATAMI Keita             V1.03 修正
      2018-05-24  FW)TATAMI Keita             V1.04 修正
      2018-05-28  FW)TATAMI Keita             V1.05 修正
    修正履歴  :
      V1.02
        BOMのトリガー経由で起動した場合に、トリガーの制約でUpdateが実行できなくなる
        問題に対応しました。
      V1.03
        C_A105Dのトリガー経由で起動した場合の自動引落(BACKFLUSH)の修正が
        誤っていた問題に対応しました。
      V1.04
        子品目だけ確認すればいいように判定ロジックを修正。
        ITEM_CCNからトリガー起動できるように修正。
        C_A105Dからのトリガー起動を廃止。
      V1.05
        自動引落に'Y'が設定される条件式が誤っていたのを修正。
  *******************************************************************************/

  /***********************
    C_A105Dから呼ばれる
  ************************/
  procedure MAIN_ITEM_CCN
  (
      p_ccn           IN      ITEM_CCN.CCN%TYPE       --  会社コード
    , p_item          IN      ITEM_CCN.ITEM%TYPE      --  品番
    , p_revision      IN      ITEM_CCN.REVISION%TYPE  --  版数
    , p_make          IN      ITEM_CCN.MAKE%TYPE      --  内作
    , p_phantom       IN      ITEM_CCN.PHANTOM%TYPE   --  ダミー
  );

  /***********************
    BOMから呼ばれる
  ************************/
  procedure MAIN_BOM
  (
      p_ccn           IN      BOM.CCN%TYPE            --  会社コード
    , p_comp_item     IN      BOM.COMP_ITEM%TYPE      --  子）品番
    , p_comp_rev      IN      BOM.COMP_REV%TYPE       --  子）版数
    , p_user_alpha1   IN  OUT BOM.USER_ALPHA1%TYPE    --  BOM.USER_ALPHA1
    , p_backflush     IN  OUT BOM.BACKFLUSH%TYPE      --  BOM.BACKFLUSH
    , p_commit        IN  OUT BOM.COMMIT_%TYPE        --  BOM.COMMIT_
    , p_print         IN  OUT BOM.PRINT%TYPE          --  BOM.PRINT
  );

end C_A0601Q;
/


CREATE OR REPLACE PACKAGE BODY C_A0601Q is

  const_y     CONSTANT VARCHAR2(1)  :=  'Y';    --  Yes
  const_n     CONSTANT VARCHAR2(1)  :=  ' ';    --  No
  const_debug CONSTANT BOOLEAN      :=  false;

  /***********************
    ITEM_CCNから呼ばれる
  ************************/
  procedure MAIN_ITEM_CCN
  (
      p_ccn           IN      ITEM_CCN.CCN%TYPE       --  会社コード
    , p_item          IN      ITEM_CCN.ITEM%TYPE      --  品番
    , p_revision      IN      ITEM_CCN.REVISION%TYPE  --  版数
    , p_make          IN      ITEM_CCN.MAKE%TYPE      --  内作
    , p_phantom       IN      ITEM_CCN.PHANTOM%TYPE   --  ダミー
  )
  is
    bom_hit       BOOLEAN     :=  false;
    check_count   NUMBER(10)  :=  0;
    tmp_count     NUMBER(10)  :=  0;
  begin
    if const_debug then
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 処理を開始します。' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] > CCN      : [' || p_ccn      || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] > ITEM     : [' || p_item     || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] > REVISION : [' || p_revision || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] > MAKE     : [' || p_make || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] > PHANTOM  : [' || p_phantom || ']' );
    end if;

    if p_make = const_y and p_phantom = const_y then
      /* 展開停止フラグ [ ] の更新 */
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 展開停止フラグ を [ ] に更新します。' );
      end if;
      update  BOM
      set     BOM.USER_ALPHA1           =   const_n || substr( BOM.USER_ALPHA1, 2, LENGTH( BOM.USER_ALPHA1 ) - 1 )
      where   BOM.CCN                   =   p_ccn
          and BOM.COMP_ITEM             =   p_item
          and BOM.COMP_REV              =   p_revision
          and const_y                   =   substr( BOM.USER_ALPHA1, 1, 1 );
      tmp_count   :=  SQL%ROWCOUNT;
      check_count :=  tmp_count;
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 展開停止フラグ を [ ] に更新しました。（ ' || tmp_count || '件）' );
      end if;

    elsif p_make = const_y and p_phantom = const_n then
      /* 展開停止フラグ [Y] の更新 */
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 展開停止フラグ を [Y] に更新します。' );
      end if;
      update  BOM
      set     BOM.USER_ALPHA1           =   const_y || substr( BOM.USER_ALPHA1, 2, LENGTH( BOM.USER_ALPHA1 ) - 1 )
      where   BOM.CCN                   =   p_ccn
          and BOM.COMP_ITEM             =   p_item
          and BOM.COMP_REV              =   p_revision
          and const_n                   =   substr( BOM.USER_ALPHA1, 1, 1 );
      tmp_count   :=  SQL%ROWCOUNT;
      check_count :=  check_count + tmp_count;
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 展開停止フラグ を [Y] に更新しました。（ ' || tmp_count || '件）' );
      end if;

    end if;

    if p_make = const_n and p_phantom = const_n then
      /* 自動引落 [Y] の更新 */
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 自動引落 を [Y] に更新します。' );
      end if;
      update  BOM
      set     BOM.BACKFLUSH             =   const_y
            , BOM.COMMIT_               =   const_y
            , BOM.PRINT                 =   const_y
      where   BOM.CCN                   =   p_ccn
          and BOM.COMP_ITEM             =   p_item
          and BOM.COMP_REV              =   p_revision
          and (
                    const_n             =   BOM.BACKFLUSH
                or  const_n             =   BOM.COMMIT_
                or  const_n             =   BOM.PRINT
              );
      tmp_count   :=  SQL%ROWCOUNT;
      check_count :=  check_count + tmp_count;
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 自動引落 を [Y] に更新しました。（ ' || tmp_count || '件）' );
      end if;

    else
      /* 自動引落 [ ] の更新 */
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 自動引落 を [ ] に更新します。' );
      end if;
      update  BOM
      set     BOM.BACKFLUSH             =   const_n
            , BOM.COMMIT_               =   const_n
            , BOM.PRINT                 =   const_n
      where   BOM.CCN                   =   p_ccn
          and BOM.COMP_ITEM             =   p_item
          and BOM.COMP_REV              =   p_revision
          and (
                    const_y             =   BOM.BACKFLUSH
                or  const_y             =   BOM.COMMIT_
                or  const_y             =   BOM.PRINT
              );
      tmp_count   :=  SQL%ROWCOUNT;
      check_count :=  check_count + tmp_count;
      if const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 自動引落 を [ ] に更新しました。（ ' || tmp_count || '件）' );
      end if;

    end if;

    if check_count = 0 and const_debug then
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 更新対象はありませんでした。' );
    end if;
    if const_debug then
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 処理を終了します。' );
    end if;
  exception
    when others then
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] 例外エラーが発生しました。' );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] !!! SQLERRM !!!' );
      dbms_output.put_line( SQLERRM );
      dbms_output.put_line( '[C_A0601Q/MAIN_ITEM_CCN] ===============' );
      raise;
  end MAIN_ITEM_CCN;

  /***********************
    BOMから呼ばれる
  ************************/
  procedure MAIN_BOM
  (
      p_ccn           IN      BOM.CCN%TYPE            --  会社コード
    , p_comp_item     IN      BOM.COMP_ITEM%TYPE      --  子）品番
    , p_comp_rev      IN      BOM.COMP_REV%TYPE       --  子）版数
    , p_user_alpha1   IN  OUT BOM.USER_ALPHA1%TYPE    --  BOM.USER_ALPHA1
    , p_backflush     IN  OUT BOM.BACKFLUSH%TYPE      --  BOM.BACKFLUSH
    , p_commit        IN  OUT BOM.COMMIT_%TYPE        --  BOM.COMMIT_
    , p_print         IN  OUT BOM.PRINT%TYPE          --  BOM.PRINT
  )
  is
    c_make        ITEM_CCN.MAKE%TYPE;                 --  子品番の内製品フラグ
    c_phantom     ITEM_CCN.PHANTOM%TYPE;              --  子品番のダミーフラグ（ファントム）
    check_count   NUMBER(10);                         --  チェック用
  begin
    /* 子情報 */
    if const_debug then
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 子情報の取得を開始します。' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] > CCN      : [' || p_ccn       || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] > ITEM     : [' || p_comp_item || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] > REVISION : [' || p_comp_rev  || ']' );
    end if;
    select    dt.MAKE
            , dt.PHANTOM
    into      c_make
            , c_phantom
    from      ITEM_CCN dt
    where     dt.CCN        =   p_ccn
          and dt.ITEM       =   p_comp_item
          and dt.REVISION   =   p_comp_rev;

    if const_debug then
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 取得結果を表示します。' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] > 子品番 : MAKE    = [' || c_make    || ']' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] >        : PHANTOM = [' || c_phantom || ']' );
    end if;
    /* 再展開フラグの設定 */
    if c_make = const_y then
      if c_phantom = const_y then
        -- [ ] を設定
        if const_y = substr( p_user_alpha1, 1, 1 ) then
          if const_debug then
            dbms_output.put_line( '[C_A0601Q/MAIN_BOM] USER_ALPHA1 に [ ] を設定します。' );
          end if;
          p_user_alpha1 := const_n || substr( p_user_alpha1, 2, length( p_user_alpha1 ) - 1 );
        elsif const_debug then
          dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 既に USER_ALPHA1 に [ ] が設定されています。' );
        end if;
      else
        -- [Y] を設定
        if const_n = substr( p_user_alpha1, 1, 1 ) then
          if const_debug then
            dbms_output.put_line( '[C_A0601Q/MAIN_BOM] USER_ALPHA1 に [Y] を設定します。' );
          end if;
          p_user_alpha1 := const_y || substr( p_user_alpha1, 2, length( p_user_alpha1 ) - 1 );
        elsif const_debug then
          dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 既に USER_ALPHA1 に [Y] が設定されています。' );
        end if;
      end if;
    elsif const_debug then
      -- 対象外
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] USER_ALPHA1 の変更対象外です。' );
    end if;

    /* 在庫引落しフラグの設定 */
    if c_make = const_n and c_phantom = const_n then
      -- [Y] を設定
      if p_backflush = const_n or p_commit = const_n or p_print = const_n then
        if const_debug then
          dbms_output.put_line( '[C_A0601Q/MAIN_BOM] BACKFLUSH に [Y] を設定します。' );
        end if;
        p_backflush :=  const_y;
        p_commit    :=  const_y;
        p_print     :=  const_y;
      elsif const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 既に BACKFLUSH に [Y] が設定されています。' );
      end if;
    else
      -- [ ] を設定
      if p_backflush = const_y or p_commit = const_y or p_print = const_y then
        if const_debug then
          dbms_output.put_line( '[C_A0601Q/MAIN_BOM] BACKFLUSH に [ ] を設定します。' );
        end if;
        p_backflush :=  const_n;
        p_commit    :=  const_n;
        p_print     :=  const_n;
      elsif const_debug then
        dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 既に BACKFLUSH に [ ] が設定されています。' );
      end if;
    end if;

  exception
    when others then
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] 例外エラーが発生しました。' );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] !!! SQLERRM !!!' );
      dbms_output.put_line( SQLERRM );
      dbms_output.put_line( '[C_A0601Q/MAIN_BOM] ===============' );
      raise;

  end MAIN_BOM;

end C_A0601Q;
/
