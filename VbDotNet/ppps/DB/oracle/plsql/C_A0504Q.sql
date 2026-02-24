CREATE OR REPLACE PACKAGE C_A0504Q is
  /*******************************************************************************
    タイプ : パッケージ
    機能   : LLC計算処理
    概要   : ITEM_CCN.LLCの値を再計算します
    名前   : C_A0504Q
    備考   : ソース元は u_egconc です。
    履歴   :
      2018-03-01  FW)TATAMI Keita             V1.01 新規作成
      2018-03-14  FW)TATAMI Keita             V1.02 変更
                                                    PROCESS_IDの取得方法を変更
  *******************************************************************************/

  /*******************************************************************************
      p_ccn           会社コード
      p_bcr_type      BCR種別
      p_item          品番
      p_revision      版数
      p_top_llc       トップ品番/版数のLLC
      p_comp_item     先頭の品番
      p_comp_rev      先頭の版数
      review          テスト実行用  ( Y = テスト )
  *******************************************************************************/
  function conck(
      p_ccn           ccn.ccn%type
    , p_bcr_type      bom.bcr_type%type
    , p_item          bom.item%type
    , p_revision      bom.revision%type
    , p_top_llc       number
    , p_comp_item     bom.comp_item%type
    , p_comp_rev      bom.comp_rev%type
    , review          char)
  return varchar2;

  function conck_main(
      p_process_id    s_mlbom.process_id%type
    , p_ccn           ccn.ccn%type
    , p_bcr_type      bom.bcr_type%type
    , p_item          bom.item%type
    , p_revision      bom.revision%type
    , p_top_llc       number
    , p_comp_item     bom.comp_item%type
    , p_comp_rev      bom.comp_rev%type
    , review          char)
  return varchar2;

  function conck_child_check(
      p_ccn           CCN.CCN%type
    , p_bcr_type      BOM.BCR_TYPE%type
    , review          char)
  return varchar2;

  procedure delllc;

  procedure updllc;

end C_A0504Q;
/


CREATE OR REPLACE PACKAGE BODY C_A0504Q is

  function conck(
      p_ccn           ccn.ccn%type
    , p_bcr_type      bom.bcr_type%type
    , p_item          bom.item%type
    , p_revision      bom.revision%type
    , p_top_llc       number
    , p_comp_item     bom.comp_item%type
    , p_comp_rev      bom.comp_rev%type
    , review          char)
  return varchar2 is
    lv_ret      varchar2(1);
    lv_id       varchar2(8);
  begin
    /* PROCESS_IDの取得 */
    select TO_CHAR(LAST_PROCESS_ID.NEXTVAL, 'FM00000000') into lv_id from dual;
    /* 正展開 */
    C_R2B02Q.MAIN(
        lv_id         -- P_PROCESS_ID         プロセスID                                8桁で1処理単位で一意となりえるIDを指定
      , p_ccn         -- P_CCN                会社コード                                CCNを指定
      , p_comp_item   -- P_ITEM               品番                                      親となるITEMを指定
      , p_comp_rev    -- P_REVISION           版数                                      親となるREVISIONを指定
      , p_bcr_type    -- P_BCR_TYPE           BCR種別                                   ’CUR’固定
      , NULL          -- P_BCR_ALT            代替                                      使用しないパラメータ
      , '1'           -- P_ASSEM_QTY          構成数                                    使用数を設定　※今回は1固定
      , NULL          -- P_INCL_COST          コスト計算                                使用しないパラメータ
      , NULL          -- P_INCL_ALT           代替構成品計算                            使用しないパラメータ
      , SYSDATE       -- P_EFFDATE            有効日                                    展開の基準となる日を指定
      , '2'           -- P_EFFECTIVEDATE_KBN  日付適用区分            デフォルト　’2’ 画面検索条件　(1=以前 2=その日 3=以降)
      , NULL          -- P_SUMMARY            合計計算                デフォルト　NULL  使用しないパラメータ
      , NULL          -- P_SORT               ソート指定              デフォルト　NULL  画面検索条件　(C=構成品目・版数順 U=USEQ順)
      , NULL          -- P_SERIAL_TRACE       シリアルトレース指定    デフォルト　NULL  使用しないパラメータ
      , NULL          -- P_DMY_PASS           ダミー透過指定          デフォルト　NULL  ファントム品を対象とするか否かの指定（Y：ファントム品なし)
      , 'M'           -- P_ML                 多段階展開指定          デフォルト　M     1段階か多段階の指定（S=１段展開 M=多段展開）
      , 'FIX'         -- P_STATUS             ステータス              デフォルト　FIX   画面に指定された検索条件（W1=ワーク１、W2=ワーク２、FIX=承認済）
      , NULL          -- P_BATTERYCLASS       電池区分                デフォルト　NULL  画面に指定された検索条件　※未設定も可
      , NULL          -- P_BATTERYMAJORCLASS  電池大区分              デフォルト　NULL  画面に指定された検索条件　※未設定も可
      , NULL          -- P_FACTORY            生産工場                デフォルト　NULL  画面に指定された検索条件　※未設定も可
    );
    /* メインを実行 */
    lv_ret := conck_main( lv_id, p_ccn, p_bcr_type, p_item, p_revision, p_top_llc, p_comp_item, p_comp_rev, review );
    return lv_ret;
  end conck;

  function conck_main(
      p_process_id    s_mlbom.process_id%type
    , p_ccn           ccn.ccn%type
    , p_bcr_type      bom.bcr_type%type
    , p_item          bom.item%type
    , p_revision      bom.revision%type
    , p_top_llc       number
    , p_comp_item     bom.comp_item%type
    , p_comp_rev      bom.comp_rev%type
    , review          char)
  return varchar2 is
    lv_term         varchar2(8);
    lv_ret          varchar2(1);
    lv_base_llc     number;
    lv_for_count    number(10)        :=  0;
    error_code      number(5);
    error_message   varchar2(2048);
    /* トップ品番をLLC=0としたレベル付き正展開 */
    cursor bom_cur is
      select      distinct
                  dt."LEVEL"
                , dt.comp_item
                , dt.comp_rev
      from        (
                    select      level
                              , COMP_ITEM
                              , COMP_REV
                    from        (
                                  select    distinct
                                            dt.PROCESS_ID
                                          , dt.ITEM           as  COMP_ITEM
                                          , dt.REVISION       as  COMP_REV
                                          , dt.ITM_SRCE_ITEM  as  ITEM
                                          , dt.ITM_SRCE_REV   as  REVISION
                                  from      S_MLBOM dt
                                  where     dt.PROCESS_ID = p_process_id
                                )
                    start with  ITEM      = p_comp_item
                            and REVISION  = p_comp_rev
                    connect by  ITEM      = prior COMP_ITEM
                            and REVISION  = prior COMP_REV
                  ) dt;
  begin
    savepoint save_conck;
    begin
      lv_term     := glovia.term;
      lv_ret      := 'N';
      lv_base_llc := nvl( p_top_llc, 0 ) + 1;
      begin
        insert
          into s_bomllc ( term, ccn, item, revision, llc )
          values ( lv_term, p_ccn, p_comp_item, p_comp_rev, lv_base_llc );
      exception
        when dup_val_on_index then
          update  s_bomllc
          set     llc       = greatest( llc, lv_base_llc )
          where   term      = lv_term
              and ccn       = p_ccn
              and item      = p_comp_item
              and revision  = p_comp_rev;
      end;
      for i in bom_cur loop
        lv_for_count := lv_for_count + 1;
        if i.comp_item = p_item and i.comp_rev = p_revision then
          lv_ret := 'Y';
          exit;
        end if;
        begin
          insert
            into s_bomllc ( term, ccn, item, revision, llc )
            values ( lv_term, p_ccn, i.comp_item, i.comp_rev, i.level + lv_base_llc );
        exception
          when dup_val_on_index then
            update  s_bomllc
            set     llc = greatest( llc, lv_base_llc + i.level )
            where   term = lv_term
                and ccn = p_ccn
                and item = i.comp_item
                and revision = i.comp_rev;
        end;
      end loop;
    exception
      when others then
        lv_ret        :=  'Y';
        error_code    :=  sqlcode;
        error_message :=  sqlerrm;
    end;
    if lv_ret = 'Y' or review = 'Y' then
      rollback to savepoint save_conck;
    else
      commit;
    end if;
    glovia_output.alpha1 := lv_ret;
    return( lv_ret );
  end conck_main;

  procedure delllc is
  begin
      delete s_bomllc where term = glovia.term;
  end delllc;

  procedure updllc is
    cursor llc_cur is
      select  a.ccn
            , a.item
            , a.revision
            , a.llc
      from    s_bomllc a
            , item_ccn b
      where   a.term      = glovia.term
          and b.ccn       = a.ccn
          and b.item      = a.item
          and b.revision  = a.revision
          and b.llc       < a.llc
      for update;
  begin
    for j in llc_cur loop
      update  item_ccn
      set     llc       = j.llc
      where   ccn       = j.ccn
          and item      = j.item
          and revision  = j.revision;
    end loop;
    delllc;
  end updllc;

  function conck_child_check(
      p_ccn           CCN.CCN%type
    , p_bcr_type      BOM.BCR_TYPE%type
    , review          char)
  return varchar2 is
    lv_ret        varchar2(1);
    lv_ret_tmp    varchar2(1);
    lv_id         varchar2(8);
    lv_item       BOM.ITEM%type;
    lv_revision   BOM.REVISION%type;
    lv_top_level  ITEM_CCN.LLC%type;
    -- TOで0が設定されている品番のカーソル(再計算対象)
    cursor bom_cur is
    select      dt.ITEM
              , dt.REVISION
    from        C_R103D dt
    inner join  ITEM_CCN ic
      on        ic.ITEM           = dt.ITEM
            and ic.REVISION       = dt.REVISION
            and ic.LLC            = 0
    where       dt.DEVELOPED_TO   = 'Y'
            and dt.DELETED        = ' ';
  begin
    lv_id := 'A0201' || DBMS_RANDOM.STRING( 'X', 3 );
    for i in bom_cur loop
      -- 逆展開して親を探す
      C_R2C02Q.MAIN(
          lv_id                       --  P_PROCESS_ID         プロセスID                                8桁で1処理単位で一意となりえるIDを指定
        , p_ccn                       --  P_CCN                会社コード                                PEVEを指定
        , i.item                      --  P_ITEM               品番                                      子となるITEMを指定
        , i.revision                  --  P_REVISION           版数                                      子となるREVISIONを指定
        , p_bcr_type                  --  P_BCR_TYPE           BCR種別                                   'CUR'固定
        , SYSDATE                     --  P_EFFDATE            有効日                                    展開の基準となる日を指定
        , NULL                        --  P_ENDFLG             終了フラグ              デフォルト　NULL  'Y' = 品目の有効日チェックを行う
        , NULL                        --  P_ENDDEPLOY          展開終了指定            デフォルト　NULL  使用しないパラメータ
        , NULL                        --  P_ITEMALT            代替品目指定            デフォルト　NULL  使用しないパラメータ
        , NULL                        --  P_DMY_PASS           ダミー透過指定          デフォルト　NULL  'Y' = ダミー透過する
        , 'S'                         --  P_ML                 多段階展開指定          デフォルト　M     1段階か多段階の指定（S = １段展開、M = 多段展開）
        , NULL                        --  P_TOPITEM            TOP品指定               デフォルト　NULL  画面に指定された検索条件（Y = TOP品のみ表示）
        , 'FIX'                       --  P_STATUS             ステータス              デフォルト　FIX   画面に指定された検索条件（W1 = ワーク１、W2 = ワーク２、FIX = 承認済）
        , NULL                        --  P_BATTERYCLASS       電池区分                デフォルト　NULL  画面に指定された検索条件　※未設定も可
        , NULL                        --  P_BATTERYMAJORCLASS  電池大区分              デフォルト　NULL  画面に指定された検索条件　※未設定も可
        , NULL                        --  P_FACTORY            生産工場                デフォルト　NULL  画面に指定された検索条件　※未設定も可
      );
      -- 親を取得（逆展開）
      select      dt.ITEM
                , dt.REVISION
                , dt.LLC
      into        lv_item
                , lv_revision
                , lv_top_level
      from        (
                    select      dt.ITEM
                              , dt.REVISION
                              , ic.LLC
                    from        S_MLBOM dt
                    inner join  ITEM_CCN ic
                      on        ic.CCN        = p_ccn
                            and ic.ITEM       = dt.ITEM
                            and ic.REVISION   = dt.REVISION
                    where       dt.PROCESS_ID = lv_id
                            and ic.LLC        = (
                                                  select      MAX( ic.LLC ) LLC
                                                  from        S_MLBOM dt
                                                  inner join  ITEM_CCN ic
                                                    on        ic.CCN        = p_ccn
                                                          and ic.ITEM       = dt.ITEM
                                                          and ic.REVISION   = dt.REVISION
                                                  where       dt.PROCESS_ID = lv_id
                                                )
                    group by    dt.ITEM
                              , dt.REVISION
                              , ic.LLC
                  ) dt
      where       rownum = 1;
      -- 実行
      lv_ret_tmp := C_A0504Q.CONCK(
            p_ccn
          , p_bcr_type
          , lv_item
          , lv_revision
          , lv_top_level
          , i.item
          , i.revision
          , review);
      if lv_ret = 'Y' then
        lv_ret := lv_ret_tmp;
      end if;
    end loop;
    return lv_ret;
  end;

end C_A0504Q;
/
