CREATE OR REPLACE PACKAGE C_A0102Q IS
/************************************************************************************
  タイプ : パッケージ
  機能   : 部品表逆展開
  概要   : 部品表を逆展開する
  名前   : C_A0102Q
  履歴   :
************************************************************************************/

  PROCEDURE U_MLWU( P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE
                   ,P_CCN            CCN.CCN%TYPE
                   ,P_ITEM           BOM.ITEM%TYPE
                   ,P_REVISION       BOM.REVISION%TYPE
                   ,P_BCR_TYPE       BOM.BCR_TYPE%TYPE
                   ,P_EFFDATE        DATE
                   ,P_END            VARCHAR2
                   ,P_EXCL_PROFORMA  VARCHAR2
                   ,P_EXCL_GENITEM   VARCHAR2
                   /* 2009/08/24 CR)TAKEUCHI ADD-START */
                    ,p_SingleWhereUse VARCHAR2 DEFAULT ' '
                    /* 2009/08/24 CR)TAKEUCHI ADD-END   */
                    );

  PROCEDURE U_MlwuItemOrCusItem(P_PROCESS_ID      s_mlbom.process_id%TYPE,
                                P_CCN             ccn.ccn%TYPE,
                                P_ITEM            BOM.ITEM%TYPE,
                                P_REVISION        bom.revision%TYPE,
                                P_BCR_TYPE        bom.bcr_type%TYPE,
                                P_EFFDATE         DATE,
                                P_END             VARCHAR2,
                                P_EXCL_PROFORMA   VARCHAR2,
                                P_EXCL_GENITEM    VARCHAR2,
                                P_CUS_ITEM        VARCHAR2 DEFAULT NULL,
                                /* 2009/08/24 CR)TAKEUCHI ADD-START */
                                p_SingleWhereUse  VARCHAR2 DEFAULT ' '
                                /* 2009/08/24 CR)TAKEUCHI ADD-END   */
                                );

  PROCEDURE HIER_EXP(
         P_H_PROCESS_ID                   s_mlt.process_id%TYPE,
         P_H_CCN                          ccn.ccn%TYPE,
         P_H_ITEM                         bom.item%TYPE,
         P_H_REV                          bom.revision%TYPE,
         P_H_EXCL_PROFORMA                VARCHAR2,
         P_H_TAIL IN                      NUMBER,
         P_H_CURRENT                      NUMBER,
         P_HO_TAIL OUT                    NUMBER,
         P_HO_CURRENT OUT                 NUMBER,
         P_COMP_SEQ OUT                   NUMBER);

  PROCEDURE GET_MLT_SEQ(P_PROCESS_ID    IN    s_mlt.process_id%TYPE
                       ,P_LAST_READ_SEQ IN OUT NUMBER
                       );

END C_A0102Q;
/
CREATE OR REPLACE PACKAGE BODY C_A0102Q IS

  /***********************************************************************************
    タイプ : プロシージャ
    機能   : 逆展開（顧客品目指定可）
    概要   : 指定された品番を逆展開する
    名前   : U_MlwuItemOrCusItem
    ---------------------------------------------------------------------------------
    パラメータ一覧 :
      P_PROCESS_ID          : IN :
      P_CCN                 : IN :
      P_ITEM                : IN :
      P_REVISION            : IN :
      P_BCR_TYPE            : IN :
      P_EFFDATE             : IN :
      P_END                 : IN :
      P_EXCL_PROFORMA       : IN :
      P_EXCL_GENITEM        : IN :
      P_CUS_ITEM            : IN :
      p_SingleWhereUse      : IN :
  ***********************************************************************************/
  PROCEDURE U_MlwuItemOrCusItem(P_PROCESS_ID      s_mlbom.process_id%TYPE,
                                P_CCN             ccn.ccn%TYPE,
                                P_ITEM            bom.item%TYPE,
                                P_REVISION        bom.revision%TYPE,
                                P_BCR_TYPE        bom.bcr_type%TYPE,
                                P_EFFDATE         DATE,
                                P_END             VARCHAR2,
                                P_EXCL_PROFORMA   VARCHAR2,
                                P_EXCL_GENITEM    VARCHAR2,
                                P_CUS_ITEM        VARCHAR2 DEFAULT NULL,
                                /* 2009/08/24 CR)TAKEUCHI ADD-START */
                                p_SingleWhereUse  VARCHAR2 DEFAULT ' ')
                                /* 2009/08/24 CR)TAKEUCHI ADD-END   */
IS
  CURSOR cus_item(x_IV2Ccn IN VARCHAR2,x_IV2CusItem IN VARCHAR2) IS
    SELECT cus.item
          ,cus.revision
      FROM cus_item cus
     WHERE cus.ccn = x_IV2Ccn
      /* 2013/05/22 CR)ITOH EDIT-START */
      --AND  cus_item = x_IV2CusItem
      AND  cus.cus_item LIKE x_IV2CusItem || '%'
      AND  EXISTS (SELECT 1 FROM item_ccn itm WHERE itm.CCN= cus.CCN AND itm.ITEM = cus.ITEM AND itm.REVISION = cus.REVISION )
      /* 2013/05/22 CR)ITOH EDIT-START */
    ORDER BY cus.item,cus.revision;

  v_nmCusItemCount    NUMBER := 0;

  p_v2CusItem   VARCHAR2(30);


    /***********************************************************************************
      タイプ : サブプログラム
      機能   : 逆展開の結果テーブル追加
      概要   : 逆展開の結果テーブルにデータ複写
      名前   : InsertA301dNormal
      ---------------------------------------------------------------------------------
      パラメータ一覧 :
    ***********************************************************************************/
    PROCEDURE InsertA301dNormal
    IS
    BEGIN
          INSERT INTO c_a301d
              SELECT process_id
                    ,to_char(v_nmCusItemCount,'FM00000')
                    ,sml_bom_key
                    ,item
                    ,revision
                    ,alt
                    ,bcr_alt
                    ,lvl_
                    ,qty
                    ,assem
                    ,parent_cost_manual
                    ,COST
                    ,item_ccn_make
                    ,effbeg
                    ,effend
                    ,phantom
                    ,planned
                    ,mastsched
                    ,desc_
                    ,proforma
                    ,grp_id
                    ,grp_rev
                    ,model_id
                    ,FEATURE_ID
                    ,prp
                    ,gen_item
                    ,itm_srce_item
                    ,itm_srce_rev
                    ,selection
                    ,sel_rule_name
                    ,bom_useq
                    ,balloon
                FROM s_mlbom
                where process_id = p_process_id;
    END InsertA301dNormal;

    /***********************************************************************************
      タイプ : サブプログラム
      機能   : 逆展開の結果テーブル追加(最上位のみ）
      概要   : 逆展開の結果テーブルにデータ複写
      名前   : InsertA301dEnd
      ---------------------------------------------------------------------------------
      パラメータ一覧 :
    ***********************************************************************************/
    PROCEDURE InsertA301dEnd
    IS
    BEGIN
      INSERT INTO c_a301d
                  (process_id
                   ,c_a301d_group_key
                   ,sml_bom_key
                   ,item
                   ,revision
                   ,lvl_
                  )(SELECT process_id
                          ,TO_CHAR(v_nmCusItemCount,'FM00000')
                          ,DECODE(LVL,0,' ',to_char(ROWNUM,'FM0000')) bom_key
                          ,item
                          ,revision
                          ,lvl
                      FROM (SELECT process_id
                                  ,DECODE(lvl_,0,' ','1') bom_key
                                  ,item
                                  ,revision
                                  ,DECODE(lvl_,0,0,1) lvl
                            FROM s_mlbom
                            WHERE process_id = p_process_id
                            GROUP BY process_id
                                  ,DECODE(lvl_,0,' ','1')
                                  ,item
                                  ,revision
                                  ,DECODE(lvl_,0,0,1)
                          )
                   );
    END InsertA301dEnd;

  BEGIN

    -- ワーク削除
    DELETE FROM c_a301d WHERE process_id = P_PROCESS_ID;

    IF RTRIM(P_CUS_ITEM) IS NOT NULL THEN

      -- 顧客品目分回す
      FOR rcCusItem IN cus_item(P_CCN,P_CUS_ITEM) LOOP

        DELETE FROM  s_mlbom
          WHERE process_id = P_PROCESS_ID;

        U_MLWU(P_PROCESS_ID
               ,P_CCN
               ,rcCusItem.item
               ,rcCusItem.revision
               ,P_BCR_TYPE
               ,P_EFFDATE
               ,P_END
               ,P_EXCL_PROFORMA
               ,P_EXCL_GENITEM
               /* 2009/08/24 CR)TAKEUCHI ADD-START */
               ,p_SingleWhereUse
               /* 2009/08/24 CR)TAKEUCHI ADD-END   */
            );

        IF NVL(RTRIM(P_END),' ') != 'Y' THEN
          InsertA301dNormal;
        ELSE
          InsertA301dEnd;
        END IF;
        v_nmCusItemCount  := v_nmCusItemCount + 1;

      END LOOP;
    ELSE
      U_MLWU(P_PROCESS_ID
             ,P_CCN
             ,P_ITEM
             ,P_REVISION
             ,P_BCR_TYPE
             ,P_EFFDATE
             ,P_END
             ,P_EXCL_PROFORMA
             ,P_EXCL_GENITEM
             /* 2009/08/24 CR)TAKEUCHI ADD-START */
             ,p_SingleWhereUse
             /* 2009/08/24 CR)TAKEUCHI ADD-END   */
          );
        IF NVL(RTRIM(P_END),' ') != 'Y' THEN
          InsertA301dNormal;
        ELSE
          InsertA301dEnd;
        END IF;
    END IF;
  END;

  /***********************************************************************************
    タイプ : プロシージャ
    機能   : 逆展開
    概要   : 指定された品番を逆展開する
    名前   : U_MLWU
    ---------------------------------------------------------------------------------
    パラメータ一覧 :
      P_PROCESS_ID          : IN :
      P_CCN                 : IN :
      P_ITEM                : IN :
      P_REVISION            : IN :
      P_BCR_TYPE            : IN :
      P_EFFDATE             : IN :
      P_END                 : IN :
      P_EXCL_PROFORMA       : IN :
      P_EXCL_GENITEM        : IN :
      P_CUS_ITEM            : IN :
  ***********************************************************************************/
  PROCEDURE U_MLWU( P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE
                  ,P_CCN             CCN.CCN%TYPE
                  ,P_ITEM            BOM.ITEM%TYPE
                  ,P_REVISION        BOM.REVISION%TYPE
                  ,P_BCR_TYPE        BOM.BCR_TYPE%TYPE
                  ,P_EFFDATE         DATE
                  ,P_END             VARCHAR2
                  ,P_EXCL_PROFORMA   VARCHAR2
                  ,P_EXCL_GENITEM    VARCHAR2
                  /* 2009/08/24 CR)TAKEUCHI ADD-START */
                  ,p_SingleWhereUse VARCHAR2 DEFAULT ' '
                  /* 2009/08/24 CR)TAKEUCHI ADD-END   */
                )
  IS

    S_CURRENT          NUMBER;
    S_TAIL             NUMBER;
    S_NEXT_LEVEL       NUMBER;
    S_COMP_SEQ         NUMBER;
    S_KEY_1            S_MLBOM.SML_BOM_KEY%TYPE;
    S_START            NUMBER;
    S_END              NUMBER;
    PART1              S_MLBOM.SML_BOM_KEY%TYPE;
    PART2              S_MLBOM.SML_BOM_KEY%TYPE;
    PART3              S_MLBOM.SML_BOM_KEY%TYPE;
    S_EFFDATE          DATE;
    S_CUR              s_mlt%ROWTYPE;
    S_TEMP_NEXT        s_mlt.NEXT%TYPE;
    V_ITM_DESC         item.description%type;
    V_MASTSCHED        item_ccn.mastsched%TYPE;
    V_PHANTOM          item_ccn.phantom%TYPE;
    V_PLANNED          item_ccn.planned%TYPE;
    V_PRP              item_ccn.prp%TYPE;
    V_LAST_READ_SEQ    NUMBER;

    CURSOR BOM_CUR(B_CCN        ccn.ccn%TYPE
                  ,B_BCR_TYPE   bom.bcr_type%TYPE
                  ,B_ITEM       bom.item%TYPE
                  ,B_REVISION   bom.revision%TYPE
                  ,B_EFFDATE    DATE
                  ,B_LVL        NUMBER
                  ,B_BCR_ALT    bom.bcr_alt%TYPE)
    IS
      SELECT b.item
            ,b.revision
            ,b.alt_comp
            ,b.comp_qty
            ,b.bcr_alt
            ,c.description
            ,d.phantom
            ,d.planned
            ,d.mastsched
            ,d.prp
        FROM bom b
            ,item c
            ,item_ccn d
       WHERE (b.ccn         = b_ccn)
         AND (b.comp_item   = b_item)
         AND (b.comp_rev    = b_revision)
         AND (b.bcr_type    = b_bcr_type)
         AND (c.item        = b.item)
         AND (c.revision    = b.revision)
         AND (d.ccn         = b_ccn)
         AND (d.item        = b.item)
         AND (d.revision    = b.revision)
--         AND (b_lvl = 0 OR (b_bcr_alt = b.alt_comp))
         AND (b_effdate IS NULL OR ((b.effbeg IS NULL OR b.effbeg <= b_effdate)
         AND (b.effend IS NULL OR b.effend >= b_effdate)))
       ORDER BY b.bom_useq;

  BEGIN

    DELETE s_mlt WHERE process_id = P_PROCESS_ID;
    COMMIT;

    IF P_EFFDATE = TO_DATE('01011800','MMDDYYYY') THEN
      S_EFFDATE := NULL;
    ELSE
      S_EFFDATE := P_EFFDATE;
    END IF;

    SELECT x.description
          ,y.mastsched
          ,y.phantom
          ,y.planned
          ,y.prp
     INTO v_itm_desc
          ,v_mastsched
          ,v_phantom
          ,v_planned
          ,v_prp
      FROM item x
          ,item_ccn y
     WHERE x.item = p_item
       AND x.revision = p_revision
       AND y.ccn = p_ccn
       AND y.item = p_item
       AND y.revision = p_revision;

    INSERT INTO s_mlt
           (process_id
           ,s_mlt_seq
           ,KEY
           ,item
           ,revision
           ,alt
           ,bcr_alt
           ,lvl_
           ,qty
           ,assem
           ,MANUAL
           ,COST
           ,make
           ,effbeg
           ,effend
           ,NEXT
           ,desc_
           ,FEATURE_ID
           ,grp_id
           ,grp_rev
           ,mastsched
           ,model_id
           ,phantom
           ,planned
           ,proforma
           ,prp
           ,gen_item
           ,itm_srce_item
           ,itm_srce_rev
           ,selection
           ,sel_rule_name)
    VALUES (p_process_id
           ,'0000001'
           ,' '
           ,p_item
           ,p_revision
           ,' '
           ,' '
           ,0
           ,0
           ,' '
           ,' '
           ,0
           ,' '
           ,NULL
           ,NULL
           ,' '
           ,v_itm_desc
           ,' '
           ,' '
           ,' '
           ,v_mastsched
           ,' '
           ,v_phantom
           ,v_planned
           ,' '
           ,v_prp
           ,' '
           ,' '
           ,' '
           ,' '
           ,' ') ;

  S_CURRENT := 0;
  S_TAIL := 1;
  V_LAST_READ_SEQ := 0;

  WHILE S_TAIL > S_CURRENT LOOP
    BEGIN
      S_CURRENT := S_CURRENT + 1;

      GET_MLT_SEQ(P_PROCESS_ID,V_LAST_READ_SEQ);

      --  dbms_output.put_line('last seq = ' || v_last_read_seq);

      SELECT * INTO s_cur
        FROM s_mlt
       WHERE (process_id = p_process_id)
         AND (s_mlt_seq = LPAD(TO_CHAR(v_last_read_seq) , 7 , 0));

      IF S_CUR.LVL_ > 32 THEN
        EXIT;
      END IF;

      S_NEXT_LEVEL := S_CUR.LVL_ + 1;
      S_COMP_SEQ := 0;
      S_KEY_1 := S_CUR.KEY;
      S_START := S_CUR.LVL_ * 4 + 1;
      S_END := S_START + 3;
      S_TEMP_NEXT := ' ';
      -- dbms_output.put_line('pitem = ' || s_cur.item);
      IF S_CUR.PROFORMA IS NULL OR S_CUR.PROFORMA = ' ' THEN

        IF P_EXCL_PROFORMA IS NULL OR P_EXCL_PROFORMA = ' ' THEN
          -- dbms_output.put_line('tail = ' || s_tail || ' current = ' || s_current);
          HIER_EXP(P_PROCESS_ID,P_CCN,S_CUR.ITEM,S_CUR.REVISION,P_EXCL_PROFORMA,S_TAIL,V_LAST_READ_SEQ,S_TAIL,S_CURRENT,S_COMP_SEQ);
          -- dbms_output.put_line('o tail = ' || s_tail || ' o current = ' || s_current);
          IF S_TAIL = S_CURRENT THEN
             S_CURRENT := S_CURRENT - 1;
          END IF;
        END IF;

        --c_dbgmsg(P_CCN || ' ' || P_BCR_TYPE || ' ' || S_CUR.ITEM || ' ' || S_CUR.REVISION || ' LVL(' || TO_CHAR(S_CUR.LVL_) || ')' ,'(' || S_CUR.BCR_ALT || ')');
        FOR BM IN BOM_CUR(P_CCN
                         ,P_BCR_TYPE
                         ,S_CUR.ITEM
                         ,S_CUR.REVISION
                         ,S_EFFDATE
                         ,S_CUR.LVL_
                         ,S_CUR.BCR_ALT
                         )LOOP

          S_COMP_SEQ := S_COMP_SEQ + 1;
          S_TAIL := S_TAIL + 1;

          IF S_START = 1 THEN
              PART1 := NULL;
          ELSE
              PART1 := SUBSTR(S_KEY_1,1,S_START - 1);
          END IF;
          PART2 := LPAD(S_COMP_SEQ,4,'0');
          PART3 := SUBSTR(S_KEY_1,S_END + 1);
          S_KEY_1 := PART1 || PART2 || PART3;
          -- dbms_output.put_line('s_key = ' || s_key_1);
          -- dbms_output.put_line('item = ' || bm.item);
          -- dbms_output.put_line('seq = ' || s_tail);


          --c_dbgmsg('ins:' || bm.item || ' ' || bm.revision,' altComp(' || bm.alt_comp || ') bcr_alt(' || bm.bcr_alt || ')');

          INSERT INTO s_mlt
                 (process_id
                 ,s_mlt_seq
                 ,KEY
                 ,item
                 ,revision
                 ,alt
                 ,bcr_alt
                 ,lvl_
                 ,qty
                 ,assem
                 ,MANUAL
                 ,COST
                 ,make
                 ,effbeg
                 ,effend
                 ,NEXT
                 ,desc_
                 ,FEATURE_ID
                 ,grp_id
                 ,grp_rev
                 ,mastsched
                 ,model_id
                 ,phantom
                 ,planned
                 ,proforma
                 ,prp
                 ,gen_item
                 ,itm_srce_item
                 ,itm_srce_rev
                 ,selection
                 ,sel_rule_name)
          VALUES (p_process_id
                 ,LPAD(TO_CHAR(s_tail),7,0)
                 ,s_key_1
                 ,bm.item
                 ,bm.revision
                 ,bm.alt_comp
                 ,bm.bcr_alt
                 ,s_next_level
                 ,bm.comp_qty
                 ,' '
                 ,' '
                 ,0
                 ,' '
                 ,NULL
                 ,NULL
                 ,' '
                 ,bm.description
                 ,' '
                 ,' '
                 ,' '
                 ,bm.mastsched
                 ,' '
                 ,bm.phantom
                 ,bm.planned
                 ,' '
                 ,bm.prp
                 ,' '
                 ,' '
                 ,' '
                 ,' '
                 ,' ') ;

          S_TEMP_NEXT := 'Y';

        END LOOP;

      END IF;

      IF S_TEMP_NEXT = 'Y' THEN
        UPDATE S_MLT SET NEXT = 'Y' WHERE (PROCESS_ID = P_PROCESS_ID) AND (S_MLT_SEQ = S_CUR.S_MLT_SEQ);
      END IF;

    EXCEPTION
    WHEN NO_DATA_FOUND THEN
         S_CURRENT := S_CURRENT + 1;
    END;

    IF NVL(RTRIM(p_SingleWhereUse),' ') = 'Y' THEN
      EXIT;
    END IF;

    <<NEXT>>
    NULL;
  END LOOP;

  IF P_EXCL_GENITEM = 'Y' THEN
    DELETE S_MLT WHERE PROCESS_ID = P_PROCESS_ID AND
      EXISTS(SELECT * FROM ITCCNADD WHERE
        CCN = P_CCN AND
        ITEM = S_MLT.ITEM AND
        REVISION = S_MLT.REVISION AND
        CONV_GENERIC_ITEM = 'Y');
    COMMIT;
  END IF;

  DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID;
  COMMIT;

  INSERT INTO S_MLBOM (PROCESS_ID,SML_BOM_KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,PARENT_COST_MANUAL,COST,ITEM_CCN_MAKE,
         EFFBEG,EFFEND,DESC_,GRP_ID,GRP_REV,MASTSCHED,PHANTOM,PLANNED,PROFORMA,FEATURE_ID,MODEL_ID,PRP,
         GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
  SELECT PROCESS_ID,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,EFFEND,DESC_,GRP_ID,GRP_REV,MASTSCHED,
       PHANTOM,PLANNED,PROFORMA,FEATURE_ID,MODEL_ID,PRP,GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME
  FROM S_MLT
  WHERE (PROCESS_ID = P_PROCESS_ID) AND
      (
        (P_END != 'Y') OR
        (NEXT != 'Y')  OR
        (LVL_ = 0)
      );
  COMMIT;

--  DELETE s_mlt WHERE process_id = P_PROCESS_ID;

  COMMIT;

END U_MLWU;

  /***********************************************************************************
    タイプ : プロシージャ
    機能   : 逆展開(プロハイヤ)
    概要   : 指定された品番を逆展開する
    名前   : HIER_EXP
    ---------------------------------------------------------------------------------
    パラメータ一覧 :
      P_H_PROCESS_ID        : IN  :
      P_H_CCN               : IN  :
      P_H_ITEM              : IN  :
      P_H_REV               : IN  :
      P_H_EXCL_PROFORMA     : IN  :
      P_H_TAIL              : IN  :
      P_H_CURRENT           : IN  :
      P_HO_TAIL             : OUT :
      P_HO_CURRENT          : OUT :
      P_COMP_SEQ            : OUT :
  ***********************************************************************************/
  PROCEDURE HIER_EXP(P_H_PROCESS_ID                   S_MLT.PROCESS_ID%TYPE,
                     P_H_CCN                          CCN.CCN%TYPE,
                     P_H_ITEM                         BOM.ITEM%TYPE,
                     P_H_REV                          BOM.REVISION%TYPE,
                     P_H_EXCL_PROFORMA                VARCHAR2,
                     P_H_TAIL             IN          NUMBER,
                     P_H_CURRENT                      NUMBER,
                     P_HO_TAIL            OUT         NUMBER,
                     P_HO_CURRENT         OUT         NUMBER,
                     P_COMP_SEQ           OUT         NUMBER) IS

  V_CON_GRP_ID       pro_hier.CON_GRP_ID%TYPE;
  V_CON_GRP_REV      PRO_HIER.CON_GRP_ID%TYPE;
  V_MODEL_ID         PRO_HIER.MODEL_ID%TYPE;
  V_FEATURE_ID       PRO_HIER.FEATURE_ID%TYPE;
  V_COMP_MODEL_ID    PRO_HIER.COMP_MODEL_ID%TYPE;
  V_COMP_FEATURE_ID  PRO_HIER.COMP_FEATURE_ID%TYPE;
  V_OPTION_ID        PRO_HIER.OPTION_ID%TYPE;
  V_OPTION_REV       PRO_HIER.OPTION_REV%TYPE;
  V_S_GRP_ID         PRO_HIER.CON_GRP_ID%TYPE;
  V_S_GRP_REV        PRO_HIER.CON_GRP_REV%TYPE;
  V_S_FEATURE_ID     PRO_HIER.FEATURE_ID%TYPE;
  V_S_MODEL_ID       PRO_HIER.MODEL_ID%TYPE;
  V_PROFORMA         VARCHAR2(1);
  V_DESC             item.description%type;
  V_CURRENT          NUMBER;
  V_TAIL             NUMBER;
  V_NEXT_LEVEL       NUMBER;
  V_COMP_SEQ         NUMBER;
  V_KEY              S_MLBOM.SML_BOM_KEY%TYPE;
  V_START            NUMBER;
  V_END              NUMBER;
  V_PART1            S_MLBOM.SML_BOM_KEY%TYPE;
  V_PART2            S_MLBOM.SML_BOM_KEY%TYPE;
  V_PART3            S_MLBOM.SML_BOM_KEY%TYPE;
  V_CUR              S_MLT%ROWTYPE;
  V_TEMP_NEXT        S_MLT.NEXT%TYPE;
  V_PASS             NUMBER;
  V_PROFORMA_FOUND   VARCHAR2(1);
  V_GEN_ITEM         CON_FEAT.GEN_ITEM%TYPE;
  V_SOURCE_ITEM      CON_FEAT.GEN_ITM_SRCE_ITEM%TYPE;
  V_SOURCE_REV       CON_FEAT.GEN_ITM_SRCE_REV%TYPE;
  V_SELECTION        PRO_HIER.SELECTION%TYPE;
  V_SEL_RULE_NAME    PRO_HIER.SEL_RULE_NAME%TYPE;


  CURSOR HIER_CUR(H_CCN CCN.CCN%TYPE,H_CON_GRP_ID PRO_HIER.CON_GRP_ID%TYPE,
           H_CON_GRP_REV PRO_HIER.CON_GRP_REV%TYPE,H_MODEL_ID PRO_HIER.MODEL_ID%TYPE,
           H_COMP_FEATURE_ID PRO_HIER.COMP_FEATURE_ID%TYPE,H_COMP_MODEL_ID PRO_HIER.COMP_MODEL_ID%TYPE,
           H_OPTION_ID PRO_HIER.OPTION_ID%TYPE,H_OPTION_REV PRO_HIER.OPTION_REV%TYPE)
  IS
  SELECT A.CON_GRP_ID,A.CON_GRP_REV,A.MODEL_ID,A.FEATURE_ID,A.PLANNING_QTY
  FROM PRO_HIER A
  WHERE
  (A.CCN = H_CCN) AND
  (A.CON_GRP_ID = H_CON_GRP_ID OR A.TYPE_ = 'O') AND
  (A.CON_GRP_REV = H_CON_GRP_REV OR A.TYPE_ = 'O') AND
  (A.MODEL_ID = H_MODEL_ID OR A.TYPE_ = 'O' OR A.TYPE_ = 'M') AND
  (A.COMP_FEATURE_ID = H_COMP_FEATURE_ID) AND
  (A.COMP_MODEL_ID = H_COMP_MODEL_ID) AND
  (A.OPTION_ID = H_OPTION_ID) AND
  (A.OPTION_REV = H_OPTION_REV)
  ORDER BY A.PRO_HIER_USEQ;

  BEGIN

  V_CURRENT := P_H_CURRENT - 1;
  V_TAIL := P_H_TAIL;
  P_HO_TAIL := V_TAIL;
  P_COMP_SEQ := 0;
  V_PASS := 0;
  V_PROFORMA_FOUND := ' ';

  WHILE V_TAIL > V_CURRENT LOOP
      V_CURRENT := V_CURRENT + 1;
      P_HO_CURRENT := V_CURRENT;
      V_PASS := V_PASS + 1;
      SELECT * INTO V_CUR FROM S_MLT WHERE (PROCESS_ID = P_H_PROCESS_ID) AND
      (S_MLT_SEQ = LPAD(TO_CHAR(V_CURRENT),7,0));
      IF V_CUR.LVL_ > 32 THEN EXIT; END IF;
      V_NEXT_LEVEL := V_CUR.LVL_ + 1;
      V_COMP_SEQ := 0;
      V_KEY := V_CUR.KEY;
      V_START := V_CUR.LVL_ * 4 + 1;
      V_END := V_START + 3;
      V_TEMP_NEXT := ' ';
      IF V_PASS = 1 OR V_CUR.PROFORMA = 'F' OR
                  V_CUR.PROFORMA = 'M' THEN
         IF V_PASS = 1 THEN
            V_CON_GRP_ID := ' ';
            V_CON_GRP_REV := ' ';
            V_MODEL_ID := ' ';
            V_COMP_MODEL_ID := ' ';
            V_COMP_FEATURE_ID := ' ';
            V_OPTION_ID := P_H_ITEM;
            V_OPTION_REV := P_H_REV;
         ELSIF V_CUR.PROFORMA = 'F' THEN
            V_CON_GRP_ID := V_CUR.GRP_ID;
            V_CON_GRP_REV := V_CUR.GRP_REV;
            V_MODEL_ID := V_CUR.MODEL_ID;
            V_COMP_FEATURE_ID := V_CUR.FEATURE_ID;
            V_COMP_MODEL_ID := ' ';
            V_OPTION_ID := ' ';
            V_OPTION_REV := ' ';
         ELSIF V_CUR.PROFORMA = 'M' THEN
            V_CON_GRP_ID := V_CUR.GRP_ID;
            V_CON_GRP_REV := V_CUR.GRP_REV;
            V_MODEL_ID := ' ';
            V_COMP_FEATURE_ID := ' ';
            V_COMP_MODEL_ID := V_CUR.MODEL_ID;
            V_OPTION_ID := ' ';
            V_OPTION_REV := ' ';
         END IF;

       FOR PH IN HIER_CUR(P_H_CCN,V_CON_GRP_ID,V_CON_GRP_REV,V_MODEL_ID,V_COMP_FEATURE_ID,
              V_COMP_MODEL_ID,V_OPTION_ID,V_OPTION_REV) LOOP
              V_COMP_SEQ := V_COMP_SEQ + 1;
              IF V_PASS = 1 THEN
              P_COMP_SEQ := V_COMP_SEQ;
              END IF;
              V_TAIL := V_TAIL + 1;
              P_HO_TAIL := V_TAIL;
              V_PROFORMA_FOUND := 'Y';
              IF V_START = 1 THEN
                 V_PART1 := NULL;
              ELSE
                 V_PART1 := SUBSTR(V_KEY,1,V_START - 1);
              END IF;
              V_PART2 := LPAD(V_COMP_SEQ,4,'0');
              V_PART3 := SUBSTR(V_KEY,V_END + 1);
              V_KEY := V_PART1 || V_PART2 || V_PART3;
              -- dbms_output.put_line('v_key = ' || v_key);
       IF (PH.FEATURE_ID IS NULL OR PH.FEATURE_ID = ' ') AND
          (PH.MODEL_ID IS NULL OR PH.MODEL_ID = ' ') THEN
          V_S_GRP_ID := PH.CON_GRP_ID;
          V_S_GRP_REV := PH.CON_GRP_REV;
          V_S_FEATURE_ID := ' ';
          V_S_MODEL_ID := ' ';
          V_PROFORMA := 'G';
          V_SOURCE_ITEM := ' ';
          V_SOURCE_REV := ' ';
          V_SELECTION := ' ';
          V_SEL_RULE_NAME := ' ';
          SELECT SUBSTR(DESC_,1,50),GEN_ITEM INTO V_DESC,V_GEN_ITEM FROM CON_GRP WHERE CCN = P_H_CCN AND
              CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV;

       ELSE
          IF PH.FEATURE_ID <> ' ' THEN
             V_S_FEATURE_ID := PH.FEATURE_ID;
             V_S_GRP_ID := PH.CON_GRP_ID;
             V_S_GRP_REV := PH.CON_GRP_REV;
             V_S_MODEL_ID := PH.MODEL_ID;
             V_PROFORMA := 'F';
             SELECT SELECTION,SEL_RULE_NAME INTO V_SELECTION,V_SEL_RULE_NAME
             FROM PRO_HIER
             WHERE CCN = P_H_CCN AND
             CON_GRP_ID = PH.CON_GRP_ID AND
             CON_GRP_REV = PH.CON_GRP_REV AND
             MODEL_ID = PH.MODEL_ID AND
             COMP_FEATURE_ID = PH.FEATURE_ID;

             SELECT SUBSTR(DESC_,1,50),GEN_ITEM,GEN_ITM_SRCE_ITEM,GEN_ITM_SRCE_REV
             INTO V_DESC,V_GEN_ITEM,V_SOURCE_ITEM,V_SOURCE_REV
             FROM CON_FEAT WHERE CCN = P_H_CCN AND
            CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV AND
            MODEL_ID = PH.MODEL_ID AND FEATURE_ID = PH.FEATURE_ID;

          ELSE
             V_S_MODEL_ID := PH.MODEL_ID;
             V_S_GRP_ID := PH.CON_GRP_ID;
             V_S_GRP_REV := PH.CON_GRP_REV;
             V_S_FEATURE_ID := ' ';
             V_PROFORMA := 'M';
             V_GEN_ITEM := ' ';
             V_SOURCE_ITEM := ' ';
             V_SOURCE_REV := ' ';
             V_SELECTION := ' ';
             V_SEL_RULE_NAME := ' ';
             SELECT SUBSTR(DESC_,1,50) INTO V_DESC FROM CON_MOD WHERE CCN = P_H_CCN AND
            CON_GRP_ID = PH.CON_GRP_ID AND CON_GRP_REV = PH.CON_GRP_REV AND
            MODEL_ID = PH.MODEL_ID;

          END IF;
       END IF;

  INSERT INTO
  S_MLT(PROCESS_ID,S_MLT_SEQ,KEY,ITEM,REVISION,ALT,BCR_ALT,LVL_,QTY,ASSEM,MANUAL,COST,MAKE,EFFBEG,
        EFFEND,NEXT,DESC_,FEATURE_ID,GRP_ID,GRP_REV,MASTSCHED,MODEL_ID,PHANTOM,PLANNED,PROFORMA,PRP,
        GEN_ITEM,ITM_SRCE_ITEM,ITM_SRCE_REV,SELECTION,SEL_RULE_NAME)
  VALUES(P_H_PROCESS_ID,LPAD(TO_CHAR(V_TAIL),7,0),V_KEY,' ',' ',' ',' ',V_NEXT_LEVEL,PH.PLANNING_QTY,
         ' ',' ',0,' ',NULL,NULL,' ',V_DESC,V_S_FEATURE_ID,V_S_GRP_ID,V_S_GRP_REV,' ',V_S_MODEL_ID,' ',' ',V_PROFORMA,' ',
         V_GEN_ITEM,V_SOURCE_ITEM,V_SOURCE_REV,V_SELECTION,V_SEL_RULE_NAME);
      V_TEMP_NEXT := 'Y';
      END LOOP;
      END IF;

  IF V_PROFORMA_FOUND != 'Y' THEN
     P_HO_TAIL := P_H_TAIL;
     P_HO_CURRENT := P_H_CURRENT;
  END IF;

  IF V_TEMP_NEXT = 'Y' THEN
    UPDATE S_MLT SET NEXT = 'Y' WHERE (PROCESS_ID = P_H_PROCESS_ID) AND (S_MLT_SEQ = V_CUR.S_MLT_SEQ);
  END IF;

  END LOOP;

  END HIER_EXP;

  /***********************************************************************************
    タイプ : プロシージャ
    機能   : 逆展開
    概要   : 指定された品番を逆展開する
    名前   : GET_MLT_SEQ
    ---------------------------------------------------------------------------------
    パラメータ一覧 :
      P_PROCESS_ID          : IN     :
      P_LAST_READ_SEQ       : IN OUT :
  ***********************************************************************************/
  PROCEDURE GET_MLT_SEQ(P_PROCESS_ID    IN      s_mlt.process_id%TYPE,
                        P_LAST_READ_SEQ IN OUT  NUMBER) IS

  V_PROFORMA            s_mlt.proforma%TYPE;
  V_PROFORMA_FOUND      VARCHAR2(1);

  BEGIN

    V_PROFORMA_FOUND := 'Y';

    WHILE V_PROFORMA_FOUND = 'Y' LOOP

      P_LAST_READ_SEQ := P_LAST_READ_SEQ + 1;

      SELECT proforma
      INTO V_PROFORMA
      FROM s_mlt
      WHERE process_id = P_PROCESS_ID
      AND s_mlt_seq = LPAD(TO_CHAR(P_LAST_READ_SEQ),7,0);

      IF V_PROFORMA != ' ' THEN
        V_PROFORMA_FOUND := 'Y';
      ELSE
        V_PROFORMA_FOUND := ' ';
      END IF;

    END LOOP;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
         V_PROFORMA_FOUND := ' ';

  END GET_MLT_SEQ;

END C_A0102Q;
/
